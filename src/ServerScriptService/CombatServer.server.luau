--[[
	CombatServer - autoridade do combate e do loop roguelike.
	Recebe os pedidos do cliente (ataque, parry, bloqueio, rolamento), valida no servidor,
	aplica dano nos inimigos e controla as ondas, recompensas, morte e vitoria.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.CombatConfig)
local PlayerConfig = require(ReplicatedStorage.Shared.Config)
local EnemyAI = require(ServerScriptService.Combat.EnemyAI)
local ZoneService = require(ServerScriptService.World.ZoneService)
local RegionalSpawns = require(ServerScriptService.World.RegionalSpawns)
local HellService = require(ServerScriptService.World.HellService)
local ProgressionService = require(ServerScriptService.World.ProgressionService)

local P = Config.Player

local combatFolder = ReplicatedStorage:FindFirstChild("Combat")
if not combatFolder then
	combatFolder = Instance.new("Folder")
	combatFolder.Name = "Combat"
	combatFolder.Parent = ReplicatedStorage
end
local remotesFolder = combatFolder:FindFirstChild("Remotes")
if not remotesFolder then
	remotesFolder = Instance.new("Folder")
	remotesFolder.Name = "Remotes"
	remotesFolder.Parent = combatFolder
end
local function getRemote(name)
	local remote = remotesFolder:FindFirstChild(name)
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = remotesFolder
	end
	return remote
end

local AttackRequest = getRemote("AttackRequest")
local ParryRequest = getRemote("ParryRequest")
local BlockRequest = getRemote("BlockRequest")
local RollRequest = getRemote("RollRequest")
local Feedback = getRemote("Feedback")
local RunState = getRemote("RunState")
local TarotChoice = getRemote("TarotChoice")

local function now()
	return Workspace:GetServerTimeNow()
end

local playerStates = {}
local function getState(player)
	local state = playerStates[player]
	if not state then
		state = { attackReadyAt = 0, parryReadyAt = 0, rollReadyAt = 0, damageMul = 1, riposteEnemy = nil }
		playerStates[player] = state
	end
	return state
end

local enemyAI
local regionalAI
local runState = { waveIndex = 0, active = false, rewardOpen = false, arena = nil }

local function arenaCenter()
	local player = Players:GetPlayers()[1]
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid and humanoid.Health > 0 then
		return root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
	end
	return nil
end

local function endArena()
	ZoneService.EndEncounter("wave")
	runState.arena = nil
end

local function broadcast(kind, data)
	RunState:FireAllClients(kind, data)
end

------------------------------------------------------------------------------ dano no jogador

local function takeHostileDamage(player, humanoid, damage)
	humanoid:TakeDamage(damage)
	if humanoid.Health <= 0 then
		HellService.RecordCombatDeath(player, humanoid)
	end
end

-- "Sangue Fervente": fúria curta ao levar dano. Ao terminar, o cliente desconta
-- 30% da stamina (a stamina vive no cliente; o servidor só manda o aviso).
local function maybeFury(player, humanoid, lost)
	if not player:GetAttribute("FuryOnHurt") or lost <= 0 or humanoid.Health <= 0 then
		return
	end
	local state = getState(player)
	local t = now()
	if state.furyUntil and t < state.furyUntil then
		return
	end
	local duration = 6 + (player:GetAttribute("FuryDurationBonus") or 0)
	state.furyUntil = t + duration
	player:SetAttribute("FuryDamageMul", 1.2)
	humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + lost * 0.5)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	Feedback:FireClient(player, "Fury", { Position = root and root.Position or Vector3.zero })
	task.delay(duration, function()
		if not state.furyUntil or now() < state.furyUntil - 0.1 then
			return
		end
		state.furyUntil = nil
		if player.Parent ~= Players then
			return
		end
		player:SetAttribute("FuryDamageMul", 1)
		local maxStamina = player:GetAttribute("MaxStamina") or 100
		Feedback:FireClient(player, "FuryEnded", { StaminaLoss = math.floor(maxStamina * 0.3) })
	end)
end

-- Aplica o dano já reduzido e dispara a fúria com a vida realmente perdida.
local function damageHostile(player, humanoid, damage)
	local before = humanoid.Health
	takeHostileDamage(player, humanoid, damage)
	maybeFury(player, humanoid, before - humanoid.Health)
end

local function applyHit(player, humanoid, root, damage, enemy, canParry, impactCenter)
	if humanoid.Parent ~= player.Character or root.Parent ~= player.Character or humanoid.Health <= 0 then
		return
	end
	local enemyPosition = enemy.Part.Position
	local impact = impactCenter or enemyPosition
	if
		math.abs(impact.Y - root.Position.Y) > 6
		or not enemy.Controller:WithinArena(enemy, root.Position)
		or not enemy.Controller:WithinArena(enemy, impact)
		or not ZoneService.CanEngage(enemyPosition, impact)
		or not ZoneService.CanEngage(impact, root.Position)
		or (
			enemy.Def.Biome
			and (not EnemyAI.HasClearPath(enemyPosition, impact) or not EnemyAI.HasClearPath(impact, root.Position))
		)
	then
		return
	end
	local resist = player:GetAttribute("DamageResist") or 0
	if humanoid.MaxHealth > 0 and humanoid.Health / humanoid.MaxHealth < 0.3 then
		resist += player:GetAttribute("LastStandResist") or 0
	end
	damage *= 1 - math.clamp(resist, 0, 0.6)
	local t = now()

	if t < (player:GetAttribute("InvulnUntil") or 0) then
		Feedback:FireClient(player, "Dodged", { Position = root.Position })
		return
	end
	-- "Passo Fantasma": chance de esquivar por completo.
	if math.random() < (player:GetAttribute("DodgeChance") or 0) then
		Feedback:FireClient(player, "Dodged", { Position = root.Position })
		return
	end
	-- Escudo runico: absorve o dano antes de chegar na vida.
	local shield = player:GetAttribute("Shield") or 0
	if shield > 0 then
		local absorbed = math.min(shield, damage)
		damage -= absorbed
		player:SetAttribute("Shield", shield - absorbed)
	end
	-- "Segunda Vida": sobrevive a um golpe letal com 25% da vida.
	if damage >= humanoid.Health and player:GetAttribute("SecondWind") then
		player:SetAttribute("SecondWind", false)
		damage = math.max(0, humanoid.Health - humanoid.MaxHealth * 0.25)
		Feedback:FireClient(player, "HealAura", { Position = root.Position })
	end

	if canParry and t < (player:GetAttribute("ParryUntil") or 0) then
		local state = getState(player)
		state.riposteEnemy = enemy.Id
		player:SetAttribute("RiposteUntil", t + P.Parry.RiposteWindow)
		player:SetAttribute("RiposteEnemy", enemy.Id)
		enemy.Controller:Damage(enemy, 0, nil, 2.2)
		Feedback:FireClient(player, "Parried", { Position = enemy.Part.Position })
		return
	end

	if player:GetAttribute("Blocking") then
		local mirrored = player:GetAttribute("Stamina") or 100
		if mirrored < 5 then
			damageHostile(player, humanoid, damage)
			player:SetAttribute("Blocking", false)
			Feedback:FireClient(player, "GuardBroken", { Damage = damage, Position = root.Position })
			return
		end
		local reduced = damage * (1 - P.Block.Reduction)
		damageHostile(player, humanoid, reduced)
		Feedback:FireClient(player, "GuardHit", { Damage = reduced, Position = root.Position })
		return
	end

	damageHostile(player, humanoid, damage)
	Feedback:FireClient(player, "Damaged", { Damage = damage, Position = root.Position })

	-- Efeitos de quem leva dano: zera a sequencia, cura, espinhos e invulnerabilidade.
	local state = getState(player)
	state.combo = 0
	local healOnHurt = player:GetAttribute("HealOnHurt") or 0
	if healOnHurt > 0 and humanoid.Health > 0 then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * healOnHurt)
	end
	local thorns = player:GetAttribute("Thorns") or 0
	if thorns > 0 and enemy and enemy.Part and enemy.Controller then
		enemy.Controller:Damage(enemy, thorns, nil, 0.4, player)
	end
	local invulnBonus = player:GetAttribute("InvulnBonus")
	if invulnBonus then
		player:SetAttribute("InvulnUntil", math.max(player:GetAttribute("InvulnUntil") or 0, t + invulnBonus))
	end

	if enemy and enemy.Part then
		local dir = root.Position - enemy.Part.Position
		dir = Vector3.new(dir.X, 0, dir.Z)
		if dir.Magnitude > 0.1 then
			root.AssemblyLinearVelocity = root.AssemblyLinearVelocity
				+ dir.Unit * (enemy.Def.Knockback * 0.45)
				+ Vector3.new(0, 5, 0)
		end
	end
end

local function findEntry(player)
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return nil
	end
	return { Player = player, Humanoid = humanoid, Root = root }
end

local function onMeleeStrike(enemy, target, damage)
	applyHit(target.Player, target.Humanoid, target.Root, damage, enemy, true)
end

local function onAreaStrike(enemy, center, radius, damage)
	for _, player in ipairs(Players:GetPlayers()) do
		local entry = findEntry(player)
		if entry then
			local flat = Vector3.new(entry.Root.Position.X - center.X, 0, entry.Root.Position.Z - center.Z)
			if flat.Magnitude <= radius then
				applyHit(player, entry.Humanoid, entry.Root, damage, enemy, false, center)
			end
		end
	end
end

local function onChargeStrike(enemy, target, damage, lunge)
	local part = enemy.Part
	if not part then
		return
	end
	local from = part.Position
	local to = Vector3.new(target.Root.Position.X, part.Position.Y, target.Root.Position.Z)
	local dir = (to - from)
	if
		not enemy.Controller:WithinArena(enemy, target.Root.Position)
		or not ZoneService.CanEngage(from, target.Root.Position)
	then
		return
	end
	if dir.Magnitude > 0.1 and not enemy.Controller:Move(enemy, from + dir.Unit * math.min(lunge, dir.Magnitude)) then
		return
	end
	applyHit(target.Player, target.Humanoid, target.Root, damage, enemy, false)
end

local function onMiss() end

-- "Sede de Sangue": quem mata rouba 5% da própria vida total.
local function killLifesteal(attacker)
	if not attacker or attacker.Parent ~= Players or not attacker:GetAttribute("KillLifesteal") then
		return
	end
	local character = attacker.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * 0.05)
	end
end

local function onDeath(enemy, attacker)
	for _, player in ipairs(Players:GetPlayers()) do
		ProgressionService.AwardWave(player)
	end
	-- Cartas de abate: acumula furia crescente e dispara o impero.
	if attacker and attacker.Parent == Players then
		local state = getState(attacker)
		state.rampage = (state.rampage or 0) + 1
		if attacker:GetAttribute("BerserkOnKill") then
			state.furyUntil = now() + 4
			attacker:SetAttribute("FuryDamageMul", 1.25)
			task.delay(4, function()
				if attacker.Parent ~= Players then
					return
				end
				if state.furyUntil and now() >= state.furyUntil - 0.1 then
					state.furyUntil = nil
					attacker:SetAttribute("FuryDamageMul", 1)
				end
			end)
		end
	end
	killLifesteal(attacker)
	if enemy.Type == "Boss" then
		broadcast("BossDefeated", { Name = enemy.Def.DisplayName })
	end
end

local function rewardRegionalBoss(enemy, attacker)
	if enemy.IsBoss and attacker and attacker.Parent == Players then
		ProgressionService.DefeatBoss(attacker, enemy.Type)
	end
	killLifesteal(attacker)
end

local resetTarotBonuses

local function cancelWave()
	if not runState.active then
		return
	end
	runState.active = false
	runState.waveIndex = 0
	runState.rewardOpen = false
	endArena()
	runState.tarot = nil
	enemyAI:Clear()
	local player = Players:GetPlayers()[1]
	if player then
		resetTarotBonuses(player)
		player:SetAttribute("RunHealthBonus", 0)
		player:SetAttribute("RunStaminaBonus", 0)
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.MaxHealth = P.MaxHealth + (player:GetAttribute("SkillHealthBonus") or 0)
		end
	end
	broadcast("RunLost")
end

local function onBossPhase(enemy)
	broadcast("BossPhase", { Phase = 2, Name = enemy.Def.DisplayName, Position = enemy.Part.Position })
end

local function onBossShockwave(enemy)
	local center = enemy.Part.Position
	for _, player in ipairs(Players:GetPlayers()) do
		local entry = findEntry(player)
		if entry then
			local flat = Vector3.new(entry.Root.Position.X - center.X, 0, entry.Root.Position.Z - center.Z)
			if flat.Magnitude <= 16 then
				applyHit(player, entry.Humanoid, entry.Root, enemy.Def.Damage * 1.4, enemy, false)
			end
		end
	end
	if enemy.Controller == enemyAI then
		broadcast("Shockwave", { Position = center })
	end
end

local callbacks = {
	OnMeleeStrike = onMeleeStrike,
	OnAreaStrike = onAreaStrike,
	OnChargeStrike = onChargeStrike,
	OnMiss = onMiss,
	OnDeath = onDeath,
	OnInvalidated = cancelWave,
	OnBossPhase = onBossPhase,
	OnBossShockwave = onBossShockwave,
}
enemyAI = EnemyAI.new(callbacks)
regionalAI = EnemyAI.new({
	OnMeleeStrike = onMeleeStrike,
	OnAreaStrike = onAreaStrike,
	OnChargeStrike = onChargeStrike,
	OnMiss = onMiss,
	OnDeath = rewardRegionalBoss,
	OnBossShockwave = onBossShockwave,
})
RegionalSpawns.Start(regionalAI)
HellService.Start()

------------------------------------------------------------------------------ ataques do jogador

local attackKinds = { Light = true, Heavy = true, Dash = true, Riposte = true }

AttackRequest.OnServerEvent:Connect(function(player, kind, facing, comboStep, chargeRatio)
	local state = getState(player)
	local entry = findEntry(player)
	if not entry or entry.Humanoid.Health <= 0 then
		return
	end
	if type(kind) ~= "string" or not attackKinds[kind] or typeof(facing) ~= "Vector3" then
		return
	end
	local facingLength = facing.Magnitude
	if facingLength ~= facingLength or facingLength == math.huge then
		return
	end
	local t = now()
	if t < state.attackReadyAt then
		return
	end

	-- Combo leve: o servidor mantem a propria sequencia e nao confia no indice do cliente.
	local step = 0
	if kind == "Light" then
		if not state.comboUntil or t > state.comboUntil then
			state.comboStep = 0
		end
		local expected = math.min((state.comboStep or 0) + 1, #P.Combo)
		step = math.clamp(tonumber(comboStep) or expected, 1, expected)
		state.comboStep = step
		state.comboUntil = t + 1.1
	elseif kind ~= "Riposte" then
		state.comboStep = 0
	end
	-- Carga do pesado: o cliente manda a fracao segurada, o servidor limita a 0..1.
	local charge = 0
	if kind == "Heavy" then
		charge = math.clamp(tonumber(chargeRatio) or 0, 0, 1)
	end

	local isRiposte = kind == "Riposte"
	if isRiposte and (t >= (player:GetAttribute("RiposteUntil") or 0) or state.riposteEnemy == nil) then
		return
	end
	local isDash = kind == "Dash"
	local def = isRiposte
			and {
				Damage = P.Parry.RiposteDamage,
				Range = P.Parry.RiposteRange,
				ArcDegrees = 120,
				Windup = 0.05,
				Active = 0.12,
				Recover = 0.2,
				Knockback = 8,
				Hitstop = 0.06,
				Stagger = 1.6,
			}
		or (kind == "Heavy" and P.Heavy or (isDash and P.Dash or (kind == "Light" and P.Combo[step] or P.Light)))

	-- Carga: mais dano, mais interrupcao e mais hit stop no golpe pesado.
	local chargeDamageMul = 1
	local chargeStaggerMul = 1
	local hitstop = def.Hitstop or 0.04
	if kind == "Heavy" and charge > 0 then
		local cfg = P.Charge
		chargeDamageMul = 1 + (cfg.DamageMulMax - 1) * charge
		chargeStaggerMul = 1 + (cfg.KnockbackMulMax - 1) * charge
		hitstop = math.min(P.HitstopMax, hitstop * (1 + (cfg.HitstopMulMax - 1) * charge))
	end

	local flatFacing = Vector3.new(facing.X, 0, facing.Z)
	if flatFacing.Magnitude < 0.01 then
		local look = entry.Root.CFrame.LookVector
		flatFacing = Vector3.new(look.X, 0, look.Z)
		if flatFacing.Magnitude < 0.01 then
			return
		end
	end
	flatFacing = flatFacing.Unit

	state.attackReadyAt = t + def.Windup + def.Active + def.Recover
	local position = entry.Root.Position
	if not ZoneService.CanHostileTraverse(position, position) then
		Feedback:FireClient(player, "AttackResult", { Kind = kind, Hits = 0 })
		return
	end
	local hitCount = 0
	local halfArc = math.cos(math.rad(def.ArcDegrees / 2))

	local enemies = enemyAI:GetLiving()
	for _, enemy in regionalAI:GetLiving() do
		table.insert(enemies, enemy)
	end
	for _, enemy in enemies do
		if enemy.Part and (not isRiposte or enemy.Id == state.riposteEnemy) then
			local delta = enemy.Part.Position - position
			local flat = Vector3.new(delta.X, 0, delta.Z)
			local dist = flat.Magnitude
			local reach = def.Range + enemy.Def.Radius
			if
				dist <= reach
				and (dist < 0.1 or flat.Unit:Dot(flatFacing) >= halfArc)
				and math.abs(delta.Y) <= 6
				and enemy.Controller:WithinArena(enemy, position)
				and ZoneService.CanEngage(position, enemy.Part.Position)
				and (not enemy.Def.Biome or EnemyAI.HasClearPath(position, enemy.Part.Position))
			then
				local damage = def.Damage * state.damageMul * (player:GetAttribute("SkillDamageMul") or 1) * chargeDamageMul
				if isDash then
					damage *= P.Dash.CritMul -- investida = acerto crítico
				end
				if isRiposte then
					damage = P.Parry.RiposteDamage * state.damageMul * (player:GetAttribute("SkillRiposteMul") or 1)
				end
				-- Bônus das cartas: multiplicador temporário da fúria e dano fixo da arma.
				damage = damage * (player:GetAttribute("FuryDamageMul") or 1)
					+ (player:GetAttribute("BonusDamage") or 0)
				-- Cartas expandidas: multiplicadores situacionais.
				local tarotMul = 1
				if kind == "Heavy" then
					tarotMul *= 1 + (player:GetAttribute("HeavyDamageMul") or 0)
				end
				if isDash then
					tarotMul *= 1 + (player:GetAttribute("DashDamageMul") or 0)
				end
				if isRiposte then
					tarotMul *= 1 + (player:GetAttribute("ParryDamageMul") or 0)
				end
				local enemyHp = enemy.Part:GetAttribute("HP")
				local enemyMax = enemy.Part:GetAttribute("MaxHP")
				if enemyHp and enemyMax and enemyMax > 0 and enemyHp / enemyMax <= 0.35 then
					tarotMul *= 1 + (player:GetAttribute("ExecutionBonus") or 0)
				end
				if state.opening then
					tarotMul *= 1 + (player:GetAttribute("OpeningBonus") or 0)
				end
				tarotMul *= 1 + (state.rampage or 0) * (player:GetAttribute("RampagePerKill") or 0)
				tarotMul *= 1 + math.min(state.combo or 0, 5) * (player:GetAttribute("ComboPerHit") or 0)
				if entry.Humanoid.Health / entry.Humanoid.MaxHealth < 0.4 then
					tarotMul *= 1 + (player:GetAttribute("LowHpDamage") or 0)
				end
				if math.random() < (player:GetAttribute("CritChance") or 0) then
					tarotMul *= 1 + (player:GetAttribute("CritMul") or 0.75)
				end
				damage *= tarotMul
				local stagger = isRiposte and 1.6 or def.Stagger
				if stagger then
					stagger *= chargeStaggerMul
				end
				if enemy.Controller:Damage(enemy, damage, flatFacing, stagger, player) then
					local lifesteal = player:GetAttribute("SkillLifesteal") or 0
					if lifesteal > 0 then
						entry.Humanoid.Health = math.min(entry.Humanoid.MaxHealth, entry.Humanoid.Health + lifesteal)
					end
					-- Efeitos de acerto: sequencia, abertura, cura e stamina.
					state.combo = math.min(5, (state.combo or 0) + 1)
					state.opening = false
					local hitSteal = player:GetAttribute("HitLifesteal") or 0
					if hitSteal > 0 and entry.Humanoid.Health > 0 then
						entry.Humanoid.Health = math.min(
							entry.Humanoid.MaxHealth,
							entry.Humanoid.Health + entry.Humanoid.MaxHealth * hitSteal
						)
					end
					local staminaOnHit = player:GetAttribute("StaminaOnHit") or 0
					if staminaOnHit > 0 then
						Feedback:FireClient(player, "StaminaGain", { Amount = staminaOnHit })
					end
					Feedback:FireClient(player, "Hit", {
						Position = enemy.Part.Position,
						Damage = damage,
						Heavy = kind == "Heavy" or isRiposte or isDash,
						Hitstop = hitstop,
					})
					hitCount += 1
				end
			end
		end
	end

	if isRiposte then
		player:SetAttribute("RiposteUntil", 0)
		state.riposteEnemy = nil
	end

	Feedback:FireClient(player, "AttackResult", { Kind = kind, Hits = hitCount })
end)

ParryRequest.OnServerEvent:Connect(function(player)
	local state = getState(player)
	local t = now()
	if t < state.parryReadyAt then
		return
	end
	local pom = P.Parry
	local window = pom.Window + (player:GetAttribute("SkillParryBonus") or 0)
	state.parryReadyAt = t + window + pom.Cooldown
	player:SetAttribute("ParryUntil", t + window)
	player:SetAttribute("ParryReadyAt", state.parryReadyAt)
	Feedback:FireClient(player, "ParryStarted", { Window = pom.Window })
end)

BlockRequest.OnServerEvent:Connect(function(player, blocking)
	player:SetAttribute("Blocking", blocking == true)
end)

RollRequest.OnServerEvent:Connect(function(player)
	local state = getState(player)
	local t = now()
	if t < state.rollReadyAt then
		return
	end
	state.rollReadyAt = t + PlayerConfig.Roll.Duration + PlayerConfig.Roll.Cooldown
	player:SetAttribute(
		"InvulnUntil",
		t + P.RollIframes + (player:GetAttribute("SkillRollBonus") or 0) + (player:GetAttribute("RollIframeBonus") or 0)
	)
end)

------------------------------------------------------------------------------ ondas e recompensas

-- Bônus das cartas que duram a run inteira. Zerados quando a run recomeça.
local TAROT_RUN_ATTRIBUTES = {
	"DamageResist",
	"HealAura",
	"HealAuraBonus",
	"KillLifesteal",
	"FuryOnHurt",
	"StaminaAura",
	"BonusDamage",
	"FuryDamageMul",
	"StaminaCostMul",
	"HeavyDamageMul",
	"CritChance",
	"CritMul",
	"ExecutionBonus",
	"OpeningBonus",
	"RampagePerKill",
	"ComboPerHit",
	"HitLifesteal",
	"FuryDurationBonus",
	"DashDamageMul",
	"ParryDamageMul",
	"StaminaOnHit",
	"LowHpDamage",
	"BerserkOnKill",
	"DodgeChance",
	"SecondWind",
	"ShieldMax",
	"Shield",
	"Thorns",
	"RegenHealth",
	"HealOnHurt",
	"InvulnBonus",
	"LastStandResist",
	"StaminaRegenMul",
	"RegenDelayBonus",
	"RunDrainMul",
	"ExhaustRecoverBonus",
	"RollIframeBonus",
	"AuraIntervalMul",
	"AuraRestoreBonus",
	"MoveSpeedMul",
}

function resetTarotBonuses(player)
	for _, name in ipairs(TAROT_RUN_ATTRIBUTES) do
		player:SetAttribute(name, nil)
	end
	local state = getState(player)
	state.furyUntil = nil
	state.combo = nil
	state.opening = nil
	state.rampage = nil
end

-- Sorteia uma opção da categoria. Alguns efeitos sorteiam um número na hora.
local function rollTarotOption(category)
	local option = category.Options[math.random(1, #category.Options)]
	local entry = {
		Id = option.Id,
		Name = option.Name,
		Description = option.Description,
		Details = option.Details,
		Effect = option.Effect,
		Category = category.Name,
		CategoryId = category.Id,
		Color = category.Color,
	}
	if option.Id == "FuryWeapon" then
		-- 4-6 (60%), 6-8 (30%), 8-10 (10%)
		local roll = math.random()
		local value
		if roll < 0.6 then
			value = math.random(4, 6)
		elseif roll < 0.9 then
			value = math.random(6, 8)
		else
			value = math.random(8, 10)
		end
		entry.Value = value
		entry.Description = string.format(option.Description, value)
	elseif option.Id == "StaminaMax" then
		local value = math.random(10, 45)
		entry.Value = value
		entry.Description = string.format(option.Description, value)
	end
	-- linhas de detalhe que dependem do valor sorteado
	if entry.Details then
		local details = table.create(#entry.Details)
		for index, detail in ipairs(entry.Details) do
			if entry.Value and string.find(detail, "%d", 1, true) then
				details[index] = string.format(detail, entry.Value)
			else
				details[index] = detail
			end
		end
		entry.Details = details
	end
	return entry
end

-- Efeitos declarativos das cartas (Effect no CombatConfig): soma, multiplica ou liga
-- um atributo do jogador. Os atributos sao lidos nos pontos de combate abaixo.
local function applyTarotEffect(player, humanoid, effect)
	local kind = effect.Kind
	if kind == "HealthPercent" then
		local bonus = math.floor(P.MaxHealth * (effect.Value or 0.10))
		player:SetAttribute("RunHealthBonus", (player:GetAttribute("RunHealthBonus") or 0) + bonus)
		if humanoid then
			humanoid.MaxHealth = P.MaxHealth
				+ (player:GetAttribute("RunHealthBonus") or 0)
				+ (player:GetAttribute("SkillHealthBonus") or 0)
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + bonus)
		end
	elseif kind == "StaminaMax" then
		player:SetAttribute("RunStaminaBonus", (player:GetAttribute("RunStaminaBonus") or 0) + (effect.Value or 10))
	elseif kind == "Resist" then
		player:SetAttribute("DamageResist", math.min(0.6, (player:GetAttribute("DamageResist") or 0) + (effect.Add or 0.10)))
	elseif effect.Attribute then
		local name = effect.Attribute
		if effect.Flag then
			player:SetAttribute(name, true)
			return
		end
		local current = player:GetAttribute(name)
		local value
		if effect.Mul then
			value = (current or 1) * effect.Mul
		else
			value = (current or 0) + (effect.Add or 0)
		end
		if effect.Max then
			value = math.min(effect.Max, value)
		end
		if effect.Min then
			value = math.max(effect.Min, value)
		end
		player:SetAttribute(name, value)
	end
end

local function applyTarotOption(player, option)
	local state = getState(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local id = option.Id

	if id == "FuryDamage" then
		state.damageMul *= 1.10
		player:SetAttribute("DamageMul", state.damageMul)
	elseif id == "FuryOnHurt" then
		player:SetAttribute("FuryOnHurt", true)
	elseif id == "FuryWeapon" then
		player:SetAttribute("BonusDamage", option.Value or 4)
	elseif id == "VigorHealth" then
		local bonus = math.floor(P.MaxHealth * 0.10)
		player:SetAttribute("RunHealthBonus", (player:GetAttribute("RunHealthBonus") or 0) + bonus)
		if humanoid then
			humanoid.MaxHealth = P.MaxHealth
				+ (player:GetAttribute("RunHealthBonus") or 0)
				+ (player:GetAttribute("SkillHealthBonus") or 0)
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + bonus)
		end
	elseif id == "VigorResist" then
		player:SetAttribute("DamageResist", math.min(0.6, (player:GetAttribute("DamageResist") or 0) + 0.12))
	elseif id == "VigorAura" then
		player:SetAttribute("HealAura", true)
	elseif id == "VigorLifesteal" then
		player:SetAttribute("KillLifesteal", true)
	elseif id == "StaminaMax" then
		player:SetAttribute("RunStaminaBonus", (player:GetAttribute("RunStaminaBonus") or 0) + (option.Value or 10))
	elseif id == "StaminaAura" then
		player:SetAttribute("StaminaAura", true)
	elseif id == "StaminaCost" then
		player:SetAttribute("StaminaCostMul", 0.75)
	elseif option.Effect then
		applyTarotEffect(player, humanoid, option.Effect)
	end
end

local function startWave(index)
	if Config.WavesEnabled == false then
		return
	end
	local wave = Config.Waves[index]
	if not wave then
		return
	end
	local arena = runState.arena or { Center = Config.Arena.Center, Radius = Config.Arena.Radius }
	local center = arena.Center
	local arenaRadius = arena.Radius
	if not ZoneService.CanPlaceLegacyArena(center, arenaRadius) then
		cancelWave()
		return
	end
	runState.waveIndex = index
	runState.rewardOpen = false
	-- Cartas por onda: abertura e escudo.
	local firstPlayer = Players:GetPlayers()[1]
	if firstPlayer then
		local state = getState(firstPlayer)
		state.opening = true
		local shieldMax = firstPlayer:GetAttribute("ShieldMax")
		if shieldMax then
			local humanoid = firstPlayer.Character and firstPlayer.Character:FindFirstChildOfClass("Humanoid")
			firstPlayer:SetAttribute("Shield", (humanoid and humanoid.MaxHealth or 100) * shieldMax)
		end
	end

	local count = #wave.Enemies
	for i, typeName in ipairs(wave.Enemies) do
		local angle = (i / count) * math.pi * 2 + math.random() * 0.6
		local radius = wave.IsBoss and 18 or Config.Arena.SpawnRing
		local pos = center + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
		if not enemyAI:Spawn(typeName, pos, arena) then
			cancelWave()
			return
		end
	end

	broadcast("WaveStarted", { Index = index, Total = #Config.Waves, Name = wave.Name, IsBoss = wave.IsBoss == true })
end

-- Abre as três cartas de taro (Fúria, Vigor, Fôlego). Sem escolha em Countdown
-- segundos, o servidor sorteia uma carta pelo jogador.
local function openTarot()
	local player = Players:GetPlayers()[1]
	if not player then
		return
	end
	runState.rewardOpen = true

	-- Aura Vital: cura no fim da onda, antes das cartas.
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and player:GetAttribute("HealAura") then
		local heal = 0.15 + (player:GetAttribute("HealAuraBonus") or 0)
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * heal)
		local root = character:FindFirstChild("HumanoidRootPart")
		Feedback:FireClient(player, "HealAura", { Position = root and root.Position or Vector3.zero })
	end

	local offered = {}
	for _, category in ipairs(Config.Tarot.Categories) do
		table.insert(offered, rollTarotOption(category))
	end

	local token = { Player = player, Options = offered }
	runState.tarot = token

	local function finish(index, auto)
		if runState.tarot ~= token then
			return
		end
		runState.tarot = nil
		local option = offered[index] or offered[1]
		if player.Parent == Players then
			applyTarotOption(player, option)
			ProgressionService.AwardWave(player)
		end
		broadcast("TarotResolved", {
			Index = index,
			Auto = auto,
			Name = option.Name,
			Category = option.Category,
			NextWave = Config.Tarot.NextWaveDelay or 3.5,
		})
		local waveIndex = runState.waveIndex
		task.delay(Config.Tarot.NextWaveDelay or 3.5, function()
			if runState.active and runState.waveIndex == waveIndex then
				startWave(waveIndex + 1)
			end
		end)
	end
	token.Finish = finish

	broadcast("TarotOpen", {
		Options = offered,
		Countdown = Config.Tarot.Countdown,
		Owner = player.UserId,
	})

	task.delay(Config.Tarot.Countdown, function()
		if runState.tarot == token then
			finish(math.random(1, #offered), true)
		end
	end)
end

TarotChoice.OnServerEvent:Connect(function(player, index)
	local token = runState.tarot
	if not token or token.Player ~= player then
		return
	end
	if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > #token.Options then
		return
	end
	token.Finish(index, false)
end)

local function startRun(center)
	enemyAI:Clear()
	runState.arena = { Center = center, Radius = Config.Arena.Radius }
	-- O encontro controlado libera o combate da onda dentro de zonas protegidas
	-- (a cidade inicial) enquanto ela durar.
	ZoneService.BeginEncounter("wave", center, Config.Arena.Radius)
	runState.active = true
	runState.waveIndex = 0
	startWave(1)
end

task.spawn(function()
	while true do
		task.wait(0.3)
		local center = arenaCenter()
		local firstPlayer = Players:GetPlayers()[1]
		local inMenu = firstPlayer ~= nil and firstPlayer:GetAttribute("InMenu") == true
		local eligible = center and ZoneService.CanPlaceLegacyArena(center, Config.Arena.Radius)
		if runState.active and (not eligible or (center - runState.arena.Center).Magnitude > runState.arena.Radius) then
			cancelWave()
		elseif Config.WavesEnabled ~= false and eligible and not inMenu and not runState.active and not runState.cooldown then
			startRun(center)
		end
		if runState.active and not runState.rewardOpen and runState.waveIndex > 0 then
			if #enemyAI:GetLiving() == 0 then
				local wave = Config.Waves[runState.waveIndex]
				if wave and wave.IsBoss then
					runState.active = false
					endArena()
					broadcast("RunWon")
					task.wait(6)
					local player = Players:GetPlayers()[1]
					if player then
						getState(player).damageMul = 1
						player:SetAttribute("RunHealthBonus", 0)
						player:SetAttribute("DamageMul", 1)
						player:SetAttribute("RunStaminaBonus", 0)
						resetTarotBonuses(player)
						player:LoadCharacter()
						task.wait(1)
					end
				else
					openTarot()
				end
			end
		end
	end
end)

------------------------------------------------------------------------------ ciclo de vida do jogador

local function onCharacter(player, character)
	local humanoid = character:WaitForChild("Humanoid")
	local state = getState(player)
	humanoid.MaxHealth = (player:GetAttribute("BaseMaxHealth") or P.MaxHealth)
		+ (player:GetAttribute("RunHealthBonus") or 0)
		+ (player:GetAttribute("SkillHealthBonus") or 0)
	humanoid.Health = humanoid.MaxHealth
	player:SetAttribute("DamageMul", state.damageMul)
	player:SetAttribute("Blocking", false)
	player:SetAttribute("ParryUntil", 0)
	player:SetAttribute("RiposteUntil", 0)
	player:SetAttribute("RiposteEnemy", nil)
	state.riposteEnemy = nil
	state.furyUntil = nil
	player:SetAttribute("FuryDamageMul", nil)
	player:SetAttribute("InvulnUntil", player:GetAttribute("InMenu") and math.huge or 0)

	if Config.WavesEnabled == false then
		return
	end

	humanoid.Died:Once(function()
		local root = character:FindFirstChild("HumanoidRootPart")
		local arena = runState.arena
		if not runState.active or not root or not arena or ZoneService.IsHell(root.Position) then
			return
		end
		if
			not ZoneService.CanEngage(arena.Center, root.Position)
			or (root.Position - arena.Center).Magnitude > arena.Radius + 6
		then
			return
		end
		broadcast("RunLost")
		runState.active = false
		endArena()
		enemyAI:Clear()
		runState.tarot = nil
		runState.cooldown = true
		task.delay(5, function()
			if player.Parent then
				local s = getState(player)
				s.damageMul = 1
				player:SetAttribute("RunHealthBonus", 0)
				player:SetAttribute("DamageMul", 1)
				player:SetAttribute("RunStaminaBonus", 0)
				resetTarotBonuses(player)
				if not Players.CharacterAutoLoads and player.Character == character then
					player:LoadCharacter()
				end
			end
			runState.cooldown = false
		end)
	end)
end

local function onPlayer(player)
	getState(player)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		onCharacter(player, player.Character)
	end
	-- "Regeneracao": cura continua enquanto a carta estiver ativa.
	task.spawn(function()
		while player.Parent == Players do
			task.wait(1)
			local regen = player:GetAttribute("RegenHealth")
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if regen and humanoid and humanoid.Health > 0 then
				humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + regen)
			end
		end
	end)
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayer(player)
end

Players.PlayerRemoving:Connect(function(player)
	playerStates[player] = nil
end)

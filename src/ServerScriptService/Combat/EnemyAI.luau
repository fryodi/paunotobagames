--[[
	EnemyAI - cria e controla os inimigos (Espectro, Carrasco e o boss Guardiao).
	O servidor manda: posicao, vida, estado e padroes de ataque. O cliente so desenha.
	Estados: Chase -> Windup (telegrafado) -> Strike -> Recover -> Chase, com Stagger e Dead no meio.
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.CombatConfig)
local ZoneService = require(ServerScriptService.World.ZoneService)

local EnemyAI = {}
EnemyAI.__index = EnemyAI

local nextId = 0

local function planar(v)
	return Vector3.new(v.X, 0, v.Z)
end

function EnemyAI.new(callbacks)
	local folder = workspace:FindFirstChild("Enemies")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Enemies"
		folder.Parent = workspace
	end

	local self = setmetatable({
		Folder = folder,
		Enemies = {},
		Callbacks = callbacks or {},
		Connection = nil,
	}, EnemyAI)

	self.Connection = RunService.Heartbeat:Connect(function(dt)
		self:Step(dt)
	end)
	return self
end

function EnemyAI:Spawn(typeName, position, arena)
	local def = Config.Enemies[typeName]
	if not def then
		return nil
	end

	local clearance = Vector3.new(def.Radius, def.Height / 2, def.Radius)
	local center = position + Vector3.new(0, clearance.Y, 0)
	if not ZoneService.CanSpawnHostile(center, arena ~= nil, clearance) then
		return nil
	end

	nextId += 1
	local part = Instance.new("Part")
	part.Name = typeName .. "_" .. nextId
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = clearance * 2
	part.CFrame = CFrame.new(center)
	part:SetAttribute("EnemyId", nextId)
	part:SetAttribute("EnemyType", typeName)
	part:SetAttribute("DisplayName", def.DisplayName)
	part:SetAttribute("HP", def.MaxHealth)
	part:SetAttribute("MaxHP", def.MaxHealth)
	part:SetAttribute("State", "Chase")
	part:SetAttribute("Phase", 1)
	part:SetAttribute("IsBoss", typeName == "Boss")
	part.Parent = self.Folder

	local enemy = {
		Id = nextId,
		Part = part,
		Type = typeName,
		Def = def,
		HP = def.MaxHealth,
		MaxHP = def.MaxHealth,
		State = "Chase",
		Timer = 0,
		Facing = Vector3.new(0, 0, 1),
		Phase = 1,
		Pattern = "Sweep",
		PatternCount = 0,
		Invulnerable = false,
		Dead = false,
		Home = position,
		Clearance = clearance,
		Arena = arena,
	}
	self.Enemies[nextId] = enemy
	return enemy
end

function EnemyAI:Move(enemy, position)
	local part = enemy.Part
	if not ZoneService.CanHostileTraverse(part.Position, position, enemy.Clearance) then
		return false
	end
	part.CFrame = CFrame.new(position, position + enemy.Facing)
	return true
end

function EnemyAI:GetEnemy(id)
	return self.Enemies[id]
end

function EnemyAI:GetLiving()
	local list = {}
	for _, enemy in pairs(self.Enemies) do
		if not enemy.Dead then
			table.insert(list, enemy)
		end
	end
	return list
end

function EnemyAI:Clear()
	for id, enemy in pairs(self.Enemies) do
		if enemy.Part then
			enemy.Part:Destroy()
		end
		self.Enemies[id] = nil
	end
end

function EnemyAI:Destroy()
	if self.Connection then
		self.Connection:Disconnect()
		self.Connection = nil
	end
	self:Clear()
end

local function getCharacters()
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid and root and humanoid.Health > 0 then
			table.insert(list, { Player = player, Humanoid = humanoid, Root = root })
		end
	end
	return list
end

function EnemyAI:FindTarget(enemy, characters)
	local best, bestDist = nil, math.huge
	local pos = enemy.Part.Position
	for _, entry in ipairs(characters or getCharacters()) do
		local dist = (planar(entry.Root.Position) - planar(pos)).Magnitude
		if
			dist < bestDist
			and dist <= enemy.Def.AggroRange
			and ZoneService.CanHostileTraverse(pos, entry.Root.Position)
		then
			best, bestDist = entry, dist
		end
	end
	return best
end

function EnemyAI:SetState(enemy, state, timer)
	enemy.State = state
	enemy.Timer = timer or 0
	enemy.Part:SetAttribute("State", state)
	enemy.Part:SetAttribute("Telegraph", state == "Windup")
end

function EnemyAI:StartWindup(enemy, target)
	local def = enemy.Def
	local phaseMul = enemy.Phase == 2 and (def.Phase2WindupMul or 1) or 1

	if enemy.Type == "Boss" then
		enemy.PatternCount += 1
		local patterns = { "Sweep", "Slam", "Sweep" }
		if enemy.Phase == 2 then
			patterns = { "Sweep", "Slam", "Charge", "Slam" }
		end
		enemy.Pattern = patterns[(enemy.PatternCount - 1) % #patterns + 1]
		enemy.Part:SetAttribute("Pattern", enemy.Pattern)
		if enemy.Pattern == "Slam" then
			enemy.Part:SetAttribute("SlamCenter", target.Root.Position)
		end
	end

	self:SetState(enemy, "Windup", def.Windup * phaseMul)
end

function EnemyAI:ResolveStrike(enemy, target)
	local def = enemy.Def
	local part = enemy.Part
	local center = part.Position
	if not ZoneService.CanHostileTraverse(center, center, enemy.Clearance) then
		self.Callbacks.OnMiss(enemy)
		return
	end

	if enemy.Type == "Boss" then
		if enemy.Pattern == "Slam" then
			local slamCenter = part:GetAttribute("SlamCenter") or (target and target.Root.Position)
			if slamCenter then
				self.Callbacks.OnAreaStrike(enemy, slamCenter, 9, def.Damage * 1.1)
				return
			end
		elseif enemy.Pattern == "Charge" and target then
			self.Callbacks.OnChargeStrike(enemy, target, def.Damage * 1.2)
			return
		end
	end

	if target then
		local toTarget = planar(target.Root.Position - center)
		local dist = toTarget.Magnitude
		local inRange = dist <= def.Range + 1.2
		local inFront = dist < 0.01 or toTarget.Unit:Dot(enemy.Facing) > 0.2
		if inRange and inFront then
			self.Callbacks.OnMeleeStrike(enemy, target, def.Damage)
			return
		end
	end
	self.Callbacks.OnMiss(enemy)
end

function EnemyAI:Damage(enemy, amount, knockbackDir, staggerTime)
	if enemy.Dead or not ZoneService.CanHostileTraverse(enemy.Part.Position, enemy.Part.Position) then
		return false
	end
	if enemy.Invulnerable then
		return false
	end

	enemy.HP = math.max(0, enemy.HP - amount)
	enemy.Part:SetAttribute("HP", enemy.HP)

	if enemy.HP <= 0 then
		enemy.Dead = true
		self:SetState(enemy, "Dead", 0)
		enemy.Part:SetAttribute("Telegraph", false)
		if self.Callbacks.OnDeath then
			self.Callbacks.OnDeath(enemy)
		end
		task.delay(1.2, function()
			if enemy.Part then
				enemy.Part:Destroy()
				enemy.Part = nil
			end
			self.Enemies[enemy.Id] = nil
		end)
		return true
	end

	if enemy.Type == "Boss" and enemy.Phase == 1 and enemy.HP <= enemy.MaxHP * (enemy.Def.Phase2At or 0) then
		enemy.Phase = 2
		enemy.Part:SetAttribute("Phase", 2)
		enemy.Invulnerable = true
		self:SetState(enemy, "PhaseTransition", 1.6)
		if self.Callbacks.OnBossPhase then
			self.Callbacks.OnBossPhase(enemy)
		end
	elseif staggerTime and staggerTime > 0 then
		self:SetState(enemy, "Stagger", staggerTime)
		enemy.Timer = math.max(enemy.Timer, staggerTime)
	end

	if knockbackDir and knockbackDir.Magnitude > 0.01 then
		local pos = enemy.Part.Position + knockbackDir.Unit * 1.2
		self:Move(enemy, pos)
	end
	return true
end

function EnemyAI:Step(dt)
	if dt <= 0 then
		return
	end

	local characters = next(self.Enemies) and getCharacters() or {}
	for _, enemy in pairs(self.Enemies) do
		local part = enemy.Part
		if part and not enemy.Dead then
			if not ZoneService.CanHostileTraverse(part.Position, part.Position, enemy.Clearance) then
				local home = enemy.Home + Vector3.new(0, enemy.Clearance.Y, 0)
				if ZoneService.CanSpawnHostile(home, enemy.Arena ~= nil, enemy.Clearance) then
					part.CFrame = CFrame.new(home, home + enemy.Facing)
					enemy.Invulnerable = false
					self:SetState(enemy, "Chase", 0)
				else
					part:Destroy()
					enemy.Part = nil
					self.Enemies[enemy.Id] = nil
					if self.Callbacks.OnInvalidated then
						self.Callbacks.OnInvalidated(enemy)
					end
					return
				end
			end
			local def = enemy.Def
			local target = self:FindTarget(enemy, characters)
			local pos = planar(part.Position)

			if target then
				local toTarget = planar(target.Root.Position - part.Position)
				if toTarget.Magnitude > 0.05 then
					enemy.Facing = toTarget.Unit
					part:SetAttribute("Facing", enemy.Facing)
				end
			end

			local speedMul = enemy.Phase == 2 and (def.Phase2SpeedMul or 1) or 1
			local state = enemy.State

			if state == "Chase" then
				if target then
					local dist = (planar(target.Root.Position) - pos).Magnitude
					if dist <= def.Range * 0.9 then
						self:StartWindup(enemy, target)
					else
						local step = math.min(def.Speed * speedMul * dt, dist - def.Range * 0.5)
						if step > 0 then
							local newPos = pos + enemy.Facing * step
							local center = enemy.Arena and enemy.Arena.Center or enemy.Home
							local limit = enemy.Arena and enemy.Arena.Radius or def.AggroRange
							local fromCenter = planar(newPos - center)
							if fromCenter.Magnitude > limit then
								newPos = center + fromCenter.Unit * limit
							end
							self:Move(enemy, Vector3.new(newPos.X, part.Position.Y, newPos.Z))
						end
					end
				else
					-- volta para casa devagar
					local homeDelta = planar(enemy.Home - pos)
					if homeDelta.Magnitude > 1 then
						local newPos = pos + homeDelta.Unit * math.min(def.Speed * 0.4 * dt, homeDelta.Magnitude)
						self:Move(enemy, Vector3.new(newPos.X, part.Position.Y, newPos.Z))
					end
				end
			elseif state == "Windup" then
				enemy.Timer -= dt
				if target then
					local toTarget = planar(target.Root.Position - part.Position)
					if toTarget.Magnitude > 0.05 then
						enemy.Facing = toTarget.Unit
						part:SetAttribute("Facing", enemy.Facing)
					end
				end
				if enemy.Timer <= 0 then
					self:SetState(enemy, "Strike", def.Active)
					self:ResolveStrike(enemy, target)
				end
			elseif state == "Strike" then
				enemy.Timer -= dt
				if enemy.Timer <= 0 then
					self:SetState(enemy, "Recover", def.Recover)
				end
			elseif state == "Recover" or state == "Stagger" then
				enemy.Timer -= dt
				if enemy.Timer <= 0 then
					self:SetState(enemy, "Chase", 0)
				end
			elseif state == "PhaseTransition" then
				enemy.Timer -= dt
				if enemy.Timer <= 0 then
					enemy.Invulnerable = false
					self:SetState(enemy, "Chase", 0)
					if self.Callbacks.OnBossShockwave then
						self.Callbacks.OnBossShockwave(enemy)
					end
				end
			end
		end
	end
end

return EnemyAI

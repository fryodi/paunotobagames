--[[
	CombatController - le os inputs de combate (Attack/Heavy/Parry/Block), preve o tempo das
	animacoes localmente e pede a acao ao servidor. O servidor decide se acertou.
	O rolamento continua no PlayerController; aqui so avisamos o servidor quando ele comeca
	(para os i-frames valerem no servidor, que e a autoridade do dano).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local CombatController = {}
CombatController.__index = CombatController

-- Tempos do riposte no cliente, iguais aos do servidor (Parry não define Windup/Active/Recover).
local RIPOSTE_TIMING = { Windup = 0.05, Active = 0.12, Recover = 0.20 }

local FACING_VECTORS = {
	Down = Vector3.new(0, 0, 1),
	Up = Vector3.new(0, 0, -1),
	Left = Vector3.new(-1, 0, 0),
	Right = Vector3.new(1, 0, 0),
}

function CombatController.new(config, inputContext, stamina)
	local remotes = ReplicatedStorage:WaitForChild("Combat"):WaitForChild("Remotes")
	local self = setmetatable({
		Config = config,
		Stamina = stamina,
		Player = Players.LocalPlayer,
		Remotes = {
			Attack = remotes:WaitForChild("AttackRequest"),
			Parry = remotes:WaitForChild("ParryRequest"),
			Block = remotes:WaitForChild("BlockRequest"),
			Roll = remotes:WaitForChild("RollRequest"),
		},
		AttackAction = inputContext:WaitForChild("Attack"),
		HeavyAction = inputContext:WaitForChild("Heavy"),
		ParryAction = inputContext:WaitForChild("Parry"),
		BlockAction = inputContext:WaitForChild("Block"),
		Phase = "Idle",
		PhaseTime = 0,
		AttackKind = nil,
		Cooldown = 0,
		ParryCooldown = 0,
		Blocking = false,
		WasRolling = false,
		OnAttack = nil,
		OnParry = nil,
		OnAttackActive = nil,
		OnDash = nil,
		Armed = false,
	}, CombatController)

	self._attackWasDown = false
	self._heavyWasDown = false
	self._parryWasDown = false
	self._mouseAttack = false
	self._mouseHeavy = false

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			self._mouseAttack = true
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			self._mouseHeavy = true
		end
	end)

	return self
end

function CombatController:SetArmed(armed)
	self.Armed = armed == true
end

function CombatController:GetFacingVector(state)
	if state and state.AttackFacing then
		return state.AttackFacing
	end
	local facing = state and state.Facing or "Down"
	return FACING_VECTORS[facing] or FACING_VECTORS.Down
end

function CombatController:IsBusy()
	return self.Phase ~= "Idle"
end

function CombatController:_startAttack(kind)
	if self:IsBusy() or self.Cooldown > 0 then
		return false
	end

	local p = self.Config.Player
	local def = kind == "Heavy" and p.Heavy or (kind == "Dash" and p.Dash) or p.Light
	if not self.Stamina:TrySpend(def.Stamina) then
		return false
	end

	self.Phase = "Windup"
	self.PhaseTime = 0
	self.AttackKind = kind
	self.Cooldown = def.Windup + def.Active + def.Recover + def.Cooldown
	self.Remotes.Attack:FireServer(kind, self:GetFacingVector(self.LastState))
	if self.OnAttack then
		self.OnAttack(kind)
	end
	return true
end

function CombatController:_tryRiposte()
	local untilValue = self.Player:GetAttribute("RiposteUntil") or 0
	if workspace:GetServerTimeNow() < untilValue then
		self.Remotes.Attack:FireServer("Riposte", self:GetFacingVector(self.LastState))
		self.Phase = "Windup"
		self.PhaseTime = 0
		self.AttackKind = "Riposte"
		self.Cooldown = 0.35
		if self.OnAttack then
			self.OnAttack("Riposte")
		end
		return true
	end
	return false
end

function CombatController:_tryParry()
	if self.Player:GetAttribute("NearHorse") then
		-- perto do cavalo o F e o botao de montar: o parry fica desligado
		return false
	end
	if self.ParryCooldown > 0 then
		return false
	end
	local p = self.Config.Player.Parry
	if not self.Stamina:TrySpend(p.Stamina) then
		return false
	end
	self.ParryCooldown = p.Window + p.Cooldown
	self.Remotes.Parry:FireServer()
	if self.OnParry then
		self.OnParry()
	end
	return true
end

-- state: o estado devolvido por PlayerController:Update (Facing, Rolling...).
function CombatController:Update(dt, state)
	self.LastState = state

	if self.Cooldown > 0 then
		self.Cooldown = math.max(0, self.Cooldown - dt)
	end
	if self.ParryCooldown > 0 then
		self.ParryCooldown = math.max(0, self.ParryCooldown - dt)
	end

	-- fases locais do ataque (so para efeito visual)
	if self.Phase ~= "Idle" then
		self.PhaseTime += dt
		local p = self.Config.Player
		local def = self.AttackKind == "Heavy" and p.Heavy
			or (self.AttackKind == "Dash" and p.Dash)
			or (self.AttackKind == "Riposte" and RIPOSTE_TIMING or p.Light)
		if self.Phase == "Windup" and self.PhaseTime >= def.Windup then
			self.Phase = "Active"
			self.PhaseTime = 0
			if self.OnAttackActive then
				self.OnAttackActive(self.AttackKind, state)
			end
		elseif self.Phase == "Active" and self.PhaseTime >= def.Active then
			self.Phase = "Recover"
			self.PhaseTime = 0
		elseif self.Phase == "Recover" and self.PhaseTime >= def.Recover then
			self.Phase = "Idle"
			self.AttackKind = nil
		end
	end

	-- rolamento comecou: avisa o servidor para abrir a janela de i-frames
	local rolling = state ~= nil and state.Rolling == true
	if rolling and not self.WasRolling then
		self.Remotes.Roll:FireServer()
	end
	self.WasRolling = rolling

	local attackDown = self.AttackAction:GetState() == true or self._mouseAttack
	self._mouseAttack = false
	local heavyDown = self.HeavyAction:GetState() == true or self._mouseHeavy
	self._mouseHeavy = false
	local parryDown = self.ParryAction:GetState() == true

	if attackDown and not self._attackWasDown then
		if not self:_tryRiposte() then
			self:_startAttack("Light")
		end
	end
	if heavyDown and not self._heavyWasDown then
		-- correndo com a espada: botão direito vira investida (dash + crítico)
		if self.Armed and state and state.Running and self:_startAttack("Dash") then
			if self.OnDash then
				self.OnDash()
			end
		elseif not self:_tryRiposte() then
			self:_startAttack("Heavy")
		end
	end
	if parryDown and not self._parryWasDown then
		self:_tryParry()
	end
	self._attackWasDown = attackDown
	self._heavyWasDown = heavyDown
	self._parryWasDown = parryDown

	local blocking = self.BlockAction:GetState() == true
	if blocking ~= self.Blocking then
		self.Blocking = blocking
		self.Remotes.Block:FireServer(blocking)
	end

	return {
		Phase = self.Phase,
		AttackKind = self.AttackKind,
		ParryCooldown = self.ParryCooldown,
		Blocking = self.Blocking,
	}
end

return CombatController

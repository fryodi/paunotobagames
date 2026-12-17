--[[
	CombatController - maquina de estados do combate do jogador.

	Acoes: Light (combo de 3 golpes), HeavyCharge -> Heavy, Dash, Riposte, Parry, Block.
	Cada acao tem Windup/Active/Recover proprios (CombatConfig); o servidor recebe o
	pedido no inicio e resolve o dano na janela ativa (task.delay do Windup).

	Regras:
	  • uma acao por vez: dois ataques nunca rodam juntos;
	  • buffer de 0,30 s para emendar o proximo golpe do combo;
	  • o buffer NAO ignora a recuperacao: o golpe seguinte so entra depois de 35%
	    da recuperacao do anterior;
	  • pesado: segura para carregar, solta para executar (carga aumenta dano/impacto);
	  • o rolamento continua no PlayerController; aqui so avisamos o servidor.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local CombatController = {}
CombatController.__index = CombatController

-- Tempos do riposte no cliente, iguais aos do servidor (Parry não define Windup/Active/Recover).
local RIPOSTE_TIMING = { Windup = 0.05, Active = 0.12, Recover = 0.20, Damage = 45, Range = 5.5 }

local FACING_VECTORS = {
	Down = Vector3.new(0, 0, 1),
	Up = Vector3.new(0, 0, -1),
	Left = Vector3.new(-1, 0, 0),
	Right = Vector3.new(1, 0, 0),
	UpRight = Vector3.new(1, 0, -1).Unit,
	UpLeft = Vector3.new(-1, 0, -1).Unit,
	DownRight = Vector3.new(1, 0, 1).Unit,
	DownLeft = Vector3.new(-1, 0, 1).Unit,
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
		-- Estado da acao atual
		Action = "Idle", -- Idle | Light | HeavyCharge | Heavy | Riposte
		Phase = "Idle", -- Idle | Charge | Windup | Active | Recover
		PhaseTime = 0,
		AttackKind = nil,
		CurrentDef = nil,
		CurrentAnimation = nil,
		CurrentArmedAnimation = nil,
		ComboStep = 0,
		ComboBuffered = nil,
		BufferTime = 0,
		ChargeTime = 0,
		Cooldown = 0,
		ParryCooldown = 0,
		Blocking = false,
		WasRolling = false,
		Armed = false,
		OnAttack = nil,
		OnParry = nil,
		OnAttackActive = nil,
		OnDash = nil,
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
	return self.Action ~= "Idle"
end

-- Entra numa acao com sua definicao e animacoes proprias.
function CombatController:_beginAction(action, def, animation, armedAnimation, kind)
	self.Action = action
	self.Phase = "Windup"
	self.PhaseTime = 0
	self.AttackKind = kind
	self.CurrentDef = def
	self.CurrentAnimation = animation
	self.CurrentArmedAnimation = armedAnimation
	self.ComboBuffered = nil
	self.BufferTime = 0
end

function CombatController:_finishAction()
	self.Action = "Idle"
	self.Phase = "Idle"
	self.PhaseTime = 0
	self.AttackKind = nil
	self.CurrentDef = nil
	self.CurrentAnimation = nil
	self.CurrentArmedAnimation = nil
	self.ComboStep = 0
	self.ChargeTime = 0
end

function CombatController:_startCombo(step)
	local def = self.Config.Player.Combo[step]
	if not def then
		return false
	end
	if not self.Stamina:TrySpend(def.Stamina) then
		return false
	end
	self.ComboStep = step
	self:_beginAction("Light", def, def.Animation, def.ArmedAnimation, "Light")
	self.Remotes.Attack:FireServer("Light", self:GetFacingVector(self.LastState), step)
	if self.OnAttack then
		self.OnAttack("Light")
	end
	return true
end

function CombatController:_startHeavy(chargeRatio)
	local def = self.Config.Player.Heavy
	if not self.Stamina:TrySpend(def.Stamina) then
		return false
	end
	self:_beginAction("Heavy", def, "AttackHeavy", "AttackSwordHeavy", "Heavy")
	self.ChargeRatio = chargeRatio
	self.Remotes.Attack:FireServer("Heavy", self:GetFacingVector(self.LastState), 0, chargeRatio)
	if self.OnAttack then
		self.OnAttack("Heavy")
	end
	return true
end

function CombatController:_tryRiposte()
	local untilValue = self.Player:GetAttribute("RiposteUntil") or 0
	if workspace:GetServerTimeNow() < untilValue then
		self.Remotes.Attack:FireServer("Riposte", self:GetFacingVector(self.LastState))
		self:_beginAction("Riposte", RIPOSTE_TIMING, "Attack", "AttackSword", "Riposte")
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

-- Apertou o ataque leve: inicia o combo ou guarda o proximo golpe no buffer.
function CombatController:_onAttackPressed()
	if self.Action == "Idle" then
		if not self:_tryRiposte() then
			self:_startCombo(1)
		end
	elseif self.Action == "Light" and self.ComboStep < #self.Config.Player.Combo then
		-- buffer: registra o proximo golpe; ele so entra depois da recuperacao
		self.ComboBuffered = self.ComboStep + 1
		self.BufferTime = self.Config.Player.ComboBuffer
	end
end

function CombatController:_onHeavyPressed(state)
	if self.Action ~= "Idle" then
		return
	end
	-- correndo com a espada: botao direito vira investida (dash + critico)
	if self.Armed and state and state.Running then
		if self:_tryRiposte() then
			return
		end
		local def = self.Config.Player.Dash
		if self.Stamina:TrySpend(def.Stamina) then
			self:_beginAction("Dash", def, "Attack", "AttackSwordDash", "Dash")
			self.Remotes.Attack:FireServer("Dash", self:GetFacingVector(state))
			if self.OnAttack then
				self.OnAttack("Dash")
			end
			if self.OnDash then
				self.OnDash()
			end
			return
		end
	end
	self.Action = "HeavyCharge"
	self.Phase = "Charge"
	self.PhaseTime = 0
	self.ChargeTime = 0
	self.CurrentAnimation = "HeavyCharge"
	self.CurrentArmedAnimation = "AttackSwordCharge"
end

function CombatController:_onHeavyReleased()
	if self.Action ~= "HeavyCharge" then
		return
	end
	local charge = self.Config.Player.Charge
	local span = math.max(0.01, charge.MaxTime - charge.MinTime)
	local ratio = math.clamp((self.ChargeTime - charge.MinTime) / span, 0, 1)
	self:_startHeavy(ratio)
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
	if self.BufferTime > 0 then
		self.BufferTime = math.max(0, self.BufferTime - dt)
		if self.BufferTime == 0 then
			self.ComboBuffered = nil
		end
	end

	-- Avanca a acao atual
	if self.Action == "Light" or self.Action == "Heavy" or self.Action == "Riposte" then
		self.PhaseTime += dt
		local def = self.CurrentDef
		if self.Phase == "Windup" and self.PhaseTime >= def.Windup then
			self.Phase = "Active"
			self.PhaseTime = 0
			if self.OnAttackActive then
				self.OnAttackActive(self.AttackKind, state)
			end
		elseif self.Phase == "Active" and self.PhaseTime >= def.Active then
			self.Phase = "Recover"
			self.PhaseTime = 0
		elseif self.Phase == "Recover" then
			-- emenda o proximo golpe do combo so depois de 35% da recuperacao
			if self.ComboBuffered then
				if self.PhaseTime >= def.Recover * 0.35 and self:_startCombo(self.ComboBuffered) then
					-- continuou o combo
				end
			elseif self.PhaseTime >= def.Recover then
				self:_finishAction()
			end
		end
	elseif self.Action == "HeavyCharge" then
		self.ChargeTime += dt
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
		self:_onAttackPressed()
	end
	if heavyDown and not self._heavyWasDown then
		self:_onHeavyPressed(state)
	elseif not heavyDown and self._heavyWasDown then
		self:_onHeavyReleased()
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

	local chargeRatio = 0
	if self.Action == "HeavyCharge" then
		local charge = self.Config.Player.Charge
		local span = math.max(0.01, charge.MaxTime - charge.MinTime)
		chargeRatio = math.clamp((self.ChargeTime - charge.MinTime) / span, 0, 1)
	end

	return {
		Phase = self.Phase,
		Action = self.Action,
		AttackKind = self.AttackKind,
		Animation = self.CurrentAnimation,
		ArmedAnimation = self.CurrentArmedAnimation,
		ComboStep = self.ComboStep,
		Charge = chargeRatio,
		ParryCooldown = self.ParryCooldown,
		Blocking = self.Blocking,
	}
end

return CombatController

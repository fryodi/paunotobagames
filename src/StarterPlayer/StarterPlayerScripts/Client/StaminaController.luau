--[[
	StaminaController — regras da stamina do jogador local.

	• Máximo vem do servidor (atributo "MaxStamina"); começa cheia.
	• Só gasta ao CORRER DE VERDADE: shift segurado + input de movimento + o personagem realmente se
	  deslocando. Shift parado (ou batendo numa parede) NÃO gasta e NÃO atrasa a recuperação.
	• Recupera após RegenDelay sem gastar; nunca durante corrida ou rolamento.
	• Ao zerar fica "exausto": só volta a correr ao recuperar ExhaustRecoverFraction do máximo.
	• O rolamento gasta um valor fixo e exige ter pelo menos esse valor.
]]

local StaminaController = {}
StaminaController.__index = StaminaController

function StaminaController.new(config, player)
	return setmetatable({
		Config = config.Stamina,
		Player = player,
		Max = 0,
		Current = 0,
		Exhausted = false,
		Ready = false,
		_sinceSpend = math.huge,
	}, StaminaController)
end

function StaminaController:_syncMax()
	local max = self.Player:GetAttribute("MaxStamina")
	if type(max) ~= "number" or max == self.Max then
		return
	end
	if not self.Ready then
		self.Ready = true
		self.Current = max
	else
		self.Current = math.min(self.Current, max)
	end
	self.Max = max
end

-- wantsRun: shift segurado com input de movimento | moving: está de fato se deslocando | rolling: em rolamento
-- Retorna true se o personagem pode (e está) correndo neste frame.
function StaminaController:Update(dt, wantsRun, moving, rolling)
	self:_syncMax()
	if not self.Ready then
		return false
	end

	local cfg = self.Config
	local running = wantsRun and moving and not rolling and not self.Exhausted and self.Current > 0

	if running then
		self.Current = math.max(0, self.Current - cfg.RunDrainPerSecond * dt)
		self._sinceSpend = 0
		if self.Current <= 0 then
			self.Exhausted = true
		end
	elseif not rolling then
		self._sinceSpend += dt
		if self._sinceSpend >= cfg.RegenDelay then
			self.Current = math.min(self.Max, self.Current + cfg.RegenPerSecond * dt)
		end
	end

	if self.Exhausted and self.Current >= self.Max * cfg.ExhaustRecoverFraction then
		self.Exhausted = false
	end

	return running
end

function StaminaController:CanSpend(amount)
	return self.Ready and self.Current >= amount
end

function StaminaController:TrySpend(amount)
	if not self:CanSpend(amount) then
		return false
	end
	self.Current -= amount
	self._sinceSpend = 0
	if self.Current <= 0 then
		self.Exhausted = true
	end
	return true
end

return StaminaController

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

local Workspace = game:GetService("Workspace")

-- Carta "Eco de Fôlego": a cada 15 s deixa uma aura no último lugar do jogador.
-- Tocar na aura devolve 30 de stamina.
local AURA_INTERVAL = 15
local AURA_RADIUS = 3.5
local AURA_RESTORE = 30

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

function StaminaController:_clearAura()
	if self._auraPart then
		self._auraPart:Destroy()
		self._auraPart = nil
	end
end

function StaminaController:_placeAura(root)
	self:_clearAura()
	local part = Instance.new("Part")
	part.Name = "StaminaAura"
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(2.2, 2.2, 2.2)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(120, 200, 255)
	part.Transparency = 0.35
	part.Position = root.Position

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(130, 200, 255)
	light.Range = 8
	light.Brightness = 1.6
	light.Parent = part

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(90, 18)
	gui.StudsOffset = Vector3.new(0, 1.6, 0)
	gui.AlwaysOnTop = true
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.Arcade
	label.TextSize = 12
	label.TextColor3 = Color3.fromRGB(190, 230, 255)
	label.TextStrokeTransparency = 0.3
	label.Text = "+30 fôlego"
	label.Parent = gui

	part.Parent = Workspace
	self._auraPart = part
end

function StaminaController:_updateAura(dt)
	if self.Player:GetAttribute("StaminaAura") ~= true then
		if self._auraPart then
			self:_clearAura()
		end
		self._auraTimer = nil
		return
	end
	local character = self.Player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local interval = AURA_INTERVAL * (self.Player:GetAttribute("AuraIntervalMul") or 1)
	local restore = AURA_RESTORE + (self.Player:GetAttribute("AuraRestoreBonus") or 0)
	self._auraTimer = (self._auraTimer or 0) + dt
	if self._auraTimer >= interval then
		self._auraTimer = 0
		self:_placeAura(root)
	elseif self._auraPart then
		local pulse = 0.5 + 0.5 * math.sin(os.clock() * 5)
		self._auraPart.Transparency = 0.3 + pulse * 0.25
		if (root.Position - self._auraPart.Position).Magnitude <= AURA_RADIUS then
			self.Current = math.min(self.Max, self.Current + restore)
			self:_clearAura()
		end
	end
end

-- wantsRun: shift segurado com input de movimento | moving: está de fato se deslocando | rolling: em rolamento
-- Retorna true se o personagem pode (e está) correndo neste frame.
function StaminaController:Update(dt, wantsRun, moving, rolling)
	self:_syncMax()
	if not self.Ready then
		return false
	end

	local cfg = self.Config
	local costMul = self.Player:GetAttribute("StaminaCostMul") or 1
	local drainMul = self.Player:GetAttribute("RunDrainMul") or 1
	local regenMul = self.Player:GetAttribute("StaminaRegenMul") or 1
	local delayBonus = self.Player:GetAttribute("RegenDelayBonus") or 0
	local running = wantsRun and moving and not rolling and not self.Exhausted and self.Current > 0

	if running then
		self.Current = math.max(0, self.Current - cfg.RunDrainPerSecond * costMul * drainMul * dt)
		self._sinceSpend = 0
		if self.Current <= 0 then
			self.Exhausted = true
		end
	elseif not rolling then
		self._sinceSpend += dt
		if self._sinceSpend >= math.max(0.2, cfg.RegenDelay - delayBonus) then
			self.Current = math.min(self.Max, self.Current + cfg.RegenPerSecond * regenMul * dt)
		end
	end

	local recover = cfg.ExhaustRecoverFraction + (self.Player:GetAttribute("ExhaustRecoverBonus") or 0)
	if self.Exhausted and self.Current >= self.Max * recover then
		self.Exhausted = false
	end

	self:_updateAura(dt)
	return running
end

function StaminaController:CanSpend(amount)
	return self.Ready and self.Current >= amount
end

function StaminaController:TrySpend(amount)
	-- Carta "Passo Leve": tudo que gasta stamina passa por aqui (ataque, investida, rolamento).
	local cost = amount * (self.Player:GetAttribute("StaminaCostMul") or 1)
	if not self:CanSpend(cost) then
		return false
	end
	self.Current -= cost
	self._sinceSpend = 0
	if self.Current <= 0 then
		self.Exhausted = true
	end
	return true
end

return StaminaController

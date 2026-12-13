--[[
	CombatHud - interface de combate: vida do jogador, barra do boss (com fase),
	banner de sala, aviso de parry, telas de morte/vitoria e botoes de toque no celular.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local CombatHud = {}
CombatHud.__index = CombatHud

local FONT = Enum.Font.Arcade
local BORDER = Color3.fromRGB(26, 18, 26)
local PANEL = Color3.fromRGB(32, 24, 34)
local HP = Color3.fromRGB(200, 50, 55)
local HP_BACK = Color3.fromRGB(70, 24, 30)
local GOLD = Color3.fromRGB(230, 200, 120)

function CombatHud.new()
	local self = setmetatable({ BossPart = nil, BossLabel = nil, BossFill = nil, BossPhase = nil, Overlay = nil }, CombatHud)

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "CombatHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 4

	-- vida do jogador (canto superior esquerdo)
	local hpFrame = Instance.new("Frame")
	hpFrame.Position = UDim2.fromOffset(20, 20)
	hpFrame.Size = UDim2.fromOffset(300, 26)
	hpFrame.BackgroundColor3 = BORDER
	hpFrame.BorderSizePixel = 0
	hpFrame.Parent = gui

	local hpBack = Instance.new("Frame")
	hpBack.Position = UDim2.fromOffset(3, 3)
	hpBack.Size = UDim2.new(1, -6, 1, -6)
	hpBack.BackgroundColor3 = HP_BACK
	hpBack.BorderSizePixel = 0
	hpBack.Parent = hpFrame

	local hpFill = Instance.new("Frame")
	hpFill.Size = UDim2.fromScale(1, 1)
	hpFill.BackgroundColor3 = HP
	hpFill.BorderSizePixel = 0
	hpFill.Parent = hpBack

	local hpText = Instance.new("TextLabel")
	hpText.BackgroundTransparency = 1
	hpText.Size = UDim2.fromScale(1, 1)
	hpText.Font = FONT
	hpText.TextSize = 15
	hpText.TextColor3 = Color3.new(1, 1, 1)
	hpText.TextStrokeTransparency = 0.3
	hpText.Text = "100 / 100"
	hpText.Parent = hpBack

	-- barra do boss (rodape central)
	local bossFrame = Instance.new("Frame")
	bossFrame.AnchorPoint = Vector2.new(0.5, 1)
	bossFrame.Position = UDim2.new(0.5, 0, 1, -40)
	bossFrame.Size = UDim2.fromScale(0.55, 0)
	bossFrame.Size = UDim2.new(0.55, 0, 0, 20)
	bossFrame.BackgroundColor3 = BORDER
	bossFrame.BorderSizePixel = 0
	bossFrame.Visible = false
	bossFrame.Parent = gui

	local bossBack = Instance.new("Frame")
	bossBack.Position = UDim2.fromOffset(3, 3)
	bossBack.Size = UDim2.new(1, -6, 1, -6)
	bossBack.BackgroundColor3 = Color3.fromRGB(50, 40, 30)
	bossBack.BorderSizePixel = 0
	bossBack.Parent = bossFrame

	local bossFill = Instance.new("Frame")
	bossFill.Size = UDim2.fromScale(1, 1)
	bossFill.BackgroundColor3 = Color3.fromRGB(190, 150, 70)
	bossFill.BorderSizePixel = 0
	bossFill.Parent = bossBack

	local bossPhase = Instance.new("Frame")
	bossPhase.AnchorPoint = Vector2.new(0.5, 0)
	bossPhase.Position = UDim2.fromScale(0.5, 0)
	bossPhase.Size = UDim2.new(0, 2, 1, 0)
	bossPhase.BackgroundColor3 = Color3.new(1, 1, 1)
	bossPhase.BackgroundTransparency = 0.3
	bossPhase.BorderSizePixel = 0
	bossPhase.Parent = bossBack

	local bossName = Instance.new("TextLabel")
	bossName.AnchorPoint = Vector2.new(0.5, 1)
	bossName.Position = UDim2.new(0.5, 0, 0, -2)
	bossName.Size = UDim2.new(1, 0, 0, 22)
	bossName.BackgroundTransparency = 1
	bossName.Font = FONT
	bossName.TextSize = 17
	bossName.TextColor3 = GOLD
	bossName.TextStrokeTransparency = 0.2
	bossName.Text = ""
	bossName.Parent = bossFrame

	-- banner de sala
	local banner = Instance.new("TextLabel")
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0.14, 0)
	banner.Size = UDim2.new(0.7, 0, 0, 44)
	banner.BackgroundTransparency = 1
	banner.Font = FONT
	banner.TextSize = 30
	banner.TextColor3 = GOLD
	banner.TextStrokeTransparency = 0.2
	banner.TextTransparency = 1
	banner.Text = ""
	banner.Parent = gui

	-- aviso de recompensa
	local hint = Instance.new("TextLabel")
	hint.AnchorPoint = Vector2.new(0.5, 1)
	hint.Position = UDim2.new(0.5, 0, 1, -90)
	hint.Size = UDim2.new(0.7, 0, 0, 26)
	hint.BackgroundTransparency = 1
	hint.Font = FONT
	hint.TextSize = 18
	hint.TextColor3 = Color3.new(1, 1, 1)
	hint.TextStrokeTransparency = 0.3
	hint.TextTransparency = 1
	hint.Text = ""
	hint.Parent = gui

	-- indicador de parry
	local parryFrame = Instance.new("Frame")
	parryFrame.AnchorPoint = Vector2.new(0, 1)
	parryFrame.Position = UDim2.new(0, 20, 1, -56)
	parryFrame.Size = UDim2.fromOffset(120, 10)
	parryFrame.BackgroundColor3 = BORDER
	parryFrame.BorderSizePixel = 0
	parryFrame.Parent = gui

	local parryFill = Instance.new("Frame")
	parryFill.Size = UDim2.fromScale(1, 1)
	parryFill.BackgroundColor3 = Color3.fromRGB(240, 220, 140)
	parryFill.BorderSizePixel = 0
	parryFill.Parent = parryFrame

	-- overlay de morte/vitoria
	local overlay = Instance.new("TextLabel")
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundTransparency = 1
	overlay.Font = FONT
	overlay.TextSize = 64
	overlay.TextColor3 = Color3.fromRGB(190, 30, 40)
	overlay.TextStrokeTransparency = 0.2
	overlay.TextTransparency = 1
	overlay.Text = ""
	overlay.ZIndex = 10
	overlay.Parent = gui

	gui.Parent = playerGui

	self.Gui = gui
	self.HpFill = hpFill
	self.HpText = hpText
	self.BossFrame = bossFrame
	self.BossFill = bossFill
	self.BossName = bossName
	self.BossPhaseMark = bossPhase
	self.Banner = banner
	self.Hint = hint
	self.ParryFill = parryFill
	self.Overlay = overlay

	self:_createTouchControls(gui, playerGui)
	return self
end

function CombatHud:_createTouchControls(gui, playerGui)
	if not UserInputService.TouchEnabled then
		return
	end

	local function makeButton(name, text, position, size)
		local button = Instance.new("TextButton")
		button.Name = name
		button.AnchorPoint = Vector2.new(0.5, 0.5)
		button.Position = position
		button.Size = size
		button.BackgroundColor3 = Color3.fromRGB(30, 24, 32)
		button.BackgroundTransparency = 0.35
		button.TextColor3 = Color3.new(1, 1, 1)
		button.Font = FONT
		button.TextSize = 18
		button.Text = text
		button.BorderSizePixel = 2
		button.BorderColor3 = GOLD
		button.Parent = gui
		return button
	end

	local attack = makeButton("TouchAttack", "ATK", UDim2.new(1, -80, 1, -120), UDim2.fromOffset(72, 72))
	local heavy = makeButton("TouchHeavy", "PES", UDim2.new(1, -160, 1, -90), UDim2.fromOffset(60, 60))
	local parry = makeButton("TouchParry", "PAR", UDim2.new(1, -80, 1, -200), UDim2.fromOffset(64, 64))
	local block = makeButton("TouchBlock", "DEF", UDim2.new(1, -160, 1, -170), UDim2.fromOffset(60, 60))

	local context = ReplicatedStorage:FindFirstChild("Input") and ReplicatedStorage.Input:FindFirstChild("GameplayContext")
	if context then
		local function bind(actionName, button)
			local action = context:FindFirstChild(actionName)
			if action then
				for _, child in ipairs(action:GetChildren()) do
					if child:IsA("InputBinding") then
						child.UIButton = button
						break
					end
				end
			end
		end
		bind("Attack", attack)
		bind("Heavy", heavy)
		bind("Parry", parry)
		bind("Block", block)
	end
end

function CombatHud:ShowBanner(text, duration)
	local banner = self.Banner
	banner.Text = text
	banner.TextTransparency = 1
	TweenService:Create(banner, TweenInfo.new(0.25), { TextTransparency = 0 }):Play()
	task.delay(duration or 2.5, function()
		if banner.Text == text then
			TweenService:Create(banner, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
		end
	end)
end

function CombatHud:ShowHint(text, duration)
	local hint = self.Hint
	hint.Text = text
	TweenService:Create(hint, TweenInfo.new(0.2), { TextTransparency = 0 }):Play()
	task.delay(duration or 2.5, function()
		if hint.Text == text then
			TweenService:Create(hint, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
		end
	end)
end

function CombatHud:ShowOverlay(text, color, duration)
	local overlay = self.Overlay
	overlay.Text = text
	overlay.TextColor3 = color or Color3.fromRGB(190, 30, 40)
	overlay.TextTransparency = 1
	TweenService:Create(overlay, TweenInfo.new(0.4), { TextTransparency = 0 }):Play()
	if duration then
		task.delay(duration, function()
			TweenService:Create(overlay, TweenInfo.new(0.6), { TextTransparency = 1 }):Play()
		end)
	end
end

function CombatHud:HideOverlay()
	TweenService:Create(self.Overlay, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
end

function CombatHud:HandleRunState(kind, data)
	data = data or {}
	if kind == "WaveStarted" then
		self:HideOverlay()
		self:ShowBanner(data.Name or "Sala", 2.5)
		if not data.IsBoss then
			self.BossFrame.Visible = false
		end
	elseif kind == "RewardOpen" then
		self:ShowHint("Escolha uma recompensa", 4)
	elseif kind == "RewardClaimed" then
		self:ShowBanner(data.Name or "Recompensa", 1.8)
	elseif kind == "BossPhase" then
		self:ShowBanner("FASE 2", 2)
	elseif kind == "BossDefeated" then
		self.BossFrame.Visible = false
	elseif kind == "RunWon" then
		self:ShowOverlay("VITORIA", GOLD)
	elseif kind == "RunLost" then
		self:ShowOverlay("VOCE MORREU", Color3.fromRGB(190, 30, 40))
	end
end

function CombatHud:Update(dt, stamina, combatState)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local ratio = humanoid.Health / math.max(humanoid.MaxHealth, 1)
		self.HpFill.Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)
		self.HpText.Text = string.format("%d / %d", math.floor(humanoid.Health + 0.5), math.floor(humanoid.MaxHealth + 0.5))
	end

	if combatState then
		local p = 1 - math.clamp(combatState.ParryCooldown / 0.6, 0, 1)
		self.ParryFill.Size = UDim2.fromScale(p, 1)
	end

	-- barra do boss: procura o inimigo com IsBoss
	local folder = Workspace:FindFirstChild("Enemies")
	local boss = nil
	if folder then
		for _, part in ipairs(folder:GetChildren()) do
			if part:GetAttribute("IsBoss") and (part:GetAttribute("HP") or 0) > 0 then
				boss = part
				break
			end
		end
	end

	if boss then
		local hp = boss:GetAttribute("HP") or 0
		local maxHp = boss:GetAttribute("MaxHP") or 1
		local phase = boss:GetAttribute("Phase") or 1
		self.BossFrame.Visible = true
		self.BossFill.Size = UDim2.fromScale(math.clamp(hp / maxHp, 0, 1), 1)
		self.BossName.Text = (boss:GetAttribute("DisplayName") or "BOSS") .. (phase == 2 and "  -  FASE 2" or "")
		self.BossPhaseMark.Visible = phase == 1
	else
		self.BossFrame.Visible = false
	end
	return boss ~= nil
end

return CombatHud

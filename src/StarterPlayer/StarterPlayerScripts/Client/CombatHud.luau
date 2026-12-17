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

local Theme = require(script.Parent.HudTheme)
local FONT = Theme.Font
local GOLD = Theme.Gold
local parry = require(ReplicatedStorage.Shared.CombatConfig).Player.Parry
local HUD_WIDTH, HUD_HEIGHT = 410, 157

local function artworkRegion(parent, atlasWidth, atlasHeight, x, y, width, height)
	local region = Theme.block(
		parent,
		UDim2.fromScale(width / atlasWidth, height / atlasHeight),
		UDim2.fromScale(x / atlasWidth, y / atlasHeight),
		Theme.Ink
	)
	region.BackgroundTransparency = 1
	return region
end

local function notification(gui, name, position, anchor)
	local panel = Instance.new("CanvasGroup")
	panel.Name = name
	-- A arte do aviso é 424x96 (bem larga). Antes ela era espremida em 34 px de altura
	-- e ficava esticada para os lados; agora a altura acompanha a proporção original.
	panel.Size = UDim2.new(0.66, 0, 0, 86)
	panel.Position = position
	panel.AnchorPoint = anchor
	panel.BackgroundColor3 = Theme.Panel
	panel.BorderSizePixel = 0
	panel.GroupTransparency = 1
	panel.Visible = false
	panel.Parent = gui
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(380, 86)
	limit.Parent = panel
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 424 / 96
	aspect.AspectType = Enum.AspectType.FitWithinMaxSize
	aspect.DominantAxis = Enum.DominantAxis.Width
	aspect.Parent = panel
	panel.BackgroundTransparency = 1
	Theme.art(panel, "Notice")
	local copy = Theme.block(panel, UDim2.new(1, -87, 0.46, 0), UDim2.new(0, 69, 0.34, 0), Theme.Panel)
	local label = Theme.label(copy, "", UDim2.fromScale(1, 1), UDim2.new(), 19)
	label.TextScaled = true
	local textLimit = Instance.new("UITextSizeConstraint")
	textLimit.MaxTextSize = 20
	textLimit.Parent = label
	return panel, label
end

function CombatHud.new()
	local self = setmetatable({}, CombatHud)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "CombatHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 4
	gui.Parent = playerGui

	local hud = Theme.block(gui, UDim2.fromOffset(HUD_WIDTH, HUD_HEIGHT), UDim2.fromOffset(10, 8), Theme.Ink)
	hud.Name = "Vitals"
	hud.BackgroundTransparency = 1
	Theme.art(hud, "Vitals")
	-- Cobre o retrato fixo da arte e usa a mesma folha da aparência ativa.
	local portrait = Instance.new("ImageLabel")
	portrait.Name = "RetratoProtagonista"
	portrait.Position = UDim2.fromScale(61 / 597, 49 / 228)
	portrait.Size = UDim2.fromScale(91 / 597, 108 / 228)
	portrait.BackgroundColor3 = Color3.fromRGB(17, 18, 20)
	portrait.BorderSizePixel = 0
	portrait.ResampleMode = Enum.ResamplerMode.Pixelated
	portrait.ScaleType = Enum.ScaleType.Fit
	portrait.ZIndex = 2
	portrait.Parent = hud
	local portraitCorner = Instance.new("UICorner")
	portraitCorner.CornerRadius = UDim.new(0.5, 0)
	portraitCorner.Parent = portrait
	self.Portrait = portrait
	local scale = Theme.fit(gui, hud, HUD_WIDTH, HUD_HEIGHT)
	local healthRegion = artworkRegion(hud, 597, 228, 232, 44, 326, 20)
	local hpFill = Theme.cover(healthRegion)
	local hpText = Theme.label(hud, "", UDim2.fromScale(0.49, 0.105), UDim2.fromScale(0.43, 0.18), 17)
	hpText.Name = "HealthText"
	hpText.TextStrokeTransparency = 0.2
	hpText.TextStrokeColor3 = Theme.Ink
	local parryRegion = artworkRegion(hud, 597, 228, 232, 89, 289, 20)
	local parryFill = Theme.cover(parryRegion)
	local parryText = Theme.label(hud, "Parry", UDim2.fromScale(0.45, 0.105), UDim2.fromScale(0.43, 0.38), 16)
	parryText.TextStrokeTransparency = 0.2
	parryText.TextStrokeColor3 = Theme.Ink
	local staminaMount = artworkRegion(hud, 597, 228, 232, 134, 220, 21)
	staminaMount.Name = "StaminaMount"

	local boss = Theme.block(gui, UDim2.new(0.68, 0, 0, 115), UDim2.new(0.5, 0, 1, -12), Theme.Ink)
	boss.Name = "BossPlaque"
	boss.AnchorPoint = Vector2.new(0.5, 1)
	boss.BackgroundTransparency = 1
	boss.Visible = false
	local bossLimit = Instance.new("UISizeConstraint")
	bossLimit.MaxSize = Vector2.new(465, 115)
	bossLimit.Parent = boss
	Theme.art(boss, "Boss")
	local bossTrack = artworkRegion(boss, 465, 115, 110, 45, 319, 21)
	local bossFill = Theme.cover(bossTrack)
	local bossPhase = Theme.block(bossTrack, UDim2.new(0, 1, 1, 0), UDim2.fromScale(0.5, 0), GOLD)
	local bossName = Theme.label(boss, "", UDim2.new(1, -80, 0, 20), UDim2.new(0, 64, 1, -16), 20)
	bossName.TextTruncate = Enum.TextTruncate.AtEnd
	bossName.TextStrokeTransparency = 0.15
	bossName.TextStrokeColor3 = Theme.Ink

	local bannerPanel, banner = notification(gui, "CombatNotice", UDim2.new(0.5, 0, 0, 114), Vector2.new(0.5, 0))
	local hintPanel, hint = notification(gui, "RewardNotice", UDim2.new(0.5, 0, 1, -87), Vector2.new(0.5, 1))

	local overlay = Instance.new("CanvasGroup")
	overlay.Name = "RunResult"
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Theme.Ink
	overlay.BackgroundTransparency = 0.30
	overlay.GroupTransparency = 1
	overlay.Visible = false
	overlay.ZIndex = 10
	overlay.Parent = gui
	local resultPlate = Theme.block(overlay, UDim2.fromOffset(266, 188), UDim2.fromScale(0.5, 0.48), Theme.Panel)
	resultPlate.AnchorPoint = Vector2.new(0.5, 0.5)
	resultPlate.BackgroundTransparency = 1
	Theme.fit(gui, resultPlate, 266, 188)
	local resultArt = Theme.art(resultPlate, "Death", UDim2.fromOffset(266, 163))
	-- A arte da morte não tem madeira na borda de baixo. Espelha a faixa do topo
	-- (girada 180°) para fechar a moldura por inteiro.
	local resultBottom = Theme.art(resultPlate, "Death", UDim2.fromOffset(266, 29), UDim2.new(0, 0, 1, -29))
	resultBottom.ImageRectOffset = Vector2.new(0, 21)
	resultBottom.ImageRectSize = Vector2.new(266, 29)
	resultBottom.Rotation = 180
	local resultTitle = Theme.label(resultPlate, "", UDim2.new(1, -30, 0, 30), UDim2.fromOffset(15, 116), 24)

	self.Gui = gui
	self.HpFill = hpFill
	self.HpText = hpText
	self.StaminaMount = staminaMount
	self.BossFrame = boss
	self.BossFill = bossFill
	self.BossName = bossName
	self.BossPhaseMark = bossPhase
	self.Banner = banner
	self.BannerPanel = bannerPanel
	self.Hint = hint
	self.HintPanel = hintPanel
	self.ParryFill = parryFill
	self.Overlay = overlay
	self.OverlayTitle = resultTitle
	self.OverlayArt = resultArt
	self.Tweens = {}

	local function layout()
		local viewport = gui.AbsoluteSize
		if viewport.X <= 20 or viewport.Y <= 20 then
			return
		end
		local narrow = viewport.X < 620
		local short = viewport.Y < 450
		scale.Scale = math.min(short and 0.9 or 1, (viewport.X - 20) / HUD_WIDTH)
		local bossAtTop = narrow
		if short and not narrow then
			-- Deixa a bolsa à esquerda e os controles de combate à direita.
			boss.AnchorPoint = Vector2.new(0, 1)
			boss.Size = UDim2.fromOffset(viewport.X - 440, 83)
			boss.Position = UDim2.new(0, 242, 1, -20)
		else
			boss.AnchorPoint = Vector2.new(0.5, bossAtTop and 0 or 1)
			boss.Size = UDim2.new(0.68, 0, 0, 115)
			boss.Position = bossAtTop and UDim2.new(0.5, 0, 0, 166) or UDim2.new(0.5, 0, 1, -20)
		end
		bannerPanel.Position = UDim2.new(0.5, 0, 0, bossAtTop and 226 or 174)
		hintPanel.Position = UDim2.new(0.5, 0, 1, -87)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	if gui.AbsoluteSize.X > 20 then
		layout()
	end

	self:_createTouchControls(gui, playerGui)
	return self
end

function CombatHud:_createTouchControls(gui, _playerGui)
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
	local botaoParry = makeButton("TouchParry", "PAR", UDim2.new(1, -80, 1, -200), UDim2.fromOffset(64, 64))
	local block = makeButton("TouchBlock", "DEF", UDim2.new(1, -160, 1, -170), UDim2.fromOffset(60, 60))

	local context = ReplicatedStorage:FindFirstChild("Input")
		and ReplicatedStorage.Input:FindFirstChild("GameplayContext")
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
		bind("Parry", botaoParry)
		bind("Block", block)
	end
end

function CombatHud:_fade(panel, target, duration)
	local current = self.Tweens[panel]
	if current then
		current:Cancel()
	end
	if target == 0 then
		panel.Visible = true
	end
	local tween = TweenService:Create(panel, TweenInfo.new(duration), { GroupTransparency = target })
	self.Tweens[panel] = tween
	tween.Completed:Once(function(state)
		if self.Tweens[panel] == tween and state == Enum.PlaybackState.Completed and target == 1 then
			panel.Visible = false
		end
	end)
	tween:Play()
	return tween
end

function CombatHud:SetPortrait(sheet, characterConfig)
	if not sheet then
		return
	end
	local image = if sheet.GetFrameImage then sheet.GetFrameImage("Idle", "Down", 0) else sheet.Image
	self.Portrait.ImageContent = Content.fromObject(image)
	self.Portrait.ImageRectOffset = sheet.GetFrameOffset("Idle", "Down", 0)
	self.Portrait.ImageRectSize = Vector2.new(characterConfig.FrameWidth, characterConfig.FrameHeight / 2)
end

function CombatHud:_notice(panel, label, text, duration)
	label.Text = text
	local show = self:_fade(panel, 0, 0.18)
	task.delay(duration or 2.5, function()
		if self.Tweens[panel] == show then
			self:_fade(panel, 1, 0.38)
		end
	end)
end

function CombatHud:ShowBanner(text, duration)
	self:_notice(self.BannerPanel, self.Banner, text, duration)
end

function CombatHud:ShowHint(text, duration)
	self:_notice(self.HintPanel, self.Hint, text, duration)
end

function CombatHud:ShowOverlay(text, color, duration)
	self.OverlayTitle.Text = text == "VOCÊ MORREU" and "" or text
	self.OverlayArt.Visible = text == "VOCÊ MORREU"
	self.OverlayKind = text
	self.OverlayTitle.TextColor3 = color or Color3.fromRGB(203, 89, 70)
	local show = self:_fade(self.Overlay, 0, 0.32)
	if duration then
		task.delay(duration, function()
			if self.Tweens[self.Overlay] == show then
				self:HideOverlay()
			end
		end)
	end
end

function CombatHud:HideOverlay()
	self:_fade(self.Overlay, 1, 0.3)
end

function CombatHud:HandleRunState(kind, data)
	data = data or {}
	if kind == "WaveStarted" then
		self:HideOverlay()
		self:ShowBanner(data.Name or "Sala", 2.5)
		if not data.IsBoss then
			self.BossFrame.Visible = false
		end
	elseif kind == "BossPhase" then
		self:ShowBanner("FASE 2", 2)
	elseif kind == "BossDefeated" then
		self.BossFrame.Visible = false
	elseif kind == "RunWon" then
		self:ShowOverlay("VITÓRIA", GOLD)
	elseif kind == "RunLost" then
		self:ShowOverlay("VOCÊ MORREU", Color3.fromRGB(190, 30, 40))
	end
end

function CombatHud:Update(_dt, _stamina, combatState)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		if self.Humanoid ~= humanoid then
			self.Humanoid = humanoid
			if self.OverlayKind == "VOCÊ MORREU" then
				self:HideOverlay()
			end
		end
		if humanoid.Health <= 0 and self.DeadHumanoid ~= humanoid then
			self.DeadHumanoid = humanoid
			self:ShowOverlay("VOCÊ MORREU")
		end
		local ratio = humanoid.Health / math.max(humanoid.MaxHealth, 1)
		Theme.setCover(self.HpFill, ratio)
		self.HpText.Text =
			string.format("Vida   %d / %d", math.floor(humanoid.Health + 0.5), math.floor(humanoid.MaxHealth + 0.5))
	end

	if combatState then
		local p = 1 - math.clamp(combatState.ParryCooldown / (parry.Window + parry.Cooldown), 0, 1)
		Theme.setCover(self.ParryFill, p)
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
		Theme.setCover(self.BossFill, hp / maxHp)
		self.BossName.Text = (boss:GetAttribute("DisplayName") or "BOSS") .. (phase == 2 and "  -  FASE 2" or "")
		self.BossPhaseMark.Visible = phase == 1
	else
		self.BossFrame.Visible = false
	end
	return boss ~= nil
end

return CombatHud

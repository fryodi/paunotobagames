--[[
	CharacterCustomizer - tela inicial de personalizacao do personagem.

	Layout de HUD medieval (inspirado na referencia enviada pelo dono):
	  - esquerda: categorias (Aparencia, Cabelo, Rosto, Roupas, Capa)
	  - centro: previa grande do sprite com setas
	  - direita: opcoes da categoria com contagem (x/y)
	  - rodape: Aleatorio, Cancelar e Confirmar
	  - topo: dois slots de personagem (P1/P2)

	Nao existe genero: o personagem e definido so pela aparencia.
	O jogo fica pausado (InputContext desligado) enquanto a tela esta aberta.
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CharacterSprites = require(ReplicatedStorage.Shared.Pixel.CharacterSprites)
local Config = require(ReplicatedStorage.Shared.Config)
local SkinConfig = require(ReplicatedStorage.Shared.SkinConfig)

local CharacterCustomizer = {}
CharacterCustomizer.__index = CharacterCustomizer

local C = Color3.fromRGB
local COLORS = {
	bg = C(18, 14, 18),
	panel = C(42, 31, 29),
	panelDark = C(28, 21, 22),
	stone = C(118, 102, 84),
	stoneDark = C(78, 66, 54),
	gold = C(214, 176, 96),
	goldBright = C(255, 226, 130),
	red = C(112, 30, 28),
	redDark = C(74, 20, 20),
	cream = C(238, 226, 196),
	muted = C(168, 160, 150),
	green = C(52, 110, 52),
}

-- Cada opcao sobrescreve chaves da paleta do CharacterSprites.
-- As primeiras opcoes sao exatamente as cores padrao do jogo.
local GROUPS = {
	{
		Key = "Hair",
		Label = "CABELO",
		Icon = C(138, 66, 38),
		Options = {
			{ Name = "Castanho", Swatch = C(138, 66, 38), Palette = { H = C(138, 66, 38), h = C(190, 110, 58) } },
			{ Name = "Ruivo", Swatch = C(150, 60, 30), Palette = { H = C(150, 60, 30), h = C(205, 100, 48) } },
			{ Name = "Loiro", Swatch = C(196, 160, 70), Palette = { H = C(196, 160, 70), h = C(236, 206, 116) } },
			{ Name = "Negro", Swatch = C(45, 38, 50), Palette = { H = C(45, 38, 50), h = C(82, 72, 88) } },
			{ Name = "Grisalho", Swatch = C(150, 148, 155), Palette = { H = C(150, 148, 155), h = C(196, 194, 200) } },
		},
	},
	{
		Key = "Skin",
		Label = "ROSTO",
		Icon = C(247, 206, 164),
		Options = {
			{ Name = "Clara", Swatch = C(247, 206, 164), Palette = { S = C(247, 206, 164), s = C(224, 164, 124) } },
			{ Name = "Media", Swatch = C(225, 175, 130), Palette = { S = C(225, 175, 130), s = C(190, 140, 100) } },
			{ Name = "Morena", Swatch = C(190, 130, 90), Palette = { S = C(190, 130, 90), s = C(155, 100, 65) } },
			{ Name = "Escura", Swatch = C(130, 85, 60), Palette = { S = C(130, 85, 60), s = C(100, 62, 42) } },
		},
	},
	{
		Key = "Tunic",
		Label = "ROUPAS",
		Icon = C(46, 122, 152),
		Options = {
			{
				Name = "Azul",
				Swatch = C(46, 122, 152),
				Palette = { T = C(46, 122, 152), t = C(34, 92, 122), U = C(72, 152, 180) },
			},
			{
				Name = "Verde",
				Swatch = C(46, 110, 60),
				Palette = { T = C(46, 110, 60), t = C(30, 80, 40), U = C(80, 150, 90) },
			},
			{
				Name = "Vermelha",
				Swatch = C(140, 45, 45),
				Palette = { T = C(140, 45, 45), t = C(100, 30, 30), U = C(180, 70, 70) },
			},
			{
				Name = "Roxa",
				Swatch = C(90, 50, 120),
				Palette = { T = C(90, 50, 120), t = C(60, 30, 90), U = C(130, 80, 160) },
			},
			{
				Name = "Mostarda",
				Swatch = C(160, 120, 40),
				Palette = { T = C(160, 120, 40), t = C(115, 85, 25), U = C(200, 160, 70) },
			},
		},
	},
	{
		Key = "Scarf",
		Label = "CAPA",
		Icon = C(236, 178, 60),
		Options = {
			{
				Name = "Amarelo",
				Swatch = C(236, 178, 60),
				Palette = { Y = C(236, 178, 60), y = C(194, 136, 40), V = C(190, 146, 54), v = C(140, 104, 34) },
			},
			{
				Name = "Vermelho",
				Swatch = C(190, 60, 50),
				Palette = { Y = C(190, 60, 50), y = C(140, 40, 35), V = C(150, 46, 44), v = C(104, 30, 32) },
			},
			{
				Name = "Verde",
				Swatch = C(70, 150, 80),
				Palette = { Y = C(70, 150, 80), y = C(45, 110, 55), V = C(58, 118, 64), v = C(38, 84, 46) },
			},
			{
				Name = "Azul",
				Swatch = C(60, 100, 180),
				Palette = { Y = C(60, 100, 180), y = C(40, 70, 130), V = C(48, 80, 148), v = C(32, 56, 108) },
			},
		},
	},
}

-- Categorias do menu: a primeira mostra o resumo, as outras cada grupo.
local CATEGORIES = {
	{ Key = "Overview", Label = "APARENCIA" },
	{ Key = "Loadout", Label = "SKIN" },
	{ Key = "Hair", Label = "CABELO" },
	{ Key = "Skin", Label = "ROSTO" },
	{ Key = "Tunic", Label = "ROUPAS" },
	{ Key = "Scarf", Label = "CAPA" },
}

local function copySelection(selection)
	local copy = {}
	for key, value in pairs(selection) do
		copy[key] = value
	end
	return copy
end

local function defaultSelection()
	local selection = { Loadout = SkinConfig.DefaultSkin }
	for _, group in ipairs(GROUPS) do
		selection[group.Key] = 1
	end
	return selection
end

local function groupByKey(key)
	for _, group in ipairs(GROUPS) do
		if group.Key == key then
			return group
		end
	end
	return nil
end

function CharacterCustomizer.new(clientFolder, inputContext)
	local self = setmetatable({
		InputContext = inputContext,
		Gui = nil,
		Preview = nil,
		OnConfirm = nil,
		Confirmed = false,
		ActiveCategory = 1,
		ActiveSlot = 1,
		Slots = { defaultSelection(), defaultSelection() },
		Selection = nil,
		Initial = nil,
		CategoryButtons = {},
		SlotTabs = {},
		OptionButtons = {},
		Touched = {}, -- categorias que o jogador trocou na mão (vencem a skin)
	}, CharacterCustomizer)

	self.Selection = self.Slots[self.ActiveSlot]
	self.Initial = copySelection(self.Selection)

	self:_build(clientFolder)
	return self
end

------------------------------------------------------------------------------ paleta

function CharacterCustomizer:_preset(selection)
	local sel = selection or self.Selection
	return SkinConfig.Skins[sel.Loadout or SkinConfig.DefaultSkin] or SkinConfig.Skins[SkinConfig.DefaultSkin]
end

function CharacterCustomizer:_palette(selection)
	local sel = selection or self.Selection
	local palette = SkinConfig.PaletteFor(self:_preset(sel))
	for _, group in ipairs(GROUPS) do
		local option = group.Options[sel[group.Key]]
		if option and self.Touched[group.Key] then
			for key, value in pairs(option.Palette) do
				palette[key] = value
			end
		end
	end
	return palette
end

function CharacterCustomizer:_look(selection)
	return SkinConfig.LookFor(self:_preset(selection))
end

function CharacterCustomizer:_refreshPreview()
	local sheet = CharacterSprites.Build(self:_palette(), self:_look())
	self.Preview.ImageContent = Content.fromObject(sheet.Image)
	self.Preview.ImageRectSize = Vector2.new(Config.Character.FrameWidth, Config.Character.FrameHeight)
	self.Preview.ImageRectOffset = sheet.GetFrameOffset("Idle", "Down", 0)
end

------------------------------------------------------------------------------ construcao

local function makeFrame(parent, properties)
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	for key, value in pairs(properties) do
		frame[key] = value
	end
	frame.Parent = parent
	return frame
end

local function makeButton(parent, properties)
	local button = Instance.new("TextButton")
	button.BorderSizePixel = 2
	button.BorderColor3 = COLORS.stoneDark
	button.BackgroundColor3 = COLORS.panelDark
	button.Font = Enum.Font.Arcade
	button.TextColor3 = COLORS.cream
	button.AutoButtonColor = false
	for key, value in pairs(properties) do
		button[key] = value
	end
	button.Parent = parent
	return button
end

function CharacterCustomizer:_build(clientFolder)
	local player = game:GetService("Players").LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "Customization"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 30

	local backdrop = Instance.new("Frame")
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = COLORS.bg
	backdrop.BackgroundTransparency = 0.1
	backdrop.BorderSizePixel = 0
	backdrop.Parent = gui

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(680, 470)
	panel.BackgroundColor3 = COLORS.panel
	panel.BorderSizePixel = 6
	panel.BorderColor3 = COLORS.stone
	panel.Parent = gui
	self.Panel = panel

	-- faixa do titulo (estilo estandarte)
	local titleBar = makeFrame(panel, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromOffset(340, 34),
		BackgroundColor3 = COLORS.red,
		BorderSizePixel = 3,
		BorderColor3 = COLORS.gold,
	})
	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(1, 1)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.Arcade
	title.TextSize = 22
	title.TextColor3 = COLORS.gold
	title.Text = "PERSONALIZACAO"
	title.Parent = titleBar
	self.TitleBar = titleBar

	-- slots de personagem
	local slotRow = makeFrame(panel, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 16),
		Size = UDim2.fromOffset(150, 24),
		BackgroundTransparency = 1,
	})
	for index = 1, 2 do
		local tab = makeButton(slotRow, {
			Position = UDim2.fromOffset((index - 1) * 76, 0),
			Size = UDim2.fromOffset(72, 24),
			Text = "P" .. index,
			TextSize = 14,
		})
		tab.Activated:Connect(function()
			self:_selectSlot(index)
		end)
		self.SlotTabs[index] = tab
	end

	-- coluna esquerda: categorias
	local categoryColumn = makeFrame(panel, {
		Position = UDim2.fromOffset(18, 58),
		Size = UDim2.fromOffset(150, 320),
		BackgroundTransparency = 1,
	})
	for index, category in ipairs(CATEGORIES) do
		local button = makeButton(categoryColumn, {
			Position = UDim2.fromOffset(0, (index - 1) * 44),
			Size = UDim2.fromOffset(150, 38),
			Text = "  " .. category.Label,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local dot = makeFrame(button, {
			Position = UDim2.fromOffset(8, 11),
			Size = UDim2.fromOffset(16, 16),
			BackgroundColor3 = category.Key == "Overview" and COLORS.gold
				or (groupByKey(category.Key) and groupByKey(category.Key).Icon or COLORS.muted),
			BorderSizePixel = 2,
			BorderColor3 = COLORS.stoneDark,
		})
		button.Activated:Connect(function()
			self:_selectCategory(index)
		end)
		self.CategoryButtons[index] = button
	end

	-- centro: previa do personagem
	local previewFrame = makeFrame(panel, {
		Position = UDim2.fromOffset(184, 58),
		Size = UDim2.fromOffset(210, 320),
		BackgroundColor3 = COLORS.panelDark,
		BorderSizePixel = 3,
		BorderColor3 = COLORS.stoneDark,
	})
	local preview = Instance.new("ImageLabel")
	preview.AnchorPoint = Vector2.new(0.5, 1)
	preview.Position = UDim2.fromScale(0.5, 0.9)
	preview.Size = UDim2.fromOffset(144, 288)
	preview.BackgroundTransparency = 1
	preview.ResampleMode = Enum.ResamplerMode.Pixelated
	preview.Parent = previewFrame
	self.Preview = preview

	local pedestal = makeFrame(previewFrame, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.fromOffset(170, 14),
		BackgroundColor3 = COLORS.stoneDark,
		BorderSizePixel = 0,
	})

	for _, side in ipairs({ -1, 1 }) do
		local arrow = makeButton(panel, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(side < 0 and 200 or 378, 220),
			Size = UDim2.fromOffset(30, 34),
			Text = side < 0 and "<" or ">",
			TextSize = 20,
			BorderColor3 = COLORS.gold,
		})
		arrow.Activated:Connect(function()
			self:_cycleOption(side)
		end)
		self["Arrow" .. (side < 0 and "Left" or "Right")] = arrow
	end

	-- direita: opcoes da categoria
	local optionsFrame = makeFrame(panel, {
		Position = UDim2.fromOffset(404, 58),
		Size = UDim2.fromOffset(258, 320),
		BackgroundColor3 = COLORS.panelDark,
		BorderSizePixel = 3,
		BorderColor3 = COLORS.stoneDark,
	})

	local optionsTitle = Instance.new("TextLabel")
	optionsTitle.Position = UDim2.fromOffset(10, 6)
	optionsTitle.Size = UDim2.new(1, -20, 0, 22)
	optionsTitle.BackgroundTransparency = 1
	optionsTitle.Font = Enum.Font.Arcade
	optionsTitle.TextSize = 15
	optionsTitle.TextColor3 = COLORS.gold
	optionsTitle.TextXAlignment = Enum.TextXAlignment.Left
	optionsTitle.Text = "APARENCIA"
	optionsTitle.Parent = optionsFrame
	self.OptionsTitle = optionsTitle

	local optionsBody = makeFrame(optionsFrame, {
		Position = UDim2.fromOffset(10, 34),
		Size = UDim2.new(1, -20, 1, -44),
		BackgroundTransparency = 1,
	})
	self.OptionsBody = optionsBody

	-- rodape: acoes
	local actions = makeFrame(panel, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.fromOffset(640, 44),
		BackgroundTransparency = 1,
	})
	local function actionButton(text, x, width, color, border)
		return makeButton(actions, {
			Position = UDim2.fromOffset(x, 0),
			Size = UDim2.fromOffset(width, 40),
			Text = text,
			TextSize = 15,
			BackgroundColor3 = color,
			BorderColor3 = border or COLORS.stoneDark,
		})
	end
	local randomButton = actionButton("ALEATORIO", 0, 150, C(44, 36, 40))
	local cancelButton = actionButton("CANCELAR", 165, 150, C(70, 24, 24), COLORS.gold)
	local confirmButton = actionButton("CONFIRMAR", 330, 310, C(38, 82, 40), COLORS.goldBright)
	randomButton.Activated:Connect(function()
		self:_randomize()
	end)
	cancelButton.Activated:Connect(function()
		self:_cancel()
	end)
	confirmButton.Activated:Connect(function()
		self:_confirm()
	end)
	self.ConfirmButton = confirmButton

	local uiScale = Instance.new("UIScale")
	uiScale.Parent = gui
	local function updateScale()
		local camera = workspace.CurrentCamera
		local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
		uiScale.Scale = math.clamp(math.min(viewport.X / 1280, viewport.Y / 720), 0.55, 1.35)
	end
	updateScale()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	end

	gui.Parent = playerGui
	self.Gui = gui

	UserInputService.InputBegan:Connect(function(input, processed)
		if not self.Gui.Enabled or processed then
			return
		end
		local key = input.KeyCode
		if key == Enum.KeyCode.Return or key == Enum.KeyCode.ButtonStart then
			self:_confirm()
		elseif key == Enum.KeyCode.Escape or key == Enum.KeyCode.ButtonB then
			self:_cancel()
		elseif key == Enum.KeyCode.Q then
			self:_cycleOption(-1)
		elseif key == Enum.KeyCode.E then
			self:_cycleOption(1)
		end
	end)

	self:_refreshAll()
end

------------------------------------------------------------------------------ estado

function CharacterCustomizer:_refreshAll()
	self:_refreshTabs()
	self:_refreshCategories()
	self:_refreshOptions()
	self:_refreshPreview()
end

function CharacterCustomizer:_refreshTabs()
	for index, tab in ipairs(self.SlotTabs) do
		local active = index == self.ActiveSlot
		tab.BorderColor3 = active and COLORS.goldBright or COLORS.stoneDark
		tab.TextColor3 = active and COLORS.gold or COLORS.muted
		tab.BackgroundColor3 = active and C(60, 48, 38) or COLORS.panelDark
	end
end

function CharacterCustomizer:_refreshCategories()
	for index, button in ipairs(self.CategoryButtons) do
		local active = index == self.ActiveCategory
		button.BorderColor3 = active and COLORS.goldBright or COLORS.stoneDark
		button.TextColor3 = active and COLORS.gold or COLORS.cream
		button.BackgroundColor3 = active and C(58, 44, 36) or COLORS.panelDark
	end
end

function CharacterCustomizer:_refreshOptions()
	for _, child in ipairs(self.OptionsBody:GetChildren()) do
		child:Destroy()
	end
	self.OptionButtons = {}

	local category = CATEGORIES[self.ActiveCategory]
	local group = groupByKey(category.Key)
	local selected = self.Selection[category.Key]

	if category.Key == "Overview" then
		self.OptionsTitle.Text = "APARENCIA"
		local preset = self:_preset()
		local skinLine = Instance.new("TextLabel")
		skinLine.Position = UDim2.fromOffset(0, 0)
		skinLine.Size = UDim2.new(1, 0, 0, 26)
		skinLine.BackgroundTransparency = 1
		skinLine.Font = Enum.Font.Arcade
		skinLine.TextSize = 13
		skinLine.TextColor3 = COLORS.gold
		skinLine.TextXAlignment = Enum.TextXAlignment.Left
		skinLine.Text = "  SKIN: " .. preset.Name
		skinLine.Parent = self.OptionsBody
		local y = 30
		for _, entry in ipairs(GROUPS) do
			local option = entry.Options[self.Selection[entry.Key]]
			local label = Instance.new("TextLabel")
			label.Position = UDim2.fromOffset(0, y)
			label.Size = UDim2.new(1, 0, 0, 26)
			label.BackgroundTransparency = 1
			label.Font = Enum.Font.Arcade
			label.TextSize = 13
			label.TextColor3 = COLORS.cream
			label.TextXAlignment = Enum.TextXAlignment.Left
			label.Text = "  " .. entry.Label .. ":  " .. option.Name
			label.Parent = self.OptionsBody
			y += 28
		end
		local hint = Instance.new("TextLabel")
		hint.Position = UDim2.fromOffset(0, y + 8)
		hint.Size = UDim2.new(1, 0, 0, 40)
		hint.BackgroundTransparency = 1
		hint.Font = Enum.Font.Arcade
		hint.TextSize = 11
		hint.TextWrapped = true
		hint.TextColor3 = COLORS.muted
		hint.TextXAlignment = Enum.TextXAlignment.Left
		hint.TextYAlignment = Enum.TextYAlignment.Top
		hint.Text = "Escolha uma categoria a esquerda. Q / E ou as setas trocam a opcao."
		hint.Parent = self.OptionsBody
		if self.ArrowLeft then
			self.ArrowLeft.Visible = false
		end
		if self.ArrowRight then
			self.ArrowRight.Visible = false
		end
		return
	end

	if category.Key == "Loadout" then
		if self.ArrowLeft then
			self.ArrowLeft.Visible = true
		end
		if self.ArrowRight then
			self.ArrowRight.Visible = true
		end
		self.OptionsTitle.Text = "SKIN  (" .. selected .. "/" .. #SkinConfig.Skins .. ")"
		for index, preset in ipairs(SkinConfig.Skins) do
			local column = (index - 1) % 3
			local row = math.floor((index - 1) / 3)
			local palette = SkinConfig.PaletteFor(preset)
			local button = makeButton(self.OptionsBody, {
				Position = UDim2.fromOffset(column * 78, row * 78),
				Size = UDim2.fromOffset(68, 68),
				Text = "",
				BackgroundColor3 = preset.Look and preset.Look.HasOutfit == false and palette.S
					or (palette.T or COLORS.panelDark),
			})
			button.Activated:Connect(function()
				self:_choose(index)
			end)
			local name = Instance.new("TextLabel")
			name.AnchorPoint = Vector2.new(0.5, 0)
			name.Position = UDim2.new(0.5, 0, 1, 2)
			name.Size = UDim2.fromOffset(72, 12)
			name.BackgroundTransparency = 1
			name.Font = Enum.Font.Arcade
			name.TextSize = 9
			name.TextColor3 = COLORS.muted
			name.Text = preset.Name
			name.Parent = button
			table.insert(self.OptionButtons, button)
		end
		self:_refreshSwatchBorders()
		return
	end

	if self.ArrowLeft then
		self.ArrowLeft.Visible = true
	end
	if self.ArrowRight then
		self.ArrowRight.Visible = true
	end
	self.OptionsTitle.Text = category.Label .. "  (" .. selected .. "/" .. #group.Options .. ")"

	for index, option in ipairs(group.Options) do
		local column = (index - 1) % 3
		local row = math.floor((index - 1) / 3)
		local swatch = makeButton(self.OptionsBody, {
			Position = UDim2.fromOffset(column * 78, row * 78),
			Size = UDim2.fromOffset(68, 68),
			Text = "",
			BackgroundColor3 = option.Swatch,
		})
		swatch.Activated:Connect(function()
			self:_choose(index)
		end)
		local name = Instance.new("TextLabel")
		name.AnchorPoint = Vector2.new(0.5, 0)
		name.Position = UDim2.new(0.5, 0, 1, 2)
		name.Size = UDim2.fromOffset(72, 12)
		name.BackgroundTransparency = 1
		name.Font = Enum.Font.Arcade
		name.TextSize = 9
		name.TextColor3 = COLORS.muted
		name.Text = option.Name
		name.Parent = swatch
		table.insert(self.OptionButtons, swatch)
	end
	self:_refreshSwatchBorders()
end

function CharacterCustomizer:_refreshSwatchBorders()
	local category = CATEGORIES[self.ActiveCategory]
	if category.Key == "Overview" then
		return
	end
	local selected = self.Selection[category.Key]
	for index, button in ipairs(self.OptionButtons) do
		button.BorderSizePixel = index == selected and 4 or 2
		button.BorderColor3 = index == selected and COLORS.goldBright or COLORS.stoneDark
	end
end

function CharacterCustomizer:_selectCategory(index)
	if self.ActiveCategory == index then
		return
	end
	self.ActiveCategory = index
	self:_refreshCategories()
	self:_refreshOptions()
end

function CharacterCustomizer:_selectSlot(index)
	if self.ActiveSlot == index then
		return
	end
	self.Slots[self.ActiveSlot] = self.Selection
	self.ActiveSlot = index
	self.Selection = self.Slots[index]
	self.Initial = copySelection(self.Selection)
	self.Touched = {}
	self:_refreshAll()
end

function CharacterCustomizer:_choose(index)
	local category = CATEGORIES[self.ActiveCategory]
	if category.Key == "Overview" then
		return
	end
	if category.Key == "Loadout" then
		self.Selection.Loadout = index
		-- skin nova: as cores dela valem até o jogador trocar uma categoria na mão
		self.Touched = {}
	else
		self.Selection[category.Key] = index
		self.Touched[category.Key] = true
	end
	self:_refreshOptions()
	self:_refreshPreview()
end

function CharacterCustomizer:_cycleOption(delta)
	local category = CATEGORIES[self.ActiveCategory]
	if category.Key == "Loadout" then
		local current = self.Selection.Loadout or SkinConfig.DefaultSkin
		local nextIndex = ((current - 1 + delta) % #SkinConfig.Skins) + 1
		self:_choose(nextIndex)
		return
	end
	local group = groupByKey(category.Key)
	if not group then
		return
	end
	local current = self.Selection[category.Key]
	local nextIndex = ((current - 1 + delta) % #group.Options) + 1
	self:_choose(nextIndex)
end

function CharacterCustomizer:_randomize()
	for _, group in ipairs(GROUPS) do
		self.Selection[group.Key] = math.random(1, #group.Options)
		self.Touched[group.Key] = true
	end
	self:_refreshOptions()
	self:_refreshPreview()
end

function CharacterCustomizer:_cancel()
	self.Selection = copySelection(self.Initial)
	self.Slots[self.ActiveSlot] = self.Selection
	self.Touched = {}
	self:_refreshAll()
end

function CharacterCustomizer:_confirm()
	if self.Confirmed then
		return
	end
	self.Confirmed = true
	local appearance = { Palette = self:_palette(), Look = self:_look() }
	if self.OnConfirm then
		self.OnConfirm(appearance)
	end
end

-- Mostra a tela e espera a confirmacao. Retorna a paleta escolhida.
function CharacterCustomizer:Run()
	self.InputContext.Enabled = false
	self.Gui.Enabled = true
	self:_refreshAll()

	local done = Instance.new("BindableEvent")
	local result
	self.OnConfirm = function(palette)
		result = palette
		done:Fire()
	end
	done.Event:Wait()

	self.Gui.Enabled = false
	self.InputContext.Enabled = true
	return result
end

return CharacterCustomizer

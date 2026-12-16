--[[
	MainMenu - menu principal do jogo no lugar da antiga tela de personalização.
	Mostra perfil, estatísticas, configurações e o editor de skin em pixel art.
	"Jogar" fecha o menu e libera o jogo (Run() só retorna nesse momento).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProfileConfig = require(Shared:WaitForChild("ProfileConfig"))
local CharacterSprites = require(Shared:WaitForChild("Pixel"):WaitForChild("CharacterSprites"))
local Theme = require(script.Parent.HudTheme)

local MainMenu = {}
MainMenu.__index = MainMenu

local ROOT_W, ROOT_H = 1280, 720
local GOLD = Theme.Gold
local INK = Theme.Ink
local FAST = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SMOOTH = TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

------------------------------------------------------------------------------ fundo em pixel art

local function buildBackdrop()
	local canvas = require(Shared.Pixel.PixelCanvas).new(160, 90)
	local sky = {
		Color3.fromRGB(10, 10, 18),
		Color3.fromRGB(14, 14, 24),
		Color3.fromRGB(18, 18, 30),
		Color3.fromRGB(24, 22, 36),
	}
	for band = 0, 3 do
		canvas:Fill(0, band * 14, 160, 14, sky[band + 1])
	end
	-- estrelas
	local seed = 11
	for _ = 1, 40 do
		seed = (seed * 17 + 7) % 101
		local x = seed % 158 + 1
		seed = (seed * 13 + 3) % 101
		local y = seed % 40
		canvas:Set(x, y, Color3.fromRGB(120, 118, 140))
	end
	-- lua
	local moon = Color3.fromRGB(206, 200, 214)
	local moonShade = Color3.fromRGB(150, 146, 166)
	for y = -11, 11 do
		for x = -11, 11 do
			if x * x + y * y <= 121 then
				canvas:Set(118 + x, 22 + y, moon)
			end
		end
	end
	for y = -9, 9 do
		for x = -9, 9 do
			if x * x + y * y <= 81 then
				canvas:Set(123 + x, 20 + y, sky[1])
			end
		end
	end
	canvas:Fill(112, 26, 6, 2, moonShade)
	canvas:Fill(115, 31, 4, 2, moonShade)

	-- castelo distante
	local tower = Color3.fromRGB(16, 15, 24)
	local edge = Color3.fromRGB(30, 28, 42)
	for _, spec in ipairs({ { 44, 26, 7 }, { 52, 18, 9 }, { 66, 22, 6 }, { 20, 30, 5 }, { 140, 20, 6 } }) do
		local x, top, w = spec[1], spec[2], spec[3]
		canvas:Fill(x, top, w, 48 - top, tower)
		for i = 0, w - 1, 2 do
			canvas:Fill(x + i, top - 2, 1, 2, tower)
		end
		canvas:Fill(x - 1, top, 1, 48 - top, edge)
	end
	-- muralha e colinas
	canvas:Fill(0, 44, 160, 10, Color3.fromRGB(14, 13, 22))
	for x = 0, 159, 6 do
		canvas:Fill(x, 42, 3, 3, Color3.fromRGB(14, 13, 22))
	end
	for x = 0, 159 do
		local y = 56 + math.floor(4 * math.sin(x / 26) + 2 * math.sin(x / 9))
		canvas:Fill(x, y, 1, 90 - y, Color3.fromRGB(9, 9, 15))
	end
	-- neblina
	for x = 0, 159, 2 do
		canvas:Fill(x, 52 + (x % 6), 2, 1, Color3.fromRGB(40, 38, 56))
	end
	return canvas:ToEditableImage()
end

------------------------------------------------------------------------------ componentes

local function panel(parent, size, position, title)
	local frame = Theme.block(parent, size, position, Theme.Panel)
	frame.BackgroundTransparency = 0.08
	Theme.trim(frame, true)
	if title then
		local label = Theme.label(frame, title, UDim2.new(1, 0, 0, 26), UDim2.new(0, 0, 0, 6), 20)
		label.TextColor3 = GOLD
		label.ZIndex = 3
	end
	return frame
end

local function button(parent, text, size, position, onClick)
	local target = Theme.button(parent, text:gsub("%s", "") .. "Button", text, size, position)
	target.BackgroundTransparency = 0.2
	target.TextSize = 20
	target.ZIndex = 2
	Theme.trim(target, true)
	target.Activated:Connect(onClick)
	return target
end

local function toggle(parent, text, position, value, onChange)
	local row = Theme.block(parent, UDim2.new(1, -24, 0, 34), position, Theme.Panel)
	row.BackgroundTransparency = 1
	local label = Theme.label(row, text, UDim2.new(1, -70, 1, 0), UDim2.new(), 15)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = Theme.Text
	local state = value
	local box = Theme.block(row, UDim2.fromOffset(52, 22), UDim2.new(1, -54, 0.5, -11), state and GOLD or Theme.Stone)
	local knob = Theme.block(box, UDim2.fromOffset(18, 18), UDim2.fromOffset(state and 32 or 2, 2), INK)
	local function setState(newValue, animate)
		state = newValue == true
		box.BackgroundColor3 = state and GOLD or Theme.Stone
		if animate then
			TweenService:Create(knob, FAST, { Position = UDim2.fromOffset(state and 32 or 2, 2) }):Play()
		else
			knob.Position = UDim2.fromOffset(state and 32 or 2, 2)
		end
	end
	local click = Instance.new("TextButton")
	click.Size = UDim2.fromOffset(52, 22)
	click.Position = UDim2.new(1, -54, 0.5, -11)
	click.BackgroundTransparency = 1
	click.Text = ""
	click.Parent = row
	click.Activated:Connect(function()
		setState(not state, true)
		onChange(state)
	end)
	return { Row = row, Set = function(newValue) setState(newValue, false) end }
end

local function slider(parent, text, position, value, onChange)
	local row = Theme.block(parent, UDim2.new(1, -24, 0, 46), position, Theme.Panel)
	row.BackgroundTransparency = 1
	local label = Theme.label(row, text, UDim2.new(1, 0, 0, 18), UDim2.new(), 15)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = Theme.Text
	local track = Theme.block(row, UDim2.new(1, -60, 0, 6), UDim2.new(0, 0, 0, 30), Theme.Track)
	local fill = Theme.block(track, UDim2.fromScale(value, 1), UDim2.new(), GOLD)
	local valueLabel = Theme.label(row, tostring(math.floor(value * 100)), UDim2.fromOffset(50, 18), UDim2.new(1, -50, 0, 20), 14)
	valueLabel.TextXAlignment = Enum.TextXAlignment.Right
	valueLabel.TextColor3 = Theme.Muted
	local function setValue(newValue)
		local ratio = math.clamp(newValue, 0, 1)
		fill.Size = UDim2.fromScale(ratio, 1)
		valueLabel.Text = tostring(math.floor(ratio * 100))
	end
	local click = Instance.new("TextButton")
	click.Size = UDim2.new(1, 0, 0, 22)
	click.Position = UDim2.new(0, 0, 0, 22)
	click.BackgroundTransparency = 1
	click.Text = ""
	click.Parent = row
	click.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local ratio = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		setValue(ratio)
		onChange(ratio)
	end)
	return { Row = row, Set = setValue }
end

local function swatch(parent, color, position, selected, onClick)
	local frame = Theme.block(parent, UDim2.fromOffset(34, 34), position, color)
	frame.BorderSizePixel = 0
	local stroke = Instance.new("UIStroke")
	stroke.Color = GOLD
	stroke.Thickness = 2
	stroke.Transparency = selected and 0 or 1
	stroke.Parent = frame
	local click = Instance.new("TextButton")
	click.Size = UDim2.fromScale(1, 1)
	click.BackgroundTransparency = 1
	click.Text = ""
	click.Parent = frame
	click.Activated:Connect(function()
		onClick(frame)
	end)
	return frame
end

------------------------------------------------------------------------------ construção

function MainMenu.new(Config, audio)
	local self = setmetatable({
		Config = Config,
		Audio = audio,
		Player = Players.LocalPlayer,
		SkinChoice = table.clone(ProfileConfig.DefaultSkin),
		Settings = table.clone(ProfileConfig.Defaults.Settings),
		Tab = "Main",
		Category = nil,
		Ready = false,
		Started = false,
		Created = false,
		Finished = Instance.new("BindableEvent"),
		Swatches = {},
		ConfigControls = {},
		LastSkinJson = nil,
	}, MainMenu)
	self:_build()
	self:_bindProfile()
	return self
end

function MainMenu:_build()
	local playerGui = self.Player:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "MainMenu"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 60
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui
	self.Gui = gui

	local root = Instance.new("Frame")
	root.Name = "Root"
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromOffset(ROOT_W, ROOT_H)
	root.BackgroundTransparency = 1
	root.ZIndex = 2
	root.Parent = gui
	self.Root = root
	local fit = Instance.new("UIScale")
	fit.Parent = root
	local function updateFit()
		local viewport = gui.AbsoluteSize
		if viewport.X > 20 and viewport.Y > 20 then
			fit.Scale = math.min(viewport.X / ROOT_W, viewport.Y / ROOT_H)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateFit)
	updateFit()

	-- O ScreenGui usa ZIndexBehavior = Sibling: cada filho direto precisa de ZIndex
	-- explícito, senão o fundo (criado depois do Root) é desenhado por cima dos botões.
	local backdrop = Instance.new("ImageLabel")
	backdrop.Name = "Backdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundTransparency = 1
	backdrop.ResampleMode = Enum.ResamplerMode.Pixelated
	backdrop.ImageContent = Content.fromObject(buildBackdrop())
	backdrop.ZIndex = 0
	backdrop.Parent = gui
	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.fromRGB(6, 5, 10)
	shade.BackgroundTransparency = 0.35
	shade.BorderSizePixel = 0
	shade.ZIndex = 1
	shade.Parent = gui

	-- coluna esquerda: botões
	local nav = Instance.new("Frame")
	nav.Position = UDim2.fromOffset(40, 170)
	nav.Size = UDim2.fromOffset(280, 340)
	nav.BackgroundTransparency = 1
	nav.Parent = root
	local entries = {
		{ Id = "Play", Text = "Jogar" },
		{ Id = "Config", Text = "Configurações" },
		{ Id = "Skin", Text = "Skin" },
		{ Id = "Exit", Text = "Sair" },
	}
	self.NavButtons = {}
	for index, entry in ipairs(entries) do
		local target = button(nav, entry.Text, UDim2.fromOffset(272, 56), UDim2.fromOffset(0, (index - 1) * 72), function()
			self:_onNav(entry.Id)
		end)
		self.NavButtons[entry.Id] = target
	end

	-- área central: perfil / configurações / skin
	local content = Instance.new("Frame")
	content.Position = UDim2.fromOffset(348, 88)
	content.Size = UDim2.fromOffset(892, 560)
	content.BackgroundTransparency = 1
	content.Parent = root
	self.Content = content

	self.Views = {}
	self.Views.Main = self:_buildMainView(content)
	self.Views.Config = self:_buildConfigView(content)
	self.Views.Skin = self:_buildSkinView(content)
	for name, view in pairs(self.Views) do
		view.Visible = name == "Main"
		view.GroupTransparency = name == "Main" and 0 or 1
	end
end

function MainMenu:_buildMainView(parent)
	local view = Instance.new("CanvasGroup")
	view.Name = "MainView"
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Parent = parent

	-- perfil
	local profile = panel(view, UDim2.fromOffset(560, 300), UDim2.fromOffset(0, 0), "Perfil")
	self.ProfilePanel = profile
	local portrait = Instance.new("ImageLabel")
	portrait.Name = "Portrait"
	portrait.Position = UDim2.fromOffset(18, 44)
	portrait.Size = UDim2.fromOffset(240, 236)
	portrait.BackgroundTransparency = 1
	portrait.ResampleMode = Enum.ResamplerMode.Pixelated
	portrait.Parent = profile
	self.Portrait = portrait
	local portraitHint = Theme.label(profile, "N/A", UDim2.fromOffset(240, 30), UDim2.fromOffset(18, 150), 28)
	portraitHint.Name = "PortraitHint"
	portraitHint.TextColor3 = Theme.Stone
	self.PortraitHint = portraitHint

	local name = Theme.label(profile, "???", UDim2.new(1, -290, 0, 34), UDim2.fromOffset(276, 54), 26)
	name.Name = "Name"
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.TextColor3 = Theme.Text
	self.NameLabel = name
	local level = Theme.label(profile, "Nível: --", UDim2.new(1, -290, 0, 22), UDim2.fromOffset(276, 110), 17)
	level.Name = "Level"
	level.TextXAlignment = Enum.TextXAlignment.Left
	level.TextColor3 = Theme.Muted
	self.LevelLabel = level
	local xp = Theme.label(profile, "", UDim2.new(1, -290, 0, 22), UDim2.fromOffset(276, 140), 15)
	xp.Name = "Xp"
	xp.TextXAlignment = Enum.TextXAlignment.Left
	xp.TextColor3 = Theme.Muted
	self.XpLabel = xp
	local xpTrack = Theme.block(profile, UDim2.fromOffset(250, 8), UDim2.fromOffset(276, 168), Theme.Track)
	local xpFill = Theme.block(xpTrack, UDim2.fromScale(0, 1), UDim2.new(), GOLD)
	self.XpFill = xpFill
	local lore = Theme.label(profile, "Um jovem marcado por um passado sombrio,\ne um futuro incerto.",
		UDim2.new(1, -40, 0, 50), UDim2.fromOffset(20, 246), 14)
	lore.TextColor3 = Theme.Stone
	lore.Font = Enum.Font.Garamond

	-- estatísticas
	local stats = panel(view, UDim2.fromOffset(300, 300), UDim2.fromOffset(580, 0), "Estatísticas")
	self.StatsPanel = stats
	local statDefs = {
		{ Name = "Vida", Color = Color3.fromRGB(190, 60, 70), Key = "Health" },
		{ Name = "Mana", Color = Color3.fromRGB(90, 140, 220), Key = "Mana" },
		{ Name = "Stamina", Color = Color3.fromRGB(120, 200, 110), Key = "Stamina" },
	}
	self.StatLabels = {}
	for index, def in ipairs(statDefs) do
		local y = 52 + (index - 1) * 70
		local icon = Theme.block(stats, UDim2.fromOffset(22, 22), UDim2.fromOffset(20, y), def.Color)
		icon.BorderSizePixel = 0
		local label = Theme.label(stats, def.Name, UDim2.new(1, -80, 0, 24), UDim2.fromOffset(56, y), 17)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextColor3 = Theme.Text
		local value = Theme.label(stats, "N/A", UDim2.new(0, 90, 0, 24), UDim2.new(1, -110, 0, y), 17)
		value.TextXAlignment = Enum.TextXAlignment.Right
		value.TextColor3 = GOLD
		self.StatLabels[def.Key] = value
	end

	-- skin atual
	local skinPanel = panel(view, UDim2.fromOffset(420, 120), UDim2.fromOffset(0, 320), "Skin Atual")
	self.SkinPanel = skinPanel
	local skinPreview = Instance.new("ImageLabel")
	skinPreview.Name = "SkinPreview"
	skinPreview.Position = UDim2.fromOffset(16, 36)
	skinPreview.Size = UDim2.fromOffset(64, 76)
	skinPreview.BackgroundTransparency = 1
	skinPreview.ResampleMode = Enum.ResamplerMode.Pixelated
	skinPreview.Parent = skinPanel
	self.SkinPreview = skinPreview
	local skinName = Theme.label(skinPanel, "Nenhuma", UDim2.new(1, -110, 0, 22), UDim2.fromOffset(94, 44), 17)
	skinName.Name = "SkinName"
	skinName.TextXAlignment = Enum.TextXAlignment.Left
	skinName.TextColor3 = Theme.Text
	self.SkinName = skinName
	local skinDesc = Theme.label(skinPanel, "Monte sua aparência na aba Skin.", UDim2.new(1, -110, 0, 40), UDim2.fromOffset(94, 68), 12)
	skinDesc.TextWrapped = true
	skinDesc.TextXAlignment = Enum.TextXAlignment.Left
	skinDesc.TextColor3 = Theme.Muted

	button(view, "Trocar Skin", UDim2.fromOffset(160, 120), UDim2.fromOffset(440, 320), function()
		self:_switchTab("Skin")
	end)

	-- (o whoosh da troca de aba fica em _switchTab)

	-- lore inferior
	local bottom = panel(view, UDim2.fromOffset(600, 92), UDim2.fromOffset(0, 460))
	local bottomText = Theme.label(bottom, "Um jovem marcado por um passado sombrio, e um futuro incerto.",
		UDim2.new(1, -30, 1, 0), UDim2.fromOffset(15, 0), 15)
	bottomText.Font = Enum.Font.Garamond
	bottomText.TextColor3 = Theme.Muted
	return view
end

function MainMenu:_buildConfigView(parent)
	local view = Instance.new("CanvasGroup")
	view.Name = "ConfigView"
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Parent = parent

	local card = panel(view, UDim2.fromOffset(880, 540), UDim2.fromOffset(0, 0), "Configurações")
	local section = function(text, y)
		local label = Theme.label(card, text, UDim2.new(1, -40, 0, 22), UDim2.fromOffset(20, y), 16)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextColor3 = GOLD
	end
	section("GRÁFICOS", 46)
	self.ConfigControls.Graphics = toggle(card, "Modo leve (celulares fracos)", UDim2.fromOffset(20, 72), self.Settings.Graphics == "Light", function(value)
		self:_click()
		self:_saveSettings({ Graphics = value and "Light" or "Normal" })
	end)
	section("SOM", 126)
	self.ConfigControls.MasterVolume = slider(card, "Volume geral", UDim2.fromOffset(20, 152), self.Settings.MasterVolume, function(value)
		self:_saveSettings({ MasterVolume = value })
	end)
	self.ConfigControls.MobsVolume = slider(card, "Som dos mobs", UDim2.fromOffset(20, 204), self.Settings.MobsVolume, function(value)
		self:_saveSettings({ MobsVolume = value })
	end)
	section("ACESSIBILIDADE", 262)
	self.ConfigControls.HideNicknames = toggle(card, "Esconder apelidos dos jogadores", UDim2.fromOffset(20, 288), self.Settings.HideNicknames, function(value)
		self:_click()
		self:_saveSettings({ HideNicknames = value })
	end)
	button(card, "Voltar", UDim2.fromOffset(150, 44), UDim2.fromOffset(20, 480), function()
		self:_switchTab("Main")
	end)
	return view
end

function MainMenu:_buildSkinView(parent)
	local view = Instance.new("CanvasGroup")
	view.Name = "SkinView"
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Parent = parent

	local card = panel(view, UDim2.fromOffset(880, 540), UDim2.fromOffset(0, 0), "Skin")
	self.SkinCard = card

	-- coluna das categorias / opções
	local column = Instance.new("Frame")
	column.Position = UDim2.fromOffset(18, 44)
	column.Size = UDim2.fromOffset(300, 470)
	column.BackgroundTransparency = 1
	column.Parent = card
	self.SkinColumn = column

	-- prévia grande
	local preview = Instance.new("ImageLabel")
	preview.Name = "BigPreview"
	preview.AnchorPoint = Vector2.new(0.5, 1)
	preview.Position = UDim2.fromOffset(650, 420)
	preview.Size = UDim2.fromOffset(224, 448)
	preview.BackgroundTransparency = 1
	preview.ResampleMode = Enum.ResamplerMode.Pixelated
	preview.Parent = card
	self.BigPreview = preview
	local ledge = Theme.block(card, UDim2.fromOffset(300, 6), UDim2.new(0.5, -150, 0, 420), Theme.Stone)
	ledge.BackgroundTransparency = 0.35
	button(card, "CONFIRMAR", UDim2.fromOffset(180, 48), UDim2.fromOffset(560, 460), function()
		if self.Audio then
			self.Audio:PlayFlyWhoosh()
		end
		self:_confirmSkin()
	end)
	button(card, "Voltar", UDim2.fromOffset(130, 40), UDim2.fromOffset(18, 492), function()
		self:_switchTab("Main")
	end)
	return view
end

------------------------------------------------------------------------------ skin

function MainMenu:_skinOptions()
	local column = self.SkinColumn
	for _, child in ipairs(column:GetChildren()) do
		child:Destroy()
	end
	-- a prévia grande acompanha a escolha atual em todas as telas da aba Skin
	self:_previewSkin()

	if not self.Category then
		-- antes da personalizacao: escolha de genero (uma vez so)
		if not self.SkinChoice.Gender then
			self:_genderChoices()
			return
		end
		local categories = {
			{ Id = "Pele", Tip = "Tom de pele" },
			{ Id = "Cabelo", Tip = "Estilo e cor" },
			{ Id = "Camisa", Tip = "Cor da camisa" },
			{ Id = "Calça", Tip = "Cor da calça" },
		}
		for index, entry in ipairs(categories) do
			local target = button(column, entry.Id, UDim2.fromOffset(280, 52), UDim2.fromOffset(0, (index - 1) * 64), function()
				self:_click()
				self.Category = entry.Id
				self:_skinOptions()
			end)
			local tip = Theme.label(target, entry.Tip, UDim2.new(1, -20, 0, 16), UDim2.new(0, 0, 1, -18), 11)
			tip.TextColor3 = Theme.Muted
		end
		local genderLabel = Theme.label(column, "Genero: " .. tostring(self.SkinChoice.Gender),
			UDim2.fromOffset(280, 18), UDim2.fromOffset(0, 262), 13)
		genderLabel.TextXAlignment = Enum.TextXAlignment.Left
		genderLabel.TextColor3 = GOLD
		local locked = Theme.label(column, "Escolha unica: nao pode ser alterada depois.",
			UDim2.fromOffset(280, 18), UDim2.fromOffset(0, 282), 12)
		locked.TextXAlignment = Enum.TextXAlignment.Left
		locked.TextColor3 = Theme.Muted
		return
	end

	local back = button(column, "← " .. self.Category, UDim2.fromOffset(280, 40), UDim2.new(), function()
		self:_click()
		self.Category = nil
		self:_skinOptions()
	end)
	back.TextSize = 16

	local options = ProfileConfig.Skin
	local function grid(list, getColor, isSelected, onPick, startRow)
		for index, item in ipairs(list) do
			local col = (index - 1) % 6
			local row = (index - 1) // 6
			local frame = swatch(column, getColor(item), UDim2.fromOffset(38, 38), isSelected(index),
				function()
					self:_click()
					onPick(index, frame)
				end)
			frame.Position = UDim2.fromOffset(2 + col * 48, startRow + row * 48)
		end
	end

	if self.Category == "Pele" then
		grid(options.Tones, function(item) return item.S end, function(index) return index == self.SkinChoice.Tone end, function(index)
			self.SkinChoice.Tone = index
			self:_skinOptions()
		end, 56)
	elseif self.Category == "Camisa" then
		grid(options.ShirtColors, function(item) return item.T end, function(index) return index == self.SkinChoice.Shirt end, function(index)
			self.SkinChoice.Shirt = index
			self:_skinOptions()
		end, 56)
	elseif self.Category == "Calça" then
		grid(options.PantsColors, function(item) return item.P end, function(index) return index == self.SkinChoice.Pants end, function(index)
			self.SkinChoice.Pants = index
			self:_skinOptions()
		end, 56)
	elseif self.Category == "Cabelo" then
		local title = Theme.label(column, "ESTILO", UDim2.fromOffset(280, 16), UDim2.fromOffset(0, 48), 12)
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextColor3 = GOLD
		for index, style in ipairs(options.HairStyles) do
			local selected = style.Id == self.SkinChoice.HairStyle
			local target = button(column, style.Name, UDim2.fromOffset(132, 34), UDim2.fromOffset(((index - 1) % 2) * 144, 68 + ((index - 1) // 2) * 42), function()
				self:_click()
				self.SkinChoice.HairStyle = style.Id
				self:_skinOptions()
			end)
			target.TextSize = 14
			if selected then
				target.BackgroundColor3 = GOLD
				target.TextColor3 = INK
			end
		end
		-- a lista de estilos cresce: a secao de cores acompanha
		local colorY = 68 + math.ceil(#options.HairStyles / 2) * 42 + 8
		local colorTitle = Theme.label(column, "COR", UDim2.fromOffset(280, 16), UDim2.fromOffset(0, colorY), 12)
		colorTitle.TextXAlignment = Enum.TextXAlignment.Left
		colorTitle.TextColor3 = GOLD
		grid(options.HairColors, function(item) return item.H end, function(index) return index == self.SkinChoice.HairColor end, function(index)
			self.SkinChoice.HairColor = index
			self:_skinOptions()
		end, colorY + 22)
	end

	self:_previewSkin()
end

-- Escolha de genero mostrada antes da personalizacao.
function MainMenu:_genderChoices()
	local column = self.SkinColumn
	local title = Theme.label(column, "ESCOLHA O GENERO", UDim2.fromOffset(280, 20), UDim2.new(), 15)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = GOLD
	local male = button(column, "Masculino", UDim2.fromOffset(280, 56), UDim2.fromOffset(0, 34), function()
		self:_click()
		self.SkinChoice.Gender = "Masculino"
		self:_saveGender()
		self:_skinOptions()
	end)
	male.TextSize = 18
	local female = button(column, "Feminino", UDim2.fromOffset(280, 56), UDim2.fromOffset(0, 102), function()
		-- ainda nao existe personagem feminino: por enquanto nao faz nada
	end)
	female.TextSize = 18
	female.AutoButtonColor = false
	female.Active = false
	female.Selectable = false
	female.BackgroundTransparency = 0.6
	female.TextColor3 = Theme.Muted
	local tip = Theme.label(female, "EM BREVE", UDim2.new(1, -18, 0, 14), UDim2.new(0, 0, 1, -18), 11)
	tip.TextXAlignment = Enum.TextXAlignment.Right
	tip.TextColor3 = Theme.Muted
	local note = Theme.label(column, "Escolha uma vez: depois de confirmar,\nnao sera possivel trocar o genero.",
		UDim2.fromOffset(280, 44), UDim2.fromOffset(0, 176), 12)
	note.TextYAlignment = Enum.TextYAlignment.Top
	note.TextXAlignment = Enum.TextXAlignment.Left
	note.TextColor3 = Theme.Muted
end

-- O genero e salvo no perfil do servidor; a partir dai so leitura.
function MainMenu:_saveGender()
	local folder = ReplicatedStorage:FindFirstChild("Profile")
	local remote = folder and folder:FindFirstChild("Save")
	if remote then
		remote:FireServer({ Skin = { Gender = self.SkinChoice.Gender } })
	end
end

function MainMenu:_previewSkin()
	local built = ProfileConfig.BuildSkin(self.SkinChoice)
	local ok, sheet = pcall(CharacterSprites.Build, built.Palette, built.Look)
	if not ok or not sheet then
		return
	end
	-- cada troca de opcao gera uma nova EditableImage: libera a anterior para nao
	-- estourar o limite de memoria do EditableImage
	if self.PreviewImages then
		for _, image in ipairs(self.PreviewImages) do
			pcall(function()
				image:Destroy()
			end)
		end
	end
	self.PreviewImages = { sheet.Image, sheet.ArmedImage }
	self.BigPreview.ImageContent = Content.fromObject(sheet.Image)
	self.BigPreview.ImageRectOffset = Vector2.zero
	self.BigPreview.ImageRectSize = Vector2.new(16, 32)
	self.SkinPreview.ImageContent = Content.fromObject(sheet.Image)
	self.SkinPreview.ImageRectOffset = Vector2.zero
	self.SkinPreview.ImageRectSize = Vector2.new(16, 32)
	self.Portrait.ImageContent = Content.fromObject(sheet.Image)
	self.Portrait.ImageRectOffset = Vector2.zero
	self.Portrait.ImageRectSize = Vector2.new(16, 32)

	-- prévia animada: o mesmo Idle do jogo em ciclo. Cada troca de opção gera uma
	-- nova prévia; o token para o laço antigo para não animarem duas cópias.
	self.PreviewToken = (self.PreviewToken or 0) + 1
	local token = self.PreviewToken
	local labels = { self.BigPreview, self.SkinPreview, self.Portrait }
	task.spawn(function()
		local frame = 0
		while self.PreviewToken == token and self.Gui and self.Gui.Enabled do
			local offset = sheet.GetFrameOffset("Idle", "Down", frame)
			for _, label in ipairs(labels) do
				if label.Parent then
					label.ImageRectOffset = offset
				end
			end
			frame = (frame + 1) % 4
			task.wait(0.25)
		end
	end)
end

function MainMenu:_confirmSkin()
	self:_previewSkin()
	local remote = ReplicatedStorage:FindFirstChild("Profile")
	remote = remote and remote:FindFirstChild("Save")
	if remote then
		remote:FireServer({ Skin = self.SkinChoice })
	end
	self.Created = true
	if self.Audio then
		self.Audio:PlayItemReceived()
	end
	self:_refresh()
end

------------------------------------------------------------------------------ abas e navegação

function MainMenu:_blurPulse()
	local blur = Lighting:FindFirstChild("MenuBlur")
	if not blur then
		blur = Instance.new("BlurEffect")
		blur.Name = "MenuBlur"
		blur.Size = 0
		blur.Parent = Lighting
	end
	blur.Size = 10
	TweenService:Create(blur, SMOOTH, { Size = 0 }):Play()
end

function MainMenu:_switchTab(name)
	if self.Tab == name then
		return
	end
	if self.Audio then
		self.Audio:PlayFlyWhoosh()
	end
	self:_blurPulse()
	local previous = self.Views[self.Tab]
	local target = self.Views[name]
	self.Tab = name
	if previous then
		TweenService:Create(previous, FAST, {
			GroupTransparency = 1,
			Position = UDim2.fromOffset(-30, 0),
		}):Play()
		task.delay(0.18, function()
			if self.Tab ~= name then
				return
			end
			previous.Visible = false
			previous.Position = UDim2.new()
		end)
	end
	if target then
		target.Visible = true
		target.Position = UDim2.fromOffset(30, 0)
		TweenService:Create(target, SMOOTH, {
			GroupTransparency = 0,
			Position = UDim2.new(),
		}):Play()
	end
	if name == "Skin" then
		self.Category = nil
		self:_skinOptions()
	end
end

function MainMenu:_click()
	if self.Audio then
		self.Audio:PlayUiClick()
	end
end

function MainMenu:_onNav(id)
	if id == "Play" then
		self:_play()
	elseif id == "Config" then
		self:_switchTab("Config")
	elseif id == "Skin" then
		self:_switchTab("Skin")
	elseif id == "Exit" then
		if self.Audio then
			self.Audio:PlayFlyWhoosh()
		end
		local remote = ReplicatedStorage:FindFirstChild("Profile")
		remote = remote and remote:FindFirstChild("Leave")
		if remote then
			remote:FireServer()
		end
	end
end

function MainMenu:_play()
	local folder = ReplicatedStorage:FindFirstChild("Profile")
	local save = folder and folder:FindFirstChild("Save")
	if save then
		-- garante que a skin vista no menu é a mesma que entra no jogo
		save:FireServer({ Skin = self.SkinChoice })
	end
	local remote = folder and folder:FindFirstChild("Play")
	if remote then
		remote:FireServer()
	end
	if self.Audio then
		self.Audio:PlayFlyWhoosh()
		self.Audio:PlayUiConfirm()
	end
	self.Finished:Fire(ProfileConfig.BuildSkin(self.SkinChoice))
	self.Gui.Enabled = false
end

------------------------------------------------------------------------------ perfil

function MainMenu:_bindProfile()
	local function attribute(name)
		return self.Player:GetAttribute(name)
	end
	local function refresh()
		self.Created = attribute("ProfileCreated") == true
		self.Started = attribute("ProfileStarted") == true
		local name = attribute("ProfileName")
		local level = attribute("ProfileLevel")
		local skinJson = attribute("ProfileSkin")
		-- só reaplica a skin quando o servidor manda uma nova (não apaga edição em andamento)
		if skinJson and skinJson ~= self.LastSkinJson then
			local ok, decoded = pcall(function()
				return game:GetService("HttpService"):JSONDecode(skinJson)
			end)
			if ok and type(decoded) == "table" then
				for key, value in pairs(decoded) do
					self.SkinChoice[key] = value
				end
				self.LastSkinJson = skinJson
			end
		end
		self:_applyProfileSettings()
		self:_refresh(name, level)
	end
	for _, name in ipairs({
		"ProfileCreated",
		"ProfileStarted",
		"ProfileName",
		"ProfileLevel",
		"ProfileXp",
		"ProfileSkin",
		"ProfileHealth",
		"ProfileMana",
		"MaxStamina",
		"ProfileGraphics",
		"ProfileMasterVolume",
		"ProfileMobsVolume",
		"ProfileHideNicknames",
	}) do
		self.Player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	-- acompanha personagens que nascem depois (respawn e outros jogadores)
	for _, plr in ipairs(Players:GetPlayers()) do
		plr.CharacterAdded:Connect(function(character)
			self:_applyNicknameTo(character)
		end)
	end
	Players.PlayerAdded:Connect(function(plr)
		plr.CharacterAdded:Connect(function(character)
			self:_applyNicknameTo(character)
		end)
	end)
	refresh()
	self.Ready = true
end

-- Reaplica no jogo as configurações salvas no perfil (vale também ao reentrar).
function MainMenu:_applyProfileSettings()
	local graphics = self.Player:GetAttribute("ProfileGraphics")
	if graphics == "Light" or graphics == "Normal" then
		self.Settings.Graphics = graphics
	end
	local master = self.Player:GetAttribute("ProfileMasterVolume")
	if type(master) == "number" then
		self.Settings.MasterVolume = math.clamp(master, 0, 1)
	end
	local mobs = self.Player:GetAttribute("ProfileMobsVolume")
	if type(mobs) == "number" then
		self.Settings.MobsVolume = math.clamp(mobs, 0, 1)
	end
	local hide = self.Player:GetAttribute("ProfileHideNicknames")
	if type(hide) == "boolean" then
		self.Settings.HideNicknames = hide
	end

	local controls = self.ConfigControls
	if controls.Graphics then
		controls.Graphics.Set(self.Settings.Graphics == "Light")
	end
	if controls.MasterVolume then
		controls.MasterVolume.Set(self.Settings.MasterVolume)
	end
	if controls.MobsVolume then
		controls.MobsVolume.Set(self.Settings.MobsVolume)
	end
	if controls.HideNicknames then
		controls.HideNicknames.Set(self.Settings.HideNicknames)
	end
	if self.Audio then
		self.Audio:SetMasterVolume(self.Settings.MasterVolume)
		self.Audio:SetMobVolume(self.Settings.MobsVolume)
	end
	Lighting.GlobalShadows = self.Settings.Graphics ~= "Light"
	self:_applyNicknames()
end

-- Acessibilidade: esconde (ou volta a mostrar) o nome/barra de vida em cima de todos os personagens.
function MainMenu:_applyNicknameTo(character)
	if not character then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = self.Settings.HideNicknames and Enum.HumanoidDisplayDistanceType.None
			or Enum.HumanoidDisplayDistanceType.Viewer
	end
end

function MainMenu:_applyNicknames()
	for _, plr in ipairs(Players:GetPlayers()) do
		self:_applyNicknameTo(plr.Character)
	end
end

function MainMenu:_refresh(name, level)
	name = name or self.Player:GetAttribute("ProfileName") or "???"
	level = level or self.Player:GetAttribute("ProfileLevel")
	local created = self.Created
	local started = self.Started

	-- Nome, nível e EXP só aparecem depois que o jogador começou a jogar.
	self.NameLabel.Text = started and name or "???"
	self.LevelLabel.Text = started and ("Nível: " .. tostring(level or 1)) or "Nível: --"
	local xp = self.Player:GetAttribute("ProfileXp") or 0
	local needed = 100 + ((level or 1) - 1) * 100
	self.XpLabel.Text = started and string.format("Próximo Nível: %d / %d EXP", xp, needed) or ""
	self.XpFill.Size = UDim2.fromScale(math.clamp(xp / math.max(needed, 1), 0, 1), 1)

	if created then
		self:_previewSkin()
		self.PortraitHint.Text = ""
		self.SkinName.Text = "Aparência salva"
	else
		self.Portrait.ImageContent = Content.none
		self.SkinPreview.ImageContent = Content.none
		self.PortraitHint.Text = "N/A"
		self.SkinName.Text = "Nenhuma"
	end

	local health = started and self.Player:GetAttribute("ProfileHealth") or nil
	local mana = started and self.Player:GetAttribute("ProfileMana") or nil
	local stamina = started and self.Player:GetAttribute("MaxStamina") or nil
	self.StatLabels.Health.Text = health and tostring(health) or "N/A"
	self.StatLabels.Mana.Text = mana and tostring(mana) or "N/A"
	self.StatLabels.Stamina.Text = stamina and tostring(stamina) or "N/A"
end

function MainMenu:_saveSettings(patch)
	for key, value in pairs(patch) do
		self.Settings[key] = value
	end
	local remote = ReplicatedStorage:FindFirstChild("Profile")
	remote = remote and remote:FindFirstChild("Save")
	if remote then
		remote:FireServer({ Settings = patch })
	end
	if patch.Graphics then
		Lighting.GlobalShadows = patch.Graphics ~= "Light"
	end
	if self.Audio and patch.MasterVolume then
		self.Audio:SetMasterVolume(patch.MasterVolume)
	end
	if self.Audio and patch.MobsVolume then
		self.Audio:SetMobVolume(patch.MobsVolume)
	end
	if patch.HideNicknames ~= nil then
		self:_applyNicknames()
	end
end

-- Retorna só quando o jogador aperta Jogar.
function MainMenu:Run()
	return self.Finished.Event:Wait()
end

return MainMenu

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

-- Fundo: muralha do castelo à noite, em pixel art de verdade (céu com dithering,
-- lua, torres ao longe, tijolos de concreto, musgo, estandartes e tochas).
local function buildBackdrop()
	local canvas = require(Shared.Pixel.PixelCanvas).new(160, 90)
	local sky = {
		Color3.fromRGB(8, 8, 14),
		Color3.fromRGB(12, 12, 20),
		Color3.fromRGB(17, 16, 27),
		Color3.fromRGB(23, 21, 34),
	}
	local stone = {
		Color3.fromRGB(46, 44, 39),
		Color3.fromRGB(38, 36, 32),
		Color3.fromRGB(31, 30, 26),
		Color3.fromRGB(54, 52, 45),
	}
	local mortar = Color3.fromRGB(17, 16, 14)
	local moss = {
		Color3.fromRGB(58, 74, 36),
		Color3.fromRGB(44, 58, 28),
		Color3.fromRGB(30, 42, 20),
	}

	for band = 0, 3 do
		canvas:Fill(0, band * 14, 160, 14, sky[band + 1])
	end
	-- dithering nas emendas do céu (faixas de 1 em 1 pixel, sem gradiente liso)
	for band = 1, 3 do
		local y = band * 14
		for x = 0, 159 do
			if (x + y) % 2 == 0 then
				canvas:Set(x, y - 1, sky[band + 1])
			end
			if (x + y) % 4 ~= 0 then
				canvas:Set(x, y, sky[band])
			end
		end
	end

	-- estrelas: algumas com brilho em cruz
	local seed = 11
	for _ = 1, 46 do
		seed = (seed * 17 + 7) % 101
		local x = seed % 158 + 1
		seed = (seed * 13 + 3) % 101
		local y = seed % 42
		if seed % 3 == 0 then
			canvas:Set(x, y, Color3.fromRGB(220, 214, 190))
			canvas:Set(x - 1, y, Color3.fromRGB(88, 86, 104))
			canvas:Set(x + 1, y, Color3.fromRGB(88, 86, 104))
		else
			canvas:Set(x, y, Color3.fromRGB(120, 118, 140))
		end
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

	-- castelo distante com janelas acesas
	local tower = Color3.fromRGB(13, 13, 20)
	local edge = Color3.fromRGB(27, 26, 39)
	local lit = Color3.fromRGB(120, 96, 48)
	for _, spec in ipairs({ { 44, 26, 7 }, { 52, 18, 9 }, { 66, 22, 6 }, { 20, 30, 5 }, { 140, 20, 6 } }) do
		local x, top, w = spec[1], spec[2], spec[3]
		canvas:Fill(x, top, w, 54 - top, tower)
		for i = 0, w - 1, 2 do
			canvas:Fill(x + i, top - 2, 1, 2, tower)
		end
		canvas:Fill(x - 1, top, 1, 54 - top, edge)
		canvas:Set(x + math.floor(w / 2), top + 6, lit)
	end

	-- muralha em primeiro plano: merlões, fiadas de tijolos e musgo
	local wallTop = 58
	canvas:Fill(0, wallTop - 2, 160, 90 - wallTop + 2, mortar)
	for x = 0, 159, 10 do
		canvas:Fill(x, wallTop - 3, 6, 3, stone[1])
		canvas:Fill(x, wallTop - 3, 6, 1, stone[4])
	end
	local rowH = 5
	for row = 0, 6 do
		local y = wallTop + row * rowH
		local offset = row % 2 == 0 and 0 or 5
		for x = -offset, 159, 11 do
			local face = stone[(math.abs(x) * 7 + row * 3) % #stone + 1]
			canvas:Fill(x + 1, y + 1, 9, rowH - 1, face)
			canvas:Fill(x + 1, y + 1, 9, 1, stone[4])
		end
	end

	-- musgo nas juntas: mais denso embaixo e formando tufos pendurados
	local mseed = 5
	for _ = 1, 90 do
		mseed = (mseed * 19 + 13) % 97
		local x = mseed % 160
		mseed = (mseed * 23 + 5) % 97
		local y = wallTop + 2 + (mseed % 30)
		local depth = (y - wallTop) / (90 - wallTop)
		if (mseed % 10) / 10 < 0.2 + depth * 0.55 then
			canvas:Set(x, y, moss[1])
			if mseed % 2 == 0 then
				canvas:Set(x + 1, y, moss[2])
			end
			if mseed % 3 == 0 then
				canvas:Set(x, y + 1, moss[3])
			end
			if mseed % 6 == 0 then
				canvas:Set(x, y + 2, moss[3])
			end
		end
	end
	for x = 2, 158, 7 do
		if (x * 13) % 5 ~= 0 then
			canvas:Set(x, wallTop - 4, moss[1])
			canvas:Set(x + 1, wallTop - 4, moss[2])
			canvas:Set(x, wallTop - 3, moss[2])
		end
	end

	-- estandartes pendurados com emblema dourado
	local function banner(x, y, w, h)
		local cloth = Color3.fromRGB(92, 27, 31)
		local clothDark = Color3.fromRGB(64, 18, 22)
		canvas:Fill(x, y, w, h, cloth)
		canvas:Fill(x, y, 1, h, clothDark)
		canvas:Fill(x + w - 1, y, 1, h, clothDark)
		for i = 0, math.floor(w / 2) do
			canvas:Fill(x + i, y + h + i, w - i * 2, 1, cloth)
		end
		local cx = x + math.floor(w / 2)
		canvas:Fill(cx - 1, y + 3, 2, 6, Color3.fromRGB(200, 168, 90))
		canvas:Fill(cx - 3, y + 5, 6, 2, Color3.fromRGB(200, 168, 90))
		canvas:Set(cx - 3, y + 4, Color3.fromRGB(150, 122, 62))
		canvas:Set(cx + 2, y + 7, Color3.fromRGB(150, 122, 62))
	end
	banner(64, wallTop - 2, 8, 12)
	banner(92, wallTop - 2, 6, 10)

	-- tochas com brilho pontilhado
	local function torch(x, y)
		canvas:Fill(x, y, 1, 6, Color3.fromRGB(70, 48, 30))
		canvas:Set(x, y - 1, Color3.fromRGB(120, 82, 40))
		canvas:Set(x, y - 2, Color3.fromRGB(230, 140, 50))
		canvas:Set(x, y - 3, Color3.fromRGB(255, 190, 80))
		canvas:Set(x, y - 4, Color3.fromRGB(255, 220, 130))
		canvas:Set(x - 1, y - 2, Color3.fromRGB(200, 110, 40))
		canvas:Set(x + 1, y - 2, Color3.fromRGB(200, 110, 40))
		for dy = -8, 3 do
			for dx = -7, 7 do
				local d = math.sqrt(dx * dx + dy * dy)
				if d <= 7 and (dx + dy + x) % 2 == 0 and math.abs(dx) + math.abs(dy) > 1 then
					canvas:Set(x + dx, y - 2 + dy, Color3.fromRGB(110, 84, 40))
				end
			end
		end
	end
	torch(26, 64)
	torch(134, 64)

	return canvas:ToEditableImage()
end

-- Textura de tijolos de concreto com musgo, repetida nos botões e painéis.
-- Gerada em metade da resolução e exibida com ResampleMode Pixelated: cada
-- pixel da textura vira um bloco 2x2 na tela.
local BRICK = {
	Mortar = Color3.fromRGB(34, 32, 28),
	Faces = {
		Color3.fromRGB(96, 94, 86),
		Color3.fromRGB(86, 84, 76),
		Color3.fromRGB(104, 101, 92),
		Color3.fromRGB(78, 76, 69),
	},
	Light = Color3.fromRGB(122, 118, 106),
	Dark = Color3.fromRGB(54, 52, 46),
	Moss = {
		Color3.fromRGB(86, 104, 52),
		Color3.fromRGB(62, 80, 38),
		Color3.fromRGB(40, 54, 26),
	},
	MossLight = Color3.fromRGB(112, 130, 68),
}

local brickCache = {}

local function brickImage(width, height, seed)
	width = math.clamp(math.round(width), 4, 512)
	height = math.clamp(math.round(height), 4, 512)
	local key = width .. "x" .. height .. ":" .. tostring(seed)
	local cached = brickCache[key]
	if cached then
		return cached
	end
	local canvas = require(Shared.Pixel.PixelCanvas).new(width, height)
	canvas:Fill(0, 0, width, height, BRICK.Mortar)
	local rng = seed or 1
	local function rand(n)
		rng = (rng * 1103515245 + 12345) % 2147483648
		return rng % n
	end
	local rowH, brickW = 6, 13
	local row = 0
	for y = 0, height - 1, rowH do
		local offset = row % 2 == 0 and 0 or -6
		for x = offset, width - 1, brickW do
			local face = BRICK.Faces[rand(#BRICK.Faces) + 1]
			canvas:Fill(x, y, brickW - 1, rowH - 1, face)
			canvas:Fill(x, y, brickW - 1, 1, BRICK.Light)
			canvas:Fill(x, y + rowH - 2, brickW - 1, 1, BRICK.Dark)
			if rand(4) == 0 then
				local cx = x + rand(brickW - 2)
				canvas:Set(cx, y + 2, BRICK.Dark)
				canvas:Set(cx, y + 3, BRICK.Dark)
			end
		end
		row += 1
	end
	-- musgo preso às juntas, mais denso na parte de baixo do painel
	for _ = 1, math.floor(width * height / 70) do
		local x = rand(width)
		local y = rand(height)
		local depth = y / height
		local joint = (y % rowH) <= 1
		if joint and rand(10) / 10 < 0.35 + depth * 0.5 then
			canvas:Set(x, y, BRICK.Moss[1])
			if rand(2) == 0 then
				canvas:Set((x + 1) % width, y, BRICK.Moss[2])
			end
			if rand(3) == 0 then
				canvas:Set(x, (y + 1) % height, BRICK.Moss[3])
			end
		end
	end
	-- tufos no topo
	for x = 0, width - 1 do
		if rand(5) < 2 then
			canvas:Set(x, 0, BRICK.MossLight)
			canvas:Set(x, 1, BRICK.Moss[1])
			if rand(3) == 0 then
				canvas:Set(x, 2, BRICK.Moss[2])
			end
		end
	end
	local image = canvas:ToEditableImage()
	brickCache[key] = image
	return image
end

-- Cola a textura de tijolos como fundo de um elemento com tamanho em offset.
local function attachBricks(target, seed, tint)
	local width = target.Size.X.Offset
	local height = target.Size.Y.Offset
	if width < 8 or height < 8 then
		return nil
	end
	local image = Instance.new("ImageLabel")
	image.Name = "Bricks"
	image.Size = UDim2.fromScale(1, 1)
	image.BackgroundTransparency = 1
	image.ResampleMode = Enum.ResamplerMode.Pixelated
	image.ImageContent = Content.fromObject(brickImage(width / 2, height / 2, seed))
	image.ImageColor3 = tint or Color3.fromRGB(190, 190, 185)
	image.ZIndex = 0
	image.Parent = target
	return image
end

-- Ícones 16x16 dos botões, desenhados como o resto da arte: por código.
local ICON_PALETTE = {
	["#"] = Color3.fromRGB(15, 16, 15),
	L = Color3.fromRGB(232, 236, 244),
	M = Color3.fromRGB(176, 182, 196),
	D = Color3.fromRGB(116, 124, 142),
	G = Color3.fromRGB(224, 190, 125),
	Y = Color3.fromRGB(194, 136, 40),
	W = Color3.fromRGB(120, 82, 54),
	T = Color3.fromRGB(176, 146, 104),
	t = Color3.fromRGB(120, 96, 66),
	K = Color3.fromRGB(52, 50, 56),
	k = Color3.fromRGB(38, 36, 42),
	S = Color3.fromRGB(247, 206, 164),
}
local ICONS = {
	Play = {
		".......##.......",
		"......##L#......",
		"......#LL#......",
		"......#LL#......",
		"......#LL#......",
		"......#LL#......",
		"......#LL#......",
		"......#LL#......",
		"....GG#LL#GG....",
		".....#GGGG#.....",
		"......#WW#......",
		"......#WW#......",
		"......#WW#......",
		"......#WW#......",
		".......##.......",
		"......#GYG#.....",
	},
	Config = {
		"................",
		"................",
		"..############..",
		"..############..",
		".....####.......",
		".....####.......",
		"................",
		"..############..",
		"..############..",
		"..........####..",
		"..........####..",
		"................",
		"..############..",
		"..############..",
		"....####........",
		"....####........",
	},
	Skin = {
		"................",
		"..##........##..",
		".####......####.",
		"################",
		"#TTTTTTTTTTTTTT#",
		"#TTTTTTTTTTTTTT#",
		"#tTTTTTTTTTTTTt#",
		"#tTTTTTTTTTTTTt#",
		"#tTTTTTTTTTTTTt#",
		"#tTTTTTTTTTTTTt#",
		"#tTTTTTTTTTTTTt#",
		"#tTTTTTTTTTTTTt#",
		"#tTTTTTTTTTTTTt#",
		".##############.",
		"................",
		"................",
	},
	Exit = {
		".....####.......",
		"....#KKKK#......",
		"...#KKKKKK#.....",
		"...#KKKKKK#.....",
		"...#KKKKKK#.....",
		"...#KKKKKK#.....",
		"...#KKKYGG#.....",
		"...#KKKKKK#.....",
		"...#KKKKKK#.....",
		"...#KKKKKK#.....",
		"...#KKKKKK#.....",
		"...#KKKKKK#.....",
		"...#KKKKKK#.....",
		"...#KKKKKK#.....",
		"...########.....",
		"................",
	},
}

local iconCache = {}
local function iconImage(name)
	if iconCache[name] then
		return iconCache[name]
	end
	local rows = ICONS[name]
	local canvas = require(Shared.Pixel.PixelCanvas).new(16, #rows)
	canvas:Stamp(rows, 0, 0, ICON_PALETTE)
	local image = canvas:ToEditableImage()
	iconCache[name] = image
	return image
end

------------------------------------------------------------------------------ componentes

local DISPLAY_FONT = Enum.Font.GrenzeGotisch

-- Painel de pedra: tijolos escurecidos ao fundo, véu para o texto ler e moldura
-- dourada com folhas de musgo nos cantos.
local function panel(parent, size, position, title)
	local frame = Theme.block(parent, size, position, Theme.Panel)
	frame.BackgroundTransparency = 0
	frame.BackgroundColor3 = Color3.fromRGB(20, 21, 19)
	attachBricks(frame, 3, Color3.fromRGB(112, 110, 102))
	local shade = Theme.block(frame, UDim2.fromScale(1, 1), UDim2.new(), Color3.fromRGB(11, 12, 11))
	shade.BackgroundTransparency = 0.3
	shade.ZIndex = 1
	Theme.trim(frame, true)
	if title then
		local label = Theme.label(frame, title, UDim2.new(1, 0, 0, 26), UDim2.new(0, 0, 0, 6), 22)
		label.Font = DISPLAY_FONT
		label.TextColor3 = GOLD
		label.TextStrokeColor3 = INK
		label.TextStrokeTransparency = 0.35
		label.ZIndex = 3
	end
	return frame
end

local function button(parent, text, size, position, onClick)
	local target = Theme.button(parent, text:gsub("%s", "") .. "Button", text, size, position)
	target.BackgroundTransparency = 0
	target.BackgroundColor3 = INK
	target.Font = DISPLAY_FONT
	target.TextSize = 22
	target.TextColor3 = Theme.Text
	target.ZIndex = 2
	local bricks = attachBricks(target, #text + 7, Color3.fromRGB(150, 150, 142))
	if bricks then
		bricks.ZIndex = 0
		target.TextStrokeColor3 = INK
		target.TextStrokeTransparency = 0.15
		target.MouseEnter:Connect(function()
			TweenService:Create(bricks, FAST, { ImageColor3 = Color3.fromRGB(255, 255, 250) }):Play()
		end)
		target.MouseLeave:Connect(function()
			TweenService:Create(bricks, FAST, { ImageColor3 = Color3.fromRGB(150, 150, 142) }):Play()
		end)
	end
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
	return {
		Row = row,
		Set = function(newValue)
			setState(newValue, false)
		end,
	}
end

local function slider(parent, text, position, value, onChange)
	local row = Theme.block(parent, UDim2.new(1, -24, 0, 46), position, Theme.Panel)
	row.BackgroundTransparency = 1
	local label = Theme.label(row, text, UDim2.new(1, 0, 0, 18), UDim2.new(), 15)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = Theme.Text
	local track = Theme.block(row, UDim2.new(1, -60, 0, 6), UDim2.new(0, 0, 0, 30), Theme.Track)
	local fill = Theme.block(track, UDim2.fromScale(value, 1), UDim2.new(), GOLD)
	local valueLabel =
		Theme.label(row, tostring(math.floor(value * 100)), UDim2.fromOffset(50, 18), UDim2.new(1, -50, 0, 20), 14)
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
		if
			input.UserInputType ~= Enum.UserInputType.MouseButton1
			and input.UserInputType ~= Enum.UserInputType.Touch
		then
			return
		end
		local ratio =
			math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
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

	-- título do jogo em letra gótica com filete e losango dourados
	local title = Theme.label(root, "ENDREW STORY", UDim2.fromOffset(280, 46), UDim2.fromOffset(40, 92), 40)
	title.Font = DISPLAY_FONT
	title.TextColor3 = GOLD
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextStrokeColor3 = INK
	title.TextStrokeTransparency = 0.2
	local rule = Theme.block(root, UDim2.fromOffset(268, 2), UDim2.fromOffset(48, 142), GOLD)
	rule.BackgroundTransparency = 0.25
	local diamond = Theme.block(root, UDim2.fromOffset(7, 7), UDim2.fromOffset(40, 139), GOLD)
	diamond.Rotation = 45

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
		local target = button(
			nav,
			entry.Text,
			UDim2.fromOffset(272, 56),
			UDim2.fromOffset(0, (index - 1) * 72),
			function()
				self:_onNav(entry.Id)
			end
		)
		local icon = Instance.new("ImageLabel")
		icon.Name = "Icon"
		icon.Size = UDim2.fromOffset(22, 22)
		icon.Position = UDim2.fromOffset(14, 17)
		icon.BackgroundTransparency = 1
		icon.ResampleMode = Enum.ResamplerMode.Pixelated
		icon.ImageContent = Content.fromObject(iconImage(entry.Id))
		icon.ZIndex = 3
		icon.Parent = target
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 48)
		pad.Parent = target
		target.TextXAlignment = Enum.TextXAlignment.Left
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
	portrait.Position = UDim2.fromOffset(79, 44)
	-- 16x32 e 1:2: qualquer outra proporção estica o personagem
	portrait.Size = UDim2.fromOffset(118, 236)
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
	local lore = Theme.label(
		profile,
		"Um jovem marcado por um passado sombrio,\ne um futuro incerto.",
		UDim2.new(1, -40, 0, 50),
		UDim2.fromOffset(20, 246),
		14
	)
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
	-- mesma proporção 1:2 do quadro 16x32
	skinPreview.Size = UDim2.fromOffset(38, 76)
	skinPreview.BackgroundTransparency = 1
	skinPreview.ResampleMode = Enum.ResamplerMode.Pixelated
	skinPreview.Parent = skinPanel
	self.SkinPreview = skinPreview
	local skinName = Theme.label(skinPanel, "Nenhuma", UDim2.new(1, -110, 0, 22), UDim2.fromOffset(94, 44), 17)
	skinName.Name = "SkinName"
	skinName.TextXAlignment = Enum.TextXAlignment.Left
	skinName.TextColor3 = Theme.Text
	self.SkinName = skinName
	local skinDesc = Theme.label(
		skinPanel,
		"Monte sua aparência na aba Skin.",
		UDim2.new(1, -110, 0, 40),
		UDim2.fromOffset(94, 68),
		12
	)
	skinDesc.TextWrapped = true
	skinDesc.TextXAlignment = Enum.TextXAlignment.Left
	skinDesc.TextColor3 = Theme.Muted

	button(view, "Trocar Skin", UDim2.fromOffset(160, 120), UDim2.fromOffset(440, 320), function()
		self:_switchTab("Skin")
	end)

	-- (o whoosh da troca de aba fica em _switchTab)

	-- lore inferior
	local bottom = panel(view, UDim2.fromOffset(600, 92), UDim2.fromOffset(0, 460))
	local bottomText = Theme.label(
		bottom,
		"Um jovem marcado por um passado sombrio, e um futuro incerto.",
		UDim2.new(1, -30, 1, 0),
		UDim2.fromOffset(15, 0),
		15
	)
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
	self.ConfigControls.Graphics = toggle(
		card,
		"Modo leve (celulares fracos)",
		UDim2.fromOffset(20, 72),
		self.Settings.Graphics == "Light",
		function(value)
			self:_click()
			self:_saveSettings({ Graphics = value and "Light" or "Normal" })
		end
	)
	section("SOM", 126)
	self.ConfigControls.MasterVolume = slider(
		card,
		"Volume geral",
		UDim2.fromOffset(20, 152),
		self.Settings.MasterVolume,
		function(value)
			self:_saveSettings({ MasterVolume = value })
		end
	)
	self.ConfigControls.MobsVolume = slider(
		card,
		"Som dos mobs",
		UDim2.fromOffset(20, 204),
		self.Settings.MobsVolume,
		function(value)
			self:_saveSettings({ MobsVolume = value })
		end
	)
	section("ACESSIBILIDADE", 262)
	self.ConfigControls.HideNicknames = toggle(
		card,
		"Esconder apelidos dos jogadores",
		UDim2.fromOffset(20, 288),
		self.Settings.HideNicknames,
		function(value)
			self:_click()
			self:_saveSettings({ HideNicknames = value })
		end
	)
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

	-- Direciona direto para personalizacao de skin (sem obrigacao de escolha de genero)
	local categories = {
		{ Id = "Pele", Tip = "Tom de pele" },
		{ Id = "Cabelo", Tip = "Estilo e cor" },
		{ Id = "Camisa", Tip = "Cor da camisa" },
		{ Id = "Calça", Tip = "Cor da calça" },
	}
	for index, entry in ipairs(categories) do
		local target = button(
			column,
			entry.Id,
			UDim2.fromOffset(280, 52),
			UDim2.fromOffset(0, (index - 1) * 64),
			function()
				self:_click()
				self.Category = entry.Id
				self:_skinOptions()
			end
		)
		local tip = Theme.label(target, entry.Tip, UDim2.new(1, -20, 0, 16), UDim2.new(0, 0, 1, -18), 11)
		tip.TextColor3 = Theme.Muted
	end
	local genderLabel = Theme.label(
		column,
		"Genero: " .. tostring(self.SkinChoice.Gender or "N/A"),
		UDim2.fromOffset(280, 18),
		UDim2.fromOffset(0, 262),
		13
	)
	genderLabel.TextXAlignment = Enum.TextXAlignment.Left
	genderLabel.TextColor3 = GOLD
	local locked =
		Theme.label(column, "Estilo disponivel para futuro.", UDim2.fromOffset(280, 18), UDim2.fromOffset(0, 282), 12)
	locked.TextXAlignment = Enum.TextXAlignment.Left
	locked.TextColor3 = Theme.Muted

	local back = button(column, "← " .. (self.Category or "Skin"), UDim2.fromOffset(280, 40), UDim2.new(), function()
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
			local frame = swatch(column, getColor(item), UDim2.fromOffset(38, 38), isSelected(index), function()
				self:_click()
				onPick(index, frame)
			end)
			frame.Position = UDim2.fromOffset(2 + col * 48, startRow + row * 48)
		end
	end

	if self.Category == "Pele" then
		grid(options.Tones, function(item)
			return item.S
		end, function(index)
			return index == self.SkinChoice.Tone
		end, function(index)
			self.SkinChoice.Tone = index
			self:_skinOptions()
		end, 56)
	elseif self.Category == "Camisa" then
		grid(options.ShirtColors, function(item)
			return item.T
		end, function(index)
			return index == self.SkinChoice.Shirt
		end, function(index)
			self.SkinChoice.Shirt = index
			self:_skinOptions()
		end, 56)
	elseif self.Category == "Calça" then
		grid(options.PantsColors, function(item)
			return item.P
		end, function(index)
			return index == self.SkinChoice.Pants
		end, function(index)
			self.SkinChoice.Pants = index
			self:_skinOptions()
		end, 56)
	elseif self.Category == "Cabelo" then
		local title = Theme.label(column, "ESTILO", UDim2.fromOffset(280, 16), UDim2.fromOffset(0, 48), 12)
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextColor3 = GOLD
		for index, style in ipairs(options.HairStyles) do
			local selected = style.Id == self.SkinChoice.HairStyle
			local target = button(
				column,
				style.Name,
				UDim2.fromOffset(132, 34),
				UDim2.fromOffset(((index - 1) % 2) * 144, 68 + ((index - 1) // 2) * 42),
				function()
					self:_click()
					self.SkinChoice.HairStyle = style.Id
					self:_skinOptions()
				end
			)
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
		grid(options.HairColors, function(item)
			return item.H
		end, function(index)
			return index == self.SkinChoice.HairColor
		end, function(index)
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
	local note = Theme.label(
		column,
		"Escolha uma vez: depois de confirmar,\nnao sera possivel trocar o genero.",
		UDim2.fromOffset(280, 44),
		UDim2.fromOffset(0, 176),
		12
	)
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

	-- compatibilidade com nova API multi-imagem
	local frameW = sheet.FrameWidth or 16
	local frameH = sheet.FrameHeight or 32

	-- cada troca de opcao gera uma nova EditableImage: libera a anterior para nao
	-- estourar o limite de memoria do EditableImage
	if self.PreviewImages then
		for _, image in ipairs(self.PreviewImages) do
			if image and image:IsA("Instance") then
				pcall(function()
					image:Destroy()
				end)
			end
		end
	end
	self.PreviewImages = {}

	-- Usa GetFrameImage se disponivel (nova API multi-imagem), senao usa spritesheet antiga
	local hasFrameImage, idleImage = pcall(function()
		if sheet.GetFrameImage then
			return sheet:GetFrameImage("Idle", "Down", 0)
		end
		return nil
	end)

	if hasFrameImage and idleImage and idleImage:IsA("Instance") then
		-- Nova API multi-imagem funcional
		self.PreviewImages = { idleImage }
		self.BigPreview.ImageContent = Content.fromObject(idleImage)
		self.BigPreview.ImageRectOffset = Vector2.zero
		self.BigPreview.ImageRectSize = Vector2.new(frameW, frameH)
		self.SkinPreview.ImageContent = Content.fromObject(idleImage)
		self.SkinPreview.ImageRectOffset = Vector2.zero
		self.SkinPreview.ImageRectSize = Vector2.new(frameW, frameH)
		self.Portrait.ImageContent = Content.fromObject(idleImage)
		self.Portrait.ImageRectOffset = Vector2.zero
		self.Portrait.ImageRectSize = Vector2.new(frameW, frameH)
	else
		-- Fallback: API antiga ou falha na multi-imagem - usa spritesheet base
		if sheet.Image and sheet.Image:IsA("Instance") then
			self.PreviewImages = { sheet.Image }
			if sheet.ArmedImage and sheet.ArmedImage:IsA("Instance") then
				table.insert(self.PreviewImages, sheet.ArmedImage)
			end
			self.BigPreview.ImageContent = Content.fromObject(sheet.Image)
			self.BigPreview.ImageRectOffset = Vector2.zero
			self.BigPreview.ImageRectSize = Vector2.new(frameW, frameH)
			self.SkinPreview.ImageContent = Content.fromObject(sheet.Image)
			self.SkinPreview.ImageRectOffset = Vector2.zero
			self.SkinPreview.ImageRectSize = Vector2.new(frameW, frameH)
			self.Portrait.ImageContent = Content.fromObject(sheet.Image)
			self.Portrait.ImageRectOffset = Vector2.zero
			self.Portrait.ImageRectSize = Vector2.new(frameW, frameH)
		end
	end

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
				if label.Parent and label:IsA("ImageLabel") then
					if sheet.GetFrameImage then
						-- Nova API multi-imagem: substitui a imagem a cada quadro
						local frameImage = nil
						local imgSuccess, result = pcall(function()
							return sheet:GetFrameImage("Idle", "Down", frame)
						end)
						if imgSuccess and result and result:IsA("Instance") then
							frameImage = result
							label.ImageContent = Content.fromObject(frameImage)
							label.ImageRectOffset = Vector2.zero
						end
					else
						-- API antiga: usa ImageRectOffset para cortar a spritesheet
						label.ImageRectOffset = offset
					end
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
	local playRemote = folder and folder:FindFirstChild("Play")

	-- Aguarda o perfil estar pronto no servidor
	local timeout = 5
	local elapsed = 0
	while elapsed < timeout do
		task.wait(0.1)
		elapsed += 0.1
		if self.Player:GetAttribute("ProfileReady") == true then
			break
		end
	end

	-- Salva a skin escolhida
	if save then
		save:FireServer({ Skin = self.SkinChoice })
	end

	-- Aguarda a confirmacao do servidor (ProfileSaveRevision incrementa)
	elapsed = 0
	local initialRevision = self.Player:GetAttribute("ProfileSaveRevision") or 0
	while elapsed < timeout do
		task.wait(0.1)
		elapsed += 0.1
		local currentRevision = self.Player:GetAttribute("ProfileSaveRevision") or 0
		if currentRevision > initialRevision then
			break
		end
	end

	-- Envia o comando Play somente se estiver no menu
	if playRemote then
		playRemote:FireServer({ InMenu = true })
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
		-- Mostra a preview da skin atual mesmo antes da confirmacao
		self:_previewSkin()
		self.PortraitHint.Text = "Prévia da sua aparência"
		self.SkinName.Text = "Aparência atual"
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

--[[
	TarotCards - três cartas de taro no fim de cada onda (Fúria, Vigor e Fôlego),
	desenhadas em pixel art por código, com contagem regressiva de 20 s.
	Sem escolha a tempo, o servidor sorteia uma carta pelo jogador.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local PixelCanvas = require(ReplicatedStorage.Shared.Pixel.PixelCanvas)
local Theme = require(script.Parent.HudTheme)

local TarotCards = {}
TarotCards.__index = TarotCards

local CARD_W, CARD_H = 180, 264
local ART_W, ART_H = 45, 66
local GAP = 26

local INK = Color3.fromRGB(20, 15, 26)
local PAPER = Color3.fromRGB(33, 27, 46)
local PAPER_DARK = Color3.fromRGB(20, 16, 30)
local GOLD = Color3.fromRGB(226, 192, 126)
local GOLD_DARK = Color3.fromRGB(138, 112, 68)
local STAR = Color3.fromRGB(150, 138, 172)

------------------------------------------------------------------------------ desenho das cartas

local function line(canvas, x0, y0, x1, y1, color)
	local dx, dy = math.abs(x1 - x0), math.abs(y1 - y0)
	local sx = x0 < x1 and 1 or -1
	local sy = y0 < y1 and 1 or -1
	local err = dx - dy
	while true do
		canvas:Set(x0, y0, color)
		if x0 == x1 and y0 == y1 then
			break
		end
		local e2 = err * 2
		if e2 > -dy then
			err -= dy
			x0 += sx
		end
		if e2 < dx then
			err += dx
			y0 += sy
		end
	end
end

local function ellipse(canvas, cx, cy, rx, ry, color)
	for y = -ry, ry do
		for x = -rx, rx do
			local nx, ny = x / rx, y / ry
			if nx * nx + ny * ny <= 1 then
				canvas:Set(cx + x, cy + y, color)
			end
		end
	end
end

local function star4(canvas, x, y, color)
	canvas:Set(x, y, color)
	canvas:Set(x - 1, y, color)
	canvas:Set(x + 1, y, color)
	canvas:Set(x, y - 1, color)
	canvas:Set(x, y + 1, color)
end

local function drawBase(accent)
	local canvas = PixelCanvas.new(ART_W, ART_H)
	canvas:Fill(0, 0, ART_W, ART_H, INK)
	canvas:Fill(2, 2, ART_W - 4, ART_H - 4, PAPER)

	-- poeira de estrelas no fundo
	local seed = 7
	for _ = 1, 20 do
		seed = (seed * 13 + 5) % 97
		local x = 4 + seed % (ART_W - 8)
		seed = (seed * 7 + 11) % 97
		local y = 4 + seed % (ART_H - 8)
		canvas:Set(x, y, STAR)
	end

	-- moldura dupla
	canvas:Fill(2, 2, ART_W - 4, 1, GOLD_DARK)
	canvas:Fill(2, ART_H - 3, ART_W - 4, 1, GOLD_DARK)
	canvas:Fill(2, 2, 1, ART_H - 4, GOLD_DARK)
	canvas:Fill(ART_W - 3, 2, 1, ART_H - 4, GOLD_DARK)

	-- faixa do título, divisor e área do texto
	canvas:Fill(4, 4, ART_W - 8, 8, PAPER_DARK)
	canvas:Fill(4, 40, ART_W - 8, 20, PAPER_DARK)
	canvas:Fill(4, 39, ART_W - 8, 1, GOLD_DARK)
	canvas:Fill(4, 60, ART_W - 8, 1, GOLD_DARK)

	-- cantos em losango
	for _, corner in ipairs({ { 3, 3 }, { ART_W - 4, 3 }, { 3, ART_H - 4 }, { ART_W - 4, ART_H - 4 } }) do
		local x, y = corner[1], corner[2]
		canvas:Set(x, y, GOLD)
		canvas:Set(x - 1, y, GOLD_DARK)
		canvas:Set(x + 1, y, GOLD_DARK)
		canvas:Set(x, y - 1, GOLD_DARK)
		canvas:Set(x, y + 1, GOLD_DARK)
	end

	-- pingente central do topo
	canvas:Fill(21, 4, 3, 1, accent)
	canvas:Set(22, 3, GOLD)
	return canvas
end

local function drawFury(canvas)
	local red = Color3.fromRGB(196, 70, 58)
	local orange = Color3.fromRGB(236, 128, 62)
	local yellow = Color3.fromRGB(255, 204, 110)

	for i = 0, 11 do
		local angle = math.rad(i * 30)
		local x0 = math.floor(22 + math.cos(angle) * 9 + 0.5)
		local y0 = math.floor(25 + math.sin(angle) * 9 + 0.5)
		local x1 = math.floor(22 + math.cos(angle) * 12 + 0.5)
		local y1 = math.floor(25 + math.sin(angle) * 12 + 0.5)
		line(canvas, x0, y0, x1, y1, orange)
	end
	ellipse(canvas, 22, 25, 8, 8, red)
	ellipse(canvas, 22, 25, 6, 6, orange)
	ellipse(canvas, 22, 25, 4, 4, yellow)
	-- cara do sol
	canvas:Set(20, 24, INK)
	canvas:Set(24, 24, INK)
	canvas:Fill(21, 27, 3, 1, INK)

	-- espada atravessada
	line(canvas, 10, 38, 34, 14, Color3.fromRGB(216, 226, 240))
	line(canvas, 11, 39, 35, 15, Color3.fromRGB(158, 168, 190))
	line(canvas, 11, 33, 16, 38, GOLD)
	canvas:Set(9, 39, GOLD_DARK)
end

local function drawVigor(canvas)
	local green = Color3.fromRGB(104, 186, 112)
	local light = Color3.fromRGB(176, 232, 160)
	local dark = Color3.fromRGB(62, 122, 72)

	local heart = {
		".XXX.XXX.",
		"XXXXXXXXX",
		"XXXXXXXXX",
		".XXXXXXX.",
		"..XXXXX..",
		"...XXX...",
		"....X....",
	}
	for row, text in ipairs(heart) do
		for col = 1, #text do
			if string.sub(text, col, col) == "X" then
				canvas:Set(17 + col, 18 + row, green)
			end
		end
	end
	canvas:Set(19, 20, light)
	canvas:Set(20, 20, light)
	canvas:Set(19, 21, light)

	-- caule e folhas
	line(canvas, 22, 34, 22, 38, dark)
	ellipse(canvas, 18, 36, 3, 2, dark)
	ellipse(canvas, 26, 37, 3, 2, dark)
end

local function drawBreath(canvas)
	local pale = Color3.fromRGB(176, 214, 244)
	local blue = Color3.fromRGB(110, 170, 220)

	-- lua crescente
	ellipse(canvas, 21, 24, 9, 9, pale)
	ellipse(canvas, 25, 22, 8, 8, PAPER)
	canvas:Set(17, 22, blue)
	canvas:Set(18, 28, blue)
	canvas:Set(15, 26, blue)

	star4(canvas, 33, 16, pale)
	star4(canvas, 35, 25, pale)
	star4(canvas, 12, 16, pale)

	-- vento
	line(canvas, 10, 33, 20, 33, blue)
	line(canvas, 14, 36, 26, 36, blue)
	line(canvas, 18, 38, 30, 38, blue)
end

local MOTIFS = { Fury = drawFury, Vigor = drawVigor, Breath = drawBreath }
local artCache = {}

local function buildCardArt(category)
	local cached = artCache[category.Id]
	if cached then
		return cached
	end
	local canvas = drawBase(category.Color or GOLD)
	local motif = MOTIFS[category.Id]
	if motif then
		motif(canvas)
	end
	local image = canvas:ToEditableImage()
	artCache[category.Id] = image
	return image
end

-- Exposto para inspecionar a arte no Studio durante os testes de pixel.
function TarotCards.ArtFor(category)
	return buildCardArt(category)
end

------------------------------------------------------------------------------ interface

local function makeBar(parent, width, position)
	local track = Theme.block(parent, UDim2.fromOffset(width, 5), position, Theme.Track)
	track.BorderSizePixel = 0
	local fill = Theme.block(track, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), GOLD)
	fill.BorderSizePixel = 0
	return fill
end

function TarotCards.new(choiceRemote)
	local self = setmetatable({
		ChoiceRemote = choiceRemote,
		Cards = {},
		Options = nil,
		Countdown = 0,
		Total = 0,
		Owner = nil,
		Resolved = nil,
		Open = false,
	}, TarotCards)

	local gui = Instance.new("ScreenGui")
	gui.Name = "TarotCards"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 30
	gui.IgnoreGuiInset = true
	gui.Enabled = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	self.Gui = gui

	local overlay = Instance.new("Frame")
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Color3.fromRGB(8, 6, 12)
	overlay.BackgroundTransparency = 0.45
	overlay.BorderSizePixel = 0
	overlay.Parent = gui
	self.Overlay = overlay

	local title = Theme.label(overlay, "AS CARTAS DO DESTINO", UDim2.new(1, 0, 0, 34), UDim2.new(0, 0, 0, 26), 27)
	title.TextColor3 = GOLD
	title.TextStrokeColor3 = INK
	title.TextStrokeTransparency = 0.3

	local subtitle = Theme.label(overlay, "", UDim2.new(1, 0, 0, 20), UDim2.new(0, 0, 0, 62), 15)
	subtitle.Name = "Subtitle"
	subtitle.TextColor3 = Theme.Muted
	self.Subtitle = subtitle

	local barWidth = 360
	local bar = makeBar(overlay, barWidth, UDim2.new(0.5, -barWidth / 2, 0, 92))
	self.BarFill = bar

	local timer = Theme.label(overlay, "", UDim2.new(0, 90, 0, 24), UDim2.new(0.5, 12, 0, 88), 16)
	timer.TextXAlignment = Enum.TextXAlignment.Left
	timer.TextColor3 = GOLD
	self.TimerLabel = timer

	local row = Instance.new("Frame")
	row.Name = "Cards"
	row.AnchorPoint = Vector2.new(0.5, 0.5)
	row.Position = UDim2.fromScale(0.5, 0.57)
	row.Size = UDim2.fromOffset(CARD_W * 3 + GAP * 2, CARD_H)
	row.BackgroundTransparency = 1
	row.Parent = overlay
	self.Row = row

	for index = 1, 3 do
		local card = Instance.new("Frame")
		card.Name = "Card" .. index
		card.AnchorPoint = Vector2.new(0, 0.5)
		card.Position = UDim2.new(0, (index - 1) * (CARD_W + GAP), 0.5, 0)
		card.Size = UDim2.fromOffset(CARD_W, CARD_H)
		card.BackgroundColor3 = INK
		card.BorderSizePixel = 0
		card.Parent = row

		local scale = Instance.new("UIScale")
		scale.Parent = card

		local face = Instance.new("ImageLabel")
		face.Name = "Face"
		face.Size = UDim2.fromScale(1, 1)
		face.BackgroundTransparency = 1
		face.ResampleMode = Enum.ResamplerMode.Pixelated
		face.Parent = card

		local stroke = Instance.new("UIStroke")
		stroke.Color = GOLD
		stroke.Thickness = 2
		stroke.Transparency = 1
		stroke.Parent = card

		local categoryLabel = Theme.label(card, "", UDim2.new(1, 0, 0, 20), UDim2.new(0, 0, 0, 22), 16)
		categoryLabel.Name = "Category"
		categoryLabel.TextColor3 = GOLD

		local nameLabel = Theme.label(card, "", UDim2.new(1, 0, 0, 20), UDim2.new(0, 0, 0, 170), 15)
		nameLabel.Name = "OptionName"
		nameLabel.TextColor3 = Theme.Text
		nameLabel.TextStrokeColor3 = INK

		local descLabel = Theme.label(card, "", UDim2.new(1, -20, 0, 44), UDim2.new(0, 10, 0, 192), 9)
		descLabel.Name = "OptionDesc"
		descLabel.TextColor3 = Theme.Muted
		descLabel.TextWrapped = true
		descLabel.TextYAlignment = Enum.TextYAlignment.Top

		local button = Instance.new("TextButton")
		button.Name = "Choose"
		button.Size = UDim2.fromScale(1, 1)
		button.BackgroundTransparency = 1
		button.Text = ""
		button.AutoButtonColor = false
		button.Parent = card

		local entry = {
			Frame = card,
			Scale = scale,
			Face = face,
			Stroke = stroke,
			Category = categoryLabel,
			Name = nameLabel,
			Description = descLabel,
			Button = button,
		}
		self.Cards[index] = entry

		-- InputBegan (e não Activated): só um pressionar novo escolhe, releases
		-- pendentes de cliques anteriores não podem resolver a carta sozinhos.
		button.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
				or input.KeyCode == Enum.KeyCode.ButtonA
			then
				self:_choose(index)
			end
		end)
		button.MouseEnter:Connect(function()
			if self.Open and not self.Resolved then
				self:_hover(index, true)
			end
		end)
		button.MouseLeave:Connect(function()
			self:_hover(index, false)
		end)
	end

	return self
end

function TarotCards:_hover(index, on)
	local entry = self.Cards[index]
	if not entry then
		return
	end
	local info = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(entry.Scale, info, { Scale = on and 1.05 or 1 }):Play()
	TweenService:Create(entry.Stroke, info, { Transparency = on and 0.15 or 1 }):Play()
end

function TarotCards:_choose(index)
	if not self.Open or self.Resolved then
		return
	end
	if Players.LocalPlayer.UserId ~= self.Owner then
		return
	end
	self.Resolved = index
	self.Countdown = 0
	self.Subtitle.Text = "Carta escolhida..."
	self.ChoiceRemote:FireServer(index)
	for i, entry in ipairs(self.Cards) do
		entry.Button.Active = false
		entry.Stroke.Transparency = i == index and 0.1 or 0.85
		entry.Face.ImageTransparency = i == index and 0 or 0.55
	end
end

function TarotCards:Show(data)
	local options = data.Options or {}
	self.Options = options
	self.Total = data.Countdown or 20
	self.Countdown = self.Total
	self.Owner = data.Owner
	self.Resolved = nil
	self.Open = true

	for index, entry in ipairs(self.Cards) do
		local option = options[index]
		if option then
			entry.Face.ImageContent = Content.fromObject(buildCardArt({
				Id = option.CategoryId or ({ "Fury", "Vigor", "Breath" })[index],
				Color = option.Color,
			}))
			entry.Category.Text = option.Category or ""
			entry.Category.TextColor3 = option.Color or GOLD
			entry.Name.Text = option.Name or ""
			entry.Description.Text = option.Description or ""
			entry.Face.ImageTransparency = 0
			entry.Stroke.Transparency = 1
			entry.Button.Active = true
			entry.Scale.Scale = 0.92
			TweenService:Create(entry.Scale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Scale = 1,
			}):Play()
		end
	end

	self.Subtitle.Text = Players.LocalPlayer.UserId == self.Owner and "escolha uma carta"
		or "aguardando a escolha do jogador"
	self.TimerLabel.TextColor3 = GOLD
	self.Gui.Enabled = true
	self.Overlay.BackgroundTransparency = 1
	TweenService:Create(self.Overlay, TweenInfo.new(0.25), { BackgroundTransparency = 0.45 }):Play()
end

function TarotCards:Resolve(data)
	if not self.Open then
		return
	end
	self.Open = false
	self.Resolved = data.Index
	self.Subtitle.Text = data.Auto and "o destino escolheu por você" or "carta escolhida"
	for i, entry in ipairs(self.Cards) do
		entry.Button.Active = false
		entry.Stroke.Transparency = i == data.Index and 0.1 or 0.85
		entry.Face.ImageTransparency = i == data.Index and 0 or 0.55
	end
	task.delay(1.1, function()
		if self.Open then
			return
		end
		TweenService:Create(self.Overlay, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
		task.wait(0.3)
		self.Gui.Enabled = false
	end)
end

function TarotCards:Update(dt)
	if not self.Open or self.Resolved then
		return
	end
	self.Countdown = math.max(0, self.Countdown - dt)
	local remaining = math.ceil(self.Countdown)
	self.TimerLabel.Text = remaining .. " s"
	self.BarFill.Size = UDim2.fromScale(self.Total > 0 and self.Countdown / self.Total or 0, 1)
	if remaining <= 5 then
		local pulse = 0.5 + 0.5 * math.sin(os.clock() * 10)
		self.TimerLabel.TextColor3 = Color3.fromRGB(255, 120, 100)
		self.BarFill.BackgroundColor3 = Color3.fromRGB(214, 86, 74)
		self.TimerLabel.TextTransparency = pulse * 0.35
	else
		self.TimerLabel.TextTransparency = 0
	end
	if remaining <= 0 then
		self.Subtitle.Text = "o destino escolhe..."
	end
end

return TarotCards

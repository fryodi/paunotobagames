--[[
	TarotCards - três cartas de taro no fim de cada onda (Fúria, Vigor e Fôlego),
	desenhadas em pixel art por código, com contagem regressiva de 20 s.
	Sem escolha a tempo, o servidor sorteia uma carta pelo jogador.
	Ao passar o mouse a carta se inclina, o fundo embaça e um painel ao lado
	mostra os detalhes em fonte maior.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local PixelCanvas = require(ReplicatedStorage.Shared.Pixel.PixelCanvas)
local Theme = require(script.Parent.HudTheme)

local TarotCards = {}
TarotCards.__index = TarotCards

local CARD_W, CARD_H = 225, 330
local GAP = 30
local ART_W, ART_H = 45, 66
local PANEL_W, PANEL_H = 400, 344

local INK = Color3.fromRGB(20, 15, 26)
local PAPER = Color3.fromRGB(33, 27, 46)
local PAPER_DARK = Color3.fromRGB(20, 16, 30)
local GOLD = Color3.fromRGB(226, 192, 126)
local GOLD_DARK = Color3.fromRGB(138, 112, 68)
local STAR = Color3.fromRGB(150, 138, 172)

local FAST = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SMOOTH = TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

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

function TarotCards.new(choiceRemote, audio)
	local self = setmetatable({
		ChoiceRemote = choiceRemote,
		Audio = audio,
		Cards = {},
		Options = nil,
		Countdown = 0,
		Total = 0,
		Owner = nil,
		Resolved = nil,
		Hovered = nil,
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

	-- clarão curto quando as cartas aparecem
	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = GOLD
	flash.BackgroundTransparency = 1
	flash.BorderSizePixel = 0
	flash.ZIndex = 20
	flash.Parent = overlay
	self.Flash = flash

	local title = Theme.label(overlay, "AS CARTAS DO DESTINO", UDim2.new(1, 0, 0, 34), UDim2.new(0, 0, 0, 22), 27)
	title.TextColor3 = GOLD
	title.TextStrokeColor3 = INK
	title.TextStrokeTransparency = 0.3

	local subtitle = Theme.label(overlay, "", UDim2.new(1, 0, 0, 20), UDim2.new(0, 0, 0, 58), 15)
	subtitle.Name = "Subtitle"
	subtitle.TextColor3 = Theme.Muted
	self.Subtitle = subtitle

	local barWidth = 360
	local track = Theme.block(overlay, UDim2.fromOffset(barWidth, 5), UDim2.new(0.5, -barWidth / 2, 0, 88), Theme.Track)
	track.BorderSizePixel = 0
	local bar = Theme.block(track, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), GOLD)
	bar.BorderSizePixel = 0
	self.BarFill = bar

	local timer = Theme.label(overlay, "", UDim2.new(0, 90, 0, 24), UDim2.new(0.5, 190, 0, 84), 16)
	timer.TextXAlignment = Enum.TextXAlignment.Left
	timer.TextColor3 = GOLD
	self.TimerLabel = timer

	-- painel de informações (aparece ao lado da carta em foco)
	local info = Instance.new("CanvasGroup")
	info.Name = "CardInfo"
	info.AnchorPoint = Vector2.new(0, 0.5)
	info.Position = UDim2.new(0, 24, 0.5, 0)
	info.Size = UDim2.fromOffset(PANEL_W, PANEL_H)
	info.BackgroundColor3 = PAPER
	info.BackgroundTransparency = 0.06
	info.BorderSizePixel = 0
	info.GroupTransparency = 1
	info.Visible = false
	info.ZIndex = 6
	info.Parent = overlay
	self.InfoPanel = info

	Theme.trim(info, true)
	local infoStroke = info:FindFirstChildOfClass("UIStroke")
	if infoStroke then
		infoStroke.Color = GOLD_DARK
	end

	local header = Theme.label(info, "INFORMAÇÕES DA CARTA", UDim2.new(1, -36, 0, 18), UDim2.fromOffset(18, 14), 13)
	header.TextColor3 = Theme.Muted
	header.TextXAlignment = Enum.TextXAlignment.Left
	local infoName = Theme.label(info, "", UDim2.new(1, -36, 0, 34), UDim2.fromOffset(18, 38), 24)
	infoName.Name = "InfoName"
	infoName.TextXAlignment = Enum.TextXAlignment.Left
	infoName.TextColor3 = GOLD
	infoName.TextStrokeColor3 = INK
	local infoDesc = Theme.label(info, "", UDim2.new(1, -36, 0, 96), UDim2.fromOffset(18, 86), 17)
	infoDesc.Name = "InfoDesc"
	infoDesc.TextXAlignment = Enum.TextXAlignment.Left
	infoDesc.TextYAlignment = Enum.TextYAlignment.Top
	infoDesc.TextWrapped = true
	infoDesc.TextColor3 = Theme.Text
	local infoDetails = Theme.label(info, "", UDim2.new(1, -36, 0, 120), UDim2.fromOffset(18, 186), 15)
	infoDetails.Name = "InfoDetails"
	infoDetails.TextXAlignment = Enum.TextXAlignment.Left
	infoDetails.TextYAlignment = Enum.TextYAlignment.Top
	infoDetails.TextWrapped = true
	infoDetails.TextColor3 = Theme.Muted
	local infoHint = Theme.label(info, "clique na carta para escolher", UDim2.new(1, -36, 0, 18), UDim2.new(0, 18, 1, -30), 12)
	infoHint.TextXAlignment = Enum.TextXAlignment.Left
	infoHint.TextColor3 = Theme.Stone
	self.InfoName = infoName
	self.InfoDesc = infoDesc
	self.InfoDetails = infoDetails

	local row = Instance.new("Frame")
	row.Name = "Cards"
	row.AnchorPoint = Vector2.new(0.5, 0.5)
	row.Position = UDim2.fromScale(0.5, 0.56)
	row.Size = UDim2.fromOffset(CARD_W * 3 + GAP * 2, CARD_H)
	row.BackgroundTransparency = 1
	row.Parent = overlay
	self.Row = row

	-- o painel fica dentro da fileira com ZIndex abaixo da carta em foco (8)
	-- e acima das outras (1), para nunca cobrir a carta que está sendo lida
	info.Parent = row
	info.ZIndex = 4

	for index = 1, 3 do
		local card = Instance.new("CanvasGroup")
		card.Name = "Card" .. index
		card.AnchorPoint = Vector2.new(0, 0.5)
		card.Position = UDim2.new(0, (index - 1) * (CARD_W + GAP), 0.5, 0)
		card.Size = UDim2.fromOffset(CARD_W, CARD_H)
		card.BackgroundColor3 = INK
		card.BorderSizePixel = 0
		card.GroupTransparency = 1
		card.ZIndex = 1
		card.Parent = row

		local scale = Instance.new("UIScale")
		scale.Parent = card

		local face = Instance.new("ImageLabel")
		face.Name = "Face"
		face.Size = UDim2.fromScale(1, 1)
		face.BackgroundTransparency = 1
		face.ResampleMode = Enum.ResamplerMode.Pixelated
		face.ZIndex = 1
		face.Parent = card

		local stroke = Instance.new("UIStroke")
		stroke.Color = GOLD
		stroke.Thickness = 2
		stroke.Transparency = 1
		stroke.Parent = card

		local categoryLabel = Theme.label(card, "", UDim2.new(1, 0, 0, 22), UDim2.new(0, 0, 0, 22), 19)
		categoryLabel.Name = "Category"
		categoryLabel.TextColor3 = GOLD
		categoryLabel.ZIndex = 2

		local nameLabel = Theme.label(card, "", UDim2.new(1, 0, 0, 24), UDim2.new(0, 0, 0, 205), 18)
		nameLabel.Name = "OptionName"
		nameLabel.TextColor3 = Theme.Text
		nameLabel.TextStrokeColor3 = INK
		nameLabel.ZIndex = 2

		local descLabel = Theme.label(card, "", UDim2.new(1, -24, 0, 60), UDim2.new(0, 12, 0, 232), 13)
		descLabel.Name = "OptionDesc"
		descLabel.TextColor3 = Theme.Muted
		descLabel.TextWrapped = true
		descLabel.TextYAlignment = Enum.TextYAlignment.Top
		descLabel.ZIndex = 2

		local button = Instance.new("TextButton")
		button.Name = "Choose"
		button.Size = UDim2.fromScale(1, 1)
		button.BackgroundTransparency = 1
		button.Text = ""
		button.AutoButtonColor = false
		button.ZIndex = 3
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
			self:_hover(index, true)
		end)
		button.MouseLeave:Connect(function()
			self:_hover(index, false)
		end)
	end

	return self
end

function TarotCards:_blur(size)
	local blur = Lighting:FindFirstChild("TarotBlur")
	if not blur then
		if size <= 0 then
			return
		end
		blur = Instance.new("BlurEffect")
		blur.Name = "TarotBlur"
		blur.Size = 0
		blur.Parent = Lighting
	end
	TweenService:Create(blur, SMOOTH, { Size = size }):Play()
end

function TarotCards:_fillInfo(option)
	self.InfoName.Text = (option.Category or "") .. " · " .. (option.Name or "")
	self.InfoName.TextColor3 = option.Color or GOLD
	self.InfoDesc.Text = option.Description or ""
	local details = {}
	for _, detail in ipairs(option.Details or {}) do
		table.insert(details, "• " .. detail)
	end
	self.InfoDetails.Text = table.concat(details, "\n")
end

function TarotCards:_hover(index, on)
	if not self.Open or self.Resolved then
		return
	end
	if on and self.Hovered == index then
		return
	end
	if not on and self.Hovered ~= index then
		return
	end
	self.Hovered = on and index or nil

	-- painel ao lado da carta, sempre dentro da tela
	if on then
		self:_fillInfo(self.Options and self.Options[index] or {})
		local card = self.Cards[index].Frame
		local cardPos, cardSize = card.AbsolutePosition, card.AbsoluteSize
		local viewport = self.Gui.AbsoluteSize
		-- a carta em foco cresce 1,14x; usa o tamanho já ampliado para não cobrir o painel
		local hoveredW = cardSize.X * 1.14
		local left = cardPos.X + hoveredW + 20
		if left + PANEL_W > viewport.X - 20 then
			left = cardPos.X - PANEL_W - 20
		end
		left = math.clamp(left, 20, math.max(20, viewport.X - PANEL_W - 20))
		local rowPos = self.Row.AbsolutePosition
		self.InfoPanel.AnchorPoint = Vector2.new(0, 0.5)
		self.InfoPanel.Position = UDim2.fromOffset(left - rowPos.X, cardPos.Y + cardSize.Y / 2 - rowPos.Y)
		self.InfoPanel.Visible = true
		TweenService:Create(self.InfoPanel, FAST, { GroupTransparency = 0 }):Play()
		if self.Audio then
			self.Audio:PlayCardHover()
		end
	end

	self:_blur(on and 12 or 0)

	for i, entry in ipairs(self.Cards) do
		local focused = on and i == index
		entry.Frame.ZIndex = focused and 8 or 1
		TweenService:Create(entry.Scale, FAST, { Scale = focused and 1.14 or (on and 0.94 or 1) }):Play()
		TweenService:Create(entry.Frame, FAST, { Rotation = focused and -6 or 0 }):Play()
		TweenService:Create(entry.Frame, FAST, { GroupTransparency = (on and not focused) and 0.62 or 0 }):Play()
		TweenService:Create(entry.Stroke, FAST, { Transparency = focused and 0.1 or 1 }):Play()
	end

	if not on then
		TweenService:Create(self.InfoPanel, FAST, { GroupTransparency = 1 }):Play()
		task.delay(0.18, function()
			if not self.Hovered then
				self.InfoPanel.Visible = false
			end
		end)
	end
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
	self.Subtitle.Text = "carta escolhida"
	if self.Audio then
		self.Audio:PlayItemReceived()
	end
	self.ChoiceRemote:FireServer(index)
	for i, entry in ipairs(self.Cards) do
		entry.Button.Active = false
		entry.Stroke.Transparency = i == index and 0.1 or 0.85
	end
end

function TarotCards:Show(data)
	local options = data.Options or {}
	self.Options = options
	self.Total = data.Countdown or 20
	self.Countdown = self.Total
	self.Owner = data.Owner
	self.Resolved = nil
	self.Hovered = nil
	self.Open = true
	self.NextWaveAt = nil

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
			entry.Stroke.Transparency = 1
			entry.Button.Active = true
			entry.Frame.Rotation = 10
			entry.Scale.Scale = 0.85
			entry.Frame.GroupTransparency = 1
			local delay = 0.07 * (index - 1)
			TweenService:Create(entry.Frame, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, delay), {
				Rotation = 0,
			}):Play()
			TweenService:Create(entry.Scale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, delay), {
				Scale = 1,
			}):Play()
			TweenService:Create(entry.Frame, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delay), {
				GroupTransparency = 0,
			}):Play()
		end
	end

	-- clarão de entrada
	self.Flash.BackgroundTransparency = 0.55
	TweenService:Create(self.Flash, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1,
	}):Play()

	if self.Audio then
		self.Audio:PlayCardFan()
	end

	self.Subtitle.Text = Players.LocalPlayer.UserId == self.Owner and "escolha uma carta"
		or "aguardando a escolha do jogador"
	self.TimerLabel.Visible = true
	self.TimerLabel.TextColor3 = GOLD
	self.BarFill.BackgroundColor3 = GOLD
	self.BarFill.Size = UDim2.fromScale(1, 1)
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
	self.Hovered = nil
	self:_blur(0)
	self.InfoPanel.Visible = false
	self.InfoPanel.GroupTransparency = 1
	self.TimerLabel.Visible = false
	self.NextWaveAt = os.clock() + (data.NextWave or 3.5)
	self.Subtitle.Text = data.Auto and "o destino escolheu por você" or "carta escolhida"

	if self.Audio then
		self.Audio:PlaySwordDraw()
	end

	for i, entry in ipairs(self.Cards) do
		entry.Button.Active = false
		entry.Frame.ZIndex = i == data.Index and 8 or 1
		entry.Stroke.Transparency = i == data.Index and 0.1 or 0.85
		if i == data.Index then
			-- a carta escolhida gira uma vez
			entry.Frame.Rotation = 0
			TweenService:Create(entry.Frame, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Rotation = 360,
			}):Play()
			TweenService:Create(entry.Scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Scale = 1.18,
			}):Play()
			task.delay(0.4, function()
				TweenService:Create(entry.Scale, SMOOTH, { Scale = 1.06 }):Play()
			end)
		else
			TweenService:Create(entry.Frame, FAST, { GroupTransparency = 0.62 }):Play()
			TweenService:Create(entry.Scale, FAST, { Scale = 0.94 }):Play()
		end
	end
end

function TarotCards:Update(dt)
	if self.Resolved then
		if not self.NextWaveAt then
			return
		end
		local remaining = math.max(0, self.NextWaveAt - os.clock())
		self.Subtitle.Text = string.format("próxima onda em %.1f s", remaining)
		if remaining <= 0 then
			self.NextWaveAt = nil
			TweenService:Create(self.Overlay, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
			task.delay(0.25, function()
				self.Gui.Enabled = false
			end)
		end
		return
	end
	if not self.Open then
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

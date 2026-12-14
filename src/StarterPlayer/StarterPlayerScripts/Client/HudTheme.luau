-- Acabamento das placas do HUD. Os ornamentos e símbolos são desenhados com pixels de UI.
local HudTheme = {}

HudTheme.Ink = Color3.fromRGB(15, 16, 15)
HudTheme.Panel = Color3.fromRGB(27, 29, 27)
HudTheme.Track = Color3.fromRGB(12, 14, 13)
HudTheme.Gold = Color3.fromRGB(224, 190, 125)
HudTheme.Text = Color3.fromRGB(243, 226, 194)
HudTheme.Muted = Color3.fromRGB(180, 170, 145)
HudTheme.Stone = Color3.fromRGB(107, 97, 76)
HudTheme.Font = Enum.Font.Garamond

function HudTheme.block(parent, size, position, color)
	local block = Instance.new("Frame")
	block.Size = size
	block.Position = position
	block.BackgroundColor3 = color
	block.BorderSizePixel = 0
	block.Parent = parent
	return block
end

function HudTheme.label(parent, text, size, position, textSize)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = size
	label.Position = position
	label.Font = HudTheme.Font
	label.TextColor3 = HudTheme.Text
	label.TextSize = textSize
	label.Text = text
	label.Parent = parent
	return label
end

function HudTheme.button(parent, name, text, size, position)
	local button = Instance.new("TextButton")
	button.Name = name
	button.Size = size
	button.Position = position
	button.BackgroundColor3 = HudTheme.Panel
	button.BorderSizePixel = 0
	button.Font = HudTheme.Font
	button.TextSize = 17
	button.TextColor3 = HudTheme.Text
	button.Text = text
	button.Parent = parent
	return button
end

function HudTheme.trim(panel, leafy)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = 2
	stroke.Color = HudTheme.Stone
	stroke.Parent = panel
	local top = HudTheme.block(panel, UDim2.new(1, -12, 0, 1), UDim2.fromOffset(6, 3), HudTheme.Gold)
	top.BackgroundTransparency = 0.55
	local bottom = HudTheme.block(panel, UDim2.new(1, -12, 0, 1), UDim2.new(0, 6, 1, -4), HudTheme.Stone)
	bottom.BackgroundTransparency = 0.35
	for _, corner in ipairs({ Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) }) do
		local x, y = corner.X, corner.Y
		HudTheme.block(
			panel,
			UDim2.fromOffset(5, 5),
			UDim2.new(x, x == 0 and 2 or -7, y, y == 0 and 2 or -7),
			HudTheme.Gold
		)
		if leafy then
			for i = 1, 4 do
				local direction = x == 0 and 1 or -1
				local leaf = HudTheme.block(
					panel,
					UDim2.fromOffset(4, 4),
					UDim2.new(x, direction * (i * 4 + 2) - 2, y, (y == 0 and 1 or -1) * (i % 2 * 4 - 2) - 2),
					i % 2 == 0 and Color3.fromRGB(106, 117, 62) or Color3.fromRGB(68, 80, 44)
				)
				leaf.ZIndex = panel.ZIndex + 1
			end
		end
	end
end

function HudTheme.fit(gui, panel, width, height, maximum)
	local resize = Instance.new("UIScale")
	resize.Parent = panel
	local function update()
		local viewport = gui.AbsoluteSize
		if viewport.X > 20 and viewport.Y > 20 then
			resize.Scale = math.min(maximum or 1, (viewport.X - 20) / width, (viewport.Y - 20) / height)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	update()
	return resize
end

local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local raster = script.Parent:WaitForChild("HudRaster")
local images = {}

function HudTheme.useArt(label, name)
	local image = images[name]
	if not image then
		local data = require(raster[name])
		local chunks = table.create(data.Chunks)
		for index = 1, data.Chunks do
			chunks[index] = require(raster[name .. "_" .. index])
		end
		local compressed = EncodingService:Base64Decode(buffer.fromstring(table.concat(chunks)))
		local pixels = EncodingService:DecompressBuffer(compressed, Enum.CompressionAlgorithm.Zstd)
		local size = Vector2.new(data.Width, data.Height)
		image = assert(AssetService:CreateEditableImage({ Size = size }), "Memória de imagem insuficiente")
		image:WritePixelsBuffer(Vector2.zero, size, pixels)
		images[name] = image
	end
	label.ImageContent = Content.fromObject(image)
	label.ResampleMode = Enum.ResamplerMode.Pixelated
end

function HudTheme.art(parent, name, size, position)
	local label = Instance.new("ImageLabel")
	label.Name = name .. "Art"
	label.BackgroundTransparency = 1
	label.Size = size or UDim2.fromScale(1, 1)
	label.Position = position or UDim2.new()
	HudTheme.useArt(label, name)
	label.Parent = parent
	return label
end

function HudTheme.cover(parent)
	local cover = HudTheme.block(parent, UDim2.fromScale(1, 1), UDim2.fromScale(1, 0), HudTheme.Track)
	cover.AnchorPoint = Vector2.new(1, 0)
	return cover
end

function HudTheme.setCover(cover, ratio)
	ratio = math.clamp(ratio or 0, 0, 1)
	-- Encaixe exato nas pontas: a cobertura é um retângulo escuro ancorado à direita e
	-- qualquer fração de pixel continua desenhando uma faixa visível no fim da barra.
	-- Por isso cheio/vazio têm de virar exatamente 0/1, não "quase".
	if ratio >= 0.999 then
		cover.Size = UDim2.fromScale(0, 1)
	elseif ratio <= 0.001 then
		cover.Size = UDim2.fromScale(1, 1)
	else
		cover.Size = UDim2.fromScale(1 - ratio, 1)
	end
end

return HudTheme

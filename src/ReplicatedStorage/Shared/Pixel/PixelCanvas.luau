--[[
	PixelCanvas — tela RGBA simples em memória (buffer) usada para "pintar" pixel art por código
	e convertê-la em EditableImage. Coordenadas começam em 0,0 (canto superior esquerdo).
]]

local AssetService = game:GetService("AssetService")

local PixelCanvas = {}
PixelCanvas.__index = PixelCanvas

local function toByte(value)
	return math.clamp(math.floor(value * 255 + 0.5), 0, 255)
end

function PixelCanvas.new(width, height)
	return setmetatable({
		Width = width,
		Height = height,
		Buffer = buffer.create(width * height * 4),
	}, PixelCanvas)
end

function PixelCanvas:SetBytes(x, y, r, g, b, a)
	if x < 0 or y < 0 or x >= self.Width or y >= self.Height then
		return
	end
	local i = (y * self.Width + x) * 4
	local buf = self.Buffer
	buffer.writeu8(buf, i, r)
	buffer.writeu8(buf, i + 1, g)
	buffer.writeu8(buf, i + 2, b)
	buffer.writeu8(buf, i + 3, a)
end

function PixelCanvas:Set(x, y, color, alpha)
	self:SetBytes(x, y, toByte(color.R), toByte(color.G), toByte(color.B), alpha or 255)
end

function PixelCanvas:GetPixel(x, y)
	if x < 0 or y < 0 or x >= self.Width or y >= self.Height then
		return 0, 0, 0, 0
	end
	local i = (y * self.Width + x) * 4
	local buf = self.Buffer
	return buffer.readu8(buf, i), buffer.readu8(buf, i + 1), buffer.readu8(buf, i + 2), buffer.readu8(buf, i + 3)
end

function PixelCanvas:Fill(x, y, w, h, color, alpha)
	for py = y, y + h - 1 do
		for px = x, x + w - 1 do
			self:Set(px, py, color, alpha)
		end
	end
end

-- Carimba um desenho descrito em texto ("." = vazio) usando uma paleta de letras.
function PixelCanvas:Stamp(template, ox, oy, palette)
	for row, line in ipairs(template) do
		for col = 1, #line do
			local key = string.sub(line, col, col)
			if key ~= "." then
				local color = palette[key]
				if color then
					self:Set(ox + col - 1, oy + row - 1, color)
				end
			end
		end
	end
end

-- Contorno de 1 px em volta de tudo que for opaco (vizinhança de 4).
function PixelCanvas:AddOutline(color)
	local w, h = self.Width, self.Height
	local toPaint = {}
	for y = 0, h - 1 do
		for x = 0, w - 1 do
			local _, _, _, a = self:GetPixel(x, y)
			if a == 0 then
				local _, _, _, left = self:GetPixel(x - 1, y)
				local _, _, _, right = self:GetPixel(x + 1, y)
				local _, _, _, up = self:GetPixel(x, y - 1)
				local _, _, _, down = self:GetPixel(x, y + 1)
				if left > 0 or right > 0 or up > 0 or down > 0 then
					toPaint[#toPaint + 1] = y * w + x
				end
			end
		end
	end
	for _, index in ipairs(toPaint) do
		self:Set(index % w, index // w, color)
	end
end

-- Compõe outra tela por cima desta ("over"), opcionalmente espelhada na horizontal.
function PixelCanvas:Blit(src, dx, dy, flipX)
	for y = 0, src.Height - 1 do
		for x = 0, src.Width - 1 do
			local r, g, b, a = src:GetPixel(x, y)
			if a > 0 then
				local tx = flipX and (src.Width - 1 - x) or x
				local px, py = dx + tx, dy + y
				if a == 255 then
					self:SetBytes(px, py, r, g, b, 255)
				else
					local dr, dg, db, da = self:GetPixel(px, py)
					local sa, dA = a / 255, da / 255
					local oa = sa + dA * (1 - sa)
					local function mix(s, d)
						return math.floor((s * sa + d * dA * (1 - sa)) / oa + 0.5)
					end
					self:SetBytes(px, py, mix(r, dr), mix(g, dg), mix(b, db), math.floor(oa * 255 + 0.5))
				end
			end
		end
	end
end

-- Amplia por vizinho mais próximo (cada pixel vira um bloco factor x factor).
function PixelCanvas:Upscaled(factor)
	local out = PixelCanvas.new(self.Width * factor, self.Height * factor)
	local srcBuf, dstBuf = self.Buffer, out.Buffer
	local outWidth = out.Width
	for y = 0, self.Height - 1 do
		for x = 0, self.Width - 1 do
			local value = buffer.readu32(srcBuf, (y * self.Width + x) * 4)
			for oy = 0, factor - 1 do
				local rowStart = ((y * factor + oy) * outWidth + x * factor) * 4
				for ox = 0, factor - 1 do
					buffer.writeu32(dstBuf, rowStart + ox * 4, value)
				end
			end
		end
	end
	return out
end

-- Gira uma tela QUADRADA em múltiplos de 90° no sentido horário.
function PixelCanvas:RotatedClockwise(times)
	local n = self.Width
	local current = self
	for _ = 1, times % 4 do
		local out = PixelCanvas.new(n, n)
		for y = 0, n - 1 do
			for x = 0, n - 1 do
				local r, g, b, a = current:GetPixel(x, y)
				if a > 0 then
					out:SetBytes(n - 1 - y, x, r, g, b, a)
				end
			end
		end
		current = out
	end
	return current
end

function PixelCanvas:ToEditableImage()
	local size = Vector2.new(self.Width, self.Height)
	local image = AssetService:CreateEditableImage({ Size = size })
	image:WritePixelsBuffer(Vector2.zero, size, self.Buffer)
	return image
end

return PixelCanvas

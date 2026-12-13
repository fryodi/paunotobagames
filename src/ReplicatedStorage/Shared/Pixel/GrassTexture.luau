--[[
	GrassTexture — gera o tile de grama em pixel art (sem arquivos externos).
	O tile é "seamless": os tufos dão a volta nas bordas, então a repetição não mostra emendas.
]]

local PixelCanvas = require(script.Parent.PixelCanvas)

local C = Color3.fromRGB

local COLORS = {
	Base = C(106, 172, 50),
	BaseLight = C(115, 182, 56),
	BaseDark = C(97, 163, 45),
	BladeDark = C(60, 124, 40),
	BladeMid = C(78, 148, 46),
	BladeLight = C(152, 210, 84),
}

-- Pequenos tufos desenhados à mão: { dx, dy, cor }
local TUFTS = {
	{ { 0, 1, "BladeDark" }, { 1, 0, "BladeDark" }, { 2, 1, "BladeDark" }, { 1, 1, "BladeMid" } },
	{ { 0, 0, "BladeLight" }, { 1, 1, "BladeDark" }, { 2, 2, "BladeDark" } },
	{ { 0, 2, "BladeDark" }, { 0, 1, "BladeDark" }, { 1, 0, "BladeLight" }, { 1, 1, "BladeMid" } },
	{ { 0, 0, "BladeDark" }, { 1, 0, "BladeDark" } },
}

local GrassTexture = {}

-- worldConfig = Config.World. Retorna uma EditableImage já ampliada (pixels nítidos).
function GrassTexture.Build(worldConfig)
	local size = worldConfig.GrassTilePixels
	local rng = Random.new(worldConfig.GrassSeed)
	local tile = PixelCanvas.new(size, size)

	-- 1) base com variação suave em blocos 4x4
	local block = 4
	for by = 0, size / block - 1 do
		for bx = 0, size / block - 1 do
			local roll = rng:NextNumber()
			local color = COLORS.Base
			if roll < 0.2 then
				color = COLORS.BaseDark
			elseif roll < 0.42 then
				color = COLORS.BaseLight
			end
			tile:Fill(bx * block, by * block, block, block, color)
		end
	end

	-- 2) tufos espalhados (com wrap nas bordas)
	local tuftCount = (size * size) // 56
	for _ = 1, tuftCount do
		local pattern = TUFTS[rng:NextInteger(1, #TUFTS)]
		local ox = rng:NextInteger(0, size - 1)
		local oy = rng:NextInteger(0, size - 1)
		for _, px in ipairs(pattern) do
			tile:Set((ox + px[1]) % size, (oy + px[2]) % size, COLORS[px[3]])
		end
	end

	return tile:Upscaled(worldConfig.GrassUpscale):ToEditableImage()
end

return GrassTexture

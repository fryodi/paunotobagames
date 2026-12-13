--[[
	DirtTexture — gera o tile de barro em pixel art (sem arquivos externos).
	O tile é "seamless": pedrinhas, manchas e rachaduras dão a volta nas bordas, então a
	repetição não mostra emendas. Mesmo tamanho/upscale da grama para manter a escala de pixel.
]]

local PixelCanvas = require(script.Parent.PixelCanvas)

local C = Color3.fromRGB

local COLORS = {
	Base = C(139, 90, 60),
	BaseLight = C(153, 102, 69),
	BaseDark = C(124, 79, 52),
	Patch = C(105, 65, 43),
	Crack = C(92, 56, 37),
	Pebble = C(138, 122, 106),
	PebbleLight = C(176, 160, 139),
	PebbleDark = C(112, 100, 87),
}

local DirtTexture = {}

-- worldConfig = Config.World. Retorna uma EditableImage já ampliada (pixels nítidos).
function DirtTexture.Build(worldConfig)
	local size = worldConfig.GrassTilePixels
	local rng = Random.new(worldConfig.DirtSeed)
	local tile = PixelCanvas.new(size, size)

	-- 1) base com variação suave em blocos 4x4
	local block = 4
	for by = 0, size / block - 1 do
		for bx = 0, size / block - 1 do
			local roll = rng:NextNumber()
			local color = COLORS.Base
			if roll < 0.15 then
				color = COLORS.BaseDark
			elseif roll < 0.32 then
				color = COLORS.BaseLight
			end
			tile:Fill(bx * block, by * block, block, block, color)
		end
	end

	-- 2) manchas irregulares de barro mais escuro
	local patchCount = (size * size) // 260
	for _ = 1, patchCount do
		local w = rng:NextInteger(2, 5)
		local h = rng:NextInteger(2, 4)
		local ox = rng:NextInteger(0, size - 1)
		local oy = rng:NextInteger(0, size - 1)
		for y = 0, h - 1 do
			for x = 0, w - 1 do
				local corner = (x == 0 or x == w - 1) and (y == 0 or y == h - 1)
				if not (corner and rng:NextNumber() < 0.55) then
					tile:Set((ox + x) % size, (oy + y) % size, COLORS.Patch)
				end
			end
		end
	end

	-- 3) pedrinhas espalhadas (com wrap nas bordas)
	local pebbleCount = (size * size) // 110
	for _ = 1, pebbleCount do
		local ox = rng:NextInteger(0, size - 1)
		local oy = rng:NextInteger(0, size - 1)
		local roll = rng:NextNumber()
		local color = COLORS.Pebble
		if roll < 0.25 then
			color = COLORS.PebbleLight
		elseif roll < 0.5 then
			color = COLORS.PebbleDark
		end
		tile:Set(ox, oy, color)
		if rng:NextNumber() < 0.6 then
			tile:Set((ox + 1) % size, oy, color)
		end
		if rng:NextNumber() < 0.35 then
			tile:Set(ox, (oy - 1) % size, COLORS.PebbleDark)
		end
		if rng:NextNumber() < 0.3 then
			tile:Set((ox + 1) % size, (oy - 1) % size, COLORS.PebbleLight)
		end
	end

	-- 4) rachaduras/raízes curtas
	local crackCount = (size * size) // 800
	for _ = 1, crackCount do
		local ox = rng:NextInteger(0, size - 1)
		local oy = rng:NextInteger(0, size - 1)
		local len = rng:NextInteger(2, 4)
		local dx = rng:NextInteger(-1, 1)
		local dy = rng:NextInteger(-1, 1)
		if dx == 0 and dy == 0 then
			dx = 1
		end
		for i = 0, len - 1 do
			tile:Set((ox + dx * i) % size, (oy + dy * i) % size, COLORS.Crack)
		end
	end

	-- 5) pontinhos escuros
	local speckCount = (size * size) // 45
	for _ = 1, speckCount do
		tile:Set(rng:NextInteger(0, size - 1), rng:NextInteger(0, size - 1), COLORS.Patch)
	end

	return tile:Upscaled(worldConfig.GrassUpscale):ToEditableImage()
end

return DirtTexture

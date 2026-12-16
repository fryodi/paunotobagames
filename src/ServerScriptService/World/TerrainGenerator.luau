--[[
	TerrainGenerator - gera elevação e terreno base Perlin Noise + fBm
	Output: mapa de elevação normalizado (0-1)
	Compatível com StreamingEnabled via ChunkManager
]]

local TerrainGenerator = {}

-- Função de ruído simples baseada em hash
local function hash(x, y, z)
	local h = x * 37.91 + y * 70.87 + z * 15.11
	return h - math.floor(h)
end

-- Perlin Noise 3D simplificado (usado como TerrainGenerator.perlin)
TerrainGenerator.perlin = function(x, y, z)
	local xi, yi, zi = math.floor(x), math.floor(y), math.floor(z)
	local xf, yf, zf = x - xi, y - yi, z - zi

	local u = xf * xf * (3 - 2 * xf)
	local yf2 = yf * yf * (3 - 2 * yf)
	local zf2 = zf * zf * (3 - 2 * zf)

	local c = {}
	c[0] = hash(xi, yi, zi)
	c[1] = hash(xi + 1, yi, zi)
	c[2] = hash(xi, yi + 1, zi)
	c[3] = hash(xi + 1, yi + 1, zi)
	c[4] = hash(xi, yi, zi + 1)
	c[5] = hash(xi + 1, yi, zi + 1)
	c[6] = hash(xi, yi + 1, zi + 1)
	c[7] = hash(xi + 1, yi + 1, zi + 1)

	local n = 0
	n = n + (1 - u) * (1 - yf2) * (1 - zf2) * c[0]
	n = n + u * (1 - yf2) * (1 - zf2) * c[1]
	n = n + (1 - u) * yf2 * (1 - zf2) * c[2]
	n = n + u * yf2 * (1 - zf2) * c[3]
	n = n + (1 - u) * (1 - yf2) * zf2 * c[4]
	n = n + u * (1 - yf2) * zf2 * c[5]
	n = n + (1 - u) * yf2 * zf2 * c[6]
	n = n + u * yf2 * zf2 * c[7]

	return n * 0.5 + 0.5
end

-- Parâmetros de geração
TerrainGenerator.OCTAVES = 4
TerrainGenerator.PERSISTENCE = 0.5
TerrainGenerator.LACUNARITY = 2.0
TerrainGenerator.SCALE = 0.01
TerrainGenerator.SeaLevel = 0.45

function TerrainGenerator.generateHeightMap(chunkX, chunkZ, chunkSize)
	local map = {}
	local heightMax = 0

	for x = 0, chunkSize - 1 do
		map[x] = {}
		for z = 0, chunkSize - 1 do
			local n = 0
			local amplitude = 1
			local frequency = 1
			local maxVal = 0

			for _octave = 1, TerrainGenerator.OCTAVES do
				local sampleX = (chunkX + x) * TerrainGenerator.SCALE * frequency
				local sampleZ = (chunkZ + z) * TerrainGenerator.SCALE * frequency
				local value = TerrainGenerator.perlin(sampleX, 0, sampleZ) * amplitude
				n = n + value
				maxVal = maxVal + amplitude
				amplitude = amplitude * TerrainGenerator.PERSISTENCE
				frequency = frequency * TerrainGenerator.LACUNARITY
			end

			n = n / maxVal
			map[x][z] = n
			if n > heightMax then
				heightMax = n
			end
		end
	end

	for x = 0, chunkSize - 1 do
		for z = 0, chunkSize - 1 do
			map[x][z] = (map[x][z] - TerrainGenerator.SeaLevel) / (1 - TerrainGenerator.SeaLevel)
			if map[x][z] < 0 then
				map[x][z] = 0
			end
			if map[x][z] > 1 then
				map[x][z] = 1
			end
		end
	end

	return map
end

function TerrainGenerator.elevationToBiome(elevation, moisture)
	local biome = "Plains"
	if elevation < 0.2 then
		if moisture < 0.3 then
			biome = "Desert"
		elseif moisture < 0.7 then
			biome = "Swamp"
		else
			biome = "Tundra"
		end
	elseif elevation < 0.4 then
		if moisture < 0.3 then
			biome = "Desert"
		elseif moisture < 0.7 then
			biome = "Plains"
		else
			biome = "TemperateForest"
		end
	elseif elevation < 0.6 then
		if moisture < 0.3 then
			biome = "AridCanyons"
		elseif moisture < 0.6 then
			biome = "TemperateForest"
		else
			biome = "DenseForest"
		end
	elseif elevation < 0.8 then
		if moisture < 0.3 then
			biome = "SnowyMountains"
		else
			biome = "VolcanicLands"
		end
	else
		if moisture < 0.4 then
			biome = "CorruptedForest"
		else
			biome = "BossArena"
		end
	end
	return biome
end

return TerrainGenerator

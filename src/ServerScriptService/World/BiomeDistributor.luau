--[[
	BiomeDistributor - distribui biomas baseados em elevação (temperature/moisture)
	Recebe mapas de elevação e umidade, retorna máscaras por bioma
	Inclui: Plains, TemperateForest, DenseForest, Swamp, Desert, AridCanyons, 
	Tundra, SnowyMountains, VolcanicLands, CorruptedForest
]]

local BiomeDistributor = {}

BiomeDistributor.BIOME_CONFIG = {
	Plains = { minTemp = 0.6, maxTemp = 1.0, minMoisture = 0.2, maxMoisture = 0.5 },
	TemperateForest = { minTemp = 0.5, maxTemp = 0.8, minMoisture = 0.6, maxMoisture = 0.8 },
	DenseForest = { minTemp = 0.4, maxTemp = 0.7, minMoisture = 0.7, maxMoisture = 1.0 },
	Swamp = { minTemp = 0.3, maxTemp = 0.6, minMoisture = 0.8, maxMoisture = 1.0 },
	Desert = { minTemp = 0.8, maxTemp = 1.0, minMoisture = 0.0, maxMoisture = 0.3 },
	AridCanyons = { minTemp = 0.7, maxTemp = 0.9, minMoisture = 0.1, maxMoisture = 0.4 },
	Tundra = { minTemp = 0.0, maxTemp = 0.4, minMoisture = 0.6, maxMoisture = 1.0 },
	SnowyMountains = { minTemp = 0.0, maxTemp = 0.3, minMoisture = 0.4, maxMoisture = 0.8 },
	VolcanicLands = { minTemp = 0.5, maxTemp = 1.0, minMoisture = 0.1, maxMoisture = 0.4 },
	CorruptedForest = { minTemp = 0.2, maxTemp = 0.5, minMoisture = 0.5, maxMoisture = 0.9 },
}

function BiomeDistributor.getBiome(temperature, moisture)
	local bestBiome = "Plains"
	local bestScore = -1

	for biome, config in pairs(BiomeDistributor.BIOME_CONFIG) do
		local score = 0

		if temperature >= config.minTemp and temperature <= config.maxTemp then
			score = score + 1
		end
		if moisture >= config.minMoisture and moisture <= config.maxMoisture then
			score = score + 1
		end

		if score > bestScore then
			bestScore = score
			bestBiome = biome
		end
	end

	return bestBiome
end

function BiomeDistributor.applyBiomesToChunk(_chunkX, _chunkZ, heightMap, moistureMap)
	local chunkSize = #heightMap
	local biomeMap = {}

	for x = 1, chunkSize do
		biomeMap[x] = {}
		for z = 1, chunkSize do
			local elevation = heightMap[x][z]
			local moisture = moistureMap[x][z] ~= nil and moistureMap[x][z] or 0.5
			local biome = BiomeDistributor.getBiome(elevation, moisture)
			biomeMap[x][z] = biome
		end
	end

	return biomeMap
end

-- Função de ruído Perlin simplificada (baseada no mesmo princípio do TerrainGenerator)
function BiomeDistributor.perlin_simple(x, y, z)
	local n = math.sin(x * 12.9898 + y * 78.233 + z * 45.533) * 43758.5453
	return n - math.floor(n)
end

function BiomeDistributor.generateMoistureMap(chunkX, chunkZ, chunkSize)
	local map = {}

	for x = 1, chunkSize do
		map[x] = {}
		for z = 1, chunkSize do
			local sampleX = (chunkX * 1000 + x) * 0.02
			local sampleZ = (chunkZ * 1000 + z) * 0.02
			local n = BiomeDistributor.perlin_simple(sampleX, 0, sampleZ)
			map[x][z] = (n + 1) / 2
		end
	end

	return map
end

return BiomeDistributor

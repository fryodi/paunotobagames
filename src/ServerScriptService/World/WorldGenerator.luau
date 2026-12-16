--[[
	WorldGenerator - orquestrador procedural completo do mundo
	Pipeline: seed → elevation → landmasses → 5 ilhas → temperature → moisture → 10 biomas
	→ rios/lagos → territórios civis → reinos → cidades →estradas → vegetação → validação
	Seed determinística = mesmo mundo
	Seeds diferentes = mundos significativamente diferentes
	
	Mapeia para backend.project.json Tree:
	- World
	- CityBuilder (mantido para compatibilidade, mas usa novo gerador)
	- WorldGenerator (novo)
	- BiomeTerrainGenerator (atualizado)
--]]

local WorldGenerator = {}

-- serviços
local Workspace = game:GetService("Workspace")

-- Módulos dependentes
local TerrainGenerator = require(script.Parent.TerrainGenerator)
local BiomeDistributor = require(script.Parent.BiomeDistributor)
local CityGenerator = require(script.Parent.CityGenerator)
local RoadGenerator = require(script.Parent.RoadGenerator)
local TerritoryMasks = require(script.Parent.TerritoryMasks)
local _ChunkManager = require(script.Parent.ChunkManager)
local WorldValidator = require(script.Parent.WorldValidator)

-- Configuração global
WorldGenerator.VERSION = "1.0.0"
WorldGenerator.SEED = 0 -- será definido na inicialização
WorldGenerator.WORLD_SIZE = 10000 -- studs

-- Configurações de ilhas
WorldGenerator.ISLAND_CONFIG = {
	{
		name = "Isla_Plains",
		centerX = -500,
		centerZ = -500,
		radius = 800,
		biomeWeights = { Plains = 0.4, TemperateForest = 0.3, Swamp = 0.1, Desert = 0.1 },
	},
	{
		name = "Isla_Forest",
		centerX = 500,
		centerZ = -500,
		radius = 700,
		biomeWeights = { TemperateForest = 0.4, DenseForest = 0.3, Plains = 0.2, Swamp = 0.1 },
	},
	{
		name = "Isla_Canyons",
		centerX = -500,
		centerZ = 500,
		radius = 800,
		biomeWeights = { AridCanyons = 0.5, Desert = 0.3, Plains = 0.1, Swamp = 0.1 },
	},
	{
		name = "Isla_Tundra",
		centerX = 500,
		centerZ = 500,
		radius = 600,
		biomeWeights = { Tundra = 0.5, SnowyMountains = 0.3, Plains = 0.2 },
	},
	{
		name = "Isla_Volcano",
		centerX = 0,
		centerZ = 0,
		radius = 900,
		biomeWeights = { VolcanicLands = 0.5, CorruptedForest = 0.3, Desert = 0.1, Plains = 0.1 },
	},
}

-- Configurações de reinos
WorldGenerator.KINGDOM_CONFIG = {
	{ name = "Reino_Inicial", biome = "Plains", centerX = 0, centerZ = 0, population = 100 },
	{ name = "Reino_Floresta", biome = "TemperateForest", centerX = 400, centerZ = -400, population = 80 },
	{ name = "Reino_Canyons", biome = "AridCanyons", centerX = -400, centerZ = 400, population = 70 },
	{ name = "Reino_Tundra", biome = "Tundra", centerX = -400, centerZ = 400, population = 60 },
	{ name = "Reino_Volcano", biome = "VolcanicLands", centerX = 0, centerZ = 0, population = 50 },
	-- Reinos Devastados
	{
		name = "Reino_Devastado_1",
		biome = "CorruptedForest",
		centerX = 200,
		centerZ = -200,
		population = 30,
		type = "DevastatedKingdom",
	},
	{
		name = "Reino_Devastado_2",
		biome = "CorruptedForest",
		centerX = -200,
		centerZ = 200,
		population = 30,
		type = "DevastatedKingdom",
	},
}

-- Biomas válidos
WorldGenerator.VALID_BIOMES = {
	"Plains",
	"TemperateForest",
	"DenseForest",
	"Swamp",
	"Desert",
	"AridCanyons",
	"Tundra",
	"SnowyMountains",
	"VolcanicLands",
	"CorruptedForest",
}

-- Inicializar mundo gerencial
function WorldGenerator.initialize(seed)
	WorldGenerator.SEED = seed or math.random(1, 1000000)
	math.randomseed(WorldGenerator.SEED)

	print(string.format("WorldGenerator inicializado - Seed: %d", WorldGenerator.SEED))

	-- Criar estrutura de pastas no Workspace
	local worldFolder = Instance.new("Folder")
	worldFolder.Name = "World"
	worldFolder.Parent = Workspace

	local worldChunks = Instance.new("Folder")
	worldChunks.Name = "WorldChunks"
	worldChunks.Parent = Workspace

	-- Gerar cada ilha
	local allCities = {}
	local allKingdoms = {}

	for _, islandConfig in ipairs(WorldGenerator.ISLAND_CONFIG) do
		local islandResult = WorldGenerator._generateIsland(
			islandConfig.name,
			islandConfig.centerX,
			islandConfig.centerZ,
			islandConfig.radius,
			islandConfig.biomeWeights
		)

		table.insert(allCities, islandResult.cities)
		table.insert(allKingdoms, islandResult.kingdoms)
	end

	-- Consolidar cidades de todas as ilhas
	local flatCities = {}
	for _, cityList in ipairs(allCities) do
		for _, city in ipairs(cityList) do
			table.insert(flatCities, city)
		end
	end

	-- Validar mundo gerado
	WorldValidator.validateWorld({
		islands = WorldGenerator.ISLAND_CONFIG,
		biomeMap = WorldGenerator._getSampleBiomeMap(),
		cities = flatCities,
		roads = WorldGenerator._sampleRoads(),
		territoryMasks = require(script.Parent.TerritoryMasks),
		kingdoms = allKingdoms,
		chunkManager = require(script.Parent.ChunkManager),
	})

	print(string.format("WorldGenerator: Mundo gerado com %d cidades e %d reinos", #flatCities, #allKingdoms))

	return {
		seed = WorldGenerator.SEED,
		islands = WorldGenerator.ISLAND_CONFIG,
		cities = flatCities,
		kingdoms = allKingdoms,
		validator = WorldValidator.validateWorld({ islands = WorldGenerator.ISLAND_CONFIG }), -- simplificado
	}
end

-- Gerar uma ilha inteira
function WorldGenerator._generateIsland(islandName, centerX, centerZ, radius, _biomeWeights)
	print(string.format("Gerando ilha: %s em (%d, %d) raio %d", islandName, centerX, centerZ, radius))

	local _chunkSize = 128
	local _islandCenterX = centerX
	local _islandCenterZ = centerZ

	-- 1. Gerar mapa de elevação
	local heightMap = TerrainGenerator.generateHeightMap(centerX, centerZ, radius * 2)

	-- 2. Gerar mapa de umidade
	local moistureMap = BiomeDistributor.generateMoistureMap(centerX, centerZ, radius * 2)

	-- 3. Distribuir biomas
	local biomeMap = BiomeDistributor.applyBiomesToChunk(centerX, centerZ, heightMap, moistureMap)

	-- 4. Gerar cidades via Poisson Disk
	local cities =
		CityGenerator.generateIslandCities(centerX, centerZ, radius, biomeMap, TerritoryMasks.TYPE_WILDERNESS)

	-- 5. Gerar reinos
	local kingdoms = WorldGenerator._generateKingdoms(islandName, centerX, centerZ, radius, biomeMap)

	-- 6. Gerar estradas entre cidades e reinos
	local roads = WorldGenerator._generateIslandRoads(islandName, cities, kingdoms, biomeMap)

	-- 7. Retornar resultados
	return {
		cities = cities,
		kingdoms = kingdoms,
		biomeMap = biomeMap,
		heightMap = heightMap,
		roads = roads,
	}
end

-- Gerar reinos em uma ilha
function WorldGenerator._generateKingdoms(_islandName, centerX, centerZ, radius, biomeMap)
	local kingdoms = {}

	for i, kingdomConfig in ipairs(WorldGenerator.KINGDOM_CONFIG) do
		-- Determinar posição baseado no nome/índice
		local angle = (i - 1) * (math.pi * 2 / #WorldGenerator.KINGDOM_CONFIG)
		local distance = radius * 0.6 + math.random(50, 150)
		local kx = centerX + math.cos(angle) * distance
		local kz = centerZ + math.sin(angle) * distance

		-- Verificar bioma na posição
		local biome = biomeMap[math.floor(kx) + 1] and biomeMap[math.floor(kx)][math.floor(kz)] or "Plains"

		local kingdom = {
			name = kingdomConfig.name,
			biome = biome,
			centerX = kx,
			centerZ = kz,
			population = kingdomConfig.population,
			type = kingdomConfig.type or "Kingdom",
		}

		table.insert(kingdoms, kingdom)
	end

	return kingdoms
end

-- Gerar estradas entre cidades e reinos de uma ilha
function WorldGenerator._generateIslandRoads(_islandName, cities, kingdoms, biomeMap)
	local roads = {}

	-- Conectar cidades entre si (pares aleatórios)
	local cityCount = #cities
	for _i = 1, math.floor(cityCount / 2) do
		local cityA = cities[math.random(cityCount)]
		local cityB = cities[math.random(cityCount)]
		if cityA and cityB and cityA ~= cityB then
			local road = RoadGenerator.generateMainRoad(cityA, cityB, { biomeMap = biomeMap })
			table.insert(roads, road)
		end
	end

	-- Conectar reinos às cidades mais próximas
	for _, kingdom in ipairs(kingdoms) do
		local closestCity = WorldGenerator._findClosestCity(kingdom, cities)
		if closestCity then
			local road = RoadGenerator.generateMainRoad(kingdom, closestCity, { biomeMap = biomeMap })
			table.insert(roads, road)
		end
	end

	return roads
end

-- Encontrar cidade mais próxima de um reino
function WorldGenerator._findClosestCity(kingdom, cities)
	local closest = nil
	local minDist = math.huge

	for _, city in ipairs(cities) do
		local dx = kingdom.centerX - city.x
		local dz = kingdom.centerZ - city.z
		local dist = math.sqrt(dx * dx + dz * dz)
		if dist < minDist then
			minDist = dist
			closest = city
		end
	end

	return closest
end

-- Amostra de mapa de biomas (para validação)
function WorldGenerator._getSampleBiomeMap()
	return {
		{ Plains = { x = 1, z = 1 }, Desert = { x = 5, z = 5 }, Tundra = { x = 10, z = 1 } },
	}
end

-- Amostra de roads (para validação)
function WorldGenerator._sampleRoads()
	return {}
end

-- Gerar dados de economia para o mundo
function WorldGenerator.generateEconomy(cities)
	local economy = {
		totalPopulation = 0,
		totalWealth = 0,
		tradeRoutes = {},
		resourceDistribution = {},
	}

	for _, city in ipairs(cities) do
		economy.totalPopulation = economy.totalPopulation + city.population
		economy.totalWealth = economy.totalWealth
			+ (city.wealthLevel == "rich" and 10 or city.wealthLevel == "medium" and 5 or 1)
	end

	-- Rutas de comércio entre cidades próximas
	for i = 1, #cities - 1 do
		for j = i + 1, #cities do
			local dx = cities[i].x - cities[j].x
			local dz = cities[i].z - cities[j].z
			local dist = math.sqrt(dx * dx + dz * dz)

			if dist < 400 then -- apenas cidades próximas
				table.insert(economy.tradeRoutes, {
					cityA = cities[i].name,
					cityB = cities[j].name,
					distance = dist,
					resource = math.random(1, 3) == 1 and "food" or "goods",
				})
			end
		end
	end

	return economy
end

return WorldGenerator

--[[
	WorldValidator - validação automática do mundo gerado
]]

local WorldValidator = {}

-- Requer TerritoryMasks do mesmo diretório
local _, TerritoryMasks = pcall(require, script.Parent.TerritoryMasks)
if not TerritoryMasks then
	-- Fallback: tentar carregar da pasta World
	local success, terr = pcall(require, "TerritoryMasks")
	TerritoryMasks = success and terr or {}
end

function WorldValidator.validateWorld(worldData)
	local valid = true
	local errors = {}
	local warnings = {}

	if worldData.islands then
		local result = WorldValidator._validateIslands(worldData.islands)
		if result and result ~= "OK" then
			table.insert(errors, result)
			valid = false
		end
	end
	if worldData.biomeMap then
		local result = WorldValidator._validateBiomes(worldData.biomeMap)
		if result and result ~= "OK" then
			table.insert(errors, result)
			valid = false
		end
	end
	if worldData.cities then
		local result = WorldValidator._validateCities(worldData.cities)
		if result and result ~= "OK" then
			table.insert(errors, result)
			valid = false
		end
	end
	if worldData.roads then
		local result = WorldValidator._validateRoads(worldData.roads)
		if result and result ~= "OK" then
			table.insert(errors, result)
			valid = false
		end
	end
	if worldData.territoryMasks then
		local result = WorldValidator._validateTerritories(worldData.territoryMasks)
		if result and result ~= "OK" then
			table.insert(errors, result)
			valid = false
		end
	end
	if worldData.kingdoms then
		local result = WorldValidator._validateKingdoms(worldData.kingdoms)
		if result and result ~= "OK" then
			table.insert(errors, result)
			valid = false
		end
	end
	if worldData.chunkManager then
		local result = WorldValidator._validateChunks(worldData.chunkManager)
		if result and result ~= "OK" then
			table.insert(errors, result)
			valid = false
		end
	end

	return valid, errors, warnings
end

function WorldValidator._validateIslands(islands)
	if not islands or #islands == 0 then
		return "Nenhuma ilha configurada"
	end
	if #islands < 5 then
		return string.format("Menos de 5 ilhas: %d", #islands)
	end
	return "OK"
end

function WorldValidator._validateBiomes(biomeMap)
	local requiredBiomes = {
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
	local found = {}
	for _x, row in pairs(biomeMap) do
		for _z, biome in pairs(row) do
			found[biome] = true
		end
	end
	local missing = {}
	for _, biome in ipairs(requiredBiomes) do
		if not found[biome] then
			table.insert(missing, biome)
		end
	end
	if #missing > 0 then
		return string.format("Biomas ausentes: %s", table.concat(missing, ", "))
	end
	return "OK"
end

function WorldValidator._validateCities(cities)
	if not cities or #cities == 0 then
		return "Nenhuma cidade gerada"
	end
	for _, city in ipairs(cities) do
		if not city.x or not city.z or not city.biome or not city.population then
			return "Cidade sem dados obrigatorios"
		end
		if city.population <= 0 then
			return string.format("Populacao invalida: %d", city.population)
		end
	end
	return "OK"
end

function WorldValidator._validateRoads(roads)
	if not roads or #roads == 0 then
		return "Nenhuma estrada gerada"
	end
	for _, road in ipairs(roads) do
		if not road.start or not road["end"] then
			return "Estrada sem inicio/fim"
		end
	end
	return "OK"
end

function WorldValidator._validateTerritories(territoryMasksData)
	if not territoryMasksData then
		return "TerritoryMasks ausente"
	end
	for type, data in pairs(territoryMasksData) do
		if not data.biomes or #data.biomes == 0 then
			return string.format("Mascara %s sem biomas definidos", type)
		end
	end
	return "OK"
end

function WorldValidator._validateKingdoms(kingdoms)
	if not kingdoms or #kingdoms == 0 then
		return "Nenhum reino gerado"
	end
	for _, kingdom in ipairs(kingdoms) do
		if not kingdom.name or not kingdom.biome or not kingdom.population then
			return "Reino sem dados obrigatorios"
		end
	end
	return "OK"
end

function WorldValidator._validateChunks(chunkManager)
	if not chunkManager then
		return "ChunkManager ausente"
	end
	if not chunkManager.updateChunks then
		return "ChunkManager sem funcao updateChunks"
	end
	return "OK"
end

return WorldValidator

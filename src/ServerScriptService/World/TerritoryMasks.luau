--[[
	TerritoryMasks - sistema de máscaras territoriais
	Define regiões: Ocean, Wilderness, Kingdom, City, Village, Road, Dungeon, Ruins, DevastatedKingdom, BossArena, Hell
]]

local TerritoryMasks = {}

TerritoryMasks.TYPE_OCEAN = "Ocean"
TerritoryMasks.TYPE_WILDERNESS = "Wilderness"
TerritoryMasks.TYPE_KINGDOM = "Kingdom"
TerritoryMasks.TYPE_CITY = "City"
TerritoryMasks.TYPE_VILLAGE = "Village"
TerritoryMasks.TYPE_ROAD = "Road"
TerritoryMasks.TYPE_DUNGEON = "Dungeon"
TerritoryMasks.TYPE_RUINS = "Ruins"
TerritoryMasks.TYPE_DEVASTATED = "DevastatedKingdom"
TerritoryMasks.TYPE_BOSS_ARENA = "BossArena"
-- TYPE_HELL removido temporarily para evitar erro de parser

TerritoryMasks.types = {
	TerritoryMasks.TYPE_OCEAN,
	TerritoryMasks.TYPE_WILDERNESS,
	TerritoryMasks.TYPE_KINGDOM,
	TerritoryMasks.TYPE_CITY,
	TerritoryMasks.TYPE_VILLAGE,
	TerritoryMasks.TYPE_ROAD,
	TerritoryMasks.TYPE_DUNGEON,
	TerritoryMasks.TYPE_RUINS,
	TerritoryMasks.TYPE_DEVASTATED,
	TerritoryMasks.TYPE_BOSS_ARENA,
}

TerritoryMasks.priority = {
	[TerritoryMasks.TYPE_OCEAN] = 1,
	[TerritoryMasks.TYPE_WILDERNESS] = 2,
	[TerritoryMasks.TYPE_KINGDOM] = 3,
	[TerritoryMasks.TYPE_CITY] = 4,
	[TerritoryMasks.TYPE_VILLAGE] = 5,
	[TerritoryMasks.TYPE_ROAD] = 6,
	[TerritoryMasks.TYPE_DUNGEON] = 7,
	[TerritoryMasks.TYPE_RUINS] = 8,
	[TerritoryMasks.TYPE_DEVASTATED] = 9,
	[TerritoryMasks.TYPE_BOSS_ARENA] = 10,
}

function TerritoryMasks.hasGreaterPriority(typeA, typeB)
	return TerritoryMasks.priority[typeA] < TerritoryMasks.priority[typeB]
end

function TerritoryMasks.getAllTypes()
	return TerritoryMasks.types
end

TerritoryMasks.allowedBiomes = {
	[TerritoryMasks.TYPE_OCEAN] = { "Ocean" },
	[TerritoryMasks.TYPE_WILDERNESS] = {
		"Plains",
		"TemperateForest",
		"DenseForest",
		"Swamp",
		"Desert",
		"AridCanyons",
		"Tundra",
		"SnowyMountains",
	},
	[TerritoryMasks.TYPE_KINGDOM] = { "Plains", "TemperateForest", "DenseForest" },
	[TerritoryMasks.TYPE_CITY] = { "Plains" },
	[TerritoryMasks.TYPE_VILLAGE] = { "Plains", "TemperateForest" },
	[TerritoryMasks.TYPE_ROAD] = { "Plains", "TemperateForest", "Desert", "Tundra" },
	[TerritoryMasks.TYPE_DUNGEON] = { "CorruptedForest", "BossArena" },
	[TerritoryMasks.TYPE_RUINS] = { "CorruptedForest" },
	[TerritoryMasks.TYPE_DEVASTATED] = { "CorruptedForest", "Desert" },
	[TerritoryMasks.TYPE_BOSS_ARENA] = { "BossArena" },
}

function TerritoryMasks.isBiomeAllowed(territoryType, biomeName)
	local allowed = TerritoryMasks.allowedBiomes[territoryType]
	if not allowed then
		return false
	end
	for _, biomes in ipairs(allowed) do
		if biomes == biomeName then
			return true
		end
	end
	return false
end

function TerritoryMasks.getDisplayName(territoryType)
	local names = {
		[TerritoryMasks.TYPE_OCEAN] = "Oceano",
		[TerritoryMasks.TYPE_WILDERNESS] = "Selva",
		[TerritoryMasks.TYPE_KINGDOM] = "Reino",
		[TerritoryMasks.TYPE_CITY] = "Cidade",
		[TerritoryMasks.TYPE_VILLAGE] = "Vila",
		[TerritoryMasks.TYPE_ROAD] = "Estrada",
		[TerritoryMasks.TYPE_DUNGEON] = "Calabouço",
		[TerritoryMasks.TYPE_RUINS] = "Ruínas",
		[TerritoryMasks.TYPE_DEVASTATED] = "Reino Devastado",
		[TerritoryMasks.TYPE_BOSS_ARENA] = "Arena do Boss",
	}
	return names[territoryType] or "Desconhecido"
end

return TerritoryMasks

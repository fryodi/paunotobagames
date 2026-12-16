--[[
	Tileset de terreno para o Endrew Story
	Auto-gerado a partir de assets/tiles/
	Uso: cityBuilder.LoadTileset("assets/tiles/tileset.lua")
	Nota: Biomas usam strings para compatibilidade com ZoneService
--]]

return {
	image = "tilesheet.png",
	tile_width = 16,
	tile_height = 16,
	tiles = {
		{ id = 0, name = "grass", biome = "Plains", type = "grass", walkable = true },
		{ id = 1, name = "forest_ground", biome = "TemperateForest", type = "forest_floor", walkable = true },
		{ id = 2, name = "snow", biome = "Tundra", type = "snow", walkable = true },
		{ id = 3, name = "mountain_rock", biome = "SnowyMountains", type = "rock", walkable = true },
		{ id = 4, name = "sand", biome = "Desert", type = "sand", walkable = true },
		{ id = 5, name = "canyon_rock", biome = "AridCanyons", type = "canyon_rock", walkable = true },
		{ id = 6, name = "swamp_mud", biome = "Swamp", type = "mud", walkable = true },
		{
			id = 7,
			name = "corrupted_soil",
			biome = "CorruptedForest",
			type = "corrupted_soil",
			walkable = true,
			corrupted = true,
		},
		{ id = 8, name = "ash", biome = "VolcanicLands", type = "ash", walkable = true, hot = true },
		{ id = 9, name = "crystal", biome = "CrystalLands", type = "crystal", walkable = true, resonant = true },
		{ id = 10, name = "hell_ash", biome = "Hell", type = "hell_ash", walkable = true, hot = true, hell = true },
		-- Lote 2: Água, lava e gelo
		{ id = 11, name = "ocean", biome = "Coastal", type = "water", walkable = false, water = true },
		{ id = 12, name = "shallow_water", biome = "Coastal", type = "water", walkable = true, shallow = true },
		{ id = 13, name = "swamp_water", biome = "Swamp", type = "water", walkable = false, swamp = true },
		{ id = 14, name = "lava", biome = "VolcanicLands", type = "lava", walkable = false, hot = true, damage = 5 },
		{ id = 15, name = "hell_lava", biome = "Hell", type = "lava", walkable = false, hot = true, damage = 10, hell = true },
		{ id = 16, name = "ice", biome = "Tundra", type = "ice", walkable = true, slippery = true },
	},
	folder_paths = {
		grass = "assets/tiles/plains/grass_tile.png",
		forest_ground = "assets/tiles/temperate_forest/forest_ground_tile.png",
		snow = "assets/tiles/tundra/snow_tile.png",
		mountain_rock = "assets/tiles/snowy_mountains/mountain_rock_tile.png",
		sand = "assets/tiles/desert/sand_tile.png",
		canyon_rock = "assets/tiles/canyons/canyon_rock_tile.png",
		swamp_mud = "assets/tiles/swamp/swamp_mud_tile.png",
		corrupted_soil = "assets/tiles/corrupted_forest/corrupted_soil_tile.png",
		ash = "assets/tiles/volcanic/ash_ground_tile.png",
		crystal = "assets/tiles/crystal_lands/crystal_ground_tile.png",
		hell_ash = "assets/tiles/inferno/hell_ground_tile.png",
		-- Lote 2: Água, lava e gelo
		ocean = "assets/tiles/water/ocean_tile.png",
		shallow_water = "assets/tiles/water/shallow_water_tile.png",
		swamp_water = "assets/tiles/swamp/swamp_water_tile.png",
		lava = "assets/tiles/volcanic/lava_tile.png",
		hell_lava = "assets/tiles/inferno/hell_lava_tile.png",
		ice = "assets/tiles/tundra/ice_tile.png",
	},
}

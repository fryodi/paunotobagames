--[[
	Tileset de terreno para o Endrew Story
	Auto-gerado a partir de assets/tiles/
	Uso: cityBuilder.LoadTileset("assets/tiles/tileset.lua")
--]]

return {
	image = "tilesheet.png",
	tile_width = 16,
	tile_height = 16,
	tiles = {
		{ id = 0, name = "grass", biome = Enum.Biome.Plains, type = "grass", walkable = true },
		{ id = 1, name = "forest_ground", biome = Enum.Biome.TemperateForest, type = "forest_floor", walkable = true },
		{ id = 2, name = "snow", biome = Enum.Biome.Tundra, type = "snow", walkable = true },
		{ id = 3, name = "mountain_rock", biome = Enum.Biome.SnowyMountains, type = "rock", walkable = true },
		{ id = 4, name = "sand", biome = Enum.Biome.Desert, type = "sand", walkable = true },
		{ id = 5, name = "canyon_rock", biome = Enum.Biome.Canyons, type = "canyon_rock", walkable = true },
		{ id = 6, name = "swamp_mud", biome = Enum.Biome.Swamp, type = "mud", walkable = true },
		{ id = 7, name = "corrupted_soil", biome = Enum.Biome.CorruptedForest, type = "corrupted_soil", walkable = true, corrupted = true },
		{ id = 8, name = "ash", biome = Enum.Biome.Volcanic, type = "ash", walkable = true, hot = true },
		{ id = 9, name = "crystal", biome = Enum.Biome.CrystalLands, type = "crystal", walkable = true, resonant = true },
		{ id = 10, name = "hell_ash", biome = Enum.Biome.Hell, type = "hell_ash", walkable = true, hot = true, hell = true },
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
	}
}
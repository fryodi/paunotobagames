--[[
	BiomeTerrainGenerator - gera terrenos com tiles do Lote 1
	Compatibilidade: Pixel art 16-bit, paleta terrosa, iluminação chapada
	Uso: BiomeTerrainGenerator.Generate() ou ZoneService para spawn por bioma

	NOTA: Este gerador CRIA peças de terreno baseadas em biomas.
	Para texturas reais dos tiles, use Decal com AssetId.
--]]

local BiomeTerrainGenerator = {}

-- Configuração de biomas com coordenadas e texturas
local BIOME_CONFIG = {
	Plains = {
		name = "Planícies Centrais",
		color = Color3.fromRGB(58, 90, 46),
		default = true,
	},
	TemperateForest = {
		name = "Floresta Temperada",
		color = Color3.fromRGB(58, 70, 54),
	},
	Tundra = {
		name = "Tundra Gelada",
		color = Color3.fromRGB(245, 245, 220),
	},
	SnowyMountains = {
		name = "Montanhas Nevadas",
		color = Color3.fromRGB(74, 74, 74),
	},
	Desert = {
		name = "Deserto Árido",
		color = Color3.fromRGB(210, 180, 140),
	},
	AridCanyons = {
		name = "Cânions",
		color = Color3.fromRGB(160, 85, 41),
	},
	Swamp = {
		name = "Pântano",
		color = Color3.fromRGB(58, 46, 37),
	},
	CorruptedForest = {
		name = "Floresta Corrompida",
		color = Color3.fromRGB(10, 10, 10),
	},
	VolcanicLands = {
		name = "Terras Vulcânicas",
		color = Color3.fromRGB(74, 74, 74),
	},
	CrystalLands = {
		name = "Terras de Cristal",
		color = Color3.fromRGB(78, 190, 142),
	},
	Hell = {
		name = "Inferno",
		color = Color3.fromRGB(138, 0, 0),
	},
}

-- AssetId dos tiles - substituir pelos IDs corretos após upload no Studio
local TILE_ASSET_IDS = {
	grass = "rbxassetid://1", -- TODO: substituir pelo ID real
	forest_ground = "rbxassetid://1",
	snow = "rbxassetid://1",
	mountain_rock = "rbxassetid://1",
	sand = "rbxassetid://1",
	canyon_rock = "rbxassetid://1",
	swamp_mud = "rbxassetid://1",
	corrupted_soil = "rbxassetid://1",
	ash = "rbxassetid://1",
	crystal = "rbxassetid://1",
	hell_ash = "rbxassetid://1",
}

-- Gerar um bloco de terreno para um bioma específico
function BiomeTerrainGenerator.GenerateTerrainCell(parent, position, biomeName, size)
	if not BIOME_CONFIG[biomeName] then
		warn("Bioma desconhecido: " .. tostring(biomeName))
		return
	end

	local config = BIOME_CONFIG[biomeName]

	-- Criar parte do terreno
	local groundPart = Instance.new("Part")
	groundPart.Name = biomeName .. "_terrain"
	groundPart.Size = size or Vector3.new(16, 1, 16)
	groundPart.Position = position + Vector3.new(0, 0.5, 0)
	groundPart.Anchored = true
	groundPart.CanCollide = true
	groundPart.Material = Enum.Material.Grass
	groundPart.Color = config.color
	groundPart.Parent = parent

	-- Aplicar textura do bioma se asset ID existir
	local tileKey = string
		.lower(biomeName)
		:gsub(" ", "_")
		:gsub("Snowy", "snowy")
		:gsub("Temperate", "temperate")
		:gsub("Corrupted", "corrupted")
		:gsub("Crystal", "crystal")
		:gsub("Arid", "arid")
		:gsub("Volcanic", "volcanic")
	local assetId = TILE_ASSET_IDS[tileKey] or TILE_ASSET_IDS[tileKey .. "_tile"]

	if assetId and assetId ~= "rbxassetid://1" then
		-- Criar Decal para aplicação da textura (mais compatível que ImageLabel)
		local decal = Instance.new("Decal")
		decal.Name = "TerrainTexture"
		decal.Face = Enum.NormalId.Top
		decal.Texture = assetId
		decal.Parent = groundPart
	end

	return groundPart
end

-- Gerar uma região de terreno com vários biomas
function BiomeTerrainGenerator.GenerateBiomeRegion(parent, biomeName, params)
	params = params or {}
	local center = params.center or Vector3.new(0, 0, 0)
	local radius = params.radius or 50
	local cellSize = params.cellSize or 16
	local density = params.density or 0.7

	local count = 0

	for x = -radius, radius, cellSize do
		for z = -radius, radius, cellSize do
			local localPos = Vector3.new(x, 0, z)
			local pos = center + localPos

			-- Verificar se está dentro do raio
			if Vector2.new(x, z).Magnitude <= radius then
				if math.random() < density then
					local success, _ = pcall(function()
						BiomeTerrainGenerator.GenerateTerrainCell(
							parent,
							pos,
							biomeName,
							Vector3.new(cellSize, 1, cellSize)
						)
					end)
					if success then
						count = count + 1
					end
				end
			end
		end
	end

	print("Gerado terreno para " .. biomeName .. ": " .. count .. " blocos")
	return count
end

return BiomeTerrainGenerator

--[[
	BiomeTerrainGenerator - gera terrenos com tiles do Lote 1
	Compatibilidade: Pixel art 16-bit, paleta terrosa, iluminação chapada
<<<<<<< Updated upstream
	Uso: BiomeTerrainGenerator.Generate() ou ZoneService para spawn por bioma

=======
	Gera biomas GRANDES e CONTÍNUOS (sem buracos), com transições suaves
	
>>>>>>> Stashed changes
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
		noiseScale = 50,
		heightVariation = 2,
	},
	TemperateForest = {
		name = "Floresta Temperada",
		color = Color3.fromRGB(58, 70, 54),
		noiseScale = 45,
		heightVariation = 3,
	},
	Tundra = {
		name = "Tundra Gelada",
		color = Color3.fromRGB(245, 245, 220),
		noiseScale = 60,
		heightVariation = 1,
	},
	SnowyMountains = {
		name = "Montanhas Nevadas",
		color = Color3.fromRGB(74, 74, 74),
		noiseScale = 40,
		heightVariation = 8,
	},
	Desert = {
		name = "Deserto Árido",
		color = Color3.fromRGB(210, 180, 140),
		noiseScale = 70,
		heightVariation = 1,
	},
	AridCanyons = {
		name = "Cânions",
		color = Color3.fromRGB(160, 85, 41),
		noiseScale = 35,
		heightVariation = 6,
	},
	Swamp = {
		name = "Pântano",
		color = Color3.fromRGB(58, 46, 37),
		noiseScale = 55,
		heightVariation = 1,
	},
	CorruptedForest = {
		name = "Floresta Corrompida",
		color = Color3.fromRGB(10, 10, 10),
		noiseScale = 45,
		heightVariation = 2,
	},
	VolcanicLands = {
		name = "Terras Vulcânicas",
		color = Color3.fromRGB(74, 74, 74),
		noiseScale = 40,
		heightVariation = 4,
	},
	CrystalLands = {
		name = "Terras de Cristal",
		color = Color3.fromRGB(78, 190, 142),
		noiseScale = 50,
		heightVariation = 3,
	},
	Hell = {
		name = "Inferno",
		color = Color3.fromRGB(138, 0, 0),
		noiseScale = 30,
		heightVariation = 5,
	},
}

<<<<<<< Updated upstream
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

=======
-- AssetId dos tiles
local TILE_ASSET_IDS = {
	grass = "rbxassetid://109878893560676",
	forest_ground = "rbxassetid://117335350689514",
	snow = "rbxassetid://106553368649025",
	mountain_rock = "rbxassetid://96743805246844",
	sand = "rbxassetid://116330633906748",
	canyon_rock = "rbxassetid://83049676726506",
	swamp_mud = "rbxassetid://90948234193342",
	corrupted_soil = "rbxassetid://136574797956807",
	ash = "rbxassetid://132536269504144",
	crystal = "rbxassetid://93234772107484",
	hell_ash = "rbxassetid://107186206261581",
	ocean = "rbxassetid://138448247957658",
	shallow_water = "rbxassetid://118180953793282",
	swamp_water = "rbxassetid://81690766231584",
	lava = "rbxassetid://130170243603609",
	hell_lava = "rbxassetid://79184393793991",
	ice = "rbxassetid://103989044753221",
}

local CELL_SIZE = 16

-- Noise para variação de altura
local function getHeightNoise(x, z, scale, variation)
	local noise = math.noise(x / scale, z / scale)
	return noise * variation
end

>>>>>>> Stashed changes
-- Gerar um bloco de terreno para um bioma específico
function BiomeTerrainGenerator.GenerateTerrainCell(parent, position, biomeName, size, heightOffset)
	if not BIOME_CONFIG[biomeName] then
		warn("Bioma desconhecido: " .. tostring(biomeName))
		return
	end

	local config = BIOME_CONFIG[biomeName]

	-- Criar parte do terreno
	local groundPart = Instance.new("Part")
	groundPart.Name = biomeName .. "_terrain"
	groundPart.Size = size or Vector3.new(CELL_SIZE, 1 + (heightOffset or 0), CELL_SIZE)
	groundPart.Position = position + Vector3.new(0, 0.5 + (heightOffset or 0) / 2, 0)
	groundPart.Anchored = true
	groundPart.CanCollide = true
	groundPart.Material = Enum.Material.Grass
	groundPart.Color = config.color
	groundPart.Parent = parent

<<<<<<< Updated upstream
	-- Aplicar textura do bioma se asset ID existir
=======
	-- Aplicar textura do bioma
>>>>>>> Stashed changes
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
<<<<<<< Updated upstream
		-- Criar Decal para aplicação da textura (mais compatível que ImageLabel)
=======
>>>>>>> Stashed changes
		local decal = Instance.new("Decal")
		decal.Name = "TerrainTexture"
		decal.Face = Enum.NormalId.Top
		decal.Texture = assetId
		decal.Parent = groundPart
	end

	return groundPart
end

-- Gerar uma região de terreno CONTÍNUA (sem buracos) para um bioma
function BiomeTerrainGenerator.GenerateBiomeRegion(parent, biomeName, params)
	params = params or {}
	local center = params.center or Vector3.new(0, 0, 0)
	local radius = params.radius or 200
	local cellSize = params.cellSize or CELL_SIZE
	local density = params.density or 1.0 -- 1.0 = preenchimento total

	local config = BIOME_CONFIG[biomeName]
	local noiseScale = config.noiseScale or 50
	local heightVariation = config.heightVariation or 2

	local count = 0
<<<<<<< Updated upstream
=======
	local totalCells = 0
>>>>>>> Stashed changes

	-- Gerar grade completa (sem buracos aleatórios)
	for x = -radius, radius, cellSize do
		for z = -radius, radius, cellSize do
			local localPos = Vector3.new(x, 0, z)
			local pos = center + localPos
<<<<<<< Updated upstream

			-- Verificar se está dentro do raio
			if Vector2.new(x, z).Magnitude <= radius then
				if math.random() < density then
=======
			local dist = Vector2.new(x, z).Magnitude

			-- Círculo suave com fade nas bordas
			local edgeFade = 20 -- studs de transição na borda
			local inRadius = dist <= radius
			local nearEdge = dist > (radius - edgeFade)

			if inRadius then
				-- Variação de altura baseada em noise
				local heightOffset = 0
				if heightVariation > 0 then
					heightOffset = math.floor(getHeightNoise(pos.X, pos.Z, noiseScale, heightVariation))
				end

				-- Skip aleatório apenas nas bordas para transição natural
				local shouldGenerate = true
				if nearEdge and density < 1.0 then
					local edgeFactor = (dist - (radius - edgeFade)) / edgeFade
					shouldGenerate = math.random() < (1.0 - edgeFactor * 0.3)
				end

				if shouldGenerate then
>>>>>>> Stashed changes
					local success, _ = pcall(function()
						BiomeTerrainGenerator.GenerateTerrainCell(
							parent,
							pos,
							biomeName,
							Vector3.new(cellSize, 1, cellSize),
							heightOffset
						)
					end)
					if success then
						count = count + 1
					end
				end
				totalCells = totalCells + 1
			end
		end
	end

	print(
		string.format(
			"BiomeTerrainGenerator: %s - %d/%d blocos gerados (raio=%d)",
			biomeName,
			count,
			totalCells,
			radius
		)
	)
	return count
end

<<<<<<< Updated upstream
=======
-- Gerar transição entre dois biomas (borda suave)
function BiomeTerrainGenerator.GenerateTransition(parent, biomeA, biomeB, center, radius, width)
	width = width or 16
	local count = 0

	for x = -width, width, CELL_SIZE do
		for z = -radius, radius, CELL_SIZE do
			local pos = center + Vector3.new(x, 0, z)
			local blend = (x + width) / (width * 2)

			-- Alternar entre biomas baseado no blend
			local useA = math.random() < blend
			local biome = useA and biomeA or biomeB

			local success, _ = pcall(function()
				BiomeTerrainGenerator.GenerateTerrainCell(parent, pos, biome, Vector3.new(CELL_SIZE, 1, CELL_SIZE))
			end)
			if success then
				count = count + 1
			end
		end
	end
	return count
end

>>>>>>> Stashed changes
return BiomeTerrainGenerator

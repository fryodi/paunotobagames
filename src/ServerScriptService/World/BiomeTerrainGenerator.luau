--[[
	BiomeTerrainGenerator - gera terrenos com tiles do Lote 1
	Compatibilidade: Pixel art 16-bit, paleta terrosa, iluminação chapada
	Uso: BiomeTerrainGenerator.Generate() ou ZoneService para spawn por bioma
--]]

local BiomeTerrainGenerator = {}

-- Carregar tileset
local TILESET
local function loadTileset()
	local tilesetPath = "assets/tiles/tileset.lua"
	local tileData = readfile(tilesetPath)
	if tileData then
		TILESET = loadstring(tileData)()
	end
end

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
	Canyons = {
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
	Volcanic = {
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

	-- Aplicar textura do bioma se disponível
	if TILESET and TILESET.folder_paths then
		local tileKey = string
			.lower(biomeName)
			:gsub(" ", "_")
			:gsub("Snowy", "snowy")
			:gsub("Temperate", "temperate")
			:gsub("Corrupted", "corrupted")
			:gsub("Crystal", "crystal")
		local pathFunc = TILESET.folder_paths[tileKey] or TILESET.folder_paths[tileKey .. "_tile"]
		if pathFunc then
			-- Criar SurfaceGui para aplicação da textura
			local surfaceGui = Instance.new("SurfaceGui")
			surfaceGui.Name = "TerrainTexture"
			surfaceGui.Face = Enum.NormalId.Top
			surfaceGui.Adornee = groundPart
			surfaceGui.AlwaysOnTop = false

			local imageLabel = Instance.new("ImageLabel")
			imageLabel.Name = "TerrainTile"
			imageLabel.BackgroundTransparency = 1
			imageLabel.Image = "rbxasset://assets/tiles/" .. pathFunc
			imageLabel.Size = UDim2.new(1, 0, 1, 0)
			imageLabel.Position = UDim2.new(0, 0, 0, 0)

			-- Configurações de pixel
			imageLabel.ScaleType = Enum.ScaleType.Fixup
			imageLabel.ImageRectSize = UDim2.new(0, 16, 0, 16)

			imageLabel.Parent = surfaceGui
			surfaceGui.Parent = groundPart
		end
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
	local totalCells = (radius * 2 / cellSize) ^ 2

	for x = -radius, radius, cellSize do
		for z = -radius, radius, cellSize do
			local pos = Vector3.new(x, 0, z)

			-- Verificar se está dentro do raio
			if Vector2.new(x, z).Magnitude <= radius then
				if math.random() < density then
					local success, err = pcall(function()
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

-- Carregar tileset na inicialização
loadTileset()

return BiomeTerrainGenerator

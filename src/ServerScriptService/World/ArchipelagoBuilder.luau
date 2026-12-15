-- Gera a fundação jogável da expansão em uma pasta própria. Pode ser executado em Edit.
local Workspace = game:GetService("Workspace")
local Config = require(script.Parent.ArchipelagoConfig)
local Terrain = require(script.Parent.BiomeTerrainGenerator)

local ArchipelagoBuilder = {}
local rootName = "Arquipelago"
local harborColor = Color3.fromRGB(108, 82, 58)
local stoneColor = Color3.fromRGB(67, 60, 61)

local function addPart(parent, name, position, size, material, color)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Position = position
	if material then
		part.Material = material
		part.Color = color
	else
		part.Transparency = 1
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
	end
	part.Parent = parent
	return part
end

local function addZone(parent, id, name, kind, biome, position, size, priority)
	local zone = addPart(parent, id, position, size)
	zone:SetAttribute("ZoneId", id)
	zone:SetAttribute("ZoneName", name)
	zone:SetAttribute("ZoneType", kind)
	zone:SetAttribute("ZoneBiome", biome)
	zone:SetAttribute("ZonePriority", priority)
	zone:AddTag("ZoneVolume")
end

local function marker(parent, name, position, tag)
	local part = addPart(parent, name, position, Vector3.one)
	local point = Instance.new("Attachment")
	point.Name = tag
	point.Parent = part
	point:AddTag(tag)
	return point
end

local function spawn(parent, name, feet, boss)
	local point = marker(parent, name, feet, "RegionalEnemySpawn")
	if boss then
		point:SetAttribute("EnemyFamily", boss)
		point:SetAttribute("ArenaRadius", 27)
		point:SetAttribute("RespawnDelay", 180)
	end
end

local function destination(parent, id, position)
	marker(parent, id, position, "WorldDestination"):SetAttribute("DestinationId", id)
end

local function departure(parent, id, label, position)
	local point = marker(parent, label, position, "WorldDeparture")
	point:SetAttribute("DestinationId", id)
	point:SetAttribute("TravelLabel", label)
end

local function islandGround(folder, island, index)
	local cell = Config.TerrainCell
	for x = -152, 152, cell do
		for z = -104, 104, cell do
			local coast = 1 + math.noise(x / 58, z / 58, index * 2.1) * 0.21
			if (x / 161) ^ 2 + (z / 111) ^ 2 <= coast and (index ~= 1 or math.abs(x) > 13) then
				local biome = island.Biomes[x < 0 and 1 or 2]
				local position = island.Center + Vector3.new(x, index == 1 and -0.85 or 0, z)
				assert(Terrain.GenerateTerrainCell(folder, position, biome, Vector3.new(cell, 1, cell)), biome)
			end
		end
	end
end

local function addCatacomb(folder, island)
	local surface = island.Center + Vector3.new(112, 0, -32)
	local below = surface + Vector3.new(0, -48, 0)
	local id = island.Id .. "_catacumba"
	local biome = island.Biomes[2]
	addPart(folder, "AltarCatacumba", surface + Vector3.yAxis, Vector3.new(8, 2, 8), Enum.Material.Slate, stoneColor)
	addPart(folder, "PisoCatacumba", below, Vector3.new(54, 2, 30), Enum.Material.Cobblestone, stoneColor)
	for _, side in { -1, 1 } do
		addPart(
			folder,
			"MuroCatacumba",
			below + Vector3.new(0, 4, side * 15),
			Vector3.new(54, 8, 2),
			Enum.Material.Slate,
			stoneColor
		)
		addPart(
			folder,
			"MuroCatacumba",
			below + Vector3.new(side * 27, 4, 0),
			Vector3.new(2, 8, 30),
			Enum.Material.Slate,
			stoneColor
		)
	end
	addZone(
		folder,
		id,
		"Cripta de " .. island.Name,
		"Catacomb",
		biome,
		below + Vector3.yAxis * 4,
		Vector3.new(54, 18, 30),
		5
	)
	destination(folder, id, below + Vector3.new(-17, 4, 0))
	destination(folder, id .. "_superficie", surface + Vector3.new(-8, 4, 0))
	departure(folder, id, "Descer à cripta", surface + Vector3.yAxis * 5)
	departure(folder, id .. "_superficie", "Subir à superfície", below + Vector3.new(-22, 4, 0))
	spawn(folder, "GuardaCripta", below + Vector3.new(15, 1, 0))
end

local function addIsland(world, island, index)
	local folder = Instance.new("Folder")
	folder.Name = island.Id
	folder:SetAttribute("IslandName", island.Name)
	folder.Parent = world
	islandGround(folder, island, index)
	local center = island.Center
	for indexBiome, biome in island.Biomes do
		local x = indexBiome == 1 and -80 or 80
		addZone(
			folder,
			island.Id .. "_" .. biome,
			island.Names[indexBiome],
			island.Type,
			biome,
			center + Vector3.new(x, 7, 0),
			Vector3.new(160, 30, 224),
			0
		)
		for _, z in { -42, 42 } do
			spawn(folder, "Encontro_" .. biome, center + Vector3.new(indexBiome == 1 and -63 or 49, 1, z))
		end
	end

	local port = center + Vector3.new(-15, 0, 82)
	addPart(folder, "Cais", port + Vector3.yAxis, Vector3.new(28, 2, 18), Enum.Material.WoodPlanks, harborColor)
	addZone(
		folder,
		island.Id .. "_porto",
		"Porto de " .. island.Name,
		"ProtectedVillage",
		island.Biomes[1],
		port + Vector3.yAxis * 6,
		Vector3.new(34, 32, 28),
		10
	)
	destination(folder, island.Id .. "_porto", port + Vector3.yAxis * 5)
	if index > 1 then
		departure(folder, "valdoria_porto", "Navegar a Valdória", port + Vector3.new(0, 5, 6))
		local dock = Instance.new("Folder")
		dock.Name = "CaisPara_" .. island.Id
		dock.Parent = world
		local hub = Config.Islands[1].Center + Vector3.new(-15, 0, 82)
		departure(
			dock,
			island.Id .. "_porto",
			"Navegar a " .. island.Name,
			hub + Vector3.new(-10 + (index - 2) * 6.5, 5, 6)
		)
	end

	local arena = center + Vector3.new(97, 4, 0)
	addZone(
		folder,
		island.Id .. "_arena",
		"Arena de " .. island.Name,
		"BossArena",
		island.Biomes[2],
		arena,
		Vector3.new(56, 24, 56),
		12
	)
	spawn(folder, "ChefeRegional", arena - Vector3.yAxis * 3, island.Boss)
	addCatacomb(folder, island)
end

local function addHell(world)
	local center = Config.Hell.Center
	local folder = Instance.new("Folder")
	folder.Name = "Inferno"
	folder.Parent = world
	for x = -64, 64, 16 do
		for z = -48, 48, 16 do
			assert(Terrain.GenerateTerrainCell(folder, center + Vector3.new(x, 0, z), "Hell", Vector3.new(16, 1, 16)))
		end
	end
	addZone(
		folder,
		"inferno_portoes",
		"Portões dos Condenados",
		"Hell",
		"Hell",
		center + Vector3.yAxis * 6,
		Vector3.new(144, 30, 112),
		5
	)
	local boss = center + Vector3.new(42, 4, 0)
	addZone(
		folder,
		"inferno_correntes",
		"Santuário das Correntes",
		"BossArena",
		"Hell",
		boss,
		Vector3.new(56, 24, 52),
		12
	)
	spawn(folder, "ChefeInfernal", boss - Vector3.yAxis * 3, Config.Hell.Boss)
	spawn(folder, "EncontroInfernal", center + Vector3.new(-32, 1, 10))
	marker(folder, "ChegadaInfernal", center + Vector3.new(-53, 4, -36), "HellArrival")
	marker(folder, "SaidaInfernal", center + Vector3.new(-22, 4, 36), "HellExit")
end

function ArchipelagoBuilder.Build()
	local existing = Workspace:FindFirstChild(rootName)
	if existing then
		assert(existing:GetAttribute("LayoutVersion") == 1, "Já existe um Arquipélago com outro layout")
		return existing
	end
	local world = Instance.new("Folder")
	world.Name = rootName
	for index, island in Config.Islands do
		addIsland(world, island, index)
	end
	addHell(world)
	world:SetAttribute("LayoutVersion", 1)
	world.Parent = Workspace
	return world
end

return ArchipelagoBuilder

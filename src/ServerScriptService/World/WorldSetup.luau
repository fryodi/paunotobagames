-- WorldSetup - configura spawns regionais e marcadores do Inferno
-- Executar após WorldGenerator.Generate()
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local WorldSetup = {}

function WorldSetup.setupRegionalSpawns()
	-- Cria attachments de spawns regionais em cada bioma
	-- A altura dos pés é aproximadamente y=1.5 para um personagem em pé
	local spawnConfigurations = {
		-- Plains spawns
		{ CFrame = CFrame.new(0, 1.5, 0), EnemyFamily = "FieldHound", ArenaRadius = 60 },
		-- Forest spawns
		{ CFrame = CFrame.new(300, 1.5, 0), EnemyFamily = "ThornStalker", ArenaRadius = 60 },
		-- Tundra spawns
		{ CFrame = CFrame.new(-300, 1.5, 0), EnemyFamily = "FrostWisp", ArenaRadius = 60 },
		-- Desert spawns
		{ CFrame = CFrame.new(0, 1.5, 300), EnemyFamily = "DuneBurrower", ArenaRadius = 60 },
		-- Canyons spawns
		{ CFrame = CFrame.new(0, 1.5, -300), EnemyFamily = "RavineRam", ArenaRadius = 60 },
	}

	for i, config in ipairs(spawnConfigurations) do
		-- Criar Part ancorado (invisível, sem colisão)
		local spawnPart = Instance.new("Part")
		spawnPart.Name = "RegionalSpawn_" .. i
		spawnPart.Size = Vector3.new(2, 1, 2)
		spawnPart.CFrame = config.CFrame
		spawnPart.Anchored = true
		spawnPart.CanCollide = false
		spawnPart.CanQuery = false
		spawnPart.CanTouch = false
		spawnPart.Transparency = 1
		spawnPart.Parent = Workspace

		-- Criar Attachment na altura dos pés
		local attachment = Instance.new("Attachment")
		attachment.Name = "FootAttachment"
		attachment.WorldPosition = spawnPart.Position + Vector3.new(0, 1.5, 0)
		attachment.Parent = spawnPart

		-- Aplicar tag via CollectionService
		CollectionService:AddTag(attachment, "RegionalEnemySpawn")

		-- Atributos opcionais
		attachment:SetAttribute("EnemyFamily", config.EnemyFamily)
		attachment:SetAttribute("ArenaRadius", config.ArenaRadius)

		print(
			"Spawn configurado: "
				.. tostring(attachment:GetFullName())
				.. " Family="
				.. tostring(config.EnemyFamily)
				.. " Radius="
				.. tostring(config.ArenaRadius)
		)
	end

	print("RegionalEnemySpawns configurados: " .. #spawnConfigurations .. " spawns")
end

function WorldSetup.setupHellMarkers()
	-- Criar marcadores HellArrival, HellExit, HellReturn
	-- Posições sugeridas ao redor da área do Inferno (center = Vector3.new(500, 0, 500))

	-- HellArrival: ponto de entrada para o Inferno
	local arrivalPart = Instance.new("Part")
	arrivalPart.Name = "HellArrivalMarker"
	arrivalPart.Size = Vector3.new(4, 1, 4)
	arrivalPart.CFrame = CFrame.new(500, 1.5, 500)
	arrivalPart.Anchored = true
	arrivalPart.CanCollide = false
	arrivalPart.CanQuery = false
	arrivalPart.Transparency = 1
	arrivalPart.Parent = Workspace

	local arrivalAttachment = Instance.new("Attachment")
	arrivalAttachment.Name = "RootAttachment"
	arrivalAttachment.Parent = arrivalPart
	CollectionService:AddTag(arrivalAttachment, "HellArrival")
	arrivalAttachment:SetAttribute("RootHeight", 1.5)

	-- HellExit: ponto de saída do Inferno
	local exitPart = Instance.new("Part")
	exitPart.Name = "HellExitMarker"
	exitPart.Size = Vector3.new(4, 1, 4)
	exitPart.CFrame = CFrame.new(520, 1.5, 520)
	exitPart.Anchored = true
	exitPart.CanCollide = false
	exitPart.CanQuery = false
	exitPart.Transparency = 1
	exitPart.Parent = Workspace

	local exitAttachment = Instance.new("Attachment")
	exitAttachment.Name = "RootAttachment"
	exitAttachment.Parent = exitPart
	CollectionService:AddTag(exitAttachment, "HellExit")
	exitAttachment:SetAttribute("RootHeight", 1.5)

	-- HellReturn: ponto de retorno para o mundo seguro
	local returnPart = Instance.new("Part")
	returnPart.Name = "HellReturnMarker"
	returnPart.Size = Vector3.new(4, 1, 4)
	returnPart.CFrame = CFrame.new(480, 1.5, 480)
	returnPart.Anchored = true
	returnPart.CanCollide = false
	returnPart.CanQuery = false
	returnPart.Transparency = 1
	returnPart.Parent = Workspace

	local returnAttachment = Instance.new("Attachment")
	returnAttachment.Name = "RootAttachment"
	returnAttachment.Parent = returnPart
	CollectionService:AddTag(returnAttachment, "HellReturn")
	returnAttachment:SetAttribute("RootHeight", 1.5)
	-- Piso deve estar a até 7 studs abaixo da posição do marcador

	print("Hell markers configurados: Arrival, Exit, Return")
end

function WorldSetup.Init()
	WorldSetup.setupRegionalSpawns()
	WorldSetup.setupHellMarkers()
	print("WorldSetup: Inicialização concluída")
end

return WorldSetup

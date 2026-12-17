-- WorldSetup - configura spawns regionais e marcadores do Inferno
-- Executar após WorldGenerator.Generate()
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local HellGenerator = require(script.Parent.HellGenerator)
local ZoneService = require(script.Parent.ZoneService)

local WorldSetup = {}
local returnTag = "HellReturn"
local floorParams = RaycastParams.new()
floorParams.RespectCanCollide = true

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

local function markerPosition(marker)
	if not marker:IsDescendantOf(Workspace) then
		return nil
	end
	if marker:IsA("Attachment") then
		local parent = marker.Parent
		if parent and parent:IsA("BasePart") and parent.Anchored then
			return marker.WorldPosition
		end
	elseif marker:IsA("BasePart") and marker.Anchored then
		return marker.Position
	end
	return nil
end

local function safeStanding(position)
	if ZoneService.IsHell(position) or ZoneService.GetZone(position).Policy.Hostile then
		return false
	end
	local hit = Workspace:Raycast(position, -Vector3.yAxis * 7, floorParams)
	return hit ~= nil and hit.Normal.Y >= 0.65
end

local function existingReturn()
	for _, marker in CollectionService:GetTagged(returnTag) do
		local position = markerPosition(marker)
		if position and safeStanding(position) then
			return marker, position
		end
	end
	return nil, nil
end

local function floorPositionNear(base)
	local offsets = {
		Vector3.zero,
		Vector3.new(8, 0, 0),
		Vector3.new(-8, 0, 0),
		Vector3.new(0, 0, 8),
		Vector3.new(0, 0, -8),
		Vector3.new(8, 0, 8),
		Vector3.new(-8, 0, -8),
	}
	for _, offset in ipairs(offsets) do
		local hit = Workspace:Raycast(base + offset, -Vector3.yAxis * 24, floorParams)
		if hit and hit.Normal.Y >= 0.65 then
			local candidate = hit.Position + Vector3.new(0, 3, 0)
			if safeStanding(candidate) then
				return candidate
			end
		end
	end
	return nil
end

local function findReturnPosition()
	-- 1. SpawnLocation real do mundo principal (nunca posição fixa).
	local spawn = Workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	if spawn and spawn.Enabled and spawn.Anchored then
		local base = spawn.Position + Vector3.new(0, spawn.Size.Y / 2 + 2, 0)
		local position = floorPositionNear(base)
		if position then
			return position
		end
	end
	-- 2. Destinos seguros do mundo principal (portos/zonas protegidas).
	for _, marker in CollectionService:GetTagged("WorldDestination") do
		local position = markerPosition(marker)
		if position and safeStanding(position) then
			return position
		end
	end
	-- 3. Ponto de partida de viagem em zona protegida também é candidato.
	for _, marker in CollectionService:GetTagged("WorldDeparture") do
		local position = markerPosition(marker)
		if position and safeStanding(position) then
			return position
		end
	end
	return nil
end

local function createReturnMarker(position)
	local part = Instance.new("Part")
	part.Name = "HellReturnMarker"
	part.Size = Vector3.new(4, 1, 4)
	part.CFrame = CFrame.new(position)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Parent = Workspace

	local attachment = Instance.new("Attachment")
	attachment.Name = "RootAttachment"
	attachment.Parent = part
	attachment:SetAttribute("RootHeight", 3)
	CollectionService:AddTag(attachment, returnTag)
	return attachment
end

function WorldSetup.setupHellMarkers()
	-- HellArrival e HellExit ficam no Hell gerado (Workspace.Hell/Markers).
	-- HellReturn fica no mundo principal, em um ponto seguro com piso encontrado
	-- dinamicamente (SpawnLocation ou destino protegido), nunca em posição fixa.
	local hellFolder = HellGenerator.getHellFolder()
	local markers = nil
	if hellFolder then
		markers = HellGenerator.ensureMarkers(nil)
	end
	if not markers then
		warn("WorldSetup: Inferno gerado ausente; execute HellGenerator.generate(seed) antes dos marcadores.")
	end

	local returnPosition = nil
	local returnMarker = existingReturn()
	if returnMarker then
		returnPosition = markerPosition(returnMarker)
		print("HellReturn já configurado em " .. tostring(returnPosition))
	else
		returnPosition = findReturnPosition()
		if returnPosition then
			createReturnMarker(returnPosition)
			print("HellReturn configurado em " .. tostring(returnPosition))
		else
			warn("WorldSetup: nenhum ponto seguro com piso encontrado para HellReturn")
		end
	end

	if markers then
		print("Hell markers configurados no Inferno gerado: Arrival, Exit, Return")
	end
	return {
		markers = markers,
		returnPosition = returnPosition,
	}
end

function WorldSetup.Init()
	WorldSetup.setupRegionalSpawns()
	WorldSetup.setupHellMarkers()
	print("WorldSetup: Inicialização concluída")
end

return WorldSetup

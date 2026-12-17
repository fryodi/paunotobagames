-- Embarque voluntário no mapa existente. Não altera spawn, inventário ou terreno.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Atlas = require(script.Parent.ValemirAtlas)
local Stage = require(script.Parent.ValemirStage)
local Zones = require(script.Parent.ZoneService)

local terrain = assert(Workspace:WaitForChild("Valemir_Terreno_Inicial_v1", 15), "Terreno de Valemir ausente")
local spawnPoint = assert(Workspace:WaitForChild("SpawnLocation", 15), "Spawn de Valemir ausente")
assert(spawnPoint:IsA("SpawnLocation") and spawnPoint.Anchored, "Spawn inválido")
assert(not Workspace:FindFirstChild("Valemir"), "Valemir já está ativo")
local stage = Stage.new(terrain)
local folder = Instance.new("Folder")
folder.Name = "Valemir"
folder:SetAttribute("AtlasOffset", Stage.AtlasOffset)

local function marker(name, position, size)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Size = size
	part.Position = position
	part.Parent = folder
	return part
end

local function protect(id, name, point, size, priority)
	local volume = marker(id, point, size)
	volume.Transparency = 1
	volume:SetAttribute("ZoneId", id)
	volume:SetAttribute("ZoneType", "ProtectedVillage")
	volume:SetAttribute("ZoneName", name)
	volume:SetAttribute("ZonePriority", priority or 50)
	volume:AddTag("ZoneVolume")
	return { id = id, name = name, position = point, volume = volume }
end

-- A arena de ondas não pode cruzar estes volumes. As laterais ficam livres para combate.
local function protectPath(origin, point)
	local delta = point - origin
	local size = Vector3.new(math.abs(delta.X) + 18, 64, math.abs(delta.Z) + 18)
	protect("valemir_corredor", "Caminho do abrigo", (origin + point) * 0.5, size, 45)
end

local function berth(index)
	return Vector3.new(if index <= 3 then -12 else 12, 0, ((index - 1) % 3 - 1) * 12)
end

local function findShelter()
	local origin = spawnPoint.Position
	for _, direction in { -Vector3.zAxis, Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis } do
		local point = stage:measure(Vector3.new(origin.X, 1, origin.Z) + direction * 105)
		if not point or Zones.IsHell(point) or not stage:checkFloor(point) then
			continue
		end
		local clear = true
		for index = 1, 6 do
			local pad = point + berth(index)
			if Zones.IsHell(pad) or not stage:checkFloor(pad) then
				clear = false
				break
			end
		end
		if clear then
			return point
		end
	end
	error("Nenhum abrigo livre sobre o terreno de Valemir")
end

local function hint(player, message)
	player:SetAttribute("ValemirHint", message)
	player:SetAttribute("ValemirHintId", (player:GetAttribute("ValemirHintId") or 0) + 1)
end

local cooldown = {}
local function available(player, character, root, humanoid)
	return player.Parent == Players
		and player.Character == character
		and character.Parent == Workspace
		and root.Parent == character
		and humanoid.Parent == character
		and humanoid.Health > 0
		and not root.Anchored
		and not humanoid.SeatPart
		and not player:GetAttribute("InMenu")
		and not player:GetAttribute("InHell")
		and not Zones.IsHell(root.Position)
end

local function move(character, root, frame)
	character:PivotTo(frame * root.CFrame:ToObjectSpace(character:GetPivot()))
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

local function travel(player, prompt, source, destination)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		return false
	end
	local function atDeparture()
		return available(player, character, root, humanoid)
			and prompt.Enabled
			and prompt:IsDescendantOf(Workspace)
			and (root.Position - prompt.Parent.Position).Magnitude <= prompt.MaxActivationDistance
			and player:GetAttribute("InSafeZone") == true
			and player:GetAttribute("ZoneId") == source.id
			and Stage.protected(root.Position, source.id)
	end
	if not atDeparture() then
		return false
	end
	local target = stage:prepare(destination, player, character)
	if not target or not atDeparture() then
		return false
	end
	move(character, root, target)
	for _ = 1, 10 do
		task.wait(0.1)
		if not available(player, character, root, humanoid) then
			return false
		end
		if not Stage.protected(root.Position, destination.id) then
			break
		end
		if
			player:GetAttribute("ZoneId") == destination.id
			and player:GetAttribute("InSafeZone")
			and humanoid.FloorMaterial ~= Enum.Material.Air
		then
			return true
		end
	end
	-- Se a chegada falhar, só devolve o mesmo avatar e nunca interfere em outra viagem.
	if (root.Position - target.Position).Magnitude < 30 then
		local back = stage:landing(source, character)
		if back then
			move(character, root, back)
		else
			warn("Retorno de emergência indisponível em " .. source.id)
		end
	end
	return false
end

local function addRoute(source, destination, offset, label)
	local post =
		marker("Embarque_" .. destination.id, source.position + offset + Vector3.yAxis * 2, Vector3.new(2, 4, 2))
	post.Material = Enum.Material.Wood
	post.Color = Color3.fromRGB(149, 96, 54)
	local cap = marker("Farol", post.Position + Vector3.yAxis * 2, Vector3.new(2.4, 0.6, 2.4))
	cap.Material = Enum.Material.Neon
	cap.Color = Color3.fromRGB(255, 201, 98)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = label
	prompt.ActionText = "Viajar"
	prompt.MaxActivationDistance = 9
	prompt.HoldDuration = 0.6
	prompt.RequiresLineOfSight = false
	prompt.Parent = post
	prompt.Triggered:Connect(function(player)
		if stage.reserved[player] or (cooldown[player] or 0) > os.clock() then
			return
		end
		cooldown[player] = os.clock() + 1.5
		local ok, arrived = pcall(travel, player, prompt, source, destination)
		stage:release(player)
		if not ok then
			warn("Erro na viagem a " .. destination.id .. ": " .. tostring(arrived))
		end
		if player.Parent == Players then
			hint(
				player,
				if ok and arrived then "Chegada • " .. label else "Viagem interrompida. Tente novamente no cais."
			)
		end
	end)
end

local function identifyShelter(attachment)
	local sign = Instance.new("BillboardGui")
	sign.Name = "SinalDeEmbarque"
	sign.Size = UDim2.fromOffset(200, 32)
	sign.StudsOffsetWorldSpace = Vector3.yAxis * 5
	sign.MaxDistance = 180
	sign.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(32, 26, 21)
	label.BackgroundTransparency = 0.15
	label.TextColor3 = Color3.fromRGB(255, 220, 152)
	label.Font = Enum.Font.Garamond
	label.TextSize = 21
	label.Text = "Valemir • Embarque"
	label.Parent = sign
	sign.Parent = attachment
end

local function publishAtlas()
	local encoded = HttpService:JSONEncode(Atlas)
	local decoded = HttpService:JSONDecode(encoded)
	assert(
		#decoded.islands == #Atlas.islands and #decoded.routes == #Atlas.routes and #decoded.sites == #Atlas.sites,
		"Atlas serializado incompleto"
	)
	for index, island in Atlas.islands do
		local entry = decoded.islands[index]
		assert(entry.id == island.id and #entry.polygon == #island.polygon, "Índice de ilha inválido")
	end
	for index, site in Atlas.sites do
		local entry = decoded.sites[index]
		assert(
			entry.id == site.id and entry.x == site.x and entry.y == site.y and entry.island == site.island,
			"Local inválido"
		)
	end
	for index, pair in Atlas.routes do
		local route = decoded.routes[index]
		assert(#route == 2 and route[1] == pair[1] and route[2] == pair[2], "Índice de rota inválido")
	end
	local value = Instance.new("StringValue")
	value.Name = "AtlasJSON"
	value.Value = encoded
	value.Parent = folder
end

local function connectPorts(ports)
	local counts = {}
	local function connect(from, to)
		local source, destination = ports[from], ports[to]
		assert(source and destination and from ~= to, "Rota marítima inválida")
		local index = (counts[from] or 0) + 1
		counts[from] = index
		local side = if index % 2 == 1 then 1 else -1
		local offset = Vector3.xAxis * (side * 14 * math.ceil(index / 2))
		if not stage:checkFloor(source.position + offset) then
			warn("Embarque marítimo bloqueado de " .. from .. " para " .. to)
			return
		end
		addRoute(source, destination, offset, destination.name)
	end
	for _, pair in Atlas.routes do
		connect(pair[1], pair[2])
		connect(pair[2], pair[1])
	end
end

local function build()
	local origin = Vector3.new(spawnPoint.Position.X, 1, spawnPoint.Position.Z)
	protect("valemir_spawn", "Chegada a Valemir", origin, Vector3.new(28, 64, 28))
	local point = findShelter()
	protectPath(origin, point)
	local shelter = protect("valemir_abrigo", "Abrigo de Valemir", point, Vector3.new(56, 64, 56))
	folder:SetAttribute("ShelterPosition", point)
	local escape = Instance.new("Attachment")
	escape.Name = "HellReturn"
	escape.Position = Vector3.yAxis * 3
	escape.Parent = shelter.volume
	escape:AddTag("HellReturn")
	identifyShelter(escape)
	publishAtlas()
	folder.Parent = Workspace
	local ports = {}
	local index = 0
	for _, site in Atlas.sites do
		if site.kind ~= "Port" then
			continue
		end
		index += 1
		local center = stage:port(site)
		local port =
			protect("valemir_" .. site.id, site.name, center, Vector3.new(site.radius * 2, 64, site.radius * 2))
		ports[site.id] = port
		assert(
			stage:checkFloor(center) and stage:checkFloor(center + Vector3.zAxis * 12),
			"Piso bloqueado em " .. site.id
		)
		addRoute(shelter, port, berth(index), site.name)
		addRoute(port, shelter, Vector3.zAxis * 12, "Abrigo de Valemir")
	end
	assert(index == 6, "Atlas incompleto")
	connectPorts(ports)
	local Content = require(script.Parent.ValemirContent)
	Content.Build(folder, Atlas, Stage.AtlasOffset)
end

local ok, reason = pcall(build)
if not ok then
	-- Falhas em um porto não devem retirar a proteção inicial.
	if not folder.Parent then
		folder.Parent = Workspace
	end
	error(reason)
end
Players.PlayerRemoving:Connect(function(player)
	stage:release(player)
	cooldown[player] = nil
end)

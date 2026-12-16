-- Zonas consultadas pelo servidor a partir da geometria definida pelo mundo.
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local ZoneService = {}

local types = {
	InhabitedKingdom = table.freeze({ Hostile = false, Spawn = "None" }),
	ProtectedVillage = table.freeze({ Hostile = false, Spawn = "None" }),
	Overworld = table.freeze({ Hostile = true, Spawn = "Open" }),
	DevastatedKingdom = table.freeze({ Hostile = true, Spawn = "Open" }),
	Catacomb = table.freeze({ Hostile = true, Spawn = "Open" }),
	BossArena = table.freeze({ Hostile = true, Spawn = "Controlled" }),
	Hell = table.freeze({ Hostile = true, Spawn = "Open" }),
}

local overworld = table.freeze({
	Id = "exterior",
	Type = "Overworld",
	Name = "Mundo exterior",
	AllowPvP = false,
	Policy = types.Overworld,
})
local volumes = {}
local protectedVolumes = {}
local hellVolumes = {}
local encounters = {}
local mapVolumeTag = "ZoneVolume"
local initialCityVolumeId = "cidade_inicial"

local function isFinite(number)
	return math.abs(number) < math.huge
end

local function isFiniteVector(vector)
	return isFinite(vector.X) and isFinite(vector.Y) and isFinite(vector.Z)
end

local function clipSegment(volume, from, to, padding)
	local origin = volume.CFrame:PointToObjectSpace(from)
	local target = volume.CFrame:PointToObjectSpace(to)
	local delta = target - origin
	local bounds = volume.Size * 0.5
	if padding ~= Vector3.zero then
		local localPadding = function(axis)
			return padding:Dot(Vector3.new(math.abs(axis.X), math.abs(axis.Y), math.abs(axis.Z)))
		end
		-- Projeta a caixa de folga do mundo nos eixos do volume orientado.
		bounds += Vector3.new(
			localPadding(volume.CFrame.RightVector),
			localPadding(volume.CFrame.UpVector),
			localPadding(volume.CFrame.LookVector)
		)
	end
	local first, last = 0, 1

	local function clip(axisOrigin, axisDelta, halfSize)
		if axisDelta == 0 then
			return math.abs(axisOrigin) <= halfSize
		end
		local enter = (-halfSize - axisOrigin) / axisDelta
		local leave = (halfSize - axisOrigin) / axisDelta
		first = math.max(first, math.min(enter, leave))
		last = math.min(last, math.max(enter, leave))
		return first <= last
	end

	if
		clip(origin.X, delta.X, bounds.X)
		and clip(origin.Y, delta.Y, bounds.Y)
		and clip(origin.Z, delta.Z, bounds.Z)
	then
		return first, last
	end
	return nil, nil
end

local function intersects(volume, from, to, padding)
	return clipSegment(volume, from, to, padding) ~= nil
end

function ZoneService.RegisterVolume(id, definition)
	assert(type(id) == "string" and id ~= "", "Informe o identificador do volume")
	assert(volumes[id] == nil, "Identificador de volume já registrado: " .. id)
	assert(typeof(definition.CFrame) == "CFrame" and isFiniteVector(definition.CFrame.Position), "CFrame inválido")
	assert(
		isFiniteVector(definition.CFrame.RightVector)
			and isFiniteVector(definition.CFrame.UpVector)
			and isFiniteVector(definition.CFrame.LookVector),
		"Orientação inválida"
	)
	local size = definition.Size
	assert(
		typeof(size) == "Vector3" and isFiniteVector(size) and math.min(size.X, size.Y, size.Z) > 0,
		"Tamanho inválido"
	)
	local policy = assert(types[definition.Type], "Tipo de zona inválido")
	local priority = definition.Priority or 0
	assert(type(priority) == "number" and isFinite(priority), "Prioridade inválida")

	local volume = table.freeze({
		VolumeId = id,
		Id = definition.ZoneId or id,
		Name = definition.Name or id,
		Type = definition.Type,
		CFrame = definition.CFrame,
		Size = size,
		Priority = priority,
		Biome = definition.Biome,
		Difficulty = definition.Difficulty,
		AllowPvP = policy.Hostile and definition.AllowPvP == true,
		Policy = policy,
	})
	volumes[id] = volume
	if not policy.Hostile then
		protectedVolumes[id] = volume
	end
	if volume.Type == "Hell" then
		hellVolumes[id] = volume
	end
	return volume
end

function ZoneService.UnregisterVolume(id)
	volumes[id] = nil
	protectedVolumes[id] = nil
	hellVolumes[id] = nil
end

function ZoneService.GetZone(position)
	local best
	for _, volume in pairs(volumes) do
		local wins = not best
			or (best.Policy.Hostile and not volume.Policy.Hostile)
			or (
				best.Policy.Hostile == volume.Policy.Hostile
				and (
					volume.Priority > best.Priority
					or (volume.Priority == best.Priority and volume.VolumeId < best.VolumeId)
				)
			)
		if wins and intersects(volume, position, position, Vector3.zero) then
			best = volume
		end
	end
	return best or overworld
end

-- Encontros controlados pelo servidor (ondas de combate). Dentro do raio do encontro a
-- proteção territorial não bloqueia o combate; fora dele as regras normais continuam.
function ZoneService.BeginEncounter(id, center, radius)
	encounters[id] = { Center = center, Radius = radius }
end

function ZoneService.UpdateEncounter(id, center, radius)
	local encounter = encounters[id]
	if encounter then
		encounter.Center = center
		encounter.Radius = radius
	end
end

function ZoneService.EndEncounter(id)
	encounters[id] = nil
end

local function insideEncounter(position)
	for _, encounter in pairs(encounters) do
		local delta = Vector3.new(position.X - encounter.Center.X, 0, position.Z - encounter.Center.Z)
		if delta.Magnitude <= encounter.Radius then
			return true
		end
	end
	return false
end

-- A interseção também bloqueia pontos externos em lados opostos de uma zona protegida.
function ZoneService.CanHostileTraverse(from, to, clearance)
	if not isFiniteVector(from) or not isFiniteVector(to) then
		return false
	end
	for _, volume in pairs(protectedVolumes) do
		if intersects(volume, from, to, clearance or Vector3.zero) then
			if not (insideEncounter(from) and insideEncounter(to)) then
				return false
			end
		end
	end
	return true
end

function ZoneService.IsHell(position)
	for _, volume in pairs(hellVolumes) do
		if intersects(volume, position, position, Vector3.zero) then
			return true
		end
	end
	return false
end

function ZoneService.CanEngage(from, to, clearance)
	if not ZoneService.CanHostileTraverse(from, to, clearance) then
		return false
	end
	local fromHell, toHell = ZoneService.IsHell(from), ZoneService.IsHell(to)
	if fromHell ~= toHell then
		return false
	end
	if not fromHell then
		for _, volume in pairs(hellVolumes) do
			if intersects(volume, from, to, clearance or Vector3.zero) then
				return false
			end
		end
		return true
	end

	-- Uma rota entre dois volumes infernais deve permanecer coberta pela dimensão.
	local spans = {}
	for _, volume in hellVolumes do
		local first, last = clipSegment(volume, from, to, Vector3.zero)
		if first then
			if first == 0 and last == 1 then
				return true
			end
			table.insert(spans, { first, last })
		end
	end
	table.sort(spans, function(a, b)
		return a[1] < b[1]
	end)
	local covered = 0
	for _, span in spans do
		if span[1] > covered then
			return false
		end
		covered = math.max(covered, span[2])
	end
	return covered == 1
end

function ZoneService.CanSpawnHostile(position, controlled, clearance)
	if not ZoneService.CanHostileTraverse(position, position, clearance) then
		return false
	end
	-- Spawn controlado dentro do encontro da onda é permitido mesmo em zona protegida.
	if controlled and insideEncounter(position) then
		return true
	end
	local policy = ZoneService.GetZone(position).Policy
	return policy.Spawn == "Open" or (policy.Spawn == "Controlled" and controlled == true)
end

<<<<<<< Updated upstream
-- Ondas de treino ocupam apenas o exterior sem conteúdo autoral. A cidade inicial
-- é a exceção: o encontro controlado da onda (BeginEncounter) já libera o combate
-- dentro dela, e é onde o jogador começa.
function ZoneService.CanPlaceLegacyArena(center, radius)
	local margin = Vector3.new(radius, 6, radius)
	for _, volume in volumes do
		if volume.VolumeId ~= initialCityVolumeId and intersects(volume, center, center, margin) then
			return false
		end
	end
	return true
end

-- A cidade persistida tem a muralha em X/Z ±165. Esta adaptação só registra regras,
-- sem gerar peças nem executar CityBuilder.Build() sobre a cidade já editada.
if Workspace:FindFirstChild("City") then
	ZoneService.RegisterVolume(initialCityVolumeId, {
		Name = "Cidade inicial",
		Type = "InhabitedKingdom",
		CFrame = CFrame.new(0, 44, 0),
		Size = Vector3.new(330, 112, 330),
	})
end
=======
-- A cidade agora é gerada pelo WorldGenerator.BuildCities() usando CityBuilder.
-- Não registrar automaticamente aqui para evitar duplicação.
-- O WorldGenerator registra a zona "Reino_Cidade_Inicial" com tipo InhabitedKingdom.
>>>>>>> Stashed changes

local mapVolumes = {}
local mapAttributes =
	{ ZoneVolumeId = true, ZoneId = true, ZoneType = true, ZoneName = true, ZoneBiome = true, ZonePriority = true }

local function addMapVolume(part)
	if mapVolumes[part] then
		return
	end
	if not part:IsA("BasePart") then
		warn("ZoneVolume deve marcar uma peça: " .. part:GetFullName())
		return
	end

	local registeredId
	local function refresh()
		if registeredId then
			ZoneService.UnregisterVolume(registeredId)
			registeredId = nil
		end
		if not part:IsDescendantOf(Workspace) then
			return
		end

		local zoneId = part:GetAttribute("ZoneId")
		local volumeId = part:GetAttribute("ZoneVolumeId") or zoneId
		local kind = part:GetAttribute("ZoneType")
		local name = part:GetAttribute("ZoneName")
		local biome = part:GetAttribute("ZoneBiome")
		local priority = part:GetAttribute("ZonePriority")
		if
			not part.Anchored
			or part.CanCollide
			or type(zoneId) ~= "string"
			or zoneId == ""
			or type(volumeId) ~= "string"
			or volumeId == ""
			or type(kind) ~= "string"
			or not types[kind]
			or (name ~= nil and (type(name) ~= "string" or name == ""))
			or (biome ~= nil and (type(biome) ~= "string" or biome == ""))
			or (priority ~= nil and (type(priority) ~= "number" or not isFinite(priority)))
		then
			warn("ZoneVolume inválido: " .. part:GetFullName())
			return
		end

		local id = "mapa:" .. volumeId
		if volumes[id] then
			warn("ZoneVolume com identificador duplicado: " .. volumeId)
			return
		end
		ZoneService.RegisterVolume(id, {
			ZoneId = zoneId,
			Name = name or zoneId,
			Type = kind,
			Biome = biome,
			Priority = priority,
			CFrame = part.CFrame,
			Size = part.Size,
		})
		registeredId = id
	end

	local connections = { part.AncestryChanged:Connect(refresh) }
	for _, property in { "Anchored", "CanCollide", "CFrame", "Size" } do
		table.insert(connections, part:GetPropertyChangedSignal(property):Connect(refresh))
	end
	table.insert(
		connections,
		part.AttributeChanged:Connect(function(attribute)
			if mapAttributes[attribute] then
				refresh()
			end
		end)
	)
	mapVolumes[part] = function()
		for _, connection in connections do
			connection:Disconnect()
		end
		if registeredId then
			ZoneService.UnregisterVolume(registeredId)
		end
	end
	refresh()
end

CollectionService:GetInstanceAddedSignal(mapVolumeTag):Connect(addMapVolume)
CollectionService:GetInstanceRemovedSignal(mapVolumeTag):Connect(function(part)
	local remove = mapVolumes[part]
	if remove then
		remove()
		mapVolumes[part] = nil
	end
end)
for _, part in CollectionService:GetTagged(mapVolumeTag) do
	addMapVolume(part)
end

return ZoneService

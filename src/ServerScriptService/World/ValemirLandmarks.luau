-- Estruturas de exploração erguidas sobre o piso persistido de Valemir.
local CollectionService = game:GetService("CollectionService")
local Generation = require(script.Parent.ValemirGeneration)
local Landmarks = {}

-- Material, alvenaria, acabamento, altura do salão e rotação inicial da busca.
local styles = {
	valenor = { Enum.Material.Brick, Color3.fromRGB(150, 118, 92), Color3.fromRGB(184, 143, 68), 13, 0 },
	hroldar = { Enum.Material.Slate, Color3.fromRGB(104, 124, 141), Color3.fromRGB(196, 213, 229), 16, 3 },
	sylvaris = { Enum.Material.WoodPlanks, Color3.fromRGB(101, 76, 53), Color3.fromRGB(89, 142, 91), 12, 6 },
	vulkaryn = { Enum.Material.Basalt, Color3.fromRGB(81, 69, 71), Color3.fromRGB(173, 78, 50), 14, 9 },
	serath = { Enum.Material.Sandstone, Color3.fromRGB(189, 146, 96), Color3.fromRGB(66, 127, 141), 11, 12 },
	miramar = { Enum.Material.Limestone, Color3.fromRGB(201, 188, 157), Color3.fromRGB(62, 128, 126), 12, 15 },
}

local function protect(parent, site, point)
	local volume = Instance.new("Part")
	volume.Name = "valemir_" .. site.id
	volume.Anchored = true
	volume.CanCollide = false
	volume.CanTouch = false
	volume.CanQuery = false
	volume.Transparency = 1
	volume.Size = Vector3.new(2 * site.radius, 64, 2 * site.radius)
	volume.Position = point
	volume:SetAttribute("ZoneId", volume.Name)
	volume:SetAttribute("ZoneName", site.name)
	volume:SetAttribute("ZoneType", site.kind == "Kingdom" and "InhabitedKingdom" or "ProtectedVillage")
	volume:SetAttribute("ZonePriority", 50)
	volume:AddTag("ZoneVolume")
	volume.Parent = parent
end

-- Meia diagonal de 26 studs e faixa da estrada de 25, com folga de circulação.
local function clearOfRoads(site, point, origin)
	local p = Vector2.new(point.X - origin.X, point.Z - origin.Z)
	for _, segment in Generation.segments do
		if segment.island ~= site.island then
			continue
		end
		local a = Vector2.new(Generation.world(segment.start[1], segment.start[2]))
		local b = Vector2.new(Generation.world(segment.finish[1], segment.finish[2]))
		local v = b - a
		local t = math.clamp((p - a):Dot(v) / math.max(1, v:Dot(v)), 0, 1)
		if (p - a - v * t).Magnitude < 54 then
			return false
		end
	end
	return true
end

local function usable(stage, frame, spawns)
	for _, position in spawns do
		if (position - frame.Position).Magnitude < 35 then
			return false
		end
	end
	for _, x in { -18, 0, 18 } do
		for _, z in { -18, 0, 18 } do
			if not stage:measure(frame * Vector3.new(x, 0, z)) then
				return false
			end
		end
	end
	-- Inclui personagens e objetos consultáveis. O volume começa acima do chão.
	return #workspace:GetPartBoundsInBox(frame * CFrame.new(0, 11, 0), Vector3.new(38, 21.6, 38)) == 0
end

local function choose(stage, site, point, origin, spawns)
	for _, distance in { 68, 92, 128 } do
		if distance + 26 > site.radius then
			break
		end
		for i = 0, 15 do
			local angle = (styles[site.island][5] + i) * math.pi / 8
			local candidate = point + Vector3.new(math.cos(angle), 0, math.sin(angle)) * distance
			if not clearOfRoads(site, candidate, origin) then
				continue
			end
			local frame = CFrame.lookAt(candidate, point)
			if usable(stage, frame, spawns) then
				return frame
			end
		end
	end
	return nil
end

-- A face de entrada fica em Z negativo no referencial local de cada construção.
local function construct(model, site, frame)
	local style = styles[site.island]
	local height = style[4]
	local function block(name, x, y, z, w, h, d, trim, angle)
		local part = Instance.new(name == "Rampa" and "WedgePart" or "Part")
		part.Name = name
		part.Anchored = true
		part.CanTouch = false
		part.Size = Vector3.new(w, h, d)
		part.CFrame = frame * CFrame.new(x, y + h / 2, z) * CFrame.Angles(0, angle or 0, 0)
		part.Material = style[1]
		part.Color = style[trim and 3 or 2]
		part.Parent = model
	end
	local kind = site.kind
	local sides = { -1, 1 }
	if kind == "Kingdom" then
		for _, side in sides do
			for _, z in { -13, 0, 13 } do
				block("Pilar", side * 12, 0, z, 3, height, 3)
			end
			block("Cornija", side * 12, height, 0, 4, 1, 31, true)
		end
		block("Frontao", 0, height, -13, 20, 2, 3, true)
		block("Trono", 0, 0, 12, 7, 2, 5, true)
		block("Espaldar", 0, 2, 14, 7, 5, 1)
	elseif kind == "Fortress" then
		-- Rampa com inclinação de 26,6 graus termina nivelada no mirante.
		block("Rampa", 0, 0, -7, 12, 10, 20, true)
		block("Mirante", 0, 9, 10, 30, 1, 14)
		for _, s in sides do
			block("Torre", s * 12, 0, 10, 5, 9, 12)
			block("Guarda", s * 14, 10, 10, 2, 3, 14, true)
			block("Ameia", s * 11, 10, 16, 4, 5, 2)
		end
		block("Parapeito", 0, 10, 16, 18, 3, 2, true)
	elseif kind == "Village" then
		for _, side in sides do
			local z = side * 6
			block("Fundo", side * 16, 0, z, 2, 9, 20)
			for _, edge in sides do
				block("Parede", side * 11, 0, z + edge * 9, 8, 9, 2)
			end
			block("Beiral", side * 9, 9, z, 6, 1, 20, true)
			block("Bancada", side * 14, 0, z, 2, 2, 8, true)
		end
	elseif kind == "Cave" or kind == "Dungeon" then
		for i, z in { -12, 0, 12 } do
			local x = i == 2 and 3 or -2
			for _, side in sides do
				block("Rocha", x + side * 10, 0, z, 6, 11, 8)
			end
			block("Arco", x, 11, z, 26, 3, kind == "Cave" and 7 or 3, true)
		end
		if kind == "Dungeon" then
			for _, side in sides do
				block("Sarcofago", side * 14, 0, 6, 4, 3, 3, true)
			end
		end
	elseif kind == "BossArena" then
		for i = 0, 11 do
			if i % 3 == 0 then
				continue
			end
			local a = i * math.pi / 6
			block("Arquibancada", math.sin(a) * 15, 0, math.cos(a) * 15, 7, 4, 3, false, a)
			block("Borda", math.sin(a) * 15, 4, math.cos(a) * 15, 7, 1, 3, true, a)
		end
	elseif kind == "Wilderness" then
		for i = 0, 5 do
			local a = i * math.pi / 3
			local h = 5 + (i * 7) % 9
			local x, z = math.cos(a) * 14, math.sin(a) * 14
			block("Monolito", x, 0, z, 4, h, 4)
			block("Coroa", x, h, z, 6, 1, 6, true)
		end
	else
		for _, side in sides do
			for i, z in { -13, 0, 13 } do
				local h = i == 1 and 11 or 4 + (i * 3 + side) % 5
				block("Coluna", 12 * side, 0, z, 4, h, 4)
			end
		end
		block("Verga", 0, 11, -13, 28, 2, 4, true)
		if kind == "DevastatedKingdom" then
			block("Muralha", 0, 0, 14, 16, 6, 3)
			block("Altar", 0, 0, 10, 8, 2, 5, true)
		end
	end
end

function Landmarks.Build(folder, atlas, stage, origin)
	local spawns = {}
	for _, marker in CollectionService:GetTagged("RegionalEnemySpawn") do
		if marker:IsA("Attachment") and marker:IsDescendantOf(workspace) then
			table.insert(spawns, marker.WorldPosition)
		end
	end
	local spawnPoint = workspace:FindFirstChild("SpawnLocation")
	if spawnPoint and spawnPoint:IsA("BasePart") then
		table.insert(spawns, spawnPoint.Position)
	end
	local entries = Instance.new("Folder")
	entries.Name = "Marcos"
	for _, site in atlas.sites do
		if site.kind == "Port" then
			continue
		end
		local x, z = Generation.world(site.x, site.y)
		local point = stage:measure(Vector3.new(x, Generation.sample(x, z).height, z) + origin)
		if not point then
			warn("Valemir: piso não confirmado em " .. site.name)
			continue
		end
		if site.safe then
			protect(entries, site, point)
		end
		local frame = choose(stage, site, point, origin, spawns)
		if not frame then
			warn("Valemir: não há espaço livre para construir em " .. site.name)
			continue
		end
		local model = Instance.new("Model")
		model.Name = site.id
		model:SetAttribute("SiteId", site.id)
		model:SetAttribute("SiteKind", site.kind)
		model:SetAttribute("IslandId", site.island)
		model:SetAttribute("Entrada", frame * Vector3.new(0, 0, -20))
		construct(model, site, frame)
		model.Parent = entries
	end
	entries.Parent = folder
end
return Landmarks

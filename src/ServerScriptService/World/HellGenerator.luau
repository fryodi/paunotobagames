--[[
	HellGenerator - gera a dimensão independente do Inferno.

	Separado do mundo principal (Workspace.Hell), com seed determinística derivada
	da seed do mundo. Todo o servidor é autoritativo: o cliente nunca gera o Inferno.

	Pipeline:
	seed derivada
	 -> mapa de sub-regiões (Voronoi com ruído)
	 -> mapa de elevação (fBm) com abismos, plataformas e arena
	 -> rios de lava e piscinas (fluxo descendente)
	 -> fortalezas (Poisson Disk + grafo de salas), ruínas e cavernas
	 -> rotas de fuga (A*) com pontes, nivelamento e faróis
	 -> materialização em chunks (128 studs)
	 -> zonas, spawns, chefe, recursos, desafios, segredos e marcadores
]]

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.HellConfig)
local Terrain = require(script.Parent.BiomeTerrainGenerator)

local HellGenerator = {}

local CELL = Config.CellSize
local GRID = math.floor(Config.Size / CELL)
local HALF = Config.Size / 2
local CENTER = Config.Center
local BOTTOM_Y = CENTER.Y - 8
local GROUND_LEVEL = 2
local FORTRESS_RADIUS = 3
local CHUNK_CELLS = math.floor(Config.ChunkSize / CELL)

local SUBREGIONS = {
	{ id = "portoes", name = "Portões dos Condenados", x = -0.55, z = -0.55, elevation = 0 },
	{ id = "fortaleza", name = "Fortaleza das Cinzas", x = 0.48, z = -0.42, elevation = 3 },
	{ id = "rios", name = "Rios de Lava", x = 0.0, z = 0.45, elevation = -2 },
	{ id = "abismos", name = "Abismos", x = -0.5, z = 0.35, elevation = -3 },
	{ id = "cavernas", name = "Cavernas", x = 0.5, z = 0.42, elevation = 3 },
	{ id = "ruinas", name = "Ruínas", x = -0.15, z = -0.1, elevation = 1 },
	{ id = "arena", name = "Santuário das Correntes", x = 0.05, z = 0.12, elevation = 2 },
	{ id = "passagem", name = "Passagem Oculta", x = -0.25, z = 0.55, elevation = 0 },
}

local FORTRESS_NAMES = {
	"Fortaleza das Cinzas",
	"Bastião das Correntes",
	"Cidadela Quebrada",
	"Torre do Juramento Negro",
}

local RESOURCE_KINDS = {
	"Cinza Estelar",
	"Núcleo de Corrente",
	"Essência Infernal",
}

local lastResult = nil

local function cellIndex(gx, gz)
	return gx * GRID + gz
end

local function inBounds(gx, gz)
	return gx >= 0 and gx < GRID and gz >= 0 and gz < GRID
end

local function cellToWorld(gx, gz)
	return CENTER.X - HALF + (gx + 0.5) * CELL, CENTER.Z - HALF + (gz + 0.5) * CELL
end

local function clamp(value, minimum, maximum)
	if value < minimum then
		return minimum
	end
	if value > maximum then
		return maximum
	end
	return value
end

local function fbm(x, z, phase, octaves)
	local total = 0
	local amplitude = 1
	local frequency = 1
	local norm = 0
	for _ = 1, octaves do
		total += math.noise(x * frequency, z * frequency, phase + frequency * 0.37) * amplitude
		norm += amplitude
		amplitude *= 0.5
		frequency *= 2
	end
	return total / norm
end

local function subregionAt(gx, gz, phase)
	local nx = (gx + 0.5) / GRID * 2 - 1
	local nz = (gz + 0.5) / GRID * 2 - 1
	nx += fbm(nx * 2.1, nz * 2.1, phase + 11, 2) * 0.18
	nz += fbm(nx * 2.1 + 4.7, nz * 2.1 - 3.1, phase + 23, 2) * 0.18
	local best = SUBREGIONS[1]
	local bestDistance = math.huge
	for _, region in ipairs(SUBREGIONS) do
		local dx = nx - region.x
		local dz = nz - region.z
		local distance = dx * dx + dz * dz
		if distance < bestDistance then
			best = region
			bestDistance = distance
		end
	end
	return best
end

local function markCircle(map, cx, cz, radius)
	for gx = cx - radius, cx + radius do
		for gz = cz - radius, cz + radius do
			if inBounds(gx, gz) then
				local dx = gx - cx
				local dz = gz - cz
				if dx * dx + dz * dz <= radius * radius then
					map[cellIndex(gx, gz)] = true
				end
			end
		end
	end
end

local function samplePoissonCells(rng, minDistance, attempts, accept)
	local points = {}
	for _ = 1, attempts do
		local gx = rng:NextInteger(2, GRID - 3)
		local gz = rng:NextInteger(2, GRID - 3)
		if accept(gx, gz) then
			local valid = true
			for _, point in ipairs(points) do
				local dx = gx - point[1]
				local dz = gz - point[2]
				if dx * dx + dz * dz < minDistance * minDistance then
					valid = false
					break
				end
			end
			if valid then
				table.insert(points, { gx, gz })
			end
		end
	end
	return points
end

local function shuffle(rng, list)
	for index = #list, 2, -1 do
		local other = rng:NextInteger(1, index)
		list[index], list[other] = list[other], list[index]
	end
	return list
end

local function createPart(parent, name, size, position, color, material, canCollide)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = material
	part.CanCollide = canCollide ~= false
	part.Parent = parent
	return part
end

local function createMarkerPart(parent, name, position, size)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size or Vector3.new(2, 1, 2)
	part.CFrame = CFrame.new(position)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Parent = parent
	return part
end

function HellGenerator.deriveSeed(seed)
	local base = math.floor(tonumber(seed) or 1)
	return (base * 31 + Config.SeedSalt) % 2147483647
end

function HellGenerator.getHellFolder()
	local folder = Workspace:FindFirstChild(Config.RootFolder)
	if folder and folder:IsA("Folder") and folder:GetAttribute("GeneratedBy") == Config.GeneratedBy then
		return folder
	end
	return nil
end

function HellGenerator.getGenerated()
	local result = lastResult
	if result and result.folder and result.folder:IsDescendantOf(Workspace) then
		return result
	end
	return nil
end

local function traceLavaRiver(rng, startGx, startGz, heightMap, lavaMap, abyssMap, reserved)
	local path = {}
	local visited = {}
	local gx = startGx
	local gz = startGz
	for _ = 1, GRID * 2 do
		if not inBounds(gx, gz) then
			break
		end
		local index = cellIndex(gx, gz)
		if visited[index] or reserved[index] or lavaMap[index] or abyssMap[index] then
			break
		end
		local currentHeight = heightMap[index]
		local bestX, bestZ, bestHeight = nil, nil, math.huge
		for dx = -1, 1 do
			for dz = -1, 1 do
				if dx ~= 0 or dz ~= 0 then
					local nx = gx + dx
					local nz = gz + dz
					if inBounds(nx, nz) then
						local neighborIndex = cellIndex(nx, nz)
						if
							not visited[neighborIndex]
							and not reserved[neighborIndex]
							and not abyssMap[neighborIndex]
							and not lavaMap[neighborIndex]
						then
							local neighborHeight = heightMap[neighborIndex] + (rng:NextNumber() - 0.5) * 0.15
							if neighborHeight <= currentHeight and neighborHeight < bestHeight then
								bestX, bestZ, bestHeight = nx, nz, neighborHeight
							end
						end
					end
				end
			end
		end
		visited[index] = true
		table.insert(path, { gx = gx, gz = gz })
		if not bestX then
			break
		end
		gx = bestX
		gz = bestZ
	end
	return path
end

local function buildLavaRivers(rng, heightMap, lavaMap, abyssMap, reserved, phase)
	local sources = {}
	for gx = 0, GRID - 1 do
		for gz = 0, GRID - 1 do
			local index = cellIndex(gx, gz)
			if not reserved[index] and not abyssMap[index] and heightMap[index] >= 5 then
				table.insert(sources, {
					gx = gx,
					gz = gz,
					height = heightMap[index],
					index = index,
				})
			end
		end
	end
	table.sort(sources, function(a, b)
		if a.height == b.height then
			return a.index < b.index
		end
		return a.height > b.height
	end)

	local chosen = {}
	for _, source in ipairs(sources) do
		if #chosen >= 3 then
			break
		end
		local valid = true
		for _, other in ipairs(chosen) do
			local dx = source.gx - other.gx
			local dz = source.gz - other.gz
			if dx * dx + dz * dz < 36 then
				valid = false
				break
			end
		end
		if valid then
			table.insert(chosen, source)
		end
	end

	if #chosen == 0 then
		table.insert(chosen, { gx = 16, gz = 4, height = 5, index = cellIndex(16, 4) })
		table.insert(chosen, { gx = 4, gz = 16, height = 5, index = cellIndex(4, 16) })
	end

	local rivers = {}
	for _, source in ipairs(chosen) do
		local path = traceLavaRiver(rng, source.gx, source.gz, heightMap, lavaMap, abyssMap, reserved)
		if #path > 0 then
			for _, cell in ipairs(path) do
				lavaMap[cellIndex(cell.gx, cell.gz)] = true
			end
			local sink = path[#path]
			for dx = -1, 1 do
				for dz = -1, 1 do
					local nx = sink.gx + dx
					local nz = sink.gz + dz
					if inBounds(nx, nz) then
						local index = cellIndex(nx, nz)
						if not reserved[index] and not abyssMap[index] then
							if dx * dx + dz * dz <= 2 then
								lavaMap[index] = true
							end
						end
					end
				end
			end
			table.insert(rivers, { cells = path, source = source, sink = sink })
		end
	end

	if #rivers == 0 then
		local fallback = { gx = 16, gz = 8 }
		lavaMap[cellIndex(fallback.gx, fallback.gz)] = true
		table.insert(rivers, {
			cells = { fallback },
			source = fallback,
			sink = fallback,
			fallback = true,
		})
		warn("HellGenerator: nenhum rio de lava encontrado; rio de contingência criado (" .. tostring(phase) .. ")")
	end

	return rivers
end

local function buildFortressGraph(rng, centerGx, centerGz)
	local offsets = {
		{ 0, 0 },
		{ -2, -1 },
		{ -1, -2 },
		{ 1, -2 },
		{ 2, -1 },
		{ -2, 1 },
		{ -1, 2 },
		{ 1, 2 },
		{ 2, 1 },
	}
	local rooms = { { gx = centerGx, gz = centerGz } }
	local shuffled = {}
	for index = 2, #offsets do
		table.insert(shuffled, offsets[index])
	end
	shuffle(rng, shuffled)
	local target = rng:NextInteger(4, 6)
	for _, offset in ipairs(shuffled) do
		if #rooms >= target then
			break
		end
		local gx = centerGx + offset[1]
		local gz = centerGz + offset[2]
		if inBounds(gx, gz) then
			table.insert(rooms, { gx = gx, gz = gz })
		end
	end

	local edges = {}
	local linked = {}
	for index = 2, #rooms do
		local bestRoom = 1
		local bestDistance = math.huge
		for other = 1, index - 1 do
			local dx = rooms[index].gx - rooms[other].gx
			local dz = rooms[index].gz - rooms[other].gz
			local distance = dx * dx + dz * dz
			if distance < bestDistance then
				bestRoom = other
				bestDistance = distance
			end
		end
		table.insert(edges, { a = bestRoom, b = index })
		linked[bestRoom .. ":" .. index] = true
	end

	if #rooms > 2 then
		local bestA, bestB, bestDistance = nil, nil, math.huge
		for a = 1, #rooms do
			for b = a + 1, #rooms do
				if not linked[a .. ":" .. b] then
					local dx = rooms[a].gx - rooms[b].gx
					local dz = rooms[a].gz - rooms[b].gz
					local distance = dx * dx + dz * dz
					if distance < bestDistance then
						bestA, bestB, bestDistance = a, b, distance
					end
				end
			end
		end
		if bestA and bestB then
			table.insert(edges, { a = bestA, b = bestB })
		end
	end

	return rooms, edges
end

local function footprintFree(gx, gz, radius, maps)
	for x = gx - radius, gx + radius do
		for z = gz - radius, gz + radius do
			if not inBounds(x, z) then
				return false
			end
			local dx = x - gx
			local dz = z - gz
			if dx * dx + dz * dz <= radius * radius then
				local index = cellIndex(x, z)
				if maps.reserved[index] or maps.lava[index] or maps.abyss[index] or maps.fortress[index] then
					return false
				end
			end
		end
	end
	return true
end

local function markFootprint(map, gx, gz, radius, value)
	for x = gx - radius, gx + radius do
		for z = gz - radius, gz + radius do
			if inBounds(x, z) then
				local dx = x - gx
				local dz = z - gz
				if dx * dx + dz * dz <= radius * radius then
					map[cellIndex(x, z)] = value
				end
			end
		end
	end
end

local function planFortresses(rng, heightMap, maps)
	local sites = samplePoissonCells(rng, 8, 400, function(gx, gz)
		return footprintFree(gx, gz, FORTRESS_RADIUS, maps)
	end)

	local function farEnough(gx, gz, minDistance)
		for _, point in ipairs(sites) do
			local dx = gx - point[1]
			local dz = gz - point[2]
			if dx * dx + dz * dz < minDistance * minDistance then
				return false
			end
		end
		return true
	end

	if #sites < 3 then
		local candidates = {}
		for gx = FORTRESS_RADIUS, GRID - 1 - FORTRESS_RADIUS do
			for gz = FORTRESS_RADIUS, GRID - 1 - FORTRESS_RADIUS do
				if footprintFree(gx, gz, FORTRESS_RADIUS, maps) then
					table.insert(candidates, { gx, gz })
				end
			end
		end
		shuffle(rng, candidates)
		for _, candidate in ipairs(candidates) do
			if #sites >= 3 then
				break
			end
			if farEnough(candidate[1], candidate[2], 4) then
				table.insert(sites, { candidate[1], candidate[2] })
			end
		end
	end
	if #sites == 0 then
		warn("HellGenerator: nenhum sítio livre para fortaleza; usando sítio de contingência")
		table.insert(sites, { GRID // 2, GRID // 2 })
	end

	local fortresses = {}
	local count = math.min(#sites, #FORTRESS_NAMES)
	for index = 1, count do
		local point = sites[index]
		local gx, gz = point[1], point[2]
		local centerIndex = cellIndex(gx, gz)
		local topHeight = math.max(heightMap[centerIndex], GROUND_LEVEL)
		local id = "fortaleza_" .. index
		markFootprint(maps.fortress, gx, gz, FORTRESS_RADIUS, id)
		for x = gx - FORTRESS_RADIUS, gx + FORTRESS_RADIUS do
			for z = gz - FORTRESS_RADIUS, gz + FORTRESS_RADIUS do
				if inBounds(x, z) then
					local dx = x - gx
					local dz = z - gz
					if dx * dx + dz * dz <= FORTRESS_RADIUS * FORTRESS_RADIUS then
						heightMap[cellIndex(x, z)] = topHeight
					end
				end
			end
		end
		local rooms, edges = buildFortressGraph(rng, gx, gz)
		local worldX, worldZ = cellToWorld(gx, gz)
		table.insert(fortresses, {
			id = id,
			name = FORTRESS_NAMES[index],
			gx = gx,
			gz = gz,
			x = worldX,
			z = worldZ,
			topHeight = topHeight,
			rooms = rooms,
			edges = edges,
			footprint = { radius = FORTRESS_RADIUS, cells = 29 },
		})
	end
	return fortresses
end

local function planRuins(rng, heightMap, maps)
	local points = samplePoissonCells(rng, 5, 180, function(gx, gz)
		local index = cellIndex(gx, gz)
		return not maps.reserved[index] and not maps.lava[index] and not maps.abyss[index] and not maps.fortress[index]
	end)
	local ruins = {}
	local limit = math.min(#points, 8)
	for index = 1, limit do
		local point = points[index]
		local gx, gz = point[1], point[2]
		local worldX, worldZ = cellToWorld(gx, gz)
		local topHeight = heightMap[cellIndex(gx, gz)]
		local id = "ruina_" .. index
		table.insert(ruins, {
			id = id,
			name = "Ruína " .. index,
			gx = gx,
			gz = gz,
			x = worldX,
			z = worldZ,
			topHeight = topHeight,
			pillars = {
				{ offsetX = -5, offsetZ = -4, height = 6 },
				{ offsetX = 5, offsetZ = -4, height = 4 },
				{ offsetX = 0, offsetZ = 5, height = 5 },
			},
		})
		maps.ruin[cellIndex(gx, gz)] = id
	end
	return ruins
end

local function planCaves(heightMap, maps, subregionMap)
	local candidates = {}
	for gx = 1, GRID - 2 do
		for gz = 1, GRID - 2 do
			local index = cellIndex(gx, gz)
			if
				subregionMap[index] == "cavernas"
				and not maps.reserved[index]
				and not maps.lava[index]
				and not maps.abyss[index]
				and not maps.fortress[index]
				and not maps.ruin[index]
			then
				table.insert(candidates, { gx = gx, gz = gz, index = index })
			end
		end
	end
	local caves = {}
	for _, candidate in ipairs(candidates) do
		if #caves >= 2 then
			break
		end
		local valid = true
		for _, cave in ipairs(caves) do
			local dx = candidate.gx - cave.gx
			local dz = candidate.gz - cave.gz
			if dx * dx + dz * dz < 36 then
				valid = false
				break
			end
		end
		if valid then
			local worldX, worldZ = cellToWorld(candidate.gx, candidate.gz)
			local id = "caverna_" .. (#caves + 1)
			maps.cave[candidate.index] = id
			table.insert(caves, {
				id = id,
				name = "Caverna " .. (#caves + 1),
				gx = candidate.gx,
				gz = candidate.gz,
				index = candidate.index,
				x = worldX,
				z = worldZ,
				topHeight = heightMap[candidate.index],
			})
		end
	end
	if #caves == 0 then
		local fallback = nil
		for gx = 1, GRID - 2 do
			for gz = 1, GRID - 2 do
				local index = cellIndex(gx, gz)
				if
					subregionMap[index] == "cavernas"
					and not maps.reserved[index]
					and not maps.lava[index]
					and not maps.abyss[index]
					and not maps.fortress[index]
					and not maps.ruin[index]
				then
					fallback = { gx = gx, gz = gz, index = index }
					break
				end
			end
			if fallback then
				break
			end
		end
		if not fallback then
			for gx = 1, GRID - 2 do
				for gz = 1, GRID - 2 do
					local index = cellIndex(gx, gz)
					if not maps.reserved[index] and not maps.lava[index] and not maps.abyss[index] then
						fallback = { gx = gx, gz = gz, index = index }
						break
					end
				end
				if fallback then
					break
				end
			end
		end
		if fallback then
			local worldX, worldZ = cellToWorld(fallback.gx, fallback.gz)
			maps.cave[fallback.index] = "caverna_1"
			table.insert(caves, {
				id = "caverna_1",
				name = "Caverna 1",
				gx = fallback.gx,
				gz = fallback.gz,
				index = fallback.index,
				x = worldX,
				z = worldZ,
				topHeight = heightMap[fallback.index],
			})
		end
	end
	return caves
end

local function aStar(startGx, startGz, goalGx, goalGz, costAt)
	local startIndex = cellIndex(startGx, startGz)
	local goalIndex = cellIndex(goalGx, goalGz)
	local open = { startIndex }
	local inOpen = { [startIndex] = true }
	local gScore = { [startIndex] = 0 }
	local fScore = { [startIndex] = math.abs(startGx - goalGx) + math.abs(startGz - goalGz) }
	local cameFrom = {}
	local closed = {}

	while #open > 0 do
		local bestPosition = 1
		local current = open[1]
		local bestF = fScore[current] or math.huge
		for position = 2, #open do
			local candidate = open[position]
			local candidateF = fScore[candidate] or math.huge
			if candidateF < bestF then
				bestF = candidateF
				bestPosition = position
				current = candidate
			end
		end

		if current == goalIndex then
			local path = {}
			local node = goalIndex
			while node do
				local gx = math.floor(node / GRID)
				local gz = node % GRID
				table.insert(path, 1, { gx = gx, gz = gz })
				node = cameFrom[node]
			end
			return path
		end

		table.remove(open, bestPosition)
		inOpen[current] = nil
		closed[current] = true

		local currentX = math.floor(current / GRID)
		local currentZ = current % GRID
		local directions = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
		for _, direction in ipairs(directions) do
			local nx = currentX + direction[1]
			local nz = currentZ + direction[2]
			if inBounds(nx, nz) then
				local neighborIndex = cellIndex(nx, nz)
				local stepCost = costAt(neighborIndex)
				if stepCost and not closed[neighborIndex] then
					local tentative = (gScore[current] or 0) + stepCost
					if tentative < (gScore[neighborIndex] or math.huge) then
						cameFrom[neighborIndex] = current
						gScore[neighborIndex] = tentative
						local heuristic = math.abs(nx - goalGx) + math.abs(nz - goalGz)
						fScore[neighborIndex] = tentative + heuristic
						if not inOpen[neighborIndex] then
							table.insert(open, neighborIndex)
							inOpen[neighborIndex] = true
						end
					end
				end
			end
		end
	end

	return nil
end

local function buildEscapeRoute(routeId, startCell, goalCell, heightMap, maps, routeMap)
	local function costAt(index)
		-- Rotas de fuga não atravessam estruturas: evita paredes/pilares e mantém
		-- o piso contínuo do caminho garantido.
		if maps.fortress[index] or maps.ruin[index] or maps.cave[index] or maps.arena[index] then
			return nil
		end
		local cost = 1
		if maps.lava[index] then
			cost += 8
		elseif maps.abyss[index] then
			cost += 6
		end
		return cost
	end

	local path = aStar(startCell[1], startCell[2], goalCell[1], goalCell[2], costAt)
	if not path then
		warn("HellGenerator: rota " .. tostring(routeId) .. " sem caminho livre; usando rota direta nivelada")
		path = {}
		local gx, gz = startCell[1], startCell[2]
		table.insert(path, { gx = gx, gz = gz })
		while gx ~= goalCell[1] do
			gx += gx < goalCell[1] and 1 or -1
			table.insert(path, { gx = gx, gz = gz })
		end
		while gz ~= goalCell[2] do
			gz += gz < goalCell[2] and 1 or -1
			table.insert(path, { gx = gx, gz = gz })
		end
	end

	for _, cell in ipairs(path) do
		local index = cellIndex(cell.gx, cell.gz)
		routeMap[index] = routeId
		-- Células de lava/abismo recebem ponte no nível do caminho; estruturas e
		-- arena preservam a cota original.
		if
			not maps.lava[index]
			and not maps.abyss[index]
			and not maps.fortress[index]
			and not maps.ruin[index]
			and not maps.cave[index]
			and not maps.arena[index]
		then
			heightMap[index] = GROUND_LEVEL
		end
	end

	return path
end

local function createChunkFolder(chunksFolder)
	local folder = Instance.new("Folder")
	folder.Name = "Chunks"
	folder.Parent = chunksFolder
	return folder
end

local function chunkFor(chunksFolder, cache, gx, gz)
	local chunkX = math.floor(gx / CHUNK_CELLS)
	local chunkZ = math.floor(gz / CHUNK_CELLS)
	local key = chunkX .. "_" .. chunkZ
	if not cache[key] then
		local folder = Instance.new("Folder")
		folder.Name = "Chunk_" .. key
		folder.Parent = chunksFolder
		folder:SetAttribute("ChunkX", chunkX)
		folder:SetAttribute("ChunkZ", chunkZ)
		cache[key] = folder
	end
	return cache[key]
end

local function materializeTerrain(root, heightMap, maps, routes, beacons)
	local chunksFolder = createChunkFolder(root)
	local chunkCache = {}
	local bridges = {}
	local bridgeMap = {}
	for _, route in ipairs(routes) do
		for _, cell in ipairs(route.path) do
			local index = cellIndex(cell.gx, cell.gz)
			if maps.lava[index] or maps.abyss[index] then
				if not bridgeMap[index] then
					bridgeMap[index] = true
					local worldX, worldZ = cellToWorld(cell.gx, cell.gz)
					local parent = chunkFor(chunksFolder, chunkCache, cell.gx, cell.gz)
					local bridge = createPart(
						parent,
						"PonteInfernal",
						Vector3.new(CELL, 1, CELL),
						Vector3.new(worldX, CENTER.Y + GROUND_LEVEL - 0.5, worldZ),
						Color3.fromRGB(46, 38, 40),
						Enum.Material.Slate,
						true
					)
					bridge:SetAttribute("RouteId", route.id)
					table.insert(bridges, { gx = cell.gx, gz = cell.gz, part = bridge })
				end
			end
		end
	end

	for gx = 0, GRID - 1 do
		for gz = 0, GRID - 1 do
			local index = cellIndex(gx, gz)
			local worldX, worldZ = cellToWorld(gx, gz)
			local parent = chunkFor(chunksFolder, chunkCache, gx, gz)
			if maps.lava[index] then
				-- Mantenha o rio abaixo do tabuleiro das pontes, mesmo em encostas.
				local top = CENTER.Y + heightMap[index] - 0.25
				if bridgeMap[index] then
					top = math.min(top, CENTER.Y + GROUND_LEVEL - 1.25)
				end
				Terrain.GenerateLavaCell(
					parent,
					Vector3.new(worldX, top - 0.5, worldZ),
					Vector3.new(CELL, 1, CELL),
					"hell_lava"
				)
			else
				local topHeight = CENTER.Y + heightMap[index]
				local thickness = math.max(1, topHeight - BOTTOM_Y)
				local position = Vector3.new(worldX, topHeight - 0.5 - thickness / 2, worldZ)
				Terrain.GenerateTerrainCell(parent, position, "Hell", Vector3.new(CELL, thickness, CELL))
			end
		end
	end

	local beaconFolder = Instance.new("Folder")
	beaconFolder.Name = "RotaDeFuga"
	beaconFolder.Parent = root
	local beaconCache = {}
	for _, route in ipairs(routes) do
		-- O selo fica no próprio trajeto nivelado, quatro células antes da passagem.
		if route.id == "passagem_oculta" then
			local cell = route.path[math.max(2, #route.path - 4)]
			local x, z = cellToWorld(cell.gx, cell.gz)
			local seal = createPart(
				beaconFolder,
				"SeloVioleta",
				Vector3.new(3, 3, 3),
				Vector3.new(x - 3, CENTER.Y + GROUND_LEVEL + 3, z),
				Color3.fromRGB(188, 125, 255),
				Enum.Material.Neon,
				false
			)
			seal.Shape = Enum.PartType.Ball
			seal.CanTouch = false
			seal.CanQuery = false
			CollectionService:AddTag(seal, Config.Escape.SealTag)
		end
		local interval = math.max(1, Config.Escape.BeaconInterval)
		for position, cell in ipairs(route.path) do
			if position == 1 or position == #route.path or position % interval == 0 then
				local index = cellIndex(cell.gx, cell.gz)
				if not beaconCache[index] then
					beaconCache[index] = true
					local worldX, worldZ = cellToWorld(cell.gx, cell.gz)
					local beacon = createPart(
						beaconFolder,
						"FarolDeFuga",
						Vector3.new(1.5, 3, 1.5),
						Vector3.new(worldX + CELL * 0.35, CENTER.Y + GROUND_LEVEL + 2, worldZ),
						route.guaranteed and Color3.fromRGB(255, 92, 36) or Color3.fromRGB(148, 100, 255),
						Enum.Material.Neon,
						false
					)
					beacon.CanQuery = false
					beacon.CanTouch = false
					beacon:SetAttribute("RouteId", route.id)
					beacon:SetAttribute("Step", position)
					CollectionService:AddTag(beacon, Config.Escape.BeaconTag)
					table.insert(beacons, beacon)
				end
			end
		end
	end

	return bridges, beacons
end

local function buildFortress(structureFolder, fortress)
	local model = Instance.new("Model")
	model.Name = fortress.id
	model:SetAttribute("HellStructure", "Fortress")
	model:SetAttribute("FortressName", fortress.name)
	model.Parent = structureFolder

	local floorTop = CENTER.Y + fortress.topHeight + 0.5
	for _, room in ipairs(fortress.rooms) do
		local worldX, worldZ = cellToWorld(room.gx, room.gz)
		local floor = createPart(
			model,
			"PisoFortaleza",
			Vector3.new(CELL * 1.5, 1, CELL * 1.5),
			Vector3.new(worldX, floorTop - 0.5, worldZ),
			Color3.fromRGB(52, 44, 48),
			Enum.Material.Slate,
			true
		)
		floor:SetAttribute("Room", true)
	end

	local centerWorldX, centerWorldZ = cellToWorld(fortress.gx, fortress.gz)
	local brazier = createPart(
		model,
		"BraseiroInfernal",
		Vector3.new(3, 4, 3),
		Vector3.new(centerWorldX, floorTop + 2, centerWorldZ),
		Color3.fromRGB(255, 90, 30),
		Enum.Material.Neon,
		false
	)
	brazier.CanQuery = false
	brazier.CanTouch = false

	local corners = {
		{ -2.3, -2.3 },
		{ 2.3, -2.3 },
		{ -2.3, 2.3 },
		{ 2.3, 2.3 },
	}
	for _, corner in ipairs(corners) do
		createPart(
			model,
			"PilarFortaleza",
			Vector3.new(4, 10, 4),
			Vector3.new(centerWorldX + corner[1] * CELL, floorTop + 5, centerWorldZ + corner[2] * CELL),
			Color3.fromRGB(40, 34, 38),
			Enum.Material.Slate,
			true
		)
	end

	for _, edge in ipairs(fortress.edges) do
		local roomA = fortress.rooms[edge.a]
		local roomB = fortress.rooms[edge.b]
		if roomA and roomB then
			local ax, az = cellToWorld(roomA.gx, roomA.gz)
			local bx, bz = cellToWorld(roomB.gx, roomB.gz)
			local middleX = (ax + bx) * 0.5
			local middleZ = (az + bz) * 0.5
			local dx = bx - ax
			local dz = bz - az
			local length = math.sqrt(dx * dx + dz * dz)
			local yaw = math.atan2(dz, dx)
			local wall = createPart(
				model,
				"MuralhaFortaleza",
				Vector3.new(math.max(4, length - CELL * 1.2), 3, 1.5),
				Vector3.new(middleX, floorTop + 1.5, middleZ),
				Color3.fromRGB(34, 28, 32),
				Enum.Material.Slate,
				false
			)
			wall.CFrame = CFrame.new(wall.Position) * CFrame.Angles(0, -yaw, 0)
		end
	end

	return model
end

local function buildRuin(structureFolder, ruin)
	local model = Instance.new("Model")
	model.Name = ruin.id
	model:SetAttribute("HellStructure", "Ruin")
	model.Parent = structureFolder
	local baseTop = CENTER.Y + ruin.topHeight
	for _, pillar in ipairs(ruin.pillars) do
		createPart(
			model,
			"PilarRuina",
			Vector3.new(2.5, pillar.height, 2.5),
			Vector3.new(ruin.x + pillar.offsetX, baseTop + pillar.height / 2, ruin.z + pillar.offsetZ),
			Color3.fromRGB(74, 62, 58),
			Enum.Material.Cobblestone,
			true
		)
	end
	createPart(
		model,
		"LintelRuina",
		Vector3.new(12, 1.5, 2),
		Vector3.new(ruin.x, baseTop + 4.5, ruin.z - 4),
		Color3.fromRGB(62, 52, 50),
		Enum.Material.Cobblestone,
		true
	)
	return model
end

local function buildCave(structureFolder, cave)
	local model = Instance.new("Model")
	model.Name = cave.id
	model:SetAttribute("HellStructure", "Cave")
	model.Parent = structureFolder
	local baseTop = CENTER.Y + cave.topHeight
	local left = createPart(
		model,
		"ParedeCaverna",
		Vector3.new(4, 10, 14),
		Vector3.new(cave.x - 8, baseTop + 5, cave.z),
		Color3.fromRGB(34, 29, 31),
		Enum.Material.Rock,
		true
	)
	left.Size = Vector3.new(4, 10, 14)
	local right = createPart(
		model,
		"ParedeCaverna",
		Vector3.new(4, 10, 14),
		Vector3.new(cave.x + 8, baseTop + 5, cave.z),
		Color3.fromRGB(34, 29, 31),
		Enum.Material.Rock,
		true
	)
	right.Name = "ParedeCavernaDireita"
	createPart(
		model,
		"EntradaCaverna",
		Vector3.new(20, 3, 4),
		Vector3.new(cave.x, baseTop + 10, cave.z),
		Color3.fromRGB(28, 24, 26),
		Enum.Material.Rock,
		false
	)
	return model
end

local function createZone(parent, id, name, kind, biome, position, size, priority)
	local zone = Instance.new("Part")
	zone.Name = id
	zone.Anchored = true
	zone.CanCollide = false
	zone.CanQuery = false
	zone.CanTouch = false
	zone.Transparency = 1
	zone.Size = size
	zone.Position = position
	zone:SetAttribute("ZoneId", id)
	zone:SetAttribute("ZoneName", name)
	zone:SetAttribute("ZoneType", kind)
	zone:SetAttribute("ZoneBiome", biome)
	zone:SetAttribute("ZonePriority", priority)
	zone.Parent = parent
	CollectionService:AddTag(zone, "ZoneVolume")
	return zone
end

local function addSpawnMarker(parent, name, position, family, arenaRadius, respawnDelay)
	local part = createMarkerPart(parent, name, position, Vector3.new(3, 1, 3))
	part:SetAttribute("EnemyFamily", family)
	if arenaRadius then
		part:SetAttribute("ArenaRadius", arenaRadius)
		part:SetAttribute("RespawnDelay", respawnDelay or 180)
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "SpawnAttachment"
	attachment.Parent = part
	if arenaRadius then
		attachment:SetAttribute("ArenaRadius", arenaRadius)
		attachment:SetAttribute("RespawnDelay", respawnDelay or 180)
	end
	attachment:SetAttribute("EnemyFamily", family)
	CollectionService:AddTag(attachment, "RegionalEnemySpawn")
	return attachment
end

local function createMarkerDisplay(markersFolder, name, position, color, tag)
	local existing = markersFolder:FindFirstChild(name)
	if existing then
		return existing
	end
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = markersFolder
	local left = createPart(
		model,
		"ArcoEsquerdo",
		Vector3.new(2, 10, 2),
		position + Vector3.new(-5, 4, 0),
		Color3.fromRGB(44, 38, 40),
		Enum.Material.Slate,
		false
	)
	left.CanQuery = false
	left.CanTouch = false
	local right = createPart(
		model,
		"ArcoDireito",
		Vector3.new(2, 10, 2),
		position + Vector3.new(5, 4, 0),
		Color3.fromRGB(44, 38, 40),
		Enum.Material.Slate,
		false
	)
	right.CanQuery = false
	right.CanTouch = false
	local top = createPart(
		model,
		"ArcoTopo",
		Vector3.new(12, 2, 2),
		position + Vector3.new(0, 9, 0),
		color,
		Enum.Material.Neon,
		false
	)
	top.CanQuery = false
	top.CanTouch = false
	model:SetAttribute("PortalTag", tag)
	return model
end

local function ensureMarker(markersFolder, name, position, tag, role, attributes, portalColor)
	local existingPart = nil
	local existingAttachment = nil
	for _, child in ipairs(markersFolder:GetChildren()) do
		if child:IsA("BasePart") and child.Name == name then
			for _, descendant in ipairs(child:GetChildren()) do
				if descendant:IsA("Attachment") and CollectionService:HasTag(descendant, tag) then
					existingPart = child
					existingAttachment = descendant
					break
				end
			end
		end
	end

	local part = existingPart
	local attachment = existingAttachment
	if not part or not attachment then
		part = createMarkerPart(markersFolder, name, position, Vector3.new(4, 1, 4))
		attachment = Instance.new("Attachment")
		attachment.Name = "RootAttachment"
		attachment.Parent = part
		part:SetAttribute("MarkerRole", role)
		if portalColor then
			createMarkerDisplay(markersFolder, name .. "_Portal", position, portalColor, tag)
		end
	end

	if attributes then
		for key, value in pairs(attributes) do
			part:SetAttribute(key, value)
			attachment:SetAttribute(key, value)
		end
	end
	part:SetAttribute("MarkerRole", role)
	attachment:SetAttribute("MarkerRole", role)
	CollectionService:AddTag(attachment, tag)
	return { part = part, attachment = attachment }
end

function HellGenerator.ensureMarkers(hellData)
	local root = (hellData and hellData.folder) or HellGenerator.getHellFolder()
	if not root or not root:IsDescendantOf(Workspace) then
		return nil
	end
	local markersFolder = root:FindFirstChild("Markers")
	if not markersFolder then
		return nil
	end

	local arrivalPosition = root:GetAttribute("ArrivalPosition")
	local exitPosition = root:GetAttribute("ExitPosition")
	local secretPosition = root:GetAttribute("SecretExitPosition")
	if typeof(arrivalPosition) ~= "Vector3" or typeof(exitPosition) ~= "Vector3" then
		return nil
	end

	local arrival = ensureMarker(markersFolder, "ChegadaInfernal", arrivalPosition, "HellArrival", "arrival")
	local mainExit = ensureMarker(markersFolder, "SaidaInfernal", exitPosition, "HellExit", "exit", {
		EscapeRoute = "portal_principal",
		EscapeKind = "portal",
		Requirement = Config.Escape.MainRequirement,
		Guaranteed = true,
	}, Color3.fromRGB(255, 104, 44))

	local secretExit = nil
	if Config.Escape.SecretPassageEnabled and typeof(secretPosition) == "Vector3" then
		secretExit = ensureMarker(markersFolder, "PassagemOculta", secretPosition, "HellExit", "secret_exit", {
			EscapeRoute = "passagem_oculta",
			EscapeKind = "secret_passage",
			Requirement = Config.Escape.SecretRequirement,
			Guaranteed = false,
		}, Color3.fromRGB(130, 86, 255))
	end

	local result = {
		folder = markersFolder,
		arrival = arrival.part,
		arrivalAttachment = arrival.attachment,
		exit = mainExit.part,
		exitAttachment = mainExit.attachment,
		secretExit = secretExit and secretExit.part,
		secretExitAttachment = secretExit and secretExit.attachment,
		exits = { mainExit.part },
		arrivalPosition = arrivalPosition,
		exitPosition = exitPosition,
		secretExitPosition = typeof(secretPosition) == "Vector3" and secretPosition or nil,
	}
	if secretExit then
		table.insert(result.exits, secretExit.part)
	end
	if hellData then
		hellData.markers = result
	end
	return result
end

local function materializeMarkers(root, arrivalPosition, exitPosition, secretPosition)
	local markersFolder = Instance.new("Folder")
	markersFolder.Name = "Markers"
	markersFolder.Parent = root
	root:SetAttribute("ArrivalPosition", arrivalPosition)
	root:SetAttribute("ExitPosition", exitPosition)
	if secretPosition then
		root:SetAttribute("SecretExitPosition", secretPosition)
	end
	lastResult = { folder = root }
	return HellGenerator.ensureMarkers(lastResult)
end

local function buildZoneSet(root, subregionMap)
	local zonesFolder = Instance.new("Folder")
	zonesFolder.Name = "Zones"
	zonesFolder.Parent = root

	local worldCenter = Vector3.new(CENTER.X, CENTER.Y + GROUND_LEVEL + 32, CENTER.Z)
	createZone(
		zonesFolder,
		"hell_dimensao",
		"Inferno",
		"Hell",
		"Hell",
		worldCenter,
		Vector3.new(Config.Size, 100, Config.Size),
		5
	)

	local countByRegion = {}
	for index = 0, GRID * GRID - 1 do
		local regionId = subregionMap[index]
		if regionId then
			countByRegion[regionId] = (countByRegion[regionId] or 0) + 1
		end
	end

	for _, region in ipairs(SUBREGIONS) do
		local position =
			Vector3.new(CENTER.X + region.x * HALF, CENTER.Y + GROUND_LEVEL + 22, CENTER.Z + region.z * HALF)
		createZone(
			zonesFolder,
			"hell_" .. region.id,
			region.name,
			"Hell",
			"Hell",
			position,
			Vector3.new(112, 60, 112),
			6
		)
	end

	local arenaX, arenaZ = cellToWorld(Config.ArenaCell[1], Config.ArenaCell[2])
	local arenaPosition = Vector3.new(arenaX, CENTER.Y + GROUND_LEVEL + 10, arenaZ)
	createZone(
		zonesFolder,
		"hell_correntes",
		"Santuário das Correntes",
		"BossArena",
		"Hell",
		arenaPosition,
		Vector3.new(64, 24, 64),
		12
	)

	return zonesFolder, countByRegion
end

local function buildMarkersAndMeta(root, maps, routes, fortresses, ruins, caves, beacons)
	local markersFolder = root:FindFirstChild("Markers")
	local spawnsFolder = Instance.new("Folder")
	spawnsFolder.Name = "Spawns"
	spawnsFolder.Parent = root
	local resourcesFolder = Instance.new("Folder")
	resourcesFolder.Name = "Resources"
	resourcesFolder.Parent = root
	local challengesFolder = Instance.new("Folder")
	challengesFolder.Name = "Challenges"
	challengesFolder.Parent = root
	local secretsFolder = Instance.new("Folder")
	secretsFolder.Name = "Secrets"
	secretsFolder.Parent = root

	-- Spawns em fortalezas, ruínas e cavernas.
	for _, fortress in ipairs(fortresses) do
		local floorTop = CENTER.Y + fortress.topHeight + 0.6
		addSpawnMarker(
			spawnsFolder,
			"Spawn_" .. fortress.id,
			Vector3.new(fortress.x, floorTop + 1.5, fortress.z),
			Config.EnemyFamily
		)
	end
	for _, ruin in ipairs(ruins) do
		addSpawnMarker(
			spawnsFolder,
			"Spawn_" .. ruin.id,
			Vector3.new(ruin.x, CENTER.Y + ruin.topHeight + 1.5, ruin.z),
			Config.EnemyFamily
		)
	end
	for _, cave in ipairs(caves) do
		addSpawnMarker(
			spawnsFolder,
			"Spawn_" .. cave.id,
			Vector3.new(cave.x, CENTER.Y + cave.topHeight + 1.5, cave.z),
			Config.EnemyFamily
		)
	end

	-- Chefe no santuário.
	local arenaX, arenaZ = cellToWorld(Config.ArenaCell[1], Config.ArenaCell[2])
	local arenaFloorTop = CENTER.Y + GROUND_LEVEL + 0.5
	local arenaSlab = createPart(
		spawnsFolder,
		"PisoArenaInfernal",
		Vector3.new(60, 1, 60),
		Vector3.new(arenaX, arenaFloorTop - 0.5, arenaZ),
		Color3.fromRGB(48, 38, 42),
		Enum.Material.Slate,
		true
	)
	arenaSlab:SetAttribute("HellStructure", "Arena")
	local bossSpawn = addSpawnMarker(
		spawnsFolder,
		"Spawn_ChainKeeper",
		Vector3.new(arenaX, arenaFloorTop + 1.5, arenaZ),
		Config.BossFamily,
		Config.BossArenaRadius,
		180
	)
	bossSpawn:SetAttribute("Boss", true)

	-- Guardas ao longo das rotas de fuga.
	for routeIndex, route in ipairs(routes) do
		local interval = math.max(6, math.floor(#route.path / 3))
		for step = interval, #route.path - 1, interval do
			local cell = route.path[step]
			local x, z = cellToWorld(cell.gx, cell.gz)
			addSpawnMarker(
				spawnsFolder,
				string.format("Spawn_Rota_%d_%d", routeIndex, step),
				Vector3.new(x, CENTER.Y + GROUND_LEVEL + 1.5, z),
				Config.EnemyFamily
			)
		end
	end

	-- Recursos especiais.
	local resourceCells = {}
	for gx = 2, GRID - 3 do
		for gz = 2, GRID - 3 do
			local index = cellIndex(gx, gz)
			if
				not maps.reserved[index]
				and not maps.lava[index]
				and not maps.abyss[index]
				and not maps.fortress[index]
				and (gx + gz) % 7 == 0
			then
				table.insert(resourceCells, { gx = gx, gz = gz })
			end
		end
	end
	local resources = {}
	for index = 1, math.min(#resourceCells, 8) do
		local cell = resourceCells[index]
		local x, z = cellToWorld(cell.gx, cell.gz)
		local top = CENTER.Y + maps.heightMap[cellIndex(cell.gx, cell.gz)]
		local kind = RESOURCE_KINDS[(index - 1) % #RESOURCE_KINDS + 1]
		local resource = createPart(
			resourcesFolder,
			"Recurso_" .. index,
			Vector3.new(2.5, 2.5, 2.5),
			Vector3.new(x, top + 1.5, z),
			Color3.fromRGB(255, 176, 64),
			Enum.Material.Neon,
			false
		)
		resource.CanQuery = false
		resource.CanTouch = false
		resource:SetAttribute("ResourceKind", kind)
		CollectionService:AddTag(resource, "HellResource")
		table.insert(resources, {
			id = "recurso_" .. index,
			kind = kind,
			gx = cell.gx,
			gz = cell.gz,
			position = resource.Position,
			part = resource,
		})
	end

	-- Desafios.
	local challenges = {}
	local function addChallenge(id, name, position, kind)
		local marker = createMarkerPart(challengesFolder, id, position, Vector3.new(2, 1, 2))
		local attachment = Instance.new("Attachment")
		attachment.Name = "ChallengeAttachment"
		attachment.Parent = marker
		attachment:SetAttribute("ChallengeId", id)
		attachment:SetAttribute("ChallengeName", name)
		attachment:SetAttribute("ChallengeKind", kind)
		CollectionService:AddTag(attachment, "HellChallenge")
		table.insert(challenges, {
			id = id,
			name = name,
			kind = kind,
			position = position,
			marker = marker,
		})
	end

	local abyssCell = { gx = 8, gz = 21 }
	for gx = 0, GRID - 1 do
		for gz = 0, GRID - 1 do
			local index = cellIndex(gx, gz)
			if maps.abyss[index] then
				abyssCell = { gx = gx, gz = gz }
				break
			end
		end
	end
	local abyssX, abyssZ = cellToWorld(abyssCell.gx, abyssCell.gz)
	addChallenge(
		"desafio_abismos",
		"Sobreviver aos Abismos",
		Vector3.new(abyssX, CENTER.Y + GROUND_LEVEL + 3, abyssZ),
		"exploration"
	)
	local riverCells = routes[1] and routes[1].path or {}
	local riverCell = riverCells[math.max(1, math.floor(#riverCells * 0.5))] or { gx = 16, gz = 20 }
	local riverX, riverZ = cellToWorld(riverCell.gx, riverCell.gz)
	addChallenge(
		"desafio_lava",
		"Atravessar os Rios de Lava",
		Vector3.new(riverX, CENTER.Y + GROUND_LEVEL + 3, riverZ),
		"crossing"
	)
	if fortresses[1] then
		addChallenge(
			"desafio_fortaleza",
			"Tomar a Fortaleza das Cinzas",
			Vector3.new(fortresses[1].x, CENTER.Y + fortresses[1].topHeight + 4, fortresses[1].z),
			"combat"
		)
	end
	addChallenge(
		"desafio_chefe",
		"Derrotar o Guardião das Correntes",
		Vector3.new(arenaX, arenaFloorTop + 4, arenaZ),
		"boss"
	)

	-- Segredos.
	local secrets = {}
	local function addSecret(id, name, position, kind)
		local marker = createMarkerPart(secretsFolder, id, position, Vector3.new(2, 1, 2))
		local attachment = Instance.new("Attachment")
		attachment.Name = "SecretAttachment"
		attachment.Parent = marker
		attachment:SetAttribute("SecretId", id)
		attachment:SetAttribute("SecretName", name)
		attachment:SetAttribute("SecretKind", kind)
		CollectionService:AddTag(attachment, "HellSecret")
		table.insert(secrets, { id = id, name = name, kind = kind, position = position, marker = marker })
	end
	if Config.Escape.SecretPassageEnabled then
		local secretX, secretZ = cellToWorld(Config.SecretExitCell[1], Config.SecretExitCell[2])
		addSecret(
			"passagem_oculta",
			"Passagem Oculta",
			Vector3.new(secretX, CENTER.Y + GROUND_LEVEL + 3, secretZ),
			"escape_passage"
		)
	end
	if caves[1] then
		addSecret(
			"arquivo_caverna",
			"Arquivo da Caverna",
			Vector3.new(caves[1].x, CENTER.Y + caves[1].topHeight + 3, caves[1].z),
			"lore"
		)
	end
	if ruins[1] then
		addSecret(
			"reliquia_ruina",
			"Relíquia da Ruína",
			Vector3.new(ruins[1].x, CENTER.Y + ruins[1].topHeight + 3, ruins[1].z),
			"treasure"
		)
	end

	return {
		spawnsFolder = spawnsFolder,
		resources = resources,
		challenges = challenges,
		secrets = secrets,
		beacons = beacons,
		markersFolder = markersFolder,
	}
end

function HellGenerator.validate(hellData)
	local errors = {}
	local data = hellData or lastResult
	if not data then
		return false, { "Nenhum Inferno gerado" }
	end
	local folder = data.folder
	if not folder or not folder:IsDescendantOf(Workspace) then
		table.insert(errors, "Pasta Workspace.Hell ausente")
	end
	if folder and folder:GetAttribute("GeneratedBy") ~= Config.GeneratedBy then
		table.insert(errors, "Pasta Hell com origem inválida")
	end
	if not data.regions then
		table.insert(errors, "Sub-regiões ausentes")
	elseif #data.regions < 6 then
		table.insert(errors, "Sub-regiões insuficientes")
	end
	if not data.lava or #data.lava < 1 then
		table.insert(errors, "Nenhum rio de lava gerado")
	end
	if not data.abysses or #data.abysses < 1 then
		table.insert(errors, "Nenhum abismo gerado")
	end
	if not data.fortresses or #data.fortresses < 3 then
		table.insert(errors, "Fortalezas insuficientes (mínimo 3)")
	end
	if not data.routes or #data.routes < Config.Escape.GuaranteedRoutes then
		table.insert(errors, "Rotas de fuga insuficientes")
	end
	if data.routes then
		local guaranteed = 0
		for _, route in ipairs(data.routes) do
			if route.guaranteed and route.path and #route.path > 0 then
				guaranteed += 1
			end
		end
		if guaranteed < Config.Escape.GuaranteedRoutes then
			table.insert(errors, "Nenhuma rota de fuga garantida")
		end
	end
	if data.markers then
		if not data.markers.arrival then
			table.insert(errors, "HellArrival ausente")
		end
		if not data.markers.exits or #data.markers.exits < 1 then
			table.insert(errors, "HellExit ausente")
		end
	else
		table.insert(errors, "Marcadores não instalados")
	end
	if data.instanceCount and data.instanceCount > Config.MaxInstances then
		table.insert(errors, "Limite de instâncias excedido: " .. tostring(data.instanceCount))
	end
	return #errors == 0, errors
end

function HellGenerator.generate(seed)
	local seedValue = math.floor(tonumber(seed) or 1)
	local derivedSeed = HellGenerator.deriveSeed(seedValue)
	local rng = Random.new(derivedSeed)
	local phase = (derivedSeed % 4096) * 0.0137

	local existing = Workspace:FindFirstChild(Config.RootFolder)
	if existing then
		if existing:GetAttribute("GeneratedBy") ~= Config.GeneratedBy then
			error("Workspace.Hell existente não foi gerado por HellGenerator; remoção manual necessária")
		end
		existing:Destroy()
	end

	local maps = {
		reserved = {},
		lava = {},
		abyss = {},
		arena = {},
		fortress = {},
		ruin = {},
		cave = {},
		heightMap = {},
	}
	local heightMap = maps.heightMap
	local subregionMap = {}

	-- 1. Sub-regiões (Voronoi) e reservas de marcadores/arena.
	markCircle(maps.reserved, Config.ArrivalCell[1], Config.ArrivalCell[2], 2)
	markCircle(maps.reserved, Config.ExitCell[1], Config.ExitCell[2], 2)
	markCircle(maps.reserved, Config.ArenaCell[1], Config.ArenaCell[2], 3)
	markCircle(maps.arena, Config.ArenaCell[1], Config.ArenaCell[2], 3)
	if Config.Escape.SecretPassageEnabled then
		markCircle(maps.reserved, Config.SecretExitCell[1], Config.SecretExitCell[2], 2)
	end

	for gx = 0, GRID - 1 do
		for gz = 0, GRID - 1 do
			local index = cellIndex(gx, gz)
			local region = subregionAt(gx, gz, phase)
			subregionMap[index] = region.id
			local worldX, worldZ = cellToWorld(gx, gz)
			local raw = fbm(worldX / 92, worldZ / 92, phase, 4)
			local height = 3 + math.floor(raw * 6) + region.elevation
			if maps.reserved[index] then
				height = GROUND_LEVEL
			else
				height = clamp(height, -4, 12)
				if region.id == "abismos" and fbm(worldX / 46, worldZ / 46, phase + 31, 2) > -0.15 then
					maps.abyss[index] = true
					height = -5
				end
			end
			heightMap[index] = height
		end
	end

	local abyssCount = 0
	for index = 0, GRID * GRID - 1 do
		if maps.abyss[index] then
			abyssCount += 1
		end
	end
	if abyssCount == 0 then
		for gx = 2, GRID - 3 do
			for gz = 2, GRID - 3 do
				local index = cellIndex(gx, gz)
				if subregionMap[index] == "abismos" and not maps.reserved[index] then
					maps.abyss[index] = true
					heightMap[index] = -5
					abyssCount += 1
					break
				end
			end
			if abyssCount > 0 then
				break
			end
		end
	end

	-- 2. Rios de lava.
	local rivers = buildLavaRivers(rng, heightMap, maps.lava, maps.abyss, maps.reserved, phase)

	-- 3. Fortalezas (Poisson Disk + grafo), ruínas e cavernas.
	local fortresses = planFortresses(rng, heightMap, maps)
	local ruins = planRuins(rng, heightMap, maps)
	local caves = planCaves(heightMap, maps, subregionMap)

	-- 4. Rotas de fuga (A*) e nivelamento do caminho.
	local routeMap = {}
	local routes = {}
	local mainPath =
		buildEscapeRoute("portal_principal", Config.ArrivalCell, Config.ExitCell, heightMap, maps, routeMap)
	table.insert(routes, {
		id = "portal_principal",
		name = Config.Escape.MainPortalName,
		kind = "portal",
		requirement = Config.Escape.MainRequirement,
		guaranteed = true,
		fromCell = { gx = Config.ArrivalCell[1], gz = Config.ArrivalCell[2] },
		toCell = { gx = Config.ExitCell[1], gz = Config.ExitCell[2] },
		path = mainPath,
		length = #mainPath,
	})

	if Config.Escape.SecretPassageEnabled then
		local secretPath =
			buildEscapeRoute("passagem_oculta", Config.ArrivalCell, Config.SecretExitCell, heightMap, maps, routeMap)
		local secretRoute = {
			id = "passagem_oculta",
			name = Config.Escape.SecretPortalName,
			kind = "secret_passage",
			requirement = Config.Escape.SecretRequirement,
			guaranteed = false,
			fromCell = { gx = Config.ArrivalCell[1], gz = Config.ArrivalCell[2] },
			toCell = { gx = Config.SecretExitCell[1], gz = Config.SecretExitCell[2] },
			path = secretPath,
			length = #secretPath,
		}
		table.insert(routes, secretRoute)
	end

	-- 5. Estrutura de pastas.
	local root = Instance.new("Folder")
	root.Name = Config.RootFolder
	root:SetAttribute("GeneratedBy", Config.GeneratedBy)
	root:SetAttribute("Seed", seedValue)
	root:SetAttribute("DerivedSeed", derivedSeed)
	root:SetAttribute("DimensionVersion", Config.DimensionVersion)
	root:SetAttribute("Center", CENTER)
	root:SetAttribute("Size", Config.Size)
	root:SetAttribute("CellSize", CELL)
	root:SetAttribute("ChunkSize", Config.ChunkSize)
	root:SetAttribute("LavaRiverCount", #rivers)
	root:SetAttribute("FortressCount", #fortresses)
	root:SetAttribute("EscapeRouteCount", #routes)
	root.Parent = Workspace

	local structuresFolder = Instance.new("Folder")
	structuresFolder.Name = "Structures"
	structuresFolder.Parent = root

	-- 6. Materialização do terreno em chunks.
	local beacons = {}
	local bridges = materializeTerrain(root, heightMap, maps, routes, beacons)

	for _, fortress in ipairs(fortresses) do
		buildFortress(structuresFolder, fortress)
	end
	for _, ruin in ipairs(ruins) do
		buildRuin(structuresFolder, ruin)
	end
	for _, cave in ipairs(caves) do
		buildCave(structuresFolder, cave)
	end

	-- 7. Zonas, marcadores e conteúdo.
	local _, regionCounts = buildZoneSet(root, subregionMap)
	local arrivalX, arrivalZ = cellToWorld(Config.ArrivalCell[1], Config.ArrivalCell[2])
	local exitX, exitZ = cellToWorld(Config.ExitCell[1], Config.ExitCell[2])
	local arrivalPosition = Vector3.new(arrivalX, CENTER.Y + GROUND_LEVEL + 3, arrivalZ)
	local exitPosition = Vector3.new(exitX, CENTER.Y + GROUND_LEVEL + 3, exitZ)
	local secretPosition = nil
	if Config.Escape.SecretPassageEnabled then
		local secretX, secretZ = cellToWorld(Config.SecretExitCell[1], Config.SecretExitCell[2])
		secretPosition = Vector3.new(secretX, CENTER.Y + GROUND_LEVEL + 3, secretZ)
	end
	local markers = materializeMarkers(root, arrivalPosition, exitPosition, secretPosition)
	local meta = buildMarkersAndMeta(root, maps, routes, fortresses, ruins, caves, beacons)

	local regions = {}
	for _, region in ipairs(SUBREGIONS) do
		table.insert(regions, {
			id = region.id,
			name = region.name,
			cells = regionCounts[region.id] or 0,
			anchorX = CENTER.X + region.x * HALF,
			anchorZ = CENTER.Z + region.z * HALF,
		})
	end

	local abysses = {}
	for gx = 0, GRID - 1 do
		for gz = 0, GRID - 1 do
			if maps.abyss[cellIndex(gx, gz)] then
				table.insert(abysses, { gx = gx, gz = gz })
			end
		end
	end

	local lavaRivers = {}
	for _, river in ipairs(rivers) do
		local cells = {}
		for _, cell in ipairs(river.cells) do
			table.insert(cells, { gx = cell.gx, gz = cell.gz })
		end
		table.insert(lavaRivers, {
			cells = cells,
			source = { gx = river.source.gx, gz = river.source.gz },
			sink = { gx = river.sink.gx, gz = river.sink.gz },
			fallback = river.fallback == true,
		})
	end

	local instanceCount = #root:GetDescendants()
	if instanceCount > Config.MaxInstances then
		warn(
			string.format(
				"HellGenerator: %d instâncias excederam o orçamento de %d",
				instanceCount,
				Config.MaxInstances
			)
		)
	end

	local result = {
		seed = seedValue,
		derivedSeed = derivedSeed,
		center = CENTER,
		size = Config.Size,
		cellSize = CELL,
		chunkSize = Config.ChunkSize,
		folder = root,
		heightMap = heightMap,
		subregionMap = subregionMap,
		regions = regions,
		subRegions = regions,
		lava = lavaRivers,
		lavaMap = maps.lava,
		lavaRivers = lavaRivers,
		abyssMap = maps.abyss,
		abysses = abysses,
		fortresses = fortresses,
		ruins = ruins,
		caves = caves,
		resources = meta.resources,
		challenges = meta.challenges,
		secrets = meta.secrets,
		beacons = meta.beacons,
		bridges = bridges,
		routes = routes,
		escape = {
			guaranteedRoutes = Config.Escape.GuaranteedRoutes,
			secretPassageEnabled = Config.Escape.SecretPassageEnabled,
			routes = routes,
		},
		markers = markers,
		spawnsFolder = meta.spawnsFolder,
		markersFolder = meta.markersFolder,
		markerPositions = {
			arrival = arrivalPosition,
			exit = exitPosition,
			secretExit = secretPosition,
		},
		instanceCount = instanceCount,
		stats = {
			cells = GRID * GRID,
			lavaCells = #maps.lava,
			abyssCells = #abysses,
			fortresses = #fortresses,
			ruins = #ruins,
			caves = #caves,
			spawns = #meta.spawnsFolder:GetChildren(),
			resources = #meta.resources,
			challenges = #meta.challenges,
			secrets = #meta.secrets,
			routes = #routes,
		},
	}
	lastResult = result
	print(
		string.format(
			"HellGenerator: seed %d (derivada %d) - %d células, %d rios de lava, %d fortalezas, %d rotas, %d instâncias",
			seedValue,
			derivedSeed,
			GRID * GRID,
			#lavaRivers,
			#fortresses,
			#routes,
			instanceCount
		)
	)
	return result
end

return HellGenerator

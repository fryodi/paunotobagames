--[[
	RoadGenerator - gera estradas usando A* pathfinding
	Conecta cidades, pontos de interesse e marcos do mundo
]]

local RoadGenerator = {}

RoadGenerator.TYPE_MAIN = "MainRoad"
RoadGenerator.TYPE_SECONDARY = "SecondaryRoad"
RoadGenerator.TYPE_MINOR = "MinorRoad"

RoadGenerator.WIDTH_MAIN = 16
RoadGenerator.WIDTH_SECONDARY = 12
RoadGenerator.WIDTH_MINOR = 8

RoadGenerator.roadMaterials = {
	[RoadGenerator.TYPE_MAIN] = "Asphalt",
	[RoadGenerator.TYPE_SECONDARY] = "Stone",
	[RoadGenerator.TYPE_MINOR] = "Dirt",
}

-- Nó para A*
RoadGenerator.Node = {}
function RoadGenerator.Node.new(x, z, cost)
	local self = setmetatable({}, RoadGenerator.Node)
	self.x = x
	self.z = z
	self.cost = cost or 1
	self.connections = {}
	self.parent = nil
	self.f = 0
	self.g = 0
	self.h = 0
	return self
end

function RoadGenerator.Node:addConnection(node, direction)
	table.insert(self.connections, { node = node, direction = direction })
end

-- Heurística (distância euclidiana)
function RoadGenerator.heuristic(a, b)
	local dx = a.x - b.x
	local dz = a.z - b.z
	return math.sqrt(dx * dx + dz * dz)
end

-- A* Pathfinding
function RoadGenerator.aStar(startNode, goalNode)
	local openSet = { startNode }
	local closedSet = {}

	startNode.g = 0
	startNode.h = RoadGenerator.heuristic(startNode, goalNode)
	startNode.f = startNode.g + startNode.h

	while #openSet > 0 do
		table.sort(openSet, function(a, b)
			return a.f < b.f
		end)
		local current = table.remove(openSet, 1)

		if current == goalNode then
			return RoadGenerator._reconstructPath(current)
		end

		table.insert(closedSet, current)

		for _, connection in ipairs(current.connections) do
			local neighbor = connection.node

			if not table.find(closedSet, neighbor) then
				local tentativeG = current.g + connection.cost

				local alreadyInOpen = false
				for _, n in ipairs(openSet) do
					if n == neighbor then
						alreadyInOpen = true
						break
					end
				end

				if not alreadyInOpen then
					neighbor.g = tentativeG
					neighbor.h = RoadGenerator.heuristic(neighbor, goalNode)
					neighbor.f = neighbor.g + neighbor.h
					neighbor.parent = current
					table.insert(openSet, neighbor)
				end
			end
		end
	end

	return nil
end

function RoadGenerator._reconstructPath(current)
	local path = {}
	while current.parent do
		table.insert(path, 1, current)
		current = current.parent
	end
	return path
end

-- Verificar se posição está livre
function RoadGenerator.isPositionFree(x, z, obstacleList, radius)
	radius = radius or 4
	for _, obs in ipairs(obstacleList or {}) do
		local dx = math.abs(x - obs.x)
		local dz = math.abs(z - obs.z)
		if dx <= radius and dz <= radius then
			return false
		end
	end
	return true
end

-- Gerar estrada principal entre duas cidades
function RoadGenerator.generateMainRoad(cityA, cityB)
	local startX, startZ = cityA.x, cityA.z
	local endX, endZ = cityB.x, cityB.z

	local pathNodes = {}
	local steps = math.max(math.abs(endX - startX), math.abs(endZ - startZ)) / 8

	for i = 0, math.floor(steps) do
		local t = i / steps
		local x = startX + (endX - startX) * t
		local z = startZ + (endZ - startZ) * t
		table.insert(pathNodes, { x = math.floor(x), z = math.floor(z) })
	end

	-- Conectar nós
	for i, node in ipairs(pathNodes) do
		if i > 1 then
			local prev = pathNodes[i - 1]
			node:addConnection(prev)
			prev:addConnection(node)
		end
		if i < #pathNodes then
			local next = pathNodes[i + 1]
			node:addConnection(next)
			next:addConnection(node)
		end
	end

	-- Retornar caminho
	return {
		path = pathNodes,
		type = RoadGenerator.TYPE_MAIN,
	}
end

-- Gerar estrada secundária
function RoadGenerator.generateSecondaryRoad(nodes)
	local path = {}
	for i = 1, #nodes - 1 do
		local from = nodes[i]
		local to = nodes[i + 1]
		local stepCount = 4
		for s = 0, stepCount do
			local t = s / stepCount
			local x = from.x + (to.x - from.x) * t
			local z = from.z + (to.z - from.z) * t
			table.insert(path, { x = math.floor(x), z = math.floor(z) })
		end
	end
	return { path = path, type = RoadGenerator.TYPE_SECONDARY }
end

return RoadGenerator

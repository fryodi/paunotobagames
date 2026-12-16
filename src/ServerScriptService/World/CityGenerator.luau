--[[
	CityGenerator - gera cidades por grafos/lotes, NÃO grade quadrada
	Usa Poisson Disk sampling para distribuição natural de edifícios
	Coordena com TerritoryMasks para impedir que biomas invadam cidades
]]

local CityGenerator = {}

local TerritoryMasks = require(script.Parent.TerritoryMasks)

CityGenerator.LOT_SIZE = 32
CityGenerator.LOT_MARGIN = 4

CityGenerator.buildingTypes = {}

CityGenerator.buildingTypes["house"] = {
	new = function(lot, type)
		local building = {
			type = type,
			lot = lot,
			size = Vector3.new(16, 8, 16),
			position = Vector3.new(lot.x, 0, lot.z),
			occupants = math.random(2, 6),
			wealth = "medium",
		}
		return building
	end,
} -- FECHA A TABLE buildingTypes["house"]

CityGenerator.buildingTypes["shop"] = {
	new = function(lot, type)
		local building = {
			type = type,
			lot = lot,
			size = Vector3.new(24, 10, 24),
			position = Vector3.new(lot.x, 0, lot.z),
			occupants = 0,
			wealth = "rich",
		}
		return building
	end,
} -- FECHA A TABLE buildingTypes["shop"]

CityGenerator.buildingTypes["tavern"] = {
	new = function(lot, type)
		local building = {
			type = type,
			lot = lot,
			size = Vector3.new(32, 12, 32),
			position = Vector3.new(lot.x, 0, lot.z),
			occupants = math.random(10, 30),
			wealth = "medium",
		}
		return building
	end,
} -- FECHA A TABLE buildingTypes["tavern"]

-- Poisson Disk sampling
function CityGenerator.poissonDiskSample(minDist, areaWidth, areaHeight, maxAttempts)
	local points = {}
	for _attempt = 1, maxAttempts do
		local x = math.random(0, areaWidth)
		local z = math.random(0, areaHeight)
		local tooClose = false
		for _, existing in ipairs(points) do
			local dx = x - existing.x
			local dz = z - existing.z
			if dx * dx + dz * dz < minDist * minDist then
				tooClose = true
				break
			end
		end
		if not tooClose then
			table.insert(points, { x = x, z = z })
		end
	end
	return points
end

function CityGenerator.generateCityName(_index, _biome)
	local prefixes = { "Spring", "Rock", "White", "New", "Wind", "Great", "Old", "Sunny" }
	local suffixes = { "ford", "haven", "bury", "ton", "brook", "field", "ton", "stead" }
	local prefix = prefixes[math.random(#prefixes)]
	local suffix = suffixes[math.random(#suffixes)]
	return prefix .. " " .. suffix
end

function CityGenerator.generateCities(_islandCenterX, _islandCenterZ, islandRadius, biome, territoryMask)
	local cities = {}
	local minDistance = 200
	local cityCount = math.max(2, math.floor(islandRadius / 150))
	cityCount = math.min(cityCount, 5)

	local samplePoints = CityGenerator.poissonDiskSample(minDistance, islandRadius * 2, islandRadius * 2, 100)

	for i, point in ipairs(samplePoints) do
		if i > cityCount then
			break
		end
		local biomeCheck = biome or "Plains"
		local isAllowed = true
		if territoryMask then
			isAllowed = TerritoryMasks.isBiomeAllowed(territoryMask, biomeCheck)
		end
		if isAllowed then
			local city = CityGenerator.City.new(point.x, point.z, i, biomeCheck)
			table.insert(cities, city)
		end
	end

	return cities
end

CityGenerator.City = {}
function CityGenerator.City.new(x, z, index, biome)
	local self = {
		x = x,
		z = z,
		index = index,
		name = CityGenerator.generateCityName(index, biome),
		biome = biome,
		lots = {},
		buildings = {},
		population = 0,
		wealthLevel = "medium",
	}
	local lotCount = math.random(8, 15)
	for _i = 1, lotCount do
		local angle = math.random() * math.pi * 2
		local distance = math.random(CityGenerator.LOT_SIZE * 2, CityGenerator.LOT_SIZE * 4)
		local lotX = self.x + math.cos(angle) * distance
		local lotZ = self.z + math.sin(angle) * distance
		local overlap = false
		for _, existingLot in ipairs(self.lots) do
			local dx = lotX - existingLot.x
			local dz = lotZ - existingLot.z
			if math.sqrt(dx * dx + dz * dz) < CityGenerator.LOT_SIZE + CityGenerator.LOT_MARGIN then
				overlap = true
				break
			end
		end
		if not overlap then
			local lot = { x = lotX, z = lotZ, buildings = {} }
			table.insert(self.lots, lot)
		end
	end

	for _, lot in ipairs(self.lots) do
		local bTypes = { "house", "shop", "tavern" }
		for _b = 1, math.random(1, 3) do
			local bType = bTypes[math.random(3)]
			local building = CityGenerator.buildingTypes[bType].new(lot, bType)
			table.insert(lot.buildings, building)
		end
	end

	return self
end

return CityGenerator

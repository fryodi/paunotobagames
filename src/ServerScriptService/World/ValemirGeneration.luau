local Atlas = require(script.Parent.ValemirAtlas)
local Generation = { version = 1, seed = 173, chunk = 256, cell = 32, sites = {}, segments = {} }
function Generation.world(px, py)
	return (px - 650) * 24, (py - 510) * 24
end
function Generation.pixel(x, z)
	return x / 24 + 650, z / 24 + 510
end

local function inside(points, x, y)
	local previous = points[#points]
	local result = false
	for _, point in points do
		if
			(previous[2] > y) ~= (point[2] > y)
			and x < point[1] + (previous[1] - point[1]) * (y - point[2]) / (previous[2] - point[2])
		then
			result = not result
		end
		previous = point
	end
	return result
end

local function distance(a, b, x, y)
	local dx, dy = b[1] - a[1], b[2] - a[2]
	local t = math.clamp(((x - a[1]) * dx + (y - a[2]) * dy) / math.max(0.0001, dx * dx + dy * dy), 0, 1)
	return math.sqrt((x - a[1] - dx * t) ^ 2 + (y - a[2] - dy * t) ^ 2)
end

local regions = {}
for _, island in Atlas.islands do
	assert(not regions[island.id], island.id)
	regions[island.id] = { sites = {}, roads = {} }
end
for _, site in Atlas.sites do
	assert(not Generation.sites[site.id], site.id)
	Generation.sites[site.id] = site
	table.insert(regions[site.island].sites, site)
end
for _, edge in Atlas.roads do
	local a, b = Generation.sites[edge[1]], Generation.sites[edge[2]]
	assert(a.island == b.island, "Estrada entre ilhas")
	local start = { a.x, a.y }
	for index = 3, #edge + 1 do
		local finish = edge[index] or { b.x, b.y }
		local segment = { start = start, finish = finish, island = a.island }
		table.insert(regions[a.island].roads, segment)
		table.insert(Generation.segments, segment)
		start = finish
	end
end

function Generation.sample(x, z, seed)
	local px, py = Generation.pixel(x, z)
	for _, island in Atlas.islands do
		if not inside(island.polygon, px, py) then
			continue
		end
		local region = regions[island.id]
		local site, margin = nil, math.huge
		for _, place in region.sites do
			local offset = math.max(math.abs(px - place.x), math.abs(py - place.y)) * 24 - place.radius
			if offset < margin then
				margin = offset
			end
			if offset <= 0 and (not site or place.safe) then
				site = place
			end
		end
		local biome, nearest = nil, math.huge
		for _, anchor in island.biomes do
			local d = (px - anchor[2]) ^ 2 + (py - anchor[3]) ^ 2
			if d < nearest then
				biome, nearest = anchor[1], d
			end
		end
		local roadDistance = math.huge
		for _, segment in region.roads do
			roadDistance = math.min(roadDistance, distance(segment.start, segment.finish, px, py) * 24)
		end
		local road = roadDistance <= 25
		local river = false
		for _, path in island.rivers do
			for i = 2, #path do
				if distance(path[i - 1], path[i], px, py) < 1.9 then
					river = true
				end
			end
		end
		local lava = false
		for _, path in island.lava or {} do
			for i = 2, #path do
				if distance(path[i - 1], path[i], px, py) < 1.6 then
					lava = true
				end
			end
		end
		local mountain = 0
		for _, peak in island.peaks do
			local r = math.sqrt((px - peak[1]) ^ 2 + (py - peak[2]) ^ 2) / peak[3]
			mountain = math.max(mountain, peak[4] * math.max(0, 1 - r) ^ 2)
		end
		local detail = math.noise(x / 310, z / 310, ((seed or Generation.seed) % 65536 + Generation.version) * 0.137)
			* 14
		local blend = math.clamp(math.min(margin - 24, roadDistance - 50) / 240, 0, 1)
		local height = 12 + math.round((mountain + detail) * blend)
		local water = river and not site and not road
		return {
			lava = lava and not site and not road,
			island = island.id,
			biome = biome,
			site = site,
			road = road,
			river = water,
			bridge = river and road and not site,
			safe = site ~= nil and site.safe == true,
			hostile = not (site and site.safe),
			mountain = mountain * blend > 18,
			height = water and 6 or height,
			ocean = false,
		}
	end
	return { ocean = true, height = 0, hostile = false, safe = false }
end

function Generation.interest(positions, radius)
	local wanted = {}
	for _, p in positions do
		local cx, cz = math.floor(p.X / Generation.chunk), math.floor(p.Z / Generation.chunk)
		for x = cx - radius, cx + radius do
			for z = cz - radius, cz + radius do
				if x >= -64 and x < 64 and z >= -64 and z < 64 then
					local key = x .. ":" .. z
					local rank = (x - cx) ^ 2 + (z - cz) ^ 2
					if not wanted[key] or wanted[key].rank > rank then
						wanted[key] = { x = x, z = z, rank = rank, key = key }
					end
				end
			end
		end
	end
	return wanted
end
return Generation

-- O terreno persistido pertence ao mapa. Só o streaming do Roblox carrega e libera seus chunks.
local Workspace = game:GetService("Workspace")
local Generation = require(script.Parent.ValemirGeneration)
local Zones = require(script.Parent.ZoneService)

local Stage = {}
Stage.__index = Stage
Stage.AtlasOffset = Vector3.new(0, -11, 0)

function Stage.new(terrain)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { terrain }
	params.RespectCanCollide = true
	return setmetatable({ terrain = terrain, params = params, reserved = {} }, Stage)
end

function Stage:measure(point)
	local hit = Workspace:Raycast(point + Vector3.yAxis * 8, -Vector3.yAxis * 16, self.params)
	if hit and hit.Instance.Anchored and hit.Normal.Y > 0.95 and math.abs(hit.Position.Y - point.Y) < 0.15 then
		return hit.Position
	end
	return nil
end

function Stage:port(site)
	assert(site.kind == "Port" and site.safe and Generation.sites[site.id] == site, "Porto inválido")
	local x, z = Generation.world(site.x, site.y)
	local point = Vector3.new(x, Generation.sample(x, z).height, z) + Stage.AtlasOffset
	return assert(self:measure(point), "Sem piso no porto " .. site.id)
end

function Stage.protected(point, id)
	local zone = Zones.GetZone(point)
	return zone.Id == id
		and not zone.Policy.Hostile
		and not Zones.IsHell(point)
		and not Zones.CanEngage(point, point)
		and not Zones.CanSpawnHostile(point, true)
end

-- Nove apoios no terreno original e espaço para o corpo, inclusive em bordas de chunks.
function Stage:checkFloor(point, character)
	local params = OverlapParams.new()
	params.RespectCanCollide = true
	params.FilterDescendantsInstances = if character then { character } else {}
	for _, dx in { -3, 0, 3 } do
		for _, dz in { -3, 0, 3 } do
			if not self:measure(point + Vector3.new(dx, 0, dz)) then
				return false
			end
		end
	end
	return #Workspace:GetPartBoundsInBox(CFrame.new(point + Vector3.yAxis * 4), Vector3.new(6, 7.6, 6), params) == 0
end

function Stage:landing(destination, character)
	for _, dx in { 0, -7, 7 } do
		local point = destination.position + Vector3.xAxis * dx
		if Stage.protected(point, destination.id) and self:checkFloor(point, character) then
			return CFrame.new(point + Vector3.yAxis * 4)
		end
	end
	return nil
end

function Stage:prepare(destination, player, character)
	if self.reserved[player] or not self:landing(destination, character) then
		return nil
	end
	self.reserved[player] = character
	if Workspace.StreamingEnabled then
		player:RequestStreamAroundAsync(destination.position, 5)
	end
	if self.reserved[player] ~= character or player.Character ~= character then
		return nil
	end
	return self:landing(destination, character)
end

function Stage:release(player)
	self.reserved[player] = nil
end

return Stage

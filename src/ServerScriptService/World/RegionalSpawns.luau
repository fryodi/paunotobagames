-- Pontos de encontro autorais: Attachment com tag RegionalEnemySpawn.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local ZoneService = require(script.Parent.ZoneService)
local Registry = require(script.Parent.Parent.Combat.EnemyFamiliesConfig)

local TAG = "RegionalEnemySpawn"
local ACTIVE_RADIUS = 75
local RETIRE_RADIUS = 120
local MAX_ACTIVE = 48
local RESPAWN_DELAY = 45

local RegionalSpawns = {}

local function livingPositions()
	local positions = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
			table.insert(positions, root.Position)
		end
	end
	return positions
end

local function nearPlayer(positions, point, radius)
	for _, position in positions do
		if (position - point).Magnitude <= radius and ZoneService.CanEngage(position, point) then
			return true
		end
	end
	return false
end

local function respawnDelay(marker)
	local seconds = marker:GetAttribute("RespawnDelay")
	if type(seconds) == "number" and seconds >= 5 and seconds <= 600 then
		return seconds
	end
	return RESPAWN_DELAY
end

local function encounter(marker, position)
	local zone = ZoneService.GetZone(position)
	local biome = ZoneService.IsHell(position) and "Hell" or zone.Biome
	local explicit = marker:GetAttribute("EnemyFamily")
	if explicit ~= nil and type(explicit) ~= "string" then
		return nil
	end
	local family = explicit or Registry.ByBiome[biome]
	local definition = Registry.Families[family]
	if not definition or definition.Biome ~= biome then
		return nil
	end
	local arena
	if zone.Type == "BossArena" then
		if definition.Base ~= "Boss" then
			return nil
		end
		local radius = marker:GetAttribute("ArenaRadius")
		if type(radius) ~= "number" or not (radius >= 8 and radius <= 100) then
			return nil
		end
		arena = { Center = position, Radius = radius, ZoneId = zone.Id }
	elseif definition.Base == "Boss" then
		return nil
	end
	if ZoneService.CanSpawnHostile(position, arena ~= nil) then
		return family, arena
	end
	return nil
end

function RegionalSpawns.Start(ai)
	local points = {}

	local function add(marker)
		if marker:IsA("Attachment") then
			points[marker] = { ReadyAt = 0 }
		end
	end
	local function remove(marker)
		local point = points[marker]
		if point and point.Enemy and not point.Enemy.Dead then
			ai:Despawn(point.Enemy)
		end
		points[marker] = nil
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
	for _, marker in CollectionService:GetTagged(TAG) do
		add(marker)
	end

	task.spawn(function()
		while true do
			task.wait(1)
			local positions = livingPositions()
			local active = #ai:GetLiving()
			local now = Workspace:GetServerTimeNow()
			for marker, point in points do
				local parent = marker.Parent
				if not (parent and parent:IsA("BasePart") and parent.Anchored and marker:IsDescendantOf(Workspace)) then
					if point.Enemy and point.Enemy.Part then
						ai:Despawn(point.Enemy)
					end
					point.Enemy = nil
					continue
				end

				local position = marker.WorldPosition
				local family, arena = encounter(marker, position)
				local enemy = point.Enemy
				if enemy and enemy.Dead then
					point.ReadyAt = now + respawnDelay(marker)
					point.Enemy = nil
				elseif enemy and enemy.Part then
					if family ~= enemy.Type or not nearPlayer(positions, position, RETIRE_RADIUS) then
						ai:Despawn(enemy)
						active -= 1
						point.Enemy = nil
					end
				elseif
					family
					and now >= point.ReadyAt
					and active < MAX_ACTIVE
					and nearPlayer(positions, position, ACTIVE_RADIUS)
				then
					point.Enemy = ai:Spawn(family, position, arena)
					if point.Enemy then
						active += 1
					else
						-- Um marcador sem piso válido não repete o teste a cada ciclo.
						point.ReadyAt = now + 5
					end
				end
			end
		end
	end)
end

return RegionalSpawns

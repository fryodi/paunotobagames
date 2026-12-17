-- O servidor guarda o progresso. Atributos são apenas o espelho para o HUD.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Record = require(script.Parent.ProgressionRecord)
local studioWithoutDataStore = require(script.Parent.StudioPersistence)
local Skills = require(ReplicatedStorage.Shared.SkillTreeConfig)
local changed = Instance.new("BindableEvent")
local pointsAwarded = Instance.new("BindableEvent")
local ProgressionService = { Changed = changed.Event, PointsAwarded = pointsAwarded.Event }
local profiles = {}
local store
local closing = false
local studioUnavailable = false

local function reflect(player, profile)
	if player.Parent ~= Players then
		return
	end
	local record = profile.Visible
	local bosses, zones = 0, 0
	for _ in record.Bosses do
		bosses += 1
	end
	for _ in record.Zones do
		zones += 1
	end
	local skillsChanged = false
	for _, node in Skills.Nodes do
		local attribute = "Skill_" .. node.Id
		local value = record.Skills[node.Id]
		if player:GetAttribute(attribute) ~= value then
			player:SetAttribute(attribute, value)
			skillsChanged = true
		end
	end
	player:SetAttribute("SkillPoints", record.Points)
	player:SetAttribute("RegionalBossesDefeated", bosses)
	player:SetAttribute("DiscoveredZones", zones)
	player:SetAttribute("ProgressionPersistence", profile.Status)
	if skillsChanged then
		changed:Fire(player)
	end
end

local function readOrUpdate(userId, batch)
	store = store or DataStoreService:GetDataStore("WorldProgress_v1")
	local key = "User_" .. userId
	if #batch == 0 then
		return Record.Read(store:GetAsync(key))
	end
	return store:UpdateAsync(key, function(previous)
		local record = Record.Read(previous)
		for _, operation in batch do
			Record.Apply(record, operation.Kind, operation.Id)
		end
		return record, { userId }
	end)
end

local function process(userId, profile)
	if profile.Working or studioUnavailable then
		return
	end
	profile.Working = true
	task.spawn(function()
		local delay = 1
		while profile.Player or #profile.Pending > 0 do
			if studioUnavailable then
				break
			end
			if profile.Loaded and #profile.Pending == 0 then
				break
			end
			local batch = table.clone(profile.Pending)
			local ok, result = pcall(readOrUpdate, userId, batch)
			if ok then
				profile.Loaded = true
				profile.Status = "Saved"
				profile.Visible = result
				local pending = {}
				for index = #batch + 1, #profile.Pending do
					local operation = profile.Pending[index]
					Record.Apply(result, operation.Kind, operation.Id)
					table.insert(pending, operation)
				end
				profile.Pending = pending
				delay = 1
			else
				if studioWithoutDataStore(result) then
					studioUnavailable = true
					for _, other in profiles do
						other.Status = "Session"
						table.clear(other.Pending)
						if other.Player and other ~= profile then
							reflect(other.Player, other)
						end
					end
				end
				profile.Status = studioUnavailable and "Session" or "Pending"
				if delay == 1 then
					warn("Persistência de progressão indisponível: " .. tostring(result))
				end
			end
			if profile.Player then
				reflect(profile.Player, profile)
			end
			if not ok and not studioUnavailable then
				task.wait(closing and 1 or delay)
				delay = math.min(delay * 2, 15)
			end
		end
		profile.Working = false
		if not profile.Player and (studioUnavailable or #profile.Pending == 0) then
			profiles[userId] = nil
		end
	end)
end

local function join(player)
	local userId = player.UserId
	local profile = profiles[userId]
	if profile and profile.Player == player then
		return profile
	end
	if not profile then
		profile = { Visible = Record.Read(nil), Pending = {}, Status = studioUnavailable and "Session" or "Pending" }
		profiles[userId] = profile
	end
	profile.Player = player
	reflect(player, profile)
	process(userId, profile)
	return profile
end

local function apply(player, kind, id)
	if player.Parent ~= Players then
		return
	end
	local profile = join(player)
	local previousPoints = profile.Visible.Points
	if not Record.Apply(profile.Visible, kind, id) then
		return
	end
	if not studioUnavailable then
		table.insert(profile.Pending, { Kind = kind, Id = id })
		profile.Status = "Pending"
	end
	reflect(player, profile)
	local gained = profile.Visible.Points - previousPoints
	if gained > 0 then
		pointsAwarded:Fire(player, gained)
	end
	process(player.UserId, profile)
end

function ProgressionService.Unlock(player, skillId)
	if type(skillId) == "string" then
		apply(player, "Skill", skillId)
	end
end

function ProgressionService.DefeatBoss(player, family)
	apply(player, "Boss", family)
end

function ProgressionService.Discover(player, zoneId)
	apply(player, "Zone", zoneId)
end

function ProgressionService.AwardWave(player)
	apply(player, "Wave", HttpService:GenerateGUID(false))
end

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(player)
	local profile = profiles[player.UserId]
	if profile and profile.Player == player then
		profile.Player = nil
		if not profile.Working and (studioUnavailable or #profile.Pending == 0) then
			profiles[player.UserId] = nil
		end
	end
end)
for _, player in Players:GetPlayers() do
	join(player)
end

game:BindToClose(function()
	closing = true
	local deadline = time() + 23
	repeat
		local pending = false
		for _, profile in profiles do
			pending = pending or #profile.Pending > 0
		end
		if studioUnavailable or not pending then
			return
		end
		task.wait(0.25)
	until time() >= deadline
	warn("Servidor encerrado com operações de progressão sem confirmação.")
end)

return ProgressionService

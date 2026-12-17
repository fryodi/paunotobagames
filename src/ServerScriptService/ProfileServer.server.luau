--[[
	ProfileServer - perfil persistente do jogador usado pelo menu principal.
	Guarda nome, vida, mana, nível, skin e configurações no DataStore e espelha
	em atributos para o cliente. A vida base vira o teto do personagem no combate.
]]

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProfileConfig = require(ReplicatedStorage.Shared.ProfileConfig)
local ProgressionService = require(script.Parent.World.ProgressionService)

local STORE_NAME = "PlayerProfile_v1"
local SCOPE = "v1"
local store = DataStoreService:GetDataStore(STORE_NAME, SCOPE)
local profiles = {}
local assigned = setmetatable({}, { __mode = "k" })
local saving = {}
local dirty = {}
local loadFailed = {}
local lastSaveRequest = {}
local pendingExperience = {}

-- Remotes ---------------------------------------------------------------------
local folder = ReplicatedStorage:FindFirstChild("Profile")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "Profile"
	folder.Parent = ReplicatedStorage
end
local function getRemote(name, className)
	local remote = folder:FindFirstChild(name)
	if not remote then
		remote = Instance.new(className or "RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	return remote
end
local SaveRemote = getRemote("Save")
local PlayRemote = getRemote("Play")
local ReadyRemote = getRemote("Ready")
local LeaveRemote = getRemote("Leave")

------------------------------------------------------------------------------ dados

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for key, item in pairs(value) do
		out[key] = copy(item)
	end
	return out
end

local function sanitize(profile)
	profile.Name = type(profile.Name) == "string" and profile.Name:sub(1, 24) or ""
	profile.Level = math.clamp(math.floor(tonumber(profile.Level) or 1), 1, 999)
	profile.Xp = math.max(0, math.floor(tonumber(profile.Xp) or 0))
	profile.Health = math.clamp(math.floor(tonumber(profile.Health) or 0), 0, 9999)
	profile.Mana = math.clamp(math.floor(tonumber(profile.Mana) or 0), 0, 9999)
	profile.Created = profile.Created == true
	profile.Started = profile.Started == true
	local settings = type(profile.Settings) == "table" and profile.Settings or {}
	profile.Settings = {
		Graphics = settings.Graphics == "Light" and "Light" or "Normal",
		MasterVolume = math.clamp(tonumber(settings.MasterVolume) or 1, 0, 1),
		MobsVolume = math.clamp(tonumber(settings.MobsVolume) or 1, 0, 1),
		HideNicknames = settings.HideNicknames == true,
	}
	if type(profile.Skin) ~= "table" then
		profile.Skin = copy(ProfileConfig.DefaultSkin)
	end
	if profile.Skin.Gender ~= "Masculino" and profile.Skin.Gender ~= "Feminino" then
		profile.Skin.Gender = nil
	end
	return profile
end

local function freshProfile(player)
	local profile = copy(ProfileConfig.Defaults)
	profile.Name = player.DisplayName
	return sanitize(profile)
end

local function publish(player)
	local profile = profiles[player]
	if not profile then
		return
	end
	player:SetAttribute("ProfileCreated", profile.Created)
	player:SetAttribute("ProfileStarted", profile.Started)
	player:SetAttribute("ProfileName", profile.Name)
	player:SetAttribute("ProfileLevel", profile.Level)
	player:SetAttribute("ProfileXp", profile.Xp)
	player:SetAttribute("ProfileHealth", profile.Health)
	player:SetAttribute("ProfileMana", profile.Mana)
	player:SetAttribute("ProfileSkin", HttpService:JSONEncode(profile.Skin))
	player:SetAttribute("ProfileGraphics", profile.Settings.Graphics)
	player:SetAttribute("ProfileMasterVolume", profile.Settings.MasterVolume)
	player:SetAttribute("ProfileMobsVolume", profile.Settings.MobsVolume)
	player:SetAttribute("ProfileHideNicknames", profile.Settings.HideNicknames)
	player:SetAttribute("BaseMaxHealth", profile.Started and profile.Health or nil)
	-- Esconder apelidos é aplicado no cliente (MainMenu), pois é preferência de exibição local.
end

local function save(player)
	local profile = profiles[player]
	if not profile or loadFailed[player] then
		return
	end
	dirty[player] = copy(profile)
	if saving[player] then
		return
	end
	saving[player] = true
	task.spawn(function()
		while dirty[player] do
			local snapshot = dirty[player]
			dirty[player] = nil
			local ok, err
			for attempt = 1, 3 do
				ok, err = pcall(function()
					store:UpdateAsync("User_" .. player.UserId, function(old)
						local merged = type(old) == "table" and copy(old) or {}
						for key, value in pairs(snapshot) do
							merged[key] = value
						end
						return merged
					end, { player.UserId })
				end)
				if ok then
					break
				end
				task.wait(attempt)
			end
			if not ok then
				warn("[Perfil] não salvou " .. player.Name .. ": " .. tostring(err))
				-- Mantém a alteração mais recente para nova tentativa ou encerramento.
				dirty[player] = dirty[player] or snapshot
				break
			end
		end
		saving[player] = nil
	end)
end

local function addExperience(profile, points)
	profile.Xp += points * 40
	local needed = 100 + (profile.Level - 1) * 100
	while profile.Xp >= needed and profile.Level < 999 do
		profile.Xp -= needed
		profile.Level += 1
		needed = 100 + (profile.Level - 1) * 100
	end
end

ProgressionService.PointsAwarded:Connect(function(player, points)
	local profile = profiles[player]
	if profile then
		addExperience(profile, points)
		publish(player)
		save(player)
	else
		pendingExperience[player] = (pendingExperience[player] or 0) + points
	end
end)

local function load(player)
	local ok, data = pcall(function()
		return store:GetAsync("User_" .. player.UserId)
	end)
	local profile
	loadFailed[player] = not ok
	if ok and type(data) == "table" then
		profile = copy(ProfileConfig.Defaults)
		for key, value in pairs(data) do
			profile[key] = copy(value)
		end
		profile = sanitize(profile)
	else
		profile = freshProfile(player)
		if not ok then
			warn("[Perfil] DataStore indisponível para " .. player.Name .. "; usando perfil da sessão.")
		end
	end
	if player.Parent ~= Players then
		return
	end
	profiles[player] = profile
	if pendingExperience[player] then
		addExperience(profile, pendingExperience[player])
		pendingExperience[player] = nil
		save(player)
	end
	publish(player)
	player:SetAttribute("ProfileReady", true)
	ReadyRemote:FireClient(player, {
		Name = profile.Name,
		Level = profile.Level,
		Xp = profile.Xp,
		Health = profile.Health,
		Mana = profile.Mana,
		Created = profile.Created,
		Started = profile.Started,
		Skin = profile.Skin,
		Settings = profile.Settings,
	})
end

local function assign(player)
	if assigned[player] then
		return
	end
	assigned[player] = true
	player:SetAttribute("InMenu", true)
	player:SetAttribute("InvulnUntil", math.huge)
	task.spawn(load, player)
end

Players.PlayerAdded:Connect(assign)
for _, player in ipairs(Players:GetPlayers()) do
	assign(player)
end

------------------------------------------------------------------------------ ações do cliente

local function mergeSkin(current, incoming)
	local skin = copy(ProfileConfig.DefaultSkin)
	for key, value in pairs(current or {}) do
		skin[key] = value
	end
	if type(incoming) == "table" then
		local options = ProfileConfig.Skin
		skin.Tone = math.clamp(math.floor(tonumber(incoming.Tone) or skin.Tone), 1, #options.Tones)
		skin.HairColor = math.clamp(math.floor(tonumber(incoming.HairColor) or skin.HairColor), 1, #options.HairColors)
		skin.Shirt = math.clamp(math.floor(tonumber(incoming.Shirt) or skin.Shirt), 1, #options.ShirtColors)
		skin.Pants = math.clamp(math.floor(tonumber(incoming.Pants) or skin.Pants), 1, #options.PantsColors)
		local style = tostring(incoming.HairStyle or skin.HairStyle)
		for _, option in ipairs(options.HairStyles) do
			if option.Id == style then
				skin.HairStyle = style
				break
			end
		end
		-- genero: escolha unica; depois de salvo, pedidos de troca sao ignorados
		local gender = tostring(incoming.Gender or "")
		if skin.Gender == nil and (gender == "Masculino" or gender == "Feminino") then
			skin.Gender = gender
		end
	end
	return skin
end

SaveRemote.OnServerEvent:Connect(function(player, patch)
	local profile = profiles[player]
	if not profile or type(patch) ~= "table" then
		return
	end
	local now = os.clock()
	if lastSaveRequest[player] and now - lastSaveRequest[player] < 0.25 then
		return
	end
	lastSaveRequest[player] = now
	if patch.Skin ~= nil then
		profile.Skin = mergeSkin(profile.Skin, patch.Skin)
		profile.Created = true
	end
	if type(patch.Name) == "string" then
		profile.Name = patch.Name:sub(1, 24)
	end
	if type(patch.Settings) == "table" then
		local settings = patch.Settings
		if settings.Graphics ~= nil then
			profile.Settings.Graphics = settings.Graphics == "Light" and "Light" or "Normal"
		end
		if settings.MasterVolume ~= nil then
			profile.Settings.MasterVolume = math.clamp(tonumber(settings.MasterVolume) or 1, 0, 1)
		end
		if settings.MobsVolume ~= nil then
			profile.Settings.MobsVolume = math.clamp(tonumber(settings.MobsVolume) or 1, 0, 1)
		end
		if settings.HideNicknames ~= nil then
			profile.Settings.HideNicknames = settings.HideNicknames == true
		end
	end
	publish(player)
	player:SetAttribute("ProfileSaveRevision", (player:GetAttribute("ProfileSaveRevision") or 0) + 1)
	save(player)
end)

PlayRemote.OnServerEvent:Connect(function(player)
	local profile = profiles[player]
	if not profile or player:GetAttribute("InMenu") ~= true then
		return
	end
	if not profile.Started then
		-- primeira entrada: sorteia os atributos iniciais
		local health = ProfileConfig.StatRanges.Health
		local mana = ProfileConfig.StatRanges.Mana
		profile.Health = math.random(health.Min, health.Max)
		profile.Mana = math.random(mana.Min, mana.Max)
		profile.Level = 1
		profile.Xp = 0
		profile.Started = true
		if profile.Name == "" then
			profile.Name = player.DisplayName
		end
	end
	player:SetAttribute("InMenu", false)
	player:SetAttribute("InvulnUntil", 0)
	publish(player)
	-- aplica a vida sorteada no personagem que já está no mundo
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local maxHealth = (player:GetAttribute("BaseMaxHealth") or 100)
			+ (player:GetAttribute("RunHealthBonus") or 0)
			+ (player:GetAttribute("SkillHealthBonus") or 0)
		humanoid.MaxHealth = maxHealth
		humanoid.Health = maxHealth
	end
	save(player)
end)

LeaveRemote.OnServerEvent:Connect(function(player)
	player:Kick("Até a próxima!")
end)

Players.PlayerRemoving:Connect(function(player)
	save(player)
	profiles[player] = nil
	lastSaveRequest[player] = nil
	pendingExperience[player] = nil
end)

game:BindToClose(function()
	for player in pairs(profiles) do
		save(player)
	end
	local deadline = os.clock() + 25
	repeat
		task.wait(0.1)
	until next(saving) == nil or os.clock() >= deadline
end)

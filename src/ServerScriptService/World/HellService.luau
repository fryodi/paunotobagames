-- O mundo fornece ancoragens. O servidor decide acesso, saída e persistência.
local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.HellConfig)
local Progress = require(script.Parent.HellProgress)
local ZoneService = require(script.Parent.ZoneService)
local studioWithoutDataStore = require(script.Parent.StudioPersistence)

local HellService = {}
local arrivalTag = "HellArrival"
local exitTag = "HellExit"
local returnTag = "HellReturn"
local profiles = {}
local prompts = {}
local counted = setmetatable({}, { __mode = "k" })
local random = Random.new()
local closing = false
local studioRecords

local store
local readOptions = Instance.new("DataStoreGetOptions")
readOptions.UseCache = false

local function key(player)
	return "User_" .. player.UserId
end

local function update(player, operation)
	local function transform(value)
		if operation.Leave then
			return Progress.Leave(value, operation.Id), { player.UserId }
		end
		return Progress.Death(value, operation.Id, function()
			-- UpdateAsync pode repetir a transformação, sem permitir novo sorteio.
			if operation.Roll == nil then
				operation.Roll = random:NextNumber()
			end
			return operation.Roll
		end),
			{ player.UserId }
	end

	if studioRecords then
		local value = studioRecords[player.UserId]
		if not operation then
			return Progress.Read(value)
		end
		local updated = transform(value)
		studioRecords[player.UserId] = updated
		return updated
	end

	store = store or DataStoreService:GetDataStore(Config.DataStoreName)
	if not operation then
		return Progress.Read(store:GetAsync(key(player), readOptions))
	end
	return store:UpdateAsync(key(player), transform)
end

local function process(player, profile)
	if profile.Working then
		return
	end
	profile.Working = true
	task.spawn(function()
		local backoff = 1
		while (not profile.Detached and not profile.Record) or #profile.Queue > 0 do
			local operation = profile.Queue[1]
			local ok, result = pcall(update, player, operation)
			if ok then
				profile.Record = result
				if operation then
					table.remove(profile.Queue, 1)
				end
				backoff = 1
			elseif not studioRecords and studioWithoutDataStore(result) then
				studioRecords = {}
				warn("DataStore infernal indisponível no Studio. O progresso vale somente nesta sessão de Play.")
			else
				if backoff == 1 then
					warn("Progresso infernal indisponível. Repetindo operação: " .. tostring(result))
				end
				task.wait(closing and 1 or backoff)
				backoff = math.min(backoff * 2, 12)
			end
		end
		profile.Working = false
		if profile.Detached then
			profiles[player.UserId] = nil
		end
	end)
end

local function enqueue(player, profile, operation)
	table.insert(profile.Queue, operation)
	process(player, profile)
end

local function markerCFrame(marker)
	if not marker:IsDescendantOf(Workspace) then
		return nil
	end
	if marker:IsA("Attachment") then
		local parent = marker.Parent
		if parent and parent:IsA("BasePart") and parent.Anchored then
			return marker.WorldCFrame
		end
	elseif marker:IsA("BasePart") and marker.Anchored then
		return marker.CFrame
	end
	return nil
end

local floorParams = RaycastParams.new()
floorParams.RespectCanCollide = true

local function hasFloor(position)
	local result = Workspace:Raycast(position, Vector3.new(0, -7, 0), floorParams)
	return result ~= nil and result.Normal.Y >= 0.65
end

local function markerFor(tag, test)
	for _, marker in CollectionService:GetTagged(tag) do
		local frame = markerCFrame(marker)
		if frame and test(frame.Position, marker) then
			return frame
		end
	end
	return nil
end

local function safeReturn()
	local function safe(position)
		return not ZoneService.IsHell(position)
			and not ZoneService.GetZone(position).Policy.Hostile
			and hasFloor(position)
	end
	local frame = markerFor(returnTag, safe)
	if frame then
		return frame
	end
	local spawn = Workspace:FindFirstChild("SpawnLocation")
	if spawn and spawn:IsA("SpawnLocation") and spawn.Enabled and spawn.Anchored then
		frame = spawn.CFrame + Vector3.new(0, spawn.Size.Y / 2 + 3, 0)
		if safe(frame.Position) then
			return frame
		end
	end
	return nil
end

local function exitExists()
	return markerFor(exitTag, function(position, marker)
		local prompt = prompts[marker]
		return prompt and prompt.Parent == marker and prompt.Enabled and ZoneService.IsHell(position)
	end) ~= nil
end

local function entryRoute()
	local arrival = markerFor(arrivalTag, function(position)
		return ZoneService.IsHell(position) and hasFloor(position)
	end)
	if arrival and exitExists() and safeReturn() then
		return arrival
	end
	return nil
end

local function livingCharacter(player, character)
	if player.Parent ~= Players or player.Character ~= character then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
		return root
	end
	return nil
end

local function teleport(character, root, destination)
	-- O marcador representa a raiz, inclusive quando o pivô do modelo é diferente.
	local offset = root.CFrame:ToObjectSpace(character:GetPivot())
	character:PivotTo(destination * offset)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

local function leave(player, profile)
	local arrival = profile.ActiveArrival
	profile.ActiveArrival = nil
	if arrival then
		profile.SuppressedArrival = arrival
		enqueue(player, profile, { Id = arrival, Leave = true })
	end
end

local function onCharacter(player, profile, character)
	-- Roblox continua responsável pelo respawn padrão. A rota só muda o destino.
	local humanoid = character:WaitForChild("Humanoid", 8)
	if not humanoid or player.Character ~= character then
		return
	end
	humanoid.Died:Once(function()
		if profile.Player == player and player.Character == character and profile.ActiveArrival then
			leave(player, profile)
		end
	end)

	local deadline = time() + 8
	while (not profile.Record or #profile.Queue > 0) and not profile.Detached and time() < deadline do
		task.wait(0.1)
	end
	local record = profile.Record
	local arrival = record and record.Arrival
	if not arrival or arrival == profile.SuppressedArrival or #profile.Queue > 0 then
		return
	end
	character:WaitForChild("HumanoidRootPart", 8)
	local root = livingCharacter(player, character)
	local destination = root and entryRoute()
	if destination then
		profile.ActiveArrival = arrival
		teleport(character, root, destination)
	end
end

local function onPlayer(player)
	local profile = profiles[player.UserId]
	if profile and profile.Player == player then
		return
	end
	if not profile then
		profile = { Queue = {} }
		profiles[player.UserId] = profile
	end
	-- Reconexões no mesmo servidor aguardam as gravações ainda em andamento.
	profile.Player = player
	profile.Detached = false
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, profile, character)
	end)
	if player.Character then
		task.spawn(onCharacter, player, profile, player.Character)
	end
	process(player, profile)
end

local function exit(player, marker)
	local profile = profiles[player.UserId]
	local character = player.Character
	local root = character and livingCharacter(player, character)
	local frame = markerCFrame(marker)
	if
		not profile
		or profile.Player ~= player
		or not root
		or not frame
		or not ZoneService.IsHell(root.Position)
		or not ZoneService.IsHell(frame.Position)
	then
		return
	end
	local offset = frame.Position - root.Position
	if offset.Magnitude > Config.ExitDistance then
		return
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	local obstruction = Workspace:Raycast(root.Position, offset, params)
	local fixture = marker:IsA("Attachment") and marker.Parent or marker
	if obstruction and obstruction.Instance ~= fixture then
		return
	end
	local destination = safeReturn()
	if destination then
		teleport(character, root, destination)
		leave(player, profile)
	end
end

function HellService.RecordCombatDeath(player, humanoid)
	local profile = profiles[player.UserId]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if
		not profile
		or profile.Player ~= player
		or not root
		or not root:IsA("BasePart")
		or humanoid.Parent ~= character
		or humanoid.Health > 0
		or counted[humanoid]
	then
		return
	end
	local position = root.Position
	if ZoneService.IsHell(position) or not ZoneService.GetZone(position).Policy.Hostile then
		return
	end
	counted[humanoid] = true
	enqueue(player, profile, { Id = HttpService:GenerateGUID(false) })
end

function HellService.Start()
	local function addExit(marker)
		if prompts[marker] or not (marker:IsA("Attachment") or marker:IsA("BasePart")) then
			return
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "SaidaDoInferno"
		prompt.ActionText = "Retornar"
		prompt.ObjectText = "Saída do Inferno"
		prompt.MaxActivationDistance = Config.ExitDistance
		prompt.HoldDuration = 0.35
		prompt.Triggered:Connect(function(player)
			if prompt.Enabled and prompt.Parent == marker and CollectionService:HasTag(marker, exitTag) then
				exit(player, marker)
			end
		end)
		prompts[marker] = prompt
		prompt.Parent = marker
	end
	CollectionService:GetInstanceAddedSignal(exitTag):Connect(addExit)
	CollectionService:GetInstanceRemovedSignal(exitTag):Connect(function(marker)
		local prompt = prompts[marker]
		if prompt then
			prompt:Destroy()
			prompts[marker] = nil
		end
	end)
	for _, marker in CollectionService:GetTagged(exitTag) do
		addExit(marker)
	end
	Players.PlayerAdded:Connect(onPlayer)
	Players.PlayerRemoving:Connect(function(player)
		local profile = profiles[player.UserId]
		if profile and profile.Player == player then
			profile.Detached = true
			profile.Player = nil
			profile.ActiveArrival = nil
			if not profile.Working then
				profiles[player.UserId] = nil
			end
		end
	end)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end

	task.spawn(function()
		while true do
			task.wait(1)
			for _, profile in profiles do
				local player = profile.Player
				local character = player and player.Character
				if profile.ActiveArrival and character then
					local root = livingCharacter(player, character)
					if root and not ZoneService.IsHell(root.Position) then
						leave(player, profile)
					elseif root and not exitExists() then
						local destination = safeReturn()
						if destination then
							teleport(character, root, destination)
							leave(player, profile)
						end
					end
				end
			end
		end
	end)

	game:BindToClose(function()
		closing = true
		local deadline = time() + 23
		repeat
			local pending = false
			for _, profile in profiles do
				pending = pending or #profile.Queue > 0
			end
			if not pending then
				return
			end
			task.wait(0.25)
		until time() >= deadline
		warn("Servidor encerrado com operações infernais ainda pendentes de confirmação.")
	end)
end

return HellService

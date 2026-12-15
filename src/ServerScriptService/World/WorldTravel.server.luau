-- Viagens locais de porto e cripta. O cliente só interage com o prompt.
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local ZoneService = require(script.Parent.ZoneService)

local departureTag = "WorldDeparture"
local destinationTag = "WorldDestination"
local range = 9
local prompts = {}

local function anchored(marker)
	return marker:IsA("Attachment")
		and marker.Parent
		and marker.Parent:IsA("BasePart")
		and marker.Parent.Anchored
		and marker:IsDescendantOf(Workspace)
end

local function findDestination(id)
	local matching
	for _, marker in CollectionService:GetTagged(destinationTag) do
		if anchored(marker) and marker:GetAttribute("DestinationId") == id then
			if matching then
				warn("Destino de viagem duplicado: " .. id)
				return nil
			end
			matching = marker
		end
	end
	return matching
end

local function followRoute(player, departure, prompt)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local id = departure:GetAttribute("DestinationId")
	if
		not prompt.Enabled
		or prompt.Parent ~= departure
		or not anchored(departure)
		or not CollectionService:HasTag(departure, departureTag)
		or type(id) ~= "string"
		or not humanoid
		or humanoid.Health <= 0
		or not root
		or (root.Position - departure.WorldPosition).Magnitude > range
		or ZoneService.IsHell(root.Position)
	then
		return
	end

	local target = findDestination(id)
	if not target or ZoneService.IsHell(target.WorldPosition) then
		return
	end

	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	local wall = Workspace:Raycast(root.Position, departure.WorldPosition - root.Position, params)
	local floor = Workspace:Raycast(target.WorldPosition, -Vector3.yAxis * 7, params)
	if (wall and wall.Instance ~= departure.Parent) or not floor or floor.Normal.Y < 0.65 then
		return
	end
	local offset = root.CFrame:ToObjectSpace(character:GetPivot())
	character:PivotTo(target.WorldCFrame * offset)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

local function add(departure)
	if not departure:IsA("Attachment") or prompts[departure] then
		return
	end
	local label = departure:GetAttribute("TravelLabel")
	if type(label) ~= "string" or label == "" then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = label
	prompt.ObjectText = "Viagem"
	prompt.MaxActivationDistance = range
	prompt.HoldDuration = 0.65
	prompt.Triggered:Connect(function(player)
		followRoute(player, departure, prompt)
	end)
	prompts[departure] = prompt
	prompt.Parent = departure
end

CollectionService:GetInstanceAddedSignal(departureTag):Connect(add)
CollectionService:GetInstanceRemovedSignal(departureTag):Connect(function(departure)
	local prompt = prompts[departure]
	if prompt then
		prompt:Destroy()
		prompts[departure] = nil
	end
end)
for _, departure in CollectionService:GetTagged(departureTag) do
	add(departure)
end

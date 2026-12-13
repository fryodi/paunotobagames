--[[
	ItemService — itens no chão e inventário RPG.

	- A espada quebrada nasce sempre no mesmo ponto (Config.Items.SpawnPosition).
	- O cliente pede a coleta (tecla E); o servidor valida a distância e guarda o item.
	- O inventário é a pasta "Inventory" no Player: um StringValue por slot (Slot1..Slot4).
	- A mochila/loadout padrão do Roblox é limpa e desligada no cliente.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Items = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")).Items

local function ensureFolder(parent, name)
	local folder = parent:FindFirstChild(name)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = parent
	end
	return folder
end

local itemsRoot = ensureFolder(ReplicatedStorage, "Items")
local remotes = ensureFolder(itemsRoot, "Remotes")
local pickupRemote = remotes:FindFirstChild("Pickup")
if not pickupRemote then
	pickupRemote = Instance.new("RemoteEvent")
	pickupRemote.Name = "Pickup"
	pickupRemote.Parent = remotes
end

local dropFolder = Workspace:FindFirstChild(Items.DropFolder)
if not dropFolder then
	dropFolder = ensureFolder(Workspace, Items.DropFolder)
end

-- Visual do item no mundo (o servidor cria para aparecer igual para todo mundo e já
-- ficar visível no Edit mode). O cliente só liga/desliga o prompt.
local BORDER = Color3.fromRGB(26, 20, 28)
local TRIM = Color3.fromRGB(238, 226, 196)

local function buildBillboard(part, def)
	local existing = part:FindFirstChild("WorldItem")
	if existing then
		if existing:FindFirstChild("Skeleton") then
			return
		end
		existing:Destroy() -- visual antigo: refaz com o esqueleto
	end

	local gui = Instance.new("BillboardGui")
	gui.Name = "WorldItem"
	gui.Adornee = part
	gui.Size = UDim2.fromScale(3, 4.5) -- 3 x 4,5 studs
	gui.AlwaysOnTop = true -- item de mundo: nunca some atrás da grama
	gui.LightInfluence = 0
	gui.MaxDistance = 0 -- 0 = sem limite (a câmera do jogo fica a 150 studs)

	-- esqueleto deitado no chão (a espada fica em cima dele)
	local skeleton = Instance.new("ImageLabel")
	skeleton.Name = "Skeleton"
	skeleton.AnchorPoint = Vector2.new(0.5, 1)
	skeleton.Position = UDim2.fromScale(0.5, 1)
	skeleton.Size = UDim2.fromScale(1.1, 0.4)
	skeleton.BackgroundTransparency = 1
	skeleton.Image = Items.SkeletonAsset
	skeleton.ScaleType = Enum.ScaleType.Fit
	skeleton.ResampleMode = Enum.ResamplerMode.Pixelated
	skeleton.ZIndex = 1
	skeleton.Parent = gui

	local sprite = Instance.new("ImageLabel")
	sprite.Name = "Sprite"
	sprite.AnchorPoint = Vector2.new(0.5, 1)
	sprite.Position = UDim2.fromScale(0.5, 0.9)
	sprite.Size = UDim2.fromScale(0.33, 0.4) -- 1 x 1,8 studs: menor, sem poluir a tela
	sprite.BackgroundTransparency = 1
	sprite.Image = def.Icon
	sprite.ScaleType = Enum.ScaleType.Fit
	sprite.ResampleMode = Enum.ResamplerMode.Pixelated
	sprite.ZIndex = 2
	sprite.Parent = gui

	local prompt = Instance.new("Frame")
	prompt.Name = "Prompt"
	prompt.AnchorPoint = Vector2.new(0.5, 1)
	prompt.Position = UDim2.fromScale(0.5, 0.44)
	prompt.Size = UDim2.fromScale(1, 0.27)
	prompt.BackgroundColor3 = BORDER
	prompt.BackgroundTransparency = 0.08
	prompt.BorderSizePixel = 0
	prompt.Visible = false

	local promptStroke = Instance.new("UIStroke")
	promptStroke.Color = TRIM
	promptStroke.Thickness = 2
	promptStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	promptStroke.Parent = prompt

	local keycap = Instance.new("TextLabel")
	keycap.Name = "Key"
	keycap.AnchorPoint = Vector2.new(0, 0.5)
	keycap.Position = UDim2.fromScale(0.05, 0.5)
	keycap.Size = UDim2.fromScale(0.17, 0.66)
	keycap.BackgroundColor3 = TRIM
	keycap.BorderSizePixel = 0
	keycap.Font = Enum.Font.Arcade
	keycap.Text = "E"
	keycap.TextColor3 = BORDER
	keycap.TextScaled = true
	keycap.ZIndex = 2
	keycap.Parent = prompt

	local keycapStroke = Instance.new("UIStroke")
	keycapStroke.Color = BORDER
	keycapStroke.Thickness = 2
	keycapStroke.Parent = keycap

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.AnchorPoint = Vector2.new(0, 0.5)
	label.Position = UDim2.fromScale(0.27, 0.5)
	label.Size = UDim2.fromScale(0.7, 0.9)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Arcade
	label.Text = "para vasculhar"
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.ZIndex = 2
	label.Parent = prompt

	-- barra de progresso do "segure E"
	local progress = Instance.new("Frame")
	progress.Name = "Progress"
	progress.AnchorPoint = Vector2.new(0, 1)
	progress.Position = UDim2.fromScale(0, 1)
	progress.Size = UDim2.fromScale(0, 0.16)
	progress.BackgroundColor3 = TRIM
	progress.BorderSizePixel = 0
	progress.ZIndex = 4
	progress.Parent = prompt

	prompt.ZIndex = 3
	prompt.Parent = gui
	gui.Parent = part
end

local function hasGroundItem(key)
	for _, part in ipairs(dropFolder:GetChildren()) do
		if part:GetAttribute("ItemKey") == key then
			return true
		end
	end
	return false
end

local function spawnItem(key)
	local def = Items.Defs[key]
	if not def then
		return nil
	end

	local part = Instance.new("Part")
	part.Name = key
	part.Size = Vector3.new(1.5, 0.4, 1.5)
	part.CFrame = CFrame.new(Items.SpawnPosition + Vector3.new(0, 2.25, 0))
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	part:SetAttribute("ItemKey", key)
	part:SetAttribute("DisplayName", def.Name)
	buildBillboard(part, def)
	part.Parent = dropFolder
	return part
end

local function ensureStarterSword()
	if not hasGroundItem("StarterSword") then
		spawnItem("StarterSword")
	end
end

local function ensureInventory(player)
	local inventory = player:FindFirstChild("Inventory")
	if not inventory then
		inventory = Instance.new("Folder")
		inventory.Name = "Inventory"
		inventory.Parent = player
	end
	return inventory
end

local function hasItem(player, key)
	local inventory = player:FindFirstChild("Inventory")
	if not inventory then
		return false
	end
	for _, value in ipairs(inventory:GetChildren()) do
		if value:IsA("StringValue") and value.Value == key then
			return true
		end
	end
	return false
end

-- Nada de loadout/mochila padrão: qualquer Tool que aparecer é removida.
local function clearDefaultGear(player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		for _, child in ipairs(backpack:GetChildren()) do
			if child:IsA("Tool") then
				child:Destroy()
			end
		end
	end
end

local lastRequest = {}

pickupRemote.OnServerEvent:Connect(function(player, part)
	if typeof(part) ~= "Instance" or not part:IsA("BasePart") or part.Parent ~= dropFolder then
		return
	end

	local now = os.clock()
	if now - (lastRequest[player] or 0) < Items.PickupCooldown then
		return
	end
	lastRequest[player] = now

	local key = part:GetAttribute("ItemKey")
	local def = key and Items.Defs[key]
	if not def then
		return
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end

	local delta = part.Position - root.Position
	if math.abs(delta.Y) > Items.PickupHeight or Vector3.new(delta.X, 0, delta.Z).Magnitude > Items.PickupRadius + 2 then
		return
	end

	if hasItem(player, key) then
		return
	end

	-- O item continua no chão: cada jogador pode coletar o seu uma vez.

	local inventory = ensureInventory(player)
	local slotName = ("Slot%d"):format(def.Slot)
	local old = inventory:FindFirstChild(slotName)
	if old then
		old:Destroy()
	end

	local value = Instance.new("StringValue")
	value.Name = slotName
	value.Value = key
	value.Parent = inventory

	pickupRemote:FireClient(player, "Picked", key)
end)

local function onPlayerAdded(player)
	ensureInventory(player)
	clearDefaultGear(player)

	local characterConnection = player.CharacterAdded:Connect(function()
		task.defer(clearDefaultGear, player)
	end)
	-- sem memória: a conexão morre junto com o jogador
	player.AncestryChanged:Connect(function(_, parent)
		if not parent then
			characterConnection:Disconnect()
			lastRequest[player] = nil
		end
	end)

	-- Quem entrar depois de alguém já ter pego a espada também recebe uma.
	task.defer(function()
		if not hasItem(player, "StarterSword") then
			ensureStarterSword()
		end
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end

ensureStarterSword()

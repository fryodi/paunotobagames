--[[
	WorldItems — lê os itens caídos em Workspace.DroppedItems, faz o sprite balançar,
	mostra o prompt "E / Pegar" quando o jogador está perto e envia o pedido de coleta.

	A arte do item no mundo vem pronta do servidor (BillboardGui "WorldItem").
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local WorldItems = {}
WorldItems.__index = WorldItems

local BORDER = Color3.fromRGB(26, 20, 28)
local TRIM = Color3.fromRGB(238, 226, 196)

function WorldItems.new(config, inputContext)
	local self = setmetatable({
		Config = config,
		Items = config.Items,
		Player = Players.LocalPlayer,
		InteractAction = inputContext:WaitForChild("Interact"),
		Tracked = {},
		Near = nil,
		WasDown = false,
		Clock = 0,
		Remote = nil,
		OnSearch = nil,
		OnHoldChanged = nil,
		HoldTime = 0,
		WasHolding = false,
		Busy = false,
	}, WorldItems)

	task.spawn(function()
		self:_start()
	end)

	return self
end

function WorldItems:_start()
	local itemsRoot = ReplicatedStorage:WaitForChild("Items", 30)
	if not itemsRoot then
		return
	end
	local remotes = itemsRoot:WaitForChild("Remotes", 30)
	if not remotes then
		return
	end
	local remote = remotes:WaitForChild("Pickup", 30)
	if not remote then
		return
	end
	self.Remote = remote

	local folder = Workspace:WaitForChild(self.Items.DropFolder, 30)
	if not folder then
		return
	end
	self.Folder = folder
	self.Inventory = self.Player:WaitForChild("Inventory", 30)

	for _, part in ipairs(folder:GetChildren()) do
		self:_track(part)
	end
	folder.ChildAdded:Connect(function(part)
		self:_track(part)
	end)
	folder.ChildRemoved:Connect(function(part)
		self:_untrack(part)
	end)
end

-- Caso o servidor não tenha criado o visual, monta um simples de reserva.
function WorldItems:_buildFallback(def)
	local gui = Instance.new("BillboardGui")
	gui.Name = "WorldItem"
	gui.Size = UDim2.fromScale(3, 4.5)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 0

	local sprite = Instance.new("ImageLabel")
	sprite.Name = "Sprite"
	sprite.AnchorPoint = Vector2.new(0.5, 1)
	sprite.Position = UDim2.fromScale(0.5, 1)
	sprite.Size = UDim2.fromScale(0.66, 0.66)
	sprite.BackgroundTransparency = 1
	sprite.Image = def.Icon
	sprite.ScaleType = Enum.ScaleType.Fit
	sprite.ResampleMode = Enum.ResamplerMode.Pixelated
	sprite.Parent = gui

	local prompt = Instance.new("TextLabel")
	prompt.Name = "Prompt"
	prompt.AnchorPoint = Vector2.new(0.5, 1)
	prompt.Position = UDim2.fromScale(0.5, 0.34)
	prompt.Size = UDim2.fromScale(1, 0.24)
	prompt.BackgroundColor3 = BORDER
	prompt.BackgroundTransparency = 0.08
	prompt.BorderSizePixel = 0
	prompt.Font = Enum.Font.Arcade
	prompt.Text = "E  Pegar"
	prompt.TextColor3 = TRIM
	prompt.TextScaled = true
	prompt.Visible = false

	local stroke = Instance.new("UIStroke")
	stroke.Color = TRIM
	stroke.Thickness = 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = prompt

	prompt.Parent = gui
	return gui
end

function WorldItems:_track(part)
	if not part:IsA("BasePart") or self.Tracked[part] then
		return
	end
	local key = part:GetAttribute("ItemKey")
	local def = key and self.Items.Defs[key]
	if not def then
		return
	end

	local gui = part:FindFirstChild("WorldItem")
	local prompt = gui and gui:FindFirstChild("Prompt")
	if not (gui and gui:IsA("BillboardGui") and prompt) then
		gui = self:_buildFallback(def)
		gui.Parent = part
		prompt = gui:FindFirstChild("Prompt")
	end

	self.Tracked[part] = { Billboard = gui, Prompt = prompt, Key = key, Progress = prompt:FindFirstChild("Progress") }
end

function WorldItems:_untrack(part)
	local entry = self.Tracked[part]
	if not entry then
		return
	end
	self.Tracked[part] = nil
	if entry.Billboard and entry.Billboard.Parent then
		entry.Billboard:Destroy()
	end
	if self.Near == part then
		self.Near = nil
	end
end

-- Some localmente por alguns segundos (ex.: no instante em que a espada é tocada).
function WorldItems:Hide(part, duration)
	local entry = self.Tracked[part]
	if entry then
		entry.HideUntil = self.Clock + (duration or 2)
	end
end

-- Libera o item depois que o menu de espólio fecha.
function WorldItems:Release()
	self.Busy = false
end

function WorldItems:FirePickup(part)
	if self.Remote then
		self.Remote:FireServer(part)
	end
end

function WorldItems:_HasItem(key)
	local inventory = self.Inventory
	if not inventory or not key then
		return false
	end
	for _, value in ipairs(inventory:GetChildren()) do
		if value:IsA("StringValue") and value.Value == key then
			return true
		end
	end
	return false
end

function WorldItems:Update(dt)
	self.Clock += dt

	local character = self.Player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	local best, bestDistance = nil, nil
	for part, entry in pairs(self.Tracked) do
		if part.Parent then
			local owned = self:_HasItem(entry.Key)
			local hidden = entry.HideUntil ~= nil and self.Clock < entry.HideUntil
			entry.Billboard.Enabled = not owned and not hidden
			if not owned and not hidden then
				entry.Billboard.StudsOffsetWorldSpace = Vector3.new(0, math.sin(self.Clock * 2.2) * 0.09, 0)
				if root then
					local delta = part.Position - root.Position
					local distance = Vector3.new(delta.X, 0, delta.Z).Magnitude
					if
						math.abs(delta.Y) <= self.Items.PickupHeight
						and distance <= self.Items.PickupRadius
						and (not bestDistance or distance < bestDistance)
					then
						best, bestDistance = part, distance
					end
				end
			end
		end
	end

	self.Near = best
	for part, entry in pairs(self.Tracked) do
		entry.Prompt.Visible = part == best and not self.Busy
	end

	if best then
		local entry = self.Tracked[best]
		if entry then
			entry.Prompt.BackgroundTransparency = 0.08 + math.abs(math.sin(self.Clock * 3)) * 0.10
		end
	end

	-- Segurar E por SearchHoldTime segundos abre o espólio.
	local down = self.InteractAction:GetState() == true
	local holding = down and best ~= nil and not self.Busy
	if holding then
		self.HoldTime += dt
		if not self.WasHolding and self.OnHoldChanged then
			self.OnHoldChanged(true)
		end
	else
		if self.WasHolding and self.OnHoldChanged then
			self.OnHoldChanged(false)
		end
		self.HoldTime = 0
	end
	self.WasHolding = holding

	if best then
		local entry = self.Tracked[best]
		if entry and entry.Progress then
			entry.Progress.Size =
				UDim2.fromScale(math.clamp(self.HoldTime / (self.Items.SearchHoldTime or 3), 0, 1), 0.16)
		end
	end

	if holding and self.HoldTime >= (self.Items.SearchHoldTime or 3) then
		self.HoldTime = 0
		self.Busy = true
		if self.OnHoldChanged then
			self.OnHoldChanged(false)
		end
		if self.OnSearch then
			self.OnSearch(best)
		end
	end
end

return WorldItems

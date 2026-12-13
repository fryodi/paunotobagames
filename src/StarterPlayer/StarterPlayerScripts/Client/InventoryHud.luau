--[[
	InventoryHud — inventário RPG em pixel art, no canto inferior esquerdo,
	logo acima da barra de stamina. Quatro slots em cruz:

	    [1]
	  [2] [3]
	    [4]

	O slot 1 recebe a espada quebrada. A HUD só lê a pasta "Inventory" do Player,
	que o servidor mantém (Slot1..Slot4 = chave do item).
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local InventoryHud = {}
InventoryHud.__index = InventoryHud

-- Ordem pedida: 1 em cima, 2 à direita, 3 embaixo, 4 à esquerda.
local SLOT_LAYOUT = {
	[1] = { Col = 1, Row = 0 }, -- cima
	[2] = { Col = 2, Row = 1 }, -- direita
	[3] = { Col = 1, Row = 2 }, -- baixo
	[4] = { Col = 0, Row = 1 }, -- esquerda
}

local CENTER_COLOR = Color3.fromRGB(30, 21, 28)
local CENTER_EDGE = Color3.fromRGB(58, 42, 54)

function InventoryHud.new(config, player)
	local self = setmetatable({
		Config = config,
		Items = config.Items,
		UI = config.UI,
		Player = player or Players.LocalPlayer,
		Slots = {},
		SlotCount = config.Items.SlotCount or 4,
	}, InventoryHud)

	self:_build()
	self:_bind()
	return self
end

function InventoryHud:_build()
	local staminaUI = self.UI.Stamina
	local inventoryUI = self.UI.Inventory
	local slotSize = inventoryUI.SlotSize or 48
	local gap = inventoryUI.SlotGap or 4
	local left = inventoryUI.Left or staminaUI.Left or 20
	local bottomOffset = (staminaUI.Bottom or 20) + (staminaUI.Height or 32) + (inventoryUI.GapAboveStamina or 14)

	local gui = Instance.new("ScreenGui")
	gui.Name = "InventoryHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 5

	local container = Instance.new("Frame")
	container.Name = "Cross"
	container.AnchorPoint = Vector2.new(0, 1)
	container.Position = UDim2.new(0, left, 1, -bottomOffset)
	container.Size = UDim2.fromOffset(3 * slotSize + 2 * gap, 3 * slotSize + 2 * gap)
	container.BackgroundTransparency = 1
	container.Parent = gui

	-- Placa central: fecha o miolo da cruz sem parecer um quinto slot.
	local center = Instance.new("Frame")
	center.Name = "CenterPlate"
	center.Position = UDim2.fromOffset(slotSize + gap, slotSize + gap)
	center.Size = UDim2.fromOffset(slotSize, slotSize)
	center.BackgroundColor3 = CENTER_COLOR
	center.BorderSizePixel = 0
	center.Parent = container

	local centerEdge = Instance.new("Frame")
	centerEdge.Name = "Edge"
	centerEdge.Position = UDim2.fromOffset(3, 3)
	centerEdge.Size = UDim2.new(1, -6, 1, -6)
	centerEdge.BackgroundColor3 = CENTER_EDGE
	centerEdge.BorderSizePixel = 0
	centerEdge.Parent = center

	for index = 1, self.SlotCount do
		local layout = SLOT_LAYOUT[index]
		if layout then
			local slot = self:_buildSlot(container, index, layout, slotSize, gap, inventoryUI)
			self.Slots[index] = slot
		end
	end

	gui.Parent = self.Player:WaitForChild("PlayerGui")
	self.Gui = gui
end

function InventoryHud:_buildSlot(parent, index, layout, slotSize, gap, inventoryUI)
	local slot = Instance.new("Frame")
	slot.Name = ("Slot%d"):format(index)
	slot.Position = UDim2.fromOffset(layout.Col * (slotSize + gap), layout.Row * (slotSize + gap))
	slot.Size = UDim2.fromOffset(slotSize, slotSize)
	slot.BackgroundTransparency = 1
	slot.BorderSizePixel = 0
	slot.ClipsDescendants = true
	slot.Parent = parent

	local plate = Instance.new("ImageLabel")
	plate.Name = "Plate"
	plate.Size = UDim2.fromScale(1, 1)
	plate.BackgroundTransparency = 1
	plate.Image = inventoryUI.SlotAsset
	plate.ScaleType = Enum.ScaleType.Stretch
	plate.ResampleMode = Enum.ResamplerMode.Pixelated
	plate.Parent = slot

	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromScale(0.72, 0.82)
	icon.BackgroundTransparency = 1
	icon.ImageTransparency = 1
	icon.ScaleType = Enum.ScaleType.Fit
	icon.ResampleMode = Enum.ResamplerMode.Pixelated
	icon.Parent = slot

	-- número do slot (1 em cima, 2 à direita, 3 embaixo, 4 à esquerda)
	local number = Instance.new("TextLabel")
	number.Name = "Number"
	number.Position = UDim2.fromOffset(5, 2)
	number.Size = UDim2.fromOffset(14, 14)
	number.BackgroundTransparency = 1
	number.Font = Enum.Font.Arcade
	number.Text = tostring(index)
	number.TextSize = 13
	number.TextColor3 = Color3.fromRGB(238, 226, 196)
	number.TextStrokeColor3 = Color3.fromRGB(26, 20, 28)
	number.ZIndex = 3
	number.Parent = slot

	-- aro dourado quando o item do slot está equipado
	local equipped = Instance.new("UIStroke")
	equipped.Name = "Equipped"
	equipped.Color = Color3.fromRGB(255, 226, 130)
	equipped.Thickness = 2
	equipped.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	equipped.Enabled = false
	equipped.Parent = plate

	return { Frame = slot, Plate = plate, Icon = icon, Number = number, Equipped = equipped, Key = nil }
end

function InventoryHud:SetItem(index, key)
	local slot = self.Slots[index]
	if not slot or slot.Key == key then
		return
	end
	slot.Key = key

	local def = key and self.Items.Defs[key]
	if not def then
		slot.Icon.Image = ""
		slot.Icon.ImageTransparency = 1
		return
	end

	slot.Icon.Image = def.Icon
	slot.Icon.ImageTransparency = 0
	slot.Icon.Size = UDim2.fromScale(0.5, 0.56)
	TweenService:Create(slot.Icon, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.fromScale(0.72, 0.82),
	}):Play()

	-- brilho curto na moldura quando o item entra
	slot.Plate.ImageColor3 = Color3.fromRGB(255, 242, 196)
	TweenService:Create(slot.Plate, TweenInfo.new(0.5), { ImageColor3 = Color3.new(1, 1, 1) }):Play()
end

-- Centro de um slot na tela (coordenadas do viewport, a HUD não usa inset).
function InventoryHud:GetSlotCenter(index)
	local slot = self.Slots[index]
	if not slot then
		return nil
	end
	local position, size = slot.Frame.AbsolutePosition, slot.Frame.AbsoluteSize
	return Vector2.new(position.X + size.X / 2, position.Y + size.Y / 2)
end

function InventoryHud:SetEquipped(index, equipped)
	local slot = self.Slots[index]
	if not slot then
		return
	end
	slot.Equipped.Enabled = equipped
	if equipped then
		slot.Plate.ImageColor3 = Color3.fromRGB(255, 240, 190)
		TweenService:Create(slot.Plate, TweenInfo.new(0.4), { ImageColor3 = Color3.new(1, 1, 1) }):Play()
	end
end

function InventoryHud:FlashSlot(index)
	local slot = self.Slots[index]
	if not slot then
		return
	end
	slot.Plate.ImageColor3 = Color3.fromRGB(255, 250, 220)
	TweenService:Create(slot.Plate, TweenInfo.new(0.45), { ImageColor3 = Color3.new(1, 1, 1) }):Play()
end

-- Joga o ícone do item da posição na tela até o slot: arco, giro e rastro de brilho.
function InventoryHud:PlayFly(key, fromScreen, onArrive)
	local def = self.Items.Defs[key]
	if not def then
		if onArrive then onArrive() end
		return
	end

	local start = fromScreen or Vector2.new(self.Gui.AbsoluteSize.X / 2, self.Gui.AbsoluteSize.Y / 2)
	local target = self:GetSlotCenter(def.Slot) or start

	local icon = Instance.new("ImageLabel")
	icon.Name = "FlyingItem"
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.BackgroundTransparency = 1
	icon.Image = def.Icon
	icon.ScaleType = Enum.ScaleType.Fit
	icon.ResampleMode = Enum.ResamplerMode.Pixelated
	icon.Size = UDim2.fromOffset(58, 87)
	icon.Position = UDim2.fromOffset(start.X, start.Y)
	icon.ZIndex = 30
	icon.Parent = self.Gui

	local duration = 0.45
	local elapsed = 0
	local ghostTimer = 0
	local connection
	connection = RunService.RenderStepped:Connect(function(dt)
		elapsed += dt
		local t = math.clamp(elapsed / duration, 0, 1)
		local eased = 1 - (1 - t) ^ 3
		local x = start.X + (target.X - start.X) * eased
		local y = start.Y + (target.Y - start.Y) * eased - math.sin(t * math.pi) * 70
		icon.Position = UDim2.fromOffset(x, y)
		local width = 58 - 30 * eased
		icon.Size = UDim2.fromOffset(width, width * 1.5)
		icon.Rotation = eased * 540

		-- rastro: quadradinhos que somem
		ghostTimer -= dt
		if ghostTimer <= 0 and t < 0.95 then
			ghostTimer = 0.04
			local ghost = Instance.new("Frame")
			ghost.AnchorPoint = Vector2.new(0.5, 0.5)
			ghost.BackgroundColor3 = Color3.fromRGB(255, 236, 160)
			ghost.BorderSizePixel = 0
			ghost.Size = UDim2.fromOffset(5, 5)
			ghost.Position = UDim2.fromOffset(x, y)
			ghost.ZIndex = 29
			ghost.Parent = self.Gui
			TweenService:Create(ghost, TweenInfo.new(0.25), { BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 1) }):Play()
			task.delay(0.3, function()
				ghost:Destroy()
			end)
		end

		if t >= 1 then
			connection:Disconnect()
			icon:Destroy()
			self:FlashSlot(def.Slot)
			if onArrive then onArrive() end
		end
	end)
end

function InventoryHud:_bind()
	task.spawn(function()
		local inventory = self.Player:WaitForChild("Inventory", 30)
		if not inventory then
			return
		end

		local function apply()
			local bySlot = {}
			for _, value in ipairs(inventory:GetChildren()) do
				if value:IsA("StringValue") then
					local def = self.Items.Defs[value.Value]
					if def then
						bySlot[def.Slot] = value.Value
					end
				end
			end
			for index = 1, self.SlotCount do
				self:SetItem(index, bySlot[index])
			end
		end

		apply()
		inventory.ChildAdded:Connect(apply)
		inventory.ChildRemoved:Connect(apply)
	end)
end

return InventoryHud

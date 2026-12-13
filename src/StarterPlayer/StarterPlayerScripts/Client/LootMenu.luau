--[[
	LootMenu — menu de espólio em pixel art (grade 3x3).

	Abre quando o jogador termina de segurar E perto de um item vasculhável.
	• Scroll do mouse (ou setas/D-pad) navega pelos 9 slots.
	• Clique (ou A/Enter) pega o item do slot selecionado.
	• O menu sai da tela com uma animação antes de devolver o controle.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.HudTheme)

local LootMenu = {}
LootMenu.__index = LootMenu

function LootMenu.new(config, player)
	local self = setmetatable({
		Config = config,
		UI = config.UI.Loot,
		Items = config.Items,
		Player = player or Players.LocalPlayer,
		IsOpen = false,
		Slots = {},
		Selection = 1,
		Contents = {},
		OnChoose = nil,
	}, LootMenu)
	self:_build()
	return self
end

function LootMenu:_build()
	local ui = self.UI
	local slotSize = ui.SlotSize or 56
	local gap = ui.SlotGap or 6
	local padding = ui.Padding or 12
	local gridSize = slotSize * 3 + gap * 2

	local gui = Instance.new("ScreenGui")
	gui.Name = "LootMenu"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 20
	gui.Enabled = false

	local backdrop = Instance.new("Frame")
	backdrop.Name = "Backdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.fromRGB(10, 8, 12)
	backdrop.BackgroundTransparency = 0.45
	backdrop.BorderSizePixel = 0
	backdrop.Parent = gui

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(gridSize + padding * 2 + 20, gridSize + padding * 2 + 84)
	panel.BackgroundColor3 = Color3.fromRGB(30, 21, 28)
	panel.BorderSizePixel = 0
	panel.Parent = gui
	panel.BackgroundColor3 = Theme.Panel
	panel.BorderSizePixel = 0
	panel.BackgroundTransparency = 1
	Theme.art(panel, "Inventory")

	local inner = Instance.new("Frame")
	inner.Name = "Inner"
	inner.Position = UDim2.fromOffset(19, 22)
	inner.Size = UDim2.new(1, -34, 1, -42)
	inner.BackgroundColor3 = Theme.Ink
	inner.BorderSizePixel = 0
	inner.Parent = panel
	local title = Theme.label(inner, "Espólio", UDim2.new(1, -50, 0, 24), UDim2.fromOffset(12, 5), 20)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = Theme.Gold
	local close = Theme.button(inner, "CloseLoot", "×", UDim2.fromOffset(29, 25), UDim2.new(1, -35, 0, 5))
	close.Activated:Connect(function()
		self:_cancel()
	end)

	local hint = Instance.new("TextLabel")
	hint.Name = "Hint"
	hint.AnchorPoint = Vector2.new(0.5, 1)
	hint.Position = UDim2.new(0.5, 0, 1, -7)
	hint.Size = UDim2.new(1, -16, 0, 16)
	hint.BackgroundTransparency = 1
	hint.Font = Theme.Font
	hint.Text = "scroll: navegar  -  clique: pegar"
	hint.TextColor3 = Color3.fromRGB(238, 226, 196)
	hint.TextScaled = true
	hint.Parent = inner

	local grid = Instance.new("Frame")
	grid.Name = "Grid"
	grid.Position = UDim2.fromOffset(padding - 3, padding + 24)
	grid.Size = UDim2.fromOffset(gridSize, gridSize)
	grid.BackgroundTransparency = 1
	grid.Parent = inner

	for index = 1, 9 do
		local col = (index - 1) % 3
		local row = math.floor((index - 1) / 3)
		local slot = Instance.new("Frame")
		slot.Name = ("Loot%d"):format(index)
		slot.Position = UDim2.fromOffset(col * (slotSize + gap), row * (slotSize + gap))
		slot.Size = UDim2.fromOffset(slotSize, slotSize)
		slot.BackgroundTransparency = 1
		slot.ClipsDescendants = true
		slot.Parent = grid

		local plate = Instance.new("ImageLabel")
		plate.Name = "Plate"
		plate.Size = UDim2.fromScale(1, 1)
		plate.BackgroundTransparency = 1
		Theme.useArt(plate, "Quick" .. ((index - 1) % 4 + 1))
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

		local selected = Instance.new("UIStroke")
		selected.Name = "Selected"
		selected.Color = Color3.fromRGB(255, 226, 130)
		selected.Thickness = 3
		selected.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		selected.Enabled = false
		selected.Parent = plate

		local button = Instance.new("TextButton")
		button.Name = "Click"
		button.Size = UDim2.fromScale(1, 1)
		button.BackgroundTransparency = 1
		button.Text = ""
		button.AutoButtonColor = false
		button.Selectable = true
		button.Parent = slot
		button.Activated:Connect(function()
			self:_click(index)
		end)

		self.Slots[index] = { Frame = slot, Plate = plate, Icon = icon, Selected = selected, Button = button }
	end

	-- escala o menu conforme a tela (celular, 3:4, monitor grande)
	local uiScale = Instance.new("UIScale")
	uiScale.Parent = gui
	local function updateScale()
		local camera = workspace.CurrentCamera
		local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
		uiScale.Scale = math.clamp(math.min(viewport.X / 1280, viewport.Y / 720), 0.55, 1.35)
	end
	updateScale()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	end

	gui.Parent = self.Player:WaitForChild("PlayerGui")
	self.Gui = gui
	self.Panel = panel

	UserInputService.InputChanged:Connect(function(input)
		if not self.IsOpen then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			self:_select(self.Selection + (input.Position.Z > 0 and 1 or -1))
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if not self.IsOpen or processed then
			return
		end
		local key = input.KeyCode
		if key == Enum.KeyCode.W or key == Enum.KeyCode.A then
			self:_select(self.Selection - 1)
		elseif key == Enum.KeyCode.S or key == Enum.KeyCode.D then
			self:_select(self.Selection + 1)
		elseif key == Enum.KeyCode.Escape or key == Enum.KeyCode.ButtonB then
			self:_cancel()
		end
	end)

	-- seleção nativa (setas / D-pad / A do controle) mantém o aro no slot certo
	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
		if not self.IsOpen then
			return
		end
		local selected = GuiService.SelectedObject
		for index, slot in ipairs(self.Slots) do
			if selected == slot.Button then
				self:_highlight(index)
			end
		end
	end)
end

function LootMenu:_highlight(index)
	self.Selection = index
	for i, slot in ipairs(self.Slots) do
		slot.Selected.Enabled = i == index
	end
end

function LootMenu:_select(index)
	self:_highlight(((index - 1) % 9) + 1)
	if self.Gui.Enabled then
		pcall(function()
			GuiService.SelectedObject = self.Slots[self.Selection].Button
		end)
	end
end

function LootMenu:_click(index)
	local key = self.Contents[index]
	if key then
		self:_choose(key)
	else
		self:_select(index)
	end
end

function LootMenu:_choose(key)
	local callback = self.OnChoose
	self.OnChoose = nil
	self:Close()
	if callback then
		callback(key)
	end
end

function LootMenu:_cancel()
	local callback = self.OnChoose
	self.OnChoose = nil
	self:Close()
	if callback then
		callback(nil)
	end
end

function LootMenu:Open(contents, onChoose)
	self.Contents = contents or {}
	self.OnChoose = onChoose
	self.IsOpen = true
	self.Gui.Enabled = true

	for index = 1, 9 do
		local slot = self.Slots[index]
		local key = self.Contents[index]
		local def = key and self.Items.Defs[key]
		if key == "StarterSword" then
			Theme.useArt(slot.Icon, "SwordItem")
		else
			slot.Icon.Image = def and def.Icon or ""
		end
		slot.Icon.ImageTransparency = def and 0 or 1
	end

	GuiService.GuiNavigationEnabled = true
	self:_select(1)

	self.Panel.Position = UDim2.fromScale(0.5, 0.56)
	TweenService:Create(self.Panel, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.fromScale(0.5, 0.5),
	}):Play()
end

function LootMenu:Close()
	if not self.IsOpen then
		return
	end
	self.IsOpen = false
	GuiService.GuiNavigationEnabled = false
	GuiService.SelectedObject = nil

	TweenService:Create(self.Panel, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Position = UDim2.fromScale(0.5, 0.4),
	}):Play()
	task.delay(0.15, function()
		if not self.IsOpen then
			self.Gui.Enabled = false
		end
	end)
end

return LootMenu

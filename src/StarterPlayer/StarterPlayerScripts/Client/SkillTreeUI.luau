--[[
	SkillTreeUI - painel da arvore de habilidades.
	Abre com Tab / Select. Navega com WASD, setas, D-pad ou mouse; desbloqueia com
	Enter, A ou clique. O servidor valida tudo (pontos e prerequisitos).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")

local SkillTreeConfig = require(ReplicatedStorage.Shared.SkillTreeConfig)

local Theme = require(script.Parent.HudTheme)
local SKILL_ART = {
	Furia = "Sword",
	Lamina = "Sword",
	Mestre = "Sword",
	Vigor = "Shield",
	Guardiao = "Shield",
	Vitalidade = "Shield",
	Folego = "Flask",
	Reflexo = "Flask",
	Vampiro = "Flame",
}

local SkillTreeUI = {}
SkillTreeUI.__index = SkillTreeUI

local NODE_W, NODE_H = 112, 100
local COL_SPACING, ROW_SPACING = 168, 124
local ORIGIN = Vector2.new(40, 78)
local CLICK_SOUND = "rbxassetid://135162567109750"

local function playSound(pitch, volume)
	local sound = Instance.new("Sound")
	sound.SoundId = CLICK_SOUND
	sound.PlaybackSpeed = pitch
	sound.Volume = volume or 0.4
	sound.Parent = SoundService
	sound:Play()
	task.delay(2, function()
		if sound.Parent then
			sound:Destroy()
		end
	end)
end

local function lineBetween(parent, a, b)
	local delta = b - a
	local length = delta.Magnitude
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
	frame.Size = UDim2.fromOffset(length, 4)
	frame.Rotation = math.deg(math.atan2(delta.Y, delta.X))
	frame.BackgroundColor3 = Color3.fromRGB(86, 68, 50)
	frame.BorderSizePixel = 0
	frame.ZIndex = 1
	frame.Parent = parent
	return frame
end

function SkillTreeUI.new(inputContext)
	local player = Players.LocalPlayer
	local self = setmetatable({
		Player = player,
		InputContext = inputContext,
		Open = false,
		Buttons = {},
		SelectedButton = nil,
		Order = {},
	}, SkillTreeUI)

	local playerGui = player:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "SkillTree"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 8
	gui.Enabled = false

	local dim = Instance.new("Frame")
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 0.45
	dim.BorderSizePixel = 0
	dim.Parent = gui

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(560, 470)
	panel.BackgroundColor3 = Color3.fromRGB(24, 20, 28)
	panel.BorderSizePixel = 4
	panel.BorderColor3 = Color3.fromRGB(90, 74, 56)
	panel.Parent = gui
	panel.BackgroundColor3 = Theme.Panel
	panel.BorderSizePixel = 0
	Theme.trim(panel, true)
	local close = Theme.button(panel, "CloseSkills", "×", UDim2.fromOffset(30, 26), UDim2.new(1, -39, 0, 12))
	close.Activated:Connect(function()
		self:SetOpen(false)
	end)

	local title = Instance.new("TextLabel")
	title.Position = UDim2.fromOffset(20, 12)
	title.Size = UDim2.new(1, -40, 0, 30)
	title.BackgroundTransparency = 1
	title.Font = Theme.Font
	title.TextSize = 26
	title.TextColor3 = Theme.Gold
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "Árvore de habilidades"
	title.Parent = panel

	local points = Instance.new("TextLabel")
	points.AnchorPoint = Vector2.new(1, 0)
	points.Position = UDim2.new(1, -48, 0, 16)
	points.Size = UDim2.fromOffset(200, 22)
	points.BackgroundTransparency = 1
	points.Font = Theme.Font
	points.TextSize = 18
	points.TextColor3 = Color3.fromRGB(200, 230, 190)
	points.TextXAlignment = Enum.TextXAlignment.Right
	points.Text = "Pontos: 0"
	points.Parent = panel

	local board = Instance.new("Frame")
	board.Position = UDim2.fromOffset(0, 44)
	board.Size = UDim2.new(1, 0, 1, -88)
	board.BackgroundTransparency = 1
	board.Parent = panel
	self.Board = board

	local hint = Instance.new("TextLabel")
	hint.AnchorPoint = Vector2.new(0, 1)
	hint.Position = UDim2.new(0, 20, 1, -10)
	hint.Size = UDim2.new(1, -40, 0, 20)
	hint.BackgroundTransparency = 1
	hint.Font = Enum.Font.Arcade
	hint.TextSize = 13
	hint.TextColor3 = Color3.fromRGB(160, 155, 165)
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.Text = "Tab / Select: fechar   -   WASD / D-pad: navegar   -   Enter / A: desbloquear"
	hint.Parent = panel

	self.Gui = gui
	self.PointsLabel = points

	local function nodeCenter(node)
		return ORIGIN + Vector2.new((node.X - 1) * COL_SPACING + NODE_W / 2, (node.Y - 1) * ROW_SPACING + NODE_H / 2)
	end

	-- linhas de prerequisito primeiro (ficam atras dos botoes)
	for _, node in ipairs(SkillTreeConfig.Nodes) do
		if node.Requires then
			local parentNode = SkillTreeConfig.GetNode(node.Requires)
			if parentNode then
				lineBetween(board, nodeCenter(parentNode), nodeCenter(node))
			end
		end
	end

	for _, node in ipairs(SkillTreeConfig.Nodes) do
		local button = Instance.new("TextButton")
		button.Name = node.Id
		button.Position = UDim2.fromOffset(ORIGIN.X + (node.X - 1) * COL_SPACING, ORIGIN.Y + (node.Y - 1) * ROW_SPACING)
		button.Size = UDim2.fromOffset(NODE_W, NODE_H)
		button.BackgroundColor3 = Color3.fromRGB(30, 26, 34)
		button.BorderSizePixel = 3
		button.BorderColor3 = Color3.fromRGB(60, 54, 66)
		button.Font = Enum.Font.Arcade
		button.TextSize = 15
		button.TextColor3 = Color3.new(1, 1, 1)
		button.Text = node.Name
		button.TextYAlignment = Enum.TextYAlignment.Top
		button.TextWrapped = true
		button.ZIndex = 2
		button.Selectable = true
		button.Parent = board
		local icon = Theme.art(button, SKILL_ART[node.Id], UDim2.fromOffset(30, 32), UDim2.fromOffset(5, 28))
		icon.ZIndex = button.ZIndex + 1

		local description = Instance.new("TextLabel")
		description.Position = UDim2.fromOffset(38, 28)
		description.Size = UDim2.new(1, -40, 1, -43)
		description.BackgroundTransparency = 1
		description.Font = Enum.Font.Arcade
		description.TextSize = 11
		description.TextWrapped = true
		description.TextColor3 = Color3.fromRGB(190, 185, 195)
		description.Text = node.Description
		description.ZIndex = 3
		description.Parent = button

		local cost = Instance.new("TextLabel")
		cost.AnchorPoint = Vector2.new(1, 1)
		cost.Position = UDim2.new(1, -4, 1, -4)
		cost.Size = UDim2.fromOffset(40, 14)
		cost.BackgroundTransparency = 1
		cost.Font = Enum.Font.Arcade
		cost.TextSize = 11
		cost.TextColor3 = Color3.fromRGB(230, 200, 120)
		cost.TextXAlignment = Enum.TextXAlignment.Right
		cost.Text = node.Cost .. " pt"
		cost.ZIndex = 3
		cost.Parent = button

		self.Buttons[node.Id] = button
		table.insert(self.Order, node.Id)

		button.Activated:Connect(function()
			self:_activate(node.Id)
		end)
	end

	-- escala o painel conforme a tela (celular, 3:4, monitor grande)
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

	gui.Parent = playerGui

	player:GetAttributeChangedSignal("SkillPoints"):Connect(function()
		if self.Open then
			self:_refresh()
		end
	end)
	for _, node in ipairs(SkillTreeConfig.Nodes) do
		player:GetAttributeChangedSignal("Skill_" .. node.Id):Connect(function()
			if self.Open then
				self:_refresh()
			end
		end)
	end

	return self
end

function SkillTreeUI:_refresh()
	local points = self.Player:GetAttribute("SkillPoints") or 0
	self.PointsLabel.Text = "Pontos: " .. points
	for id, button in pairs(self.Buttons) do
		local node = SkillTreeConfig.GetNode(id)
		local unlocked = self.Player:GetAttribute("Skill_" .. id) == true
		local requiresMet = not node.Requires or self.Player:GetAttribute("Skill_" .. node.Requires) == true
		local available = (not unlocked) and requiresMet and points >= node.Cost
		if unlocked then
			button.BackgroundColor3 = Color3.fromRGB(44, 70, 50)
			button.BorderColor3 = Color3.fromRGB(120, 220, 140)
		elseif available then
			button.BackgroundColor3 = Color3.fromRGB(48, 40, 56)
			button.BorderColor3 = node.Color
		else
			button.BackgroundColor3 = Color3.fromRGB(28, 24, 32)
			button.BorderColor3 = Color3.fromRGB(56, 50, 62)
		end
		button.TextColor3 = (unlocked or available) and Color3.new(1, 1, 1) or Color3.fromRGB(140, 135, 145)
	end
end

function SkillTreeUI:_activate(id)
	local node = SkillTreeConfig.GetNode(id)
	local unlocked = self.Player:GetAttribute("Skill_" .. id) == true
	local requiresMet = not node.Requires or self.Player:GetAttribute("Skill_" .. node.Requires) == true
	local points = self.Player:GetAttribute("SkillPoints") or 0
	if unlocked or not requiresMet or points < node.Cost then
		playSound(0.7, 0.25)
		return
	end
	playSound(1.8, 0.4)
	local remotes = ReplicatedStorage.Combat.Remotes
	remotes.UnlockSkill:FireServer(id)
end

function SkillTreeUI:_selectNeighbor(dx, dy)
	local selected = GuiService.SelectedObject
	local current = selected and self.Buttons[selected.Name] == selected and selected.Name or self.Order[1]
	local currentNode = SkillTreeConfig.GetNode(current)
	local bestId, bestScore = nil, math.huge
	for _, id in ipairs(self.Order) do
		local node = SkillTreeConfig.GetNode(id)
		local vx, vy = node.X - currentNode.X, node.Y - currentNode.Y
		local forward = vx * dx + vy * dy
		if forward > 0 then
			local score = forward * 2 + math.abs(vx * dy - vy * dx) + (node.Y ~= currentNode.Y and 0.1 or 0)
			if score < bestScore then
				bestScore = score
				bestId = id
			end
		end
	end
	if bestId then
		self.SelectedButton = self.Buttons[bestId]
		GuiService.SelectedObject = self.SelectedButton
	end
end

function SkillTreeUI:SetOpen(open)
	if self.Open == open then
		return
	end
	self.Open = open
	self.Gui.Enabled = open
	self.InputContext.Enabled = not open
	-- navegação por gamepad/teclado só existe enquanto a árvore está aberta
	GuiService.GuiNavigationEnabled = open
	if open then
		self:_refresh()
		if not self.SelectedButton then
			self.SelectedButton = self.Buttons[self.Order[1]]
		end
		GuiService.SelectedObject = self.SelectedButton
		playSound(1.2, 0.3)
	else
		GuiService.SelectedObject = nil
		self.InputContext.Enabled = true
		playSound(0.9, 0.25)
	end
end

function SkillTreeUI:Toggle()
	local loot = self.Gui.Parent:FindFirstChild("LootMenu")
	if self.Open or not loot or not loot.Enabled then
		self:SetOpen(not self.Open)
	end
end

-- O botão selecionado recebe a confirmação do gamepad pelo evento Activated.
function SkillTreeUI:BindInputs()
	UserInputService.InputBegan:Connect(function(input, processed)
		local key = input.KeyCode
		if key == Enum.KeyCode.Tab or key == Enum.KeyCode.ButtonSelect or key == Enum.KeyCode.ButtonStart then
			if not processed or key == Enum.KeyCode.Tab then
				self:Toggle()
			end
			return
		end
		if not self.Open then
			return
		end
		if key == Enum.KeyCode.Escape or key == Enum.KeyCode.ButtonB then
			self:SetOpen(false)
		elseif not processed then
			if key == Enum.KeyCode.W or key == Enum.KeyCode.Up then
				self:_selectNeighbor(0, -1)
			elseif key == Enum.KeyCode.S or key == Enum.KeyCode.Down then
				self:_selectNeighbor(0, 1)
			elseif key == Enum.KeyCode.A or key == Enum.KeyCode.Left then
				self:_selectNeighbor(-1, 0)
			elseif key == Enum.KeyCode.D or key == Enum.KeyCode.Right then
				self:_selectNeighbor(1, 0)
			elseif key == Enum.KeyCode.Return or key == Enum.KeyCode.E then
				local selected = GuiService.SelectedObject
				if selected and self.Buttons[selected.Name] == selected then
					self:_activate(selected.Name)
				end
			end
		end
	end)
end

return SkillTreeUI

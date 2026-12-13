--[[
	HelpOverlay - painel de controles (teclado e mouse, controle e toque).

	Abre/fecha com H, com Y no controle ou com o botao "?" no celular.
	Fecha tambem com Esc ou B. Fica so no cliente, sem tocar no InputContext do jogo.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local CREAM = Color3.fromRGB(238, 226, 196)
local GOLD = Color3.fromRGB(230, 200, 120)
local MUTED = Color3.fromRGB(170, 165, 175)
local PANEL = Color3.fromRGB(24, 20, 28)
local BORDER = Color3.fromRGB(90, 74, 56)

local gui = Instance.new("ScreenGui")
gui.Name = "HelpOverlay"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 9
gui.Enabled = false

local backdrop = Instance.new("Frame")
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
backdrop.BackgroundTransparency = 0.45
backdrop.BorderSizePixel = 0
backdrop.Parent = gui

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(580, 400)
panel.BackgroundColor3 = PANEL
panel.BorderSizePixel = 4
panel.BorderColor3 = BORDER
panel.Parent = gui

local title = Instance.new("TextLabel")
title.Position = UDim2.fromOffset(20, 12)
title.Size = UDim2.new(1, -40, 0, 30)
title.BackgroundTransparency = 1
title.Font = Enum.Font.Arcade
title.TextSize = 24
title.TextColor3 = GOLD
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "CONTROLES"
title.Parent = panel

local footer = Instance.new("TextLabel")
footer.AnchorPoint = Vector2.new(0, 1)
footer.Position = UDim2.new(0, 20, 1, -8)
footer.Size = UDim2.new(1, -40, 0, 18)
footer.BackgroundTransparency = 1
footer.Font = Enum.Font.Arcade
footer.TextSize = 13
footer.TextColor3 = MUTED
footer.TextXAlignment = Enum.TextXAlignment.Left
footer.Text = "H / Y / ? abre e fecha   -   Esc / B fecha"
footer.Parent = panel

-- Tres colunas de texto corrido: menos codigo, mesma informacao.
local columns = {
	{
		Heading = "TECLADO E MOUSE",
		Lines = {
			"WASD  mover",
			"Shift  correr",
			"Espaco  rolar",
			"J / clique  ataque leve",
			"K / clique direito  pesado",
			"F  parry",
			"Q  bloquear",
			"E  interagir / vasculhar",
			"1  sacar / guardar espada",
			"Tab  habilidades",
			"H  ajuda",
		},
	},
	{
		Heading = "CONTROLE",
		Lines = {
			"Analógico  mover",
			"A  rolar",
			"R1  ataque leve",
			"R2  ataque pesado",
			"L1  parry",
			"L2  bloquear",
			"Select / Start  habilidades",
			"Y  ajuda",
			"",
			"B  fechar paineis",
		},
	},
	{
		Heading = "TOQUE",
		Lines = {
			"Botoes da HUD na tela",
			"?  abre esta ajuda",
			"",
			"Dica: os aneis no",
			"chao avisam o",
			"ataque dos inimigos",
			"antes de acertar.",
			"",
			"Parry no tempo certo",
			"abre o riposte.",
		},
	},
}

for index, column in ipairs(columns) do
	local x = 20 + (index - 1) * 185
	local heading = Instance.new("TextLabel")
	heading.Position = UDim2.fromOffset(x, 56)
	heading.Size = UDim2.fromOffset(170, 20)
	heading.BackgroundTransparency = 1
	heading.Font = Enum.Font.Arcade
	heading.TextSize = 15
	heading.TextColor3 = GOLD
	heading.TextXAlignment = Enum.TextXAlignment.Left
	heading.Text = column.Heading
	heading.Parent = panel

	local body = Instance.new("TextLabel")
	body.Position = UDim2.fromOffset(x, 80)
	body.Size = UDim2.new(0, 170, 1, -120)
	body.BackgroundTransparency = 1
	body.Font = Enum.Font.Arcade
	body.TextSize = 13
	body.TextWrapped = true
	body.TextYAlignment = Enum.TextYAlignment.Top
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextColor3 = CREAM
	body.Text = table.concat(column.Lines, "\n")
	body.Parent = panel
end

-- escala conforme a tela (celular, 3:4, monitor grande)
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

local function setOpen(open)
	if gui.Enabled == open then
		return
	end
	gui.Enabled = open
	if open then
		panel.Position = UDim2.fromScale(0.5, 0.54)
		TweenService:Create(panel, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(0.5, 0.5),
		}):Play()
	end
end

if UserInputService.TouchEnabled then
	local button = Instance.new("TextButton")
	button.Name = "HelpButton"
	button.AnchorPoint = Vector2.new(1, 0)
	button.Position = UDim2.new(1, -20, 0, 60)
	button.Size = UDim2.fromOffset(44, 44)
	button.BackgroundColor3 = Color3.fromRGB(30, 24, 32)
	button.BackgroundTransparency = 0.25
	button.BorderSizePixel = 2
	button.BorderColor3 = GOLD
	button.Font = Enum.Font.Arcade
	button.TextSize = 22
	button.TextColor3 = GOLD
	button.Text = "?"

	-- o botao precisa existir mesmo com o painel fechado: ele vive num gui separado
	local buttonGui = Instance.new("ScreenGui")
	buttonGui.Name = "HelpButton"
	buttonGui.ResetOnSpawn = false
	buttonGui.IgnoreGuiInset = true
	buttonGui.DisplayOrder = 9
	button.Parent = buttonGui
	buttonGui.Parent = playerGui
	button.Activated:Connect(function()
		setOpen(not gui.Enabled)
	end)
end

UserInputService.InputBegan:Connect(function(input)
	local key = input.KeyCode
	if key == Enum.KeyCode.H or key == Enum.KeyCode.ButtonY then
		setOpen(not gui.Enabled)
	elseif gui.Enabled and (key == Enum.KeyCode.Escape or key == Enum.KeyCode.ButtonB) then
		setOpen(false)
	end
end)

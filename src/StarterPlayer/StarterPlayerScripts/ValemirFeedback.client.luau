--[[
	ValemirFeedback - mostra pista visual de 5s quando ValemirHintId mudar.
	Compatível com touch, estilo pixel do jogo, sem bloquear cliques.
]]

local Players = game:GetService("Players")

local player = Players.LocalPlayer

-- Cores do tema do HUD (do HudTheme.luau)
local Ink = Color3.fromRGB(15, 16, 15)
local Panel = Color3.fromRGB(27, 29, 27)
local Text = Color3.fromRGB(243, 226, 194)

-- Fonte pixel estilo jogo
local FONT = Enum.Font.Garamond

-- Configurações
local DISPLAY_TIME = 5
local HINT_ID_ATTR = "ValemirHintId"
local HINT_TEXT_ATTR = "ValemirHint"
local COMPLETED_ATTR = "ValemirCompleted"
local TOTAL_COMPLETED = 6
local MAX_HINT_LENGTH = 130

-- Criar GUI
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ValemirFeedback"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = player:WaitForChild("PlayerGui")

-- Painel centralizado com AnchorPoint e UISizeConstraint
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.new(0.9, 0, 0, 88)
panel.Position = UDim2.new(0.5, 0, 0, 60)
panel.BackgroundColor3 = Panel
panel.BorderSizePixel = 0
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Active = false -- Não bloqueia cliques
panel.Selectable = false
-- UISizeConstraint para limitar largura máxima
local sizeConstraint = Instance.new("UISizeConstraint")
sizeConstraint.MaxSize = Vector2.new(500, math.huge)
sizeConstraint.Parent = panel
panel.Visible = false -- OCULTO INICIALMENTE
panel.Parent = screenGui

-- Borda pixel
local border = Instance.new("Frame")
border.Name = "Border"
border.Size = UDim2.fromScale(1, 1)
border.Position = UDim2.new(0, 0, 0, 0)
border.BackgroundColor3 = Ink
border.BorderSizePixel = 0
border.Parent = panel

local content = Instance.new("Frame")
content.Name = "Content"
content.Size = UDim2.new(1, -4, 1, -4)
content.Position = UDim2.fromOffset(2, 2)
content.BackgroundColor3 = Panel
content.BorderSizePixel = 0
content.Parent = panel

-- Texto da pista (único, não sobreposto)
local hintLabel = Instance.new("TextLabel")
hintLabel.Name = "Hint"
hintLabel.Size = UDim2.new(1, -12, 1, -22)
hintLabel.Position = UDim2.fromOffset(6, 3)
hintLabel.BackgroundTransparency = 1
hintLabel.Font = FONT
hintLabel.TextSize = 14
hintLabel.TextColor3 = Text
hintLabel.TextStrokeTransparency = 0.7
hintLabel.TextXAlignment = Enum.TextXAlignment.Center
hintLabel.TextYAlignment = Enum.TextYAlignment.Center
hintLabel.TextWrapped = true
hintLabel.Selectable = false
hintLabel.Parent = content

-- Texto de progresso (abaixo da pista, espaço de 22 reservado)
local progressLabel = Instance.new("TextLabel")
progressLabel.Name = "Progress"
progressLabel.Size = UDim2.new(1, -12, 0, 16)
progressLabel.Position = UDim2.new(0, 6, 1, -16)
progressLabel.BackgroundTransparency = 1
progressLabel.Font = FONT
progressLabel.TextSize = 12
progressLabel.TextColor3 = Text
progressLabel.TextStrokeTransparency = 0.7
progressLabel.TextXAlignment = Enum.TextXAlignment.Center
progressLabel.Selectable = false
progressLabel.Visible = false
progressLabel.Parent = panel

-- Contador de exibição ativo
local activeCount = 0

-- Função para obter progresso
local function getProgress()
	local completed = player:GetAttribute(COMPLETED_ATTR) or 0
	return string.format("%d/%d", completed, TOTAL_COMPLETED)
end

-- Função para truncar texto a 130 caracteres (suporte UTF8)
local function truncateText(text)
	if #text <= MAX_HINT_LENGTH then
		return text
	end
	return text:sub(1, MAX_HINT_LENGTH - 3) .. "..."
end

-- Função para mostrar pista - usa task.defer para ler texto
local function showHint(text)
	if not text or text == "" then
		return
	end

	-- Incrementar contador para esta exibição
	activeCount = activeCount + 1
	local currentCount = activeCount

	-- Atualizar texto
	local truncatedText = truncateText(text)
	hintLabel.Text = truncatedText
	progressLabel.Text = "(" .. getProgress() .. ")"
	progressLabel.Visible = true

	-- Mostrar painel sem tweens
	panel.Visible = true

	-- Timer para esconder - só se ainda for a última exibição
	task.delay(DISPLAY_TIME, function()
		-- Verifica se esta ainda é a exibição mais recente
		if currentCount == activeCount then
			panel.Visible = false
			hintLabel.Text = ""
			progressLabel.Visible = false
		end
	end)
end

-- Monitorar mudanças no atributo - listener somente em HintId
local function onHintChanged()
	local hintText = player:GetAttribute(HINT_TEXT_ATTR)

	if hintText and hintText ~= "" then
		showHint(hintText)
	end
end

-- Conectar sinalizador de mudança APENAS em HintId
player:GetAttributeChangedSignal(HINT_ID_ATTR):Connect(function()
	onHintChanged()
end)

-- Também monitorar mudanças no texto da pista
player:GetAttributeChangedSignal(HINT_TEXT_ATTR):Connect(onHintChanged)

-- Inicializar visibilidade
panel.Visible = false

-- Exportar função de teste
return {
	showHint = showHint,
	getProgress = getProgress,
}

--[[
	WorldMapView - Mapa interativo das 6 ilhas de Valemir
	Baseado no atlas oficial carregado de Workspace.Valemir.AtlasJSON
	35 locais + rotas implementadas
	Coordenadas: X=(x-650)*24, Z=(y-510)*24
]]

local WorldMapView = {}

local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local player = Players.LocalPlayer

local ATLAS_WIDTH = 1536
local ATLAS_HEIGHT = 1024
local STUD_PER_PIXEL = 24
local ATLAS_ORIGIN_X = 650
local ATLAS_ORIGIN_Y = 510

-- Converter coordenadas do atlas para mundo
local function atlasToWorld(x, y)
	return (x - ATLAS_ORIGIN_X) * STUD_PER_PIXEL, 1, (y - ATLAS_ORIGIN_Y) * STUD_PER_PIXEL
end

-- Desenhar poligono fechado
local function drawPolygon(canvas, points, color)
	if #points < 2 then
		return
	end

	for i = 1, #points do
		local p1 = points[i]
		local p2 = points[(i % #points) + 1]

		local x1, y1 = p1[1], p1[2]
		local x2, y2 = p2[1], p2[2]

		local dx = x2 - x1
		local dy = y2 - y1
		local length = math.sqrt(dx * dx + dy * dy)

		if length > 0 then
			local line = Instance.new("Frame")
			line.BackgroundColor3 = color
			line.BackgroundTransparency = 0.3
			line.BorderSizePixel = 0

			line.AnchorPoint = Vector2.new(0.5, 0.5)
			line.Rotation = math.deg(math.atan2(dy, dx))
			line.ZIndex = 1
			line.Parent = canvas
		end
	end
end

-- Carregar atlas do servidor
local function loadAtlas()
	while true do
		local valemir = workspace:FindFirstChild("Valemir")
		if valemir then
			local atlasJSON = valemir:FindFirstChild("AtlasJSON")
			if atlasJSON and atlasJSON:IsA("StringValue") then
				local success, result = pcall(function()
					return HttpService:JSONDecode(atlasJSON.Value)
				end)
				if success and result then
					return result
				end
			end
		end
		task.wait(0.5)
	end
end

-- Criar mapa interativo
function WorldMapView.CreateMapView(parent, atlasData)
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "WorldMapView"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = parent

	-- Botao de abrir/fechar no canto superior direito
	local toggleButton = Instance.new("TextButton")
	toggleButton.Name = "MapToggle"
	toggleButton.Size = UDim2.fromOffset(100, 32)
	toggleButton.Position = UDim2.new(1, -110, 0, 10)
	toggleButton.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
	toggleButton.Text = "Mapa"
	toggleButton.TextColor3 = Color3.new(1, 1, 1)
	toggleButton.Font = Enum.Font.SourceSans
	toggleButton.TextSize = 14
	toggleButton.Parent = screenGui

	local mapFrame = Instance.new("Frame")
	mapFrame.Name = "MapFrame"
	mapFrame.Size = UDim2.new(0.9, 0, 0.8, 0)
	mapFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
	mapFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	mapFrame.BorderSizePixel = 2
	mapFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	mapFrame.Parent = screenGui
	mapFrame.Visible = false

	-- AspectRatioConstraint para manter proporcao 1.5
	local aspectConstraint = Instance.new("UIAspectRatioConstraint")
	aspectConstraint.AspectRatio = 1.5
	aspectConstraint.Parent = mapFrame

	-- Canvas centralizado
	local canvas = Instance.new("Frame")
	canvas.Name = "MapCanvas"
	canvas.Size = UDim2.new(1, 0, 1, 0)
	canvas.Position = UDim2.fromScale(0.5, 0.5)
	canvas.BackgroundTransparency = 1
	canvas.AnchorPoint = Vector2.new(0.5, 0.5)
	canvas.ZIndex = 2
	canvas.Parent = mapFrame

	-- Contador de locais
	local locationCount = 0

	-- Desenhar ilhas
	for _, island in ipairs(atlasData.islands) do
		local biome = island.biome or "Plains"
		local color
		if biome == "Plains" then
			color = Color3.fromRGB(120, 180, 120)
		elseif biome == "TemperateForest" then
			color = Color3.fromRGB(60, 120, 80)
		elseif biome == "Tundra" then
			color = Color3.fromRGB(180, 200, 220)
		elseif biome == "SnowyMountains" then
			color = Color3.fromRGB(200, 220, 240)
		elseif biome == "CorruptedForest" then
			color = Color3.fromRGB(100, 80, 100)
		elseif biome == "DenseForest" then
			color = Color3.fromRGB(50, 100, 60)
		elseif biome == "Swamp" then
			color = Color3.fromRGB(80, 120, 80)
		elseif biome == "AridCanyons" then
			color = Color3.fromRGB(200, 140, 100)
		elseif biome == "Desert" then
			color = Color3.fromRGB(220, 180, 120)
		elseif biome == "VolcanicLands" then
			color = Color3.fromRGB(180, 60, 40)
		else
			color = Color3.fromRGB(100, 100, 100)
		end

		if island.polygon then
			drawPolygon(canvas, island.polygon, color)
		end
	end

	-- Desenhar rotas
	for _, route in ipairs(atlasData.routes) do
		local fromId = route[1]
		local toId = route[2]

		local fromSite = nil
		local toSite = nil
		for _, site in ipairs(atlasData.sites) do
			if site.id == fromId then
				fromSite = site
			end
			if site.id == toId then
				toSite = site
			end
		end

		if fromSite and toSite then
			local x1, y1 = fromSite.x, fromSite.y
			local x2, y2 = toSite.x, toSite.y

			local dx = x2 - x1
			local dy = y2 - y1
			local length = math.sqrt(dx * dx + dy * dy)

			if length > 0 then
				local line = Instance.new("Frame")
				line.Name = "Route_" .. fromId .. "_" .. toId
				line.Size = UDim2.new(length / ATLAS_WIDTH, 0, 0, 2)
				line.BackgroundColor3 = Color3.fromRGB(180, 150, 100)
				line.BackgroundTransparency = 0.3
				line.BorderSizePixel = 0

				line.AnchorPoint = Vector2.new(0.5, 0.5)
				line.Position = UDim2.fromScale((x1 + x2) / 3072, (y1 + y2) / 2048)
				line.Rotation = math.deg(math.atan2(dy, dx))
				line.ZIndex = 1
				line.Parent = canvas
			end
		end
	end

	-- Desenhar marcadores de locais (TextButton)
	local markersFolder = Instance.new("Folder")
	markersFolder.Name = "Markers"
	markersFolder.Parent = canvas

	local localPlayer = Players.LocalPlayer

	for _, loc in ipairs(atlasData.sites) do
		locationCount = locationCount + 1

		local marker = Instance.new("TextButton")
		marker.Name = loc.id .. "_Marker"
		marker.Size = UDim2.fromOffset(16, 16)
		marker.BackgroundColor3 = loc.safe and Color3.fromRGB(100, 200, 100) or Color3.fromRGB(200, 100, 100)
		marker.BorderSizePixel = 1
		marker.Text = ""
		marker.Font = Enum.Font.SourceSans
		marker.TextSize = 10
		marker.TextColor3 = Color3.new(1, 1, 1)

		-- Posicionar no canvas (proporcionalmente)
		local relX = loc.x / ATLAS_WIDTH
		local relY = loc.y / ATLAS_HEIGHT
		marker.Position = UDim2.fromScale(relX, relY)
		marker.AnchorPoint = Vector2.new(0.5, 0.5)
		marker.ZIndex = 3
		marker.Parent = markersFolder

		-- Verificar se foi descoberto via atributo do LocalPlayer
		local discoveredAttribute = "ValemirDiscovered_" .. loc.id
		local isDiscovered = localPlayer:GetAttribute(discoveredAttribute) or false

		-- Indicador de descoberta
		local checkmark = Instance.new("Frame")
		checkmark.Name = "Checkmark"
		checkmark.Size = UDim2.fromOffset(8, 8)
		checkmark.AnchorPoint = Vector2.new(0.5, 0.5)
		checkmark.Position = UDim2.fromScale(0.5, 0.5)
		checkmark.BackgroundTransparency = isDiscovered and 0 or 1
		checkmark.BackgroundColor3 = Color3.fromRGB(255, 255, 100)
		checkmark.BorderSizePixel = 0
		checkmark.ZIndex = 4
		checkmark.Parent = marker

		-- Tooltip (mostra nome em PT quando toca)
		local tooltip = Instance.new("TextLabel")
		tooltip.Name = "Tooltip"
		tooltip.Size = UDim2.fromOffset(120, 20)
		tooltip.Position = UDim2.fromOffset(10, -10)
		tooltip.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
		tooltip.BorderSizePixel = 1
		tooltip.Text = loc.name
		tooltip.TextColor3 = Color3.new(1, 1, 1)
		tooltip.TextScaled = true
		tooltip.Font = Enum.Font.SourceSans
		tooltip.ZIndex = 10
		tooltip.Parent = mapFrame
		tooltip.Visible = false

		-- Mostrar/ocultar tooltip apos toque
		local tooltipShown = false
		marker.MouseEnter:Connect(function()
			if not tooltipShown then
				tooltip.Visible = true
				tooltipShown = true
				task.delay(2, function()
					tooltip.Visible = false
					tooltipShown = false
				end)
			end
		end)
		marker.MouseLeave:Connect(function()
			tooltip.Visible = false
			tooltipShown = false
		end)

		marker.Activated:Connect(function()
			local selectedEvent = script:FindFirstChild("LocationSelected")
			if selectedEvent and selectedEvent:IsA("BindableEvent") then
				local wx, wy, wz = atlasToWorld(loc.x, loc.y)
				selectedEvent:Fire(loc.id, loc.name, Vector3.new(wx, wy, wz))
			end
		end)
	end

	-- Atalho M para abrir/fechar mapa quando screenGui.Enabled
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.M then
			if screenGui.Enabled then
				mapFrame.Visible = not mapFrame.Visible
			end
		end
	end)

	-- Atualizar posicao do avatar enquanto o mapa esta aberto
	local function updatePlayerMarker()
		local function atualizar()
			if not mapFrame.Visible then
				return
			end
			local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				local x = (root.Position.X/24+650)/1536
				local z = (root.Position.Z/24+510)/1024
				canvas.Position = UDim2.fromScale(x, z)
				-- Ponto branco rotacionado 45 graus com contorno preto, ZIndex 8
				local point = canvas:FindFirstChild("PlayerMarkerPoint")
				if not point then
					point = Instance.new("Frame")
					point.Name = "PlayerMarkerPoint"
					point.Size = UDim2.fromOffset(8, 8)
					point.Position = UDim2.fromScale(0, 0) -- inicial
					point.AnchorPoint = Vector2.new(0.5, 0.5)
					point.BackgroundColor3 = Color3.new(1, 1, 1)
					point.BorderSizePixel = 2
					point.BorderColor3 = Color3.new(0, 0, 0)
					point.Rotation = 45
					point.ZIndex = 8
					point.Parent = canvas
				else
					-- esconder fora dos limites
					point.Visible = false
				end
			end
		end
		spawn(function()
			while mapFrame.Visible do
				atualizar()
				task.wait(0.3)
			end
		end)
	end

	mapFrame:GetPropertyChangedSignal("Visible"):Connect(function()
		if mapFrame.Visible then
			updatePlayerMarker()
		end
	end)

	return screenGui
end

-- Funcao para obter atlas
function WorldMapView.GetAtlas()
	return loadAtlas()
end

-- Funcao para converter coordenadas do atlas para mundo
function WorldMapView.AtlasToWorldPosition(x, y)
	return Vector3.new(atlasToWorld(x, y))
end

-- Funcao para verificar se local esta dentro de uma ilha
function WorldMapView.GetIslandAt(px, py)
	local atlas = loadAtlas()
	for _, island in ipairs(atlas.islands or {}) do
		if island.polygon then
			local inside = false
			local j = #island.polygon
			for i = 1, #island.polygon do
				local xi, yi = island.polygon[i][1], island.polygon[i][2]
				local xj, yj = island.polygon[j][1], island.polygon[j][2]
				if ((yi > py) ~= (yj > py)) and (px < (xj - xi) * (py - yi) / (yj - yi) + xi) then
					inside = not inside
				end
				j = i
			end
			if inside then
				return island
			end
		end
	end
	return nil
end

-- Atualizar locais como descobertos
function WorldMapView.RefreshLocations()
	-- Atualiza marcadores baseados em descobertas
end

return WorldMapView

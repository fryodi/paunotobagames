-- Jornadas curtas nos seis portos. O progresso dura a sessão do jogador.
local Players = game:GetService("Players")
local Generation = require(script.Parent.ValemirGeneration)
local Content = {}

-- As etapas indicam o ponto físico. Uma segunda visita pode fechar o circuito.
local offsets = { { 0, -18 }, { -28, -42 }, { 28, -42 }, { 0, -64 } }
local journeys = {
	valenor = {
		title = "A carta de Cael",
		color = Color3.fromRGB(255, 203, 91),
		points = { "Mesa do escrivão", "Malote rasgado", "Prensa de cera", "Caixa do correio" },
		steps = { { 1, "Ler o pedido" }, { 2, "Recuperar carta" }, { 3, "Selar carta" }, { 4, "Enviar para Cael" } },
	},
	hroldar = {
		title = "O degelo",
		color = Color3.fromRGB(122, 224, 255),
		points = { "Braseiro apagado", "Lenha seca", "Pedra de fogo", "Sino da neblina" },
		steps = {
			{ 1, "Examinar cinzas" },
			{ 3, "Extrair faísca" },
			{ 2, "Juntar gravetos" },
			{ 1, "Acender fogo" },
			{ 4, "Avisar os barcos" },
		},
	},
	sylvaris = {
		title = "A muda de Lunareth",
		color = Color3.fromRGB(151, 230, 106),
		points = { "Viveiro", "Fonte da mata", "Terra fértil", "Carvalho antigo" },
		steps = {
			{ 1, "Ler instruções" },
			{ 4, "Colher semente" },
			{ 3, "Plantar" },
			{ 2, "Buscar água" },
			{ 3, "Regar a muda" },
		},
	},
	vulkaryn = {
		title = "Ferro de Ashen",
		color = Color3.fromRGB(255, 113, 55),
		points = { "Mina de ferro", "Forja de cinzas", "Tanque de têmpera", "Bigorna" },
		steps = { { 1, "Extrair minério" }, { 2, "Fundir ferro" }, { 4, "Forjar elo" }, { 3, "Temperar elo" } },
	},
	serath = {
		title = "A rota de Namar",
		color = Color3.fromRGB(253, 161, 85),
		points = { "Astrolábio", "Obelisco do poente", "Obelisco da aurora", "Carta das dunas" },
		steps = {
			{ 1, "Ajustar ponteiro" },
			{ 3, "Medir a aurora" },
			{ 2, "Medir o poente" },
			{ 4, "Traçar a rota" },
			{ 1, "Conferir o rumo" },
		},
	},
	miramar = {
		title = "A canção das marés",
		color = Color3.fromRGB(64, 238, 196),
		points = { "Partitura molhada", "Concha grave", "Concha aguda", "Concha média" },
		steps = {
			{ 1, "Ler melodia" },
			{ 2, "Tocar grave" },
			{ 4, "Tocar média" },
			{ 3, "Tocar aguda" },
			{ 4, "Tocar média" },
			{ 2, "Tocar grave" },
		},
	},
}

local function hint(player, message)
	player:SetAttribute("ValemirHint", message)
	player:SetAttribute("ValemirHintId", (player:GetAttribute("ValemirHintId") or 0) + 1)
end

local function interact(player, island, index)
	local journey = journeys[island]
	local attribute = "ValemirQuest_" .. island
	local stage = player:GetAttribute(attribute) or 0
	local step = journey.steps[stage + 1]
	if step and step[1] == index then
		stage += 1
		player:SetAttribute(attribute, stage)
		step = journey.steps[stage + 1]
		if not step then
			player:SetAttribute("ValemirCompleted", (player:GetAttribute("ValemirCompleted") or 0) + 1)
		end
	end
	if not step then
		hint(player, string.format("%s • Concluída (%d/6)", journey.title, player:GetAttribute("ValemirCompleted")))
		return
	end
	local target = step[1]
	local dx = offsets[target][1] - offsets[index][1]
	local dz = offsets[target][2] - offsets[index][2]
	local direction = if dz < 0 then "N" elseif dz > 0 then "S" else ""
	direction ..= if dx < 0 then "O" elseif dx > 0 then "L" else ""
	hint(
		player,
		string.format("%d/%d • %s → %s (%s)", stage + 1, #journey.steps, step[2], journey.points[target], direction)
	)
end

local stories = {
	almare = "O sal apagou os selos do correio.",
	valenor = "A coroa nasceu entre dois rios.",
	cael = "A última muralha cedeu ao amanhecer.",
	sao_miguel = "Os sinos soam sob a terra.",
	forte_norte = "A vigia ainda conta fogueiras.",
	aldeia_campo = "Cada família guarda grãos de reserva.",
	abadia = "Os monges copiavam cartas de maré.",
	aldeia_leste = "Da colina se avistava Cael.",
	hroldar = "Os clãs juravam paz sobre o gelo.",
	porto_hroldar = "O sino guia barcos na névoa.",
	gruta_oeste = "A neve engole o som dos passos.",
	gruta_sul = "O gelo pinga até no inverno.",
	gruta_leste = "As tochas projetam duas sombras.",
	sylvaris = "O conselho se reunia nas copas.",
	lunareth = "As mudas crescem à luz da lua.",
	bosque = "A seiva escureceu há três luas.",
	cripta_bosque = "Raízes guardam os túmulos.",
	torre_sylvaris = "Uma flecha avisava cada aldeia.",
	forte_sylvaris = "As raízes sustentam a muralha.",
	porto_sylvaris = "O cais nasceu de um único tronco.",
	vulkaryn = "A guarda usa ferro de Ashen.",
	ashen = "Cinzas cobriram a praça dos ferreiros.",
	fornalha = "O chão conserva o calor dos duelos.",
	porto_vulkaryn = "O vento traz fuligem da forja.",
	gruta_ashen = "O basalto ecoa como metal.",
	vulcao = "A caldeira respira antes da erupção.",
	serath = "Astrônomos traçaram as rotas no céu.",
	namar = "A areia apagou as ruas de Namar.",
	porto_serath = "O âmbar viajava em sacos de linho.",
	oasis = "Caravanas dividem a água ao luar.",
	miramar = "Cada vela leva o brasão de uma casa.",
	forte_miramar = "A vigia mede o tempo pelas ondas.",
	porto_miramar = "Os pilotos memorizam a maré em versos.",
	torre_miramar = "As bandeiras anunciavam tempestades.",
	vila_miramar = "Os teares nunca param na calmaria.",
}

local function activeRoot(player)
	if player.Parent ~= Players or player:GetAttribute("InMenu") then
		return nil
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return character:FindFirstChild("HumanoidRootPart")
	end
	return nil
end

local function connectPrompt(marker, title, action, lastUse, callback)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = title
	prompt.ActionText = action
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = marker
	prompt.Triggered:Connect(function(player)
		local now = os.clock()
		if lastUse[player] and now - lastUse[player] < 0.4 then
			return
		end
		local root = activeRoot(player)
		if
			root
			and prompt.Enabled
			and marker:IsDescendantOf(workspace)
			and (root.Position - marker.Position).Magnitude <= prompt.MaxActivationDistance
		then
			lastUse[player] = now
			callback(player)
		end
	end)
end

local function makePart(folder, name, position, size, material, color)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Material = material
	part.Color = color
	part.Parent = folder
	return part
end

local function addPoint(folder, site, index, floor, lastUse)
	local journey = journeys[site.island]
	local size = Vector3.new(2, index == 1 and 4 or 2, 2)
	local marker = makePart(
		folder,
		site.island .. "_" .. index,
		floor + Vector3.yAxis * (size.Y / 2),
		size,
		Enum.Material.Neon,
		journey.color
	)
	connectPrompt(marker, journey.points[index], index == 1 and journey.title or "Interagir", lastUse, function(player)
		interact(player, site.island, index)
	end)
end

local function discover(player, site)
	local key = "ValemirDiscovered_" .. site.id
	if player:GetAttribute(key) then
		return false
	end
	player:SetAttribute(key, true)
	player:SetAttribute("ValemirDiscoveries", (player:GetAttribute("ValemirDiscoveries") or 0) + 1)
	return true
end

local function readSign(player, site, roads)
	discover(player, site)
	local destination = roads[1]
	for _, other in roads do
		if not player:GetAttribute("ValemirDiscovered_" .. other.id) then
			destination = other
			break
		end
	end
	hint(player, stories[site.id] .. " → " .. destination.name)
end

-- Só consulta o quadrante do personagem. Cada raio de descoberta é inscrito
-- em todos os quadrantes que toca, inclusive a oeste e ao norte da origem.
local gridSize = 512
local function indexSite(grid, site, floor)
	local radius = math.min(site.radius, 96)
	for x = math.floor((floor.X - radius) / gridSize), math.floor((floor.X + radius) / gridSize) do
		grid[x] = grid[x] or {}
		for z = math.floor((floor.Z - radius) / gridSize), math.floor((floor.Z + radius) / gridSize) do
			grid[x][z] = grid[x][z] or {}
			table.insert(grid[x][z], { site = site, position = floor, radius = radius })
		end
	end
end

local function scan(player, grid, total)
	local root = activeRoot(player)
	if not root then
		return
	end
	local position = root.Position
	local column = grid[math.floor(position.X / gridSize)]
	local nearby = column and column[math.floor(position.Z / gridSize)]
	if not nearby then
		return
	end
	for _, entry in nearby do
		local delta = position - entry.position
		if math.abs(delta.Y) <= 12 and delta.Magnitude <= entry.radius and discover(player, entry.site) then
			hint(
				player,
				string.format("%s • %d/%d", entry.site.name, player:GetAttribute("ValemirDiscoveries"), total)
			)
			break
		end
	end
end

local function findFloor(stage, point)
	for _, offset in { Vector3.zero, Vector3.xAxis * 8, -Vector3.xAxis * 8, Vector3.zAxis * 8, -Vector3.zAxis * 8 } do
		local candidate = point + offset
		local hit = workspace:Raycast(candidate + Vector3.yAxis * 128, -Vector3.yAxis * 256, stage.params)
		if hit and hit.Instance.Anchored and hit.Normal.Y > 0.95 and stage:checkFloor(hit.Position) then
			return hit.Position
		end
	end
	return nil
end

function Content.Build(parent, atlas, origin)
	local existing = parent:FindFirstChild("ValemirContent")
	if existing then
		return existing
	end
	local Stage = require(script.Parent.ValemirStage)
	local stage =
		Stage.new(assert(workspace:FindFirstChild("Valemir_Terreno_Inicial_v1"), "Terreno de Valemir ausente"))
	local folder = Instance.new("Folder")
	folder.Name = "ValemirContent"
	local signs = Instance.new("Folder")
	signs.Name = "Placas"
	signs.Parent = folder
	local lastUse = setmetatable({}, { __mode = "k" })
	local grid, roads = {}, {}
	for _, site in atlas.sites do
		roads[site.id] = {}
	end
	for _, edge in atlas.roads do
		table.insert(roads[edge[1]], Generation.sites[edge[2]])
		table.insert(roads[edge[2]], Generation.sites[edge[1]])
	end
	for _, site in atlas.sites do
		local x, z = Generation.world(site.x, site.y)
		local point = Vector3.new(x, Generation.sample(x, z).height, z) + (origin or Stage.AtlasOffset)
		local port = site.kind == "Port"
		local floor = findFloor(stage, point + Vector3.zAxis * (port and 34 or 0))
		if floor then
			indexSite(grid, site, Vector3.new(point.X, floor.Y, point.Z))
			local sign = makePart(
				signs,
				site.id,
				floor + Vector3.yAxis * 3,
				Vector3.new(5, 2, 0.5),
				Enum.Material.WoodPlanks,
				Color3.fromRGB(147, 98, 55)
			)
			makePart(
				sign,
				"Poste",
				floor + Vector3.yAxis * 1.25,
				Vector3.new(0.55, 2.5, 0.45),
				Enum.Material.Wood,
				Color3.fromRGB(91, 62, 45)
			)
			connectPrompt(sign, site.name, "Ler placa", lastUse, function(player)
				readSign(player, site, roads[site.id])
			end)
		else
			warn("Valemir: sem piso livre para a placa de " .. site.name)
		end
		if port then
			for index, offset in offsets do
				local base = findFloor(stage, point + Vector3.new(offset[1], 0, offset[2]))
				if base then
					addPoint(folder, site, index, base, lastUse)
				else
					warn("Valemir: sem piso livre para a etapa " .. index .. " de " .. site.name)
				end
			end
		end
	end
	require(script.Parent.ValemirLandmarks).Build(folder, atlas, stage, origin or Stage.AtlasOffset)
	folder.Parent = parent
	-- A viagem publica a pasta no Workspace após concluir a montagem.
	task.defer(function()
		while folder:IsDescendantOf(workspace) do
			for _, player in Players:GetPlayers() do
				scan(player, grid, #atlas.sites)
			end
			task.wait(0.5)
		end
	end)
	return folder
end

return Content

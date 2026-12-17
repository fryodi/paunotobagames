--[[
	ValemirScenery - arte procedural de 24 balizas no Workspace.Valemir.ValemirContent.
	Parts originais estilo pixel medieval, bases e pequenos detalhes.
	Substitui cubos com LocalTransparencyModifier sem alterar prompts.
	Luz discreta, sem colisões, respeita streaming (cria/descarrega).
	Sem laço por frame.
--]]

local Workspace = game:GetService("Workspace")

-- Configurações de arte
local BASE_WIDTH = 2
local BASE_DEPTH = 2
local BASE_HEIGHT = 3

-- Objetos das jornadas por ilha e índice (1-4)
local OBJECTS = {
	valenor = {
		[1] = "mesa",
		[2] = "malote",
		[3] = "prensa",
		[4] = "caixa",
	},
	hroldar = {
		[1] = "braseiro",
		[2] = "lenha",
		[3] = "pedra",
		[4] = "sino",
	},
	sylvaris = {
		[1] = "viveiro",
		[2] = "fonte",
		[3] = "terra",
		[4] = "carvalho",
	},
	vulkaryn = {
		[1] = "mina",
		[2] = "forja",
		[3] = "tanque",
		[4] = "bigorna",
	},
	serath = {
		[1] = "astrolabio",
		[2] = "obelisco_poente",
		[3] = "obelisco_aurora",
		[4] = "carta_dunas",
	},
	miramar = {
		[1] = "partitura",
		[2] = "concha_grave",
		[3] = "concha_aguda",
		[4] = "concha_media",
	},
}

-- Paletas de cores por tema (16-bit medieval)
local PALETTES = {
	valenor = {
		primary = Color3.fromRGB(101, 67, 33),
		secondary = Color3.fromRGB(194, 155, 90),
		accent = Color3.fromRGB(139, 89, 54),
	},
	hroldar = {
		primary = Color3.fromRGB(55, 60, 58),
		secondary = Color3.fromRGB(187, 173, 137),
		accent = Color3.fromRGB(101, 101, 100),
	},
	sylvaris = {
		primary = Color3.fromRGB(38, 100, 53),
		secondary = Color3.fromRGB(117, 146, 76),
		accent = Color3.fromRGB(85, 113, 63),
	},
	vulkaryn = {
		primary = Color3.fromRGB(77, 51, 38),
		secondary = Color3.fromRGB(116, 79, 62),
		accent = Color3.fromRGB(165, 79, 57),
	},
	serath = {
		primary = Color3.fromRGB(65, 105, 131),
		secondary = Color3.fromRGB(136, 139, 150),
		accent = Color3.fromRGB(188, 162, 117),
	},
	miramar = {
		primary = Color3.fromRGB(25, 115, 103),
		secondary = Color3.fromRGB(128, 160, 148),
		accent = Color3.fromRGB(184, 210, 189),
	},
}

-- Criar base ligada ao chão
local function createBase(position, colors, artFolder)
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Size = Vector3.new(BASE_WIDTH * 3, BASE_HEIGHT, BASE_DEPTH * 3)
	-- Posição: centro + metade da altura para ficar no chão
	local yOffset = BASE_HEIGHT / 2
	base.Position = position + Vector3.new(0, yOffset, 0)
	base.Anchored = true
	base.CanCollide = false
	base.CanTouch = false
	base.CanQuery = false
	base.Material = Enum.Material.SmoothPlastic
	base.Color = colors.primary
	base.LocalTransparencyModifier = 0.3
	base.Parent = artFolder
	return base
end

-- Criar um cubo pequeno (detalhe)
local function createBlock(position, size, colors, artFolder)
	local block = Instance.new("Part")
	block.Name = "Detail"
	block.Size = size
	block.Position = position
	block.Anchored = true
	block.CanCollide = false
	block.CanTouch = false
	block.CanQuery = false
	block.Material = Enum.Material.SmoothPlastic
	block.Color = colors.accent
	block.LocalTransparencyModifier = 0.2
	block.Parent = artFolder
	return block
end

-- Criar objeto Mesa do escrivão (tamanho correto)
local function create_mesa(position, colors, artFolder)
	createBase(position, colors, artFolder)
	-- Pernas (4 blocos pequenos nos cantos, pés no chão)
	createBlock(position + Vector3.new(3, 2, 3), Vector3.new(0.6, 4, 0.6), colors, artFolder)
	createBlock(position + Vector3.new(-3, 2, 3), Vector3.new(0.6, 4, 0.6), colors, artFolder)
	createBlock(position + Vector3.new(3, 2, -3), Vector3.new(0.6, 4, 0.6), colors, artFolder)
	createBlock(position + Vector3.new(-3, 2, -3), Vector3.new(0.6, 4, 0.6), colors, artFolder)
	-- Tampo (na altura correcta ~3.5 studs)
	createBlock(position + Vector3.new(0, 5.5, 0), Vector3.new(6.2, 0.8, 6.2), colors, artFolder)
	-- Prateleira (ajustada para não flutuar)
	createBlock(position + Vector3.new(0, 4.4, 4), Vector3.new(5, 0.5, 0.5), colors, artFolder)
end

-- Funções criadoras para todos os objetos
local OBJECT_FUNCS = {
	mesa = create_mesa,
	malote = function(p, c, f)
		createBase(p, c, f)
		createBlock(p + Vector3.new(0, 2, 0), Vector3.new(1, 2, 0.5), c, f)
		createBlock(p + Vector3.new(0, 3.5, 0), Vector3.new(1.2, 0.5, 0.5), c, f)
		createBlock(p + Vector3.new(0.8, 3.7, 0.2), Vector3.new(0.4, 0.4, 0.4), c, f)
	end,
	prensa = function(p, c, f)
		createBase(p, c, f)
		createBlock(p + Vector3.new(0, 2, 0), Vector3.new(1, 2, 0.5), c, f)
		createBlock(p + Vector3.new(0, 4, 0), Vector3.new(2, 0.5, 2), c, f)
		createBlock(p + Vector3.new(0, 5.5, 3), Vector3.new(0.5, 3, 0.5), c, f)
	end,
	caixa = function(p, c, f)
		createBase(p, c, f)
		createBlock(p + Vector3.new(2, 2, 0), Vector3.new(1, 1, 0.5), c, f)
		createBlock(p + Vector3.new(-2, 2, 0), Vector3.new(1, 1, 0.5), c, f)
		createBlock(p + Vector3.new(0, 2, 3), Vector3.new(1, 1, 0.5), c, f)
		createBlock(p + Vector3.new(0, 5.5, 0), Vector3.new(4, 0.5, 1), c, f)
	end,
	braseiro = function(p, c, f)
		createBase(p, c, f)
		createBlock(p + Vector3.new(0, 2, 0), Vector3.new(0.8, 3, 0.8), c, f)
		createBlock(p + Vector3.new(0, 4.5, 0), Vector3.new(1, 0.5, 1), c, f)
	end,
	lenha = function(p, c, f)
		createBase(p, c, f)
		createBlock(p + Vector3.new(0, 1, 0), Vector3.new(0.5, 3.5, 0.5), c, f)
	end,
	pedra = function(p, c, f)
		createBase(p, c, f)
		createBlock(p + Vector3.new(0, 2, 0), Vector3.new(1, 1, 1), c, f)
	end,
	sino = function(p, c, f)
		createBase(p, c, f)
		createBlock(p + Vector3.new(0, 3, 0), Vector3.new(1, 2.5, 1), c, f)
		createBlock(p + Vector3.new(0, 5.5, 0), Vector3.new(1.2, 0.5, 1.2), c, f)
	end,
	viveiro = function(p, c, f)
		createBase(p, c, f)
		createBlock(p + Vector3.new(2, 2, 0), Vector3.new(1.5, 1.2, 1.5), c, f)
		createBlock(p + Vector3.new(-2, 2, 0), Vector3.new(1.5, 1.2, 1.5), c, f)
		createBlock(p + Vector3.new(0, 2, 3), Vector3.new(1.5, 1.2, 1.5), c, f)
	end,
	fonte = function(p, c, f)
		createBase(p, c, f)
		createBlock(p + Vector3.new(0, 2, 0), Vector3.new(1.5, 1, 1.5), c, f)
		createBlock(p + Vector3.new(0, 4, 0), Vector3.new(1.2, 0.5, 1.2), c, f)
	end,
	terra = function(p, c, f)
		createBase(p, c, f)
		createBlock(p + Vector3.new(0, 1.5, 0), Vector3.new(2.5, 0.5, 2.5), c, f)
	end,
	carvalho = function(p, c, f)
		createBase(p, c, f)
		createBlock(p + Vector3.new(0, 3.5, 3), Vector3.new(1, 4.5, 1), c, f)
	end,
	mina = function(p, c, f)
		createBase(p, c, f)
		createBlock(p + Vector3.new(2, 2, 0), Vector3.new(1.2, 1.2, 1.2), c, f)
		createBlock(p + Vector3.new(-2, 2, 0), Vector3.new(1.2, 1.2, 1.2), c, f)
		createBlock(p + Vector3.new(0, 2, 3), Vector3.new(1.2, 1.2, 1.2), c, f)
	end,
	forja = function(p, c, f)
		createBase(p, c, f)
		createBlock(p + Vector3.new(0, 4, 0), Vector3.new(2, 1.5, 2), c, f)
		createBlock(p + Vector3.new(0, 6, 0), Vector3.new(1.8, 1, 1.8), c, f)
	end,
	tanque = function(p, c, f)
		createBase(p, c, f)
		createBlock(p + Vector3.new(0, 2, 0), Vector3.new(1.8, 2.5, 1.8), c, f)
		createBlock(p + Vector3.new(0, 4.5, 0), Vector3.new(1.5, 0.5, 1.5), c, f)
	end,
	bigorna = function(p, c, f)
		createBase(p, c, f)
		createBlock(p + Vector3.new(0, 2, 0), Vector3.new(2.5, 1.5, 2.5), c, f)
	end,
	astrolabio = function(p, c, f)
		createBase(p, c, f)
		createBlock(p + Vector3.new(0, 4, 0), Vector3.new(1, 1, 1), c, f)
		createBlock(p + Vector3.new(0, 6, 0), Vector3.new(1.2, 0.5, 1.2), c, f)
	end,
	obelisco_poente = function(p, c, f)
		createBase(p, c, f)
		createBlock(p + Vector3.new(0, 6, 0), Vector3.new(0.8, 4.5, 0.8), c, f)
	end,
	obelisco_aurora = function(p, c, f)
		createBase(p, c, f)
		createBlock(p + Vector3.new(0, 6, 0), Vector3.new(0.8, 4.5, 0.8), c, f)
	end,
	carta_dunas = function(p, c, f)
		createBase(p, c, f)
		createBlock(p + Vector3.new(0, 2.5, 0), Vector3.new(1.8, 0.5, 0.4), c, f)
	end,
	partitura = function(p, c, f)
		createBase(p, c, f)
		createBlock(p + Vector3.new(0, 2, 0), Vector3.new(2, 0.5, 0.3), c, f)
	end,
	concha_grave = function(p, c, f)
		createBase(p, c, f)
		createBlock(p, Vector3.new(0.4, 0.6, 0.4), c, f)
	end,
	concha_aguda = function(p, c, f)
		createBase(p, c, f)
		createBlock(p, Vector3.new(0.25, 0.25, 0.25), c, f)
	end,
	concha_media = function(p, c, f)
		createBase(p, c, f)
		createBlock(p, Vector3.new(0.3, 0.3, 0.3), c, f)
	end,
}

-- Atualizar arte de uma baliza
local function updateMarker(marker)
	if not marker or not marker:IsA("BasePart") then
		return
	end

	-- Limpar partes anteriores
	if marker:FindFirstChild("ValemirArt") then
		marker.ValemirArt:Destroy()
	end

	-- Esconder o marker original
	marker.LocalTransparencyModifier = 1

	-- Criar pasta de arte
	local artFolder = Instance.new("Folder")
	artFolder.Name = "ValemirArt"
	artFolder.Parent = marker

	-- Extrair ilha e índice do nome
	local islandName, indexStr = marker.Name:match("^(%a+)_(%d+)$")
	local islandIndex = tonumber(indexStr)

	if not islandName or not islandIndex then
		return
	end

	local colors = PALETTES[islandName]
	if not colors then
		return
	end

	local objName = OBJECTS[islandName] and OBJECTS[islandName][islandIndex]
	if not objName then
		return
	end

	local createFunc = OBJECT_FUNCS[objName]
	if createFunc then
		createFunc(marker.Position - Vector3.yAxis * (marker.Size.Y / 2), colors, artFolder)
	end
end

-- Monitorar criação de balizas
local function onContentAdded(contentFolder)
	if not contentFolder or contentFolder.Name ~= "ValemirContent" then
		return
	end

	for _, marker in ipairs(contentFolder:GetChildren()) do
		if marker:IsA("BasePart") and marker.Name:match("^%a+_%d+$") then
			updateMarker(marker)
		end
	end

	contentFolder.ChildAdded:Connect(function(child)
		if child:IsA("BasePart") and child.Name:match("^%a+_%d+$") then
			updateMarker(child)
		end
	end)
end

-- Inicializar listener
local function init()
	local valemir = Workspace:WaitForChild("Valemir")
	local content = valemir:WaitForChild("ValemirContent")
	onContentAdded(content)
end

-- Iniciar (sem spawn, usando função normal)
init()

-- Exportar função de atualização manual
return {
	updateMarker = updateMarker,
	init = init,
}

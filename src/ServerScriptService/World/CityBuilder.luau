--[[
	CityBuilder - gera a cidade medieval colonial em volta do spawn.
	Deterministico (seed fixa): ruas, praca, casas, muralha e predios essenciais.
	Tudo em Parts ancoradas dentro de Workspace.City, para poder ser regenerado.
]]

local CityBuilder = {}

local C = Color3.fromRGB

local PALETTE = {
	cobble = C(92, 88, 84),
	cobbleDark = C(74, 70, 66),
	cobbleLight = C(108, 104, 98),
	stone = C(158, 152, 140),
	stoneDark = C(124, 118, 106),
	plaster = C(226, 210, 178),
	plasterWarm = C(214, 190, 150),
	plasterCool = C(200, 198, 184),
	timber = C(74, 50, 32),
	timberDark = C(52, 34, 22),
	roof = C(150, 70, 50),
	roofDark = C(112, 50, 38),
	roofSlate = C(70, 74, 84),
	wood = C(104, 72, 44),
	woodDark = C(62, 42, 28),
	glass = C(34, 44, 60),
	glassLit = C(120, 100, 62),
	gold = C(206, 172, 96),
	leaf = C(52, 104, 48),
	leafLight = C(78, 134, 62),
	trunk = C(80, 58, 38),
	clothRed = C(148, 46, 40),
	clothCream = C(214, 198, 160),
	clothBlue = C(50, 70, 120),
	water = C(58, 104, 130),
	iron = C(48, 50, 54),
	fire = C(240, 140, 48),
	hay = C(190, 160, 90),
}

local FACING_ANGLE = { South = 0, East = 90, North = 180, West = 270 }

-- Texturas pixel art (32x32, modulação com alfa) por tipo de superfície.
local TEXTURES = {
	cobble = "rbxassetid://73509012022482",
	brick = "rbxassetid://134993279863392",
	roof = "rbxassetid://74660392777025",
	plaster = "rbxassetid://126369636956264",
	wood = "rbxassetid://121453186686906",
	stone = "rbxassetid://92831671888712",
	leaf = "rbxassetid://89615511106622",
}

-- studs por tile: 32 px / 8 = 4 studs mantém 1 texel = 1 pixel do jogo.
local TEXTURE_STUDS = { cobble = 8, brick = 4, roof = 6, plaster = 4, wood = 4, stone = 6, leaf = 6 }

local function textureKind(material, color)
	if material == Enum.Material.Cobblestone then
		return "cobble"
	elseif material == Enum.Material.Brick then
		return "brick"
	elseif material == Enum.Material.Slate then
		return "roof"
	elseif material == Enum.Material.WoodPlanks or material == Enum.Material.Wood then
		return "wood"
	elseif material == Enum.Material.Concrete or material == Enum.Material.Marble then
		return "stone"
	elseif material == Enum.Material.Grass then
		return "leaf"
	elseif material == Enum.Material.SmoothPlastic then
		-- paredes de reboco das casas (cores claras)
		if color.R > 0.7 and color.G > 0.6 and color.B > 0.5 then
			return "plaster"
		end
	end
	return nil
end

local function faceArea(size, face)
	if face == Enum.NormalId.Top or face == Enum.NormalId.Bottom then
		return size.X * size.Z
	elseif face == Enum.NormalId.Left or face == Enum.NormalId.Right then
		return size.Z * size.Y
	end
	return size.X * size.Y
end

-- Aplica a textura pixel art em TODAS as faces visíveis (menos a de baixo),
-- para o bloco ficar texturizado visto de qualquer ângulo.
local function applyPixelTexture(part, kind)
	local studs = TEXTURE_STUDS[kind] or 6
	local faces =
		{ Enum.NormalId.Top, Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }
	for _, face in ipairs(faces) do
		if faceArea(part.Size, face) >= 1 then
			local texture = Instance.new("Texture")
			texture.Name = "Pixel" .. kind
			texture.Face = face
			texture.Texture = TEXTURES[kind]
			texture.StudsPerTileU = studs
			texture.StudsPerTileV = studs
			texture.ResampleMode = Enum.ResamplerMode.Pixelated
			texture.Parent = part
		end
	end
end

-- Só peças com alguma face grande recebem textura (evita milhares de detalhes minúsculos).
local function isTexturable(size)
	return math.max(
		faceArea(size, Enum.NormalId.Top),
		faceArea(size, Enum.NormalId.Front),
		faceArea(size, Enum.NormalId.Left)
	) >= 8
end

local function facingCFrame(position, facing)
	return CFrame.new(position) * CFrame.Angles(0, math.rad(FACING_ANGLE[facing] or 0), 0)
end

local function newPart(parent, cframe, size, color, material, shape)
	local part = Instance.new("Part")
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	-- mantém o material pedido e completa com textura pixel art
	local baseMaterial = material or Enum.Material.SmoothPlastic
	part.Material = baseMaterial
	local kind = textureKind(baseMaterial, color)
	if kind and isTexturable(size) then
		applyPixelTexture(part, kind)
	end
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		part.Shape = shape
	end
	part.Parent = parent
	return part
end

-- Caixa com y = base (parte de baixo), coordenadas locais ao cframe.
local function box(parent, cframe, x, y, z, w, h, d, color, material, shape)
	return newPart(parent, cframe * CFrame.new(x, y + h / 2, z), Vector3.new(w, h, d), color, material, shape)
end

-- Parede invisível: colisão sólida sem nada aparecendo na tela.
local function invisibleWall(parent, cf, x, y, z, w, h, d)
	local part = box(parent, cf, x, y, z, w, h, d, Color3.new(0, 0, 0), Enum.Material.SmoothPlastic)
	part.Transparency = 1
	part.CanCollide = true
	part.CanQuery = true
	part.CanTouch = false
	part.CastShadow = false
	return part
end

-- Organiza o Explorer: pasta filha com nome de classe.
local function subfolder(parent, name)
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

local function blockAt(parent, position, size, color, material, shape)
	return newPart(parent, CFrame.new(position), size, color, material, shape)
end

local function cylinder(parent, position, radius, height, color, material)
	local part = newPart(
		parent,
		CFrame.new(position),
		Vector3.new(height, radius * 2, radius * 2),
		color,
		material,
		Enum.PartType.Cylinder
	)
	return part
end

------------------------------------------------------------------------------ detalhes

-- Janela integrada na parede: vidro atravessando a espessura, moldura dos dois lados,
-- peitoril de pedra e (em interiores) uma mancha de luz no piso.
local function windowOn(parent, cf, x, y, z, w, h, interior)
	local wall = 1
	box(parent, cf, x, y, z, w, h, wall + 0.24, PALETTE.glass, Enum.Material.Glass)
	for _, side in ipairs({ -1, 1 }) do
		local face = z + side * (wall / 2 + 0.14)
		box(parent, cf, x, y - 0.3, face, w + 0.8, 0.3, 0.18, PALETTE.woodDark, Enum.Material.Wood)
		box(parent, cf, x, y + h, face, w + 0.8, 0.3, 0.18, PALETTE.woodDark, Enum.Material.Wood)
		box(parent, cf, x - w / 2 - 0.4, y, face, 0.3, h, 0.18, PALETTE.woodDark, Enum.Material.Wood)
		box(parent, cf, x + w / 2 + 0.4, y, face, 0.3, h, 0.18, PALETTE.woodDark, Enum.Material.Wood)
		box(parent, cf, x, y, face, 0.16, h, 0.18, PALETTE.woodDark, Enum.Material.Wood)
		box(parent, cf, x, y + h / 2, face, w, 0.16, 0.18, PALETTE.woodDark, Enum.Material.Wood)
	end
	box(parent, cf, x, y - 0.55, z, w + 1.2, 0.25, wall + 0.9, PALETTE.stoneDark, Enum.Material.Cobblestone)
	if interior then
		local light =
			box(parent, cf, x, 0.75, z - 1.6, w + 1.2, 0.05, 3.2, Color3.fromRGB(255, 226, 150), Enum.Material.Neon)
		light.Transparency = 0.55
	end
end

local function barrel(parent, position)
	local p = position
	cylinder(parent, p + Vector3.new(0, 1.1, 0), 0.9, 2.2, PALETTE.wood, Enum.Material.WoodPlanks).CFrame = CFrame.new(
		p + Vector3.new(0, 1.1, 0)
	) * CFrame.Angles(0, 0, math.rad(90))
	cylinder(parent, p + Vector3.new(0, 1.1, 0), 0.95, 0.25, PALETTE.iron, Enum.Material.Metal).CFrame = CFrame.new(
		p + Vector3.new(0, 0.4, 0)
	) * CFrame.Angles(0, 0, math.rad(90))
	cylinder(parent, p + Vector3.new(0, 1.1, 0), 0.95, 0.25, PALETTE.iron, Enum.Material.Metal).CFrame = CFrame.new(
		p + Vector3.new(0, 1.8, 0)
	) * CFrame.Angles(0, 0, math.rad(90))
end

local function crate(parent, position, size)
	local s = size or 1.6
	box(parent, CFrame.new(position), 0, 0, 0, s, s, s, PALETTE.wood, Enum.Material.WoodPlanks)
	box(parent, CFrame.new(position), 0, s * 0.4, 0, s + 0.1, 0.2, s + 0.1, PALETTE.woodDark, Enum.Material.Wood)
end

local function tree(parent, position, rng)
	local height = 7 + rng:NextNumber() * 4
	box(parent, CFrame.new(position), 0, 0, 0, 1.1, height, 1.1, PALETTE.trunk, Enum.Material.Wood)
	local crown = position + Vector3.new(0, height, 0)
	for i = 1, 3 do
		local radius = 4.2 - i * 0.7
		local y = crown.Y + (i - 1) * 2
		newPart(
			parent,
			CFrame.new(crown.X, y, crown.Z),
			Vector3.new(radius * 2, 2.6, radius * 2),
			i == 1 and PALETTE.leaf or PALETTE.leafLight,
			Enum.Material.Grass,
			Enum.PartType.Ball
		)
	end
end

local function lampPost(parent, position)
	box(parent, CFrame.new(position), 0, 0, 0, 0.5, 8, 0.5, PALETTE.iron, Enum.Material.Metal)
	box(parent, CFrame.new(position), 0, 8, 0, 1.4, 1.4, 1.4, PALETTE.iron, Enum.Material.Metal)
	local glow =
		box(parent, CFrame.new(position), 0, 8.1, 0, 0.9, 0.9, 0.9, Color3.fromRGB(255, 214, 130), Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 200, 120)
	light.Range = 18
	light.Brightness = 1.2
	light.Parent = glow
end

local function stall(parent, position, facing, clothColor)
	local cf = facingCFrame(position, facing)
	box(parent, cf, 0, 0, 0, 5, 1.2, 3, PALETTE.wood, Enum.Material.WoodPlanks)
	box(parent, cf, -2.1, 1.2, -1.2, 0.4, 4, 0.4, PALETTE.woodDark, Enum.Material.Wood)
	box(parent, cf, 2.1, 1.2, -1.2, 0.4, 4, 0.4, PALETTE.woodDark, Enum.Material.Wood)
	box(parent, cf, 0, 5, -1.2, 5.6, 0.4, 0.4, PALETTE.woodDark, Enum.Material.Wood)
	for i = 0, 4 do
		local color = (i % 2 == 0) and clothColor or PALETTE.clothCream
		box(parent, cf, -2.4 + i * 1.2, 5.2, 0, 1.2, 0.2, 3.6, color, Enum.Material.Fabric)
	end
	crate(parent, position + Vector3.new(1.6, 1.2, 0.9))
end

local function fence(parent, cf, length)
	local posts = math.max(2, math.floor(length / 3))
	for i = 0, posts do
		box(parent, cf, -length / 2 + i * (length / posts), 0, 0, 0.4, 3, 0.4, PALETTE.woodDark, Enum.Material.Wood)
	end
	box(parent, cf, 0, 1, 0, length, 0.3, 0.2, PALETTE.wood, Enum.Material.Wood)
	box(parent, cf, 0, 2.2, 0, length, 0.3, 0.2, PALETTE.wood, Enum.Material.Wood)
end

local function cart(parent, position, facing)
	local cf = facingCFrame(position, facing)
	box(parent, cf, 0, 1.5, 0, 5, 1, 3, PALETTE.wood, Enum.Material.WoodPlanks)
	box(parent, cf, 0, 2.5, -1.2, 5, 0.5, 0.3, PALETTE.woodDark, Enum.Material.Wood)
	for _, side in ipairs({ -1, 1 }) do
		cylinder(parent, position + Vector3.new(0, 1.1, side * 1.6), 1.1, 0.3, PALETTE.woodDark, Enum.Material.Wood)
	end
	box(parent, cf, 2.4, 0.8, 0, 2.4, 0.4, 0.4, PALETTE.woodDark, Enum.Material.Wood)
end

local function well(parent, position)
	cylinder(parent, position + Vector3.new(0, 0.8, 0), 3, 1.6, PALETTE.stone, Enum.Material.Cobblestone).CFrame =
		CFrame.new(position + Vector3.new(0, 0.8, 0))
	cylinder(parent, position + Vector3.new(0, 1.5, 0), 2.2, 0.3, PALETTE.water, Enum.Material.Glass).CFrame =
		CFrame.new(position + Vector3.new(0, 1.5, 0))
	box(parent, CFrame.new(position), -2.2, 1.6, 0, 0.5, 5, 0.5, PALETTE.woodDark, Enum.Material.Wood)
	box(parent, CFrame.new(position), 2.2, 1.6, 0, 0.5, 5, 0.5, PALETTE.woodDark, Enum.Material.Wood)
	box(parent, CFrame.new(position), 0, 6.2, 0, 5.4, 0.5, 3.4, PALETTE.roofDark, Enum.Material.WoodPlanks)
end

------------------------------------------------------------------------------ casas

local function buildHouse(parent, cf, width, depth, floors, rng)
	local floorHeight = 7
	local height = floors * floorHeight + 1
	local wallColor = PALETTE.plaster
	local roll = rng:NextNumber()
	if roll < 0.25 then
		wallColor = PALETTE.plasterWarm
	elseif roll < 0.4 then
		wallColor = PALETTE.plasterCool
	end
	local roofColor = rng:NextNumber() < 0.2 and PALETTE.roofSlate or PALETTE.roof

	-- base de pedra
	box(parent, cf, 0, 0, 0, width + 0.5, 2.2, depth + 0.5, PALETTE.stoneDark, Enum.Material.Cobblestone)
	-- corpo
	box(parent, cf, 0, 2, 0, width, height - 2, depth, wallColor)
	-- porta
	box(parent, cf, 0, 2, depth / 2 + 0.15, 4.4, 6.2, 0.4, PALETTE.woodDark, Enum.Material.Wood)
	box(parent, cf, 0, 8.2, depth / 2 + 0.3, 5.2, 0.5, 0.6, PALETTE.timber, Enum.Material.Wood)
	-- janelas
	for floor = 0, floors - 1 do
		local y = 3 + floor * floorHeight
		windowOn(parent, cf, -width / 4, y + 1.5, depth / 2, 2.4, 3.0)
		windowOn(parent, cf, width / 4, y + 1.5, depth / 2, 2.4, 3.0)
	end
	-- vigas de madeira
	for floor = 1, floors do
		box(parent, cf, 0, floor * floorHeight, depth / 2 + 0.25, width, 0.55, 0.4, PALETTE.timber, Enum.Material.Wood)
	end
	box(parent, cf, 0, 2.2, depth / 2 + 0.25, width, 0.5, 0.4, PALETTE.timber, Enum.Material.Wood)
	for _, x in ipairs({ -width / 2 + 0.3, width / 2 - 0.3 }) do
		box(parent, cf, x, 2, depth / 2 + 0.2, 0.6, height - 2, 0.4, PALETTE.timber, Enum.Material.Wood)
	end
	-- telhado
	box(parent, cf, 0, height, 0, width + 2, 1.2, depth + 2, roofColor, Enum.Material.Slate)
	box(parent, cf, 0, height + 1.2, 0, width + 2, 0.8, 1.8, PALETTE.roofDark, Enum.Material.Slate)
	-- chamine
	if rng:NextNumber() < 0.6 then
		local cx = (rng:NextNumber() < 0.5) and -width / 3 or width / 3
		box(parent, cf, cx, height + 0.5, -depth / 4, 1.4, 3, 1.4, PALETTE.stoneDark, Enum.Material.Brick)
	end
end

------------------------------------------------------------------------------ montagem

local RESERVED = {
	{ -38, 38, -38, 38 }, -- praca
	{ -20, 20, -68, -32 }, -- igreja
	{ -68, -32, -20, 20 }, -- prefeitura
	{ 30, 68, -30, 0 }, -- taverna
	{ 30, 68, 2, 34 }, -- ferraria
	{ -68, -32, 8, 40 }, -- boticario
	{ 8, 40, 36, 65 }, -- estalagem
}

local STREET_X = { -140, -70, 0, 70, 140 }
local STREET_Z = { -140, -70, 0, 70, 140 }
local STREET_HALF = 7
local CITY_HALF = 150

local function overlapsReserved(cx, cz, halfW, halfD)
	for _, r in ipairs(RESERVED) do
		if cx + halfW > r[1] and cx - halfW < r[2] and cz + halfD > r[3] and cz - halfD < r[4] then
			return true
		end
	end
	return false
end

function CityBuilder.Build()
	local existing = workspace:FindFirstChild("City")
	if existing then
		existing:Destroy()
	end

	local root = Instance.new("Folder")
	root.Name = "City"
	root.Parent = workspace

	local streetsFolder = Instance.new("Folder")
	streetsFolder.Name = "Streets"
	streetsFolder.Parent = root

	local wallFolder = Instance.new("Folder")
	wallFolder.Name = "CityWall"
	wallFolder.Parent = root

	local plazaFolder = Instance.new("Folder")
	plazaFolder.Name = "Plaza"
	plazaFolder.Parent = root

	local housesFolder = Instance.new("Folder")
	housesFolder.Name = "Houses"
	housesFolder.Parent = root

	local propsFolder = Instance.new("Folder")
	propsFolder.Name = "Props"
	propsFolder.Parent = root

	local landmarksFolder = Instance.new("Folder")
	landmarksFolder.Name = "Landmarks"
	landmarksFolder.Parent = root

	local rng = Random.new(20261213)

	-- chao de pedra da cidade
	local streetFloor = subfolder(streetsFolder, "Floor")
	local streetRoads = subfolder(streetsFolder, "Roads")
	blockAt(streetFloor, Vector3.new(0, 0.05, 0), Vector3.new(330, 0.1, 330), PALETTE.cobble, Enum.Material.Cobblestone)
	for _, x in ipairs(STREET_X) do
		blockAt(
			streetRoads,
			Vector3.new(x, 0.12, 0),
			Vector3.new(14, 0.1, 330),
			PALETTE.cobbleDark,
			Enum.Material.Cobblestone
		)
	end
	for _, z in ipairs(STREET_Z) do
		blockAt(
			streetRoads,
			Vector3.new(0, 0.12, z),
			Vector3.new(330, 0.1, 14),
			PALETTE.cobbleDark,
			Enum.Material.Cobblestone
		)
	end

	-- praca central
	local plazaFloor = subfolder(plazaFolder, "Floor")
	local plazaProps = subfolder(plazaFolder, "Props")
	local plazaTrees = subfolder(plazaFolder, "Trees")
	blockAt(plazaFloor, Vector3.new(0, 0.16, 0), Vector3.new(68, 0.1, 68), PALETTE.stone, Enum.Material.Cobblestone)
	for _, offset in ipairs({
		Vector3.new(0, 0.2, -33),
		Vector3.new(0, 0.2, 33),
		Vector3.new(-33, 0.2, 0),
		Vector3.new(33, 0.2, 0),
	}) do
		local horizontal = offset.Z ~= 0
		blockAt(
			plazaFloor,
			offset,
			horizontal and Vector3.new(68, 0.1, 1.2) or Vector3.new(1.2, 0.1, 68),
			PALETTE.stoneDark,
			Enum.Material.Cobblestone
		)
	end

	well(plazaProps, Vector3.new(-16, 0.2, -14))
	stall(plazaProps, Vector3.new(20, 0.2, -16), "West", PALETTE.clothRed)
	stall(plazaProps, Vector3.new(20, 0.2, -6), "West", PALETTE.clothBlue)
	stall(plazaProps, Vector3.new(-20, 0.2, 16), "East", PALETTE.clothRed)
	tree(plazaTrees, Vector3.new(-25, 0.2, -26), rng)
	tree(plazaTrees, Vector3.new(25, 0.2, 26), rng)
	tree(plazaTrees, Vector3.new(-25, 0.2, 26), rng)
	crate(plazaProps, Vector3.new(12, 0.2, 20))
	crate(plazaProps, Vector3.new(13.6, 0.2, 20.6), 1.2)
	barrel(plazaProps, Vector3.new(24, 0.2, 10))
	barrel(plazaProps, Vector3.new(26, 0.2, 11))

	-- postes ao longo das avenidas
	local propLamps = subfolder(propsFolder, "Lamps")
	local propTrees = subfolder(propsFolder, "Trees")
	local propFences = subfolder(propsFolder, "Fences")
	for _, z in ipairs({ -120, -85, -50, 50, 85, 120 }) do
		lampPost(propLamps, Vector3.new(-10, 0.2, z))
		lampPost(propLamps, Vector3.new(10, 0.2, z))
	end
	for _, x in ipairs({ -120, -85, -50, 50, 85, 120 }) do
		lampPost(propLamps, Vector3.new(x, 0.2, -10))
		lampPost(propLamps, Vector3.new(x, 0.2, 10))
	end

	-- muralha da cidade com portoes ao norte e ao sul
	local wallY = 0
	for _, side in ipairs({ -1, 1 }) do
		local z = side * 165
		box(wallFolder, CFrame.new(-88, wallY, z), 0, 0, 0, 154, 15, 5, PALETTE.stone, Enum.Material.Brick)
		box(wallFolder, CFrame.new(88, wallY, z), 0, 0, 0, 154, 15, 5, PALETTE.stone, Enum.Material.Brick)
		for x = -160, 160, 8 do
			if math.abs(x) > 12 then
				box(
					wallFolder,
					CFrame.new(x, wallY + 15, z),
					0,
					0,
					0,
					5,
					2.2,
					5,
					PALETTE.stoneDark,
					Enum.Material.Brick
				)
			end
		end
		-- torres do portao
		for _, tx in ipairs({ -13, 13 }) do
			cylinder(wallFolder, Vector3.new(tx, 11, z), 5, 22, PALETTE.stoneDark, Enum.Material.Brick).CFrame =
				CFrame.new(tx, 11, z)
			box(wallFolder, CFrame.new(tx, 22, z), 0, 0, 0, 8, 1.4, 8, PALETTE.roofDark, Enum.Material.Slate)
		end
	end
	for _, side in ipairs({ -1, 1 }) do
		local x = side * 165
		box(wallFolder, CFrame.new(x, wallY, 0), 0, 0, 0, 5, 15, 330, PALETTE.stone, Enum.Material.Brick)
		for z = -160, 160, 8 do
			box(wallFolder, CFrame.new(x, wallY + 15, z), 0, 0, 0, 5, 2.2, 5, PALETTE.stoneDark, Enum.Material.Brick)
		end
	end
	for _, corner in ipairs({
		Vector3.new(-165, 0, -165),
		Vector3.new(165, 0, -165),
		Vector3.new(-165, 0, 165),
		Vector3.new(165, 0, 165),
	}) do
		cylinder(wallFolder, corner + Vector3.new(0, 12, 0), 7, 24, PALETTE.stoneDark, Enum.Material.Brick).CFrame =
			CFrame.new(corner + Vector3.new(0, 12, 0))
		cylinder(wallFolder, corner + Vector3.new(0, 25, 0), 8, 2, PALETTE.roofDark, Enum.Material.Slate).CFrame =
			CFrame.new(corner + Vector3.new(0, 25, 0))
	end

	-- arvores fora da muralha
	for i = 1, 26 do
		local angle = rng:NextNumber() * math.pi * 2
		local radius = 190 + rng:NextNumber() * 120
		tree(propTrees, Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius), rng)
	end

	-- casas em volta dos quarteiroes
	local houseCount = 0
	local maxHouses = 130
	for i = 1, #STREET_X - 1 do
		for j = 1, #STREET_Z - 1 do
			local x0 = STREET_X[i] + STREET_HALF + 1
			local x1 = STREET_X[i + 1] - STREET_HALF - 1
			local z0 = STREET_Z[j] + STREET_HALF + 1
			local z1 = STREET_Z[j + 1] - STREET_HALF - 1

			local edges = {
				{
					facing = "West",
					start = Vector3.new(x0, 0, z0),
					dir = Vector3.new(0, 0, 1),
					length = z1 - z0,
					offset = Vector3.new(0, 0, 0),
				},
				{
					facing = "East",
					start = Vector3.new(x1, 0, z0),
					dir = Vector3.new(0, 0, 1),
					length = z1 - z0,
					offset = Vector3.new(0, 0, 0),
				},
				{
					facing = "South",
					start = Vector3.new(x0, 0, z0),
					dir = Vector3.new(1, 0, 0),
					length = x1 - x0,
					offset = Vector3.new(0, 0, 0),
				},
				{
					facing = "North",
					start = Vector3.new(x0, 0, z1),
					dir = Vector3.new(1, 0, 0),
					length = x1 - x0,
					offset = Vector3.new(0, 0, 0),
				},
			}

			for _, edge in ipairs(edges) do
				local cursor = 2
				while cursor < edge.length - 12 and houseCount < maxHouses do
					local width = 12 + rng:NextInteger(0, 6)
					local depth = 11 + rng:NextInteger(0, 4)
					local t = cursor + width / 2
					local base = edge.start + edge.dir * t
					local center
					if edge.facing == "West" then
						center = Vector3.new(base.X + depth / 2, 0, base.Z)
					elseif edge.facing == "East" then
						center = Vector3.new(base.X - depth / 2, 0, base.Z)
					elseif edge.facing == "South" then
						center = Vector3.new(base.X, 0, base.Z + depth / 2)
					else
						center = Vector3.new(base.X, 0, base.Z - depth / 2)
					end
					local halfW = (edge.facing == "North" or edge.facing == "South") and width / 2 or depth / 2
					local halfD = (edge.facing == "North" or edge.facing == "South") and depth / 2 or width / 2
					if not overlapsReserved(center.X, center.Z, halfW, halfD) then
						houseCount += 1
						local houseFolder = subfolder(housesFolder, ("House_%03d"):format(houseCount))
						buildHouse(
							houseFolder,
							facingCFrame(center, edge.facing),
							width,
							depth,
							rng:NextInteger(1, 2),
							rng
						)
					end
					cursor += width + rng:NextInteger(1, 3)
				end
			end

			-- quintal no meio do quarteirao
			local mid = Vector3.new((x0 + x1) / 2, 0, (z0 + z1) / 2)
			if not overlapsReserved(mid.X, mid.Z, 6, 6) and rng:NextNumber() < 0.7 then
				tree(propTrees, mid + Vector3.new(rng:NextInteger(-6, 6), 0, rng:NextInteger(-6, 6)), rng)
				fence(propFences, CFrame.new(mid + Vector3.new(0, 0, 8)), 14)
			end
		end
	end

	buildLandmarks(landmarksFolder, rng)

	return {
		Houses = houseCount,
		Landmarks = #landmarksFolder:GetChildren(),
		Parts = #root:GetDescendants(),
	}
end

------------------------------------------------------------------------------ moveis

local function tableProp(parent, cf, x, z, w, d)
	box(parent, cf, x, 2.2, z, w, 0.35, d, PALETTE.wood, Enum.Material.WoodPlanks)
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			box(
				parent,
				cf,
				x + sx * (w / 2 - 0.3),
				0.5,
				z + sz * (d / 2 - 0.3),
				0.3,
				1.7,
				0.3,
				PALETTE.woodDark,
				Enum.Material.Wood
			)
		end
	end
end

local function chair(parent, cf, x, z)
	box(parent, cf, x, 1.3, z, 1.2, 0.25, 1.2, PALETTE.wood, Enum.Material.WoodPlanks)
	box(parent, cf, x, 1.5, z - 0.5, 1.2, 1.4, 0.2, PALETTE.wood, Enum.Material.Wood)
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			box(parent, cf, x + sx * 0.45, 0.5, z + sz * 0.45, 0.2, 0.8, 0.2, PALETTE.woodDark, Enum.Material.Wood)
		end
	end
end

local function bench(parent, cf, x, z, length)
	box(parent, cf, x, 1.2, z, length, 0.3, 1.1, PALETTE.wood, Enum.Material.WoodPlanks)
	for _, sx in ipairs({ -1, 1 }) do
		box(parent, cf, x + sx * (length / 2 - 0.4), 0.5, z, 0.3, 0.7, 0.9, PALETTE.woodDark, Enum.Material.Wood)
	end
end

local function shelf(parent, cf, x, z, width, tall)
	local h = tall or 5
	box(parent, cf, x, 0.5, z, width, h, 1, PALETTE.woodDark, Enum.Material.Wood)
	for level = 1, 3 do
		box(parent, cf, x, 0.5 + level * 1.4, z + 0.2, width - 0.4, 0.2, 0.8, PALETTE.wood, Enum.Material.WoodPlanks)
	end
end

local function bottle(parent, cf, x, y, z, color)
	box(parent, cf, x, y, z, 0.4, 0.7, 0.4, color, Enum.Material.Glass)
	box(parent, cf, x, y + 0.7, z, 0.18, 0.4, 0.18, color, Enum.Material.Glass)
end

local function candle(parent, cf, x, z)
	box(parent, cf, x, 0.5, z, 0.2, 1.2, 0.2, PALETTE.clothCream)
	local flame = box(parent, cf, x, 1.7, z, 0.28, 0.4, 0.28, PALETTE.fire, Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 196, 120)
	light.Range = 14
	light.Brightness = 0.9
	light.Parent = flame
end

local function banner(parent, cf, x, z, color)
	box(parent, cf, x, 5, z, 2.4, 6, 0.15, color, Enum.Material.Fabric)
	box(parent, cf, x, 10.4, z, 3, 0.4, 0.3, PALETTE.woodDark, Enum.Material.Wood)
	box(parent, cf, x, 4.2, z + 0.1, 2.4, 0.5, 0.2, PALETTE.gold, Enum.Material.Fabric)
end

local function bed(parent, cf, x, z)
	box(parent, cf, x, 0.5, z, 3, 0.9, 5.4, PALETTE.woodDark, Enum.Material.Wood)
	box(parent, cf, x, 1.4, z + 0.4, 2.6, 0.5, 4.4, PALETTE.clothCream, Enum.Material.Fabric)
	box(parent, cf, x, 1.4, z - 1.8, 2.6, 0.7, 1.4, Color3.fromRGB(180, 170, 160), Enum.Material.Fabric)
end

local function fireplace(parent, cf, x, z)
	box(parent, cf, x, 0.5, z, 5, 6, 1.4, PALETTE.stoneDark, Enum.Material.Cobblestone)
	box(parent, cf, x, 1.2, z + 0.5, 2.6, 2.2, 0.6, PALETTE.woodDark, Enum.Material.Wood)
	local fire = box(parent, cf, x, 1, z + 0.8, 2, 1.6, 0.5, PALETTE.fire, Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 150, 70)
	light.Range = 18
	light.Brightness = 1.2
	light.Parent = fire
end

local function stainedGlass(parent, cf, x, y, z)
	local colors = { Color3.fromRGB(120, 60, 150), Color3.fromRGB(60, 120, 170), Color3.fromRGB(190, 150, 60) }
	for i = 0, 3 do
		box(parent, cf, x, y + i * 1.6, z, 0.2, 1.4, 1.4, colors[i % #colors + 1], Enum.Material.Glass)
	end
end

------------------------------------------------------------------------------ predio base

local function storyBuilding(parent, cf, opts)
	local width, depth, height = opts.Width, opts.Depth, opts.Height or 13
	local wallColor = opts.WallColor or PALETTE.plaster
	local wallMaterial = opts.WallMaterial or Enum.Material.SmoothPlastic
	local roofColor = opts.RoofColor or PALETTE.roof
	local door = opts.DoorWidth or 6

	-- piso e fundacao
	box(parent, cf, 0, 0, 0, width + 1, 0.5, depth + 1, PALETTE.stoneDark, Enum.Material.Cobblestone)
	box(
		parent,
		cf,
		0,
		0.5,
		0,
		width,
		0.2,
		depth,
		opts.FloorColor or PALETTE.wood,
		opts.FloorMaterial or Enum.Material.WoodPlanks
	)

	-- paredes de fundo e laterais
	box(parent, cf, 0, 0.5, -depth / 2, width, height, 1, wallColor, wallMaterial)
	box(parent, cf, -width / 2, 0.5, 0, 1, height, depth, wallColor, wallMaterial)
	box(parent, cf, width / 2, 0.5, 0, 1, height, depth, wallColor, wallMaterial)

	-- frente com vao para a porta
	local side = (width - door) / 2
	box(parent, cf, -(door + side) / 2, 0.5, depth / 2, side, height, 1, wallColor, wallMaterial)
	box(parent, cf, (door + side) / 2, 0.5, depth / 2, side, height, 1, wallColor, wallMaterial)
	box(parent, cf, 0, 9.6, depth / 2, door, height - 9.1, 1, wallColor, wallMaterial)

	-- batente da porta (o vao fica livre para entrar)
	box(parent, cf, -door / 2, 0.5, depth / 2 + 0.5, 0.25, 9.2, 0.5, PALETTE.woodDark, Enum.Material.Wood)
	box(parent, cf, door / 2, 0.5, depth / 2 + 0.5, 0.25, 9.2, 0.5, PALETTE.woodDark, Enum.Material.Wood)
	box(parent, cf, 0, 9.2, depth / 2 + 0.5, door, 0.5, 0.5, PALETTE.woodDark, Enum.Material.Wood)

	-- cantos de pedra
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			box(
				parent,
				cf,
				sx * width / 2,
				0.5,
				sz * depth / 2,
				1.4,
				height,
				1.4,
				PALETTE.stoneDark,
				Enum.Material.Brick
			)
		end
	end

	-- janelas laterais
	for _, sx in ipairs({ -1, 1 }) do
		windowOn(
			parent,
			cf * CFrame.new(sx * width / 2, 0, 0) * CFrame.Angles(0, sx * math.rad(90), 0),
			0,
			5,
			0,
			2.6,
			3.2,
			true
		)
	end

	-- beiral (sem telhado inteiro: o interior continua visivel de cima)
	box(parent, cf, 0, height + 0.5, depth / 2 + 0.4, width + 2, 0.9, 2, roofColor, Enum.Material.Slate)
	box(parent, cf, 0, height + 0.5, -depth / 2 - 0.4, width + 2, 0.9, 2, roofColor, Enum.Material.Slate)
	box(parent, cf, width / 2 + 0.4, height + 0.5, 0, 2, 0.9, depth + 2, roofColor, Enum.Material.Slate)
	box(parent, cf, -width / 2 - 0.4, height + 0.5, 0, 2, 0.9, depth + 2, roofColor, Enum.Material.Slate)
	-- teto fechado: o WallFade deixa ele transparente quando o jogador está embaixo
	box(parent, cf, 0, height + 0.5, 0, width + 0.4, 0.9, depth + 0.4, roofColor, Enum.Material.Slate)

	-- placa sobre a porta
	local sign = box(parent, cf, 0, 10.8, depth / 2 + 0.45, 7, 2.2, 0.3, PALETTE.woodDark, Enum.Material.Wood)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.Adornee = sign
	sg.Parent = sign
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.Arcade
	text.TextScaled = true
	text.TextColor3 = PALETTE.gold
	text.Text = opts.Sign or ""
	text.Parent = sg

	if opts.Interior then
		local interior = subfolder(parent, "Interior")
		opts.Interior(interior)
	end

	return {
		Center = cf.Position,
		Width = width,
		Depth = depth,
	}
end

------------------------------------------------------------------------------ predios essenciais

local function buildChurch(parent, position)
	parent = subfolder(parent, "Igreja")
	local cf = facingCFrame(position, "South")
	storyBuilding(parent, cf, {
		Width = 28,
		Depth = 26,
		Height = 17,
		DoorWidth = 7,
		WallColor = PALETTE.stone,
		WallMaterial = Enum.Material.Brick,
		FloorColor = PALETTE.stoneDark,
		FloorMaterial = Enum.Material.Cobblestone,
		RoofColor = PALETTE.roofSlate,
		Sign = "IGREJA DE SAO MIGUEL",
		Interior = function(inner)
			-- altar
			box(inner, cf, 0, 0.7, -9, 8, 2.6, 3, PALETTE.stone, Enum.Material.Marble)
			box(inner, cf, 0, 3.3, -9, 9, 0.4, 3.6, PALETTE.stoneDark, Enum.Material.Marble)
			box(inner, cf, 0, 3.7, -9, 0.5, 4.2, 0.5, PALETTE.gold, Enum.Material.Metal)
			box(inner, cf, 0, 5.2, -9, 2.6, 0.5, 0.5, PALETTE.gold, Enum.Material.Metal)
			-- sem espaço atrás/embaixo do altar: paredes invisíveis fecham o vão até a parede
			invisibleWall(inner, cf, 0, 0.7, -11.9, 11, 8, 3.8)
			invisibleWall(inner, cf, -5.6, 0.7, -9.9, 1.2, 8, 7.8)
			invisibleWall(inner, cf, 5.6, 0.7, -9.9, 1.2, 8, 7.8)
			candle(inner, cf, -3.6, -9)
			candle(inner, cf, 3.6, -9)
			-- bancos
			for row = 0, 3 do
				bench(inner, cf, -3.2, 2 + row * 4, 5)
				bench(inner, cf, 3.2, 2 + row * 4, 5)
			end
			-- vitrais
			stainedGlass(inner, cf, -13.6, 5, -4)
			stainedGlass(inner, cf, 13.6, 5, -4)
			stainedGlass(inner, cf, -13.6, 5, 4)
			stainedGlass(inner, cf, 13.6, 5, 4)
			banner(inner, cf, -10, -12, Color3.fromRGB(120, 40, 60))
			banner(inner, cf, 10, -12, Color3.fromRGB(120, 40, 60))
		end,
	})
	-- torre do sino
	box(parent, cf, 0, 0, -18, 10, 26, 10, PALETTE.stone, Enum.Material.Brick)
	box(parent, cf, 0, 26, -18, 12, 1.2, 12, PALETTE.roofSlate, Enum.Material.Slate)
	box(parent, cf, 0, 27.2, -18, 2, 5, 2, PALETTE.gold, Enum.Material.Metal)
	local bell = box(parent, cf, 0, 21, -18, 2.4, 3, 2.4, PALETTE.gold, Enum.Material.Metal)
	bell.Shape = Enum.PartType.Cylinder
end

local function buildTownHall(parent, position)
	parent = subfolder(parent, "Casa do Conselho")
	local cf = facingCFrame(position, "East")
	storyBuilding(parent, cf, {
		Width = 26,
		Depth = 24,
		Height = 14,
		DoorWidth = 6,
		WallColor = PALETTE.plasterCool,
		RoofColor = PALETTE.roofSlate,
		Sign = "CASA DO CONSELHO",
		Interior = function(inner)
			tableProp(inner, cf, 0, 0, 10, 4)
			for i = -2, 2 do
				chair(inner, cf, i * 2, 3.2)
				chair(inner, cf, i * 2, -3.2)
			end
			shelf(inner, cf, -10, -10, 6, 6)
			banner(inner, cf, 0, -11, PALETTE.clothRed)
			box(inner, cf, 8, 0.7, -6, 4, 3, 2, PALETTE.woodDark, Enum.Material.Wood)
			candle(inner, cf, 0, -10.5)
			candle(inner, cf, -8, 2)
		end,
	})
end

local function buildTavern(parent, position)
	parent = subfolder(parent, "Taverna")
	local cf = facingCFrame(position, "West")
	storyBuilding(parent, cf, {
		Width = 24,
		Depth = 22,
		Height = 13,
		DoorWidth = 6,
		WallColor = PALETTE.plasterWarm,
		RoofColor = PALETTE.roof,
		Sign = "O JAVALI DOURADO",
		Interior = function(inner)
			-- balcao
			box(inner, cf, -7, 0.7, -2, 2, 3.2, 12, PALETTE.wood, Enum.Material.WoodPlanks)
			box(inner, cf, -7, 3.9, -2, 2.4, 0.4, 12.4, PALETTE.woodDark, Enum.Material.Wood)
			barrel(inner, cf.Position + cf:VectorToWorldSpace(Vector3.new(-8, 0.5, 6)))
			barrel(inner, cf.Position + cf:VectorToWorldSpace(Vector3.new(-8, 0.5, 8)))
			tableProp(inner, cf, 4, -4, 4, 3)
			chair(inner, cf, 2.6, -4)
			chair(inner, cf, 5.4, -4)
			tableProp(inner, cf, 5, 3, 4, 3)
			chair(inner, cf, 3.6, 3)
			fireplace(inner, cf, 0, -10)
			candle(inner, cf, 4, -4)
			candle(inner, cf, -4, 4)
		end,
	})
end

local function buildBlacksmith(parent, position)
	parent = subfolder(parent, "Ferraria")
	local cf = facingCFrame(position, "West")
	storyBuilding(parent, cf, {
		Width = 22,
		Depth = 22,
		Height = 12,
		DoorWidth = 7,
		WallColor = PALETTE.stoneDark,
		WallMaterial = Enum.Material.Brick,
		FloorColor = PALETTE.stone,
		FloorMaterial = Enum.Material.Cobblestone,
		RoofColor = PALETTE.roofDark,
		Sign = "FERRARIA",
		Interior = function(inner)
			-- forja
			box(inner, cf, -7, 0.7, -6, 6, 4, 5, PALETTE.stoneDark, Enum.Material.Cobblestone)
			local fire = box(inner, cf, -7, 1.4, -6, 3.6, 2, 2.6, PALETTE.fire, Enum.Material.Neon)
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 140, 60)
			light.Range = 22
			light.Brightness = 1.6
			light.Parent = fire
			box(inner, cf, -7, 4.7, -6, 4, 1, 4, PALETTE.iron, Enum.Material.Metal)
			-- bigorna
			box(inner, cf, 4, 0.7, -3, 2, 2, 2, PALETTE.woodDark, Enum.Material.Wood)
			box(inner, cf, 4, 2.7, -3, 1.4, 1, 3.2, PALETTE.iron, Enum.Material.Metal)
			-- bancada e ferramentas
			box(inner, cf, 7, 0.7, 5, 2, 3, 8, PALETTE.wood, Enum.Material.WoodPlanks)
			for i = 0, 4 do
				box(inner, cf, 7.8, 3.7, 2 + i * 1.4, 0.2, 2.4, 0.4, PALETTE.iron, Enum.Material.Metal)
			end
			-- suporte de armas
			box(inner, cf, -8, 0.7, 7, 0.4, 6, 4, PALETTE.woodDark, Enum.Material.Wood)
			box(inner, cf, -7.6, 5, 7, 0.15, 0.4, 3.6, PALETTE.iron, Enum.Material.Metal)
		end,
	})
end

local function buildApothecary(parent, position)
	parent = subfolder(parent, "Boticario")
	local cf = facingCFrame(position, "East")
	storyBuilding(parent, cf, {
		Width = 22,
		Depth = 22,
		Height = 12,
		DoorWidth = 6,
		WallColor = PALETTE.plaster,
		RoofColor = PALETTE.roof,
		Sign = "BOTICARIO",
		Interior = function(inner)
			box(inner, cf, -6, 0.7, 5, 10, 3, 2, PALETTE.wood, Enum.Material.WoodPlanks)
			shelf(inner, cf, 7, -8, 8)
			shelf(inner, cf, 7, -3, 8)
			shelf(inner, cf, 7, 2, 8)
			local colors = {
				Color3.fromRGB(120, 200, 120),
				Color3.fromRGB(200, 90, 90),
				Color3.fromRGB(90, 140, 220),
				Color3.fromRGB(220, 200, 90),
			}
			for i = 0, 6 do
				bottle(inner, cf, 4.2 + (i % 3) * 2.4, 2.5, -8 + math.floor(i / 3) * 5, colors[i % #colors + 1])
			end
			-- caldeirao
			cylinder(
				inner,
				cf.Position + cf:VectorToWorldSpace(Vector3.new(-7, 0.5, -5)),
				2,
				2.4,
				PALETTE.iron,
				Enum.Material.Metal
			).CFrame = cf
				* CFrame.new(-7, 1.7, -5)
			box(inner, cf, -7, 2.5, -5, 3.2, 0.3, 3.2, Color3.fromRGB(90, 160, 90), Enum.Material.Neon)
			candle(inner, cf, -3, -6)
		end,
	})
end

local function buildInn(parent, position)
	parent = subfolder(parent, "Estalagem")
	local cf = facingCFrame(position, "North")
	storyBuilding(parent, cf, {
		Width = 24,
		Depth = 22,
		Height = 13,
		DoorWidth = 6,
		WallColor = PALETTE.plasterWarm,
		RoofColor = PALETTE.roofSlate,
		Sign = "ESTALAGEM DO VIAJANTE",
		Interior = function(inner)
			box(inner, cf, 7, 0.7, 6, 8, 3.2, 2, PALETTE.wood, Enum.Material.WoodPlanks)
			bed(inner, cf, -8, -6)
			bed(inner, cf, -8, 2)
			tableProp(inner, cf, 3, -5, 4, 3)
			chair(inner, cf, 3, -7)
			chair(inner, cf, 3, -3)
			candle(inner, cf, 0, 2)
			crate(inner, cf.Position + cf:VectorToWorldSpace(Vector3.new(8, 0.5, -8)))
		end,
	})
end

function buildLandmarks(parent, rng)
	buildChurch(parent, Vector3.new(0, 0, -50))
	buildTownHall(parent, Vector3.new(-50, 0, 0))
	buildTavern(parent, Vector3.new(50, 0, -14))
	buildBlacksmith(parent, Vector3.new(50, 0, 18))
	buildApothecary(parent, Vector3.new(-50, 0, 24))
	buildInn(parent, Vector3.new(24, 0, 50))
end

return CityBuilder

--[[
	EnemyRenderer - desenha os inimigos como sprites 2D pixel art (gerados por codigo com
	EditableImage) sempre de frente para a camera, com barra de vida, nome e aviso de ataque.
	O servidor so manda atributos (HP, State, Facing, Pattern...); o visual mora aqui.
	Cada tipo tem uma tira de quadros (parado, andando, preparo, golpe, atordoado e caido)
	e a animacao e escolhida pelo estado do inimigo.
]]

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.CombatConfig)
local SharedConfig = require(ReplicatedStorage.Shared.Config)
local PixelCanvas = require(ReplicatedStorage.Shared.Pixel.PixelCanvas)

local EnemyRenderer = {}
EnemyRenderer.__index = EnemyRenderer

local STUD = SharedConfig.StudsPerPixel
local OUTLINE = Color3.fromRGB(30, 20, 34)

local function lerpColor(a, b, t)
	return a:Lerp(b, math.clamp(t, 0, 1))
end

local function shade(color, factor)
	if factor >= 0 then
		return color:Lerp(Color3.new(1, 1, 1), factor)
	end
	return color:Lerp(Color3.new(0, 0, 0), -factor)
end

-- Elipse preenchida (coordenadas em pixels de arte).
local function ellipse(canvas, cx, cy, rx, ry, color, alpha)
	for y = -ry, ry do
		for x = -rx, rx do
			local nx, ny = x / rx, y / ry
			if nx * nx + ny * ny <= 1 then
				canvas:Set(cx + x, cy + y, color, alpha)
			end
		end
	end
end

-- Linha de 1 px entre dois pontos (membros, armas e alças).
local function stroke(canvas, x0, y0, x1, y1, color)
	local dx, dy = math.abs(x1 - x0), math.abs(y1 - y0)
	local sx = x0 < x1 and 1 or -1
	local sy = y0 < y1 and 1 or -1
	local err = dx - dy
	while true do
		canvas:Set(x0, y0, color)
		if x0 == x1 and y0 == y1 then
			break
		end
		local e2 = err * 2
		if e2 > -dy then
			err -= dy
			x0 += sx
		end
		if e2 < dx then
			err += dx
			y0 += sy
		end
	end
end

-- Linha grossa (membro): desloca na horizontal para pernas e bracos na vertical.
local function limb(canvas, x0, y0, x1, y1, thickness, color)
	local half = math.floor(thickness / 2)
	for offset = -half, thickness - half - 1 do
		stroke(canvas, x0 + offset, y0, x1 + offset, y1, color)
	end
end

-- Sombra no chao, desenhada depois do contorno para nao ganhar borda.
local function shadow(canvas, cx, cy, rx)
	ellipse(canvas, cx, cy, rx, 1, Color3.fromRGB(10, 8, 14), 110)
end

------------------------------------------------------------------------------ goblin

local G = {
	skin = Color3.fromRGB(104, 176, 84),
	light = Color3.fromRGB(142, 208, 116),
	dark = Color3.fromRGB(62, 116, 56),
	cloth = Color3.fromRGB(124, 78, 52),
	clothDark = Color3.fromRGB(84, 50, 40),
	eye = Color3.fromRGB(255, 226, 96),
	blade = Color3.fromRGB(206, 216, 228),
	handle = Color3.fromRGB(104, 66, 38),
	foot = Color3.fromRGB(110, 70, 44),
	tooth = Color3.fromRGB(240, 236, 214),
}

local function goblinPose(anim, index)
	local pose = { bob = 0, legA = 0, legB = 0, lean = 0, arm = "rest" }
	if anim == "Idle" then
		pose.bob = index
	elseif anim == "Walk" then
		local phase = ({ { -2, 2, 0 }, { -1, 1, 1 }, { 2, -2, 0 }, { 1, -1, 1 } })[index + 1]
		pose.legA, pose.legB, pose.bob = phase[1], phase[2], phase[3]
	elseif anim == "Windup" then
		pose.lean, pose.bob, pose.arm = -1, 1, "up"
	elseif anim == "Strike" then
		pose.lean, pose.arm = 2, "thrust"
	elseif anim == "Stagger" then
		pose.lean, pose.bob, pose.arm = -2, 1, "flail"
	end
	return pose
end

local function drawGoblin(canvas, anim, index)
	if anim == "Dead" then
		ellipse(canvas, 9, 19, 6, 2, G.dark)
		ellipse(canvas, 12, 17, 3, 2, G.skin)
		canvas:Fill(14, 16, 2, 1, G.skin)
		canvas:Set(11, 16, G.eye)
		canvas:Set(13, 16, G.eye)
		canvas:Fill(8, 20, 3, 1, G.cloth)
		stroke(canvas, 2, 20, 6, 18, G.blade)
		canvas:Fill(1, 20, 2, 1, G.handle)
		return
	end

	local pose = goblinPose(anim, index)
	local cx = 9 + pose.lean
	local hip = 14 + pose.bob
	local headY = 5 + pose.bob

	-- pernas curtas
	limb(canvas, cx - 2, hip, cx - 3 + pose.legA, 19, 2, G.dark)
	canvas:Fill(cx - 4 + pose.legA, 19, 3, 2, G.foot)
	limb(canvas, cx + 2, hip, cx + 3 + pose.legB, 19, 2, G.skin)
	canvas:Fill(cx + 2 + pose.legB, 19, 3, 2, G.foot)

	-- tunica rasgada e barriga
	canvas:Fill(cx - 3, hip - 4, 6, 5, G.cloth)
	canvas:Fill(cx - 3, hip - 1, 6, 2, G.skin)
	canvas:Fill(cx - 3, hip + 1, 6, 1, G.clothDark)

	-- braco esquerdo (sem arma)
	limb(canvas, cx - 3, hip - 3, cx - 5, hip + 1, 2, G.dark)

	-- cabeca e orelhas pontudas
	ellipse(canvas, cx, headY, 3, 3, G.skin)
	ellipse(canvas, cx, headY - 1, 2, 2, G.light, 140)
	canvas:Fill(cx - 6, headY - 2, 3, 1, G.skin)
	canvas:Fill(cx - 7, headY - 3, 2, 1, G.skin)
	canvas:Fill(cx + 4, headY - 2, 3, 1, G.skin)
	canvas:Fill(cx + 6, headY - 3, 2, 1, G.skin)

	-- olhos, boca e dente
	canvas:Fill(cx - 2, headY, 1, 1, G.eye)
	canvas:Fill(cx + 1, headY, 1, 1, G.eye)
	canvas:Fill(cx - 1, headY + 2, 2, 1, G.clothDark)
	canvas:Set(cx, headY + 2, G.tooth)

	-- braco da adaga
	local handX, handY, tipX, tipY
	if pose.arm == "up" then
		handX, handY, tipX, tipY = cx + 2, headY - 2, cx + 2, headY - 5
	elseif pose.arm == "thrust" then
		handX, handY, tipX, tipY = cx + 4, hip - 2, cx + 8, hip - 2
	elseif pose.arm == "flail" then
		handX, handY, tipX, tipY = cx - 4, headY, cx - 6, headY - 3
	else
		handX, handY, tipX, tipY = cx + 4, hip - 1, cx + 6, hip + 3
	end
	limb(canvas, cx + 3, hip - 3, handX, handY, 2, G.skin)
	stroke(canvas, handX, handY, tipX, tipY, G.blade)
	canvas:Set(handX, handY, G.handle)
end

------------------------------------------------------------------------------ cavaleiro

local K = {
	steel = Color3.fromRGB(178, 186, 198),
	steelLight = Color3.fromRGB(222, 228, 238),
	steelDark = Color3.fromRGB(108, 116, 136),
	visor = Color3.fromRGB(24, 20, 28),
	cloth = Color3.fromRGB(150, 52, 58),
	clothDark = Color3.fromRGB(96, 34, 40),
	gold = Color3.fromRGB(226, 192, 126),
	plume = Color3.fromRGB(190, 60, 70),
	plumeLight = Color3.fromRGB(232, 108, 112),
}

local function knightPose(anim, index)
	local pose = { bob = 0, legA = 0, legB = 0, lean = 0, arm = "rest", shield = 0 }
	if anim == "Idle" then
		pose.bob = index
	elseif anim == "Walk" then
		local phase = ({ { -2, 2, 0 }, { -1, 1, 1 }, { 2, -2, 0 }, { 1, -1, 1 } })[index + 1]
		pose.legA, pose.legB, pose.bob = phase[1], phase[2], phase[3]
	elseif anim == "Windup" then
		pose.lean, pose.arm = -1, "up"
	elseif anim == "Strike" then
		pose.lean, pose.arm = 1, "thrust"
	elseif anim == "Stagger" then
		pose.lean, pose.bob, pose.arm, pose.shield = -2, 1, "up", -1
	end
	return pose
end

local function drawKnight(canvas, anim, index)
	if anim == "Dead" then
		ellipse(canvas, 12, 26, 8, 3, K.steelDark)
		ellipse(canvas, 17, 24, 4, 3, K.steel)
		canvas:Fill(17, 23, 3, 1, K.visor)
		ellipse(canvas, 5, 25, 3, 3, K.steelDark)
		ellipse(canvas, 5, 25, 2, 2, K.steel)
		canvas:Fill(5, 24, 1, 3, K.gold)
		stroke(canvas, 17, 28, 23, 23, K.steelLight)
		canvas:Set(16, 28, K.gold)
		canvas:Fill(10, 27, 4, 1, K.cloth)
		return
	end

	local pose = knightPose(anim, index)
	local cx = 12 + pose.lean
	local hip = 22 + pose.bob
	local top = 4 + pose.bob

	-- pernas e botas
	limb(canvas, cx - 2, hip, cx - 3 + pose.legA, 27, 2, K.steelDark)
	canvas:Fill(cx - 4 + pose.legA, 27, 3, 2, K.steel)
	limb(canvas, cx + 2, hip, cx + 3 + pose.legB, 27, 2, K.steelDark)
	canvas:Fill(cx + 2 + pose.legB, 27, 3, 2, K.steel)

	-- saia de malha e cinto
	canvas:Fill(cx - 4, hip - 2, 8, 3, K.cloth)
	canvas:Fill(cx - 4, hip - 1, 8, 1, K.clothDark)
	canvas:Fill(cx - 5, hip - 3, 10, 1, K.clothDark)
	canvas:Fill(cx - 1, hip - 3, 2, 1, K.gold)

	-- peitoral com emblema
	canvas:Fill(cx - 5, hip - 10, 10, 8, K.steel)
	canvas:Fill(cx - 5, hip - 10, 10, 1, K.steelLight)
	canvas:Fill(cx - 5, hip - 4, 10, 1, K.steelDark)
	canvas:Fill(cx - 1, hip - 8, 2, 3, K.gold)
	canvas:Set(cx, hip - 9, K.gold)

	-- ombreiras
	ellipse(canvas, cx - 6, hip - 9, 2, 2, K.steelDark)
	ellipse(canvas, cx + 6, hip - 9, 2, 2, K.steelDark)

	-- escudo
	local sy = hip - 6 + pose.shield
	ellipse(canvas, cx - 8, sy, 3, 4, K.steelDark)
	ellipse(canvas, cx - 8, sy, 2, 3, K.steel)
	canvas:Fill(cx - 8, sy - 1, 1, 3, K.gold)

	-- elmo com viseira e pluma
	ellipse(canvas, cx, top + 3, 4, 4, K.steel)
	ellipse(canvas, cx, top + 2, 3, 2, K.steelLight, 130)
	canvas:Fill(cx - 3, top + 3, 6, 1, K.visor)
	canvas:Fill(cx - 1, top - 2, 3, 5, K.plume)
	canvas:Fill(cx, top - 3, 2, 2, K.plumeLight)

	-- braco e espada
	local handX, handY, tipX, tipY
	if pose.arm == "up" then
		handX, handY, tipX, tipY = cx + 6, top + 3, cx + 8, top - 5
	elseif pose.arm == "thrust" then
		handX, handY, tipX, tipY = cx + 6, hip - 6, cx + 11, hip - 6
	else
		handX, handY, tipX, tipY = cx + 6, hip - 6, cx + 8, hip + 1
	end
	limb(canvas, cx + 5, hip - 9, handX, handY, 2, K.steelDark)
	stroke(canvas, handX, handY, tipX, tipY, K.steelLight)
	canvas:Fill(handX - 1, handY, 3, 1, K.gold)
	canvas:Set(handX, handY + 1, K.gold)
end

------------------------------------------------------------------------------ ogro (chefe)

local O = {
	skin = Color3.fromRGB(150, 170, 96),
	light = Color3.fromRGB(186, 202, 126),
	dark = Color3.fromRGB(102, 122, 66),
	belly = Color3.fromRGB(206, 196, 140),
	cloth = Color3.fromRGB(112, 80, 52),
	clothDark = Color3.fromRGB(76, 52, 36),
	hair = Color3.fromRGB(70, 52, 40),
	tusk = Color3.fromRGB(238, 232, 206),
	eye = Color3.fromRGB(255, 222, 96),
	wood = Color3.fromRGB(126, 88, 52),
	woodDark = Color3.fromRGB(82, 56, 36),
	foot = Color3.fromRGB(88, 104, 58),
}

local function ogrePose(anim, index)
	local pose = { bob = 0, legA = 0, legB = 0, lean = 0, club = "rest" }
	if anim == "Idle" then
		pose.bob = index
	elseif anim == "Walk" then
		local phase = ({ { -3, 3, 0 }, { -1, 1, 2 }, { 3, -3, 0 }, { 1, -1, 2 } })[index + 1]
		pose.legA, pose.legB, pose.bob = phase[1], phase[2], phase[3]
	elseif anim == "Windup" then
		pose.lean, pose.bob, pose.club = -1, 1, "up"
	elseif anim == "Strike" then
		pose.lean, pose.club = 2, "smash"
	elseif anim == "Stagger" then
		pose.lean, pose.bob, pose.club = -3, 2, "loose"
	end
	return pose
end

local function drawOgre(canvas, anim, index)
	if anim == "Dead" then
		ellipse(canvas, 20, 42, 13, 4, O.dark)
		ellipse(canvas, 28, 39, 6, 4, O.skin)
		ellipse(canvas, 28, 39, 4, 2, O.belly, 180)
		canvas:Fill(24, 37, 2, 1, O.eye)
		canvas:Fill(30, 37, 2, 1, O.eye)
		stroke(canvas, 6, 45, 13, 40, O.wood)
		ellipse(canvas, 6, 45, 3, 3, O.woodDark)
		canvas:Fill(16, 44, 4, 1, O.cloth)
		return
	end

	local pose = ogrePose(anim, index)
	local cx = 20 + pose.lean
	local bob = pose.bob
	local hip = 36 + bob
	local belly = 26 + bob
	local headY = 10 + bob

	-- pernas grossas
	limb(canvas, cx - 4, hip, cx - 5 + pose.legA, 44, 4, O.dark)
	canvas:Fill(cx - 7 + pose.legA, 44, 5, 2, O.foot)
	limb(canvas, cx + 4, hip, cx + 5 + pose.legB, 44, 4, O.skin)
	canvas:Fill(cx + 4 + pose.legB, 44, 5, 2, O.foot)

	-- tanga
	canvas:Fill(cx - 6, hip - 3, 12, 4, O.cloth)
	canvas:Fill(cx - 6, hip + 1, 12, 1, O.clothDark)

	-- barriga e peitoral
	ellipse(canvas, cx, belly, 10, 10, O.skin)
	ellipse(canvas, cx, belly + 2, 8, 7, O.belly, 230)
	ellipse(canvas, cx, belly - 8, 11, 6, O.skin)
	ellipse(canvas, cx, belly - 9, 8, 4, O.light, 110)

	-- cabeca
	ellipse(canvas, cx, headY, 6, 5, O.skin)
	ellipse(canvas, cx, headY - 1, 4, 3, O.light, 110)
	ellipse(canvas, cx - 7, headY + 1, 2, 2, O.skin)
	ellipse(canvas, cx + 7, headY + 1, 2, 2, O.skin)
	canvas:Fill(cx - 2, headY - 6, 4, 2, O.hair)
	canvas:Fill(cx - 4, headY - 2, 3, 1, O.hair)
	canvas:Fill(cx + 2, headY - 2, 3, 1, O.hair)
	canvas:Fill(cx - 3, headY - 1, 2, 1, O.eye)
	canvas:Fill(cx + 2, headY - 1, 2, 1, O.eye)
	canvas:Fill(cx - 1, headY + 1, 3, 2, O.dark)
	canvas:Fill(cx - 4, headY + 3, 1, 2, O.tusk)
	canvas:Fill(cx + 4, headY + 3, 1, 2, O.tusk)

	-- braco esquerdo (punho)
	limb(canvas, cx - 9, belly - 8, cx - 12, belly + 2, 4, O.dark)
	ellipse(canvas, cx - 12, belly + 3, 3, 3, O.dark)

	-- braco direito com clava
	local handX, handY, tipX, tipY
	if pose.club == "up" then
		handX, handY, tipX, tipY = cx + 11, belly - 13, cx + 14, belly - 20
	elseif pose.club == "smash" then
		handX, handY, tipX, tipY = cx + 9, belly + 3, cx + 2, belly + 15
	elseif pose.club == "loose" then
		handX, handY, tipX, tipY = cx + 12, belly, cx + 15, belly + 9
	else
		handX, handY, tipX, tipY = cx + 10, belly - 2, cx + 13, belly + 9
	end
	limb(canvas, cx + 9, belly - 8, handX, handY, 4, O.skin)
	ellipse(canvas, handX, handY, 2, 2, O.dark)
	stroke(canvas, handX, handY, tipX, tipY, O.wood)
	stroke(canvas, handX + 1, handY, tipX + 1, tipY, O.woodDark)
	ellipse(canvas, tipX, tipY, 4, 3, O.wood)
	ellipse(canvas, tipX, tipY, 3, 2, O.woodDark, 170)
end

------------------------------------------------------------------------------ quadros

local CREATURES = {
	Grunt = { Width = 18, Height = 22, Draw = drawGoblin, ShadowX = 9, ShadowY = 21, ShadowR = 5 },
	Brute = { Width = 24, Height = 30, Draw = drawKnight, ShadowX = 12, ShadowY = 29, ShadowR = 6 },
	Boss = { Width = 40, Height = 48, Draw = drawOgre, ShadowX = 20, ShadowY = 47, ShadowR = 11 },
}

local ANIMATIONS = {
	Idle = { Count = 2 },
	Walk = { Count = 4 },
	Windup = { Count = 1 },
	Strike = { Count = 1 },
	Stagger = { Count = 1 },
	Dead = { Count = 1 },
}

local ANIMATION_ORDER = { "Idle", "Walk", "Windup", "Strike", "Stagger", "Dead" }

local sheets = {}

local function buildSheet(typeName)
	local creature = CREATURES[typeName] or CREATURES.Grunt
	local frames = {}
	local animations = {}
	for _, anim in ipairs(ANIMATION_ORDER) do
		animations[anim] = {}
		for index = 0, ANIMATIONS[anim].Count - 1 do
			local canvas = PixelCanvas.new(creature.Width, creature.Height)
			creature.Draw(canvas, anim, index)
			canvas:AddOutline(OUTLINE)
			shadow(canvas, creature.ShadowX, creature.ShadowY, creature.ShadowR)
			table.insert(frames, canvas)
			table.insert(animations[anim], #frames - 1)
		end
	end

	local strip = PixelCanvas.new(creature.Width * #frames, creature.Height)
	for index, canvas in ipairs(frames) do
		strip:Blit(canvas, (index - 1) * creature.Width, 0)
	end

	return {
		Image = strip:ToEditableImage(),
		FrameSize = Vector2.new(creature.Width, creature.Height),
		Animations = animations,
	}
end

local function getSheet(typeName)
	if not sheets[typeName] then
		sheets[typeName] = buildSheet(typeName)
	end
	return sheets[typeName]
end

-- Exposto para inspecionar a arte no Studio durante os testes de pixel.
function EnemyRenderer.GetSheet(typeName)
	return getSheet(typeName)
end

local function pickAnimation(state)
	if state == "Windup" or state == "PhaseTransition" then
		return "Windup", 1
	elseif state == "Strike" then
		return "Strike", 1
	elseif state == "Stagger" then
		return "Stagger", 1
	elseif state == "Dead" then
		return "Dead", 1
	elseif state == "Chase" then
		return "Walk", 8
	end
	return "Idle", 2
end

------------------------------------------------------------------------------ anel de telegrafia

local ringImage

local function getRingImage()
	if not ringImage then
		local canvas = PixelCanvas.new(64, 64)
		for angle = 0, 359 do
			local rad = math.rad(angle)
			local x = math.floor(32 + math.cos(rad) * 30 + 0.5)
			local y = math.floor(32 + math.sin(rad) * 30 + 0.5)
			canvas:Fill(x - 1, y - 1, 3, 3, Color3.fromRGB(255, 70, 70), 220)
		end
		ringImage = canvas:ToEditableImage()
	end
	return ringImage
end

------------------------------------------------------------------------------ entradas

function EnemyRenderer.new()
	local self = setmetatable({ Entries = {}, Folder = nil }, EnemyRenderer)
	self.Folder = Workspace:FindFirstChild("Enemies")
	if not self.Folder then
		self.Folder = Instance.new("Folder")
		self.Folder.Name = "Enemies"
		self.Folder.Parent = Workspace
	end
	return self
end

function EnemyRenderer:_createEntry(enemyPart)
	local typeName = enemyPart:GetAttribute("EnemyType") or "Grunt"
	local def = Config.Enemies[typeName]
	local sheet = getSheet(typeName)
	local frameSize = sheet.FrameSize
	local widthStuds = frameSize.X * STUD
	local heightStuds = frameSize.Y * STUD

	local holder = Instance.new("Part")
	holder.Name = "Sprite_" .. enemyPart.Name
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.CastShadow = false
	holder.Transparency = 1
	holder.Size = Vector3.new(widthStuds, heightStuds, 0.05)

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 16
	gui.LightInfluence = 0
	gui.Adornee = holder
	gui.Parent = holder

	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.ImageContent = Content.fromObject(sheet.Image)
	label.ImageRectSize = frameSize
	label.ImageRectOffset = Vector2.zero
	label.Parent = gui
	holder.Parent = Workspace

	-- barra de vida + nome
	local bar = Instance.new("BillboardGui")
	bar.Name = "HealthBar"
	bar.Size = UDim2.fromOffset(90, 18)
	bar.StudsOffsetWorldSpace = Vector3.new(0, def.Height + 0.6, 0)
	bar.AlwaysOnTop = true
	bar.MaxDistance = 120
	bar.Parent = enemyPart

	local back = Instance.new("Frame")
	back.Size = UDim2.new(1, 0, 0, 7)
	back.Position = UDim2.new(0, 0, 1, -7)
	back.BackgroundColor3 = Color3.fromRGB(20, 12, 18)
	back.BorderSizePixel = 0
	back.Parent = bar

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(210, 60, 60)
	fill.BorderSizePixel = 0
	fill.Parent = back

	local name = Instance.new("TextLabel")
	name.Size = UDim2.new(1, 0, 0, 10)
	name.BackgroundTransparency = 1
	name.Font = Enum.Font.Arcade
	name.TextSize = 9
	name.TextColor3 = Color3.new(1, 1, 1)
	name.TextStrokeTransparency = 0.4
	name.Text = def.DisplayName
	name.Parent = bar

	-- anel de telegrafia no chao
	local ring = Instance.new("Part")
	ring.Name = "Telegraph"
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Transparency = 1
	ring.Size = Vector3.new(6, 0.1, 6)
	ring.Position = Vector3.new(enemyPart.Position.X, 0.1, enemyPart.Position.Z)
	local ringGui = Instance.new("SurfaceGui")
	ringGui.Face = Enum.NormalId.Top
	ringGui.Enabled = false
	ringGui.Adornee = ring
	ringGui.Parent = ring
	local ringImageLabel = Instance.new("ImageLabel")
	ringImageLabel.BackgroundTransparency = 1
	ringImageLabel.Size = UDim2.fromScale(1, 1)
	ringImageLabel.ImageContent = Content.fromObject(getRingImage())
	ringImageLabel.ResampleMode = Enum.ResamplerMode.Pixelated
	ringImageLabel.Parent = ringGui
	ring.Parent = Workspace

	local entry = {
		Enemy = enemyPart,
		Holder = holder,
		Label = label,
		Bar = bar,
		BarFill = fill,
		Ring = ring,
		RingGui = ringGui,
		RingLabel = ringImageLabel,
		Sheet = sheet,
		FrameIndex = -1,
		AnimationOffset = math.random() * 16,
		DeathTime = nil,
		Type = typeName,
	}

	local function refreshHealth()
		local hp = enemyPart:GetAttribute("HP") or 0
		local maxHp = enemyPart:GetAttribute("MaxHP") or 1
		fill.Size = UDim2.fromScale(math.clamp(hp / maxHp, 0, 1), 1)
	end
	refreshHealth()
	enemyPart:GetAttributeChangedSignal("HP"):Connect(refreshHealth)

	return entry
end

function EnemyRenderer:_destroyEntry(entry)
	if entry.Holder then
		entry.Holder:Destroy()
	end
	if entry.Ring then
		entry.Ring:Destroy()
	end
end

function EnemyRenderer:Update()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local camCFrame = camera.CFrame
	local look = camCFrame.LookVector
	local up = camCFrame.UpVector
	local now = workspace:GetServerTimeNow()

	-- remove entradas de inimigos que sumiram
	for enemyPart, entry in pairs(self.Entries) do
		if not enemyPart.Parent then
			self:_destroyEntry(entry)
			self.Entries[enemyPart] = nil
		end
	end

	for _, enemyPart in ipairs(self.Folder:GetChildren()) do
		if enemyPart:IsA("BasePart") and enemyPart:GetAttribute("EnemyType") then
			local entry = self.Entries[enemyPart]
			if not entry then
				entry = self:_createEntry(enemyPart)
				self.Entries[enemyPart] = entry
			end

			local state = enemyPart:GetAttribute("State") or "Chase"
			local def = Config.Enemies[entry.Type]
			local center = enemyPart.Position + Vector3.new(0, def.Height * 0.5, 0)
			entry.Holder.CFrame = CFrame.lookAt(center, center + look, up)

			-- quadro da animacao pelo estado
			local anim, fps = pickAnimation(state)
			local frames = entry.Sheet.Animations[anim]
			local frame = frames[math.floor((now + entry.AnimationOffset) * fps) % #frames + 1]
			if frame ~= entry.FrameIndex then
				entry.FrameIndex = frame
				entry.Label.ImageRectOffset = Vector2.new(frame * entry.Sheet.FrameSize.X, 0)
			end

			-- cor/efeitos por estado
			local tint = Color3.new(1, 1, 1)
			local ringOn = false
			local ringScale = def.Range * 2
			if state == "Windup" then
				local pulse = 0.5 + 0.5 * math.sin(now * 18)
				tint = lerpColor(Color3.new(1, 1, 1), Color3.fromRGB(255, 90, 90), 0.45 + pulse * 0.4)
				ringOn = true
				if enemyPart:GetAttribute("Pattern") == "Slam" then
					local slam = enemyPart:GetAttribute("SlamCenter")
					if slam then
						entry.Ring.Position = Vector3.new(slam.X, 0.1, slam.Z)
					end
					ringScale = 18
				else
					entry.Ring.Position = Vector3.new(enemyPart.Position.X, 0.1, enemyPart.Position.Z)
				end
			elseif state == "Strike" then
				tint = Color3.new(1, 1, 1)
			elseif state == "Stagger" then
				tint = Color3.fromRGB(150, 190, 255)
			elseif state == "PhaseTransition" then
				tint = Color3.fromRGB(255, 220, 120)
				ringOn = true
				ringScale = 32
				entry.Ring.Position = Vector3.new(enemyPart.Position.X, 0.1, enemyPart.Position.Z)
			end

			entry.Label.ImageColor3 = tint
			entry.RingGui.Enabled = ringOn
			if ringOn then
				entry.RingLabel.ImageTransparency = 0.25 + 0.2 * math.sin(now * 14)
				entry.Ring.Size = Vector3.new(ringScale, 0.1, ringScale)
			end

			if state == "Dead" then
				if not entry.DeathTime then
					entry.DeathTime = now
				end
				local fade = math.clamp((now - entry.DeathTime) / 0.8, 0, 1)
				entry.Label.ImageTransparency = fade
				entry.Bar.Enabled = false
			end
		end
	end
end

function EnemyRenderer:Start()
	return RunService.RenderStepped:Connect(function()
		self:Update()
	end)
end

return EnemyRenderer

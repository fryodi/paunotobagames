--[[
	CharacterSprites - protagonista em pixel art gerado por codigo (modelo novo, 16 x 32 px).

	Grade da sheet: linhas = animacao x direcao; colunas = quadros.
	  base : Idle, Walk, Run, Roll, Attack, Pickup, Hurt, Death
	  extras: AttackHeavy dividindo a linha de Attack, GetUp dividindo a linha de Death
	  armada: mesma grade com a espada na mao (outro ImageLabel no renderer)

	O corpo e montado por um rig proprio: cabeca 12x12 com cabelo em camadas, tronco de
	camiseta, bracos articulados no cotovelo e pernas articuladas no joelho. A direita
	(Right) e o espelho da esquerda (Left). Toda a arte sai daqui: nenhum asset externo.
]]

local Config = require(script.Parent.Parent.Config)
local PixelCanvas = require(script.Parent.PixelCanvas)

local C = Color3.fromRGB

-- Paleta base. ProfileConfig troca cabelo, pele, camisa e calca antes de gerar.
local PAL = {
	H = C(46, 34, 30),
	h = C(84, 62, 52), -- cabelo / brilho
	S = C(247, 206, 164),
	s = C(224, 164, 124), -- pele / sombra
	E = C(30, 24, 40),
	B = C(236, 148, 132), -- olho / bochecha
	T = C(38, 36, 42),
	t = C(24, 22, 28),
	U = C(62, 58, 68), -- camiseta / gola / manga
	Y = C(236, 178, 60),
	y = C(194, 136, 40), -- detalhe dourado
	P = C(62, 62, 72),
	p = C(44, 44, 52), -- calca
	K = C(26, 24, 30),
	k = C(50, 48, 56), -- bota
	L = C(232, 236, 244),
	M = C(176, 182, 196),
	D = C(116, 124, 142), -- lamina
	G = C(236, 190, 80),
	W = C(120, 82, 54), -- guarda / cabo
	V = C(150, 46, 44),
	v = C(104, 30, 32), -- capa / sombra
}
local OUTLINE = C(34, 22, 30)

local DEFAULT_LOOK = {
	HasHair = true,
	HasOutfit = true,
	HasPants = true,
	HasBoots = true,
	HasCape = false,
}

local DIRECTIONS = { "Down", "Up", "Left", "Right" }
local ANIMATIONS = { "Idle", "Walk", "Run", "Roll", "Attack", "Pickup", "Hurt", "Death" }
local EXTRA_ANIMATIONS = {
	AttackHeavy = { Host = "Attack", Start = 5 },
	GetUp = { Host = "Death", Start = 8 },
	Ride = { Host = "Pickup", Start = 5 },
	Attack2 = { Host = "Attack", Start = 12 },
	Attack3 = { Host = "Attack", Start = 17 },
	HeavyCharge = { Host = "Attack", Start = 23 },
}
-- Extras da sheet armada: dividem a linha do ataque com espada (sem estourar 1024 px).
local ARMED_EXTRA = {
	AttackSword2 = { Host = "AttackSword", Start = 8, Pose = "Attack2" },
	AttackSword3 = { Host = "AttackSword", Start = 16, Pose = "Attack3" },
	AttackSwordCharge = { Host = "AttackSword", Start = 24, Pose = "HeavyCharge" },
}
local ARMED_ANIMATIONS = {
	"IdleSword",
	"WalkSword",
	"RunSword",
	"AttackSword",
	"AttackSwordHeavy",
	"AttackSwordDash",
	"HurtSword",
	"DeathSword",
}

local FRAME_W, FRAME_H = Config.Character.FrameWidth, Config.Character.FrameHeight
local FOOT = 29 -- ultima linha das botas

local function mergeLook(overrides)
	local look = {}
	for key, value in pairs(DEFAULT_LOOK) do
		look[key] = value
	end
	if overrides then
		for key, value in pairs(overrides) do
			look[key] = value
		end
	end
	return look
end

-- Sem certas camadas, as pecas correspondentes viram tom de pele.
local function lookPalette(look)
	if look.HasHair and look.HasOutfit and look.HasPants and look.HasBoots then
		return PAL
	end
	local palette = {}
	for key, value in pairs(PAL) do
		palette[key] = value
	end
	if not look.HasHair then
		palette.H, palette.h = PAL.S, PAL.s
	end
	if not look.HasOutfit then
		palette.T, palette.t, palette.U = PAL.S, PAL.s, PAL.S
		palette.Y, palette.y = PAL.S, PAL.s
	end
	if not look.HasPants then
		palette.P, palette.p = PAL.S, PAL.s
	end
	if not look.HasBoots then
		palette.K, palette.k = PAL.S, PAL.s
	end
	return palette
end

---------------------------------------------------------------- cabecas (12 x 12)

local HEAD_DOWN = {
	"....HHHH....",
	"..HHHHHHHH..",
	".HHhhhHHHHH.",
	".HHHHHHHHHH.",
	"HHHHHHHHHHHH",
	"HHHSSSSSSHHH",
	"HHSSSSSSSSHH",
	"HSSSSSSSSSSH",
	"HSSESSSSESSH",
	"HSSESSSSESSH",
	"HSSSSsSSSSSH",
	".SSBSSSSBSS.",
}
local HEAD_UP = {
	"....HHHH....",
	"..HHHHHHHH..",
	".HHHHhhHHHH.",
	".HHHHHHHHHH.",
	"HHHHHHHHHHHH",
	"HHHHhHHHHHHH",
	"HHHHHHHHHHHH",
	"HHHHHHHHHHHH",
	"HHHHHHHHHHHH",
	"HHHHHHHHHHHH",
	"HHHHHHHHHHHH",
	".HHHHHHHHHH.",
}
local HEAD_LEFT = { -- olhando para a esquerda
	".....HHHHH..",
	"...HHHHHHHH.",
	"..HHhhHHHHHH",
	".HHHHHHHHHHH",
	"HHHHHHHHHHHH",
	"HHHHHHHHHHHH",
	"SSSHHHHHHHHH",
	"SSSHHHHHHHHH",
	"SESHHHHHsHHH",
	"SESHHHHHsHHH",
	"SSBHHHHHHHHH",
	".SSSHHHHHH..",
}

-- Cabelo raspado: maquina 1, rosto de fora.
local BUZZ_DOWN = {
	"....HHHH....",
	"..HHhhHHHH..",
	".HHHHHHHHHH.",
	".HHHHHHHHHH.",
	"HHHHHHHHHHHH",
	"HHSSSSSSSSHH",
	"HSSSSSSSSSSH",
	"SSSSSSSSSSSS",
	"SSESSSSSSESS",
	"SSESSSSSSESS",
	"SSSSSsSSSSSS",
	".SSBSSSSBSS.",
}
local BUZZ_UP = {
	"....HHHH....",
	"..HHhhHHHH..",
	".HHHHHHHHHH.",
	".HHHHHHHHHH.",
	"HHHHHHHHHHHH",
	"HHHHHHHHHHHH",
	"HHHHHHHHHHHH",
	"HHHHHHHHHHHH",
	"HHHHHHHHHHHH",
	"HHHHHHHHHHHH",
	"HHHHHHHHHHHH",
	".HHHHHHHHHH.",
}
local BUZZ_LEFT = {
	".....HHHHH..",
	"...HHHHHHHH.",
	"..HHhhHHHHHH",
	".HHHHHHHHHHH",
	"HHHHHHHHHHHH",
	"HHHHHHHHHHHH",
	"SSHHHHHHHHHH",
	"SSHHHHHHHHHH",
	"SESHHHHHsHHH",
	"SESHHHHHsHHH",
	"SBBHHHHHHHHH",
	".SSHHHHHHH..",
}

-- Cabeca sem cabelo (quando a skin nao tem cabelo): so pele, com olhos.
local BALD_DOWN = {
	"....SSSS....",
	"..SSSSSSSS..",
	".SSSSSSSSSS.",
	".SSSSSSSSSS.",
	"SSSSSSSSSSSS",
	"SSSSSSSSSSSS",
	"SSSSSSSSSSSS",
	"SSSSSSSSSSSS",
	"SSESSSSSSESS",
	"SSESSSSSSESS",
	"SSSSSsSSSSSS",
	".SSBSSSSBSS.",
}
local BALD_UP = {
	"....SSSS....",
	"..SSSSSSSS..",
	".SSSSSSSSSS.",
	".SSSSSSSSSS.",
	"SSSSSSSSSSSS",
	"SSSSSSSSSSSS",
	"SSSSSSSSSSSS",
	"SSSSSSSSSSSS",
	"SSSSSSSSSSSS",
	"SSSSSSSSSSSS",
	"SSSSSSSSSSSS",
	".SSSSSSSSSS.",
}
local BALD_LEFT = {
	".....SSSSS..",
	"...SSSSSSSS.",
	"..SSSSSSSSSS",
	".SSSSSSSSSSS",
	"SSSSSSSSSSSS",
	"SSSSSSSSSSSS",
	"SSSSSSSSSSSS",
	"SSSSSSSSSSSS",
	"SESSSSSSsSSS",
	"SESSSSSSsSSS",
	"SBBSSSSSSSSS",
	".SSSSSSSSS..",
}

-- Fios extras por estilo (coordenadas a partir do canto da cabeca).
local HAIR_EXTRAS = {
	Grande = {
		Down = { { -1, 2 }, { -1, 3 }, { -1, 4 }, { 12, 2 }, { 12, 3 }, { 12, 4 }, { 3, 12 }, { 4, 12 }, { 7, 12 }, { 8, 12 } },
		Up = { { -1, 2 }, { -1, 3 }, { -1, 4 }, { 12, 2 }, { 12, 3 }, { 12, 4 }, { 3, 12 }, { 4, 12 }, { 7, 12 }, { 8, 12 } },
		Left = { { 11, 2 }, { 11, 3 }, { 11, 4 }, { 3, 12 }, { 4, 12 } },
	},
	Abaixo = {
		Down = { { -1, 3 }, { -1, 4 }, { -1, 5 }, { 12, 3 }, { 12, 4 }, { 12, 5 }, { 2, 12 }, { 3, 12 }, { 8, 12 }, { 9, 12 }, { 3, 13 }, { 8, 13 } },
		Up = { { -1, 3 }, { -1, 4 }, { -1, 5 }, { 12, 3 }, { 12, 4 }, { 12, 5 }, { 2, 12 }, { 3, 12 }, { 8, 12 }, { 9, 12 }, { 3, 13 }, { 8, 13 } },
		Left = { { 11, 3 }, { 11, 4 }, { 11, 5 }, { 2, 12 }, { 3, 12 }, { 3, 13 } },
	},
	Franja = {
		Down = { { 3, 5 }, { 4, 5 }, { 5, 5 }, { 6, 5 }, { 7, 5 }, { 8, 5 }, { 3, 6 }, { 8, 6 } },
		Up = {},
		Left = { { 1, 5 }, { 2, 5 }, { 3, 5 }, { 4, 5 }, { 5, 5 }, { 1, 6 } },
	},
	Espetado = {
		Down = { { 2, -1 }, { 5, -1 }, { 9, -1 }, { 3, -2 }, { 8, -2 }, { 0, 2 }, { 11, 2 } },
		Up = { { 2, -1 }, { 5, -1 }, { 9, -1 }, { 3, -2 }, { 8, -2 } },
		Left = { { 3, -1 }, { 6, -1 }, { 4, -2 }, { 9, -1 } },
	},
	Coque = {
		Down = { { 5, -3 }, { 6, -3 }, { 5, -2 }, { 6, -2 }, { 5, -1 }, { 6, -1 } },
		Up = { { 5, -3 }, { 6, -3 }, { 5, -2 }, { 6, -2 }, { 5, -1 }, { 6, -1 } },
		Left = { { 7, -3 }, { 8, -3 }, { 7, -2 }, { 8, -2 }, { 9, 0 } },
	},
	Ondas = {
		Down = { { -1, 3 }, { -1, 4 }, { -1, 5 }, { 12, 3 }, { 12, 4 }, { 12, 5 }, { 2, 12 }, { 9, 12 }, { 3, 13 }, { 8, 13 } },
		Up = { { -1, 3 }, { -1, 4 }, { -1, 5 }, { 12, 3 }, { 12, 4 }, { 12, 5 } },
		Left = { { 11, 3 }, { 11, 4 }, { 11, 5 }, { 2, 12 }, { 3, 12 } },
	},
}

---------------------------------------------------------------- rig

local RIG = {
	HeadX = 2,
	HeadY = 2,
	TorsoTop = 14,
	TorsoBottom = 21,
	BeltRow = 21,
	HipY = 22,
	ShoulderY = 15,
	ArmLeft = 3,
	ArmRight = 11,
	LegLeft = 5,
	LegRight = 9,
}

local function drawTorso(c, x0, x1, top, bottom, look)
	for y = top, bottom do
		for x = x0, x1 do
			local shade = x == x1
			local color
			if look.HasOutfit then
				if y == top then
					color = shade and PAL.t or PAL.U
				elseif y == bottom and look.HasPants then
					color = PAL.K
				else
					color = shade and PAL.t or PAL.T
				end
			else
				color = shade and PAL.s or PAL.S
			end
			c:Set(x, y, color)
		end
	end
end

-- Braco de 2 px: manga curta no ombro, pele no resto, mao no fim.
local function drawArm(c, x, top, rows, elbowX, elbowY, far, look)
	local upper = math.max(2, math.floor(rows / 2))
	local lower = rows - upper
	local sleeve = look.HasOutfit and (far and PAL.t or PAL.U) or PAL.S
	local sleeveShade = look.HasOutfit and (far and PAL.T or PAL.t) or PAL.s
	local skin = far and PAL.s or PAL.S
	local skinShade = PAL.s
	for i = 0, upper - 1 do
		for dx = 0, 1 do
			local color
			if i < 2 then
				color = (dx == 0) and sleeveShade or sleeve
			else
				color = (dx == 0) and skinShade or skin
			end
			c:Set(x + dx, top + i, color)
		end
	end
	local ex, ey = x + (elbowX or 0), top + upper + (elbowY or 0)
	for i = 0, lower - 1 do
		for dx = 0, 1 do
			local color = (dx == 0) and skinShade or skin
			c:Set(ex + dx, ey + i, color)
		end
	end
	return ex, ey + lower - 1
end

-- Perna de 3 px com joelho articulado e bota nas duas ultimas linhas.
local function drawLeg(c, x, top, bottom, kneeX, far, look)
	local mid = math.floor((top + bottom) / 2)
	local thigh = look.HasPants and (far and PAL.p or PAL.P) or (far and PAL.s or PAL.S)
	local thighShade = look.HasPants and PAL.p or PAL.s
	for y = top, mid - 1 do
		for dx = 0, 2 do
			c:Set(x + dx, y, dx == 2 and thighShade or thigh)
		end
	end
	for y = mid, bottom do
		local isBoot = y >= bottom - 1
		for dx = 0, 2 do
			local color
			if isBoot and look.HasBoots then
				color = (dx == 0) and PAL.k or PAL.K
			elseif look.HasPants then
				color = (dx == 2) and PAL.p or PAL.P
			else
				color = (dx == 2) and PAL.s or PAL.S
			end
			c:Set(x + (kneeX or 0) + dx, y, color)
		end
	end
end

-- Bota do perfil: bico aponta para a esquerda (frente do personagem).
local function drawFoot(c, x, y, look)
	local color = look.HasBoots and PAL.K or (look.HasPants and PAL.P or PAL.S)
	local shade = look.HasBoots and PAL.k or color
	c:Set(x - 1, y, color)
	c:Set(x, y, color)
	c:Set(x + 1, y, shade)
	c:Set(x - 1, y - 1, color)
	c:Set(x, y - 1, color)
	c:Set(x + 1, y - 1, shade)
end

local function drawHead(c, look, x, y, dir)
	local style = look.HairStyle or "Curto"
	local template
	if not look.HasHair then
		template = dir == "Down" and BALD_DOWN or (dir == "Up" and BALD_UP or BALD_LEFT)
	elseif style == "Raspado" then
		template = dir == "Down" and BUZZ_DOWN or (dir == "Up" and BUZZ_UP or BUZZ_LEFT)
	else
		template = dir == "Down" and HEAD_DOWN or (dir == "Up" and HEAD_UP or HEAD_LEFT)
	end
	c:Stamp(template, x, y, PAL)
	if look.HasHair and style ~= "Raspado" and HAIR_EXTRAS[style] then
		for _, pixel in ipairs(HAIR_EXTRAS[style][dir] or {}) do
			c:Set(x + pixel[1], y + pixel[2], PAL.H)
		end
	end
end

-- Espada na mao: cabo, guarda dourada e lamina na direcao (dx, dy).
local function drawSword(c, hx, hy, dx, dy, length)
	length = length or 7
	local px, py = -dy, dx
	c:Set(hx - dx, hy - dy, PAL.W)
	c:Set(hx - dx * 2, hy - dy * 2, PAL.G)
	c:Set(hx + px, hy + py, PAL.G)
	c:Set(hx - px, hy - py, PAL.G)
	for i = 2, length do
		local x, y = hx + math.round(dx * i), hy + math.round(dy * i)
		local tip = i >= length - 1
		c:Set(x, y, tip and PAL.L or PAL.M)
		c:Set(x + px, y + py, tip and PAL.M or PAL.D)
	end
end

---------------------------------------------------------------- poses

-- Cada pose descreve o corpo do quadro: bob (corpo sobe), lean (inclina),
-- crouch (agacha), swing (passada), armL/armR (deslocamento do braco),
-- elbowX/elbowY (cotovelo), knee (joelho), head (cabeca acompanha), lift (pes saem do chao).
local POSES = {
	Idle = {
		{},
		{ head = 1 },
		{ bob = 1, head = 1 },
		{ head = 0 },
	},
	Walk = {
		{ swing = 2, bob = 0, arm = -2 },
		{ swing = 1, bob = 1, arm = -1 },
		{ swing = 0, bob = 0, arm = 0 },
		{ swing = -1, bob = 0, arm = 1 },
		{ swing = -2, bob = 0, arm = 2 },
		{ swing = -1, bob = 1, arm = 1 },
		{ swing = 0, bob = 0, arm = 0 },
		{ swing = 1, bob = 0, arm = -1 },
	},
	Run = {
		{ swing = 3, bob = 1, arm = -3, elbowY = 1, lean = 1 },
		{ swing = 2, bob = 2, arm = -2, elbowY = 1, lean = 1 },
		{ swing = 1, bob = 0, arm = -1, elbowY = 0, lean = 2 },
		{ swing = -1, bob = 0, arm = 1, elbowY = 0, lean = 2 },
		{ swing = -3, bob = 1, arm = 3, elbowY = 1, lean = 1 },
		{ swing = -2, bob = 2, arm = 2, elbowY = 1, lean = 1 },
		{ swing = -1, bob = 0, arm = 1, elbowY = 0, lean = 2 },
		{ swing = 1, bob = 0, arm = -1, elbowY = 0, lean = 2 },
	},
	Attack = {
		{ arm = 0, elbowY = 0 },
		{ arm = -2, elbowY = -1, lean = -1 },
		{ arm = 3, elbowY = 1, lean = 1 },
		{ arm = 4, elbowY = 2, lean = 2, knee = 1 },
		{ arm = 1, elbowY = 0, lean = 0 },
	},
	AttackHeavy = {
		{ arm = -1, elbowY = -1, crouch = 1 },
		{ arm = -3, elbowY = -2, lean = -1, crouch = 2 },
		{ arm = -4, elbowY = -3, lean = -2, crouch = 2 },
		{ arm = 2, elbowY = 1, lean = 1, crouch = 1 },
		{ arm = 4, elbowY = 2, lean = 2, knee = 2 },
		{ arm = 3, elbowY = 2, lean = 2, knee = 1 },
		{ arm = 1, elbowY = 0, lean = 0 },
	},
	Pickup = {
		{ crouch = 1, arm = -1 },
		{ crouch = 4, arm = 1, lean = 1 },
		{ crouch = 6, arm = 3, lean = 2 },
		{ crouch = 4, arm = 2, lean = 1, glow = 1 },
		{ crouch = 0, arm = 0 },
	},
	Hurt = {
		{ lean = -1, arm = -2, elbowY = -1, crouch = 1 },
		{ lean = -2, arm = -3, elbowY = -2, crouch = 3, knee = 1 },
		{ lean = -1, arm = -1, elbowY = -1, crouch = 1 },
	},
	Roll = {
		{ crouch = 4, arm = -2, lean = 1 },
		{ crouch = 6, arm = -3, lean = 2 },
		{ ball = 0 },
		{ ball = 1 },
		{ ball = 2 },
		{ ball = 3 },
		{ crouch = 6, arm = -2, lean = 1 },
		{ crouch = 1, arm = 0 },
	},
	Death = {
		{ crouch = 1, lean = -1, arm = -2 },
		{ crouch = 4, lean = -2, arm = -3, knee = 2 },
		{ crouch = 7, lean = -2, arm = -2, knee = 3 },
		{ lying = 1 },
		{ lying = 2 },
		{ lying = 3 },
		{ lying = 4 },
		{ lying = 5 },
	},
	GetUp = {
		{ lying = 5 },
		{ lying = 3 },
		{ kneel = true },
		{ kneel = true, crouch = 3 },
		{ crouch = 2 },
		{},
	},
	Ride = {
		{ ride = 0 },
		{ ride = 1 },
	},
	-- Segundo golpe do combo: backhand (o braco cruza o corpo).
	Attack2 = {
		{ arm = 2, elbowX = -1, lean = 1 },
		{ arm = 3, elbowX = -2, lean = 2 },
		{ arm = -3, elbowX = 1, lean = -1, knee = 1 },
		{ arm = -2, elbowX = 0, lean = 0 },
		{ arm = 0 },
	},
	-- Terceiro golpe: estocada final, corpo alongado e joelho dobrado.
	Attack3 = {
		{ arm = -2, elbowY = -1, crouch = 1 },
		{ arm = -3, elbowY = -2, crouch = 2, lean = -1 },
		{ arm = 5, elbowY = 1, lean = 3, knee = 1 },
		{ arm = 4, elbowY = 1, lean = 2, knee = 1 },
		{ arm = 2, elbowY = 0, lean = 1 },
		{ arm = 0 },
	},
	-- Carga do pesado: arma puxada para tras, corpo agachado.
	HeavyCharge = {
		{ arm = -3, elbowY = -2, crouch = 1, lean = -1 },
		{ arm = -4, elbowY = -3, crouch = 2, lean = -2 },
		{ arm = -3, elbowY = -2, crouch = 1, lean = -1 },
	},
}

-- Animacoes armadas reaproveitam as poses base em ciclo.
local ARMED_BASE = {
	IdleSword = "Idle",
	WalkSword = "Walk",
	RunSword = "Run",
	AttackSword = "Attack",
	AttackSwordHeavy = "AttackHeavy",
	AttackSwordDash = "Attack",
	HurtSword = "Hurt",
	DeathSword = "Death",
}

local function poseAt(anim, index)
	local list = POSES[anim] or POSES.Idle
	return list[index % #list + 1]
end

---------------------------------------------------------------- desenho

local BALL = {
	"...HHHHHH...",
	".HHHHHHHHHH.",
	".HHHSSSSHHH.",
	"HHHSSSSSSHHH",
	"HHSSESSESSHH",
	"HHSSSSSSSSHH",
	"HHHSBBBBSSHH",
	"HHHSSSSSSHHH",
	".HHHTTTTHHH.",
	".HHHTTTHHHH.",
	"..HHPPPPHH..",
	"...KKKKKK...",
}

local function compose(body, glow)
	body:AddOutline(OUTLINE)
	local frame = PixelCanvas.new(FRAME_W, FRAME_H)
	local alpha = 70
	frame:Fill(4, 29, 8, 1, Color3.new(0, 0, 0), alpha)
	frame:Fill(3, 30, 10, 1, Color3.new(0, 0, 0), alpha)
	if glow then
		for i = 1, 6 do
			frame:Set(8 - i, 16 - i, C(255, 244, 190))
			frame:Set(8 + i, 16 - i, C(255, 231, 148))
		end
	end
	frame:Blit(body, 0, 0, false)
	return frame
end

local function renderLying(dir, look, stage)
	local body = PixelCanvas.new(FRAME_W, FRAME_H)
	local top = 23 - math.min(stage, 3)
	local skin = PAL.S
	local skinShade = PAL.s
	local pants = look.HasPants and PAL.P or skin
	local shirt = look.HasOutfit and PAL.T or skin
	-- pernas e botas a direita
	body:Fill(11, top + 4, 4, 3, pants)
	if look.HasBoots then
		body:Fill(13, top + 5, 2, 2, PAL.K)
	end
	-- tronco
	body:Fill(6, top + 3, 6, 4, shirt)
	-- braco caido
	body:Fill(4, top + 6, 3, 2, skin)
	-- cabeca a esquerda
	if look.HasHair then
		body:Fill(1, top, 6, 3, PAL.H)
		body:Set(2, top, PAL.h)
	end
	body:Fill(1, top + 2, 7, 5, skin)
	body:Set(1, top + 6, skinShade)
	if dir == "Down" then
		body:Set(3, top + 4, PAL.E)
		body:Set(5, top + 4, PAL.E)
	elseif dir == "Left" then
		body:Set(2, top + 5, PAL.E)
	end
	return compose(body, nil)
end

local function renderBall(dir, phase, palette)
	local body = PixelCanvas.new(FRAME_W, FRAME_H)
	local ball = PixelCanvas.new(12, 12)
	ball:Stamp(BALL, 0, 0, palette)
	if dir == "Left" then
		ball = ball:RotatedClockwise((phase % 4))
	end
	local arc = { 4, 7, 7, 4 }
	body:Blit(ball, 2, 18 - arc[phase % 4 + 1], false)
	return compose(body, nil)
end

local function renderKneel(dir, look)
	local body = PixelCanvas.new(FRAME_W, FRAME_H)
	local top = 19
	-- pernas dobradas
	body:Fill(5, top + 6, 3, 4, look.HasPants and PAL.P or PAL.S)
	body:Fill(8, top + 6, 3, 4, look.HasPants and PAL.P or PAL.S)
	body:Fill(5, 29, 3, 1, look.HasBoots and PAL.K or PAL.P)
	body:Fill(8, 29, 3, 1, look.HasBoots and PAL.K or PAL.P)
	-- tronco
	drawTorso(body, 5, 10, top, top + 6, look)
	-- bracos apoiados
	drawArm(body, 3, top + 1, 6, 0, 0, false, look)
	drawArm(body, 11, top + 1, 6, 0, 0, true, look)
	drawHead(body, look, 2, top - 10, dir == "Up" and "Up" or (dir == "Left" and "Left" or "Down"))
	return compose(body, nil)
end

-- Cavaleiro montado: tronco e cabeca acima da sela, com a perna dobrada sobre o
-- cavalo. O quadro e desenhado no pe do quadro e posicionado na altura da sela.
local function renderRider(dir, look, bounce)
	local body = PixelCanvas.new(FRAME_W, FRAME_H)
	local top = 11 - (bounce or 0)
	-- pernas dobradas sobre o cavalo (as duas de frente/costas)
	if dir == "Down" or dir == "Up" then
		drawLeg(body, 2, top + 18, top + 20, 3, true, look)
		drawLeg(body, 10, top + 18, top + 20, -3, false, look)
	else
		drawLeg(body, 8, top + 18, top + 20, 3, false, look)
	end
	drawTorso(body, 5, 10, top + 12, top + 19, look)
	drawArm(body, 4, top + 13, 5, -1, 1, true, look)
	drawArm(body, 9, top + 13, 5, 1, 1, false, look)
	local headDir = dir == "Down" and "Down" or (dir == "Up" and "Up" or "Left")
	drawHead(body, look, 2, top, headDir)
	return compose(body, nil)
end

local function renderFrame(dir, pose, look, sword)
	look = look or DEFAULT_LOOK
	if pose.ride then
		return renderRider(dir, look, pose.ride)
	end
	if pose.ball then
		return renderBall(dir, pose.ball, lookPalette(look))
	end
	if pose.lying then
		return renderLying(dir, look, pose.lying)
	end
	if pose.kneel then
		return renderKneel(dir, look)
	end

	local body = PixelCanvas.new(FRAME_W, FRAME_H)
	local bob = pose.bob or 0
	local lean = pose.lean or 0
	local crouch = pose.crouch or 0
	local swing = pose.swing or 0
	local knee = pose.knee or 0
	local arm = pose.arm or 0
	local elbowX, elbowY = pose.elbowX or 0, pose.elbowY or 0
	local lift = pose.lift or 0
	local headBob = pose.head or 0

	local hipY = RIG.HipY - bob + crouch
	local torsoTop = RIG.TorsoTop - bob + crouch
	local torsoBottom = RIG.TorsoBottom - bob + crouch
	local headY = RIG.HeadY - bob + crouch - headBob
	local handX, handY

	if dir == "Down" or dir == "Up" then
		drawLeg(body, RIG.LegLeft, hipY - lift, FOOT - math.max(0, swing) - lift, math.round(knee * 0.6), false, look)
		drawLeg(body, RIG.LegRight, hipY - lift, FOOT - math.max(0, -swing) - lift, -math.round(knee * 0.6), false, look)
		drawTorso(body, 5 + lean, 10 + lean, torsoTop, torsoBottom, look)
		drawArm(body, RIG.ArmLeft + lean, RIG.ShoulderY - bob + crouch - math.round(arm * 0.6), 6, elbowX, elbowY, false, look)
		handX, handY = drawArm(body, RIG.ArmRight + lean, RIG.ShoulderY - bob + crouch + math.round(arm * 0.6), 6, elbowX, elbowY, false, look)
		drawHead(body, look, RIG.HeadX + lean, headY, dir)
	else
		-- perfil: a passada move as pernas para frente/para tras e a perna que
		-- avanca sai do chao; sem isso a corrida de lado parecia so deslizar.
		local farArm = -arm
		local stride = swing
		local nearLift = math.max(0, swing)
		local farLift = math.max(0, -swing)
		-- o rosto aponta para -X: inclinar para frente e -X, nao +X.
		local sideLean = -lean
		drawArm(body, 7 + sideLean, RIG.ShoulderY - bob + crouch + math.round(farArm * 0.6), 6, elbowX, elbowY, true, look)
		drawLeg(body, 6 + stride, hipY - lift, FOOT - lift - farLift, math.round(knee * 0.6), true, look)
		drawLeg(body, 7 - stride, hipY - lift, FOOT - lift - nearLift, -math.round(knee * 0.6), false, look)
		drawTorso(body, 6 + sideLean, 10 + sideLean, torsoTop, torsoBottom, look)
		handX, handY = drawArm(body, 8 + sideLean, RIG.ShoulderY - bob + crouch + math.round(arm * 0.6), 6, elbowX, elbowY, false, look)
		drawHead(body, look, 2 + sideLean, headY, "Left")
	end

	if sword then
		if dir == "Down" or dir == "Up" then
			drawSword(body, handX, handY, 0, 1, 7)
		else
			drawSword(body, handX, handY, -0.5, 0.9, 7)
		end
	end
	return compose(body, pose.glow)
end

local function renderWalkFrame(dir, index, frames, look)
	local pose = POSES.Walk[math.floor(index * #POSES.Walk / frames) % #POSES.Walk + 1]
	return renderFrame(dir, pose, look, false)
end

local function renderRunFrame(dir, index, frames, look, sword)
	local pose = POSES.Run[math.floor(index * #POSES.Run / frames) % #POSES.Run + 1]
	local frame = renderFrame(dir, pose, look, sword)
	return frame
end

---------------------------------------------------------------- API

local CharacterSprites = {}
CharacterSprites.Animations = ANIMATIONS
CharacterSprites.ArmedAnimations = ARMED_ANIMATIONS
CharacterSprites.Directions = DIRECTIONS
CharacterSprites.DefaultLook = DEFAULT_LOOK

function CharacterSprites.Build(paletteOverrides, lookOverrides)
	local look = mergeLook(lookOverrides)
	local previous = {}
	if paletteOverrides then
		for key, value in pairs(paletteOverrides) do
			previous[key] = PAL[key]
			PAL[key] = value
		end
	end
	local clips = Config.Character.Clips

	local animIndex, dirIndex, armedIndex = {}, {}, {}
	for i, name in ipairs(ANIMATIONS) do
		animIndex[name] = i
	end
	for i, name in ipairs(ARMED_ANIMATIONS) do
		armedIndex[name] = i
	end
	for i, name in ipairs(DIRECTIONS) do
		dirIndex[name] = i
	end

	local function maxFrames(list)
		local columns = 0
		for _, anim in ipairs(list) do
			columns = math.max(columns, clips[anim].Frames)
		end
		return columns
	end

	local sheet = PixelCanvas.new(maxFrames(ANIMATIONS) * FRAME_W, #ANIMATIONS * #DIRECTIONS * FRAME_H)
	for _, anim in ipairs(ANIMATIONS) do
		local frames = clips[anim].Frames
		for _, dir in ipairs(DIRECTIONS) do
			local row = (animIndex[anim] - 1) * #DIRECTIONS + (dirIndex[dir] - 1)
			local mirrored = dir == "Right"
			local drawDir = mirrored and "Left" or dir
			for f = 0, frames - 1 do
				local frame
				if anim == "Walk" then
					frame = renderWalkFrame(drawDir, f, frames, look)
				elseif anim == "Run" then
					frame = renderRunFrame(drawDir, f, frames, look, false)
				else
					frame = renderFrame(drawDir, poseAt(anim, f), look, false)
				end
				sheet:Blit(frame, f * FRAME_W, row * FRAME_H, mirrored)
			end
		end
	end

	-- Extras na mesma linha da animacao hospedeira (limite de 1024 px de altura).
	for extraAnim, layout in pairs(EXTRA_ANIMATIONS) do
		local frames = clips[extraAnim].Frames
		for _, dir in ipairs(DIRECTIONS) do
			local row = (animIndex[layout.Host] - 1) * #DIRECTIONS + (dirIndex[dir] - 1)
			local mirrored = dir == "Right"
			local drawDir = mirrored and "Left" or dir
			for f = 0, frames - 1 do
				local frame = renderFrame(drawDir, poseAt(extraAnim, f), look, false)
				sheet:Blit(frame, (layout.Start + f) * FRAME_W, row * FRAME_H, mirrored)
			end
		end
	end

	local armedSheet = PixelCanvas.new(maxFrames(ARMED_ANIMATIONS) * FRAME_W, #ARMED_ANIMATIONS * #DIRECTIONS * FRAME_H)
	for _, anim in ipairs(ARMED_ANIMATIONS) do
		local base = ARMED_BASE[anim] or "Idle"
		local frames = clips[anim].Frames
		for _, dir in ipairs(DIRECTIONS) do
			local row = (armedIndex[anim] - 1) * #DIRECTIONS + (dirIndex[dir] - 1)
			local mirrored = dir == "Right"
			local drawDir = mirrored and "Left" or dir
			for f = 0, frames - 1 do
				local pose = poseAt(base, f)
				if pose.ball then
					pose = {}
				end
				local frame = renderFrame(drawDir, pose, look, true)
				armedSheet:Blit(frame, f * FRAME_W, row * FRAME_H, mirrored)
			end
		end
	end
	-- Extras armados (combo 2/3 e carga) nas colunas livres da linha do ataque.
	for extraAnim, layout in pairs(ARMED_EXTRA) do
		local frames = clips[layout.Pose].Frames
		for _, dir in ipairs(DIRECTIONS) do
			local row = (armedIndex[layout.Host] - 1) * #DIRECTIONS + (dirIndex[dir] - 1)
			local mirrored = dir == "Right"
			local drawDir = mirrored and "Left" or dir
			for f = 0, frames - 1 do
				local frame = renderFrame(drawDir, poseAt(layout.Pose, f), look, true)
				armedSheet:Blit(frame, (layout.Start + f) * FRAME_W, row * FRAME_H, mirrored)
			end
		end
	end

	if paletteOverrides then
		for key in pairs(paletteOverrides) do
			PAL[key] = previous[key]
		end
	end

	return {
		Image = sheet:ToEditableImage(),
		ArmedImage = armedSheet:ToEditableImage(),
		IsArmed = function(anim)
			return armedIndex[anim] ~= nil or ARMED_EXTRA[anim] ~= nil
		end,
		GetFrameOffset = function(anim, dir, frame)
			local armedExtra = ARMED_EXTRA[anim]
			if armedExtra then
				local row = (armedIndex[armedExtra.Host] - 1) * #DIRECTIONS + (dirIndex[dir] - 1)
				return Vector2.new((armedExtra.Start + frame) * FRAME_W, row * FRAME_H)
			end
			local extra = EXTRA_ANIMATIONS[anim]
			local host = extra and extra.Host or anim
			local start = extra and extra.Start or 0
			local index = armedIndex[host] or animIndex[host]
			local row = (index - 1) * #DIRECTIONS + (dirIndex[dir] - 1)
			return Vector2.new((start + frame) * FRAME_W, row * FRAME_H)
		end,
	}
end

return CharacterSprites

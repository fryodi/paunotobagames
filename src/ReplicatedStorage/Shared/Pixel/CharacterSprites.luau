--[[
	CharacterSprites - NOVO PROTAGONISTA (chibi 16x32 px) gerado por código.
	Baseado na folha de referência: character_sheet.jpg

	Grade da sheet: linhas = animação x direção; colunas = quadros.
	  base : Idle, Walk, Run, Roll, Attack, Pickup, Hurt, Death
	  extras: AttackHeavy dividindo a linha de Attack, GetUp dividindo a linha de Death
	  armada: mesma grade com a espada na mão (outro ImageLabel no renderer)

	Rig chibi: cabeça ~13x12 px (40% da altura), tronco ~9 px, pernas ~10 px.
	Direita = espelho da esquerda. Toda a arte sai daqui: nenhum asset externo.
]]

local Config = require(script.Parent.Parent.Config)
local PixelCanvas = require(script.Parent.PixelCanvas)

local C = Color3.fromRGB

-- ============================================================
-- PALETA BASE DO NOVO PERSONAGEM (extraída pixel a pixel)
-- ============================================================
local PAL = {
	-- Contorno
	OUT = C(12, 11, 18), -- #0C0B12 quase preto azulado
	EYE = C(0, 0, 0), -- #000000 olho
	E = C(0, 0, 0), -- alias para Stamp (olho)

	-- CABELO (rampa 4 tons: marrom-escuro/castanho queimado)
	H = C(35, 27, 33), -- #231B21 sombra
	h = C(47, 41, 46), -- #2F292E base / também #33292D
	Hm = C(71, 62, 65), -- #473E41 meio
	Hl = C(111, 87, 85), -- #6F5755 luz/brilho (também #725752)
	m = C(111, 87, 85), -- brilho do cabelo (alias para Hl)

	-- PELE (rampa 4 tons + olheira)
	S = C(220, 165, 140), -- #DCA58C luz
	s = C(208, 145, 118), -- #D09176 base
	Sd = C(182, 134, 114), -- #B68672 sombra
	Sdd = C(155, 105, 91), -- #9B695B sombra profunda
	EYE_MARK = C(183, 114, 94), -- #B7725E mancha avermelhada sob olho
	EYE_MARK_D = C(99, 56, 52), -- #633834 olheira mais escura
	R = C(183, 114, 94), -- marca sob olhos (alias para EYE_MARK)
	B = C(183, 114, 94), -- bochecha (usada em HEAD_LEFT)

	-- CAMISA (camiseta manga curta, toda escura, sem gola dourada)
	T = C(35, 27, 33), -- #231B21 base
	t = C(47, 41, 46), -- #2F292E manga/ombro/sombra
	U = C(35, 27, 33), -- mesma cor (sem contraste)

	-- Faixa/cachecol (não usada no modelo base, mantida para compat)
	Y = C(120, 92, 52),
	y = C(84, 62, 34),

	-- CALÇA (cinza-azulado escuro)
	P = C(57, 58, 69), -- #393A45 base
	p = C(47, 41, 46), -- #2F292E sombra
	Pl = C(124, 124, 133), -- #7C7C85 luz ocasional

	-- BOTA
	K = C(12, 11, 18), -- #0C0B12 base
	k = C(35, 29, 36), -- #231D24 topo/cano

	-- ESPADA / LÂMINA (para poses armadas)
	L = C(218, 208, 204), -- #DAD0CC luz
	M = C(166, 163, 170), -- #A6A3AA meio
	D = C(124, 124, 133), -- #7C7C85 sombra
	G = C(236, 190, 80), -- guarda dourada (mantida)
	W = C(120, 82, 54), -- cabo

	-- CAPA (não usada, mantida para compat)
	V = C(150, 46, 44),
	v = C(104, 30, 32),
}

local OUTLINE = C(12, 11, 18) -- #0C0B12

local DEFAULT_LOOK = {
	HasHair = true,
	HasOutfit = true,
	HasPants = true,
	HasBoots = true,
	HasCape = false,
}

local DIRECTIONS = { "Down", "Up", "Left", "Right", "DownLeft", "DownRight", "UpLeft", "UpRight" }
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

local FRAME_W, FRAME_H = 16, 32
local OUTPUT_W, OUTPUT_H = 32, 64
local FOOT = 29 -- última linha das botas (FeetInsetPx = 2)

-- ============================================================
-- UTILITÁRIOS DE LOOK / PALETA
-- ============================================================
local function mergeLook(overrides)
	local look = table.clone(DEFAULT_LOOK)
	if overrides then
		for key, value in pairs(overrides) do
			look[key] = value
		end
	end
	return look
end

local function lookPalette(look)
	if look.HasHair and look.HasOutfit and look.HasPants and look.HasBoots then
		return PAL
	end
	local palette = table.clone(PAL)
	if not look.HasHair then
		palette.H, palette.h, palette.Hm, palette.Hl = PAL.S, PAL.s, PAL.Sd, PAL.S
	end
	if not look.HasOutfit then
		palette.T, palette.t, palette.U = PAL.S, PAL.s, PAL.S
		palette.Y, palette.y = PAL.S, PAL.s
	end
	if not look.HasPants then
		palette.P, palette.p, palette.Pl = PAL.S, PAL.s, PAL.S
	end
	if not look.HasBoots then
		palette.K, palette.k = PAL.S, PAL.s
	end
	return palette
end

-- ============================================================
-- RIG CHIBI (proporções novas: cabeça maior, 13px altura)
-- ============================================================
local RIG = {
	HeadX = 2,
	HeadY = 0, -- cabeça começa no topo (y=0), 13px de altura
	HeadH = 13, -- altura da cabeça
	TorsoTop = 13, -- tronco começa após cabeça
	TorsoBottom = 21, -- 9px de tronco
	BeltRow = 21,
	HipY = 22,
	ShoulderY = 14,
	ArmLeft = 2,
	ArmRight = 12,
	LegLeft = 4,
	LegRight = 10,
}

-- ============================================================
-- CABEÇAS (13x13 px) - 3 direções: Down, Up, Left (Right = mirror)
-- ============================================================

-- CABEÇA FRENTE (Down) - cabelo bagunçado, franja irregular, olheiras
local HEAD_DOWN = {
	"....HHHH....",
	"..HhhHHhHH..",
	".HhhHhhHHhH.",
	"HHhHHHhhHHhH",
	"HhHHhHHHHHhH",
	"HHHhHHHHHHHH",
	"HHSHHHHHHSHH",
	"HSSSHHHHSSSH",
	"HSSESSSSESSH",
	"HSSsSSSSsSSH",
	".SsSSSSSSsS.",
	"..SSSSSSSS..",
	"...ssssss...",
}

local HEAD_UP = {
	"....HHHH....",
	"..HHhhHHHH..",
	".HHhhHhhHHH.",
	"HHhHHHHhhHHH",
	"HhHHHHHHHHhH",
	"HHHHHhHHHHHH",
	"HHHHHHHHHHHH",
	"HHHHHHHHHHHH",
	"HHHHHHHHHHHH",
	"HHHHHHHHHHHH",
	".HHHHHHHHHH.",
	"..HHHHHHHH..",
	"...HHHHHH...",
}

local HEAD_LEFT = {
	".....HHHH...",
	"...HHhhHHH..",
	"..HHhhHhHHH.",
	".HHhHHHHhHHH",
	"HHHHHHHHHHHH",
	"HHHHHHHHHHHH",
	"HSHHHHHHHHHH",
	"SSSSHHHHHHHH",
	"SESSSHHHHHHH",
	"SSSSSSHHHHHH",
	".SSsSSHHHHH.",
	"..SSSSHHHH..",
	"...sssHHH...",
}

-- Três quartos frontais e traseiros, desenhados separadamente do perfil.
local HEAD_DOWNLEFT = {
	"....HHHH....",
	"..HhhHHhHH..",
	".HhhHhhHHhH.",
	"HHhHHHhhHHhH",
	"HhHHhHHHHHhH",
	"HHHhHHHHHHHH",
	"HSHHHHHHHHHH",
	"SSSSHHHHHHHH",
	"SESSSSESHHHH",
	"SSSSSSSSSHHH",
	".SSsSSSSSHH.",
	"..SSSSSSSH..",
	"...ssssss...",
}
local HEAD_UPLEFT = {
	"....HHHH....",
	"..HhhHHhHH..",
	".HhhHhhHHhH.",
	"HHhHHHhhHHhH",
	"HhHHhHHHHHhH",
	"HHHhHHHHHHHH",
	"HHHHHHHHHHHH",
	"SSHHHHHHHHHH",
	"SSHHHHHHHHHH",
	"SSHHHHHHHHHH",
	".SHHHHHHHHH.",
	"..HHHHHHHH..",
	"...HHHHHH...",
}

-- CABEÇA SEM CABELO (careca) - para skins sem cabelo
local BALD_DOWN = {
	"............",
	"....SSSS....",
	"..SSSSSSSS..",
	".SSSSSSSSSS.",
	".SSSSSSSSSS.",
	"SSSSSSSSSSSS",
	"SSSSSSSSSSSS",
	"SSSSSSSSSSSS",
	"SSESSSSESSS",
	"SSEMMMSSESS",
	"SSSSSSSSSSSS",
	".SSSSSSSSSS.",
	"..SSSSSSSS..",
}
local BALD_UP = {
	"............",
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
	".SSSSSSSSSS.",
	"..SSSSSSSS..",
}
local BALD_LEFT = {
	"............",
	".....SSSSS..",
	"....SSSSSSS.",
	"...SSSSSSSSS",
	"..SSSSSSSSSS",
	".SSSSSSSSSSS",
	"SSSSSSSSSSSS",
	"SSSSSSSSSSSS",
	"SSSSSSSSSSSS",
	"SESSSSSSmSSS",
	"SESSSSSSmSSS",
	"SBBSSSSSSSSS",
	".SSSSSSSSS..",
}

-- CABEÇA RAPADO (buzz cut) - cabelo bem curto
local BUZZ_DOWN = {
	"............",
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
	".SSSSSSSSSS.",
	"..SSSSSSSS..",
}
local BUZZ_UP = {
	"............",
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
	".HHHHHHHHHH.",
	"..HHHHHHHH..",
}
local BUZZ_LEFT = {
	"............",
	".....HHHHH..",
	"....HHHHHHH.",
	"...HHhhHHHHH",
	"..HHHHHHHHHH",
	".HHHHHHHHHHH",
	"HHHHHHHHHHHH",
	"HHHHHHHHHHHH",
	"SSHHHHHHHHHH",
	"SESHHHHHmHHH",
	"SESHHHHHmHHH",
	"SBBHHHHHHHHH",
	".SSHHHHHHH..",
}

-- Estilos de cabelo extras (pontas/volume) - coordenadas relativas ao canto da cabeça (x=0..12, y=0..12)
local HAIR_EXTRAS = {
	Grande = {
		Down = {
			{ -1, 2 },
			{ -1, 3 },
			{ -1, 4 },
			{ 13, 2 },
			{ 13, 3 },
			{ 13, 4 },
			{ 3, 13 },
			{ 4, 13 },
			{ 8, 13 },
			{ 9, 13 },
		},
		Up = {
			{ -1, 2 },
			{ -1, 3 },
			{ -1, 4 },
			{ 13, 2 },
			{ 13, 3 },
			{ 13, 4 },
			{ 3, 13 },
			{ 4, 13 },
			{ 8, 13 },
			{ 9, 13 },
		},
		Left = { { 12, 2 }, { 12, 3 }, { 12, 4 }, { 3, 13 }, { 4, 13 } },
	},
	Abaixo = {
		Down = {
			{ -1, 3 },
			{ -1, 4 },
			{ -1, 5 },
			{ 13, 3 },
			{ 13, 4 },
			{ 13, 5 },
			{ 2, 13 },
			{ 3, 13 },
			{ 8, 13 },
			{ 9, 13 },
			{ 3, 14 },
			{ 8, 14 },
		},
		Up = {
			{ -1, 3 },
			{ -1, 4 },
			{ -1, 5 },
			{ 13, 3 },
			{ 13, 4 },
			{ 13, 5 },
			{ 2, 13 },
			{ 3, 13 },
			{ 8, 13 },
			{ 9, 13 },
			{ 3, 14 },
			{ 8, 14 },
		},
		Left = { { 12, 3 }, { 12, 4 }, { 12, 5 }, { 2, 13 }, { 3, 13 }, { 3, 14 } },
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
		Down = {
			{ -1, 3 },
			{ -1, 4 },
			{ -1, 5 },
			{ 13, 3 },
			{ 13, 4 },
			{ 13, 5 },
			{ 2, 13 },
			{ 9, 13 },
			{ 3, 14 },
			{ 8, 14 },
		},
		Up = { { -1, 3 }, { -1, 4 }, { -1, 5 }, { 13, 3 }, { 13, 4 }, { 13, 5 } },
		Left = { { 12, 3 }, { 12, 4 }, { 12, 5 }, { 2, 13 }, { 3, 13 } },
	},
	Raspado = { -- sem extras
		Down = {},
		Up = {},
		Left = {},
	},
	Curto = { -- estilo padrão (franja leve)
		Down = { { 3, 4 }, { 4, 4 }, { 5, 4 }, { 6, 4 }, { 7, 4 }, { 8, 4 } },
		Up = {},
		Left = { { 2, 4 }, { 3, 4 }, { 4, 4 }, { 5, 4 } },
	},
}

-- ============================================================
-- DESENHO DO CORPO (rig chibi)
-- ============================================================

local function drawTorso(c, x0, x1, top, bottom, look)
	local main = look.HasOutfit and PAL.T or PAL.S
	local shade = look.HasOutfit and PAL.t or PAL.s
	for y = top, bottom do
		for x = x0, x1 do
			local edge = x == x0 or x == x1 or y == bottom
			c:Set(x, y, edge and shade or main)
		end
	end
	if bottom - top >= 5 then
		c:Set(x0 + 1, top + 1, shade)
		c:Set(x1 - 1, bottom - 1, shade)
		if look.HasOutfit then
			c:Set(x0 + 1, top + 4, shade)
			c:Set(x1 - 1, top + 3, shade)
		end
	end
end

local function drawArm(c, x, top, rows, elbowX, elbowY, far, look)
	local upper = math.max(2, math.floor(rows / 2))
	local sleeve = look.HasOutfit and (far and PAL.t or PAL.T) or PAL.S
	local skin = far and PAL.s or PAL.S
	for i = 0, upper - 1 do
		for dx = 0, 1 do
			c:Set(x + dx, top + i, i < 2 and sleeve or (dx == 0 and PAL.s or skin))
		end
	end
	local ex, ey = x + (elbowX or 0), top + upper + (elbowY or 0)
	for i = 0, rows - upper - 1 do
		c:Set(ex, ey + i, PAL.s)
		c:Set(ex + 1, ey + i, skin)
	end
	return ex, ey + rows - upper - 1
end

local function drawLeg(c, x, top, bottom, kneeX, far, look)
	local knee = math.floor((top + bottom) / 2)
	for y = top, bottom do
		local bent = y >= knee and (kneeX or 0) or 0
		local boots = look.HasBoots and y >= bottom - 1
		for dx = 0, 2 do
			local color
			if boots then
				color = dx == 0 and PAL.k or PAL.K
			elseif look.HasPants then
				color = (far or dx == 2) and PAL.p or PAL.P
			else
				color = dx == 2 and PAL.s or PAL.S
			end
			c:Set(x + dx + bent, y, color)
		end
	end
end

local function drawHead(c, look, x, y, dir)
	local style = look.HairStyle or "Curto"
	local template
	if not look.HasHair then
		template = dir == "Down" and BALD_DOWN or (dir == "Up" and BALD_UP or BALD_LEFT)
	elseif style == "Raspado" then
		template = dir == "Down" and BUZZ_DOWN or (dir == "Up" and BUZZ_UP or BUZZ_LEFT)
	else
		template = (
			{ Down = HEAD_DOWN, Up = HEAD_UP, Left = HEAD_LEFT, DownLeft = HEAD_DOWNLEFT, UpLeft = HEAD_UPLEFT }
		)[dir] or HEAD_LEFT
	end
	c:Stamp(template, x, y, PAL)
	if look.HasHair and style ~= "Raspado" and HAIR_EXTRAS[style] then
		local extraDirection = ({ DownLeft = "Down", UpLeft = "Up" })[dir] or dir
		for _, pixel in ipairs(HAIR_EXTRAS[style][extraDirection] or {}) do
			c:Set(x + pixel[1], y + pixel[2], PAL.H)
		end
	end
end

-- Espada na mão
local function drawSword(c, hx, hy, dx, dy, length)
	length = length or 7
	local function paint(x, y, color)
		c:Set(math.clamp(math.round(x), 1, FRAME_W - 2), math.clamp(math.round(y), 1, FRAME_H - 3), color)
	end
	local px, py = -dy, dx
	paint(hx - dx, hy - dy, PAL.W)
	paint(hx + px, hy + py, PAL.G)
	paint(hx - px, hy - py, PAL.G)
	for i = 1, length do
		local x, y = hx + dx * i, hy + dy * i
		paint(x, y, i >= length - 1 and PAL.L or PAL.M)
		if i < length - 1 then
			paint(x + px, y + py, PAL.D)
		end
	end
end

-- ============================================================
-- POSES POR ANIMAÇÃO (adaptadas para frame counts do Config.Clips)
-- Cada pose: bob, lean, crouch, swing, arm, elbowX, elbowY, knee, head, lift, ball, lying, kneel, glow
-- ============================================================
local POSES = {
	-- IDLE: 4 frames (Config: Frames=4, Fps=4) - respiração sutil
	Idle = {
		{},
		{ bob = 1, head = 1 },
		{ bob = 0, head = 0 },
		{ bob = -1, head = -1 },
	},

	-- WALK: 60 frames (Config: Frames=60, Fps=60) - passo contínuo suave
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

	-- RUN: 30 frames (Config: Frames=30, Fps=60) - inclinado, passada longa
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

	-- ATTACK BÁSICO: 5 frames (Config: Frames=5, Durations={0.06,0.06,0.08,0.10,0.06})
	Attack = {
		{ arm = 0, elbowY = 0 }, -- 1: guarda
		{ arm = -2, elbowY = -1, lean = -1 }, -- 2: preparo
		{ arm = 2, elbowY = 0, lean = 1, punch = 2 }, -- 3: soco estendido
		{ arm = 2, elbowY = 0, lean = 1, knee = 1, punch = 3 }, -- 4: impacto
		{ arm = 1, elbowY = 0, lean = 0 }, -- 5: recolhe
	},

	-- ATTACK PESADO: 7 frames (Config: Frames=7, Durations={0.12,0.10,0.14,0.08,0.10,0.16,0.18})
	AttackHeavy = {
		{ arm = -1, elbowY = -1, crouch = 1 },
		{ arm = -3, elbowY = -2, lean = -1, crouch = 2 },
		{ arm = -4, elbowY = -3, lean = -2, crouch = 2 },
		{ arm = 2, elbowY = 1, lean = 1, crouch = 1 },
		{ arm = 2, elbowY = 0, lean = 1, knee = 2, punch = 3 },
		{ arm = 1, elbowY = 1, lean = 1, knee = 1, punch = 2 },
		{ arm = 1, elbowY = 0, lean = 0 },
	},

	-- PICKUP: 5 frames (Config: Frames=5, Durations={0.20,0.25,0.30,0.20,0.15})
	Pickup = {
		{ crouch = 1, arm = -1 },
		{ crouch = 4, arm = 1, lean = 1 },
		{ crouch = 6, arm = 3, lean = 2 },
		{ crouch = 4, arm = 2, lean = 1, glow = 1 },
		{ crouch = 0, arm = 0 },
	},

	-- HURT: 3 frames (Config: Frames=3, Durations={0.08,0.12,0.16})
	Hurt = {
		{ lean = -1, arm = -2, elbowY = -1, crouch = 1 },
		{ lean = -2, arm = -3, elbowY = -2, crouch = 3, knee = 1 },
		{ lean = -1, arm = -1, elbowY = -1, crouch = 1 },
	},

	-- ROLL: 8 frames (Config: Frames=8, Durations={0.12,0.15,0.18,0.18,0.18,0.18,0.23,0.28})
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

	-- DEATH: 8 frames (Config: Frames=8, Durations={0.08,0.08,0.10,0.12,0.14,0.16,0.20,0.40})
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

	-- GETUP: 6 frames (Config: Frames=6, Durations={0.10,0.10,0.10,0.10,0.10,0.10})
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

-- Animacoes armadas reaproveitam as poses base em ciclo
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

-- ============================================================
-- BOLA DO ROLAMENTO (chibi enrolado ~13x14 px)
-- ============================================================
local BALL = {
	"....HHHH....",
	"..HHhhHHHH..",
	".HHhHHHHhHH.",
	"HHHHHHHHHHHH",
	"HHHSSSSSHHHH",
	"HHSSESSSSHHH",
	"HHSSSSSSSTTH",
	"HHHSSSSSTTTH",
	".HHTTTTTTTP.",
	".HTTTTTTPPP.",
	"..TTPPPPPK..",
	"...PPPKKK...",
	"....KKKK....",
}

-- ============================================================
-- COMPOSIÇÃO FINAL DO FRAME
-- ============================================================
local function compose(body, glow)
	body:AddOutline(OUTLINE)
	local frame = PixelCanvas.new(FRAME_W, FRAME_H)
	local alpha = 70
	-- sombra sob os pés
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
	local top = 22 + math.min(stage, 3)
	local shirt = look.HasOutfit and PAL.T or PAL.S
	local pants = look.HasPants and PAL.P or PAL.S
	local boots = look.HasBoots and PAL.K or pants
	-- Cabeça lateral e silhueta deitada, apoiadas na mesma linha de base.
	body:Fill(1, top, 5, 3, look.HasHair and PAL.H or PAL.S)
	body:Fill(2, top + 2, 4, 3, PAL.S)
	if dir ~= "Up" and dir ~= "UpLeft" then
		body:Set(2, top + 3, PAL.EYE)
	end
	body:Fill(6, top + 2, 5, 3, shirt)
	body:Fill(5, top + 4, 3, 1, PAL.s)
	body:Fill(10, top + 3, 4, 2, pants)
	body:Fill(13, top + 3, 2, 2, boots)
	return compose(body, nil)
end

local function renderBall(dir, phase, palette)
	local body = PixelCanvas.new(FRAME_W, FRAME_H)
	local ball = PixelCanvas.new(13, 13)
	ball:Stamp(BALL, 0, 0, palette)
	if dir == "Left" or dir == "DownLeft" or dir == "UpLeft" then
		ball = ball:RotatedClockwise(phase % 4)
	end
	-- A borda inferior permanece perto do piso em todas as fases.
	body:Blit(ball, 1, 16, false)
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
	-- braços apoiados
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
	local bob = math.clamp(pose.bob or 0, -1, 1)
	local lean = math.clamp(pose.lean or 0, -1, 1)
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
	local headY = math.clamp(RIG.HeadY - bob + crouch - headBob, 1, FRAME_H - RIG.HeadH - 2)
	local handX, handY

	if dir == "Down" or dir == "Up" or dir == "DownLeft" or dir == "UpLeft" then
		drawLeg(body, RIG.LegLeft, hipY - lift, FOOT - math.max(0, swing) - lift, math.round(knee * 0.6), false, look)
		drawLeg(
			body,
			RIG.LegRight,
			hipY - lift,
			FOOT - math.max(0, -swing) - lift,
			-math.round(knee * 0.6),
			false,
			look
		)
		drawTorso(body, 5 + lean, 10 + lean, torsoTop, torsoBottom, look)
		drawArm(
			body,
			RIG.ArmLeft + lean,
			RIG.ShoulderY - bob + crouch - math.round(arm * 0.6),
			6,
			elbowX,
			elbowY,
			false,
			look
		)
		handX, handY = drawArm(
			body,
			RIG.ArmRight + lean,
			RIG.ShoulderY - bob + crouch + math.round(arm * 0.6),
			6,
			elbowX,
			elbowY,
			false,
			look
		)
		drawHead(body, look, math.clamp(RIG.HeadX + lean, 2, 3), headY, dir)
	else
		-- perfil: a passada move as pernas para frente/para tras e a perna que
		-- avanca sai do chao; sem isso a corrida de lado parecia so deslizar.
		local farArm = -arm
		local stride = swing
		local nearLift = math.max(0, swing)
		local farLift = math.max(0, -swing)
		-- o rosto aponta para -X: inclinar para frente e -X, nao +X.
		local sideLean = -lean
		drawArm(
			body,
			7 + sideLean,
			RIG.ShoulderY - bob + crouch + math.round(farArm * 0.6),
			6,
			elbowX,
			elbowY,
			true,
			look
		)
		drawLeg(body, 6 + stride, hipY - lift, FOOT - lift - farLift, math.round(knee * 0.6), true, look)
		drawLeg(body, 7 - stride, hipY - lift, FOOT - lift - nearLift, -math.round(knee * 0.6), false, look)
		drawTorso(body, 6 + sideLean, 10 + sideLean, torsoTop, torsoBottom, look)
		handX, handY = drawArm(
			body,
			8 + sideLean,
			RIG.ShoulderY - bob + crouch + math.round(arm * 0.6),
			6,
			elbowX,
			elbowY,
			false,
			look
		)
		drawHead(body, look, math.clamp(2 + sideLean, 2, 3), headY, "Left")
	end

	if pose.punch and not sword then
		local side = dir == "Down" and 1 or -1
		local baseY = math.clamp(torsoTop + 3, 1, FRAME_H - 3)
		local startX = math.clamp(handX, 2, FRAME_W - 3)
		for n = 1, pose.punch do
			body:Set(math.clamp(startX + side * n, 1, FRAME_W - 2), baseY, PAL.s)
			body:Set(math.clamp(startX + side * n, 1, FRAME_W - 2), baseY + 1, PAL.S)
		end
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

-- ============================================================
-- API PÚBLICA (IDÊNTICA À ANTERIOR - NÃO QUEBRAR CONTRATO)
-- ============================================================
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

	local dirIndex = {}
	for i, name in ipairs(DIRECTIONS) do
		dirIndex[name] = i - 1
	end
	local function drawing(direction)
		return ({ Right = "Left", DownRight = "DownLeft", UpRight = "UpLeft" })[direction] or direction,
			direction == "Right" or direction == "DownRight" or direction == "UpRight"
	end
	-- Cada animação usa uma imagem própria, mantendo ambas as dimensões abaixo de 1024.
	local canvases = {}
	local function createAtlas(name, width)
		assert(width <= 32, "Animação excede a largura máxima da spritesheet")
		canvases[name] = PixelCanvas.new(width * OUTPUT_W, #DIRECTIONS * OUTPUT_H)
	end
	for _, name in ipairs(ANIMATIONS) do
		local width = clips[name].Frames
		for extraName, extra in pairs(EXTRA_ANIMATIONS) do
			if extra.Host == name then
				width = math.max(width, extra.Start + clips[extraName].Frames)
			end
		end
		createAtlas(name, width)
	end
	for _, name in ipairs(ARMED_ANIMATIONS) do
		local width = clips[name].Frames
		for _, extra in pairs(ARMED_EXTRA) do
			if extra.Host == name then
				width = math.max(width, extra.Start + clips[extra.Pose].Frames)
			end
		end
		createAtlas(name, width)
	end
	local function renderNative(direction, pose, sword)
		local frame = renderFrame(direction, pose, look, sword):Upscaled(2)
		-- Detalhes em resolução nativa nas peças, sem modificar cores da skin.
		if not pose.ball and not pose.lying and not pose.kneel and not pose.ride then
			local top = math.clamp(
				RIG.HeadY - math.clamp(pose.bob or 0, -1, 1) + (pose.crouch or 0) - (pose.head or 0),
				1,
				FRAME_H - RIG.HeadH - 2
			) * 2
			local left = math.clamp(RIG.HeadX + math.clamp(pose.lean or 0, -1, 1), 2, 3) * 2
			if look.HasHair then
				frame:Set(left + 5, top + 5, PAL.Hl)
				frame:Set(left + 8, top + 3, PAL.Hm)
				frame:Set(left + 15, top + 8, PAL.Hm)
				frame:Set(left + 19, top + 6, PAL.Hl)
			end
			if direction ~= "Up" and direction ~= "UpLeft" then
				frame:Set(left + 9, top + 20, PAL.s)
				frame:Set(left + 15, top + 21, PAL.s)
			end
		end
		return frame
	end
	local function add(name, anim, index, count, direction, sword, start)
		local drawDir, mirrored = drawing(direction)
		local pose = poseAt(anim, index)
		if sword and pose.ball then
			pose = {}
		end
		local frame
		if anim == "Walk" then
			frame = renderWalkFrame(drawDir, index, count, look):Upscaled(2)
		elseif anim == "Run" then
			frame = renderRunFrame(drawDir, index, count, look, sword):Upscaled(2)
		else
			frame = renderNative(drawDir, pose, sword)
		end
		canvases[name]:Blit(frame, (start + index) * OUTPUT_W, dirIndex[direction] * OUTPUT_H, mirrored)
	end
	for _, name in ipairs(ANIMATIONS) do
		for _, dir in ipairs(DIRECTIONS) do
			for f = 0, clips[name].Frames - 1 do
				add(name, name, f, clips[name].Frames, dir, false, 0)
			end
		end
	end
	for name, extra in pairs(EXTRA_ANIMATIONS) do
		for _, dir in ipairs(DIRECTIONS) do
			for f = 0, clips[name].Frames - 1 do
				add(extra.Host, name, f, clips[name].Frames, dir, false, extra.Start)
			end
		end
	end
	for _, name in ipairs(ARMED_ANIMATIONS) do
		local anim = ARMED_BASE[name] or "Idle"
		for _, dir in ipairs(DIRECTIONS) do
			for f = 0, clips[name].Frames - 1 do
				add(name, anim, f, clips[name].Frames, dir, true, 0)
			end
		end
	end
	for _, extra in pairs(ARMED_EXTRA) do
		for _, dir in ipairs(DIRECTIONS) do
			for f = 0, clips[extra.Pose].Frames - 1 do
				add(extra.Host, extra.Pose, f, clips[extra.Pose].Frames, dir, true, extra.Start)
			end
		end
	end
	if paletteOverrides then
		for key in pairs(paletteOverrides) do
			PAL[key] = previous[key]
		end
	end
	local images = {}
	for name, canvas in pairs(canvases) do
		images[name] = canvas:ToEditableImage()
	end
	local function locate(anim)
		local extra = EXTRA_ANIMATIONS[anim] or ARMED_EXTRA[anim]
		return extra and extra.Host or anim, extra and extra.Start or 0
	end
	return {
		EightDirections = true,
		Images = images,
		Image = images.Idle,
		ArmedImage = images.IdleSword,
		IsArmed = function(anim)
			return images[anim] ~= nil and ARMED_BASE[anim] ~= nil or ARMED_EXTRA[anim] ~= nil
		end,
		GetFrameImage = function(anim)
			local host = locate(anim)
			return images[host]
		end,
		GetFrameOffset = function(anim, dir, frame)
			local _, start = locate(anim)
			return Vector2.new((start + frame) * OUTPUT_W, dirIndex[dir] * OUTPUT_H)
		end,
	}
end

return CharacterSprites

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

local OUTPUT_W, OUTPUT_H = 32, 64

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
	local palette = table.clone(PAL)
	for key in pairs(paletteOverrides or {}) do
		PAL[key] = previous[key]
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
	local widths = {}
	local function createAtlas(name, width)
		assert(width <= 32, "Animação excede a largura máxima da spritesheet")
		widths[name] = width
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
	-- Arte construída diretamente na grade 32 x 64. O corpo físico não acompanha os offsets.
	local function renderNative(direction, pose, sword)
		local c = PixelCanvas.new(OUTPUT_W, OUTPUT_H)
		local skin = PAL.S
		local shirt = look.HasOutfit and PAL.T or skin
		local pants = look.HasPants and PAL.P or skin
		local boot = look.HasBoots and PAL.K or pants
		local head = look.HasHair and PAL.H or skin
		local side = direction == "Left" or direction == "DownLeft" or direction == "UpLeft"
		local back = direction == "Up" or direction == "UpLeft"
		local hairStyle = look.HairStyle or "Curto"
		if pose.lying then
			-- Cabeça, tronco, braço e pernas distintos ao longo do chão.
			local y = 51 + math.min(pose.lying, 2)
			c:Fill(2, y, 10, 6, head)
			c:Fill(3, y + 4, 8, 5, skin)
			c:Fill(11, y + 4, 10, 7, shirt)
			c:Fill(10, y + 9, 7, 2, PAL.s)
			c:Fill(21, y + 6, 7, 4, pants)
			c:Fill(27, y + 7, 3, 3, boot)
			if not back then
				c:Set(4, y + 6, PAL.EYE)
			end
		elseif pose.ball then
			-- Membros recolhidos com cabelos e roupa em áreas reconhecíveis.
			local y = 38
			c:Fill(8, y, 16, 5, head)
			c:Fill(5, y + 5, 22, 12, shirt)
			c:Fill(7, y + 17, 18, 5, pants)
			c:Fill(10, y + 22, 12, 3, boot)
			c:Fill(6, y + 7, 5, 6, skin)
			c:Fill(11, y + 2, 10, 6, head)
			if pose.ball % 2 == 0 then
				c:Fill(17, y + 10, 6, 3, PAL.t)
			else
				c:Fill(7, y + 14, 7, 3, PAL.t)
				c:Fill(18, y + 7, 4, 3, skin)
			end
		else
			local crouch = math.clamp(pose.kneel and 5 or pose.crouch or 0, 0, 5) * 2
			local bob = math.clamp(pose.bob or 0, -1, 1) * 2
			local lean = math.clamp(pose.lean or 0, -1, 1)
			local top = math.clamp(1 + crouch - bob, 1, 14)
			local x = 4 + lean
			local hip = math.min(48 + crouch - bob, 54)
			local swing = math.clamp(pose.swing or 0, -3, 3)
			-- Pernas e sapatos, com uma pequena separação para a leitura da passada.
			local l = math.clamp(9 + swing, 2, 23)
			local r = math.clamp(18 - swing, 4, 25)
			c:Fill(l, hip, 6, math.max(1, 60 - hip), pants)
			c:Fill(r, hip, 6, math.max(1, 60 - hip), pants)
			c:Fill(l - 1, 58, 7, 3, boot)
			c:Fill(r, 58, 7, 3, boot)
			c:Fill(l + 4, hip + 2, 1, math.max(1, 56 - hip), PAL.p)
			-- Tronco e braços, com manga curta e punhos.
			local torsoTop = top + 25
			c:Fill(9 + lean, torsoTop, 14, 19, shirt)
			c:Fill(10 + lean, torsoTop + 3, 2, 12, look.HasOutfit and PAL.t or PAL.s)
			c:Fill(19 + lean, torsoTop + 7, 2, 9, look.HasOutfit and PAL.t or PAL.s)
			local arm = math.clamp(pose.arm or 0, -3, 3)
			c:Fill(5 + lean, torsoTop + 2 - arm, 4, 7, shirt)
			c:Fill(5 + lean, torsoTop + 9 - arm, 4, 8, skin)
			c:Fill(23 + lean, torsoTop + 2 + arm, 4, 7, shirt)
			c:Fill(23 + lean, torsoTop + 9 + arm, 4, 8, skin)
			if pose.punch then
				local punchY = math.clamp(torsoTop + 7, 1, 58)
				c:Fill(side and 1 or 23, punchY, 7, 4, skin)
			end
			-- Cabeça em pixels nativos, com franja irregular e mechas individuais.
			c:Fill(x + 4, top + 1, 16, 3, head)
			c:Fill(x + 2, top + 4, 20, 15, head)
			c:Fill(x + 4, top + 13, 16, 10, back and head or skin)
			if not back then
				c:Fill(x + 3, top + 13, 3, 6, skin)
				c:Fill(x + 18, top + 13, 3, 6, skin)
				c:Fill(x + (side and 5 or 7), top + 15, 2, 3, PAL.EYE)
				if not (direction == "Left") then
					c:Fill(x + 15, top + 15, 2, 3, PAL.EYE)
				end
				c:Fill(x + 9, top + 21, 6, 1, PAL.s)
			end
			if look.HasHair then
				c:Fill(x + 3, top + 7, 18, 6, PAL.h)
				c:Fill(x + 4, top + 11, 4, hairStyle == "Raspado" and 1 or 5, head)
				c:Fill(x + 10, top + 10, 4, hairStyle == "Raspado" and 2 or 6, head)
				c:Fill(x + 17, top + 10, 3, hairStyle == "Raspado" and 2 or 6, head)
				c:Fill(x + 6, top + 5, 5, 1, PAL.Hm)
				c:Fill(x + 14, top + 7, 4, 1, PAL.Hm)
				if hairStyle == "Grande" or hairStyle == "Abaixo" or hairStyle == "Ondas" then
					c:Fill(x + 1, top + 13, 3, 13, head)
					c:Fill(x + 20, top + 13, 3, 13, head)
				end
			end
			if sword then
				local sx = side and 3 or 27
				local sy = math.clamp(torsoTop + 13 + arm, 10, 51)
				c:Fill(sx, sy, 2, 6, PAL.W)
				c:Fill(sx - 2, sy - 1, 6, 2, PAL.G)
				c:Fill(sx, math.max(1, sy - 12), 2, 11, PAL.M)
				c:Set(sx, math.max(1, sy - 13), PAL.L)
			end
		end
		c:AddOutline(OUTLINE)
		return c
	end
	local function add(name, anim, index, _count, direction, sword, start)
		local drawDir, mirrored = drawing(direction)
		local pose = poseAt(anim, index)
		local frame = renderNative(drawDir, pose, sword)
		canvases[name]:Blit(frame, (start + index) * OUTPUT_W, dirIndex[direction] * OUTPUT_H, mirrored)
	end

	local function buildAtlas(name)
		local old = table.clone(PAL)
		for key, value in pairs(palette) do
			PAL[key] = value
		end
		canvases[name] = PixelCanvas.new(widths[name] * OUTPUT_W, #DIRECTIONS * OUTPUT_H)
		local anim = ARMED_BASE[name] or name
		local sword = ARMED_BASE[name] ~= nil
		for _, dir in ipairs(DIRECTIONS) do
			for f = 0, clips[name].Frames - 1 do
				add(name, anim, f, clips[name].Frames, dir, sword, 0)
			end
		end
		for extraName, extra in pairs(EXTRA_ANIMATIONS) do
			if extra.Host == name then
				for _, dir in ipairs(DIRECTIONS) do
					for f = 0, clips[extraName].Frames - 1 do
						add(name, extraName, f, clips[extraName].Frames, dir, false, extra.Start)
					end
				end
			end
		end
		for _, extra in pairs(ARMED_EXTRA) do
			if extra.Host == name then
				for _, dir in ipairs(DIRECTIONS) do
					for f = 0, clips[extra.Pose].Frames - 1 do
						add(name, extra.Pose, f, clips[extra.Pose].Frames, dir, true, extra.Start)
					end
				end
			end
		end
		for key, value in pairs(old) do
			PAL[key] = value
		end
		local image = canvases[name]:ToEditableImage()
		canvases[name] = nil
		assert(image, "Falha ao criar imagem da animação " .. name)
		return image
	end
	local images = { Idle = buildAtlas("Idle") }
	local lastName

	local function locate(anim)
		local extra = EXTRA_ANIMATIONS[anim] or ARMED_EXTRA[anim]
		return extra and extra.Host or anim, extra and extra.Start or 0
	end
	local function getFrameImage(first, second)
		-- Renderer usa ponto; prévia legada usa dois-pontos.
		local anim = type(first) == "table" and second or first
		local host = locate(anim)
		assert(widths[host], "Animação desconhecida: " .. tostring(anim))
		if images[host] then
			return images[host]
		end
		if lastName and images[lastName] then
			images[lastName]:Destroy()
			images[lastName] = nil
		end
		lastName = nil
		local image = buildAtlas(host)
		images[host] = image
		lastName = host
		return image
	end
	return {
		EightDirections = true,
		FrameWidth = OUTPUT_W,
		FrameHeight = OUTPUT_H,
		Images = images,
		Image = images.Idle,
		ArmedImage = images.Idle,
		IsArmed = function(anim)
			return ARMED_BASE[anim] ~= nil or ARMED_EXTRA[anim] ~= nil
		end,
		GetFrameImage = getFrameImage,
		GetFrameOffset = function(anim, dir, frame)
			local _, start = locate(anim)
			return Vector2.new((start + frame) * OUTPUT_W, dirIndex[dir] * OUTPUT_H)
		end,
	}
end

return CharacterSprites

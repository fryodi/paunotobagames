--[[
	CharacterSprites — desenha por código a spritesheet do personagem (design original) e a
	entrega como EditableImage. Nada de assets externos.

	Cada quadro = 16 x 32 px. Linhas da sheet = animação x direção:
	  animações: Idle (2), Walk (60), Run (30), Roll (10), Attack (3), Pickup (9), Hurt (4), Death (8)
	  direções : Down, Up, Left, Right  (Right é o espelho de Left)

	O corpo é montado em camadas: modelo base (pele) + cabelo, roupa, calça/botas e capa.
	Quais camadas aparecem vem do SkinConfig (loadout de skins); trocar a skin não muda o desenho.

	Rolamento (10 quadros): agacha, impulso, mortal (4 quadros), aterrissa, ajoelhado, levanta, em pé.
]]

local Config = require(script.Parent.Parent.Config)
local PixelCanvas = require(script.Parent.PixelCanvas)

local C = Color3.fromRGB

local PAL = {
	H = C(52, 38, 34),
	h = C(92, 68, 58), -- cabelo / brilho
	S = C(247, 206, 164),
	s = C(224, 164, 124), -- pele / sombra
	E = C(34, 26, 46),
	B = C(238, 144, 128), -- olho / bochecha
	T = C(42, 40, 46),
	t = C(28, 26, 32),
	U = C(66, 62, 72), -- túnica / sombra / manga
	Y = C(236, 178, 60),
	y = C(194, 136, 40), -- cachecol
	P = C(64, 64, 74),
	p = C(46, 46, 54), -- calça
	K = C(28, 26, 32),
	k = C(52, 50, 58), -- bota
	L = C(226, 232, 244),
	M = C(170, 178, 194),
	D = C(112, 120, 138), -- lâmina / aço
	G = C(236, 190, 80),
	W = C(120, 82, 54), -- guarda dourada / cabo
	V = C(150, 46, 44),
	v = C(104, 30, 32), -- capa / sombra
}
local OUTLINE = C(40, 26, 36)

-- Quais camadas do modelo base entram no desenho. O SkinConfig troca isso por skin.
local DEFAULT_LOOK = {
	HasHair = true,
	HasOutfit = true,
	HasPants = true,
	HasBoots = true,
	HasCape = false,
}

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

-- Paleta adaptada ao loadout: sem cabelo/roupa, as peças viram tom de pele.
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

local ANIMATIONS = { "Idle", "Walk", "Run", "Roll", "Attack", "Pickup", "Hurt", "Death" }
-- Animacoes extras dividem a linha de outra animacao (a sheet fica abaixo do limite
-- de 1024 px de altura do EditableImage). Start = primeiro quadro livre da linha.
local EXTRA_ANIMATIONS = {
	AttackHeavy = { Host = "Attack", Start = 3 },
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
local DIRECTIONS = { "Down", "Up", "Left", "Right" }

local FRAME_W, FRAME_H = Config.Character.FrameWidth, Config.Character.FrameHeight
local FOOT = 29 -- última linha das botas

-- Cabeças 10x10 ("." = vazio)
local HEAD_FRONT = {
	"..HHHHHH..",
	".HHHhhHHH.",
	"HHHHHHHHHH",
	"HHHHHHHHHH",
	"HHHSSSSHHH",
	"HHSSSSSSHH",
	"HSSESSSESH",
	"HSSESSSESH",
	".SBSSSSBS.",
	"..SSssSS..",
}
local HEAD_BACK = {
	"..HHHHHH..",
	".HHHhhHHH.",
	"HHHHHHHHHH",
	"HHHHHHHHHH",
	"HHHHhHHHHH",
	"HHHHHHHHHH",
	"HHHHHHHHHH",
	"HHHHHHHHHH",
	".HHHHHHHH.",
	"..SSSSSS..",
}
local HEAD_SIDE = { -- olhando para a esquerda
	"...HHHHH..",
	"..HHhhHHH.",
	".HHHHHHHHH",
	"HHHHHHHHHH",
	"HHHHHHHHHH",
	"HHSSHHHHHH",
	"SESSHHHHHH",
	"SESSHsHHHH",
	"SSBSHsHHH.",
	".SSSSHHH..",
}

-- Cabeça do modelo base: careca, só a pele (usada quando a skin não tem cabelo).
-- Mantém olhos e bochechas para o rosto nunca sumir.
local HEAD_BALD_FRONT = {
	"..SSSSSS..",
	".SSSSSSSS.",
	"SSSSSSSSSS",
	"SSSSSSSSSS",
	"SSSSSSSSSS",
	"SSSSSSSSSS",
	"SSESSSSESS",
	"SSESSSSESS",
	".SBSSSSBS.",
	"..SSssSS..",
}
local HEAD_BALD_BACK = {
	"..SSSSSS..",
	".SSSSSSSS.",
	"SSSSSSSSSS",
	"SSSSSSSSSS",
	"SSSSSSSSSS",
	"SSSSSSSSSS",
	"SSSSSSSSSS",
	"SSSSSSSSSS",
	".SSSSSSSS.",
	"..SSssSS..",
}
local HEAD_BALD_SIDE = {
	"...SSSSS..",
	"..SSSSSSS.",
	".SSSSSSSSS",
	"SSSSSSSSSS",
	"SSSSSSSSSS",
	"SSSSSSSSSS",
	"SESSSSSSSS",
	"SESSSSSSSS",
	"SSBSSSSSS.",
	".SSSSSSSS.",
}

-- Cabeça raspada (buzz cut): cabelo curto no topo e nas laterais, rosto de fora com olhos.
local HEAD_RASPADO_FRONT = {
	"..HHHHHH..",
	".HHHhhHHH.",
	"HHSSSSSSHH",
	"HSSSSSSSSH",
	"SSSSSSSSSS",
	"SSSSSSSSSS",
	"SSESSSSESS",
	"SSESSSSESS",
	".SBSSSSBS.",
	"..SSssSS..",
}
local HEAD_RASPADO_BACK = {
	"..HHHHHH..",
	".HHHhhHHH.",
	"HHHHHHHHHH",
	"HHHHHHHHHH",
	"HHHHhHHHHH",
	"HHHHHHHHHH",
	"HHHHHHHHHH",
	"HHHHHHHHHH",
	"SHHHHHHHHS",
	"..SSssSS..",
}
local HEAD_RASPADO_SIDE = {
	"...HHHHH..",
	"..HHhhHHH.",
	".HHHHHHHHH",
	"SSHHHHHHHH",
	"SSSSHHHHHH",
	"SSSSHHHHHH",
	"SESSHHHHHH",
	"SESSHsHHHH",
	"SSBSHsHHH.",
	".SSSSHHH..",
}

-- Cabelo por estilo: além do modelo padrão (Curto), acrescenta fios fora da cabeça.
-- Coordenadas relativas ao canto superior esquerdo da cabeça 10x10.
local HAIR_EXTRA = {
	Grande = {
		Down = { { -1, 2 }, { -1, 3 }, { -1, 4 }, { 10, 2 }, { 10, 3 }, { 10, 4 }, { 1, 10 }, { 2, 10 }, { 3, 10 }, { 4, 10 }, { 5, 10 }, { 6, 10 }, { 7, 10 }, { 8, 10 } },
		Up = { { -1, 2 }, { -1, 3 }, { -1, 4 }, { 10, 2 }, { 10, 3 }, { 10, 4 }, { 1, 10 }, { 2, 10 }, { 3, 10 }, { 4, 10 }, { 5, 10 }, { 6, 10 }, { 7, 10 }, { 8, 10 } },
		Left = { { 8, 10 }, { 9, 10 }, { 8, 11 }, { 9, 11 }, { 10, 7 }, { 10, 8 }, { 10, 9 } },
	},
	Abaixo = {
		Down = { { -1, 2 }, { -1, 3 }, { -1, 4 }, { -1, 5 }, { 10, 2 }, { 10, 3 }, { 10, 4 }, { 10, 5 }, { 0, 9 }, { 1, 9 }, { 2, 9 }, { 3, 9 }, { 4, 9 }, { 5, 9 }, { 6, 9 }, { 7, 9 }, { 8, 9 }, { 9, 9 }, { 1, 10 }, { 2, 10 }, { 3, 10 }, { 4, 10 }, { 5, 10 }, { 6, 10 }, { 7, 10 }, { 8, 10 }, { 1, 11 }, { 2, 11 }, { 7, 11 }, { 8, 11 } },
		Up = { { -1, 2 }, { -1, 3 }, { -1, 4 }, { -1, 5 }, { 10, 2 }, { 10, 3 }, { 10, 4 }, { 10, 5 }, { 0, 9 }, { 1, 9 }, { 2, 9 }, { 3, 9 }, { 4, 9 }, { 5, 9 }, { 6, 9 }, { 7, 9 }, { 8, 9 }, { 9, 9 }, { 1, 10 }, { 2, 10 }, { 3, 10 }, { 4, 10 }, { 5, 10 }, { 6, 10 }, { 7, 10 }, { 8, 10 }, { 1, 11 }, { 2, 11 }, { 7, 11 }, { 8, 11 } },
		Left = { { 8, 10 }, { 9, 10 }, { 8, 11 }, { 9, 11 }, { 8, 12 }, { 9, 12 }, { 10, 6 }, { 10, 7 }, { 10, 8 }, { 10, 9 }, { 10, 10 } },
	},
	-- franja reta cobrindo a testa (o rosto continua com olhos e bochecha)
	Franja = {
		Down = { { 1, 4 }, { 2, 4 }, { 3, 4 }, { 4, 4 }, { 5, 4 }, { 6, 4 }, { 7, 4 }, { 8, 4 }, { 1, 5 }, { 2, 5 }, { 7, 5 }, { 8, 5 } },
		Up = {},
		Left = { { 1, 4 }, { 2, 4 }, { 3, 4 }, { 4, 4 }, { 5, 4 }, { 6, 4 }, { 1, 5 }, { 2, 5 } },
	},
	-- topete espetado para cima
	Espetado = {
		Down = { { 2, -1 }, { 5, -1 }, { 8, -1 }, { 3, -2 }, { 7, -2 }, { 1, 2 }, { 10, 2 } },
		Up = { { 2, -1 }, { 5, -1 }, { 8, -1 }, { 3, -2 }, { 7, -2 } },
		Left = { { 3, -1 }, { 6, -1 }, { 4, -2 }, { 9, 0 } },
	},
	-- coque amarrado no alto
	Coque = {
		Down = { { 4, -2 }, { 5, -2 }, { 6, -2 }, { 4, -1 }, { 5, -1 }, { 6, -1 } },
		Up = { { 4, -2 }, { 5, -2 }, { 6, -2 }, { 4, -1 }, { 5, -1 }, { 6, -1 } },
		Left = { { 6, -2 }, { 7, -2 }, { 6, -1 }, { 7, -1 }, { 8, 1 } },
	},
	-- ondas longas chegando aos ombros
	Ondas = {
		Down = { { -1, 3 }, { -1, 4 }, { -1, 5 }, { -1, 6 }, { 10, 3 }, { 10, 4 }, { 10, 5 }, { 10, 6 }, { 1, 10 }, { 8, 10 }, { 2, 11 }, { 7, 11 } },
		Up = { { -1, 3 }, { -1, 4 }, { -1, 5 }, { -1, 6 }, { 10, 3 }, { 10, 4 }, { 10, 5 }, { 10, 6 } },
		Left = { { 10, 3 }, { 10, 4 }, { 10, 5 }, { 10, 6 }, { 8, 10 }, { 9, 10 }, { 8, 11 }, { 9, 11 } },
	},
}

-- Carimba a cabeça já com o estilo de cabelo escolhido no menu.
local function stampHead(body, look, x, y, direction)
	local style = look.HairStyle or "Curto"
	local noHair = not look.HasHair
	local template
	if noHair then
		if direction == "Down" then
			template = HEAD_BALD_FRONT
		elseif direction == "Up" then
			template = HEAD_BALD_BACK
		else
			template = HEAD_BALD_SIDE
		end
	elseif style == "Raspado" then
		if direction == "Down" then
			template = HEAD_RASPADO_FRONT
		elseif direction == "Up" then
			template = HEAD_RASPADO_BACK
		else
			template = HEAD_RASPADO_SIDE
		end
	elseif direction == "Down" then
		template = HEAD_FRONT
	elseif direction == "Up" then
		template = HEAD_BACK
	else
		template = HEAD_SIDE
	end
	body:Stamp(template, x, y, PAL)
	if not noHair and style ~= "Raspado" and HAIR_EXTRA[style] then
		for _, pixel in ipairs(HAIR_EXTRA[style][direction] or {}) do
			body:Set(x + pixel[1], y + pixel[2], PAL.H)
		end
	end
end

-- Corpo "encolhido" do mortal (12x12). Lateral: olhando para a esquerda; girado em 90° a cada quadro.
local BALL_SIDE = {
	"..HHHHH.....",
	".HHhhHHH....",
	"HHHHHHHHY...",
	"SSHHHHHHYT..",
	"SESHHHHHTTTt",
	"SSBSHHHTTTTt",
	".SSSSyTTTTTt",
	"..PPPPTTTTt.",
	".SSPPPPPTTt.",
	"KKPPPPPPPpp.",
	".KKPPPPPPp..",
	"...pppppp...",
}
-- Mortal visto de frente/costas: rosto, topo da cabeça, costas, sola das botas.
local BALL_FACE = {
	"...HHHHHH...",
	"..HHhhHHHH..",
	".HHHHHHHHHH.",
	".HHSSHHSSHH.",
	".HSSSSSSSSH.",
	".HSESSSSESH.",
	"..SSBSSBSS..",
	"..YYYYYYYY..",
	".TTTTTTTTTt.",
	".TTTTTTTTTt.",
	"..PPPPPPPP..",
	"..KKKKKKKK..",
}
local BALL_TOP = {
	"............",
	"...HHHHHH...",
	"..HHhhhHHH..",
	".HHhhHHHHHH.",
	".HHHHHHHHHH.",
	".HHHHHHHHHH.",
	".HHHHHHHHHH.",
	"..HHHHHHHH..",
	"..TTTTTTTT..",
	".TTTTTTTTTt.",
	"..TTTTTTTt..",
	"............",
}
local BALL_BACK = {
	"...HHHHHH...",
	"..HHHHHHHH..",
	"..YYYYYYYY..",
	".TTTTTTTTTt.",
	".TTTTTTTTTt.",
	".TTTTTTTTTt.",
	".TTTTTTTTTt.",
	"..TKKKKKKt..",
	"..PPPPPPPP..",
	"..PPPPPPPp..",
	"..KKKKKKKK..",
	"............",
}
local BALL_BOTTOM = {
	"............",
	"..TTTTTTTT..",
	"..YYYYYYYY..",
	".PPPPPPPPPP.",
	".PPPPPPPPPP.",
	".PPPPppPPPP.",
	".PPPPppPPPP.",
	".PPPPppPPPP.",
	"..KKK..KKK..",
	"..KkK..KkK..",
	"..KKK..KKK..",
	"............",
}

---------------------------------------------------------------- peças do corpo

-- Perna em 2 partes: coxa e canela+bota (kneeDX articula o joelho).
local function drawLegFront(c, x, top, bottom, kneeDX, look)
	kneeDX = kneeDX or 0
	look = look or DEFAULT_LOOK
	local mid = math.floor((top + bottom) / 2)
	local thigh = look.HasPants and PAL.P or PAL.S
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
				color = dx == 0 and PAL.k or PAL.K
			elseif look.HasPants then
				color = dx == 2 and PAL.p or PAL.P
			else
				color = dx == 2 and PAL.s or PAL.S
			end
			c:Set(x + kneeDX + dx, y, color)
		end
	end
end

local function drawLegSide(c, hx, top, bottom, footOffset, far, kneeDX, look)
	kneeDX = kneeDX or 0
	look = look or DEFAULT_LOOK
	local rows = bottom - top + 1
	local mid = top + math.floor(rows / 2)
	for i = 0, rows - 1 do
		local y = top + i
		local frac = (rows > 1) and (i / (rows - 1)) or 0
		local ox = math.round(footOffset * frac) + (y >= mid and kneeDX or 0)
		local isBoot = y >= bottom - 1
		for dx = 0, 2 do
			local color
			if isBoot and look.HasBoots then
				color = far and PAL.K or ((dx == 0) and PAL.k or PAL.K)
			elseif look.HasPants then
				color = (far or dx == 2) and PAL.p or PAL.P
			else
				color = (far or dx == 2) and PAL.s or PAL.S
			end
			c:Set(hx + ox + dx, y, color)
		end
		if y == bottom and look.HasBoots then
			c:Set(hx + ox - 1, y, PAL.K) -- biquinho da bota (para a esquerda)
		end
	end
end

local function drawTorso(c, x0, x1, top, bottom, look)
	look = look or DEFAULT_LOOK
	for y = top, bottom do
		for x = x0, x1 do
			local shade = (x == x1)
			local color
			if look.HasOutfit then
				if y == top then
					color = shade and PAL.t or PAL.U -- gola da camiseta
				elseif y == bottom and look.HasPants then
					color = PAL.K -- cinto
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

-- Braço em 2 partes (braço + antebraço/mão). elbowX/elbowY articulam o cotovelo.
-- Devolve a posição da mão (onde a espada é segurada).
local function drawArmFront(c, x, top, rows, outerIsLeft, elbowX, elbowY, look)
	look = look or DEFAULT_LOOK
	local upper = math.max(2, math.floor(rows / 2))
	local lower = rows - upper
	local sleeve = look.HasOutfit and PAL.T or PAL.S
	local sleeveShade = look.HasOutfit and PAL.U or PAL.s
	for i = 0, upper - 1 do
		for dx = 0, 1 do
			local outer = (outerIsLeft and dx == 0) or (not outerIsLeft and dx == 1)
			if i < 2 and look.HasOutfit then
				c:Set(x + dx, top + i, outer and sleeve or sleeveShade) -- manga curta
			else
				c:Set(x + dx, top + i, outer and PAL.S or PAL.s)
			end
		end
	end
	local ex = x + (elbowX or 0)
	local ey = top + upper + (elbowY or 0)
	for i = 0, lower - 1 do
		local isHand = i >= lower - 2
		for dx = 0, 1 do
			local outer = (outerIsLeft and dx == 0) or (not outerIsLeft and dx == 1)
			local color = outer and PAL.s or PAL.S
			c:Set(ex + dx, ey + i, color)
		end
	end
	return ex, ey + lower - 1
end

local function drawArmSide(c, x, top, rows, handOffset, far, elbowY, look)
	look = look or DEFAULT_LOOK
	local upper = math.max(2, math.floor(rows / 2))
	local lower = rows - upper
	local sleeve = look.HasOutfit and (far and PAL.t or PAL.T) or (far and PAL.s or PAL.S)
	local sleeveShade = look.HasOutfit and (far and PAL.t or PAL.U) or (far and PAL.s or PAL.S)
	for i = 0, upper - 1 do
		for dx = 0, 1 do
			if i < 2 and look.HasOutfit then
				c:Set(x + dx, top + i, (dx == 0) and sleeveShade or sleeve) -- manga curta
			else
				c:Set(x + dx, top + i, (dx == 0) and PAL.s or PAL.S)
			end
		end
	end
	local ex = x + math.round(handOffset * 0.6)
	local ey = top + upper + (elbowY or 0)
	for i = 0, lower - 1 do
		local ox = math.round(handOffset * 0.6 + handOffset * 0.4 * (i / math.max(1, lower - 1)))
		local isHand = i >= lower - 2
		for dx = 0, 1 do
			local color = far and PAL.s or PAL.S
			c:Set(ex + ox + dx, ey + i, color)
		end
	end
	return ex + math.round(handOffset), ey + lower - 1
end

-- Membro articulado: segmento de 2 px de largura entre dois pontos, com sombra embaixo.
-- É o "recorte" usado na corrida: coxa, canela, braço e antebraço viram peças separadas
-- que giram no quadril/joelho/ombro/cotovelo, em vez de colunas verticais fixas.
local function drawLimb(c, x0, y0, x1, y1, color, shade, thick)
	thick = thick or 2
	local dx, dy = x1 - x0, y1 - y0
	local steps = math.max(math.abs(dx), math.abs(dy), 1)
	for i = 0, steps do
		local t = i / steps
		local x = math.round(x0 + dx * t)
		local y = math.round(y0 + dy * t)
		for w = 0, thick - 1 do
			c:Set(x + w, y, color)
			c:Set(x + w, y + 1, shade)
		end
	end
end

-- Mão: bloco de 2x2 na ponta do antebraço.
local function drawHand(c, x, y, color, shade)
	c:Set(x, y, color)
	c:Set(x + 1, y, color)
	c:Set(x, y + 1, shade)
	c:Set(x + 1, y + 1, shade)
end

-- Bota: 3 px de largura; no perfil o bico aponta para a frente (esquerda).
local function drawFoot(c, x, y, color, shade, side)
	c:Set(x - 1, y, color)
	c:Set(x, y, color)
	c:Set(x + 1, y, shade)
	c:Set(x - 1, y - 1, color)
	c:Set(x, y - 1, color)
	c:Set(x + 1, y - 1, shade)
	if side then
		c:Set(x - 2, y, color)
	end
end

-- Braço levantado (comemoração): sobe reto a partir do ombro, punho no alto.
local function drawArmUp(c, x, shoulder)
	local height = 8
	for i = 1, height do
		local y = shoulder - i
		local isHand = i >= height - 1
		c:Set(x, y, isHand and PAL.S or PAL.U)
		c:Set(x + 1, y, isHand and PAL.s or PAL.T)
	end
	c:Set(x, shoulder - height - 1, PAL.S)
	c:Set(x + 1, shoulder - height - 1, PAL.s)
end

-- Espada na mão: a mão segura o cabo; pomo atrás, guarda dourada e lâmina de 2 px
-- saem para a direção (dx, dy). Assim a empunhadura fica certa, sem a lâmina "torta".
local function drawSword(c, hx, hy, dx, dy, length)
	length = length or 8
	local px, py = -dy, dx -- perpendicular: largura da guarda e da lâmina

	c:Set(hx - math.round(dx), hy - math.round(dy), PAL.W) -- cabo na mão
	c:Set(hx - math.round(dx * 2), hy - math.round(dy * 2), PAL.G) -- pomo
	c:Set(hx + math.round(px), hy + math.round(py), PAL.G) -- guarda
	c:Set(hx - math.round(px), hy - math.round(py), PAL.G)

	for i = 2, length do
		local x, y = hx + math.round(dx * i), hy + math.round(dy * i)
		local tip = i >= length - 1
		c:Set(x, y, tip and PAL.L or PAL.M)
		c:Set(x + math.round(px), y + math.round(py), tip and PAL.M or PAL.D)
	end
end

-- Capa: fica atrás do corpo. De costas (Up) cobre o tronco; de frente (Down) aparece nas
-- bordas; de lado pende atrás, no lado oposto ao olhar.
local function drawCape(c, dir, torsoTop, torsoBottom, sway, shift, lean)
	local top = torsoTop - 1
	local bottom = torsoBottom + 3
	if dir == "Up" then
		for y = top, bottom do
			for x = 3 + sway + shift, 12 + sway + shift do
				local edge = (x == 3 + sway + shift) or (x == 12 + sway + shift) or y == bottom
				c:Set(x, y, edge and PAL.v or PAL.V)
			end
		end
	elseif dir == "Down" then
		for y = top, bottom do
			c:Set(3 + sway + shift, y, PAL.V)
			c:Set(12 + sway + shift, y, PAL.v)
		end
	else
		local x = 10 - lean + sway + shift
		for y = top, bottom do
			c:Set(x, y, PAL.V)
			c:Set(x + 1, y, PAL.v)
		end
		c:Set(x, bottom + 1, PAL.v)
	end
end

---------------------------------------------------------------- poses

-- index: 0-based. Retorna parâmetros do quadro.
local function poseFor(anim, index, frames)
	if anim == "AttackHeavy" then
		-- soco forte: carrega o braco para tras, gira o corpo e desce o golpe
		local poses = {
			{ swing = 0, bob = 0, drop = 0, lean = 0, arm = -1, elbowY = -1 },
			{ swing = 1, bob = 1, drop = 1, lean = -1, arm = -3, elbowY = -2, knee = 1 },
			{ swing = 1, bob = 1, drop = 1, lean = -1, arm = -4, elbowY = -3, knee = 1 },
			{ swing = -1, bob = 0, drop = 0, lean = 2, arm = 2, elbowY = 1, knee = 1 },
			{ swing = -1, bob = 0, drop = 0, lean = 2, arm = 4, elbowY = 2, knee = 2 },
			{ swing = 0, bob = 0, drop = 0, lean = 1, arm = 2, elbowY = 1, knee = 1 },
			{ swing = 0, bob = 0, drop = 0, lean = 0, arm = 0, elbowY = 0 },
		}
		return poses[index % #poses + 1]
	end
	if anim == "Attack" then
		local poses = {
			{ swing = 0, bob = 0, drop = 0, lean = 0, arm = 2 },
			{ swing = 1, bob = 1, drop = 0, lean = 2, arm = -3 },
			{ swing = 0, bob = 0, drop = 0, lean = 1, arm = -1 },
		}
		return poses[index % 3 + 1]
	end
	if anim == "Idle" then
		return { swing = 0, bob = 0, drop = index % 2, lean = 0 }
	end
	local isRun = anim == "Run"
	local phase = (index + (isRun and 0.5 or 0)) / frames
	local s = math.sin(phase * math.pi * 2)
	local c = math.cos(phase * math.pi * 2)
	local swingAmp = isRun and 3 or 2
	local bobAmp = isRun and 3 or 1
	return {
		swing = math.round(s * swingAmp), -- passada (pernas/braços)
		knee = math.round(s * (isRun and 2 or 1)), -- joelho dobra na passada
		elbowY = math.round(s * (isRun and 2 or 1)), -- cotovelo acompanha o braço
		bob = math.floor((1 - math.abs(s)) * bobAmp + 0.5), -- corpo sobe quando as pernas passam juntas
		drop = 0,
		lean = isRun and 2 or 0, -- inclinação à frente na corrida (vista lateral)
		-- nada de "rebolado": o tronco fica no eixo, o natural vem do balanço dos braços e pernas
		sway = 0,
		-- corrida tem fase aérea: no auge da passada os pés saem do chão
		lift = isRun and (math.abs(s) > 0.7 and 1 or 0) or 0,
	}
end

-- Poses "em pé/agachado" do rolamento (os quadros 2..5 são o mortal, desenhados à parte).
-- crouch = quanto o corpo desce; arm = braços para frente (armSame = os dois braços juntos).
local ROLL_POSES = {
	[0] = { crouch = 4, lean = 1, arm = -2, armSame = true }, -- agacha
	[1] = { crouch = 6, lean = 2, arm = -3, armSame = true }, -- impulso
	[6] = { crouch = 7, lean = 2, arm = -2, armSame = true }, -- aterrissa de joelhos
	[7] = { crouch = 7, lean = 0, arm = -1, armSame = true }, -- ajoelhado
	[8] = { crouch = 4, lean = 1, arm = -1, armSame = true }, -- levantando
	[9] = { crouch = 1, lean = 0, arm = 0 }, -- em pé
}
local TUMBLE_ARC = { 3, 6, 6, 3 } -- altura do pulo em cada quadro do mortal
local TUMBLE_SIDE_ROTATION = { 3, 2, 1, 0 } -- giros de 90° (anti-horário no lado esquerdo)

-- Coleta da espada: agacha, toca, levanta a mão (brilho nas costas) e dá um pulinho.
-- lift = os pés saem do chão; bob = o corpo sobe; glow = intensidade do brilho.
local PICKUP_POSES = {
	[0] = { crouch = 1, arm = -1 },
	[1] = { crouch = 4, lean = 1, arm = 1, armSame = true },
	[2] = { crouch = 6, lean = 2, arm = 3, armSame = true }, -- toca na espada
	[3] = { crouch = 5, lean = 1, arm = 2, armSame = true },
	[4] = { crouch = 2, arm = 0 },
	[5] = { crouch = 0, raiseArm = true, glow = 1 },
	[6] = { crouch = 0, raiseArm = true, bob = 2, lift = 2, glow = 2 }, -- auge: mão no alto + brilho + pulo
	[7] = { crouch = 2, raiseArm = true, glow = 1 },
	[8] = { crouch = 0 },
}

-- Ataque leve com a espada: corte rápido na diagonal.
local ATTACK_SWORD_POSES = {
	[0] = { crouch = 0, arm = 1, elbowY = -1, sword = true, swordX = 0.8, swordY = -0.6 },
	[1] = { crouch = 1, arm = 2, elbowY = -2, knee = -1, sword = true, swordX = 0.95, swordY = -0.3 },
	[2] = { crouch = 1, arm = 2, elbowY = -2, knee = -1, sword = true, swordX = 1, swordY = -0.1 },
	[3] = {
		crouch = 0,
		lean = 1,
		arm = 0,
		elbowY = 2,
		elbowX = -1,
		knee = 1,
		sword = true,
		swordX = 0.3,
		swordY = 0.95,
	},
	[4] = {
		crouch = 1,
		lean = 2,
		arm = -2,
		elbowY = 3,
		elbowX = -2,
		knee = 2,
		sword = true,
		swordX = -0.5,
		swordY = 0.85,
	},
	[5] = {
		crouch = 2,
		lean = 2,
		arm = -3,
		elbowY = 2,
		elbowX = -2,
		knee = 1,
		sword = true,
		swordX = -0.9,
		swordY = 0.4,
	},
	[6] = { crouch = 1, lean = 1, arm = -1, elbowY = 1, sword = true, swordX = -0.4, swordY = 0.9 },
	[7] = { crouch = 0, arm = 0, sword = true, swordX = 0, swordY = 1 },
}

-- Ataque pesado: levanta a espada com o corpo e desce com força.
local ATTACK_SWORD_HEAVY_POSES = {
	[0] = { crouch = 1, arm = 1, elbowY = -1, sword = true, swordX = 0.5, swordY = -0.85 },
	[1] = { crouch = 2, arm = 2, elbowY = -2, sword = true, swordX = 0.35, swordY = -0.93 },
	[2] = { crouch = 2, lean = -1, arm = 3, elbowY = -3, sword = true, swordX = 0.15, swordY = -0.99 },
	[3] = { crouch = 1, lean = -1, arm = 3, elbowY = -3, sword = true, swordX = 0, swordY = -1 },
	[4] = { crouch = 1, lean = -1, arm = 3, elbowY = -3, sword = true, swordX = -0.1, swordY = -1 },
	[5] = { crouch = 0, arm = 2, elbowY = -1, sword = true, swordX = 0.1, swordY = -0.99 },
	[6] = { crouch = 0, lean = 1, arm = 1, elbowY = 1, sword = true, swordX = 0.25, swordY = 0.97 },
	[7] = { crouch = 1, lean = 2, arm = 0, elbowY = 2, knee = 1, sword = true, swordX = 0.35, swordY = 0.94 },
	[8] = {
		crouch = 2,
		lean = 2,
		arm = -2,
		elbowY = 3,
		elbowX = -1,
		knee = 2,
		sword = true,
		swordX = 0.3,
		swordY = 0.95,
	},
	[9] = {
		crouch = 3,
		lean = 2,
		arm = -3,
		elbowY = 3,
		elbowX = -2,
		knee = 2,
		sword = true,
		swordX = -0.2,
		swordY = 0.98,
	},
	[10] = {
		crouch = 3,
		lean = 2,
		arm = -3,
		elbowY = 2,
		elbowX = -2,
		knee = 1,
		sword = true,
		swordX = -0.7,
		swordY = 0.7,
	},
	[11] = { crouch = 2, lean = 1, arm = -2, elbowY = 1, sword = true, swordX = -0.5, swordY = 0.85 },
	[12] = { crouch = 2, arm = -2, elbowY = 1, sword = true, swordX = -0.2, swordY = 0.98 },
	[13] = { crouch = 1, arm = -1, sword = true, swordX = 0, swordY = 1 },
	[14] = { crouch = 0, arm = 0, sword = true, swordX = 0, swordY = 1 },
	[15] = { crouch = 0, sword = true, swordX = 0, swordY = 1 },
}

-- Investida: recua, avança o corpo e empala com a espada à frente.
local ATTACK_SWORD_DASH_POSES = {
	[0] = { crouch = 2, arm = 1, elbowY = -1, sword = true, swordX = 0.3, swordY = 0.95 },
	[1] = { crouch = 4, arm = 2, elbowY = -2, sword = true, swordX = 0.2, swordY = 0.98 },
	[2] = { crouch = 3, arm = 2, elbowY = -1, sword = true, swordX = 0.1, swordY = 0.99 },
	-- estocada: pernas esticadas, corpo jogado para frente e braço reto com a espada à frente
	[3] = { crouch = 1, lean = 2, arm = -4, swing = 4, shiftX = 3, sword = true, thrust = true, swordLength = 6 },
	[4] = { crouch = 0, lean = 2, arm = -5, swing = 4, shiftX = 3, sword = true, thrust = true, swordLength = 7 },
	[5] = { crouch = 0, lean = 2, arm = -5, swing = 4, shiftX = 3, sword = true, thrust = true, swordLength = 7 },
	[6] = { crouch = 0, lean = 2, arm = -5, swing = 4, shiftX = 3, sword = true, thrust = true, swordLength = 7 },
	[7] = { crouch = 1, lean = 2, arm = -4, swing = 3, shiftX = 2, sword = true, thrust = true, swordLength = 6 },
	[8] = { crouch = 2, arm = -2, sword = true, swordX = 0.2, swordY = 0.98 },
	[9] = { crouch = 0, arm = 0, sword = true, swordX = 0, swordY = 1 },
}

-- Dano: recuo curto (braços sobem, corpo afunda) e volta.
local HURT_POSES = {
	[0] = { crouch = 2, lean = -1, arm = -2, elbowY = -1, drop = 1 },
	[1] = { crouch = 5, lean = -2, arm = -3, elbowY = -2, knee = 2, drop = 1 },
	[2] = { crouch = 6, lean = -2, arm = -2, elbowY = -2, knee = 3 },
	[3] = { crouch = 3, lean = -1, arm = -1, elbowY = -1, knee = 1 },
}

-- Morte: dobra os joelhos, cai para trás e fica estirado no chão.
local DEATH_POSES = {
	[0] = { crouch = 1, lean = -1, arm = -2, elbowY = -1 },
	[1] = { crouch = 4, lean = -2, arm = -3, elbowY = -2, knee = 2 },
	[2] = { crouch = 7, lean = -2, arm = -2, elbowY = -1, knee = 3 },
}

-- Corrida: 4 quadros-chave (contato, apoio, passagem, voo) espelhados em 8.
-- Offsets em px a partir do quadril (pernas) e do ombro (braços); x negativo = frente.
-- O braço de trás tem o bíceps descendo e o antebraço subindo, como na referência.
local RUN_SIDE_KEYS = {
	{ -- contato: perna de perto à frente, perna de trás empurrando
		bob = 0,
		nearKnee = { -3, 3 },
		nearFoot = { -4, 7 },
		farKnee = { 3, 2 },
		farFoot = { 4, 5 },
		nearElbow = { 2, 3 },
		nearHand = { -1, -2 },
		farElbow = { -2, 3 },
		farHand = { -3, -2 },
	},
	{ -- apoio: corpo afunda, pé da frente planta, perna de trás começa a vir
		bob = 1,
		nearKnee = { -2, 3 },
		nearFoot = { -1, 7 },
		farKnee = { 2, 2 },
		farFoot = { 3, 4 },
		nearElbow = { 2, 3 },
		nearHand = { 0, -1 },
		farElbow = { -2, 3 },
		farHand = { -2, -1 },
	},
	{ -- passagem: pernas cruzam, corpo sobe
		bob = 0,
		nearKnee = { 2, 3 },
		nearFoot = { 2, 6 },
		farKnee = { -2, 2 },
		farFoot = { -2, 6 },
		nearElbow = { 1, 3 },
		nearHand = { -2, -1 },
		farElbow = { -1, 3 },
		farHand = { -2, -1 },
	},
	{ -- voo: perna de perto esticada atrás, perna de trás à frente com joelho alto
		bob = -1,
		nearKnee = { 3, 2 },
		nearFoot = { 4, 4 },
		farKnee = { -4, 2 },
		farFoot = { -4, 5 },
		nearElbow = { -2, 3 },
		nearHand = { -3, -2 },
		farElbow = { 2, 3 },
		farHand = { -1, -2 },
	},
}

-- Corrida de frente/costas: pernas alternam o joelho alto, braços dobrados sobem ao peito.
local RUN_FRONT_KEYS = {
	{ -- esquerda à frente no ar, direita plantada; esquerda atrás, direita à frente
		bob = 0,
		kneeL = { 0, -1 },
		footL = { 0, 3 },
		kneeR = { 1, 2 },
		footR = { 1, 7 },
		elbowL = { 0, 2 },
		handL = { 0, 1 },
		elbowR = { 1, 2 },
		handR = { -3, -2 },
	},
	{ -- esquerda desce e planta, direita sobe
		bob = 1,
		kneeL = { 0, 1 },
		footL = { 0, 7 },
		kneeR = { 0, 0 },
		footR = { 0, 5 },
		elbowL = { 0, 2 },
		handL = { 1, -1 },
		elbowR = { 0, 2 },
		handR = { -1, 0 },
	},
	{ -- direita à frente no ar; braços trocam
		bob = 0,
		kneeL = { 1, 2 },
		footL = { 1, 7 },
		kneeR = { 0, -1 },
		footR = { 0, 3 },
		elbowL = { 0, 2 },
		handL = { 3, -2 },
		elbowR = { 0, 2 },
		handR = { 0, 1 },
	},
	{ -- direita planta, esquerda sobe
		bob = -1,
		kneeL = { 0, 0 },
		footL = { 0, 5 },
		kneeR = { 0, 1 },
		footR = { 0, 7 },
		elbowL = { 0, 2 },
		handL = { 1, -1 },
		elbowR = { 0, 2 },
		handR = { -1, -1 },
	},
}

-- Espelha um quadro-chave trocando perto/longe (ou esquerda/direita na frente).
local function mirrorRunKey(key)
	return {
		bob = key.bob,
		nearKnee = key.farKnee,
		nearFoot = key.farFoot,
		farKnee = key.nearKnee,
		farFoot = key.nearFoot,
		nearElbow = key.farElbow,
		nearHand = key.farHand,
		farElbow = key.nearElbow,
		farHand = key.nearHand,
		kneeL = key.kneeR,
		footL = key.footR,
		kneeR = key.kneeL,
		footR = key.footL,
		elbowL = key.elbowR,
		handL = key.handR,
		elbowR = key.elbowL,
		handR = key.handL,
	}
end

local RUN_SIDE = {}
local RUN_FRONT = {}
for i = 1, 4 do
	RUN_SIDE[i] = RUN_SIDE_KEYS[i]
	RUN_SIDE[i + 4] = mirrorRunKey(RUN_SIDE_KEYS[i])
	RUN_FRONT[i] = RUN_FRONT_KEYS[i]
	RUN_FRONT[i + 4] = mirrorRunKey(RUN_FRONT_KEYS[i])
end

-- Brilho em estrela atrás do corpo (conquista).
local GLOW_COLORS = { C(255, 250, 214), C(255, 231, 148), C(255, 196, 92) }
local GLOW_RAYS = {
	{ 0, -1, 11 },
	{ 0, 1, 8 },
	{ -1, 0, 9 },
	{ 1, 0, 9 },
	{ -1, -1, 7 },
	{ 1, -1, 7 },
	{ -1, 1, 6 },
	{ 1, 1, 6 },
}

local function drawGlow(canvas, cx, cy, strength)
	for _, ray in ipairs(GLOW_RAYS) do
		local dx, dy = ray[1], ray[2]
		local len = math.max(2, math.floor(ray[3] * strength))
		for i = 2, len do
			local t = i / len
			local color = t < 0.4 and GLOW_COLORS[1] or (t < 0.7 and GLOW_COLORS[2] or GLOW_COLORS[3])
			local alpha = t < 0.4 and 235 or (t < 0.7 and 190 or 120)
			canvas:Set(cx + dx * i, cy + dy * i, color, alpha)
		end
	end
	canvas:Set(cx, cy, GLOW_COLORS[1], 240)
	canvas:Set(cx - 1, cy, GLOW_COLORS[2], 200)
	canvas:Set(cx + 1, cy, GLOW_COLORS[2], 200)
	canvas:Set(cx, cy - 1, GLOW_COLORS[2], 200)
	canvas:Set(cx, cy + 1, GLOW_COLORS[2], 200)
end

-- Junta sombra + corpo (com contorno) no quadro final.
local function compose(body, shadowRows, glow)
	body:AddOutline(OUTLINE)
	local frame = PixelCanvas.new(FRAME_W, FRAME_H)
	local alpha = 70
	frame:Fill(4, 28, 8, 1, Color3.new(0, 0, 0), alpha)
	frame:Fill(3, 29, 10, 1, Color3.new(0, 0, 0), alpha)
	frame:Fill(4, 30, 8, 1, Color3.new(0, 0, 0), alpha)
	if glow then
		drawGlow(frame, 8, 15, glow)
	end
	frame:Blit(body, 0, 0, false)
	return frame
end

local function renderFrame(dir, pose, look)
	look = look or DEFAULT_LOOK
	local body = PixelCanvas.new(FRAME_W, FRAME_H)
	local bob, drop, lean, swing = pose.bob or 0, pose.drop or 0, pose.lean or 0, pose.swing or 0
	local crouch = pose.crouch or 0
	local armSwing = pose.arm or swing
	local lift = pose.lift or 0
	local sway = pose.sway or 0
	local knee = pose.knee or 0
	local elbowX = pose.elbowX or 0
	local elbowY = pose.elbowY or 0
	-- deslocamento lateral só na vista de lado (dá espaço para a estocada sair do corpo)
	local shift = (pose.shiftX and dir == "Left") and pose.shiftX or 0

	local hipY = 22 - bob + crouch
	local torsoTop = 14 - bob + drop + crouch
	local torsoBottom = hipY - 1
	local headTop = 4 - bob + drop + crouch
	local armRows = 6
	local handX, handY

	if dir == "Down" or dir == "Up" then
		drawLegFront(body, 5 + shift, hipY - lift, FOOT - math.max(0, swing) - lift, math.round(knee * 0.6), look)
		drawLegFront(body, 8 + shift, hipY - lift, FOOT - math.max(0, -swing) - lift, -math.round(knee * 0.6), look)
		if look.HasCape and dir ~= "Up" then
			drawCape(body, dir, torsoTop, torsoBottom, sway, shift, lean)
		end
		drawTorso(body, 4 + sway + shift, 11 + sway + shift, torsoTop, torsoBottom, look)
		if look.HasCape and dir == "Up" then
			drawCape(body, dir, torsoTop, torsoBottom, sway, shift, lean)
		end
		local armShift = math.clamp(armSwing, -1, 1)
		local rightShift = pose.armSame and armShift or -armShift
		local rightElbowY = elbowY
		if pose.swordSteady then
			rightShift = math.round(rightShift * 0.25) -- braço da espada quase firme ao andar
			rightElbowY = math.round(rightElbowY * 0.25)
		elseif pose.thrust then
			rightShift = -math.round(armSwing) -- braço esticado de verdade na estocada
		end
		drawArmFront(
			body,
			2 + sway + shift,
			torsoTop + 1 + armShift,
			armRows,
			true,
			math.round(elbowX * 0.4),
			math.round(elbowY * 0.4),
			look
		)
		if not pose.raiseArm then
			handX, handY = drawArmFront(
				body,
				12 + sway + shift,
				torsoTop + 1 + rightShift,
				armRows,
				false,
				elbowX,
				rightElbowY,
				look
			)
		end
		stampHead(body, look, 3 + sway + shift, headTop, dir == "Down" and "Down" or "Up")
		if pose.raiseArm then
			drawArmUp(body, 12 + sway + shift, torsoTop + 1)
			handX, handY = 12 + sway + shift, torsoTop - 8
		end
	else -- "Left" (Right é gerado espelhando)
		local farArm = pose.armSame and armSwing or -armSwing
		local nearArm = pose.swordSteady and math.round(armSwing * 0.25) or armSwing
		drawArmSide(body, 7 - lean + sway + shift, torsoTop + 1, armRows, farArm, true, elbowY, look)
		drawLegSide(body, 6 + shift, hipY - lift, FOOT - lift, swing, true, math.round(knee * 0.6), look)
		drawLegSide(body, 6 + shift, hipY - lift, FOOT - lift, -swing, false, -math.round(knee * 0.6), look)
		if look.HasCape then
			drawCape(body, dir, torsoTop, torsoBottom, sway, shift, lean)
		end
		drawTorso(body, 5 - lean + sway + shift, 10 - lean + sway + shift, torsoTop, torsoBottom, look)
		if not pose.raiseArm then
			handX, handY =
				drawArmSide(body, 7 - lean + sway + shift, torsoTop + 1, armRows, nearArm, false, elbowY, look)
		end
		stampHead(body, look, 3 - lean + sway + shift, headTop, "Left")
		if pose.raiseArm then
			drawArmUp(body, 9 - lean + sway + shift, torsoTop + 1)
			handX, handY = 9 - lean + sway + shift, torsoTop - 8
		end
	end

	if pose.sword then
		local swordX, swordY = pose.swordX, pose.swordY
		if pose.thrust then
			if dir == "Down" or dir == "Up" then
				swordX, swordY = 0, 1
			else
				swordX, swordY = -1, 0
			end
		end
		if not swordX then
			swordX = (dir == "Down" or dir == "Up") and 0 or -0.3
		end
		drawSword(body, handX, handY, swordX, swordY or 0.95, pose.swordLength)
	end

	return compose(body, nil, pose.glow)
end

-- Corrida montada com peças articuladas (coxa/canela, braço/antebraço).
-- index é o quadro 0-based dentro do clipe; 8 quadros-chave cobrem o ciclo.
local function renderRunFrame(dir, index, frames, look, sword)
	look = look or DEFAULT_LOOK
	local body = PixelCanvas.new(FRAME_W, FRAME_H)

	local pants = look.HasPants and PAL.P or PAL.S
	local pantsShade = look.HasPants and PAL.p or PAL.s
	local boot = look.HasBoots and PAL.K or pants
	local bootShade = look.HasBoots and PAL.k or pantsShade
	local sleeve = look.HasOutfit and PAL.T or PAL.S
	local sleeveShade = look.HasOutfit and PAL.t or PAL.s
	local sleeveLight = look.HasOutfit and PAL.U or PAL.S
	local skin, skinShade = PAL.S, PAL.s

	if dir == "Left" then
		local key = RUN_SIDE[math.floor(index * 8 / frames) % 8 + 1]
		local hipY = 22 + key.bob
		local lean = 1
		local hx, sx = 8 - lean, 9 - lean
		local torsoTop = hipY - 8
		local torsoBottom = hipY - 1
		local headTop = hipY - 18
		local shoulderY = torsoTop + 1
		local handX, handY

		-- perna de trás
		drawLimb(body, hx, hipY, hx + key.farKnee[1], hipY + key.farKnee[2], pantsShade, pantsShade)
		drawLimb(
			body,
			hx + key.farKnee[1],
			hipY + key.farKnee[2],
			hx + key.farFoot[1],
			hipY + key.farFoot[2],
			pantsShade,
			pantsShade
		)
		drawFoot(body, hx + key.farFoot[1], hipY + key.farFoot[2], bootShade, bootShade, true)

		-- perna da frente
		drawLimb(body, hx, hipY, hx + key.nearKnee[1], hipY + key.nearKnee[2], pants, pantsShade)
		drawLimb(
			body,
			hx + key.nearKnee[1],
			hipY + key.nearKnee[2],
			hx + key.nearFoot[1],
			hipY + key.nearFoot[2],
			pants,
			pantsShade
		)
		drawFoot(body, hx + key.nearFoot[1], hipY + key.nearFoot[2], boot, bootShade, true)

		if look.HasCape then
			drawCape(body, dir, torsoTop, torsoBottom, 0, 0, lean)
		end
		drawTorso(body, 5 - lean, 10 - lean, torsoTop, torsoBottom, look)

		-- braço de trás (mais escuro). Desenhado por cima do tronco, como no recorte:
		-- em perfil os dois braços precisam aparecer, um claro e um escuro.
		drawLimb(body, sx, shoulderY, sx + key.farElbow[1], shoulderY + key.farElbow[2], sleeveShade, sleeveShade)
		drawLimb(
			body,
			sx + key.farElbow[1],
			shoulderY + key.farElbow[2],
			sx + key.farElbow[1] + key.farHand[1],
			shoulderY + key.farElbow[2] + key.farHand[2],
			skinShade,
			skinShade
		)
		drawHand(
			body,
			sx + key.farElbow[1] + key.farHand[1],
			shoulderY + key.farElbow[2] + key.farHand[2],
			skinShade,
			skinShade
		)

		-- braço da frente (manga mais clara), sobre o tronco: manga + antebraço de pele
		drawLimb(body, sx, shoulderY, sx + key.nearElbow[1], shoulderY + key.nearElbow[2], sleeveLight, sleeveShade)
		drawLimb(
			body,
			sx + key.nearElbow[1],
			shoulderY + key.nearElbow[2],
			sx + key.nearElbow[1] + key.nearHand[1],
			shoulderY + key.nearElbow[2] + key.nearHand[2],
			skin,
			skinShade
		)
		handX = sx + key.nearElbow[1] + key.nearHand[1]
		handY = shoulderY + key.nearElbow[2] + key.nearHand[2]
		drawHand(body, handX, handY, skin, skinShade)

		stampHead(body, look, 3 - lean, headTop, "Left")
		if sword then
			drawSword(body, handX, handY, 0.9, 0.45, 8) -- espada correndo atrás do corpo
		end
	else
		local key = RUN_FRONT[math.floor(index * 8 / frames) % 8 + 1]
		local hipY = 22 + key.bob
		local torsoTop = hipY - 8
		local torsoBottom = hipY - 1
		local headTop = hipY - 18
		local shoulderY = torsoTop + 1
		local hipL, hipR = 5, 8
		local shL, shR = 2, 12
		local handX, handY

		-- pernas (3 px de largura)
		drawLimb(body, hipL, hipY, hipL + key.kneeL[1], hipY + key.kneeL[2], pants, pantsShade, 3)
		drawLimb(
			body,
			hipL + key.kneeL[1],
			hipY + key.kneeL[2],
			hipL + key.footL[1],
			hipY + key.footL[2],
			pants,
			pantsShade,
			3
		)
		drawFoot(body, hipL + key.footL[1], hipY + key.footL[2], boot, bootShade, false)
		drawLimb(body, hipR, hipY, hipR + key.kneeR[1], hipY + key.kneeR[2], pants, pantsShade, 3)
		drawLimb(
			body,
			hipR + key.kneeR[1],
			hipY + key.kneeR[2],
			hipR + key.footR[1],
			hipY + key.footR[2],
			pants,
			pantsShade,
			3
		)
		drawFoot(body, hipR + key.footR[1], hipY + key.footR[2], boot, bootShade, false)

		if look.HasCape then
			drawCape(body, dir, torsoTop, torsoBottom, 0, 0, 0)
		end
		drawTorso(body, 4, 11, torsoTop, torsoBottom, look)

		-- braços dobrados na frente do peito (manga + antebraço de pele)
		drawLimb(body, shL, shoulderY, shL + key.elbowL[1], shoulderY + key.elbowL[2], sleeveLight, sleeveShade)
		drawLimb(
			body,
			shL + key.elbowL[1],
			shoulderY + key.elbowL[2],
			shL + key.elbowL[1] + key.handL[1],
			shoulderY + key.elbowL[2] + key.handL[2],
			skin,
			skinShade
		)
		drawHand(body, shL + key.elbowL[1] + key.handL[1], shoulderY + key.elbowL[2] + key.handL[2], skin, skinShade)
		drawLimb(body, shR, shoulderY, shR + key.elbowR[1], shoulderY + key.elbowR[2], sleeveLight, sleeveShade)
		drawLimb(
			body,
			shR + key.elbowR[1],
			shoulderY + key.elbowR[2],
			shR + key.elbowR[1] + key.handR[1],
			shoulderY + key.elbowR[2] + key.handR[2],
			skin,
			skinShade
		)
		handX = shR + key.elbowR[1] + key.handR[1]
		handY = shoulderY + key.elbowR[2] + key.handR[2]
		drawHand(body, handX, handY, skin, skinShade)

		stampHead(body, look, 3, headTop, dir == "Down" and "Down" or "Up")
		if sword then
			drawSword(body, handX, handY, 0, 1, 8)
		end
	end

	return compose(body, nil, nil)
end

-- Copia uma pose acrescentando a espada (sem sujar a tabela original).
local function withSword(pose)
	local copy = {}
	for key, value in pairs(pose) do
		copy[key] = value
	end
	copy.sword = true
	return copy
end

-- Corpo deitado no chão (quadros finais da morte). Cabeça à esquerda, pés à direita.
local function renderLying(dir, look, lift, sword)
	local body = PixelCanvas.new(FRAME_W, FRAME_H)
	local top = 23 - (lift or 0)
	local skin, skinShade = PAL.S, PAL.s
	local pants = look.HasPants and PAL.P or skin
	local pantsShade = look.HasPants and PAL.p or skinShade
	local tunic = look.HasOutfit and PAL.T or skin
	local tunicShade = look.HasOutfit and PAL.t or skinShade

	-- capa por baixo do corpo
	if look.HasCape then
		body:Fill(6, top + 4, 8, 3, PAL.V)
		body:Fill(6, top + 6, 8, 1, PAL.v)
	end
	-- pernas e botas (à direita)
	body:Fill(11, top + 3, 4, 3, pants)
	body:Set(14, top + 3, pantsShade)
	body:Set(14, top + 4, pantsShade)
	if look.HasBoots then
		body:Fill(13, top + 4, 2, 2, PAL.K)
		body:Set(13, top + 4, PAL.k)
	end
	-- tronco (entre a cabeça e as pernas)
	body:Fill(6, top + 2, 6, 4, tunic)
	body:Fill(6, top + 5, 6, 1, tunicShade)
	-- braço caído à frente
	body:Fill(4, top + 5, 3, 2, skin)
	body:Set(4, top + 5, skinShade)
	-- cabeça deitada (à esquerda), mais alta que o tronco
	if look.HasHair then
		body:Fill(1, top, 6, 3, PAL.H)
		body:Set(2, top, PAL.h)
	end
	body:Fill(1, top + 2, 7, 5, skin)
	body:Set(1, top + 6, skinShade)
	if dir == "Down" then
		body:Set(3, top + 3, PAL.E)
		body:Set(5, top + 3, PAL.E)
	elseif dir == "Left" then
		body:Set(2, top + 4, PAL.E)
	end
	if sword then
		-- espada caída ao lado do corpo
		body:Fill(3, 28, 5, 1, PAL.M)
		body:Set(8, 28, PAL.W)
		body:Set(2, 28, PAL.G)
	end
	return compose(body)
end

local function renderDeathFrame(dir, index, look, sword)
	local pose = DEATH_POSES[index]
	if pose then
		if sword then
			pose = withSword(pose)
		end
		return renderFrame(dir, pose, look)
	end
	-- quadros deitado: 3 desce, 4 encosta, 5+ fica no chão
	local lift = 5
	if index == 4 then
		lift = 2
	elseif index >= 5 then
		lift = 0
	end
	return renderLying(dir, look, lift, sword)
end

local function renderTumble(dir, t, palette)
	local body = PixelCanvas.new(FRAME_W, FRAME_H)
	local ball = PixelCanvas.new(12, 12)
	palette = palette or PAL

	if dir == "Left" then
		ball:Stamp(BALL_SIDE, 0, 0, palette)
		ball = ball:RotatedClockwise(TUMBLE_SIDE_ROTATION[t + 1])
	else
		local sequence
		if dir == "Down" then
			sequence = { BALL_FACE, BALL_TOP, BALL_BACK, BALL_BOTTOM } -- rola para a câmera
		else
			sequence = { BALL_BACK, BALL_BOTTOM, BALL_FACE, BALL_TOP } -- rola para longe da câmera
		end
		ball:Stamp(sequence[t + 1], 0, 0, palette)
	end

	body:Blit(ball, 2, 17 - TUMBLE_ARC[t + 1], false)
	return compose(body)
end

local function renderRollFrame(dir, index, look)
	if index >= 2 and index <= 5 then
		return renderTumble(dir, index - 2, lookPalette(look or DEFAULT_LOOK))
	end
	return renderFrame(dir, ROLL_POSES[index], look)
end

---------------------------------------------------------------- API

local CharacterSprites = {}
CharacterSprites.Animations = ANIMATIONS
CharacterSprites.ArmedAnimations = ARMED_ANIMATIONS
CharacterSprites.Directions = DIRECTIONS
CharacterSprites.DefaultLook = DEFAULT_LOOK

function CharacterSprites.Build(paletteOverrides, lookOverrides)
	-- loadout: quais camadas (cabelo, roupa, capa) entram no desenho
	local look = mergeLook(lookOverrides)
	-- personalizacao: sobrescreve cores da paleta durante a geracao e restaura no final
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
				if anim == "Roll" then
					frame = renderRollFrame(drawDir, f, look)
				elseif anim == "Run" then
					frame = renderRunFrame(drawDir, f, frames, look, false)
				elseif anim == "Pickup" then
					frame = renderFrame(drawDir, PICKUP_POSES[f], look)
				elseif anim == "Hurt" then
					frame = renderFrame(drawDir, HURT_POSES[f], look)
				elseif anim == "Death" then
					frame = renderDeathFrame(drawDir, f, look, false)
				else
					frame = renderFrame(drawDir, poseFor(anim, f, frames), look)
				end
				sheet:Blit(frame, f * FRAME_W, row * FRAME_H, mirrored)
			end
		end
	end

	-- Extras na mesma linha da animacao hospedeira (ex.: AttackHeavy depois de Attack).
	for extraAnim, layout in pairs(EXTRA_ANIMATIONS) do
		local frames = clips[extraAnim].Frames
		for _, dir in ipairs(DIRECTIONS) do
			local row = (animIndex[layout.Host] - 1) * #DIRECTIONS + (dirIndex[dir] - 1)
			local mirrored = dir == "Right"
			local drawDir = mirrored and "Left" or dir
			for f = 0, frames - 1 do
				local frame = renderFrame(drawDir, poseFor(extraAnim, f, frames), look)
				sheet:Blit(frame, (layout.Start + f) * FRAME_W, row * FRAME_H, mirrored)
			end
		end
	end

	-- Segunda sheet: poses com a espada na mão (mesma grade, outro ImageLabel no renderer).
	local armedSheet = PixelCanvas.new(maxFrames(ARMED_ANIMATIONS) * FRAME_W, #ARMED_ANIMATIONS * #DIRECTIONS * FRAME_H)
	local armedBase = { IdleSword = "Idle", WalkSword = "Walk", RunSword = "Run" }
	for _, anim in ipairs(ARMED_ANIMATIONS) do
		local frames = clips[anim].Frames
		for _, dir in ipairs(DIRECTIONS) do
			local row = (armedIndex[anim] - 1) * #DIRECTIONS + (dirIndex[dir] - 1)
			local mirrored = dir == "Right"
			local drawDir = mirrored and "Left" or dir
			for f = 0, frames - 1 do
				local frame
				if anim == "AttackSword" then
					frame = renderFrame(drawDir, ATTACK_SWORD_POSES[f], look)
				elseif anim == "AttackSwordHeavy" then
					frame = renderFrame(drawDir, ATTACK_SWORD_HEAVY_POSES[f], look)
				elseif anim == "AttackSwordDash" then
					frame = renderFrame(drawDir, ATTACK_SWORD_DASH_POSES[f], look)
				elseif anim == "RunSword" then
					frame = renderRunFrame(drawDir, f, frames, look, true)
				elseif anim == "HurtSword" then
					frame = renderFrame(drawDir, withSword(HURT_POSES[f]), look)
				elseif anim == "DeathSword" then
					frame = renderDeathFrame(drawDir, f, look, true)
				else
					local pose = poseFor(armedBase[anim], f, frames)
					pose.sword = true
					pose.swordSteady = true
					frame = renderFrame(drawDir, pose, look)
				end
				armedSheet:Blit(frame, f * FRAME_W, row * FRAME_H, mirrored)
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
			return armedIndex[anim] ~= nil
		end,
		-- posição (em px) do quadro dentro da sheet (base ou armada)
		GetFrameOffset = function(anim, dir, frame)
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

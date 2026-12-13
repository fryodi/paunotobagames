--[[
	CharacterSprites — desenha por código a spritesheet do personagem (design original) e a
	entrega como EditableImage. Nada de assets externos.

	Cada quadro = 16 x 32 px. Linhas da sheet = animação x direção:
	  animações: Idle (2 quadros), Walk (6), Run (8), Roll (10), Attack (3), Pickup (9)
	  direções : Down, Up, Left, Right  (Right é o espelho de Left)

	Rolamento (10 quadros): agacha, impulso, mortal (4 quadros), aterrissa, ajoelhado, levanta, em pé.
]]

local Config = require(script.Parent.Parent.Config)
local PixelCanvas = require(script.Parent.PixelCanvas)

local C = Color3.fromRGB

local PAL = {
	H = C(138, 66, 38), h = C(190, 110, 58),                       -- cabelo / brilho
	S = C(247, 206, 164), s = C(224, 164, 124),                    -- pele / sombra
	E = C(34, 26, 46), B = C(238, 144, 128),                       -- olho / bochecha
	T = C(46, 122, 152), t = C(34, 92, 122), U = C(72, 152, 180),  -- túnica / sombra / manga
	Y = C(236, 178, 60), y = C(194, 136, 40),                      -- cachecol
	P = C(116, 80, 58), p = C(88, 58, 42),                         -- calça
	K = C(70, 46, 38), k = C(106, 72, 54),                         -- bota
	L = C(226, 232, 244), M = C(170, 178, 194), D = C(112, 120, 138), -- lâmina / aço
	G = C(236, 190, 80), W = C(120, 82, 54),                        -- guarda dourada / cabo
}
local OUTLINE = C(40, 26, 36)

local ANIMATIONS = { "Idle", "Walk", "Run", "Roll", "Attack", "Pickup" }
local ARMED_ANIMATIONS = { "IdleSword", "WalkSword", "RunSword", "AttackSword", "AttackSwordHeavy", "AttackSwordDash" }
local DIRECTIONS = { "Down", "Up", "Left", "Right" }

local FRAME_W, FRAME_H = Config.Character.FrameWidth, Config.Character.FrameHeight
local FOOT = 29 -- última linha das botas

-- Cabeças 10x10 ("." = vazio)
local HEAD_FRONT = {
	"..HHHHHH..",
	".HHHhhHHH.",
	"HHHHHHHHHH",
	"HHHHHHHHHH",
	"HHSHHHHSHH",
	"HSSSSSSSSH",
	"HSESSSSESH",
	"HSESSSSESH",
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
	"SSSSHHHHHH",
	"SESSHHHHHH",
	"SESSHsHHHH",
	"SSBSHsHHH.",
	".SSSSHHH..",
}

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
local function drawLegFront(c, x, top, bottom, kneeDX)
	kneeDX = kneeDX or 0
	local mid = math.floor((top + bottom) / 2)
	for y = top, mid - 1 do
		for dx = 0, 2 do
			c:Set(x + dx, y, dx == 2 and PAL.p or PAL.P)
		end
	end
	for y = mid, bottom do
		local isBoot = y >= bottom - 1
		for dx = 0, 2 do
			local color
			if isBoot then
				color = dx == 0 and PAL.k or PAL.K
			else
				color = dx == 2 and PAL.p or PAL.P
			end
			c:Set(x + kneeDX + dx, y, color)
		end
	end
end

local function drawLegSide(c, hx, top, bottom, footOffset, far, kneeDX)
	kneeDX = kneeDX or 0
	local rows = bottom - top + 1
	local mid = top + math.floor(rows / 2)
	for i = 0, rows - 1 do
		local y = top + i
		local frac = (rows > 1) and (i / (rows - 1)) or 0
		local ox = math.round(footOffset * frac) + (y >= mid and kneeDX or 0)
		local isBoot = y >= bottom - 1
		for dx = 0, 2 do
			local color
			if isBoot then
				color = far and PAL.K or ((dx == 0) and PAL.k or PAL.K)
			else
				color = (far or dx == 2) and PAL.p or PAL.P
			end
			c:Set(hx + ox + dx, y, color)
		end
		if y == bottom then
			c:Set(hx + ox - 1, y, PAL.K) -- biquinho da bota (para a esquerda)
		end
	end
end

local function drawTorso(c, x0, x1, top, bottom)
	for y = top, bottom do
		for x = x0, x1 do
			local shade = (x == x1)
			local color
			if y == top then
				color = shade and PAL.y or PAL.Y
			elseif y == bottom and bottom - top >= 3 then
				color = PAL.K -- cinto
			else
				color = shade and PAL.t or PAL.T
			end
			c:Set(x, y, color)
		end
	end
end

-- Braço em 2 partes (braço + antebraço/mão). elbowX/elbowY articulam o cotovelo.
-- Devolve a posição da mão (onde a espada é segurada).
local function drawArmFront(c, x, top, rows, outerIsLeft, elbowX, elbowY)
	local upper = math.max(2, math.floor(rows / 2))
	local lower = rows - upper
	for i = 0, upper - 1 do
		for dx = 0, 1 do
			local outer = (outerIsLeft and dx == 0) or (not outerIsLeft and dx == 1)
			c:Set(x + dx, top + i, outer and PAL.T or PAL.U)
		end
	end
	local ex = x + (elbowX or 0)
	local ey = top + upper + (elbowY or 0)
	for i = 0, lower - 1 do
		local isHand = i >= lower - 2
		for dx = 0, 1 do
			local outer = (outerIsLeft and dx == 0) or (not outerIsLeft and dx == 1)
			local color
			if isHand then
				color = outer and PAL.s or PAL.S
			else
				color = outer and PAL.T or PAL.U
			end
			c:Set(ex + dx, ey + i, color)
		end
	end
	return ex, ey + lower - 1
end

local function drawArmSide(c, x, top, rows, handOffset, far, elbowY)
	local upper = math.max(2, math.floor(rows / 2))
	local lower = rows - upper
	for i = 0, upper - 1 do
		for dx = 0, 1 do
			c:Set(x + dx, top + i, far and PAL.t or ((dx == 0) and PAL.U or PAL.T))
		end
	end
	local ex = x + math.round(handOffset * 0.6)
	local ey = top + upper + (elbowY or 0)
	for i = 0, lower - 1 do
		local ox = math.round(handOffset * 0.6 + handOffset * 0.4 * (i / math.max(1, lower - 1)))
		local isHand = i >= lower - 2
		for dx = 0, 1 do
			local color
			if isHand then
				color = far and PAL.s or PAL.S
			elseif far then
				color = PAL.t
			else
				color = (dx == 0) and PAL.U or PAL.T
			end
			c:Set(ex + ox + dx, ey + i, color)
		end
	end
	return ex + math.round(handOffset), ey + lower - 1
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

	c:Set(hx - math.round(dx), hy - math.round(dy), PAL.W)          -- cabo na mão
	c:Set(hx - math.round(dx * 2), hy - math.round(dy * 2), PAL.G)    -- pomo
	c:Set(hx + math.round(px), hy + math.round(py), PAL.G)            -- guarda
	c:Set(hx - math.round(px), hy - math.round(py), PAL.G)

	for i = 2, length do
		local x, y = hx + math.round(dx * i), hy + math.round(dy * i)
		local tip = i >= length - 1
		c:Set(x, y, tip and PAL.L or PAL.M)
		c:Set(x + math.round(px), y + math.round(py), tip and PAL.M or PAL.D)
	end
end

---------------------------------------------------------------- poses

-- index: 0-based. Retorna parâmetros do quadro.
local function poseFor(anim, index, frames)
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
	[9] = { crouch = 1, lean = 0, arm = 0 },                  -- em pé
}
local TUMBLE_ARC = { 3, 6, 6, 3 }               -- altura do pulo em cada quadro do mortal
local TUMBLE_SIDE_ROTATION = { 3, 2, 1, 0 }     -- giros de 90° (anti-horário no lado esquerdo)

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
	[3] = { crouch = 0, lean = 1, arm = 0, elbowY = 2, elbowX = -1, knee = 1, sword = true, swordX = 0.3, swordY = 0.95 },
	[4] = { crouch = 1, lean = 2, arm = -2, elbowY = 3, elbowX = -2, knee = 2, sword = true, swordX = -0.5, swordY = 0.85 },
	[5] = { crouch = 2, lean = 2, arm = -3, elbowY = 2, elbowX = -2, knee = 1, sword = true, swordX = -0.9, swordY = 0.4 },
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
	[8] = { crouch = 2, lean = 2, arm = -2, elbowY = 3, elbowX = -1, knee = 2, sword = true, swordX = 0.3, swordY = 0.95 },
	[9] = { crouch = 3, lean = 2, arm = -3, elbowY = 3, elbowX = -2, knee = 2, sword = true, swordX = -0.2, swordY = 0.98 },
	[10] = { crouch = 3, lean = 2, arm = -3, elbowY = 2, elbowX = -2, knee = 1, sword = true, swordX = -0.7, swordY = 0.7 },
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

-- Brilho em estrela atrás do corpo (conquista).
local GLOW_COLORS = { C(255, 250, 214), C(255, 231, 148), C(255, 196, 92) }
local GLOW_RAYS = {
	{ 0, -1, 11 }, { 0, 1, 8 }, { -1, 0, 9 }, { 1, 0, 9 },
	{ -1, -1, 7 }, { 1, -1, 7 }, { -1, 1, 6 }, { 1, 1, 6 },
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

local function renderFrame(dir, pose)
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
		drawLegFront(body, 5 + shift, hipY - lift, FOOT - math.max(0, swing) - lift, math.round(knee * 0.6))
		drawLegFront(body, 8 + shift, hipY - lift, FOOT - math.max(0, -swing) - lift, -math.round(knee * 0.6))
		drawTorso(body, 4 + sway + shift, 11 + sway + shift, torsoTop, torsoBottom)
		local armShift = math.clamp(armSwing, -1, 1)
		local rightShift = pose.armSame and armShift or -armShift
		local rightElbowY = elbowY
		if pose.swordSteady then
			rightShift = math.round(rightShift * 0.25) -- braço da espada quase firme ao andar
			rightElbowY = math.round(rightElbowY * 0.25)
		elseif pose.thrust then
			rightShift = -math.round(armSwing) -- braço esticado de verdade na estocada
		end
		drawArmFront(body, 2 + sway + shift, torsoTop + 1 + armShift, armRows, true, math.round(elbowX * 0.4), math.round(elbowY * 0.4))
		if not pose.raiseArm then
			handX, handY = drawArmFront(body, 12 + sway + shift, torsoTop + 1 + rightShift, armRows, false, elbowX, rightElbowY)
		end
		body:Stamp(dir == "Down" and HEAD_FRONT or HEAD_BACK, 3 + sway + shift, headTop, PAL)
		if pose.raiseArm then
			drawArmUp(body, 12 + sway + shift, torsoTop + 1)
			handX, handY = 12 + sway + shift, torsoTop - 8
		end
	else -- "Left" (Right é gerado espelhando)
		local farArm = pose.armSame and armSwing or -armSwing
		local nearArm = pose.swordSteady and math.round(armSwing * 0.25) or armSwing
		drawArmSide(body, 7 - lean + sway + shift, torsoTop + 1, armRows, farArm, true, elbowY)
		drawLegSide(body, 6 + shift, hipY - lift, FOOT - lift, swing, true, math.round(knee * 0.6))
		drawLegSide(body, 6 + shift, hipY - lift, FOOT - lift, -swing, false, -math.round(knee * 0.6))
		drawTorso(body, 5 - lean + sway + shift, 10 - lean + sway + shift, torsoTop, torsoBottom)
		if not pose.raiseArm then
			handX, handY = drawArmSide(body, 7 - lean + sway + shift, torsoTop + 1, armRows, nearArm, false, elbowY)
		end
		body:Stamp(HEAD_SIDE, 3 - lean + sway + shift, headTop, PAL)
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

local function renderTumble(dir, t)
	local body = PixelCanvas.new(FRAME_W, FRAME_H)
	local ball = PixelCanvas.new(12, 12)

	if dir == "Left" then
		ball:Stamp(BALL_SIDE, 0, 0, PAL)
		ball = ball:RotatedClockwise(TUMBLE_SIDE_ROTATION[t + 1])
	else
		local sequence
		if dir == "Down" then
			sequence = { BALL_FACE, BALL_TOP, BALL_BACK, BALL_BOTTOM } -- rola para a câmera
		else
			sequence = { BALL_BACK, BALL_BOTTOM, BALL_FACE, BALL_TOP } -- rola para longe da câmera
		end
		ball:Stamp(sequence[t + 1], 0, 0, PAL)
	end

	body:Blit(ball, 2, 17 - TUMBLE_ARC[t + 1], false)
	return compose(body)
end

local function renderRollFrame(dir, index)
	if index >= 2 and index <= 5 then
		return renderTumble(dir, index - 2)
	end
	return renderFrame(dir, ROLL_POSES[index])
end

---------------------------------------------------------------- API

local CharacterSprites = {}
CharacterSprites.Animations = ANIMATIONS
CharacterSprites.Directions = DIRECTIONS

function CharacterSprites.Build(paletteOverrides)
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
	for i, name in ipairs(ANIMATIONS) do animIndex[name] = i end
	for i, name in ipairs(ARMED_ANIMATIONS) do armedIndex[name] = i end
	for i, name in ipairs(DIRECTIONS) do dirIndex[name] = i end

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
					frame = renderRollFrame(drawDir, f)
				elseif anim == "Pickup" then
					frame = renderFrame(drawDir, PICKUP_POSES[f])
				else
					frame = renderFrame(drawDir, poseFor(anim, f, frames))
				end
				sheet:Blit(frame, f * FRAME_W, row * FRAME_H, mirrored)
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
				local pose
				if anim == "AttackSword" then
					pose = ATTACK_SWORD_POSES[f]
				elseif anim == "AttackSwordHeavy" then
					pose = ATTACK_SWORD_HEAVY_POSES[f]
				elseif anim == "AttackSwordDash" then
					pose = ATTACK_SWORD_DASH_POSES[f]
				else
					pose = poseFor(armedBase[anim], f, frames)
					pose.sword = true
					pose.swordSteady = true
				end
				armedSheet:Blit(renderFrame(drawDir, pose), f * FRAME_W, row * FRAME_H, mirrored)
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
			local index = armedIndex[anim] or animIndex[anim]
			local row = (index - 1) * #DIRECTIONS + (dirIndex[dir] - 1)
			return Vector2.new(frame * FRAME_W, row * FRAME_H)
		end,
	}
end

return CharacterSprites

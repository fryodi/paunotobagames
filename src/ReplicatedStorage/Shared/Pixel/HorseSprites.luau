--[[
	HorseSprites - cavalo em pixel art gerado por codigo (48 x 36 px).

	Mesma ideia do CharacterSprites: o corpo e montado por um rig proprio (tronco,
	pescoco, cabeca, crina, rabo e quatro pernas articuladas) e cada pose descreve
	o balanco das pernas, o sobe-e-desce do corpo e a inclinacao da cabeca.

	Grade da sheet: linhas = animacao x direcao; colunas = quadros.
	  Idle  : parado, rabo e cabeca se mexendo de leve
	  Walk  : passo (trote), pernas diagonais em fase
	  Run   : galope, passada longa com fase de voo
	  Jump  : agachar, empurrar, subir, apice, descer e aterrissar

	Direcoes: Down (de frente), Up (de costas), Left (perfil) e Right (espelho).
	O cavalo usa sela em todos os quadros.
]]

local Config = require(script.Parent.Parent.Config)
local PixelCanvas = require(script.Parent.PixelCanvas)

local C = Color3.fromRGB

local PAL = {
	H = C(30, 24, 26), -- crina / rabo
	h = C(58, 48, 50), -- brilho da crina
	F = C(140, 78, 48), -- pelo
	f = C(106, 54, 32), -- sombra do pelo
	G = C(170, 104, 64), -- luz do pelo
	K = C(24, 20, 22), -- casco
	N = C(76, 46, 38), -- focinho
	E = C(18, 14, 18), -- olho
	W = C(234, 228, 216), -- testa / meia branca
	S = C(96, 54, 30), -- sela
	s = C(62, 34, 20), -- cinta da sela
	D = C(224, 190, 125), -- estribo dourado
}
local OUTLINE = C(30, 18, 16)

local FRAME_W, FRAME_H = Config.Horse.FrameWidth, Config.Horse.FrameHeight
local GROUND = FRAME_H - 3

local DIRECTIONS = { "Down", "Up", "Left", "Right" }
local ANIMATIONS = { "Idle", "Walk", "Run", "Jump" }
local CLIPS = Config.Horse.Clips

----------------------------------------------------------------- poses

-- Cada perna: sway (px para frente/tras; frente = -X no perfil) e lift (px fora do chao).
-- bob: tronco sobe; headX/headY: cabeca; tail: balanco do rabo; stretch: tronco alonga.
local function leg(sway, lift)
	return { Sway = sway, Lift = lift }
end

local function rest(n)
	return leg(0, n or 0)
end

local POSES = {
	Idle = {
		{ bob = 0, headY = 0, tail = 0, legs = { rest(), rest(), rest(), rest() } },
		{ bob = 0, headY = 1, tail = 1, legs = { rest(), rest(), rest(), rest() } },
	},
	Walk = {},
	Run = {},
	Jump = {
		{ bob = -2, headY = 1, legs = { leg(1, 0), leg(-1, 0), leg(-1, 0), leg(1, 0) } },
		{ bob = 1, headY = -1, legs = { leg(-2, 0), leg(2, 0), leg(2, 0), leg(-2, 0) } },
		{ bob = 3, headY = -2, legs = { leg(-3, 2), leg(3, 2), leg(3, 1), leg(-3, 1) } },
		{ bob = 4, headY = -1, legs = { leg(-4, 3), leg(4, 3), leg(3, 2), leg(-3, 2) } },
		{ bob = 2, headY = 0, legs = { leg(-2, 2), leg(2, 2), leg(-2, 1), leg(2, 1) } },
		{ bob = -1, headY = 1, legs = { leg(1, 0), leg(-1, 0), leg(-2, 0), leg(2, 0) } },
	},
}

-- Passo: pernas diagonais andam juntas (trote). 8 quadros por ciclo.
for i = 0, 7 do
	local a = i / 8 * math.pi * 2
	local function swing(phase)
		local s = math.sin(phase)
		return leg(math.round(s * 2), math.max(0, math.round(math.cos(phase) * 2)))
	end
	POSES.Walk[i + 1] = {
		bob = (i % 4 == 0) and 1 or 0,
		headY = (i % 2 == 0) and 0 or 1,
		tail = math.round(math.sin(a) * 1),
		legs = { swing(a), swing(a + math.pi), swing(a + math.pi), swing(a) },
	}
end

-- Galope: pernas em sequencia (frente-perto, frente-longe, tras-perto, tras-longe),
-- com dois quadros de voo no meio do ciclo.
for i = 0, 7 do
	local a = i / 8 * math.pi * 2
	local function gallop(offset)
		local s = math.sin(a + offset)
		return leg(math.round(s * 3), math.max(0, math.round(math.cos(a + offset) * 2)))
	end
	POSES.Run[i + 1] = {
		bob = (i % 2 == 0) and 2 or 0,
		headY = (i % 2 == 0) and -1 or 0,
		tail = math.round(math.sin(a) * 2),
		stretch = (i == 3 or i == 4) and 1 or 0,
		legs = { gallop(0), gallop(0.7), gallop(1.6), gallop(2.3) },
	}
end

----------------------------------------------------------------- desenho

-- Perna de perfil: coxa, canela e casco. far = perna do lado oposto (mais escura).
local function drawLegSide(c, x, top, bottom, l, far)
	local color = far and PAL.f or PAL.F
	local shade = PAL.f
	local mid = math.floor((top + bottom) / 2)
	local kneeX = x + math.floor(l.Sway / 2)
	local footX = x + l.Sway
	local footY = bottom - l.Lift
	for y = top, mid - 1 do
		-- coxa mais grossa que a canela
		c:Set(x - 1, y, color)
		c:Set(x, y, color)
		c:Set(x + 1, y, shade)
	end
	for y = mid, footY - 1 do
		c:Set(kneeX, y, color)
		c:Set(kneeX + 1, y, shade)
	end
	c:Set(footX, footY, PAL.K)
	c:Set(footX + 1, footY, PAL.K)
end

-- Tronco de perfil (focinho para a esquerda): oval com peito na frente e garupa atras.
local function drawBodySide(c, y0, stretch)
	local x0 = 12
	local x1 = 35 + (stretch or 0)
	local y1 = y0 + 10
	-- silhueta arredondada
	c:Fill(x0 + 3, y0, x1 - x0 - 6, 1, PAL.G)
	c:Fill(x0 + 1, y0 + 1, x1 - x0 - 2, 1, PAL.G)
	c:Fill(x0, y0 + 2, x1 - x0, 6, PAL.F)
	c:Fill(x0 + 1, y0 + 8, x1 - x0 - 2, 1, PAL.f)
	c:Fill(x0 + 3, y0 + 9, x1 - x0 - 6, 1, PAL.f)
	c:Fill(x0 + 5, y0 + 10, x1 - x0 - 10, 1, PAL.f)
	-- peito e garupa um pouco mais cheios
	c:Fill(x0 - 1, y0 + 4, 1, 3, PAL.F)
	c:Fill(x1, y0 + 3, 1, 3, PAL.F)
	-- barriga mais escura
	c:Fill(x0 + 6, y0 + 8, x1 - x0 - 12, 1, PAL.f)
	-- sela
	c:Fill(x0 + 8, y0 - 2, 8, 1, PAL.S)
	c:Fill(x0 + 8, y0 - 1, 8, 1, PAL.S)
	c:Fill(x0 + 8, y0, 8, 1, PAL.S)
	c:Set(x0 + 8, y0 + 1, PAL.s)
	c:Set(x0 + 15, y0 + 1, PAL.s)
	c:Fill(x0 + 11, y0 + 6, 1, 4, PAL.s)
	c:Set(x0 + 10, y0 + 9, PAL.D)
	c:Set(x0 + 10, y0 + 10, PAL.D)
end

-- Pescoco grosso ligando o peito a cabeca, com crina escura na borda de cima.
local function drawNeckSide(c, bodyY, headX, headY)
	local baseX, baseY = 16, bodyY + 2
	for i = 0, 7 do
		local y = baseY - i
		local x = baseX - math.floor(i * 0.9)
		local width = 5 - math.floor(i / 3)
		c:Fill(x, y, width, 1, PAL.F)
		c:Set(x + width - 1, y, PAL.f)
	end
	-- crina escura na borda de cima do pescoco
	for i = 0, 7 do
		local y = bodyY - i
		local x = 17 - math.floor(i * 0.9)
		c:Set(x, y, PAL.H)
		c:Set(x + 1, y, (i % 2 == 0) and PAL.h or PAL.H)
	end
end

-- Cabeca de perfil, focinho para a esquerda.
local function drawHeadSide(c, hx, hy)
	-- testa e nuca
	c:Fill(hx + 5, hy, 5, 1, PAL.G)
	c:Fill(hx + 4, hy + 1, 6, 1, PAL.F)
	c:Fill(hx + 3, hy + 2, 7, 3, PAL.F)
	-- focinho comprido para a esquerda
	c:Fill(hx + 1, hy + 4, 4, 2, PAL.N)
	c:Fill(hx, hy + 5, 2, 2, PAL.N)
	c:Set(hx, hy + 6, PAL.E)
	-- mandibula
	c:Fill(hx + 2, hy + 6, 5, 1, PAL.f)
	c:Fill(hx + 4, hy + 7, 3, 1, PAL.f)
	-- olho, brilho na testa e orelhas
	c:Set(hx + 5, hy + 3, PAL.E)
	c:Set(hx + 6, hy + 2, PAL.W)
	c:Set(hx + 6, hy - 2, PAL.F)
	c:Set(hx + 7, hy - 2, PAL.f)
	c:Set(hx + 6, hy - 1, PAL.F)
	c:Set(hx + 7, hy - 1, PAL.F)
	c:Set(hx + 8, hy - 2, PAL.F)
	c:Set(hx + 8, hy - 1, PAL.f)
	-- topete
	c:Set(hx + 5, hy - 1, PAL.H)
	c:Set(hx + 6, hy, PAL.H)
end

local function drawTailSide(c, x, y, sway)
	local pts = {
		{ 0, 0 }, { 1, 1 }, { 2, 1 }, { 2, 2 }, { 2, 3 }, { 3, 4 }, { 3, 5 }, { 3, 6 }, { 4, 7 }, { 4, 8 },
	}
	for i, p in ipairs(pts) do
		local px = x + p[1] + sway
		local py = y + p[2]
		c:Set(px, py, PAL.H)
		c:Set(px + 1, py, (i % 2 == 0) and PAL.h or PAL.H)
	end
end

local function renderSide(c, pose)
	local bodyY = 12 - pose.bob
	local headX = 4 + (pose.headX or 0)
	local headY = 3 - pose.bob + pose.headY
	local legs = pose.legs
	-- pernas de tras (longe, perto)
	drawLegSide(c, 31, bodyY + 9, GROUND, legs[4], true)
	drawLegSide(c, 14, bodyY + 9, GROUND, legs[2], true)
	-- rabo atras do corpo
	drawTailSide(c, 35, bodyY + 1, pose.tail or 0)
	-- tronco, pescoco e cabeca
	drawBodySide(c, bodyY, pose.stretch)
	drawNeckSide(c, bodyY, headX, headY)
	drawHeadSide(c, headX, headY)
	-- pernas da frente (perto, tras perto)
	drawLegSide(c, 29, bodyY + 9, GROUND, legs[3], false)
	drawLegSide(c, 16, bodyY + 9, GROUND, legs[1], false)
end

-- Vista de frente (Down): cabeca, peito e as quatro pernas aparecendo.
local function renderFront(c, pose)
	local bob = pose.bob or 0
	local legs = pose.legs
	-- pernas de tras aparecem abertas atras
	drawLegSide(c, 14, 20, GROUND, legs[4], true)
	drawLegSide(c, 32, 20, GROUND, legs[2], true)
	-- tronco/peito
	c:Fill(17, 13, 14, 11, PAL.F)
	c:Fill(17, 13, 14, 1, PAL.G)
	c:Fill(17, 23, 14, 1, PAL.f)
	c:Fill(19, 13, 10, 1, PAL.G)
	-- pescoco e cabeca
	local y = 3 - bob
	c:Fill(20, y + 7, 8, 5, PAL.F)
	c:Fill(19, y + 3, 10, 5, PAL.F)
	c:Fill(20, y + 2, 8, 1, PAL.G)
	c:Fill(20, y + 11, 8, 3, PAL.N)
	c:Set(20, y + 7, PAL.E)
	c:Set(27, y + 7, PAL.E)
	c:Set(22, y + 4, PAL.W)
	c:Set(23, y + 4, PAL.W)
	c:Set(24, y + 4, PAL.W)
	-- crina em volta
	c:Fill(18, y + 1, 1, 4, PAL.H)
	c:Fill(29, y + 1, 1, 4, PAL.H)
	c:Fill(19, y + 2, 1, 2, PAL.H)
	c:Fill(28, y + 2, 1, 2, PAL.H)
	-- orelhas
	c:Set(18, y, PAL.F)
	c:Set(19, y, PAL.f)
	c:Set(28, y, PAL.F)
	c:Set(29, y, PAL.f)
	-- sela vista por cima
	c:Fill(21, 17, 6, 2, PAL.S)
	-- pernas da frente
	drawLegSide(c, 18, 24, GROUND, legs[1], false)
	drawLegSide(c, 28, 24, GROUND, legs[3], false)
end

-- Vista de costas (Up): garupa, rabo e pernas de tras.
local function renderBack(c, pose)
	local bob = pose.bob or 0
	local legs = pose.legs
	drawLegSide(c, 14, 21, GROUND, legs[2], true)
	drawLegSide(c, 32, 21, GROUND, legs[4], true)
	c:Fill(16, 10 - bob, 16, 13, PAL.F)
	c:Fill(16, 10 - bob, 16, 1, PAL.G)
	c:Fill(16, 22 - bob, 16, 1, PAL.f)
	c:Fill(21, 11 - bob, 6, 2, PAL.S)
	-- rabo pendurado
	for i = 0, 10 do
		local sway = pose.tail or 0
		c:Set(22 + math.floor(i / 5) + sway, 15 - bob + i, PAL.H)
		c:Set(23 + math.floor(i / 5) + sway, 15 - bob + i, PAL.H)
	end
	drawLegSide(c, 17, 23, GROUND, legs[1], false)
	drawLegSide(c, 29, 23, GROUND, legs[3], false)
end

local function renderFrame(dir, pose)
	local body = PixelCanvas.new(FRAME_W, FRAME_H)
	local drawDir = dir == "Right" and "Left" or dir
	if drawDir == "Down" then
		renderFront(body, pose)
	elseif drawDir == "Up" then
		renderBack(body, pose)
	else
		renderSide(body, pose)
	end
	body:AddOutline(OUTLINE)
	local frame = PixelCanvas.new(FRAME_W, FRAME_H)
	local alpha = 70
	frame:Fill(12, GROUND + 1, 24, 1, Color3.new(0, 0, 0), alpha)
	frame:Fill(9, GROUND + 2, 30, 1, Color3.new(0, 0, 0), alpha)
	frame:Blit(body, 0, 0, false)
	return frame
end

----------------------------------------------------------------- API

local HorseSprites = {}
HorseSprites.Animations = ANIMATIONS
HorseSprites.Directions = DIRECTIONS

function HorseSprites.Build()
	local animIndex, dirIndex = {}, {}
	for i, name in ipairs(ANIMATIONS) do
		animIndex[name] = i
	end
	for i, name in ipairs(DIRECTIONS) do
		dirIndex[name] = i
	end
	local columns = 0
	for _, anim in ipairs(ANIMATIONS) do
		columns = math.max(columns, CLIPS[anim].Frames)
	end
	local sheet = PixelCanvas.new(columns * FRAME_W, #ANIMATIONS * #DIRECTIONS * FRAME_H)
	for _, anim in ipairs(ANIMATIONS) do
		local frames = CLIPS[anim].Frames
		for _, dir in ipairs(DIRECTIONS) do
			local row = (animIndex[anim] - 1) * #DIRECTIONS + (dirIndex[dir] - 1)
			local mirrored = dir == "Right"
			for f = 0, frames - 1 do
				local pose = POSES[anim][f % #POSES[anim] + 1]
				local frame = renderFrame(dir, pose)
				sheet:Blit(frame, f * FRAME_W, row * FRAME_H, mirrored)
			end
		end
	end
	return {
		Image = sheet:ToEditableImage(),
		ArmedImage = sheet:ToEditableImage(),
		IsArmed = function()
			return false
		end,
		GetFrameOffset = function(anim, dir, frame)
			local row = (animIndex[anim] - 1) * #DIRECTIONS + (dirIndex[dir] - 1)
			return Vector2.new(frame * FRAME_W, row * FRAME_H)
		end,
	}
end

return HorseSprites

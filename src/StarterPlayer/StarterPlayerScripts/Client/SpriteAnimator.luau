--[[
	SpriteAnimator - avanca os quadros da animacao atual (Idle / Walk / Run / ...).

	• Clipes com Fps repetem em laco; clipes com Durations (ataques, dano, morte)
	  executam uma vez e seguram o ultimo quadro.
	• Walk <-> Run preserva a fase do passo.
	• O parametro speedMultiplier acelera/desacelera a animacao.
	• Rules (opcional) faz o animator decidir se aceita a troca de animacao:
	    Rules.Priority[animacao] = numero (maior = mais importante)
	  Uma animacao so entra se tiver prioridade >= a atual ou se a atual ja
	  terminou. Sem Rules, toda troca e aceita (comportamento antigo, usado pelo
	  cavalo).
]]

local SpriteAnimator = {}
SpriteAnimator.__index = SpriteAnimator

function SpriteAnimator.new(clips, rules)
	return setmetatable({
		Clips = clips,
		Rules = rules,
		Animation = "Idle",
		Frame = 0,
		Timer = 0,
		Time = 0, -- tempo acumulado na animacao atual
	}, SpriteAnimator)
end

-- Duracao total do clipe atual (Durations somadas ou Frames / Fps).
function SpriteAnimator:ClipDuration(animation)
	local clip = self.Clips[animation or self.Animation]
	if not clip then
		return 0
	end
	if clip.Durations then
		local total = 0
		for _, duration in ipairs(clip.Durations) do
			total += duration
		end
		return total
	end
	return (clip.Frames or 1) / (clip.Fps or 1)
end

-- Uma animacao de laco nunca termina; uma de execucao unica termina no fim.
function SpriteAnimator:IsFinished()
	local clip = self.Clips[self.Animation]
	if not clip then
		return true
	end
	if not clip.Durations then
		return false -- Fps = laco
	end
	return (self.Time or 0) >= self:ClipDuration()
end

function SpriteAnimator:_accepts(animation)
	if not self.Rules or animation == self.Animation then
		return true
	end
	local priority = self.Rules.Priority or {}
	local nextP = priority[animation] or 0
	local currentP = priority[self.Animation] or 0
	if nextP >= currentP then
		return true
	end
	-- prioridade menor so entra quando a animacao atual terminou
	local current = self.Clips[self.Animation]
	return (current ~= nil and current.Durations == nil) or self:IsFinished()
end

-- Retorna o indice (0-based) do quadro atual.
function SpriteAnimator:Update(dt, animation, animationTime, speedMultiplier)
	if not self:_accepts(animation) then
		animation = self.Animation
		animationTime = self.Time
	end
	local clip = self.Clips[animation]
	if not clip then
		return self.Frame, self.Animation
	end

	if clip.Durations then
		local frame = clip.Frames - 1
		local accumulated = 0
		for i, duration in ipairs(clip.Durations) do
			accumulated += duration
			if (animationTime or 0) < accumulated then
				frame = i - 1
				break
			end
		end
		if animation ~= self.Animation then
			self.Time = 0
		end
		self.Animation, self.Frame, self.Timer = animation, frame, 0
		self.Time = (self.Time or 0) + dt
		return frame, self.Animation
	end

	if animation ~= self.Animation then
		local previous = self.Clips[self.Animation]
		local isStride = (self.Animation == "Walk" and animation == "Run")
			or (self.Animation == "Run" and animation == "Walk")
		if isStride and previous.Fps then
			self.Frame = math.floor(self.Frame / previous.Frames * clip.Frames) % clip.Frames
		else
			self.Frame = 0
			self.Timer = 0
		end
		self.Animation = animation
		self.Time = 0
	end

	local step = 1 / clip.Fps
	self.Timer += dt * (speedMultiplier or 1)
	self.Time = (self.Time or 0) + dt
	while self.Timer >= step do
		self.Timer -= step
		self.Frame = (self.Frame + 1) % clip.Frames
	end
	return self.Frame, self.Animation
end

return SpriteAnimator

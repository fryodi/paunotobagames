--[[
	SpriteAnimator — avança os quadros da animação atual (Idle / Walk / Run / Roll).
	• Idle/Walk/Run: avançam por FPS; Walk <-> Run preserva a fase do passo.
	• O parâmetro speedMultiplier acelera/desacelera a animação (usado no idle cansado).
	• Roll: o quadro vem do TEMPO decorrido do rolamento (clip.Durations), então a animação fica sempre
	  sincronizada com os 1,5 s do rolamento, mesmo se o FPS oscilar.
]]

local SpriteAnimator = {}
SpriteAnimator.__index = SpriteAnimator

function SpriteAnimator.new(clips)
	return setmetatable({
		Clips = clips,
		Animation = "Idle",
		Frame = 0,
		Timer = 0,
	}, SpriteAnimator)
end

-- Retorna o índice (0-based) do quadro atual.
function SpriteAnimator:Update(dt, animation, animationTime, speedMultiplier)
	local clip = self.Clips[animation]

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
		self.Animation, self.Frame, self.Timer = animation, frame, 0
		return frame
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
	end

	local step = 1 / clip.Fps
	self.Timer += dt * (speedMultiplier or 1)
	while self.Timer >= step do
		self.Timer -= step
		self.Frame = (self.Frame + 1) % clip.Frames
	end
	return self.Frame
end

return SpriteAnimator

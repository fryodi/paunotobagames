--[[
	CharacterAnimationConfig - catalogo central das animacoes do protagonista.

	Os clipes (quadros, FPS, duracoes) continuam em Config.Character.Clips; aqui
	ficam as REGRAS que o SpriteAnimator usa para decidir trocas:
	  • Priority: quanto maior, mais dificil de interromper;
	  • Rules: tabela entregue ao SpriteAnimator.

	Regras de interrupcao (resumo):
	  • morte e levantar vencem tudo;
	  • dano interrompe andar/parado, mas NAO interrompe um ataque em andamento;
	  • ataque em andamento nao e cortado por parar de andar;
	  • rolamento entra sobre andar/parado;
	  • montaria (Ride) vence as animacoes de base.
]]

local Config = require(script.Parent.Config)

local CharacterAnimationConfig = {}

CharacterAnimationConfig.Clips = Config.Character.Clips

CharacterAnimationConfig.Priority = {
	Idle = 0,
	IdleSword = 0,
	Walk = 1,
	WalkSword = 1,
	Run = 2,
	RunSword = 2,
	Pickup = 4,
	Roll = 5,
	Hurt = 5,
	HurtSword = 5,
	-- ataques ficam acima do dano comum: levam dano mas nao perdem o golpe
	Attack = 6,
	Attack2 = 6,
	Attack3 = 6,
	AttackHeavy = 6,
	HeavyCharge = 6,
	AttackSword = 6,
	AttackSword2 = 6,
	AttackSword3 = 6,
	AttackSwordHeavy = 6,
	AttackSwordCharge = 6,
	AttackSwordDash = 6,
	Lunge = 6,
	Ride = 7,
	GetUp = 9,
	Death = 10,
	DeathSword = 10,
}

CharacterAnimationConfig.Rules = {
	Priority = CharacterAnimationConfig.Priority,
}

-- true quando o clipe se repete em laco (Fps); false para execucao unica (Durations).
function CharacterAnimationConfig.IsLooping(name)
	local clip = Config.Character.Clips[name]
	return clip ~= nil and clip.Durations == nil
end

return CharacterAnimationConfig

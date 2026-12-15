--[[
	CombatConfig - numeros do combate soulslike. Tudo ajustavel em um lugar so.
	O servidor e a autoridade do dano; o cliente usa os mesmos valores para prever o "feel".
]]

local CombatConfig = {}

CombatConfig.Player = {
	MaxHealth = 100,

	Light = {
		Damage = 12,
		Range = 4.5,
		ArcDegrees = 110,
		Stamina = 9,
		Windup = 0.06,
		Active = 0.12,
		Recover = 0.18,
		Cooldown = 0.05,
		Knockback = 4,
		Hitstop = 0.04,
	},
	Heavy = {
		Damage = 30,
		Range = 5.5,
		ArcDegrees = 80,
		Stamina = 24,
		Windup = 0.30,
		Active = 0.16,
		Recover = 0.42,
		Cooldown = 0.10,
		Knockback = 10,
		Hitstop = 0.08,
		Stagger = 1.4,
	},
	-- Investida com a espada: correndo + botão direito. Dash curto e acerto crítico.
	Dash = {
		Damage = 26,
		Range = 6.0,
		ArcDegrees = 50,
		Stamina = 20,
		Windup = 0.08,
		Active = 0.16,
		Recover = 0.34,
		Cooldown = 0.20,
		Knockback = 14,
		Hitstop = 0.06,
		Stagger = 1.2,
		CritMul = 1.9,
		LungeDuration = 0.22,
		LungeSpeed = 26,
	},
	Parry = {
		Window = 0.18,
		Stamina = 10,
		Cooldown = 0.35,
		RiposteWindow = 0.9,
		RiposteRange = 5.5,
		RiposteDamage = 45,
	},
	Block = {
		Reduction = 0.75,
		StaminaPerDamage = 0.7,
		GuardBreakStun = 1.0,
	},
	RollIframes = 0.40,
	HitInvulnerability = 0.35,
}

-- Cada tipo de inimigo: visual, atributos e ritmo de ataque.
-- Os tipos sao estaveis (Grunt/Brute/Boss); o nome exibido segue a identidade visual.
CombatConfig.Enemies = {
	Grunt = {
		DisplayName = "Goblin",
		MaxHealth = 60,
		Speed = 6.5,
		Radius = 1.4,
		Height = 2.4,
		Damage = 14,
		Range = 3.6,
		AggroRange = 40,
		Windup = 0.55,
		Active = 0.14,
		Recover = 0.65,
		Knockback = 8,
		StaggerTime = 0.5,
		Color = Color3.fromRGB(210, 120, 230),
	},
	Brute = {
		DisplayName = "Cavaleiro",
		MaxHealth = 150,
		Speed = 4.2,
		Radius = 2.0,
		Height = 3.2,
		Damage = 26,
		Range = 4.4,
		AggroRange = 45,
		Windup = 0.9,
		Active = 0.18,
		Recover = 0.95,
		Knockback = 16,
		StaggerTime = 0.35,
		Color = Color3.fromRGB(230, 140, 90),
	},
	Boss = {
		DisplayName = "Ogro",
		MaxHealth = 650,
		Speed = 5.0,
		Radius = 3.2,
		Height = 6.0,
		Damage = 24,
		Range = 7.0,
		AggroRange = 100,
		Windup = 0.8,
		Active = 0.2,
		Recover = 0.8,
		Knockback = 20,
		StaggerTime = 0.15,
		Color = Color3.fromRGB(140, 200, 120),
		Phase2At = 0.5,
		Phase2SpeedMul = 1.45,
		Phase2WindupMul = 0.65,
	},
}

-- Recompensas entre salas em forma de cartas de taro. A ordem das categorias
-- define as cartas: 1 = Fúria, 2 = Vigor, 3 = Fôlego.
CombatConfig.Tarot = {
	Countdown = 20,
	-- Tempo entre a escolha da carta e a próxima onda (mostra o cooldown na tela).
	NextWaveDelay = 3.5,
	Categories = {
		{
			Id = "Fury",
			Name = "FÚRIA",
			Arcana = "XVI",
			Color = Color3.fromRGB(214, 86, 74),
			Options = {
				{
					Id = "FuryDamage",
					Name = "Chama Crescente",
					Description = "+10% de dano até o fim das ordas.",
					Details = { "Dano: +10%", "Duração: até o fim das ordas" },
				},
				{
					Id = "FuryOnHurt",
					Name = "Sangue Fervente",
					Description = "Ao levar dano, entra em fúria por 6 s: recupera 50% da vida perdida e ganha +20% de dano; ao terminar, perde 30% da stamina.",
					Details = { "Gatilho: ao levar dano", "Duração: 6 s", "Cura: 50% da vida perdida", "Dano: +20%", "Ao terminar: -30% de stamina" },
				},
				{
					Id = "FuryWeapon",
					Name = "Lâmina Rubra",
					Description = "Suas armas dão +%d de dano até o fim das ordas.",
					Details = { "Dano fixo: +%d", "Chance: 60% (4-6), 30% (6-8), 10% (8-10)" },
				},
			},
		},
		{
			Id = "Vigor",
			Name = "VIGOR",
			Arcana = "XIX",
			Color = Color3.fromRGB(110, 190, 120),
			Options = {
				{
					Id = "VigorHealth",
					Name = "Coração Robusto",
					Description = "+10% de vida máxima até o fim das ordas.",
					Details = { "Vida máxima: +10%", "Duração: até o fim das ordas" },
				},
				{
					Id = "VigorResist",
					Name = "Pele de Pedra",
					Description = "+12% de resistência aos ataques.",
					Details = { "Resistência: +12%", "Dano recebido: -12%" },
				},
				{
					Id = "VigorAura",
					Name = "Aura Vital",
					Description = "Ao fim de cada onda, uma aura cura 15% da sua vida.",
					Details = { "Quando: ao fim de cada onda", "Cura: 15% da vida máxima" },
				},
				{
					Id = "VigorLifesteal",
					Name = "Sede de Sangue",
					Description = "Matar um inimigo rouba 5% da sua vida total.",
					Details = { "Ao matar: rouba 5% da vida total" },
				},
			},
		},
		{
			Id = "Breath",
			Name = "FÔLEGO",
			Arcana = "XVIII",
			Color = Color3.fromRGB(110, 170, 220),
			Options = {
				{
					Id = "StaminaMax",
					Name = "Fôlego Sorteado",
					Description = "+%d de stamina máxima até o fim das ordas.",
					Details = { "Stamina máxima: +%d" },
				},
				{
					Id = "StaminaAura",
					Name = "Eco de Fôlego",
					Description = "A cada 15 s deixa uma aura no lugar onde estava; tocar nela recupera 30 de stamina.",
					Details = { "Intervalo: 15 s", "Ao tocar: +30 de stamina" },
				},
				{
					Id = "StaminaCost",
					Name = "Passo Leve",
					Description = "Gasta 25% menos stamina ao correr, atacar e rolar.",
					Details = { "Correr, atacar e rolar: -25%", "Stamina gasta: x0,75" },
				},
			},
		},
	},
}

-- Ondas da run: cada sala e uma lista de inimigos.
CombatConfig.Waves = {
	{ Name = "Sala I - Patio", Enemies = { "Grunt", "Grunt" } },
	{ Name = "Sala II - Ruinas", Enemies = { "Grunt", "Grunt", "Brute" } },
	{ Name = "Sala III - Guardiao", Enemies = { "Boss" }, IsBoss = true },
}

-- Quando false, nenhuma onda de inimigos nasce: o lugar fica como cidade/area de historia.
-- Coloque true para voltar a ter as salas de combate do modo roguelike.
CombatConfig.WavesEnabled = true

CombatConfig.Arena = {
	-- Valores de reserva: cada run cria uma arena em volta do jogador e a horda segue ele.
	Center = Vector3.new(0, 0, 0),
	Radius = 55,
	SpawnRing = 26,
}

return CombatConfig

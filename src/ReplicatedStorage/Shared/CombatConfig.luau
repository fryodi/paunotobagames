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

	-- Combo leve: tres golpes com identidade propria (dano, alcance, tempo).
	-- O terceiro finaliza a sequencia. Attack/AttackSword sao os nomes das
	-- animacoes no CharacterSprites (base / com espada).
	Combo = {
		{
			Animation = "Attack",
			ArmedAnimation = "AttackSword",
			Damage = 10,
			Range = 4.2,
			ArcDegrees = 110,
			Stamina = 7,
			Windup = 0.05,
			Active = 0.11,
			Recover = 0.16,
			Knockback = 3,
			Hitstop = 0.03,
		},
		{
			Animation = "Attack2",
			ArmedAnimation = "AttackSword2",
			Damage = 13,
			Range = 4.4,
			ArcDegrees = 120,
			Stamina = 8,
			Windup = 0.05,
			Active = 0.12,
			Recover = 0.18,
			Knockback = 5,
			Hitstop = 0.045,
		},
		{
			Animation = "Attack3",
			ArmedAnimation = "AttackSword3",
			Damage = 20,
			Range = 5.2,
			ArcDegrees = 90,
			Stamina = 11,
			Windup = 0.08,
			Active = 0.14,
			Recover = 0.26,
			Knockback = 9,
			Hitstop = 0.07,
		},
	},
	ComboBuffer = 0.30, -- janela para registrar o proximo golpe antes do fim da recuperacao
	Charge = {
		MinTime = 0.15, -- carga chega ao minimo com este tempo segurado
		MaxTime = 0.85, -- carga maxima
		DamageMulMax = 1.8,
		KnockbackMulMax = 1.5,
		HitstopMulMax = 1.8,
	},
	HitstopMax = 0.12, -- teto do hit stop (segundos) para nunca travar a experiencia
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
	-- Tempo entre a escolha da carta e a proxima onda (mostra o cooldown na tela).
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
				{
					Id = "FuryHeavy",
					Name = "Punho de Ferro",
					Description = "+25% de dano nos ataques pesados.",
					Details = { "Ataque pesado: +25%" },
					Effect = { Attribute = "HeavyDamageMul", Add = 0.25 },
				},
				{
					Id = "FuryCrit",
					Name = "Olho do Caçador",
					Description = "+15% de chance de acerto crítico (dano 1,75x).",
					Details = { "Crítico: +15%", "Dano crítico: 1,75x" },
					Effect = { Attribute = "CritChance", Add = 0.15 },
				},
				{
					Id = "FuryExecution",
					Name = "Executor",
					Description = "+50% de dano contra inimigos com menos de 35% de vida.",
					Details = { "Alvo abaixo de 35%: +50%" },
					Effect = { Attribute = "ExecutionBonus", Add = 0.50 },
				},
				{
					Id = "FuryOpening",
					Name = "Golpe de Abertura",
					Description = "O primeiro golpe de cada onda causa +50% de dano.",
					Details = { "Primeiro acerto da onda: +50%" },
					Effect = { Attribute = "OpeningBonus", Add = 0.50 },
				},
				{
					Id = "FuryRampage",
					Name = "Fúria Crescente",
					Description = "+5% de dano por inimigo derrotado na run.",
					Details = { "Cada abate: +5%", "Duração: até o fim das ordas" },
					Effect = { Attribute = "RampagePerKill", Add = 0.05 },
				},
				{
					Id = "FuryCombo",
					Name = "Sequência",
					Description = "+6% de dano por acerto seguido (até +30%); zera ao levar dano.",
					Details = { "Por acerto: +6%", "Máximo: 5 acertos", "Ao levar dano: zera" },
					Effect = { Attribute = "ComboPerHit", Add = 0.06 },
				},
				{
					Id = "FuryLifesteal",
					Name = "Toque Vampírico",
					Description = "Cura 2% da vida máxima a cada acerto.",
					Details = { "Por acerto: +2% da vida máxima" },
					Effect = { Attribute = "HitLifesteal", Add = 0.02 },
				},
				{
					Id = "FuryDuration",
					Name = "Fúria Longa",
					Description = "A fúria dura +3 segundos.",
					Details = { "Fúria: +3 s" },
					Effect = { Attribute = "FuryDurationBonus", Add = 3 },
				},
				{
					Id = "FuryDash",
					Name = "Estocada",
					Description = "+30% de dano na investida.",
					Details = { "Investida: +30%" },
					Effect = { Attribute = "DashDamageMul", Add = 0.30 },
				},
				{
					Id = "FuryParry",
					Name = "Contra-ataque",
					Description = "+30% de dano no riposte (após aparar).",
					Details = { "Riposte: +30%" },
					Effect = { Attribute = "ParryDamageMul", Add = 0.30 },
				},
				{
					Id = "FuryStamina",
					Name = "Fôlego na Lâmina",
					Description = "+4 de stamina a cada acerto.",
					Details = { "Por acerto: +4 de stamina" },
					Effect = { Attribute = "StaminaOnHit", Add = 4 },
				},
				{
					Id = "FuryLowHp",
					Name = "Fúria do Ferido",
					Description = "+30% de dano com menos de 40% de vida.",
					Details = { "Abaixo de 40% de vida: +30% de dano" },
					Effect = { Attribute = "LowHpDamage", Add = 0.30 },
				},
				{
					Id = "FuryBerserk",
					Name = "Ímpeto",
					Description = "Derrotar um inimigo entra em fúria por 4 s (+25% de dano).",
					Details = { "Gatilho: abate", "Duração: 4 s", "Dano: +25%" },
					Effect = { Attribute = "BerserkOnKill", Flag = true },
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
				{
					Id = "VigorDodge",
					Name = "Passo Fantasma",
					Description = "+10% de chance de esquivar por completo de um golpe.",
					Details = { "Esquiva total: +10%" },
					Effect = { Attribute = "DodgeChance", Add = 0.10 },
				},
				{
					Id = "VigorSecondWind",
					Name = "Segunda Vida",
					Description = "Sobrevive a um golpe letal com 25% da vida (uma vez por run).",
					Details = { "Golpe letal: sobrevive com 25%", "Usos: 1 por run" },
					Effect = { Attribute = "SecondWind", Flag = true },
				},
				{
					Id = "VigorShield",
					Name = "Escudo Rúnico",
					Description = "Ganha um escudo de 25% da vida no início de cada onda.",
					Details = { "Início da onda: escudo de 25% da vida máxima" },
					Effect = { Attribute = "ShieldMax", Add = 0.25 },
				},
				{
					Id = "VigorThorns",
					Name = "Espinhos",
					Description = "Reflete 8 de dano em quem te acerta.",
					Details = { "Ao ser atingido: 8 de dano no inimigo" },
					Effect = { Attribute = "Thorns", Add = 8 },
				},
				{
					Id = "VigorIronSkin",
					Name = "Pele de Ferro",
					Description = "+10% de resistência adicional (limite total de 60%).",
					Details = { "Resistência: +10%", "Limite: 60%" },
					Effect = { Kind = "Resist", Add = 0.10 },
				},
				{
					Id = "VigorRegen",
					Name = "Regeneração",
					Description = "Recupera 2 de vida por segundo.",
					Details = { "Cura contínua: 2 de vida/s" },
					Effect = { Attribute = "RegenHealth", Add = 2 },
				},
				{
					Id = "VigorTitan",
					Name = "Coração de Titã",
					Description = "+15% de vida máxima.",
					Details = { "Vida máxima: +15%" },
					Effect = { Kind = "HealthPercent", Value = 0.15 },
				},
				{
					Id = "VigorHealOnHurt",
					Name = "Cura ao Dano",
					Description = "Ao ser atingido, recupera 5% da vida máxima.",
					Details = { "Ao levar dano: +5% da vida máxima" },
					Effect = { Attribute = "HealOnHurt", Add = 0.05 },
				},
				{
					Id = "VigorInvuln",
					Name = "Passo Seguro",
					Description = "+0,15 s de invulnerabilidade após levar dano.",
					Details = { "Após levar dano: +0,15 s invulnerável" },
					Effect = { Attribute = "InvulnBonus", Add = 0.15 },
				},
				{
					Id = "VigorAuraPlus",
					Name = "Aura Ampliada",
					Description = "A cura ao fim da onda aumenta +10%.",
					Details = { "Cura de fim de onda: +10%" },
					Effect = { Attribute = "HealAuraBonus", Add = 0.10 },
				},
				{
					Id = "VigorLastStand",
					Name = "Resistência Final",
					Description = "+20% de resistência com menos de 30% de vida.",
					Details = { "Abaixo de 30% de vida: +20% de resistência" },
					Effect = { Attribute = "LastStandResist", Add = 0.20 },
				},
				{
					Id = "VigorSturdy",
					Name = "Vitalidade",
					Description = "+8% de vida máxima.",
					Details = { "Vida máxima: +8%" },
					Effect = { Kind = "HealthPercent", Value = 0.08 },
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
				{
					Id = "BreathRegen",
					Name = "Regeneração Rápida",
					Description = "+30% de recuperação de stamina.",
					Details = { "Regeneração: +30%" },
					Effect = { Attribute = "StaminaRegenMul", Mul = 1.30 },
				},
				{
					Id = "BreathDelay",
					Name = "Recuperação Antecipada",
					Description = "Começa a recuperar stamina 0,3 s antes.",
					Details = { "Atraso da regeneração: -0,3 s" },
					Effect = { Attribute = "RegenDelayBonus", Add = 0.30 },
				},
				{
					Id = "BreathRun",
					Name = "Corrida Econômica",
					Description = "-15% de dreno de stamina ao correr.",
					Details = { "Corrida: -15% de dreno" },
					Effect = { Attribute = "RunDrainMul", Mul = 0.85 },
				},
				{
					Id = "BreathExhaust",
					Name = "Exaustão Menor",
					Description = "Sai da exaustão com 10% menos stamina.",
					Details = { "Exaustão: recupera 10% antes" },
					Effect = { Attribute = "ExhaustRecoverBonus", Add = 0.10 },
				},
				{
					Id = "BreathRoll",
					Name = "Rolamento Longo",
					Description = "+0,15 s de invulnerabilidade no rolamento.",
					Details = { "Rolamento: +0,15 s invulnerável" },
					Effect = { Attribute = "RollIframeBonus", Add = 0.15 },
				},
				{
					Id = "BreathAuraFast",
					Name = "Aura Frequente",
					Description = "A aura de fôlego aparece 35% mais rápido.",
					Details = { "Intervalo da aura: -35%" },
					Effect = { Attribute = "AuraIntervalMul", Mul = 0.65 },
				},
				{
					Id = "BreathAuraPlus",
					Name = "Aura Forte",
					Description = "A aura devolve +20 de stamina.",
					Details = { "Aura: +20 de stamina" },
					Effect = { Attribute = "AuraRestoreBonus", Add = 20 },
				},
				{
					Id = "BreathSpeed",
					Name = "Passo Ágil",
					Description = "+10% de velocidade de movimento.",
					Details = { "Velocidade: +10%" },
					Effect = { Attribute = "MoveSpeedMul", Add = 0.10 },
				},
				{
					Id = "BreathMax",
					Name = "Fôlego Extra",
					Description = "+25 de stamina máxima.",
					Details = { "Stamina máxima: +25" },
					Effect = { Kind = "StaminaMax", Value = 25 },
				},
				{
					Id = "BreathDrain",
					Name = "Reserva Profunda",
					Description = "-25% de dreno de stamina ao correr.",
					Details = { "Corrida: -25% de dreno" },
					Effect = { Attribute = "RunDrainMul", Mul = 0.75 },
				},
				{
					Id = "BreathGrit",
					Name = "Passo Leve II",
					Description = "-15% no custo de stamina.",
					Details = { "Custo de stamina: -15%" },
					Effect = { Attribute = "StaminaCostMul", Mul = 0.85 },
				},
				{
					Id = "BreathRegenPlus",
					Name = "Segundo Fôlego",
					Description = "+20% de recuperação de stamina.",
					Details = { "Regeneração: +20%" },
					Effect = { Attribute = "StaminaRegenMul", Mul = 1.20 },
				},
				{
					Id = "BreathHero",
					Name = "Herói Incansável",
					Description = "Sai da exaustão com mais 15% de stamina.",
					Details = { "Exaustão: +15%", "Regeneração: +15%" },
					Effect = { Attribute = "ExhaustRecoverBonus", Add = 0.15 },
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

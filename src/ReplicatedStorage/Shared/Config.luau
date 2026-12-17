--[[
	Config — todas as constantes ajustáveis desta primeira etapa.

	ESCALA (base de tudo; mantém mundo e personagem na mesma "densidade de pixel"):
	  • 1 pixel de arte = 1/8 stud
	  • 1 tile do jogo  = 16 px = 2 studs
	  • personagem      = 16 x 32 px = 2 x 4 studs
]]

local Config = {}

Config.StudsPerPixel = 1 / 8

Config.World = {
	DayLengthSeconds = 24 * 60,
	StartHour = 8,
	FieldName = "GrassField", -- Part do campo no Workspace
	GroundY = 0, -- altura da superfície do campo
	GrassTilePixels = 64, -- a textura repete a cada 64 px (= 8 studs)
	GrassUpscale = 8, -- cada pixel de arte vira um bloco 8x8 (mantém a nitidez na GPU)
	GrassSeed = 20261212,
	DirtSeed = 20261213, -- seed do tile de barro do caminho
	DirtPath = {
		Name = "DirtPath",
		TextureName = "DirtTexture",
		Width = 16, -- studs (2 tiles de 8 studs)
		Thickness = 0.10, -- part fina, quase rente ao chão
		Embed = 0.03, -- quanto a part afunda na grama (evita z-fighting)
		Asset = "rbxassetid://121509432171595", -- tile de barro pixel art (512x512)
	},
}

Config.Camera = {
	PitchDegrees = 80, -- 90 = totalmente de cima; menor = mais inclinada
	ViewHeightStuds = 40, -- altura visível (~15 tiles), enquadramento parecido com a referência
	Distance = 150, -- distância da câmera ao personagem
	PreferOrthographic = true, -- usa a câmera ortográfica (beta) se existir; senão FOV estreito
}

Config.Character = {
	-- Ativar somente com as oito direções presentes no atlas do protagonista.
	EightDirectionsEnabled = false,
	WalkSpeed = 7, -- studs/s (~3,5 tiles/s)
	RunSpeed = 12, -- studs/s (~6 tiles/s)
	FrameWidth = 16, -- px por quadro do sprite
	FrameHeight = 32,
	FeetInsetPx = 2, -- linhas transparentes abaixo dos pés dentro do quadro
	SpritePixelsPerStud = 32, -- resolução do SurfaceGui (4x o pixel de arte)
	Clips = {
		Idle = { Frames = 4, Fps = 4 },
		Attack = { Frames = 5, Durations = { 0.06, 0.06, 0.08, 0.10, 0.06 } },
		-- Soco forte sem espada: mesma duracao do ataque pesado do CombatConfig (0,88 s)
		AttackHeavy = { Frames = 7, Durations = { 0.12, 0.10, 0.14, 0.08, 0.10, 0.16, 0.18 } },
		-- Oito poses distintas por ciclo para caminhada e corrida.
		Walk = { Frames = 8, Fps = 8 },
		Run = { Frames = 8, Fps = 16 },
		-- Rolamento: 10 quadros com durações próprias que somam Config.Roll.Duration (1,5 s)
		Roll = { Frames = 8, Durations = { 0.12, 0.15, 0.18, 0.18, 0.18, 0.18, 0.23, 0.28 } },
		-- Coleta: agacha, toca na espada, levanta a mão com brilho e dá um pulinho (1,10 s)
		Pickup = { Frames = 5, Durations = { 0.20, 0.25, 0.30, 0.20, 0.15 } },
		-- Com a espada equipada (botão 1)
		IdleSword = { Frames = 2, Fps = 1.5 },
		WalkSword = { Frames = 8, Fps = 8 },
		RunSword = { Frames = 8, Fps = 16 },
		AttackSword = { Frames = 8, Durations = { 0.03, 0.04, 0.04, 0.04, 0.05, 0.05, 0.05, 0.06 } },
		AttackSwordHeavy = {
			Frames = 16,
			Durations = {
				0.05,
				0.05,
				0.05,
				0.05,
				0.06,
				0.05,
				0.05,
				0.05,
				0.06,
				0.06,
				0.06,
				0.05,
				0.06,
				0.06,
				0.06,
				0.07,
			},
		},
		AttackSwordDash = { Frames = 10, Durations = { 0.05, 0.05, 0.05, 0.06, 0.06, 0.06, 0.06, 0.06, 0.05, 0.08 } },
		-- Dano: recuo curto; Morte: dobra os joelhos, cai e fica no chão (último quadro segura)
		Hurt = { Frames = 3, Durations = { 0.08, 0.12, 0.16 } },
		HurtSword = { Frames = 3, Durations = { 0.08, 0.12, 0.16 } },
		Death = { Frames = 8, Durations = { 0.08, 0.08, 0.10, 0.12, 0.14, 0.16, 0.20, 0.40 } },
		DeathSword = { Frames = 8, Durations = { 0.08, 0.08, 0.10, 0.12, 0.14, 0.16, 0.20, 0.40 } },
		-- Levantar depois do respawn (0,6 s)
		GetUp = { Frames = 6, Durations = { 0.10, 0.10, 0.10, 0.10, 0.10, 0.10 } },
		-- Cavaleiro sentado no cavalo (compartilha a linha do Pickup)
		Ride = { Frames = 2, Fps = 2 },
		-- Combo leve (2o e 3o golpes) e carga do pesado: dividem a linha do ataque
		Attack2 = { Frames = 5, Durations = { 0.05, 0.05, 0.06, 0.07, 0.06 } },
		Attack3 = { Frames = 6, Durations = { 0.06, 0.06, 0.08, 0.10, 0.08, 0.10 } },
		HeavyCharge = { Frames = 3, Fps = 8 },
		AttackSword2 = { Frames = 5, Durations = { 0.05, 0.05, 0.06, 0.07, 0.06 } },
		AttackSword3 = { Frames = 6, Durations = { 0.06, 0.06, 0.08, 0.10, 0.08, 0.10 } },
		AttackSwordCharge = { Frames = 3, Fps = 8 },
	},
}

-- Cavalo: sprite 36 x 28 px, montaria com passo/galope/pulo.
Config.Horse = {
	WalkSpeed = 9, -- passo do cavalo montado
	RunSpeed = 17, -- galope (shift / L3)
	JumpPower = 44, -- pulo (espaco / X)
	FrameWidth = 48,
	FrameHeight = 36,
	FeetInsetPx = 2,
	SpritePixelsPerStud = 32,
	MountRange = 4, -- studs (~1 metro): raio para montar e para desligar o parry
	CallDistance = 30, -- de onde ele aparece correndo quando assobia (G)
	Clips = {
		Idle = { Frames = 2, Fps = 2 },
		Walk = { Frames = 8, Fps = 10 },
		Run = { Frames = 8, Fps = 14 },
		Jump = { Frames = 6, Durations = { 0.08, 0.10, 0.12, 0.14, 0.12, 0.10 } },
	},
}

Config.Stamina = {
	Min = 70, -- sorteio do PRIMEIRO login (fica salvo para sempre na conta)
	Max = 150,
	RunDrainPerSecond = 18, -- gasto por segundo CORRENDO DE VERDADE (shift + movendo)
	RegenPerSecond = 14,
	RegenDelay = 1.0, -- segundos sem gastar antes de começar a recuperar
	ExhaustRecoverFraction = 0.2, -- após zerar, só volta a correr com 20% da stamina
	-- Persistência do máximo por conta: o sorteio do primeiro login vira a stamina para sempre.
	Persistence = {
		DataStore = "PlayerStamina",
		Scope = "v1",
		KeyPrefix = "User_", -- prefixo + UserId (permite exclusão automática RTBF)
		Attempts = 3, -- tentativas por operação em caso de falha passageira
		RetryDelay = 1.5, -- segundos entre tentativas
	},
}

Config.Roll = {
	Duration = 1.5, -- duração da animação/rolamento
	Cooldown = 0.55, -- recarga, contada a partir do FIM do rolamento
	StaminaCost = 35,
	-- velocidade (studs/s) por trecho: { até_o_tempo, velocidade }
	Speeds = {
		{ 0.12, 4 }, -- agacha
		{ 0.82, 13 }, -- mortal (impulso)
		{ 1.10, 5 }, -- aterrissa de joelhos
		{ 1.50, 0 }, -- ajoelhado e levantando
	},
}

Config.Audio = {
	Original = {
		-- IDs do áudio original importado para esta experiência.
	},
	Music = {
		ExplorationVolume = 0.19,
		BossVolume = 0.27,
		RainVolume = 0.22,
		FadeSpeed = 2.3,
	},
	Combat = {
		Hit = { Asset = "rbxassetid://101309544882556", Volume = 0.38 },
		Damaged = { Asset = "rbxassetid://129956418693357", Volume = 0.42, Pitch = 0.65 },
		GuardHit = { Asset = "rbxassetid://101309544882556", Volume = 0.30, Pitch = 1.22 },
		GuardBroken = { Asset = "rbxassetid://125914564702009", Volume = 0.48, Pitch = 0.72 },
		Parried = { Asset = "rbxassetid://135162567109750", Volume = 0.42, Pitch = 1.45 },
		Dodged = { Asset = "rbxassetid://120777847710409", Volume = 0.22, Pitch = 1.6 },
		BossPhase = { Asset = "rbxassetid://93360393539898", Volume = 0.32, Pitch = 0.65 },
		Shockwave = { Asset = "rbxassetid://120777847710409", Volume = 0.48, Pitch = 0.55 },
	},
	WaterAsset = "rbxasset://sounds/impact_water.mp3",
	Ambient = {
		-- "Convict Lake 1": ar calmo com pássaros distantes, 36 s, em loop
		BedAsset = "rbxassetid://9112761455",
		BedVolume = 0.16,
		FadeIn = 3.5, -- segundos para o ambiente subir de volume ao entrar
		BirdAsset = "rbxassetid://105990653889537", -- canto de pássaro avulso
		BirdVolume = 0.20,
		BirdMinDelay = 8, -- intervalo (s) entre cantos, sorteado entre Min e Max
		BirdMaxDelay = 20,
	},
	Footstep = {
		-- sons por material do chão (a grama/terra usa os passos de grama)
		Sets = {
			Grass = {
				Assets = {
					"rbxassetid://129956418693357",
					"rbxassetid://78534941650081",
					"rbxassetid://110522236020035",
					"rbxassetid://135037154891351",
				},
				Volume = 0.40,
			},
			Wood = {
				Assets = { "rbxassetid://139932856876296", "rbxassetid://135979575304551" },
				Volume = 0.34,
			},
			Stone = {
				Assets = { "rbxassetid://140594308250996", "rbxassetid://82615619091463" },
				Volume = 0.32,
			},
			Concrete = {
				Assets = { "rbxassetid://87061775498714", "rbxassetid://112240321395589" },
				Volume = 0.32,
			},
		},
		Volume = 0.40,
		StepDistance = 3.4, -- studs andados entre um passo e outro
		MinInterval = 0.18, -- trava para não metralhar passos em velocidade alta
		WalkPitch = 1.0,
		RunPitch = 1.25, -- correndo o passo fica mais rápido (e um pouco mais alto)
		PitchJitter = 0.05, -- variação aleatória para não soar repetitivo
	},
	Roll = {
		JumpAsset = "rbxassetid://135162567109750",
		DashAsset = "rbxassetid://120777847710409",
		JumpVolume = 0.40,
		DashVolume = 0.30,
	},
	Breath = {
		Asset = "rbxassetid://100147087354736", -- respiração ofegante, em loop
		Volume = 0.16, -- volume máximo (stamina zerada)
		MinSpeed = 0.85,
		MaxSpeed = 1.50, -- quanto mais cansado, mais rápida a respiração
		MinFatigue = 0.08, -- só respira depois de gastar pelo menos isso da stamina
		FadeSpeed = 5, -- suavidade do fade in/out do som
	},
	IdleFatigue = {
		MaxSpeedMul = 2.3, -- animação de idle acelera até 2,3x com stamina zerada
	},
	Punch = {
		-- sons do soco sem espada
		SwingAsset = "rbxassetid://132176641904643",
		SwingVolume = 0.35,
		HitAsset = "rbxassetid://132504023010884",
		HitVolume = 0.45,
	},
	Sword = {
		-- sons dos ataques com a espada
		SwingLightAsset = "rbxassetid://125132253621935",
		SwingLightVolume = 0.35,
		SwingHeavyAsset = "rbxassetid://125914564702009",
		SwingHeavyVolume = 0.40,
		DashAsset = "rbxassetid://137628815514180",
		DashVolume = 0.40,
		DrawAsset = "rbxassetid://118405531547893",
		DrawVolume = 0.35,
	},
	Search = {
		-- sons de vasculhar: abre a mochila e revolve enquanto segura o E
		OpenAsset = "rbxassetid://122625848431274",
		OpenVolume = 0.40,
		RummageAsset = "rbxassetid://9120258592",
		RummageVolume = 0.25,
	},
	Pickup = {
		-- sons da coleta da espada (sequência curta: brilho -> conquista -> sino no slot)
		SparkleAsset = "rbxassetid://120214050697813",
		SparkleVolume = 0.30,
		AchievementAsset = "rbxassetid://93360393539898",
		AchievementVolume = 0.40,
		WhooshAsset = "rbxassetid://126941244422484",
		WhooshVolume = 0.22,
		ReceivedAsset = "rbxassetid://2575934454",
		ReceivedVolume = 0.50,
	},
	UI = {
		-- clique curto dos botões do menu (não usa sons de espada/soco)
		ClickAsset = "rbxasset://sounds/electronicpingshort.wav",
		ClickVolume = 0.22,
		ClickPitch = 1.35,
		ConfirmPitch = 0.95,
	},
}

-- Itens do mundo e inventário.
Config.Items = {
	SlotCount = 4, -- 4 slots em cruz: cima, esquerda, direita, baixo
	PickupRadius = 8, -- studs (distância horizontal) para o prompt e para pegar
	PickupHeight = 5, -- diferença vertical máxima entre item e HumanoidRootPart
	SearchHoldTime = 3, -- segundos segurando E para vasculhar
	SkeletonAsset = "rbxassetid://134365376671147", -- esqueleto pixel art deitado no chão
	SpawnPosition = Vector3.new(3, 0, 6), -- ponto fixo da espada inicial (X, chão, Z)
	PickupCooldown = 0.35, -- trava no cliente/servidor entre tentativas
	DropFolder = "DroppedItems", -- pasta no Workspace com os itens no chão
	Defs = {
		StarterSword = {
			Name = "Espada Quebrada",
			Description = "Uma espada antiga, partida ao meio.",
			Icon = "rbxassetid://99088125919108", -- sprite pixel art (128x192)
			Slot = 1,
		},
	},
}

-- Layout da HUD em pixel art (offsets em pixels de tela).
Config.UI = {
	Stamina = {
		Left = 20,
		Bottom = 20,
		Width = 244, -- 3 + 20 blocos de 10 + 19 vãos de 2 + 3 = 244 px
		Height = 24,
		Segments = 20, -- blocos (pixels grossos) da barra
	},
	Inventory = {
		Left = 20,
		GapAboveStamina = 22, -- espaço entre o inventário e o topo da barra
		SlotSize = 60, -- moldura 12x12 px em escala 5x
		SlotGap = 4,
		SlotAsset = "rbxassetid://133030228832001", -- moldura pixel art do slot (12x12 em 5x = 60x60)
	},
	Loot = {
		SlotSize = 56,
		SlotGap = 6,
		Padding = 12,
	},
}

return Config

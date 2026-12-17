-- Configuração compartilhada da dimensão Inferno (servidor).
-- Alterar valores aqui ajusta balanceamento, dimensão e regras de fuga.
return table.freeze({
	DeathInterval = 5,
	ArrivalChance = 0.25,
	DataStoreName = "HellProgress_v1",
	ExitDistance = 9,

	RootFolder = "Hell",
	GeneratedBy = "HellGenerator",
	DimensionVersion = 2,

	-- Além da fronteira oriental de Valemir e do mapa legado.
	Center = Vector3.new(24000, 0, 0),
	Size = 512,
	CellSize = 16,
	ChunkSize = 128,
	SeedSalt = 104729,
	MaxInstances = 50000,

	ArrivalCell = table.freeze({ 6, 6 }),
	ExitCell = table.freeze({ 25, 21 }),
	SecretExitCell = table.freeze({ 12, 25 }),
	ArenaCell = table.freeze({ 17, 18 }),

	BossFamily = "ChainKeeper",
	BossArenaRadius = 28,
	EnemyFamily = "AshWarden",

	Escape = table.freeze({
		GuaranteedRoutes = 1,
		SecretPassageEnabled = true,
		MainRequirement = "none",
		SecretRequirement = "hidden_passage",
		MainPortalName = "Portal de Fuga",
		SecretPortalName = "Passagem Oculta",
		SealTag = "HellPassageSeal",
		BeaconTag = "HellEscapeBeacon",
		BeaconInterval = 4,
	}),
})

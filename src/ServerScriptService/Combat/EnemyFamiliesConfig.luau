-- Identificadores estáveis em EnemyFamily. EnemyType mantém a silhueta legada.
local families = {}
local biomes = {}

local function family(id, biome, name, base, tuning)
	tuning.DisplayName = name
	tuning.Base = base
	tuning.Biome = biome
	families[id] = table.freeze(tuning)
	if base ~= "Boss" then
		biomes[biome] = id
	end
end

family("FieldHound", "Plains", "Cão dos Campos", "Grunt", {
	Patterns = { "Pounce", "Sweep" },
	MaxHealth = 48,
	Speed = 9,
	Range = 6,
	Windup = 0.48,
	Lunge = 7,
})
family("ThornStalker", "TemperateForest", "Espreitador de Espinhos", "Grunt", {
	Patterns = { "Slam", "Sweep" },
	MaxHealth = 62,
	Range = 7,
	AreaRadius = 3.4,
	Recover = 0.85,
})
family("FrostWisp", "Tundra", "Fagulha Glacial", "Grunt", {
	Patterns = { "Volley" },
	MaxHealth = 54,
	Range = 11,
	Windup = 0.85,
	AimDot = 0.92,
})
family("IceSentinel", "SnowyMountains", "Sentinela Glacial", "Brute", {
	Patterns = { "Pulse", "Sweep" },
	MaxHealth = 136,
	Range = 5.5,
	AreaRadius = 6.5,
	Windup = 1.18,
})
family("DuneBurrower", "Desert", "Escavador das Dunas", "Grunt", {
	Patterns = { "Slam", "Pounce" },
	MaxHealth = 76,
	Range = 6,
	Windup = 0.72,
	AreaRadius = 4,
	Lunge = 8,
})
family("RavineRam", "AridCanyons", "Aríete do Desfiladeiro", "Brute", {
	Patterns = { "Charge" },
	MaxHealth = 122,
	Range = 10,
	Lunge = 12,
	Recover = 1.5,
})
family("MireLeech", "Swamp", "Sanguessuga do Brejo", "Grunt", {
	Patterns = { "Pulse", "Pounce" },
	MaxHealth = 84,
	Range = 4.5,
	AreaRadius = 5,
	Lunge = 5,
	Recover = 0.95,
})
family("HollowArcher", "CorruptedForest", "Arqueiro Oco", "Grunt", {
	Patterns = { "Volley", "Slam" },
	MaxHealth = 95,
	Range = 13,
	AreaRadius = 3.8,
	AimDot = 0.96,
})
family("CinderGolem", "VolcanicLands", "Golem de Cinzas", "Brute", {
	Patterns = { "Pulse", "Slam", "Pulse" },
	MaxHealth = 175,
	Range = 6.5,
	AreaRadius = 7,
	Windup = 1.25,
})
family("PrismSentinel", "CrystalLands", "Guarda do Prisma", "Brute", {
	Patterns = { "Volley", "Pulse" },
	MaxHealth = 158,
	Range = 10,
	AreaRadius = 6,
	AimDot = 0.9,
})
family("AshWarden", "Hell", "Carcereiro de Cinzas", "Brute", {
	Patterns = { "Charge", "Slam", "Pulse" },
	MaxHealth = 168,
	Range = 8,
	AreaRadius = 6,
	Lunge = 10,
})

family("RootRegent", "TemperateForest", "Regente das Raízes", "Boss", {
	Patterns = { "Sweep", "Slam" },
	Phase2Patterns = { "Slam", "Charge", "Pulse" },
	MaxHealth = 540,
})
family("GlacierCrown", "SnowyMountains", "Coroa do Glaciar", "Boss", {
	Patterns = { "Pulse", "Sweep" },
	Phase2Patterns = { "Volley", "Pulse", "Charge" },
	MaxHealth = 690,
})
family("DuneSovereign", "Desert", "Soberano das Dunas", "Boss", {
	Patterns = { "Slam", "Charge" },
	Phase2Patterns = { "Charge", "Volley", "Slam" },
	MaxHealth = 740,
})
family("RotAbbess", "CorruptedForest", "Abadessa da Podridão", "Boss", {
	Patterns = { "Volley", "Slam" },
	Phase2Patterns = { "Slam", "Pulse", "Volley" },
	MaxHealth = 820,
})
family("PrismForger", "CrystalLands", "Forjador de Prismas", "Boss", {
	Patterns = { "Sweep", "Volley" },
	Phase2Patterns = { "Pulse", "Charge", "Volley" },
	MaxHealth = 900,
})
family("ChainKeeper", "Hell", "Guardião das Correntes", "Boss", {
	Patterns = { "Charge", "Slam" },
	Phase2Patterns = { "Pulse", "Charge", "Slam", "Volley" },
	MaxHealth = 960,
})

return table.freeze({ Families = table.freeze(families), ByBiome = table.freeze(biomes) })

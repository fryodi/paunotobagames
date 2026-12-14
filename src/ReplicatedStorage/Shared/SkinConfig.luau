--[[
	SkinConfig - modelo base do personagem + skins (loadout).

	O modelo base e o corpo em pele, sem cabelo, roupa ou capa. Cada skin aplica
	cores (paleta) e camadas sobre esse mesmo desenho, entao qualquer combinacao
	reaproveita a mesma arte gerada por codigo em CharacterSprites.
]]

local C = Color3.fromRGB

local SkinConfig = {}

-- Cores originais do CharacterSprites (modelo base = tom de pele padrao).
SkinConfig.BasePalette = {
	H = C(138, 66, 38), h = C(190, 110, 58),                       -- cabelo / brilho
	S = C(247, 206, 164), s = C(224, 164, 124),                    -- pele / sombra
	E = C(34, 26, 46), B = C(238, 144, 128),                       -- olho / bochecha
	T = C(46, 122, 152), t = C(34, 92, 122), U = C(72, 152, 180),  -- tunica / sombra / manga
	Y = C(236, 178, 60), y = C(194, 136, 40),                      -- faixa / cachecol
	P = C(116, 80, 58), p = C(88, 58, 42),                         -- calca
	K = C(70, 46, 38), k = C(106, 72, 54),                         -- bota
	V = C(150, 46, 44), v = C(104, 30, 32),                        -- capa / sombra
	L = C(226, 232, 244), M = C(170, 178, 194), D = C(112, 120, 138), -- lamina / aco
	G = C(236, 190, 80), W = C(120, 82, 54),                       -- guarda / cabo
}

-- Camadas do modelo base (todas desligadas = corpo em pele, careca).
SkinConfig.BaseLook = {
	HasHair = false,
	HasOutfit = false,
	HasPants = false,
	HasBoots = false,
	HasCape = false,
}

-- Skins do loadout. A primeira e a padrao (Exemplo Equipado da biblia visual).
SkinConfig.Skins = {
	{
		Id = "heroi",
		Name = "Heroi",
		Look = { HasHair = true, HasOutfit = true, HasPants = true, HasBoots = true, HasCape = true },
		Palette = {
			H = C(45, 38, 50), h = C(82, 72, 88),
			Y = C(120, 92, 52), y = C(84, 62, 34),
			T = C(74, 70, 78), t = C(50, 47, 56), U = C(102, 98, 108),
			P = C(64, 56, 60), p = C(46, 40, 44),
			K = C(40, 34, 38), k = C(62, 54, 58),
			V = C(150, 46, 44), v = C(104, 30, 32),
		},
	},
	{
		Id = "base",
		Name = "Modelo Base",
		Look = SkinConfig.BaseLook,
		Palette = {},
	},
	{
		Id = "cavaleiro",
		Name = "Cavaleiro",
		Look = { HasHair = true, HasOutfit = true, HasPants = true, HasBoots = true, HasCape = true },
		Palette = {
			H = C(150, 148, 155), h = C(196, 194, 200),
			T = C(120, 126, 136), t = C(84, 90, 100), U = C(158, 164, 174),
			P = C(78, 80, 88), p = C(56, 58, 64),
			K = C(52, 54, 60), k = C(76, 78, 86),
			V = C(48, 74, 140), v = C(32, 50, 100),
		},
	},
	{
		Id = "mago",
		Name = "Mago",
		Look = { HasHair = true, HasOutfit = true, HasPants = true, HasBoots = true, HasCape = true },
		Palette = {
			H = C(110, 108, 118), h = C(150, 148, 158),
			T = C(82, 48, 118), t = C(56, 32, 86), U = C(118, 76, 158),
			P = C(58, 46, 74), p = C(40, 32, 52),
			K = C(46, 36, 52), k = C(68, 54, 76),
			V = C(60, 40, 96), v = C(40, 26, 68),
		},
	},
	{
		Id = "batedor",
		Name = "Batedor",
		Look = { HasHair = true, HasOutfit = true, HasPants = true, HasBoots = true, HasCape = false },
		Palette = {
			H = C(84, 56, 34), h = C(120, 84, 52),
			T = C(62, 106, 58), t = C(42, 76, 40), U = C(88, 138, 80),
			P = C(96, 76, 54), p = C(70, 54, 38),
			K = C(58, 44, 34), k = C(84, 66, 50),
		},
	},
}

SkinConfig.DefaultSkin = 1

function SkinConfig.PaletteFor(skin)
	local palette = {}
	for key, value in pairs(SkinConfig.BasePalette) do
		palette[key] = value
	end
	if skin then
		for key, value in pairs(skin.Palette or {}) do
			palette[key] = value
		end
	end
	return palette
end

function SkinConfig.LookFor(skin)
	local look = {}
	for key, value in pairs(SkinConfig.BaseLook) do
		look[key] = value
	end
	if skin then
		for key, value in pairs(skin.Look or {}) do
			look[key] = value
		end
	end
	return look
end

return SkinConfig

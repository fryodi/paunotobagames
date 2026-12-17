--[[
	ProfileConfig - dados do perfil do jogador mostrados no menu principal:
	faixas iniciais de vida/mana, opções de skin (tom, cabelo, camisa, calça)
	e configurações padrão.
]]

local C = Color3.fromRGB

local ProfileConfig = {}

ProfileConfig.StatRanges = {
	Health = { Min = 100, Max = 150 },
	Mana = { Min = 50, Max = 100 },
}

ProfileConfig.Defaults = {
	Name = "",
	Level = 1,
	Xp = 0,
	Created = false, -- já montou a skin?
	Started = false, -- já entrou no jogo alguma vez? (sorteia vida/mana/nível)
	Settings = {
		Graphics = "Normal", -- "Normal" ou "Light"
		MasterVolume = 1,
		MobsVolume = 1,
		HideNicknames = false,
	},
}

ProfileConfig.Skin = {
	Tones = {
		{ Id = "clara", Name = "Clara", S = C(247, 206, 164), s = C(224, 164, 124) },
		{ Id = "media", Name = "Média", S = C(226, 178, 132), s = C(198, 142, 100) },
		{ Id = "dourada", Name = "Dourada", S = C(214, 160, 106), s = C(178, 122, 74) },
		{ Id = "morena", Name = "Morena", S = C(176, 122, 82), s = C(140, 90, 58) },
		{ Id = "escura", Name = "Escura", S = C(122, 80, 56), s = C(92, 56, 38) },
		{ Id = "cinzenta", Name = "Cinzenta", S = C(178, 168, 168), s = C(142, 132, 136) },
	},
	HairColors = {
		{ Name = "Preto", H = C(38, 32, 40), h = C(70, 62, 74) },
		{ Name = "Castanho", H = C(96, 58, 32), h = C(142, 92, 50) },
		{ Name = "Ruivo", H = C(150, 62, 28), h = C(196, 96, 44) },
		{ Name = "Loiro", H = C(196, 158, 72), h = C(232, 202, 120) },
		{ Name = "Branco", H = C(222, 220, 226), h = C(246, 244, 248) },
		{ Name = "Verde", H = C(60, 118, 58), h = C(96, 160, 82) },
		{ Name = "Roxo", H = C(96, 54, 128), h = C(136, 86, 170) },
		{ Name = "Azul", H = C(40, 66, 140), h = C(70, 104, 186) },
		{ Name = "Cinza", H = C(120, 116, 124), h = C(168, 164, 172) },
		{ Name = "Vinho", H = C(96, 32, 48), h = C(140, 52, 70) },
		{ Name = "Rosa", H = C(196, 96, 140), h = C(232, 140, 180) },
		{ Name = "Turquesa", H = C(32, 120, 118), h = C(64, 164, 158) },
	},
	ShirtColors = {
		{ Name = "Azul", T = C(46, 122, 152), t = C(34, 92, 122), U = C(72, 152, 180) },
		{ Name = "Vermelho", T = C(150, 46, 44), t = C(104, 30, 32), U = C(186, 74, 66) },
		{ Name = "Verde", T = C(62, 106, 58), t = C(42, 76, 40), U = C(92, 142, 82) },
		{ Name = "Roxo", T = C(82, 48, 118), t = C(56, 32, 86), U = C(120, 78, 160) },
		{ Name = "Cinza", T = C(74, 70, 78), t = C(50, 47, 56), U = C(104, 100, 110) },
		{ Name = "Marrom", T = C(116, 80, 58), t = C(84, 56, 40), U = C(150, 108, 78) },
		{ Name = "Areia", T = C(186, 160, 112), t = C(146, 120, 78), U = C(214, 192, 146) },
		{ Name = "Preto", T = C(40, 38, 46), t = C(26, 24, 30), U = C(66, 62, 74) },
		{ Name = "Branco", T = C(226, 224, 218), t = C(186, 184, 178), U = C(246, 244, 240) },
		{ Name = "Vinho", T = C(120, 40, 56), t = C(84, 24, 38), U = C(158, 64, 82) },
		{ Name = "Laranja", T = C(190, 104, 44), t = C(140, 72, 28), U = C(224, 142, 72) },
		{ Name = "Rosa", T = C(180, 84, 120), t = C(130, 52, 84), U = C(216, 124, 162) },
	},
	PantsColors = {
		{ Name = "Preto", P = C(44, 42, 50), p = C(30, 28, 34), K = C(26, 24, 30), k = C(52, 48, 58) },
		{ Name = "Marrom", P = C(116, 80, 58), p = C(88, 58, 42), K = C(70, 46, 38), k = C(106, 72, 54) },
		{ Name = "Azul", P = C(52, 66, 104), p = C(36, 46, 78), K = C(30, 34, 52), k = C(54, 62, 88) },
		{ Name = "Verde", P = C(62, 88, 56), p = C(44, 64, 40), K = C(36, 48, 34), k = C(66, 84, 58) },
		{ Name = "Vermelho", P = C(118, 52, 50), p = C(88, 36, 36), K = C(58, 30, 30), k = C(96, 50, 46) },
		{ Name = "Cinza", P = C(96, 92, 98), p = C(70, 66, 74), K = C(52, 50, 56), k = C(84, 80, 88) },
		{ Name = "Bege", P = C(156, 136, 104), p = C(118, 100, 74), K = C(84, 70, 52), k = C(122, 104, 78) },
		{ Name = "Roxo", P = C(82, 64, 110), p = C(58, 44, 80), K = C(42, 32, 58), k = C(70, 54, 94) },
		{ Name = "CinzaAzul", P = C(57, 58, 69), p = C(47, 41, 46), K = C(12, 11, 18), k = C(35, 29, 36) }, -- referência #393A45
	},
	HairStyles = {
		{ Id = "Curto", Name = "Curto" },
		{ Id = "Grande", Name = "Grande" },
		{ Id = "Abaixo", Name = "Abaixo" },
		{ Id = "Raspado", Name = "Raspado" },
		{ Id = "Franja", Name = "Franja" },
		{ Id = "Espetado", Name = "Espetado" },
		{ Id = "Coque", Name = "Coque" },
		{ Id = "Ondas", Name = "Ondas" },
	},
}

-- Genero do personagem: escolhido uma unica vez no menu. O feminino ainda nao
-- tem arte propria, entao aparece bloqueado ("em breve").
ProfileConfig.Genders = {
	{ Id = "Masculino", Name = "Masculino" },
	{ Id = "Feminino", Name = "Feminino", Locked = true, Tip = "Em breve" },
}

ProfileConfig.DefaultSkin = {
	Tone = 1,
	HairStyle = "Curto",
	HairColor = 1,
	Shirt = 6, -- Marrom escura (cor padrão da referência)
	Pants = 9, -- Cinza-azulado escuro (cor padrão da referência #393A45)
}

-- A escolha salva (índices + estilo) vira paleta e look do CharacterSprites.
function ProfileConfig.BuildSkin(choice)
	local skin = choice or ProfileConfig.DefaultSkin
	local options = ProfileConfig.Skin
	local tone = options.Tones[skin.Tone or 1] or options.Tones[1]
	local hair = options.HairColors[skin.HairColor or 1] or options.HairColors[1]
	local shirt = options.ShirtColors[skin.Shirt or 1] or options.ShirtColors[1]
	local pants = options.PantsColors[skin.Pants or 1] or options.PantsColors[1]

	local palette = {
		S = tone.S,
		s = tone.s,
		H = hair.H,
		h = hair.h,
		T = shirt.T,
		t = shirt.t,
		U = shirt.U,
		Y = shirt.U,
		y = shirt.t,
		P = pants.P,
		p = pants.p,
		K = pants.K,
		k = pants.k,
		-- Chaves adicionais necessárias para CharacterSprites
		E = C(0, 0, 0), -- preto para olhos
		B = C(183, 114, 94), -- marca sob olhos/bochecha
		R = C(183, 114, 94), -- marca sob olhos (alias)
		m = C(111, 87, 85), -- brilho do cabelo
	}
	local look = {
		HasHair = true,
		HairStyle = skin.HairStyle or "Curto",
		Gender = skin.Gender or "Masculino", -- valor default se nao especificado
		HasOutfit = true,
		HasPants = true,
		HasBoots = true,
		HasCape = false,
	}
	return { Palette = palette, Look = look }
end

return ProfileConfig

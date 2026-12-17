--[[
	CharacterAppearance - catalogo de aparencias do protagonista.

	Cada aparencia diz COMO montar a spritesheet e o tamanho dos quadros. Trocar de
	aparencia so reconstroi o visual: posicao, vida, atributos, inventario e o
	estado do combate continuam no mesmo personagem fisico (Humanoid + HRP).

	Uso:
		CharacterAppearance.Build("Default", paleta, look)
		CharacterAppearance.Swap("Knight")  -- quando existir a aparencia

	Quem desenha escuta CharacterAppearance.Changed para reconstruir a sheet.
]]

local Config = require(script.Parent.Config)
local CharacterSprites = require(script.Parent.Pixel.CharacterSprites)

local CharacterAppearance = {}

CharacterAppearance.Current = "Default"

-- Avisa quando a aparencia muda (BindableEvent: nome, paleta, look).
CharacterAppearance.Changed = Instance.new("BindableEvent")

-- Cada aparencia tem seu construtor de sheet e, se precisar, seu tamanho de quadro.
CharacterAppearance.Appearances = {
	Default = {
		Name = "Default",
		FrameWidth = Config.Character.FrameWidth,
		FrameHeight = Config.Character.FrameHeight,
		Build = function(palette, look)
			return CharacterSprites.Build(palette, look)
		end,
	},
	-- Exemplo de como uma aparencia nova entra (so precisa dos proprios sprites):
	-- Knight = {
	-- 	Name = "Knight",
	-- 	FrameWidth = 16,
	-- 	FrameHeight = 32,
	-- 	Build = function(palette, look)
	-- 		return KnightSprites.Build(palette, look)
	-- 	end,
	-- },
}

function CharacterAppearance.Get(name)
	return CharacterAppearance.Appearances[name or CharacterAppearance.Current]
end

-- Monta a sheet da aparencia escolhida com a paleta/look do jogador.
function CharacterAppearance.Build(name, palette, look)
	local appearance = CharacterAppearance.Get(name)
	if not appearance then
		return nil
	end
	return appearance.Build(palette, look)
end

-- Troca a aparencia em jogo (nao mexe no personagem fisico nem nos dados).
function CharacterAppearance.Swap(name, palette, look)
	if not CharacterAppearance.Appearances[name] then
		return false
	end
	CharacterAppearance.Current = name
	CharacterAppearance.Changed:Fire(name, palette, look)
	return true
end

return CharacterAppearance

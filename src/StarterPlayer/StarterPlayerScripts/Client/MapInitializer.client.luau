--[[
	MapInitializer - Inicializador de mapa para Valemir (LocalScript).
	Apenas required WorldMapView e cria a visualizacao.
	Sobe ScreenGui somente quando o jogador nao estiver em menu.
]]

local Players = game:GetService("Players")
local player = Players.LocalPlayer

-- Carregar WorldMapView unicamente (nao tocar no modulo do Coder 2D/UI)
local WorldMapView = require(script.Parent:WaitForChild("MapUI"):WaitForChild("WorldMapView"))

-- Criar visualizacao do mapa na PlayerGui
local screenGui = WorldMapView.CreateMapView(player:WaitForChild("PlayerGui"), WorldMapView.GetAtlas())

-- Funcao para atualizar visibilidade do menu
local function atualizarMenu()
	screenGui.Enabled = player:GetAttribute("InMenu") ~= true
end

-- Aplicar imediatamente e conectar alteracoes
atualizarMenu()
player:GetAttributeChangedSignal("InMenu"):Connect(atualizarMenu)

-- Exportar funcoes publicas para acesso de outros scripts se necessario
local MapModule = {}

function MapModule.GetAtlas()
	return WorldMapView.GetAtlas()
end

function MapModule.GetWorldPosition(px, py)
	local atlas = WorldMapView.GetAtlas()
	if atlas then
		return WorldMapView.AtlasToWorldPosition(px, py)
	end
	return Vector3.new(0, 0, 0)
end

return MapModule

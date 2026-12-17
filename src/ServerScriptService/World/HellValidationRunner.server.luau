--[[
	HellValidationRunner - executa a validação automatizada das 10 seeds.

	Roda apenas no Studio (Play) para não pesar em servidores reais. Antes de
	validar, guarda a seed do Inferno já presente no mundo (atributo Seed da
	pasta Workspace.Hell) e a restaura no fim; se não havia Inferno, remove a
	pasta gerada pelos testes.

	Desativado por padrão. Ative somente em uma cópia isolada para testes.
]]

local RunService = game:GetService("RunService")

local AUTO_RUN = false

if not AUTO_RUN or not RunService:IsStudio() then
	return
end

local HellValidation = require(script.Parent.HellValidation)
local HellGenerator = require(script.Parent.HellGenerator)
local WorldSetup = require(script.Parent.WorldSetup)

task.defer(function()
	-- Aguarda o bootstrap do mundo antes de ocupar o servidor com as gerações.
	task.wait(1)

	local hellFolder = HellGenerator.getHellFolder()
	local originalSeed = hellFolder and hellFolder:GetAttribute("Seed") or nil

	print("HellValidationRunner: iniciando validação das 10 seeds (isso pode levar alguns segundos)...")
	local results = HellValidation.runValidation()
	print(
		string.format("HellValidationRunner: %d seeds validadas; resultados em HellValidation.LAST_RESULTS", #results)
	)

	if originalSeed then
		-- Restaura o Inferno do mundo e reinstala os marcadores (Arrival/Exit/Return).
		local ok, err = pcall(HellGenerator.generate, originalSeed)
		if ok then
			WorldSetup.setupHellMarkers()
			print(string.format("HellValidationRunner: Inferno restaurado para a seed %d", originalSeed))
		else
			warn("HellValidationRunner: falha ao restaurar o Inferno original: " .. tostring(err))
		end
	else
		-- Não havia Inferno no mundo: limpa o que sobrou dos testes.
		local leftover = HellGenerator.getHellFolder()
		if leftover then
			leftover:Destroy()
			print("HellValidationRunner: nenhum Inferno preexistente; pasta de teste removida")
		end
	end
end)

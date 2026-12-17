--[[
	HellValidation - validação automatizada da dimensão Inferno.

	Executa o HellGenerator para um lote de seeds (padrão: 10 seeds de teste),
	coleta métricas de cada geração, confere o determinismo (a mesma seed deve
	produzir exatamente o mesmo resultado) e imprime uma tabela resumo
	comparativa no console do servidor.

	Somente servidor: o Inferno nunca é gerado no cliente. Usa apenas a API
	pública do HellGenerator (generate/validate) e não o modifica.

	Uso:
		local HellValidation = require(game.ServerScriptService.World.HellValidation)
		local resultados = HellValidation.runValidation()            -- 10 seeds padrão
		local resultados = HellValidation.runValidation({ 7, 42 })   -- seeds próprias

	O resultado da última execução também fica disponível em HellValidation.LAST_RESULTS.
]]

local HellGenerator = require(script.Parent.HellGenerator)

local HellValidation = {}

HellValidation.DEFAULT_SEEDS = { 1, 123, 4567, 891011, 121314, 151617, 181920, 212223, 242526, 272829 }

-- Campos numéricos comparados entre duas gerações da mesma seed.
local METRIC_FIELDS = { "instanceCount", "lavaRiverCount", "abyssCount", "fortressCount", "ruinCount", "caveCount" }

-- Gera o Inferno de uma seed, valida e resume as métricas em uma tabela plana.
function HellValidation.collectMetrics(seed)
	local seedValue = math.floor(tonumber(seed) or 1)
	local startedAt = os.clock()
	local ok, result = pcall(HellGenerator.generate, seedValue)
	local generationTimeMs = (os.clock() - startedAt) * 1000

	if not ok then
		return {
			seed = seedValue,
			valid = false,
			errors = { "generate falhou: " .. tostring(result) },
			instanceCount = 0,
			regionCounts = {},
			lavaRiverCount = 0,
			abyssCount = 0,
			fortressCount = 0,
			ruinCount = 0,
			caveCount = 0,
			escapeRoutes = { count = 0, guaranteedCount = 0, lengths = {} },
			generationTimeMs = generationTimeMs,
			determinism = { ok = false, diffs = { "geração falhou" } },
		}
	end

	local valid, errors = HellGenerator.validate(result)

	local regionCounts = {}
	for _, region in ipairs(result.regions or {}) do
		regionCounts[region.id] = region.cells or 0
	end

	local lengths = {}
	local guaranteedCount = 0
	for _, route in ipairs(result.routes or {}) do
		table.insert(lengths, route.length or 0)
		if route.guaranteed then
			guaranteedCount += 1
		end
	end

	return {
		seed = seedValue,
		valid = valid == true,
		errors = errors or {},
		instanceCount = result.instanceCount or 0,
		regionCounts = regionCounts,
		lavaRiverCount = result.lavaRivers and #result.lavaRivers or 0,
		abyssCount = result.abysses and #result.abysses or 0,
		fortressCount = result.fortresses and #result.fortresses or 0,
		ruinCount = result.ruins and #result.ruins or 0,
		caveCount = result.caves and #result.caves or 0,
		escapeRoutes = { count = #lengths, guaranteedCount = guaranteedCount, lengths = lengths },
		generationTimeMs = generationTimeMs,
		determinism = nil,
	}
end

-- Compara duas métricas da mesma seed; devolve a lista de diferenças encontradas.
local function compareMetrics(first, second)
	local diffs = {}
	for _, field in ipairs(METRIC_FIELDS) do
		if first[field] ~= second[field] then
			table.insert(diffs, string.format("%s %d != %d", field, first[field], second[field]))
		end
	end

	for regionId, cells in pairs(first.regionCounts) do
		if second.regionCounts[regionId] ~= cells then
			table.insert(
				diffs,
				string.format("regionCounts[%s] %d != %d", regionId, cells, second.regionCounts[regionId] or -1)
			)
		end
	end
	for regionId, cells in pairs(second.regionCounts) do
		if first.regionCounts[regionId] == nil then
			table.insert(diffs, string.format("regionCounts[%s] ausente na 1a geracao (%d)", regionId, cells))
		end
	end

	local firstRoutes = first.escapeRoutes
	local secondRoutes = second.escapeRoutes
	if firstRoutes.count ~= secondRoutes.count then
		table.insert(diffs, string.format("escapeRoutes.count %d != %d", firstRoutes.count, secondRoutes.count))
	end
	if firstRoutes.guaranteedCount ~= secondRoutes.guaranteedCount then
		table.insert(
			diffs,
			string.format(
				"escapeRoutes.guaranteedCount %d != %d",
				firstRoutes.guaranteedCount,
				secondRoutes.guaranteedCount
			)
		)
	end
	if table.concat(firstRoutes.lengths, ",") ~= table.concat(secondRoutes.lengths, ",") then
		table.insert(
			diffs,
			string.format(
				"escapeRoutes.lengths [%s] != [%s]",
				table.concat(firstRoutes.lengths, ","),
				table.concat(secondRoutes.lengths, ",")
			)
		)
	end

	table.sort(diffs)
	return diffs
end

-- Verifica o determinismo de uma seed gerando duas vezes e comparando os resultados.
-- Se firstMetrics já foi coletada, é reaproveitada como primeira geração.
function HellValidation.checkDeterminism(seed, firstMetrics)
	local first = firstMetrics or HellValidation.collectMetrics(seed)
	local second = HellValidation.collectMetrics(seed)
	local diffs = compareMetrics(first, second)
	return { ok = #diffs == 0, diffs = diffs }
end

-- Monta a tabela resumo em texto (uma linha por seed).
function HellValidation.formatSummary(results)
	local header = string.format(
		"%8s %6s %7s %5s %5s %5s %5s %5s %8s %5s %9s",
		"seed",
		"valido",
		"inst",
		"lava",
		"abis",
		"fort",
		"ruin",
		"cave",
		"rotas(g)",
		"det",
		"tempoMs"
	)
	local lines = { header, string.rep("-", #header) }
	for _, metrics in ipairs(results) do
		local determinismOk = metrics.determinism and metrics.determinism.ok
		table.insert(
			lines,
			string.format(
				"%8d %6s %7d %5d %5d %5d %5d %5d %8s %5s %9.1f",
				metrics.seed,
				metrics.valid and "SIM" or "NAO",
				metrics.instanceCount,
				metrics.lavaRiverCount,
				metrics.abyssCount,
				metrics.fortressCount,
				metrics.ruinCount,
				metrics.caveCount,
				string.format("%d(%d)", metrics.escapeRoutes.count, metrics.escapeRoutes.guaranteedCount),
				determinismOk and "ok" or "FALHA",
				metrics.generationTimeMs
			)
		)
	end
	return table.concat(lines, "\n")
end

-- Valida todas as seeds (sequencial), imprime o resumo e devolve os resultados.
function HellValidation.runValidation(seeds)
	local list = (seeds and #seeds > 0) and seeds or HellValidation.DEFAULT_SEEDS
	local results = {}

	print(string.format("HellValidation: validando %d seeds (execução sequencial)...", #list))

	for index, seed in ipairs(list) do
		local metrics = HellValidation.collectMetrics(seed)
		metrics.determinism = HellValidation.checkDeterminism(seed, metrics)
		table.insert(results, metrics)

		print(
			string.format(
				"HellValidation [%d/%d] seed %d: %s, %d instâncias, %d rios de lava, %d abismos, %d fortalezas, %d rotas, %.0f ms, determinismo %s",
				index,
				#list,
				metrics.seed,
				metrics.valid and "VÁLIDO" or "INVÁLIDO",
				metrics.instanceCount,
				metrics.lavaRiverCount,
				metrics.abyssCount,
				metrics.fortressCount,
				metrics.escapeRoutes.count,
				metrics.generationTimeMs,
				metrics.determinism.ok and "ok" or "FALHA: " .. table.concat(metrics.determinism.diffs, "; ")
			)
		)

		task.wait() -- devolve o frame ao scheduler entre gerações (cada generate é síncrono)
	end

	print("HellValidation: resumo comparativo das seeds")
	print(HellValidation.formatSummary(results))

	local failed = 0
	for _, metrics in ipairs(results) do
		local seedProblems = false
		for _, message in ipairs(metrics.errors) do
			warn(string.format("HellValidation seed %d: %s", metrics.seed, message))
			seedProblems = true
		end
		if not metrics.determinism.ok then
			for _, diff in ipairs(metrics.determinism.diffs) do
				warn(string.format("HellValidation seed %d (determinismo): %s", metrics.seed, diff))
			end
			seedProblems = true
		end
		if seedProblems then
			failed += 1
		end
	end

	if failed == 0 then
		print(string.format("HellValidation: TODAS AS %d SEEDS PASSARAM", #results))
	else
		warn(string.format("HellValidation: %d de %d seeds com problemas", failed, #results))
	end

	HellValidation.LAST_RESULTS = results
	return results
end

return HellValidation

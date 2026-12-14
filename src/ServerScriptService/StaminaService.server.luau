--[[
	StaminaService — define a stamina MÁXIMA de cada jogador e guarda para sempre.

	Regra: o primeiro login sorteia um valor entre Config.Stamina.Min e Max. Esse número vira a stamina
	máxima da CONTA e é carregado igual em todos os logins seguintes (salvo no DataStore).
	O valor da conta fica em "BaseMaxStamina". O teto efetivo, com bônus de habilidade e de run,
	fica em "MaxStamina" e é replicado para o cliente (ver StaminaController).

	Rede de segurança: se o DataStore falhar, o valor da conta continua estável porque o sorteio é
	derivado do UserId (mesmo número sempre). Quando o DataStore volta, ele é salvo de verdade.
	Com API Services desligado no Studio o jogo funciona normalmente, só não grava entre sessões.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local staminaConfig = Config.Stamina
local persistence = staminaConfig.Persistence

local store = DataStoreService:GetDataStore(persistence.DataStore, persistence.Scope)
local assigned = setmetatable({}, { __mode = "k" })

-- Tenta algumas vezes: DataStores falham de forma passageira de vez em quando.
local function retry(callback, description)
	for attempt = 1, persistence.Attempts do
		local ok, result = pcall(callback)
		if ok then
			return true, result
		end
		if attempt == persistence.Attempts then
			warn(("[Stamina] %s falhou após %d tentativas: %s"):format(description, attempt, tostring(result)))
			return false, result
		end
		task.wait(persistence.RetryDelay)
	end
	return false, nil
end

local function keyFor(player)
	return persistence.KeyPrefix .. player.UserId
end

local function isValid(value)
	return type(value) == "number" and value == value and value > 0 and value < math.huge
end

-- Aceita o formato atual { version, maxStamina } e o antigo (só o número).
local function unpackMaxStamina(data)
	if type(data) == "table" then
		return data.maxStamina
	end
	return data
end

-- Sorteio determinístico pelo UserId: o mesmo jogador sempre cai no mesmo valor.
-- Assim a stamina não muda entre logins nem quando o DataStore está indisponível.
local function rollMaxStamina(player)
	return Random.new(player.UserId):NextInteger(staminaConfig.Min, staminaConfig.Max)
end

-- Retorna (valor, respostaOk). respostaOk = false significa "não sabemos se havia algo salvo",
-- e nesse caso NÃO salvamos por cima para não apagar a stamina real do jogador.
local function loadMaxStamina(player)
	local ok, data = retry(function()
		return store:GetAsync(keyFor(player))
	end, "carregar " .. player.Name)

	if not ok then
		return nil, false
	end

	local value = unpackMaxStamina(data)
	if isValid(value) then
		return value, true
	end
	return nil, true
end

local function saveMaxStamina(player, value)
	return retry(function()
		return store:SetAsync(keyFor(player), { version = 1, maxStamina = value }, { player.UserId })
	end, "salvar " .. player.Name)
end

local function updateMaxStamina(player)
	local base = player:GetAttribute("BaseMaxStamina")
	if base then
		player:SetAttribute(
			"MaxStamina",
			base + (player:GetAttribute("SkillStaminaBonus") or 0) + (player:GetAttribute("RunStaminaBonus") or 0)
		)
	end
end

local function assignStamina(player)
	if assigned[player] then
		return
	end
	assigned[player] = true

	local savedValue, loadOk = loadMaxStamina(player)
	if player.Parent ~= Players then
		return
	end

	local maxStamina = savedValue
	local source = "salva"

	if not maxStamina then
		maxStamina = rollMaxStamina(player)
		source = "primeiro login"
		if loadOk then
			if not saveMaxStamina(player, maxStamina) then
				source = "primeiro login (não salvou)"
			end
		else
			source = "primeiro login (DataStore indisponível, valor do UserId)"
		end
	end

	if player.Parent ~= Players then
		return
	end
	player:GetAttributeChangedSignal("SkillStaminaBonus"):Connect(function()
		updateMaxStamina(player)
	end)
	player:GetAttributeChangedSignal("RunStaminaBonus"):Connect(function()
		updateMaxStamina(player)
	end)
	player:SetAttribute("BaseMaxStamina", maxStamina)
	updateMaxStamina(player)
	print(("[Stamina] %s: máxima %d (%s)"):format(player.Name, maxStamina, source))
end

Players.PlayerAdded:Connect(assignStamina)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(assignStamina, player)
end

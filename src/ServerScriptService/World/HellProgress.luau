-- Transformações puras para UpdateAsync. Nenhum efeito de jogo roda no callback.
local Config = require(script.Parent.HellConfig)

local HellProgress = {}

function HellProgress.Read(value)
	if value == nil then
		return { Version = 1, Deaths = 0, Recent = {} }
	end
	assert(type(value) == "table" and value.Version == 1, "Versão de progresso infernal desconhecida")
	assert(
		type(value.Deaths) == "number"
			and value.Deaths % 1 == 0
			and value.Deaths >= 0
			and value.Deaths < Config.DeathInterval,
		"Contador de mortes inválido"
	)
	assert(type(value.Recent) == "table", "Histórico de mortes inválido")
	assert(value.Arrival == nil or type(value.Arrival) == "string", "Chegada infernal inválida")
	return {
		Version = 1,
		Deaths = value.Deaths,
		Recent = table.clone(value.Recent),
		Arrival = value.Arrival,
	}
end

function HellProgress.Death(value, id, roll)
	local record = HellProgress.Read(value)
	if table.find(record.Recent, id) then
		return record
	end
	table.insert(record.Recent, id)
	if #record.Recent > 32 then
		table.remove(record.Recent, 1)
	end
	record.Deaths = (record.Deaths + 1) % Config.DeathInterval
	if record.Deaths == 0 and roll() < Config.ArrivalChance then
		record.Arrival = record.Arrival or id
	end
	return record
end

function HellProgress.Leave(value, arrivalId)
	local record = HellProgress.Read(value)
	if record.Arrival == arrivalId then
		record.Arrival = nil
	end
	return record
end

return HellProgress

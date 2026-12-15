-- Transformações do progresso de exploração e habilidades. Usadas também em UpdateAsync.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Skills = require(ReplicatedStorage.Shared.SkillTreeConfig)

local ProgressionRecord = {}

function ProgressionRecord.Read(value)
	if value == nil then
		return { Version = 1, Points = Skills.StartingPoints, Skills = {}, Bosses = {}, Zones = {}, RecentWaves = {} }
	end
	assert(type(value) == "table" and value.Version == 1, "Versão de progressão desconhecida")
	assert(type(value.Points) == "number" and value.Points >= 0 and value.Points % 1 == 0, "Saldo de pontos inválido")
	assert(
		type(value.Skills) == "table"
			and type(value.Bosses) == "table"
			and type(value.Zones) == "table"
			and type(value.RecentWaves) == "table",
		"Registro de progressão inválido"
	)
	return {
		Version = 1,
		Points = value.Points,
		Skills = table.clone(value.Skills),
		Bosses = table.clone(value.Bosses),
		Zones = table.clone(value.Zones),
		RecentWaves = table.clone(value.RecentWaves),
	}
end

function ProgressionRecord.Apply(record, kind, id)
	if kind == "Skill" then
		local node = Skills.GetNode(id)
		if
			not node
			or record.Skills[id]
			or (node.Requires and not record.Skills[node.Requires])
			or record.Points < node.Cost
		then
			return false
		end
		record.Skills[id] = true
		record.Points -= node.Cost
	elseif kind == "Boss" then
		if record.Bosses[id] then
			return false
		end
		record.Bosses[id] = true
		record.Points += 1
	elseif kind == "Zone" then
		if record.Zones[id] then
			return false
		end
		record.Zones[id] = true
	elseif kind == "Wave" then
		if table.find(record.RecentWaves, id) then
			return false
		end
		table.insert(record.RecentWaves, id)
		if #record.RecentWaves > 128 then
			table.remove(record.RecentWaves, 1)
		end
		record.Points += 1
	else
		error("Tipo de operação de progressão desconhecido")
	end
	return true
end

return ProgressionRecord

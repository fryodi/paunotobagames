--[[
	RollAbility — estado do rolamento: duração, direção travada, velocidade por trecho e recarga.
	A recarga só começa a contar quando o rolamento TERMINA.
]]

local RollAbility = {}
RollAbility.__index = RollAbility

function RollAbility.new(rollConfig)
	return setmetatable({
		Config = rollConfig,
		Active = false,
		Elapsed = 0,
		CooldownLeft = 0,
		Direction = Vector3.zero,
		Facing = "Down",
	}, RollAbility)
end

function RollAbility:CanStart()
	return not self.Active and self.CooldownLeft <= 0
end

function RollAbility:Start(direction, facing)
	self.Active = true
	self.Elapsed = 0
	self.Direction = direction
	self.Facing = facing
end

function RollAbility:Cancel()
	self.Active = false
	self.CooldownLeft = 0
end

-- Avança o tempo. Retorna a velocidade atual (studs/s) enquanto rola, ou nil se não está rolando.
function RollAbility:Update(dt)
	if not self.Active then
		if self.CooldownLeft > 0 then
			self.CooldownLeft = math.max(0, self.CooldownLeft - dt)
		end
		return nil
	end

	self.Elapsed += dt
	if self.Elapsed >= self.Config.Duration then
		self.Active = false
		self.CooldownLeft = self.Config.Cooldown
		return nil
	end

	for _, step in ipairs(self.Config.Speeds) do
		if self.Elapsed < step[1] then
			return step[2]
		end
	end
	return 0
end

return RollAbility

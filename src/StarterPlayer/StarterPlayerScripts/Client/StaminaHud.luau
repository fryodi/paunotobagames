-- A régua verde da arte acompanha a stamina real e marca o custo do rolamento.
local Theme = require(script.Parent.HudTheme)

local StaminaHud = {}
StaminaHud.__index = StaminaHud

function StaminaHud.new(rollCost, parent)
	local cover = Theme.cover(parent)
	local tick = Theme.block(parent, UDim2.new(0, 1, 1, 0), UDim2.new(), Theme.Gold)
	tick.Name = "RollCost"
	local label = Theme.label(parent, "Stamina", UDim2.new(1.35, 0, 1.45, 0), UDim2.new(0, 0, -0.18, 0), 16)
	label.Name = "StaminaText"
	label.TextStrokeColor3 = Theme.Ink
	label.TextStrokeTransparency = 0.2
	label.ZIndex = 3
	return setmetatable({ Cover = cover, Tick = tick, Label = label, RollCost = rollCost, Ratio = 0 }, StaminaHud)
end

function StaminaHud:Update(stamina, dt)
	if not stamina.Ready or stamina.Max <= 0 then
		return
	end
	local ratio = math.clamp(stamina.Current / stamina.Max, 0, 1)
	if ratio >= 1 then
		-- Cheia de verdade: sem suavização, para a régua encostar no fim sem faixa escura.
		self.Ratio = 1
	else
		self.Ratio += (ratio - self.Ratio) * math.min(1, dt * 18)
	end
	Theme.setCover(self.Cover, self.Ratio)
	self.Tick.Position = UDim2.fromScale(math.clamp(self.RollCost / stamina.Max, 0, 1), 0)
	self.Label.Text = string.format("Stamina  %d / %d", math.floor(stamina.Current + 0.5), stamina.Max)
	self.Label.TextColor3 = stamina.Exhausted and Color3.fromRGB(255, 158, 129) or Theme.Text
end

return StaminaHud

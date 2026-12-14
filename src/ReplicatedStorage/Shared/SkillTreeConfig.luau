--[[
	SkillTreeConfig - nos da arvore de habilidades, prerequisitos e efeitos.
	X/Y sao a posicao no painel (grade 3x3). Effect e lido pelo SkillService.
]]

local SkillTreeConfig = {}

SkillTreeConfig.StartingPoints = 3

SkillTreeConfig.Nodes = {
	-- Tier 1
	{
		Id = "Furia",
		Name = "Furia",
		Description = "+10% de dano",
		Cost = 1,
		Requires = nil,
		X = 1,
		Y = 1,
		Color = Color3.fromRGB(200, 70, 70),
		Effect = { Damage = 0.10 },
	},
	{
		Id = "Vigor",
		Name = "Vigor",
		Description = "+20 de vida maxima",
		Cost = 1,
		Requires = nil,
		X = 2,
		Y = 1,
		Color = Color3.fromRGB(110, 190, 110),
		Effect = { Health = 20 },
	},
	{
		Id = "Folego",
		Name = "Folego",
		Description = "+10 de stamina maxima",
		Cost = 1,
		Requires = nil,
		X = 3,
		Y = 1,
		Color = Color3.fromRGB(210, 190, 90),
		Effect = { Stamina = 10 },
	},
	-- Tier 2
	{
		Id = "Lamina",
		Name = "Lamina",
		Description = "+50% de dano no riposte",
		Cost = 1,
		Requires = "Furia",
		X = 1,
		Y = 2,
		Color = Color3.fromRGB(210, 110, 70),
		Effect = { Riposte = 0.5 },
	},
	{
		Id = "Guardiao",
		Name = "Guardiao",
		Description = "+0,05s de janela de parry",
		Cost = 1,
		Requires = "Vigor",
		X = 2,
		Y = 2,
		Color = Color3.fromRGB(90, 150, 210),
		Effect = { Parry = 0.05 },
	},
	{
		Id = "Reflexo",
		Name = "Reflexo",
		Description = "+0,08s de i-frames no rolamento",
		Cost = 1,
		Requires = "Folego",
		X = 3,
		Y = 2,
		Color = Color3.fromRGB(150, 130, 210),
		Effect = { Roll = 0.08 },
	},
	-- Tier 3
	{
		Id = "Mestre",
		Name = "Mestre",
		Description = "+15% de dano",
		Cost = 1,
		Requires = "Lamina",
		X = 1,
		Y = 3,
		Color = Color3.fromRGB(220, 90, 60),
		Effect = { Damage = 0.15 },
	},
	{
		Id = "Vampiro",
		Name = "Vampiro",
		Description = "Cura 3 de vida a cada acerto",
		Cost = 1,
		Requires = "Guardiao",
		X = 2,
		Y = 3,
		Color = Color3.fromRGB(160, 60, 120),
		Effect = { Lifesteal = 3 },
	},
	{
		Id = "Vitalidade",
		Name = "Vitalidade",
		Description = "+30 de vida maxima",
		Cost = 1,
		Requires = "Reflexo",
		X = 3,
		Y = 3,
		Color = Color3.fromRGB(90, 200, 140),
		Effect = { Health = 30 },
	},
}

function SkillTreeConfig.GetNode(id)
	for _, node in ipairs(SkillTreeConfig.Nodes) do
		if node.Id == id then
			return node
		end
	end
	return nil
end

return SkillTreeConfig

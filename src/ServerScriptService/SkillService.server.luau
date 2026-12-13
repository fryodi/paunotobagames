--[[
	SkillService - autoridade da arvore de habilidades.
	Valida pontos e prerequisitos, guarda o que o jogador desbloqueou em atributos e
	recalcula os bonus que o CombatServer usa (dano, parry, i-frames, vida, stamina).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SkillTreeConfig = require(ReplicatedStorage.Shared.SkillTreeConfig)
local CombatConfig = require(ReplicatedStorage.Shared.CombatConfig)

local remotes = ReplicatedStorage:WaitForChild("Combat"):WaitForChild("Remotes")
local UnlockSkill = remotes:FindFirstChild("UnlockSkill")
if not UnlockSkill then
	UnlockSkill = Instance.new("RemoteEvent")
	UnlockSkill.Name = "UnlockSkill"
	UnlockSkill.Parent = remotes
end

local function recompute(player)
	local damage, riposte, lifesteal, parry, roll, health, stamina = 1, 1, 0, 0, 0, 0, 0
	for _, node in ipairs(SkillTreeConfig.Nodes) do
		if player:GetAttribute("Skill_" .. node.Id) then
			local effect = node.Effect
			damage += effect.Damage or 0
			riposte += effect.Riposte or 0
			lifesteal += effect.Lifesteal or 0
			parry += effect.Parry or 0
			roll += effect.Roll or 0
			health += effect.Health or 0
			stamina += effect.Stamina or 0
		end
	end

	player:SetAttribute("SkillDamageMul", damage)
	player:SetAttribute("SkillRiposteMul", riposte)
	player:SetAttribute("SkillLifesteal", lifesteal)
	player:SetAttribute("SkillParryBonus", parry)
	player:SetAttribute("SkillRollBonus", roll)
	player:SetAttribute("SkillHealthBonus", health)
	player:SetAttribute("SkillStaminaBonus", stamina)

	local base = player:GetAttribute("BaseMaxStamina")
	if not base then
		base = player:GetAttribute("MaxStamina") or 100
		player:SetAttribute("BaseMaxStamina", base)
	end
	player:SetAttribute("MaxStamina", base + stamina)

	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local maxHealth = CombatConfig.Player.MaxHealth + health
		local delta = maxHealth - humanoid.MaxHealth
		humanoid.MaxHealth = maxHealth
		if delta > 0 then
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + delta)
		else
			humanoid.Health = math.min(humanoid.Health, humanoid.MaxHealth)
		end
	end
end

UnlockSkill.OnServerEvent:Connect(function(player, nodeId)
	if type(nodeId) ~= "string" then
		return
	end
	local node = SkillTreeConfig.GetNode(nodeId)
	if not node then
		return
	end
	if player:GetAttribute("Skill_" .. node.Id) then
		return
	end
	if node.Requires and not player:GetAttribute("Skill_" .. node.Requires) then
		return
	end
	local points = player:GetAttribute("SkillPoints") or 0
	if points < node.Cost then
		return
	end
	player:SetAttribute("SkillPoints", points - node.Cost)
	player:SetAttribute("Skill_" .. node.Id, true)
	recompute(player)
end)

local function onPlayer(player)
	if player:GetAttribute("SkillPoints") == nil then
		player:SetAttribute("SkillPoints", SkillTreeConfig.StartingPoints)
	end
	if player:GetAttribute("SkillDamageMul") == nil then
		recompute(player)
	end
	player.CharacterAdded:Connect(function()
		task.wait(0.3)
		recompute(player)
	end)
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayer(player)
end

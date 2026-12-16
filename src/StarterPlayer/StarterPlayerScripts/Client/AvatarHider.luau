--[[
	AvatarHider — esconde o avatar 3D padrão do Roblox (localmente).
	O Humanoid continua existindo só como "corpo físico" invisível (colisão e movimento);
	quem aparece na tela é o sprite 2D.
]]

local AvatarHider = {}

local function hide(inst)
	if inst:IsA("BasePart") then
		inst.Transparency = 1
		inst.CastShadow = false
	elseif inst:IsA("Decal") or inst:IsA("Texture") then
		inst.Transparency = 1
	elseif inst:IsA("BillboardGui") then
		inst.Enabled = false
	elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") then
		inst.Enabled = false
	elseif inst:IsA("Humanoid") then
		inst.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		inst.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
end

function AvatarHider.Hide(character)
	for _, descendant in ipairs(character:GetDescendants()) do
		hide(descendant)
	end
	-- acessórios e partes costumam chegar depois do spawn
	return character.DescendantAdded:Connect(hide)
end

return AvatarHider

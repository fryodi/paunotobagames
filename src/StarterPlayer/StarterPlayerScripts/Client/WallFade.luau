--[[
	WallFade — deixa semitransparente o que fica entre a câmera e o personagem
	(paredes, telhados, móveis), para o boneco nunca sumir atrás de um prédio.
	Só no cliente: usa LocalTransparencyModifier, então nada muda no servidor.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local WallFade = {}
WallFade.__index = WallFade

local FADE_ALPHA = 0.78 -- 0 = opaco, 1 = invisível
local FADE_SPEED = 10
local MAX_HITS = 6

function WallFade.new()
	return setmetatable({
		Player = Players.LocalPlayer,
		Parts = {}, -- [part] = alpha atual
		RayParams = RaycastParams.new(),
	}, WallFade)
end

function WallFade:Update(dt)
	local character = self.Player.Character
	local camera = Workspace.CurrentCamera
	if not character or not camera then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end

	local params = self.RayParams
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }

	local to = root.Position + Vector3.new(0, 0.5, 0)
	local origin = camera.CFrame.Position
	local seen = {}
	for _ = 1, MAX_HITS do
		local direction = to - origin
		local distance = direction.Magnitude
		if distance < 0.2 then
			break
		end
		local hit = Workspace:Raycast(origin, direction, params)
		if not hit then
			break
		end
		local part = hit.Instance
		if part:IsA("BasePart") and part.Transparency < 0.6 then
			seen[part] = true
		end
		origin = hit.Position + direction.Unit * 0.15
	end

	local targets = {}
	for part in pairs(self.Parts) do
		targets[part] = 0
	end
	for part in pairs(seen) do
		targets[part] = FADE_ALPHA
	end

	for part, target in pairs(targets) do
		local current = self.Parts[part] or 0
		current += (target - current) * math.min(1, dt * FADE_SPEED)
		if math.abs(current - target) < 0.01 then
			current = target
		end
		if part.Parent then
			part.LocalTransparencyModifier = current
		end
		if target == 0 and current <= 0.01 then
			if part.Parent then
				part.LocalTransparencyModifier = 0
			end
			self.Parts[part] = nil
		else
			self.Parts[part] = current
		end
	end
end

return WallFade

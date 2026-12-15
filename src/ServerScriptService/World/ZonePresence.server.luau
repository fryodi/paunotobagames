-- Espelho da classificação para a interface. Combate e spawn consultam ZoneService.
local Players = game:GetService("Players")
local ZoneService = require(script.Parent.ZoneService)
local ProgressionService = require(script.Parent.ProgressionService)

local function setAttribute(player, name, value)
	if player:GetAttribute(name) ~= value then
		player:SetAttribute(name, value)
	end
end

while true do
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local zone = ZoneService.GetZone(root.Position)
			local inHell = ZoneService.IsHell(root.Position)
			if zone.VolumeId and player:GetAttribute("ZoneId") ~= zone.Id then
				ProgressionService.Discover(player, zone.Id)
			end
			setAttribute(player, "ZoneId", zone.Id)
			setAttribute(player, "ZoneType", zone.Type)
			setAttribute(player, "ZoneName", zone.Name)
			setAttribute(player, "ZoneBiome", (inHell and "Hell") or zone.Biome or "")
			setAttribute(player, "InSafeZone", not zone.Policy.Hostile)
			setAttribute(player, "InHell", inHell)
		else
			setAttribute(player, "ZoneId", nil)
			setAttribute(player, "ZoneType", nil)
			setAttribute(player, "ZoneName", nil)
			setAttribute(player, "ZoneBiome", nil)
			setAttribute(player, "InSafeZone", nil)
			setAttribute(player, "InHell", false)
		end
	end
	task.wait(0.25)
end

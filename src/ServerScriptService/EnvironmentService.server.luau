--[[
	EnvironmentService - dono do estado do mundo: estacao do ano e clima.
	Os clientes so desenham (luz, chuva, neve, pocoas). Os valores ficam em atributos
	do Workspace, entao tambem da para mudar na mao pelo Explorer.
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local worldConfig = require(ReplicatedStorage.Shared.Config).World

-- O cliente calcula a hora a partir da mesma origem, inclusive ao entrar no meio do ciclo.
Workspace:SetAttribute(
	"WorldDayEpoch",
	Workspace:GetServerTimeNow() - worldConfig.StartHour / 24 * worldConfig.DayLengthSeconds
)
Lighting.ClockTime = worldConfig.StartHour
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.28
Lighting.EnvironmentSpecularScale = 0.2

local function setCityShadow(instance)
	if instance:IsA("BasePart") and instance.Anchored and instance.CanCollide and instance.Transparency == 0 then
		local size = instance.Size
		if size.Y >= 4 and math.max(size.X, size.Z) >= 4 then
			instance.CastShadow = true
		end
	end
end

local function lightCity(city)
	city.DescendantAdded:Connect(setCityShadow)
	for _, instance in ipairs(city:GetDescendants()) do
		setCityShadow(instance)
	end
end

Workspace.ChildAdded:Connect(function(child)
	if child.Name == "City" then
		lightCity(child)
	end
end)
local city = Workspace:FindFirstChild("City")
if city then
	lightCity(city)
end

local SEASONS = { "Spring", "Summer", "Autumn", "Winter" }
local WEATHERS = {
	Spring = { "Clear", "Rain", "Clear" },
	Summer = { "Clear", "Clear", "Rain" },
	Autumn = { "Clear", "Rain", "Clear" },
	Winter = { "Snow", "Clear", "Snow" },
}
local SECONDS_PER_SEASON = 300
local SECONDS_PER_WEATHER = 100

local seasonIndex = 1

local function setWeatherFor(season)
	local options = WEATHERS[season] or { "Clear" }
	Workspace:SetAttribute("Weather", options[math.random(#options)])
end

Workspace:SetAttribute("Season", SEASONS[seasonIndex])
setWeatherFor(SEASONS[seasonIndex])

task.spawn(function()
	while true do
		task.wait(SECONDS_PER_SEASON)
		seasonIndex = seasonIndex % #SEASONS + 1
		Workspace:SetAttribute("Season", SEASONS[seasonIndex])
		setWeatherFor(SEASONS[seasonIndex])
	end
end)

task.spawn(function()
	while true do
		task.wait(SECONDS_PER_WEATHER)
		local season = Workspace:GetAttribute("Season") or "Spring"
		local options = WEATHERS[season] or { "Clear" }
		local current = Workspace:GetAttribute("Weather")
		local nextWeather = current
		while nextWeather == current and #options > 1 do
			nextWeather = options[math.random(#options)]
		end
		Workspace:SetAttribute("Weather", nextWeather)
	end
end)

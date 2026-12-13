--[[
	EnvironmentService - dono do estado do mundo: estacao do ano e clima.
	Os clientes so desenham (luz, chuva, neve, pocoas). Os valores ficam em atributos
	do Workspace, entao tambem da para mudar na mao pelo Explorer.
]]

local Workspace = game:GetService("Workspace")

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

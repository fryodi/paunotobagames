--[[
	EnvironmentVisuals - desenha o clima e a luz do mundo no cliente:
	estacoes do ano (cor da luz, neblina, folhagem), chuva/neve em tela,
	pocas d'agua que acumulam com a chuva, ondulacoes dos pingos e respingo ao andar.
	O estado vem dos atributos Season/Weather do Workspace (EnvironmentService).
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local PixelCanvas = require(ReplicatedStorage.Shared.Pixel.PixelCanvas)

local EnvironmentVisuals = {}
EnvironmentVisuals.__index = EnvironmentVisuals

-- Noite soturna: quase preto com roxo.
local NIGHT_AMBIENT = Color3.fromRGB(44, 40, 58)
local NIGHT_OUTDOOR = Color3.fromRGB(56, 52, 72)
local NIGHT_TINT = Color3.fromRGB(168, 160, 196)

-- Atmosfera soturna (estilo Dark Souls): sem vida, cinza com roxo.
local SEASONS = {
	Spring = {
		Brightness = 1.35,
		Ambient = Color3.fromRGB(58, 52, 66),
		Outdoor = Color3.fromRGB(92, 86, 102),
		Tint = Color3.fromRGB(228, 220, 238),
		Saturation = -0.45,
		Contrast = 0.16,
		Haze = 2.6,
		Density = 0.44,
		AtmosphereColor = Color3.fromRGB(126, 120, 138),
		Foliage = Color3.fromRGB(56, 74, 52),
		FoliageLight = Color3.fromRGB(80, 102, 72),
	},
	Summer = {
		Brightness = 1.45,
		Ambient = Color3.fromRGB(60, 54, 68),
		Outdoor = Color3.fromRGB(96, 90, 106),
		Tint = Color3.fromRGB(232, 224, 240),
		Saturation = -0.42,
		Contrast = 0.18,
		Haze = 2.3,
		Density = 0.4,
		AtmosphereColor = Color3.fromRGB(132, 126, 144),
		Foliage = Color3.fromRGB(52, 70, 48),
		FoliageLight = Color3.fromRGB(74, 96, 66),
	},
	Autumn = {
		Brightness = 1.25,
		Ambient = Color3.fromRGB(56, 48, 62),
		Outdoor = Color3.fromRGB(88, 80, 98),
		Tint = Color3.fromRGB(226, 214, 232),
		Saturation = -0.48,
		Contrast = 0.18,
		Haze = 2.9,
		Density = 0.48,
		AtmosphereColor = Color3.fromRGB(122, 112, 134),
		Foliage = Color3.fromRGB(92, 62, 38),
		FoliageLight = Color3.fromRGB(116, 82, 50),
	},
	Winter = {
		Brightness = 1.15,
		Ambient = Color3.fromRGB(54, 50, 64),
		Outdoor = Color3.fromRGB(84, 80, 96),
		Tint = Color3.fromRGB(224, 220, 238),
		Saturation = -0.5,
		Contrast = 0.14,
		Haze = 3.2,
		Density = 0.5,
		AtmosphereColor = Color3.fromRGB(120, 116, 132),
		Foliage = Color3.fromRGB(178, 180, 190),
		FoliageLight = Color3.fromRGB(204, 206, 214),
	},
}

local WEATHERS = {
	Clear = { Dim = 0, Fog = 0, Tint = Color3.fromRGB(255, 255, 255), TintWeight = 0, Rain = 0, Snow = 0 },
	Rain = { Dim = 0.35, Fog = 3, Tint = Color3.fromRGB(150, 165, 190), TintWeight = 0.55, Rain = 1, Snow = 0 },
	Snow = { Dim = 0.22, Fog = 2.4, Tint = Color3.fromRGB(220, 232, 245), TintWeight = 0.45, Rain = 0, Snow = 1 },
}

local LEAF_COLORS = { Color3.fromRGB(52, 104, 48), Color3.fromRGB(78, 134, 62) }

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function lerpColor(a, b, t)
	return a:Lerp(b, t)
end

local ringContent
local ringUnavailable = false

local function getRingContent()
	if ringContent or ringUnavailable then
		return ringContent
	end
	local ok, content = pcall(function()
		local canvas = PixelCanvas.new(32, 32)
		for angle = 0, 359 do
			local rad = math.rad(angle)
			local x = math.floor(16 + math.cos(rad) * 13 + 0.5)
			local y = math.floor(16 + math.sin(rad) * 13 + 0.5)
			canvas:Fill(x, y, 2, 2, Color3.new(1, 1, 1), 210)
		end
		return Content.fromObject(canvas:ToEditableImage())
	end)
	if ok then
		ringContent = content
	else
		ringUnavailable = true
	end
	return ringContent
end

function EnvironmentVisuals.new()
	local self = setmetatable({
		Season = nil,
		Weather = nil,
		Puddles = {},
		Rain = {},
		Snow = {},
		Foliage = {},
		RippleTimer = 0,
		PuddleTimer = 0,
		SplashTimer = 0,
		Tint = { Color = Color3.new(1, 1, 1), Weight = 0 },
		LightState = nil,
	}, EnvironmentVisuals)

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "Weather"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 2

	local tint = Instance.new("Frame")
	tint.Size = UDim2.fromScale(1, 1)
	tint.BackgroundColor3 = Color3.fromRGB(120, 140, 170)
	tint.BackgroundTransparency = 1
	tint.BorderSizePixel = 0
	tint.Parent = gui

	local rainLayer = Instance.new("Frame")
	rainLayer.Size = UDim2.fromScale(1, 1)
	rainLayer.BackgroundTransparency = 1
	rainLayer.Visible = false
	rainLayer.Parent = gui

	local snowLayer = Instance.new("Frame")
	snowLayer.Size = UDim2.fromScale(1, 1)
	snowLayer.BackgroundTransparency = 1
	snowLayer.Visible = false
	snowLayer.Parent = gui

	gui.Parent = playerGui
	self.Gui = gui
	self.TintFrame = tint
	self.RainLayer = rainLayer
	self.SnowLayer = snowLayer

	for i = 1, 90 do
		local frame = Instance.new("Frame")
		frame.BackgroundColor3 = Color3.fromRGB(200, 220, 245)
		frame.BackgroundTransparency = 0.55
		frame.BorderSizePixel = 0
		frame.Size = UDim2.fromOffset(2, math.random(14, 30))
		frame.Parent = rainLayer
		table.insert(
			self.Rain,
			{ Frame = frame, X = math.random(), Y = math.random() * 900, Speed = 620 + math.random() * 380 }
		)
	end

	for i = 1, 55 do
		local frame = Instance.new("Frame")
		frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		frame.BackgroundTransparency = 0.35
		frame.BorderSizePixel = 0
		local size = math.random(3, 6)
		frame.Size = UDim2.fromOffset(size, size)
		frame.Parent = snowLayer
		table.insert(
			self.Snow,
			{
				Frame = frame,
				X = math.random(),
				Y = math.random() * 900,
				Speed = 40 + math.random() * 60,
				Sway = math.random() * math.pi * 2,
			}
		)
	end

	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmosphere then
		atmosphere = Instance.new("Atmosphere")
		atmosphere.Parent = Lighting
	end
	self.Atmosphere = atmosphere

	local grade = Lighting:FindFirstChild("PixelGrade")
	if not grade then
		grade = Instance.new("ColorCorrectionEffect")
		grade.Name = "PixelGrade"
		grade.Parent = Lighting
	end
	self.Grade = grade

	for _, part in ipairs(Workspace:GetDescendants()) do
		if part:IsA("BasePart") then
			for index, color in ipairs(LEAF_COLORS) do
				if part.Color == color then
					table.insert(self.Foliage, { Part = part, Variant = index })
					break
				end
			end
		end
	end

	self.LightState = {
		Brightness = Lighting.Brightness,
		Ambient = Lighting.Ambient,
		Outdoor = Lighting.OutdoorAmbient,
	}
	return self
end

function EnvironmentVisuals:_sound(asset, pitch, volume)
	local sound = Instance.new("Sound")
	sound.SoundId = asset
	sound.PlaybackSpeed = pitch
	sound.Volume = volume
	sound.Parent = SoundService
	sound:Play()
	task.delay(2, function()
		if sound.Parent then
			sound:Destroy()
		end
	end)
end

function EnvironmentVisuals:_spawnPuddle(position, radius)
	local part = Instance.new("Part")
	part.Name = "Puddle"
	part.Shape = Enum.PartType.Cylinder
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Glass
	part.Color = Color3.fromRGB(86, 104, 124)
	part.Reflectance = 0.45
	part.Transparency = 0.35
	part.Size = Vector3.new(0.06, 0.6, 0.6)
	part.CFrame = CFrame.new(position + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, 0, math.rad(90))
	part.Parent = Workspace

	local puddle = { Part = part, Target = radius }
	table.insert(self.Puddles, puddle)
	TweenService:Create(part, TweenInfo.new(12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.06, radius * 2, radius * 2),
	}):Play()
	return puddle
end

function EnvironmentVisuals:_trySpawnPuddle()
	local player = Players.LocalPlayer
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local angle = math.random() * math.pi * 2
	local distance = 8 + math.random() * 26
	local x = root.Position.X + math.cos(angle) * distance
	local z = root.Position.Z + math.sin(angle) * distance
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local hit = Workspace:Raycast(Vector3.new(x, 10, z), Vector3.new(0, -14, 0), params)
	if hit and hit.Normal.Y > 0.95 then
		-- não forma poça embaixo de telhado (interior de casas)
		local above = Workspace:Raycast(hit.Position + Vector3.new(0, 0.5, 0), Vector3.new(0, 40, 0), params)
		if not above then
			self:_spawnPuddle(hit.Position, 1.6 + math.random() * 1.8)
		end
	end
end

function EnvironmentVisuals:_spawnRipple()
	if #self.Puddles == 0 then
		return
	end
	local puddle = self.Puddles[math.random(#self.Puddles)]
	if not puddle.Part.Parent then
		return
	end
	local content = getRingContent()
	if not content then
		return
	end
	local diameter = puddle.Part.Size.Y
	local offset = Vector3.new((math.random() - 0.5) * diameter * 0.6, 0, (math.random() - 0.5) * diameter * 0.6)
	local base = puddle.Part.Position + offset

	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(0.6, 0.02, 0.6)
	part.CFrame = CFrame.new(base + Vector3.new(0, 0.02, 0))
	part.Parent = Workspace

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.AlwaysOnTop = true
	gui.Adornee = part
	gui.Parent = part

	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.ImageContent = content
	image.ImageColor3 = Color3.fromRGB(210, 225, 240)
	image.ImageTransparency = 0.25
	image.ResampleMode = Enum.ResamplerMode.Pixelated
	image.Parent = gui

	TweenService:Create(part, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(2.4, 0.02, 2.4),
	}):Play()
	TweenService:Create(image, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		ImageTransparency = 1,
	}):Play()
	task.delay(0.75, function()
		part:Destroy()
	end)
end

function EnvironmentVisuals:_footInPuddle(footPosition)
	-- altura real do chão sob o pé (pode ser calçada, igreja etc., não só y = 0)
	local character = Players.LocalPlayer.Character
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = character and { character } or {}
	local hit = Workspace:Raycast(footPosition + Vector3.new(0, 6, 0), Vector3.new(0, -12, 0), params)
	local floorY = hit and hit.Position.Y or footPosition.Y
	local foot = Vector3.new(footPosition.X, floorY, footPosition.Z)

	for _, puddle in ipairs(self.Puddles) do
		if puddle.Part.Parent then
			local delta = puddle.Part.Position - foot
			-- só conta se o pé estiver realmente dentro da poça (mesmo nível e raio)
			if math.abs(delta.Y) < 0.4 and Vector2.new(delta.X, delta.Z).Magnitude < puddle.Part.Size.Y * 0.42 then
				return true
			end
		end
	end
	return false
end

function EnvironmentVisuals:_splash(footPosition)
	self:_sound(Config.Audio.WaterAsset, 1.45, 0.16)
	for i = 1, 4 do
		local drop = Instance.new("Part")
		drop.Anchored = true
		drop.CanCollide = false
		drop.CanQuery = false
		drop.CanTouch = false
		drop.CastShadow = false
		drop.Material = Enum.Material.Neon
		drop.Color = Color3.fromRGB(190, 215, 240)
		drop.Size = Vector3.one * 0.16
		drop.Position = footPosition + Vector3.new(0, 0.1, 0)
		drop.Parent = Workspace
		local direction = Vector3.new(math.random() - 0.5, 1, math.random() - 0.5).Unit
		TweenService:Create(drop, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = drop.Position + direction * 1.4,
			Transparency = 1,
			Size = Vector3.zero,
		}):Play()
		task.delay(0.4, function()
			drop:Destroy()
		end)
	end
end

function EnvironmentVisuals:_applySeason(season)
	local settings = SEASONS[season]
	if not settings then
		return
	end
	for _, entry in ipairs(self.Foliage) do
		local part = entry.Part
		if part.Parent then
			part.Color = entry.Variant == 1 and settings.Foliage or settings.FoliageLight
		end
	end
end

function EnvironmentVisuals:Update(dt, state)
	local seasonName = Workspace:GetAttribute("Season") or "Spring"
	local weatherName = Workspace:GetAttribute("Weather") or "Clear"
	local season = SEASONS[seasonName] or SEASONS.Spring
	local weather = WEATHERS[weatherName] or WEATHERS.Clear

	if self.Season ~= seasonName then
		self.Season = seasonName
		self:_applySeason(seasonName)
	end
	if self.Weather ~= weatherName then
		self.Weather = weatherName
		self.RainLayer.Visible = weather.Rain > 0
		self.SnowLayer.Visible = weather.Snow > 0
	end

	local epoch = Workspace:GetAttribute("WorldDayEpoch")
	local worldConfig = Config.World
	local hour = worldConfig.StartHour
	if epoch then
		hour = ((Workspace:GetServerTimeNow() - epoch) * 24 / worldConfig.DayLengthSeconds) % 24
	end
	local sun = math.sin((hour - 6) * math.pi / 12)
	local daylight = math.clamp((sun + 0.12) / 0.4, 0, 1)
	daylight = daylight * daylight * (3 - 2 * daylight)
	local twilight = math.max(0, 1 - math.abs(sun) * 5)
	self.Daylight = daylight

	local s = self.LightState
	local blend = 1 - math.exp(-dt * 1.5)
	local dayOutdoor = season.Outdoor:Lerp(Color3.fromRGB(183, 130, 110), twilight * 0.45)
	s.Brightness = lerp(s.Brightness, lerp(0.65, season.Brightness, daylight) * (1 - weather.Dim), blend)
	s.Ambient = lerpColor(s.Ambient, NIGHT_AMBIENT:Lerp(season.Ambient, daylight), blend)
	s.Outdoor = lerpColor(s.Outdoor, NIGHT_OUTDOOR:Lerp(dayOutdoor, daylight), blend)

	Lighting.ClockTime = hour
	Lighting.Brightness = s.Brightness
	Lighting.Ambient = s.Ambient
	Lighting.OutdoorAmbient = s.Outdoor

	self.Atmosphere.Color = lerpColor(self.Atmosphere.Color, season.AtmosphereColor, blend)
	self.Atmosphere.Haze = lerp(self.Atmosphere.Haze, season.Haze + weather.Fog, blend)
	self.Atmosphere.Density = lerp(self.Atmosphere.Density, season.Density, blend)

	self.Grade.TintColor = lerpColor(self.Grade.TintColor, NIGHT_TINT:Lerp(season.Tint, daylight), blend)
	self.Grade.Saturation = lerp(self.Grade.Saturation, season.Saturation, blend)
	self.Grade.Contrast = lerp(self.Grade.Contrast, season.Contrast, blend)

	local viewport = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	self.Tint.Color = lerpColor(self.Tint.Color, weather.Tint, blend)
	self.Tint.Weight = lerp(self.Tint.Weight, weather.TintWeight, blend)
	self.TintFrame.BackgroundColor3 = self.Tint.Color
	self.TintFrame.BackgroundTransparency = 1 - self.Tint.Weight * 0.35

	if self.RainLayer.Visible then
		for _, drop in ipairs(self.Rain) do
			drop.Y += drop.Speed * dt
			if drop.Y > viewport.Y then
				drop.Y = -drop.Frame.AbsoluteSize.Y
				drop.X = math.random()
			end
			drop.Frame.Position = UDim2.new(drop.X, 0, 0, drop.Y)
		end
	end

	if self.SnowLayer.Visible then
		for _, flake in ipairs(self.Snow) do
			flake.Sway += dt * 1.5
			flake.Y += flake.Speed * dt
			if flake.Y > viewport.Y then
				flake.Y = -8
				flake.X = math.random()
			end
			flake.Frame.Position = UDim2.new(flake.X + math.sin(flake.Sway) * 0.02, 0, 0, flake.Y)
		end
	end

	self.PuddleTimer += dt
	if weather.Rain > 0 then
		if self.PuddleTimer > 1.1 and #self.Puddles < 16 then
			self.PuddleTimer = 0
			self:_trySpawnPuddle()
		end
		self.RippleTimer += dt
		if self.RippleTimer > 0.18 then
			self.RippleTimer = 0
			self:_spawnRipple()
		end
	else
		if self.PuddleTimer > 2 then
			self.PuddleTimer = 0
			for i = #self.Puddles, 1, -1 do
				local puddle = self.Puddles[i]
				puddle.Target -= 0.35
				if puddle.Target <= 0.4 or not puddle.Part.Parent then
					if puddle.Part.Parent then
						puddle.Part:Destroy()
					end
					table.remove(self.Puddles, i)
				else
					TweenService:Create(puddle.Part, TweenInfo.new(2), {
						Size = Vector3.new(0.06, puddle.Target * 2, puddle.Target * 2),
					}):Play()
				end
			end
		end
	end

	if state and state.Moving and state.Speed > 1 and state.FootPosition then
		self.SplashTimer += dt
		if self.SplashTimer > 0.38 and self:_footInPuddle(state.FootPosition) then
			self.SplashTimer = 0
			self:_splash(state.FootPosition)
		end
	else
		self.SplashTimer = 0
	end
end

return EnvironmentVisuals

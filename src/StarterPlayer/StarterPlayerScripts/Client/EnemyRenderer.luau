--[[
	EnemyRenderer - desenha os inimigos como sprites 2D pixel art (gerados por codigo com
	EditableImage) sempre de frente para a camera, com barra de vida, nome e aviso de ataque.
	O servidor so manda atributos (HP, State, Facing, Pattern...); o visual mora aqui.
]]

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.CombatConfig)
local SharedConfig = require(ReplicatedStorage.Shared.Config)
local PixelCanvas = require(ReplicatedStorage.Shared.Pixel.PixelCanvas)

local EnemyRenderer = {}
EnemyRenderer.__index = EnemyRenderer

local STUD = SharedConfig.StudsPerPixel
local OUTLINE = Color3.fromRGB(30, 20, 34)

local function lerpColor(a, b, t)
	return a:Lerp(b, math.clamp(t, 0, 1))
end

local function shade(color, factor)
	if factor >= 0 then
		return color:Lerp(Color3.new(1, 1, 1), factor)
	end
	return color:Lerp(Color3.new(0, 0, 0), -factor)
end

-- Elipse preenchida (coordenadas em pixels de arte).
local function ellipse(canvas, cx, cy, rx, ry, color, alpha)
	for y = -ry, ry do
		for x = -rx, rx do
			local nx, ny = x / rx, y / ry
			if nx * nx + ny * ny <= 1 then
				canvas:Set(cx + x, cy + y, color, alpha)
			end
		end
	end
end

local function buildCreature(typeName)
	local def = Config.Enemies[typeName]
	local base = def.Color
	local dark = shade(base, -0.45)
	local light = shade(base, 0.35)
	local glow = shade(base, 0.65)

	if typeName == "Grunt" then
		local canvas = PixelCanvas.new(14, 20)
		ellipse(canvas, 7, 13, 5, 7, base)
		ellipse(canvas, 7, 13, 4, 6, light, 180)
		ellipse(canvas, 7, 5, 4, 4, base)
		ellipse(canvas, 7, 5, 3, 3, light, 160)
		canvas:Set(5, 5, glow)
		canvas:Set(6, 5, Color3.new(1, 1, 1))
		canvas:Set(9, 5, glow)
		canvas:Set(8, 5, Color3.new(1, 1, 1))
		-- cauda espectral
		for i = 0, 5 do
			local alpha = 200 - i * 32
			canvas:Fill(4 + i // 2, 19, math.max(1, 6 - i), 1, base, alpha)
		end
		canvas:AddOutline(OUTLINE)
		return canvas
	elseif typeName == "Brute" then
		local canvas = PixelCanvas.new(20, 28)
		ellipse(canvas, 10, 18, 8, 9, base)
		ellipse(canvas, 10, 18, 6, 7, light, 150)
		ellipse(canvas, 10, 7, 6, 5, base)
		ellipse(canvas, 10, 7, 4, 4, light, 140)
		-- chifres
		canvas:Fill(3, 2, 2, 4, dark)
		canvas:Fill(2, 2, 1, 3, dark)
		canvas:Fill(15, 2, 2, 4, dark)
		canvas:Fill(17, 2, 1, 3, dark)
		-- olhos
		canvas:Fill(7, 7, 2, 1, Color3.fromRGB(255, 230, 90))
		canvas:Fill(11, 7, 2, 1, Color3.fromRGB(255, 230, 90))
		-- ombreiras
		ellipse(canvas, 3, 13, 2, 3, dark)
		ellipse(canvas, 17, 13, 2, 3, dark)
		canvas:AddOutline(OUTLINE)
		return canvas
	else
		-- Boss: guardiao do bosque, silhueta alta com galhada
		local canvas = PixelCanvas.new(32, 44)
		ellipse(canvas, 16, 28, 10, 14, base)
		ellipse(canvas, 16, 28, 7, 11, light, 140)
		ellipse(canvas, 16, 10, 7, 7, base)
		ellipse(canvas, 16, 10, 5, 5, light, 150)
		-- galhada
		canvas:Fill(4, 0, 2, 8, dark)
		canvas:Fill(3, 0, 5, 2, dark)
		canvas:Fill(5, 2, 2, 2, dark)
		canvas:Fill(26, 0, 2, 8, dark)
		canvas:Fill(24, 0, 5, 2, dark)
		canvas:Fill(25, 2, 2, 2, dark)
		-- olhos
		canvas:Fill(12, 9, 3, 2, Color3.fromRGB(255, 240, 120))
		canvas:Fill(18, 9, 3, 2, Color3.fromRGB(255, 240, 120))
		-- raizes
		canvas:Fill(8, 41, 3, 3, dark)
		canvas:Fill(14, 41, 4, 3, dark)
		canvas:Fill(21, 41, 3, 3, dark)
		canvas:AddOutline(OUTLINE)
		return canvas
	end
end

local ringImage

local function getRingImage()
	if not ringImage then
		local canvas = PixelCanvas.new(64, 64)
		for angle = 0, 359 do
			local rad = math.rad(angle)
			local x = math.floor(32 + math.cos(rad) * 30 + 0.5)
			local y = math.floor(32 + math.sin(rad) * 30 + 0.5)
			canvas:Fill(x - 1, y - 1, 3, 3, Color3.fromRGB(255, 70, 70), 220)
		end
		ringImage = canvas:ToEditableImage()
	end
	return ringImage
end

function EnemyRenderer.new()
	local self = setmetatable({ Entries = {}, Folder = nil }, EnemyRenderer)
	self.Folder = Workspace:FindFirstChild("Enemies")
	if not self.Folder then
		self.Folder = Instance.new("Folder")
		self.Folder.Name = "Enemies"
		self.Folder.Parent = Workspace
	end
	return self
end

function EnemyRenderer:_createEntry(enemyPart)
	local typeName = enemyPart:GetAttribute("EnemyType") or "Grunt"
	local def = Config.Enemies[typeName]
	local canvas = buildCreature(typeName)
	local widthStuds = canvas.Width * STUD
	local heightStuds = canvas.Height * STUD

	local holder = Instance.new("Part")
	holder.Name = "Sprite_" .. enemyPart.Name
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.CastShadow = false
	holder.Transparency = 1
	holder.Size = Vector3.new(widthStuds, heightStuds, 0.05)

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 16
	gui.LightInfluence = 0
	gui.Adornee = holder
	gui.Parent = holder

	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.ImageContent = Content.fromObject(canvas:ToEditableImage())
	label.Parent = gui
	holder.Parent = Workspace

	-- barra de vida + nome
	local bar = Instance.new("BillboardGui")
	bar.Name = "HealthBar"
	bar.Size = UDim2.fromOffset(90, 18)
	bar.StudsOffsetWorldSpace = Vector3.new(0, def.Height + 0.6, 0)
	bar.AlwaysOnTop = true
	bar.MaxDistance = 120
	bar.Parent = enemyPart

	local back = Instance.new("Frame")
	back.Size = UDim2.new(1, 0, 0, 7)
	back.Position = UDim2.new(0, 0, 1, -7)
	back.BackgroundColor3 = Color3.fromRGB(20, 12, 18)
	back.BorderSizePixel = 0
	back.Parent = bar

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(210, 60, 60)
	fill.BorderSizePixel = 0
	fill.Parent = back

	local name = Instance.new("TextLabel")
	name.Size = UDim2.new(1, 0, 0, 10)
	name.BackgroundTransparency = 1
	name.Font = Enum.Font.Arcade
	name.TextSize = 9
	name.TextColor3 = Color3.new(1, 1, 1)
	name.TextStrokeTransparency = 0.4
	name.Text = def.DisplayName
	name.Parent = bar

	-- anel de telegrafia no chao
	local ring = Instance.new("Part")
	ring.Name = "Telegraph"
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Transparency = 1
	ring.Size = Vector3.new(6, 0.1, 6)
	ring.Position = Vector3.new(enemyPart.Position.X, 0.1, enemyPart.Position.Z)
	local ringGui = Instance.new("SurfaceGui")
	ringGui.Face = Enum.NormalId.Top
	ringGui.AlwaysOnTop = true
	ringGui.Adornee = ring
	ringGui.Parent = ring
	local ringImageLabel = Instance.new("ImageLabel")
	ringImageLabel.BackgroundTransparency = 1
	ringImageLabel.Size = UDim2.fromScale(1, 1)
	ringImageLabel.ImageContent = Content.fromObject(getRingImage())
	ringImageLabel.ResampleMode = Enum.ResamplerMode.Pixelated
	ringImageLabel.Parent = ringGui
	ring.Parent = Workspace

	local entry = {
		Enemy = enemyPart,
		Holder = holder,
		Label = label,
		Bar = bar,
		BarFill = fill,
		Ring = ring,
		RingLabel = ringImageLabel,
		DeathTime = nil,
		Type = typeName,
	}

	local function refreshHealth()
		local hp = enemyPart:GetAttribute("HP") or 0
		local maxHp = enemyPart:GetAttribute("MaxHP") or 1
		fill.Size = UDim2.fromScale(math.clamp(hp / maxHp, 0, 1), 1)
	end
	refreshHealth()
	enemyPart:GetAttributeChangedSignal("HP"):Connect(refreshHealth)

	return entry
end

function EnemyRenderer:_destroyEntry(entry)
	if entry.Holder then
		entry.Holder:Destroy()
	end
	if entry.Ring then
		entry.Ring:Destroy()
	end
end

function EnemyRenderer:Update()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local camCFrame = camera.CFrame
	local look = camCFrame.LookVector
	local up = camCFrame.UpVector
	local now = workspace:GetServerTimeNow()

	-- remove entradas de inimigos que sumiram
	for enemyPart, entry in pairs(self.Entries) do
		if not enemyPart.Parent then
			self:_destroyEntry(entry)
			self.Entries[enemyPart] = nil
		end
	end

	for _, enemyPart in ipairs(self.Folder:GetChildren()) do
		if enemyPart:IsA("BasePart") and enemyPart:GetAttribute("EnemyType") then
			local entry = self.Entries[enemyPart]
			if not entry then
				entry = self:_createEntry(enemyPart)
				self.Entries[enemyPart] = entry
			end

			local state = enemyPart:GetAttribute("State") or "Chase"
			local def = Config.Enemies[entry.Type]
			local center = enemyPart.Position + Vector3.new(0, def.Height * 0.5, 0)
			entry.Holder.CFrame = CFrame.lookAt(center, center + look, up)

			-- cor/efeitos por estado
			local tint = Color3.new(1, 1, 1)
			local ringOn = false
			local ringScale = def.Range * 2
			if state == "Windup" then
				local pulse = 0.5 + 0.5 * math.sin(now * 18)
				tint = lerpColor(Color3.new(1, 1, 1), Color3.fromRGB(255, 90, 90), 0.45 + pulse * 0.4)
				ringOn = true
				if enemyPart:GetAttribute("Pattern") == "Slam" then
					local slam = enemyPart:GetAttribute("SlamCenter")
					if slam then
						entry.Ring.Position = Vector3.new(slam.X, 0.1, slam.Z)
					end
					ringScale = 18
				else
					entry.Ring.Position = Vector3.new(enemyPart.Position.X, 0.1, enemyPart.Position.Z)
				end
			elseif state == "Strike" then
				tint = Color3.new(1, 1, 1)
			elseif state == "Stagger" then
				tint = Color3.fromRGB(150, 190, 255)
			elseif state == "PhaseTransition" then
				tint = Color3.fromRGB(255, 220, 120)
				ringOn = true
				ringScale = 32
				entry.Ring.Position = Vector3.new(enemyPart.Position.X, 0.1, enemyPart.Position.Z)
			end

			entry.Label.ImageColor3 = tint
			local ringTransparency = ringOn and (0.25 + 0.2 * math.sin(now * 14)) or 1
			entry.Ring.Transparency = ringTransparency
			entry.Ring.Size = Vector3.new(ringScale, 0.1, ringScale)

			if state == "Dead" then
				if not entry.DeathTime then
					entry.DeathTime = now
				end
				local fade = math.clamp((now - entry.DeathTime) / 0.8, 0, 1)
				entry.Label.ImageTransparency = fade
				entry.Bar.Enabled = false
				entry.Ring.Transparency = 1
			end
		end
	end
end

function EnemyRenderer:Start()
	return RunService.RenderStepped:Connect(function()
		self:Update()
	end)
end

return EnemyRenderer

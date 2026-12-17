--[[
	HitFeedback - "juice" do combate: screen shake, flash de dano/parry, numeros de dano
	flutuantes, arco do golpe (pixel art no chao, com varredura), centelhas de impacto,
	sons de golpe/acerto/parry e onda de choque do boss. Tudo no cliente.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.CombatConfig)
local PixelCanvas = require(ReplicatedStorage.Shared.Pixel.PixelCanvas)

local HitFeedback = {}
HitFeedback.__index = HitFeedback

-- sons reais do projeto (Config.Audio): nada de asset emprestado
local arcCache = {}

-- Arco do golpe desenhado com o MESMO angulo do hitbox do servidor.
local function getArcImage(degrees)
	local key = math.floor(degrees / 10) * 10
	if not arcCache[key] then
		local canvas = PixelCanvas.new(64, 64)
		local half = key / 2
		for angle = -half, half do
			local rad = math.rad(angle)
			for thickness = 0, 3 do
				local radius = 27 - thickness
				local x = math.floor(32 + math.cos(rad) * radius + 0.5)
				local y = math.floor(32 + math.sin(rad) * radius + 0.5)
				canvas:Fill(x, y, 2, 2, Color3.new(1, 1, 1), 255 - thickness * 55)
			end
		end
		arcCache[key] = canvas:ToEditableImage()
	end
	return arcCache[key]
end

local function attackStyle(kind)
	if kind == "Heavy" then
		return {
			Range = Config.Player.Heavy.Range,
			Arc = Config.Player.Heavy.ArcDegrees,
			Color = Color3.fromRGB(255, 170, 90),
			Duration = 0.24,
			Sweep = 42,
		}
	elseif kind == "Riposte" then
		return {
			Range = Config.Player.Parry.RiposteRange,
			Arc = 120,
			Color = Color3.fromRGB(255, 220, 110),
			Duration = 0.16,
			Sweep = 30,
		}
	end
	return {
		Range = Config.Player.Light.Range,
		Arc = Config.Player.Light.ArcDegrees,
		Color = Color3.fromRGB(220, 235, 255),
		Duration = 0.16,
		Sweep = 34,
	}
end

local swordImages = {}
local dustImage = nil

function HitFeedback.new()
	local self = setmetatable({ ShakeAmount = 0, Gui = nil, DamageFlash = nil, ParryFlash = nil }, HitFeedback)

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "CombatFeedback"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 5

	local damage = Instance.new("Frame")
	damage.Size = UDim2.fromScale(1, 1)
	damage.BackgroundColor3 = Color3.fromRGB(160, 20, 30)
	damage.BackgroundTransparency = 1
	damage.BorderSizePixel = 0
	damage.Parent = gui

	local parry = Instance.new("Frame")
	parry.Size = UDim2.fromScale(1, 1)
	parry.BackgroundColor3 = Color3.fromRGB(255, 245, 200)
	parry.BackgroundTransparency = 1
	parry.BorderSizePixel = 0
	parry.Parent = gui

	gui.Parent = playerGui
	self.Gui = gui
	self.DamageFlash = damage
	self.ParryFlash = parry

	RunService:BindToRenderStep("HitShake", Enum.RenderPriority.Camera.Value + 2, function(dt)
		if self.ShakeAmount > 0.02 then
			local camera = Workspace.CurrentCamera
			if camera then
				local offset = Vector3.new((math.random() - 0.5) * 2, (math.random() - 0.5) * 2, 0) * self.ShakeAmount
				camera.CFrame = camera.CFrame * CFrame.new(offset)
			end
			self.ShakeAmount *= math.exp(-dt * 9)
		else
			self.ShakeAmount = 0
		end
	end)

	return self
end

function HitFeedback:Shake(amount)
	self.ShakeAmount = math.max(self.ShakeAmount, amount)
end

-- Hit stop: congela a animacao por alguns milissegundos no impacto.
function HitFeedback:HitStop(duration)
	self.HitStopLeft = math.max(self.HitStopLeft or 0, math.min(duration or 0.04, 0.12))
end

-- dt efetivo da animacao: quase zero enquanto o hit stop dura.
function HitFeedback:AnimationDt(dt)
	if (self.HitStopLeft or 0) > 0 then
		self.HitStopLeft = math.max(0, self.HitStopLeft - dt)
		return dt * 0.05
	end
	return dt
end

function HitFeedback:_flash(frame, color, strength)
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 1 - strength
	TweenService:Create(frame, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1,
	}):Play()
end

function HitFeedback:DamageNumber(position, amount, color)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.1
	anchor.Position = position + Vector3.new(0, 2.5, 0)
	anchor.Parent = Workspace

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(120, 40)
	billboard.AlwaysOnTop = true
	billboard.Parent = anchor

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.Arcade
	label.TextSize = 22
	label.TextColor3 = color or Color3.fromRGB(255, 235, 180)
	label.TextStrokeTransparency = 0.2
	label.Text = tostring(math.floor(amount + 0.5))
	label.Parent = billboard

	TweenService:Create(billboard, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		StudsOffsetWorldSpace = Vector3.new(0, 4, 0),
	}):Play()
	local fade = TweenService:Create(label, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	fade:Play()
	fade.Completed:Once(function()
		anchor:Destroy()
	end)
end

-- Estilhacos de impacto em pixel art.
function HitFeedback:HitSpark(position, color, count)
	count = count or 6
	for i = 1, count do
		local spark = Instance.new("Part")
		spark.Anchored = true
		spark.CanCollide = false
		spark.CanQuery = false
		spark.CanTouch = false
		spark.CastShadow = false
		spark.Material = Enum.Material.Neon
		spark.Color = color or Color3.fromRGB(255, 235, 180)
		spark.Size = Vector3.one * (0.18 + math.random() * 0.16)
		spark.Position = position
		spark.Parent = Workspace

		local direction = Vector3.new(math.random() - 0.5, math.random() * 0.8 + 0.2, math.random() - 0.5).Unit
		local target = position + direction * (1.8 + math.random() * 1.6)
		TweenService:Create(spark, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = target,
			Transparency = 1,
			Size = Vector3.zero,
		}):Play()
		task.delay(0.3, function()
			spark:Destroy()
		end)
	end
end

-- Kick de câmera no começo do golpe.
function HitFeedback:Swing(kind)
	self:Shake(kind == "Heavy" and 0.18 or 0.08)
end

-- Arco do golpe no chao, centrado na direcao do ataque e varrendo no sentido do golpe.
function HitFeedback:Slash(origin, facing, kind)
	local style = attackStyle(kind)
	local right = Vector3.new(facing.X, 0, facing.Z)
	if right.Magnitude < 0.01 then
		right = Vector3.new(0, 0, 1)
	end
	right = right.Unit

	local size = style.Range / 0.84
	local up = Vector3.new(0, 1, 0)
	local back = right:Cross(up)
	local base = CFrame.fromMatrix(origin + Vector3.new(0, 0.2, 0), right, up, back)

	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(size, 0.1, size)
	part.CFrame = base * CFrame.Angles(0, math.rad(-style.Sweep / 2), 0)

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.AlwaysOnTop = true
	gui.Adornee = part
	gui.Parent = part

	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.ImageContent = Content.fromObject(getArcImage(style.Arc))
	image.ImageColor3 = style.Color
	image.ImageTransparency = 0
	image.Parent = gui
	part.Parent = Workspace

	local sweep =
		TweenService:Create(part, TweenInfo.new(style.Duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = base * CFrame.Angles(0, math.rad(style.Sweep / 2), 0),
		})
	sweep:Play()
	TweenService:Create(image, TweenInfo.new(style.Duration * 1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		ImageTransparency = 1,
	}):Play()
	task.delay(style.Duration + 0.1, function()
		part:Destroy()
	end)
end

-- Poeira dos pés: nuvem pixel art que sobe e some.
local DUST_COLORS = {
	{ Color3.fromRGB(238, 228, 208), 210 },
	{ Color3.fromRGB(208, 198, 178), 180 },
	{ Color3.fromRGB(172, 162, 148), 140 },
}

local function makeDustImage()
	local canvas = PixelCanvas.new(12, 8)
	local art = {
		"....####....",
		"..##....##..",
		".#...##...#.",
		"#..#....#..#",
		"#.#..##..#.#",
		".#.#....#.#.",
		"..#..##..#..",
		"...######...",
	}
	for y, line in ipairs(art) do
		for x = 1, #line do
			if string.sub(line, x, x) == "#" then
				local t = (y - 1) / 7
				local color = t < 0.4 and DUST_COLORS[1] or (t < 0.75 and DUST_COLORS[2] or DUST_COLORS[3])
				canvas:Set(x - 1, y - 1, color[1], color[2])
			end
		end
	end
	return canvas:ToEditableImage()
end

-- Nuvem de poeira no chão (pés). strength ~0.6 (andar) a 1.8 (aterrissar do rolamento).
function HitFeedback:Dust(position, strength)
	if not dustImage then
		dustImage = makeDustImage()
	end
	strength = strength or 1

	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.1
	anchor.Position = position + Vector3.new((math.random() - 0.5) * 0.9, 0.15, (math.random() - 0.5) * 0.9)
	anchor.Parent = Workspace

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromScale(1.0 * strength, 0.7 * strength)
	billboard.AlwaysOnTop = false
	billboard.LightInfluence = 0
	billboard.Parent = anchor

	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.ImageContent = Content.fromObject(dustImage)
	image.ResampleMode = Enum.ResamplerMode.Pixelated
	image.ImageTransparency = 0.1
	image.ImageColor3 = Color3.fromRGB(255, 250, 240)
	image.Parent = billboard

	local duration = 0.32 + strength * 0.12
	TweenService:Create(billboard, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.fromScale(2.1 * strength, 1.4 * strength),
		StudsOffsetWorldSpace = Vector3.new(0, 0.6 * strength, 0),
	}):Play()
	TweenService:Create(image, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		ImageTransparency = 1,
	}):Play()
	task.delay(duration + 0.05, function()
		anchor:Destroy()
	end)
end

-- Estilos dos golpes de espada: arco leve, arco pesado e estocada da investida.
local SWORD_STYLES = {
	Light = {
		Radius = 26,
		Spread = 55,
		Thickness = 5,
		Width = 4.2,
		Height = 4.2,
		Sweep = 36,
		Duration = 0.22,
		Core = Color3.fromRGB(240, 250, 255),
		Edge = Color3.fromRGB(150, 200, 235),
		Tint = Color3.fromRGB(215, 238, 255),
	},
	Heavy = {
		Radius = 30,
		Spread = 82,
		Thickness = 9,
		Width = 6.2,
		Height = 6.2,
		Sweep = 52,
		Duration = 0.3,
		Core = Color3.fromRGB(255, 250, 230),
		Edge = Color3.fromRGB(255, 170, 90),
		Tint = Color3.fromRGB(255, 222, 172),
	},
	Dash = {
		Streak = true,
		Width = 5.0,
		Height = 1.8,
		Sweep = 0,
		Duration = 0.24,
		Core = Color3.fromRGB(240, 250, 255),
		Edge = Color3.fromRGB(120, 220, 255),
		Tint = Color3.fromRGB(182, 240, 255),
	},
}

local function makeSwordVfx(style)
	local size = 64
	local canvas = PixelCanvas.new(size, size)
	local cx, cy = size / 2, size / 2
	if style.Streak then
		for x = 8, 58 do
			local t = (x - 8) / 50
			local thickness = math.max(1, math.floor((1 - t) * 7 + 1))
			for k = 0, thickness - 1 do
				local y = 32 + k - math.floor(thickness / 2)
				local alpha = 255 - k * math.floor(150 / thickness)
				canvas:Set(x, y, k < 2 and style.Core or style.Edge, alpha)
			end
		end
	else
		for angle = -style.Spread, style.Spread do
			local rad = math.rad(angle)
			local taper = 1 - math.abs(angle) / style.Spread -- 1 no meio, 0 nas pontas
			local thickness = math.max(1, math.floor(style.Thickness * (0.35 + taper * 0.65)))
			for t = 0, thickness - 1 do
				local r = style.Radius - t
				local x = math.floor(cx + math.cos(rad) * r + 0.5)
				local y = math.floor(cy + math.sin(rad) * r + 0.5)
				local alpha = math.floor(255 * (1 - t / thickness) * (0.45 + taper * 0.55))
				canvas:Fill(x, y, 2, 2, t == 0 and style.Core or style.Edge, alpha)
			end
			-- faíscas nas pontas
			if math.abs(angle) > style.Spread - 2 then
				local x = math.floor(cx + math.cos(rad) * (style.Radius + 3) + 0.5)
				local y = math.floor(cy + math.sin(rad) * (style.Radius + 3) + 0.5)
				canvas:Set(x, y, style.Core, 220)
			end
		end
	end
	return canvas:ToEditableImage()
end

-- VFX do ataque de espada: arco na tela, girado para o lado que o personagem encara.
-- Como a câmera é fixa (norte para cima), a rotação é determinística: 0 = direita,
-- 90 = baixo, -90 = cima, 180 = esquerda.
-- Poeira + respingos pequenos no ponto em que o soco encostou.
function HitFeedback:ImpactDust(position)
	self:Dust(position, 1.1)
	for i = 1, 5 do
		local drop = Instance.new("Part")
		drop.Anchored = true
		drop.CanCollide = false
		drop.CanQuery = false
		drop.CanTouch = false
		drop.CastShadow = false
		drop.Color = (i % 2 == 0) and Color3.fromRGB(212, 202, 186) or Color3.fromRGB(162, 152, 138)
		drop.Size = Vector3.one * (0.10 + math.random() * 0.10)
		drop.Position = position + Vector3.new(0, 1.2, 0)
		drop.Parent = Workspace
		local direction = Vector3.new(math.random() - 0.5, math.random() * 0.8 + 0.2, math.random() - 0.5).Unit
		TweenService:Create(drop, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = drop.Position + direction * (1 + math.random()),
			Transparency = 1,
			Size = Vector3.zero,
		}):Play()
		task.delay(0.35, function()
			drop:Destroy()
		end)
	end
end

function HitFeedback:SwordSlash(origin, facing, kind)
	local style = SWORD_STYLES[kind] or SWORD_STYLES.Light
	local image = swordImages[kind]
	if not image then
		image = makeSwordVfx(style)
		swordImages[kind] = image
	end

	local flat = Vector3.new(facing.X, 0, facing.Z)
	if flat.Magnitude < 0.01 then
		flat = Vector3.new(0, 0, 1)
	end
	flat = flat.Unit
	local degrees = math.deg(math.atan2(flat.Z, flat.X))

	local function spawn(sizeMul, sweep, duration, transparency, rotationOffset)
		local anchor = Instance.new("Part")
		anchor.Name = "SwordVfxAnchor"
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.CanTouch = false
		anchor.Transparency = 1
		anchor.Size = Vector3.one * 0.1
		anchor.Position = origin + Vector3.new(0, 1.5, 0)
		anchor.Parent = Workspace

		local billboard = Instance.new("BillboardGui")
		billboard.Name = "SwordVfx"
		billboard.Size = UDim2.fromScale(style.Width * sizeMul, style.Height * sizeMul)
		billboard.AlwaysOnTop = true
		billboard.LightInfluence = 0
		billboard.Parent = anchor

		local label = Instance.new("ImageLabel")
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.5)
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.ImageContent = Content.fromObject(image)
		label.ImageColor3 = style.Tint
		label.ImageTransparency = transparency
		label.ResampleMode = Enum.ResamplerMode.Pixelated
		label.Rotation = degrees + rotationOffset
		label.Parent = billboard

		TweenService:Create(label, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			ImageTransparency = 1,
			Rotation = degrees + rotationOffset + sweep,
			Size = UDim2.fromScale(1.3, 1.3),
		}):Play()
		task.delay(duration + 0.05, function()
			anchor:Destroy()
		end)
	end

	spawn(1, style.Sweep, style.Duration, 0, 0)
	if kind == "Heavy" then
		-- segunda camada, mais larga e lenta: dá peso ao golpe pesado
		task.delay(0.05, function()
			spawn(1.55, style.Sweep * 1.5, style.Duration * 1.6, 0.45, -12)
		end)
	end
end

local ringContent
local ringUnavailable = false

function HitFeedback:GroundRing(position, color, diameter, duration)
	if ringUnavailable then
		return
	end
	if not ringContent then
		local ok, content = pcall(function()
			local ring = PixelCanvas.new(64, 64)
			for angle = 0, 359 do
				local rad = math.rad(angle)
				ring:Fill(
					math.floor(32 + math.cos(rad) * 27),
					math.floor(32 + math.sin(rad) * 27),
					3,
					3,
					Color3.new(1, 1, 1)
				)
			end
			return Content.fromObject(ring:ToEditableImage())
		end)
		if not ok then
			ringUnavailable = true
			return
		end
		ringContent = content
	end

	local params = RaycastParams.new()
	params.RespectCanCollide = true
	local characters = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(characters, player.Character)
		end
	end
	params.FilterDescendantsInstances = characters
	local hit = Workspace:Raycast(position, Vector3.new(0, -12, 0), params)
	local ground = hit and hit.Position or position

	local part = Instance.new("Part")
	part.Name = "CombatGroundRing"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(1.5, 0.03, 1.5)
	part.Position = ground + Vector3.new(0, 0.06, 0)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.Parent = part
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.ImageContent = ringContent
	image.ImageColor3 = color
	image.ResampleMode = Enum.ResamplerMode.Pixelated
	image.Parent = gui
	part.Parent = Workspace

	local info = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(part, info, { Size = Vector3.new(diameter, 0.03, diameter) }):Play()
	TweenService:Create(image, info, { ImageTransparency = 1 }):Play()
	task.delay(duration + 0.05, function()
		part:Destroy()
	end)
end

function HitFeedback:Handle(kind, data)
	data = data or {}
	local position = data.Position
	if kind == "Hit" then
		-- hit stop curto no impacto: peso sem travar a experiencia
		self:HitStop(data.Hitstop or (data.Heavy and 0.07 or 0.035))
		self:Shake(data.Heavy and 0.55 or 0.3)
		if position then
			self:HitSpark(
				position,
				data.Heavy and Color3.fromRGB(255, 170, 90) or Color3.fromRGB(255, 240, 190),
				data.Heavy and 12 or 7
			)
			self:DamageNumber(
				position,
				data.Damage or 0,
				data.Heavy and Color3.fromRGB(255, 170, 90) or Color3.fromRGB(255, 240, 190)
			)
		end
	elseif kind == "Damaged" then
		self:Shake(0.6)
		self:_flash(self.DamageFlash, Color3.fromRGB(200, 30, 40), 0.5)
		if position then
			self:DamageNumber(position, data.Damage or 0, Color3.fromRGB(255, 90, 90))
		end
	elseif kind == "GuardHit" then
		self:Shake(0.25)
		local color = Color3.fromRGB(120, 165, 255)
		self:_flash(self.DamageFlash, color, 0.2)
		if position then
			self:GroundRing(position, color, 5, 0.26)
		end
	elseif kind == "GuardBroken" then
		self:Shake(0.7)
		self:_flash(self.DamageFlash, Color3.fromRGB(200, 30, 40), 0.6)
	elseif kind == "Parried" then
		self:Shake(0.45)
		self:_flash(self.ParryFlash, Color3.fromRGB(255, 245, 200), 0.45)
		if position then
			self:HitSpark(position, Color3.fromRGB(255, 245, 200), 14)
			self:GroundRing(position, Color3.fromRGB(255, 226, 138), 7, 0.32)
			local anchor = Instance.new("Part")
			anchor.Anchored = true
			anchor.CanCollide = false
			anchor.CanQuery = false
			anchor.CanTouch = false
			anchor.Transparency = 1
			anchor.Size = Vector3.one * 0.1
			anchor.Position = position + Vector3.new(0, 3, 0)
			anchor.Parent = Workspace
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(180, 44)
			bb.AlwaysOnTop = true
			bb.Parent = anchor
			local text = Instance.new("TextLabel")
			text.BackgroundTransparency = 1
			text.Size = UDim2.fromScale(1, 1)
			text.Font = Enum.Font.Arcade
			text.TextSize = 26
			text.TextColor3 = Color3.fromRGB(255, 245, 200)
			text.TextStrokeTransparency = 0.2
			text.Text = "PARRY!"
			text.Parent = bb
			TweenService:Create(bb, TweenInfo.new(0.5), { StudsOffsetWorldSpace = Vector3.new(0, 3, 0) }):Play()
			TweenService:Create(
				text,
				TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ TextTransparency = 1, TextStrokeTransparency = 1 }
			):Play()
			task.delay(0.6, function()
				anchor:Destroy()
			end)
		end
	elseif kind == "Dodged" then
		self:_flash(self.ParryFlash, Color3.fromRGB(150, 220, 255), 0.12)
	elseif kind == "Fury" then
		if position then
			self:GroundRing(position, Color3.fromRGB(230, 90, 80), 5, 0.5)
		end
	elseif kind == "HealAura" then
		if position then
			self:GroundRing(position, Color3.fromRGB(120, 230, 140), 9, 1.0)
		end
	elseif kind == "BossPhase" then
		self:Shake(0.4)
		if position then
			self:GroundRing(position, Color3.fromRGB(214, 138, 255), 13, 0.85)
		end
	elseif kind == "Shockwave" then
		self:Shake(0.8)
		if position then
			self:GroundRing(position, Color3.fromRGB(255, 190, 100), 32, 0.6)
		end
	end
end

return HitFeedback

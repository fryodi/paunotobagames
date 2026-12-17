--[[
	HorseController - cavalo montavel do jogador local.

	Fluxo:
	  • G (Call) assobia: o cavalo aparece correndo a CallDistance studs atras do
	    jogador e para a MountRange de distancia.
	  • F (Parry) perto dele monta; montado, F desce de novo.
	  • Montado: anda no passo, galopa segurando Run (Shift / L3) e pula com
	    Jump (Espaco / X).
	  • Perto do cavalo o parry fica desligado (atributo "NearHorse") para o F de
	    parry nao disputar com o F de montar.

	O cavalo e desenhado pelo SpriteRenderer na mesma escala do personagem; o
	jogador montado continua no controle do PlayerController (que le "Mounted").
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local HorseSprites = require(Shared:WaitForChild("Pixel"):WaitForChild("HorseSprites"))
local SpriteRenderer = require(script.Parent:WaitForChild("SpriteRenderer"))
local SpriteAnimator = require(script.Parent:WaitForChild("SpriteAnimator"))

local HorseController = {}
HorseController.__index = HorseController

local FACING_VECTOR = {
	Down = Vector3.new(0, 0, 1),
	Up = Vector3.new(0, 0, -1),
	Left = Vector3.new(-1, 0, 0),
	Right = Vector3.new(1, 0, 0),
	UpRight = Vector3.new(1, 0, -1).Unit,
	UpLeft = Vector3.new(-1, 0, -1).Unit,
	DownRight = Vector3.new(1, 0, 1).Unit,
	DownLeft = Vector3.new(-1, 0, 1).Unit,
}

-- Altura da sela em px acima do chao (quadro do cavalo): usada para sentar o
-- cavaleiro em cima do corpo do cavalo.
local SADDLE_PX = 23
local RIDER_HEIGHT = SADDLE_PX * Config.StudsPerPixel

local function facingFromVector(v)
	if math.abs(v.X) > math.abs(v.Z) then
		return v.X > 0 and "Right" or "Left"
	end
	return v.Z > 0 and "Down" or "Up"
end

function HorseController.new(inputContext, player)
	local self = setmetatable({
		Config = Config,
		Player = player,
		Mounted = false,
		State = "Hidden", -- Hidden | Coming | Near | Mounted
		Position = Vector3.zero,
		Facing = "Down",
		Animator = SpriteAnimator.new(Config.Horse.Clips),
		CallAction = inputContext:WaitForChild("Call"),
		JumpAction = inputContext:WaitForChild("Jump"),
		ParryAction = inputContext:WaitForChild("Parry"),
		_callWasDown = false,
		_parryWasDown = false,
		_jumpWasDown = false,
		_jumpTime = nil,
		_hintTime = 0,
		OnMountChanged = nil,
		OnWhistle = nil,
	}, HorseController)

	self.Renderer = SpriteRenderer.new(HorseSprites.Build(), Config.Horse, Config.StudsPerPixel)
	self.Renderer.Part.Name = "HorseSprite"
	self.Renderer:SetVisible(false)
	self:_buildPrompt()
	return self
end

function HorseController:_buildPrompt()
	local gui = Instance.new("ScreenGui")
	gui.Name = "HorsePrompt"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 40
	gui.Parent = self.Player:WaitForChild("PlayerGui")
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.new(0.5, 0, 1, -48)
	label.Size = UDim2.fromOffset(280, 42)
	label.BackgroundColor3 = Color3.fromRGB(20, 21, 19)
	label.BackgroundTransparency = 0.25
	label.BorderSizePixel = 0
	label.Font = Enum.Font.GrenzeGotisch
	label.TextSize = 24
	label.TextColor3 = Color3.fromRGB(224, 190, 125)
	label.TextStrokeColor3 = Color3.fromRGB(15, 16, 15)
	label.TextStrokeTransparency = 0.2
	label.Text = ""
	label.Visible = false
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(107, 97, 76)
	stroke.Thickness = 2
	stroke.Parent = label
	self.Prompt = label
end

function HorseController:_setPrompt(text)
	if self.Prompt.Text ~= text then
		self.Prompt.Text = text
	end
	self.Prompt.Visible = text ~= ""
end

function HorseController:_whistle()
	-- nota musical subindo acima da cabeca do jogador
	local character = self.Player.Character
	local head = character and character:FindFirstChild("Head")
	if head then
		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.fromOffset(40, 40)
		billboard.StudsOffset = Vector3.new(1.2, 2.2, 0)
		billboard.AlwaysOnTop = true
		billboard.Parent = head
		local note = Instance.new("TextLabel")
		note.BackgroundTransparency = 1
		note.Size = UDim2.fromScale(1, 1)
		note.Font = Enum.Font.GrenzeGotisch
		note.TextSize = 28
		note.TextColor3 = Color3.fromRGB(243, 226, 194)
		note.TextStrokeColor3 = Color3.fromRGB(15, 16, 15)
		note.TextStrokeTransparency = 0.2
		note.Text = "♪"
		note.Parent = billboard
		game:GetService("TweenService")
			:Create(note, TweenInfo.new(0.8), { Position = UDim2.fromOffset(10, -26), TextTransparency = 1 })
			:Play()
		task.delay(0.85, function()
			billboard:Destroy()
		end)
	end
	if self.OnWhistle then
		self.OnWhistle()
	end
end

function HorseController:_call(foot, facing)
	local back = FACING_VECTOR[facing or "Down"] or FACING_VECTOR.Down
	local spawn = foot - back * self.Config.Horse.CallDistance
	self.Position = Vector3.new(spawn.X, foot.Y, spawn.Z)
	self.State = "Coming"
	self:_whistle()
end

function HorseController:_mount()
	self.Mounted = true
	self.State = "Mounted"
	if self.OnMountChanged then
		self.OnMountChanged(true)
	end
end

function HorseController:_dismount(state)
	self.Mounted = false
	self.State = "Near"
	if state then
		self.Position = state.FootPosition
	end
	if self.OnMountChanged then
		self.OnMountChanged(false)
	end
end

-- Distancia no plano entre o cavalo e os pes do jogador.
function HorseController:_distance(foot)
	local dx, dz = foot.X - self.Position.X, foot.Z - self.Position.Z
	return math.sqrt(dx * dx + dz * dz)
end

function HorseController:Update(dt, state, cameraController)
	if not state then
		return
	end
	local foot = state.FootPosition
	local distance = self:_distance(foot)
	local range = self.Config.Horse.MountRange
	-- o parry desliga perto do cavalo (o F e o mesmo botao de montar);
	-- enquanto o cavalo esta escondido ele nao bloqueia nada.
	self.Player:SetAttribute("NearHorse", self.State ~= "Hidden" and distance <= range)

	local callDown = self.CallAction:GetState() == true
	local callPressed = callDown and not self._callWasDown
	self._callWasDown = callDown
	local parryDown = self.ParryAction:GetState() == true
	local parryPressed = parryDown and not self._parryWasDown
	self._parryWasDown = parryDown

	if callPressed and not self.Mounted then
		self:_call(foot, state.Facing)
	end
	if parryPressed then
		if self.Mounted then
			self:_dismount(state)
		elseif distance <= range then
			self:_mount()
		end
	end

	if self.Mounted then
		self.Position = foot
		self.Facing = state.Facing
		local humanoid = self.Player.Character and self.Player.Character:FindFirstChildOfClass("Humanoid")
		local airborne = humanoid ~= nil and humanoid.FloorMaterial == Enum.Material.Air
		if airborne then
			self._jumpTime = (self._jumpTime or 0) + dt
		else
			self._jumpTime = nil
		end
		local animation
		if self._jumpTime then
			animation = "Jump"
		elseif state.Moving then
			animation = state.Running and "Run" or "Walk"
		else
			animation = "Idle"
		end
		local frame = self.Animator:Update(dt, animation, self._jumpTime or 0)
		self.Renderer:Render(foot, cameraController, animation, self.Facing, frame)
		self.Renderer:SetVisible(true)
		self:_setPrompt("F  DESCER")
	else
		if self.State == "Coming" then
			if distance <= range then
				self.State = "Near"
			else
				local direction = (Vector3.new(foot.X, 0, foot.Z) - Vector3.new(self.Position.X, 0, self.Position.Z)).Unit
				self.Position += direction * self.Config.Horse.RunSpeed * dt
				self.Facing = facingFromVector(direction)
				local frame = self.Animator:Update(dt, "Run", 0)
				self.Renderer:Render(self.Position, cameraController, "Run", self.Facing, frame)
			end
		end
		if self.State == "Near" then
			if distance > 10 then
				-- volta a segui-lo andando quando ele se afasta
				local direction = (Vector3.new(foot.X, 0, foot.Z) - Vector3.new(self.Position.X, 0, self.Position.Z)).Unit
				self.Position += direction * self.Config.Horse.WalkSpeed * dt
				self.Facing = facingFromVector(direction)
				local frame = self.Animator:Update(dt, "Walk", 0)
				self.Renderer:Render(self.Position, cameraController, "Walk", self.Facing, frame)
			else
				local frame = self.Animator:Update(dt, "Idle", 0)
				self.Renderer:Render(self.Position, cameraController, "Idle", self.Facing, frame)
			end
			self.Renderer:SetVisible(true)
			self:_setPrompt(distance <= range and "F  MONTAR" or "")
		elseif self.State == "Hidden" then
			self.Renderer:SetVisible(false)
			-- dica inicial do assobio por alguns segundos
			self._hintTime += dt
			self:_setPrompt(self._hintTime < 8 and "G  CHAMAR CAVALO" or "")
		elseif self.State == "Coming" then
			self:_setPrompt("")
		end
	end
end

-- Posicao dos pes para desenhar o cavaleiro sentado (ClientMain usa no render).
function HorseController:GetRiderFoot(foot, cameraController)
	return foot + cameraController.Up * RIDER_HEIGHT - cameraController.Look * 0.05
end

return HorseController

--[[
	PlayerController — lê o input (WASD / SHIFT / ESPAÇO via InputAction), move o Humanoid invisível,
	controla corrida (com stamina) e rolamento. Devolve a cada frame o estado para animar o sprite.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local AvatarHider = require(script.Parent.AvatarHider)
local RollAbility = require(script.Parent.RollAbility)

local PlayerController = {}
PlayerController.__index = PlayerController

local DEADZONE = 0.1
local AXIS_TIE = 0.05
local MIN_REAL_SPEED = 0.5 -- studs/s: abaixo disso o personagem é considerado parado (não gasta stamina)

function PlayerController.new(config, inputContext, stamina)
	local self = setmetatable({
		Player = Players.LocalPlayer,
		Config = config,
		Stamina = stamina,
		Roll = RollAbility.new(config.Roll),
		MoveAction = inputContext:WaitForChild("Move"),
		RunAction = inputContext:WaitForChild("Run"),
		RollAction = inputContext:WaitForChild("Roll"),
		JumpAction = inputContext:FindFirstChild("Jump"),
		Facing = "Down",
		Humanoid = nil,
		Root = nil,
		Mounted = false,
		_hiderConnection = nil,
		_rollWasDown = false,
		_jumpWasDown = false,
	}, PlayerController)

	self.Player.CharacterAdded:Connect(function(character)
		self:_bindCharacter(character)
	end)
	if self.Player.Character then
		self:_bindCharacter(self.Player.Character)
	end

	-- O movimento padrão do Roblox (WASD relativo à câmera) é desligado: aqui o input é nosso.
	task.spawn(function()
		local playerScripts = self.Player:WaitForChild("PlayerScripts")
		local playerModule = playerScripts:WaitForChild("PlayerModule", 10)
		if playerModule then
			local ok, controls = pcall(function()
				return require(playerModule):GetControls()
			end)
			if ok and controls then
				controls:Disable()
				-- um controle conectado pode reativar o módulo padrão e brigar com o nosso input
				UserInputService.GamepadConnected:Connect(function()
					controls:Disable()
				end)
			end
		end
	end)

	return self
end

function PlayerController:_bindCharacter(character)
	if self._hiderConnection then
		self._hiderConnection:Disconnect()
	end
	self.Humanoid = nil
	self.Root = nil
	self.Roll:Cancel()

	self._hiderConnection = AvatarHider.Hide(character)

	local humanoid = character:WaitForChild("Humanoid")
	local root = character:WaitForChild("HumanoidRootPart")

	humanoid.AutoRotate = false
	humanoid.UseJumpPower = true
	humanoid.JumpPower = self.Mounted and self.Config.Horse.JumpPower or 0
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, self.Mounted == true)
	humanoid.WalkSpeed = self.Config.Character.WalkSpeed

	self.Humanoid = humanoid
	self.Root = root
	self.Facing = "Down"

	-- distancia dos pes ao centro do HumanoidRootPart (para o sprite subir junto com pisos/predios)
	local function computeFeetOffset()
		local modelCFrame, modelSize = character:GetBoundingBox()
		self.FeetOffset = root.Position.Y - (modelCFrame.Position.Y - modelSize.Y / 2)
	end
	computeFeetOffset()
	task.delay(1, function()
		if root.Parent then
			computeFeetOffset()
		end
	end)
end

-- Chame a cada frame. Retorna nil enquanto não houver personagem vivo.
local FACING_VECTOR = {
	Down = Vector3.new(0, 0, 1),
	Up = Vector3.new(0, 0, -1),
	Left = Vector3.new(-1, 0, 0),
	Right = Vector3.new(1, 0, 0),
}

-- Trava o movimento enquanto uma interface (menu de espólio) está aberta, sem mexer na animação.
function PlayerController:SetUILock(locked)
	self.UILocked = locked == true
end

-- Montaria: no cavalo o rolamento dá lugar ao pulo e a velocidade vem do cavalo.
function PlayerController:SetMounted(mounted)
	self.Mounted = mounted == true
	self._jumpWasDown = false
	self._rollWasDown = self.RollAction:GetState() == true
	local humanoid = self.Humanoid
	if humanoid then
		if self.Mounted then
			humanoid.UseJumpPower = true
			humanoid.JumpPower = self.Config.Horse.JumpPower
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		else
			humanoid.JumpPower = 0
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
		end
	end
end

-- Pequeno dash para frente (investida com a espada), na direção que o personagem encara.
function PlayerController:PlayLunge(duration, speed)
	if self.LungeTime or self.PickupTime then
		return false
	end
	self.LungeTime = 0
	self.LungeDuration = duration or 0.22
	self.LungeSpeed = speed or 26
	self.LungeDirection = FACING_VECTOR[self.Facing] or FACING_VECTOR.Down
	return true
end

-- Trava o movimento e toca a animação de coleta. Retorna false se já estiver ocupado.
function PlayerController:PlayPickup(facing)
	if self.PickupTime then
		return false
	end
	if facing then
		self.Facing = facing
	end
	local total = 0
	for _, duration in ipairs(self.Config.Character.Clips.Pickup.Durations) do
		total += duration
	end
	self.PickupTime = 0
	self.PickupDuration = total
	return true
end

function PlayerController:Update(dt)
	local humanoid, root = self.Humanoid, self.Root
	if not humanoid or not root or not root.Parent or humanoid.Health <= 0 then
		self.Roll:Cancel()
		return nil
	end

	local characterConfig = self.Config.Character
	local groundY = self.Config.World.GroundY
	-- Altura real dos pés: a cidade tem prédios, muralhas e pisos elevados, então o
	-- GroundY fixo só vale no campo plano. Sem isso o sprite "flutua" nos andares.
	local footY = self.FeetOffset and (root.Position.Y - self.FeetOffset) or groundY
	local foot = Vector3.new(root.Position.X, footY, root.Position.Z)
	local velocity = root.AssemblyLinearVelocity
	local planarSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude

	-- Coleta: movimento travado durante a animação (o ClientMain cuida de som e do voo do ícone).
	if self.PickupTime then
		self.PickupTime += dt
		self.Roll:Cancel()
		self._rollWasDown = self.RollAction:GetState() == true
		humanoid.WalkSpeed = 0
		humanoid:Move(Vector3.zero, false)
		if self.PickupTime < self.PickupDuration then
			return {
				Moving = false,
				Running = false,
				Rolling = false,
				Speed = planarSpeed,
				Facing = self.Facing,
				Animation = "Pickup",
				AnimationTime = self.PickupTime,
				FootPosition = foot,
			}
		end
		self.PickupTime = nil
		humanoid.WalkSpeed = characterConfig.WalkSpeed
	end

	-- Investida: impulso curto para frente, ignorando o input normal.
	if self.LungeTime then
		self.LungeTime += dt
		humanoid.WalkSpeed = self.LungeSpeed
		humanoid:Move(self.LungeDirection, false)
		if self.LungeTime >= self.LungeDuration then
			self.LungeTime = nil
		end
		return {
			Moving = true,
			Running = false,
			Rolling = false,
			Lunging = true,
			Speed = self.LungeSpeed,
			Facing = self.Facing,
			Animation = "Lunge",
			AnimationTime = self.LungeTime,
			FootPosition = foot,
		}
	end

	if self.UILocked then
		self.Roll:Cancel()
		humanoid.WalkSpeed = 0
		humanoid:Move(Vector3.zero, false)
		return {
			Moving = false,
			Running = false,
			Rolling = false,
			Speed = 0,
			Facing = self.Facing,
			Animation = "Idle",
			AnimationTime = 0,
			FootPosition = foot,
		}
	end

	local move = self.MoveAction:GetState() -- Vector2: X direita(+), Y cima(+)
	local moving = move.Magnitude > DEADZONE
	local shiftHeld = self.RunAction:GetState() == true

	local rollDown = self.RollAction:GetState() == true
	local rollPressed = rollDown and not self._rollWasDown
	self._rollWasDown = rollDown

	-- Montado: sem rolamento; Espaco (teclado) e X (controle) pulam o cavalo.
	if self.Mounted then
		local jumpDown = self.JumpAction and self.JumpAction:GetState() == true
		if jumpDown and not self._jumpWasDown then
			humanoid.Jump = true
		end
		self._jumpWasDown = jumpDown
		local gallop = shiftHeld
		local speed = gallop and self.Config.Horse.RunSpeed or self.Config.Horse.WalkSpeed
		if humanoid.WalkSpeed ~= speed then
			humanoid.WalkSpeed = speed
		end
		if moving then
			local worldDirection = Vector3.new(move.X, 0, -move.Y)
			humanoid:Move(worldDirection.Unit * math.min(move.Magnitude, 1), false)
			self.Facing = self:_resolveFacing(move)
		else
			humanoid:Move(Vector3.zero, false)
		end
		return {
			Moving = moving,
			Running = gallop and moving,
			Rolling = false,
			Mounted = true,
			Speed = planarSpeed,
			Facing = self.Facing,
			Animation = "Idle",
			AnimationTime = 0,
			FootPosition = foot,
		}
	end

	local roll = self.Roll
	local rollCost = self.Config.Roll.StaminaCost

	-- Rolamento: só ao APERTAR espaço, andando, sem recarga e com stamina suficiente
	if rollPressed and moving and roll:CanStart() and self.Stamina:TrySpend(rollCost) then
		self.Facing = self:_resolveFacing(move)
		roll:Start(Vector3.new(move.X, 0, -move.Y).Unit, self.Facing)
	end

	local rollSpeed = roll:Update(dt)
	if rollSpeed ~= nil then
		self.Stamina:Update(dt, false, false, true)
		humanoid.WalkSpeed = rollSpeed
		humanoid:Move(rollSpeed > 0 and roll.Direction or Vector3.zero, false)
		return {
			Moving = true,
			Running = false,
			Rolling = true,
			Speed = planarSpeed,
			Facing = roll.Facing,
			Animation = "Roll",
			AnimationTime = roll.Elapsed,
			FootPosition = foot,
		}
	end

	-- Corrida: shift + input + deslocamento real (shift parado nunca gasta stamina)
	local running = self.Stamina:Update(dt, shiftHeld and moving, moving and planarSpeed > MIN_REAL_SPEED, false)

	local speed = (running and characterConfig.RunSpeed or characterConfig.WalkSpeed)
		* (1 + (self.Player:GetAttribute("MoveSpeedMul") or 0))
	if humanoid.WalkSpeed ~= speed then
		humanoid.WalkSpeed = speed
	end

	if moving then
		-- câmera fixa com norte para cima: "cima" da tela = -Z do mundo
		local worldDirection = Vector3.new(move.X, 0, -move.Y)
		humanoid:Move(worldDirection.Unit * math.min(move.Magnitude, 1), false)
		self.Facing = self:_resolveFacing(move)
	else
		humanoid:Move(Vector3.zero, false)
	end

	return {
		Moving = moving,
		Running = running,
		Rolling = false,
		Speed = planarSpeed,
		Facing = self.Facing,
		Animation = (not moving) and "Idle" or (running and "Run" or "Walk"),
		AnimationTime = 0,
		FootPosition = foot,
	}
end

-- Escolhe uma das 4 direções do sprite. Na diagonal mantém a direção atual se ela ainda for válida.
function PlayerController:_resolveFacing(move)
	local ax, ay = math.abs(move.X), math.abs(move.Y)
	if ax > ay + AXIS_TIE then
		return move.X > 0 and "Right" or "Left"
	elseif ay > ax + AXIS_TIE then
		return move.Y > 0 and "Up" or "Down"
	end
	local horizontal = move.X > 0 and "Right" or "Left"
	local vertical = move.Y > 0 and "Up" or "Down"
	if self.Facing == horizontal or self.Facing == vertical then
		return self.Facing
	end
	return vertical
end

return PlayerController

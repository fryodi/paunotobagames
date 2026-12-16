--[[
	PlayerController — Minecraft Dungeons Style
	
	• Movimento relativo à câmera isométrica fixa (WASD = tela)
	• Personagem Roblox R15 VISÍVEL (não escondido)
	• Personagem rotaciona para olhar na direção do movimento
	• Câmera NÃO rotaciona - fixa em isométrica 45°/45°
	• Corrida com stamina, rolamento, investida
--]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RollAbility = require(script.Parent.RollAbility)

local PlayerController = {}
PlayerController.__index = PlayerController

local DEADZONE = 0.1
local AXIS_TIE = 0.05
local MIN_REAL_SPEED = 0.5 -- studs/s

function PlayerController.new(config, inputContext, stamina, cameraController)
	local self = setmetatable({
		Player = Players.LocalPlayer,
		Config = config,
		Stamina = stamina,
		Roll = RollAbility.new(config.Roll),
		MoveAction = inputContext:WaitForChild("Move"),
		RunAction = inputContext:WaitForChild("Run"),
		RollAction = inputContext:WaitForChild("Roll"),
		CameraController = cameraController, -- Nova: referência à câmera para movimento relativo
		Humanoid = nil,
		Root = nil,
		Character = nil,
		_rollWasDown = false,
		_pickupTime = 0,
		_pickupDuration = 0,
		_lungeTime = 0,
		_lungeDuration = 0,
		_lungeSpeed = 0,
		_lungeDirection = Vector3.zero,
		_uilocked = false,
	}, PlayerController)

	self.Player.CharacterAdded:Connect(function(character)
		self:_bindCharacter(character)
	end)
	if self.Player.Character then
		self:_bindCharacter(self.Player.Character)
	end

	-- Desativar controles padrão do Roblox (movimento relativo à câmera padrão)
	task.spawn(function()
		local playerScripts = self.Player:WaitForChild("PlayerScripts")
		local playerModule = playerScripts:WaitForChild("PlayerModule", 10)
		if playerModule then
			local ok, controls = pcall(function()
				return require(playerModule):GetControls()
			end)
			if ok and controls then
				controls:Disable()
				UserInputService.GamepadConnected:Connect(function()
					controls:Disable()
				end)
			end
		end
	end)

	return self
end

-- Garantir que o personagem fica VISÍVEL (reverter AvatarHider se necessário)
local function ensureCharacterVisible(character)
	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Transparency = 0
			descendant.CastShadow = true
		elseif descendant:IsA("Decal") or descendant:IsA("Texture") then
			descendant.Transparency = 0
		elseif
			descendant:IsA("BillboardGui")
			or descendant:IsA("ParticleEmitter")
			or descendant:IsA("Trail")
			or descendant:IsA("Beam")
		then
			descendant.Enabled = true
		elseif descendant:IsA("Humanoid") then
			descendant.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
			descendant.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
		end
	end
end

function PlayerController:_bindCharacter(character)
	self.Character = character
	self.Roll:Cancel()

	-- NÃO esconder o personagem - usar modelo Roblox visível
	-- AvatarHider.Hide(character) -- REMOVIDO

	-- FORÇAR VISIBILIDADE (reverter AvatarHider se rodou antes)
	ensureCharacterVisible(character)

	local humanoid = character:WaitForChild("Humanoid")
	local root = character:WaitForChild("HumanoidRootPart")

	-- Configurações do humanoid
	humanoid.AutoRotate = false -- NÓS controlamos a rotação
	humanoid.UseJumpPower = true
	humanoid.JumpPower = 0
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	humanoid.WalkSpeed = self.Config.Character.WalkSpeed

	-- Desativar estados que interferem
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Swimming, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Freefall, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)

	self.Humanoid = humanoid
	self.Root = root
	self.Facing = "Down"

	print("[PlayerController] Personagem R15 visível vinculado")
end

-- Trava movimento para UI (loot menu, skill tree, etc)
function PlayerController:SetUILock(locked)
	self._uilocked = locked == true
end

-- Investida (dash com espada)
function PlayerController:PlayLunge(duration, speed)
	if self._lungeTime or self._pickupTime then
		return false
	end
	self._lungeTime = 0
	self._lungeDuration = duration or 0.22
	self._lungeSpeed = speed or 26
	-- Direção baseada no input atual (relativo à câmera)
	local move = self.MoveAction:GetState()
	if move.Magnitude > 0 then
		self._lungeDirection = self:_inputToWorldDirection(move).Unit
	else
		-- Fallback: direção que o personagem está olhando
		self._lungeDirection = self.Root.CFrame.LookVector
	end
	return true
end

-- Coleta de item
function PlayerController:PlayPickup(facing)
	if self._pickupTime then
		return false
	end
	if facing then
		self.Facing = facing
	end
	local total = 0
	for _, duration in ipairs(self.Config.Character.Clips.Pickup.Durations) do
		total += duration
	end
	self._pickupTime = 0
	self._pickupDuration = total
	return true
end

-- Converter input (WASD tela) para direção mundial (baseado na câmera isométrica)
function PlayerController:_inputToWorldDirection(moveVector)
	if self.CameraController then
		return self.CameraController:InputToWorldDirection(moveVector)
	end
	-- Fallback: norte da tela = -Z
	return Vector3.new(moveVector.X, 0, -moveVector.Y).Unit
end

-- Update principal - chamado a cada frame no RenderStep
function PlayerController:Update(dt)
	local humanoid, root = self.Humanoid, self.Root
	if not humanoid or not root or not root.Parent or humanoid.Health <= 0 then
		self.Roll:Cancel()
		return nil
	end

	local characterConfig = self.Config.Character
	local footY = root.Position.Y -- personagem R15, pés no chão
	local foot = Vector3.new(root.Position.X, footY, root.Position.Z)
	local velocity = root.AssemblyLinearVelocity
	local planarSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude

	-- Coleta: movimento travado durante animação
	if self._pickupTime then
		self._pickupTime += dt
		self.Roll:Cancel()
		self._rollWasDown = self.RollAction:GetState() == true
		humanoid.WalkSpeed = 0
		humanoid:Move(Vector3.zero, false)
		if self._pickupTime < self._pickupDuration then
			return {
				Moving = false,
				Running = false,
				Rolling = false,
				Speed = planarSpeed,
				Facing = self.Facing,
				Animation = "Pickup",
				AnimationTime = self._pickupTime,
				FootPosition = foot,
			}
		end
		self._pickupTime = nil
		humanoid.WalkSpeed = characterConfig.WalkSpeed
	end

	-- Investida (lunge)
	if self._lungeTime then
		self._lungeTime += dt
		humanoid.WalkSpeed = self._lungeSpeed
		humanoid:Move(self._lungeDirection, false)
		-- Rotacionar personagem para direção da investida
		self:_rotateToDirection(self._lungeDirection)
		if self._lungeTime >= self._lungeDuration then
			self._lungeTime = nil
		end
		return {
			Moving = true,
			Running = false,
			Rolling = false,
			Lunging = true,
			Speed = self._lungeSpeed,
			Facing = self.Facing,
			Animation = "Lunge",
			AnimationTime = self._lungeTime,
			FootPosition = foot,
		}
	end

	if self._uilocked then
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

	local move = self.MoveAction:GetState() -- Vector2 (X direita, Y cima na tela)
	local moving = move.Magnitude > DEADZONE
	local shiftHeld = self.RunAction:GetState() == true

	local rollDown = self.RollAction:GetState() == true
	local rollPressed = rollDown and not self._rollWasDown
	self._rollWasDown = rollDown

	local roll = self.Roll
	local rollCost = self.Config.Roll.StaminaCost

	-- Rolamento: apertar espaço + movendo + stamina
	if rollPressed and moving and roll:CanStart() and self.Stamina:TrySpend(rollCost) then
		local worldDir = self:_inputToWorldDirection(move)
		self.Facing = self:_directionToFacing(worldDir)
		roll:Start(worldDir, self.Facing)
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

	-- Corrida com stamina
	local running = self.Stamina:Update(dt, shiftHeld and moving, moving and planarSpeed > MIN_REAL_SPEED, false)

	local speed = running and characterConfig.RunSpeed or characterConfig.WalkSpeed
	if humanoid.WalkSpeed ~= speed then
		humanoid.WalkSpeed = speed
	end

	if moving then
		-- Converter input para direção mundial (relativo à câmera isométrica)
		local worldDirection = self:_inputToWorldDirection(move)
		humanoid:Move(worldDirection.Unit * math.min(move.Magnitude, 1), false)
		self.Facing = self:_directionToFacing(worldDirection)

		-- Rotacionar personagem suavemente para direção do movimento
		self:_rotateToDirection(worldDirection)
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

-- Rotacionar personagem para olhar na direção do movimento (suave)
function PlayerController:_rotateToDirection(direction)
	if direction.Magnitude < 0.01 then
		return
	end
	local root = self.Root
	if not root then
		return
	end

	-- Apenas rotação no eixo Y (horizontal)
	local targetCFrame = CFrame.lookAt(root.Position, root.Position + Vector3.new(direction.X, 0, direction.Z))
	local currentY = root.Orientation.Y
	local targetY = targetCFrame.Orientation.Y

	-- Interpolar rotação (suave)
	local lerpedY = currentY + (targetY - currentY) * 0.3
	root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, math.rad(lerpedY), 0)
end

-- Converter Vector3 mundial para direção cardinal (para sprites/animations)
function PlayerController:_directionToFacing(dir)
	local x, z = math.abs(dir.X), math.abs(dir.Z)
	if x > z + AXIS_TIE then
		return dir.X > 0 and "Right" or "Left"
	elseif z > x + AXIS_TIE then
		return dir.Z > 0 and "Down" or "Up"
	end
	-- Diagonal: manter facing atual se válido
	local horizontal = dir.X > 0 and "Right" or "Left"
	local vertical = dir.Z > 0 and "Down" or "Up"
	if self.Facing == horizontal or self.Facing == vertical then
		return self.Facing
	end
	return vertical
end

return PlayerController

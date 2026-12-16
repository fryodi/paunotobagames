--[[
	ClientMain - ponto de entrada do cliente. Minecraft Dungeons Style
	
	• Câmera isométrica fixa (45°/45°)
	• Personagem Roblox R15 VISÍVEL
	• Movimento relativo à câmera (WASD = tela)
	• Sistema de sprites REMOVIDO - usa modelo 3D
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local CombatConfig = require(Shared:WaitForChild("CombatConfig"))

local Client = script.Parent:WaitForChild("Client")
local CameraController = require(Client:WaitForChild("CameraController"))
local PlayerController = require(Client:WaitForChild("PlayerController"))
local StaminaController = require(Client:WaitForChild("StaminaController"))
local StaminaHud = require(Client:WaitForChild("StaminaHud"))
local AudioController = require(Client:WaitForChild("AudioController"))
local CombatController = require(Client:WaitForChild("CombatController"))
local CombatHud = require(Client:WaitForChild("CombatHud"))
local EnemyRenderer = require(Client:WaitForChild("EnemyRenderer"))
local HitFeedback = require(Client:WaitForChild("HitFeedback"))
local SkillTreeUI = require(Client:WaitForChild("SkillTreeUI"))
local EnvironmentVisuals = require(Client:WaitForChild("EnvironmentVisuals"))
local InventoryHud = require(Client:WaitForChild("InventoryHud"))
local LootMenu = require(Client:WaitForChild("LootMenu"))
local WallFade = require(Client:WaitForChild("WallFade"))
local WorldItems = require(Client:WaitForChild("WorldItems"))
local TarotCards = require(Client:WaitForChild("TarotCards"))
local AvatarHider = require(Client:WaitForChild("AvatarHider"))

-- Interface padrão do Roblox
for _, coreGui in ipairs({
	Enum.CoreGuiType.PlayerList,
	Enum.CoreGuiType.Health,
	Enum.CoreGuiType.Backpack,
	Enum.CoreGuiType.EmotesMenu,
}) do
	pcall(function()
		StarterGui:SetCoreGuiEnabled(coreGui, false)
	end)
end

-- Controle de navegação
pcall(function()
	GuiService.AutoSelectGuiEnabled = false
	GuiService.GuiNavigationEnabled = false
	GuiService.SelectedObject = nil
end)

local inputContext = ReplicatedStorage:WaitForChild("Input"):WaitForChild("GameplayContext")
inputContext.Enabled = true

<<<<<<< Updated upstream
=======
-- Tela inicial de personalização
local customizer = CharacterCustomizer.new(Client, inputContext)
customizer:Run()

>>>>>>> Stashed changes
local slot1Action = inputContext:WaitForChild("Slot1")
local armed = false
local slot1WasDown = false
local dustTimer = 0
local wasRolling = false
local wasPickup = false
local wasLunging = false
local hurtTime = 0
local deathTime = nil
local lastFoot = nil
local lastFacing = "Down"

-- Inicializar controladores
local cameraController = CameraController.new()
local stamina = StaminaController.new(Config, player)
local inventoryHud = InventoryHud.new(Config, player)
local lootMenu = LootMenu.new(Config, player)
local wallFade = WallFade.new()
local worldItems = WorldItems.new(Config, inputContext)
local playerController = PlayerController.new(Config, inputContext, stamina, cameraController)
local audio = AudioController.new(Config, player)
audio:Start()

<<<<<<< Updated upstream
-- Esconde o avatar 3D do Roblox (o sprite 2D é quem aparece)
local function hideAvatar(character)
	AvatarHider.Hide(character)
end
if player.Character then
	hideAvatar(player.Character)
end
player.CharacterAdded:Connect(hideAvatar)

-- Menu principal removido: inicia direto com a skin padrão.
inputContext.Enabled = true
local ProfileConfig = require(Shared:WaitForChild("ProfileConfig"))
local appearance = ProfileConfig.BuildSkin(ProfileConfig.DefaultSkin)

local spriteRenderer, animator, grassImage
local built = pcall(function()
	grassImage = WorldVisuals.Apply(Config)
	local sheet = CharacterSprites.Build(appearance and appearance.Palette, appearance and appearance.Look)
	spriteRenderer = SpriteRenderer.new(sheet, Config.Character, Config.StudsPerPixel)
	animator = SpriteAnimator.new(Config.Character.Clips)
end)
if not built then
	spriteRenderer, animator = nil, nil
	showSetupNotice()
end

-- Combate ------------------------------------------------------------------
=======
-- Combate
>>>>>>> Stashed changes
local combat = CombatController.new(CombatConfig, inputContext, stamina)
local combatHud = CombatHud.new()
local staminaHud = StaminaHud.new(Config.Roll.StaminaCost, combatHud.StaminaMount)
local hitFeedback = HitFeedback.new()
local enemyRenderer = EnemyRenderer.new()
enemyRenderer:Start()
local skillTree = SkillTreeUI.new(inputContext)
skillTree:BindInputs()
inventoryHud:BindSkills(function()
	skillTree:Toggle()
end)
local environment = EnvironmentVisuals.new()

local remotes = ReplicatedStorage:WaitForChild("Combat"):WaitForChild("Remotes")
local tarotCards = TarotCards.new(remotes:WaitForChild("TarotChoice"), audio)
remotes.Feedback.OnClientEvent:Connect(function(kind, data)
	hitFeedback:Handle(kind, data)
	if kind == "Damaged" or kind == "GuardBroken" then
		hurtTime = 0.42
	end
	if kind == "Hit" and not armed then
		audio:PlayPunchHit()
		if data and data.Position then
			hitFeedback:ImpactDust(data.Position)
		end
	else
		audio:PlayCombatCue(kind, data and data.Heavy)
	end
	if kind == "Parried" then
		combatHud:ShowBanner("PARRY!", 1)
	elseif kind == "GuardBroken" then
		combatHud:ShowBanner("GUARDA QUEBRADA", 1.2)
	elseif kind == "Fury" then
		combatHud:ShowBanner("FÚRIA!", 1.2)
	elseif kind == "FuryEnded" then
		stamina.Current = math.max(0, stamina.Current - ((data and data.StaminaLoss) or 0))
		combatHud:ShowBanner("FÚRIA ESGOTADA", 1.2)
	elseif kind == "HealAura" then
		combatHud:ShowBanner("AURA VITAL", 1.2)
	end
end)
remotes.RunState.OnClientEvent:Connect(function(kind, data)
	combatHud:HandleRunState(kind, data)
	if kind == "TarotOpen" then
		tarotCards:Show(data)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			hitFeedback:GroundRing(root.Position, Color3.fromRGB(226, 192, 126), 12, 0.9)
		end
	elseif kind == "TarotResolved" then
		tarotCards:Resolve(data)
	elseif kind == "BossPhase" or kind == "Shockwave" then
		hitFeedback:Handle(kind, data)
		audio:PlayCombatCue(kind)
	end
end)

-- Confirmação de coleta
ReplicatedStorage:WaitForChild("Items"):WaitForChild("Remotes").Pickup.OnClientEvent:Connect(function(kind, key)
	if kind ~= "Picked" then
		return
	end
	local def = Config.Items.Defs[key]
	if def then
		combatHud:ShowBanner(def.Name, 1.6)
	end
end)

combat.OnAttack = function(kind)
	if armed then
		audio:PlaySwordSwing(kind)
	else
		audio:PlayPunchSwing()
	end
end

combat.OnAttackActive = function(kind, state)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		local facing = combat:GetFacingVector(state)
		local origin = Vector3.new(root.Position.X, 0, root.Position.Z)
		if armed then
			hitFeedback:SwordSlash(origin, facing, kind)
			if kind == "Heavy" then
				audio:PlaySwordRelease()
			end
		end
	end
end

combat.OnParry = function() end

combat.OnDash = function()
	playerController:PlayLunge(CombatConfig.Player.Dash.LungeDuration, CombatConfig.Player.Dash.LungeSpeed)
end

-- Mirror stamina para servidor
local staminaMirrorTimer = 0

-- Coleta de item
local function startPickup(part)
	local key = part:GetAttribute("ItemKey")
	local def = key and Config.Items.Defs[key]
	if not def then
		return
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local facing
	if root then
		local delta = part.Position - root.Position
		if math.abs(delta.X) > math.abs(delta.Z) then
			facing = delta.X > 0 and "Right" or "Left"
		else
			facing = delta.Z > 0 and "Down" or "Up"
		end
	end

	if not playerController:PlayPickup(facing) then
		return
	end

	audio:PlayPickupSparkle()

	local camera = workspace.CurrentCamera
	local fromScreen
	if camera then
		local point = camera:WorldToViewportPoint(part.Position + Vector3.new(0, 1.8, 0))
		fromScreen = Vector2.new(point.X, point.Y)
	end

	task.delay(0.28, function()
		worldItems:Hide(part, 2.5)
		worldItems:FirePickup(part)
		audio:PlayFlyWhoosh()
		inventoryHud:PlayFly(key, fromScreen, function()
			audio:PlayItemReceived()
		end)
	end)

	task.delay(0.46, function()
		audio:PlayAchievement()
	end)
end

worldItems.OnSearch = function(part)
	local key = part:GetAttribute("ItemKey")
	local contents = {}
	if key then
		contents[1] = key
	end

	playerController:SetUILock(true)
	inputContext.Enabled = false
	lootMenu:Open(contents, function(chosen)
		inputContext.Enabled = true
		playerController:SetUILock(false)
		worldItems:Release()
		if chosen then
			startPickup(part)
		end
	end)
end

worldItems.OnHoldChanged = function(holding)
	if holding then
		audio:StartSearch()
	else
		audio:StopSearch()
	end
end

-- Loop principal de renderização
RunService:BindToRenderStep("PixelGameStep", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local state = playerController:Update(dt)

	-- Dano
	if hurtTime > 0 then
		hurtTime = math.max(0, hurtTime - dt)
	end
	if state then
		lastFoot = state.FootPosition
		lastFacing = state.Facing
		deathTime = nil
	else
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health <= 0 and lastFoot then
			deathTime = (deathTime or 0) + dt
			state = {
				Moving = false,
				Running = false,
				Rolling = false,
				Speed = 0,
				Facing = lastFacing,
				Animation = "Death",
				AnimationTime = deathTime,
				FootPosition = lastFoot,
				Dead = true,
			}
		end
	end

	-- Slot 1: sacar/guardar espada
	local slot1Down = slot1Action:GetState() == true
	if slot1Down and not slot1WasDown and not combat:IsBusy() and not (state and state.Animation == "Pickup") then
		local inventory = player:FindFirstChild("Inventory")
		local hasSword = false
		if inventory then
			for _, value in ipairs(inventory:GetChildren()) do
				if value:IsA("StringValue") and value.Value == "StarterSword" then
					hasSword = true
				end
			end
		end
		if hasSword then
			armed = not armed
			inventoryHud:SetEquipped(1, armed)
			combat:SetArmed(armed)
			audio:PlaySwordDraw()
		end
	end
	slot1WasDown = slot1Down

	-- Mirror stamina
	staminaMirrorTimer += dt
	if staminaMirrorTimer >= 0.1 then
		staminaMirrorTimer = 0
		player:SetAttribute("Stamina", math.floor(stamina.Current))
	end

	local combatState = combat:Update(dt, state)
	environment:Update(dt, state)
	local bossActive = combatHud:Update(dt, stamina, combatState)
	staminaHud:Update(stamina, dt)
	tarotCards:Update(dt)
	worldItems:Update(dt)
	audio:Update(dt, state, stamina, environment.Daylight, environment.Weather, bossActive)

	if not state then
		return
	end

	-- Poeira dos pés
	local dustRate = nil
	if state.Rolling then
		dustRate = 0.10
	elseif state.Lunging then
		dustRate = 0.05
	elseif state.Moving and state.Speed > 1.5 then
		dustRate = state.Running and 0.11 or 0.17
	end
	if dustRate then
		dustTimer -= dt
		if dustTimer <= 0 then
			dustTimer = dustRate
			hitFeedback:Dust(state.FootPosition, state.Rolling and 1.3 or (state.Running and 1 or 0.6))
		end
	else
		dustTimer = 0
	end
	if state.Rolling and not wasRolling then
		hitFeedback:Dust(state.FootPosition, 1.5)
	elseif wasRolling and not state.Rolling then
		hitFeedback:Dust(state.FootPosition, 1.8)
	end
	if wasPickup and state.Animation ~= "Pickup" then
		hitFeedback:Dust(state.FootPosition, 1.2)
	end
	if state.Lunging and not wasLunging then
		hitFeedback:Dust(state.FootPosition, 1.5)
	end
	wasRolling = state.Rolling
	wasPickup = state.Animation == "Pickup"
	wasLunging = state.Lunging

	wallFade:Update(dt)

	-- Zoom dinâmico
	local zoomTarget = 1
	if combatState.Phase ~= "Idle" then
		zoomTarget = 0.82
	end
	if combatState.ParryCooldown > 0.45 then
		zoomTarget = 0.72
	elseif state.Rolling then
		zoomTarget = 0.86
	end
	cameraController:UpdateZoom(zoomTarget, dt)

	-- Seguir personagem (HumanoidRootPart)
	local foot = state.FootPosition
	cameraController:Follow(foot)
end)

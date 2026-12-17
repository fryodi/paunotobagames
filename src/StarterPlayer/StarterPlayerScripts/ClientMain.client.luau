--[[
	ClientMain - ponto de entrada do cliente. So liga os modulos e roda o loop de render.

	Estrutura:
	  ServerScriptService/StaminaService  sorteia a stamina maxima de cada jogador
	  ServerScriptService/CombatServer    combate autoritativo, ondas, recompensas e boss
	  ReplicatedStorage/Shared            Config + CombatConfig + geradores de pixel art
	  ReplicatedStorage/Input             InputContext (WASD / SHIFT / ESPACO / E / J K F Q)
	  StarterPlayerScripts/Client         WorldVisuals, AvatarHider, StaminaController, StaminaHud, RollAbility,
	                                      PlayerController, CameraController, SpriteAnimator, SpriteRenderer,
	                                      AudioController, CombatController, CombatHud, EnemyRenderer, HitFeedback,
	                                      InventoryHud, WorldItems
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local CombatConfig = require(Shared:WaitForChild("CombatConfig"))
local CharacterAppearance = require(Shared:WaitForChild("CharacterAppearance"))
local CharacterAnimationConfig = require(Shared:WaitForChild("CharacterAnimationConfig"))

local Client = script.Parent:WaitForChild("Client")
local WorldVisuals = require(Client:WaitForChild("WorldVisuals"))
local CameraController = require(Client:WaitForChild("CameraController"))
local PlayerController = require(Client:WaitForChild("PlayerController"))
local StaminaController = require(Client:WaitForChild("StaminaController"))
local StaminaHud = require(Client:WaitForChild("StaminaHud"))
local AudioController = require(Client:WaitForChild("AudioController"))
local SpriteAnimator = require(Client:WaitForChild("SpriteAnimator"))
local SpriteRenderer = require(Client:WaitForChild("SpriteRenderer"))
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
local MainMenu = require(Client:WaitForChild("MainMenu"))
local HorseController = require(Client:WaitForChild("HorseController"))
local TarotCards = require(Client:WaitForChild("TarotCards"))
local AvatarHider = require(Client:WaitForChild("AvatarHider"))

-- Interface padrao do Roblox atrapalha a identidade visual (lista de jogadores, vida, mochila)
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

-- Controle: sem auto-seleção de GUI no gameplay (senão o gamepad rouba o foco do teclado).
-- A navegação por controle é ligada de novo só quando a árvore de skills abre.
pcall(function()
	GuiService.AutoSelectGuiEnabled = false
	GuiService.GuiNavigationEnabled = false
	GuiService.SelectedObject = nil
end)

-- Toda a pixel art e gerada por codigo com EditableImage, que precisa estar liberada na experiencia.
local function showSetupNotice()
	warn("[PixelGame] EditableImage bloqueada. Ative: Home > Game Settings > Security > 'Allow Mesh / Image APIs'.")
	local gui = Instance.new("ScreenGui")
	gui.Name = "SetupNotice"
	gui.ResetOnSpawn = false
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.fromScale(0.5, 0.04)
	label.Size = UDim2.fromOffset(620, 64)
	label.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	label.BackgroundTransparency = 0.2
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextWrapped = true
	label.TextSize = 18
	label.Font = Enum.Font.GothamMedium
	label.Text =
		"A arte pixel e gerada por codigo e precisa da API de imagens.\nAtive: Game Settings > Security > Allow Mesh / Image APIs"
	label.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
end

local inputContext = ReplicatedStorage:WaitForChild("Input"):WaitForChild("GameplayContext")
inputContext.Enabled = true

local slot1Action = inputContext:WaitForChild("Slot1")
local armed = false -- espada na mão (botão 1)
local slot1WasDown = false
local attackElapsed = 0
local dustTimer = 0
local wasRolling = false
local wasPickup = false
local wasLunging = false
local hurtTime = 0 -- tempo restante da animação de dano
local deathTime = nil -- tempo desde a morte (animação Death)
local wasDead = false -- estava morto no quadro anterior?
local getUpTime = 0 -- tempo restante da animação de levantar depois do respawn
local lastFoot = nil -- última posição dos pés antes de morrer
local lastFacing = "Down"

local cameraController = CameraController.new(Config.Camera, Config.StudsPerPixel)
local stamina = StaminaController.new(Config, player)
local inventoryHud = InventoryHud.new(Config, player)
local lootMenu = LootMenu.new(Config, player)
local wallFade = WallFade.new()
local worldItems = WorldItems.new(Config, inputContext)
local playerController = PlayerController.new(Config, inputContext, stamina)
local audio = AudioController.new(Config, player)
audio:Start()

-- Esconde o avatar 3D do Roblox (o sprite 2D é quem aparece)
local function hideAvatar(character)
	AvatarHider.Hide(character)
end
if player.Character then
	hideAvatar(player.Character)
end
player.CharacterAdded:Connect(hideAvatar)

-- Enquanto o menu esta aberto o personagem fica fora do mapa (sem corpo no mundo,
-- sem fisica nem acoes). Ao apertar "Jogar" ele volta ao mesmo lugar.
local parkedCharacter = nil
local parkedCFrame = nil
local menuOpen = true
local function parkCharacter(character)
	if not menuOpen or not character then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root then
		parkedCFrame = root.CFrame
	end
	parkedCharacter = character
	if character.Parent ~= nil then
		character.Parent = nil
	end
end
local function unparkCharacter()
	menuOpen = false
	local character = parkedCharacter
	parkedCharacter = nil
	if not character then
		return
	end
	if character.Parent == nil then
		character.Parent = workspace
		local root = character:FindFirstChild("HumanoidRootPart")
		if root and parkedCFrame then
			root.CFrame = parkedCFrame
		end
	end
	parkedCFrame = nil
	hideAvatar(character)
end
parkCharacter(player.Character)
player.CharacterAdded:Connect(parkCharacter)

-- Menu principal: a tela de personalizacao antiga foi removida. O jogo so comeca
-- quando o jogador aperta "Jogar" no menu (Run() devolve a skin escolhida).
inputContext.Enabled = false
local mainMenu = MainMenu.new(Config, audio)
local appearance = mainMenu:Run()
unparkCharacter()
inputContext.Enabled = true

local spriteRenderer, animator, combatHud
-- Texturas do mundo em segundo plano: se uma parte do mapa foi apagada ou trocada,
-- o cliente continua e a camera segue o jogador normalmente.
task.spawn(function()
	local ok, erro = pcall(WorldVisuals.Apply, Config)
	if not ok then
		warn("Falha ao aplicar visuais do mundo: " .. tostring(erro))
	end
end)

-- Aparencia do protagonista: a sheet vem do catalogo CharacterAppearance, que
-- permite trocar o visual em jogo sem tocar no personagem fisico.
local appearanceName = "Default"
local appearanceParams = appearance
local appearanceBuilds = 0
local function rebuildSprite()
	local sheet = CharacterAppearance.Build(
		appearanceName,
		appearanceParams and appearanceParams.Palette,
		appearanceParams and appearanceParams.Look
	)
	if not sheet then
		return
	end
	if spriteRenderer then
		spriteRenderer:SetSheet(sheet)
	else
		spriteRenderer = SpriteRenderer.new(sheet, Config.Character, Config.StudsPerPixel)
	end
	if combatHud then
		combatHud:SetPortrait(sheet, Config.Character)
	end
	-- contador de reconstrucoes (debug de troca de aparencia)
	appearanceBuilds += 1
	player:SetAttribute("SpriteSheetVersion", appearanceBuilds)
end
local built = pcall(rebuildSprite)
if built then
	animator = SpriteAnimator.new(Config.Character.Clips, CharacterAnimationConfig.Rules)
	CharacterAppearance.Changed.Event:Connect(function(name, palette, look)
		appearanceName = name
		appearanceParams = { Palette = palette, Look = look }
		local ok, err = pcall(rebuildSprite)
		if not ok then
			warn("[PixelGame] Falha ao trocar a aparencia: " .. tostring(err))
		end
	end)
	-- Atalho de desenvolvimento: P reconstroi a aparencia atual (para testar skins novas).
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		if input.KeyCode == Enum.KeyCode.P and appearanceParams then
			CharacterAppearance.Swap(CharacterAppearance.Current, appearanceParams.Palette, appearanceParams.Look)
		end
	end)
else
	spriteRenderer, animator = nil, nil
	showSetupNotice()
end

-- Cavalo: G assobia e ele vem correndo; F monta/desce; montado usa Shift/L3 para
-- galopar e Espaco/X para pular.
local horse = HorseController.new(inputContext, player)
horse.OnMountChanged = function(mounted)
	playerController:SetMounted(mounted)
end
horse.OnWhistle = function()
	audio:PlayFlyWhoosh()
end

-- Combate ------------------------------------------------------------------
local combat = CombatController.new(CombatConfig, inputContext, stamina)
combatHud = CombatHud.new()
if spriteRenderer then
	combatHud:SetPortrait(spriteRenderer.Sheet, Config.Character)
end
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
	if kind == "StaminaGain" and data and data.Amount then
		-- carta "Folego na Lamina": devolve stamina a cada acerto
		stamina.Current = math.min(stamina.Max, stamina.Current + data.Amount)
	end
	if kind == "Hit" and not armed then
		-- soco: som de mão + poeira no ponto do impacto (só quando acerta)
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
		-- A stamina vive no cliente; o servidor manda o desconto da fúria.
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

-- Confirmação de coleta vinda do servidor: mostra o nome do item.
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
	-- Cada golpe do combo e cada soltura começam no primeiro quadro.
	attackElapsed = 0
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
				audio:PlaySwordRelease() -- whoosh da soltura, junto com o vfx
			end
		end
		-- sem espada: nenhum vfx no ar; a poeira só sai quando o soco acerta (evento Hit)
	end
end

combat.OnParry = function()
	-- o flash de sucesso vem do servidor quando um ataque e realmente aparado
end

-- Investida: botão direito correndo com a espada = dash curto + golpe crítico.
combat.OnDash = function()
	playerController:PlayLunge(CombatConfig.Player.Dash.LungeDuration, CombatConfig.Player.Dash.LungeSpeed)
end

-- Espelha a stamina para o servidor validar bloqueio/guarda (atualiza 10x por segundo).
local staminaMirrorTimer = 0

-- Coleta de item: animação do boneco + sons + espada voando até o slot ----------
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

	-- instante do toque: some do chão, pede a coleta e voa até o slot
	task.delay(0.28, function()
		worldItems:Hide(part, 2.5)
		worldItems:FirePickup(part)
		audio:PlayFlyWhoosh()
		inventoryHud:PlayFly(key, fromScreen, function()
			audio:PlayItemReceived()
		end)
	end)

	-- levanta a mão com brilho: jingle de conquista
	task.delay(0.46, function()
		audio:PlayAchievement()
	end)
end

-- Segurar E perto do espólio abre o menu; pegar o item dispara a animação de coleta.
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

-- Roda logo depois da camera padrao para ter a palavra final sobre a posicao da camera.
RunService:BindToRenderStep("PixelGameStep", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local state = playerController:Update(dt)
	-- Hit stop: por alguns milissegundos a animacao quase congela no impacto.
	local animDt = hitFeedback:AnimationDt(dt)

	-- Dano: recuo curto. Morte: mantém o corpo caído (animação Death) até o respawn.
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

	-- Botão 1: saca/guarda a espada (só com a espada no inventário e sem ataque em andamento).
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

	-- avisa o servidor da stamina atual (para a guarda)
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
		if spriteRenderer then
			spriteRenderer:SetVisible(false)
		end
		-- Mesmo morto, caindo ou sem personagem, a camera nao trava: segue a raiz
		-- do personagem (ou a ultima posicao conhecida).
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local foot = root and Vector3.new(root.Position.X, 0, root.Position.Z) or lastFoot
		if foot then
			local centerOffset = cameraController.Up * (spriteRenderer and spriteRenderer.CenterAboveFeet or 1.75)
			cameraController:Follow(cameraController:Snap(foot) + centerOffset)
		end
		return
	end

	-- Cavalo: estado (chamado/montado), input de G/F e desenho do proprio cavalo.
	horse:Update(dt, state, cameraController)

	-- Poeira dos pés: passos, rolamento, investida e aterrissagens.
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

	-- paredes/telhados entre a câmera e o personagem ficam semitransparentes
	wallFade:Update(dt)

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

	local foot = cameraController:Snap(state.FootPosition)
	local centerOffset = cameraController.Up * (spriteRenderer and spriteRenderer.CenterAboveFeet or 1.75)
	cameraController:Follow(foot + centerOffset)

	if spriteRenderer and horse.Mounted then
		-- montado: o cavaleiro senta na sela; o cavalo e desenhado pelo HorseController
		local rideFoot = horse:GetRiderFoot(foot, cameraController)
		local rideFrame = animator:Update(dt, "Ride", 0, 1)
		spriteRenderer:SetVisible(true)
		spriteRenderer:Render(rideFoot, cameraController, "Ride", state.Facing, rideFrame)
	elseif spriteRenderer then
		-- a animação acompanha a velocidade real: nada de pé deslizando no chão
		local speedMul = 1
		if state.Animation == "Idle" then
			speedMul = audio:GetIdleSpeedMultiplier(stamina)
		elseif state.Animation == "Walk" then
			speedMul = math.clamp(state.Speed / Config.Character.WalkSpeed, 0.55, 1.7)
		elseif state.Animation == "Run" then
			speedMul = math.clamp(state.Speed / Config.Character.RunSpeed, 0.55, 1.7)
		end
		local animation, animationTime = state.Animation, state.AnimationTime
		local hidden = false
		if state.Dead then
			-- morte: corpo caído; usa a sheet armada quando a espada está na mão
			animation = armed and "DeathSword" or "Death"
			animationTime = state.AnimationTime
			local total = 0
			for _, duration in ipairs(Config.Character.Clips[animation].Durations or {}) do
				total += duration
			end
			if animationTime > total + 0.6 then
				hidden = true
			end
		elseif hurtTime > 0 and combatState.Phase == "Idle" and not state.Lunging and state.Animation ~= "Pickup" then
			-- dano: recuo rápido (não corta ataque, coleta ou investida)
			animation = armed and "HurtSword" or "Hurt"
			animationTime = 0.42 - hurtTime
		elseif combatState.Phase ~= "Idle" then
			-- ataque: o CombatController manda a animacao de cada golpe (combo/carga)
			attackElapsed += animDt
			local animName = armed and combatState.ArmedAnimation or combatState.Animation
			if animName and (armed or not state.Lunging) then
				animation = animName
				animationTime = attackElapsed
			end
		else
			attackElapsed = 0
			if armed then
				if animation == "Idle" then
					animation = "IdleSword"
				elseif animation == "Walk" then
					animation = "WalkSword"
				elseif animation == "Run" then
					animation = "RunSword"
				end
			end
		end
		-- levantar depois do respawn: sai do chão antes de voltar ao controle normal
		if state.Dead then
			wasDead = true
		elseif wasDead then
			wasDead = false
			getUpTime = 0.6
		end
		if getUpTime > 0 and not state.Dead and combatState.Phase == "Idle" then
			getUpTime = math.max(0, getUpTime - dt)
			animation, animationTime = "GetUp", 0.6 - getUpTime
		end
		if hidden then
			spriteRenderer:SetVisible(false)
		else
			local frame, animacaoAtiva = animator:Update(animDt, animation, animationTime, speedMul)
			spriteRenderer:SetVisible(true)
			spriteRenderer:Render(foot, cameraController, animacaoAtiva, state.Facing, frame)
		end
	end
end)

--[[
	AudioController — sons do jogo, todos 2D (AudioPlayer -> Wire -> AudioDeviceOutput).

	• Ambiente: leito calmo em loop + cantos de pássaro avulsos de vez em quando.
	• Passos: som de grama, só enquanto o personagem está sobre Workspace.GrassField; correndo,
	  o passo fica mais rápido (playback) e o intervalo entre passos diminui.
	• Rolamento (ESPAÇO): som de pulo + whoosh no começo.
	• Respiração: no idle, enquanto a stamina não enche de novo, toca um ofegar em loop; quanto
	  menos stamina, mais rápido e mais alto. Some por completo quando a stamina enche.
]]

local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local AudioController = {}
AudioController.__index = AudioController

-- Material do chão -> conjunto de passos.
local MATERIAL_SURFACES = {
	[Enum.Material.Wood] = "Wood",
	[Enum.Material.WoodPlanks] = "Wood",
	[Enum.Material.Concrete] = "Concrete",
	[Enum.Material.Cobblestone] = "Stone",
	[Enum.Material.Brick] = "Stone",
	[Enum.Material.Slate] = "Stone",
	[Enum.Material.Granite] = "Stone",
	[Enum.Material.Marble] = "Stone",
	[Enum.Material.Basalt] = "Stone",
	[Enum.Material.Pavement] = "Stone",
	[Enum.Material.Rock] = "Stone",
	[Enum.Material.Metal] = "Stone",
	[Enum.Material.Ground] = "Grass",
	[Enum.Material.Grass] = "Grass",
	[Enum.Material.Mud] = "Grass",
	[Enum.Material.Sand] = "Grass",
	[Enum.Material.Snow] = "Grass",
	[Enum.Material.Fabric] = "Wood",
	[Enum.Material.Carpet] = "Wood",
}

local function createPlayer(parent, output, name, asset, volume, looping)
	local player = Instance.new("AudioPlayer")
	player.Name = name
	player.Asset = asset
	player.Volume = volume
	player.Looping = looping
	player.Parent = parent

	local wire = Instance.new("Wire")
	wire.Name = name .. "Wire"
	wire.SourceInstance = player
	wire.TargetInstance = output
	wire.Parent = parent

	return player
end

-- Vários AudioPlayers da mesma fonte, tocados em revezamento: um ataque rápido
-- nunca corta nem espera o som anterior terminar.
local function createPool(parent, output, name, asset, volume, count)
	local pool = { Players = {}, Index = 0 }
	for i = 1, count do
		pool.Players[i] = createPlayer(parent, output, name .. i, asset, volume, false)
	end
	return pool
end

local function fadeLoop(player, target, blend)
	if not player then
		return
	end
	if target > 0 and player.IsReady and not player.IsPlaying then
		player:Play()
	end
	player.Volume += (target - player.Volume) * blend
	if target == 0 and player.Volume < 0.005 then
		player.Volume = 0
		if player.IsPlaying then
			player:Stop()
		end
	end
end

function AudioController.new(config, player)
	return setmetatable({
		Config = config.Audio,
		World = config.World,
		Player = player,
		Started = false,
		Folder = nil,
		Output = nil,
		Ambient = nil,
		AmbientLevel = 0,
		Chirps = {},
		ChirpTimer = 0,
		StepSets = {},
		StepTimer = 0,
		Surface = nil,
		GrassCheckTimer = 0,
		Jump = nil,
		Dash = nil,
		Breath = nil,
		BreathLevel = 0,
		WasRolling = false,
		_rayParams = nil,
	}, AudioController)
end

function AudioController:Start()
	if self.Started then
		return
	end
	self.Started = true

	local cfg = self.Config
	local folder = Instance.new("Folder")
	folder.Name = "GameAudio"
	folder.Parent = SoundService

	local output = Instance.new("AudioDeviceOutput")
	output.Name = "Master"
	output.Parent = folder

	-- Fader entre os sons e a saída: é nele que o volume geral age
	-- (AudioDeviceOutput não tem propriedade Volume).
	local fader = Instance.new("AudioFader")
	fader.Name = "MasterFader"
	fader.Volume = self.MasterVolume or 1
	fader.Parent = folder
	local masterWire = Instance.new("Wire")
	masterWire.Name = "MasterWire"
	masterWire.SourceInstance = fader
	masterWire.TargetInstance = output
	masterWire.Parent = folder

	self.Folder = folder
	self.Output = output
	self.Fader = fader
	local bus = fader

	self.Ambient = createPlayer(folder, bus, "Ambient", cfg.Ambient.BedAsset, 0, true)
	local original = cfg.Original
	if original.Exploration then
		self.ExplorationMusic = createPlayer(folder, bus, "MusicExploration", original.Exploration, 0, true)
	end
	if original.Boss then
		self.BossMusic = createPlayer(folder, bus, "MusicBoss", original.Boss, 0, true)
	end
	if original.Rain then
		self.RainAmbience = createPlayer(folder, bus, "RainAmbience", original.Rain, 0, true)
	end
	self.CombatCues = {}
	for kind, cue in pairs(cfg.Combat) do
		self.CombatCues[kind] = createPool(folder, bus, "Combat" .. kind, original[kind] or cue.Asset, cue.Volume, 2)
	end
	-- volume base de cada som, para o controle de volume dos mobs não acumular
	for _, cue in pairs(self.CombatCues) do
		for _, sound in ipairs(cue.Players) do
			sound:SetAttribute("BaseVolume", sound.Volume)
		end
	end
	for i = 1, 2 do
		self.Chirps[i] = createPlayer(folder, bus, "BirdChirp" .. i, cfg.Ambient.BirdAsset, 0, false)
	end
	for name, set in pairs(cfg.Footstep.Sets) do
		local players = {}
		for i, asset in ipairs(set.Assets) do
			players[i] =
				createPlayer(folder, bus, "Step" .. name .. i, asset, set.Volume or cfg.Footstep.Volume, false)
		end
		self.StepSets[name] = { Players = players, Index = 0, Volume = set.Volume or cfg.Footstep.Volume }
	end
	self.Jump = createPlayer(folder, bus, "RollJump", cfg.Roll.JumpAsset, cfg.Roll.JumpVolume, false)
	self.Dash = createPlayer(folder, bus, "RollDash", cfg.Roll.DashAsset, cfg.Roll.DashVolume, false)
	self.Breath = createPlayer(folder, bus, "Breath", cfg.Breath.Asset, 0, true)
	local search = cfg.Search
	self.SearchOpen = createPool(folder, bus, "SearchOpen", search.OpenAsset, search.OpenVolume, 2)
	self.SearchRummage = createPlayer(folder, bus, "SearchRummage", search.RummageAsset, search.RummageVolume, true)
	local punch = cfg.Punch
	self.PunchSwing = createPool(folder, bus, "PunchSwing", punch.SwingAsset, punch.SwingVolume, 2)
	self.PunchHit = createPool(folder, bus, "PunchHit", punch.HitAsset, punch.HitVolume, 2)
	local sword = cfg.Sword
	self.SwordLight = createPool(
		folder,
		bus,
		"SwordLight",
		original.SwingLight or sword.SwingLightAsset,
		sword.SwingLightVolume,
		3
	)
	self.SwordHeavy = createPool(
		folder,
		bus,
		"SwordHeavy",
		original.SwingHeavy or sword.SwingHeavyAsset,
		sword.SwingHeavyVolume,
		2
	)
	self.SwordDash =
		createPool(folder, bus, "SwordDash", original.SwingHeavy or sword.DashAsset, sword.DashVolume, 2)
	self.SwordDraw = createPool(folder, bus, "SwordDraw", sword.DrawAsset, sword.DrawVolume, 1)
	local pickup = cfg.Pickup
	self.PickupSparkle = createPlayer(folder, bus, "PickupSparkle", pickup.SparkleAsset, pickup.SparkleVolume, false)
	self.Achievement =
		createPlayer(folder, bus, "Achievement", pickup.AchievementAsset, pickup.AchievementVolume, false)
	self.FlyWhoosh = createPlayer(folder, bus, "FlyWhoosh", pickup.WhooshAsset, pickup.WhooshVolume, false)
	self.ItemReceived = createPlayer(folder, bus, "ItemReceived", pickup.ReceivedAsset, pickup.ReceivedVolume, false)
	-- clique dos botões do menu: som curto de interface, separado dos sons de espada/soco
	local ui = cfg.UI or {}
	self.UiClick = createPool(
		folder,
		bus,
		"UiClick",
		ui.ClickAsset or "rbxasset://sounds/electronicpingshort.wav",
		ui.ClickVolume or 0.22,
		3
	)

	self.ChirpTimer = cfg.Ambient.BirdMinDelay * 0.5
	self.Ambient:Play()
end

function AudioController:_surfaceAt(foot)
	if not foot then
		return "Grass"
	end
	local field = Workspace:FindFirstChild(self.World.FieldName)

	local rayParams = self._rayParams
	if not rayParams then
		rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		self._rayParams = rayParams
	end
	local character = self.Player.Character
	rayParams.FilterDescendantsInstances = character and { character } or {}

	local hit = Workspace:Raycast(foot + Vector3.new(0, 4, 0), Vector3.new(0, -12, 0), rayParams)
	if not hit then
		return "Grass"
	end
	if field and (hit.Instance == field or hit.Instance:IsDescendantOf(field)) then
		return "Grass"
	end
	-- chão duro (cidade): escolhe o som pelo material
	return MATERIAL_SURFACES[hit.Instance.Material] or "Stone"
end

function AudioController:_playStep(running)
	local cfg = self.Config.Footstep
	local set = self.StepSets[self.Surface] or self.StepSets.Grass
	if not set then
		return
	end
	set.Index = set.Index % #set.Players + 1
	local step = set.Players[set.Index]
	step.PlaybackSpeed = (running and cfg.RunPitch or cfg.WalkPitch) + (math.random() * 2 - 1) * cfg.PitchJitter
	step.Volume = set.Volume * (running and 1.1 or 1)
	step:Play()
end

-- Multiplicador de velocidade da animação de idle: 1x com stamina cheia, até MaxSpeedMul zerada.
function AudioController:GetIdleSpeedMultiplier(stamina)
	if not stamina or not stamina.Ready or stamina.Max <= 0 then
		return 1
	end
	local fatigue = math.clamp(1 - stamina.Current / stamina.Max, 0, 1)
	return 1 + fatigue * (self.Config.IdleFatigue.MaxSpeedMul - 1)
end

-- Sons de vasculhar --------------------------------------------------------
function AudioController:StartSearch()
	self:_playFromPool(self.SearchOpen)
	if not self.SearchRummage.IsPlaying then
		self.SearchRummage:Play()
	end
end

function AudioController:StopSearch()
	self.SearchRummage:Stop()
end

-- Sons da espada -----------------------------------------------------------
function AudioController:_playFromPool(pool, pitch, volumeMul)
	pool.Index = pool.Index % #pool.Players + 1
	local player = pool.Players[pool.Index]
	if pitch then
		player.PlaybackSpeed = pitch
	end
	if volumeMul then
		local base = player:GetAttribute("BaseVolume")
		if base then
			player.Volume = base * volumeMul
		end
	end
	player:Play()
end

function AudioController:PlayPunchSwing()
	self:_playFromPool(self.PunchSwing, 0.92 + math.random() * 0.16)
end

function AudioController:PlayPunchHit()
	self:_playFromPool(self.PunchHit, 0.9 + math.random() * 0.2)
end

function AudioController:PlaySwordSwing(kind)
	local pool = kind == "Heavy" and self.SwordHeavy or (kind == "Dash" and self.SwordDash or self.SwordLight)
	self:_playFromPool(pool, 0.94 + math.random() * 0.12)
end

function AudioController:PlaySwordRelease()
	self:_playFromPool(self.SwordDash, 1.18)
end

function AudioController:PlayCombatCue(kind, heavy)
	local pool = self.CombatCues[kind]
	if pool then
		local pitch = (not self.Config.Original[kind] and self.Config.Combat[kind].Pitch) or (heavy and 0.86 or 1)
		self:_playFromPool(pool, pitch * (0.96 + math.random() * 0.08), self.MobVolume or 1)
	end
end

function AudioController:PlaySwordDraw()
	self:_playFromPool(self.SwordDraw)
end

-- Cartas de tarô ------------------------------------------------------------
-- Leque de cartas: whooshes curtos em sequência rápida. O pool permite sobrepor,
-- então o som toca na hora em vez de esperar o anterior terminar.
function AudioController:PlayCardFan()
	for i = 1, 4 do
		task.delay((i - 1) * 0.04, function()
			self:_playFromPool(self.SwordLight, 1.22 + i * 0.07)
		end)
	end
end

function AudioController:PlayCardHover()
	self:_playFromPool(self.SwordLight, 1.5 + math.random() * 0.12)
end

-- Carta do tarô escolhida: acorde curto ascendente + sino de conquista.
function AudioController:PlayCardChosen()
	self:_playFromPool(self.SwordLight, 1.05)
	task.delay(0.07, function()
		self:_playFromPool(self.SwordLight, 1.3)
	end)
	task.delay(0.14, function()
		self:_playFromPool(self.SwordLight, 1.6)
	end)
end

-- Volumes das configurações: geral no dispositivo de saída, mobs nos sons de combate.
function AudioController:SetMasterVolume(value)
	self.MasterVolume = math.clamp(value, 0, 1)
	if self.Fader then
		self.Fader.Volume = self.MasterVolume
	end
end

function AudioController:SetMobVolume(value)
	self.MobVolume = math.clamp(value, 0, 1)
end

-- Sons do menu -------------------------------------------------------------
function AudioController:PlayUiClick()
	local ui = self.Config.UI or {}
	self:_playFromPool(self.UiClick, ui.ClickPitch or 1.35)
end

function AudioController:PlayUiConfirm()
	local ui = self.Config.UI or {}
	self:_playFromPool(self.UiClick, ui.ConfirmPitch or 0.95)
end

-- Sons da coleta de item ---------------------------------------------------
function AudioController:PlayPickupSparkle()
	self.PickupSparkle:Play()
end

function AudioController:PlayAchievement()
	self.Achievement:Play()
end

function AudioController:PlayFlyWhoosh()
	self.FlyWhoosh:Play()
end

function AudioController:PlayItemReceived()
	self.ItemReceived:Play()
end

-- Chame todo frame, depois de StaminaController:Update (usa state e stamina já atualizados).
function AudioController:Update(dt, state, stamina, daylight, weather, bossActive)
	if not self.Started then
		return
	end

	local cfg = self.Config

	local raining = weather == "Rain"
	local music = cfg.Music
	local blend = 1 - math.exp(-dt * music.FadeSpeed)
	local bossTrack = bossActive and self.BossMusic and self.BossMusic.IsReady
	fadeLoop(self.ExplorationMusic, bossTrack and 0 or music.ExplorationVolume, blend)
	fadeLoop(self.BossMusic, bossTrack and music.BossVolume or 0, blend)
	local rainLoopReady = self.RainAmbience and self.RainAmbience.IsReady
	fadeLoop(self.RainAmbience, raining and rainLoopReady and music.RainVolume or 0, blend)
	local birdsActive = daylight > 0.45 and weather == "Clear"
	local ambienceTarget = (0.45 + daylight * 0.55) * (raining and 0.5 or 1)
	self.AmbientLevel += (ambienceTarget - self.AmbientLevel) * (1 - math.exp(-dt * 3 / cfg.Ambient.FadeIn))
	self.Ambient.Volume = cfg.Ambient.BedVolume * self.AmbientLevel

	-- pássaros de vez em quando
	self.ChirpTimer -= dt
	if birdsActive and self.ChirpTimer <= 0 then
		self.ChirpTimer = cfg.Ambient.BirdMinDelay
			+ math.random() * (cfg.Ambient.BirdMaxDelay - cfg.Ambient.BirdMinDelay)
		local chirp = self.Chirps[math.random(#self.Chirps)]
		chirp.Volume = cfg.Ambient.BirdVolume * (0.7 + math.random() * 0.5)
		chirp.PlaybackSpeed = 0.85 + math.random() * 0.35
		chirp:Play()
	end

	local animation = state and state.Animation
	local speed = state and state.Speed or 0
	local rolling = state ~= nil and state.Rolling == true

	-- rolamento: pulo + whoosh no começo
	if rolling and not self.WasRolling then
		self.Jump:Play()
		self.Dash:Play()
	end
	self.WasRolling = rolling

	-- passos na grama
	if (animation == "Walk" or animation == "Run") and speed > 0.5 then
		self.GrassCheckTimer -= dt
		if self.GrassCheckTimer <= 0 then
			self.GrassCheckTimer = 0.2
			self.Surface = self:_surfaceAt(state.FootPosition)
		end

		if self.Surface then
			self.StepTimer -= dt
			if self.StepTimer <= 0 then
				self.StepTimer = math.max(cfg.Footstep.MinInterval, cfg.Footstep.StepDistance / math.max(speed, 0.1))
				self:_playStep(animation == "Run")
			end
		else
			self.StepTimer = 0
		end
	else
		self.StepTimer = 0
		self.Surface = nil
	end

	-- respiração ofegante no idle até a stamina encher
	local fatigue = 0
	if stamina and stamina.Ready and stamina.Max > 0 then
		fatigue = math.clamp(1 - stamina.Current / stamina.Max, 0, 1)
	end
	local wantsBreath = animation == "Idle" and fatigue >= cfg.Breath.MinFatigue
	local targetVolume = 0
	if wantsBreath then
		targetVolume = cfg.Breath.Volume * (0.35 + fatigue * 0.65)
		self.Breath.PlaybackSpeed = cfg.Breath.MinSpeed + (cfg.Breath.MaxSpeed - cfg.Breath.MinSpeed) * fatigue
	end
	self.BreathLevel += (targetVolume - self.BreathLevel) * math.min(1, dt * cfg.Breath.FadeSpeed)
	self.Breath.Volume = self.BreathLevel
	if self.BreathLevel > 0.005 then
		if not self.Breath.IsPlaying then
			self.Breath:Play()
		end
	elseif self.Breath.IsPlaying then
		self.Breath:Stop()
	end
end

function AudioController:Stop()
	if not self.Started then
		return
	end
	if self.Folder then
		self.Folder:Destroy()
		self.Folder = nil
	end
	self.ExplorationMusic = nil
	self.BossMusic = nil
	self.RainAmbience = nil
	self.Started = false
end

return AudioController

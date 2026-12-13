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
		RainTimer = 0,
		Chirps = {},
		ChirpTimer = 0,
		Steps = {},
		StepIndex = 0,
		StepTimer = 0,
		OnGrass = false,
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

	self.Folder = folder
	self.Output = output

	self.Ambient = createPlayer(folder, output, "Ambient", cfg.Ambient.BedAsset, 0, true)
	self.RainDrop = Instance.new("Sound")
	self.RainDrop.Name = "RainDrop"
	self.RainDrop.SoundId = cfg.WaterAsset
	self.RainDrop.Volume = 0.10
	self.RainDrop.Parent = folder
	self.CombatCues = {}
	for kind, cue in pairs(cfg.Combat) do
		self.CombatCues[kind] = createPool(folder, output, "Combat" .. kind, cue.Asset, cue.Volume, 2)
	end
	for i = 1, 2 do
		self.Chirps[i] = createPlayer(folder, output, "BirdChirp" .. i, cfg.Ambient.BirdAsset, 0, false)
	end
	for i, asset in ipairs(cfg.Footstep.Assets) do
		self.Steps[i] = createPlayer(folder, output, "GrassStep" .. i, asset, cfg.Footstep.Volume, false)
	end
	self.Jump = createPlayer(folder, output, "RollJump", cfg.Roll.JumpAsset, cfg.Roll.JumpVolume, false)
	self.Dash = createPlayer(folder, output, "RollDash", cfg.Roll.DashAsset, cfg.Roll.DashVolume, false)
	self.Breath = createPlayer(folder, output, "Breath", cfg.Breath.Asset, 0, true)
	local search = cfg.Search
	self.SearchOpen = createPool(folder, output, "SearchOpen", search.OpenAsset, search.OpenVolume, 2)
	self.SearchRummage = createPlayer(folder, output, "SearchRummage", search.RummageAsset, search.RummageVolume, true)
	local sword = cfg.Sword
	self.SwordLight = createPool(folder, output, "SwordLight", sword.SwingLightAsset, sword.SwingLightVolume, 3)
	self.SwordHeavy = createPool(folder, output, "SwordHeavy", sword.SwingHeavyAsset, sword.SwingHeavyVolume, 2)
	self.SwordDash = createPool(folder, output, "SwordDash", sword.DashAsset, sword.DashVolume, 2)
	self.SwordDraw = createPool(folder, output, "SwordDraw", sword.DrawAsset, sword.DrawVolume, 1)
	local pickup = cfg.Pickup
	self.PickupSparkle = createPlayer(folder, output, "PickupSparkle", pickup.SparkleAsset, pickup.SparkleVolume, false)
	self.Achievement = createPlayer(folder, output, "Achievement", pickup.AchievementAsset, pickup.AchievementVolume, false)
	self.FlyWhoosh = createPlayer(folder, output, "FlyWhoosh", pickup.WhooshAsset, pickup.WhooshVolume, false)
	self.ItemReceived = createPlayer(folder, output, "ItemReceived", pickup.ReceivedAsset, pickup.ReceivedVolume, false)

	self.ChirpTimer = cfg.Ambient.BirdMinDelay * 0.5
	self.Ambient:Play()
end

function AudioController:_isOnGrass(foot)
	local field = Workspace:FindFirstChild(self.World.FieldName)
	if not field or not foot then
		return false
	end

	local rayParams = self._rayParams
	if not rayParams then
		rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		self._rayParams = rayParams
	end
	local character = self.Player.Character
	rayParams.FilterDescendantsInstances = character and { character } or {}

	local hit = Workspace:Raycast(foot + Vector3.new(0, 4, 0), Vector3.new(0, -12, 0), rayParams)
	return hit ~= nil and (hit.Instance == field or hit.Instance:IsDescendantOf(field))
end

function AudioController:_playStep(running)
	local cfg = self.Config.Footstep
	self.StepIndex = self.StepIndex % #self.Steps + 1
	local step = self.Steps[self.StepIndex]
	step.PlaybackSpeed = (running and cfg.RunPitch or cfg.WalkPitch) + (math.random() * 2 - 1) * cfg.PitchJitter
	step.Volume = cfg.Volume * (running and 1.1 or 1)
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
function AudioController:_playFromPool(pool, pitch)
	pool.Index = pool.Index % #pool.Players + 1
	local player = pool.Players[pool.Index]
	if pitch then
		player.PlaybackSpeed = pitch
	end
	player:Play()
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
		local pitch = self.Config.Combat[kind].Pitch or (heavy and 0.82 or 1)
		self:_playFromPool(pool, pitch * (0.96 + math.random() * 0.08))
	end
end

function AudioController:PlaySwordDraw()
	self:_playFromPool(self.SwordDraw)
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
function AudioController:Update(dt, state, stamina, daylight, weather)
	if not self.Started then
		return
	end

	local cfg = self.Config

	local raining = weather == "Rain"
	local birdsActive = daylight > 0.45 and weather == "Clear"
	local ambienceTarget = (0.45 + daylight * 0.55) * (raining and 0.5 or 1)
	self.AmbientLevel += (ambienceTarget - self.AmbientLevel) * (1 - math.exp(-dt * 3 / cfg.Ambient.FadeIn))
	self.Ambient.Volume = cfg.Ambient.BedVolume * self.AmbientLevel

	if raining then
		self.RainTimer -= dt
		if self.RainTimer <= 0 then
			self.RainTimer = 0.65 + math.random() * 0.9
			self.RainDrop.PlaybackSpeed = 1.18 + math.random() * 0.5
			self.RainDrop:Play()
		end
	else
		self.RainTimer = 0
	end

	-- pássaros de vez em quando
	self.ChirpTimer -= dt
	if birdsActive and self.ChirpTimer <= 0 then
		self.ChirpTimer = cfg.Ambient.BirdMinDelay + math.random() * (cfg.Ambient.BirdMaxDelay - cfg.Ambient.BirdMinDelay)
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
			self.OnGrass = self:_isOnGrass(state.FootPosition)
		end

		if self.OnGrass then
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
		self.OnGrass = false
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
	self.Started = false
end

return AudioController

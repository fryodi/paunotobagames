--[[
	CameraController — Estilo Minecraft Dungeons (Isométrica Ortográfica Real)
	
	Referência: Minecraft Dungeons 1
	- Pitch: ~32° (não 45°)
	- Yaw: 45° (nordeste)
	- Projeção: ORTOGRÁFICA obrigatória
	- Orientação: FIXA no mundo (não rotaciona com player)
	- Follow: Suave (lerp)
	- Zoom: Controlado (scroll)
--]]

local CameraController = {}
CameraController.__index = CameraController

function CameraController.new()
	local camera = workspace.CurrentCamera
	while not camera do
		task.wait()
		camera = workspace.CurrentCamera
	end

	-- PARÂMETROS MINECRAFT DUNGEONS REAIS
	local PITCH = math.rad(32) -- 32° para baixo (MD usa ~30-35°)
	local YAW = math.rad(45) -- 45° horizontal (nordeste)

	-- Vetores de orientação FIXOS no mundo
	local lookDir = Vector3.new(math.cos(PITCH) * math.sin(YAW), -math.sin(PITCH), -math.cos(PITCH) * math.cos(YAW))
	local upDir = Vector3.new(-math.sin(PITCH) * math.sin(YAW), math.cos(PITCH), -math.sin(PITCH) * math.cos(YAW))

	local self = setmetatable({
		Camera = camera,

		-- Configuração de distância/zoom
		BaseDistance = 120,
		MinDistance = 60,
		MaxDistance = 200,
		CurrentZoom = 1.0,

		-- Suavização
		FollowLerp = 0.12,
		ZoomLerp = 0.15,

		-- Orientação FIXA (isométrica)
		LookDirection = lookDir.Unit,
		UpDirection = upDir.Unit,

		-- Offset do alvo (centro do personagem)
		TargetOffset = Vector3.new(0, 3.5, 0),

		-- Estado
		LastFocusPos = nil,
		ShakeOffset = Vector3.zero,
		ShakeDecay = 0,

		-- Ortográfica REAL
		IsOrthographic = true,
		OrthoSize = 35, -- ViewHeightStuds (MD usa ~30-40)
	}, CameraController)

	-- Configurar câmera: ORTOGRÁFICA OBRIGATÓRIA
	camera.CameraType = Enum.CameraType.Scriptable

	local ok = pcall(function()
		camera.ProjectionType = Enum.ProjectionType.Orthographic
	end)
	if ok and camera.ProjectionType == Enum.ProjectionType.Orthographic then
		self.IsOrthographic = true
		pcall(function()
			camera.OrthographicSize = self.OrthoSize
		end)
	else
		warn("[CameraController] Ortográfica não disponível! Usando fallback perspectiva.")
		self.IsOrthographic = false
		pcall(function()
			camera.ProjectionType = Enum.ProjectionType.Perspective
		end)
		camera.FieldOfView = 30 -- FOV estreito para simular
	end

	-- Input de zoom (scroll)
	self:_setupZoomInput()

	print("[CameraController] Minecraft Dungeons style - Ortográfica 32°/45° ativada")
	return self
end

function CameraController:_setupZoomInput()
	local uis = game:GetService("UserInputService")

	uis.InputChanged:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			local delta = input.Position.Z
			self.CurrentZoom = math.clamp(
				self.CurrentZoom - delta * 0.08,
				self.MinDistance / self.BaseDistance,
				self.MaxDistance / self.BaseDistance
			)
		end
	end)

	-- Teclas de zoom alternativas
	uis.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.Equals or input.KeyCode == Enum.KeyCode.KeypadPlus then
			self.CurrentZoom = math.clamp(
				self.CurrentZoom - 0.08,
				self.MinDistance / self.BaseDistance,
				self.MaxDistance / self.BaseDistance
			)
		elseif input.KeyCode == Enum.KeyCode.Minus or input.KeyCode == Enum.KeyCode.KeypadMinus then
			self.CurrentZoom = math.clamp(
				self.CurrentZoom + 0.08,
				self.MinDistance / self.BaseDistance,
				self.MaxDistance / self.BaseDistance
			)
		end
	end)
end

function CameraController:AddShake(intensity, duration)
	self.ShakeOffset = Vector3.new(
		(math.random() - 0.5) * intensity,
		(math.random() - 0.5) * intensity * 0.5,
		(math.random() - 0.5) * intensity
	)
	self.ShakeDecay = duration
end

function CameraController:_updateShake(dt)
	if self.ShakeDecay > 0 then
		self.ShakeDecay = self.ShakeDecay - dt
		local factor = math.max(0, self.ShakeDecay)
		self.ShakeOffset = self.ShakeOffset * factor
	else
		self.ShakeOffset = Vector3.zero
	end
end

-- Função principal: seguir alvo (HumanoidRootPart)
function CameraController:Follow(focusPosition, dt)
	dt = dt or 1 / 60
	local camera = self.Camera

	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
	end

	-- Interpolar posição do foco (suavizar movimento)
	local targetFocus = focusPosition + self.TargetOffset

	if not self.LastFocusPos then
		self.LastFocusPos = targetFocus
	else
		local alpha = 1 - math.exp(-self.FollowLerp / dt * dt)
		self.LastFocusPos = self.LastFocusPos:Lerp(targetFocus, alpha)
	end

	-- Calcular posição da câmera (distância fixa na direção isométrica)
	local distance = self.BaseDistance * self.CurrentZoom
	local cameraPos = self.LastFocusPos - self.LookDirection * distance + self.ShakeOffset

	-- Atualizar shake
	self:_updateShake(dt)

	-- Aplicar zoom ortográfico
	if self.IsOrthographic then
		pcall(function()
			camera.OrthographicSize = self.OrthoSize * self.CurrentZoom
		end)
	end

	-- CFrame final: posição + orientação FIXA
	camera.CFrame = CFrame.lookAt(cameraPos, self.LastFocusPos, self.UpDirection)
	camera.Focus = CFrame.new(self.LastFocusPos)
end

-- Obter direção "frente" da tela (para movimento relativo à câmera)
function CameraController:GetScreenForward()
	local forward = Vector3.new(self.LookDirection.X, 0, self.LookDirection.Z).Unit
	return forward
end

function CameraController:GetScreenRight()
	local forward = self:GetScreenForward()
	return Vector3.new(-forward.Z, 0, forward.X)
end

-- Converter input WASD para direção mundial relativa à câmera
function CameraController:InputToWorldDirection(moveVector)
	local forward = self:GetScreenForward()
	local right = self:GetScreenRight()
	return (forward * -moveVector.Y + right * moveVector.X).Unit
end

return CameraController

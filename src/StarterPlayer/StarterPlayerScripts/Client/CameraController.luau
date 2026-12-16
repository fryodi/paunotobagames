--[[
	CameraController — câmera fixa, de cima e levemente inclinada, que segue o personagem.

	• Preferência: câmera ORTOGRÁFICA (Camera.ProjectionType, beta do Studio) -> sem perspectiva, visual 2D real.
	• Fallback automático: câmera em perspectiva com FOV bem estreito e bem distante (quase ortográfica),
	  que funciona em qualquer lugar (inclusive jogos publicados).
	• A posição é "encaixada" na grade de pixels (1/8 stud) para o mundo rolar de pixel em pixel, sem tremer.
]]

local CameraController = {}
CameraController.__index = CameraController

function CameraController.new(cameraConfig, studsPerPixel)
	local camera = workspace.CurrentCamera
	while not camera do
		task.wait()
		camera = workspace.CurrentCamera
	end

	local pitch = math.rad(cameraConfig.PitchDegrees)
	local self = setmetatable({
		Camera = camera,
		StudsPerPixel = studsPerPixel,
		Distance = cameraConfig.Distance,
		ViewHeight = cameraConfig.ViewHeightStuds,
		Zoom = 1,
		-- base da câmera: Look aponta para baixo/norte; Up é o "para cima" da tela
		Look = Vector3.new(0, -math.sin(pitch), -math.cos(pitch)),
		Up = Vector3.new(0, math.cos(pitch), -math.sin(pitch)),
		IsOrthographic = false,
	}, CameraController)

	camera.CameraType = Enum.CameraType.Scriptable

	if cameraConfig.PreferOrthographic then
		local ok = pcall(function()
			camera.ProjectionType = Enum.ProjectionType.Orthographic
		end)
		if ok and camera.ProjectionType == Enum.ProjectionType.Orthographic then
			self.IsOrthographic = true
			pcall(function()
				camera.OrthographicSize = cameraConfig.ViewHeightStuds
			end)
		end
	end

	if not self.IsOrthographic then
		pcall(function()
			camera.ProjectionType = Enum.ProjectionType.Perspective
		end)
		camera.FieldOfView = math.deg(2 * math.atan((cameraConfig.ViewHeightStuds / 2) / self.Distance))
	end

	print(
		("[PixelGame] Câmera: %s"):format(
			self.IsOrthographic and "ortográfica" or "perspectiva com FOV estreito (fallback)"
		)
	)
	return self
end

-- Encaixa uma posição na grade de pixels do mundo.
function CameraController:Snap(position)
	local s = self.StudsPerPixel
	return Vector3.new(math.round(position.X / s) * s, position.Y, math.round(position.Z / s) * s)
end

-- Zoom dinamico: 1 = normal, <1 = mais perto do personagem.
function CameraController:UpdateZoom(target, dt)
	local zoom = self.Zoom or 1
	zoom += (target - zoom) * math.min(1, dt * 8)
	self.Zoom = zoom
end

function CameraController:Follow(focus)
	-- A camera atual pode ser trocada pelo respawn: pega sempre a vigente.
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	self.Camera = camera
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		pcall(function()
			camera.CameraType = Enum.CameraType.Scriptable -- o spawn pode devolver para "Custom"
		end)
	end
	local zoom = self.Zoom or 1
	local position = focus - self.Look * (self.Distance * zoom)
	if self.IsOrthographic then
		pcall(function()
			camera.OrthographicSize = self.ViewHeight * zoom
		end)
	end
	local ok = pcall(function()
		camera.CFrame = CFrame.lookAt(position, position + self.Look, self.Up)
		camera.Focus = CFrame.new(focus)
	end)
	if not ok then
		-- ultimo recurso: camera padrao do Roblox segue o personagem
		pcall(function()
			camera.CameraType = Enum.CameraType.Custom
		end)
	end
end

return CameraController

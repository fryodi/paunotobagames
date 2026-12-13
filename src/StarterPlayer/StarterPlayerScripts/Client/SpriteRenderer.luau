--[[
	SpriteRenderer — mostra o sprite 2D no mundo.
	Uma Part fina (invisível) fica sempre PERPENDICULAR à câmera e carrega um SurfaceGui com uma
	ImageLabel (pixelada) apontando para um quadro da spritesheet. Assim o personagem nunca parece
	um modelo 3D e não sofre distorção com a inclinação da câmera.
]]

local SpriteRenderer = {}
SpriteRenderer.__index = SpriteRenderer

function SpriteRenderer.new(sheet, characterConfig, studsPerPixel)
	local frameW, frameH = characterConfig.FrameWidth, characterConfig.FrameHeight
	local widthStuds, heightStuds = frameW * studsPerPixel, frameH * studsPerPixel

	local holder = workspace:FindFirstChild("ClientSprites")
	if not holder then
		holder = Instance.new("Folder")
		holder.Name = "ClientSprites"
		holder.Parent = workspace
	end

	local part = Instance.new("Part")
	part.Name = "PlayerSprite"
	part.Size = Vector3.new(widthStuds, heightStuds, 0.05)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Locked = true
	part.Parent = holder

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- a câmera enxerga a face de trás (a Part olha na direção da câmera)
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = characterConfig.SpritePixelsPerStud
	gui.LightInfluence = 0 -- sem iluminação: cores exatamente iguais às do desenho
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Adornee = part
	gui.Parent = part

	local function makeLabel(image)
		local label = Instance.new("ImageLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.ResampleMode = Enum.ResamplerMode.Pixelated
		label.ImageContent = Content.fromObject(image)
		label.ImageRectSize = Vector2.new(frameW, frameH)
		label.Parent = gui
		return label
	end

	local label = makeLabel(sheet.Image)
	local armedLabel = makeLabel(sheet.ArmedImage)
	armedLabel.Visible = false

	return setmetatable({
		Sheet = sheet,
		Part = part,
		Gui = gui,
		Label = label,
		ArmedLabel = armedLabel,
		-- altura do centro do quadro em relação aos pés (os pés ficam FeetInsetPx acima da borda inferior)
		CenterAboveFeet = heightStuds / 2 - characterConfig.FeetInsetPx * studsPerPixel,
		_offset = nil,
		_armed = false,
	}, SpriteRenderer)
end

function SpriteRenderer:SetVisible(visible)
	self.Gui.Enabled = visible
end

-- footPosition: pés do personagem (já encaixado na grade). basis: { Look, Up } da câmera.
function SpriteRenderer:Render(footPosition, basis, animation, direction, frame)
	local armed = self.Sheet.IsArmed(animation)
	local label = armed and self.ArmedLabel or self.Label
	if armed ~= self._armed then
		self._armed = armed
		self.Label.Visible = not armed
		self.ArmedLabel.Visible = armed
		self._offset = nil
	end
	local offset = self.Sheet.GetFrameOffset(animation, direction, frame)
	if offset ~= self._offset then
		self._offset = offset
		label.ImageRectOffset = offset
	end

	-- levemente na frente do chão (em direção à câmera) para nunca atravessar o campo
	local center = footPosition + basis.Up * self.CenterAboveFeet - basis.Look * 1.6
	self.Part.CFrame = CFrame.lookAt(center, center + basis.Look, basis.Up)
end

return SpriteRenderer

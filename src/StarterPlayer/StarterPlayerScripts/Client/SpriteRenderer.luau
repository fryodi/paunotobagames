--[[
	SpriteRenderer - mostra o sprite 2D do personagem no mundo.

	Uma Part invisivel (que fica sempre PERPENDICULAR a camera) carrega um
	BillboardGui com ImageLabels pixelados apontando para o quadro atual da
	spritesheet. O BillboardGui nunca usa AlwaysOnTop: paredes e objetos na
	frente do personagem cobrem o sprite normalmente.

	A API publica continua a mesma (Part, CenterAboveFeet, SetVisible, Render),
	entao quem ja usa (ClientMain, HorseController) nao precisa mudar.
]]

local SpriteRenderer = {}
SpriteRenderer.__index = SpriteRenderer

function SpriteRenderer.new(sheet, characterConfig, studsPerPixel)
	local frameW, frameH = characterConfig.FrameWidth, characterConfig.FrameHeight
	studsPerPixel = characterConfig.StudsPerPixel or studsPerPixel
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

	-- BillboardGui sempre de frente para a camera e respeitando a profundidade
	-- do cenario (AlwaysOnTop = false).
	local gui = Instance.new("BillboardGui")
	gui.Name = "Sprite"
	gui.Adornee = part
	gui.Size = UDim2.fromScale(widthStuds, heightStuds)
	gui.LightInfluence = 0 -- cores exatamente iguais as do desenho
	gui.AlwaysOnTop = false
	gui.ClipsDescendants = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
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
		-- altura do centro do quadro em relacao aos pes (os pes ficam FeetInsetPx acima da borda inferior)
		CenterAboveFeet = heightStuds / 2 - characterConfig.FeetInsetPx * studsPerPixel,
		_offset = nil,
		_frameImage = nil,
		_armed = false,
	}, SpriteRenderer)
end

local function releaseSheet(sheet)
	if not sheet then
		return
	end
	local released = {}
	local function release(image)
		if image and not released[image] then
			released[image] = true
			image:Destroy()
		end
	end
	for _, image in pairs(sheet.Images or {}) do
		release(image)
	end
	release(sheet.Image)
	release(sheet.ArmedImage)
end

-- Troca a spritesheet sem recriar o renderer (troca de aparencia/skin em jogo).
function SpriteRenderer:SetSheet(sheet)
	local previous = self.Sheet
	self.Sheet = sheet
	self.Label.ImageContent = Content.fromObject(sheet.Image)
	self.ArmedLabel.ImageContent = Content.fromObject(sheet.ArmedImage)
	self._offset = nil
	self._frameImage = nil
	self._armed = false
	self.Label.Visible = true
	self.ArmedLabel.Visible = false
	if previous ~= sheet then
		releaseSheet(previous)
	end
end

function SpriteRenderer:Destroy()
	self.Part:Destroy()
	releaseSheet(self.Sheet)
	self.Sheet = nil
end

function SpriteRenderer:SetVisible(visible)
	self.Gui.Enabled = visible
end

-- footPosition: pes do personagem (ja encaixado na grade). basis: { Look, Up } da camera.
function SpriteRenderer:Render(footPosition, basis, animation, direction, frame)
	local armed = self.Sheet.IsArmed(animation)
	local label = armed and self.ArmedLabel or self.Label
	if armed ~= self._armed then
		self._armed = armed
		self.Label.Visible = not armed
		self.ArmedLabel.Visible = armed
		self._offset = nil
		self._frameImage = nil
	end
	-- As folhas legadas, como a do cavalo, mantêm quatro direções.
	local direcaoVisual = direction
	if not self.Sheet.EightDirections then
		direcaoVisual = ({ UpRight = "Right", UpLeft = "Left", DownRight = "Right", DownLeft = "Left" })[direction]
			or direction
	end
	-- Uma folha paginada retorna a imagem da página correspondente ao quadro.
	-- Folhas antigas continuam usando Image e ArmedImage.
	if self.Sheet.GetFrameImage then
		local imagem = self.Sheet.GetFrameImage(animation, direcaoVisual, frame)
		if imagem ~= self._frameImage then
			label.ImageContent = Content.fromObject(imagem)
			self._frameImage = imagem
		end
	end
	local offset = self.Sheet.GetFrameOffset(animation, direcaoVisual, frame)
	if offset ~= self._offset then
		self._offset = offset
		label.ImageRectOffset = offset
	end

	-- levemente na frente do chao (em direcao a camera) para nunca atravessar o campo
	local center = footPosition + basis.Up * self.CenterAboveFeet - basis.Look * 1.6
	self.Part.CFrame = CFrame.lookAt(center, center + basis.Look, basis.Up)
end

return SpriteRenderer

--[[
	WorldVisuals — aplica as texturas pixel art do mundo (grama e caminho de barro).
	As texturas ficam salvas no próprio lugar (Texture com asset publicado), então aparecem também
	no modo de edição, enquanto você constrói. Se por algum motivo alguma delas não existir, o
	cliente gera a versão em runtime como reserva.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GrassTexture = require(ReplicatedStorage.Shared.Pixel.GrassTexture)

local WorldVisuals = {}

local function ensureTexture(part, name, face, studsPerTile)
	local texture = part:FindFirstChild(name)
	if not texture or not texture:IsA("Texture") then
		if texture then
			texture:Destroy()
		end
		texture = Instance.new("Texture")
		texture.Name = name
		texture.Face = face
		texture.Parent = part
	end
	texture.StudsPerTileU = studsPerTile
	texture.StudsPerTileV = studsPerTile
	return texture
end

-- Caminho de barro: part fina e plana, quase rente à grama. So ajusta o que jǭ existe:
-- o mapa pode ser editado (partes apagadas) e o cliente nunca deve recriar nem esperar.
function WorldVisuals.EnsureDirtPath(config, field)
	local world = config.World
	local pathConfig = world.DirtPath
	if not pathConfig then
		return nil
	end

	field = field or workspace:FindFirstChild(world.FieldName)
	local path = workspace:FindFirstChild(pathConfig.Name)
	if not field or not path or not path:IsA("BasePart") then
		return nil -- sem chao/caminho no lugar: nada a fazer
	end

	path.Size = Vector3.new(pathConfig.Width, pathConfig.Thickness, field.Size.Z)
	path.Position = Vector3.new(0, pathConfig.Thickness / 2 - pathConfig.Embed, 0)
	path.Anchored = true
	path.CanCollide = false
	path.CanQuery = false
	path.CanTouch = false

	local tileStuds = world.GrassTilePixels * config.StudsPerPixel
	local texture = ensureTexture(path, pathConfig.TextureName, Enum.NormalId.Top, tileStuds)
	texture.Texture = pathConfig.Asset

	return path
end

function WorldVisuals.Apply(config)
	local world = config.World
	-- Nunca espera pelo mundo: se o chao foi apagado (ou trocado), segue sem textura.
	local field = workspace:FindFirstChild(world.FieldName)
	if not field then
		return nil
	end
	local tileStuds = world.GrassTilePixels * config.StudsPerPixel

	local image = nil
	local existing = field:FindFirstChild("GrassTexture")
	if existing and existing:IsA("Texture") and existing.Texture ~= "" then
		-- Textura estática já aplicada no campo (visível no editor): só garante os ajustes.
		existing.Face = Enum.NormalId.Top
		existing.StudsPerTileU = tileStuds
		existing.StudsPerTileV = tileStuds
	else
		-- Reserva: gera a textura no cliente caso a versão estática não esteja no lugar.
		image = GrassTexture.Build(world)
		local texture = ensureTexture(field, "GrassTexture", Enum.NormalId.Top, tileStuds)
		texture.TextureContent = Content.fromObject(image)
	end

	WorldVisuals.EnsureDirtPath(config, field)
	return image -- mantém a referência viva (quando gerada em runtime)
end

return WorldVisuals

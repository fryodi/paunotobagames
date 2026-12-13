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

-- Caminho de barro: part fina e plana, quase rente à grama. Fica salvo no lugar (visível no editor).
function WorldVisuals.EnsureDirtPath(config)
	local world = config.World
	local pathConfig = world.DirtPath
	if not pathConfig then
		return nil
	end

	local field = workspace:WaitForChild(world.FieldName)
	local path = workspace:FindFirstChild(pathConfig.Name)
	if not path or not path:IsA("BasePart") then
		if path then
			path:Destroy()
		end
		path = Instance.new("Part")
		path.Name = pathConfig.Name
		path.Anchored = true
		path.Locked = true
		path.CanCollide = false
		path.CanQuery = false
		path.CanTouch = false
		path.CastShadow = false
		path.Material = Enum.Material.Mud
		path.Color = Color3.fromRGB(139, 90, 60)
		path.TopSurface = Enum.SurfaceType.Smooth
		path.BottomSurface = Enum.SurfaceType.Smooth
		path.Parent = workspace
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
	local field = workspace:WaitForChild(world.FieldName)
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

	WorldVisuals.EnsureDirtPath(config)
	return image -- mantém a referência viva (quando gerada em runtime)
end

return WorldVisuals

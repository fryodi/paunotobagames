--[[
	ChunkManager - gerencia chunks para StreamingEnabled
	Chunks 128x128 studs, carregados/descarregados dinamicamente
	Coordena com WorldGenerator, BiomeDistributor, CityGenerator
]]

local ChunkManager = {}

local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

ChunkManager.CHUNK_SIZE = 128
ChunkManager.CHUNK_HALF = ChunkManager.CHUNK_SIZE / 2

ChunkManager.loadedChunks = {}
ChunkManager.chunkQueue = {}
ChunkManager.unloadQueue = {}

function ChunkManager.getChunkKey(x, z)
	local cx = math.floor(x / ChunkManager.CHUNK_SIZE)
	local cz = math.floor(z / ChunkManager.CHUNK_SIZE)
	return "cx_" .. cx .. "_cz_" .. cz
end

function ChunkManager.getChunkCenter(chunkKey)
	local parts = string.split(chunkKey, "_")
	local cx = tonumber(parts[2])
	local cz = tonumber(parts[4])
	local x = cx * ChunkManager.CHUNK_SIZE + ChunkManager.CHUNK_HALF
	local z = cz * ChunkManager.CHUNK_SIZE + ChunkManager.CHUNK_HALF
	return x, z
end

function ChunkManager.isChunkLoaded(chunkKey)
	return ChunkManager.loadedChunks[chunkKey] ~= nil
end

function ChunkManager.loadChunk(x, z, generatorFunction)
	local key = ChunkManager.getChunkKey(x, z)

	if ChunkManager.isChunkLoaded(key) then
		return ChunkManager.loadedChunks[key]
	end

	local success, chunkData = pcall(function()
		return generatorFunction(x, z)
	end)

	if success and chunkData then
		ChunkManager.loadedChunks[key] = chunkData

		local chunkPart = Instance.new("Part")
		chunkPart.Name = "Chunk_" .. key
		chunkPart.Size = Vector3.new(ChunkManager.CHUNK_SIZE, 1, ChunkManager.CHUNK_SIZE)
		chunkPart.Position = Vector3.new(x + ChunkManager.CHUNK_HALF, 0.5, z + ChunkManager.CHUNK_HALF)
		chunkPart.Anchored = true
		chunkPart.CanCollide = false
		chunkPart.CanQuery = false
		chunkPart.Transparency = 1
		chunkPart.Parent = Workspace:WaitForChild("WorldChunks")

		chunkPart.ChunkData = chunkData

		task.delay(300, function()
			if ChunkManager.loadedChunks[key] then
				ChunkManager.unloadChunk(key)
			end
		end)

		return chunkData
	end

	warn("Falha ao carregar chunk em (" .. x .. ", " .. z .. "): " .. tostring(chunkData))
	return nil
end

function ChunkManager.unloadChunk(chunkKey)
	local chunkData = ChunkManager.loadedChunks[chunkKey]
	if not chunkData then
		return
	end

	local chunkPart = Workspace:FindFirstChild("Chunk_" .. chunkKey)
	if chunkPart then
		chunkPart:Destroy()
	end

	ChunkManager.loadedChunks[chunkKey] = nil
	print("Chunk descarregado: " .. chunkKey)
end

function ChunkManager.updateChunks()
	local player = Players.LocalPlayer
	if not player then
		return
	end
	local character = player.Character
	if not character then
		return
	end
	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if not rootPart then
		return
	end

	local playerX, playerZ = rootPart.Position.X, rootPart.Position.Z
	local loadedKeys = {}

	local loadRadius = 3
	for cx = -loadRadius, loadRadius do
		for cz = -loadRadius, loadRadius do
			local x = playerX + (cx * ChunkManager.CHUNK_SIZE)
			local z = playerZ + (cz * ChunkManager.CHUNK_SIZE)
			local key = ChunkManager.getChunkKey(x, z)

			if not ChunkManager.isChunkLoaded(key) then
				loadedKeys[key] = true
			end
		end
	end

	for key, _data in pairs(ChunkManager.loadedChunks) do
		local _, _, kx, kz = string.find(key, "cx_(%d+)_cz_(%d+)")
		if kx and kz then
			local kx_num = tonumber(kx)
			local kz_num = tonumber(kz)
			local dist = math.abs(kx_num - math.floor(playerX / ChunkManager.CHUNK_SIZE))
				+ math.abs(kz_num - math.floor(playerZ / ChunkManager.CHUNK_SIZE))
			if dist > loadRadius then
				ChunkManager.unloadChunk(key)
			end
		end
	end
end

task.spawn(function()
	while true do
		task.wait(2)
		pcall(function()
			ChunkManager.updateChunks()
		end)
	end
end)

return ChunkManager

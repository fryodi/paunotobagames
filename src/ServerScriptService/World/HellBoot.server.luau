-- Inicialização apenas no servidor em execução. Não regenera cenários salvos.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
if not RunService:IsServer() or not RunService:IsRunning() then
	return
end

local Config = require(script.Parent.HellConfig)
local Generator = require(script.Parent.HellGenerator)
local WorldSetup = require(script.Parent.WorldSetup)
local Valemir = require(script.Parent.ValemirGeneration)

local existing = Workspace:FindFirstChild(Config.RootFolder)
if existing then
	if
		existing ~= Generator.getHellFolder()
		or existing:GetAttribute("DimensionVersion") ~= Config.DimensionVersion
		or existing:GetAttribute("Center") ~= Config.Center
	then
		warn("Inferno não iniciado. A pasta existente foi preservada e precisa de revisão.")
		return
	end
else
	local bounds = Vector3.new(Config.Size, 128, Config.Size)
	local occupied = Workspace:GetPartBoundsInBox(CFrame.new(Config.Center), bounds)
	if #occupied > 0 then
		warn("Inferno não iniciado. Área ocupada por " .. occupied[1]:GetFullName())
		return
	end
	local data = Generator.generate(Valemir.seed)
	local valid, errors = Generator.validate(data)
	if not valid then
		warn("Falha na validação do Inferno. " .. table.concat(errors, ", "))
		return
	end
end

-- O abrigo de Valemir é montado por outro script no início da partida.
local CollectionService = game:GetService("CollectionService")
local deadline = time() + 8
while #CollectionService:GetTagged("HellReturn") == 0 and time() < deadline do
	task.wait(0.1)
end
local result = WorldSetup.setupHellMarkers()
if not result.markers then
	warn("Entrada no Inferno suspensa por falta de marcadores de fuga.")
	return
end
-- O serviço também revalida piso, retorno protegido e portal no instante da entrada.
Generator.getHellFolder():SetAttribute("EscapeReady", true)

--[[
	StaminaHud — barra de stamina em pixel art minimalista, no canto inferior esquerdo.
	Mesma linguagem visual dos slots do inventário: placa escura com borda e blocos chapados,
	sem gradientes e sem texto. O traço claro marca o custo do rolamento.
]]

local Players = game:GetService("Players")

local StaminaHud = {}
StaminaHud.__index = StaminaHud

local BORDER = Color3.fromRGB(30, 21, 28)
local PLATE = Color3.fromRGB(52, 36, 48)
local EMPTY = Color3.fromRGB(43, 29, 41)

local PALETTES = {
	Ok = { Base = Color3.fromRGB(122, 200, 72), Top = Color3.fromRGB(170, 238, 122) },
	Low = { Base = Color3.fromRGB(232, 170, 56), Top = Color3.fromRGB(250, 212, 122) },
	Exhausted = { Base = Color3.fromRGB(202, 72, 62), Top = Color3.fromRGB(240, 122, 106) },
}

local BORDER_PX = 3
local SEGMENT_GAP = 2
local SHADE_PX = 1

function StaminaHud.new(rollCost, ui)
	ui = ui or {}
	local left = ui.Left or 20
	local bottom = ui.Bottom or 20
	local width = ui.Width or 244
	local height = ui.Height or 24
	local count = ui.Segments or 20

	local innerWidth = width - BORDER_PX * 2
	local innerHeight = height - BORDER_PX * 2
	local segmentWidth = (innerWidth - SEGMENT_GAP * (count - 1)) / count

	local gui = Instance.new("ScreenGui")
	gui.Name = "StaminaHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 4

	local frame = Instance.new("Frame")
	frame.Name = "Bar"
	frame.AnchorPoint = Vector2.new(0, 1)
	frame.Position = UDim2.new(0, left, 1, -bottom)
	frame.Size = UDim2.fromOffset(width, height)
	frame.BackgroundColor3 = BORDER
	frame.BorderSizePixel = 0
	frame.Parent = gui

	local back = Instance.new("Frame")
	back.Name = "Track"
	back.Position = UDim2.fromOffset(BORDER_PX, BORDER_PX)
	back.Size = UDim2.new(1, -BORDER_PX * 2, 1, -BORDER_PX * 2)
	back.BackgroundColor3 = PLATE
	back.BorderSizePixel = 0
	back.ClipsDescendants = true
	back.Parent = frame

	local segments = {}
	for index = 1, count do
		local segment = Instance.new("Frame")
		segment.Name = ("Seg%d"):format(index)
		segment.Position = UDim2.fromOffset((index - 1) * (segmentWidth + SEGMENT_GAP), 0)
		segment.Size = UDim2.fromOffset(segmentWidth, innerHeight)
		segment.BackgroundColor3 = EMPTY
		segment.BorderSizePixel = 0
		segment.Parent = back

		local top = Instance.new("Frame")
		top.Name = "Top"
		top.Size = UDim2.new(1, 0, 0, SHADE_PX)
		top.BackgroundColor3 = EMPTY
		top.BorderSizePixel = 0
		top.Parent = segment

		segments[index] = { Frame = segment, Top = top }
	end

	local tick = Instance.new("Frame")
	tick.Name = "RollTick"
	tick.Position = UDim2.new(0, 0, 0, 1)
	tick.Size = UDim2.new(0, 2, 1, -2)
	tick.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	tick.BackgroundTransparency = 0.45
	tick.BorderSizePixel = 0
	tick.ZIndex = 6
	tick.Parent = back

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	return setmetatable({
		Gui = gui,
		Segments = segments,
		SegmentCount = count,
		Tick = tick,
		RollCost = rollCost,
		DisplayRatio = 0,
	}, StaminaHud)
end

function StaminaHud:Update(stamina, dt)
	if not stamina.Ready then
		return
	end

	local ratio = math.clamp(stamina.Current / stamina.Max, 0, 1)
	self.DisplayRatio += (ratio - self.DisplayRatio) * math.min(1, (dt or 0) * 12)
	if math.abs(self.DisplayRatio - ratio) < 0.002 then
		self.DisplayRatio = ratio
	end

	local palette = PALETTES.Ok
	if stamina.Exhausted then
		palette = PALETTES.Exhausted
	elseif stamina.Current < self.RollCost then
		palette = PALETTES.Low
	end

	local filled = self.DisplayRatio * self.SegmentCount
	for index, segment in ipairs(self.Segments) do
		local lit = index <= filled
		segment.Frame.BackgroundColor3 = lit and palette.Base or EMPTY
		segment.Top.BackgroundColor3 = lit and palette.Top or EMPTY
	end

	self.Tick.Position = UDim2.new(math.clamp(self.RollCost / stamina.Max, 0, 1), 0, 0, 1)
end

return StaminaHud

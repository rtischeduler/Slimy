-- The wall at the end of the biome, with a sign listing what opens it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Map = ReplicatedStorage:WaitForChild("Map")
local Config = require(Map:WaitForChild("MapConfig"))
local MapGenerator = require(Map:WaitForChild("MapGenerator"))
local Variants = require(ReplicatedStorage:WaitForChild("Slimes"):WaitForChild("SlimeVariants"))
local WeaponConfig = require(ReplicatedStorage:WaitForChild("Weapons"):WaitForChild("WeaponConfig"))
local player = Players.LocalPlayer

local function block(size, transparency)
	local part = Instance.new("Part")
	part.Anchored = true
	part.Size = size
	part.Transparency = transparency
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Color3.fromRGB(110, 225, 170)
	part.CastShadow = false
	return part
end

local wall = block(Vector3.new(600, 260, 2), 0.45)
local board = block(Vector3.new(24, 15, 0.2), 1)
board.CanCollide = false
board.CanQuery = false

local gui = Instance.new("SurfaceGui")
gui.Face = Enum.NormalId.Front
gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
gui.PixelsPerStud = 40
gui.LightInfluence = 0
gui.Parent = board

local back = Instance.new("Frame")
back.Size = UDim2.fromScale(1, 1)
back.BackgroundColor3 = Color3.fromRGB(20, 26, 34)
back.BackgroundTransparency = 0.2
back.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 40)
corner.Parent = back

local function line(y, height)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(0.05, y)
	label.Size = UDim2.fromScale(0.9, height)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Parent = back
	return label
end

local title = line(0.06, 0.22)
title.Text = "GATE LOCKED"
local bossLine = line(0.32, 0.15)
local killLine = line(0.49, 0.15)
local weaponLine = line(0.66, 0.15)
local holding = line(0.82, 0.11)

local GREEN, RED = Color3.fromRGB(120, 255, 140), Color3.fromRGB(255, 120, 110)

while true do
	local segment = player:GetAttribute("GateSegment")
	local need = segment and Variants.gate(segment)
	local seed = ReplicatedStorage:GetAttribute("MapSeed")
	if need and seed then
		local z = (segment + 1) * Config.ChunkLength * Config.ChunksPerBiome
		local trail = MapGenerator.trailAt(seed, z - 3)
		wall.CFrame = CFrame.new(0, 100, z + 1)
		board.CFrame = CFrame.new(trail.X, trail.Y + 10, z - 0.3)
		wall.Parent = workspace
		board.Parent = workspace

		local name = MapGenerator.biomeName(seed, z - 3):gsub("(%l)(%u)", "%1 %2")
		local beaten = player:GetAttribute("GateBoss")
		bossLine.Text = if beaten then `{name} King defeated` else `Defeat the {name} King`
		bossLine.TextColor3 = if beaten then GREEN else RED
		killLine.Visible = need.kills > 0
		weaponLine.Visible = need.tier > 0

		local kills = math.min(player:GetAttribute("GateKills") or 0, need.kills)
		local weapon = WeaponConfig.get(player:GetAttribute("Weapon"))
		local tier = weapon and table.find(WeaponConfig.Materials, weapon.material) or 0
		killLine.Text = `Slimes defeated: {kills} / {need.kills}`
		killLine.TextColor3 = if kills >= need.kills then GREEN else RED
		weaponLine.Text = if need.tier > 0 then `Equip a {WeaponConfig.Materials[need.tier].name} weapon or better` else ""
		weaponLine.TextColor3 = if tier >= need.tier then GREEN else RED
		holding.Text = `Holding: {if weapon then weapon.name else "nothing"}`
	else
		wall.Parent = nil
		board.Parent = nil
	end
	task.wait(0.2)
end

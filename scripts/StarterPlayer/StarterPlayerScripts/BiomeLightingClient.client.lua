local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Map = ReplicatedStorage:WaitForChild("Map")
local MapGenerator = require(Map:WaitForChild("MapGenerator"))
local BiomeLighting = require(Map:WaitForChild("BiomeLighting"))

local function waitFor(attribute)
	while not ReplicatedStorage:GetAttribute(attribute) do
		ReplicatedStorage:GetAttributeChangedSignal(attribute):Wait()
	end
	return ReplicatedStorage:GetAttribute(attribute)
end

local seed = waitFor("MapSeed")
waitFor("LightingReady")

local TRANSITION = TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

local player = Players.LocalPlayer

for _, child in Lighting:GetChildren() do
	if child:IsA("Atmosphere") then
		child:Destroy()
	end
end

local atmosphere = Instance.new("Atmosphere")
atmosphere.Name = "BiomeAtmosphere"
atmosphere.Parent = Lighting

local function effect(className)
	local instance = Lighting:FindFirstChildOfClass(className)
	if not instance then
		instance = Instance.new(className)
		instance.Parent = Lighting
	end
	return instance
end

local targets = {
	Lighting = Lighting,
	Atmosphere = atmosphere,
	ColorCorrectionEffect = effect("ColorCorrectionEffect"),
	BloomEffect = effect("BloomEffect"),
	SunRaysEffect = effect("SunRaysEffect"),
}

local function apply(preset, instant)
	for key, goal in preset do
		local instance = targets[key]
		if instant then
			for property, value in goal do
				instance[property] = value
			end
		else
			TweenService:Create(instance, TRANSITION, goal):Play()
		end
	end
end

local function position()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		return root.Position
	end
	local camera = workspace.CurrentCamera
	return camera and camera.CFrame.Position
end

local current = nil

while true do
	local point = position()
	if point then
		local biome = MapGenerator.biomeName(seed, point.Z)
		if biome ~= current then
			apply(BiomeLighting[biome], current == nil)
			current = biome
		end
	end
	task.wait(0.1)
end

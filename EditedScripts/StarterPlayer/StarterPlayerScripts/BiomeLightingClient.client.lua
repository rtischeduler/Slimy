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

local Biomes = require(Map:WaitForChild("Biomes"))
local skyModule = Map:WaitForChild("SkyboxIds", 10)
local skies = if skyModule then require(skyModule) else {}
local sky = effect("Sky")

local function setSky(biome)
	local faces = skies[biome]
	if not faces then
		-- planets: an empty black sky full of stars
		if Biomes.PlanetInfo[biome] then
			for _, face in { "Bk", "Dn", "Ft", "Lf", "Rt", "Up" } do
				sky["Skybox" .. face] = ""
			end
			sky.StarCount = 5000
		end
		return
	end
	sky.SkyboxOrientation = Vector3.zero
	sky.StarCount = 0
	for face, id in faces do
		sky["Skybox" .. face] = "rbxassetid://" .. id
	end
end

task.spawn(function()
	local images = {}
	for _, faces in skies do
		for _, id in faces do
			table.insert(images, "rbxassetid://" .. id)
		end
	end
	game:GetService("ContentProvider"):PreloadAsync(images)
end)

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
			if current == nil then
				setSky(biome)
			else
				-- swap halfway through the lighting tween
				task.delay(TRANSITION.Time / 2, function()
					if current == biome then
						setSky(biome)
					end
				end)
			end
			current = biome
		end
	end
	task.wait(0.1)
end

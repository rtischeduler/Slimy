local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Map = ReplicatedStorage:WaitForChild("Map")
local MapGenerator = require(Map:WaitForChild("MapGenerator"))
local GameAudio = require(ReplicatedStorage:WaitForChild("GameAudio", 10))

while not ReplicatedStorage:GetAttribute("MapSeed") do
	ReplicatedStorage:GetAttributeChangedSignal("MapSeed"):Wait()
end

local seed = ReplicatedStorage:GetAttribute("MapSeed")

local FADE = 2.5
local VOLUME = 0.5
local DEFAULT = 9043828640
local TRACKS = {
	Meadow = 9043828640,
	Snowfield = 1836686862,
	Autumn = 9047104336,
	Swamp = 108375222944213,
	Beach = DEFAULT,
	Forest = DEFAULT,
	Peaks = DEFAULT,
	Desert = DEFAULT,
	CherryBlossom = DEFAULT,
	Volcano = DEFAULT,
	CrystalCaves = DEFAULT,
	MushroomGrove = DEFAULT,
	CandyLand = DEFAULT,
}

local sounds = {}

local function track(biome)
	local id = TRACKS[require(ReplicatedStorage.Map.Biomes).base(biome)] or DEFAULT
	local sound = sounds[id]
	if not sound then
		sound = Instance.new("Sound")
		sound.Name = "Music" .. id
		sound.SoundId = "rbxassetid://" .. id
		sound.Volume = VOLUME
		sound.Looped = true
		sound:SetAttribute("Kind", "music")
		sounds[id] = sound
	end
	return sound
end

local player = Players.LocalPlayer

while true do
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		GameAudio.music(track(MapGenerator.biomeName(seed, root.Position.Z)), { fade = FADE })
	end
	task.wait(0.25)
end

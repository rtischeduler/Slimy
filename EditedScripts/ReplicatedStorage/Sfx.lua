local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameAudio = require(ReplicatedStorage:WaitForChild("GameAudio"))

local SOUNDS = {
	Swing = { id = 123796710194563, volume = 0.6, cooldown = 0 },
	Hit = { id = 136811265205147, volume = 0.7, cooldown = 0.05 },
}
local LOWEST, HIGHEST = 0.9, 1.12

local Sfx = {}

local random = Random.new()
local templates = {}
local list = {}

for name, info in SOUNDS do
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = "rbxassetid://" .. info.id
	sound.Volume = info.volume
	templates[name] = sound
	table.insert(list, sound)
end

task.spawn(function()
	pcall(ContentProvider.PreloadAsync, ContentProvider, list)
end)

function Sfx.play(name, at)
	GameAudio.play(templates[name], {
		at = at,
		pitch = random:NextNumber(LOWEST, HIGHEST),
		cooldown = SOUNDS[name].cooldown,
	})
end

return Sfx

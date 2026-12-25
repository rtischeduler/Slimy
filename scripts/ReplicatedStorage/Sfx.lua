local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameAudio = require(ReplicatedStorage:WaitForChild("GameAudio"))

local SOUNDS = {
	Swing = { id = 123796710194563, volume = 0.6, cooldown = 0 },
	Hit = { id = 136811265205147, volume = 0.7, cooldown = 0.05 },
	SlimeSplat = { id = 9120589933, volume = 0.45, cooldown = 0.06, pitch = 1, spread = 0.12 },
	SlimeJump = { id = 18640055913, volume = 0.4, cooldown = 0.06, pitch = 1, spread = 0.12 },
	CoinPickup = { id = 935658780, volume = 0.5, cooldown = 0.05 },
	CoinBalance = { id = 607665037, volume = 0.5, cooldown = 0.05 },
	Click = { id = 124993589864467, volume = 0.5, cooldown = 0.05, pitch = 1, spread = 0.04 },
	Hover = { id = 124993589864467, volume = 0.25, cooldown = 0.05, pitch = 1.45, spread = 0.04 },
	Close = { id = 124993589864467, volume = 0.5, cooldown = 0.05, pitch = 0.7, spread = 0.04 },
}
SOUNDS.Eruption = { id = 124118501165066, volume = 1, cooldown = 0.2, pitch = 1, spread = 0.08, range = 110 }
SOUNDS.LavaBurn = { id = 115314740710185, volume = 0.6, cooldown = 0.35, pitch = 1, spread = 0.1 }
SOUNDS.LavaBubble = { id = 318794788, volume = 0.3, cooldown = 0, pitch = 1, spread = 0, looped = true }
SOUNDS.Rustle = { id = 100303349931924, volume = 0.7, cooldown = 0.1, pitch = 1, spread = 0.1 }
SOUNDS.WaterSplash = { id = 126105529228330, volume = 0.7, cooldown = 0.1, pitch = 1, spread = 0.1 }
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
	sound.Looped = info.looped == true
	templates[name] = sound
	table.insert(list, sound)
end

task.spawn(function()
	pcall(ContentProvider.PreloadAsync, ContentProvider, list)
end)

function Sfx.play(name, at)
	local info = SOUNDS[name]
	local pitch = if info.pitch
		then info.pitch * random:NextNumber(1 - info.spread, 1 + info.spread)
		else random:NextNumber(LOWEST, HIGHEST)
	return GameAudio.play(templates[name], { at = at, pitch = pitch, cooldown = info.cooldown, range = info.range })
end

return Sfx

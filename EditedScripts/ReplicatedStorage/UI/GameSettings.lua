-- The player's options, shared by every client script and saved by the server.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameSettings = {}

GameSettings.FlashColors = {
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(255, 70, 70),
	Color3.fromRGB(255, 220, 60),
	Color3.fromRGB(100, 240, 110),
	Color3.fromRGB(80, 210, 255),
	Color3.fromRGB(255, 110, 200),
}

local values = { master = 1, music = 1, sfx = 1, vfx = true, indicators = true, flash = true, flashColor = 1 }

local signal = Instance.new("BindableEvent")
GameSettings.Changed = signal.Event -- fires with (key, value)

local BUSES = { Music = "music", SFX = "sfx", UI = "sfx", Character = "sfx", Environmental = "sfx" }
local audio = ReplicatedStorage:WaitForChild("GameAudio")
local base = {} -- the game's own level for each bus, in dB
for bus in BUSES do
	base[bus] = audio:GetAttribute("Level_" .. bus) or 0
end

local function mix()
	for bus, key in BUSES do
		local volume = values.master * values[key]
		audio:SetAttribute("Level_" .. bus, base[bus] + 20 * math.log10(math.max(volume, 0.00001)))
	end
end

function GameSettings.get(key)
	return values[key]
end

function GameSettings.flashColor()
	return GameSettings.FlashColors[values.flashColor] or GameSettings.FlashColors[1]
end

local function apply(key, value)
	if type(value) ~= type(values[key]) or values[key] == value then
		return false
	end
	values[key] = value
	if key == "master" or key == "music" or key == "sfx" then
		mix()
	end
	signal:Fire(key, value)
	return true
end

local touched = false
local pending = false

function GameSettings.set(key, value)
	if not apply(key, value) then
		return
	end
	touched = true
	if pending then
		return
	end
	pending = true
	task.delay(1, function() -- one save for a whole slider drag
		pending = false
		local remote = ReplicatedStorage:FindFirstChild("SaveSettings")
		if remote then
			remote:FireServer(values)
		end
	end)
end

local player = Players.LocalPlayer
local function restore()
	local saved = player:GetAttribute("SavedSettings")
	if not saved or touched then
		return
	end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, saved)
	if ok then
		for key, value in data do
			apply(key, value)
		end
	end
end
player:GetAttributeChangedSignal("SavedSettings"):Connect(restore)
restore()

return GameSettings

-- Freezes your character while a menu is open.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("MenuPause")
local menus = player:WaitForChild("PlayerGui"):WaitForChild("Menus")
local frozen = nil -- the root this script anchored

local function apply()
	-- "Board" is the leaderboard window
	local open = menus:GetAttribute("Open") == true or menus:GetAttribute("Board") == true
	remote:FireServer(open)
	if frozen then
		frozen.Anchored = false
		frozen = nil
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if open and root and not root.Anchored then
		root.Anchored = true
		frozen = root
	end
end

menus:GetAttributeChangedSignal("Open"):Connect(apply)
menus:GetAttributeChangedSignal("Board"):Connect(apply)
player.CharacterAdded:Connect(function(character)
	character:WaitForChild("HumanoidRootPart")
	apply()
end)
apply()

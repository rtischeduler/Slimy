local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local BACK = { X = true, Back = true, Close = true, Cancel = true }

local watched = setmetatable({}, { __mode = "k" })

local function goesBack(button)
	if button:IsA("TextButton") and BACK[button.Text] then
		return true
	end
	for _, child in button:GetChildren() do
		if child:IsA("TextLabel") and BACK[child.Text] then
			return true
		end
	end
	return false
end

local function watch(button)
	if watched[button] or button:GetAttribute("Still") or button:FindFirstAncestor("TouchGui") then
		return
	end
	watched[button] = true

	button.MouseEnter:Connect(function()
		if button.Active and UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch then
			Sfx.play("Hover")
		end
	end)
	button.Activated:Connect(function()
		if button.Active and not button:GetAttribute("Silent") then
			Sfx.play(if goesBack(button) then "Close" else "Click")
		end
	end)
end

local function add(object)
	if object:IsA("GuiButton") then
		task.defer(watch, object)
	end
end

playerGui.DescendantAdded:Connect(add)
for _, object in playerGui:GetDescendants() do
	add(object)
end

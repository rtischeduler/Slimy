-- Tracks who has a menu open, and how far along each player is.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remote = Instance.new("RemoteEvent")
remote.Name = "MenuPause"
remote.Parent = ReplicatedStorage

remote.OnServerEvent:Connect(function(player, paused)
	player:SetAttribute("Paused", paused == true)
end)

-- clients may not have far characters streamed in, so the server shares positions
while true do
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			player:SetAttribute("TrackZ", math.floor(root.Position.Z))
		end
	end
	task.wait(0.5)
end

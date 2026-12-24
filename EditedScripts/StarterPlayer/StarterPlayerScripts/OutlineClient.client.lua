local Players = game:GetService("Players")

local BLACK = Color3.new(0, 0, 0)

-- Kept apart from what they outline, because some of those models get cleared.
local holder = Instance.new("Folder")
holder.Name = "Outlines"
holder.Parent = workspace

local function outline(target)
	local highlight = Instance.new("Highlight")
	highlight.Name = target.Name .. "Outline"
	highlight.FillTransparency = 1
	highlight.OutlineColor = BLACK
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Adornee = target
	highlight.Parent = holder
	return highlight
end

-- Roblox only draws about 31 highlights, so each kind of thing shares one.
for _, name in { "Scenery", "CoinVisuals", "PetJar", "Clouds", "SlimeVisuals" } do
	task.spawn(function()
		local target = workspace:WaitForChild(name, 30)
		if target then
			outline(target)
		else
			warn("Nothing to outline called " .. name)
		end
	end)
end

local function watch(player)
	local current
	local function added(character)
		if current then
			current:Destroy()
		end
		current = outline(character)
	end
	player.CharacterAdded:Connect(added)
	player.CharacterRemoving:Connect(function()
		if current then
			current:Destroy()
			current = nil
		end
	end)
	if player.Character then
		added(player.Character)
	end
end

Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	watch(player)
end

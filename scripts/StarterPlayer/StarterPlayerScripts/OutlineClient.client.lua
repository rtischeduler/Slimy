-- Highlights ignore the atmosphere, so outlines are faded here by distance.
local Players = game:GetService("Players")

local BLACK = Color3.new(0, 0, 0)
-- Nearest first. Past the last distance there is no outline.
local BANDS = {
	{ reach = 55, fade = 0 },
	{ reach = 85, fade = 0.35 },
	{ reach = 120, fade = 0.65 },
	{ reach = 160, fade = 0.85 },
}

local holder = Instance.new("Folder")
holder.Name = "Outlines"
holder.Parent = workspace

local function outline(target, fade)
	local highlight = Instance.new("Highlight")
	highlight.Name = target.Name .. "Outline"
	highlight.FillTransparency = 1
	highlight.OutlineColor = BLACK
	highlight.OutlineTransparency = fade
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Adornee = target
	highlight.Parent = holder
	return highlight
end

-- One model and one highlight per distance band (Roblox only draws about 31).
for index, band in BANDS do
	band.model = Instance.new("Model")
	band.model.Name = "OutlineBand" .. index
	band.model.Parent = workspace
	outline(band.model, band.fade)
end

local function bandAt(distance)
	for _, band in BANDS do
		if distance < band.reach then
			return band
		end
	end
	return nil
end

-- Distance to the nearest side of a part, so large clusters are judged fairly.
local function distanceTo(part, point)
	local half = part.Size / 2
	local offset = point - part.Position
	local gap = Vector3.new(math.max(math.abs(offset.X) - half.X, 0), 0, math.max(math.abs(offset.Z) - half.Z, 0))
	return gap.Magnitude
end

local function place(part, home, point)
	-- Stored on the part itself, so it can always find its way back.
	part:SetAttribute("Home", home.Name)
	local band = bandAt(distanceTo(part, point))
	local parent = if band then band.model else home
	if part.Parent ~= parent then
		part.Parent = parent
	end
end

local SOURCES = {
	Scenery = function()
		return true
	end,
	CoinVisuals = function()
		return true
	end,
	-- Only slimes and pets, not the splash particles that share their model.
	SlimeVisuals = function(part)
		return part:FindFirstChild("Health") ~= nil
	end,
}

local function characterFade(player, current, point)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	if not current[player] or current[player].Adornee ~= character then
		if current[player] then
			current[player]:Destroy()
		end
		current[player] = outline(character, 0)
	end
	local band = bandAt((root.Position - point).Magnitude)
	current[player].OutlineTransparency = if band then band.fade else 1
end

local characters = {}
Players.PlayerRemoving:Connect(function(player)
	if characters[player] then
		characters[player]:Destroy()
		characters[player] = nil
	end
end)

task.spawn(function()
	local jar = workspace:WaitForChild("PetJar", 30)
	if jar then
		outline(jar, 0)
	end
end)

local me = Players.LocalPlayer

while true do
	local camera = workspace.CurrentCamera
	local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	-- Measure from your character, so zooming the camera doesn't change outlines.
	local point = if root then root.Position elseif camera then camera.CFrame.Position else Vector3.zero

	for name, wanted in SOURCES do
		local home = workspace:FindFirstChild(name)
		if home then
			for _, part in home:GetChildren() do
				if part:IsA("BasePart") and wanted(part) then
					place(part, home, point)
				end
			end
		end
	end
	for _, band in BANDS do
		for _, part in band.model:GetChildren() do
			local home = workspace:FindFirstChild(part:GetAttribute("Home"))
			if home then
				place(part, home, point)
			end
		end
	end
	for _, player in Players:GetPlayers() do
		characterFade(player, characters, point)
	end
	task.wait(0.2)
end

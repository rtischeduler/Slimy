-- Each planet is its own world: only the one you are in gets drawn.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Map = ReplicatedStorage:WaitForChild("Map")
local Config = require(Map:WaitForChild("MapConfig"))
local Biomes = require(Map:WaitForChild("Biomes"))

local player = Players.LocalPlayer
local SEGMENT = Config.ChunkLength * Config.ChunksPerBiome
local FIRST_PLANET = #Biomes.Order

-- all of Earth is one world, then one per planet
local function worldOf(segment)
	return if segment < FIRST_PLANET then 0 else segment
end

local function segmentOf(z)
	return math.max(math.floor(z / SEGMENT), 0)
end

local shown = 0

local function update(item)
	local camera = workspace.CurrentCamera
	if (camera and item:IsDescendantOf(camera)) or item:FindFirstAncestor("RocketFx") then
		return
	end
	if item:IsA("BasePart") then
		local segment = item:GetAttribute("Segment") or segmentOf(item.Position.Z)
		if worldOf(segment) ~= shown then
			item:SetAttribute("WorldHidden", true)
			item.LocalTransparencyModifier = 1
		elseif item:GetAttribute("WorldHidden") then
			item:SetAttribute("WorldHidden", nil)
			item.LocalTransparencyModifier = 0
		end
		return
	end
	local billboard = item:IsA("BillboardGui")
	if not (billboard or item:IsA("SurfaceGui") or item:IsA("ParticleEmitter") or item:IsA("Beam")) then
		return
	end
	local holder = item:FindFirstAncestorWhichIsA("BasePart")
	if (billboard or item:IsA("SurfaceGui")) and item.Adornee then
		holder = item.Adornee
	end
	if not holder or not holder:IsA("BasePart") then
		return
	end
	local away = worldOf(segmentOf(holder.Position.Z)) ~= shown
	if billboard then
		-- the slimes switch their bars on every frame, so shrink the range instead
		if away then
			if item:GetAttribute("WorldRange") == nil then
				item:SetAttribute("WorldRange", item.MaxDistance)
			end
			item.MaxDistance = 0.01
		elseif item:GetAttribute("WorldRange") ~= nil then
			item.MaxDistance = item:GetAttribute("WorldRange")
			item:SetAttribute("WorldRange", nil)
		end
	elseif away and item.Enabled then
		item:SetAttribute("WorldHidden", true)
		item.Enabled = false
	elseif not away and item:GetAttribute("WorldHidden") then
		item:SetAttribute("WorldHidden", nil)
		item.Enabled = true
	end
end

workspace.DescendantAdded:Connect(function(item)
	task.defer(update, item)
end)

-- planets have nothing behind them, so close off the back edge
local backWall = Instance.new("Part")
backWall.Anchored = true
backWall.Transparency = 1
backWall.Size = Vector3.new(600, 260, 2)

while true do
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local view = player:GetAttribute("ViewSegment") or (root and segmentOf(root.Position.Z))
	if view then
		shown = worldOf(view)
		if view >= FIRST_PLANET then
			backWall.CFrame = CFrame.new(0, 100, view * SEGMENT - 1)
			backWall.Parent = workspace
		else
			backWall.Parent = nil
		end
		for _, item in workspace:GetDescendants() do
			update(item)
		end
	end
	-- wake at once when the rocket changes the view
	local waited = 0
	repeat
		waited += task.wait()
	until waited >= 0.25 or (player:GetAttribute("ViewSegment") or view) ~= view
end

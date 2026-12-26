local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Map = ReplicatedStorage:WaitForChild("Map")
local MapGenerator = require(Map:WaitForChild("MapGenerator"))
local Config = require(Map:WaitForChild("MapConfig"))

while not ReplicatedStorage:GetAttribute("MapSeed") do
	ReplicatedStorage:GetAttributeChangedSignal("MapSeed"):Wait()
end

local MeshStore = require(ReplicatedStorage:WaitForChild("Meshes"):WaitForChild("MeshStore"))
local MeshShapes = require(ReplicatedStorage:WaitForChild("Meshes"):WaitForChild("MeshShapes"))

local seed = ReplicatedStorage:GetAttribute("MapSeed")

local folder = Instance.new("Folder")
folder.Name = "TrailVisuals"
folder.Parent = workspace

-- Trees, rocks and arches live apart from the ground so they can be outlined.
local scenery = workspace:FindFirstChild("Scenery")
if not scenery then
	scenery = Instance.new("Model")
	scenery.Name = "Scenery"
	scenery.Parent = workspace
end

local function reveal(model)
	local function show(part)
		if part:IsA("WedgePart") then
			part.Transparency = 0
		end
	end
	model.DescendantAdded:Connect(show)
	for _, part in model:GetDescendants() do
		show(part)
	end
end

local visuals = {}
local queue = {}

local function build(model)
	task.wait()
	local data = MapGenerator.generate(seed, model:GetAttribute("Index"))

	local group = Instance.new("Model")
	group.Name = model.Name
	local props = {}
	local ground = {}
	local ok, message = pcall(function()
		local pieces = MeshShapes.chunk(seed, model:GetAttribute("Index"), data)
		local waiting = #pieces
		local failure = nil
		for _, piece in pieces do
			task.spawn(function()
				local made, part, center = pcall(MeshStore.part, piece.name, piece.triangles)
				if made then
					part.CFrame = CFrame.new(center)
					table.insert(if piece.ground then ground else props, part)
				else
					failure = part
				end
				waiting -= 1
			end)
		end
		while waiting > 0 do
			task.wait()
		end
		if failure then
			error(failure)
		end
		local apron = data.apron
		if apron then
			-- carry the sea on past the edge so it never ends in a straight line nearby
			for _, layer in { { 2, Config.SeaFloor - 1.5, apron.bed, 0 }, { 1, -0.5, apron.water, 0.3 } } do
				local sea = Instance.new("Part")
				sea.Anchored = true
				sea.CanCollide = false
				sea.CanTouch = false
				sea.CanQuery = false
				sea.CastShadow = false
				sea.Material = Enum.Material.SmoothPlastic
				sea.Size = Vector3.new(1200, layer[1], 700)
				sea.CFrame = CFrame.new(0, layer[2], apron.edge + apron.direction * 350)
				sea.Color = layer[3]
				sea.Transparency = layer[4]
				table.insert(ground, sea)
			end
		end
	end)

	if ok and model.Parent then
		local segment = model:GetAttribute("Index") // Config.ChunksPerBiome
		for _, list in { ground, props } do
			for _, part in list do
				part:SetAttribute("Segment", segment)
			end
		end
		for _, part in ground do
			part.Parent = group
		end
		group.Parent = folder
		for _, part in props do
			part.Parent = scenery
		end
		table.insert(props, group)
		visuals[model] = props
		return
	end
	for _, list in { ground, props, { group } } do
		for _, item in list do
			item:Destroy()
		end
	end
	if not ok then
		warn("Trail meshes unavailable, showing plain parts instead: " .. tostring(message))
		reveal(model)
	end
end

local trail = workspace:WaitForChild("Trail")

trail.ChildAdded:Connect(function(model)
	table.insert(queue, model)
end)

trail.ChildRemoved:Connect(function(model)
	if visuals[model] then
		for _, item in visuals[model] do
			item:Destroy()
		end
		visuals[model] = nil
	end
end)

for _, model in trail:GetChildren() do
	table.insert(queue, model)
end

local function nearest()
	local camera = workspace.CurrentCamera
	local z = if camera then camera.CFrame.Position.Z else 0
	local best, closest = nil, math.huge
	for order, model in queue do
		local middle = ((model:GetAttribute("Index") or 0) + 0.5) * Config.ChunkLength
		local distance = math.abs(middle - z)
		if distance < closest then
			best, closest = order, distance
		end
	end
	return best and table.remove(queue, best)
end

while true do
	local model = nearest()
	if model then
		if model.Parent == trail and not model:GetAttribute("Baked") then
			build(model)
		end
	else
		task.wait(0.2)
	end
end

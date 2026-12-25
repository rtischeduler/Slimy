local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Map = ReplicatedStorage:WaitForChild("Map")
local MapGenerator = require(Map:WaitForChild("MapGenerator"))
local Config = require(Map:WaitForChild("MapConfig"))

while not ReplicatedStorage:GetAttribute("MapSeed") do
	ReplicatedStorage:GetAttributeChangedSignal("MapSeed"):Wait()
end

local seed = ReplicatedStorage:GetAttribute("MapSeed")
local MAX_TRIANGLES = 18000

local folder = Instance.new("Folder")
folder.Name = "TrailVisuals"
folder.Parent = workspace

-- Trees, rocks and arches live apart from the ground so they can be outlined.
local scenery = Instance.new("Model")
scenery.Name = "Scenery"
scenery.Parent = workspace

local function meshPart(triangles, first, last)
	local mesh = AssetService:CreateEditableMesh()
	assert(mesh, "EditableMesh memory budget exceeded")

	local colorIds = {}
	local low = Vector3.one * math.huge
	local high = -low

	for i = first, last do
		local tri = triangles[i]
		low = low:Min(tri[1]):Min(tri[2]):Min(tri[3])
		high = high:Max(tri[1]):Max(tri[2]):Max(tri[3])
	end
	local center = (low + high) / 2

	for i = first, last do
		local tri = triangles[i]
		local a, b, c = tri[1] - center, tri[2] - center, tri[3] - center
		local face = mesh:AddTriangle(mesh:AddVertex(a), mesh:AddVertex(b), mesh:AddVertex(c))

		local colorId = colorIds[tri[4]]
		if not colorId then
			colorId = mesh:AddColor(tri[4], 1)
			colorIds[tri[4]] = colorId
		end
		mesh:SetFaceColors(face, { colorId, colorId, colorId })

		local normalId = mesh:AddNormal((b - a):Cross(c - a).Unit)
		mesh:SetFaceNormals(face, { normalId, normalId, normalId })
	end

	local content = Content.fromObject(mesh)
	local baked = false
	pcall(function()
		local result, stored = AssetService:CreateDataModelContentAsync(content)
		if result == Enum.CreateContentResult.Success then
			content = stored
			baked = true
		end
	end)

	local part = AssetService:CreateMeshPartAsync(content, {
		CollisionFidelity = Enum.CollisionFidelity.Box,
	})
	if baked then
		mesh:Destroy()
	else
		part.Destroying:Connect(function()
			mesh:Destroy()
		end)
	end

	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Color3.new(1, 1, 1)
	part.CFrame = CFrame.new(center)
	return part
end

local CELL = 36

-- Groups whole props by where they stand, so near and far ones can be told apart.
local function cells(decor, marks)
	local grouped = {}
	local first = 1
	for _, last in marks do
		if last >= first then
			local point = decor[first][1]
			local id = math.floor(point.X / CELL) .. "," .. math.floor(point.Z / CELL)
			grouped[id] = grouped[id] or {}
			table.move(decor, first, last, #grouped[id] + 1, grouped[id])
			first = last + 1
		end
	end
	return grouped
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
	local data = MapGenerator.generate(seed, model:GetAttribute("Index"))
	local triangles = data.terrain

	local group = Instance.new("Model")
	group.Name = model.Name
	local props = {}
	local built = 0
	local function add(list, parts)
		for first = 1, #list, MAX_TRIANGLES do
			table.insert(parts, meshPart(list, first, math.min(first + MAX_TRIANGLES - 1, #list)))
			built += 1
			if built % 4 == 0 then
				task.wait()
			end
		end
	end
	local ground = {}
	local ok, message = pcall(function()
		add(triangles, ground)
		local apron = data.apron
		if apron then
			add(apron.triangles, ground)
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
		for _, list in cells(data.decor, data.marks) do
			add(list, props)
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
		if model.Parent == trail then
			build(model)
		end
	else
		task.wait(0.2)
	end
end

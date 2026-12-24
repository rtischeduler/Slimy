local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Map = ReplicatedStorage:WaitForChild("Map")
local MapGenerator = require(Map:WaitForChild("MapGenerator"))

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
	local props = Instance.new("Model")
	props.Name = model.Name
	local ok, message = pcall(function()
		for _, pair in { { triangles, group }, { data.decor, props } } do
			local list, target = pair[1], pair[2]
			for first = 1, #list, MAX_TRIANGLES do
				meshPart(list, first, math.min(first + MAX_TRIANGLES - 1, #list)).Parent = target
				task.wait()
			end
		end
	end)

	if not ok then
		group:Destroy()
		props:Destroy()
		warn("Trail meshes unavailable, showing plain parts instead: " .. tostring(message))
		reveal(model)
	elseif model.Parent then
		group.Parent = folder
		props.Parent = scenery
		visuals[model] = { group, props }
	else
		group:Destroy()
		props:Destroy()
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

while true do
	local model = table.remove(queue, 1)
	if model then
		if model.Parent == trail then
			build(model)
		end
	else
		task.wait(0.2)
	end
end

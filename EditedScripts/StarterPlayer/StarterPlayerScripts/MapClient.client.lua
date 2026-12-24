local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Map = ReplicatedStorage:WaitForChild("Map")
local Config = require(Map:WaitForChild("MapConfig"))
local MapGenerator = require(Map:WaitForChild("MapGenerator"))

while not ReplicatedStorage:GetAttribute("MapSeed") do
	ReplicatedStorage:GetAttributeChangedSignal("MapSeed"):Wait()
end

local MAX_TRIANGLES = 15000

local folder = Instance.new("Folder")
folder.Name = "MapVisuals"
folder.Parent = workspace

local function buildMesh(name, triangles, first, last)
	local mesh = AssetService:CreateEditableMesh()
	assert(mesh, "EditableMesh memory budget exceeded")

	local colorIds = {}
	local low = Vector3.one * math.huge
	local high = -low

	for index = first, last do
		local tri = triangles[index]
		local a, b, c = tri[1], tri[2], tri[3]
		local face = mesh:AddTriangle(mesh:AddVertex(a), mesh:AddVertex(b), mesh:AddVertex(c))

		local colorId = colorIds[tri[4]]
		if not colorId then
			colorId = mesh:AddColor(Config.Palette[tri[4]], 1)
			colorIds[tri[4]] = colorId
		end
		mesh:SetFaceColors(face, { colorId, colorId, colorId })

		local normalId = mesh:AddNormal((b - a):Cross(c - a).Unit)
		mesh:SetFaceNormals(face, { normalId, normalId, normalId })

		low = low:Min(a):Min(b):Min(c)
		high = high:Max(a):Max(b):Max(c)
	end

	local part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), {
		CollisionFidelity = Enum.CollisionFidelity.Box,
	})
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Color3.new(1, 1, 1)
	part.CFrame = CFrame.new((low + high) / 2)
	part.Parent = folder
end

local function buildLayer(name, triangles)
	for first = 1, #triangles, MAX_TRIANGLES do
		buildMesh(name, triangles, first, math.min(first + MAX_TRIANGLES - 1, #triangles))
		task.wait()
	end
end

local function showCollision()
	local model = workspace:WaitForChild("MapCollision")
	local function reveal(part)
		if part:IsA("WedgePart") then
			part.Transparency = 0
		end
	end
	model.DescendantAdded:Connect(reveal)
	for _, part in model:GetDescendants() do
		reveal(part)
	end
end

local ok, message = pcall(function()
	local data = MapGenerator.generate(ReplicatedStorage:GetAttribute("MapSeed"))
	buildLayer("Terrain", data.terrain)
	buildLayer("Decor", data.decor)
end)

if not ok then
	warn("Map meshes unavailable, showing plain parts instead: " .. tostring(message))
	folder:ClearAllChildren()
	showCollision()
end

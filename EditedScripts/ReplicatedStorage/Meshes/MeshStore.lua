local AssetService = game:GetService("AssetService")

local MeshStore = {}

local module = script.Parent:FindFirstChild("MeshIds")
local ids = if module then require(module) else {}
local started = os.clock()

local function pause()
	if os.clock() - started > 0.006 then
		task.wait()
		started = os.clock()
	end
end

MeshStore.pause = pause

function MeshStore.bounds(triangles)
	local low = Vector3.one * math.huge
	local high = -low
	for _, tri in triangles do
		low = low:Min(tri[1]):Min(tri[2]):Min(tri[3])
		high = high:Max(tri[1]):Max(tri[2]):Max(tri[3])
	end
	return (low + high) / 2, high - low
end

function MeshStore.editable(triangles, options)
	options = options or {}
	local center, size = MeshStore.bounds(triangles)
	local mesh = AssetService:CreateEditableMesh()
	assert(mesh, "EditableMesh memory budget exceeded")
	local colorIds = {}
	local uv = options.uv
	for index, tri in triangles do
		if index % 100 == 0 then
			pause()
		end
		local a, b, c = tri[1] - center, tri[2] - center, tri[3] - center
		local cross = (b - a):Cross(c - a)
		if cross.Magnitude < 0.0001 then
			continue
		end
		local face = mesh:AddTriangle(mesh:AddVertex(a), mesh:AddVertex(b), mesh:AddVertex(c))
		local normal = mesh:AddNormal(cross.Unit)
		mesh:SetFaceNormals(face, { normal, normal, normal })
		if options.colored ~= false then
			local key = tri[4]:ToHex()
			local color = colorIds[key]
			if not color then
				color = mesh:AddColor(tri[4], 1)
				colorIds[key] = color
			end
			mesh:SetFaceColors(face, { color, color, color })
		end
		if uv then
			local corners = {}
			for i, p in { a, b, c } do
				local u = math.clamp(p.Z / size.Z + 0.5, 0.5 / uv.X, 1 - 0.5 / uv.X)
				local v = math.clamp(0.5 - p.Y / size.Y, 0.5 / uv.Y, 1 - 0.5 / uv.Y)
				corners[i] = mesh:AddUV(Vector2.new(u, v))
			end
			mesh:SetFaceUVs(face, corners)
		end
	end
	return mesh, center
end

local function meshPart(content)
	return AssetService:CreateMeshPartAsync(content, {
		CollisionFidelity = Enum.CollisionFidelity.Box,
	})
end

local function build(triangles, options)
	local mesh = MeshStore.editable(triangles, options)
	local content = Content.fromObject(mesh)
	local stored = false
	pcall(function()
		local result, saved = AssetService:CreateDataModelContentAsync(content)
		if result == Enum.CreateContentResult.Success then
			content = saved
			stored = true
		end
	end)
	local part = meshPart(content)
	if stored then
		mesh:Destroy()
	else
		part.Destroying:Connect(function()
			mesh:Destroy()
		end)
	end
	return part
end

function MeshStore.part(key, triangles, options)
	local center = MeshStore.bounds(triangles)
	local entry = ids[key]
	local part
	if entry and entry[2] == #triangles then
		local ok, result = pcall(meshPart, Content.fromUri("rbxassetid://" .. entry[1]))
		if ok then
			part = result
		end
	end
	part = part or build(triangles, options)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Color3.new(1, 1, 1)
	return part, center
end

return MeshStore

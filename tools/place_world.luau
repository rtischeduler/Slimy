local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local inputPath, outputPath, worldPath = process.args[1], process.args[2], process.args[3]

local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame
local Color3 = roblox.Color3
local Enum = roblox.Enum

local game = roblox.deserializePlace(fs.readFile(inputPath))
local world = serde.decode("json", fs.readFile(worldPath))
local workspaceService = game:GetService("Workspace")

local function folder(name)
	local existing = workspaceService:FindFirstChild(name)
	while existing do
		existing:Destroy()
		existing = workspaceService:FindFirstChild(name)
	end
	local made = roblox.Instance.new("Folder")
	made.Name = name
	made:SetAttribute("BakedWorld", true)
	made.Parent = workspaceService
	return made
end

local trail = folder("Trail")
local scenery = folder("Scenery")

local function vector(list)
	return Vector3.new(list[1], list[2], list[3])
end

local function setup(part, parent)
	part.Anchored = true
	part.Material = Enum.Material.SmoothPlastic
	part.CanTouch = false
	part.Parent = parent
	return part
end

local function invisible(part, parent)
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CastShadow = false
	part.Transparency = 1
	return setup(part, parent)
end

local function block(spec, parent)
	local part = roblox.Instance.new("Part")
	part.Size = vector(spec.size)
	part.CFrame = CFrame.new(vector(spec.position))
	invisible(part, parent)
	if spec.color then
		part.Color = Color3.fromHex(spec.color)
		part.Transparency = spec.transparency
	end
	return part
end

local function wedge(parent, size, cframe)
	local part = roblox.Instance.new("WedgePart")
	part.Size = size
	part.CFrame = cframe
	invisible(part, parent)
end

local function triangle(parent, a, b, c)
	local normal = (b - a):Cross(c - a).Unit
	local drop = normal * 0.5
	a, b, c = a - drop, b - drop, c - drop
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	wedge(parent, Vector3.new(1, height, math.abs(ab:Dot(back))), CFrame.fromMatrix((a + b) / 2, right, up, back))
	wedge(parent, Vector3.new(1, height, math.abs(ac:Dot(back))), CFrame.fromMatrix((a + c) / 2, -right, up, -back))
end

for _, chunk in world.chunks do
	local model = roblox.Instance.new("Model")
	model.Name = "Chunk" .. chunk.index
	model:SetAttribute("Index", chunk.index)
	model:SetAttribute("Biome", chunk.biome)
	model:SetAttribute("Seed", chunk.seed)
	model:SetAttribute("Baked", true)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic

	local t = chunk.triangles
	for i = 1, #t, 9 do
		triangle(model, Vector3.new(t[i], t[i + 1], t[i + 2]), Vector3.new(t[i + 3], t[i + 4], t[i + 5]), Vector3.new(t[i + 6], t[i + 7], t[i + 8]))
	end

	for _, spec in chunk.blocks do
		local part = block(spec, model)
		if spec.water then
			part.Name = "Water"
			part.CanCollide = false
			part.CanQuery = false
		end
	end

	for _, spec in chunk.seas do
		local part = block(spec, model)
		part.CanCollide = false
		part.CanQuery = false
		part:SetAttribute("Segment", chunk.segment)
	end

	for _, spec in chunk.meshes do
		local part = roblox.Instance.new("MeshPart")
		part.MeshId = "rbxassetid://" .. spec.id
		part.InitialSize = vector(spec.size)
		part.Size = vector(spec.size)
		part.CFrame = CFrame.new(vector(spec.position))
		part.Color = Color3.new(1, 1, 1)
		part.CanCollide = false
		part.CanQuery = false
		part:SetAttribute("Segment", chunk.segment)
		setup(part, if spec.ground then model else scenery)
	end

	model.Parent = trail
end

fs.writeFile(outputPath, roblox.serializePlace(game))
print(`Pre-placed {#world.chunks} chunks`)

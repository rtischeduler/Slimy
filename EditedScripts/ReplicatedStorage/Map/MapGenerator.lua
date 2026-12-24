local Config = require(script.Parent.MapConfig)

local MapGenerator = {}

local UP = Vector3.new(0, 1, 0)

local PHI = (1 + math.sqrt(5)) / 2
local ICO_VERTICES = {
	{ -1, PHI, 0 }, { 1, PHI, 0 }, { -1, -PHI, 0 }, { 1, -PHI, 0 },
	{ 0, -1, PHI }, { 0, 1, PHI }, { 0, -1, -PHI }, { 0, 1, -PHI },
	{ PHI, 0, -1 }, { PHI, 0, 1 }, { -PHI, 0, -1 }, { -PHI, 0, 1 },
}
local ICO_FACES = {
	{ 1, 12, 6 }, { 1, 6, 2 }, { 1, 2, 8 }, { 1, 8, 11 }, { 1, 11, 12 },
	{ 2, 6, 10 }, { 6, 12, 5 }, { 12, 11, 3 }, { 11, 8, 7 }, { 8, 2, 9 },
	{ 4, 10, 5 }, { 4, 5, 3 }, { 4, 3, 7 }, { 4, 7, 9 }, { 4, 9, 10 },
	{ 5, 10, 6 }, { 3, 5, 12 }, { 7, 3, 11 }, { 9, 7, 8 }, { 10, 9, 2 },
}

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function catmull(p0, p1, p2, p3, t)
	local t2, t3 = t * t, t * t * t
	return (p1 * 2 + (p2 - p0) * t + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t2 + (p1 * 3 - p0 - p2 * 3 + p3) * t3) * 0.5
end

local function addFacing(list, a, b, c, color, outward)
	if (b - a):Cross(c - a):Dot(outward) < 0 then
		b, c = c, b
	end
	table.insert(list, { a, b, c, color })
end

local function addSolid(list, points, faces, color)
	local center = Vector3.zero
	for _, p in points do
		center += p
	end
	center /= #points
	for _, f in faces do
		local a, b, c = points[f[1]], points[f[2]], points[f[3]]
		addFacing(list, a, b, c, color, (a + b + c) / 3 - center)
	end
end

function MapGenerator.generate(seed)
	local rng = Random.new(seed)
	local radius = Config.Radius
	local floor = Config.SeaFloor
	local offsetX = rng:NextNumber(-500, 500)
	local offsetZ = rng:NextNumber(-500, 500)
	local turn = CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)

	local controls = {}
	local side = if rng:NextNumber() < 0.5 then -1 else 1
	local bends = rng:NextInteger(5, 7)
	for i = 0, bends do
		local t = i / bends
		local x = 0
		if i > 0 and i < bends then
			x = side * rng:NextNumber(0.12, 0.42) * radius
			side = -side
		else
			x = rng:NextNumber(-0.15, 0.15) * radius
		end
		local z = radius * (0.76 - 1.12 * t)
		table.insert(controls, Vector3.new(x, 0, z))
	end

	local trail = {}
	local steps = 18
	for i = 1, #controls - 1 do
		local p0 = controls[math.max(i - 1, 1)]
		local p1 = controls[i]
		local p2 = controls[i + 1]
		local p3 = controls[math.min(i + 2, #controls)]
		for s = 0, steps - 1 do
			table.insert(trail, { pos = catmull(p0, p1, p2, p3, s / steps) })
		end
	end
	table.insert(trail, { pos = controls[#controls] })
	for i, node in trail do
		local t = (i - 1) / (#trail - 1)
		node.height = 2.6 + 24 * t ^ 1.25
		node.width = 7.5 + math.noise(t * 7, offsetX * 0.01, 0.37) * 4
	end

	local function nearTrail(x, z)
		local best, bx, bz, bh, bw = math.huge, 0, 0, 0, 0
		for i = 1, #trail - 1 do
			local a, b = trail[i], trail[i + 1]
			local ax, az = a.pos.X, a.pos.Z
			local dx, dz = b.pos.X - ax, b.pos.Z - az
			local t = math.clamp(((x - ax) * dx + (z - az) * dz) / math.max(dx * dx + dz * dz, 1e-6), 0, 1)
			local px, pz = ax + dx * t, az + dz * t
			local d = (x - px) ^ 2 + (z - pz) ^ 2
			if d < best then
				best, bx, bz = d, px, pz
				bh = a.height + (b.height - a.height) * t
				bw = a.width + (b.width - a.width) * t
			end
		end
		return math.sqrt(best), bx, bz, bh, bw
	end

	local peaks = {}
	local wanted = rng:NextInteger(3, 5)
	for _ = 1, 200 do
		if #peaks >= wanted then
			break
		end
		local x = rng:NextNumber(-0.68, 0.68) * radius
		local z = rng:NextNumber(-0.74, 0.05) * radius
		local size = rng:NextNumber(38, 62)
		if nearTrail(x, z) > size * 0.8 + 10 then
			table.insert(peaks, { x = x, z = z, size = size, height = rng:NextNumber(30, 52) })
		end
	end

	local function islandMask(x, z)
		local angle = math.atan2(z, x)
		local wobble = math.noise(math.cos(angle) * 2 + offsetX, math.sin(angle) * 2 + offsetZ, 0.71)
		local d = math.sqrt(x * x + z * z) / (radius * (1 + wobble * 0.2))
		return smooth((1.04 - d) / 0.26)
	end

	local function heightAt(x, z)
		local north = smooth((radius * 0.6 - z) / (radius * 1.2))
		local hills = math.noise((x + offsetX) / 46, (z + offsetZ) / 46, 0.23) * 11
		local rise = 7 + hills + north * 13
		local summit = 0
		for _, peak in peaks do
			local d = math.sqrt((x - peak.x) ^ 2 + (z - peak.z) ^ 2)
			if d < peak.size then
				local jag = 1 + math.noise((x + offsetX) / 17, (z + offsetZ) / 17, 4.2) * 0.55
				summit = math.max(summit, peak.height * (1 - d / peak.size) ^ 1.15 * jag)
			end
		end
		rise += summit
		local mask = islandMask(x, z)
		local height = floor + mask * math.max(rise - floor * 0.4, 3)
		local d, _, _, trailHeight, width = nearTrail(x, z)
		if d < width + 30 then
			local blend = smooth((d - width - 4) / 26)
			height = trailHeight + (height - trailHeight) * blend
		end
		return math.max(height, floor)
	end

	local function forestAt(x, z)
		return math.noise((x - offsetZ) / 62, (z + offsetX) / 62, 8.6)
	end

	local function normalAt(x, z)
		local dx = heightAt(x + 3, z) - heightAt(x - 3, z)
		local dz = heightAt(x, z + 3) - heightAt(x, z - 3)
		return Vector3.new(-dx, 6, -dz).Unit
	end

	local cell = Config.Cell
	local count = Config.Size // cell
	local half = Config.Size / 2
	local grid = {}
	for i = 0, count do
		grid[i] = {}
		for j = 0, count do
			local x = -half + i * cell
			local z = -half + j * cell
			if i > 0 and i < count and j > 0 and j < count then
				x += rng:NextNumber(-0.22, 0.22) * cell
				z += rng:NextNumber(-0.22, 0.22) * cell
			end
			local d, px, pz, _, width = nearTrail(x, z)
			if d > 0.1 and math.abs(d - width) < cell * 0.45 then
				x = px + (x - px) / d * width
				z = pz + (z - pz) / d * width
			end
			grid[i][j] = Vector3.new(x, heightAt(x, z), z)
		end
	end

	local terrain = {}

	local function addGround(a, b, c)
		if a.Y <= floor + 0.05 and b.Y <= floor + 0.05 and c.Y <= floor + 0.05 then
			return
		end
		local normal = (b - a):Cross(c - a)
		if normal.Y < 0 then
			b, c = c, b
			normal = -normal
		end
		normal = normal.Unit
		local center = (a + b + c) / 3
		local d, _, _, _, width = nearTrail(center.X, center.Z)
		local alt = rng:NextNumber() < 0.5
		local color
		if d < width + 0.4 and islandMask(center.X, center.Z) > 0.25 then
			color = if alt then "Path" else "PathLight"
		elseif center.Y < 0 then
			color = "WetSand"
		elseif center.Y > 46 then
			color = "Peak"
		elseif center.Y > 34 or normal.Y < 0.72 then
			color = if alt then "Rock" else "RockDark"
		elseif center.Y < 3.6 then
			color = if alt then "Sand" else "SandDark"
		elseif forestAt(center.X, center.Z) > 0.08 then
			color = if alt then "Forest" else "ForestDark"
		else
			color = if alt then "Lime" else "LimeDark"
		end
		table.insert(terrain, { a, b, c, color })
	end

	for i = 0, count - 1 do
		for j = 0, count - 1 do
			local a, b, c, d = grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]
			if rng:NextNumber() < 0.5 then
				addGround(a, b, c)
				addGround(a, c, d)
			else
				addGround(a, b, d)
				addGround(b, c, d)
			end
		end
	end

	local decor = {}
	local colliders = {}
	local taken = {}

	local function prism(base, top, r0, r1, sides, color, spin)
		local axis = (top - base).Unit
		local right = axis:Cross(Vector3.new(0, 0, 1))
		right = if right.Magnitude < 0.01 then Vector3.new(1, 0, 0) else right.Unit
		local forward = axis:Cross(right)
		local points = {}
		for k = 0, sides - 1 do
			local angle = spin + k / sides * math.pi * 2
			local dir = right * math.cos(angle) + forward * math.sin(angle)
			table.insert(points, base + dir * r0)
			table.insert(points, top + dir * r1)
		end
		table.insert(points, base)
		table.insert(points, top)
		local faces = {}
		for k = 0, sides - 1 do
			local n = (k + 1) % sides
			local b0, t0, b1, t1 = k * 2 + 1, k * 2 + 2, n * 2 + 1, n * 2 + 2
			table.insert(faces, { b0, b1, t1 })
			table.insert(faces, { b0, t1, t0 })
			table.insert(faces, { sides * 2 + 1, b1, b0 })
			table.insert(faces, { sides * 2 + 2, t0, t1 })
		end
		local center = (base + top) / 2
		for _, f in faces do
			local a, b, c = points[f[1]], points[f[2]], points[f[3]]
			if (b - a):Cross(c - a).Magnitude > 0.001 then
				addFacing(decor, a, b, c, color, (a + b + c) / 3 - center)
			end
		end
	end

	local function blob(center, size, color, jitter)
		local points = {}
		for _, v in ICO_VERTICES do
			local dir = Vector3.new(v[1], v[2], v[3]).Unit
			local stretch = 1 + rng:NextNumber(-jitter, jitter)
			table.insert(points, center + dir * size * stretch)
		end
		addSolid(decor, points, ICO_FACES, color)
	end

	local function scatter(amount, spacing, clearance, accept, build)
		local placed = 0
		for _ = 1, amount * 30 do
			if placed >= amount then
				break
			end
			local x = rng:NextNumber(-radius, radius)
			local z = rng:NextNumber(-radius, radius)
			local d, _, _, _, width = nearTrail(x, z)
			if d < width + clearance then
				continue
			end
			local free = true
			for _, p in taken do
				if (p.X - x) ^ 2 + (p.Z - z) ^ 2 < spacing * spacing then
					free = false
					break
				end
			end
			if not free then
				continue
			end
			local position = Vector3.new(x, heightAt(x, z), z)
			if accept(position, normalAt(x, z)) then
				table.insert(taken, position)
				build(position - Vector3.new(0, 0.7, 0))
				placed += 1
			end
		end
	end

	local function trunkCollider(base, height, width)
		table.insert(colliders, {
			cframe = CFrame.new(base + Vector3.new(0, height / 2, 0)),
			size = Vector3.new(width, height, width),
		})
	end

	scatter(Config.TreeCount, 8, 5, function(p, n)
		return p.Y > 4.2 and p.Y < 33 and n.Y > 0.82 and (forestAt(p.X, p.Z) > 0.08 or rng:NextNumber() < 0.14)
	end, function(base)
		local s = rng:NextNumber(0.8, 1.35)
		local spin = rng:NextNumber(0, math.pi)
		if forestAt(base.X, base.Z) > 0.2 or base.Y > 18 then
			prism(base, base + UP * 4 * s, 0.9 * s, 0.7 * s, 5, "Trunk", spin)
			prism(base + UP * 3 * s, base + UP * 10 * s, 4.6 * s, 0, 6, "Pine", spin)
			prism(base + UP * 6.5 * s, base + UP * 13 * s, 3.6 * s, 0, 6, "Pine", spin + 0.5)
			prism(base + UP * 10 * s, base + UP * 15.5 * s, 2.5 * s, 0, 6, "Pine", spin)
		else
			prism(base, base + UP * 6 * s, s, 0.7 * s, 5, "Trunk", spin)
			blob(base + UP * 8.5 * s, 4.4 * s, if rng:NextNumber() < 0.5 then "Leaf" else "LeafLight", 0.18)
		end
		trunkCollider(base, 7 * s, 1.6 * s)
	end)

	scatter(Config.PalmCount, 11, 6, function(p, n)
		return p.Y > 0.8 and p.Y < 4.4 and n.Y > 0.85
	end, function(base)
		local yaw = rng:NextNumber(0, math.pi * 2)
		local lean = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
		local previous = base
		for k = 1, 4 do
			local nextPoint = base + UP * k * 3.1 + lean * (k * k * 0.22)
			prism(previous, nextPoint, 1.05 - k * 0.1, 0.85 - k * 0.1, 5, "Trunk", k * 0.4)
			previous = nextPoint
		end
		for k = 1, 6 do
			local angle = yaw + k / 6 * math.pi * 2
			local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local across = out:Cross(UP)
			local points = {
				previous + UP * 0.4,
				previous + out * 3.6 + across * 1.5 + UP * 1,
				previous + out * 3.6 - across * 1.5 + UP * 1,
				previous + out * 7.2 - UP * 2,
				previous + out * 3.4 + UP * 0.2,
			}
			addSolid(decor, points, {
				{ 1, 2, 3 }, { 2, 4, 3 }, { 1, 5, 2 }, { 1, 3, 5 }, { 2, 5, 4 }, { 3, 4, 5 },
			}, "Palm")
		end
		trunkCollider(base, 12, 1.6)
	end)

	scatter(Config.RockCount, 7, 4, function(p)
		return p.Y > 0 and p.Y < 46
	end, function(base)
		local s = rng:NextNumber(1.2, 3.6)
		blob(base + UP * s * 0.45, s, if rng:NextNumber() < 0.5 then "Rock" else "RockDark", 0.35)
		if s > 2 then
			table.insert(colliders, {
				cframe = CFrame.new(base + UP * s * 0.45),
				size = Vector3.one * s * 1.25,
			})
		end
	end)

	for i = 4, #trail - 3, 3 do
		local node = trail[i]
		local along = (trail[i + 1].pos - trail[i - 1].pos).Unit
		local across = along:Cross(UP)
		for _, edge in { -1, 1 } do
			if rng:NextNumber() < 0.7 then
				local p = node.pos + across * edge * (node.width + 0.6)
				if islandMask(p.X, p.Z) > 0.4 then
					blob(Vector3.new(p.X, heightAt(p.X, p.Z) + 0.15, p.Z), rng:NextNumber(0.45, 0.85), "Pebble", 0.25)
				end
			end
		end
	end

	local function flag(position, facing)
		prism(position - UP, position + UP * 7, 0.35, 0.3, 5, "Trunk", 0)
		local top = position + UP * 6.8
		local points = {
			top,
			top - UP * 2.4,
			top - UP * 1.2 + facing * 3.4,
			top - UP * 1.2 + facing:Cross(UP) * 0.3,
		}
		addSolid(decor, points, { { 1, 2, 3 }, { 1, 4, 2 }, { 1, 3, 4 }, { 2, 4, 3 } }, "Flag")
	end

	for i = 20, #trail - 10, 22 do
		local node = trail[i]
		local along = (trail[i + 1].pos - trail[i - 1].pos).Unit
		local p = node.pos + along:Cross(UP) * (node.width + 2)
		flag(Vector3.new(p.X, heightAt(p.X, p.Z), p.Z), along)
	end
	local goal = trail[#trail]
	flag(Vector3.new(goal.pos.X, goal.height, goal.pos.Z), Vector3.new(1, 0, 0))

	local function rotate(list)
		for _, tri in list do
			for k = 1, 3 do
				tri[k] = turn:PointToWorldSpace(tri[k])
			end
		end
	end
	rotate(terrain)
	rotate(decor)
	for _, collider in colliders do
		collider.cframe = turn * collider.cframe
	end

	local start = trail[6]
	local ahead = trail[14]
	local spawnPosition = turn:PointToWorldSpace(Vector3.new(start.pos.X, start.height + 0.5, start.pos.Z))
	local lookAt = turn:PointToWorldSpace(Vector3.new(ahead.pos.X, start.height + 0.5, ahead.pos.Z))

	return {
		terrain = terrain,
		decor = decor,
		colliders = colliders,
		spawn = CFrame.lookAt(spawnPosition, lookAt),
	}
end

return MapGenerator

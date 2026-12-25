local GameSettings = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("GameSettings"))
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Map = ReplicatedStorage:WaitForChild("Map")
local MapGenerator = require(Map:WaitForChild("MapGenerator"))
local Events = require(Map:WaitForChild("BiomeEventConfig"))
local Kit = require(Map:WaitForChild("DecorKit"))
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))

local MAX_ZOOM = 30
local rgb = Color3.fromRGB
local UP = Vector3.new(0, 1, 0)
local FLAT = Vector3.new(1, 0, 1)
local TAU = math.pi * 2
local NEON = Enum.Material.Neon

local player = Players.LocalPlayer
player.CameraMaxZoomDistance = MAX_ZOOM

while not ReplicatedStorage:GetAttribute("MapSeed") do
	ReplicatedStorage:GetAttributeChangedSignal("MapSeed"):Wait()
end
local seed = ReplicatedStorage:GetAttribute("MapSeed")
local trail = workspace:WaitForChild("Trail")
local random = Random.new()

local folder = Instance.new("Folder")
folder.Name = "BiomeDecor"
folder.Parent = workspace

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { trail }

local function groundY(x, z)
	local result = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -240, 0), params)
	if result and result.Instance:IsA("WedgePart") then
		return result.Position.Y
	end
	return nil
end

local function pick(list)
	return list[random:NextInteger(1, #list)]
end

local function number(low, high)
	return random:NextNumber(low, high)
end

local function around(focus, reach)
	return focus + Vector3.new(number(-reach, reach), 0, number(-reach, reach))
end

local function make(list)
	return Kit.prop(list, folder)
end

local function back(t)
	t = math.clamp(t, 0, 1) - 1
	return 1 + t * t * (2.7 * t + 1.7)
end

local shake = 0
local function rumble(amount)
	shake = if GameSettings.get("vfx") then math.min(shake + amount, 0.45) else 0
end

RunService:BindToRenderStep("BiomeShake", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local camera = workspace.CurrentCamera
	if not camera or shake <= 0.002 then
		shake = 0
		return
	end
	local t = os.clock() * 28
	camera.CFrame *= CFrame.new(math.noise(t, 1.3) * shake, math.noise(4.7, t) * shake, 0)
	shake *= math.exp(-4 * dt)
end)

local sparks = {}

local function spark(position, velocity, radius, life, color, gravity, material)
	if #sparks >= 170 or not GameSettings.get("vfx") then
		return
	end
	local list = {}
	Kit.hexagon(list, radius, color, material or NEON)
	table.insert(sparks, {
		prop = make(list),
		position = position,
		velocity = velocity,
		gravity = gravity,
		life = life,
		age = 0,
		spin = number(-6, 6),
	})
end

local function updateSparks(dt, eye)
	for index = #sparks, 1, -1 do
		local s = sparks[index]
		s.age += dt
		local t = s.age / s.life
		if t >= 1 then
			Kit.destroy(s.prop)
			table.remove(sparks, index)
			continue
		end
		s.velocity -= UP * s.gravity * dt
		s.position += s.velocity * dt
		Kit.place(s.prop, CFrame.lookAt(s.position, eye) * CFrame.Angles(0, 0, s.age * s.spin), 1 - t * t)
	end
end

local function drifters(count, config)
	local items = {}
	for index = 1, count do
		local list = {}
		config.build(list)
		items[index] = { prop = make(list), age = number(0, config.life), life = config.life * number(0.8, 1.2), phase = number(0, TAU) }
	end
	return { update = function(dt, focus, grow, clock)
		for _, item in items do
			item.age += dt
			if not item.position or item.age > item.life or ((item.position - focus) * FLAT).Magnitude > config.reach * 1.5 then
				item.age = if item.position then 0 else item.age % item.life
				item.position = around(focus, config.reach) + UP * number(config.low, config.high)
				item.velocity = Vector3.new(number(-1, 1) * config.wind, config.fall * number(0.7, 1.3), number(-1, 1) * config.wind)
				item.position += item.velocity * item.age
			else
				item.position += item.velocity * dt
			end
			local sway = Vector3.new(math.sin(clock * 1.7 + item.phase), 0, math.cos(clock * 1.3 + item.phase)) * config.sway
			local edge = math.clamp(math.min(item.age, item.life - item.age) / 0.8, 0, 1)
			local turn = config.spin * clock + item.phase
			Kit.place(item.prop, CFrame.new(item.position + sway) * CFrame.Angles(turn * 0.7, turn, math.sin(clock * 2 + item.phase) * 0.6), edge * grow)
		end
	end, destroy = function()
		for _, item in items do
			Kit.destroy(item.prop)
		end
	end }
end

local function leaves(colors, count)
	return drifters(count, {
		reach = 55, low = 10, high = 24, fall = -2.6, wind = 1.6, sway = 1.4, spin = 1.6, life = 8,
		build = function(list)
			local color = pick(colors)
			Kit.triangle(list, Vector3.new(0, 0, -0.5), Vector3.new(0.32, 0, 0), Vector3.new(0, 0, 0.5), color)
			Kit.triangle(list, Vector3.new(0, 0, -0.5), Vector3.new(-0.32, 0.08, 0), Vector3.new(0, 0, 0.5), color:Lerp(Color3.new(1, 1, 1), 0.18))
		end,
	})
end

local function motes(colors, count, rise)
	return drifters(count, {
		reach = 50, low = 1, high = 12, fall = rise, wind = 0.8, sway = 1.8, spin = 1, life = 7,
		build = function(list)
			Kit.hexagon(list, number(0.12, 0.26), pick(colors), NEON)
		end,
	})
end

local function fliers(count, config)
	local items = {}
	for index = 1, count do
		local body, left, right = {}, {}, {}
		local color = pick(config.colors)
		local size = config.size
		Kit.block(body, Vector3.new(0.18, 0.18, 0.9) * size, CFrame.identity, config.body)
		for side, wing in { [-1] = left, [1] = right } do
			Kit.triangle(wing, Vector3.new(0, 0, -0.45) * size, Vector3.new(side * config.span, 0, -config.sweep) * size, Vector3.new(0, 0, 0.4) * size, color, 0.06)
		end
		items[index] = { body = make(body), left = make(left), right = make(right), phase = number(0, TAU), radius = number(config.near, config.far), height = number(config.low, config.high) }
	end
	return { update = function(_, focus, grow, clock)
		for _, item in items do
			item.center = if item.center and ((item.center - focus) * FLAT).Magnitude < 70 then item.center:Lerp(focus, 0.006) else around(focus, 18)
			local angle = clock * config.speed / item.radius + item.phase
			local bob = math.sin(clock * 2.3 + item.phase) * config.bob
			local position = item.center + Vector3.new(math.cos(angle) * item.radius, item.height + bob, math.sin(angle) * item.radius)
			local ahead = Vector3.new(-math.sin(angle), 0, math.cos(angle))
			local root = CFrame.lookAlong(position, ahead)
			local flap = math.sin(clock * config.flap + item.phase) * config.angle
			Kit.place(item.body, root, grow)
			Kit.place(item.left, root * CFrame.Angles(0, 0, -flap), grow)
			Kit.place(item.right, root * CFrame.Angles(0, 0, flap), grow)
		end
	end, destroy = function()
		for _, item in items do
			Kit.destroy(item.body)
			Kit.destroy(item.left)
			Kit.destroy(item.right)
		end
	end }
end

local function tumbleweeds(count)
	local items = {}
	for index = 1, count do
		local list = {}
		Kit.cage(list, 1.5, 0.12, rgb(178, 128, 66))
		Kit.cage(list, 0.9, 0.1, rgb(146, 100, 54))
		items[index] = { prop = make(list), age = number(0, 8), phase = number(0, TAU) }
	end
	return { update = function(dt, focus, grow, clock)
		for _, item in items do
			item.age += dt
			if not item.position or item.age > 12 or ((item.position - focus) * FLAT).Magnitude > 75 then
				item.age = 0
				local side = if random:NextNumber() < 0.5 then -1 else 1
				item.position = focus + Vector3.new(side * number(20, 45), 0, number(-30, 55))
				item.velocity = Vector3.new(-side * number(6, 11), 0, number(-2, 2))
				item.turn = CFrame.identity
				item.y = groundY(item.position.X, item.position.Z) or 4
			end
			item.position += item.velocity * dt
			local floor = groundY(item.position.X, item.position.Z) or item.y
			item.y += (floor - item.y) * (1 - math.exp(-8 * dt))
			item.turn = CFrame.fromAxisAngle(item.velocity:Cross(-UP).Unit, item.velocity.Magnitude / 1.5 * dt) * item.turn
			local hop = math.abs(math.sin(clock * 3 + item.phase)) * 1.1
			local scale = math.clamp(math.min(item.age, 12 - item.age) / 0.6, 0, 1) * grow
			Kit.place(item.prop, CFrame.new(item.position.X, item.y + 1.4 * scale + hop, item.position.Z) * item.turn, scale)
		end
	end, destroy = function()
		for _, item in items do
			Kit.destroy(item.prop)
		end
	end }
end

local function lilyPads(count)
	local items = {}
	for index = 1, count do
		local list = {}
		local radius = number(1.6, 3)
		local green = pick({ rgb(70, 156, 72), rgb(96, 176, 70), rgb(58, 134, 80) })
		for k = 1, 8 do
			local a, b = k / 9 * TAU, (k + 1) / 9 * TAU
			Kit.triangle(list, Vector3.zero, Vector3.new(math.cos(a), 0, math.sin(a)) * radius, Vector3.new(math.cos(b), 0, math.sin(b)) * radius, if k % 2 == 0 then green else green:Lerp(Color3.new(1, 1, 1), 0.1), 0.18)
		end
		if random:NextNumber() < 0.45 then
			for k = 0, 4 do
				local a = k / 5 * TAU
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				local side = Vector3.new(-out.Z, 0, out.X) * 0.3
				Kit.triangle(list, out * 0.1 + side + UP * 0.2, out * 0.1 - side + UP * 0.2, out * 0.9 + UP * 0.7, rgb(255, 160, 205), 0.08)
			end
			Kit.gem(list, UP * 0.4, 0.28, rgb(255, 220, 80))
		end
		items[index] = { prop = make(list), phase = number(0, TAU), radius = radius }
	end
	local nextSearch = 0
	local function water(focus)
		for _ = 1, 6 do
			local point = around(focus, 60)
			local y = groundY(point.X, point.Z)
			if y and y < -0.8 then
				return Vector3.new(point.X, 0.12, point.Z)
			end
		end
		return nil
	end
	return { update = function(dt, focus, grow, clock)
		for _, item in items do
			if item.position and ((item.position - focus) * FLAT).Magnitude > 90 then
				item.position = nil
				Kit.place(item.prop, CFrame.new(0, -500, 0), 0)
			end
			if not item.position then
				if clock < nextSearch then
					continue
				end
				item.position = water(focus)
				if not item.position then
					nextSearch = clock + 0.25
					continue
				end
				item.born = clock
				item.velocity = Vector3.new(number(-1, 1), 0, number(-1, 1)) * 1.2
			end
			local following = item.position + item.velocity * dt
			local depth = groundY(following.X + math.sign(item.velocity.X) * item.radius, following.Z + math.sign(item.velocity.Z) * item.radius)
			if depth and depth > -0.2 then
				item.velocity = -item.velocity
			else
				item.position = following
			end
			local bob = math.sin(clock * 1.8 + item.phase) * 0.1
			Kit.place(item.prop, CFrame.new(item.position + UP * bob) * CFrame.Angles(0, item.phase + math.sin(clock * 0.4 + item.phase), 0), back((clock - item.born) / 0.5) * grow)
		end
	end, destroy = function()
		for _, item in items do
			Kit.destroy(item.prop)
		end
	end }
end

local function crabs(count)
	local items = {}
	for index = 1, count do
		local list = {}
		local red = rgb(240, 100, 70)
		Kit.gem(list, UP * 0.55, 0.8, red, nil, 0.55)
		for _, side in { -1, 1 } do
			Kit.gem(list, Vector3.new(side * 0.8, 0.7, -0.75), 0.34, red:Lerp(Color3.new(1, 1, 1), 0.1))
			Kit.block(list, Vector3.new(0.14, 0.45, 0.14), CFrame.new(side * 0.25, 1, -0.45), red)
			Kit.block(list, Vector3.new(0.22, 0.22, 0.22), CFrame.new(side * 0.25, 1.3, -0.45), rgb(30, 28, 40))
			for leg = -1, 1 do
				Kit.block(list, Vector3.new(0.75, 0.14, 0.14), CFrame.new(side * 0.95, 0.3, leg * 0.35) * CFrame.Angles(0, 0, -side * 0.45), red:Lerp(Color3.new(0, 0, 0), 0.2))
			end
		end
		items[index] = { prop = make(list), phase = number(0, TAU) }
	end
	return { update = function(dt, focus, grow, clock)
		for _, item in items do
			if not item.position or ((item.position - focus) * FLAT).Magnitude > 65 then
				local point = around(focus, 40)
				local y = groundY(point.X, point.Z)
				if not y or y < 0.4 then
					item.position = nil
					Kit.place(item.prop, CFrame.new(0, -500, 0), 0)
					continue
				end
				item.position = Vector3.new(point.X, y, point.Z)
				item.born = clock
				item.heading = number(0, TAU)
			end
			local moving = math.sin(clock * 0.9 + item.phase) > 0
			if moving then
				local step = Vector3.new(math.cos(item.heading), 0, math.sin(item.heading)) * 3.5 * dt
				local point = item.position + step
				local y = groundY(point.X, point.Z)
				if y and y > 0.4 and math.abs(y - item.position.Y) < 1.5 then
					item.position = Vector3.new(point.X, y, point.Z)
				else
					item.heading += math.pi
				end
			end
			local waddle = if moving then math.sin(clock * 18) * 0.12 else math.sin(clock * 3 + item.phase) * 0.04
			Kit.place(item.prop, CFrame.new(item.position) * CFrame.Angles(0, -item.heading, waddle), back((clock - item.born) / 0.5) * grow)
		end
	end, destroy = function()
		for _, item in items do
			Kit.destroy(item.prop)
		end
	end }
end

local function floaters(count, config)
	local items = {}
	for index = 1, count do
		local list = {}
		config.build(list, pick(config.colors))
		items[index] = { prop = make(list), phase = number(0, TAU) }
	end
	return { update = function(_, focus, grow, clock)
		for _, item in items do
			if not item.position or ((item.position - focus) * FLAT).Magnitude > 85 then
				local center = MapGenerator.trailAt(seed, focus.Z + number(-50, 75))
				local side = if random:NextNumber() < 0.5 then -1 else 1
				item.position = center + Vector3.new(side * number(14, 34), number(config.low, config.high), 0)
				item.born = clock
			end
			local bob = math.sin(clock * config.speed + item.phase) * config.bob
			Kit.place(item.prop, CFrame.new(item.position + UP * bob) * CFrame.Angles(0, clock * config.spin + item.phase, math.sin(clock + item.phase) * 0.1), back((clock - item.born) / 0.6) * grow)
		end
	end, destroy = function()
		for _, item in items do
			Kit.destroy(item.prop)
		end
	end }
end

local function volcanoes(segment)
	local items = {}
	for index, volcano in Events.volcanoes(segment) do
		local list = {}
		local rng = Random.new(segment * 10 + index)
		local sides = 11
		local rings = { { 42, 0 }, { 30, 30 }, { 20, 60 }, { 11, 90 } }
		local points = {}
		for r, ring in rings do
			points[r] = {}
			for k = 0, sides - 1 do
				local angle = k / sides * TAU
				local radius = ring[1] * volcano.scale * rng:NextNumber(0.88, 1.12)
				points[r][k] = Vector3.new(math.cos(angle) * radius, ring[2] * volcano.scale, math.sin(angle) * radius)
			end
		end
		for r = 1, #rings - 1 do
			for k = 0, sides - 1 do
				local n = (k + 1) % sides
				local color = rgb(74, 54, 62):Lerp(rgb(118, 76, 74), rng:NextNumber())
				Kit.quad(list, points[r][k], points[r][n], points[r + 1][n], points[r + 1][k], color, 1.4)
			end
		end
		local center = UP * 86 * volcano.scale
		for k = 0, sides - 1 do
			Kit.triangle(list, center, points[#rings][k], points[#rings][(k + 1) % sides], if k % 2 == 0 then rgb(255, 122, 32) else rgb(255, 172, 50), 0.6, NEON)
		end
		for k = 0, sides - 1, 3 do
			local a, b = points[4][k], points[4][(k + 1) % sides]
			local low = points[2][k]:Lerp(points[2][(k + 1) % sides], 0.5)
			local out = (low * FLAT).Unit * 1.2
			Kit.triangle(list, a + out, b + out, low + out, rgb(255, 110, 36), 0.5, NEON)
		end
		items[index] = { prop = make(list), data = volcano, next = os.clock() + number(1, 3), born = os.clock() + (index - 1) * 0.25, placed = nil }
	end
	return { update = function(_, _, grow, clock)
		for _, item in items do
			local scale = back((clock - item.born) / 1.2) * grow
			if item.placed ~= scale then
				item.placed = scale
				Kit.place(item.prop, CFrame.new(item.data.base), math.max(scale, 0))
			end
			if clock >= item.next and grow > 0.9 then
				item.next = clock + number(2, 4)
				rumble(number(0.12, 0.22))
				for _ = 1, 26 do
					spark(item.data.crater + Vector3.new(number(-6, 6), 0, number(-6, 6)), Vector3.new(number(-14, 14), number(18, 40), number(-14, 14)), number(1, 2.6), number(1.4, 2.6), pick({ rgb(255, 214, 70), rgb(255, 130, 32), rgb(232, 62, 36), rgb(90, 74, 80) }), 20)
				end
			end
		end
	end, destroy = function()
		for _, item in items do
			Kit.destroy(item.prop)
		end
	end }
end

local function ambience(biome, segment)
	if not GameSettings.get("vfx") then
		-- the volcanoes throw real lava, so they stay
		return if biome == "Volcano" then { volcanoes(segment) } else {}
	end
	if biome == "Meadow" then
		return { fliers(12, { colors = { rgb(255, 150, 190), rgb(255, 214, 60), rgb(120, 190, 255), rgb(255, 255, 255) }, body = rgb(60, 44, 70), size = 1, span = 0.8, sweep = 0.3, near = 4, far = 16, low = 2, high = 6, speed = 6, bob = 0.8, flap = 17, angle = 1 }) }
	elseif biome == "Beach" then
		return { crabs(7), fliers(5, { colors = { rgb(250, 250, 255) }, body = rgb(230, 232, 240), size = 2.2, span = 1.5, sweep = 0, near = 18, far = 36, low = 18, high = 26, speed = 12, bob = 1.5, flap = 5, angle = 0.45 }) }
	elseif biome == "Forest" then
		return { motes({ rgb(214, 255, 110), rgb(255, 240, 130) }, 30, 0.2), leaves({ rgb(70, 184, 76), rgb(120, 204, 70) }, 24) }
	elseif biome == "Peaks" then
		return { fliers(4, { colors = { rgb(146, 96, 62) }, body = rgb(246, 242, 232), size = 3, span = 1.8, sweep = -0.1, near = 26, far = 46, low = 24, high = 36, speed = 14, bob = 2, flap = 3, angle = 0.35 }), motes({ rgb(210, 250, 255) }, 22, 0.6) }
	elseif biome == "Autumn" then
		return { leaves({ rgb(244, 128, 40), rgb(226, 66, 52), rgb(250, 188, 56) }, 60) }
	elseif biome == "Snowfield" then
		return { drifters(70, {
			reach = 50, low = 12, high = 26, fall = -3.5, wind = 1.2, sway = 0.9, spin = 0.8, life = 7,
			build = function(list)
				Kit.hexagon(list, number(0.14, 0.26), rgb(250, 253, 255))
			end,
		}) }
	elseif biome == "Desert" then
		return { tumbleweeds(6), fliers(3, { colors = { rgb(84, 60, 56) }, body = rgb(70, 50, 48), size = 2.5, span = 1.7, sweep = -0.1, near = 20, far = 34, low = 26, high = 34, speed = 9, bob = 1.2, flap = 2.5, angle = 0.3 }) }
	elseif biome == "Swamp" then
		return { lilyPads(22), motes({ rgb(190, 255, 90), rgb(120, 240, 150) }, 26, 0.3) }
	elseif biome == "CherryBlossom" then
		return { leaves({ rgb(255, 166, 204), rgb(255, 208, 228), rgb(255, 130, 180) }, 65) }
	elseif biome == "Volcano" then
		return { volcanoes(segment), motes({ rgb(255, 150, 40), rgb(255, 90, 30) }, 35, 2.4) }
	elseif biome == "CrystalCaves" then
		return { floaters(12, {
			colors = { rgb(120, 244, 232), rgb(186, 130, 255), rgb(255, 130, 220) }, low = 5, high = 14, speed = 1.2, bob = 1.2, spin = 0.6,
			build = function(list, color)
				local ring = { Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1) }
				for k, point in ring do
					local after = ring[k % 4 + 1]
					Kit.triangle(list, point, after, UP * 2.2, color:Lerp(Color3.new(1, 1, 1), k * 0.08), 0.1, NEON)
					Kit.triangle(list, point, after, -UP * 2.2, color:Lerp(Color3.new(0, 0, 0), k * 0.07))
				end
			end,
		}), motes({ rgb(150, 250, 240), rgb(210, 170, 255) }, 26, 0.4) }
	elseif biome == "MushroomGrove" then
		return { motes({ rgb(130, 255, 214), rgb(214, 140, 255), rgb(255, 140, 210) }, 50, 1.3), floaters(8, {
			colors = { rgb(226, 70, 100), rgb(170, 96, 222), rgb(70, 190, 200) }, low = 6, high = 13, speed = 1, bob = 1.6, spin = 0.3,
			build = function(list, color)
				Kit.cone(list, Vector3.zero, 1.8, 1.2, 8, color, 0.1)
				for k = 0, 3 do
					local a = k / 4 * TAU
					Kit.block(list, Vector3.new(0.14, 1.6, 0.14), CFrame.new(math.cos(a) * 0.7, -0.8, math.sin(a) * 0.7), rgb(236, 226, 208), NEON)
				end
			end,
		}) }
	elseif biome == "CandyLand" then
		return { floaters(12, {
			colors = { rgb(255, 90, 130), rgb(110, 190, 255), rgb(255, 206, 70), rgb(130, 222, 120) }, low = 7, high = 16, speed = 1.3, bob = 1.1, spin = 0.4,
			build = function(list, color)
				Kit.gem(list, Vector3.zero, 1.5, color, nil, 1.2)
				Kit.block(list, Vector3.new(0.07, 3.4, 0.07), CFrame.new(0, -3.4, 0), rgb(255, 250, 244))
			end,
		}), motes({ rgb(255, 255, 255), rgb(255, 190, 230), rgb(190, 230, 255) }, 24, 0.7) }
	end
	return {}
end

local scenes = {}
local current = nil

local function leave(scene)
	scene.leaving = true
end

local pools = {}

local function lavaBall()
	local list = {}
	Kit.gem(list, Vector3.zero, 1.9, rgb(255, 124, 32), NEON)
	return make(list)
end

local function lavaMark(target)
	local list = {}
	local radius = Events.LavaRadius
	local rim = {}
	for k = 0, 11 do
		local angle = k / 12 * TAU
		local reach = radius * (if k % 2 == 0 then number(0.95, 1.15) else number(0.65, 0.85))
		local x, z = target.X + math.cos(angle) * reach, target.Z + math.sin(angle) * reach
		local y = groundY(x, z) or target.Y
		rim[k] = Vector3.new(x, math.clamp(y, target.Y - 1.5, target.Y + 1.5) + 0.2, z) - target
	end
	for k = 0, 11 do
		Kit.triangle(list, UP * 0.3, rim[k], rim[(k + 1) % 12], if k % 2 == 0 then rgb(255, 130, 28) else rgb(255, 166, 40), 0.25, NEON)
	end
	return make(list)
end

ReplicatedStorage:WaitForChild("Eruption").OnClientEvent:Connect(function(source, target)
	if current ~= "Volcano" then
		return
	end
	local warning = {}
	Kit.hexagon(warning, Events.LavaRadius * 0.8, rgb(232, 62, 36), NEON)
	local shadow = make(warning)
	Kit.fade(shadow, 0.55)
	table.insert(pools, { source = source, target = target, ball = lavaBall(), warning = shadow, age = 0, burn = 0 })
	Sfx.play("Eruption", source)
	rumble(0.25)
end)

local function burning(target)
	local function inside(position)
		local offset = position - target
		return (offset * FLAT).Magnitude < Events.LavaRadius and math.abs(offset.Y) < 7
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid and humanoid.Health > 0 and inside(root.Position) then
		return true
	end
	local slimes = workspace:FindFirstChild("Slimes")
	for _, slime in if slimes then slimes:GetChildren() else {} do
		local to = slime:GetAttribute("To")
		if to and not slime:GetAttribute("Dead") and inside(to) then
			return true
		end
	end
	return false
end

local function updateLava(dt)
	for index = #pools, 1, -1 do
		local pool = pools[index]
		pool.age += dt
		local flight = pool.age / Events.EruptionFlight
		if current ~= "Volcano" then
			pool.age = math.huge
		end
		if flight < 1 and current == "Volcano" then
			local position = pool.source:Lerp(pool.target, flight) + UP * math.sin(flight * math.pi) * 45
			Kit.place(pool.ball, CFrame.new(position) * CFrame.Angles(pool.age * 5, pool.age * 3, 0), 1)
			Kit.place(pool.warning, CFrame.new(pool.target + UP * 0.35) * CFrame.Angles(-math.pi / 2, 0, pool.age * 2), back(flight))
			if random:NextNumber() < dt * 30 then
				spark(position, Vector3.new(number(-3, 3), number(0, 4), number(-3, 3)), number(0.4, 0.9), 0.6, pick({ rgb(255, 214, 70), rgb(255, 130, 32) }), 8)
			end
			continue
		end
		local after = pool.age - Events.EruptionFlight
		local shrinkStart = Events.LavaCool
		if after >= shrinkStart + Events.LavaShrink then
			if pool.ball then
				Kit.destroy(pool.ball)
				Kit.destroy(pool.warning)
			end
			if pool.puddle then
				Kit.destroy(pool.puddle)
			end
			table.remove(pools, index)
			continue
		end
		if not pool.puddle then
			Kit.destroy(pool.ball)
			Kit.destroy(pool.warning)
			pool.ball = nil
			pool.puddle = lavaMark(pool.target)
			rumble(0.35)
			for _ = 1, 24 do
				spark(pool.target + UP, Vector3.new(number(-14, 14), number(8, 22), number(-14, 14)), number(0.35, 0.9), number(0.6, 1.1), pick({ rgb(255, 214, 70), rgb(255, 130, 32), rgb(232, 62, 36) }), 40)
			end
		end
		if current == "Volcano" and after < Events.LavaHot and pool.age >= pool.burn then
			pool.burn = pool.age + 0.5
			if burning(pool.target) then
				Sfx.play("LavaBurn", pool.target)
			end
		end
		local cooling = math.clamp(after / Events.LavaCool, 0, 1)
		Kit.tint(pool.puddle, rgb(255, 146, 32):Lerp(rgb(62, 34, 36), cooling))
		if cooling > 0.7 then
			for _, part in pool.puddle.parts do
				part.Material = Enum.Material.SmoothPlastic
			end
		end
		local shrink = math.clamp((after - shrinkStart) / Events.LavaShrink, 0, 1)
		local scale = back(after / 0.35) * (1 - shrink * shrink)
		if pool.scale ~= scale then
			pool.scale = scale
			Kit.place(pool.puddle, CFrame.new(pool.target), math.max(scale, 0))
		end
	end
end

local slides = {}

local function snowSlide(from, to, start)
	local segments = {}
	local count = 7
	local side = ((to - from) * FLAT).Unit:Cross(UP)
	local function section(t)
		local middle = Events.slide(from, to, t) - UP * 0.1
		local width = 2.6 + t * 1.6
		local floor = to.Y - 2.5
		return {
			Vector3.new(middle.X, floor, middle.Z) - side * (width + 2.5),
			middle - side * width + UP * 1.1,
			middle - side * width * 0.45,
			middle + side * width * 0.45,
			middle + side * width + UP * 1.1,
			Vector3.new(middle.X, floor, middle.Z) + side * (width + 2.5),
		}
	end
	local colors = { rgb(214, 232, 250), rgb(246, 251, 255), rgb(228, 242, 255), rgb(246, 251, 255), rgb(206, 224, 246) }
	local previous = section(0)
	for index = 1, count do
		local following = section((index / count) ^ (1 / 1.5))
		local middle = (previous[3] + following[4]) / 2
		local list = {}
		for k = 1, 5 do
			Kit.quad(list, previous[k] - middle, previous[k + 1] - middle, following[k + 1] - middle, following[k] - middle, colors[k], 0.3)
		end
		segments[index] = { prop = make(list), middle = middle, scale = nil }
		previous = following
	end
	local boulders = {}
	for index = 1, 6 do
		local list = {}
		Kit.gem(list, Vector3.zero, number(0.5, 1), rgb(240, 248, 255))
		boulders[index] = { prop = make(list), lead = number(0.02, 0.25), offset = number(-2.4, 2.4) }
	end
	table.insert(slides, { from = from, to = to, start = start, segments = segments, boulders = boulders, side = side })
end

local function updateSlides(now)
	for index = #slides, 1, -1 do
		local slide = slides[index]
		local age = now - (slide.start - Events.SlideDelay)
		local moving = now - slide.start
		local melt = math.clamp((moving - Events.SlideTime - 1) / 0.9, 0, 1)
		if melt >= 1 then
			for _, segment in slide.segments do
				Kit.destroy(segment.prop)
			end
			for _, boulder in slide.boulders do
				Kit.destroy(boulder.prop)
			end
			table.remove(slides, index)
			continue
		end
		for order, segment in slide.segments do
			local scale = math.max(back((age - (order - 1) * 0.06) / 0.35), 0) * (1 - melt * melt * 0.5)
			local key = scale + melt * 10
			if segment.key ~= key then
				segment.key = key
				Kit.place(segment.prop, CFrame.new(segment.middle - UP * melt * melt * 9), scale)
			end
		end
		for _, boulder in slide.boulders do
			local t = math.clamp(moving / Events.SlideTime + boulder.lead, 0, 1)
			local position = Events.slide(slide.from, slide.to, t) + slide.side * boulder.offset * (0.5 + t)
			local scale = if moving < 0 then 0 else math.clamp((1.25 - moving / Events.SlideTime) * 2.5, 0, 1)
			Kit.place(boulder.prop, CFrame.new(position + UP * (0.6 + math.abs(math.sin(t * 22 + boulder.offset)) * 0.8 * (1 - t))) * CFrame.Angles(t * 14, t * 9, 0), scale)
		end
		if moving > 0 and moving < Events.SlideTime and random:NextNumber() < 0.5 then
			local position = Events.slide(slide.from, slide.to, moving / Events.SlideTime)
			spark(position + UP * 0.5, Vector3.new(number(-5, 5), number(3, 9), number(-5, 5)), number(0.25, 0.6), number(0.4, 0.8), rgb(248, 252, 255), 22, Enum.Material.SmoothPlastic)
		end
	end
end

local function watchSlime(slime)
	task.defer(function()
		local start, from, to = slime:GetAttribute("SlideStart"), slime:GetAttribute("SlideFrom"), slime:GetAttribute("To")
		if start and from and to and workspace:GetServerTimeNow() < start + Events.SlideTime * 0.5 then
			snowSlide(from, to, start)
		end
	end)
end

task.spawn(function()
	local slimes = workspace:WaitForChild("Slimes")
	slimes.ChildAdded:Connect(watchSlime)
	for _, slime in slimes:GetChildren() do
		watchSlime(slime)
	end
end)

local bubbling = nil

GameSettings.Changed:Connect(function(key)
	if key == "vfx" then
		current = nil -- rebuild this biome's scenery
	end
end)

RunService.RenderStepped:Connect(function(dt)
	local camera = workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not camera or not root then
		return
	end
	local position = root.Position
	local clock = os.clock()
	local biome = MapGenerator.biomeName(seed, position.Z)
	local segment = math.floor(math.max(position.Z, 0) / Events.SegmentLength)

	if biome == "Volcano" then
		if not bubbling or not bubbling.Parent then
			bubbling = Sfx.play("LavaBubble")
		end
	elseif bubbling then
		bubbling:Destroy()
		bubbling = nil
	end

	if biome ~= current then
		current = biome
		for _, scene in scenes do
			leave(scene)
		end
		table.insert(scenes, { grow = 0, leaving = false, groups = ambience(biome, segment) })
	end

	for index = #scenes, 1, -1 do
		local scene = scenes[index]
		scene.grow = math.clamp(scene.grow + (if scene.leaving then -dt / 0.6 else dt / 0.8), 0, 1)
		if scene.leaving and scene.grow <= 0 then
			for _, part in scene.groups do
				if part.destroy then
					part.destroy()
				end
			end
			table.remove(scenes, index)
			continue
		end
		for _, part in scene.groups do
			part.update(dt, position, scene.grow, clock)
		end
	end

	updateLava(dt)
	updateSlides(workspace:GetServerTimeNow())
	updateSparks(dt, camera.CFrame.Position)
end)

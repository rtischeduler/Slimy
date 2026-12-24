-- Swing animations made in code, so nothing needs uploading.
-- Each key is { time, shoulder, elbow, waist, weapon, push }.
-- Angles are {pitch, yaw, roll} in degrees; +pitch raises, +yaw turns left.
local RunService = game:GetService("RunService")

local Z = { 0, 0, 0 }
local function key(time, shoulder, elbow, waist, weapon, push)
	return { time, shoulder or Z, elbow or Z, waist or Z, weapon or Z, { push or 0, 0, 0 } }
end

local Animations = {
	Slash = { trail = { 0.26, 0.62 },
		key(0),
		key(0.25, { 105, -65, 0 }, { 45, 0, 0 }, { 0, -35, 0 }, { -55, -25, 0 }),
		key(0.42, { 85, 0, 0 }, { 10, 0, 0 }, Z, { -90, 0, -40 }),
		key(0.62, { 55, 65, 0 }, { 10, 0, 0 }, { 0, 38, 0 }, { -80, 30, -70 }),
		key(1),
	},
	Backslash = { trail = { 0.26, 0.62 },
		key(0),
		key(0.25, { 95, 70, 0 }, { 55, 0, 0 }, { 0, 35, 0 }, { -60, 30, 70 }),
		key(0.42, { 85, 5, 0 }, { 10, 0, 0 }, Z, { -90, 0, 70 }),
		key(0.62, { 70, -60, 0 }, { 10, 0, 0 }, { 0, -35, 0 }, { -80, -30, 70 }),
		key(1),
	},
	Stab = { trail = { 0.25, 0.55 },
		key(0),
		key(0.22, { -25, 0, 0 }, { 95, 0, 0 }, { 0, -25, 0 }, { -70, 0, 0 }),
		key(0.45, { 85, 0, 0 }, { 5, 0, 0 }, { -8, 20, 0 }, { -90, 0, 0 }, 0.8),
		key(0.65, { 70, 0, 0 }, { 15, 0, 0 }, { -5, 12, 0 }, { -85, 0, 0 }, 0.4),
		key(1),
	},
	Thrust = { trail = { 0.3, 0.62 },
		key(0),
		key(0.28, { -40, 0, 0 }, { 100, 0, 0 }, { 0, -40, 0 }, { -60, 0, 0 }, -0.6),
		key(0.48, { 90, 0, 0 }, { 0, 0, 0 }, { -12, 25, 0 }, { -90, 0, 0 }, 2.2),
		key(0.66, { 82, 0, 0 }, { 8, 0, 0 }, { -10, 20, 0 }, { -90, 0, 0 }, 1.7),
		key(1),
	},
	Chop = { trail = { 0.36, 0.62 },
		key(0),
		key(0.34, { 170, 0, 0 }, { 45, 0, 0 }, { 18, -12, 0 }, { -10, 0, 0 }),
		key(0.52, { 80, 0, 0 }, { 10, 0, 0 }, { -15, 5, 0 }, { -80, 0, 0 }),
		key(0.68, { 40, 0, 0 }, { 5, 0, 0 }, { -25, 8, 0 }, { -85, 0, 0 }),
		key(1),
	},
	Sweep = { trail = { 0.28, 0.72 },
		key(0),
		key(0.28, { 90, -85, 0 }, { 35, 0, 0 }, { 0, -60, 0 }, { -100, -30, -80 }),
		key(0.5, { 80, 0, 0 }, { 5, 0, 0 }, { -10, 0, 0 }, { -85, 0, -90 }),
		key(0.72, { 70, 75, 0 }, { 10, 0, 0 }, { -5, 65, 0 }, { -80, 35, -90 }),
		key(1),
	},
}

local SETS = {
	Sword = { "Slash", "Backslash" }, Katana = { "Slash", "Backslash" }, Dagger = { "Stab", "Slash" },
	Spear = { "Thrust" }, Halberd = { "Sweep" }, Scythe = { "Sweep" },
	Axe = { "Chop" }, Mace = { "Chop" }, Hammer = { "Chop" },
}

-- When in the swing the blow lands, as a fraction of its length.
Animations.HIT = 0.45

function Animations.duration(speed)
	return math.min(0.95 / speed, 0.65)
end

-- Catmull-Rom spline: passes through every key without stopping at each one.
local function sample(keys, t)
	local i = 1
	while i < #keys - 1 and t > keys[i + 1][1] do
		i += 1
	end
	local a, b, c, d = keys[math.max(i - 1, 1)], keys[i], keys[i + 1], keys[math.min(i + 2, #keys)]
	local u = math.clamp((t - b[1]) / (c[1] - b[1]), 0, 1)
	local pose = {}
	for channel = 2, 6 do
		local values = {}
		for axis = 1, 3 do
			local p0, p1, p2, p3 = a[channel][axis], b[channel][axis], c[channel][axis], d[channel][axis]
			values[axis] = 0.5 * (2 * p1 + (p2 - p0) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (3 * p1 - p0 - 3 * p2 + p3) * u * u * u)
		end
		pose[channel] = values
	end
	return pose
end

local function rotation(angles)
	return CFrame.fromEulerAnglesYXZ(math.rad(angles[1]), math.rad(angles[2]), math.rad(angles[3]))
end

-- Works with R15 and R6, and with both Motor6D and AnimationConstraint joints.
local function joints(character)
	local found = {}
	local slots = { RightShoulder = 2, ["Right Shoulder"] = 2, RightElbow = 3, Waist = 4, RootJoint = 4 }
	for _, item in character:GetDescendants() do
		local slot = slots[item.Name]
		if slot and (item:IsA("Motor6D") or item:IsA("AnimationConstraint")) then
			local base = if item:IsA("Motor6D") then item.C0 elseif item.Attachment0 then item.Attachment0.CFrame else CFrame.identity
			table.insert(found, { joint = item, slot = slot, base = base.Rotation })
		end
	end
	return found
end

local playing = setmetatable({}, { __mode = "k" })

function Animations.play(character, kind, speed)
	local model = character:FindFirstChild("Weapon")
	local grip = model and model.PrimaryPart
	local weld = grip and grip:FindFirstChild("Hold")
	local trail = grip and grip:FindFirstChildOfClass("Trail")
	local set = SETS[kind]
	if not weld or not trail or not set then
		return
	end

	local state = playing[character] or { combo = 0 }
	playing[character] = state
	if state.connection then
		state.connection:Disconnect()
	end
	state.combo = state.combo % #set + 1
	local animation = Animations[set[state.combo]]
	local rest = weld:GetAttribute("Rest") or weld.C0
	weld:SetAttribute("Rest", rest)

	local list = joints(character)
	local length = Animations.duration(speed)
	local elapsed = 0
	trail.Enabled = false
	state.connection = RunService.PreSimulation:Connect(function(dt)
		elapsed += dt
		local t = math.min(elapsed / length, 1)
		if t >= 1 or not weld.Parent then
			state.connection:Disconnect()
			weld.C0 = rest
			trail.Enabled = false
			return
		end
		local pose = sample(animation, t)
		-- Ease in and out so the swing blends with walking and idling.
		local weight = math.clamp(math.min(t / 0.18, (1 - t) / 0.3), 0, 1)
		weight = weight * weight * (3 - 2 * weight)
		for _, entry in list do
			local goal = entry.base:Inverse() * rotation(pose[entry.slot]) * entry.base
			entry.joint.Transform = entry.joint.Transform:Lerp(goal, weight)
		end
		local turn = rotation(pose[5])
		local moved = CFrame.new(rest.Position + turn:VectorToWorldSpace(Vector3.new(0, 0, -pose[6][1]))) * turn * rest.Rotation
		weld.C0 = rest:Lerp(moved, weight)
		trail.Enabled = t >= animation.trail[1] and t <= animation.trail[2]
	end)
end

return Animations

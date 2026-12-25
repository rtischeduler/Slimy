-- The server only announces where something is hopping to and when.
-- Each side remembers for itself where the hop started.
local SlimeMotion = {}

local starts = {} -- server: where each hop began
local hops = {} -- client: the hop being drawn

local SNAP = 90 -- farther than this is a teleport, not a hop

local function forget(slime)
	starts[slime] = nil
	hops[slime] = nil
end

local function arc(from, to, start, duration, height, now)
	local progress = math.clamp((now - start) / duration, 0, 1)
	local airborne = now >= start and progress < 1
	local lift = height * 4 * progress * (1 - progress)
	return from:Lerp(to, progress) + Vector3.new(0, lift, 0), progress, airborne
end

-- Server: call before changing the attributes of a new hop.
function SlimeMotion.begin(slime, from)
	if not starts[slime] then
		slime.Destroying:Connect(function()
			forget(slime)
		end)
	end
	starts[slime] = from
end

function SlimeMotion.sample(slime, now)
	local hop = hops[slime]
	if hop then
		return arc(hop.from, hop.to, hop.start, hop.duration, hop.height, now)
	end
	local to = slime:GetAttribute("To")
	return arc(starts[slime] or to, to, slime:GetAttribute("HopStart"), slime:GetAttribute("HopTime"), slime:GetAttribute("HopHeight"), now)
end

function SlimeMotion.direction(slime)
	local hop = hops[slime]
	return if hop then hop.to - hop.from else Vector3.zero
end

-- Client: draw every hop from wherever the slime currently appears, so a
-- late message never makes it jump.
function SlimeMotion.follow(slime)
	local to = slime:GetAttribute("To")
	hops[slime] = { from = to, to = to, start = 0, duration = 1, height = 0 }
	local changed = slime:GetAttributeChangedSignal("HopStart"):Connect(function()
		-- Wait a moment so the rest of the hop's values have arrived too.
		task.defer(function()
			if not hops[slime] then
				return
			end
			local now = workspace:GetServerTimeNow()
			local from = SlimeMotion.sample(slime, now)
			local goal = slime:GetAttribute("To")
			local sent = slime:GetAttribute("HopStart")
			local length = slime:GetAttribute("HopTime")
			local start = math.max(sent, now)
			if (goal - from).Magnitude > SNAP then
				from = goal
			end
			hops[slime] = {
				from = from,
				to = goal,
				start = start,
				-- Catch up a little when late, but never rush the hop.
				duration = math.max(sent + length - start, length * 0.7),
				height = slime:GetAttribute("HopHeight"),
			}
		end)
	end)
	return function()
		changed:Disconnect()
		forget(slime)
	end
end

function SlimeMotion.push(slime, to, duration, height)
	if not hops[slime] then
		return
	end
	local now = workspace:GetServerTimeNow()
	hops[slime] = { from = SlimeMotion.sample(slime, now), to = to, start = now, duration = duration, height = height }
end

return SlimeMotion

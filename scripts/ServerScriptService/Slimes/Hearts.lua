local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HEAL = 30
local LIFE = 20
local FLIGHT = 0.8
local REACH = 5

local spawned = Instance.new("RemoteEvent")
spawned.Name = "HeartDrop"
spawned.Parent = ReplicatedStorage

local taken = Instance.new("RemoteEvent")
taken.Name = "HeartTaken"
taken.Parent = ReplicatedStorage

local Hearts = {}

local list = {}
local nextId = 0

function Hearts.drop(from, to)
	nextId += 1
	local now = workspace:GetServerTimeNow()
	list[nextId] = { position = to, ready = now + FLIGHT, expires = now + LIFE }
	spawned:FireAllClients(nextId, from, to, now, FLIGHT)
end

function Hearts.step(targets, now)
	for id, heart in list do
		if now >= heart.expires then
			list[id] = nil
			taken:FireAllClients(id, nil, 0)
			continue
		end
		if now < heart.ready then
			continue
		end
		for _, entry in targets do
			local humanoid = entry.humanoid
			local offset = entry.root.Position - heart.position
			if humanoid.Health < humanoid.MaxHealth and Vector3.new(offset.X, 0, offset.Z).Magnitude < REACH and math.abs(offset.Y) < 8 then
				local healed = math.min(HEAL, humanoid.MaxHealth - humanoid.Health)
				humanoid.Health += healed
				list[id] = nil
				taken:FireAllClients(id, entry.player.UserId, math.ceil(healed))
				break
			end
		end
	end
end

return Hearts

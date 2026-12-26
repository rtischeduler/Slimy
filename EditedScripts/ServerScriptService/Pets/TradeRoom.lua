local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SLOTS = 6
local COUNTDOWN = 5
local INVITE_LIFE = 20
local COOLDOWN = 6

local TradeRoom = {}

function TradeRoom.start(api)
	local request = Instance.new("RemoteEvent")
	request.Name = "TradeRequest"
	request.Parent = ReplicatedStorage

	local update = Instance.new("RemoteEvent")
	update.Name = "TradeUpdate"
	update.Parent = ReplicatedStorage

	local rooms = {}
	local invites = {}
	local waits = {}

	local function tell(player, ...)
		if player.Parent then
			update:FireClient(player, ...)
		end
	end

	local function send(room)
		for side, player in room.players do
			local other = 3 - side
			tell(player, "state", {
				partner = room.players[other].DisplayName,
				mine = room.offers[side],
				theirs = room.offers[other],
				accepted = room.accepted[side],
				partnerAccepted = room.accepted[other],
				version = room.version,
				phase = room.phase,
				seconds = COUNTDOWN,
			})
		end
	end

	local function close(room, message)
		room.closed = true
		for _, player in room.players do
			rooms[player] = nil
			waits[player] = os.clock() + COOLDOWN
			tell(player, "closed", message)
		end
	end

	local function changed(room)
		room.version += 1
		room.accepted = { false, false }
		room.phase = "open"
		send(room)
	end

	local function commit(room, version)
		if room.closed or room.version ~= version or room.phase ~= "countdown" then
			return
		end
		room.phase = "working"
		send(room)
		local ran, done, message = pcall(api.trade, room.players[1], room.players[2], room.offers[1], room.offers[2])
		if not ran then
			warn("Trade error: " .. tostring(done))
		end
		close(room, if ran then message else "Trade failed")
	end

	local actions = {}

	function actions.invite(player, userId)
		if type(userId) ~= "number" or rooms[player] or (waits[player] or 0) > os.clock() then
			return tell(player, "notice", "Wait a moment before trading again")
		end
		local target = Players:GetPlayerByUserId(userId)
		if not target or target == player then
			return
		end
		if not api.inventory(player) or not api.inventory(target) then
			return tell(player, "notice", "Pets are still loading")
		end
		local pending = invites[target]
		if rooms[target] or (pending and pending.expires > os.clock()) then
			return tell(player, "notice", `{target.DisplayName} is busy`)
		end
		waits[player] = os.clock() + COOLDOWN
		invites[target] = { from = player, expires = os.clock() + INVITE_LIFE }
		tell(target, "invite", player.DisplayName, INVITE_LIFE)
		tell(player, "notice", `Request sent to {target.DisplayName}`)
	end

	function actions.answer(player, yes)
		local invite = invites[player]
		invites[player] = nil
		if not invite or invite.expires < os.clock() or not invite.from.Parent then
			return tell(player, "notice", "That request expired")
		end
		local from = invite.from
		if yes ~= true then
			return tell(from, "notice", `{player.DisplayName} declined`)
		end
		if rooms[player] or rooms[from] or not api.inventory(player) or not api.inventory(from) then
			return tell(player, "notice", "Trade is unavailable right now")
		end
		local room = { players = { from, player }, offers = { {}, {} }, accepted = { false, false }, version = 0, phase = "open" }
		rooms[from], rooms[player] = room, room
		send(room)
	end

	local function seat(player)
		local room = rooms[player]
		if not room or room.phase == "working" then
			return nil
		end
		return room, if room.players[1] == player then 1 else 2
	end

	function actions.add(player, entry)
		local room, side = seat(player)
		local list = room and api.inventory(player)
		if not list or type(entry) ~= "string" or #room.offers[side] >= SLOTS then
			return
		end
		local have, used = 0, 0
		for _, item in list do
			if item == entry then
				have += 1
			end
		end
		for _, item in room.offers[side] do
			if item == entry then
				used += 1
			end
		end
		if used < have then
			table.insert(room.offers[side], entry)
			changed(room)
		end
	end

	function actions.remove(player, index)
		local room, side = seat(player)
		if not room or type(index) ~= "number" or not room.offers[side][index] then
			return
		end
		table.remove(room.offers[side], index)
		changed(room)
	end

	function actions.accept(player, version)
		local room, side = seat(player)
		if not room or version ~= room.version or room.accepted[side] then
			return
		end
		if #room.offers[1] + #room.offers[2] == 0 then
			return tell(player, "notice", "Add a pet first")
		end
		room.accepted[side] = true
		if room.accepted[1] and room.accepted[2] then
			room.phase = "countdown"
			task.delay(COUNTDOWN, commit, room, version)
		end
		send(room)
	end

	function actions.cancel(player)
		local room = seat(player)
		if room then
			close(room, "Trade cancelled")
		end
	end

	request.OnServerEvent:Connect(function(player, name, value)
		local action = type(name) == "string" and actions[name]
		if action then
			action(player, value)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		invites[player] = nil
		waits[player] = nil
		local room = rooms[player]
		if room then
			if room.phase == "working" then
				rooms[player] = nil
			else
				close(room, "Your partner left")
			end
		end
	end)
end

return TradeRoom

local PetTrade = {}

function PetTrade.encode(pet)
	return table.concat({ pet.biome, pet.kind, pet.face, pet.rarity, pet.type or "Normal", pet.size or "Normal", pet.count or 1, pet.star or 0, pet.xp or 0 }, "|")
end

local function decode(entry)
	local data = string.split(entry, "|")
	return {
		biome = data[1],
		kind = tonumber(data[2]),
		face = data[3],
		rarity = tonumber(data[4]),
		type = data[5],
		size = data[6],
		count = tonumber(data[7]),
		star = tonumber(data[8]),
		xp = tonumber(data[9]),
	}
end

local function prepare(data, id, give, get)
	if not data then
		if #give > 0 then
			return nil
		end
		data = { owned = {} }
	end
	data.escrow = data.escrow or {}
	if data.escrow[id] then
		return data
	end
	local rest = table.clone(data.owned)
	local taken = {}
	for _, entry in give do
		local found = nil
		for index, pet in rest do
			if PetTrade.encode(pet) == entry then
				found = index
				break
			end
		end
		if not found then
			return nil
		end
		table.insert(taken, table.remove(rest, found))
	end
	local incoming = {}
	for _, entry in get do
		table.insert(incoming, decode(entry))
	end
	data.owned = rest
	data.escrow[id] = { give = taken, get = incoming }
	return data
end

local function settle(data, id, status)
	local held = data and data.escrow and data.escrow[id]
	if not held then
		return nil
	end
	local list = if status == "done" then held.get else held.give
	table.move(list, 1, #list, #data.owned + 1, data.owned)
	data.escrow[id] = nil
	if not next(data.escrow) then
		data.escrow = nil
	end
	return data
end

local function update(store, key, transform)
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return store:UpdateAsync(key, transform)
		end)
		if ok then
			return true, result
		end
		warn("Trade write failed: " .. tostring(result))
		if attempt < 3 then
			task.wait(attempt)
		end
	end
	return false, nil
end

local function decide(ledger, id, wanted)
	local ok, status = update(ledger, id, function(old)
		return old or wanted
	end)
	return if ok then status else nil
end

local function finish(store, key, id, status)
	local latest = nil
	local ok, result = update(store, key, function(data)
		latest = data
		return settle(data, id, status)
	end)
	if not ok then
		return nil
	end
	return result or latest
end

function PetTrade.execute(store, ledger, id, keyA, keyB, giveA, giveB)
	local okA, dataA = update(store, keyA, function(data)
		return prepare(data, id, giveA, giveB)
	end)
	local okB, dataB = false, nil
	if okA and dataA then
		okB, dataB = update(store, keyB, function(data)
			return prepare(data, id, giveB, giveA)
		end)
	end
	local ready = okA and dataA ~= nil and okB and dataB ~= nil
	local status = decide(ledger, id, if ready then "done" else "aborted")
	if not status and ready then
		status = decide(ledger, id, "aborted")
	end
	if status then
		dataA = finish(store, keyA, id, status) or dataA
		dataB = finish(store, keyB, id, status) or dataB
	end
	return status, dataA, dataB
end

function PetTrade.recover(store, ledger, key)
	local current = nil
	local ok = update(store, key, function(data)
		current = data
		return nil
	end)
	if not ok or not current then
		return nil
	end
	local ids = {}
	for id in current.escrow or {} do
		table.insert(ids, id)
	end
	for _, id in ids do
		local status = decide(ledger, id, "aborted")
		if status then
			current = finish(store, key, id, status) or current
		end
	end
	return current
end

return PetTrade

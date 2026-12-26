-- The pet collection grid and per-slime stats menu, shared by the shop and the inventory.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Slimes = ReplicatedStorage:WaitForChild("Slimes")
local SlimeKinds = require(Slimes:WaitForChild("SlimeKinds"))
local SlimeModel = require(Slimes:WaitForChild("SlimeModel"))
local PetConfig = require(Slimes:WaitForChild("PetConfig"))
local Biomes = require(ReplicatedStorage:WaitForChild("Map"):WaitForChild("Biomes"))
local PolyArt = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("PolyArt"))
local Motion = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Motion"))

local rgb = Color3.fromRGB
local WHITE = rgb(255, 255, 255)
local LOCKED = rgb(62, 62, 66)
local GREY = rgb(108, 108, 114)
local TOTAL = #PetConfig.Types * #PetConfig.Sizes * #PetConfig.Groups

local player = Players.LocalPlayer
local PetCollection = {}

local function make(className, parent, properties)
	local instance = Instance.new(className)
	for key, value in properties do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function round(instance)
	make("UICorner", instance, { CornerRadius = UDim.new(0, 10) })
	return instance
end

local function label(parent, value, x, y, width, height, color)
	local text = make("TextLabel", parent, {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, height),
		FontFace = Font.new(PolyArt.Font),
		Text = value,
		TextScaled = true,
		TextColor3 = color or WHITE,
	})
	make("UIStroke", text, { Color = PolyArt.Ink, Thickness = 1.5 })
	return text
end

local function picture(parent, kind, x, y, width, height)
	local view = make("ViewportFrame", parent, {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, height),
		Ambient = rgb(180, 180, 195),
		LightColor = WHITE,
		LightDirection = Vector3.new(-0.4, -1, 0.7),
	})
	view.CurrentCamera = make("Camera", view, {
		FieldOfView = 35,
		CFrame = CFrame.lookAt(Vector3.new(0, 5, -14), Vector3.new(0, 2.3, 0)),
	})
	local ok, part, center = pcall(SlimeModel.pet, kind, "^ ^")
	if ok then
		part.CFrame = CFrame.new(center)
		part.Parent = view
	end
	return view
end

local function grid(parent, position, size, height)
	local scroll = make("ScrollingFrame", parent, {
		Position = position,
		Size = size,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.fromOffset(0, 0),
	})
	make("UIGridLayout", scroll, {
		CellSize = UDim2.fromOffset(120, height),
		CellPadding = UDim2.fromOffset(6, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	return scroll
end

-- Reads the inventory. Returns how many of each variant is owned, with the best
-- rarity of each, keyed "biome|kind|type|size|count".
function PetCollection.owned()
	local owned = {}
	for _, entry in string.split(player:GetAttribute("PetInventory") or "", ";") do
		local data = string.split(entry, "|")
		if #data < 4 then
			continue
		end
		local key = table.concat({ data[1], data[2], data[5] or "Normal", data[6] or "Normal", data[7] or "1" }, "|")
		local item = owned[key] or { count = 0, rarity = 0, score = -1, stars = {} }
		item.count += 1
		local rarity, star, xp = tonumber(data[4]), tonumber(data[8]) or 0, tonumber(data[9]) or 0
		local group = item.stars[star] or { count = 0, score = -1 }
		item.stars[star] = group
		group.count += 1
		local score = star * 100000 + rarity * 10000 + xp
		if score > item.score then
			item.score, item.entry = score, entry
			item.rarity, item.star, item.xp = rarity, star, xp
		end
		if rarity * 10000 + xp > group.score then
			group.score, group.entry = rarity * 10000 + xp, entry
		end
		owned[key] = item
	end
	return owned
end

-- how many variants of one slime are owned, and which types
function PetCollection.progress(owned, biome, index)
	local total, types = 0, {}
	for _, kind in PetConfig.Types do
		for _, size in PetConfig.Sizes do
			for count = 1, #PetConfig.Groups do
				if owned[table.concat({ biome, index, kind.name, size.name, count }, "|")] then
					total += 1
					types[kind.name] = true
				end
			end
		end
	end
	return total, types
end

-- matches the numbers PetCombat gives a pet
local function describe(biome, rarity, variant, size, count, star, level)
	local group = PetConfig.Groups[count]
	local strength = PetConfig.strength(biome) * PetConfig.starBoost(star) * PetConfig.levelBoost(level)
	local health = math.floor(math.floor((75 + 25 * rarity) * size.health * group.health) * strength)
	local damage = (10 + 5 * rarity) * size.damage * group.damage * strength * (if variant == "Bouncer" then 1.4 else 1)
	return `HP {health}  DMG {math.floor(damage + 0.5)}`, `Speed x{math.floor(size.speed * group.speed * 100 + 0.5) / 100}`
end

local function team()
	local value = player:GetAttribute("Pet")
	return if value then string.split(value, ";") else {}
end

-- "Unequip" once it is on the team and no further copy can join it
local function action(entry)
	local list, used, have = team(), 0, 0
	for _, item in list do
		if item == entry then
			used += 1
		end
	end
	for _, item in string.split(player:GetAttribute("PetInventory") or "", ";") do
		if item == entry then
			have += 1
		end
	end
	return if used > 0 and (used >= have or #list >= 2) then "Unequip" else "Equip"
end

-- Adds a hidden stats menu to `page` and returns the function that opens it.
function PetCollection.stats(page)
	local panel = round(make("TextButton", page, {
		Name = "Stats",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = rgb(46, 38, 60),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 10,
	}))
	local title = label(panel, "", 90, 6, 300, 28)
	local function button(value, x, width, color)
		local instance = round(make("TextButton", panel, {
			Position = UDim2.fromOffset(x, 4),
			Size = UDim2.fromOffset(width, 32),
			BackgroundColor3 = color,
			Text = "",
		}))
		return instance, label(instance, value, 4, 4, width - 8, 24)
	end
	local back = button("Back", 6, 78, rgb(200, 84, 92))
	local equip, equipText = button("Equip", 398, 100, rgb(80, 170, 90))
	local fuse, fuseText = button("Fuse", 292, 100, rgb(150, 92, 220))
	title.Size = UDim2.fromOffset(196, 28)
	local scroll = grid(panel, UDim2.fromOffset(8, 42), UDim2.new(1, -16, 1, -48), 176)

	local biome, index, selected
	local ready, sure, busy, notice = nil, false, false, nil

	local function variantOf(entry)
		local data = entry and string.split(entry, "|")
		if not data or #data < 4 then
			return nil
		end
		return table.concat({ data[1], data[2], data[5] or "Normal", data[6] or "Normal", data[7] or "1" }, "|")
	end

	local function fusion(item)
		ready = nil
		local most = 0
		for star = 0, PetConfig.MaxStar - 1 do
			local group = item and item.stars[star]
			if group then
				most = math.max(most, group.count)
				if group.count >= PetConfig.FuseCount then
					ready = group.entry
					break
				end
			end
		end
		fuse.Visible = item ~= nil
		fuse.BackgroundColor3 = if ready then rgb(150, 92, 220) else GREY
		fuseText.Text = notice
			or if busy then "Fusing..."
			elseif sure and ready then "Sure?"
			elseif ready then "Fuse 3"
			else `Fuse {math.min(most, PetConfig.FuseCount)}/{PetConfig.FuseCount}`
	end

	local function refresh()
		if not panel.Visible then
			return
		end
		local kind = SlimeKinds[biome][index]
		local owned = PetCollection.owned()
		local total = PetCollection.progress(owned, biome, index)
		title.Text = `{if total > 0 then kind.name else "???"}  {total}/{TOTAL}`
		local current = owned[selected]
		equip.Visible = current ~= nil
		equipText.Text = action(current and current.entry)
		fusion(current)
		for _, child in scroll:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local order = 0
		for _, variant in PetConfig.Types do
			for _, size in PetConfig.Sizes do
				for count = 1, #PetConfig.Groups do
					order += 1
					local item = owned[table.concat({ biome, index, variant.name, size.name, count }, "|")]
					local card = round(make("TextButton", scroll, {
						LayoutOrder = order,
						BackgroundColor3 = if item then kind.color:Lerp(rgb(30, 24, 40), 0.45) else GREY,
						AutoButtonColor = item ~= nil,
						Text = "",
					}))
					local view = picture(card, PetConfig.look(kind, variant.name), 8, 2, 104, 68)
					view.ImageColor3 = if item then WHITE else LOCKED
					if not item then
						label(card, "???", 4, 90, 112, 28)
						continue
					end
					local name = PetConfig.title(variant.name, size.name, count)
					local level = PetConfig.level(item.xp)
					local top, bottom = describe(biome, item.rarity, variant.name, size, count, item.star, level)
					local progress = if level >= PetConfig.MaxLevel
						then "Max level"
						else `{item.xp - PetConfig.xpFor(level)}/{PetConfig.xpFor(level + 1) - PetConfig.xpFor(level)} XP`
					local stars = if item.star > 0 then ` {string.rep("★", item.star)}` else ""
					local rarity = PetConfig.Rarities[item.rarity]
					label(card, if name == "" then "Normal" else name, 4, 72, 112, 20)
					label(card, `{rarity.name}  x{item.count}`, 4, 94, 112, 16, rarity.color)
					label(card, top, 4, 114, 112, 16)
					label(card, bottom, 4, 132, 112, 16)
					label(card, `Lv {level}{stars}`, 4, 150, 112, 18, rgb(255, 220, 80))
					label(card, progress, 4, 2, 112, 14).ZIndex = 3
					local stroke = make("UIStroke", card, {
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						Color = WHITE,
						Thickness = 3,
						Enabled = variantOf(item.entry) == selected,
					})
					card.Activated:Connect(function()
						selected = variantOf(item.entry)
						sure, notice = false, nil
						for _, other in scroll:GetDescendants() do
							if other:IsA("UIStroke") and other.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then
								other.Enabled = other == stroke
							end
						end
						equip.Visible = true
						equipText.Text = action(item.entry)
						fusion(item)
					end)
				end
			end
		end
	end

	back.Activated:Connect(function()
		panel.Visible = false
	end)
	equip.Activated:Connect(function()
		local item = PetCollection.owned()[selected]
		if item then
			ReplicatedStorage.EquipPet:FireServer(item.entry, action(item.entry) == "Equip")
		end
	end)
	fuse.Activated:Connect(function()
		if busy or not ready then
			return
		end
		notice = nil
		if not sure then
			sure = true
			refresh()
			return
		end
		sure, busy = false, true
		local entry = ready
		refresh()
		local ran, done, message = pcall(function()
			return ReplicatedStorage:WaitForChild("FusePet"):InvokeServer(entry)
		end)
		busy = false
		if not ran or not done then
			notice = if ran and message == "Please wait" then "Wait" else "Failed"
		end
		refresh()
	end)
	player:GetAttributeChangedSignal("Pet"):Connect(refresh)
	player:GetAttributeChangedSignal("PetInventory"):Connect(refresh)

	return function(newBiome, newIndex, entry)
		biome, index, selected = newBiome, newIndex, variantOf(entry)
		sure, notice = false, nil
		panel.Visible = true
		scroll.CanvasPosition = Vector2.zero
		refresh()
	end
end

PetCollection.picture = picture

task.spawn(function()
	local remote = ReplicatedStorage:WaitForChild("PetLevelUp")
	local gui = make("ScreenGui", player:WaitForChild("PlayerGui"), { Name = "PetLevels", ResetOnSpawn = false })
	local shown = 0
	local toast = label(gui, "", 0, 0, 360, 30, rgb(255, 220, 80))
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 165)
	toast.Visible = false
	remote.OnClientEvent:Connect(function(biome, index, level)
		local kind = SlimeKinds[biome] and SlimeKinds[biome][index]
		if not kind then
			return
		end
		shown += 1
		local current = shown
		toast.Text = `{kind.name} reached Lv {level}!`
		toast.Visible = true
		Motion.pop(toast)
		task.delay(2.5, function()
			if shown == current then
				toast.Visible = false
			end
		end)
	end)
end)

-- fills `page` with one button per slime
function PetCollection.build(page)
	local scroll = grid(page, UDim2.fromOffset(0, 38), UDim2.new(1, 0, 1, -38), 156)
	local best = round(make("TextButton", page, {
		Position = UDim2.fromOffset(8, 0),
		Size = UDim2.fromOffset(150, 32),
		BackgroundColor3 = rgb(80, 170, 90),
		Text = "",
	}))
	label(best, "Equip Best", 4, 4, 142, 24)
	local equipped = label(page, "", 170, 6, 200, 22)
	best.Activated:Connect(function()
		ReplicatedStorage:WaitForChild("EquipBest"):FireServer()
	end)
	local function count()
		equipped.Text = `Equipped {#team()}/2`
	end
	player:GetAttributeChangedSignal("Pet"):Connect(count)
	count()
	local open = PetCollection.stats(page)
	local cards = {}
	local order = 0
	local everywhere = table.clone(Biomes.Order)
	table.move(Biomes.Planets, 1, #Biomes.Planets, #everywhere + 1, everywhere)
	for _, biome in everywhere do
		for index, kind in SlimeKinds[biome] or {} do
			order += 1
			local card = round(make("TextButton", scroll, { LayoutOrder = order, Text = "" }))
			local main = picture(card, kind, 8, 2, 104, 68)
			local title = label(card, "???", 4, 70, 112, 20)
			local types = {}
			for column, variant in PetConfig.Types do
				types[variant.name] = picture(card, PetConfig.look(kind, variant.name), 4 + (column - 1) * 38, 92, 36, 34)
			end
			local bar = round(make("Frame", card, {
				Position = UDim2.fromOffset(8, 132),
				Size = UDim2.fromOffset(104, 18),
				BackgroundColor3 = rgb(40, 34, 48),
			}))
			local fill = round(make("Frame", bar, { BackgroundColor3 = rgb(92, 214, 96), BorderSizePixel = 0 }))
			local amount = label(bar, "", 0, 1, 104, 16)
			card.Activated:Connect(function()
				open(biome, index)
			end)
			table.insert(cards, { biome = biome, index = index, kind = kind, card = card, main = main, title = title, types = types, fill = fill, amount = amount })
		end
	end

	local function refresh()
		local owned = PetCollection.owned()
		for _, item in cards do
			local total, types = PetCollection.progress(owned, item.biome, item.index)
			item.title.Text = if total > 0 then item.kind.name else "???"
			item.card.BackgroundColor3 = if total > 0 then item.kind.color:Lerp(rgb(30, 24, 40), 0.45) else GREY
			item.main.ImageColor3 = if total > 0 then WHITE else LOCKED
			for name, view in item.types do
				view.ImageColor3 = if types[name] then WHITE else LOCKED
			end
			item.fill.Size = UDim2.fromScale(total / TOTAL, 1)
			item.fill.Visible = total > 0
			item.amount.Text = `{total}/{TOTAL}`
		end
	end
	player:GetAttributeChangedSignal("PetInventory"):Connect(refresh)
	refresh()
end

function PetCollection.index(page)
	local scroll = make("ScrollingFrame", page, {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.fromOffset(0, 0),
	})
	make("UIListLayout", scroll, { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
	local cards, headers = {}, {}
	for order, set in PetConfig.Sets do
		local header = round(make("Frame", scroll, {
			LayoutOrder = order * 2 - 1,
			Size = UDim2.fromOffset(504, 30),
			BackgroundColor3 = rgb(84, 70, 110),
			BorderSizePixel = 0,
		}))
		local title = label(header, "", 10, 3, 260, 24)
		title.TextXAlignment = Enum.TextXAlignment.Left
		local reward = label(header, "", 274, 4, 220, 22)
		reward.TextXAlignment = Enum.TextXAlignment.Right
		headers[set] = { title = title, reward = reward }
		local holder = make("Frame", scroll, {
			LayoutOrder = order * 2,
			Size = UDim2.fromOffset(504, math.ceil(#set.biomes / 7) * 90 - 4),
			BackgroundTransparency = 1,
		})
		make("UIGridLayout", holder, {
			CellSize = UDim2.fromOffset(68, 86),
			CellPadding = UDim2.fromOffset(4, 4),
			SortOrder = Enum.SortOrder.LayoutOrder,
		})
		for place, biome in set.biomes do
			local kind = SlimeKinds[biome][1]
			local card = round(make("Frame", holder, { LayoutOrder = place, BackgroundColor3 = GREY, BorderSizePixel = 0 }))
			local view = picture(card, kind, 2, 2, 64, 58)
			local name = label(card, "???", 2, 62, 64, 20)
			table.insert(cards, { biome = biome, kind = kind, card = card, view = view, name = name })
		end
	end

	local function refresh()
		local found = {}
		for key in PetCollection.owned() do
			found[string.split(key, "|")[1]] = true
		end
		for _, item in cards do
			local have = found[item.biome] == true
			item.name.Text = if have then item.kind.name else "???"
			item.card.BackgroundColor3 = if have then item.kind.color:Lerp(rgb(30, 24, 40), 0.45) else GREY
			item.view.ImageColor3 = if have then WHITE else LOCKED
		end
		for set, header in headers do
			local total = PetConfig.collected(set, found)
			local done = total == #set.biomes
			header.title.Text = `{set.name}  {total}/{#set.biomes}`
			header.reward.Text = if done then `{set.text} active` else `Complete for {set.text}`
			header.reward.TextColor3 = if done then rgb(255, 220, 80) else WHITE
		end
	end
	player:GetAttributeChangedSignal("PetInventory"):Connect(refresh)
	refresh()
end

return PetCollection

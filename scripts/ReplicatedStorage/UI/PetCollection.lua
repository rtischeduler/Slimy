-- The pet collection grid and per-slime stats menu, shared by the shop and the inventory.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Slimes = ReplicatedStorage:WaitForChild("Slimes")
local SlimeKinds = require(Slimes:WaitForChild("SlimeKinds"))
local SlimeModel = require(Slimes:WaitForChild("SlimeModel"))
local PetConfig = require(Slimes:WaitForChild("PetConfig"))
local Biomes = require(ReplicatedStorage:WaitForChild("Map"):WaitForChild("Biomes"))
local PolyArt = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("PolyArt"))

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

local pending = {}
local working = false

local function queue(job)
	table.insert(pending, job)
	if working then
		return
	end
	working = true
	task.defer(function()
		while #pending > 0 do
			table.remove(pending, 1)()
			task.wait()
		end
		working = false
	end)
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
	queue(function()
		local ok, part, center = pcall(SlimeModel.pet, kind, "^ ^")
		if ok then
			part.CFrame = CFrame.new(center)
			part.Parent = view
		end
	end)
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
		local item = owned[key] or { count = 0, rarity = 0 }
		item.count += 1
		if tonumber(data[4]) > item.rarity then
			item.rarity = tonumber(data[4])
			item.entry = entry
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
local function describe(rarity, variant, size, count)
	local group = PetConfig.Groups[count]
	local health = math.floor((75 + 25 * rarity) * size.health * group.health)
	local damage = (10 + 5 * rarity) * size.damage * group.damage * (if variant == "Bouncer" then 1.4 else 1)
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
	local scroll = grid(panel, UDim2.fromOffset(8, 42), UDim2.new(1, -16, 1, -48), 156)

	local biome, index, selected

	local function refresh()
		if not panel.Visible then
			return
		end
		local kind = SlimeKinds[biome][index]
		local owned = PetCollection.owned()
		local total = PetCollection.progress(owned, biome, index)
		title.Text = `{if total > 0 then kind.name else "???"}  {total}/{TOTAL}`
		equip.Visible = selected ~= nil
		equipText.Text = action(selected)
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
					local top, bottom = describe(item.rarity, variant.name, size, count)
					local rarity = PetConfig.Rarities[item.rarity]
					label(card, if name == "" then "Normal" else name, 4, 72, 112, 20)
					label(card, `{rarity.name}  x{item.count}`, 4, 94, 112, 16, rarity.color)
					label(card, top, 4, 114, 112, 16)
					label(card, bottom, 4, 132, 112, 16)
					local stroke = make("UIStroke", card, {
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						Color = WHITE,
						Thickness = 3,
						Enabled = item.entry == selected,
					})
					card.Activated:Connect(function()
						selected = item.entry
						for _, other in scroll:GetDescendants() do
							if other:IsA("UIStroke") and other.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then
								other.Enabled = other == stroke
							end
						end
						equip.Visible = true
						equipText.Text = action(selected)
					end)
				end
			end
		end
	end

	back.Activated:Connect(function()
		panel.Visible = false
	end)
	equip.Activated:Connect(function()
		if selected then
			ReplicatedStorage.EquipPet:FireServer(selected, action(selected) == "Equip")
		end
	end)
	player:GetAttributeChangedSignal("Pet"):Connect(refresh)
	player:GetAttributeChangedSignal("PetInventory"):Connect(refresh)

	return function(newBiome, newIndex, entry)
		biome, index, selected = newBiome, newIndex, entry
		panel.Visible = true
		scroll.CanvasPosition = Vector2.zero
		refresh()
	end
end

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
	for _, biome in Biomes.Order do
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

return PetCollection

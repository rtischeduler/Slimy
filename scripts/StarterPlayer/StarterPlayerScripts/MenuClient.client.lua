local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local UserInputService = game:GetService("UserInputService")

local PolyArt = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("PolyArt"))
local Sfx = require(game:GetService("ReplicatedStorage"):WaitForChild("Sfx"))
local Motion = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Motion"))
local BiomePalette = require(ReplicatedStorage.UI:WaitForChild("BiomePalette"))
local MapGenerator = require(ReplicatedStorage:WaitForChild("Map"):WaitForChild("MapGenerator"))

local RebirthConfig = require(ReplicatedStorage:WaitForChild("Rebirth"):WaitForChild("RebirthConfig"))

local GameSettings = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("GameSettings"))

local DailyPanel = require(ReplicatedStorage.UI:WaitForChild("DailyPanel"))
local TradePanel = require(ReplicatedStorage.UI:WaitForChild("TradePanel"))

local rgb = Color3.fromRGB
local WHITE = rgb(255, 255, 255)
local INK = PolyArt.Ink
local CREAM = rgb(255, 238, 208)

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "Menus"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
Motion.watch(gui)

local function make(className, parent, properties)
	local instance = Instance.new(className)
	for key, value in properties do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function art(className, parent, image, fallback, properties)
	local instance = make(className, parent, properties)
	instance.BorderSizePixel = 0
	if image then
		instance.BackgroundTransparency = 1
		instance.ImageContent = Content.fromObject(image)
	else
		instance.BackgroundColor3 = fallback
		make("UICorner", instance, { CornerRadius = UDim.new(0, 10) })
	end
	return instance
end

local function text(parent, value, size, position, textSize, color)
	local label = make("TextLabel", parent, {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = size,
		FontFace = Font.new(PolyArt.Font),
		Text = value,
		TextSize = textSize,
		TextColor3 = color or WHITE,
	})
	make("UIStroke", label, { Color = INK, Thickness = math.max(textSize / 12, 1.5) })
	return label
end

local function panelImage(width, height, color, cut, seed)
	return PolyArt.image(PolyArt.panel(width, height, color, cut, seed))
end

local BASE = rgb(225, 225, 225)
local FADE = TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local WINDOW_COLOR = BASE
local SLOT_COLOR = BASE

local themed = { window = {}, slot = {}, button = {}, header = {} }

local function theme(role, instance)
	table.insert(themed[role], instance)
	return instance
end

local windowImage = panelImage(560, 400, WINDOW_COLOR, 30, 11)
local slotImage = panelImage(72, 72, SLOT_COLOR, 14, 23)
local buttonImage = panelImage(88, 88, BASE, 20, 5)
local closeImage = panelImage(52, 52, rgb(240, 74, 84), 14, 9)

local function slot(parent, position, size)
	return theme("slot", art("ImageLabel", parent, slotImage, SLOT_COLOR, {
		Position = position,
		Size = UDim2.fromOffset(size, size),
	}))
end

local function action(parent, value, color, position, seed)
	local image = panelImage(180, 48, color, 14, seed)
	local button = art("ImageButton", parent, image, color, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = position,
		Size = UDim2.fromOffset(180, 48),
		AutoButtonColor = false,
		Active = false,
		Selectable = false,
	})
	if image then
		button.ImageTransparency = 0.35
	else
		button.BackgroundTransparency = 0.35
	end
	text(button, value, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), 22)
	return button
end

local builders = {}

function builders.Inventory(body)
	local holder = make("Frame", body, {
		Position = UDim2.fromOffset(0, 38),
		Size = UDim2.new(1, 0, 1, -38),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	})
	local pages, current = {}, 1
	for index, name in { "Pets", "Weapons", "Abilities", "Index" } do
		pages[index] = make("Frame", holder, {
			Name = if name == "Pets" then "CollectionPage" else name .. "Page",
			Position = UDim2.fromScale(index - 1, 0),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
		})
		local tab = make("TextButton", body, {
			Position = UDim2.fromOffset(index * 128 - 122, 0),
			Size = UDim2.fromOffset(122, 32),
			BackgroundColor3 = rgb(84, 70, 110),
			BorderSizePixel = 0,
			Text = "",
		})
		make("UICorner", tab, { CornerRadius = UDim.new(0, 10) })
		text(tab, name, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), 22)
		tab.Activated:Connect(function()
			if current == index then
				return
			end
			current = index
			for order, page in pages do
				TweenService:Create(page, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Position = UDim2.fromScale(order - index, 0) }):Play()
			end
		end)
	end
end

local openMenu
local leaveTrade

function builders.Trade(body)
	leaveTrade = TradePanel.build(body, slot, function()
		openMenu("Trade")
	end)
end

function builders.Shop(body)
	local card = panelImage(150, 150, SLOT_COLOR, 18, 41)
	for column = 0, 2 do
		local panel = theme("slot", art("ImageLabel", body, card, SLOT_COLOR, {
			Position = UDim2.fromOffset(20 + column * 165, 12),
			Size = UDim2.fromOffset(150, 150),
		}))
		if column == 0 then
			panel.Name = "PetsSlot"
		elseif column == 1 then
			panel.Name = "WeaponsSlot"
		else
			panel.Name = "AbilitiesSlot"
		end
	end
	local wide = panelImage(480, 132, SLOT_COLOR, 18, 43)
	theme("slot", art("ImageLabel", body, wide, SLOT_COLOR, {
		Name = "UpgradesSlot",
		Position = UDim2.fromOffset(20, 176),
		Size = UDim2.fromOffset(480, 132),
	}))
end

local Config = require(ReplicatedStorage.Map:WaitForChild("MapConfig"))
local Biomes = require(ReplicatedStorage.Map:WaitForChild("Biomes"))
local SEGMENT = Config.ChunkLength * Config.ChunksPerBiome
local choose = nil

local function greyed(canvas)
	local result = PolyArt.canvas(canvas.width, canvas.height)
	local pixels = result.pixels
	buffer.copy(pixels, 0, canvas.pixels)
	for offset = 0, buffer.len(pixels) - 4, 4 do
		local light = buffer.readu8(pixels, offset) * 0.3
			+ buffer.readu8(pixels, offset + 1) * 0.59
			+ buffer.readu8(pixels, offset + 2) * 0.11
		local value = math.floor(70 + light * 0.4)
		buffer.writeu8(pixels, offset, value)
		buffer.writeu8(pixels, offset + 1, value)
		buffer.writeu8(pixels, offset + 2, value)
	end
	return result
end

function builders.Teleport(body)
	local holder = make("Frame", body, {
		Position = UDim2.fromOffset(0, 38),
		Size = UDim2.new(1, 0, 1, -38),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	})
	local pages, shown = {}, 1
	for index, name in { "Biomes", "Worlds" } do
		pages[index] = make("Frame", holder, {
			Name = name .. "Page",
			Position = UDim2.fromScale(index - 1, 0),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
		})
		local tab = make("TextButton", body, {
			Position = UDim2.fromOffset(index * 130 + 1, 0),
			Size = UDim2.fromOffset(122, 32),
			BackgroundColor3 = rgb(84, 70, 110),
			BorderSizePixel = 0,
			Text = "",
		})
		make("UICorner", tab, { CornerRadius = UDim.new(0, 10) })
		text(tab, name, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), 22)
		tab.Activated:Connect(function()
			if shown == index then
				return
			end
			shown = index
			for order, page in pages do
				TweenService:Create(page, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Position = UDim2.fromScale(order - index, 0) }):Play()
			end
		end)
	end

	local function scroller(parent, top)
		local list = make("ScrollingFrame", parent, {
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, top),
			Size = UDim2.new(1, 0, 1, -top),
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ScrollBarThickness = 6,
		})
		make("UIGridLayout", list, {
			CellSize = UDim2.fromOffset(96, 98),
			CellPadding = UDim2.fromOffset(5, 5),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
		})
		make("UIPadding", list, { PaddingTop = UDim.new(0, 4), PaddingRight = UDim.new(0, 6) })
		return list
	end
	local biomeList = scroller(pages[1], 0)
	local planetList = scroller(pages[2], 70)

	local worlds = {}
	for index, info in { { "World 1: Earth", rgb(70, 170, 90), 0 }, { "World 2: Space", rgb(92, 70, 170), #Biomes.Order } } do
		local button = make("TextButton", pages[2], {
			Position = UDim2.fromOffset((index - 1) * 254 + 10, 4),
			Size = UDim2.fromOffset(246, 58),
			BorderSizePixel = 0,
			Text = "",
			BackgroundColor3 = info[2],
		})
		make("UICorner", button, { CornerRadius = UDim.new(0, 14) })
		local label = text(button, info[1], UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), 22)
		worlds[index] = { button = button, label = label, name = info[1], color = info[2], segment = info[3] }
		button.Activated:Connect(function()
			if (player:GetAttribute("Furthest") or 0) // SEGMENT >= info[3] and choose then
				choose(info[3])
			else
				Sfx.play("Close")
			end
		end)
	end

	local cellImage = panelImage(96, 98, BASE, 14, 67)
	local grey = rgb(122, 122, 128)
	local arts = {}
	local cells = {}

	local function paint(cell)
		local style = BiomePalette[cell.biome]
		local color = if cell.unlocked then style[2] else grey
		if cell.button.BackgroundTransparency < 1 then
			cell.button.BackgroundColor3 = color
		else
			local boost = 255 / 225
			cell.button.ImageColor3 = Color3.new(math.min(color.R * boost, 1), math.min(color.G * boost, 1), math.min(color.B * boost, 1))
		end
		cell.label.TextColor3 = if cell.unlocked then WHITE else rgb(170, 170, 176)
		local art = arts[cell.biome]
		if art and cell.image then
			PolyArt.write(cell.image, if cell.unlocked then art.color else art.grey)
		end
	end

	local function create(index)
		local biome = Biomes.segmentName(index - 1)
		local button = art("ImageButton", if index > #Biomes.Order then planetList else biomeList, cellImage, grey, {
			Name = biome,
			LayoutOrder = index,
			AutoButtonColor = false,
		})
		button:SetAttribute("Silent", true)
		local image = PolyArt.image(PolyArt.canvas(56, 56))
		if image then
			art("ImageLabel", button, image, WHITE, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.4),
				Size = UDim2.fromOffset(56, 56),
			})
		end
		local label = text(button, BiomePalette[biome][1], UDim2.new(1, -6, 0, 24), UDim2.new(0.5, 0, 1, -16), 13)
		label.TextScaled = true
		make("UITextSizeConstraint", label, { MaxTextSize = 14 })
		local cell = { button = button, image = image, label = label, biome = biome, unlocked = false }
		cells[index] = cell
		button.Activated:Connect(function()
			if cell.unlocked and choose then
				choose(index - 1)
			else
				Sfx.play("Close")
			end
		end)
		paint(cell)
	end

	local function refresh()
		local reached = (player:GetAttribute("Furthest") or 0) // SEGMENT + 1
		for index = #cells + 1, #Biomes.Order + #Biomes.Planets do
			create(index)
		end
		for _, world in worlds do
			local open = reached > world.segment
			world.button.BackgroundColor3 = if open then world.color else grey
			local needsRebirth = world.segment > 0 and (player:GetAttribute("Rebirths") or 0) < RebirthConfig.SpaceRebirths
			world.label.Text = if needsRebirth then "World 2: 1 rebirth" elseif open then world.name else world.name .. " (locked)"
			if needsRebirth then
				world.button.BackgroundColor3 = grey
			end
		end
		for index, cell in cells do
			local unlocked = index <= reached
			if cell.unlocked ~= unlocked then
				cell.unlocked = unlocked
				paint(cell)
			end
		end
	end

	player:GetAttributeChangedSignal("Furthest"):Connect(refresh)
	player:GetAttributeChangedSignal("Rebirths"):Connect(refresh)
	refresh()

	task.spawn(function()
		for index = 1, #Biomes.Order + #Biomes.Planets do
			local biome = Biomes.segmentName(index - 1)
			local color = PolyArt.icon(biome, 56)
			arts[biome] = { color = color, grey = greyed(color) }
			for _, cell in cells do
				if cell.biome == biome then
					paint(cell)
				end
			end
			task.wait()
		end
	end)
end

local close -- set once `show` exists

local function commas(value)
	local result = tostring(math.floor(value))
	local changed
	repeat
		result, changed = string.gsub(result, "^(%d+)(%d%d%d)", "%1,%2")
	until changed == 0
	return result
end

function builders.Rebirth(body)
	local icon = PolyArt.image(PolyArt.icon("Rebirth", 96))
	art("ImageLabel", body, icon, rgb(255, 120, 190), {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(260, 52),
		Size = UDim2.fromOffset(96, 96),
	})
	local total = text(body, "", UDim2.fromOffset(480, 30), UDim2.fromOffset(260, 118), 28)
	local coin = PolyArt.image(PolyArt.icon("Coin", 48))
	art("ImageLabel", body, coin, rgb(255, 206, 62), {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(178, 157),
		Size = UDim2.fromOffset(34, 34),
	})
	local cost = text(body, "", UDim2.fromOffset(200, 30), UDim2.fromOffset(282, 157), 26, CREAM)
	text(body, "Resets coins, weapons, worlds and biomes", UDim2.fromOffset(480, 24), UDim2.fromOffset(260, 195), 19)
	text(body, "Keeps upgrades, abilities and pets", UDim2.fromOffset(480, 24), UDim2.fromOffset(260, 219), 19)
	local note = text(body, "", UDim2.fromOffset(480, 22), UDim2.fromOffset(260, 244), 17, CREAM)

	local green = rgb(100, 204, 96)
	local image = panelImage(180, 48, green, 14, 31)
	local button = art("ImageButton", body, image, green, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(260, 262),
		Size = UDim2.fromOffset(180, 48),
		AutoButtonColor = false,
	})
	local label = text(button, "Rebirth", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), 24)

	local busy = false
	local problem = nil
	local function refresh()
		local count = player:GetAttribute("Rebirths")
		local price = RebirthConfig.cost(count or 0)
		local coins = player:GetAttribute("Coins") or 0
		total.Text = if count then `Rebirths: {count}` else "Loading..."
		cost.Text = `{commas(price)} coins`
		note.Text = problem
			or if (count or 0) < RebirthConfig.SpaceRebirths
				then "Your first rebirth unlocks World 2"
				else "World 2 is unlocked for you"
		local ready = count ~= nil and coins >= price and not busy
		label.Text = if busy then "Rebirthing..." elseif count and coins < price then "Need more coins" else "Rebirth"
		label.TextSize = if label.Text == "Rebirth" then 24 else 18
		if image then
			button.ImageTransparency = if ready then 0 else 0.45
		else
			button.BackgroundTransparency = if ready then 0 else 0.45
		end
	end
	for _, attribute in { "Rebirths", "Coins" } do
		player:GetAttributeChangedSignal(attribute):Connect(function()
			problem = nil
			refresh()
		end)
	end
	refresh()

	button.Activated:Connect(function()
		local count = player:GetAttribute("Rebirths")
		if busy or not count or (player:GetAttribute("Coins") or 0) < RebirthConfig.cost(count) then
			return
		end
		busy, problem = true, nil
		refresh()
		local remote = ReplicatedStorage:FindFirstChild("RebirthRequest")
		local ran, done, reason = false, false, nil
		if remote then
			ran, done, reason = pcall(remote.InvokeServer, remote)
		end
		busy = false
		if ran and done then
			close("Rebirth") -- the death screen takes it from here
		else
			problem = if ran then reason else "Rebirth is unavailable right now"
		end
		refresh()
	end)
end

function builders.Settings(body)
	local ON, OFF = rgb(96, 196, 92), rgb(140, 130, 150)
	local function name(value, row)
		local label = text(body, value, UDim2.fromOffset(180, 30), UDim2.fromOffset(110, 18 + row * 44), 22)
		label.TextXAlignment = Enum.TextXAlignment.Left
	end
	local function round(instance, radius)
		make("UICorner", instance, { CornerRadius = UDim.new(0, radius) })
		make("UIStroke", instance, { Color = INK, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
		return instance
	end
	local refreshers = {}
	local dragging = nil

	for row, info in { { "Master volume", "master" }, { "Music volume", "music" }, { "SFX volume", "sfx" } } do
		local title, key = info[1], info[2]
		name(title, row - 1)
		local y = 18 + (row - 1) * 44
		-- taller than the bar it shows, so a finger can grab it
		local hit = make("TextButton", body, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(220, y),
			Size = UDim2.fromOffset(220, 36),
			BackgroundTransparency = 1,
			Text = "",
		})
		hit:SetAttribute("Still", true)
		hit:SetAttribute("Silent", true)
		local track = round(make("Frame", hit, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.new(1, 0, 0, 14),
			BackgroundColor3 = rgb(84, 70, 110),
			BorderSizePixel = 0,
		}), 7)
		local fill = make("Frame", track, { BackgroundColor3 = ON, BorderSizePixel = 0 })
		make("UICorner", fill, { CornerRadius = UDim.new(0, 7) })
		local knob = round(make("Frame", track, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(24, 24),
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
		}), 12)
		local percent = text(body, "", UDim2.fromOffset(64, 28), UDim2.fromOffset(484, y), 20, CREAM)
		local function drag(x)
			local amount = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
			GameSettings.set(key, math.floor(amount * 20 + 0.5) / 20)
		end
		hit.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = drag
				drag(input.Position.X)
			end
		end)
		table.insert(refreshers, function()
			local value = GameSettings.get(key)
			fill.Size = UDim2.fromScale(value, 1)
			knob.Position = UDim2.fromScale(value, 0.5)
			percent.Text = `{math.floor(value * 100 + 0.5)}%`
		end)
	end

	for row, info in { { "Visual effects", "vfx" }, { "Indicators", "indicators" }, { "Hit flash", "flash" } } do
		local title, key = info[1], info[2]
		name(title, row + 2)
		local button = round(make("TextButton", body, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(220, 18 + (row + 2) * 44),
			Size = UDim2.fromOffset(96, 34),
			BorderSizePixel = 0,
			Text = "",
		}), 12)
		local label = text(button, "", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), 20)
		button.Activated:Connect(function()
			GameSettings.set(key, not GameSettings.get(key))
		end)
		table.insert(refreshers, function()
			local on = GameSettings.get(key)
			button.BackgroundColor3 = if on then ON else OFF
			label.Text = if on then "On" else "Off"
		end)
	end

	name("Flash color", 6)
	for index, color in GameSettings.FlashColors do
		local swatch = round(make("TextButton", body, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(220 + (index - 1) * 46, 18 + 6 * 44),
			Size = UDim2.fromOffset(34, 34),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Text = "",
		}), 10)
		local mark = make("Frame", swatch, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(12, 12),
			BackgroundColor3 = INK,
			BorderSizePixel = 0,
		})
		make("UICorner", mark, { CornerRadius = UDim.new(1, 0) })
		swatch.Activated:Connect(function()
			GameSettings.set("flashColor", index)
		end)
		table.insert(refreshers, function()
			mark.Visible = GameSettings.get("flashColor") == index
		end)
	end

	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			dragging(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = nil
		end
	end)

	local function refresh()
		for _, update in refreshers do
			update()
		end
	end
	GameSettings.Changed:Connect(refresh)
	refresh()
end

function builders.Daily(body, button)
	DailyPanel.build(body, button, theme)
end

local menus = {
	{ name = "Inventory", key = Enum.KeyCode.B, hint = "B", color = rgb(236, 140, 62) },
	{ name = "Trade", key = Enum.KeyCode.T, hint = "T", color = rgb(84, 170, 240) },
	{ name = "Shop", key = Enum.KeyCode.G, hint = "G", color = rgb(96, 196, 92) },
	{ name = "Teleport", key = Enum.KeyCode.Y, hint = "Y", color = rgb(150, 110, 230), right = true },
	{ name = "Rebirth", key = Enum.KeyCode.R, hint = "R", color = rgb(255, 120, 190), right = true, wide = true },
	{ name = "Daily", key = Enum.KeyCode.J, hint = "J", color = rgb(255, 196, 44), right = true, wide = true },
	{ name = "Settings", key = Enum.KeyCode.P, color = rgb(196, 208, 224), top = true },
}
local sideButtons = {}

local windows = {}
local scales = {}
local opened = nil

local function fit()
	local camera = workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	return math.clamp(math.min(viewport.X / 720, viewport.Y / 620), 0.45, 1.25)
end

local HOME = UDim2.fromScale(0.5, 0.52)
local BELOW = UDim2.fromScale(0.5, 1.6)
local LEFT = UDim2.fromScale(-0.6, 0.52)
local RIGHT = UDim2.fromScale(1.6, 0.52)
local ORDER = { Inventory = 1, Trade = 2, Shop = 3, Teleport = 4, Rebirth = 5, Daily = 6, Settings = 7 }

local function slide(window, goal, direction, hide)
	local tween = TweenService:Create(window, TweenInfo.new(0.45, Enum.EasingStyle.Back, direction), { Position = goal })
	if hide then
		tween.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed then
				window.Visible = false
			end
		end)
	end
	tween:Play()
end

local function show(name, quiet)
	local previous = opened
	opened = if previous == name then nil else name
	gui:SetAttribute("Open", opened ~= nil)
	if previous == "Trade" and leaveTrade then
		leaveTrade()
	end
	if not quiet then
		Sfx.play(if opened then "Click" else "Close")
	end
	if opened == "Inventory" then
		gui:FindFirstChild("Dot", true).Visible = false
	end
	if opened then
		for _, child in windows[opened]:GetChildren() do
			if child:IsA("ImageLabel") or child:IsA("ImageButton") then
				Motion.pop(child, 0.12)
			end
		end
	end
	local forward = previous and opened and ORDER[opened] > ORDER[previous]
	if previous then
		local goal = if not opened then BELOW elseif forward then LEFT else RIGHT
		slide(windows[previous], goal, if opened then Enum.EasingDirection.Out else Enum.EasingDirection.In, true)
	end
	if opened then
		local window = windows[opened]
		scales[opened].Scale = fit()
		if not window.Visible then
			window.Position = if not previous then BELOW elseif forward then RIGHT else LEFT
			window.Visible = true
		end
		slide(window, HOME, Enum.EasingDirection.Out)
	end
end

local bar = make("Frame", gui, {
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 14, 0.45, 0),
	Size = UDim2.fromOffset(88, 320),
})
local barScale = make("UIScale", bar, {})
make("UIListLayout", bar, { Padding = UDim.new(0, 18), SortOrder = Enum.SortOrder.LayoutOrder })

local halfImage = panelImage(85, 85, BASE, 20, 5)
local wideImage = panelImage(180, 64, BASE, 16, 53)

-- wrapped in a frame: scripts treat image buttons directly in this gui as open windows
local corner = make("Frame", gui, { Name = "SettingsAnchor", BackgroundTransparency = 1, Size = UDim2.fromOffset(52, 52) })

for order, menu in menus do
	local width, height = 88, 88
	if menu.wide then
		width, height = 180, 64
	elseif menu.right then
		width, height = 85, 85
	end
	local picture = if menu.wide then wideImage elseif menu.right then halfImage else buttonImage
	local button = art("ImageButton", if menu.top then corner else bar, picture, BASE, {
		Name = menu.name,
		LayoutOrder = order,
		Size = UDim2.fromOffset(width, height),
		AutoButtonColor = false,
	})
	local icon = PolyArt.image(PolyArt.icon(if menu.name == "Inventory" then "Bag" else menu.name, 64))
	if icon then
		art("ImageLabel", button, icon, WHITE, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = if menu.wide then UDim2.new(0, 34, 0.5, 0) else UDim2.fromScale(0.5, 0.44),
			Size = if menu.wide then UDim2.fromOffset(50, 50) else UDim2.fromOffset(60, 60),
		})
	end
	if menu.top then
		-- small, icon only, and it follows the size of its anchor
		button.Size = UDim2.fromScale(1, 1)
		local gear = button:FindFirstChildOfClass("ImageLabel")
		if gear then
			gear.Position = UDim2.fromScale(0.5, 0.5)
			gear.Size = UDim2.fromScale(0.72, 0.72)
		end
	elseif menu.wide then
		text(button, menu.name, UDim2.fromOffset(116, 30), UDim2.new(0, 114, 0.5, 0), 26)
	else
		text(button, menu.name, UDim2.fromOffset(if menu.right then 85 else 96, 24), UDim2.new(0.5, 0, 1, -8), if menu.right then 17 else 19)
	end
	if menu.right then
		table.insert(sideButtons, button)
	end
	if UserInputService.KeyboardEnabled and menu.hint then
		text(button, menu.hint, UDim2.fromOffset(20, 20), UDim2.fromOffset(if menu.wide then 164 else 16, 14), 14, CREAM)
	end

	local hover = make("UIScale", button, { Name = "Hover" })
	local dot = menu.name == "Inventory" and make("Frame", button, {
		Name = "Dot",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(22, 22),
		BackgroundColor3 = rgb(240, 56, 66),
		Visible = false,
		ZIndex = 4,
	})
	if dot then
		make("UICorner", dot, { CornerRadius = UDim.new(1, 0) })
		make("UIStroke", dot, { Color = WHITE, Thickness = 2 })
	end
	hover.Scale = 0
	Motion.tween(hover, { Scale = 1 }, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, order * 0.08))
	button:SetAttribute("Silent", true)
	button.Activated:Connect(function()
		show(menu.name)
	end)

	local window = art("ImageButton", gui, windowImage, WINDOW_COLOR, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(560, 400),
		AutoButtonColor = false,
		Selectable = false,
		Visible = false,
		ZIndex = 2,
	})
	window:SetAttribute("Still", true)
	theme("button", button)
	theme("window", window)
	scales[menu.name] = make("UIScale", window, {})
	windows[menu.name] = window

	local header = art("ImageLabel", window, panelImage(280, 64, BASE, 18, order * 7), BASE, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(280, 64),
	})
	theme("header", header)
	text(header, menu.name, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), 36)

	local exit = art("ImageButton", window, closeImage, rgb(240, 74, 84), {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -16, 0, 16),
		Size = UDim2.fromOffset(52, 52),
		AutoButtonColor = false,
		ZIndex = 3,
	})
	text(exit, "X", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), 28)
	exit:SetAttribute("Silent", true)
	exit.Activated:Connect(function()
		show(menu.name)
	end)

	local body = make("Frame", window, {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(20, 60),
		Size = UDim2.fromOffset(520, 320),
	})
	builders[menu.name](body, button)
end

local counter = make("Frame", gui, {
	Name = "CoinCounter",
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 70),
	Size = UDim2.fromOffset(180, 56),
})
local counterScale = make("UIScale", counter, {})
-- Shift Lock (left) and Teleport (right) share the row under the coins; Rebirth spans the next one
for _, button in sideButtons do
	if button.Name == "Rebirth" then
		button.Position = UDim2.new(0, 0, 1, 105)
	elseif button.Name == "Daily" then
		button.Position = UDim2.new(0, 0, 1, 179)
	else
		button.AnchorPoint = Vector2.new(1, 0)
		button.Position = UDim2.new(1, 0, 1, 10)
	end
	button.Parent = counter
end
local panel = theme("button", art("ImageLabel", counter, panelImage(180, 56, BASE, 16, 53), BASE, {
	Name = "Panel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1),
}))
make("UIScale", panel, { Name = "Bounce" })
local coinImage = PolyArt.image(PolyArt.icon("Coin", 48))
art("ImageLabel", panel, coinImage, rgb(255, 206, 62), {
	Name = "Icon",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0, 30, 0.5, 0),
	Size = UDim2.fromOffset(44, 44),
})
text(panel, "0", UDim2.fromOffset(116, 30), UDim2.new(0, 114, 0.5, 0), 26).Name = "Amount"

-- rebirth count, sitting just above the coins and the same width
local tally = theme("button", art("ImageLabel", counter, panelImage(180, 44, BASE, 14, 59), BASE, {
	Name = "RebirthCounter",
	Position = UDim2.fromOffset(0, -52),
	Size = UDim2.fromOffset(180, 44),
}))
art("ImageLabel", tally, PolyArt.image(PolyArt.icon("Rebirth", 36)), rgb(255, 120, 190), {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0, 30, 0.5, 0),
	Size = UDim2.fromOffset(36, 36),
})
local tallyText = text(tally, "0", UDim2.fromOffset(116, 28), UDim2.new(0, 114, 0.5, 0), 24)
local function count()
	tallyText.Text = tostring(player:GetAttribute("Rebirths") or 0)
end
player:GetAttributeChangedSignal("Rebirths"):Connect(count)
count()

do
	local pass = theme("button", art("ImageButton", counter, panelImage(56, 56, BASE, 14, 61), BASE, {
		Name = "DoubleCoinsBuy",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(-8, 0),
		Size = UDim2.fromOffset(56, 56),
		AutoButtonColor = false,
	}))
	art("ImageLabel", pass, coinImage, rgb(255, 206, 62), {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(34, 34),
	})
	text(pass, "2x", UDim2.fromOffset(52, 22), UDim2.new(0.5, 0, 1, -10), 20, rgb(255, 224, 80))
	pass.Activated:Connect(function()
		MarketplaceService:PromptGamePassPurchase(player, 2133077435)
	end)
	local function owned()
		pass.Visible = player:GetAttribute("DoubleCoins") ~= true
	end
	player:GetAttributeChangedSignal("DoubleCoins"):Connect(owned)
	owned()
end

openMenu = function(name)
	if opened ~= name then
		show(name)
	end
end

close = function(name)
	if opened == name then
		show(name)
	end
end

choose = function(segment)
	if opened ~= "Teleport" then
		return
	end
	show("Teleport")
	local remote = ReplicatedStorage:FindFirstChild("BiomeTeleport")
	if remote then
		remote:FireServer(segment)
	end
end

gui:GetAttributeChangedSignal("Close"):Connect(function()
	if opened then
		show(opened, true)
	end
end)

local function resize()
	barScale.Scale = fit()
	counterScale.Scale = fit()
	if opened then
		scales[opened].Scale = fit()
	end
end

local camera = workspace.CurrentCamera
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
end
resize()

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	for _, menu in menus do
		if input.KeyCode == menu.key then
			show(menu.name)
		end
	end
end)

local function tint(color)
	local boost = 255 / 225
	return Color3.new(math.min(color.R * boost, 1), math.min(color.G * boost, 1), math.min(color.B * boost, 1))
end

local function recolor(biome, instant)
	local style = BiomePalette[biome]
	if not style then
		return
	end
	local main, accent = style[2], style[3]
	local colors = {
		window = accent:Lerp(main, 0.25),
		slot = accent:Lerp(main, 0.6),
		button = accent:Lerp(main, 0.3),
		header = main,
	}
	for role, instances in themed do
		for _, instance in instances do
			local goal = if instance.BackgroundTransparency < 1
				then { BackgroundColor3 = colors[role] }
				else { ImageColor3 = tint(colors[role]) }
			if instant then
				for property, value in goal do
					instance[property] = value
				end
			else
				TweenService:Create(instance, FADE, goal):Play()
			end
		end
	end
end

task.spawn(function()
	local holder = player.PlayerGui:WaitForChild("BiomeProgress"):WaitForChild("Holder")
	local function follow()
		local size = math.clamp(holder.AbsoluteSize.Y, 34, 56)
		local spot = holder.AbsolutePosition - gui.AbsolutePosition
		corner.Size = UDim2.fromOffset(size, size)
		corner.Position = UDim2.fromOffset(spot.X + holder.AbsoluteSize.X + 8, spot.Y + (holder.AbsoluteSize.Y - size) / 2)
	end
	holder:GetPropertyChangedSignal("AbsolutePosition"):Connect(follow)
	holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(follow)
	gui:GetPropertyChangedSignal("AbsolutePosition"):Connect(follow)
	follow()
end)

task.spawn(function()
	local playerGui = player.PlayerGui
	local function settled()
		local character = player.Character
		local death = playerGui:FindFirstChild("DeathScreen")
		return game:IsLoaded()
			and player:GetAttribute("DailyDay") ~= nil
			and character ~= nil
			and character:GetAttribute("Placed") == true
			and not (death and death.Enabled)
			and not opened
			and not gui:GetAttribute("Board")
	end
	while not settled() do
		task.wait(0.25)
	end
	task.wait(1)
	while not settled() do
		task.wait(0.25)
	end
	if not player:GetAttribute("DailyClaimed1") then
		show("Daily")
	end
end)

while not ReplicatedStorage:GetAttribute("MapSeed") do
	ReplicatedStorage:GetAttributeChangedSignal("MapSeed"):Wait()
end

local seed = ReplicatedStorage:GetAttribute("MapSeed")
local current = nil

while true do
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		local biome = MapGenerator.biomeName(seed, root.Position.Z)
		if biome ~= current then
			recolor(biome, current == nil)
			current = biome
		end
	end
	task.wait(0.1)
end

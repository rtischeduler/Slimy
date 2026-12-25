local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PolyArt = require(script.Parent:WaitForChild("PolyArt"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Config = require(ReplicatedStorage:WaitForChild("Daily"):WaitForChild("DailyConfig"))
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))

local rgb = Color3.fromRGB
local WHITE, CREAM, GOLD = rgb(255, 255, 255), rgb(255, 238, 208), rgb(255, 220, 80)
local GREY, GREEN, BASE = rgb(175, 170, 186), rgb(100, 204, 96), rgb(225, 225, 225)
local TRACK, FILL = rgb(84, 70, 110), rgb(255, 166, 36)

local DailyPanel = {}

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

local function panelImage(width, height, color, cut, seed)
	return PolyArt.image(PolyArt.panel(width, height, color, cut, seed))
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
	make("UIStroke", label, { Color = PolyArt.Ink, Thickness = math.max(textSize / 12, 1.5) })
	return label
end

function DailyPanel.build(body, menuButton, theme)
	local player = Players.LocalPlayer
	local coin = PolyArt.image(PolyArt.icon("Coin", 48))
	local busy, problem = false, nil
	local refresh

	local function coinIcon(parent, position, size)
		art("ImageLabel", parent, coin, rgb(255, 206, 62), {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = position,
			Size = UDim2.fromOffset(size, size),
		})
	end

	local function claimButton(parent, position, width, height, seed, slot)
		local image = panelImage(width, height, GREEN, 10, seed)
		local button = art("ImageButton", parent, image, GREEN, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = position,
			Size = UDim2.fromOffset(width, height),
			AutoButtonColor = false,
		})
		local label = text(button, "Claim", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), 19)
		button.Activated:Connect(function()
			local remote = ReplicatedStorage:FindFirstChild("DailyClaim")
			if busy or not remote or button:GetAttribute("Ready") ~= true then
				return
			end
			busy, problem = true, nil
			refresh()
			local sent, done, reason = pcall(remote.InvokeServer, remote, slot)
			busy = false
			if sent and done then
				Sfx.play("CoinBalance")
				Motion.pop(button, 0, 0.7)
			else
				problem = if sent then reason else "Try again"
			end
			refresh()
		end)
		return function(value, ready)
			label.Text = value
			button:SetAttribute("Ready", ready)
			local clear = if ready then 0 else 0.5
			if image then
				button.ImageTransparency = clear
			else
				button.BackgroundTransparency = clear
			end
		end
	end

	local title = text(body, "", UDim2.fromOffset(500, 28), UDim2.fromOffset(260, 12), 24)

	local tileImage = panelImage(68, 68, BASE, 12, 71)
	local tiles = {}
	for day = 1, Config.Cycle do
		local tile = theme("slot", art("ImageLabel", body, tileImage, BASE, {
			Position = UDim2.fromOffset(4 + (day - 1) * 74, 30),
			Size = UDim2.fromOffset(68, 68),
		}))
		local name = text(tile, `Day {day}`, UDim2.fromOffset(64, 18), UDim2.fromOffset(34, 13), 15)
		coinIcon(tile, UDim2.fromOffset(34, 34), 24)
		local amount = text(tile, "", UDim2.fromOffset(64, 18), UDim2.fromOffset(34, 55), 16)
		local marker = make("Frame", tile, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 1, 2),
			Size = UDim2.fromOffset(40, 6),
			BackgroundColor3 = GOLD,
			BorderSizePixel = 0,
			Visible = false,
		})
		make("UICorner", marker, { CornerRadius = UDim.new(1, 0) })
		make("UIStroke", marker, { Color = PolyArt.Ink, Thickness = 1.5 })
		tiles[day] = { tile = tile, name = name, amount = amount, marker = marker }
	end

	local setStreak = claimButton(body, UDim2.fromOffset(260, 124), 220, 38, 73, 1)

	local rowImage = panelImage(512, 42, BASE, 12, 79)
	local rows = {}
	for index = 1, 3 do
		local row = theme("slot", art("ImageLabel", body, rowImage, BASE, {
			Position = UDim2.fromOffset(4, 150 + (index - 1) * 46),
			Size = UDim2.fromOffset(512, 42),
		}))
		local name = text(row, "", UDim2.fromOffset(190, 24), UDim2.fromOffset(109, 21), 19)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local track = make("Frame", row, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(212, 21),
			Size = UDim2.fromOffset(126, 18),
			BackgroundColor3 = TRACK,
			BorderSizePixel = 0,
		})
		make("UICorner", track, { CornerRadius = UDim.new(0, 8) })
		make("UIStroke", track, { Color = PolyArt.Ink, Thickness = 2 })
		local fill = make("Frame", track, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = FILL, BorderSizePixel = 0 })
		make("UICorner", fill, { CornerRadius = UDim.new(0, 8) })
		local count = text(track, "", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), 14)
		count.ZIndex = 2
		coinIcon(row, UDim2.fromOffset(362, 21), 24)
		local amount = text(row, "", UDim2.fromOffset(40, 22), UDim2.fromOffset(396, 21), 17, GOLD)
		local set = claimButton(row, UDim2.fromOffset(462, 21), 84, 32, 83, index + 1)
		rows[index] = { name = name, fill = fill, count = count, amount = amount, set = set }
	end

	local footer = text(body, "", UDim2.fromOffset(500, 22), UDim2.fromOffset(260, 302), 17, CREAM)

	local dot = make("Frame", menuButton, {
		Name = "DailyDot",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(22, 22),
		BackgroundColor3 = rgb(240, 56, 66),
		Visible = false,
		ZIndex = 4,
	})
	make("UICorner", dot, { CornerRadius = UDim.new(1, 0) })
	make("UIStroke", dot, { Color = WHITE, Thickness = 2 })

	local function countdown()
		if problem then
			footer.Text = problem
			return
		end
		local left = math.floor(Config.Day - workspace:GetServerTimeNow() % Config.Day)
		footer.Text = `New tasks in {left // 3600}h {left % 3600 // 60}m`
	end

	refresh = function()
		local day = player:GetAttribute("DailyDay")
		local streak = player:GetAttribute("DailyStreak") or 1
		local double = if player:GetAttribute("DoubleCoins") then 2 else 1
		local position = Config.position(streak)
		local claimed = player:GetAttribute("DailyClaimed1") == true
		title.Text = if day then `Login streak: {streak} {if streak == 1 then "day" else "days"}` else "Loading..."
		for index, tile in tiles do
			local today = day ~= nil and index == position
			local past = day ~= nil and index < position
			local color = if today then GOLD elseif past then GREY else WHITE
			tile.name.TextColor3 = color
			tile.amount.TextColor3 = color
			tile.amount.Text = if today and claimed then "Done" else tostring(Config.reward(index) * double)
			tile.marker.Visible = today
		end
		local streakReady = day ~= nil and not claimed
		setStreak(if claimed then "Come back tomorrow" else "Claim daily reward", streakReady and not busy)
		local waiting = streakReady
		local quests = Config.quests(day or Config.today(workspace:GetServerTimeNow()))
		for index, row in rows do
			local quest = quests[index]
			local progress = player:GetAttribute("DailyProgress" .. index) or 0
			local done = player:GetAttribute("DailyClaimed" .. (index + 1)) == true
			local ready = day ~= nil and not done and progress >= quest.target
			waiting = waiting or ready
			row.name.Text = quest.text
			row.count.Text = `{progress}/{quest.target}`
			row.fill.Size = UDim2.fromScale(math.clamp(progress / quest.target, 0, 1), 1)
			row.fill.Visible = progress > 0
			row.amount.Text = tostring(quest.reward * double)
			row.set(if done then "Done" else "Claim", ready and not busy)
		end
		dot.Visible = waiting
		countdown()
	end

	local watched = { "DailyDay", "DailyStreak", "DoubleCoins" }
	for index = 1, 3 do
		table.insert(watched, "DailyProgress" .. index)
	end
	for index = 1, 4 do
		table.insert(watched, "DailyClaimed" .. index)
	end
	for _, attribute in watched do
		player:GetAttributeChangedSignal(attribute):Connect(function()
			problem = nil
			refresh()
		end)
	end
	refresh()

	task.spawn(function()
		while body.Parent do
			task.wait(10)
			countdown()
		end
	end)
end

return DailyPanel

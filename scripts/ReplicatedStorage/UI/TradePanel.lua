local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Slimes = ReplicatedStorage:WaitForChild("Slimes")
local SlimeKinds = require(Slimes:WaitForChild("SlimeKinds"))
local PetConfig = require(Slimes:WaitForChild("PetConfig"))
local UI = ReplicatedStorage:WaitForChild("UI")
local PetCollection = require(UI:WaitForChild("PetCollection"))
local PolyArt = require(UI:WaitForChild("PolyArt"))
local Motion = require(UI:WaitForChild("Motion"))

local rgb = Color3.fromRGB
local WHITE = rgb(255, 255, 255)
local CREAM = rgb(255, 238, 208)
local GREEN = rgb(80, 170, 90)
local RED = rgb(200, 84, 92)
local PURPLE = rgb(84, 70, 110)

local player = Players.LocalPlayer
local TradePanel = {}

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

local function button(parent, value, x, y, width, height, color)
	local instance = round(make("TextButton", parent, {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Text = "",
	}))
	return instance, label(instance, value, 4, 4, width - 8, height - 8)
end

local function card(parent, entry, size)
	local data = string.split(entry, "|")
	local kind = SlimeKinds[data[1]] and SlimeKinds[data[1]][tonumber(data[2])]
	if not kind then
		return
	end
	local rarity = PetConfig.Rarities[tonumber(data[4])]
	local holder = round(make("Frame", parent, {
		Name = "Pet",
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = kind.color:Lerp(rgb(30, 24, 40), 0.45),
		BorderSizePixel = 0,
	}))
	make("UIStroke", holder, { Color = rarity.color, Thickness = 2.5 })
	PetCollection.picture(holder, PetConfig.look(kind, data[5]), 2, 0, size - 4, size - 18)
	local title = PetConfig.title(data[5], data[6], tonumber(data[7]))
	label(holder, if title == "" then kind.name else title, 2, size - 19, size - 4, 17, rarity.color)
	local star, level = tonumber(data[8]) or 0, PetConfig.level(tonumber(data[9]))
	if star > 0 or level > 1 then
		label(holder, `{string.rep("★", star)} Lv {level}`, 2, 1, size - 4, 14, rgb(255, 220, 80)).ZIndex = 3
	end
end

function TradePanel.build(body, slot, open)
	local request = nil
	local state = nil
	local closed = false

	local function send(name, value)
		if request then
			request:FireServer(name, value)
		end
	end

	local lobby = make("Frame", body, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	label(lobby, "Pick a player to trade with", 60, 4, 400, 26, CREAM)
	local list = make("ScrollingFrame", lobby, {
		Position = UDim2.fromOffset(40, 40),
		Size = UDim2.fromOffset(440, 232),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
	})
	make("UIListLayout", list, { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.Name })
	local empty = label(lobby, "No one else is here yet", 110, 130, 300, 26)
	local status = label(lobby, "", 40, 282, 440, 24, CREAM)

	local room = make("Frame", body, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
	local slots = {}
	local titles = {}
	for side = 1, 2 do
		local left = if side == 1 then 22 else 290
		titles[side] = label(room, "", left, 0, 228, 26, CREAM)
		slots[side] = {}
		for index = 1, 6 do
			local column, row = (index - 1) % 3, (index - 1) // 3
			local frame = slot(room, UDim2.fromOffset(left + column * 78, 30 + row * 76), 72)
			local hit = make("TextButton", frame, {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = "",
			})
			if side == 1 then
				hit.Activated:Connect(function()
					send("remove", index)
				end)
			end
			slots[side][index] = hit
		end
	end
	local message = label(room, "", 20, 183, 480, 22, CREAM)
	local strip = make("ScrollingFrame", room, {
		Position = UDim2.fromOffset(20, 208),
		Size = UDim2.fromOffset(480, 72),
		BackgroundColor3 = PURPLE,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		ScrollingDirection = Enum.ScrollingDirection.X,
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		CanvasSize = UDim2.new(),
	})
	round(strip)
	make("UIListLayout", strip, {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	make("UIPadding", strip, { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 4) })
	local accept, acceptText = button(room, "Accept", 70, 284, 180, 36, GREEN)
	local cancel = button(room, "Cancel", 270, 284, 180, 36, RED)
	accept.Activated:Connect(function()
		if state then
			send("accept", state.version)
		end
	end)
	cancel.Activated:Connect(function()
		send("cancel")
	end)

	local function fillStrip()
		for _, child in strip:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		if not state then
			return
		end
		local counts, order = {}, {}
		for _, entry in string.split(player:GetAttribute("PetInventory") or "", ";") do
			if entry == "" then
				continue
			end
			if not counts[entry] then
				counts[entry] = 0
				table.insert(order, entry)
			end
			counts[entry] += 1
		end
		for _, entry in state.mine do
			if counts[entry] then
				counts[entry] -= 1
			end
		end
		for index, entry in order do
			if counts[entry] <= 0 then
				continue
			end
			local hit = make("TextButton", strip, {
				LayoutOrder = index,
				Size = UDim2.fromOffset(60, 60),
				BackgroundTransparency = 1,
				Text = "",
			})
			card(hit, entry, 60)
			if counts[entry] > 1 then
				label(hit, "x" .. counts[entry], 32, 0, 28, 16).ZIndex = 3
			end
			hit.Activated:Connect(function()
				send("add", entry)
			end)
		end
	end

	local ticking = 0
	local function draw()
		lobby.Visible = state == nil
		room.Visible = state ~= nil
		ticking += 1
		if not state then
			return
		end
		titles[1].Text = "Your Offer"
		titles[2].Text = state.partner .. "'s Offer"
		for side, offer in { state.mine, state.theirs } do
			for index, hit in slots[side] do
				local old = hit:FindFirstChild("Pet")
				if old then
					old:Destroy()
				end
				if offer[index] then
					card(hit, offer[index], 72)
				end
			end
		end
		fillStrip()
		acceptText.Text = if state.accepted then "Accepted" else "Accept"
		accept.BackgroundColor3 = if state.accepted then PURPLE else GREEN
		cancel.Visible = state.phase ~= "working"
		if state.phase == "working" then
			message.Text = "Trading..."
		elseif state.phase == "countdown" then
			local current = ticking
			local seconds = state.seconds
			task.spawn(function()
				for left = seconds, 1, -1 do
					if ticking ~= current then
						return
					end
					message.Text = `Trading in {left}...`
					Motion.pop(message, 0, 0.85)
					task.wait(1)
				end
			end)
		elseif state.partnerAccepted then
			message.Text = state.partner .. " accepted"
		elseif state.accepted then
			message.Text = "Waiting for " .. state.partner
		else
			message.Text = "Tap your pets to offer them"
		end
	end

	local function players()
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local any = false
		for _, other in Players:GetPlayers() do
			if other == player then
				continue
			end
			any = true
			local row = round(make("Frame", list, {
				Name = other.DisplayName,
				Size = UDim2.fromOffset(428, 48),
				BackgroundColor3 = PURPLE,
				BorderSizePixel = 0,
			}))
			label(row, other.DisplayName, 12, 10, 270, 28).TextXAlignment = Enum.TextXAlignment.Left
			local ask = button(row, "Trade", 308, 6, 110, 36, GREEN)
			ask.Activated:Connect(function()
				send("invite", other.UserId)
			end)
		end
		empty.Visible = not any
	end
	Players.PlayerAdded:Connect(players)
	Players.PlayerRemoving:Connect(function()
		task.defer(players)
	end)
	players()

	local prompt = make("ScreenGui", player:WaitForChild("PlayerGui"), {
		Name = "TradePrompt",
		ResetOnSpawn = false,
		DisplayOrder = 5,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	Motion.watch(prompt)
	local ask = round(make("Frame", prompt, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, -130),
		Size = UDim2.fromOffset(300, 106),
		BackgroundColor3 = rgb(46, 38, 60),
		BorderSizePixel = 0,
		Visible = false,
	}))
	local askText = label(ask, "", 10, 8, 280, 40)
	local yes = button(ask, "Accept", 16, 56, 126, 40, GREEN)
	local no = button(ask, "Decline", 158, 56, 126, 40, RED)
	local asked = 0
	local function hide()
		asked += 1
		ask.Visible = false
	end
	yes.Activated:Connect(function()
		hide()
		send("answer", true)
	end)
	no.Activated:Connect(function()
		hide()
		send("answer", false)
	end)

	local toast = label(prompt, "", 0, 0, 420, 28, CREAM)
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 130)
	toast.Visible = false
	local shown = 0
	local function notice(value)
		shown += 1
		local current = shown
		status.Text = value
		toast.Text = value
		toast.Visible = true
		Motion.pop(toast)
		task.delay(3, function()
			if shown == current then
				toast.Visible = false
				status.Text = ""
			end
		end)
	end

	player:GetAttributeChangedSignal("PetInventory"):Connect(fillStrip)

	task.spawn(function()
		request = ReplicatedStorage:WaitForChild("TradeRequest")
		ReplicatedStorage:WaitForChild("TradeUpdate").OnClientEvent:Connect(function(name, value, life)
			if name == "invite" then
				hide()
				local current = asked
				askText.Text = value .. " wants to trade"
				ask.Visible = true
				ask.Position = UDim2.new(0.5, 0, 0, -130)
				Motion.tween(ask, { Position = UDim2.new(0.5, 0, 0, 70) })
				task.delay(life, function()
					if asked == current then
						hide()
					end
				end)
			elseif name == "state" then
				local fresh = state == nil
				state = value
				closed = false
				hide()
				draw()
				if fresh then
					open()
				end
			elseif name == "closed" then
				state = nil
				draw()
				notice(value)
			elseif name == "notice" then
				notice(value)
			end
		end)
	end)

	return function()
		if state and not closed then
			closed = true
			send("cancel")
		end
	end
end

return TradePanel

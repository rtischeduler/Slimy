local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PolyArt = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("PolyArt"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local holder = playerGui:WaitForChild("BiomeProgress"):WaitForChild("Frame")

local rgb = Color3.fromRGB
local WHITE, INK = rgb(255, 255, 255), PolyArt.Ink
local PANEL, ROW, ACTIVE, MINE = rgb(84, 70, 110), rgb(110, 96, 140), rgb(255, 176, 46), rgb(70, 160, 110)
local BOARDS = { "Distance", "Rebirths", "Coins" }

local gui = Instance.new("ScreenGui")
gui.Name = "Leaderboard"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local function make(className, parent, properties)
	local instance = Instance.new(className)
	for key, property in properties do
		instance[key] = property
	end
	instance.Parent = parent
	return instance
end

local function box(className, parent, properties)
	properties.BorderSizePixel = 0
	local instance = make(className, parent, properties)
	make("UICorner", instance, { CornerRadius = UDim.new(0, 8) })
	return instance
end

local function text(parent, content, position, size, align)
	local label = make("TextLabel", parent, {
		BackgroundTransparency = 1,
		Position = position,
		Size = size,
		Text = content,
		TextColor3 = WHITE,
		TextSize = 18,
		TextXAlignment = align or Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		FontFace = Font.new(PolyArt.Font),
	})
	make("UIStroke", label, { Color = INK, Thickness = 1.5 })
	return label
end

local function button(parent, content, properties)
	properties.Text = content
	properties.TextColor3 = WHITE
	properties.TextSize = 18
	properties.FontFace = Font.new(PolyArt.Font)
	properties.BackgroundColor3 = properties.BackgroundColor3 or PANEL
	return box("TextButton", parent, properties)
end

local open = button(gui, "🏆", { Size = UDim2.fromOffset(36, 36) })

local function place()
	local position, size = holder.AbsolutePosition, holder.AbsoluteSize
	local side = math.clamp(size.Y * 0.75, 30, 44)
	open.Size = UDim2.fromOffset(side, side)
	open.Position = UDim2.fromOffset(math.max(position.X - side - 6, 4), position.Y)
end
holder:GetPropertyChangedSignal("AbsolutePosition"):Connect(place)
holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
place()

local window = box("Frame", gui, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.52),
	Size = UDim2.fromOffset(420, 460),
	BackgroundColor3 = PANEL,
	Visible = false,
	Active = true,
})
make("UIStroke", window, { Color = INK, Thickness = 3 })
local scale = make("UIScale", window, {})

text(window, "Top 100", UDim2.fromOffset(0, 8), UDim2.new(1, 0, 0, 28))
-- Modal frees the mouse while shift lock is on
local close = button(window, "X", {
	Position = UDim2.new(1, -40, 0, 8),
	Size = UDim2.fromOffset(30, 30),
	BackgroundColor3 = rgb(200, 70, 80),
	Modal = true,
})

local list = make("ScrollingFrame", window, {
	Position = UDim2.fromOffset(12, 88),
	Size = UDim2.new(1, -24, 1, -144),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
})
make("UIListLayout", list, { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder })
local status = text(window, "", UDim2.fromOffset(0, 200), UDim2.new(1, 0, 0, 28))

local function row(parent, color, position, size)
	local frame = box("Frame", parent, { BackgroundColor3 = color, Position = position, Size = size })
	local rank = text(frame, "", UDim2.fromOffset(8, 0), UDim2.new(0, 64, 1, 0), Enum.TextXAlignment.Left)
	local name = text(frame, "", UDim2.fromOffset(76, 0), UDim2.new(1, -200, 1, 0), Enum.TextXAlignment.Left)
	local amount = text(frame, "", UDim2.new(1, -118, 0, 0), UDim2.new(0, 110, 1, 0), Enum.TextXAlignment.Right)
	return frame, rank, name, amount
end

local _, myRank, myName, myAmount = row(window, MINE, UDim2.new(0, 12, 1, -48), UDim2.new(1, -24, 0, 36))
myName.Text = "You"

local function commas(number)
	local result = tostring(number):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (result:gsub("^,", ""))
end

local current, request = "Distance", 0
local tabs = {}

local function refresh()
	request += 1
	local mine, board = request, current
	for name, tab in tabs do
		tab.BackgroundColor3 = if name == board then ACTIVE else ROW
	end
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	status.Text = "Loading..."
	myRank.Text, myAmount.Text = "...", ""
	local remote = ReplicatedStorage:WaitForChild("LeaderboardRequest", 10)
	local ok, result = pcall(function()
		return remote:InvokeServer(board)
	end)
	if mine ~= request then
		return
	end
	if not ok or not result then
		status.Text = "Leaderboard unavailable, try again"
		return
	end
	status.Text = if #result.rows == 0 then "No players yet" else ""
	for index, entry in result.rows do
		local frame, rank, name, amount =
			row(list, if entry.id == player.UserId then MINE else ROW, UDim2.new(), UDim2.new(1, -8, 0, 30))
		frame.LayoutOrder = index
		rank.Text, name.Text, amount.Text = "#" .. index, entry.name, commas(entry.value)
	end
	myRank.Text = if result.rank then "#" .. result.rank elseif result.value > 0 then "1000+" else "-"
	myAmount.Text = commas(result.value)
end

for index, board in BOARDS do
	tabs[board] = button(window, board, {
		Position = UDim2.fromOffset(12 + (index - 1) * 134, 46),
		Size = UDim2.fromOffset(128, 34),
		BackgroundColor3 = ROW,
	})
	tabs[board].Activated:Connect(function()
		current = board
		refresh()
	end)
end

local function show(visible)
	window.Visible = visible
	if visible then
		local camera = workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
		scale.Scale = math.min(1, viewport.X * 0.94 / 420, viewport.Y * 0.8 / 460)
		refresh()
	end
end

open.Activated:Connect(function()
	show(not window.Visible)
end)
close.Activated:Connect(function()
	show(false)
end)

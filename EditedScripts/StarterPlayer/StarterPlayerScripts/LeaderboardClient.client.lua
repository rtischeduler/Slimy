local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UI = ReplicatedStorage:WaitForChild("UI")
local PolyArt = require(UI:WaitForChild("PolyArt"))
local Motion = require(UI:WaitForChild("Motion"))
local BiomePalette = require(UI:WaitForChild("BiomePalette"))
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))

local rgb = Color3.fromRGB
local WHITE, INK, CREAM = rgb(255, 255, 255), PolyArt.Ink, rgb(255, 238, 208)
local BASE, ROW, MINE = rgb(225, 225, 225), rgb(84, 70, 110), rgb(70, 150, 100)
local MEDALS = { rgb(255, 210, 70), rgb(215, 228, 245), rgb(240, 160, 100) }
local BOARDS = { "Distance", "Rebirths", "Coins" }
local HOME, BELOW = UDim2.fromScale(0.5, 0.52), UDim2.fromScale(0.5, 1.6)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "Leaderboard"
gui.ResetOnSpawn = false
gui.DisplayOrder = 1
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui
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
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	make("UIStroke", label, { Color = INK, Thickness = math.max(textSize / 12, 1.5) })
	return label
end

-- trophy, drawn and outlined the same way as the other menu icons
local function trophy(size)
	local gold, shade, light = rgb(255, 206, 62), rgb(232, 160, 32), rgb(255, 236, 140)
	local shapes = {
		{ { { 24, 18 }, { 8, 20 }, { 12, 44 }, { 32, 56 }, { 34, 47 }, { 20, 38 }, { 18, 28 }, { 26, 27 } }, shade },
		{ { { 76, 18 }, { 92, 20 }, { 88, 44 }, { 68, 56 }, { 66, 47 }, { 80, 38 }, { 82, 28 }, { 74, 27 } }, shade },
		{ { { 22, 10 }, { 50, 10 }, { 50, 66 }, { 34, 56 }, { 25, 36 } }, gold },
		{ { { 50, 10 }, { 78, 10 }, { 75, 36 }, { 66, 56 }, { 50, 66 } }, shade },
		{ { { 43, 62 }, { 57, 62 }, { 55, 78 }, { 45, 78 } }, shade },
		{ { { 32, 76 }, { 68, 76 }, { 74, 92 }, { 26, 92 } }, rgb(150, 98, 58) },
		{ { { 50, 20 }, { 55, 30 }, { 65, 31 }, { 57, 38 }, { 60, 49 }, { 50, 43 }, { 40, 49 }, { 43, 38 }, { 35, 31 }, { 45, 30 } }, light },
	}
	local canvas = PolyArt.canvas(size, size)
	local scale, edge, margin = size * 0.92 / 100, math.max(size / 36, 1.5), size * 0.04
	local function placed(points, dx, dy)
		local moved = {}
		for index, point in points do
			moved[index] = { point[1] * scale + margin + dx, point[2] * scale + margin + dy }
		end
		return moved
	end
	for _, shape in shapes do
		for k = 0, 7 do
			local angle = k / 8 * math.pi * 2
			PolyArt.fill(canvas, placed(shape[1], math.cos(angle) * edge, math.sin(angle) * edge), INK)
		end
	end
	for _, shape in shapes do
		PolyArt.fill(canvas, placed(shape[1], 0, 0), shape[2])
	end
	return PolyArt.image(canvas)
end

local open = art("ImageButton", gui, panelImage(85, 85, BASE, 20, 5), BASE, {
	Size = UDim2.fromOffset(52, 52),
	Visible = false,
})
open:SetAttribute("Silent", true)
local icon = trophy(64)
if icon then
	art("ImageLabel", open, icon, WHITE, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.72, 0.72),
	})
end

local window = art("ImageButton", gui, panelImage(560, 400, BASE, 30, 11), BASE, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = BELOW,
	Size = UDim2.fromOffset(560, 400),
	AutoButtonColor = false,
	Selectable = false,
	Visible = false,
})
window:SetAttribute("Still", true)
local scale = make("UIScale", window, {})

local header = art("ImageLabel", window, panelImage(280, 64, BASE, 18, 49), BASE, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.fromOffset(280, 64),
})
text(header, "Top 100", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), 36)

-- Modal frees the mouse while shift lock is on
local exit = art("ImageButton", window, panelImage(52, 52, rgb(240, 74, 84), 14, 9), rgb(240, 74, 84), {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(1, -16, 0, 16),
	Size = UDim2.fromOffset(52, 52),
	ZIndex = 3,
	Modal = true,
})
exit:SetAttribute("Silent", true)
text(exit, "X", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), 28)

local body = make("Frame", window, {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(20, 60),
	Size = UDim2.fromOffset(520, 320),
})

local list = make("ScrollingFrame", body, {
	Position = UDim2.fromOffset(20, 40),
	Size = UDim2.fromOffset(480, 232),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
})
make("UIListLayout", list, { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder })
make("UIPadding", list, {
	PaddingTop = UDim.new(0, 2),
	PaddingLeft = UDim.new(0, 2),
	PaddingRight = UDim.new(0, 10),
})
local status = text(body, "", UDim2.fromOffset(480, 28), UDim2.fromOffset(260, 150), 20, CREAM)

local function row(parent, color, width, height)
	local frame = make("Frame", parent, {
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
	})
	make("UICorner", frame, { CornerRadius = UDim.new(0, 10) })
	make("UIStroke", frame, { Color = INK, Thickness = 2 })
	local rank = text(frame, "", UDim2.fromOffset(76, height), UDim2.new(0, 46, 0.5, 0), 20)
	local name = text(frame, "", UDim2.new(1, -230, 1, 0), UDim2.new(0.5, -19, 0.5, 0), 20)
	name.TextXAlignment = Enum.TextXAlignment.Left
	local amount = text(frame, "", UDim2.fromOffset(130, height), UDim2.new(1, -75, 0.5, 0), 20, CREAM)
	amount.TextXAlignment = Enum.TextXAlignment.Right
	return frame, rank, name, amount
end

local mine, myRank, myName, myAmount = row(body, MINE, 468, 38)
mine.Position = UDim2.fromOffset(22, 278)
myName.Text = "You"

local function commas(number)
	local result = tostring(number):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (result:gsub("^,", ""))
end

local current, request = "Distance", 0
local tabs = {}

local function refresh()
	request += 1
	local mineRequest, board = request, current
	for name, tab in tabs do
		tab.BackgroundColor3 = if name == board then rgb(240, 160, 40) else ROW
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
	if mineRequest ~= request then
		return
	end
	if not ok or not result then
		status.Text = "Leaderboard unavailable, try again"
		return
	end
	status.Text = if #result.rows == 0 then "No players yet" else ""
	list.CanvasPosition = Vector2.zero
	for index, entry in result.rows do
		local frame, rank, name, amount = row(list, if entry.id == player.UserId then MINE else ROW, 468, 34)
		frame.LayoutOrder = index
		rank.Text, name.Text, amount.Text = "#" .. index, entry.name, commas(entry.value)
		rank.TextColor3 = MEDALS[index] or WHITE
	end
	myRank.Text = if result.rank then "#" .. result.rank elseif result.value > 0 then "1000+" else "-"
	myAmount.Text = commas(result.value)
end

for index, board in BOARDS do
	local tab = make("TextButton", body, {
		Position = UDim2.fromOffset(index * 130 - 61, 0),
		Size = UDim2.fromOffset(122, 32),
		BackgroundColor3 = ROW,
		BorderSizePixel = 0,
		Text = "",
	})
	make("UICorner", tab, { CornerRadius = UDim.new(0, 10) })
	text(tab, board, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), 22)
	tabs[board] = tab
	tab.Activated:Connect(function()
		if current ~= board then
			current = board
			refresh()
		end
	end)
end

local function fit()
	local camera = workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	return math.clamp(math.min(viewport.X / 720, viewport.Y / 620), 0.45, 1.25)
end

local menus = nil
local shown = false

local function show(visible, quiet)
	if shown == visible then
		return
	end
	shown = visible
	if menus then
		menus:SetAttribute("Board", visible) -- pauses the game, like the other windows
	end
	if not quiet then
		Sfx.play(if visible then "Click" else "Close")
	end
	local tween = TweenService:Create(
		window,
		TweenInfo.new(0.45, Enum.EasingStyle.Back, if visible then Enum.EasingDirection.Out else Enum.EasingDirection.In),
		{ Position = if visible then HOME else BELOW }
	)
	if visible then
		if menus then
			menus:SetAttribute("Close", os.clock()) -- only one window at a time
		end
		scale.Scale = fit()
		window.Visible = true
		task.spawn(refresh)
	else
		tween.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed then
				window.Visible = false
			end
		end)
	end
	tween:Play()
end

open.Activated:Connect(function()
	show(not shown)
end)
exit.Activated:Connect(function()
	show(false)
end)

task.spawn(function()
	menus = playerGui:WaitForChild("Menus")
	menus:GetAttributeChangedSignal("Open"):Connect(function()
		if menus:GetAttribute("Open") then
			show(false, true)
		end
	end)
end)

-- sits left of the progress bar, mirroring the settings button on the right
task.spawn(function()
	local holder = playerGui:WaitForChild("BiomeProgress"):WaitForChild("Holder")
	local function follow()
		local size = math.clamp(holder.AbsoluteSize.Y, 34, 56)
		local spot = holder.AbsolutePosition - gui.AbsolutePosition
		open.Size = UDim2.fromOffset(size, size)
		open.Position = UDim2.fromOffset(math.max(spot.X - size - 8, 4), spot.Y + (holder.AbsoluteSize.Y - size) / 2)
		open.Visible = true
	end
	holder:GetPropertyChangedSignal("AbsolutePosition"):Connect(follow)
	holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(follow)
	gui:GetPropertyChangedSignal("AbsolutePosition"):Connect(follow)
	follow()
end)

-- same biome tint as the other buttons and windows
local function recolor()
	local style = BiomePalette[player:GetAttribute("Biome") or ""]
	if not style then
		return
	end
	local main, accent = style[2], style[3]
	for instance, color in { [open] = accent:Lerp(main, 0.3), [window] = accent:Lerp(main, 0.25), [header] = main } do
		local goal = if instance.BackgroundTransparency < 1
			then { BackgroundColor3 = color }
			else {
				ImageColor3 = Color3.new(
					math.min(color.R * 255 / 225, 1),
					math.min(color.G * 255 / 225, 1),
					math.min(color.B * 255 / 225, 1)
				),
			}
		TweenService:Create(instance, TweenInfo.new(0.4, Enum.EasingStyle.Sine), goal):Play()
	end
end
player:GetAttributeChangedSignal("Biome"):Connect(recolor)
recolor()

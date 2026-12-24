local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local PolyArt = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("PolyArt"))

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

local WINDOW_COLOR = rgb(255, 226, 176)
local SLOT_COLOR = rgb(226, 182, 130)

local windowImage = panelImage(560, 400, WINDOW_COLOR, 30, 11)
local slotImage = panelImage(72, 72, SLOT_COLOR, 14, 23)
local buttonImage = panelImage(88, 88, rgb(255, 210, 120), 20, 5)
local closeImage = panelImage(52, 52, rgb(240, 74, 84), 14, 9)

local function slot(parent, position, size)
	return art("ImageLabel", parent, slotImage, SLOT_COLOR, {
		Position = position,
		Size = UDim2.fromOffset(size, size),
	})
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
	for row = 0, 2 do
		for column = 0, 5 do
			slot(body, UDim2.fromOffset(19 + column * 83, 12 + row * 83), 72)
		end
	end
	text(body, "0 / 18", UDim2.fromOffset(200, 26), UDim2.new(0.5, 0, 1, -24), 20, CREAM)
end

function builders.Trade(body)
	for side, title in { "Your Offer", "Their Offer" } do
		local left = if side == 1 then 22 else 290
		text(body, title, UDim2.fromOffset(228, 28), UDim2.fromOffset(left + 114, 18), 22, CREAM)
		for row = 0, 1 do
			for column = 0, 2 do
				slot(body, UDim2.fromOffset(left + column * 78, 40 + row * 78), 72)
			end
		end
	end
	text(body, "No trade partner", UDim2.fromOffset(300, 26), UDim2.fromOffset(260, 214), 20, CREAM)
	action(body, "Accept", rgb(100, 204, 96), UDim2.fromOffset(150, 240), 31)
	action(body, "Decline", rgb(240, 92, 96), UDim2.fromOffset(370, 240), 37)
end

function builders.Shop(body)
	local card = panelImage(150, 220, SLOT_COLOR, 18, 41)
	for column = 0, 2 do
		art("ImageLabel", body, card, SLOT_COLOR, {
			Position = UDim2.fromOffset(20 + column * 165, 16),
			Size = UDim2.fromOffset(150, 220),
		})
	end
	text(body, "Coming soon", UDim2.fromOffset(300, 30), UDim2.new(0.5, 0, 1, -30), 24, CREAM)
end

local menus = {
	{ name = "Inventory", key = Enum.KeyCode.B, hint = "B", color = rgb(236, 140, 62) },
	{ name = "Trade", key = Enum.KeyCode.T, hint = "T", color = rgb(84, 170, 240) },
	{ name = "Shop", key = Enum.KeyCode.G, hint = "G", color = rgb(96, 196, 92) },
}

local windows = {}
local scales = {}
local opened = nil

local function fit()
	local camera = workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	return math.clamp(math.min(viewport.X / 720, viewport.Y / 620), 0.45, 1.25)
end

local function show(name)
	opened = if opened == name then nil else name
	for key, window in windows do
		window.Visible = key == opened
	end
	if opened then
		local scale = scales[opened]
		scale.Scale = fit() * 0.8
		TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = fit() }):Play()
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

for order, menu in menus do
	local button = art("ImageButton", bar, buttonImage, rgb(255, 210, 120), {
		LayoutOrder = order,
		Size = UDim2.fromOffset(88, 88),
		AutoButtonColor = false,
	})
	local icon = PolyArt.image(PolyArt.icon(if menu.name == "Inventory" then "Bag" else menu.name, 64))
	if icon then
		art("ImageLabel", button, icon, WHITE, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.44),
			Size = UDim2.fromOffset(60, 60),
		})
	end
	text(button, menu.name, UDim2.fromOffset(96, 24), UDim2.new(0.5, 0, 1, -8), 19)
	if UserInputService.KeyboardEnabled then
		text(button, menu.hint, UDim2.fromOffset(20, 20), UDim2.fromOffset(16, 14), 14, CREAM)
	end

	local hover = make("UIScale", button, {})
	local function grow(amount)
		TweenService:Create(hover, TweenInfo.new(0.12), { Scale = amount }):Play()
	end
	button.MouseEnter:Connect(function()
		grow(1.1)
	end)
	button.MouseLeave:Connect(function()
		grow(1)
	end)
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
	scales[menu.name] = make("UIScale", window, {})
	windows[menu.name] = window

	local header = art("ImageLabel", window, panelImage(280, 64, menu.color, 18, order * 7), menu.color, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(280, 64),
	})
	text(header, menu.name, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), 36)

	local close = art("ImageButton", window, closeImage, rgb(240, 74, 84), {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -16, 0, 16),
		Size = UDim2.fromOffset(52, 52),
		AutoButtonColor = false,
		ZIndex = 3,
	})
	text(close, "X", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), 28)
	close.Activated:Connect(function()
		show(menu.name)
	end)

	local body = make("Frame", window, {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(20, 60),
		Size = UDim2.fromOffset(520, 320),
	})
	builders[menu.name](body)
end

local function resize()
	barScale.Scale = fit()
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

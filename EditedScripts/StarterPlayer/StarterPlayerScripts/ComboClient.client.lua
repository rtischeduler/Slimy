-- The kill combo counter and its time window, on the right of the screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local PolyArt = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("PolyArt"))

local rgb = Color3.fromRGB
local WIDTH, HEIGHT = 180, 90
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function make(className, parent, properties)
	local instance = Instance.new(className)
	for key, value in properties do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local gui = make("ScreenGui", playerGui, {
	Name = "ComboHud",
	ResetOnSpawn = false,
	DisplayOrder = -1,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Enabled = false,
})
local image = PolyArt.image(PolyArt.panel(WIDTH, HEIGHT, rgb(225, 225, 225), 14, 71))
local panel = make(if image then "ImageLabel" else "Frame", gui, {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -14, 0.36, 0),
	Size = UDim2.fromOffset(WIDTH, HEIGHT),
	BackgroundTransparency = if image then 1 else 0,
	BorderSizePixel = 0,
})
if image then
	panel.ImageContent = Content.fromObject(image)
end
local scale = make("UIScale", panel, {})

local function label(y, height, color)
	local text = make("TextLabel", panel, {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(8, y),
		Size = UDim2.new(1, -16, 0, height),
		FontFace = Font.new(PolyArt.Font),
		TextScaled = true,
		TextColor3 = color,
	})
	make("UIStroke", text, { Color = PolyArt.Ink, Thickness = 2 })
	return text
end

local title = label(8, 36, rgb(255, 255, 255))
local bonus = label(44, 20, rgb(255, 220, 80))
local track = make("Frame", panel, {
	Position = UDim2.fromOffset(14, 70),
	Size = UDim2.new(1, -28, 0, 8),
	BackgroundColor3 = PolyArt.Ink,
	BorderSizePixel = 0,
})
local fill = make("Frame", track, { BackgroundColor3 = rgb(255, 166, 36), BorderSizePixel = 0 })

local size = 1
local function changed()
	local count = player:GetAttribute("Combo") or 0
	if count < 1 then
		return
	end
	title.Text = `x{count} COMBO`
	bonus.Text = if count < 2 then "Next kill: 2x coins" elseif count == 2 then "2x coins" else `2x coins +{count - 2}`
	local camera = workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	size = math.clamp(math.min(viewport.X / 720, viewport.Y / 620), 0.55, 1.1)
	scale.Scale = size * 1.25
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = size }):Play()
end
player:GetAttributeChangedSignal("Combo"):Connect(changed)
changed()

RunService.RenderStepped:Connect(function()
	local count = player:GetAttribute("Combo") or 0
	local left = (player:GetAttribute("ComboEnds") or 0) - workspace:GetServerTimeNow()
	local menus = playerGui:FindFirstChild("Menus")
	gui.Enabled = count > 0 and left > 0 and not (menus and menus:GetAttribute("Open"))
	if not gui.Enabled then
		return
	end
	fill.Size = UDim2.fromScale(math.clamp(left / (player:GetAttribute("ComboWindow") or 5), 0, 1), 1)
	local counter = menus and menus:FindFirstChild("CoinCounter")
	local themed = counter and counter:FindFirstChild("Panel")
	if image and themed and themed:IsA("ImageLabel") then
		panel.ImageColor3 = themed.ImageColor3
	end
end)

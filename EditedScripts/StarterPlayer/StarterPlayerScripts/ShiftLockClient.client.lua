local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local PolyArt = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("PolyArt"))
local Motion = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Motion"))

local rgb = Color3.fromRGB
local ON = rgb(110, 230, 100)

local player = Players.LocalPlayer
local menus = player:WaitForChild("PlayerGui"):WaitForChild("Menus")
local counter = menus:WaitForChild("CoinCounter")

pcall(function()
	player.DevEnableMouseLock = false
end)

local function make(className, parent, properties)
	local instance = Instance.new(className)
	for key, value in properties do
		instance[key] = value
	end
	instance.Parent = parent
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
		TextColor3 = color or Color3.new(1, 1, 1),
	})
	make("UIStroke", label, { Color = PolyArt.Ink, Thickness = math.max(textSize / 12, 1.5) })
end

local background = PolyArt.image(PolyArt.panel(85, 85, rgb(225, 225, 225), 20, 5))
local button = make("ImageButton", counter, {
	Name = "ShiftLock",
	Position = UDim2.new(0, 0, 1, 10), -- flush with the coin panel's left edge
	Size = UDim2.fromOffset(85, 85),
	BorderSizePixel = 0,
	AutoButtonColor = false,
})
if background then
	button.BackgroundTransparency = 1
	button.ImageContent = Content.fromObject(background)
else
	make("UICorner", button, { CornerRadius = UDim.new(0, 10) })
end

local icon = PolyArt.image(PolyArt.icon("ShiftLock", 64))
if icon then
	make("ImageLabel", button, {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.44),
		Size = UDim2.fromOffset(60, 60),
		ImageContent = Content.fromObject(icon),
	})
end
text(button, "Shift Lock", UDim2.fromOffset(85, 24), UDim2.new(0.5, 0, 1, -8), 16)
if UserInputService.KeyboardEnabled then
	text(button, "Shift", UDim2.fromOffset(40, 20), UDim2.fromOffset(22, 14), 13, rgb(255, 238, 208))
end

Motion.pop(button, 0.35, 0)

local locked = false

local panel = counter:WaitForChild("Panel")
local property = if background then "ImageColor3" else "BackgroundColor3"
local function shade()
	button[property] = if locked then ON else panel[property]
end
panel:GetPropertyChangedSignal(property):Connect(shade)
shade()

local function menuOpen()
	for _, child in menus:GetChildren() do
		if child:IsA("ImageButton") and child.Visible then
			return true
		end
	end
	return false
end

local function release()
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
end

local function toggle()
	locked = not locked
	Motion.tween(button, { [property] = if locked then ON else panel[property] }, TweenInfo.new(0.3, Enum.EasingStyle.Sine))
	if not locked then
		release()
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.AutoRotate = true
		end
	end
end

button.Activated:Connect(toggle)
UserInputService.InputBegan:Connect(function(input)
	if UserInputService:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		toggle()
	end
end)

local SHOULDER = Vector3.new(1.75, 0, 0)
local amount = 0

RunService:BindToRenderStep("ShiftLock", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if not locked and amount == 0 then
		return
	end
	amount += ((if locked then 1 else 0) - amount) * (1 - math.exp(-10 * dt))
	if not locked and amount < 0.002 then
		amount = 0
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local camera = workspace.CurrentCamera
	if not humanoid or not root or not camera or humanoid.Health <= 0 then
		release()
		return
	end
	humanoid.CameraOffset = SHOULDER * amount
	if not locked then
		return
	end

	if menuOpen() then
		release()
	elseif UserInputService.MouseEnabled then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	end
	humanoid.AutoRotate = humanoid.Sit
	local look = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	if not humanoid.Sit and look.Magnitude > 0.01 then
		local follow = math.max(1 - math.exp(-14 * dt), amount ^ 12)
		local goal = CFrame.lookAlong(root.Position, look.Unit)
		root.CFrame = root.CFrame:Lerp(goal, math.min(follow, 1))
	end
end)

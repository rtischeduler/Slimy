local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local PolyArt = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("PolyArt"))

local rgb = Color3.fromRGB
local OFF, ON = rgb(84, 70, 110), rgb(78, 160, 80)

local player = Players.LocalPlayer
local menus = player:WaitForChild("PlayerGui"):WaitForChild("Menus")
-- Living inside the coin counter keeps the button under it at every screen size.
local counter = menus:WaitForChild("CoinCounter")

-- Turn off Roblox's own shift lock so the two don't fight.
pcall(function()
	player.DevEnableMouseLock = false
end)

local button = Instance.new("TextButton")
button.Name = "ShiftLock"
button.AnchorPoint = Vector2.new(1, 0)
button.Position = UDim2.new(1, 0, 1, 10)
button.Size = UDim2.fromOffset(150, 46)
button.BackgroundColor3 = OFF
button.BorderSizePixel = 0
button.FontFace = Font.new(PolyArt.Font)
button.TextSize = 21
button.TextColor3 = Color3.new(1, 1, 1)
button.Text = "Shift Lock"
button.Parent = counter
Instance.new("UICorner", button).CornerRadius = UDim.new(0, 12)
local stroke = Instance.new("UIStroke", button)
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Color = PolyArt.Ink
stroke.Thickness = 3
Instance.new("UIStroke", button).Color = PolyArt.Ink

local locked = false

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
	button.BackgroundColor3 = if locked then ON else OFF
	button.Text = if locked then "Shift Lock: On" else "Shift Lock"
	if not locked then
		release()
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.AutoRotate = true
			humanoid.CameraOffset = Vector3.zero
		end
	end
end

button.Activated:Connect(toggle)
-- The mouse is held at the center while locked, so keyboards need Shift to get out.
UserInputService.InputBegan:Connect(function(input)
	if UserInputService:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		toggle()
	end
end)

RunService:BindToRenderStep("ShiftLock", Enum.RenderPriority.Camera.Value + 1, function()
	if not locked then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local camera = workspace.CurrentCamera
	if not humanoid or not root or not camera or humanoid.Health <= 0 then
		release()
		return
	end
	if menuOpen() then
		release()
	elseif UserInputService.MouseEnabled then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	end
	humanoid.CameraOffset = Vector3.new(1.75, 0, 0)
	humanoid.AutoRotate = humanoid.Sit
	local look = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	if not humanoid.Sit and look.Magnitude > 0.01 then
		root.CFrame = CFrame.lookAlong(root.Position, look.Unit)
	end
end)

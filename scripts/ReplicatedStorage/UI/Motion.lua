local TweenService = game:GetService("TweenService")

local Motion = {}

local POP = TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local PRESS = TweenInfo.new(0.1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

function Motion.tween(instance, goal, info)
	local tween = TweenService:Create(instance, info or POP, goal)
	tween:Play()
	return tween
end

function Motion.scaleOf(object)
	local scale = object:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Parent = object
	end
	return scale
end

function Motion.pop(object, delay, from)
	local scale = Motion.scaleOf(object)
	scale.Scale = from or 0.6
	Motion.tween(scale, { Scale = 1 }, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, delay or 0))
end

function Motion.stagger(container)
	local list = {}
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then
			table.insert(list, child)
		end
	end
	table.sort(list, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for index, child in list do
		Motion.pop(child, math.min(index - 1, 10) * 0.04)
	end
end

function Motion.enter(object, offset)
	local home = object:GetAttribute("Home") or object.Position
	object:SetAttribute("Home", home)
	object.Position = home + offset
	Motion.tween(object, { Position = home })
end

function Motion.open(panel)
	if not panel.Visible then
		panel.Position = UDim2.fromScale(1, 0)
		panel.Visible = true
	end
	Motion.tween(panel, { Position = UDim2.fromScale(0, 0) })
end

function Motion.close(panel)
	local tween = Motion.tween(panel, { Position = UDim2.fromScale(1.05, 0) }, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.In))
	tween.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed then
			panel.Visible = false
		end
	end)
end

function Motion.button(button)
	if button:GetAttribute("Still") or button:GetAttribute("Bouncy") then
		return
	end
	button:SetAttribute("Bouncy", true)
	button.AutoButtonColor = false
	local scale = Motion.scaleOf(button)
	local hovering = false
	local function isPress(input)
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end
	button.MouseEnter:Connect(function()
		hovering = true
		Motion.tween(scale, { Scale = 1.08 })
	end)
	button.MouseLeave:Connect(function()
		hovering = false
		Motion.tween(scale, { Scale = 1 })
	end)
	button.InputBegan:Connect(function(input)
		if isPress(input) then
			Motion.tween(scale, { Scale = 0.9 }, PRESS)
		end
	end)
	button.InputEnded:Connect(function(input)
		if isPress(input) then
			Motion.tween(scale, { Scale = if hovering and input.UserInputType ~= Enum.UserInputType.Touch then 1.08 else 1 })
		end
	end)
end

function Motion.watch(root)
	local function add(object)
		if object:IsA("GuiButton") then
			task.defer(Motion.button, object)
		end
	end
	root.DescendantAdded:Connect(add)
	for _, object in root:GetDescendants() do
		add(object)
	end
end

return Motion

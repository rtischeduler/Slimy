-- Draws spat slime, the splat where it lands, and the mess on screen when it hits you.
local GameSettings = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("GameSettings"))
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Variants = require(ReplicatedStorage:WaitForChild("Slimes"):WaitForChild("SlimeVariants"))
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))
local player = Players.LocalPlayer
local rng = Random.new()
local flying = {}

local gui = Instance.new("ScreenGui")
gui.Name = "SlimeSplat"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 8
gui.Parent = player:WaitForChild("PlayerGui")

local function ball(color, size, position)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Size = Vector3.one * size
	part.Position = position
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Parent = workspace
	return part
end

local function fade(object, duration, goal)
	TweenService:Create(object, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), goal):Play()
	Debris:AddItem(object, duration + 0.1)
end

local function burst(position, color, lasts)
	for _ = 1, if GameSettings.get("vfx") then 10 else 0 do
		local drop = ball(color, rng:NextNumber(0.35, 0.9), position)
		local out = Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(-1.5, 3), rng:NextNumber(-4, 4))
		fade(drop, 0.45, { Position = position + out, Size = Vector3.zero })
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace:WaitForChild("Trail") }
	local floor = workspace:Raycast(position + Vector3.yAxis, Vector3.new(0, -7, 0), params)
	if floor and lasts then
		local puddle = ball(color, 1, floor.Position)
		puddle.Shape = Enum.PartType.Cylinder
		puddle.CFrame = CFrame.new(floor.Position + floor.Normal * 0.08, floor.Position + floor.Normal * 2) * CFrame.Angles(0, math.pi / 2, 0)
		puddle.Size = Vector3.new(0.1, 1, 1)
		TweenService:Create(puddle, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Size = Vector3.new(0.1, 7, 7) }):Play()
		task.delay(lasts - 1, fade, puddle, 1, { Transparency = 1 })
	end
end

local function circle(parent, color, position, size)
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = position
	frame.Size = UDim2.fromOffset(size, size)
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 0.15
	frame.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = frame
	frame.Parent = parent
	return frame
end

local function splatScreen(color)
	if not GameSettings.get("vfx") then
		return
	end
	for _ = 1, 3 do
		-- off to the sides, so you can still see where you are going
		local x = if rng:NextNumber() < 0.5 then rng:NextNumber(0.05, 0.32) else rng:NextNumber(0.68, 0.95)
		local y = rng:NextNumber(0.1, 0.8)
		local size = rng:NextInteger(90, 170)
		local blots = { circle(gui, color, UDim2.fromScale(x, y), size) }
		for _ = 1, 7 do
			local angle = rng:NextNumber(0, math.pi * 2)
			local reach = size * rng:NextNumber(0.45, 0.8)
			local position = UDim2.new(x, math.cos(angle) * reach, y, math.sin(angle) * reach)
			table.insert(blots, circle(gui, color, position, size * rng:NextNumber(0.2, 0.45)))
		end
		for _, blot in blots do
			local goal = blot.Size
			blot.Size = UDim2.fromOffset(0, 0)
			TweenService:Create(blot, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Size = goal }):Play()
			task.delay(0.5, fade, blot, 1.2, { BackgroundTransparency = 1, Position = blot.Position + UDim2.fromOffset(0, 60) })
		end
	end
end

ReplicatedStorage:WaitForChild("SlimeSpit").OnClientEvent:Connect(function(id, from, to, duration, start, color, size)
	flying[id] = { part = ball(color, size or 1.5, from), from = from, to = to, duration = duration, start = start }
end)

ReplicatedStorage:WaitForChild("SlimeSplat").OnClientEvent:Connect(function(id, position, victim, color, lasts)
	local blob = flying[id]
	if blob then
		blob.part:Destroy()
		flying[id] = nil
	end
	burst(position, color, lasts)
	Sfx.play("SlimeSplat", position)
	if victim == player.UserId then
		splatScreen(color)
	end
end)

RunService.RenderStepped:Connect(function()
	local now = workspace:GetServerTimeNow()
	for id, blob in flying do
		local progress = math.max((now - blob.start) / blob.duration, 0)
		if progress > 2 then
			blob.part:Destroy()
			flying[id] = nil
		else
			blob.part.Position = Variants.arc(blob.from, blob.to, progress)
		end
	end
end)

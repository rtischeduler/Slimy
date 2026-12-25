-- The kill combo and its time window, floating where the last slime died.
local GameSettings = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("GameSettings"))
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local PolyArt = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("PolyArt"))

local rgb = Color3.fromRGB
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

local current = nil -- only the latest kill shows the combo

local function clear()
	if current then
		current.anchor:Destroy()
		current.board:Destroy()
		current = nil
	end
end

local function label(parent, value, y, height, color)
	local text = make("TextLabel", parent, {
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0, y),
		Size = UDim2.fromScale(1, height),
		FontFace = Font.new(PolyArt.Font),
		Text = value,
		TextScaled = true,
		TextColor3 = color,
	})
	make("UIStroke", text, { Color = PolyArt.Ink, Thickness = 1.5 })
end

ReplicatedStorage:WaitForChild("ComboPop").OnClientEvent:Connect(function(position, count)
	clear()
	if not GameSettings.get("indicators") then
		return
	end
	local anchor = make("Part", workspace, {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Transparency = 1,
		Size = Vector3.one * 0.1,
		Position = position + Vector3.new(0, 4, 0),
	})
	-- drawn on top, so scenery and other slimes cannot cover it
	local board = make("BillboardGui", playerGui, {
		Adornee = anchor,
		AlwaysOnTop = true,
		ResetOnSpawn = false,
		LightInfluence = 0,
		Size = UDim2.fromScale(6, 2.6), -- studs, so it keeps its size beside the slime
	})
	label(board, `x{count} COMBO`, 0, 0.52, rgb(255, 255, 255))
	local double = if player:GetAttribute("DoubleCoins") then 2 else 1
	local boost = `{2 * double}x coins`
	local reward = if count < 2 then `Next: {boost}` elseif count == 2 then boost else `{boost} +{(count - 2) * double}`
	label(board, reward, 0.52, 0.32, rgb(255, 220, 80))
	local track = make("Frame", board, {
		Position = UDim2.fromScale(0.2, 0.89),
		Size = UDim2.fromScale(0.6, 0.09),
		BackgroundColor3 = PolyArt.Ink,
		BorderSizePixel = 0,
	})
	local fill = make("Frame", track, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(255, 166, 36), BorderSizePixel = 0 })
	local scale = make("UIScale", track, {})
	current = { anchor = anchor, board = board, fill = fill }
	scale.Scale = 1.4
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	board.Size = UDim2.fromScale(8.4, 3.6)
	TweenService:Create(board, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Size = UDim2.fromScale(6, 2.6) }):Play()
end)

RunService.RenderStepped:Connect(function()
	if not current then
		return
	end
	local left = (player:GetAttribute("ComboEnds") or 0) - workspace:GetServerTimeNow()
	if left <= 0 then
		clear()
		return
	end
	local menus = playerGui:FindFirstChild("Menus")
	current.board.Enabled = GameSettings.get("indicators") and not (menus and (menus:GetAttribute("Open") or menus:GetAttribute("Board")))
	current.fill.Size = UDim2.fromScale(math.clamp(left / (player:GetAttribute("ComboWindow") or 5), 0, 1), 1)
end)

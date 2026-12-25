local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Upgrades"):WaitForChild("UpgradeConfig"))
local PolyArt = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("PolyArt"))
local Motion = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Motion"))
local buy = ReplicatedStorage:WaitForChild("BuyUpgrade")

local rgb = Color3.fromRGB
local WHITE = rgb(255, 255, 255)
local CARD = rgb(58, 48, 74)
local GOLD = rgb(255, 220, 80)
local EMPTY = rgb(34, 28, 46)

local player = Players.LocalPlayer
local menus = player:WaitForChild("PlayerGui"):WaitForChild("Menus")

local function make(className, parent, properties)
	local instance = Instance.new(className)
	for key, value in properties do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function box(className, parent, position, size, color)
	local instance = make(className, parent, { Position = position, Size = size, BackgroundColor3 = color, BorderSizePixel = 0 })
	if instance:IsA("TextButton") then
		instance.Text = ""
	end
	make("UICorner", instance, { CornerRadius = UDim.new(0, 10) })
	return instance
end

local function label(parent, value, position, size, color)
	local text = make("TextLabel", parent, {
		BackgroundTransparency = 1,
		Position = position,
		Size = size,
		FontFace = Font.new(PolyArt.Font),
		Text = value,
		TextScaled = true,
		TextColor3 = color or WHITE,
	})
	make("UIStroke", text, { Color = PolyArt.Ink, Thickness = 1.5 })
	return text
end

local function card(parent, upgrade, column, row)
	local frame = box("Frame", parent, UDim2.fromOffset(6 + column * 129, 3 + row * 137), UDim2.fromOffset(123, 132), CARD)
	label(frame, upgrade.name, UDim2.fromOffset(4, 4), UDim2.new(1, -8, 0, 24), upgrade.color)
	local amount = label(frame, "", UDim2.fromOffset(4, 30), UDim2.new(1, -8, 0, 20))
	local pips = {}
	for index = 1, Config.MaxLevel do
		pips[index] = make("Frame", frame, {
			Position = UDim2.fromOffset(8 + (index - 1) * 11, 55),
			Size = UDim2.fromOffset(9, 10),
			BackgroundColor3 = EMPTY,
			BorderSizePixel = 0,
		})
	end
	local rank = label(frame, "", UDim2.fromOffset(4, 70), UDim2.new(1, -8, 0, 18))
	local button = box("TextButton", frame, UDim2.new(0, 8, 1, -40), UDim2.new(1, -16, 0, 34), rgb(78, 160, 80))
	local price = label(button, "", UDim2.fromOffset(4, 5), UDim2.new(1, -8, 0, 24))

	local note = nil
	local function refresh()
		local level = Config.level(player, upgrade.id)
		local full = level >= Config.MaxLevel
		local now = string.format(upgrade.format, Config.valueAt(upgrade, level))
		amount.Text = if full then now else now .. "  >  " .. string.format(upgrade.format, Config.valueAt(upgrade, level + 1))
		rank.Text = `Level {level}/{Config.MaxLevel}`
		for index, pip in pips do
			pip.BackgroundColor3 = if index <= level then upgrade.color else EMPTY
		end
		button.BackgroundColor3 = if full then rgb(84, 70, 110) else rgb(78, 160, 80)
		price.Text = note or (if full then "Maxed" else `{Config.cost(upgrade, level + 1)} Coins`)
		price.TextColor3 = if full then GOLD else WHITE
	end

	button.Activated:Connect(function()
		if note or Config.level(player, upgrade.id) >= Config.MaxLevel then
			return
		end
		note = "..."
		refresh()
		local sent, bought, reason = pcall(buy.InvokeServer, buy, upgrade.id)
		if sent and bought then
			note = nil
			refresh()
			Motion.pop(frame, 0, 0.85)
		else
			note = if sent then reason else "Try again"
			refresh()
			task.wait(1.5)
			note = nil
			refresh()
		end
	end)
	player:GetAttributeChangedSignal(Config.attribute(upgrade.id)):Connect(refresh)
	refresh()
end

local slot = menus:FindFirstChild("UpgradesSlot", true)
while not slot do
	task.wait(0.2)
	slot = menus:FindFirstChild("UpgradesSlot", true)
end

local open = make("TextButton", slot, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" })
label(open, "Upgrades", UDim2.fromOffset(4, 24), UDim2.new(1, -8, 0, 52))
label(open, "Open", UDim2.fromOffset(4, 86), UDim2.new(1, -8, 0, 26), GOLD)

local panel = make("TextButton", slot.Parent, {
	Size = UDim2.fromScale(1, 1),
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "",
	Visible = false,
	ZIndex = 5,
})
make("UICorner", panel, { CornerRadius = UDim.new(0, 12) })
panel:SetAttribute("Still", true)
local function shade()
	panel.BackgroundColor3 = slot.ImageColor3:Lerp(Color3.new(0, 0, 0), 0.3)
end
slot:GetPropertyChangedSignal("ImageColor3"):Connect(shade)
shade()

label(panel, "Upgrades", UDim2.fromOffset(110, 6), UDim2.new(1, -220, 0, 32))
local back = box("TextButton", panel, UDim2.new(1, -90, 0, 6), UDim2.fromOffset(82, 32), rgb(200, 84, 92))
label(back, "Back", UDim2.fromOffset(4, 4), UDim2.new(1, -8, 0, 24))
-- scrolls, as there are more than two rows of cards
local cards = make("ScrollingFrame", panel, {
	Position = UDim2.fromOffset(0, 41),
	Size = UDim2.new(1, 0, 1, -45),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 4,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
})
for index, upgrade in Config.List do
	card(cards, upgrade, (index - 1) % 4, (index - 1) // 4)
end

back.Activated:Connect(function()
	Motion.close(panel)
end)
open.Activated:Connect(function()
	Motion.open(panel)
end)

-- Your health and your pets', just above the ability hotbar.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SlimeKinds = require(ReplicatedStorage:WaitForChild("Slimes"):WaitForChild("SlimeKinds"))
local PolyArt = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("PolyArt"))

local rgb = Color3.fromRGB
local WIDTH = 300
local player = Players.LocalPlayer

local function make(className, parent, properties)
	local instance = Instance.new(className)
	for key, value in properties do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local playerGui = player:WaitForChild("PlayerGui")
local gui = make("ScreenGui", playerGui, {
	Name = "HealthHud",
	ResetOnSpawn = false,
	DisplayOrder = -1,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local holder = make("Frame", gui, {
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 1),
	Size = UDim2.fromOffset(WIDTH, 38),
})
local scale = make("UIScale", holder, {})

-- the same cut-corner panel as the progress bar and menus, one per height
local function panel(height)
	local image = PolyArt.image(PolyArt.panel(WIDTH, height, rgb(225, 225, 225), 12, 61))
	local item = make(if image then "ImageLabel" else "Frame", holder, {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = if image then 1 else 0,
		BackgroundColor3 = rgb(225, 225, 225),
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 0,
	})
	if image then
		item.ImageContent = Content.fromObject(image)
	end
	return item
end
local short, tall = panel(38), panel(60)

local function bar(color)
	local back = make("Frame", holder, { BackgroundColor3 = rgb(40, 30, 40), BorderSizePixel = 0 })
	make("UICorner", back, { CornerRadius = UDim.new(0, 3) })
	make("UIStroke", back, { Color = PolyArt.Ink, Thickness = 2 })
	local fill = make("Frame", back, { BackgroundColor3 = color, BorderSizePixel = 0 })
	make("UICorner", fill, { CornerRadius = UDim.new(0, 3) })
	local text = make("TextLabel", back, {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		FontFace = Font.new(PolyArt.Font),
		TextScaled = true,
		TextColor3 = rgb(255, 255, 255),
		ZIndex = 2,
	})
	make("UIStroke", text, { Color = PolyArt.Ink, Thickness = 1.5 })
	return { back = back, fill = fill, text = text }
end

local function set(item, name, health, max)
	item.fill.Size = UDim2.fromScale(math.clamp(health / math.max(max, 1), 0, 1), 1)
	item.fill.Visible = health > 0
	item.text.Text = `{name} {math.ceil(health)}/{math.ceil(max)}`
end

local mine = bar(rgb(234, 52, 56))
mine.back.AnchorPoint = Vector2.new(0, 1)
mine.back.Position = UDim2.new(0, 10, 1, -9)
mine.back.Size = UDim2.new(1, -20, 0, 20)

local pets = {} -- configuration to bar

while true do
	local camera = workspace.CurrentCamera
	if camera then
		-- the same scale the hotbar uses, so the two never overlap
		local viewport = camera.ViewportSize
		scale.Scale = math.clamp(math.min(viewport.X / 720, viewport.Y / 620), 0.65, 1.25)
		holder.Position = UDim2.new(0.5, 0, 1, -(14 + 92.5 * scale.Scale + 8))
	end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		set(mine, "HP", humanoid.Health, humanoid.MaxHealth)
	end

	local folder = workspace:FindFirstChild("Pets")
	local rows, present = {}, {}
	for _, config in if folder then folder:GetChildren() else {} do
		if config:GetAttribute("Owner") == player.UserId then
			local slot = config:GetAttribute("Slot") or 1
			rows[slot] = rows[slot] or {}
			table.insert(rows[slot], config)
			present[config] = true
		end
	end
	for config, item in pets do
		if not present[config] then
			item.back:Destroy()
			pets[config] = nil
		end
	end
	-- equipped pets sit side by side; twins and triplets split their half
	local columns = {}
	for slot = 1, 2 do
		if rows[slot] then
			table.insert(columns, rows[slot])
		end
	end
	for column, members in columns do
		local width = (WIDTH - 20) / #columns
		local each = width / #members
		for index, config in members do
			local item = pets[config] or bar(rgb(60, 180, 80))
			pets[config] = item
			item.back.Size = UDim2.fromOffset(each - 4, 16)
			item.back.Position = UDim2.fromOffset(10 + (column - 1) * width + (index - 1) * each + 2, 10)
			local kind = SlimeKinds[config:GetAttribute("Biome")][config:GetAttribute("Kind")]
			local name = if #members > 1 then "" else kind.name
			set(item, name, config:GetAttribute("Health"), config:GetAttribute("MaxHealth"))
		end
	end

	holder.Size = UDim2.fromOffset(WIDTH, if #columns > 0 then 60 else 38)
	short.Visible = #columns == 0
	tall.Visible = #columns > 0

	local menus = playerGui:FindFirstChild("Menus")
	gui.Enabled = not (menus and (menus:GetAttribute("Open") or menus:GetAttribute("Board")))
	-- follow the biome colour the menus are using
	local counter = menus and menus:FindFirstChild("CoinCounter")
	local themed = counter and counter:FindFirstChild("Panel")
	if themed then
		for _, item in { short, tall } do
			if item:IsA("ImageLabel") and themed:IsA("ImageLabel") then
				item.ImageColor3 = themed.ImageColor3
			else
				item.BackgroundColor3 = themed.BackgroundColor3
			end
		end
	end
	task.wait(0.1)
end

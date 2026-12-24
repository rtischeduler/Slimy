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

local gui = make("ScreenGui", player:WaitForChild("PlayerGui"), { Name = "HealthHud", ResetOnSpawn = false })
local holder = make("Frame", gui, {
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 1),
	Size = UDim2.fromOffset(WIDTH, 70),
})
local scale = make("UIScale", holder, {})

local function bar(color)
	local back = make("Frame", holder, { BackgroundColor3 = rgb(40, 30, 40), BorderSizePixel = 0 })
	make("UICorner", back, { CornerRadius = UDim.new(0, 6) })
	make("UIStroke", back, { Color = PolyArt.Ink, Thickness = 2 })
	local fill = make("Frame", back, { BackgroundColor3 = color, BorderSizePixel = 0 })
	make("UICorner", fill, { CornerRadius = UDim.new(0, 6) })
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
mine.back.Position = UDim2.fromScale(0, 1)
mine.back.Size = UDim2.new(1, 0, 0, 22)

local pets = {} -- configuration to bar

while true do
	local camera = workspace.CurrentCamera
	if camera then
		-- the same scale the hotbar uses, so the two never overlap
		local viewport = camera.ViewportSize
		scale.Scale = math.clamp(math.min(viewport.X / 720, viewport.Y / 620), 0.65, 1.25)
		holder.Position = UDim2.new(0.5, 0, 1, -(14 + 74 * scale.Scale + 8))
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
	-- one row per equipped pet; twins and triplets share their row
	local row = 0
	for slot = 1, 2 do
		local members = rows[slot]
		if not members then
			continue
		end
		row += 1
		for index, config in members do
			local item = pets[config] or bar(rgb(60, 180, 80))
			pets[config] = item
			item.back.Size = UDim2.new(1 / #members, -4, 0, 16)
			item.back.Position = UDim2.new((index - 1) / #members, 2, 1, -24 - row * 20)
			local kind = SlimeKinds[config:GetAttribute("Biome")][config:GetAttribute("Kind")]
			local name = if #members > 1 then "Pet" else kind.name
			set(item, name, config:GetAttribute("Health"), config:GetAttribute("MaxHealth"))
		end
	end
	task.wait(0.1)
end

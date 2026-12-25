local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Map = ReplicatedStorage:WaitForChild("Map")
local Config = require(Map:WaitForChild("MapConfig"))
local Biomes = require(Map:WaitForChild("Biomes"))
local UI = ReplicatedStorage:WaitForChild("UI")
local PolyArt = require(UI:WaitForChild("PolyArt"))
local styles = require(UI:WaitForChild("BiomePalette"))

local rgb = Color3.fromRGB
local WHITE = rgb(255, 255, 255)
local INK = PolyArt.Ink

local ORDER = Biomes.Order
local offset = 0 -- segments before the world on show
local ready = {}
local COUNT = #ORDER
local SEGMENT = Config.ChunkLength * Config.ChunksPerBiome
local WIDTH, HEIGHT = 660, 66
local EDGE = 12
local TRACK = WIDTH - EDGE * 2
local SLOT = TRACK / COUNT
local ICON = 44
local SMOOTH = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local POP = TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "BiomeProgress"
gui.ResetOnSpawn = false
gui.DisplayOrder = -2
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local function make(className, parent, properties)
	local instance = Instance.new(className)
	for key, value in properties do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function round(instance, radius)
	make("UICorner", instance, { CornerRadius = UDim.new(0, radius) })
	return instance
end

local holder = make("Frame", gui, {
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 4),
	Size = UDim2.fromOffset(WIDTH, HEIGHT),
})
holder.Name = "Holder" -- the settings button sits beside it
local holderScale = make("UIScale", holder, {})

local panelImage = PolyArt.image(PolyArt.panel(WIDTH, HEIGHT, rgb(225, 225, 225), 18, 61))
local panel = make(if panelImage then "ImageLabel" else "Frame", holder, {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = if panelImage then 1 else 0,
	BackgroundColor3 = rgb(225, 225, 225),
	BorderSizePixel = 0,
})
if panelImage then
	panel.ImageContent = Content.fromObject(panelImage)
else
	round(panel, 12)
end

local track = round(make("Frame", holder, {
	Position = UDim2.fromOffset(EDGE, 9),
	Size = UDim2.fromOffset(TRACK, HEIGHT - 18),
	BackgroundColor3 = INK,
	BackgroundTransparency = 0.6,
	BorderSizePixel = 0,
	ZIndex = 2,
}), 10)

local fill = round(make("Frame", track, {
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = WHITE,
	BackgroundTransparency = 0.65,
	BorderSizePixel = 0,
}), 10)

local function greyed(canvas)
	local result = PolyArt.canvas(canvas.width, canvas.height)
	local pixels = result.pixels
	buffer.copy(pixels, 0, canvas.pixels)
	for offset = 0, buffer.len(pixels) - 4, 4 do
		local light = buffer.readu8(pixels, offset) * 0.3
			+ buffer.readu8(pixels, offset + 1) * 0.59
			+ buffer.readu8(pixels, offset + 2) * 0.11
		local value = math.floor(70 + light * 0.4)
		buffer.writeu8(pixels, offset, value)
		buffer.writeu8(pixels, offset + 1, value)
		buffer.writeu8(pixels, offset + 2, value)
	end
	return result
end

local slots = {}

for index, biome in ORDER do
	local image = PolyArt.image(PolyArt.canvas(ICON, ICON))
	local icon = make(if image then "ImageLabel" else "Frame", holder, {
		Name = biome,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(EDGE + (index - 0.5) * SLOT, HEIGHT / 2),
		Size = UDim2.fromOffset(ICON, ICON),
		BackgroundTransparency = if image then 1 else 0,
		BackgroundColor3 = rgb(110, 110, 110),
		BorderSizePixel = 0,
		ZIndex = 3,
	})
	if image then
		icon.ImageContent = Content.fromObject(image)
	else
		round(icon, ICON // 2)
	end
	slots[index] = { icon = icon, image = image, scale = make("UIScale", icon, {}), art = nil, unlocked = nil }
end

local tag = round(make("Frame", holder, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromOffset(EDGE + SLOT / 2, HEIGHT - 4),
	Size = UDim2.fromOffset(132, 24),
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 4,
}), 10)
make("UIStroke", tag, { Color = INK, Thickness = 2.5 })
local caption = make("TextLabel", tag, {
	BackgroundTransparency = 1,
	Size = UDim2.fromScale(1, 1),
	FontFace = Font.new(PolyArt.Font),
	TextSize = 16,
	TextColor3 = WHITE,
	ZIndex = 5,
})
make("UIStroke", caption, { Color = INK, Thickness = 1.5 })
local tagScale = make("UIScale", tag, {})

local function tagPosition(index)
	local half = 66 * tagScale.Scale
	local x = math.clamp(EDGE + (index - 0.5) * SLOT, half, WIDTH - half)
	return UDim2.fromOffset(x, HEIGHT - 4)
end

local function paint(index)
	local slot = slots[index]
	local unlocked = slot.unlocked
	if slot.image then
		if slot.art then
			PolyArt.write(slot.image, if unlocked then slot.art.color else slot.art.grey)
		end
		slot.icon.ImageTransparency = if unlocked then 0 else 0.15
	else
		slot.icon.BackgroundColor3 = if unlocked then styles[ORDER[index]][2] else rgb(110, 110, 110)
	end
end

local function unlock(furthest)
	for index, slot in slots do
		local unlocked = (offset + index - 1) * SEGMENT <= furthest
		if slot.unlocked ~= unlocked then
			local fresh = slot.unlocked == false
			slot.unlocked = unlocked
			paint(index)
			if fresh then
				slot.scale.Scale = 1.7
				TweenService:Create(slot.scale, POP, { Scale = 1 }):Play()
			end
		end
	end
end

local current = nil

local function select(index)
	if current == index then
		return
	end
	if current then
		TweenService:Create(slots[current].scale, SMOOTH, { Scale = 1 }):Play()
	end
	current = index
	TweenService:Create(slots[index].scale, POP, { Scale = 1.22 }):Play()

	local style = styles[ORDER[index]]
	caption.Text = style[1]
	tag.BackgroundColor3 = style[2]
	local goal = tagPosition(index)
	if tag.Visible then
		TweenService:Create(tag, SMOOTH, { Position = goal }):Play()
	else
		tag.Position = goal
		tag.Visible = true
	end

	local tone = style[3]:Lerp(style[2], 0.3)
	if panelImage then
		local boost = 255 / 225
		local color = Color3.new(math.min(tone.R * boost, 1), math.min(tone.G * boost, 1), math.min(tone.B * boost, 1))
		TweenService:Create(panel, SMOOTH, { ImageColor3 = color }):Play()
	else
		TweenService:Create(panel, SMOOTH, { BackgroundColor3 = tone }):Play()
	end
end

local function resize()
	local camera = workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local scale = math.clamp(math.min(viewport.X * 0.45 / WIDTH, viewport.Y * 0.085 / HEIGHT), 0.32, 0.9)
	local label = math.clamp(scale, 0.65, 0.9)
	holderScale.Scale = scale
	tagScale.Scale = label / scale
	if current then
		tag.Position = tagPosition(current)
	end
	playerGui:SetAttribute("ProgressBottom", math.ceil(4 + (HEIGHT - 4) * scale + 24 * label))
end

if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
end
resize()

task.spawn(function()
	local start = os.clock()
	local function pause()
		if os.clock() - start > 0.004 then
			task.wait()
			start = os.clock()
		end
	end
	for _, list in { Biomes.Order, Biomes.Planets } do
		for _, name in list do
			local color = PolyArt.icon(name, ICON, pause)
			ready[name] = { color = color, grey = greyed(color) }
			for index, slot in slots do
				if slot.image and ORDER[index] == name then
					slot.art = ready[name]
					if slot.unlocked ~= nil then
						paint(index)
					end
				end
			end
			pause()
		end
	end
end)

local function showWorld(world)
	local list = if world == 2 then Biomes.Planets else Biomes.Order
	if ORDER == list then
		return
	end
	ORDER = list
	offset = if world == 2 then #Biomes.Order else 0
	if current then
		slots[current].scale.Scale = 1
		current = nil
	end
	for index, slot in slots do
		slot.unlocked = nil
		slot.art = ready[list[index]]
	end
end

local heads = {}

local function headFor(other)
	local head = heads[other]
	if head then
		return head
	end
	head = round(make("ImageLabel", holder, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(26, 26),
		BorderSizePixel = 0,
		ZIndex = 6,
	}), 13)
	make("UIStroke", head, { Color = if other == player then WHITE else INK, Thickness = 2 })
	heads[other] = head
	task.spawn(function()
		local ok, image = pcall(Players.GetUserThumbnailAsync, Players, other.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
		if ok then
			head.Image = image
		end
	end)
	return head
end

local function moveHeads(furthest)
	for _, other in Players:GetPlayers() do
		local z = other:GetAttribute("TrackZ")
		if not z then
			continue
		end
		z = math.max(z, 0)
		local head = headFor(other)
		local along = math.clamp((z - offset * SEGMENT) / (COUNT * SEGMENT), 0, 1)
		head.Position = UDim2.fromOffset(EDGE + along * TRACK, 10)
		-- in a biome you have not reached yet
		local locked = math.floor(z / SEGMENT) * SEGMENT > furthest
		head.ImageColor3 = if locked then rgb(90, 90, 90) else WHITE
		head.ImageTransparency = if locked then 0.2 else 0
		head.BackgroundColor3 = if locked then rgb(110, 110, 110) else rgb(84, 70, 110)
	end
end

Players.PlayerRemoving:Connect(function(other)
	if heads[other] then
		heads[other]:Destroy()
		heads[other] = nil
	end
end)

local shown = nil

while true do
	local furthest = player:GetAttribute("Furthest")
	if furthest then
		local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if body then
			showWorld(if body.Position.Z >= #Biomes.Order * SEGMENT then 2 else 1)
		end
		unlock(furthest)
		moveHeads(furthest)
		local amount = math.clamp((furthest - offset * SEGMENT) / (COUNT * SEGMENT), 0, 1)
		if amount ~= shown then
			shown = amount
			TweenService:Create(fill, SMOOTH, { Size = UDim2.fromScale(amount, 1) }):Play()
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			select((math.floor(math.max(root.Position.Z, 0) / SEGMENT) - offset) % COUNT + 1)
		end
	end
	task.wait(0.2)
end

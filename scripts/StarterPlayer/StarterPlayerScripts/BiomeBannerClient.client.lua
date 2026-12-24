local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Map = ReplicatedStorage:WaitForChild("Map")
local MapGenerator = require(Map:WaitForChild("MapGenerator"))
local PolyArt = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("PolyArt"))

while not ReplicatedStorage:GetAttribute("MapSeed") do
	ReplicatedStorage:GetAttributeChangedSignal("MapSeed"):Wait()
end

local seed = ReplicatedStorage:GetAttribute("MapSeed")

local rgb = Color3.fromRGB
local WHITE = rgb(255, 255, 255)
local HOLD = 3
local WIDTH, HEIGHT = 420, 84
local ICON = 104

local styles = {
	Meadow = { "Meadow", rgb(96, 192, 66), rgb(224, 255, 180) },
	Beach = { "Sunny Beach", rgb(46, 184, 206), rgb(255, 236, 170) },
	Forest = { "Deep Forest", rgb(42, 128, 84), rgb(196, 246, 190) },
	Peaks = { "High Peaks", rgb(80, 138, 168), rgb(214, 250, 255) },
	Autumn = { "Autumn Woods", rgb(214, 108, 46), rgb(255, 228, 150) },
	Snowfield = { "Snowfield", rgb(112, 164, 224), rgb(236, 248, 255) },
	Desert = { "Dry Desert", rgb(214, 148, 70), rgb(255, 238, 184) },
	Swamp = { "Murky Swamp", rgb(100, 118, 66), rgb(214, 236, 140) },
	CherryBlossom = { "Cherry Blossom", rgb(232, 118, 164), rgb(255, 230, 240) },
	Volcano = { "Volcano", rgb(104, 62, 70), rgb(255, 172, 72) },
	CrystalCaves = { "Crystal Caves", rgb(86, 72, 156), rgb(160, 244, 248) },
	MushroomGrove = { "Mushroom Grove", rgb(128, 92, 172), rgb(255, 204, 226) },
	CandyLand = { "Candy Land", rgb(255, 130, 180), rgb(255, 248, 196) },
}

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "BiomeBanner"
gui.ResetOnSpawn = false
gui.DisplayOrder = -1
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function make(className, parent, properties)
	local instance = Instance.new(className)
	for key, value in properties do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local banner = make("Frame", gui, {
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, -220),
	Size = UDim2.fromOffset(WIDTH + ICON, ICON + 10),
	Visible = false,
})
local scale = make("UIScale", banner, {})

local ribbonImage = PolyArt.image(PolyArt.canvas(WIDTH, HEIGHT))
local iconImage = PolyArt.image(PolyArt.canvas(ICON, ICON))

local ribbon = make(if ribbonImage then "ImageLabel" else "Frame", banner, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(WIDTH, HEIGHT),
	BackgroundTransparency = if ribbonImage then 1 else 0,
	BorderSizePixel = 0,
})
if ribbonImage then
	ribbon.ImageContent = Content.fromObject(ribbonImage)
end

if iconImage then
	for side = 0, 1 do
		make("ImageLabel", banner, {
			AnchorPoint = Vector2.new(side, 0.5),
			Position = UDim2.fromScale(side, 0.5),
			Size = UDim2.fromOffset(ICON, ICON),
			BackgroundTransparency = 1,
			ImageContent = Content.fromObject(iconImage),
			Rotation = if side == 0 then -8 else 8,
			ZIndex = 2,
		})
	end
end

local title = make("TextLabel", banner, {
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(WIDTH - ICON - 20, 52),
	FontFace = Font.new(PolyArt.Font),
	TextScaled = true,
	TextColor3 = WHITE,
})
make("UITextSizeConstraint", title, { MaxTextSize = 44 })
local outline = make("UIStroke", title, { Color = PolyArt.Ink, Thickness = 3 })
local tint = make("UIGradient", title, { Rotation = 90 })

local shown = 0

local function announce(biome)
	local style = styles[biome]
	if not style then
		return
	end
	shown += 1
	local token = shown
	local name, main, accent = style[1], style[2], style[3]

	banner.Visible = false
	if ribbonImage then
		PolyArt.write(ribbonImage, PolyArt.ribbon(WIDTH, HEIGHT, main, #name * 13))
	else
		ribbon.BackgroundColor3 = main
	end
	if iconImage then
		PolyArt.write(iconImage, PolyArt.icon(biome, ICON))
	end
	title.Text = name
	outline.Color = main:Lerp(Color3.new(0, 0, 0), 0.65)
	tint.Color = ColorSequence.new(WHITE, accent)

	local camera = workspace.CurrentCamera
	local width = if camera then camera.ViewportSize.X else 1280
	scale.Scale = math.clamp(width / 900, 0.5, 1.15)
	banner.Position = UDim2.new(0.5, 0, 0, -220)
	banner.Visible = true
	TweenService:Create(banner, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0, 8),
	}):Play()

	task.delay(HOLD, function()
		if token ~= shown then
			return
		end
		local leave = TweenService:Create(banner, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
			Position = UDim2.new(0.5, 0, 0, -220),
		})
		leave.Completed:Once(function()
			if token == shown then
				banner.Visible = false
			end
		end)
		leave:Play()
	end)
end

local current = nil

while true do
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		local biome = MapGenerator.biomeName(seed, root.Position.Z)
		if biome ~= current then
			current = biome
			announce(biome)
		end
	end
	task.wait(0.2)
end

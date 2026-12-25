local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Map = ReplicatedStorage:WaitForChild("Map")
local Config = require(Map:WaitForChild("MapConfig"))
local Biomes = require(Map:WaitForChild("Biomes"))
local PolyArt = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("PolyArt"))

local rgb = Color3.fromRGB
local WHITE = rgb(255, 255, 255)
local HOLD = 2
local SEGMENT = Config.ChunkLength * Config.ChunksPerBiome
local WIDTH, HEIGHT = 420, 84
local ICON = 104

local styles = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("BiomePalette"))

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
local baked = {}

local function pacer()
	local start = os.clock()
	return function()
		if os.clock() - start > 0.004 then
			task.wait()
			start = os.clock()
		end
	end
end

local function bake(biome)
	local art = baked[biome]
	if not art then
		local style = styles[biome]
		local pause = pacer()
		art = {
			ribbon = ribbonImage and PolyArt.ribbon(WIDTH, HEIGHT, style[2], #style[1] * 13, pause),
			icon = iconImage and PolyArt.icon(biome, ICON, pause),
		}
		baked[biome] = art
	end
	return art
end

local function announce(biome)
	local style = styles[biome]
	if not style then
		return
	end
	shown += 1
	local token = shown
	local name, main, accent = style[1], style[2], style[3]

	banner.Visible = false
	local art = bake(biome)
	if token ~= shown then
		return
	end
	if ribbonImage then
		PolyArt.write(ribbonImage, art.ribbon)
	else
		ribbon.BackgroundColor3 = main
	end
	if iconImage then
		PolyArt.write(iconImage, art.icon)
	end
	title.Text = name
	outline.Color = main:Lerp(Color3.new(0, 0, 0), 0.65)
	tint.Color = ColorSequence.new(WHITE, accent)

	local camera = workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	scale.Scale = math.clamp(math.min(viewport.X / 2100, viewport.Y / 1100), 0.3, 0.6)
	banner.Position = UDim2.new(0.5, 0, 0, -220)
	banner.Visible = true
	TweenService:Create(banner, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0, player.PlayerGui:GetAttribute("ProgressBottom") or 100),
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

local seen = nil

-- after a rebirth, every biome is new again
local rebirths = player:GetAttribute("Rebirths")
local reborn = false
player:GetAttributeChangedSignal("Rebirths"):Connect(function()
	local now = player:GetAttribute("Rebirths")
	reborn = rebirths ~= nil and now > rebirths
	rebirths = now
end)
player.CharacterAdded:Connect(function()
	if reborn then
		reborn = false
		seen = -1
	end
end)

while true do
	local saved = player:GetAttribute("SavedDistance")
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if saved and root then
		seen = seen or (if saved > 0 then saved // SEGMENT else -1)
		local segment = math.floor(math.max(root.Position.Z, 0) / SEGMENT)
		if segment > seen and segment < #Biomes.Order + #Biomes.Planets then
			seen = segment
			task.spawn(announce, Biomes.segmentName(segment))
		end
	end
	task.wait(0.2)
end

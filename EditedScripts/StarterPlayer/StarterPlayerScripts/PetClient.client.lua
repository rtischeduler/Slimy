local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Slimes = ReplicatedStorage:WaitForChild("Slimes")
local SlimeKinds = require(Slimes:WaitForChild("SlimeKinds"))
local SlimeModel = require(Slimes:WaitForChild("SlimeModel"))
local PetConfig = require(Slimes:WaitForChild("PetConfig"))
local MapGenerator = require(ReplicatedStorage:WaitForChild("Map"):WaitForChild("MapGenerator"))
local PolyArt = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("PolyArt"))
local Motion = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Motion"))
local PetCollection = require(ReplicatedStorage.UI:WaitForChild("PetCollection"))
local buy = ReplicatedStorage:WaitForChild("BuyPetJar")
local equipRemote = ReplicatedStorage:WaitForChild("EquipPet")

local rgb = Color3.fromRGB
local UP = Vector3.new(0, 1, 0)
local WHITE = rgb(255, 255, 255)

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

local function label(parent, value, position, size, color)
	local text = make("TextLabel", parent, {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = size,
		FontFace = Font.new(PolyArt.Font),
		Text = value,
		TextScaled = true,
		TextColor3 = color or WHITE,
	})
	make("UIStroke", text, { Color = PolyArt.Ink, Thickness = 2 })
	return text
end

local pieces = {}

local function piece(parent, from, to, radius, sides, color, transparency)
	local key = table.concat({ from, to, radius, sides, color:ToHex() }, "|")
	local cached = pieces[key]
	if not cached then
		local triangles = {}
		MapGenerator.prism(triangles, UP * from, UP * to, radius, radius, sides, color, 0)
		local template, middle = SlimeModel.meshTemplate(triangles, true)
		cached = { part = template, center = middle }
		pieces[key] = cached
	end
	local part, center = cached.part:Clone(), cached.center
	part.Transparency = transparency or 0
	part.CFrame = CFrame.new(center)
	part.Parent = parent
	return { part = part, center = center, size = part.Size }
end

local function jar(parent, color, lidColor)
	return {
		contents = piece(parent, 0.2, 2.5, 1.5, 8, color),
		glass = piece(parent, 0, 3.2, 1.75, 8, rgb(210, 240, 255), 0.7),
		rim = piece(parent, 3.2, 3.55, 1.35, 8, rgb(170, 214, 236)),
		lid = piece(parent, 3.55, 4.2, 1.6, 8, lidColor),
	}
end

local function viewport(parent, properties, eye, look)
	local frame = make("ViewportFrame", parent, properties)
	frame.BackgroundTransparency = 1
	frame.Ambient = rgb(180, 180, 195)
	frame.LightColor = WHITE
	frame.LightDirection = Vector3.new(-0.4, -1, 0.7)
	local camera = make("Camera", frame, { FieldOfView = 35, CFrame = CFrame.lookAt(eye, look) })
	frame.CurrentCamera = camera
	return frame
end

local overlay = make("ScreenGui", playerGui, {
	Name = "PetReveal",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 10,
	ScreenInsets = Enum.ScreenInsets.None,
})

local revealing = false

local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
ground.FilterDescendantsInstances = { workspace:WaitForChild("Trail") }

local stage = make("Model", workspace, { Name = "PetJar" })

local function flyToInventory(kind, face, world)
	local button = playerGui.Menus:FindFirstChild("Dot", true).Parent
	local point = workspace.CurrentCamera:WorldToViewportPoint(world)
	local from = Vector2.new(point.X, point.Y)
	local sprite = viewport(overlay, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(from.X, from.Y),
		Size = UDim2.fromOffset(40, 40),
	}, Vector3.new(0, 5, -14), Vector3.new(0, 2.2, 0))
	local part, center = SlimeModel.pet(kind, face)
	part.CFrame = CFrame.new(center)
	part.Parent = sprite

	local elapsed = 0
	while elapsed < 1.4 do
		elapsed += RunService.RenderStepped:Wait()
		local t = math.min(elapsed / 1.4, 1)
		local eased = TweenService:GetValue(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		local target = button.AbsolutePosition + button.AbsoluteSize / 2 - overlay.AbsolutePosition
		local lift = from - Vector2.new(0, 220)
		local position = from:Lerp(lift, eased):Lerp(lift:Lerp(target, eased), eased)
		local size
		if t < 0.45 then
			size = 40 + 150 * TweenService:GetValue(t / 0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		else
			size = 190 - 170 * TweenService:GetValue((t - 0.45) / 0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		sprite.Position = UDim2.fromOffset(position.X, position.Y)
		sprite.Size = UDim2.fromOffset(size, size)
		part.CFrame = CFrame.Angles(0, eased * math.pi * 2, 0) * CFrame.new(center)
	end
	sprite:Destroy()

	local hover = button.Hover
	hover.Scale = 1.35
	TweenService:Create(hover, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	local inventory = playerGui.Menus:FindFirstChild("CollectionPage", true)
	local window = inventory:FindFirstAncestorOfClass("ImageButton")
	button.Dot.Visible = not (window and window.Visible)
end

local function reveal(pet, jarType)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local rarity = PetConfig.Rarities[pet.rarity]
	local base = SlimeKinds[pet.biome][pet.kind]
	local kind = PetConfig.look(base, pet.type)
	local title = PetConfig.title(pet.type, pet.size, pet.count)

	local look = workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 0.1 then look.Unit else root.CFrame.LookVector
	local spot = root.Position + look * 9
	local hit = workspace:Raycast(spot + UP * 10, -UP * 40, ground)
	spot = if hit then hit.Position else spot - UP * 3
	local anchor = CFrame.lookAt(spot, Vector3.new(root.Position.X, spot.Y, root.Position.Z))

	local parts = jar(stage, rarity.color, jarType.lid)
	local function place(item, scale, offset)
		item.part.Size = item.size * scale
		item.part.CFrame = anchor * offset * CFrame.new(item.center * scale)
	end
	for _, item in parts do
		place(item, 0.01, CFrame.identity)
	end

	local start = os.clock()
	local labels = {}
	local popped = false
	local landed = false
	while true do
		local t = os.clock() - start
		if t < 1.8 then
			local scale = math.max(TweenService:GetValue(math.min(t / 0.5, 1), Enum.EasingStyle.Back, Enum.EasingDirection.Out), 0.01)
			local power = math.clamp((t - 0.5) / 1.3, 0, 1) ^ 2 * 0.28
			local tilt = CFrame.Angles(0, 0, math.sin(t * 34) * power)
			for _, item in parts do
				place(item, scale, tilt)
			end
		else
			local open = t - 1.8
			if not popped then
				popped = true
				table.insert(labels, label(overlay, if base.eyes then base.name else base.name .. "  " .. pet.face, UDim2.fromScale(0.5, 0.72), UDim2.fromScale(0.8, 0.06)))
				table.insert(labels, label(overlay, if title == "" then rarity.name else rarity.name .. "  " .. title, UDim2.fromScale(0.5, 0.79), UDim2.fromScale(0.6, 0.05), rarity.color))
				for index, item in labels do
					Motion.pop(item, (index - 1) * 0.12, 0.2)
				end
				task.spawn(function()
					local ok, message = pcall(flyToInventory, kind, pet.face, anchor:PointToWorldSpace(UP * 2))
					if not ok then
						warn("Pet flight failed: " .. tostring(message))
					end
					landed = true
				end)
			end
			local shrink = math.max(1 - math.max(open - 0.9, 0) / 0.3, 0.01)
			for name, item in parts do
				if name ~= "lid" then
					place(item, shrink, CFrame.identity)
				end
				if shrink <= 0.01 then
					item.part.Transparency = 1
				end
			end
			local lid = parts.lid
			lid.part.Size = lid.size * shrink
			lid.part.CFrame = anchor * CFrame.new(lid.center + Vector3.new(open * 7, math.max(open * 14 - open * open * 12, -3.5), 0)) * CFrame.Angles(0, 0, -open * 9)
			if landed and open > 2.4 then
				break
			end
		end
		RunService.RenderStepped:Wait()
	end

	stage:ClearAllChildren()
	for _, item in labels do
		local leave = Motion.tween(Motion.scaleOf(item), { Scale = 0 }, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In))
		leave.Completed:Once(function()
			item:Destroy()
		end)
	end
end

local function setupInventory()
	local menus = playerGui:WaitForChild("Menus")
	local page = menus:FindFirstChild("CollectionPage", true)
	while not page do
		task.wait(0.2)
		page = menus:FindFirstChild("CollectionPage", true)
	end
	task.spawn(PetCollection.index, menus:FindFirstChild("IndexPage", true))
	PetCollection.build(page)
end

local Biomes = require(ReplicatedStorage.Map:WaitForChild("Biomes"))

local function box(className, parent, position, size, color, properties)
	local instance = make(className, parent, {
		Position = position,
		Size = size,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
	})
	for key, value in properties or {} do
		instance[key] = value
	end
	make("UICorner", instance, { CornerRadius = UDim.new(0, 10) })
	return instance
end

local function plain(className, parent, position, size, color, value)
	local button = box(className, parent, position, size, color, { Text = "" })
	label(button, value, UDim2.fromScale(0.5, 0.5), UDim2.new(1, -8, 0.8, 0))
	return button
end

local function inReach(jarType)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local z = if root then root.Position.Z else player:GetAttribute("TrackZ")
	return PetConfig.jarOpen(jarType, z)
end

local function priceText(jarType)
	return if inReach(jarType) then jarType.price .. " Coins" else "World 2 only"
end

local function buyJar(index, price)
	if revealing or not inReach(PetConfig.Jars[index]) then
		return
	end
	revealing = true
	local jarType = PetConfig.Jars[index]
	local sent, pet, reason = pcall(buy.InvokeServer, buy, index)
	if sent and pet then
		playerGui.Menus:SetAttribute("Close", os.clock())
		local shown, problem = pcall(reveal, pet, jarType)
		if not shown then
			warn("Pet reveal failed: " .. tostring(problem))
			overlay:ClearAllChildren()
			stage:ClearAllChildren()
		end
	else
		price.Text = if sent then reason else "Try again"
		Motion.pop(price)
		task.wait(1.5)
		price.Text = priceText(jarType)
		Motion.pop(price)
	end
	revealing = false
end

local function buildJars(page)
	for index, jarType in PetConfig.Jars do
		local card = box("TextButton", page, UDim2.fromOffset(2 + (index - 1) * 102, 4), UDim2.fromOffset(98, 262), rgb(58, 48, 74), { Text = "" })
		label(card, jarType.name, UDim2.new(0.5, 0, 0, 18), UDim2.fromOffset(92, 24))
		local view = viewport(card, {
			Position = UDim2.fromOffset(4, 34),
			Size = UDim2.fromOffset(90, 100),
		}, Vector3.new(0, 5, -12), Vector3.new(0, 2.1, 0))
		local best = 1
		for rarity, chance in jarType.odds do
			if chance > 0 then
				best = rarity
			end
			local info = PetConfig.Rarities[rarity]
			label(card, `{info.name} {chance}%`, UDim2.new(0.5, 0, 0, 134 + rarity * 16), UDim2.fromOffset(90, 15), info.color)
		end
		local price = label(card, priceText(jarType), UDim2.new(0.5, 0, 1, -20), UDim2.fromOffset(90, 24), rgb(255, 220, 80))
		if jarType.world == 2 then
			player:GetAttributeChangedSignal("TrackZ"):Connect(function()
				if not revealing then
					price.Text = priceText(jarType)
				end
			end)
		end
		card.Activated:Connect(function()
			buyJar(index, price)
		end)
		local ok, message = pcall(jar, view, PetConfig.Rarities[best].color, jarType.lid)
		if not ok then
			warn("Jar preview unavailable: " .. tostring(message))
		end
	end
end

local function setupShop()
	local slot = playerGui:WaitForChild("Menus"):FindFirstChild("PetsSlot", true)
	while not slot do
		task.wait(0.2)
		slot = playerGui.Menus:FindFirstChild("PetsSlot", true)
	end

	local open = make("TextButton", slot, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" })
	label(open, "Pets", UDim2.fromScale(0.5, 0.12), UDim2.fromOffset(130, 32))
	local preview = viewport(open, {
		Position = UDim2.fromOffset(10, 36),
		Size = UDim2.fromOffset(130, 84),
	}, Vector3.new(0, 5, -12), Vector3.new(0, 2.1, 0))
	label(open, "Open", UDim2.fromScale(0.5, 0.88), UDim2.fromOffset(130, 26), rgb(255, 220, 80))

	slot.Parent.ClipsDescendants = true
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

	local holder = make("Frame", panel, {
		Position = UDim2.fromOffset(6, 44),
		Size = UDim2.new(1, -12, 1, -48),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	})

	local function slide(instance, goal, direction)
		local tween = TweenService:Create(instance, TweenInfo.new(0.45, Enum.EasingStyle.Back, direction or Enum.EasingDirection.Out), { Position = goal })
		tween:Play()
		return tween
	end

	local pages = {}
	local order = { Jars = 1, Collection = 2 }
	local current = "Jars"
	local function show(name)
		if name == current then
			return
		end
		current = name
		for _, child in pages[name]:GetChildren() do
			if child:IsA("ScrollingFrame") then
				Motion.stagger(child)
			elseif child:IsA("GuiObject") then
				Motion.pop(child, 0.1)
			end
		end
		for key, page in pages do
			slide(page, UDim2.fromScale(order[key] - order[name], 0))
		end
	end
	for column, name in { "Jars", "Collection" } do
		local tab = plain("TextButton", panel, UDim2.fromOffset(column * 130 - 122, 6), UDim2.fromOffset(122, 32), rgb(84, 70, 110), name)
		tab.Activated:Connect(function()
			show(name)
		end)
		pages[name] = make("Frame", holder, {
			Position = UDim2.fromScale(column - 1, 0),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
		})
	end
	local back = plain("TextButton", panel, UDim2.new(1, -90, 0, 6), UDim2.fromOffset(82, 32), rgb(200, 84, 92), "Back")
	back.Activated:Connect(function()
		slide(panel, UDim2.fromScale(1, 0), Enum.EasingDirection.In).Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed then
				panel.Visible = false
			end
		end)
	end)
	open.Activated:Connect(function()
		show("Jars")
		if not panel.Visible then
			panel.Position = UDim2.fromScale(1, 0)
			panel.Visible = true
		end
		slide(panel, UDim2.fromScale(0, 0))
		for index, child in pages.Jars:GetChildren() do
			Motion.pop(child, 0.1 + index * 0.06)
		end
	end)

	pcall(jar, preview, PetConfig.Rarities[3].color, PetConfig.Jars[1].lid)
	buildJars(pages.Jars)
	PetCollection.build(pages.Collection)
end

task.spawn(setupShop)
task.spawn(setupInventory)

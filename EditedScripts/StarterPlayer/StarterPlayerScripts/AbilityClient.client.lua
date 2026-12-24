local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Abilities"):WaitForChild("AbilityConfig"))
local PolyArt = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("PolyArt"))
local SlimeMotion = require(ReplicatedStorage:WaitForChild("Slimes"):WaitForChild("SlimeMotion"))
local buy = ReplicatedStorage:WaitForChild("BuyAbility")
local assign = ReplicatedStorage:WaitForChild("SlotAbility")
local use = ReplicatedStorage:WaitForChild("UseAbility")

local rgb = Color3.fromRGB
local WHITE = rgb(255, 255, 255)
local CARD = rgb(58, 48, 74)
local GOLD = rgb(255, 220, 80)
local GREY = rgb(118, 118, 126)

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

local images = {}
for _, ability in Config.List do
	images[ability.id] = PolyArt.image(PolyArt.icon(ability.id, 72))
end

local function icon(parent, id, position, size)
	local view = make("ImageLabel", parent, { BackgroundTransparency = 1, Position = position, Size = size })
	if id and images[id] then
		view.ImageContent = Content.fromObject(images[id])
	end
	return view
end

local function grid(parent, position, size, cell)
	local scroll = make("ScrollingFrame", parent, {
		Position = position,
		Size = size,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.fromOffset(0, 0),
	})
	make("UIGridLayout", scroll, { CellSize = cell, CellPadding = UDim2.fromOffset(7, 7), SortOrder = Enum.SortOrder.LayoutOrder })
	make("UIPadding", scroll, { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3) })
	return scroll
end

local function clear(scroll)
	for _, child in scroll:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function changed(callback)
	player:GetAttributeChangedSignal("Abilities"):Connect(callback)
	player:GetAttributeChangedSignal("Hotbar"):Connect(callback)
	callback()
end

local function find(name)
	local found = menus:FindFirstChild(name, true)
	while not found do
		task.wait(0.2)
		found = menus:FindFirstChild(name, true)
	end
	return found
end

local function setupShop()
	local slot = find("AbilitiesSlot")
	local open = make("TextButton", slot, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" })
	label(open, "Abilities", UDim2.fromOffset(4, 8), UDim2.new(1, -8, 0, 32))
	icon(open, "Fire", UDim2.fromOffset(27, 60), UDim2.fromOffset(96, 96))
	label(open, "Open", UDim2.fromOffset(4, 182), UDim2.new(1, -8, 0, 26), GOLD)

	local panel = make("TextButton", slot.Parent, {
		Size = UDim2.fromScale(1, 1),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 5,
	})
	make("UICorner", panel, { CornerRadius = UDim.new(0, 12) })
	local function shade()
		panel.BackgroundColor3 = slot.ImageColor3:Lerp(Color3.new(0, 0, 0), 0.3)
	end
	slot:GetPropertyChangedSignal("ImageColor3"):Connect(shade)
	shade()

	label(panel, "Abilities", UDim2.fromOffset(110, 6), UDim2.new(1, -220, 0, 32))
	local back = box("TextButton", panel, UDim2.new(1, -90, 0, 6), UDim2.fromOffset(82, 32), rgb(200, 84, 92))
	label(back, "Back", UDim2.fromOffset(4, 4), UDim2.new(1, -8, 0, 24))
	local cards = grid(panel, UDim2.fromOffset(4, 44), UDim2.new(1, -8, 1, -48), UDim2.fromOffset(246, 130))

	local note = {}
	local refresh
	function refresh()
		clear(cards)
		local levels = Config.levels(player)
		for order, ability in Config.List do
			local level = levels[ability.id] or 0
			local maxed = level >= Config.MaxLevel
			local card = box("Frame", cards, UDim2.new(), UDim2.new(), CARD)
			card.LayoutOrder = order
			icon(card, ability.id, UDim2.fromOffset(6, 8), UDim2.fromOffset(56, 56))
			label(card, ability.name, UDim2.fromOffset(66, 6), UDim2.new(1, -72, 0, 24), ability.color:Lerp(WHITE, 0.3))
			label(card, if level == 0 then "Not owned" else `Level {level} / {Config.MaxLevel}`, UDim2.fromOffset(66, 30), UDim2.new(1, -72, 0, 17), GOLD)
			label(card, Config.describe(ability, math.max(level, 1)), UDim2.fromOffset(66, 49), UDim2.new(1, -72, 0, 17))
			label(card, `Cooldown {ability.cooldown[math.max(level, 1)]}s`, UDim2.fromOffset(66, 68), UDim2.new(1, -72, 0, 15), rgb(130, 210, 255))
			local color = if maxed then rgb(84, 70, 110) elseif level == 0 then rgb(78, 160, 80) else rgb(84, 140, 220)
			local button = box("TextButton", card, UDim2.new(0, 8, 1, -40), UDim2.new(1, -16, 0, 32), color)
			local action = if maxed then "Max Level" else `{if level == 0 then "Buy" else "Upgrade"}: {Config.cost(ability, level + 1)} Coins`
			label(button, note[ability.id] or action, UDim2.fromOffset(4, 5), UDim2.new(1, -8, 0, 22))
			button.Activated:Connect(function()
				if maxed or note[ability.id] then
					return
				end
				note[ability.id] = "..."
				refresh()
				local sent, bought, reason = pcall(buy.InvokeServer, buy, ability.id)
				if not sent or not bought then
					note[ability.id] = if sent then reason else "Try again"
					refresh()
					task.wait(1.5)
				end
				note[ability.id] = nil
				refresh()
			end)
		end
	end

	back.Activated:Connect(function()
		panel.Visible = false
	end)
	open.Activated:Connect(function()
		panel.Visible = true
	end)
	changed(refresh)
end

local function setupInventory()
	local page = find("AbilitiesPage")
	local scroll = grid(page, UDim2.fromOffset(6, 0), UDim2.new(1, -12, 1, 0), UDim2.fromOffset(160, 170))
	local empty = label(page, "No abilities yet. Buy one in the Shop.", UDim2.fromOffset(4, 120), UDim2.new(1, -8, 0, 26), rgb(255, 238, 208))

	changed(function()
		clear(scroll)
		local levels, slots = Config.levels(player), Config.slots(player)
		empty.Visible = next(levels) == nil
		for order, ability in Config.List do
			local level = levels[ability.id]
			if not level then
				continue
			end
			local card = box("Frame", scroll, UDim2.new(), UDim2.new(), CARD)
			card.LayoutOrder = order
			label(card, ability.name, UDim2.fromOffset(4, 4), UDim2.new(1, -8, 0, 20))
			icon(card, ability.id, UDim2.fromOffset(48, 28), UDim2.fromOffset(64, 64))
			label(card, `Level {level}`, UDim2.fromOffset(4, 96), UDim2.new(1, -8, 0, 17), GOLD)
			label(card, Config.describe(ability, level), UDim2.fromOffset(4, 114), UDim2.new(1, -8, 0, 15))
			for index = 1, Config.SlotCount do
				local equipped = slots[index] == ability.id
				local button = box("TextButton", card, UDim2.fromOffset(6 + (index - 1) * 76, 134), UDim2.fromOffset(72, 30), if equipped then rgb(84, 170, 240) else rgb(84, 70, 110))
				label(button, `Slot {index}`, UDim2.fromOffset(4, 4), UDim2.new(1, -8, 0, 22))
				button.Activated:Connect(function()
					assign:FireServer(ability.id, index)
				end)
			end
		end
	end)
end

local bar = make("Frame", menus, {
	Name = "Hotbar",
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -14),
	Size = UDim2.fromOffset(160, 74),
})
local barScale = make("UIScale", bar, {})

local function fit()
	local camera = workspace.CurrentCamera
	if camera then
		local viewport = camera.ViewportSize
		barScale.Scale = math.clamp(math.min(viewport.X / 720, viewport.Y / 620), 0.65, 1.25)
	end
end
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end
fit()

local panelImage = PolyArt.image(PolyArt.panel(74, 74, rgb(225, 225, 225), 14, 23))
local hotbar = {}

local function cast(index)
	local id = Config.slots(player)[index]
	local ability = id and Config.get(id)
	if not ability then
		return
	end
	if not Config.levels(player)[id] then
		local hint = hotbar[index].hint
		hint.Visible = true
		task.delay(1.5, function()
			hint.Visible = false
		end)
		return
	end
	use:FireServer(index)
end

for index = 1, Config.SlotCount do
	local button = make("ImageButton", bar, {
		Position = UDim2.fromOffset((index - 1) * 86, 0),
		Size = UDim2.fromOffset(74, 74),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		BackgroundTransparency = 1,
	})
	if panelImage then
		button.ImageContent = Content.fromObject(panelImage)
	else
		button.BackgroundTransparency = 0
		make("UICorner", button, { CornerRadius = UDim.new(0, 10) })
	end
	local picture = icon(button, nil, UDim2.fromOffset(10, 8), UDim2.fromOffset(54, 54))
	local cover = box("Frame", button, UDim2.fromOffset(5, 5), UDim2.new(1, -10, 1, -10), Color3.new(0, 0, 0))
	cover.BackgroundTransparency = 0.45
	local timer = label(button, "", UDim2.fromOffset(10, 20), UDim2.new(1, -20, 0, 32))
	local price = label(button, "", UDim2.fromOffset(4, 50), UDim2.new(1, -8, 0, 18), GOLD)
	local number = label(button, tostring(index), UDim2.fromOffset(6, 4), UDim2.fromOffset(16, 18), rgb(255, 238, 208))
	number.Visible = UserInputService.KeyboardEnabled
	local hint = label(button, "Buy it in the Shop (G)", UDim2.new(0.5, -90, 0, -28), UDim2.fromOffset(180, 22))
	hint.Visible = false
	hotbar[index] = { button = button, picture = picture, cover = cover, timer = timer, price = price, hint = hint }
	button.Activated:Connect(function()
		cast(index)
	end)
end

local keys = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.ButtonX] = 1,
	[Enum.KeyCode.ButtonY] = 2,
}
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and keys[input.KeyCode] then
		cast(keys[input.KeyCode])
	end
end)

local function updateHotbar(now)
	local levels, slots = Config.levels(player), Config.slots(player)
	for index, item in hotbar do
		local ability = Config.get(slots[index])
		local level = ability and levels[ability.id]
		local image = ability and images[ability.id]
		if item.shown ~= slots[index] then
			item.shown = slots[index]
			item.picture.ImageContent = if image then Content.fromObject(image) else Content.none
		end
		local tint = if ability then WHITE else GREY
		item.button.ImageColor3 = tint
		if not panelImage then
			item.button.BackgroundColor3 = tint
		end
		item.button.ImageTransparency = if ability then 0 else 0.35
		item.picture.ImageTransparency = if level then 0 else 0.55
		local left = if level then (player:GetAttribute("Cooldown_" .. ability.id) or 0) - now else 0
		item.cover.Visible = left > 0
		item.timer.Text = if left > 0 then tostring(math.ceil(left)) else ""
		item.price.Text = if ability and not level then `{ability.price} Coins` else ""
	end
end

local folder = Instance.new("Folder")
folder.Name = "AbilityEffects"
folder.Parent = workspace

local hexagon, ring, bubble

local function triangle(list, a, b, c, outward)
	if (b - a):Cross(c - a):Dot(outward) < 0 then
		b, c = c, b
	end
	table.insert(list, { a, b, c, WHITE })
end

local ok, problem = pcall(function()
	local Slimes = ReplicatedStorage:WaitForChild("Slimes")
	local meshTemplate = require(Slimes:WaitForChild("SlimeModel")).meshTemplate

	local hex = {}
	local up = Vector3.new(0, 0, 0.14)
	local function corner(k)
		local angle = k / 6 * math.pi * 2
		return Vector3.new(math.cos(angle), math.sin(angle), 0)
	end
	for k = 0, 5 do
		local a, b = corner(k), corner(k + 1)
		triangle(hex, up, a + up, b + up, Vector3.zAxis)
		triangle(hex, -up, a - up, b - up, -Vector3.zAxis)
		triangle(hex, a + up, a - up, b - up, a + b)
		triangle(hex, a + up, b - up, b + up, a + b)
	end
	hexagon = meshTemplate(hex, false)

	local wave = {}
	local rng = Random.new(5)
	local sides = 18
	local inner, crest, outer = {}, {}, {}
	for k = 0, sides - 1 do
		local angle = k / sides * math.pi * 2
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		inner[k] = out * 0.74
		crest[k] = out * 0.9 + Vector3.yAxis * (if k % 2 == 0 then rng:NextNumber(0.16, 0.22) else rng:NextNumber(0.07, 0.11))
		outer[k] = out * (if k % 2 == 0 then 1 else 0.93)
	end
	for k = 0, sides - 1 do
		local n = (k + 1) % sides
		local out = outer[k].Unit
		triangle(wave, inner[k], inner[n], crest[n], Vector3.yAxis - out)
		triangle(wave, inner[k], crest[n], crest[k], Vector3.yAxis - out)
		triangle(wave, crest[k], crest[n], outer[n], Vector3.yAxis + out)
		triangle(wave, crest[k], outer[n], outer[k], Vector3.yAxis + out)
	end
	ring = meshTemplate(wave, false)

	local ball = {}
	local top, bottom = Vector3.yAxis, -Vector3.yAxis
	local upper, lower = {}, {}
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2
		local b = a + math.pi / 5
		upper[k] = Vector3.new(math.cos(a) * 0.894, 0.447, math.sin(a) * 0.894)
		lower[k] = Vector3.new(math.cos(b) * 0.894, -0.447, math.sin(b) * 0.894)
	end
	for k = 0, 4 do
		local n = (k + 1) % 5
		for _, face in { { top, upper[k], upper[n] }, { upper[k], lower[k], upper[n] }, { upper[n], lower[k], lower[n] }, { bottom, lower[n], lower[k] } } do
			triangle(ball, face[1], face[2], face[3], face[1] + face[2] + face[3])
		end
	end
	bubble = meshTemplate(ball, false)
end)
if not ok then
	warn("Ability meshes unavailable: " .. tostring(problem))
end

local random = Random.new()
local particles = {}
local waves = {}
local bubbles = {}
local lights = {}
local emitTimer = 0
local FLAMES = { rgb(255, 232, 96), rgb(255, 166, 36), rgb(255, 104, 28), rgb(228, 54, 32) }
local LEAVES = { rgb(170, 255, 150), rgb(96, 220, 110), rgb(230, 255, 190) }
local STONES = { rgb(214, 186, 255), rgb(156, 112, 232), rgb(245, 238, 255) }

local function spark(position, velocity, size, life, color, gravity)
	if not hexagon or #particles >= 260 then
		return
	end
	local part = hexagon:Clone()
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Size = Vector3.zero
	part.CFrame = CFrame.new(position)
	part.Parent = folder
	table.insert(particles, {
		part = part,
		position = position,
		velocity = velocity,
		size = size,
		life = life,
		gravity = gravity,
		age = 0,
		roll = random:NextNumber(0, math.pi),
		spin = random:NextNumber(-5, 5),
	})
end

local function flame(position, spread, size)
	local offset = Vector3.new(random:NextNumber(-spread, spread), random:NextNumber(-spread, spread) * 0.5, random:NextNumber(-spread, spread))
	spark(position + offset, Vector3.new(offset.X, random:NextNumber(2, 5), offset.Z), size * random:NextNumber(0.7, 1.3), random:NextNumber(0.3, 0.6), FLAMES[random:NextInteger(1, #FLAMES)], -4)
end

local function burst(position, count, speed, colors, size, gravity)
	for index = 1, count do
		local angle = index / count * math.pi * 2
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		spark(position + out * 1.5, out * speed * random:NextNumber(0.7, 1.2) + Vector3.yAxis * random:NextNumber(5, 11), size * random:NextNumber(0.7, 1.3), random:NextNumber(0.5, 0.9), colors[random:NextInteger(1, #colors)], gravity)
	end
end

ReplicatedStorage:WaitForChild("AbilityEffect").OnClientEvent:Connect(function(kind, position, radius, caster)
	if kind == "Heal" then
		burst(position - Vector3.yAxis * 2, 24, 3, LEAVES, 0.55, -6)
	elseif kind == "Shockwave" then
		local ground = position - Vector3.yAxis * 2.4
		burst(ground, 28, radius * 1.3, STONES, 0.8, 30)
		if not ring then
			return
		end
		for index, delay in { 0, 0.12 } do
			local part = ring:Clone()
			part.Color = STONES[index]
			part.Material = Enum.Material.SmoothPlastic
			part.Size = Vector3.zero
			part.CFrame = CFrame.new(ground)
			part.Parent = folder
			table.insert(waves, { part = part, base = ring.Size, position = ground, radius = radius, age = -delay, turn = index * 0.35 })
		end
	end
end)

local function weaponEffects(character, now, emitting)
	local lit = (character:GetAttribute("FireUntil") or 0) > now
	local weapon = character:FindFirstChild("Weapon")
	local grip = weapon and weapon.PrimaryPart
	local light = lights[character]
	if not lit or not grip then
		if light then
			light:Destroy()
			lights[character] = nil
		end
		return
	end
	local ends = {}
	for _, child in grip:GetChildren() do
		if child:IsA("Attachment") then
			table.insert(ends, child)
		end
	end
	if #ends < 2 then
		return
	end
	if not light or light.Parent ~= grip then
		if light then
			light:Destroy()
		end
		lights[character] = make("PointLight", grip, { Color = FLAMES[2], Range = 12, Brightness = 2 })
	end
	if emitting then
		for _ = 1, 3 do
			flame(ends[1].WorldPosition:Lerp(ends[2].WorldPosition, random:NextNumber()), 0.3, 0.32)
		end
	end
end

local function shieldEffect(character, now)
	local root = character:FindFirstChild("HumanoidRootPart")
	local active = root and bubble and (character:GetAttribute("ShieldUntil") or 0) > now
	local part = bubbles[character]
	if not active then
		if part then
			part:Destroy()
			bubbles[character] = nil
		end
		return
	end
	if not part then
		part = bubble:Clone()
		part.Color = Config.get("Shield").color
		part.Material = Enum.Material.SmoothPlastic
		part.Transparency = 0.7
		part.Parent = folder
		bubbles[character] = part
	end
	part.Size = bubble.Size * (4.2 + 0.12 * math.sin(now * 5))
	part.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, now * 0.8, 0)
end

RunService.RenderStepped:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local now = workspace:GetServerTimeNow()
	updateHotbar(now)

	emitTimer += dt
	local emitting = emitTimer >= 0.05
	if emitting then
		emitTimer = 0
	end

	for _, other in Players:GetPlayers() do
		if other.Character then
			weaponEffects(other.Character, now, emitting)
			shieldEffect(other.Character, now)
		end
	end
	for character, part in bubbles do
		if not character.Parent then
			part:Destroy()
			bubbles[character] = nil
		end
	end
	for character in lights do
		if not character.Parent then
			lights[character] = nil
		end
	end

	local slimes = workspace:FindFirstChild("Slimes")
	if emitting and slimes then
		for _, slime in slimes:GetChildren() do
			if slime:GetAttribute("Burning") and not slime:GetAttribute("Dead") then
				local scale = slime:GetAttribute("Scale")
				local position = SlimeMotion.sample(slime, now)
				if (position - camera.CFrame.Position).Magnitude < 150 then
					flame(position + Vector3.yAxis * 2.4 * scale, 2 * scale, 0.45)
				end
			end
		end
	end

	for index = #particles, 1, -1 do
		local p = particles[index]
		p.age += dt
		local t = p.age / p.life
		if t >= 1 then
			p.part:Destroy()
			table.remove(particles, index)
			continue
		end
		p.velocity -= Vector3.yAxis * p.gravity * dt
		p.position += p.velocity * dt
		p.part.Size = hexagon.Size * (p.size / 2) * (1 - t * t)
		p.part.Transparency = t * t
		p.part.CFrame = CFrame.lookAt(p.position, camera.CFrame.Position) * CFrame.Angles(0, 0, p.roll + p.age * p.spin)
	end

	for index = #waves, 1, -1 do
		local w = waves[index]
		w.age += dt
		local t = math.clamp(w.age / 0.55, 0, 1)
		if t >= 1 then
			w.part:Destroy()
			table.remove(waves, index)
			continue
		end
		local reach = w.radius * (1 - (1 - t) ^ 3)
		w.part.Size = Vector3.new(w.base.X * reach, w.base.Y * w.radius * 0.6 * (1 - t), w.base.Z * reach)
		w.part.Transparency = if w.age < 0 then 1 else t * t
		w.part.CFrame = CFrame.new(w.position) * CFrame.Angles(0, w.turn + t * 0.6, 0)
	end
end)

task.spawn(setupShop)
task.spawn(setupInventory)

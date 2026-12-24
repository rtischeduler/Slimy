local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local Weapons = ReplicatedStorage:WaitForChild("Weapons")
local Config = require(Weapons:WaitForChild("WeaponConfig"))
local WeaponModel = require(Weapons:WaitForChild("WeaponModel"))
local PolyArt = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("PolyArt"))
local buy = ReplicatedStorage:WaitForChild("BuyWeapon")
local equip = ReplicatedStorage:WaitForChild("EquipWeapon")

local rgb = Color3.fromRGB
local WHITE = rgb(255, 255, 255)
local CARD = rgb(58, 48, 74)
local GOLD = rgb(255, 220, 80)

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

local function label(parent, value, y, height, color)
	local text = make("TextLabel", parent, {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 4, 0, y),
		Size = UDim2.new(1, -8, 0, height),
		FontFace = Font.new(PolyArt.Font),
		Text = value,
		TextScaled = true,
		TextColor3 = color or WHITE,
	})
	make("UIStroke", text, { Color = PolyArt.Ink, Thickness = 1.5 })
	return text
end

local function preview(parent, weapon, y, height)
	local frame = make("ViewportFrame", parent, {
		Position = UDim2.new(0, 4, 0, y),
		Size = UDim2.new(1, -8, 0, height),
		BackgroundTransparency = 1,
		Ambient = rgb(180, 180, 195),
		LightColor = WHITE,
		LightDirection = Vector3.new(-0.4, -1, -0.7),
	})
	local model = WeaponModel.build(weapon)
	model:PivotTo(CFrame.Angles(0, 0, -0.75))
	model.PrimaryPart.Size = Vector3.one * 0.05
	model.Parent = frame
	local center, size = model:GetBoundingBox()
	local reach = math.max(size.X, size.Y) * 1.7
	local camera = make("Camera", frame, {
		FieldOfView = 35,
		CFrame = CFrame.lookAt(center.Position + Vector3.new(0, 0, reach), center.Position),
	})
	frame.CurrentCamera = camera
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

local function owned()
	local set, list = {}, {}
	for _, key in string.split(player:GetAttribute("Weapons") or "", ";") do
		local weapon = Config.get(key)
		if weapon then
			set[key] = true
			table.insert(list, weapon)
		end
	end
	return set, list
end

local function stats(card, weapon, y)
	label(card, `Damage {weapon.damage}`, y, 15, rgb(255, 140, 130))
	label(card, string.format("Speed %.1f / sec", weapon.speed), y + 16, 15, rgb(130, 210, 255))
	label(card, `Reach {weapon.range}`, y + 32, 15, rgb(160, 235, 150))
end

local function setupShop()
	local slot = menus:FindFirstChild("WeaponsSlot", true)
	while not slot do
		task.wait(0.2)
		slot = menus:FindFirstChild("WeaponsSlot", true)
	end

	local open = make("TextButton", slot, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" })
	label(open, "Weapons", 8, 32)
	preview(open, Config.get("Sword:4"), 46, 130)
	label(open, "Open", 182, 26, GOLD)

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

	local title = label(panel, "Weapons", 6, 32)
	local back = box("TextButton", panel, UDim2.new(1, -90, 0, 6), UDim2.fromOffset(82, 32), rgb(200, 84, 92))
	label(back, "Back", 4, 24)
	local types = grid(panel, UDim2.fromOffset(6, 44), UDim2.new(1, -12, 1, -48), UDim2.fromOffset(160, 130))
	local variants = grid(panel, UDim2.fromOffset(6, 44), UDim2.new(1, -12, 1, -48), UDim2.fromOffset(160, 210))
	variants.Visible = false

	local expanded = nil
	local note = {}

	local function showVariants()
		clear(variants)
		local set = owned()
		for tier, material in Config.Materials do
			local weapon = Config.get(expanded.id .. ":" .. tier)
			local card = box("Frame", variants, UDim2.new(), UDim2.new(), CARD)
			card.LayoutOrder = tier
			label(card, weapon.name, 4, 20, material.glow or material.color:Lerp(WHITE, 0.4))
			preview(card, weapon, 26, 92)
			stats(card, weapon, 120)
			local equipped = player:GetAttribute("Weapon") == weapon.key
			local button = box("TextButton", card, UDim2.new(0, 8, 1, -38), UDim2.new(1, -16, 0, 32),
				if equipped then rgb(84, 170, 240) elseif set[weapon.key] then rgb(84, 70, 110) else rgb(78, 160, 80))
			local text = label(button, note[weapon.key] or (if equipped then "Equipped" elseif set[weapon.key] then "Equip" else `{weapon.price} Coins`), 5, 22)
			button.Activated:Connect(function()
				if set[weapon.key] then
					equip:FireServer(weapon.key)
					return
				end
				if note[weapon.key] then
					return
				end
				note[weapon.key] = "..."
				text.Text = "..."
				local sent, bought, reason = pcall(buy.InvokeServer, buy, weapon.key)
				if not sent or not bought then
					note[weapon.key] = if sent then reason else "Try again"
					if expanded then
						showVariants()
					end
					task.wait(1.5)
				end
				note[weapon.key] = nil
				if expanded then
					showVariants()
				end
			end)
		end
	end

	local function expand(kind)
		expanded = kind
		title.Text = if kind then kind.name else "Weapons"
		types.Visible = not kind
		variants.Visible = kind ~= nil
		if kind then
			variants.CanvasPosition = Vector2.zero
			showVariants()
		end
	end

	for order, kind in Config.Types do
		local card = box("TextButton", types, UDim2.new(), UDim2.new(), CARD)
		card.LayoutOrder = order
		label(card, kind.name, 4, 22)
		preview(card, Config.get(kind.id .. ":4"), 28, 76)
		label(card, `{#Config.Materials} variants`, 108, 17, GOLD)
		card.Activated:Connect(function()
			expand(kind)
		end)
	end

	back.Activated:Connect(function()
		if expanded then
			expand(nil)
		else
			panel.Visible = false
		end
	end)
	open.Activated:Connect(function()
		expand(nil)
		panel.Visible = true
	end)
	local function changed()
		if expanded then
			showVariants()
		end
	end
	player:GetAttributeChangedSignal("Weapons"):Connect(changed)
	player:GetAttributeChangedSignal("Weapon"):Connect(changed)
end

local function setupInventory()
	local page = menus:FindFirstChild("WeaponsPage", true)
	while not page do
		task.wait(0.2)
		page = menus:FindFirstChild("WeaponsPage", true)
	end
	local scroll = grid(page, UDim2.fromOffset(6, 0), UDim2.new(1, -12, 1, 0), UDim2.fromOffset(160, 170))
	local empty = label(page, "No weapons yet. Buy one in the Shop.", 120, 26, rgb(255, 238, 208))

	local function refresh()
		clear(scroll)
		local _, list = owned()
		empty.Visible = #list == 0
		for _, weapon in list do
			local equipped = player:GetAttribute("Weapon") == weapon.key
			local card = box("TextButton", scroll, UDim2.new(), UDim2.new(), CARD)
			card.LayoutOrder = -weapon.damage
			if equipped then
				make("UIStroke", card, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = WHITE, Thickness = 3 })
			end
			label(card, weapon.name, 4, 20)
			preview(card, weapon, 26, 70)
			stats(card, weapon, 98)
			label(card, if equipped then "Equipped" else "Equip", 148, 18, GOLD)
			card.Activated:Connect(function()
				equip:FireServer(weapon.key)
			end)
		end
	end
	player:GetAttributeChangedSignal("Weapons"):Connect(refresh)
	player:GetAttributeChangedSignal("Weapon"):Connect(refresh)
	refresh()
end

-- Weapons are held directly, so there is no hotbar.
task.spawn(function()
	while not pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Backpack, false) do
		task.wait(0.5)
	end
end)

local function swing(character)
	local model = character:FindFirstChild("Weapon")
	local grip = model and model.PrimaryPart
	local weld = grip and grip:FindFirstChild("Hold")
	local trail = grip and grip:FindFirstChildOfClass("Trail")
	local owner = Players:GetPlayerFromCharacter(character)
	local weapon = owner and Config.get(owner:GetAttribute("Weapon"))
	if not weld or not trail or not weapon then
		return
	end
	local rest = weld:GetAttribute("Rest") or weld.C0
	weld:SetAttribute("Rest", rest)
	local count = (weld:GetAttribute("Count") or 0) + 1
	weld:SetAttribute("Count", count)

	local thrust = weapon.kind.thrust
	local back = if thrust then CFrame.new(0, 0, 0.8) * rest else rest * CFrame.Angles(0, 0, 1.2)
	local forward = if thrust then CFrame.new(0, 0, -2.2) * rest else rest * CFrame.Angles(0, 0, -1.2)

	local function move(goal, time)
		local tween = TweenService:Create(weld, TweenInfo.new(time, Enum.EasingStyle.Quad), { C0 = goal })
		tween:Play()
		task.wait(time)
		return weld.Parent ~= nil and weld:GetAttribute("Count") == count
	end

	trail.Enabled = false
	if not move(back, 0.04) then
		return
	end
	trail.Enabled = true
	if not move(forward, math.min(0.4 / weapon.speed, 0.16)) then
		return
	end
	trail.Enabled = false
	move(rest, 0.06)
end

local function watch(other)
	local function added(character)
		character:GetAttributeChangedSignal("Swing"):Connect(function()
			swing(character)
		end)
	end
	other.CharacterAdded:Connect(added)
	if other.Character then
		added(other.Character)
	end
end
Players.PlayerAdded:Connect(watch)
for _, other in Players:GetPlayers() do
	watch(other)
end

task.spawn(setupShop)
task.spawn(setupInventory)

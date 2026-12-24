-- A black screen drops in on death and leaves downward once the respawn is ready.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local TIMEOUT = 15 -- never leave the screen black forever

local gui = Instance.new("ScreenGui")
gui.Name = "DeathScreen"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.DisplayOrder = 1000
gui.Enabled = false

local cover = Instance.new("Frame")
cover.BackgroundColor3 = Color3.new(0, 0, 0)
cover.BorderSizePixel = 0
cover.Size = UDim2.fromScale(1, 1)
cover.Position = UDim2.fromScale(0, -1)
cover.Active = true
cover.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

local turn = 0
local tween = nil

local function slide(y, duration, direction)
	if tween then
		tween:Cancel()
	end
	tween = TweenService:Create(cover, TweenInfo.new(duration, Enum.EasingStyle.Quart, direction), { Position = UDim2.fromScale(0, y) })
	tween:Play()
	return tween
end

local function ready(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not character:GetAttribute("Placed") or not game:IsLoaded() or player.GameplayPaused then
		return false
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	if not workspace:Raycast(root.Position, Vector3.new(0, -60, 0), params) then
		return false
	end
	if player:GetAttribute("Pet") then
		local pets = workspace:FindFirstChild("Pets")
		for _, pet in if pets then pets:GetChildren() else {} do
			-- the new pet arrives at full health, the old one is removed first
			if pet:GetAttribute("Owner") == player.UserId and not pet:GetAttribute("Dead") then
				return true
			end
		end
		return false
	end
	return true
end

local function cameIn()
	turn += 1
	if not gui.Enabled then
		cover.Position = UDim2.fromScale(0, -1)
		gui.Enabled = true
	end
	slide(0, 0.45, Enum.EasingDirection.Out)
end

local function leave(character)
	local mine = turn
	if not gui.Enabled then
		return
	end
	local deadline = os.clock() + TIMEOUT
	while turn == mine and os.clock() < deadline and not ready(character) do
		task.wait(0.1)
	end
	task.wait(0.5) -- let the camera and models settle
	if turn ~= mine then
		return
	end
	local out = slide(1, 0.55, Enum.EasingDirection.In)
	out.Completed:Wait()
	if turn == mine then
		gui.Enabled = false
	end
end

local function watch(character)
	task.spawn(leave, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid then
		humanoid.Died:Connect(cameIn)
	end
end

player.CharacterAdded:Connect(watch)
if player.Character then
	task.spawn(watch, player.Character)
end

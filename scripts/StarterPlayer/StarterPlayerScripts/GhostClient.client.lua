-- Other players appear as grey, see-through, untextured ghosts. Only on your screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PolyArt = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("PolyArt"))
local me = Players.LocalPlayer
local GREY = Color3.fromRGB(170, 172, 180)
local FADE = 0.45
local STRIP = { "Shirt", "Pants", "ShirtGraphic", "Decal", "Texture", "SurfaceAppearance", "BodyColors" }

local function ghost(item)
	if table.find(STRIP, item.ClassName) then
		item:Destroy()
		return
	end
	if item:IsA("SpecialMesh") then
		item.TextureId = ""
		item.VertexColor = Vector3.one
	elseif item:IsA("BasePart") then
		if item:IsA("MeshPart") then
			item.TextureID = ""
		elseif item:IsA("UnionOperation") then
			item.UsePartColor = true
		end
		item.Color = GREY
		item.Material = Enum.Material.SmoothPlastic
		item.Transparency = math.max(item.Transparency, FADE)
	end
end

local function nameTag(other, character)
	local head = character:FindFirstChild("Head")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not head or not humanoid then
		return
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	if head:FindFirstChild("GhostName") then
		return
	end
	local board = Instance.new("BillboardGui")
	board.Name = "GhostName"
	board.Size = UDim2.fromOffset(160, 24)
	board.StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0)
	board.MaxDistance = 100
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.FontFace = Font.new(PolyArt.Font)
	text.TextSize = 18
	text.TextColor3 = GREY
	text.TextTransparency = 0.35
	text.TextStrokeTransparency = 0.7
	text.Text = other.DisplayName
	text.Parent = board
	board.Parent = head
end

-- repeated, because appearances load in pieces and weapons change
while true do
	for _, other in Players:GetPlayers() do
		local character = other ~= me and other.Character
		if character then
			for _, item in character:GetDescendants() do
				ghost(item)
			end
			nameTag(other, character)
		end
	end
	task.wait(0.25)
end

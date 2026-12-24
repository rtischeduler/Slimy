local Lighting = game:GetService("Lighting")

local function effect(className)
	local instance = Lighting:FindFirstChildOfClass(className)
	if not instance then
		instance = Instance.new(className)
		instance.Parent = Lighting
	end
	return instance
end

Lighting.ClockTime = 14.2
Lighting.GeographicLatitude = 25
Lighting.Brightness = 2.6
Lighting.ExposureCompensation = 0.05
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.35
Lighting.Ambient = Color3.fromRGB(120, 128, 150)
Lighting.OutdoorAmbient = Color3.fromRGB(150, 165, 185)
Lighting.ColorShift_Top = Color3.fromRGB(255, 236, 190)
Lighting.ColorShift_Bottom = Color3.fromRGB(120, 180, 200)
Lighting.EnvironmentDiffuseScale = 0.45
Lighting.EnvironmentSpecularScale = 0.2
Lighting.FogColor = Color3.fromRGB(188, 222, 250)
Lighting.FogStart = 140
Lighting.FogEnd = 430

for _, child in Lighting:GetChildren() do
	if child:IsA("Atmosphere") then
		child:Destroy()
	end
end

local bloom = effect("BloomEffect")
bloom.Intensity = 0.25
bloom.Size = 20
bloom.Threshold = 1.7

local rays = effect("SunRaysEffect")
rays.Intensity = 0.05
rays.Spread = 0.6

local correction = effect("ColorCorrectionEffect")
correction.Saturation = 0.18
correction.Contrast = 0.06
correction.Brightness = 0.02
correction.TintColor = Color3.fromRGB(255, 250, 238)

local depth = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
if depth then
	depth.Enabled = false
end

game:GetService("ReplicatedStorage"):SetAttribute("LightingReady", true)

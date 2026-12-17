--!strict
local Light = game:GetService("Lighting")
local ServerStorage = game:GetService("ServerStorage")
local Approach = require(script.Parent.Approach)
local Campus = require(script.Parent.Campus)
local Landscape = require(script.Parent.Landscape)
local Arena = {}
local REVISION = 1
local rgb = Color3.fromRGB

local function effect(class: string): Instance
	local fx = Light:FindFirstChildOfClass(class)
	if fx then
		return fx
	end
	local created = Instance.new(class)
	created.Parent = Light
	return created
end

local function sunset()
	Light.ClockTime = 17.34
	Light.GeographicLatitude = 26
	Light.GlobalShadows = true
	Light.ShadowSoftness = 0.29
	Light.Brightness = 2.67
	Light.Ambient = rgb(88, 79, 106)
	Light.OutdoorAmbient = rgb(127, 129, 157)
	Light.ColorShift_Top = rgb(255, 201, 144)
	Light.EnvironmentDiffuseScale = 0.48
	Light.EnvironmentSpecularScale = 0.64
	Light.ExposureCompensation = 0.08
	local sky = effect("Sky") :: Sky
	sky.SunAngularSize = 11
	local air = effect("Atmosphere") :: Atmosphere
	air.Density = 0.29
	air.Offset = 0.1
	air.Color = rgb(235, 208, 208)
	air.Decay = rgb(154, 128, 156)
	air.Haze = 1.52
	air.Glare = 0.32
	local rays = effect("SunRaysEffect") :: SunRaysEffect
	rays.Intensity = 0.062
	rays.Spread = 0.81
	local bloom = effect("BloomEffect") :: BloomEffect
	bloom.Intensity = 0.25
	bloom.Threshold = 1.28
	bloom.Size = 26
	local focus = effect("DepthOfFieldEffect") :: DepthOfFieldEffect
	focus.Enabled = true
	focus.FocusDistance = 62
	focus.InFocusRadius = 64
	focus.FarIntensity = 0.095
	focus.NearIntensity = 0
	local grade = effect("ColorCorrectionEffect") :: ColorCorrectionEffect
	grade.Saturation = 0.105
	grade.Contrast = 0.073
	grade.TintColor = rgb(255, 244, 237)
end

function Arena.install(): Model
	sunset()
	local existing = workspace:FindFirstChild("Starfall")
	if existing then
		assert(existing:GetAttribute("BellfallArena") and existing:IsA("Model"), "Name conflict: Starfall")
		if existing:GetAttribute("BellfallArena") == REVISION then
			return existing
		end
	end
	local host = Instance.new("Model")
	host.Name = "Starfall"
	host:SetAttribute("BellfallArena", REVISION)
	Approach.build(host)
	Campus.build(host)
	Landscape.build(host)
	for _, name in { "Baseplate", "SpawnLocation" } do
		local o = workspace:FindFirstChild(name)
		if
			o
			and o:IsA("BasePart")
			and (
				o:IsA("SpawnLocation") or (
					o.Size == Vector3.new(2048, 16, 2048) and o.Position == Vector3.new(0, -8, 0)
				)
			)
		then
			local original = ServerStorage:FindFirstChild("OriginalTemplate") or Instance.new("Folder")
			original.Name = "OriginalTemplate"
			original.Parent = ServerStorage
			o.Parent = original
		end
	end
	if existing then
		existing:Destroy()
	end
	host.Parent = workspace
	return host
end

function Arena.verify()
	local root = assert(workspace:FindFirstChild("Starfall"), "Missing academy")
	assert(root:GetAttribute("BellfallArena") == REVISION, "Arena revision mismatch")
	for _, landmark in
		{
			"SunCourt",
			"StarfallHall",
			"EastDojo",
			"VermilionGate",
			"HalfMoonBridge",
			"CherryGrove",
			"MirrorPond",
			"TrainingGround",
		}
	do
		assert(root:FindFirstChild(landmark, true), landmark)
	end
end
return Arena

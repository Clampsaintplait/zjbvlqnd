--!strict
local Collection = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local Audio = require(script.Parent.AudioController)
local World = {}
local v = Vector3.new
local rng = Random.new()
local lamps: { [PointLight]: number } = {}
local fx = Instance.new("Folder")
local function lamp(item: Instance)
	if item:IsA("PointLight") then
		lamps[item] = rng:NextNumber(0, 9)
	end
end
function World.start()
	fx.Name = "Splinters"
	fx.Parent = workspace
	Collection:GetInstanceAddedSignal("Lamp"):Connect(lamp)
	Collection:GetInstanceRemovedSignal("Lamp"):Connect(function(i)
		if i:IsA("PointLight") then
			lamps[i] = nil
		end
	end)
	for _, item in Collection:GetTagged("Lamp") do
		lamp(item)
	end
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.1 then
			return
		end
		elapsed = 0
		for light, seed in lamps do
			light.Brightness = (light:GetAttribute("Glow") :: number) * (1 + 0.16 * math.noise(seed, os.clock() * 3))
		end
	end)
end

local function bit(at: CFrame, size: Vector3, color: Color3, kind: Enum.Material, life: number): Part
	local p = Instance.new("Part")
	p.Size = size
	p.Color = color
	p.CFrame = at
	p.Material = kind
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = fx
	Debris:AddItem(p, life)
	return p
end

function World.breakAt(center: Vector3, radius: number, wood: boolean)
	local camera = workspace.CurrentCamera
	if not camera or (center - camera.CFrame.Position).Magnitude > 165 then
		return
	end
	Audio.play(if wood then "Wood" else "Stone", if wood then 0.62 else 0.53, 0.66, center)
	Audio.play("Impact", 0.53, 0.64, center)
	local rich = Players.LocalPlayer:GetAttribute("Debris") ~= false
	local budget = (if rich then 108 else 34) - #fx:GetChildren()
	local count = math.min(if rich then 18 else 7, math.floor(budget / 2))
	if count <= 0 then
		return
	end
	local shade = if wood then Color3.fromRGB(133, 74, 43) else Color3.fromRGB(125, 115, 110)
	local mat = if wood then Enum.Material.Wood else Enum.Material.Slate
	local epicenter = bit(CFrame.new(center), v(0.2, 0.2, 0.2), shade, mat, 1.1)
	epicenter.Transparency = 1
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(shade:Lerp(Color3.new(1, 1, 1), 0.6), shade)
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	dust.Size = NumberSequence.new(2, math.min(radius * 1.6, 11))
	dust.Lifetime = NumberRange.new(0.35, 0.82)
	dust.Speed = NumberRange.new(9, 19)
	dust.SpreadAngle = Vector2.new(85, 85)
	dust.Rate = 0
	dust.Parent = epicenter
	dust:Emit(count)
	local floor = workspace:Raycast(center + v(0, 1.7, 0), v(0, -8, 0))
	for i = 1, count do
		local axis = CFrame.Angles(0, i / count * math.pi * 2, 0)
		local s = rng:NextNumber(0.17, 0.7)
		local cf = CFrame.new(center) * axis * CFrame.new(0, 0, rng:NextNumber(0, radius * 0.76))
		local chip = bit(cf, v(s, s * 0.63, if wood then s * 3 else s), shade, mat, 0.85)
		chip.Anchored = false
		chip.AssemblyLinearVelocity = axis.LookVector * rng:NextNumber(-32, -15)
			+ Vector3.yAxis * rng:NextNumber(15, 35)
		chip.AssemblyAngularVelocity = rng:NextUnitVector() * 18
		if i % 4 == 0 then
			chip.Material = Enum.Material.Neon
			chip.Color = Color3.fromRGB(255, 193, 99)
		end
		if i % 2 == 0 and floor and floor.Normal.Y > 0.82 then
			local length = math.min(radius, 10) * rng:NextNumber(0.44, 0.91)
			local line = bit(
				CFrame.new(floor.Position + v(0, 0.028, 0)) * axis * CFrame.new(0, 0, length * 0.55),
				v(0.21, 0.04, length),
				Color3.fromRGB(47, 39, 53),
				Enum.Material.Basalt,
				3
			)
			TweenService:Create(
				line,
				TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.9),
				{ Transparency = 1 }
			):Play()
		end
	end
end
return World

--!strict
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Rig = {}
local v = Vector3.new
local ink = Color3.fromRGB(33, 38, 59)
local sea = Color3.fromRGB(46, 97, 111)
local sun = Color3.fromRGB(235, 180, 104)
local skin = Color3.fromRGB(188, 122, 88)

local function block(parent: Instance, name: string, cf: CFrame, size: Vector3, color: Color3, solid: boolean): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.Fabric
	p.CanCollide = solid
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

function Rig.detail(
	parent: Instance,
	limb: BasePart,
	name: string,
	offset: CFrame,
	size: Vector3,
	color: Color3,
	material: Enum.Material?,
	shape: Enum.PartType?
): Part
	local p = block(parent, name, limb.CFrame * offset, size, color, false)
	p.CanQuery = false
	p.Massless = true
	p.CastShadow = false
	if material then
		p.Material = material
	end
	if shape then
		p.Shape = shape
	end
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = limb
	weld.Part1 = p
	weld.Parent = p
	return p
end

local function joint(a: BasePart, b: BasePart, name: string, origin: Vector3, anchor: Vector3)
	local m = Instance.new("Motor6D")
	m.Name = name
	m.C0 = CFrame.new(origin)
	m.C1 = CFrame.new(anchor)
	m.Part0 = a
	m.Part1 = b
	m.Parent = a
end

function Rig.create(name: string, cf: CFrame): (Model, Humanoid, Part)
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local root = block(model, "HumanoidRootPart", cf, v(2, 2, 1), ink, false)
	root.Transparency = 1
	root.RootPriority = 127
	model.PrimaryPart = root
	local torso = block(model, "Torso", cf, v(2, 2, 1), sea, true)
	local head = block(model, "Head", cf * CFrame.new(0, 1.5, 0), v(1.24, 1, 1.08), skin, true)
	head.Material = Enum.Material.SmoothPlastic
	joint(root, torso, "RootJoint", Vector3.zero, Vector3.zero)
	joint(torso, head, "Neck", v(0, 1, 0), v(0, -0.5, 0))
	local outfit = Instance.new("Model")
	outfit.Name = "Attire"
	outfit.Parent = model
	for side, sign in { Left = -1, Right = 1 } do
		local arm = block(model, side .. " Arm", cf * CFrame.new(1.5 * sign, 0, 0), v(1, 2, 1), sea, false)
		local leg = block(model, side .. " Leg", cf * CFrame.new(0.5 * sign, -2, 0), v(1, 2, 1), ink, false)
		joint(torso, arm, side .. " Shoulder", v(sign, 0.55, 0), v(-0.5 * sign, 0.55, 0))
		joint(torso, leg, side .. " Hip", v(0.5 * sign, -1, 0), v(0, 1, 0))
		Rig.detail(outfit, arm, "Cuff", CFrame.new(0, -0.56, 0), v(1.05, 0.12, 1.06), sun, Enum.Material.Metal)
		Rig.detail(outfit, arm, "Palm", CFrame.new(0, -0.85, 0), v(1.01, 0.34, 1.01), skin, Enum.Material.SmoothPlastic)
		Rig.detail(outfit, leg, "Boot", CFrame.new(0, -0.73, -0.045), v(1.015, 0.52, 1.13), Color3.fromRGB(23, 24, 37))
		Rig.detail(outfit, head, "Eye", CFrame.new(0.255 * sign, 0, -0.55), v(0.112, 0.16, 0.04), ink)
	end
	Rig.detail(outfit, torso, "Sash", CFrame.new(0, -0.72, 0), v(2.08, 0.32, 1.1), ink)
	Rig.detail(outfit, torso, "Collar", CFrame.new(0, 0.94, 0), v(1.87, 0.36, 1.23), ink)
	Rig.detail(outfit, head, "Crown", CFrame.new(0, 0.41, 0.05), v(1.39, 0.49, 1.32), ink)
	Rig.detail(outfit, head, "Knot", CFrame.new(0.22, 0.73, 0.22), v(0.76, 0.69, 0.76), ink, nil, Enum.PartType.Ball)
	Rig.detail(
		outfit,
		head,
		"Band",
		CFrame.new(0.22, 0.63, 0.22),
		v(0.13, 0.8, 0.8),
		sun,
		Enum.Material.Metal,
		Enum.PartType.Cylinder
	).CFrame = head.CFrame
		* CFrame.new(0.22, 0.63, 0.22)
		* CFrame.Angles(0, 0, math.pi / 2)
	local h = Instance.new("Humanoid")
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	h.MaxHealth = Config.Health
	h.Health = Config.Health
	h.UseJumpPower = true
	h.JumpPower = Config.Jump
	h.WalkSpeed = Config.Walk
	h.BreakJointsOnDeath = false
	h.Parent = model
	model:AddTag("Fighter")
	return model, h, root
end

return Rig

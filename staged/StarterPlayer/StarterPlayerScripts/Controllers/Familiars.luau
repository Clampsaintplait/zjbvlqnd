--!strict
local Familiars = {}

type Pose = (CFrame, number, number) -> ()
type Builder = (Model, boolean) -> Pose

-- Only the caller holds the root. Each pose closes over its moving pieces, never the root key.
local poses: { [Model]: Pose } = setmetatable({}, { __mode = "k" })

local V = Vector3.new
local at = CFrame.new
local rgb = Color3.fromRGB
local WEDGE = Enum.PartType.Wedge
local CYLINDER = Enum.PartType.Cylinder
local RAD = math.pi / 180
local INK = rgb(19, 22, 45)
local PAPER = rgb(255, 244, 209)
local WHITE = rgb(255, 253, 241)
local OCHRE = rgb(192, 112, 40)
local GOLD = rgb(255, 189, 67)
local SUN = rgb(255, 224, 98)
local SEAL = rgb(194, 42, 56)

local function f(x: number, y: number, z: number, pitch: number, yaw: number?, roll: number?): CFrame
	return CFrame.fromOrientation(pitch * RAD, (yaw or 0) * RAD, (roll or 0) * RAD) + V(x, y, z)
end

local function ease(p: number, a: number, b: number): number
	local u = math.clamp((p - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end

local function hold(p: number, a: number, b: number, c: number, d: number): number
	return ease(p, a, b) * (1 - ease(p, c, d))
end

-- Sibling pivots keep each rigid set of folds on one native PivotTo, even for chained joints.
local function joint(parent: Model, name: string): Model
	local group = Instance.new("Model")
	group.Name = name
	group.WorldPivot = CFrame.identity
	group.Parent = parent
	return group
end

local function piece(
	parent: Model,
	name: string,
	color: Color3,
	size: Vector3,
	cf: CFrame,
	shape: Enum.PartType?,
	glow: boolean?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.Color = color
	part.CFrame = cf
	part.Parent = parent
	return part
end

-- Split on the altitude to the longest edge: both wedge bases stay inside the triangle.
local function fold(parent: Model, name: string, color: Color3, a: Vector3, b: Vector3, c: Vector3, gauge: number)
	local ab, ac, bc = (b - a).Magnitude, (c - a).Magnitude, (c - b).Magnitude
	if ac > ab and ac > bc then
		b, c = c, b
	elseif bc > ab then
		a, c = c, a
	end
	local back = (b - a).Unit
	local foot = a + back * (c - a):Dot(back)
	local height = c - foot
	local up = height.Unit
	local right = up:Cross(back)
	local h = height.Magnitude
	piece(
		parent,
		name,
		color,
		V(gauge, h, (foot - a).Magnitude),
		CFrame.fromMatrix((a + c) / 2, right, up, back),
		WEDGE
	)
	piece(
		parent,
		name,
		color,
		V(gauge, h, (foot - b).Magnitude),
		CFrame.fromMatrix((b + c) / 2, -right, up, -back),
		WEDGE
	)
end

local function strip(
	parent: Model,
	name: string,
	color: Color3,
	a: Vector3,
	b: Vector3,
	width: number,
	height: number,
	shape: Enum.PartType?,
	glow: boolean?
)
	local size = V(width, height, (a - b).Magnitude + 0.04)
	piece(parent, name, color, size, CFrame.lookAt((a + b) / 2, b), shape, glow)
end

type Leg = { upper: Model, lower: Model, paw: Part, hip: Vector3, bend: number, phase: number }

local function hound(model: Model, low: boolean): Pose
	local indigo, blue, edge = rgb(30, 46, 89), rgb(47, 75, 138), rgb(97, 143, 207)
	local amber = rgb(255, 165, 41)
	local body = joint(model, "Withers")
	local head = joint(model, "Mask")
	local jaw = joint(model, "Jaw")
	local tail = joint(model, "Brush")
	local tip = joint(model, "BrushTip")
	local legs: { Leg } = {}

	piece(body, "Flank", INK, V(1.46, 1.11, 3.58), f(0, -0.06, 0.05, 4))
	piece(body, "Chest", indigo, V(1.84, 1.74, 2.94), f(0, 0.13, -0.45, 0, 180), WEDGE)
	piece(body, "Haunch", indigo, V(1.62, 1.33, 2.21), f(0, 0.12, 0.89, -6), WEDGE)
	piece(body, "Nape", blue, V(1.53, 1.39, 1.51), f(0, 0.55, -1.42, 24))
	piece(body, "Cord", SEAL, V(1.71, 1.57, 0.29), f(0, 0.67, -1.66, 24))
	local scroll = f(0, 0.98, -0.19, 10)
	piece(body, "ScrollCase", INK, V(1.03, 0.49, 2.08), scroll * at(0, -0.28, 0))
	piece(body, "Scroll", PAPER, V(0.79, 0.09, 1.82), scroll)
	piece(body, "Stamp", SEAL, V(0.45, 0.05, 0.45), scroll * f(0, 0.06, -0.07, 0, 45))
	if not low then
		piece(body, "Sun", amber, V(0.23, 0.05, 0.23), scroll * at(0, 0.095, -0.07), nil, true)
	end

	piece(head, "Brow", indigo, V(1.61, 1.19, 1.33), f(0, 0.02, -0.51, 8))
	piece(head, "Bridge", blue, V(1.32, 0.99, 1.63), f(0, 0.31, -0.99, 1), WEDGE)
	piece(head, "Muzzle", indigo, V(0.94, 0.42, 1.21), f(0, -0.3, -1.57, 3))
	piece(head, "Nose", INK, V(0.77, 0.34, 0.35), f(0, -0.19, -2.12, 6))
	piece(jaw, "Chin", INK, V(0.86, 0.24, 1.34), at(0, -0.13, -0.6))
	piece(jaw, "Gum", SEAL, V(0.74, 0.12, 1.27), at(0, 0.03, -0.61))
	piece(tail, "Brush", blue, V(1.02, 1.04, 2.73), at(0, 0.08, 1.24), WEDGE)
	if low then
		piece(tip, "Snow", WHITE, V(1.01, 1, 1.82), f(0, 0, 0.85, 0, 180), WEDGE)
	else
		local point = V(0, -0.29, 2.13)
		for s = -1, 1, 2 do
			fold(tip, "Snow", WHITE, V(-0.5, 0.5 * s, 0), V(0.5, 0.5 * s, 0), point, 0.09)
			fold(tip, "Snow", PAPER, V(0.5 * s, -0.5, 0), V(0.5 * s, 0.5, 0), point, 0.09)
		end
	end
	piece(tip, "Binding", SEAL, V(1.07, 1.1, 0.21), at(0, 0, 0.03))
	for s = -1, 1, 2 do
		piece(body, "Roll", GOLD, V(1.05, 0.23, 0.23), scroll * at(0, 0.03, s * 0.86), CYLINDER)
		local eye = f(0.55 * s, 0.08, -1.18, 0, -26 * s, 23 * s)
		piece(head, "Socket", INK, V(0.73, 0.34, 0.36), eye)
		piece(head, "Eye", amber, V(0.62, 0.14, 0.08), eye * at(0, 0, -0.2), nil, true)
		fold(head, "Ear", blue, V(0.22 * s, 0.43, -0.88), V(0.95 * s, 0.3, -0.38), V(1.1 * s, 1.91, 0.09), 0.26)
		fold(head, "Ruff", edge, V(0.49 * s, -0.56, -1.38), V(0.81 * s, 0.15, -0.76), V(1.24 * s, -0.24, 0.78), 0.19)
		if not low then
			piece(body, "InkMark", INK, V(0.36, 0.04, 0.08), scroll * at(0, 0.06, s * 0.51))
			fold(
				body,
				"Mantle",
				blue,
				V(0.16 * s, 1.01, -1.66),
				V(1.07 * s, -0.03, -1.17),
				V(0.78 * s, 0.43, 1.46),
				0.14
			)
			fold(body, "Tuft", edge, V(0.93 * s, 0.32, -1.51), V(1.13 * s, 0.03, -0.75), V(1.33 * s, 0.58, 0.25), 0.12)
			fold(
				head,
				"EarFold",
				SEAL,
				V(0.45 * s, 0.56, -0.94),
				V(0.89 * s, 0.53, -0.68),
				V(1.02 * s, 1.51, -0.34),
				0.08
			)
			piece(head, "Fang", WHITE, V(0.14, 0.24, 0.44), f(0.36 * s, -0.63, -1.82, -85), WEDGE)
			piece(head, "Ember", amber, V(0.08, 0.1, 0.58), f(0.83 * s, 0.19, -0.85, -13), nil, true)
			fold(tail, "BrushFold", indigo, V(0, -0.36, 0), V(0.54 * s, 0.51, 2.54), V(0.52 * s, -0.56, 2.5), 0.12)
		end

		for endSign = -1, 1, 2 do
			local upper = joint(model, "Thigh")
			local lower = joint(model, "Shank")
			piece(upper, "Fur", indigo, V(0.67, 1.44, 0.83), at(0, -0.42, 0))
			piece(lower, "Shin", INK, V(0.45, 1.2, 0.36), at(0, -0.52, 0))
			if not low then
				piece(upper, "Tuck", blue, V(0.76, 1.03, 1.21), f(0, -0.17, 0.07, -8), WEDGE)
				piece(lower, "Anklet", GOLD, V(0.53, 0.13, 0.4), at(0, -0.81, 0))
			end
			table.insert(legs, {
				upper = upper,
				lower = lower,
				paw = piece(model, "Paw", INK, V(0.62, 0.35, 0.9), CFrame.identity),
				hip = V(s * 0.65, 0, endSign * 1.26),
				bend = endSign,
				phase = (if s < 0 then math.pi else 0) + (if endSign > 0 then 2.3 else 0),
			})
		end
	end

	return function(cf, t, p)
		local beat = t * 17
		local u = math.clamp((p - 0.29) / 0.48, 0, 1)
		local leap = 4 * u * (1 - u)
		local crouch = hold(p, 0.14, 0.245, 0.29, 0.36) + hold(p, 0.7, 0.775, 0.8, 0.9)
		local open = hold(p, 0.355, 0.48, 0.55, 0.6)
		local snap = hold(p, 0.535, 0.6, 0.625, 0.69)
		local lift = 2.04 + 0.11 * math.sin(2 * beat) * (1 - leap) + 1.4 * leap - 0.35 * crouch
		local pitch = 11 * math.sin(2 * math.pi * u) + 3 * math.sin(beat) * (1 - leap)
		local spine = f(0, lift, 0, pitch)
		local root = cf * spine
		local skull = root * f(0, 0.76 - 0.13 * snap, -1.87 - 0.29 * snap, 3 + 5 * open - 12 * snap - pitch * 0.5)
		local brush = root * f(0, 0.24, 1.73, -22 - 8 * math.sin(beat * 0.6), 16 * math.sin(t * 6))
		body:PivotTo(root)
		head:PivotTo(skull)
		jaw:PivotTo(skull * f(0, -0.54, -0.88, -39 * open))
		tail:PivotTo(brush)
		tip:PivotTo(brush * f(0, 0.09, 2.51, 21 + 13 * math.sin(beat * 0.6 - 1), 15 * math.sin(t * 6 - 1)))

		-- Solve two equal 1.17-stud links back from the paw's planted/swing trajectory.
		for _, leg in legs do
			local angle = beat + leg.phase
			local hip = spine * leg.hip
			local swing = math.max(0, -math.cos(angle))
			local y = 0.18 + 0.77 * swing * swing * (1 - leap) + 2.04 * leap
			local dz = 0.86 * math.sin(angle) * (1 - leap) + leg.bend * 1.57 * leap
			local down = hip.Y - y
			local bend = leg.bend * math.acos(math.min(1, math.sqrt(down * down + dz * dz) / 2.34))
			local upper = cf * at(hip) * CFrame.Angles(math.atan2(-dz, down) + bend, 0, 0)
			leg.upper:PivotTo(upper)
			leg.lower:PivotTo(upper * at(0, -1.17, 0) * CFrame.Angles(-2 * bend, 0, 0))
			leg.paw.CFrame = cf * f(hip.X, y, hip.Z + dz - 0.15, -20 * swing * swing * (1 - leap) - 9 * leap)
		end
	end
end

type Wing = { arm: Model, fan: Model }

local function heron(model: Model, low: boolean): Pose
	local mist, storm, spark = rgb(192, 220, 238), rgb(50, 67, 105), rgb(156, 246, 255)
	local body = joint(model, "Keel")
	local neck = joint(model, "Neck")
	local head = joint(model, "Crown")
	local wings: { [number]: Wing } = {}
	piece(body, "Breast", PAPER, V(1.79, 1.45, 3.84), f(0, 0, 0.44, 1, 180), WEDGE)
	piece(body, "Back", WHITE, V(1.47, 1.02, 3.51), f(0, 0.09, 0.56, 7), WEDGE)
	local heart = piece(body, "StormSeal", SUN, V(0.84, 0.91, 0.84), f(0, 0.28, -0.51, 14, 45), nil, true)
	if not low then
		local light = Instance.new("PointLight")
		light.Name = "Static"
		light.Color = spark
		light.Range = 13
		light.Brightness = 3
		light.Shadows = false
		light.Parent = heart
	end
	local n0, n1, n2, n3 = V(0, 0, 0), V(0, 0.64, -0.88), V(0, 1.93, -0.71), V(0, 2.33, -1.81)
	strip(neck, "Gorget", storm, n0, n1, 0.7, 0.72)
	strip(neck, "Throat", PAPER, n1, n2, 0.52, 0.6)
	strip(neck, "Nape", WHITE, n2, n3, 0.5, 0.54)
	piece(head, "Mask", storm, V(0.81, 0.7, 1.25), at(0, 0, -0.22))
	piece(head, "Cap", SEAL, V(0.67, 0.35, 1.54), f(0, 0.38, 0.05, -7, 180), WEDGE)
	piece(head, "Beak", GOLD, V(0.44, 0.46, 2.03), f(0, -0.04, -1.76, 5), WEDGE)
	if not low then
		piece(neck, "Clasp", GOLD, V(0.64, 0.27, 0.71), f(0, 1.03, -0.83, -8))
		piece(head, "BeakEdge", SUN, V(0.27, 0.07, 1.96), f(0, -0.27, -1.76, 5), nil, true)
	end
	for s = -1, 1, 2 do
		piece(head, "Eye", spark, V(0.09, 0.16, 0.53), f(0.42 * s, 0.06, -0.58, -15), nil, true)
		strip(body, "Leg", INK, V(0.43 * s, -0.35, 0.67), V(0.67 * s, -0.87, 4.28), 0.17, 0.17)
		if not low then
			fold(body, "Bib", WHITE, V(0, -0.93, -1.83), V(0.95 * s, 0.42, -1.39), V(0, 0.48, -1.73), 0.16)
			piece(head, "Plume", WHITE, V(0.19, 0.34, 1.93), f(0.36 * s, 0.4, 0.71, 13, s * 15), WEDGE)
			piece(body, "Claw", GOLD, V(0.23, 0.2, 0.71), f(0.71 * s, -0.89, 4.51, 0, 180), WEDGE)
			fold(body, "Train", mist, V(0, 0.5, 0.64), V(0.9 * s, 0, 0.96), V(1.42 * s, 0.12, 4.14), 0.14)
		end

		local arm, fan = joint(model, "GreatWing"), joint(model, "Pinions")
		wings[s] = { arm = arm, fan = fan }
		local elbow = V(3.54 * s, 0.2, -0.62)
		local aft = V(3.54 * s, -0.08, 1.88)
		fold(arm, "LeadingFold", WHITE, n0, elbow, aft, 0.18)
		fold(arm, "TrailingFold", PAPER, n0, aft, V(0.04 * s, -0.32, 3.11), 0.16)
		strip(arm, "Arc", spark, V(0, 0, -0.07), elbow, 0.21, 0.22, nil, true)
		if not low then
			local a, b = V(1.53 * s, 0.25, 0.46), V(1.29 * s, 0.27, 1.1)
			strip(arm, "Bolt", SUN, V(0.12 * s, 0.21, 0.33), a, 0.14, 0.15, nil, true)
			strip(arm, "Bolt", SUN, a, b, 0.14, 0.15, nil, true)
			strip(arm, "Bolt", SUN, b, V(3.51 * s, 0.35, 0.07), 0.14, 0.15, nil, true)
		end
		local count = if low then 2 else 4
		local edge = V(4.29 * s, 0.41, 0)
		for i = 1, count do
			local q = i / count
			local wave = if i % 2 == 1 then -0.26 else 0.26
			local nextEdge = V(4.29 * s * math.cos(q * 1.57), 0.13 - q * 0.58 + wave, 4.03 * math.sin(q * 1.57))
			local a = (q - 1 / count) * 1.45
			local point = V(6.13 * s * math.cos(a), 1.1 - 1.63 * q, -0.18 + 5.96 * math.sin(a))
			fold(fan, "Primary", if i % 2 == 1 then PAPER else mist, n0, edge, nextEdge, 0.14)
			fold(fan, "Gilt", if i % 2 == 1 then GOLD else OCHRE, edge, nextEdge, point, 0.13)
			if i == 1 then
				strip(fan, "Arc", spark, n0, edge, 0.22, 0.2, nil, true)
				strip(fan, "Arc", SUN, edge, point, 0.17, 0.17, nil, true)
			end
			edge = nextEdge
		end
	end

	return function(cf, t, p)
		local beat = 11 * t
		local glide = hold(p, 0.18, 0.42, 0.7, 0.88)
		local tuck = hold(p, 0.21, 0.45, 0.55, 0.68)
		local strike = hold(p, 0.4, 0.65, 0.7, 0.85)
		local height = 13.7 + 2.8 * ease(p, 0, 0.21) - 9.8 * ease(p, 0.24, 0.68) + 11.15 * ease(p, 0.68, 1)
		local pitch = 6 - 40 * ease(p, 0.2, 0.5) + 56 * ease(p, 0.68, 0.866) - 10 * ease(p, 0.866, 1)
		local bank = 8 * math.sin(6 * p) * (1 - glide)
		local root = cf * f(0, height + 0.27 * math.cos(beat) * (1 - glide), 0, pitch, 0, bank)
		local throat = root * f(0, 0.13, -1.18, -8 - 75 * strike)
		body:PivotTo(root)
		neck:PivotTo(throat)
		head:PivotTo(throat * f(n3.X, n3.Y, n3.Z, 6 + 38 * strike))
		for s = -1, 1, 2 do
			local wing = wings[s]
			local sweep = 9 + 31 * tuck
			local lift = 9 + 34 * math.sin(beat) * (1 - glide) + 14 * glide
			local flex = 23 * math.sin(beat - 0.9) * (1 - glide) - 22 * tuck + 11 * strike
			local arm = root * f(s * 0.71, 0.18, -0.89, 0, -s * sweep, s * lift)
			wing.arm:PivotTo(arm)
			wing.fan:PivotTo(arm * f(s * 3.54, 0.2, -0.62, 0, -s * (6 + 19 * tuck), s * flex))
		end
	end
end

type Rabbit = { model: Model, angle: number, lane: number, spin: number }

local function swarm(model: Model, low: boolean): Pose
	local count = if low then 7 else 14
	local rose, peach, ruby = rgb(251, 137, 143), rgb(255, 179, 107), rgb(239, 47, 80)
	local rabbits: { Rabbit } = {}
	for i = 1, count do
		local rabbit = joint(model, "MoonHare")
		local spin = if i % 2 == 0 then -1 else 1
		local mask = f(0, 0.84, -0.47, 6)
		piece(rabbit, "Back", PAPER, V(1.04, 1.1, 1.5), f(0, 0.69, 0.17, 21), WEDGE)
		piece(rabbit, "Head", WHITE, V(0.94, 0.83, 0.86), mask)
		piece(rabbit, "Tail", WHITE, V(0.4, 0.38, 0.41), f(0, 0.73, 0.92, 26, 23, 45))
		for s = -1, 1, 2 do
			local ear = f(0.34 * s, 1.75, -0.29, 110 + spin * s * 7, 0, -s * 12) * CFrame.Angles(0, 0, s * math.pi / 2)
			piece(rabbit, "Ear", PAPER, V(0.19, 0.39, 1.39), ear, WEDGE)
			piece(
				rabbit,
				"Lining",
				if spin == 1 then rose else peach,
				V(0.05, 0.25, 1.13),
				ear * at(-0.1 * s, -0.04, 0.04),
				WEDGE
			)
			piece(rabbit, "Eye", ruby, V(0.12, 0.17, 0.08), mask * at(s * 0.28, 0.04, -0.43), nil, true)
		end
		table.insert(rabbits, { model = rabbit, angle = 2 * math.pi * i / count, lane = (i * 5 % 7) / 6, spin = spin })
	end

	return function(cf, t, p)
		local exit = ease(p, 0.85, 1)
		for _, hare in rabbits do
			local lane, spin = hare.lane, hare.spin
			local u = math.clamp((p - lane * 0.065) / 0.215, 0, 1)
			local burst = 1 - (1 - u) ^ 3
			local a = hare.angle + spin * (t * (1.89 + 0.43 * lane) + 1.1 * p)
			local beat = t * 10.5 + 3 * hare.angle + lane
			local radius = 0.52 + burst * (1.56 + 5.51 * lane + 0.47 * math.cos(beat * 0.47))
			local y = 0.22 + 2.1 * lane + 0.89 * (1 + math.sin(beat)) + 8 * u * (1 - u) + 2.1 * exit
			local yaw = a - spin * math.pi * (1 - 0.5 * burst)
			local rotation = CFrame.fromOrientation(0.32 * math.cos(beat) + exit * 0.44, yaw, -spin * 0.17)
			hare.model:PivotTo(cf * (rotation + V(radius * math.sin(a), y, radius * math.cos(a))))
		end
	end
end

type FrogLeg = { hand: Model, haunch: Model }

local function toad(model: Model, low: boolean): Pose
	local pine, jade, mint = rgb(17, 74, 68), rgb(26, 149, 108), rgb(121, 214, 143)
	local coral, pink = rgb(233, 56, 94), rgb(255, 163, 142)
	local back, face, jaw = joint(model, "Mantle"), joint(model, "Brow"), joint(model, "Jaw")
	local throat = joint(model, "Throat")
	local legs: { [number]: FrogLeg } = {}
	piece(back, "Belly", pine, V(4.17, 1.84, 3.7), f(0, 0.19, 0.45, 4))
	piece(back, "Cloak", jade, V(4.61, 1.58, 3.39), f(0, 0.58, 0.75, 2, 180), WEDGE)
	piece(throat, "Pouch", PAPER, V(2.24, 1.12, 1.19), CFrame.identity)
	piece(face, "Mask", jade, V(5, 0.91, 2.61), at(0, 0.54, 1.32))
	piece(face, "Brow", mint, V(4.68, 1.38, 2.46), f(0, 0.84, 1.26, -3), WEDGE)
	piece(face, "Lip", pine, V(5.08, 0.19, 2.23), at(0, 0.08, 1.02))
	piece(face, "Seal", GOLD, V(0.76, 0.76, 0.11), f(0, 0.87, -0.06, 0, 0, 45))
	piece(face, "Seed", SEAL, V(0.39, 0.39, 0.13), f(0, 0.87, -0.12, 0, 0, 45))
	piece(jaw, "Chin", mint, V(4.78, 0.43, 2.22), at(0, -0.25, -1.04))
	piece(jaw, "Palate", SEAL, V(4.76, 0.12, 2.23), at(0, 0, -1.03))
	for s = -1, 1, 2 do
		local eye = f(1.57 * s, 1.32, 0.17, 0, -12 * s, -5 * s)
		piece(face, "Hood", pine, V(1.19, 1.19, 1.17), eye * f(0, 0, 0.56, 0, 0, 45))
		piece(face, "Iris", SUN, V(0.2, 1.09, 1.09), eye * f(0, 0, -0.1, 0, 90), CYLINDER, true)
		piece(face, "Pupil", INK, V(0.85, 0.21, 0.11), eye * at(0, 0, -0.23))
		if not low then
			piece(face, "Glint", WHITE, V(0.16, 0.17, 0.08), eye * at(-0.19, 0.12, -0.29), nil, true)
			piece(face, "Nostril", pine, V(0.21, 0.095, 0.09), f(0.66 * s, 0.45, 0, 0, 0, s * 25))
			fold(face, "Crest", jade, V(1.47 * s, 1.98, 0.19), V(2.37 * s, 1.22, 0.24), V(2.33 * s, 2.31, 1.13), 0.21)
			fold(face, "Cheek", mint, V(1.9 * s, 0.07, -0.11), V(2.27 * s, 1.23, -0.03), V(3.08 * s, 0.36, 1.61), 0.19)
			local lowPoint, shoulder = V(0, -0.49, -1.02), V(1.54 * s, 0.47, -0.42)
			fold(throat, "Bellows", WHITE, lowPoint, shoulder, V(0, 0.55, -0.56), 0.13)
			fold(throat, "Bellows", PAPER, lowPoint, shoulder, V(1.38 * s, -0.29, -0.33), 0.13)
			fold(back, "Reed", mint, V(0, 1.7, -0.69), V(1.86 * s, 1, 0), V(1.93 * s, 0.62, 2.31), 0.14)
		end

		local hand, haunch = joint(model, "Hand"), joint(model, "Haunch")
		legs[s] = { hand = hand, haunch = haunch }
		local knee = f(0.71 * s, 1.24, 0.14, 2, 164 * s, 8 * s)
		piece(haunch, "Thigh", jade, V(1.97, 2.09, 2.96), knee, WEDGE)
		piece(haunch, "Heel", pine, V(1.32, 0.81, 2.86), f(1.03 * s, 0.52, 0.5, -2, 12 * s))
		piece(hand, "Wrist", jade, V(0.91, 1.61, 0.89), f(0.3 * s, 1.1, 0.54, 18, 0, s * 21))
		piece(hand, "Palm", pine, V(1.23, 0.36, 1.09), at(0.64 * s, 0.2, -0.04))
		if not low then
			fold(
				haunch,
				"Pleat",
				mint,
				knee * V(-s, 0.84, 1.39),
				knee * V(-s, -0.78, 1.39),
				knee * V(-s, -0.71, -0.81),
				0.1
			)
			piece(hand, "Bangle", GOLD, V(1.02, 0.19, 1.01), f(0.47 * s, 0.62, 0.47, 18, 0, s * 21))
		end
		for toe = -1, 1 do
			if not low or toe ~= 0 then
				piece(hand, "Toe", mint, V(0.28, 0.21, 0.96), f(0.64 * s + toe * 0.5, 0.12, -0.75, 0, -21 * toe), WEDGE)
			end
		end
	end

	local tongue = piece(model, "Tongue", coral, V(0.62, 0.24, 1), CFrame.identity)
	local stripe = if low then nil else piece(model, "Gloss", pink, V(0.12, 0.06, 1), CFrame.identity)
	local tip = joint(model, "TongueTip")
	piece(tip, "Pad", coral, V(1.1, 0.31, 1.28), CFrame.identity)
	piece(tip, "Spot", pink, V(0.5, 0.06, 0.5), f(0, 0.16, 0, 0, 45))

	return function(cf, t, p)
		local charge = hold(p, 0, 0.24, 0.3, 0.41)
		local open = hold(p, 0.255, 0.37, 0.82, 0.92)
		local reach = 19 * hold(p, 0.34, 0.54, 0.64, 0.85)
		local heave = 0.06 * math.sin(t * 9) - 0.18 * charge + 0.18 * open
		local mouth = cf * at(0, 1.6 + heave, 0)
		local hinge = mouth * at(0, 0, 2.05)
		back:PivotTo(cf * f(0, 1.55 + 0.7 * heave, 2.06, 7 * charge - 5 * open))
		face:PivotTo(hinge * f(0, 0, 0, 12 * open) * at(0, 0, -2.05))
		jaw:PivotTo(hinge * f(0, 0, 0, -12 * open))
		throat:PivotTo(cf * f(0, 0.81 + heave * 0.22, 1.02 - charge * 0.23, -1 - charge * 3))
		for s = -1, 1, 2 do
			local leg = legs[s]
			leg.haunch:PivotTo(cf * f(1.84 * s, 0, 2.8, 0, s * (7 * charge - 5 * open)))
			leg.hand:PivotTo(cf * f((1.91 + 0.16 * open) * s, 0, 0.42, 0, -s * (9 + 7 * charge)))
		end
		local length = math.max(0.1, reach)
		local shaft = mouth * at(0, 0, 0.64 - reach / 2)
		tongue.Size = V(0.62, 0.24, length)
		tongue.CFrame = shaft
		if stripe then
			stripe.Size = V(0.12, 0.06, length)
			stripe.CFrame = shaft * at(0, 0.13, 0)
		end
		tip:PivotTo(mouth * f(0, 0, 0.64 - reach, 0, 0, open * 8 * math.sin(16 * t)))
	end
end

type Pillar = { foot: Model, x: number, z: number }
local CURL = { -65, -107, -81, -23, 38, 92 }
local CAST = { -70, -42, -22, -10, -2, 0 }

local function mammoth(model: Model, low: boolean): Pose
	local violet, dusk, glaze = rgb(89, 79, 135), rgb(49, 50, 93), rgb(93, 136, 180)
	local sea, foam = rgb(30, 165, 202), rgb(128, 251, 255)
	local body, head = joint(model, "Bastion"), joint(model, "Diadem")
	local ears: { [number]: Model } = {}
	local legs: { Pillar } = {}
	local trunk: { Model } = {}
	piece(body, "Hide", dusk, V(6.98, 4.79, 7.99), at(0, -0.15, 0.69))
	piece(body, "Hump", violet, V(6.83, 2.77, 7.69), f(0, 1.35, 0.63, 0, 180), WEDGE)
	piece(body, "Saddle", SEAL, V(7.44, 1.23, 5.11), at(0, 2.09, 0.98))
	if not low then
		piece(body, "Obi", GOLD, V(0.42, 0.27, 4.95), f(0, 3.27, 0.92, 4))
		strip(body, "Tail", violet, V(0, 1.22, 4.54), V(0, -1.97, 5.32), 0.45, 0.51)
		piece(body, "Tassel", SEAL, V(0.84, 0.74, 1.49), f(0, -2.31, 5.48, -106), WEDGE)
	end
	piece(head, "Mask", violet, V(5.34, 4.73, 3.71), at(0, 0.22, -0.67))
	piece(head, "Helmet", dusk, V(5.77, 1.21, 3.77), at(0, 2.04, -0.63))
	local crest = if low then f(0, 1.63, -2.56, 0, 0, 45) else f(0, 1.63, -2.84, 13.5, 0, 45)
	piece(head, "Crest", GOLD, V(1.79, 1.79, 0.29), crest)
	piece(head, "Jewel", foam, V(0.96, 0.96, 0.18), crest * at(0, 0, -0.2), nil, true)
	for s = -1, 1, 2 do
		for endSign = -1, 1, 2 do
			local foot = joint(model, "Pillar")
			table.insert(legs, { foot = foot, x = 2.16 * s, z = 2.65 * endSign + 0.33 })
			piece(foot, "Leg", violet, V(2.24, 4.97, 2.39), at(0, 2.485, 0))
			piece(foot, "Cuff", GOLD, V(2.43, 0.58, 2.57), at(0, 1.23, 0))
			if not low then
				for toe = -1, 1, 2 do
					piece(foot, "Toe", PAPER, V(0.86, 0.77, 0.98), at(0.51 * toe, 0.39, -1.14), WEDGE)
				end
			end
		end
		local eye = f(1.81 * s, 0.39, -2.57, 0, -6 * s, s * 19)
		piece(head, "Eye", foam, V(1.19, 0.28, 0.32), eye, nil, true)
		if not low then
			piece(head, "Brow", INK, V(1.65, 0.36, 0.39), eye * at(0, 0.34, 0))
			fold(head, "HelmFold", PAPER, V(0, 3.42, -2.18), V(2.84 * s, 2.03, -2.61), V(0, 0.12, -3), 0.27)
			local peak, edge = V(0, 3.41, -1.51), V(3.8 * s, 2.71, 3.26)
			fold(body, "Armor", WHITE, peak, V(3.8 * s, 2.71, -1.51), edge, 0.19)
			fold(body, "Armor", PAPER, peak, edge, V(0, 3.08, 3.26), 0.19)
			piece(body, "Scale", glaze, V(0.34, 2.69, 2.69), f(3.61 * s, 0.87, 0.28, 45))
		end
		local ear = joint(model, "WarFan")
		ears[s] = ear
		local root, peak = V(0, -0.58, -0.28), V(2.11 * s, 3.66, 0.27)
		local corner, hem = V(5.4 * s, 1.43, 0.91), V(3.15 * s, -2.87, 0.17)
		fold(ear, "Silk", glaze, root, peak, corner, 0.32)
		fold(ear, "Silk", violet, root, corner, hem, 0.32)
		if not low then
			fold(ear, "Pleat", dusk, root, peak, V(0, 2.49, 0.78), 0.28)
			fold(ear, "Pleat", dusk, root, hem, V(0, -1.96, 0.57), 0.28)
			strip(ear, "Edging", GOLD, peak, corner, 0.29, 0.33)
			strip(ear, "Edging", GOLD, corner, hem, 0.29, 0.33)
		end
		local a, b = V(1.53 * s, -1.03, -2.1), V(2.24 * s, -1.76, -3.62)
		local c, d = V(3.16 * s, -1.46, -5.03), V(3.74 * s, 1.04, -6.27)
		strip(head, "Tusk", PAPER, a, b + (b - a) * 0.1, 1, 1.1)
		strip(head, "Tusk", WHITE, b + (b - c) * 0.08, c + (c - b) * 0.16, 0.89, 0.93)
		strip(head, "Ivory", WHITE, c + (c - d) * 0.075, d, 0.69, 0.95, WEDGE)
		if not low then
			piece(head, "Ferrule", GOLD, V(1.29, 1.39, 0.73), f(1.64 * s, -1.17, -2.48, -26, -s * 23))
		end
	end

	for i = 1, #CURL do
		local segment = joint(model, "TrunkFold")
		trunk[i] = segment
		local width = 1.7 - 0.129 * i
		piece(segment, "Hide", if i % 2 == 1 then dusk else violet, V(width, width, 1.63), at(0, 0, -0.62))
		if i == #CURL or (not low and (i == 1 or i == 4)) then
			piece(segment, "Band", GOLD, V(width + 0.13, width + 0.13, 0.28), at(0, 0, -1.1))
		end
	end
	piece(trunk[#trunk], "Spout", foam, V(0.81, 0.81, 0.17), at(0, 0, -1.45), nil, true)
	local jet = piece(model, "Current", foam, V(0.74, 0.74, 1), CFrame.identity, nil, true)
	local splash: { Part } = {}
	if not low then
		for i = 1, 2 do
			splash[i] = piece(model, "Surf", sea, V(0.4, 0.95, 1), CFrame.identity, WEDGE)
		end
	end

	return function(cf, t, p)
		local fall = math.min(1, p / 0.6)
		local height = 29 * (1 - fall * fall)
		local air = 1 - ease(p, 0.42, 0.6)
		local land = hold(p, 0.6, 0.636, 0.65, 0.745)
		local cast = hold(p, 0.64, 0.75, 0.9, 0.99)
		local floor = cf * at(0, height, 0)
		local root = floor * f(0, 6.12 - 0.94 * land, 0.22, 7 * air - 3 * land)
		local skull = root * f(0, 0.72, -3.69, -8 * air - 5 * land + 5 * cast)
		body:PivotTo(root)
		head:PivotTo(skull)
		for _, leg in legs do
			leg.foot:PivotTo(floor * f(leg.x, air * 0.64, leg.z, 0, -leg.x * 4))
		end
		local sweep = 12 + 19 * air - 15 * cast
		local flutter = 5 * math.sin(9 * t) - 12 * land
		for s = -1, 1, 2 do
			ears[s]:PivotTo(skull * f(2.34 * s, 0.28, -0.37, 0, -s * sweep, s * flutter))
		end

		-- Absolute pitches let the last fold aim along the caller's -Z even during the landing recoil.
		local cursor = cf.Rotation + (skull * V(0, -0.65, -2.49))
		for i, segment in trunk do
			local u = ease(p, 0.44 + i * 0.025, 0.605 + i * 0.02) * (1 - ease(p, 0.93, 1))
			local pitch = CURL[i] + (CAST[i] - CURL[i]) * u
			local axis = cursor * CFrame.Angles(pitch * RAD, 0, 0)
			segment:PivotTo(axis)
			cursor += axis.LookVector * 1.24
		end
		local flow = hold(p, 0.725, 0.79, 0.89, 0.93)
		local length = math.max(0.1, 19 * flow)
		local stream = cursor * f(0, 0, -length / 2, 0, 0, t * 290)
		jet.Transparency = if flow == 0 then 1 else 0.13
		jet.Size = V(0.84, 0.84, length)
		jet.CFrame = stream
		for i, surf in splash do
			surf.Transparency = if flow == 0 then 1 else 0.24
			surf.Size = V(0.42, 1.13, length)
			local side = 2 * i - 3
			surf.CFrame = stream * f(side * 0.45, 0, 0, 0, -side * 2 * flow, 180 * i)
		end
	end
end

local builders: { [string]: Builder } = { Hound = hound, Heron = heron, Swarm = swarm, Toad = toad, Mammoth = mammoth }

function Familiars.create(kind: string, parent: Instance, low: boolean): Model
	local build = assert(builders[kind], "Unknown familiar: " .. kind)
	local model = Instance.new("Model")
	model.Name = kind
	local pose = build(model, low)
	poses[model] = pose
	pose(CFrame.identity, 0, 0)
	model.Parent = parent
	return model
end

function Familiars.pose(model: Model, cf: CFrame, t: number, progress: number)
	local pose = poses[model]
	if pose then
		pose(cf, t, math.clamp(progress, 0, 1))
	end
end

return Familiars

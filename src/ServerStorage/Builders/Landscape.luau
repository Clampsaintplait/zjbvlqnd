--!strict

local Kit = require(script.Parent.Kit)

local Landscape = {}
local v, cf, turn = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local mat, shape = Enum.Material, Enum.PartType
local part = Kit.part
local UP = Vector3.yAxis
local TAU = 2 * math.pi
local WATER_Y = -0.32
local BRIDGE_X = -94
local LACQUER = rgb(159, 54, 42)
local CINNABAR = rgb(201, 72, 47)
local IRON = rgb(54, 49, 56)
local BRASS = rgb(204, 149, 78)

local function radial(angle: number): Vector3
	return v(math.cos(angle), 0, math.sin(angle))
end

-- Ball parts stay round at their smallest diameter. Use the built-in sphere for asymmetric foliage and fish.
local function oval(
	parent: Instance,
	name: string,
	size: Vector3,
	pose: CFrame,
	color: Color3,
	material: Enum.Material
): Part
	local body = part(parent, name, size, pose, color, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = body
	body.CastShadow = size.Y > 1 and size.X > 1
	return body
end

local function rod(
	parent: Instance,
	name: string,
	a: Vector3,
	b: Vector3,
	width: number,
	color: Color3,
	material: Enum.Material,
	solid: boolean?
)
	local delta = b - a
	local up = if math.abs(delta.Y) > delta.Magnitude * 0.98 then Vector3.zAxis else UP
	local pose = CFrame.lookAt((a + b) / 2, b, up) * turn(0, math.pi / 2, 0)
	local shaft =
		part(parent, name, v(delta.Magnitude, width, width), pose, color, material, solid, false, shape.Cylinder)
	shaft.CastShadow = width > 0.65
end

local function outcrop(parent: Instance, base: CFrame, s: number)
	part(
		parent,
		"Slate",
		v(2.8, 2.4, 3.1) * s,
		base * turn(0.16, -0.1, -0.24),
		rgb(87, 95, 108),
		mat.Slate,
		false,
		false,
		shape.Wedge
	)
	part(
		parent,
		"Basalt",
		v(2.3, 2.8, 2.3) * s,
		base * cf(s, 0, 0) * turn(-0.27, 1.9, 0.12),
		rgb(64, 77, 86),
		mat.Basalt,
		false,
		false,
		shape.CornerWedge
	)
	oval(
		parent,
		"Moss",
		v(2.74, 1.16, 2.28) * s,
		base * cf(-0.57 * s, 0.06 * s, -0.57 * s),
		rgb(81, 113, 80),
		mat.Grass
	)
end

local function fronds(parent: Instance, stem: CFrame, length: number, pitch: number, tint: Color3)
	for i = -1, 1 do
		local pose = stem * turn(0, i * 1.93, pitch + i * 0.36) * cf(0, length * 0.43, 0)
		oval(
			parent,
			"Leaf",
			v(length * 0.18, length, 0.14),
			pose,
			tint:Lerp(rgb(171, 177, 91), 0.15 * (1 + i)),
			mat.LeafyGrass
		)
	end
end

local function bamboo(parent: Instance, rng: Random, point: Vector3)
	local stand = Kit.model(parent, "Bamboo")
	outcrop(stand, cf(point) * turn(0, point.Z, 0), 1.35)
	for i = 1, 4 do
		local direction = radial(i * 2.4)
		local root = point + direction * rng:NextNumber(0.75, 2.2) - UP * 0.7
		local stalk = UP * rng:NextNumber(10.5, 21.5) + direction * rng:NextNumber(1, 3.7)
		local width = rng:NextNumber(0.38, 0.63)
		local tint = rgb(58, 96, 74):Lerp(rgb(132, 155, 79), rng:NextNumber())
		rod(stand, "Culm", root, root + stalk, width, tint, mat.Wood)
		for node = 1, 3 do
			local joint = root + stalk * (node * 0.25)
			rod(stand, "Node", joint - UP * 0.09, joint + UP * 0.09, width * 1.22, rgb(46, 76, 60), mat.Wood)
		end
		local spray = root + stalk * 0.91 + direction * 2.1
		rod(stand, "Shoot", root + stalk * 0.75, spray, 0.16, tint, mat.Wood)
		fronds(stand, cf(spray) * turn(0, -i * 2.4, 0), 3.1, 1.71, tint)
		if i % 2 == 0 then
			fronds(stand, cf(root + stalk), 2.46, 1.07, tint)
		end
	end
end

local function petals(canopy: Part, scale: number)
	local fall = Instance.new("ParticleEmitter")
	fall.Name = "Windfall"
	fall.TextureContent = Content.fromUri("rbxasset://textures/particles/sparkles_main.dds")
	fall.EmissionDirection = Enum.NormalId.Bottom
	fall.SpreadAngle = Vector2.new(34, 30)
	fall.Color = ColorSequence.new(rgb(255, 211, 210), rgb(247, 133, 165))
	fall.LightEmission = 0.18
	fall.LightInfluence = 0.36
	fall.Rate = 3
	fall.Speed = NumberRange.new(2.35 * scale, 3.25 * scale)
	fall.Acceleration = v(0.54, -0.44 * scale, 0.14)
	fall.Lifetime = NumberRange.new(4.8, 6.5)
	fall.Rotation = NumberRange.new(-180, 180)
	fall.RotSpeed = NumberRange.new(-115, 115)
	fall.Size = NumberSequence.new(0.56, 0.36)
	fall.Squash = NumberSequence.new(0.32, 0.64)
	fall.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.12, 0.09),
		NumberSequenceKeypoint.new(0.76, 0.18),
		NumberSequenceKeypoint.new(1, 1),
	})
	fall.Parent = canopy
end

local function sakura(parent: Instance, rng: Random, origin: CFrame, scale: number)
	local tree = Kit.model(parent, "Sakura")
	local bark = rgb(71, 47, 56):Lerp(rgb(104, 62, 57), rng:NextNumber())
	local rose = rgb(220, 111, 148):Lerp(rgb(247, 157, 166), rng:NextNumber())
	local blush = rose:Lerp(rgb(255, 225, 211), 0.62)
	local shadow = rose:Lerp(rgb(126, 53, 93), 0.48)
	local function limb(a: Vector3, b: Vector3, width: number, solid: boolean?)
		local overlap = (b - a).Unit * width * 0.17
		rod(
			tree,
			"Bough",
			origin * ((a - overlap) * scale),
			origin * ((b + overlap) * scale),
			width * scale,
			bark,
			mat.Wood,
			solid
		)
	end
	local function cloud(center: Vector3, angle: number): Part
		local cluster = origin * cf(center * scale) * turn(0, -angle, 0)
		local function tuft(offset: Vector3, size: Vector3, color: Color3): Part
			local pose = cluster
				* cf(offset * scale)
				* turn(rng:NextNumber(-0.23, 0.23), rng:NextNumber(-0.55, 0.55), rng:NextNumber(-0.2, 0.2))
			return oval(tree, "Blossoms", size * (scale * rng:NextNumber(0.9, 1.11)), pose, color, mat.Fabric)
		end
		local shade = tuft(v(-1.1, 0, 0), v(11.7, 4.6, 9.6), shadow)
		tuft(v(-2.5, 0.2, 3.4), v(7.4, 4.16, 7.75), rose)
		tuft(v(2.5, 0.21, -1.8), v(6.55, 3.85, 6.1), rose)
		tuft(v(2.1, -0.49, 2.8), v(4.7, 2.8, 4.35), rose:Lerp(shadow, 0.43))
		tuft(v(-0.7, 1.54, -0.7), v(10.1, 4.32, 8.46), rose:Lerp(blush, 0.36))
		tuft(v(-2.15, 2.74, 1.88), v(6.9, 3.58, 5.78), blush)
		return shade
	end

	local spine = {
		v(0, -0.6, 0),
		v(-0.86, 3.84, 0.38),
		v(0.31, 7.4, 0.16),
		v(1.7, 10.8, -0.58),
		v(0.6, 14.4, 0.4),
		v(1.34, 18.75, -0.3),
	}
	for i, width in { 2.86, 2.41, 1.86, 1.21, 0.73 } do
		limb(spine[i], spine[i + 1], width, i < 3)
	end
	for i = 1, 4 do
		local foot = radial(i * 1.57 + rng:NextNumber(-0.3, 0.3))
		limb(v(-0.28, 1.05, 0), foot * rng:NextNumber(2.8, 4.6) - UP * 0.24, 1.12)
		local spot = foot * rng:NextNumber(3.8, 6.8) * scale
		oval(tree, "Windrow", v(0.73, 0.083, 0.32), origin * cf(spot + UP * 0.024) * turn(0, i, 0), blush, mat.Fabric)
	end
	for i = 1, 5 do
		local angle = i * 2.4 + rng:NextNumber(-0.32, 0.32)
		local direction, tangent = radial(angle), radial(angle + math.pi / 2)
		local joint = spine[3 + (i - 1) // 2]
		local tip = direction * (rng:NextNumber(9.6, 11.6) - 0.79 * i) + UP * (10.86 + 1.45 * i)
		local elbow = joint:Lerp(tip, 0.48) + tangent * 1.28 - UP * 0.91
		limb(joint, elbow, 1.27 - 0.095 * i)
		limb(elbow, tip, 0.69)
		limb(elbow, tip + tangent * 3.6 - direction * 2.3, 0.44)
		cloud(tip, angle)
	end
	petals(cloud(spine[6], 0), scale)
	outcrop(tree, origin * cf(-2.26 * scale, 0, -0.51), scale)
end

local function koi(parent: Instance, x: number, z: number, heading: number, scale: number, coat: Color3, patch: Color3)
	local fish = Kit.model(parent, "Koi")
	local pose = cf(x, WATER_Y - 0.44 * scale, z) * turn(0, heading, 0)
	local function detail(name: string, offset: Vector3, size: Vector3, tint: Color3, yaw: number)
		oval(fish, name, size * scale, pose * cf(offset * scale) * turn(0, yaw, 0), tint, mat.SmoothPlastic)
	end
	detail("Body", Vector3.zero, v(1.06, 0.65, 2.94), coat, 0)
	detail("Crown", v(0, 0.23, 0.65), v(0.73, 0.23, 0.99), patch, 0.27)
	detail("Saddle", v(0.07, 0.24, -0.49), v(0.86, 0.24, 0.78), patch, -0.37)
	for _, side in { -1, 1 } do
		detail("Tail", v(0.21 * side, 0, -1.69), v(0.46, 0.14, 1.28), coat, -0.43 * side)
		detail("Fin", v(0.63 * side, -0.08, 0.17), v(0.88, 0.11, 0.43), coat, 0.53 * side)
		detail("Eye", v(0.3 * side, 0.14, 0.9), v(0.15, 0.14, 0.15), IRON, 0)
	end
end

local function lilies(parent: Instance, x: number, z: number, flower: boolean)
	local pose = cf(x, WATER_Y + 0.03, z) * turn(0, x + z, 0)
	for j = 0, 2 do
		local place = pose * turn(0, j * 2.5, 0) * cf(if j == 0 then 0 else 2, -0.012 * j, 0)
		oval(
			parent,
			"LilyPad",
			v(2.72 - j * 0.47, 0.12, 2.12 - j * 0.35),
			place,
			rgb(60 + 12 * j, 113 + 9 * j, 86),
			mat.Grass
		)
	end
	if flower then
		for i = 1, 6 do
			local posePetal = pose * turn(0, i * TAU / 6, 0) * cf(0.42, 0.28, 0) * turn(0, 0, 0.51)
			oval(parent, "Lotus", v(1, 0.29, 0.54), posePetal, rgb(255, 192 + 4 * i, 208), mat.Fabric)
		end
		oval(parent, "Stamens", v(0.56, 0.52, 0.56), pose * cf(0, 0.31, 0), rgb(253, 182, 77), mat.Neon)
	end
end

local function pond(parent: Instance)
	local pool = Kit.model(parent, "MirrorPond")
	local rng = Random.new(411)
	part(pool, "Riverbed", v(56, 0.2, 64), cf(-98, -3.89, 0), rgb(35, 76, 80), mat.Pebble)
	local water = part(pool, "StillWater", v(56, 0.16, 64), cf(-98, WATER_Y - 0.08, 0), rgb(58, 126, 135), mat.Glass)
	water.Transparency = 0.39
	water.Reflectance = 0.19
	water.CastShadow = false

	-- Chords set just below the surrounding floor close the square cutout behind the scalloped banks.
	for i = 0, 3 do
		local angle = (i + 0.5) * TAU / 4
		local ledge = cf(v(-98, -2.03, 0) + radial(angle) * 36) * turn(0, -angle, 0)
		part(pool, "ShoreShelf", v(16.5, 3.92, 38), ledge, rgb(74, 98, 76), mat.Grass, true)
	end
	for i = 0, 31 do
		local angle = i * TAU / 32
		local x, z = -98 + 27.85 * math.cos(angle), 31.65 * math.sin(angle)
		local landing = math.abs(x - BRIDGE_X) < 8.7
		local bank = cf(x, if landing then -1.6 else -0.75, z) * turn(0, -angle, 0)
		local moss = rgb(61, 93, 72):Lerp(rgb(116, 133, 78), rng:NextNumber())
		oval(pool, "ReedBank", v(rng:NextNumber(9.8, 12), 2.92, 11.3), bank, moss, mat.Grass)
		if not landing then
			if i % 2 == 0 then
				outcrop(pool, bank * cf(-1.92, 0.95, 0) * turn(0, i, 0), rng:NextNumber(1, 1.76))
			else
				fronds(pool, bank * cf(-3.65, 0.68, 0), rng:NextNumber(1.76, 3.21), 0.52, moss)
			end
		end
	end

	local pearl, flame, gold = rgb(255, 238, 200), rgb(231, 74, 35), rgb(250, 166, 52)
	koi(pool, -84, -10, 0.57, 1.17, pearl, flame)
	koi(pool, -82, -6, 0.82, 0.87, gold, pearl)
	koi(pool, -79, 4, -0.71, 1.13, flame, pearl)
	koi(pool, -86, 14, -2.7, 1.25, pearl, IRON)
	koi(pool, -107, 12, -0.51, 0.86, gold, flame)
	koi(pool, -111, 8, -0.91, 1.22, pearl, flame)
	koi(pool, -115, -4, 2.84, 1.06, flame, IRON)
	koi(pool, -107, -15, 2.17, 1.18, pearl, gold)
	lilies(pool, -84, -18, true)
	lilies(pool, -77.5, -3, false)
	lilies(pool, -82, 11, true)
	lilies(pool, -109, 19, true)
	lilies(pool, -117, 4, false)
	lilies(pool, -114, -11, true)
	for _, patch in { v(-102, 0, -19), v(-87, 0, 19), v(-111, 0, -2), v(-83, 0, 3), v(-102, 0, 20), v(-87, 0, -21) } do
		local hue = if math.abs(patch.Z) > 14 then rgb(255, 184, 106) else rgb(163, 222, 217)
		for j = 1, 4 do
			local line = patch + v(rng:NextNumber(-0.87, 0.87), WATER_Y + 0.032, j * 0.6 - 1.5)
			local sheen = oval(pool, "Reflection", v(rng:NextNumber(0.8, 3.15), 0.05, 0.15), cf(line), hue, mat.Neon)
			sheen.Transparency = 0.36 + j * 0.09
		end
	end
end

local function bridge(parent: Instance)
	local crossing = Kit.model(parent, "HalfMoonBridge")
	local function crown(z: number): number
		return 0.04 + 6.72 * (1 - (z / 35) ^ 2)
	end
	local function span(a: number, b: number): (CFrame, number)
		local rise = crown(b) - crown(a)
		local center = cf(BRIDGE_X, (crown(b) + crown(a)) / 2, (a + b) / 2)
		return center * turn(-math.atan2(rise, b - a), 0, 0), math.sqrt((b - a) ^ 2 + rise ^ 2)
	end
	local timber = { rgb(153, 87, 56), rgb(165, 95, 61), rgb(141, 79, 53), rgb(159, 88, 55) }
	-- Each chord is the *top* of its plank, so consecutive walkable surfaces share endpoints.
	for i = 0, 29 do
		local pose, length = span(-35 + 70 * i / 30, -35 + 70 * (i + 1) / 30)
		part(
			crossing,
			"Deck",
			v(10.65, 0.44, length + 0.015),
			pose * cf(0, -0.22, 0),
			timber[i % 4 + 1],
			mat.WoodPlanks,
			true,
			true
		)
	end
	for _, side in { -1, 1 } do
		local x = 5.08 * side
		for i = -5, 4 do
			local pose, length = span(i * 7, (i + 1) * 7)
			local line = pose * cf(x, 0, 0)
			part(crossing, "Arch", v(0.95, 1.06, length + 0.19), line * cf(0, -0.49, 0), LACQUER, mat.Wood)
			part(crossing, "EbonTrim", v(0.99, 0.24, length + 0.16), line * cf(0, -1.07, 0), IRON, mat.Wood)
			part(crossing, "Handrail", v(0.55, 0.45, length), line + UP * 2.87, CINNABAR, mat.Wood, true, true)
			part(crossing, "Sill", v(0.29, 0.28, length), line + UP * 0.97, LACQUER, mat.Wood, true, true)
			part(crossing, "Spindle", v(0.23, 2.87, 0.24), cf(line.Position + UP * 1.42), CINNABAR, mat.Wood)
		end
		for i = -5, 5 do
			local z = i * 7
			local post = cf(BRIDGE_X + x, crown(z), z)
			part(crossing, "Newel", v(0.68, 4.35, 0.68), post * cf(0, 1.1, 0), CINNABAR, mat.Wood)
			part(crossing, "Collar", v(0.88, 0.24, 0.88), post * cf(0, 3.25, 0), IRON, mat.Metal)
			local finial = 3.56
			if math.abs(i) == 3 then
				local light =
					part(crossing, "PaperLantern", v(1, 1.36, 1), post * cf(0, 4, 0), rgb(255, 182, 89), mat.Neon)
				Kit.light(light, rgb(255, 182, 111), 13, 0.84)
				for corner = 0, 3 do
					local rib = post * turn(0, corner * TAU / 4, 0) * cf(0.48, 4, 0.48)
					part(crossing, "Rib", v(0.088, 1.36, 0.088), rib, IRON, mat.Metal)
				end
				part(crossing, "Hood", v(1.45, 0.19, 1.45), post * cf(0, 4.74, 0), IRON, mat.Metal)
				finial = 5.01
				local foot = v(BRIDGE_X + x, -3.96, z)
				local top = post.Position - UP * 0.92
				rod(crossing, "Pier", foot, top, 1.2, rgb(88, 48, 42), mat.Wood)
				rod(crossing, "Plinth", foot, v(foot.X, 0.16, z), 1.71, rgb(66, 77, 91), mat.Rock)
				for _, direction in { -1, 1 } do
					local nextZ = z + direction * 5.2
					local brace = v(top.X, crown(nextZ) - 0.9, nextZ)
					Kit.beam(crossing, "Brace", top - UP * 2.85, brace, 0.49, 0.49, LACQUER, mat.Wood)
				end
			end
			part(
				crossing,
				"GiltFinial",
				v(0.56, 0.56, 0.56),
				post * cf(0, finial, 0),
				BRASS,
				mat.Metal,
				false,
				false,
				shape.Ball
			)
		end
	end
end

local function cedar(parent: Instance, rng: Random, pose: CFrame)
	local height = rng:NextNumber(27, 56)
	local width = height * rng:NextNumber(0.34, 0.5)
	local leaf = rgb(37, 68, 66):Lerp(rgb(58, 94, 86), rng:NextNumber())
	rod(parent, "Cedar", pose.Position, pose * v(0, height * 0.55, 0), height * 0.045, rgb(61, 51, 57), mat.Wood)
	for _, side in { -1, 1 } do
		local skirt = pose * cf(0, height * 0.45, width * side * 0.25) * turn(0, if side == 1 then math.pi else 0, 0)
		local bough = part(
			parent,
			"Needles",
			v(width * 0.56, height * 0.49, width / 2),
			skirt,
			leaf,
			mat.Grass,
			false,
			false,
			shape.Wedge
		)
		bough.CastShadow = false
	end
	local span = width * 0.36
	for quarter = 0, 3 do
		local crown = pose * turn(0, quarter * TAU / 4, 0) * cf(-span / 2, height * 0.71, span / 2)
		local tint = leaf:Lerp(rgb(95, 130, 112), 0.13 + 0.06 * quarter)
		local tip = part(
			parent,
			"Crown",
			v(span, height * 0.58, span),
			crown,
			tint,
			mat.LeafyGrass,
			false,
			false,
			shape.CornerWedge
		)
		tip.CastShadow = false
	end
end

local function horizon(parent: Instance)
	local ridge = Kit.model(parent, "DistantPeaks")
	local cliffs = Kit.model(parent, "Foothills")
	local forest = Kit.model(parent, "CedarForest")
	local rng = Random.new(1702)
	for i = 1, 18 do
		local angle = i * TAU / 18 + rng:NextNumber(-0.061, 0.061)
		local capped = i % 3 == 1
		local height = rng:NextNumber(82, 124) + (if capped then 41 else 0)
		local point = radial(angle) * rng:NextNumber(276, 314) + UP * height
		local summit = cf(point) * turn(0, -angle, 0) * turn(0, rng:NextNumber(-0.2, 0.2), -0.24)
		local depth = rng:NextNumber(47, 72)
		for _, side in { -1, 1 } do
			local run = rng:NextNumber(103, 172)
			local yaw = if side == 1 then math.pi else 0
			local size = v(depth, height + 73, run)
			local peak = summit * cf(0, -size.Y / 2, side * run / 2) * turn(0, yaw, 0)
			local color = if side == 1 then rgb(121, 119, 153) else rgb(102, 109, 142)
			local flank = part(ridge, "Flank", size, peak, color, mat.Rock, false, false, shape.Wedge)
			flank.CastShadow = false
			if capped then
				local cap = v(depth + 0.5, size.Y * 0.18, run * 0.18)
				local pose = summit * cf(0, 0.24 - cap.Y / 2, side * cap.Z / 2) * turn(0, yaw, 0)
				local snow =
					part(ridge, "Alpenglow", cap, pose, rgb(207, 185, 195), mat.Snow, false, false, shape.Wedge)
				snow.CastShadow = false
			end
		end
	end
	for i = 1, 30 do
		local angle = i * TAU / 30 + rng:NextNumber(-0.033, 0.033)
		local ray = radial(angle)
		local edge = cf(ray * rng:NextNumber(190, 201) - UP * 7) * turn(0, math.pi / 2 - angle, 0)
		local rock = rgb(60, 76, 94):Lerp(rgb(100, 98, 124), rng:NextNumber())
		local size = v(rng:NextNumber(67, 95), rng:NextNumber(85, 145), 64)
		local pose = edge * turn(0.09, rng:NextNumber(-0.2, 0.2), rng:NextNumber(-0.27, 0.27))
		local bluff = part(cliffs, "Bluff", size, pose, rock, mat.Slate, false, false, shape.Wedge)
		bluff.CastShadow = false
		local spur = edge * cf(-13, -6, -12) * turn(-0.16, 3.33, 0.21)
		local crag = part(
			cliffs,
			"Spur",
			v(52, rng:NextNumber(56, 107), 44),
			spur,
			rgb(49, 67, 79),
			mat.Basalt,
			false,
			false,
			shape.CornerWedge
		)
		crag.CastShadow = false
		local ground = ray * 164
		local foot = cf(ground - UP * (if ground.Z > 60 then 18 else 2)) * turn(0, -angle, 0)
		local moss = oval(cliffs, "Talus", v(37, rng:NextNumber(13, 29), 66), foot, rgb(56, 79, 70), mat.Grass)
		moss.CastShadow = false
	end
	for i = 1, 60 do
		local angle = (i + rng:NextNumber(-0.38, 0.38)) * TAU / 60
		local point = radial(angle) * rng:NextNumber(150, 173)
		local base = cf(point - UP * (if point.Z > 60 then 18 else 2))
		cedar(forest, rng, base * turn(0, -angle + rng:NextNumber(-0.17, 0.17), rng:NextNumber(-0.032, 0.032)))
	end
end

function Landscape.build(parent: Instance)
	local world = Kit.model(parent, "Landscape")
	local grove = Kit.model(world, "CherryGrove")
	local rng = Random.new(9674)
	local function tree(x: number, z: number, angle: number, scale: number)
		local pose = cf(x, if z > 60 then -16 else 0, z) * turn(0, angle, 0)
		sakura(grove, rng, pose, scale)
	end
	tree(-47, 49, -2.6, 1.09)
	tree(47, 49, -0.39, 0.99)
	tree(-59, -44, 2.8, 1.02)
	tree(59, -44, 0.48, 0.91)
	tree(-80, 41, 1.57, 0.98)
	tree(-107, -42, -1.39, 1.09)
	tree(-130, 8, -0.08, 1.24)
	tree(107, 51, -0.7, 1.05)
	tree(-38, 80, 0.14, 1.14)
	tree(41, 87, 2.72, 1.22)
	tree(-49, 119, -0.6, 1)
	for _, point in { v(-130, 0, -12), v(-119, 0, 41), v(-68, 0, -72), v(79, 0, -57), v(124, 0, 24), v(52, -16, 104) } do
		bamboo(world, rng, point)
	end
	pond(world)
	bridge(world)
	horizon(world)
end

return Landscape

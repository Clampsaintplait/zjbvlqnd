--!strict
local Sanctums = {}

local v, cf, turn = Vector3.new, CFrame.new, CFrame.Angles
local hex, mat, shape = Color3.fromHex, Enum.Material, Enum.PartType
local TAU, UP = 2 * math.pi, Vector3.yAxis
local UPRIGHT, FRONT = turn(0, 0, math.pi / 2), turn(0, math.pi / 2, 0)
local SIDES = { -1, 1 }
local GOLD, DARK, IVORY = hex("E6A94D"), hex("21192C"), hex("FFF1CE")
local RED, WINE, FLAME = hex("C71D34"), hex("75162C"), hex("FF492D")
local FOAM, LILAC, NIGHT = hex("68F7EF"), hex("AE90FF"), hex("090B20")
local INK, JADE = hex("07101C"), hex("3FCAB1")
local GLOW, METAL = mat.Neon, mat.Metal

type Motion = (elapsed: number) -> ()
type Stage = {
	model: Model,
	origin: CFrame,
	scale: number,
	low: boolean,
	moves: { Motion },
}
local active: { [Model]: Motion } = {}

-- All silhouettes are drawn in a 40-stud radius, with +Z towards the audience.
local function place(s: Stage, at: CFrame): CFrame
	return s.origin * (at.Rotation + at.Position * s.scale)
end

local function group(s: Stage, name: string, at: CFrame): Stage
	local model = Instance.new("Model")
	local origin = place(s, at)
	model.Name = name
	model.WorldPivot = origin
	model.Parent = s.model
	return { model = model, origin = origin, scale = s.scale, low = s.low, moves = s.moves }
end

local function part(
	s: Stage,
	name: string,
	at: CFrame,
	size: Vector3,
	tint: Color3,
	material: Enum.Material?,
	kind: Enum.PartType?,
	alpha: number?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Shape = kind or shape.Block
	p.Size = size * s.scale
	p.CFrame = place(s, at)
	p.Material = material or mat.SmoothPlastic
	p.Color = tint
	p.Transparency = alpha or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = s.model
	return p
end

local function ball(
	s: Stage,
	name: string,
	point: Vector3,
	diameter: number,
	color: Color3,
	material: Enum.Material
): Part
	return part(s, name, cf(point), Vector3.one * diameter, color, material, shape.Ball)
end

local function disk(
	s: Stage,
	name: string,
	at: CFrame,
	diameter: number,
	height: number,
	tint: Color3,
	material: Enum.Material,
	alpha: number?
): Part
	return part(s, name, at * UPRIGHT, v(height, diameter, diameter), tint, material, shape.Cylinder, alpha)
end

local function rod(
	s: Stage,
	name: string,
	a: Vector3,
	b: Vector3,
	width: number,
	tint: Color3,
	material: Enum.Material,
	depth: number?
)
	local axis = b - a
	local up = if math.abs(axis.Y) > axis.Magnitude * 0.98 then Vector3.zAxis else UP
	local frame = CFrame.lookAt((a + b) * 0.5, b, up) * FRONT
	part(
		s,
		name,
		frame,
		v(axis.Magnitude + 0.035, width, depth or width),
		tint,
		material,
		if depth then shape.Block else shape.Cylinder
	)
end

local function point(s: Stage, name: string, base: Vector3, tip: Vector3, span: number, depth: number, tint: Color3)
	local back = (base - tip).Unit
	local edge = back:Cross(Vector3.zAxis).Unit
	for _, side in SIDES do
		local across = edge * side
		local center = (base + tip) * 0.5 + across * (span * 0.25)
		local pose = CFrame.fromMatrix(center, across:Cross(back), across, back)
		part(s, name, pose, v(depth, span * 0.5, (base - tip).Magnitude), tint, mat.SmoothPlastic, shape.Wedge)
	end
end

local function light(s: Stage, host: Part, color: Color3, range: number, brightness: number)
	if s.low then
		return
	end
	local lamp = Instance.new("PointLight")
	lamp.Color = color
	lamp.Range = range * s.scale
	lamp.Brightness = brightness
	lamp.Shadows = false
	lamp.Parent = host
end

-- Cubic sections share tangents and live on one moving pin, not a necklace of moving parts.
local function arc(
	s: Stage,
	name: string,
	at: CFrame,
	radius: number,
	sweep: number,
	tint: Color3,
	startWidth: number,
	endWidth: number,
	alpha: number
): Part
	local pin = part(s, name, at, Vector3.one * 0.1, tint, nil, nil, 1)
	local count = math.ceil(sweep / (math.pi * 0.5))
	local step = sweep / count
	local bend = (4 / 3) * math.tan(step * 0.25) * radius * s.scale
	local previous: Attachment? = nil
	for i = 0, count do
		local knot = Instance.new("Attachment")
		knot.CFrame = turn(0, step * i, 0) * cf(0, 0, radius * s.scale)
		knot.Parent = pin
		if previous then
			local beam = Instance.new("Beam")
			beam.Name = "Brushstroke"
			beam.Attachment0 = previous
			beam.Attachment1 = knot
			beam.CurveSize0 = bend
			beam.CurveSize1 = bend
			beam.Width0 = math.lerp(startWidth, endWidth, (i - 1) / count) * s.scale
			beam.Width1 = math.lerp(startWidth, endWidth, i / count) * s.scale
			beam.Segments = if s.low then 9 else 17
			beam.Color = ColorSequence.new(tint)
			beam.Transparency = NumberSequence.new(alpha)
			beam.LightInfluence = 0
			beam.LightEmission = 0.68
			beam.FaceCamera = true
			beam.Parent = pin
		end
		previous = knot
	end
	return pin
end

local function ring(s: Stage, at: CFrame, radius: number, color: Color3, width: number, alpha: number)
	arc(s, "Orbit", at, radius, TAU, color, width, width, alpha)
end

type Band = { top: number, color: Color3 }
local function sky(s: Stage, bands: { Band })
	local n = if s.low then 10 elseif #bands > 1 then 12 else 16
	local step = TAU / n
	local width = 81 * math.tan(step / 2) + 0.18
	local panels: { { Part } } = {}
	for i = 0, n - 1 do
		local stack: { Part } = {}
		local facing = turn(0, i * step, 0)
		local bottom = -3
		for _, band in bands do
			local at = facing * cf(0, (bottom + band.top) / 2, -40.5)
			table.insert(stack, part(s, "Horizon", at, v(width, band.top - bottom + 0.025, 0.3), band.color, GLOW))
			bottom = band.top
		end
		panels[i + 1] = stack
	end
	local last = bands[#bands]
	disk(s, "Firmament", cf(0, last.top, 0), 87, 0.3, last.color, GLOW)

	-- When the camera backs through the barrier, open just its near side on sector changes.
	local function mask(center: number, reach: number, alpha: number)
		for i = center - reach, center + reach do
			for _, panel in panels[i % n + 1] do
				panel.LocalTransparencyModifier = alpha
			end
		end
	end
	local oldSector, oldReach = 0, -1
	table.insert(s.moves, function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local p = (camera.CFrame.Position - s.origin.Position) / s.scale
		local d = math.sqrt(p.X * p.X + p.Z * p.Z)
		local focus = (camera.Focus.Position - s.origin.Position) / s.scale
		local through = d > 40 and focus.X ^ 2 + focus.Z ^ 2 < 42 ^ 2
		local sector = if through then math.round(math.atan2(-p.X, -p.Z) / step) else 0
		local reach = if through then math.ceil(math.acos(40 / d) / step + 0.5) else -1
		if sector ~= oldSector or reach ~= oldReach then
			mask(oldSector, oldReach, 0)
			mask(sector, reach, 1)
			oldSector, oldReach = sector, reach
		end
	end)
end

local function lantern(s: Stage, at: CFrame, tint: Color3, phase: number)
	local l = group(s, "SilkLantern", at)
	disk(l, "Cord", cf(0, -0.42, 0), 0.075, 0.85, GOLD, METAL)
	disk(l, "Silk", cf(0, -1.75, 0), 1.24, 1.82, tint, GLOW)
	for _, side in SIDES do
		disk(l, "Lacquer", cf(0, -1.75 + side * 0.84, 0), 1.36, 0.18, DARK, METAL)
		if not s.low then
			disk(l, "Rib", cf(0, -1.75 + side * 0.43, 0), 1.26, 0.053, WINE, mat.Fabric)
		end
	end
	disk(l, "Tassel", cf(0, -3.04, 0), 0.23, 0.78, RED, mat.Fabric)
	table.insert(s.moves, function(t: number)
		l.model:PivotTo(l.origin * turn(0, 0, 0.092 * math.sin(1.8 * t + phase)))
	end)
end

local function glint(s: Stage, at: CFrame, size: number, tint: Color3)
	local glow = ball(s, "Spark", at.Position, 0.22 * size, IVORY, GLOW)
	part(s, "Ray", at, v(2.7, 0.062, 0.07) * size, tint, GLOW)
	part(s, "Ray", at, v(0.074, 1.62, 0.07) * size, tint, GLOW)
	if size > 1.4 then
		for _, side in SIDES do
			part(s, "Ray", at * turn(0, 0, side * 0.79), v(1, 0.04, 0.04) * size, IVORY, GLOW)
		end
		light(s, glow, tint, 13, 1.3)
	end
end

local function orbit(s: Stage, plane: CFrame, radius: number, tint: Color3, speed: number)
	local sweep = group(s, "Comet", plane)
	ring(s, plane, radius, tint, 0.064, 0.23)
	arc(sweep, "IonTail", turn(0, -1.16, 0), radius, 1.16, tint, 0.015, 0.37, 0.17)
	glint(sweep, cf(0, 0, radius), 1.05, tint)
	ball(sweep, "Satellite", v(0, 0, -radius), 0.58, tint, GLOW)
	table.insert(s.moves, function(t: number)
		sweep.model:PivotTo(sweep.origin * turn(0, speed * t, 0))
	end)
end

local function mira(s: Stage)
	sky(s, { { top = 54, color = NIGHT } })
	disk(s, "Obsidian", cf(0, 0.04, 0), 80, 0.07, NIGHT, mat.SmoothPlastic, 0.19).Reflectance = 0.08
	ring(s, cf(0, 0.16, 0), 39.57, FOAM, 0.23, 0.03)
	ring(s, cf(0, 0.16, 0), 36.7, LILAC, 0.092, 0.12)
	local rng = Random.new(817)
	local colors = { FOAM, IVORY, LILAC, hex("85A6FF") }
	for i = 1, if s.low then 76 else 145 do
		local a = turn(0, rng:NextNumber(0, TAU), 0)
		local y = rng:NextNumber(2, 51)
		local r = if i % 4 == 0 then rng:NextNumber(2, 38) else rng:NextNumber(34, 39.8)
		local pos = a * cf(0, if i % 4 == 0 then rng:NextNumber(39, 53) else y, -r)
		local color = colors[i % #colors + 1]
		if i % 13 == 0 then
			glint(s, pos * turn(0, 0, rng:NextNumber(-0.4, 0.4)), rng:NextNumber(0.38, 0.83), color)
		else
			ball(s, "Stardust", pos.Position, 0.09 + 0.22 * rng:NextNumber() ^ 3, color, GLOW)
		end
	end

	for i = 0, 15 do
		local at = turn(0, i * TAU / 16, 0)
		local high = if i % 4 == 0 then 7 else rng:NextNumber(2.5, 4.8)
		part(s, "HourMark", at * cf(0, 0.12, -38.15), v(0.16, 0.07, 1.65), FOAM, GLOW)
		if i % 2 == 0 or not s.low then
			local spire = at * cf(0, high / 2, -39) * turn(0, 0, -0.22)
			part(s, "ObsidianFin", spire, v(1.28, high, 2.8), hex("211B42"), mat.Glass, shape.Wedge)
			part(s, "Prism", spire * cf(0.64, 0, 1.37), v(0.09, high, 0.1), LILAC, GLOW)
		end
		if not s.low and i % 4 == 2 then
			local last: Vector3? = nil
			for j = -2, 2 do
				local star = (at * cf(j * 3, 11 + rng:NextNumber(-3, 4), -37)).Position
				ball(s, "Asterism", star, 0.33, IVORY, GLOW)
				if last then
					rod(s, "Chart", last, star, 0.054, hex("6773CA"), GLOW)
				end
				last = star
			end
		end
	end

	local eclipse = cf(0, 15.6, -27.4)
	part(s, "Corona", eclipse * cf(0.36, 0.24, -0.92) * FRONT, v(0.26, 13.4, 13.4), FOAM, GLOW, shape.Cylinder)
	ball(s, "Umbra", eclipse.Position, 12.2, hex("090719"), GLOW)
	ring(s, eclipse * turn(math.pi / 2, 0, 0), 7.42, LILAC, 0.16, 0.34)
	glint(s, eclipse * cf(5.15, 3.37, 0.88) * turn(0, 0, -0.2), 2.68, FOAM)
	orbit(s, eclipse * turn(0.29, 0, 0.32), 10.6, FOAM, 0.67)
	orbit(s, cf(0, 15.2, 0) * turn(0.24, 0, -0.24), 35.7, LILAC, 0.23)
	if not s.low then
		orbit(s, cf(0, 19, 0) * turn(0.42, 0, 0.3), 32, FOAM, 0.31)
		orbit(s, eclipse * turn(1.1, 0.39, 0), 9.3, LILAC, 0.43)
	end
end

local function pagoda(s: Stage, y: number, width: number, depth: number, rise: number)
	local roof = group(s, "SweptEaves", cf(0, y, 0))
	local inner, wing, lift = width * 0.74, width * 0.26, width * 0.115
	local span = math.sqrt(depth ^ 2 + rise ^ 2)
	for _, face in SIDES do
		local pitch = cf(0, rise / 2, face * depth / 2) * turn(face * math.atan(rise / depth), 0, 0)
		for side = -1, 1 do
			local winged = side ~= 0
			local pose = pitch
				* cf(side * (inner + wing / 2), if winged then lift / 2 else 0, 0)
				* turn(0, 0, side * math.atan(lift / wing))
			local length = if winged then math.sqrt(wing ^ 2 + lift ^ 2) else 2 * inner
			part(roof, "PlumTiles", pose, v(length + 0.17, 0.69, span + 0.3), hex("421A2B"), mat.Slate)
			local lip = pose * cf(0, -0.24, face * span / 2)
			part(roof, "Vermilion", lip, v(length + 0.13, 0.89, 0.78), RED, mat.Wood)
			if not s.low or face == 1 then
				part(roof, "GiltEdge", lip * cf(0, 0.29, face * 0.39), v(length, 0.155, 0.14), GOLD, METAL)
			end
			if winged and face == 1 and not s.low then
				local heel = (lip * cf(side * (length / 2 - 0.29), 0.27, 0.06)).Position
				point(roof, "Talon", heel, heel + v(side * 0.85, 1.65, 0.39), 0.68, 0.55, GOLD)
			end
		end
		if not s.low and face == 1 then
			for k = -3, 3 do
				part(roof, "TileRoll", pitch * cf(k * inner / 3, 0.39, 0), v(0.25, 0.24, span + 0.36), WINE, mat.Slate)
			end
		end
	end
	local badge = cf(0, -0.21, depth + 0.44) * turn(0, 0, math.pi / 4)
	part(roof, "Crest", badge, v(1.29, 1.29, 0.32), GOLD, METAL)
	part(roof, "Lacquer", badge * cf(0, 0, 0.19), v(0.87, 0.87, 0.16), WINE, METAL)
	part(roof, "Spine", cf(0, rise + 0.16, 0), v(2 * inner, 0.92, 1.14), WINE, mat.Wood)
	for _, side in SIDES do
		rod(
			roof,
			"FlyingRidge",
			v(side * inner, rise + 0.15, 0),
			v(side * width, rise + lift, 0),
			0.8,
			WINE,
			mat.Wood,
			1.58
		)
		ball(roof, "GiltFinial", v(side * width, rise + lift, 0), 0.86, GOLD, METAL)
	end
end

local function bell(s: Stage)
	local b = group(s, "RitualBell", cf(0, 14.85, 0))
	local bronze, brass, glintGold = hex("935225"), hex("D69034"), hex("FFDA78")
	disk(b, "Yoke", cf(0, -0.72, 0), 1.56, 1.8, bronze, METAL)
	ball(b, "Shoulder", v(0, -4.8, 0), 7.85, brass, METAL)
	disk(b, "Mantle", cf(0, -6.72, 0), 7.88, 4.9, brass, METAL)
	disk(b, "Crown", cf(0, -1.54, 0), 4.6, 0.36, GOLD, METAL)
	disk(b, "ShoulderBead", cf(0, -4.47, 0), 8.09, 0.28, glintGold, METAL)
	disk(b, "Etching", cf(0, -5.57, 0), 7.96, 0.14, bronze, METAL)
	disk(b, "Etching", cf(0, -8.28, 0), 7.96, 0.18, bronze, METAL)
	disk(b, "Skirt", cf(0, -9.22, 0), 8.46, 0.72, GOLD, METAL)
	disk(b, "Flare", cf(0, -9.61, 0), 9, 0.52, bronze, METAL)
	disk(b, "Lip", cf(0, -9.99, 0), 9.85, 0.49, glintGold, METAL)
	disk(b, "Mouth", cf(0, -10.26, 0), 9.13, 0.13, DARK, METAL)
	disk(b, "Stem", cf(0, -10.7, 0), 0.35, 1.03, bronze, METAL)
	ball(b, "Tongue", v(0, -11.2, 0), 1.18, GOLD, METAL)
	for i = 0, 11 do
		local a = turn(0, i * TAU / 12, 0)
		if not s.low or i % 2 == 0 then
			ball(b, "Boss", (a * cf(0, -5, 3.94)).Position, 0.37, glintGold, METAL)
		end
		if i % 2 == 1 and not s.low then
			part(b, "RaisedRib", a * cf(0, -6.96, 3.94), v(0.17, 2.57, 0.23), GOLD, METAL)
		end
	end
	local crest = cf(0, -6.96, 4)
	part(b, "Inscription", crest * FRONT, v(0.22, 2.6, 2.6), WINE, METAL, shape.Cylinder)
	part(b, "Seal", crest * cf(0, 0, 0.14) * turn(0, 0, math.pi / 4), v(1.47, 1.47, 0.2), GOLD, METAL)
	local coal = part(b, "Heart", crest * cf(0, 0, 0.28) * turn(0, 0, math.pi / 4), v(0.77, 0.77, 0.1), FLAME, GLOW)
	light(s, coal, hex("FF823C"), 15, 2.3)
	table.insert(s.moves, function(t: number)
		local swing = math.sin(t * 2.75) * (0.055 + 0.096 * math.exp(-t * 1.4))
		b.model:PivotTo(b.origin * turn(0, 0, swing))
	end)
end

local function guardian(s: Stage, side: number)
	local g = group(s, "IvoryOx", cf(8.6 * side, 6.8, 5.74) * turn(0, -side * 0.23, 0))
	local horn = hex("FFF3D9")
	part(g, "Brow", cf(0, 0.52, 0), v(3.27, 2.19, 1.87), horn, mat.Marble)
	part(g, "Bridge", cf(0, -0.69, 0.43) * turn(-0.27, 0, 0), v(1.56, 1.86, 1.62), IVORY, mat.Marble)
	part(g, "Muzzle", cf(0, -1.47, 1.05), v(2.25, 0.9, 1.27), horn, mat.Marble)
	part(g, "Crest", cf(0, 0.92, 0.96) * turn(0, 0, 0.785), v(0.84, 0.84, 0.18), RED, METAL)
	for _, k in SIDES do
		local a, bend = v(k * 1.17, 1.1, 0), v(k * 2.69, 1.63, 0.21)
		rod(g, "HornRoot", a, bend, 0.93, horn, mat.Marble)
		point(g, "HornTip", bend, v(k * 3.31, 3.63, 0.51), 0.98, 0.74, horn)
		part(g, "Cheek", cf(k * 1.06, -0.44, 0.32) * turn(0, 0, -k * 0.38), v(1.03, 1.83, 1.14), IVORY, mat.Marble)
		local eye = cf(k * 0.95, 0.3, 1) * turn(0, 0, k * 0.36)
		part(g, "Socket", eye, v(1.21, 0.57, 0.26), DARK)
		part(g, "Ember", eye * cf(0, 0, 0.15), v(0.82, 0.15, 0.1), FLAME, GLOW)
		ball(g, "Nostril", v(k * 0.57, -1.4, 1.61), 0.33, DARK, METAL)
	end
	arc(g, "NoseRing", cf(0, -1.95, 1.56) * turn(math.pi / 2, 0, 0), 0.51, TAU, GOLD, 0.11, 0.11, 0.04)
end

local function rope(s: Stage)
	local function knot(x: number): Vector3
		return v(x, 12.28 + 0.026 * x * x, 5.87)
	end
	for i = -5, 4 do
		local a, b = knot(2 * i), knot(2 * (i + 1))
		rod(s, "GreatRope", a, b, 0.59, GOLD, mat.Fabric)
		if not s.low then
			rod(s, "StrawTwist", a:Lerp(b, 0.43), a:Lerp(b, 0.57), 0.68, hex("FFE1A2"), mat.Fabric)
		end
	end
	for i = -3, 3 do
		local at = cf(knot(i * 2.69)) * turn(0, 0, -i * 0.07)
		part(s, "Binding", at * cf(0, -0.39, 0), v(0.12, 0.97, 0.12), WINE, mat.Fabric)
		part(s, "Charm", at * cf(0, -1.23, 0) * turn(0, 0, 0.24), v(0.77, 1.37, 0.1), IVORY)
		part(s, "Seal", at * cf(0, -1.09, 0.07) * turn(0, 0, 0.24), v(0.32, 0.49, 0.08), RED)
		if not s.low then
			part(s, "Fold", at * cf(0.13, -2.15, -0.04) * turn(0, 0, -0.37), v(0.66, 0.77, 0.085), IVORY)
		end
	end
end

local function brazier(s: Stage, side: number)
	local base = cf(13.1 * side, 1.62, 5.7)
	disk(s, "Pedestal", base, 1.45, 3.24, WINE, mat.Slate)
	disk(s, "Basin", base * cf(0, 1.62, 0), 2.64, 0.64, GOLD, METAL)
	local fire = disk(s, "Coals", base * cf(0, 2, 0), 2.31, 0.26, FLAME, GLOW)
	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "CinnabarSmoke"
	smoke.TextureContent = Content.fromUri("rbxasset://textures/particles/smoke_main.dds")
	smoke.EmissionDirection = Enum.NormalId.Right
	smoke.Color = ColorSequence.new(hex("C72731"), hex("140F21"))
	smoke.LightInfluence = 0.15
	smoke.Rate = if s.low then 2 else 5
	smoke.Lifetime = NumberRange.new(1.8, 3)
	smoke.Speed = NumberRange.new(2.3 * s.scale, 3.5 * s.scale)
	smoke.Rotation = NumberRange.new(0, 360)
	smoke.RotSpeed = NumberRange.new(-60, 60)
	smoke.Acceleration = v(side, 0.75, 0) * s.scale
	smoke.SpreadAngle = Vector2.new(12, 12)
	smoke.Size = NumberSequence.new(1.7 * s.scale, 6 * s.scale)
	smoke.Transparency = NumberSequence.new(0.38, 1)
	smoke.Parent = fire
	local count = if s.low then 5 else 11
	for i = 1, count do
		local phase = i / count
		local seed = i * 19.73
		local cinder = part(s, "Cinder", base, v(0.1, 0.34, 0.11), if i % 2 == 0 then GOLD else FLAME, GLOW)
		table.insert(s.moves, function(t: number)
			local f = (phase + t * 0.46) % 1
			local drift = v(side * (2 * f + math.sin(seed + 3 * t)), 2 + f * 8, math.cos(seed + t))
			cinder.CFrame = place(s, base * cf(drift) * turn(0, seed, t * 3.5))
			cinder.Transparency = f * f
		end)
	end
end

local function rook(s: Stage)
	disk(s, "BurnMark", cf(0, 0.035, 0), 79.9, 0.06, hex("3A0E20"), mat.SmoothPlastic, 0.58)
	ring(s, cf(0, 0.19, 0), 39.6, FLAME, 0.29, 0.05)
	ring(s, cf(0, 0.16, 0), 37.9, RED, 0.1, 0.12)
	if not s.low then
		for i = 0, 11 do
			local mark = turn(0, i * TAU / 12, 0) * cf(0, 0.14, 38.75) * turn(0, math.pi / 4, 0)
			part(s, "RitualMark", mark, v(0.79, 0.06, 0.79), if i % 3 == 0 then GOLD else FLAME, GLOW)
		end
	end
	local shrine = group(s, "CrimsonShrine", cf(0, 0, -40 * 0.53))
	for i = 0, 2 do
		part(
			shrine,
			"Plinth",
			cf(0, 0.31 + i * 0.62, 0),
			v(29 - 2 * i, 0.62, 16 - 2 * i),
			if i == 1 then WINE else DARK,
			mat.Slate
		)
	end
	for _, side in SIDES do
		for _, face in SIDES do
			local post = cf(side * 8.6, 8.28, face * 4.34)
			disk(shrine, "VermilionPillar", post, 1.68, 13.8, RED, mat.Wood)
			disk(shrine, "Foot", post * cf(0, -5.64, 0), 2.14, 1.67, WINE, METAL)
			disk(shrine, "Collar", post * cf(0, 5.18, 0), 2.24, 0.54, GOLD, METAL)
			part(shrine, "Capital", post * cf(0, 6.13, 0), v(3.6, 0.95, 3.23), WINE, mat.Wood)
			rod(
				shrine,
				"Brace",
				v(side * 8.6, 11.26, face * 4.34),
				v(side * 12.8, 15.4, face * 4.34),
				0.69,
				RED,
				mat.Wood,
				1.13
			)
		end
		part(shrine, "Lintel", cf(0, 15, side * 4.34), v(27, 0.93, 1.57), RED, mat.Wood)
		guardian(shrine, side)
		brazier(shrine, side)
		lantern(shrine, cf(side * 12.62, 15.77, 6.96), hex("FF692E"), side)
		lantern(shrine, cf(side * 8, 21.44, 5.26), hex("FFAE59"), side + 2)
	end
	part(shrine, "BellBeam", cf(0, 15, 0), v(2.3, 1.6, 12), WINE, mat.Wood)
	bell(shrine)
	rope(shrine)
	pagoda(shrine, 15.88, 16.1, 7.2, 2.92)
	pagoda(shrine, 21.62, 12.1, 5.42, 2.45)
	pagoda(shrine, 26.04, 8.41, 4.22, 2.18)
	for tier = 1, 2 do
		local y, width, depth = if tier == 1 then 19 else 23.6, if tier == 1 then 16 else 10, if tier == 1 then 8 else 6
		part(shrine, "Loft", cf(0, y, 0), v(width, 5.21, depth), WINE, mat.Wood)
		part(shrine, "Transom", cf(0, y + 0.7, depth / 2), v(width - 1.38, 1.87, 0.26), hex("EF4932"), GLOW)
		for j = -3, 3 do
			part(shrine, "Lattice", cf(j * width / 7, y + 0.6, depth / 2 + 0.16), v(0.35, 2.8, 0.34), RED, mat.Wood)
		end
	end
	disk(shrine, "Spire", cf(0, 30.4, 0), 0.46, 5.23, GOLD, METAL)
	for j = 1, 4 do
		disk(shrine, "CrownRing", cf(0, 28.51 + j * 0.77, 0), 4.23 - j * 0.74, 0.39, GOLD, METAL)
	end
	ball(shrine, "Sunstone", v(0, 33, 0), 1.24, FLAME, GLOW)

	for i = 1, if s.low then 2 else 4 do
		local slice = group(s, "Aftercut", cf(0, 5, 0))
		local radius = 25 + i * 3
		arc(slice, "Cut", cf(), radius, 1.11, FLAME, 0.02, 0.49, 0.13)
		arc(slice, "Flash", cf(0, 0.19, 0), radius, 1.11, IVORY, 0.01, 0.106, 0.09)
		table.insert(s.moves, function(t: number)
			local f = t * 0.82 + i * 0.29
			local fade = (f % 1) ^ 2
			local angle = i * 1.67 + math.floor(f) * 2.7 + fade * 1.98
			slice.model:PivotTo(place(s, turn(0, angle, 0) * cf(0, 7.4 - 9 * fade, 0) * turn(0.12, 0, -0.14)))
		end)
	end
end

local function clock(s: Stage)
	local c = group(s, "LastTrain", cf(0.55, 10.8, -24))
	local rail = hex("23404C")
	disk(c, "Pole", cf(0, -6, 0), 0.55, 9.7, rail, METAL)
	disk(c, "CastFoot", cf(0, -9.78, 0), 1.3, 2, rail, METAL)
	part(c, "Bezel", FRONT, v(0.99, 5.63, 5.63), rail, METAL, shape.Cylinder)
	part(c, "Brass", cf(0, 0, 0.46) * FRONT, v(0.22, 5.16, 5.16), GOLD, METAL, shape.Cylinder)
	part(c, "Face", cf(0, 0, 0.58) * FRONT, v(0.1, 4.84, 4.84), IVORY, GLOW, shape.Cylinder)
	for j = 0, 11 do
		local major = j % 3 == 0
		local face = turn(0, 0, j * TAU / 12) * cf(0, 2.04, 0.69)
		part(c, "Index", face, v(if major then 0.18 else 0.1, if major then 0.51 else 0.3, 0.08), rail)
	end
	part(c, "Hour", turn(0, 0, -2.72) * cf(0, 0.57, 0.76), v(0.24, 1.45, 0.1), DARK)
	part(c, "Minute", turn(0, 0, -1.06) * cf(0, 0.83, 0.81), v(0.15, 1.96, 0.09), DARK)
	local second = part(c, "Second", cf(), v(0.08, 2.52, 0.085), RED)
	ball(c, "Pivot", v(0, 0, 0.92), 0.3, GOLD, METAL)
	table.insert(s.moves, function(t: number)
		second.CFrame = place(c, turn(0, 0, -(t + 37) * TAU / 60) * cf(0, 0.73, 0.88))
	end)
end

local function house(s: Stage, angle: number, index: number)
	local h = group(s, "HillHouse", turn(0, angle, 0) * cf(0, 0, -37.64))
	local wood, tiles = hex("553447"), hex("38314B")
	local colors = { hex("AD6656"), hex("D89B6D"), hex("985966") }
	local height = 7.9 + (index % 3) * 1.27
	local wall = colors[index % 3 + 1]
	part(h, "Plaster", cf(0, height / 2, 0), v(11.7, height, 3.46), wall, mat.Plaster)
	point(h, "Attic", v(0, height - 0.25, 0), v(0, height + 1.54, 0), 11.7, 3.42, wall)
	part(h, "Timber", cf(0, 1.89, 1.7), v(11.75, 3.67, 0.38), wood, mat.Wood)
	part(h, "Shoji", cf(0, height - 2.61, 1.81), v(10.4, 3.11, 0.22), hex("FFAB54"), GLOW)
	for j = -3, 3 do
		if j % 2 ~= 0 or not s.low then
			part(h, "Sash", cf(j * 1.71, height - 2.61, 1.99), v(0.19, 3.42, 0.18), wood, mat.Wood)
		end
	end
	part(h, "Sill", cf(0, height - 2.6, 1.99), v(10.6, 0.16, 0.15), wood, mat.Wood)
	for _, side in SIDES do
		local roof = cf(side * 3.18, height + 0.64, 0) * turn(0, 0, -side * 0.29)
		part(h, "Gable", roof, v(6.91, 0.65, 5.26), tiles, mat.Slate)
		part(h, "Bargeboard", roof * cf(0, -0.06, 2.67), v(6.95, 0.37, 0.34), wood, mat.Wood)
		if not s.low then
			for k = 1, 2 do
				part(h, "Tile", roof * cf(0, 0.37, k * 1.15), v(6.88, 0.19, 0.19), tiles, mat.Slate, shape.Cylinder)
			end
		end
	end
	part(h, "Ridge", cf(0, height + 1.69, 0), v(0.55, 0.65, 5.9), tiles, mat.Slate)
	if index % 2 == 1 then
		lantern(h, cf(-4.35, height, 2.46), hex("FF7041"), angle)
	end
end

local function station(s: Stage)
	local stop = group(s, "TeaPlatform", cf(10, 0, -23.5))
	local teal, wood = hex("1F555D"), hex("9F5240")
	for _, side in SIDES do
		local x = side * 5.25
		part(stop, "Post", cf(x, 4.14, 0), v(0.44, 8.27, 0.6), teal, METAL)
		for _, sign in SIDES do
			rod(stop, "Brace", v(x, 6.1, 0), v(x + sign * 1.87, 8, 0), 0.25, teal, METAL, 0.34)
		end
		part(stop, "SeatFoot", cf(side * 2.54, 0.75, 0.91), v(0.4, 1.5, 1.46), teal, METAL)
		lantern(stop, cf(x, 8, 2.94), hex("FFB034"), 3 + side)
	end
	part(stop, "Canopy", cf(0, 8.53, 0) * turn(-0.094, 0, 0), v(15.4, 0.62, 6.78), DARK, mat.Slate)
	part(stop, "Fascia", cf(0, 8.48, 3.33), v(15.56, 0.87, 0.46), teal, METAL)
	local tube = part(stop, "Tube", cf(0, 8.02, 3.37), v(8.74, 0.16, 0.19), IVORY, GLOW)
	light(s, tube, hex("FFA14B"), 14, 1.4)
	for i = 0, 2 do
		part(stop, "Slat", cf(0, 1.51, 0.38 + i * 0.53), v(7.46, 0.24, 0.44), wood, mat.Wood)
	end
	part(stop, "Bench", cf(0, 2.39, 0.21) * turn(-0.15, 0, 0), v(7.46, 1.55, 0.28), wood, mat.Wood)
	clock(s)
end

local function kite(s: Stage)
	sky(s, {
		{ top = 7, color = hex("975474") },
		{ top = 13, color = hex("EE8353") },
		{ top = 19, color = hex("E5725B") },
		{ top = 26, color = hex("C36072") },
		{ top = 36, color = hex("844E77") },
		{ top = 54, color = hex("4E416B") },
	})
	local sun = group(s, "Hometime", cf(-11.9, 12.8, -33.1) * turn(0, 0.35, 0))
	part(sun, "LastLight", FRONT, v(0.27, 13.6, 13.6), hex("FFDB80"), GLOW, shape.Cylinder)
	for i = 1, 8 do
		local x = if i % 2 == 0 then -6.4 else 8
		local y = -6 + i * 2.48
		part(
			sun,
			"Cloud",
			cf(x + math.sin(i) * 3.5, y, 0.38 + i * 0.14),
			v(9 + 3.7 * math.sin(i), 0.16 + (i % 3) * 0.22, 0.17),
			hex("FFB477"),
			GLOW,
			nil,
			0.28
		)
	end
	for i = 1, if s.low then 2 else 5 do
		local bird = group(sun, "Swift", cf())
		for _, side in SIDES do
			rod(bird, "Wing", Vector3.zero, v(side * 0.71, 0.33, 0), 0.13, DARK, mat.SmoothPlastic, 0.22)
		end
		table.insert(s.moves, function(t: number)
			local p = v(15 * math.sin(t * 0.13 + i * 0.17 - 1), 3.2 + i * 1.23 + math.sin(t * 1.34 + i), 4)
			bird.model:PivotTo(place(sun, cf(p) * turn(0, 0, 0.32 * math.sin(t * 2 + i))))
		end)
	end
	disk(s, "Railbed", cf(0, 0.033, 0), 80, 0.06, DARK, mat.Slate, 0.46)
	disk(s, "ApricotPlatform", cf(0, 0.091, 0), 60.8, 0.05, hex("BB8261"), mat.Sandstone, 0.32)
	ring(s, cf(0, 0.16, 0), 29.93, hex("FFBF47"), 0.29, 0.14)
	ring(s, cf(0, 0.19, 0), 39.74, GOLD, 0.19, 0.04)
	local n = if s.low then 14 else 20
	for i = 0, n - 1 do
		local at = turn(0, i * TAU / n, 0)
		for _, side in SIDES do
			local r = 33.38 + side * 1.56
			part(
				s,
				"Rail",
				at * cf(0, 0.39, r),
				v(2 * r * math.tan(math.pi / n) + 0.14, 0.31, 0.22),
				hex("968487"),
				METAL
			)
			local tie = at * turn(0, side * TAU / (4 * n), 0) * cf(0, 0.16, 33.38)
			part(s, "Sleeper", tie, v(0.62, 0.18, 5.08), hex("5E3540"), mat.Wood)
		end
		if not s.low then
			part(s, "Warning", at * cf(0, 0.15, 29.1), v(5.8, 0.05, 0.26), GOLD, GLOW)
		end
	end
	station(s)
	for i, angle in { 0.92, 1.92, 2.95, 4.11, 5.35 } do
		if not s.low or i % 2 == 1 then
			house(s, angle, i)
		end
	end
end

local function inkArch(s: Stage, index: number, count: number)
	local a = group(s, "PaperVault", turn(0, index * TAU / count, 0) * cf(0, 0, -32))
	local h = if index == 0 then 22 else 14 + (index * 5) % 7
	for _, side in SIDES do
		local foot = v(side * 7.9, -0.4, 0)
		local knee = v(side * 8.4, h * 0.35, -0.45)
		local shoulder = v(side * 7, h * 0.69, 0.46)
		local wrist = v(side * 4.13, h * 0.91, 1.42)
		local tip = v(0, h, 2.24)
		rod(a, "Shin", foot, knee, 1.14, IVORY, mat.SmoothPlastic, 0.71)
		rod(a, "Humerus", knee, shoulder, 0.94, IVORY, mat.SmoothPlastic, 0.63)
		rod(a, "Forearm", shoulder, wrist, 0.81, IVORY, mat.SmoothPlastic, 0.56)
		rod(a, "Crown", wrist, tip, 0.65, IVORY, mat.SmoothPlastic, 0.49)
		for _, p in { knee, shoulder, wrist } do
			ball(a, "Knuckle", p, 1.23, hex("EDD6A2"), mat.SmoothPlastic)
		end
		point(a, "PenNib", shoulder, shoulder + v(side * 3.3, 5.3, -0.94), 1.45, 0.48, IVORY)
		point(a, "Quill", wrist, wrist + v(side * 1.55, 4.8, -0.52), 1.06, 0.39, IVORY)
		if not s.low then
			point(a, "Fang", knee, knee + v(-side * 1.74, -3.29, 0.86), 0.61, 0.37, IVORY)
			rod(a, "GiltFold", knee + v(0, 0, 0.51), shoulder + v(0, 0, 0.47), 0.12, GOLD, METAL)
		end
		point(a, "InkRoot", foot, knee + v(-side * 0.71, 0.34, 0.53), 3.7, 1.46, INK)
		ball(a, "Clasp", shoulder + v(0, 0, 0.59), 0.48, JADE, GLOW)
	end
	part(a, "Thread", cf(0, h - 1.25, 2.24), v(0.094, 2.61, 0.11), GOLD, METAL)
	local seal = cf(0, h - 3.04, 2.24) * turn(0, 0, 0.785)
	part(a, "Prayer", seal, v(2.16, 2.16, 0.25), IVORY)
	part(a, "InkSeal", seal * cf(0, 0, 0.16), v(1.56, 1.56, 0.11), INK)
	part(a, "Eye", seal * cf(0, 0, 0.24), v(0.71, 0.71, 0.11), JADE, GLOW)
	local settled = false
	table.insert(s.moves, function(t: number)
		if not settled then
			local u = math.clamp((t - index * 0.071) / 0.92, 0, 1)
			a.model:PivotTo(a.origin * cf(0, -(h + 4) * s.scale * (1 - u) ^ 3, 0))
			settled = u == 1
		end
	end)
end

local function ripple(s: Stage, at: CFrame, phase: number)
	local rim = disk(s, "Wake", at, 1, 0.027, JADE, GLOW)
	local pool = disk(s, "Pool", at * cf(0, 0.022, 0), 1, 0.022, INK, mat.SmoothPlastic)
	pool.Reflectance = 0.15
	local bead = ball(s, "InkDrop", at.Position, 0.37, JADE, GLOW)
	table.insert(s.moves, function(t: number)
		local f = (phase + 0.54 * t) % 1
		local d = (0.41 + 10.7 * f) * s.scale
		rim.Size = v(0.026, d, d)
		pool.Size = v(0.022, d - 0.22, d - 0.22)
		rim.Transparency = 0.18 + 0.82 * f
		pool.Transparency = 0.08 + 0.92 * f ^ 6
		bead.CFrame = place(s, at * cf(0, 6.5 * (1 - f * f), 0))
		bead.Transparency = math.max(0, 1 - f * 2)
	end)
end

local function vesper(s: Stage)
	local mirror = disk(s, "InkMirror", cf(0, 0.044, 0), 80, 0.082, INK, mat.SmoothPlastic, 0.13)
	mirror.Reflectance = 0.17
	ring(s, cf(0, 0.17, 0), 39.5, JADE, 0.21, 0.03)
	local count = if s.low then 5 else 7
	for i = 0, count - 1 do
		inkArch(s, i, count)
		local pool = turn(0, TAU * i / count, 0) * cf(0, 0.123, -25)
		ripple(s, pool, i / count)
	end
	for i = 1, if s.low then 3 else 6 do
		local ink = arc(s, "WetStroke", cf(), 12 + i * 3.9, 1.7, if i % 2 == 0 then JADE else IVORY, 0.017, 0.32, 0.41)
		table.insert(s.moves, function(t: number)
			ink.CFrame = place(s, cf(0, 0.19, 0) * turn(0, i * 2.4 + t * (0.09 + i * 0.026), 0))
		end)
	end
	local rng = Random.new(794)
	for i = 1, if s.low then 12 else 26 do
		local leaf = group(s, "LoosePage", cf())
		part(leaf, "Paper", cf(), v(0.67, 1.37, 0.063), IVORY)
		part(leaf, "Script", cf(0, 0.14, 0), v(0.22, 0.61, 0.079), if i % 4 == 0 then GOLD else INK)
		local angle = rng:NextNumber(0, TAU)
		local radius = rng:NextNumber(18, 36)
		local height = rng:NextNumber(3, 14)
		local rate = rng:NextNumber(0.075, 0.24)
		table.insert(s.moves, function(t: number)
			local phase = angle + rate * t
			local drift = turn(0, phase, 0) * cf(0, height + 1.98 * math.sin(t * 1.39 + i), -radius)
			leaf.model:PivotTo(place(s, drift * turn(t * 1.7 + i, math.sin(2 * phase), 0.75 * math.cos(t + i))))
		end)
	end
end

local builders: { [string]: (Stage) -> () } = { Mira = mira, Rook = rook, Kite = kite, Vesper = vesper }

function Sanctums.create(style: string, center: Vector3, radius: number, parent: Instance, low: boolean): Model
	local model = Instance.new("Model")
	model.Name = style .. "Sanctum"
	model.WorldPivot = cf(center)
	local moves: { Motion } = {}
	local builder = builders[style]
	if builder then
		builder({ model = model, origin = cf(center), scale = radius / 40, low = low, moves = moves })
	end
	local last = -1
	local function animate(elapsed: number)
		if low then
			local frame = math.floor(elapsed * 30)
			if frame == last then
				return
			end
			last = frame
		end
		for _, move in moves do
			move(elapsed)
		end
	end
	active[model] = animate
	model.Destroying:Once(function()
		active[model] = nil
	end)
	animate(0)
	model.Parent = parent
	return model
end

function Sanctums.step(model: Model, elapsed: number, _dt: number)
	local animate = active[model]
	if animate then
		animate(elapsed)
	end
end

return table.freeze(Sanctums)

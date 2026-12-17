--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local SpellFX = {}
local FULL_BUDGET = 224
local RANGE = 170
local TAU = 2 * math.pi
local GOLDEN = 2.399963
local Y = Vector3.yAxis
local Z = Vector3.zAxis
local rgb = Color3.fromRGB
local INK = rgb(11, 7, 25)
local PEARL = rgb(248, 246, 255)
local BLUE = rgb(35, 76, 247)
local CYAN = rgb(79, 225, 255)
local RED = rgb(252, 34, 53)
local ROSE = rgb(255, 192, 182)
local PLUM = rgb(81, 24, 161)
local PURPLE = rgb(164, 70, 255)
local LILAC = rgb(229, 189, 255)
local FIRE = rgb(251, 72, 19)
local GOLD = rgb(255, 177, 44)
local HONEY = rgb(255, 241, 158)
local TIDE = rgb(16, 81, 175)
local SURF = rgb(31, 175, 228)
local SLATE = rgb(48, 42, 58)

type Brush = {
	beam: Beam,
	a: Attachment,
	b: Attachment,
	color: Color3?,
	fade: number,
}
type Limb = { offset: CFrame, size: Vector3 }
type Cast = {
	key: string,
	start: number,
	duration: number,
	full: boolean,
	origin: Vector3,
	goal: Vector3,
	forward: Vector3,
	right: Vector3,
	up: Vector3,
	length: number,
	color: Color3,
	ground: Vector3,
	normal: Vector3,
	groundStart: Vector3,
	pose: { Limb }?,
	root: Part,
	brushes: { Brush },
	parts: { Part },
	lines: number,
	shapes: number,
}
type Painter = (Cast, number) -> ()
local paint: { [string]: Painter } = {}
local active: { Cast } = {}
local connection: RBXScriptConnection? = nil
local used = 0
local budget = FULL_BUDGET
local fades: { NumberSequence } = {}
for i = 0, 40 do
	fades[i] = NumberSequence.new(1 - i / 40)
end

local function phase(t: number, a: number, b: number): number
	return math.clamp((t - a) / (b - a), 0, 1)
end

local function out(q: number): number
	return 1 - (1 - q) ^ 3
end

local function smooth(q: number): number
	return q * q * (3 - 2 * q)
end

local function radial(x: Vector3, y: Vector3, angle: number): Vector3
	return x * math.cos(angle) + y * math.sin(angle)
end

local function axes(forward: Vector3): (Vector3, Vector3)
	local right = forward:Cross(if math.abs(forward.Y) > 0.99 then Z else Y).Unit
	return right, right:Cross(forward)
end

local function blank(): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	return p
end

-- Each cast reuses its drawing slots across phases. A beam costs a slot too.
local function shape(
	s: Cast,
	cf: CFrame,
	size: Vector3,
	kind: Enum.PartType,
	color: Color3,
	alpha: number,
	lit: boolean
)
	if alpha < 0.01 then
		return
	end
	local i = s.shapes + 1
	local p = s.parts[i]
	if not p then
		if used >= budget then
			return
		end
		p = blank()
		s.parts[i] = p
		used += 1
	end
	s.shapes = i
	p.Shape = kind
	p.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Color = color
	p.Size = size
	p.CFrame = cf
	p.Transparency = 1 - math.clamp(alpha, 0, 1)
	if not p.Parent then
		p.Parent = s.root
	end
end

local function brush(root: Part): Brush
	local a = Instance.new("Attachment")
	local b = Instance.new("Attachment")
	a.Parent = root
	b.Parent = root
	local beam = Instance.new("Beam")
	beam.Enabled = false
	beam.FaceCamera = true
	beam.LightInfluence = 0
	beam.Attachment0 = a
	beam.Attachment1 = b
	beam.Parent = root
	return { a = a, b = b, beam = beam, fade = -1, color = nil }
end

-- h0 and h1 are signed control handles along the cubic's direction of travel.
local function stroke(
	s: Cast,
	a: Vector3,
	b: Vector3,
	wa: number,
	wb: number,
	color: Color3,
	alpha: number,
	h0: Vector3?,
	h1: Vector3?,
	depth: number?
)
	local fade = math.round(math.clamp(alpha, 0, 1) * 40)
	if fade == 0 or math.max(wa, wb) < 0.01 or (b - a).Magnitude < 0.005 then
		return
	end
	local i = s.lines + 1
	local slot = s.brushes[i]
	if not slot then
		if used >= budget then
			return
		end
		slot = brush(s.root)
		s.brushes[i] = slot
		used += 1
	end
	s.lines = i
	local beam = slot.beam
	slot.a.Position = a - s.origin
	slot.b.Position = b - s.origin
	if h0 and h1 then
		if h0.Magnitude > 0.001 then
			slot.a.Axis = h0.Unit
		end
		if h1.Magnitude > 0.001 then
			slot.b.Axis = h1.Unit
		end
		beam.CurveSize0 = h0.Magnitude
		beam.CurveSize1 = h1.Magnitude
		beam.Segments = if s.full then 12 else 7
	else
		beam.CurveSize0 = 0
		beam.CurveSize1 = 0
		beam.Segments = 1
	end
	if slot.color ~= color then
		beam.Color = ColorSequence.new(color)
		beam.LightEmission = if color == INK then 0 else 0.16
		slot.color = color
	end
	if slot.fade ~= fade then
		beam.Transparency = fades[fade]
		slot.fade = fade
	end
	beam.Width0 = wa
	beam.Width1 = wb
	beam.ZOffset = depth or 0
	beam.Enabled = true
end

local function stripe(
	s: Cast,
	a: Vector3,
	b: Vector3,
	wa: number,
	wb: number,
	edge: Color3,
	core: Color3,
	alpha: number
)
	stroke(s, a, b, wa, wb, edge, alpha)
	stroke(s, a, b, wa * 0.48, wb * 0.48, core, alpha, nil, nil, 0.045)
end

local function arc(
	s: Cast,
	center: Vector3,
	x: Vector3,
	y: Vector3,
	start: number,
	span: number,
	wa: number,
	wb: number,
	color: Color3,
	alpha: number
)
	local finish = start + span
	local reach = (4 / 3) * math.tan(span / 4)
	local a = center + radial(x, y, start)
	local b = center + radial(x, y, finish)
	local h0 = radial(y, -x, start) * reach
	local h1 = radial(y, -x, finish) * reach
	stroke(s, a, b, wa, wb, color, alpha, h0, h1)
end

local function ring(s: Cast, c: Vector3, x: Vector3, y: Vector3, r: number, w: number, color: Color3, alpha: number)
	for i = 0, 2 do
		arc(s, c, x * r, y * r, i * TAU / 3, TAU / 3, w, w, color, alpha)
	end
end

local function ball(s: Cast, center: Vector3, r: number, color: Color3, alpha: number)
	if r > 0.02 then
		shape(s, CFrame.new(center), Vector3.one * (2 * r), Enum.PartType.Ball, color, alpha, true)
	end
end

local function orb(s: Cast, center: Vector3, r: number, core: Color3, rim: Color3, alpha: number)
	ball(s, center, r, core, alpha)
	ball(s, center, r * 1.28, rim, alpha * 0.46)
end

local function shock(s: Cast, center: Vector3, x: Vector3, y: Vector3, q: number, radius: number, color: Color3)
	if q < 0 or q >= 1 then
		return
	end
	local fade = 1 - q
	local radiusNow = radius * (0.16 + out(q) * 0.84)
	ring(s, center, x, y, radiusNow, 0.055 * radius * fade, color, fade * 0.83)
	for i = 1, if s.full then 10 else 5 do
		local dir = radial(x, y, i * GOLDEN)
		local far = radiusNow * (0.86 + (i * 0.312 % 0.72))
		local head = center + dir * far
		local tail = center + dir * far * (0.22 + q * 0.78)
		stroke(s, tail, head, fade * radius * 0.043, 0, if i % 3 == 1 then PEARL else color, fade)
	end
end

local function kink(x: Vector3, y: Vector3, seed: number, k: number, spread: number): Vector3
	return radial(x, y, seed + GOLDEN * k) * ((0.55 + k * 0.73 % 0.63) * spread)
end

local function bolt(
	s: Cast,
	a: Vector3,
	b: Vector3,
	count: number,
	spread: number,
	width: number,
	edge: Color3,
	core: Color3,
	alpha: number,
	seed: number
)
	if (b - a).Magnitude < 0.12 then
		return
	end
	local x, y = axes((b - a).Unit)
	local last = a
	for k = 1, count do
		local q = k / count
		local nextPoint = a:Lerp(b, q)
		if k ~= count then
			nextPoint += kink(x, y, seed, k, spread)
		end
		local w = width * (1 - 0.69 * q)
		stripe(s, last, nextPoint, w + width * 0.69 / count, w, edge, core, alpha)
		last = nextPoint
	end
end

local function kindle(s: Cast, q: number, tint: Color3, center: Color3)
	local angle = TAU * q
	local r = (0.33 + out(q) * 0.89) * (1 + 0.15 * math.sin(angle * 3)) * (1 - 0.43 * q ^ 6)
	orb(s, s.origin, r, tint, center, 1)
	ball(s, s.origin, r * 1.06, center, 0.39)
	for sign = -1, 1, 2 do
		local x = s.right * (r * 1.36)
		local y = (s.up * 0.8 + s.forward * (0.6 * sign)) * (r * 1.36)
		arc(s, s.origin, x, y, sign * angle * 2, 2.65, 0.28, 0, center, 0.95)
	end
	for i = 1, if s.full then 9 else 4 do
		local p = (q * 2 + i * 0.618) % 1
		local dir = radial(s.right, s.up, GOLDEN * i + q * 2)
		local tip = s.origin + dir * (r + 3 * (1 - p) ^ 2)
		stroke(s, tip + dir * 1.7, tip, 0, 0.14, tint, math.sin(p * math.pi))
	end
end

function paint.Vortex(s: Cast, t: number)
	local c = s.goal
	local x, y, f = s.right, s.up, s.forward
	local power = out(phase(t, 0, 0.16)) * (1 - phase(t, 0.83, 1) ^ 2)
	local r = (4.3 + 0.22 * math.sin(t * TAU * 5)) * power
	orb(s, c, r, INK, BLUE, power)
	ball(s, c, r * 1.12, BLUE, 0.6 * power)
	ring(s, c, x, y, r * 1.28, 0.25, CYAN, power)
	for i = 1, if s.full then 4 else 2 do
		local a = t * TAU * 2.4 + i * GOLDEN
		local axis = radial(x, y, i * 1.25 + t)
		local tilted = radial(y, -x, i * 1.25 + t) * 0.52 + f * 0.85
		local reach = r * (1.48 + i * 0.21)
		arc(s, c, axis * reach, tilted * reach, a, 2.9, 0, 0.97, BLUE, 0.93 * power)
		arc(s, c, axis * reach, tilted * reach, a + 1.45, 1.53, 0, 0.23, CYAN, power)
		ball(s, c + radial(axis, tilted, a + 2.9) * reach, 0.43, CYAN, power)
	end
	for i = 1, if s.full then 12 else 6 do
		local q = (i * 0.618 + t * 2.6) % 1
		local a = i * GOLDEN + t * 5.8 + q * 1.5
		local axis = radial(x, y, a)
		local curl = radial(y, -x, a)
		local head = c + axis * (r + (1 - q) ^ 2 * 11) + f * (math.sin(i) * 3.6)
		local tail = head - curl * 7 + axis * 2.8
		local fade = math.sin(q * math.pi) * power
		stroke(s, tail, head, 0, 0.52, if i % 3 == 0 then CYAN else BLUE, fade, curl * 4, (curl - axis) * 3)
		if i % 2 == 0 then
			local cf = CFrame.new(head) * CFrame.Angles(a * 2, i, -a)
			shape(s, cf, Vector3.new(0.46, 0.38, 0.93), Enum.PartType.Wedge, SLATE, fade, false)
		end
	end
	if t > 0.9 then
		shock(s, c, x, y, phase(t, 0.9, 1), 9, BLUE)
	end
end

function paint.Nova(s: Cast, t: number)
	if t < 0.55 then
		kindle(s, t / 0.55, RED, ROSE)
		return
	end
	local q = phase(t, 0.55, 1)
	local power = (1 - phase(q, 0.36, 1)) * (1 + 0.11 * math.cos(q * 29))
	local a, b = s.origin, s.goal
	stroke(s, a, b, 7.9 * power, 10.4 * power, RED, 0.24 * power)
	stripe(s, a, b, 4.8 * power, 6.2 * power, RED, ROSE, power)
	stroke(s, a, b, 1.41 * power, 2.38 * power, PEARL, power, nil, nil, 0.08)
	orb(s, a, 2.05 * power, ROSE, RED, power)
	orb(s, b, 3.73 * power, ROSE, RED, power)
	shock(s, b, s.right, s.up, q, 13, RED)
	for i = 0, if s.full then 2 else 1 do
		local p = phase(q, i * 0.14, 0.68 + i * 0.14)
		local c = a:Lerp(b, out(p))
		ring(s, c, s.right, s.up, 2.8 + p * 5.4, 0.52 * (1 - p), if i == 1 then ROSE else RED, 1 - p)
	end
end

function paint.Eclipse(s: Cast, t: number)
	local x, y, f = s.right, s.up, s.forward
	if t < 0.48 then
		local q = t / 0.48
		local separation = (3.2 + math.sin(q * math.pi) * 2.15) * (1 - smooth(phase(q, 0.54, 1)))
		local tilt = y * 0.88 + f * 0.475
		for i = 0, 1 do
			local a = q * 7.6 + i * math.pi
			local c = s.origin + radial(x, tilt, a) * separation
			local color = if i == 0 then CYAN else RED
			orb(s, c, 0.8 + q * 0.94, color, PEARL, 1)
			arc(s, s.origin, x * separation, tilt * separation, a - 2.75, 2.75, 0, 1.12, color, 0.88)
			arc(s, c, x * 2, y * 1.92, -a * 1.3, 2.6, 0.27, 0, color, 0.95)
		end
		return
	end
	local q = phase(t, 0.48, 0.95)
	local power = 1 - phase(t, 0.95, 1)
	local c = s.origin:Lerp(s.goal, q)
	local r = (3 + 1.18 * out(q) + 0.19 * math.sin(q * 40)) * power
	orb(s, c, r, PLUM, PURPLE, power)
	ball(s, c, r * 1.07, PURPLE, power * 0.51)
	arc(s, c, x * r * 1.31, y * r * 1.31, t * 23, 2.87, 0.12, 0.78, LILAC, power)
	local trail = math.min(q * s.length, 17)
	for i = 1, if s.full then 3 else 2 do
		local a = i * GOLDEN + q * 7
		local dir = radial(x, y, a)
		local tangent = radial(y, -x, a)
		local start = c + dir * (r * 0.8)
		local tail = c - f * trail + tangent * r
		stroke(s, start, tail, r * 0.7, 0, PURPLE, power * 0.68, -f * trail * 0.38, tangent * r)
		bolt(s, start, tail, if s.full then 5 else 3, 1.56, 0.43, PURPLE, LILAC, power, math.floor(q * 13) + i)
	end
	local scar = s.groundStart:Lerp(s.ground, q)
	stripe(s, s.groundStart, scar, 0.16, r * 0.92, PURPLE, INK, power * 0.91)
	ring(s, c - f * r * 0.73, x, y, r * 1.58, 0.25, LILAC, power * 0.72)
	shock(s, s.origin, x, y, phase(t, 0.48, 0.65), 11, PURPLE)
	if t >= 0.95 then
		shock(s, s.goal, x, y, phase(t, 0.95, 1), 15, LILAC)
	end
end

local R6: { [string]: { center: Vector3, size: Vector3 } } = {
	Head = { center = Vector3.new(0, 1.5, 0), size = Vector3.new(1.24, 1, 1.08) },
	Torso = { center = Vector3.zero, size = Vector3.new(2, 2, 1) },
	["Left Arm"] = { center = Vector3.new(-1.5, 0, 0), size = Vector3.new(1, 2, 1) },
	["Right Arm"] = { center = Vector3.new(1.5, 0, 0), size = Vector3.new(1, 2, 1) },
	["Left Leg"] = { center = Vector3.new(-0.5, -2, 0), size = Vector3.new(1, 2, 1) },
	["Right Leg"] = { center = Vector3.new(0.5, -2, 0), size = Vector3.new(1, 2, 1) },
}

-- Snapshot transforms, never the rig, attachments, tags or controllers.
local function silhouette(actor: Model?, facing: CFrame): { Limb }
	local pose: { Limb } = {}
	local pivot = if actor then actor:GetPivot().Position else Vector3.zero
	for name, entry in R6 do
		local body = if actor then actor:FindFirstChild(name) else nil
		if body and body:IsA("BasePart") then
			table.insert(pose, { offset = body.CFrame - pivot, size = body.Size })
		else
			table.insert(pose, { offset = facing + facing:VectorToWorldSpace(entry.center), size = entry.size })
		end
	end
	return pose
end

function paint.Blink(s: Cast, t: number)
	local count = if s.full then 5 else 3
	local pose = s.pose
	if pose then
		for i = 0, count - 1 do
			local q = i / count
			local p = (t - 0.45 * q) / 0.61
			if p < 0 or p >= 1 then
				continue
			end
			local c = s.origin:Lerp(s.goal, q) - s.forward * (p ^ 2 * 0.76)
			local shade = if i % 2 == 0 then s.color else INK
			for _, limb in pose do
				shape(s, limb.offset + c, limb.size, Enum.PartType.Block, shade, 0.59 * (1 - p), true)
			end
		end
	end
	for i = 1, if s.full then 12 else 6 do
		local p = phase(t, (i % 4) * 0.034, 0.68 + (i % 3) * 0.13)
		local offset = radial(s.right, s.up, i * GOLDEN) * (1.18 + i * 0.51 % 1.66)
		local a = s.origin:Lerp(s.goal, p * p) + offset
		local b = s.origin:Lerp(s.goal, out(p)) + offset * 0.85
		stroke(s, a, b, 0, 0.15 + i % 3 * 0.04, if i % 3 == 0 then PEARL else s.color, 1 - p)
	end
end

function paint.Crescent(s: Cast, t: number)
	local q = phase(t, 0, 0.86)
	local c = s.origin:Lerp(s.goal, q)
	local x = radial(s.right, s.up, -0.41 + 0.74 * q)
	local y = radial(s.up, -s.right, -0.41 + 0.74 * q)
	local scale = (0.51 + 0.49 * out(q)) * (1 - phase(t, 0.83, 1))
	local bend = (s.forward * 3.8 + y * 2.5) * scale
	for sign = -1, 1, 2 do
		local arm = x * (sign * 8.5 * scale)
		local h0 = arm * 0.44
		local h1 = arm * 0.19 - bend * 0.73
		local tip = c + arm - bend
		stroke(s, c, tip, 2.56 * scale, 0, INK, 0.86, h0, h1)
		stroke(s, c, tip, 1.72 * scale, 0, s.color, 1, h0, h1, 0.045)
		stroke(s, c + y * 0.38, tip, 0.56 * scale, 0, PEARL, 0.96, h0, h1, 0.08)
		local echo = s.forward * math.min(q * s.length, 6)
		stroke(s, c - echo - y, tip - echo, 0.41 * scale, 0, s.color, 0.61, h0, h1)
		stroke(s, tip - echo * 1.52, tip, 0, 0.26 * scale, PEARL, 0.74)
	end
end

function paint.Net(s: Cast, t: number)
	local n = if s.full then 4 else 3
	local x = radial(s.right, s.up, 0.72)
	local y = radial(s.up, -s.right, 0.72)
	for side = 0, 1 do
		local along = if side == 0 then x else y
		local across = if side == 0 then y else x
		for i = 0, n - 1 do
			local at = (side * n + i) / (2 * n) * 0.63
			if t < at then
				continue
			end
			local q = phase(t, at, at + 0.16)
			local fade = 1 - phase(t, 0.62 + at * 0.23, 1)
			local mid = s.goal + across * (i / (n - 1) - 0.5) * 10.4
			local length = along * (8.4 * (if i % 2 == 0 then 1 else -1))
			local hot = 1 - phase(t, at + 0.11, at + 0.36)
			local a = mid - length
			local b = a + length * (2 * out(q))
			local peak = a:Lerp(b, 0.52)
			local width = (0.35 + hot * 0.64) * fade
			stripe(s, a, peak, 0, width, INK, s.color, fade)
			stripe(s, peak, b, width, 0, INK, s.color, fade)
			stroke(s, a, b, 0, 0.27, PEARL, hot, nil, nil, 0.075)
		end
	end
	if t > 0.61 then
		shock(s, s.goal, x, y, phase(t, 0.61, 1), 9.8, s.color)
	end
end

function paint.Furnace(s: Cast, t: number)
	if t < 0.38 then
		kindle(s, t / 0.38, FIRE, HONEY)
		return
	end
	if t < 0.69 then
		local q = phase(t, 0.38, 0.69)
		local c = s.origin:Lerp(s.goal, q)
		local tail = math.min(q * s.length, 17)
		orb(s, c, 2.05, HONEY, FIRE, 1)
		for i = 1, if s.full then 9 else 5 do
			local dir = radial(s.right, s.up, i * GOLDEN + q * 4)
			local a = c + dir * 1.52
			local b = c - s.forward * (tail * (0.54 + (i * 0.32 % 0.53))) + Y * (1 + math.sin(i + q * 22))
			local h0 = (dir - s.forward) * 3.7
			local h1 = dir * 2 - s.forward * 4
			stroke(s, a, b, 1.53, 0, if i % 3 == 0 then GOLD else FIRE, 0.88, h0, h1)
		end
		stroke(s, c, c - s.forward * tail, 3.14, 0, HONEY, 0.83)
		return
	end
	local p = phase(t, 0.69, 1)
	local base = s.ground
	local height = (0.32 + out(phase(p, 0, 0.42)) * 0.68) * 23
	local heat = 1 - phase(p, 0.3, 0.82)
	local top = base + Y * height
	stripe(s, base, top, 8.5 * heat, 0, FIRE, HONEY, heat)
	orb(s, s.goal, heat * 3.4, GOLD, FIRE, heat)
	shock(s, base, Vector3.xAxis, Z, phase(p, 0, 0.75), 14, FIRE)
	for i = 1, if s.full then 8 else 4 do
		local dir = radial(Vector3.xAxis, Z, i * GOLDEN + p * 3)
		local a = base + dir * (1 + 2 * heat)
		local b = top - Y * (i % 3 * 3.1) + dir * (3.8 + math.sin(i + p * 21))
		stroke(s, a, b, 3.7 * heat, 0, if i % 3 == 0 then GOLD else FIRE, heat, Y * 7 + dir * 7, Y * 9 + dir * 6)
	end
	for i = 1, if s.full then 20 else 10 do
		local q = phase(p, (i % 5) * 0.061, 0.7 + 0.29 * (i * 0.431 % 1))
		local dir = radial(Vector3.xAxis, Z, i * GOLDEN + q)
		local c = base + dir * (2 + q * 6) + Y * (out(q) * (6 + i * 1.86 % 15))
		local fade = math.sin(q * math.pi)
		if i % 3 == 0 then
			local cf = CFrame.new(c) * CFrame.Angles(i, q * 11, i + q * 9)
			shape(s, cf, Vector3.new(0.23, 0.12, 0.49), Enum.PartType.Wedge, INK, fade, false)
		else
			stroke(s, c - Y * (1.55 - q), c + dir * 0.26, 0, 0.25, if i % 2 == 0 then GOLD else FIRE, fade)
		end
	end
end

function paint.Rift(s: Cast, t: number)
	local b = s.origin:Lerp(s.goal, out(phase(t, 0, 0.28)))
	local mid = s.origin:Lerp(b, 0.54)
	local scale = out(phase(t, 0.06, 0.36)) * (1 - smooth(phase(t, 0.45, 1)))
	local width = 0.087 + 6.6 * scale
	local fade = 1 - phase(t, 0.71, 1)
	for side = 0, 1 do
		local endpoint = if side == 0 then s.origin else b
		stroke(s, mid, endpoint, width * 1.32, 0, s.color, fade)
		stroke(s, mid, endpoint, width, 0, INK, fade, nil, nil, 0.056)
		stroke(s, mid, endpoint, 0.19 + 0.56 * (1 - scale), 0, PEARL, fade, nil, nil, 0.094)
	end
	for i = 1, if s.full then 14 else 7 do
		local q = i * 0.618 % 1
		local point = s.origin:Lerp(b, q)
		local dir = radial(s.right, s.up, i * GOLDEN)
		local reach = (3.7 + i * 0.74 % 4.3) * scale
		local tip = point + dir * reach
		local kink = tip - dir * reach * 0.43 + s.forward * (2.2 * scale)
		stroke(s, point, kink, scale * 0.82, 0.31 * scale, INK, fade)
		stroke(s, kink, tip, 0.35 * scale, 0, s.color, fade)
		if i % 2 == 0 then
			local cf = CFrame.new(tip + dir * (t * 3)) * CFrame.Angles(t * 5, i, t * 2 + i)
			shape(s, cf, Vector3.new(0.3, 0.92, 1.86), Enum.PartType.Wedge, INK, scale, false)
		end
	end
end

function paint.Pulse(s: Cast, t: number)
	local c = s.goal
	local q = phase(t, 0, 0.84)
	local fade = 1 - q
	local beat = math.floor(t * 11)
	orb(s, c, 2.08 * fade, INK, RED, fade)
	shock(s, c, s.right, s.up, t, 10.4, RED)
	for i = 1, if s.full then 6 else 3 do
		local dir = radial(s.right, s.up, i * GOLDEN + 0.16 * math.sin(beat + i))
		local tip = c + dir * (6.2 + i * 1.84 % 6) + s.forward * math.sin(i) * 3
		bolt(s, c, tip, 4, 2.1, 1.18 * fade, RED, INK, fade, beat + i)
		stroke(s, tip, tip + dir * 4, 0.51 * fade, 0, INK, fade)
	end
end

function paint.Lance(s: Cast, t: number)
	local q = out(phase(t, 0, 0.32))
	local power = 1 - smooth(phase(t, 0.37, 1))
	local a = s.origin
	local b = a:Lerp(s.goal, q)
	local neck = a:Lerp(b, 0.18)
	local throat = a:Lerp(b, 0.33)
	stripe(s, a, neck, 2.7 * power, 0.32 * power, RED, ROSE, power)
	stripe(s, neck, throat, 0.32 * power, 1.42 * power, RED, PEARL, power)
	stripe(s, throat, b, 1.42 * power, 0.025, RED, ROSE, power)
	for i = 1, if s.full then 4 else 2 do
		local p = (i * 0.263 + t * 2) % 1
		local r = 0.46 + 1.94 * (1 - p) ^ 2
		local c = a:Lerp(b, p * 0.51)
		arc(s, c, s.right * r, s.up * r, i + t * 11, 2.91, 0, 0.34, RED, (1 - p) * power)
	end
	if t > 0.28 then
		shock(s, s.goal, s.right, s.up, phase(t, 0.28, 1), 5.6, RED)
	end
end

function paint.Chain(s: Cast, t: number)
	local reach = out(phase(t, 0, 0.48)) * (1 - smooth(phase(t, 0.58, 1)))
	local tip = s.origin:Lerp(s.goal, reach)
	local n = math.clamp(math.ceil(s.length / 3.8), 5, if s.full then 14 else 7)
	local last = s.origin
	local spin = t * TAU * 1.91
	local width = math.min(1.32, s.length / n * 0.31) * reach
	for i = 1, n do
		local q = i / n
		local curl = radial(s.right, s.up, spin + q * 7.4)
		local c = s.origin:Lerp(tip, q) + curl * (math.sin(math.pi * q) * reach * 2.36)
		local axis = radial(s.right, s.up, spin + i * math.pi * 0.5)
		local link = c - last
		local a = last - link * 0.08
		local b = c + link * 0.08
		for sign = -1, 1, 2 do
			local bend = axis * (sign * width)
			local edge = if sign > 0 then s.color else PEARL
			stroke(s, a, b, 0.21, 0.29, edge, reach, link * 0.08 + bend, link * 0.08 - bend)
		end
		stroke(s, last, c, 0.42, 0.27, s.color, reach * 0.43)
		last = c
	end
	orb(s, tip, reach * 0.84, PEARL, s.color, reach)
	if t >= 0.46 and t <= 0.73 then
		shock(s, tip, s.right, s.up, phase(t, 0.46, 0.73), 4.1, s.color)
	end
end

function paint.Storm(s: Cast, t: number)
	local beat = math.floor(t * 13)
	local energy = (1 - t) ^ 0.57 * (if beat % 4 == 3 then 0.54 else 1)
	local head = s.origin:Lerp(s.goal, out(phase(t, 0, 0.15)))
	local steps = if s.full then 10 else 6
	local spread = 2.17
	if (head - s.origin).Magnitude >= 0.12 then
		bolt(s, s.origin, head, steps, spread, 1.17, GOLD, HONEY, energy, beat)
		for i = 1, if s.full then 3 else 1 do
			local a = s.origin:Lerp(head, 2 * i / steps) + kink(s.right, s.up, beat, 2 * i, spread)
			local dir = radial(s.right, s.up, i * GOLDEN + beat * 0.76)
			local b = a + s.forward * 5.7 + dir * (3.71 + i)
			bolt(s, a, b, 3, 1.18, 0.48, GOLD, PEARL, energy * 0.85, beat + i)
		end
	end
	if t > 0.12 then
		orb(s, s.goal, 1.42 * energy, PEARL, GOLD, energy)
		shock(s, s.goal, s.right, s.up, phase(t, 0.12, 1), 7.63, GOLD)
	end
end

function paint.Water(s: Cast, t: number)
	local q = phase(t, 0, 0.87)
	local power = (0.35 + out(phase(t, 0, 0.25)) * 0.65) * (1 - phase(t, 0.77, 1))
	local x, y, f = s.right, s.up, s.forward
	local base = s.origin:Lerp(s.goal, q) - y * 2.65
	local n = if s.full then 8 else 5
	local previous: Vector3? = nil
	for i = 0, n do
		local u = 2 * i / n - 1
		local wave = t * 19 + i * 1.56
		local height = (8.92 - u * u * 3.47 + math.sin(wave) * 0.74) * power
		local heel = base + x * (u * 9.8 * power) - f * (2.28 + u ^ 2 * 3)
		local crest = heel + y * height + f * (1.3 + math.sin(wave + 0.62))
		local curl = crest + f * (2.18 * power) - y * (2.67 * power)
		local h0 = (y * 3.6 - f * 2.9) * power
		local h1 = (y * 1.8 + f * 3.6) * power
		local width = 28 / n * power
		stroke(s, heel, crest, width * 1.34, width, TIDE, power * 0.78, h0, h1)
		stroke(s, heel, crest, 0, width * 0.85, SURF, power * 0.94, h0, h1, 0.06)
		stroke(s, crest, curl, width, 0, CYAN, power, h1 * 0.81, -y * 2 - f * 1.5)
		if previous then
			stroke(s, previous, crest, 0.37, 0.72, PEARL, power, x + y, x - y)
		end
		local spray = (t * 3 + i * 0.618) % 1
		local droplet = crest + y * (math.sin(spray * math.pi) * 2.38) + f * spray * 3
		stroke(s, droplet, droplet + (y + x * u) * 0.86, 0.26, 0, PEARL, math.sin(spray * math.pi) * power)
		previous = crest
	end
	if t >= 0.82 then
		shock(s, s.goal, x, y, phase(t, 0.82, 1), 11, CYAN)
	end
end

function paint.Smash(s: Cast, t: number)
	local x, z = axes(s.normal)
	local c = s.ground
	local q = out(phase(t, 0, 0.5))
	local glow = 1 - phase(t, 0.2, 0.72)
	local fade = 1 - phase(t, 0.65, 1)
	shock(s, c, x, z, phase(t, 0, 0.7), 14.6, GOLD)
	ring(s, c, x, z, 2 + q * 8.61, 0.28, HONEY, glow)
	for i = 1, if s.full then 10 else 5 do
		local dir = radial(x, z, i * GOLDEN)
		local side = radial(z, -x, i * GOLDEN)
		local bend = side * (math.sin(i * 2) * 1.35)
		local kink = c + (dir * 5.2 + bend) * q
		local tip = c + dir * ((8.6 + i * 1.8 % 5) * q)
		stroke(s, c, kink, 0.75, 0.48, INK, fade)
		stroke(s, kink, tip, 0.48, 0, INK, fade)
		stroke(s, c, kink, 0.34, 0.17, GOLD, glow, nil, nil, 0.045)
		stroke(s, kink, tip, 0.17, 0, GOLD, glow, nil, nil, 0.045)
		local p = phase(t, 0, 0.67 + (i % 4) * 0.098)
		local lift = 4 * p * (1 - p) * (1.7 + i * 1.36 % 5)
		local pos = c + dir * (1.5 + out(p) * (5 + i % 5)) + s.normal * lift
		local cf = CFrame.new(pos) * CFrame.Angles(i + p * 8, p * 9, i + p * 5)
		local size = Vector3.new(0.81, 0.64, 1.46) * (0.82 + i % 3 * 0.29)
		local hot = i % 4 == 2
		shape(s, cf, size, Enum.PartType.Wedge, if hot then GOLD else SLATE, 1 - p ^ 5, hot)
	end
end

function paint.Wake(s: Cast, t: number)
	local x, z = axes(s.normal)
	local fade = 1 - phase(t, 0.43, 1)
	local expansion = out(phase(t, 0, 0.5))
	shock(s, s.ground, x, z, phase(t, 0, 0.73), 12.6, s.color)
	ring(s, s.ground + Y * (expansion * 4), x, z, 2 + expansion * 3.7, 0.21, PEARL, fade)
	for i = 1, if s.full then 10 else 5 do
		local a = i * GOLDEN + t * 4.6
		local axis = radial(x, z, a)
		local curl = radial(z, -x, a)
		local r = 2.4 + expansion * (1.8 + math.sin(i))
		local height = 3 + expansion * (6 + i * 1.81 % 6)
		local from = s.ground + axis * r + Y * (t ^ 3 * 5)
		local to = s.ground + curl * 1.75 + Y * height
		local h0 = (axis + curl) * 3 + Y * 5
		local h1 = (curl - axis) * 3 + Y * 4
		stroke(s, from, to, 1.24 * fade, 0, s.color, fade * 0.86, h0, h1)
		stroke(s, from, to, 0.27 * fade, 0, PEARL, fade, h0, h1, 0.05)
		local p = (t * 1.7 + i * 0.618) % 1
		local shard = from + axis * 1.94 + Y * (height * p)
		stroke(s, shard, shard + Y * 2.17, 0.26, 0, s.color, fade * math.sin(p * math.pi))
	end
end

local function ground(center: Vector3, actor: Model?): (Vector3, Vector3)
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	if actor then
		params.ExcludeInstances = { actor }
	end
	local hit = Workspace:Raycast(center + Y * 0.55, -Y * 10, params)
	if not hit then
		-- A downslam can report a center a few studs beneath the actual surface.
		hit = Workspace:Raycast(center + Y * 3.6, -Y * 3.1, params)
	end
	if hit and hit.Normal.Y > 0.34 then
		return hit.Position + hit.Normal * 0.09, hit.Normal
	end
	return center - Y * 2.88, Y
end

local function nearby(key: string, origin: Vector3, goal: Vector3): boolean
	local camera = Workspace.CurrentCamera
	if not camera then
		return false
	end
	local eye = camera.CFrame.Position
	if key == "Smash" or key == "Net" or key == "Pulse" or key == "Vortex" then
		return (eye - goal).Magnitude <= RANGE
	elseif key == "Wake" then
		return (eye - origin).Magnitude <= RANGE
	end
	local path = goal - origin
	local nearest = math.clamp((eye - origin):Dot(path) / math.max(path:Dot(path), 0.0001), 0, 1)
	return (eye - (origin + path * nearest)).Magnitude <= RANGE
end

local function draw(s: Cast, t: number)
	local oldLines, oldShapes = s.lines, s.shapes
	s.lines, s.shapes = 0, 0
	paint[s.key](s, t)
	for i = s.lines + 1, oldLines do
		s.brushes[i].beam.Enabled = false
	end
	for i = s.shapes + 1, oldShapes do
		s.parts[i].Transparency = 1
	end
end

local function remove(i: number)
	local s = active[i]
	used -= 1 + #s.parts + #s.brushes
	s.root:Destroy()
	table.remove(active, i)
end

local function trim(reserve: number): boolean
	local full = Players.LocalPlayer:GetAttribute("Debris") ~= false
	budget = if full then FULL_BUDGET else FULL_BUDGET / 2
	while #active > 0 and used + reserve > budget do
		remove(1)
	end
	return full
end

local function step()
	local now = os.clock()
	trim(0)
	for i = #active, 1, -1 do
		local s = active[i]
		local progress = (now - s.start) / s.duration
		if progress >= 1 or not nearby(s.key, s.origin, s.goal) then
			remove(i)
		else
			draw(s, progress)
		end
	end
	if #active == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

function SpellFX.cast(key: string, origin: Vector3, goal: Vector3, color: Color3, duration: number, actor: Model?)
	if not paint[key] or not (duration > 0 and duration < math.huge) or not nearby(key, origin, goal) then
		return
	end
	local start = os.clock()
	local delta = goal - origin
	local length = delta.Magnitude
	local forward = if length > 0.001 then delta.Unit else -Z
	local right, up = axes(forward)
	local floor, normal, from = goal, Y, origin
	if key == "Smash" or key == "Furnace" or key == "Eclipse" then
		floor, normal = ground(goal, actor)
	elseif key == "Wake" then
		floor, normal = ground(origin, actor)
	end
	if key == "Eclipse" then
		from = ground(origin, actor)
	end
	local full = trim(32)
	local root = blank()
	root.Name = "BellfallFX_" .. key
	root.Size = Vector3.one * 0.1
	root.CFrame = CFrame.new(origin)
	local s: Cast = {
		key = key,
		start = start,
		duration = duration,
		full = full,
		origin = origin,
		goal = goal,
		right = right,
		up = up,
		forward = forward,
		length = length,
		ground = floor,
		normal = normal,
		groundStart = from,
		color = color,
		pose = if key == "Blink" then silhouette(actor, CFrame.fromMatrix(Vector3.zero, right, up, -forward)) else nil,
		root = root,
		brushes = {},
		parts = {},
		lines = 0,
		shapes = 0,
	}
	used += 1
	table.insert(active, s)
	draw(s, 0)
	root.Parent = Workspace
	if not connection then
		connection = RunService.Heartbeat:Connect(step)
	end
end

return SpellFX

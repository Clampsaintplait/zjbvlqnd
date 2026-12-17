--!strict

local Kit = require(script.Parent.Kit)
local Campus = {}

local v = Vector3.new
local cf = CFrame.new
local rotate = CFrame.Angles
local rgb = Color3.fromRGB
local part = Kit.part
local beam = Kit.beam
local material = Enum.Material
local cylinder = Enum.PartType.Cylinder
local ball = Enum.PartType.Ball
local vertical = rotate(0, 0, math.pi / 2)
local side = rotate(0, math.pi / 2, 0)
local up = Vector3.yAxis

local ink = rgb(41, 34, 41)
local cypress = rgb(92, 50, 40)
local cedar = rgb(148, 87, 56)
local lacquer = rgb(153, 54, 39)
local brass = rgb(221, 164, 82)
local bronze = rgb(73, 104, 92)
local navy = rgb(31, 45, 69)
local bone = rgb(230, 202, 158)
local stone = rgb(118, 112, 110)
local basalt = rgb(78, 75, 81)
local tile = rgb(41, 65, 77)
local tileRoll = rgb(66, 91, 99)
local tileEdge = rgb(27, 43, 58)
local amber = rgb(255, 179, 87)

local function trim(
	host: Instance,
	name: string,
	size: Vector3,
	at: CFrame,
	tint: Color3,
	surface: Enum.Material,
	shape: Enum.PartType?
): Part
	local piece = part(host, name, size, at, tint, surface, false, false, shape)
	piece.CastShadow = false
	return piece
end

local function roll(host: Instance, name: string, a: Vector3, b: Vector3, diameter: number, tint: Color3)
	local axis = CFrame.lookAt((a + b) / 2, b) * side
	trim(host, name, v((a - b).Magnitude + 0.04, diameter, diameter), axis, tint, material.Metal, cylinder)
end

local function drum(host: Instance, name: string, at: CFrame, width: number, height: number, tint: Color3)
	return trim(host, name, v(height, width, width), at * vertical, tint, material.Metal, cylinder)
end

-- Local +Z faces the court. Each roof skin consists of two pitches and four swept hips.
local function wedge(host: Instance, foot: Vector3, high: Vector3, low: Vector3, roof: boolean)
	local rise = high - foot
	local back = foot - low
	local axis = CFrame.fromMatrix((high + low) / 2, rise:Cross(back).Unit, rise.Unit, back.Unit)
	local size = v(if roof then 0.64 else 0.16, rise.Magnitude, back.Magnitude)
	part(
		host,
		if roof then "HipTile" else "Tail",
		size,
		axis,
		if roof then tile else navy,
		if roof then material.Slate else material.Fabric,
		roof,
		false,
		Enum.PartType.Wedge
	)
end

local function facet(host: Instance, a: Vector3, b: Vector3, c: Vector3)
	-- Project onto the longest edge so both native wedges stay inside the triangle.
	local ab, ac, bc = (b - a).Magnitude, (c - a).Magnitude, (c - b).Magnitude
	if ab >= ac and ab > bc then
		c, a = a, c
	elseif ac > bc then
		a, b = b, a
	end
	local axis = (c - b).Unit
	local foot = b + axis * (a - b):Dot(axis)
	wedge(host, foot, a, b, true)
	wedge(host, foot, a, c, true)
end

local function pitch(host: Instance, across: Vector3, low: Vector3, high: Vector3, base: number, top: number)
	local back = (low - high).Unit
	if top > 0 then
		local frame = CFrame.fromMatrix((low + high) / 2, across, back:Cross(across), back)
		part(host, "TileBed", v(top * 2, 0.64, (low - high).Magnitude), frame, tile, material.Slate, true)
	end
	for sign = -1, 1, 2 do
		local axis = across * sign
		wedge(host, low + axis * top, high + axis * top, low + axis * base, true)
	end
end

local function eaves(host: Instance, a: Vector3, b: Vector3, out: Vector3)
	local edge = (b - a).Unit
	local frame = CFrame.fromMatrix((a + b) / 2, edge, out:Cross(edge), out)
	local length = (b - a).Magnitude
	part(host, "DripTiles", v(length, 0.8, 0.94), frame - up * 0.08, tileEdge, material.Slate)
	trim(host, "GiltFillet", v(length, 0.13, 0.12), frame + out * 0.48 - up * 0.22, brass, material.Metal)
	part(host, "EaveBoard", v(length, 0.56, 0.69), frame - out * 0.19 - up * 0.71, lacquer, material.Wood)
end

local function slope(host: Instance, frame: CFrame, base: Vector3, peak: Vector3, curl: number, front: boolean)
	local across, out = frame.RightVector, -frame.LookVector
	local a = frame * v(0, base.Y, base.Z)
	local apex = frame * v(0, peak.Y, peak.Z)
	local b = frame * v(0, math.lerp(base.Y, peak.Y, 0.24), math.lerp(base.Z, peak.Z, 0.44))
	local width = base.X - math.min(base.X * 0.46, (base.X - peak.X) * 0.64)
	local waist = math.lerp(width, peak.X, 0.44)
	pitch(host, across, a, b, width, waist)
	pitch(host, across, b, apex, waist, peak.X)
	eaves(host, a - across * width, a + across * width, out)

	local courses = math.ceil(width / 2)
	for i = 1, courses do
		local offset = across * ((2 * i - 1) / courses - 1)
		local toe = a + offset * width + up * 0.35 + out * 0.56
		local bend = b + offset * waist + up * 0.38
		roll(host, "RoundTile", toe, bend, 0.39, tileRoll)
		roll(host, "RoundTile", bend, apex + offset * peak.X + up * 0.41, 0.39, tileRoll)
		if front then
			local tail = CFrame.fromMatrix(toe - up * 1.14 - out * 1.03, across, up, out)
			trim(host, "RafterTail", v(0.53, 0.48, 1.6), tail, bone, material.Wood)
		end
	end

	for sign = -1, 1, 2 do
		local axis = across * sign
		local start = a + axis * width
		local lip = a + axis * math.lerp(width, base.X, 0.57) + up * (curl * 0.24)
		local tip = a + axis * base.X + up * curl
		local inner = b + axis * waist
		local hip = b + axis * math.lerp(base.X, peak.X, 0.44) + up * (curl * 0.3)
		local cap = apex + axis * peak.X
		facet(host, inner, start, lip)
		facet(host, inner, lip, hip)
		facet(host, hip, lip, tip)
		facet(host, cap, inner, hip)
		eaves(host, start, lip, out)
		eaves(host, lip, tip, out)
		roll(host, "Shoulder", start + up * 0.35, inner + up * 0.38, 0.45, tileRoll)
		roll(host, "Shoulder", inner + up * 0.38, cap + up * 0.4, 0.45, tileRoll)
		roll(host, "WingTile", lip + up * 0.35, hip + up * 0.38, 0.45, tileRoll)
		if sign == 1 then
			-- The neighboring face shares this hip.
			roll(host, "HipRoll", cap + up * 0.47, hip + up * 0.47, 1.12, tileEdge)
			roll(host, "HipRoll", hip + up * 0.47, tip + up * 0.47, 1.12, tileEdge)
			local fin = tip + (tip - hip).Unit * 1.3 + up * 1.22
			roll(host, "GiltToe", tip + up * 0.47, fin, 0.85, brass)
			trim(host, "HipBead", v(0.82, 1.23, 0.82), cf(fin), brass, material.Metal, ball)
		end
	end
end

local function roof(parent: Instance, frame: CFrame, base: Vector3, peak: Vector3, curl: number)
	local host = Kit.model(parent, "Kawara")
	for i = 0, 3 do
		local face = frame * rotate(0, i * math.pi / 2, 0)
		if i % 2 == 0 then
			slope(host, face, base, peak, curl, i == 0)
		else
			slope(host, face, v(base.Z, base.Y, base.X), v(peak.Z, peak.Y, peak.X), curl, false)
		end
	end
	if peak.Z > 0 then
		return
	end
	local ridge = frame * cf(0, peak.Y, 0)
	part(host, "RidgeBed", v(2 * peak.X + 2.4, 1.32, 1.75), ridge * cf(0, 0.45, 0), tileEdge, material.Slate, true)
	trim(host, "RidgeCrown", v(2 * peak.X + 3, 0.72, 0.72), ridge * cf(0, 1.14, 0), brass, material.Metal, cylinder)
	for sign = -1, 1, 2 do
		local foot = ridge * v(sign * (peak.X - 2.7), 1.22, 0)
		local elbow = ridge * v(sign * (peak.X + 0.4), 1.96, 0)
		local top = ridge * v(sign * (peak.X + 1.65), 3.88, 0)
		roll(host, "WhaleTail", foot, elbow, 1.38, bronze)
		roll(host, "WhaleTail", elbow, top, 1.02, brass)
		trim(
			host,
			"EndTile",
			v(0.36, 1.87, 1.87),
			ridge * cf(sign * (peak.X + 1.22), 0.57, 0),
			bronze,
			material.Metal,
			cylinder
		)
	end
end

local function crest(host: Instance, frame: CFrame, d: number)
	trim(host, "Orbit", v(0.09, d, d), frame * side, brass, material.Metal, cylinder)
	trim(host, "Night", v(0.08, d * 0.84, d * 0.84), frame * cf(0, 0, 0.06) * side, navy, material.Metal, cylinder)
	trim(host, "Dawn", v(d * 1.16, d * 0.13, 0.1), frame * cf(0, 0, 0.12), brass, material.Metal, ball)
	trim(host, "Zenith", v(d * 0.13, d * 1.18, 0.11), frame * cf(0, 0, 0.14), brass, material.Metal, ball)
	trim(
		host,
		"Star",
		v(d * 0.42, d * 0.42, 0.09),
		frame * cf(0, 0, 0.16) * rotate(0, 0, math.pi / 4),
		brass,
		material.Metal
	)
end

local function banner(parent: Instance, frame: CFrame, length: number)
	local host = Kit.model(parent, "StarPennant")
	trim(host, "Bar", v(6.4, 0.3, 0.3), frame, brass, material.Metal, cylinder)
	part(host, "Indigo", v(5.2, length, 0.16), frame * cf(0, -length / 2, 0), navy, material.Fabric)
	for sign = -1, 1, 2 do
		trim(host, "Cord", v(0.13, length, 0.19), frame * cf(sign * 2.28, -length / 2, 0), brass, material.Fabric)
		wedge(
			host,
			frame * v(sign * 2.6, -length, 0),
			frame * v(sign * 2.6, -length - 1.42, 0),
			frame * v(0, -length, 0),
			false
		)
	end
	trim(host, "Hem", v(5.18, 0.26, 0.2), frame * cf(0, -length + 0.5, 0), lacquer, material.Fabric)
	crest(host, frame * cf(0, -length * 0.5, 0.12), 3.13)
end

local function lantern(parent: Instance, frame: CFrame, lit: boolean)
	local host = Kit.model(parent, "Pendant")
	trim(host, "Chain", v(0.13, 1.72, 0.13), frame * cf(0, -0.85, 0), ink, material.Metal)
	local center = frame * cf(0, -3.02, 0)
	local shade = trim(host, "Washi", v(1.85, 3.12, 1.85), center, amber, material.Neon, ball)
	for sign = -1, 1, 2 do
		drum(host, "Rim", center * cf(0, 1.37 * sign, 0), 1.2, 0.28, ink)
		drum(host, "Rib", center * cf(0, 0.46 * sign, 0), 1.83, 0.09, cedar)
	end
	trim(host, "SilkTassel", v(0.29, 0.94, 0.29), center * cf(0, -1.87, 0), lacquer, material.Fabric)
	if lit then
		Kit.light(shade, amber, 17, 1.18)
	end
end

local function newel(host: Instance, frame: CFrame)
	part(host, "Newel", v(0.71, 2.94, 0.71), frame * cf(0, 1.47, 0), lacquer, material.Wood, true)
	drum(host, "Cap", frame * cf(0, 3, 0), 1.05, 0.3, brass)
end

local function railing(parent: Instance, frame: CFrame, length: number, count: number, joined: boolean?)
	local span = length / count
	if not joined then
		newel(parent, frame)
	end
	for i = 1, count do
		newel(parent, frame * cf(i * span, 0, 0))
		local host = Kit.model(parent, "Balustrade", true)
		local mid = frame * cf((i - 0.5) * span, 0, 0)
		part(host, "Handrail", v(span - 0.58, 0.41, 0.58), mid * cf(0, 2.46, 0), lacquer, material.Wood, true)
		trim(host, "FootRail", v(span - 0.61, 0.26, 0.36), mid * cf(0, 0.79, 0), cedar, material.Wood)
		for sign = -1, 1, 2 do
			trim(host, "Baluster", v(0.27, 1.58, 0.27), mid * cf(sign * span / 6, 1.62, 0), cypress, material.Wood)
		end
	end
end

local function platform(parent: Instance, origin: CFrame, half: Vector3, approach: number, stair: number, steps: number)
	local host = Kit.model(parent, "Engawa")
	local w, h, d = half.X * 2, half.Y, half.Z * 2
	part(host, "Footing", v(w, 0.46, d), origin * cf(0, 0.23, 0), basalt, material.Slate, true)
	part(host, "Plinth", v(w - 1.36, h - 1.6, d - 1.36), origin * cf(0, h / 2 - 0.34, 0), stone, material.Brick, true)
	part(host, "Sill", v(w - 0.57, 0.59, d - 0.57), origin * cf(0, h - 0.845, 0), cypress, material.Wood, true)
	part(host, "Deck", v(w, 0.55, d), origin * cf(0, h - 0.275, 0), cedar, material.WoodPlanks, true)
	local tread = (approach - half.Z) / steps
	for i = 1, steps do
		local height = h * i / steps
		local z = approach - (i - 0.5) * tread
		part(host, "Step", v(stair * 2, height, tread), origin * cf(0, height / 2, z), stone, material.Limestone, true)
		trim(
			host,
			"Nosing",
			v(stair * 2 + 0.08, 0.12, 0.25),
			origin * cf(0, height - 0.03, z + tread / 2 - 0.19),
			bone,
			material.Limestone
		)
	end

	local deck = origin * cf(0, h, 0)
	local post = stair + 0.71
	local edge = half.X - 1.1
	local front = half.Z - 1.05
	for sign = -1, 1, 2 do
		local x = post * sign
		local bottom = origin * v(x, 0, approach - 0.6)
		local top = deck * v(x, 0, front)
		local cheek = origin * cf(x, h / 2, (approach + half.Z) / 2) * rotate(0, math.pi, 0)
		part(
			host,
			"Cheek",
			v(1.42, h, approach - half.Z),
			cheek,
			basalt,
			material.Slate,
			true,
			false,
			Enum.PartType.Wedge
		)
		beam(host, "Coping", bottom + up * 0.37, top + up * 0.37, 0.74, 0.74, stone, material.Limestone)
		beam(host, "StairRail", bottom + up * 2.46, top + up * 2.46, 0.54, 0.54, lacquer, material.Wood, true)
		newel(host, cf(bottom))
		railing(host, deck * cf(if sign == 1 then post else -edge, 0, front), edge - post, if w > 80 then 3 else 1)
		railing(host, deck * cf(sign * edge, 0, front) * side, front * 2, 3, true)
	end
end

local function screens(
	parent: Instance,
	frame: CFrame,
	count: number,
	pitchWidth: number,
	height: number,
	breakable: boolean
)
	local kick = height * 0.21
	for i = 1, count do
		local host = Kit.model(parent, "Shoji", breakable)
		local base = frame * cf((i - (count + 1) / 2) * pitchWidth, 0, 0)
		local paper = if i % 2 == 0 then rgb(217, 154, 95) else rgb(225, 171, 110)
		part(host, "Paper", v(pitchWidth, height, 0.23), base * cf(0, height / 2, 0), paper, material.Neon, true)
		trim(host, "Kickboard", v(pitchWidth - 0.12, kick, 0.37), base * cf(0, kick / 2, 0), cedar, material.WoodPlanks)
		for sign = -1, 1, 2 do
			trim(
				host,
				"Stile",
				v(0.2, height, 0.46),
				base * cf(sign * (pitchWidth / 2 - 0.1), height / 2, 0),
				cypress,
				material.Wood
			)
			trim(
				host,
				"Muntin",
				v(0.13, height - kick, 0.29),
				base * cf(sign * pitchWidth / 6, (height + kick) / 2, 0),
				cypress,
				material.Wood
			)
		end
		for n = 0, 3 do
			local y = math.lerp(kick, height, n / 4)
			trim(
				host,
				"Kumiko",
				v(pitchWidth - 0.34, if n == 0 then 0.36 else 0.14, 0.4),
				base * cf(0, y, 0),
				cypress,
				material.Wood
			)
		end
	end
end

local function pillar(parent: Instance, frame: CFrame, h: number, round: boolean)
	local host = Kit.model(parent, "TimberPillar", true)
	part(host, "Shoe", v(2.27, 0.64, 2.27), frame * cf(0, 0.32, 0), basalt, material.Slate)
	local center = frame * cf(0, h / 2, 0)
	if round then
		part(host, "Column", v(h, 1.61, 1.61), center * vertical, lacquer, material.Wood, true, false, cylinder)
	else
		part(host, "Column", v(1.58, h, 1.58), center, cypress, material.Wood, true)
	end
	drum(host, "Socket", frame * cf(0, 1, 0), 2.05, 0.81, ink)
	drum(host, "Collar", frame * cf(0, 1.49, 0), 2.07, 0.19, brass)
	drum(host, "Neck", frame * cf(0, h - 0.55, 0), 1.98, 0.33, brass)
	part(host, "Capital", v(2.51, 0.72, 2.51), frame * cf(0, h, 0), lacquer, material.Wood)
end

local function trusses(
	parent: Instance,
	base: CFrame,
	line: { number },
	postZ: number,
	height: number,
	deep: number,
	hall: boolean
)
	local host = Kit.model(parent, "TimberFrame")
	local endX = line[#line]
	local head = base * cf(0, height, 0)
	part(host, "Ceiling", v(endX * 2 + 2, 0.52, postZ * 2 + 2), head * cf(0, 1, 0), cypress, material.WoodPlanks)
	for sign = -1, 1, 2 do
		local row = head * cf(0, 0, sign * postZ)
		part(host, "TieBeam", v(endX * 2 + 3.25, 1.16, 1.43), row * cf(0, -0.62, 0), cypress, material.Wood)
		trim(host, "Inlay", v(endX * 2 + 3.29, 0.23, 1.48), row * cf(0, -0.66, 0), bone, material.Wood)
		part(
			host,
			"SideBeam",
			v(1.34, 1.05, postZ * 2 + 2.72),
			head * cf(sign * endX, -0.49, 0),
			lacquer,
			material.Wood
		)
		pillar(host, base * cf(sign * endX, 0, 0), height - 1.44, hall)
		for _, x in line do
			pillar(host, base * cf(x, 0, sign * postZ), height - 1.44, hall)
			local joint = row * cf(x, 0, 0)
			part(host, "Bracket", v(4.81, 0.74, 1.87), joint * cf(0, -0.02, 0), lacquer, material.Wood)
			beam(
				host,
				"Rafter",
				joint * v(0, 0.71, -sign * 1.6),
				joint * v(0, -0.89, sign * (deep - postZ - 0.28)),
				0.76,
				0.76,
				cedar,
				material.Wood
			)
			if sign == 1 then
				for s = -1, 1, 2 do
					beam(
						host,
						"Corbel",
						joint * v(s * 0.6, -3.3, 0),
						joint * v(s * 3.1, -1.15, 0),
						0.5,
						0.5,
						lacquer,
						material.Wood
					)
				end
			end
		end
	end
	for _, x in line do
		part(host, "CrossBeam", v(1.22, 1.04, 2 * postZ + 1.87), head * cf(x, 0.38, 0), cedar, material.Wood)
	end
end

local function belfry(parent: Instance, origin: CFrame)
	local host = Kit.model(parent, "BellGallery")
	local base = origin * cf(0, 29, 0)
	part(host, "Gallery", v(57.5, 1.26, 16.35), base * cf(0, -0.63, 0), cypress, material.WoodPlanks, true)
	trim(host, "Lip", v(57.62, 0.25, 16.46), base * cf(0, -0.31, 0), brass, material.Metal)
	part(host, "Ceiling", v(50, 1.18, 14.82), base * cf(0, 10.13, 0), cedar, material.WoodPlanks)
	for sign = -1, 1, 2 do
		local row = base * cf(0, 0, sign * 6.5)
		part(host, "Plate", v(52, 0.84, 1.6), row * cf(0, 9.33, 0), cypress, material.Wood)
		part(host, "Sill", v(49, 0.87, 1.46), row * cf(0, 0.44, 0), lacquer, material.Wood)
		part(host, "SideRafter", v(8.2, 0.83, 0.93), base * cf(sign * 27.5, 9.88, 0), cedar, material.Wood)
		for _, x in { -24, -7.5, 7.5, 24 } do
			part(host, "Pier", v(1.34, 9.6, 1.35), row * cf(x, 4.8, 0), lacquer, material.Wood, true)
			part(host, "Bracket", v(3.08, 0.77, 2.53), row * cf(x, 8.72, 0), cedar, material.Wood)
			part(host, "Rafter", v(0.93, 0.83, 7.9), row * cf(x, 9.88, sign * 3.44), cedar, material.Wood)
		end
		for s = -1, 1, 2 do
			screens(host, row * cf(15.75 * s, 0, 0), 2, 8.25, 9.27, false)
		end
		screens(host, base * cf(sign * 24, 0, 0) * side, 1, 13, 9.62, false)
	end
	part(host, "Radiance", v(15, 9.4, 0.32), base * cf(0, 4.7, -6.5), rgb(217, 144, 81), material.Neon, true)
	local bell = Kit.model(host, "StarfallBell")
	local center = base * cf(0, 4.9, 0)
	drum(bell, "Yoke", center * cf(0, 4.03, 0), 0.86, 2.27, ink)
	trim(bell, "Crown", v(5.77, 2.39, 5.77), center * cf(0, 2.14, 0), bronze, material.Metal, ball)
	part(bell, "Bell", v(4.36, 5.77, 5.77), center * vertical, bronze, material.Metal, true, false, cylinder)
	drum(bell, "Lip", center * cf(0, -2.2, 0), 6.47, 0.54, bronze)
	drum(bell, "SoundBow", center * cf(0, -2.54, 0), 6.89, 0.23, brass)
	for sign = -1, 1, 2 do
		drum(bell, "Band", center * cf(0, sign * 1.63, 0), 5.94, 0.18, brass)
	end
	crest(bell, center * cf(0, 0, 2.89), 2.45)
	roof(host, origin, v(32, 39.4, 14), v(15.5, 48.5, 0), 2.14)
end

local function mainHall(parent: Instance)
	local hall = Kit.model(parent, "StarfallHall")
	local origin = cf(0, 0, -82)
	local deck = origin * cf(0, 4, 0)
	platform(hall, origin, v(48, 4, 20), 30, 14, 8)
	trusses(hall, deck, { -42, -28, -14, 14, 28, 42 }, 15.5, 14.9, 24, true)
	local host = Kit.model(hall, "ScreenGallery")
	local plaque = origin * cf(0, 16.93, 16.19)
	part(host, "Cartouche", v(10.5, 3.56, 0.43), plaque, brass, material.Metal)
	trim(host, "Enamel", v(10.04, 3.12, 0.25), plaque * cf(0, 0, 0.18), navy, material.Wood)
	crest(host, plaque * cf(0, 0, 0.345), 2.42)
	for sign = -1, 1, 2 do
		trim(host, "Ray", v(2.61, 0.16, 0.15), plaque * cf(sign * 3.05, 0, 0.35), brass, material.Metal)
		local row = deck * cf(0, 0, 10 * sign)
		part(host, "Transom", v(75.9, 3.37, 0.83), row * cf(0, 13.1, 0), bone, material.Limestone)
		part(host, "Lintel", v(76.8, 0.68, 1.04), row * cf(0, 11.55, 0), cypress, material.Wood)
		for s = -1, 1, 2 do
			screens(host, row * cf(22.5 * s, 0, 0), 4, 7.5, 11.51, true)
			screens(host, deck * cf(sign * 37.5, 0, s * 7.5) * side, 1, 5, 11.51, true)
			part(host, "Jamb", v(0.85, 15, 1.13), row * cf(7.5 * s, 7.5, 0), lacquer, material.Wood, true, true)
			for _, x in { 22.5, 37.5 } do
				part(host, "KingPost", v(0.72, 4.28, 1.03), row * cf(x * s, 13.55, 0), cypress, material.Wood)
			end
		end
		part(host, "Return", v(0.81, 3.36, 20), deck * cf(37.5 * sign, 13.09, 0), cypress, material.Wood)
		banner(hall, origin * cf(21 * sign, 18.02, 16.3), 8.55)
		lantern(hall, origin * cf(8.86 * sign, 17.9, 15.53), true)
		lantern(hall, origin * cf(35 * sign, 17.9, 15.53), false)
	end
	roof(hall, origin, v(52, 18.9, 24), v(28, 28.4, 7.5), 3.14)
	belfry(hall, origin)
end

local function eastDojo(parent: Instance)
	local dojo = Kit.model(parent, "EastDojo")
	local origin = cf(92, 0, -1) * rotate(0, -math.pi / 2, 0)
	local deck = origin * cf(0, 2.5, 0)
	platform(dojo, origin, v(32, 2.5, 18), 26, 16, 5)
	trusses(dojo, deck, { -28, -15, 15, 28 }, 14, 12, 21, false)
	local floor = Kit.model(dojo, "Tatami")
	trim(floor, "Binding", v(40.41, 0.08, 20.41), deck * cf(0, 0.04, 0), navy, material.Fabric)
	for u = 0, 3 do
		for w = 0, 3 do
			local straw = if (u + w) % 2 == 0 then rgb(186, 160, 113) else rgb(199, 178, 131)
			trim(
				floor,
				"RushMat",
				v(9.8, 0.08, 4.83),
				deck * cf(10 * u - 15, 0.09, 5 * w - 7.5),
				straw,
				material.Fabric
			)
		end
	end
	local rear = deck * cf(0, 0, -14)
	local alcove = Kit.model(dojo, "Alcove", true)
	part(alcove, "Back", v(13, 11.25, 0.63), rear * cf(0, 5.62, 0), cypress, material.WoodPlanks, true)
	trim(alcove, "Scroll", v(7.59, 9.56, 0.19), rear * cf(0, 5.63, 0.37), navy, material.Fabric)
	crest(alcove, rear * cf(0, 5.9, 0.49), 4.86)
	for sign = -1, 1, 2 do
		screens(dojo, rear * cf(10.75 * sign, 0, 0), 1, 8.5, 11.2, true)
		screens(dojo, rear * cf(21.5 * sign, 0, 0), 1, 13, 11.2, true)
		roll(
			alcove,
			"Mount",
			rear * v(-4.33, 5.63 + sign * 4.79, 0.62),
			rear * v(4.33, 5.63 + sign * 4.79, 0.62),
			0.31,
			brass
		)
		banner(dojo, origin * cf(21.5 * sign, 13.69, 14.8), 5.91)
		lantern(dojo, origin * cf(10.41 * sign, 13.63, 14), true)
	end
	roof(dojo, origin, v(36, 14.5, 21), v(17, 25.5, 0), 2.51)
end

function Campus.build(parent: Instance)
	mainHall(parent)
	eastDojo(parent)
end

return Campus

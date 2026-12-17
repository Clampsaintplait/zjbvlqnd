--!strict
local Rig = require(game:GetService("ServerStorage").Builders.Rig)
local Costume = {}

local v, cf, rgb = Vector3.new, CFrame.new, Color3.fromHex
local FABRIC, METAL, GLOW = Enum.Material.Fabric, Enum.Material.Metal, Enum.Material.Neon
local SMOOTH, ROUND, DRUM = Enum.Material.SmoothPlastic, Enum.PartType.Ball, Enum.PartType.Cylinder
local INK, BRASS, HONEY, SILK = rgb("181829"), rgb("C78742"), rgb("FFD27A"), rgb("FFF0D3")
local SIDES = { -1, 1 }
local FACE_ON = CFrame.Angles(0, math.pi / 2, 0)

type Body = {
	attire: Model,
	head: BasePart,
	torso: BasePart,
	arms: { [number]: BasePart },
	legs: { [number]: BasePart },
}
type Add = (string, CFrame, Vector3, Color3, Enum.Material?, Enum.PartType?) -> Part

local function mount(parent: Model, anchor: BasePart): Add
	return function(name, frame, size, tint, material, shape)
		return Rig.detail(parent, anchor, name, frame, size, tint, material or SMOOTH, shape)
	end
end

local function at(x: number, y: number, z: number, roll: number, pitch: number?, yaw: number?): CFrame
	return cf(x, y, z) * CFrame.Angles(math.rad(pitch or 0), math.rad(yaw or 0), math.rad(roll))
end

-- A fold's broad edge is at +Y; side chooses which lower corner carries the point.
local FOLD = {
	[-1] = CFrame.fromMatrix(Vector3.zero, Vector3.zAxis, Vector3.xAxis, Vector3.yAxis),
	[1] = CFrame.fromMatrix(Vector3.zero, -Vector3.zAxis, -Vector3.xAxis, Vector3.yAxis),
}
local function fold(
	add: Add,
	name: string,
	frame: CFrame,
	size: Vector3,
	tint: Color3,
	side: number,
	material: Enum.Material?
)
	add(name, frame * FOLD[side], v(size.Z, size.X, size.Y), tint, material, Enum.PartType.Wedge)
end

local function pleat(add: Add, name: string, frame: CFrame, size: Vector3, tint: Color3, material: Enum.Material?)
	for _, s in SIDES do
		fold(add, name, frame * cf(s * size.X / 4, 0, 0), v(size.X / 2, size.Y, size.Z), tint, -s, material)
	end
end

local function dye(body: Body, skin: Color3, coat: Color3, pants: Color3, cloth: Enum.Material)
	body.head.Color, body.head.Material = skin, SMOOTH
	body.torso.Color, body.torso.Material = coat, cloth
	for _, s in SIDES do
		local arm, leg = body.arms[s], body.legs[s]
		arm.Color, arm.Material = coat, cloth
		leg.Color, leg.Material = pants, cloth
	end
end

local function uniform(body: Body, skin: Color3, coat: Color3, pants: Color3, boot: Color3, braid: Color3): (Add, Add)
	dye(body, skin, coat, pants, FABRIC)
	for _, s in SIDES do
		local arm, leg = mount(body.attire, body.arms[s]), mount(body.attire, body.legs[s])
		arm("Palm", cf(0.006 * s, -0.84, 0), v(1.016, 0.34, 1.022), skin)
		leg("Boot", cf(0.02 * s, -0.72, -0.065), v(1.024, 0.56, 1.17), boot)
		leg("Spat", cf(0.035 * s, -0.45, -0.014), v(1.05, 0.12, 1.085), braid)
	end
	return mount(body.attire, body.head), mount(body.attire, body.torso)
end

local function face(head: Add, iris: Color3, expression: number, smile: number)
	for _, s in SIDES do
		local x = s * 0.263
		head("Eye", cf(x, -0.062, -0.556), v(0.18, 0.2, 0.052), INK)
		head("Iris", cf(x, -0.096, -0.593), v(0.115, 0.085, 0.033), iris)
		head("Catchlight", cf(x - 0.036, -0.02, -0.598), v(0.05, 0.05, 0.035), SILK)
		head("Lash", at(x, 0.044, -0.585, s * expression), v(0.264, 0.061, 0.056), INK)
	end
	head("Mouth", at(0.025, -0.3, -0.556, smile), v(0.17, 0.043, 0.038), rgb("552D35"))
end

local function star(add: Add, frame: CFrame, width: number, tint: Color3, material: Enum.Material)
	for _, s in SIDES do
		local p = frame * at(0, s * width * 0.225, 0, if s == 1 then 180 else 0)
		pleat(add, "NorthStar", p, v(width * 0.39, width * 0.45, 0.075), tint, material)
	end
	add("Equator", frame, v(width * 0.8, 0.076, 0.098), tint, material)
end

local function mira(body: Body, risen: boolean)
	local sea, deep, violet = rgb("107E80"), rgb("123A51"), rgb("8251CF")
	local hair, copper, foam = rgb("632835"), rgb("AD4937"), rgb("69F7EF")
	local moon = if risen then GLOW else METAL
	local light = if risen then GLOW else SMOOTH
	local head, coat = uniform(body, rgb("DD926D"), sea, rgb("252243"), deep, violet)
	face(head, foam, 11, 7)
	head("AuburnCrown", cf(0, 0.4, 0.024), v(1.4, 0.45, 1.31), hair)
	head("Nape", cf(0, 0.02, 0.5), v(1.35, 0.94, 0.36), hair)
	head("WindKnot", cf(0.29, 0.76, 0.37), v(0.81, 0.81, 0.81), hair, SMOOTH, ROUND)
	head("KnotBand", at(0.29, 0.77, 0.37, 67), v(0.132, 0.84, 0.84), BRASS, METAL, DRUM)
	fold(head, "Swoop", at(-0.2, 0.35, -0.605, -17), v(0.95, 0.39, 0.21), copper, -1)
	fold(head, "Fringe", at(0.43, 0.305, -0.59, 12), v(0.45, 0.48, 0.21), hair, 1)
	for _, s in SIDES do
		head("Temple", cf(s * 0.638, 0.1, -0.02), v(0.19, 0.83, 1.11), hair)
		fold(head, "TempleCurl", at(s * 0.664, -0.08, -0.54, 9 * s), v(0.249, 0.85, 0.24), copper, s)
		head("LunarBand", at(s * 0.708, 0.368, -0.075, 0, -9), v(0.089, 0.107, 1.26), BRASS, METAL)
	end
	for i = 0, 8 do
		local t, weave = i / 8, if i % 2 == 0 then 1 else -1
		local diameter = 0.51 - t * 0.19
		local bend = t * math.pi / 2
		local x = 0.27 - (1.54 + 0.05 * weave) * math.sin(bend)
		local y = -0.86 + (1.54 + 0.05 * weave) * math.cos(bend)
		head(
			"WindBraid",
			cf(x, y, 0.79 + t * 0.34),
			v(diameter, diameter, diameter),
			if weave == 1 then hair else copper,
			SMOOTH,
			ROUND
		)
	end
	head("BraidTie", at(-1.25, -0.91, 1.14, 111), v(0.16, 0.33, 0.33), HONEY, METAL, DRUM)
	fold(head, "Flyaway", at(-1.38, -1.123, 1.22, -23), v(0.4, 0.565, 0.28), copper, -1)
	head("ShortBraid", at(0.55, 0.331, 0.672, 112, -12), v(0.558, 0.271, 0.271), hair, SMOOTH, DRUM)
	head("ShortBraid", at(0.706, 0.002, 0.754, 121, -12), v(0.458, 0.242, 0.242), copper, SMOOTH, DRUM)
	head("ShortBraid", at(0.922, -0.295, 0.823, 132, -12), v(0.448, 0.22, 0.22), hair, SMOOTH, DRUM)
	head("SunBead", at(1.033, -0.396, 0.844, 132, -12), v(0.118, 0.255, 0.255), HONEY, METAL, DRUM)
	for i = -2, 2 do
		local theta = i * 28
		local x, y = math.sin(math.rad(theta)), math.cos(math.rad(theta))
		head(
			"Crescent",
			at(0.673 * x, 0.993 - 0.673 * y, -0.765, theta),
			v(0.332, 0.134 - 0.019 * math.abs(i), 0.134 - 0.02 * math.abs(i)),
			HONEY,
			moon
		)
	end
	for _, s in SIDES do
		fold(head, "MoonTip", at(s * 0.65, 0.934, -0.765, 180 + 12 * s), v(0.148, 0.454, 0.075), HONEY, s, moon)
	end
	star(head, cf(0, 0.785, -0.788), 0.53, foam, light)
	coat("VioletSash", cf(0, -0.687, 0), v(2.056, 0.302, 1.107), violet, FABRIC)
	coat("CompassBuckle", at(0.324, -0.69, -0.597, 45), v(0.257, 0.257, 0.109), HONEY, METAL)
	local pennant = at(-0.634, -1.13, -0.613, -17, 9)
	coat("Pennant", pennant, v(0.287, 0.965, 0.114), violet, FABRIC)
	coat("PennantWeight", pennant * cf(0, -0.447, 0), v(0.305, 0.138, 0.146), HONEY, METAL)
	coat("SeaCollar", cf(0, 0.86, 0.03), v(1.92, 0.37, 1.35), deep, FABRIC)
	for _, s in SIDES do
		local arm = mount(body.attire, body.arms[s])
		arm("SailorCuff", cf(s * 0.023, -0.465, 0), v(1.07, 0.424, 1.08), deep, FABRIC)
		arm("CuffLight", cf(s * 0.039, -0.53, 0), v(1.096, 0.104, 1.103), foam, light)
		arm("Epaulet", at(s * 0.039, 0.897, 0, -7 * s), v(1.09, 0.364, 1.126), violet, FABRIC)
		arm("GiltEpaulet", at(s * 0.063, 0.781, 0, -7 * s), v(1.118, 0.081, 1.15), HONEY, METAL)
		coat("Lapel", at(0.425 * s, 0.476, -0.584, -s * 44), v(0.18, 1.029, 0.206), foam, light)
		local tail = at(s * 0.585, -1.364, 0.83, s * 11, -14)
		coat("Swell", tail, v(0.803, 1.638, 0.143), sea, FABRIC)
		coat("Wake", tail * cf(0, -0.706, 0), v(0.817, 0.199, 0.17), violet, FABRIC)
		fold(coat, "TailFlare", tail * cf(s * 0.116, -1.005, 0), v(0.588, 0.44, 0.126), deep, s, FABRIC)
	end
	star(coat, cf(0, -0.035, -0.707), 0.885, HONEY, moon)
	star(coat, cf(0.236, 0.118, 0.528), 1.206, foam, light)
end

local function rook(body: Body, risen: boolean)
	local coal, slate, hair = rgb("252431"), rgb("424152"), rgb("111529")
	local red, garnet, bone = rgb("BC223B"), rgb("781932"), rgb("FFFAEB")
	local heat = if risen then rgb("FF3D25") else rgb("FFAB3C")
	local head, coat = uniform(body, INK, coal, rgb("292438"), INK, BRASS)
	head("BlueBlackHair", cf(0, 0.352, 0.066), v(1.46, 0.52, 1.33), hair)
	head("Undercut", cf(0, 0.015, 0.491), v(1.381, 0.973, 0.422), hair)
	head("BoundCord", at(0.06, 0.578, 0.6, 0, 16), v(0.74, 0.18, 0.395), red, FABRIC)
	head("Topknot", at(0.05, 0.715, 0.628, -12, 23), v(0.554, 0.42, 0.517), hair)
	head("FurnaceFace", cf(0, -0.003, -0.58), v(1.235, 0.929, 0.22), INK)
	head("KilnPlate", cf(0, 0.342, -0.656), v(1.206, 0.31, 0.235), bone)
	head("Mandible", cf(0, -0.286, -0.671), v(0.756, 0.367, 0.254), bone)
	head("EmberSeal", at(0, 0.379, -0.82, 45), v(0.222, 0.222, 0.1), heat, GLOW)
	for i = -1, 1 do
		head("Grille", cf(i * 0.145, -0.279, -0.809), v(0.074, 0.224 - 0.045 * math.abs(i), 0.04), coal)
	end
	for _, s in SIDES do
		head("ShavedSide", cf(s * 0.632, 0.052, 0.043), v(0.173, 0.88, 1.092), hair)
		fold(head, "FlameLock", at(s * 0.42, 0.664, -0.1, 180 - 28 * s, 16), v(0.584, 0.621, 0.91), hair, -s)
		fold(head, "RakedLock", at(s * 0.709, 0.427, 0.276, 180 - 41 * s, 22), v(0.401, 0.664, 0.681), INK, -s)
		fold(head, "TemplePlate", at(s * 0.596, -0.079, -0.591, s * 8), v(0.187, 0.711, 0.407), bone, -s)
		head("Brow", at(s * 0.326, 0.209, -0.768, s * 19), v(0.62, 0.145, 0.177), bone)
		head("CoalEye", at(s * 0.292, 0.023, -0.722, s * 19), v(0.35, 0.073, 0.058), heat, GLOW)
		fold(head, "Cheekbone", at(s * 0.472, -0.205, -0.748, s * 13), v(0.342, 0.373, 0.151), bone, -s)
		local cord = at(0.433 + s * 0.181, 0.129, 0.904, 37 + s * 14, -15)
		head("TrailingTie", cord, v(0.106, 1.264, 0.111), red, FABRIC)
		head("CordWeight", cord * cf(0, -0.647, 0), v(0.148, 0.216, 0.144), HONEY, METAL)
	end
	coat("CinderGorget", cf(0, 0.881, -0.009), v(2.058, 0.367, 1.36), garnet, FABRIC)
	coat("Mantle", at(-0.569, 0.807, -0.02, -9), v(2.283, 0.301, 1.415), red, FABRIC)
	local cape = at(-1.118, -0.421, 0.942, -15, -13)
	coat("HalfCape", cape, v(1.394, 2.698, 0.148), red, FABRIC)
	coat("KilnCrest", cape * at(0, 0.409, 0.089, 45), v(0.592, 0.592, 0.077), HONEY, METAL)
	coat("KilnInset", cape * at(0, 0.409, 0.134, 45), v(0.426, 0.426, 0.071), garnet)
	pleat(coat, "Flame", cape * at(0, 0.466, 0.177, 180), v(0.232, 0.389, 0.057), heat, GLOW)
	coat("MantleBraid", cape * cf(0, -1.222, 0), v(1.403, 0.104, 0.181), HONEY, METAL)
	fold(coat, "CapeTail", cape * cf(-0.01, -1.658, 0), v(1.346, 0.658, 0.134), garnet, -1, FABRIC)
	coat("Smelter", cf(0.507, 0.102, 0.573), v(0.805, 0.913, 0.173), INK, METAL)
	for i = -1, 1 do
		coat("Vent", at(0.505, 0.096 + 0.222 * i, 0.679, -12), v(0.555, 0.085, 0.067), heat, GLOW)
	end
	coat("Fauld", cf(0, -0.742, 0), v(2.052, 0.368, 1.125), slate, METAL)
	pleat(coat, "Keel", cf(0, 0.217, -0.622), v(0.454, 0.629, 0.139), INK, METAL)
	coat("SunLatch", at(-0.676, 0.658, -0.811, 45), v(0.366, 0.366, 0.171), HONEY, METAL)
	for _, s in SIDES do
		local arm, leg = mount(body.attire, body.arms[s]), mount(body.attire, body.legs[s])
		arm("Pauldron", at(s * 0.11, 0.852, 0, -11 * s), v(1.172, 0.515, 1.218), if s == -1 then red else slate, METAL)
		arm("FurnaceLip", at(s * 0.147, 0.638, 0, -11 * s), v(1.192, 0.103, 1.237), HONEY, METAL)
		arm("KilnDoor", at(s * 0.692, 0.773, 0, -11 * s), v(0.138, 0.43, 0.43), INK, METAL, DRUM)
		arm("FurnacePin", at(s * 0.779, 0.756, 0, -11 * s), v(0.067, 0.179, 0.179), heat, GLOW, DRUM)
		arm("Vambrace", cf(s * 0.053, -0.357, 0), v(1.102, 0.664, 1.185), slate, METAL)
		arm("CrucibleBand", cf(s * 0.065, -0.503, 0), v(1.138, 0.108, 1.203), heat, GLOW)
		leg("KneeShield", at(s * 0.079, 0.014, -0.57, s * 12), v(0.728, 0.507, 0.157), slate, METAL)
		leg("Scorch", at(s * 0.079, 0.062, -0.655, s * 12), v(0.472, 0.071, 0.049), BRASS, METAL)
		coat("Breastplate", at(s * 0.514, 0.17, -0.565, s * 24), v(0.861, 0.566, 0.14), slate, METAL)
		coat("FireChannel", at(s * 0.471, -0.066, -0.651, s * 24), v(0.961, 0.094, 0.07), heat, GLOW)
		if risen then
			fold(
				coat,
				"ScarletPlume",
				at(s * 1.865, 1.35, 0.465, 180 - 19 * s),
				v(0.59, 1.238, 0.173),
				rgb("F62635"),
				-s,
				GLOW
			)
			fold(coat, "Flare", at(s * 2.146, 1.007, 0.396, 180 - 37 * s), v(0.36, 0.8, 0.127), heat, -s, GLOW)
			arm("CoalSpark", at(s * 0.791, 0.01, 0.194, 45), v(0.22, 0.22, 0.214), red, GLOW)
		end
	end
	coat("HeartCoal", at(0, -0.316, -0.716, 45), v(0.352, 0.352, 0.111), HONEY, GLOW)
end

local function kite(body: Body, risen: boolean)
	local mint, aqua, night = rgb("69E3C5"), rgb("2C998F"), rgb("21294C")
	local blue, cobalt, bronze = rgb("325ED9"), rgb("203595"), rgb("BE713B")
	local beat = if risen then rgb("FFB72B") else HONEY
	local pulse = if risen then GLOW else SMOOTH
	local head, coat = uniform(body, rgb("B97052"), mint, night, mint, bronze)
	face(head, rgb("FFBD49"), -5, 12)
	head("Bob", cf(0, 0.419, 0.049), v(1.445, 0.414, 1.351), blue)
	head("Underwave", cf(0, -0.003, 0.503), v(1.42, 0.961, 0.417), cobalt)
	fold(head, "BreakingWave", at(0.026, 0.584, 0.456, 153), v(0.862, 0.581, 0.55), blue, 1)
	fold(head, "Whorl", at(-0.095, 0.222, 0.721, -27), v(1.211, 0.502, 0.111), rgb("4675F9"), -1)
	head("Break", at(-0.202, 0.565, -0.116, 11), v(1.166, 0.353, 1.116), blue)
	fold(head, "Wave", at(0.139, 0.382, -0.639, 15), v(1.075, 0.513, 0.256), cobalt, 1)
	fold(head, "Surf", at(0.074, 0.531, -0.731, -5), v(1.04, 0.391, 0.129), blue, -1)
	fold(head, "Curl", at(-0.5, 0.219, -0.589, -14), v(0.404, 0.516, 0.198), blue, -1)
	head("Headband", at(0, 0.719, 0.096, 0, -9), v(1.287, 0.109, 0.231), bronze, METAL)
	for _, s in SIDES do
		head("SideWave", at(s * 0.655, 0.067, 0.014, s * 7), v(0.281, 0.923, 1.161), cobalt)
		fold(head, "Flip", at(s * 0.583, -0.197, 0.494, 23 * s), v(0.636, 0.739, 0.545), blue, s)
		head("Yoke", at(s * 0.731, 0.492, 0.085, s * 24), v(0.134, 0.572, 0.225), bronze, METAL)
		head("EarPad", cf(s * 0.799, 0.015, -0.027), v(0.222, 0.812, 0.812), night, SMOOTH, DRUM)
		head("Headphone", cf(s * 0.954, 0.015, -0.027), v(0.153, 0.702, 0.702), bronze, METAL, DRUM)
		head("Resonator", cf(s * 1.046, 0.015, -0.027), v(0.058, 0.485, 0.485), beat, pulse, DRUM)
		head("Monitor", cf(s * 1.085, 0.015, -0.027), v(0.035, 0.262, 0.262), night, SMOOTH, DRUM)
	end
	coat("CroppedRib", cf(0, -0.322, 0), v(2.057, 0.213, 1.106), aqua, FABRIC)
	coat("BaseLayer", cf(0, -0.721, 0), v(2.032, 0.589, 1.069), night, FABRIC)
	coat("TrackBelt", cf(0, -0.835, 0), v(2.074, 0.119, 1.097), beat, pulse)
	coat("StandCollar", cf(0, 0.862, 0.023), v(1.834, 0.32, 1.28), night, FABRIC)
	coat("Soundboard", cf(0, 0.234, 0.559), v(1.775, 0.847, 0.136), night, FABRIC)
	local panel = at(-0.161, 0.211, -0.541, 11)
	coat("ChestPanel", panel, v(1.552, 0.618, 0.114), night, FABRIC)
	for i, height in { 0.24, 0.466, 0.753, 0.321, 0.538 } do
		coat("Equalizer", cf((i - 3) * 0.253, 0.228, 0.644), v(0.136, height, 0.063), beat, pulse)
	end
	local beats =
		{ v(-0.66, 0, 0), v(-0.314, 0, 0), v(-0.176, 0.192, 0), v(0.061, -0.19, 0), v(0.231, 0, 0), v(0.659, 0, 0) }
	for i = 1, #beats - 1 do
		local delta = beats[i + 1] - beats[i]
		local middle = (beats[i + 1] + beats[i]) / 2
		local angle = math.deg(math.atan2(delta.Y, delta.X))
		coat(
			"Pulse",
			panel * at(middle.X, middle.Y, -0.073 - i % 2 * 0.009, angle),
			v(delta.Magnitude + 0.052, 0.082, 0.057),
			beat,
			pulse
		)
	end
	for _, s in SIDES do
		local arm, leg = mount(body.attire, body.arms[s]), mount(body.attire, body.legs[s])
		arm("BomberPuff", at(0.061 * s, 0.548, 0, -s * 4), v(1.119, 1.003, 1.122), mint, FABRIC)
		arm("VarsityStripe", at(0.089 * s, 0.46, 0, -s * 4), v(1.134, 0.147, 1.148), SILK)
		arm("Gauntlet", cf(0.063 * s, -0.357, 0), v(1.117, 0.79, 1.194), night)
		arm("AmpCuff", cf(0.089 * s, -0.092, 0), v(1.151, 0.177, 1.227), bronze, METAL)
		arm("BeatBand", cf(0.101 * s, -0.601, 0), v(1.158, 0.111, 1.253), beat, GLOW)
		arm("Driver", cf(0.662 * s, -0.391, 0), v(0.153, 0.871, 0.871), bronze, METAL, DRUM)
		arm("Subwoofer", cf(0.75 * s, -0.391, 0), v(0.109, 0.622, 0.622), night, SMOOTH, DRUM)
		arm("Charge", cf(0.815 * s, -0.391, 0), v(0.062, 0.397, 0.397), beat, GLOW, DRUM)
		leg("Sole", cf(0.038 * s, -0.928, -0.067), v(1.047, 0.138, 1.191), SILK)
		leg("TrainerWing", at(0.077 * s, -0.68, -0.662, 15 * s), v(0.467, 0.117, 0.065), night)
		leg("TrackStripe", at(0.366 * s, 0.29, -0.525, -12 * s), v(0.126, 1.154, 0.075), mint, FABRIC)
		if risen then
			for i = 1, 2 do
				arm(
					"SoundWave",
					at(s * (0.864 + i * 0.147), -0.391, 0, 0, 45),
					v(0.073, 0.625 / i, 0.625 / i),
					beat,
					GLOW
				)
			end
		end
	end
end

local function vesper(body: Body)
	local jade, shade, ink = rgb("23816A"), rgb("17493D"), rgb("16222E")
	local gold, paper = rgb("FFAF30"), rgb("FFFAE9")
	local head, coat = uniform(body, rgb("D48C68"), jade, ink, shade, gold)
	face(head, gold, 5, 0)
	head("SilkHair", cf(0, 0.252, -0.018), v(1.34, 0.324, 1.162), ink)
	head("InkFall", cf(0, -0.194, 0.525), v(1.413, 1.191, 0.316), ink)
	fold(head, "Shroud", at(-0.274, 0.03, -0.609, -7), v(0.728, 0.665, 0.163), ink, -1)
	local brim = at(0, 0.276, 0, -5, 3)
	local apothem, height = 1.383, 0.957
	local slope = v(0, -height, -apothem)
	local facet = CFrame.fromMatrix(v(0, height / 2, -apothem / 2), Vector3.xAxis, slope.Unit)
	local chord = 2 * apothem * math.tan(math.pi / 8)
	for i = 0, 7 do
		local rib = brim * CFrame.Angles(0, i * math.pi / 4, 0)
		pleat(
			head,
			"ParasolFold",
			rib * facet,
			v(chord, slope.Magnitude, 0.072),
			if i % 2 == 0 then shade else rgb("2A6954"),
			FABRIC
		)
		head("GiltBrim", rib * cf(0, -0.02, -apothem), v(chord - 0.035, 0.091, 0.108), gold, METAL)
	end
	head("CopperFinial", brim * at(0, height, 0, 45), v(0.221, 0.221, 0.221), HONEY, METAL)
	for _, s in SIDES do
		head("Sidelock", at(s * 0.61, -0.164, -0.108, s * 5), v(0.242, 0.923, 0.978), ink)
		local knot = brim * cf(s * 1.294, 0, -0.658)
		head("DaylilyCord", knot * cf(0, -0.215, 0), v(0.055, 0.422, 0.055), BRASS)
		head("DaylilyBud", knot * cf(0, -0.43, 0), v(0.187, 0.187, 0.187), gold, SMOOTH, ROUND)
		pleat(head, "DaylilyTassel", knot * at(0, -0.672, 0, 180), v(0.212, 0.406, 0.125), gold, FABRIC)
		local arm = mount(body.attire, body.arms[s])
		arm("HaoriShoulder", at(s * 0.054, 0.847, 0, -s * 8), v(1.131, 0.497, 1.164), shade, FABRIC)
		arm("ShoulderPipe", at(s * 0.076, 0.662, 0, -s * 8), v(1.154, 0.064, 1.179), HONEY, METAL)
		arm("FoldedSleeve", cf(0.042 * s, -0.315, 0), v(1.1, 0.737, 1.129), shade, FABRIC)
		arm("GoldCuff", cf(0.056 * s, -0.532, 0), v(1.124, 0.09, 1.157), HONEY, METAL)
		local skirt = at(0.551 * s, -1.323, 0.485, 11 * s, -9)
		coat("JadeTrain", skirt, v(0.829, 1.822, 0.623), shade, FABRIC)
		fold(coat, "Brocade", skirt * cf(0, -0.225, 0.343), v(0.762, 1.224, 0.118), jade, s, FABRIC)
		fold(coat, "Haori", at(0.573 * s, -1.127, -0.568, 7 * s, 6), v(0.857, 1.498, 0.101), jade, s, FABRIC)
		coat("RobeFold", at(0.254 * s, 0.39, -0.586 + 0.025 * s, -s * 35), v(0.233, 1.287, 0.126), shade, FABRIC)
	end
	coat("HighCollar", cf(0, 0.864, 0.03), v(1.817, 0.355, 1.32), ink, FABRIC)
	coat("Obi", cf(0, -0.526, 0), v(2.083, 0.497, 1.127), ink, FABRIC)
	coat("SilkCord", cf(0, -0.517, 0), v(2.121, 0.084, 1.169), gold, FABRIC)
	local tag = at(-0.309, -0.848, -0.72, -14)
	coat("Ofuda", tag, v(0.389, 0.902, 0.074), paper)
	coat("VermilionSeal", tag * at(0, -0.192, -0.049, 45), v(0.174, 0.174, 0.047), rgb("CF422D"))
	for _, s in SIDES do
		fold(coat, "CraneWing", at(s * 0.445, 0.326, 0.554, -s * 17), v(0.828, 0.756, 0.136), paper, -s)
		fold(coat, "Crease", at(s * 0.245, 0.07, 0.641, -s * 25), v(0.468, 0.509, 0.108), SILK, -s)
	end
	coat("CraneHeart", at(0, -0.079, 0.679, 45), v(0.362, 0.362, 0.164), paper)
end

local function streak(grip: BasePart, reach: number, startColor: Color3, endColor: Color3)
	local base, tip = Instance.new("Attachment"), Instance.new("Attachment")
	base.Name, tip.Name = "Source", "Tip"
	base.Position, tip.Position = v(0, 0.319, 0), v(0, reach, 0)
	base.Parent, tip.Parent = grip, grip
	local trail = Instance.new("Trail")
	trail.Name = "Streak"
	trail.Enabled = false
	trail.Attachment0, trail.Attachment1 = base, tip
	trail.Color = ColorSequence.new(startColor, endColor)
	trail.Transparency = NumberSequence.new(0.06, 1)
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.LightEmission, trail.FaceCamera = 0.9, true
	trail.Lifetime, trail.MinLength = 0.165, 0.04
	trail.Parent = grip
end

local function relic(body: Body, index: number)
	local item = Instance.new("Model")
	item.Name = "Relic"
	local pose = cf(0.35, -0.811, -0.51)
		* CFrame.Angles(0, math.rad(16), math.rad(-49))
		* CFrame.Angles(math.rad(-13), 0, 0)
	local grip = Rig.detail(item, body.arms[1], "Grip", pose, v(0.209, 0.931, 0.213), INK, SMOOTH)
	item.PrimaryPart = grip
	local add = mount(item, grip)
	add("Pommel", at(0, -0.51, 0, 45), v(0.233, 0.233, 0.226), BRASS, METAL)
	if index == 2 then
		local tide, mint = rgb("11B8A6"), rgb("ABFFF2")
		for i = -2, 2 do
			local rib = cf(0, 0.362, 0) * CFrame.Angles(0, math.rad(3 * i), math.rad(24 * i))
			local length = 1.259 + i * i * 0.081
			local width = 2 * length * math.tan(math.rad(12))
			pleat(
				add,
				"SpiritFan",
				rib * cf(0, length / 2, 0),
				v(width, length, 0.119),
				if i % 2 == 0 then tide else mint
			)
			add("MoonEdge", rib * cf(0, length, 0), v(width, 0.101, 0.15), HONEY, METAL)
			if math.abs(i) == 2 then
				fold(
					add,
					"MoonHorn",
					rib * at(0.139 * i, length + 0.112, 0, 180 - i * 19),
					v(0.265, 0.58, 0.134),
					HONEY,
					i / 2,
					METAL
				)
			end
		end
		add("FanPivot", cf(0, 0.383, 0) * FACE_ON, v(0.32, 0.481, 0.481), BRASS, METAL, DRUM)
		add("Pearl", at(0, 0.407, 0, 45), v(0.199, 0.199, 0.375), mint, GLOW)
		streak(grip, 1.759, mint, tide)
	elseif index == 3 then
		local ember, gold = rgb("EA372B"), rgb("FFD251")
		for i = -1, 1 do
			local baton = at(i * 0.674, 1.297 + i * 0.236, i * 0.154, 90 - i * 23, 9 * i)
			add("ThunderOrbit", baton, v(1.254, 0.291, 0.291), ember, SMOOTH, DRUM)
			add("ThunderBand", baton, v(0.127, 0.323, 0.323), gold, GLOW, DRUM)
			for _, s in SIDES do
				add("SunCap", baton * cf(s * 0.555, 0, 0), v(0.173, 0.36, 0.36), HONEY, METAL, DRUM)
				add("ArcNode", baton * cf(s * 0.755, 0, 0), v(0.167, 0.167, 0.167), gold, GLOW, ROUND)
			end
		end
		streak(grip, 2.067, gold, ember)
	else
		local night, violet, ice = rgb("2B2559"), rgb("8857EA"), rgb("8DF5FF")
		add("NullCore", at(0, 0.556, 0, 45), v(0.656, 0.656, 0.253), violet)
		add("EventHorizon", at(0, 0.556, 0, 45), v(0.395, 0.395, 0.294), night)
		add("Rift", at(0, 0.556, 0, 45), v(0.163, 0.163, 0.338), ice, GLOW)
		for _, s in SIDES do
			local height = if s == 1 then 1.421 else 1.069
			local fork = at(s * 0.361, 0.712 + height / 2, 0, 180 - 13 * s)
			fold(add, "NullPrism", fork, v(0.405, height, 0.227), night, -s)
			fold(add, "SplitFacet", fork * cf(-s * 0.086, 0.047, 0), v(0.221, height - 0.08, 0.256), violet, -s)
			fold(add, "Fissure", at(s * 0.475, 0.828, 0, 180 - 32 * s), v(0.261, 0.682, 0.193), ice, -s, GLOW)
			add("Satellite", at(s * 0.704, 1.514 + s * 0.153, 0, 45), v(0.157, 0.157, 0.152), violet, GLOW)
		end
		add("VoidStar", at(0, 1.456, 0, 45), v(0.257, 0.257, 0.235), ice, GLOW)
		streak(grip, 2.154, ice, violet)
	end
	item.Parent = body.attire
end

local function flint(body: Body, index: number)
	local cream, indigo, silver = rgb("F5DCA8"), rgb("383370"), rgb("E4E3F0")
	local violet, lilac, plum = rgb("8848C7"), rgb("CE93FF"), rgb("4C2B77")
	local head, coat = uniform(body, rgb("783F32"), cream, indigo, rgb("3A2941"), BRASS)
	face(head, HONEY, 7, -9)
	head("SilverRoots", cf(0, 0.425, 0.025), v(1.405, 0.452, 1.324), rgb("A3A2BF"))
	for i = -1, 1 do
		head(
			"CrownLoc",
			at(i * 0.389, 0.624 - 0.05 * math.abs(i), 0, 0, -6, 90 - i * 7),
			v(1.282, 0.421, 0.421),
			silver,
			SMOOTH,
			DRUM
		)
	end
	head("Bandana", cf(0, 0.262, 0.01), v(1.498, 0.246, 1.399), indigo, FABRIC)
	head("CourierPin", at(0.094, 0.276, -0.715, 45), v(0.179, 0.179, 0.101), HONEY, METAL)
	head("TieKnot", cf(0.587, 0.335, 0.678), v(0.406, 0.406, 0.406), indigo, FABRIC, ROUND)
	fold(head, "BandanaTail", at(1.03, 0.296, 0.761, 65, 0, -12), v(0.39, 1.113, 0.183), indigo, 1, FABRIC)
	for i = -2, 2 do
		local x = i * 0.252
		head(
			"BackLoc",
			at(x, 0.089, 0.592, 81 + i * 6, -16),
			v(1.122 + (i % 2) * 0.16, 0.289, 0.289),
			silver,
			SMOOTH,
			DRUM
		)
	end
	for _, s in SIDES do
		head("SideLoc", at(s * 0.669, 0.117, -0.207, 90 + s * 13, 15), v(1.192, 0.335, 0.335), silver, SMOOTH, DRUM)
		head(
			"FramingLoc",
			at(s * 0.569, 0.215 + s * 0.041, -0.56, 90 + s * 15, 3),
			v(0.965, 0.272, 0.272),
			silver,
			SMOOTH,
			DRUM
		)
		head(
			"LocBead",
			at(s * 0.651, -0.1 + s * 0.041, -0.577, 90 + s * 15, 3),
			v(0.113, 0.301, 0.301),
			HONEY,
			METAL,
			DRUM
		)
		local arm = mount(body.attire, body.arms[s])
		arm("RolledSleeve", cf(0.038 * s, -0.398, 0), v(1.102, 0.561, 1.134), indigo, FABRIC)
		arm("CourierBraid", cf(0.057 * s, -0.549, 0), v(1.129, 0.116, 1.158), HONEY, METAL)
	end
	coat("TravellingScarf", cf(0, 0.841, 0.015), v(2.046, 0.414, 1.325), indigo, FABRIC)
	coat("Harness", at(-0.05, 0.022, -0.573, 43), v(0.309, 2.201, 0.162), rgb("643D48"))
	coat("HarnessClasp", at(-0.109, 0.092, -0.675, 43), v(0.432, 0.321, 0.116), HONEY, METAL)
	coat("WaistWrap", cf(0, -0.822, 0), v(2.065, 0.337, 1.113), indigo, FABRIC)
	local leg = mount(body.attire, body.legs[-1])
	leg("ParcelStrap", at(-0.028, 0.368, 0, -6), v(1.042, 0.224, 1.101), rgb("643D48"))
	leg("ParcelBuckle", at(-0.163, 0.379, -0.58, -6), v(0.292, 0.272, 0.114), HONEY, METAL)
	coat("Satchel", at(0.314, -0.427, 0.841, -8), v(1.454, 1.047, 0.624), indigo)
	coat("Flap", at(0.366, -0.398, 1.173, -8), v(1.373, 0.537, 0.121), plum)
	coat("BagLock", at(0.348, -0.58, 1.253, 37), v(0.253, 0.253, 0.123), HONEY, METAL)
	local coil = {
		v(0.952, -0.332, 1.181),
		v(0.717, 0.026, 1.197),
		v(0.255, 0.229, 1.095),
		v(-0.282, 0.22, 0.961),
		v(-0.838, 0.42, 0.834),
		v(-1.304, 0.784, 0.665),
		v(-1.491, 1.207, 0.323),
		v(-1.466, 1.374, -0.086),
	}
	for i, p in coil do
		local d = math.min(0.369 + i * 0.066, 0.725)
		coat("Coil", cf(p), v(d, d, d), if i % 2 == 0 then violet else plum, SMOOTH, ROUND)
		if i == 3 or i == 5 or i == 7 then
			fold(coat, "DorsalFin", at(p.X, p.Y + 0.286, p.Z + 0.121, 158), v(0.28, 0.378, 0.239), lilac, -1)
		end
	end
	coat("Spirit", at(-1.434, 1.431, -0.446, -5), v(0.797, 0.557, 0.736), violet)
	coat("Muzzle", at(-1.416, 1.315, -0.865, -5), v(0.568, 0.287, 0.391), lilac)
	for _, s in SIDES do
		fold(
			coat,
			"SpiritHorn",
			at(-1.434 + s * 0.302, 1.819, -0.271, 180 - s * 24, 27),
			v(0.221, 0.538, 0.288),
			HONEY,
			-s,
			METAL
		)
		coat("SpiritEye", at(-1.433 + s * 0.212, 1.544, -0.832, s * 18 - 5), v(0.16, 0.08, 0.06), HONEY, GLOW)
	end
	relic(body, index)
end

local function wheel(body: Body)
	local rim = Instance.new("Model")
	rim.Name = "Wheel"
	local center = cf(0, 2.1, 1.163)
	local hub = Rig.detail(rim, body.torso, "Hub", center * FACE_ON, v(0.326, 1.016, 1.016), BRASS, METAL, DRUM)
	local weld = hub:FindFirstChildOfClass("WeldConstraint")
	if weld then
		weld:Destroy()
	end
	-- Cancel the cylinder's X-axis correction in C1, keeping the dial's own Z normal to the wheel.
	local dial = Instance.new("Motor6D")
	dial.Name = "Dial"
	dial.Part0, dial.Part1 = body.torso, hub
	dial.C0, dial.C1 = center, FACE_ON:Inverse()
	dial.Parent = hub
	rim.PrimaryPart = hub

	local gold, blue, ruby = rgb("FFCE62"), rgb("185486"), rgb("FF4231")
	local add = mount(rim, hub)
	local plane = dial.C1
	add("Enamel", cf(), v(0.379, 0.812, 0.812), blue, SMOOTH, DRUM)
	add("SunMedallion", plane * at(0, 0, 0, 45), v(0.454, 0.454, 0.412), HONEY, METAL)
	add("Sapphire", cf(), v(0.463, 0.296, 0.296), rgb("82EBFF"), GLOW, DRUM)
	for i = 0, 7 do
		local axis = plane * CFrame.Angles(0, 0, i * math.pi / 4)
		local tone = if i % 2 == 0 then gold else BRASS
		add("Spoke", axis * cf(0, 1.11, 0), v(0.135, 1.443, 0.132), tone, METAL)
		add("InnerRace", axis * at(0, 0, 0, 22.5) * cf(0, 1.129, 0), v(0.909, 0.08, 0.092), BRASS, METAL)
		for _, s in SIDES do
			add("Rim", axis * at(0, 0, 0, s * 11.25) * cf(0, 1.789, 0), v(0.683, 0.139, 0.176), gold, METAL)
		end
		add("Socket", axis * at(0, 1.819, 0, 45), v(0.305, 0.305, 0.226), BRASS, METAL)
		add(
			"Bearing",
			axis * cf(0, 1.819, 0) * FACE_ON,
			v(0.276, 0.18, 0.18),
			if i == 0 then ruby else blue,
			GLOW,
			DRUM
		)
	end
	pleat(add, "Index", plane * at(0, 2.006, 0, 180), v(0.495, 0.389, 0.202), ruby, GLOW)
	rim.Parent = body.attire
end

local function atlas(body: Body)
	local ivory, white, ash = rgb("E9E3D9"), rgb("FFF9EF"), rgb("A9BBC9")
	local gold, blue, navy, ice = rgb("EAB04E"), rgb("2167BA"), rgb("122E59"), rgb("63E7FF")
	dye(body, ivory, ivory, ash, SMOOTH)
	local head, coat = mount(body.attire, body.head), mount(body.attire, body.torso)
	head("Sanctum", cf(0, 0.123, 0.02), v(1.598, 1.169, 1.358), white)
	head("OniVisage", cf(0, 0.038, -0.631), v(1.357, 1.035, 0.354), gold, METAL)
	head("OracleSlit", cf(0, 0.074, -0.83), v(1.252, 0.308, 0.143), navy)
	head("Jaw", cf(0, -0.324, -0.764), v(1.019, 0.451, 0.377), BRASS, METAL)
	head("Keystone", at(0, 0.401, -0.967, 45), v(0.427, 0.427, 0.206), gold, METAL)
	head("CrownGem", at(0, 0.401, -1.075, 45), v(0.212, 0.212, 0.096), ice, GLOW)
	pleat(head, "NoseRidge", cf(0, 0.018, -0.998), v(0.358, 0.491, 0.154), HONEY, METAL)
	coat("Breastplate", cf(0, 0.236, -0.076), v(2.228, 1.473, 1.41), white)
	coat("CobaltGorget", cf(0, 0.892, 0.035), v(2.426, 0.443, 1.555), navy, FABRIC)
	coat("SunDisk", cf(0, 0.189, -0.806) * FACE_ON, v(0.268, 0.917, 0.917), gold, METAL, DRUM)
	coat("Heart", at(0, 0.189, -0.93, 45), v(0.462, 0.462, 0.144), navy)
	coat("Core", at(0, 0.189, -1.008, 45), v(0.238, 0.238, 0.086), ice, GLOW)
	coat("BattleSash", cf(0, -0.685, 0), v(2.27, 0.433, 1.259), blue, FABRIC)
	coat("Belt", cf(0, -0.618, 0), v(2.315, 0.142, 1.307), gold, METAL)
	local banner = at(0.077, -1.513, -0.834, 6, 10)
	coat("VotiveBanner", banner, v(0.902, 1.801, 0.135), blue, FABRIC)
	coat("BannerHem", banner * cf(0, -0.764, 0), v(0.918, 0.138, 0.156), gold, METAL)
	coat("BannerSeal", banner * at(0, 0.048, -0.071, 45), v(0.396, 0.396, 0.089), white)
	for _, s in SIDES do
		local arm, leg = mount(body.attire, body.arms[s]), mount(body.attire, body.legs[s])
		head("Crest", at(0.762 * s, 0.507, -0.266, -s * 32), v(0.273, 0.916, 0.504), gold, METAL)
		fold(head, "CrestTip", at(1.033 * s, 0.967, -0.274, 180 - 12 * s), v(0.304, 0.657, 0.445), HONEY, -s, METAL)
		head("Brow", at(0.396 * s, 0.279, -0.907, 19 * s), v(0.782, 0.176, 0.224), HONEY, METAL)
		head("Oracle", at(0.349 * s, 0.067, -0.908, 17 * s), v(0.36, 0.087, 0.072), ice, GLOW)
		fold(head, "Fang", at(0.368 * s, -0.389, -0.967, -s * 8), v(0.233, 0.396, 0.142), white, -s)
		head("Hinge", cf(0.768 * s, -0.12, -0.221), v(0.249, 0.558, 0.558), BRASS, METAL, DRUM)
		coat("FlutedPlate", at(s * 0.739, 0.277, -0.761, s * 28), v(0.73, 0.289, 0.19), ash)
		local skirt = at(s * 0.565, -1.426, 0.945, s * 16, -19)
		coat("FlowingStandard", skirt, v(0.941, 1.756, 0.186), blue, FABRIC)
		coat("PrayerBraid", skirt * cf(0, -0.668, 0), v(0.953, 0.12, 0.224), HONEY, METAL)
		fold(coat, "IndigoTail", skirt * cf(0, -1.114, 0), v(0.939, 0.676, 0.157), navy, s, FABRIC)
		arm("TempleRoof", at(s * 0.224, 0.852, 0, -s * 12), v(1.376, 0.698, 1.536), white)
		arm("PauldronRim", at(s * 0.26, 0.626, 0, -s * 12), v(1.407, 0.154, 1.581), gold, METAL)
		arm("TempleSeal", at(s * 0.234, 0.904, 0, 45), v(0.374, 0.374, 1.629), gold, METAL)
		arm("TempleEnamel", at(s * 0.234, 0.904, 0, 45), v(0.224, 0.224, 1.659), blue)
		arm("Lamella", at(s * 0.189, 0.382, 0, -s * 9), v(1.299, 0.277, 1.372), ash)
		arm("Gauntlet", cf(s * 0.147, -0.304, 0), v(1.274, 0.91, 1.361), white)
		arm("CobaltBinding", cf(s * 0.157, 0.042, 0), v(1.296, 0.127, 1.389), navy, FABRIC)
		arm("Wrist", cf(s * 0.171, -0.643, 0), v(1.307, 0.193, 1.41), gold, METAL)
		arm("StoneFist", cf(s * 0.095, -0.955, -0.049), v(1.111, 0.482, 1.165), ash)
		leg("Greave", cf(s * 0.116, -0.006, 0), v(1.172, 1.293, 1.278), white)
		leg("KneeSeal", at(s * 0.207, 0.213, -0.663, 45), v(0.373, 0.373, 0.136), gold, METAL)
		leg("Sandal", cf(s * 0.127, -0.717, -0.093), v(1.219, 0.555, 1.477), navy)
		leg("Anklet", cf(s * 0.139, -0.484, -0.081), v(1.252, 0.134, 1.5), gold, METAL)
	end
	local prism = mount(body.attire, body.arms[1])
	prism("PrismSeat", cf(0.88, -0.342, 0), v(0.327, 0.889, 0.889), navy, SMOOTH, DRUM)
	prism("GiltMount", cf(1.047, -0.342, 0), v(0.167, 0.715, 0.715), gold, METAL, DRUM)
	prism("SentinelPrism", at(1.079, -0.342, -0.57, 45), v(0.41, 0.41, 1.532), ice, GLOW)
	pleat(prism, "PrismPoint", at(1.079, -0.342, -1.524, 0, 90), v(0.566, 0.51, 0.301), blue)
	wheel(body)
end

function Costume.apply(model: Model, style: string, ascended: boolean, relicIndex: number, asAtlas: boolean)
	local attire = Instance.new("Model")
	attire.Name = "Attire"
	local body: Body = {
		attire = attire,
		head = model:FindFirstChild("Head") :: BasePart,
		torso = model:FindFirstChild("Torso") :: BasePart,
		arms = {
			[-1] = model:FindFirstChild("Left Arm") :: BasePart,
			[1] = model:FindFirstChild("Right Arm") :: BasePart,
		},
		legs = {
			[-1] = model:FindFirstChild("Left Leg") :: BasePart,
			[1] = model:FindFirstChild("Right Leg") :: BasePart,
		},
	}
	if style == "Vesper" and asAtlas then
		atlas(body)
	elseif style == "Vesper" then
		vesper(body)
	elseif style == "Flint" then
		flint(body, relicIndex)
	elseif style == "Kite" then
		kite(body, ascended)
	elseif style == "Rook" then
		rook(body, ascended)
	else
		mira(body, ascended)
	end
	local old = model:FindFirstChild("Attire")
	if old then
		old:Destroy()
	end
	attire.Parent = model
end

return Costume

--!strict
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local AnimController = {}
local TAG = "Fighter"
local ID = CFrame.identity
local RAD = math.pi / 180
local SLOT: { [string]: number } = {
	RootJoint = 1,
	Neck = 2,
	["Left Shoulder"] = 3,
	["Right Shoulder"] = 4,
	["Left Hip"] = 5,
	["Right Hip"] = 6,
}

type Pose = { CFrame }
type Curve = (number) -> number
type Key = { at: number, pose: Pose, ease: Curve }
type Clip = { Key }
type Feet = { left: CFrame, right: CFrame, localSpace: boolean? }
type Style = {
	lean: number,
	yaw: number,
	left: number,
	right: number,
	width: number,
	cadence: number,
	moves: { [string]: Clip },
}

local function cubic(t: number): number
	return t * t * (3 - 2 * t)
end

local function back(t: number): number
	local x = t - 1
	return 1 + x * x * (2.35 * x + 1.35)
end

local function expo(t: number): number
	return if t == 1 then 1 else 1 - 2 ^ (-9 * t)
end

local function drive(t: number): number
	return t * t * (2 - t)
end

-- Translation-only joint anchors: +X pitch lifts a hanging arm forward, +Z roll opens the right arm.
local function rot(pitch: number, yaw: number, roll: number): CFrame
	return CFrame.fromEulerAnglesYXZ(pitch * RAD, yaw * RAD, roll * RAD)
end

local function body(pitch: number, yaw: number, roll: number, lift: number, advance: number?, side: number?): CFrame
	return rot(pitch, yaw, roll) + Vector3.new(side or 0, lift, -(advance or 0))
end

local function plant(left: number, right: number, width: number): Feet
	return { left = rot(left, 7, -width), right = rot(right, -7, width) }
end

local function air(left: CFrame, right: CFrame): Feet
	return { left = left, right = right, localSpace = true }
end

-- Grounded legs are authored in root space; in a vault or spin they travel with the torso.
local function pose(root: CFrame, left: CFrame, right: CFrame, feet: Feet, neck: CFrame?): Pose
	local counter = root.Rotation:Inverse()
	local hips = if feet.localSpace then ID else counter
	return { root, neck or ID:Lerp(counter, 0.68), left, right, hips * feet.left, hips * feet.right }
end

local function key(at: number, shape: Pose, ease: Curve?): Key
	return { at = at, pose = shape, ease = ease or cubic }
end

local function strike(contact: number, coil: Pose, hit: Pose, follow: Pose): Clip
	return {
		key(contact * 0.54, coil, back),
		key(contact, hit, drive),
		key(contact + 0.075, hit),
		key(contact + 0.26, follow, back),
	}
end

local function reflect(cf: CFrame): CFrame
	local x, y, z = cf:ToEulerAnglesYXZ()
	return CFrame.fromEulerAnglesYXZ(x, -y, -z) + Vector3.new(-cf.X, cf.Y, cf.Z)
end

local function mirror(clip: Clip): Clip
	local copy: Clip = {}
	for i, k in clip do
		local p = k.pose
		local mirrored = { reflect(p[1]), reflect(p[2]), reflect(p[4]), reflect(p[3]), reflect(p[6]), reflect(p[5]) }
		copy[i] = key(k.at, mirrored, k.ease)
	end
	return copy
end

local SET = plant(13, -12, 8)
local LOAD = plant(27, -26, 15)
local LOW = plant(34, -38, 19)
local WIDE = plant(10, -12, 28)
local LEAD = plant(32, -24, 9)
local SWITCH = plant(-24, 32, 9)
local TRAIL = air(rot(26, 6, -8), rot(-39, -10, 14))
local TUCK = air(rot(73, 12, -16), rot(32, -11, 15))
local SKIP = air(rot(-25, 10, -11), rot(64, -5, 8))
local FLOAT = air(rot(10, 8, -10), rot(-16, -5, 12))

local JAB = pose(body(-11, -31, -4, -0.1, 0.19), rot(102, 17, 4), rot(46, 13, 13), LEAD)
local CROSS = pose(body(-14, 37, 6, -0.13, 0.24), rot(32, -7, -16), rot(105, -19, -3), SWITCH)
local HOOK = pose(body(-9, -36, 11, -0.16, 0.18), rot(99, -26, 7), rot(32, -4, 26), WIDE)
local RELOAD = pose(body(-10, -23, 5, -0.15, -0.05), rot(72, -16, 2), rot(-14, 14, 26), LOAD)
local REACH = pose(body(-17, 28, 9, -0.16, 0.28), rot(-24, 9, -27), rot(101, -13, 1), LEAD)
local DRAWN = pose(body(-8, -43, 8, -0.19), rot(46, -25, -7), rot(67, 49, -17), LOAD)
local OPEN = pose(body(6, 42, -9, -0.1, 0.1), rot(-18, 3, -31), rot(86, -34, 50), WIDE)
local HIGH = pose(body(9, -26, -9, -0.08, -0.1), rot(64, -14, -13), rot(162, 15, 14), SET)
local CUT = pose(body(-23, 24, 9, -0.2, 0.2), rot(-6, 8, -36), rot(87, 32, -8), LEAD)
local BRACE = pose(body(-14, -12, -6, -0.23), rot(113, -28, 14), rot(88, 32, -9), LOAD)
local CROUCH = pose(body(-34, 13, 4, -0.39), rot(47, 4, -14), rot(-23, -6, 23), LOW)
local LIFT = pose(body(11, -4, 0, 0.12), rot(155, -7, -24), rot(156, 7, 24), FLOAT, rot(11, 0, 0))
local CRATER = pose(body(-43, 6, -5, -0.43, 0.23), rot(68, -18, 3), rot(63, 19, 0), LOW, rot(14, -4, 6))
local RECOIL = pose(body(-21, 15, -10, -0.25, 0.05), rot(26, -3, -40), rot(42, 4, 35), WIDE)

-- Split the turn into arcs below 180 degrees so CFrame:Lerp never cuts back the short way.
local function turningCut(contact: number): Clip
	return {
		key(contact * 0.2, RELOAD),
		key(
			contact * 0.42,
			pose(body(-11, 58, 9, 0.04), rot(95, -1, -39), rot(84, -9, 71), TRAIL, rot(4, -28, -4)),
			drive
		),
		key(contact * 0.62, pose(body(-18, 169, 16, 0.14), rot(68, 8, -71), rot(101, 17, 57), SKIP, rot(3, 26, 0))),
		key(contact * 0.8, pose(body(-11, 278, 8, 0.07), rot(39, 3, -61), rot(87, 17, 22), FLOAT, rot(-4, 34, -8))),
		key(contact, CUT),
		key(contact + 0.06, CUT),
		key(contact + 0.19, RECOIL, back),
	}
end

-- Each last key recovers into the live gait, not a baked neutral pose.
local CLIPS: { [string]: Clip } = {
	Jab = strike(
		0.31,
		pose(body(-5, 9, 5, -0.08, -0.06), rot(33, 5, -23), rot(70, 19, -3), SET),
		JAB,
		pose(body(-8, -38, -6, -0.12, 0.17), rot(87, 3, 6), rot(51, 17, 9), LEAD)
	),
	Cross = strike(
		0.34,
		RELOAD,
		CROSS,
		pose(body(-18, 46, 4, -0.17, 0.24), rot(24, -11, -21), rot(89, -4, -12), SWITCH)
	),
	Hook = strike(
		0.37,
		pose(body(-8, 36, -9, -0.18, -0.03), rot(53, 27, -65), rot(92, 29, -6), LOAD),
		HOOK,
		pose(body(-15, -58, 8, -0.2, 0.12), rot(81, -41, 10), rot(5, -11, 32), WIDE)
	),
	Finish = strike(
		0.41,
		pose(body(4, -24, 5, -0.23, -0.14), rot(48, -29, 5), rot(48, 29, -6), LOAD),
		pose(body(-18, 4, -4, -0.16, 0.37), rot(113, -20, 9), rot(105, 16, -5), LEAD),
		pose(body(-11, 16, 1, -0.12, 0.22), rot(109, 3, -31), rot(95, -2, 29), LEAD)
	),
	Uppercut = strike(
		0.39,
		pose(body(-29, -37, 13, -0.34, -0.08), rot(98, -9, 1), rot(-35, 13, 18), LOW),
		pose(body(13, 26, -11, 0.12, 0.27), rot(8, -6, -23), rot(126, 5, -12), SKIP, rot(7, -21, 8)),
		pose(body(16, 48, -13, 0.19, 0.17), rot(-21, 0, -34), rot(151, -7, 2), SKIP)
	),
	Downslam = {
		key(0.19, pose(body(21, -24, -11, 0.14), rot(156, 4, -17), rot(174, 6, 12), TUCK), back),
		key(0.32, pose(body(-9, 4, 0, 0.12, 0.28), rot(134, -18, 3), rot(128, 21, -3), TRAIL), drive),
		key(0.45, pose(body(-55, 13, 5, -0.14, 0.28), rot(83, -13, 1), rot(78, 21, 2), TRAIL), drive),
		key(0.63, CRATER, expo),
		key(0.77, CROUCH),
	},
	Dash = {
		key(0.09, CROUCH),
		key(0.24, pose(body(-42, -18, 6, -0.08, 0.33), rot(9, 4, -22), rot(-23, -6, 14), TRAIL), expo),
		key(0.52, pose(body(-31, -32, 9, -0.15, 0.36), rot(86, -13, 1), rot(-19, -6, 34), SKIP)),
		key(0.66, REACH, drive),
		key(0.78, CROSS, back),
	},
	Back = {
		key(0.11, BRACE),
		key(0.29, pose(body(26, 15, 4, 0.07, -0.32), rot(56, 12, -40), rot(63, -6, 38), TUCK), expo),
		key(0.55, pose(body(11, -19, -5, 0.14, -0.22), rot(74, -8, -22), rot(19, 7, 28), FLOAT)),
		key(0.78, pose(body(-21, -24, -7, -0.23, 0.07), rot(79, -16, 6), rot(32, 11, 17), LOAD), back),
	},
	Left = {
		key(0.12, pose(body(-11, 22, -13, -0.2, 0, 0.08), rot(63, -27, 4), rot(24, 3, 28), WIDE)),
		key(0.29, pose(body(-21, -21, 29, -0.02, 0.08, -0.28), rot(-15, -6, -44), rot(81, 26, -3), SKIP), expo),
		key(0.55, pose(body(-17, -29, 19, 0.09, 0, -0.23), rot(27, 11, -69), rot(41, 17, 18), TRAIL)),
		key(0.77, pose(body(-14, 14, -12, -0.24, 0.08, -0.09), rot(11, 3, -42), rot(64, 13, 2), WIDE), back),
	},
	Parry = {
		key(0.12, BRACE, expo),
		key(0.27, pose(body(-7, -33, 8, -0.12, 0.12), rot(119, 16, -33), rot(82, 33, -4), LEAD), back),
		key(0.54, pose(body(3, -43, 6, -0.06, 0.09), rot(95, 27, -49), rot(49, 17, 11), SET)),
	},
	Hurt = {
		key(
			0.08,
			pose(body(24, -19, 13, -0.08, -0.23), rot(-9, 11, -33), rot(48, -8, 37), SWITCH, rot(17, -12, 9)),
			expo
		),
		key(0.33, pose(body(14, -26, 9, -0.18, -0.21), rot(21, -6, -29), rot(-14, -6, 32), LOAD, rot(-8, 14, 2))),
		key(0.62, pose(body(-17, 11, -7, -0.22), rot(48, -33, 7), rot(23, 19, 13), LOAD, rot(-11, -6, 4)), back),
	},
	Awaken = {
		key(0.18, CROUCH),
		key(0.39, pose(body(-18, -9, -6, -0.25), rot(114, -44, 9), rot(95, 43, -8), WIDE, rot(-16, 3, 1))),
		key(0.48, pose(body(22, 4, -3, 0.22), rot(53, 7, -83), rot(64, -6, 86), FLOAT, rot(13, -3, 0)), expo),
		key(0.68, pose(body(11, 12, 4, 0.28), rot(26, -11, -64), rot(33, 9, 61), FLOAT, rot(-7, -8, -5))),
		key(0.83, pose(body(-5, 16, 1, -0.19), rot(-28, 0, -33), rot(-24, 2, 31), WIDE), back),
	},
	Seal = {
		key(0.17, pose(body(-7, 28, -4, -0.13), rot(54, 14, -47), rot(128, 21, 7), SET)),
		key(0.36, pose(body(-9, -14, 2, -0.12), rot(123, -35, 9), rot(82, 30, -16), SET, rot(-8, 12, -3)), back),
		key(0.73, pose(body(-3, -9, 4, -0.06), rot(130, -31, 11), rot(77, 37, -12), SET, rot(4, 6, 0))),
		key(0.84, pose(body(-10, 16, -5, -0.18, 0.17), rot(99, 1, -32), rot(62, -4, 24), LOAD), expo),
	},
	Draw = {
		key(0.22, DRAWN),
		key(0.39, pose(body(-12, -19, 5, -0.18), rot(37, -7, -11), rot(82, 22, -11), LOAD), drive),
		key(0.51, OPEN, expo),
		key(0.72, pose(body(2, 37, -2, -0.12), rot(32, 2, -16), rot(66, -37, 35), WIDE), back),
	},
	Palm = strike(
		0.43,
		pose(body(3, 31, 10, -0.17, -0.05), rot(66, -19, -12), rot(88, 26, -9), LOAD),
		pose(body(-8, -23, -8, -0.12, 0.27), rot(108, 6, -7), rot(-32, 6, 21), LEAD),
		pose(body(-3, -32, -12, -0.08, 0.18), rot(114, 11, -15), rot(-42, 11, 34), SET)
	),
	Flurry = {
		key(0.09, BRACE, back),
		key(0.17, JAB, drive),
		key(0.26, CROSS),
		key(0.36, HOOK),
		key(0.45, REACH),
		key(0.54, JAB),
		key(0.64, RELOAD),
		key(0.76, CROSS, back),
	},
	Counter = {
		key(0.14, pose(body(-17, 36, 13, -0.22, 0, 0.12), rot(95, -19, 2), rot(56, 43, -12), SWITCH), expo),
		key(0.53, pose(body(-12, 41, 10, -0.18, -0.08, 0.16), rot(104, -17, 9), rot(62, 32, -9), SWITCH)),
		key(0.65, HOOK, drive),
		key(0.79, pose(body(-7, -53, 6, -0.14), rot(92, -34, 12), rot(-12, 2, 44), WIDE), back),
	},
	Crescent = {
		key(0.2, DRAWN, back),
		key(0.37, pose(body(-16, 12, -11, -0.12, 0.22), rot(-8, 3, -23), rot(96, 6, -6), LEAD), drive),
		key(0.52, pose(body(10, 46, -18, 0.04, 0.16), rot(-19, 2, -47), rot(146, -9, 33), TRAIL), back),
		key(0.72, OPEN),
	},
	Carve = strike(0.38, HIGH, CUT, pose(body(-31, 43, 11, -0.28, 0.18), rot(6, -6, -41), rot(45, 47, -17), LOW)),
	Rush = {
		key(0.12, RELOAD),
		key(0.28, pose(body(-37, 31, 15, -0.14, 0.34), rot(14, 7, -41), rot(73, 27, 0), TRAIL), expo),
		key(0.48, pose(body(-31, 34, 9, -0.13, 0.37), rot(-16, 7, -24), rot(83, 21, 4), SKIP)),
		key(0.64, pose(body(-19, -27, -8, -0.19, 0.23), rot(108, 6, -9), rot(74, 12, 21), LEAD), back),
	},
	Slam = strike(0.48, LIFT, CRATER, RECOIL),
	Channel = {
		key(0.16, pose(body(-11, -18, -7, -0.17), rot(39, -19, -34), rot(64, 13, 27), LOAD)),
		key(0.36, pose(body(-6, -28, 4, -0.15), rot(76, -31, 8), rot(109, 37, -10), LOAD, rot(-13, 23, -4)), back),
		key(0.74, pose(body(4, -24, 6, -0.05), rot(87, -26, 5), rot(119, 35, -8), SET, rot(-8, 17, -3))),
		key(0.84, pose(body(-12, 9, -2, -0.13, 0.22), rot(106, -15, 3), rot(110, 14, -3), LEAD), expo),
	},
	Kick = strike(
		0.4,
		pose(body(-12, -24, 7, -0.18), rot(92, -16, 5), rot(38, 3, 31), SKIP),
		pose(body(24, 26, -16, 0.1, 0.12), rot(77, -2, -14), rot(-42, -4, 48), air(rot(-44, 0, -5), rot(79, -11, -3))),
		pose(body(18, 46, -13, 0.04), rot(50, -7, -28), rot(-14, 4, 36), SKIP)
	),
	Pulse = strike(
		0.42,
		pose(body(-18, 4, 0, -0.26, -0.06), rot(101, -38, 12), rot(87, 39, -9), LOAD),
		pose(body(7, -7, 3, -0.15), rot(73, 14, -73), rot(82, -16, 71), WIDE),
		pose(body(15, -12, -5, -0.12), rot(34, 9, -83), rot(49, -8, 78), WIDE, rot(-8, 7, 5))
	),
	Pounce = {
		key(0.21, CROUCH, back),
		key(0.34, pose(body(-34, -23, 12, 0.31, 0.31), rot(149, 8, -35), rot(109, -12, 46), TRAIL), expo),
		key(0.52, pose(body(-44, 19, -8, 0.17, 0.41), rot(125, -19, -3), rot(132, 7, 7), SKIP), drive),
		key(0.69, RECOIL, back),
	},
	Summon = {
		key(0.18, pose(body(-24, 27, 12, -0.29), rot(13, -14, -43), rot(58, 34, -4), LOW)),
		key(0.41, pose(body(9, -16, -8, -0.03), rot(146, -9, -12), rot(132, 21, 8), SET, rot(13, 18, 6)), back),
		key(0.55, pose(body(-7, -36, -14, -0.12, 0.17), rot(99, 4, -44), rot(152, 11, 29), LEAD), drive),
		key(0.75, pose(body(-12, -44, -6, -0.15, 0.2), rot(79, 3, -56), rot(119, -2, 53), LEAD)),
	},
	Dive = {
		key(0.19, pose(body(7, 24, -6, 0.23), rot(86, -7, -42), rot(83, 11, 44), TUCK), back),
		key(0.36, pose(body(-47, -23, 9, 0.15, 0.19), rot(148, 5, -16), rot(4, -3, 28), FLOAT), drive),
		key(0.61, pose(body(-68, -14, 11, -0.06, 0.31), rot(137, -6, 0), rot(-18, 8, 21), TRAIL, rot(24, 11, -8))),
		key(0.76, CROUCH, expo),
	},
	Spin = turningCut(0.62),
	Sweep = {
		key(0.18, CROUCH, back),
		key(
			0.36,
			pose(body(-19, -48, 26, -0.34), rot(7, 3, -39), rot(102, 7, 19), air(rot(33, 11, -9), rot(62, -9, 53))),
			drive
		),
		key(
			0.49,
			pose(
				body(-15, 25, 23, -0.4, 0.12),
				rot(-18, 1, -34),
				rot(52, 3, 43),
				air(rot(21, 15, -16), rot(74, -18, 26))
			)
		),
		key(0.68, pose(body(-28, 61, 9, -0.26), rot(26, -7, -54), rot(-13, 11, 27), LOW), back),
	},
	Thrust = strike(
		0.34,
		RELOAD,
		REACH,
		pose(body(-21, 39, 11, -0.2, 0.33), rot(-37, 7, -21), rot(112, -20, -6), LEAD)
	),
	Crash = {
		key(0.21, pose(body(13, 19, 14, 0.21), rot(119, -12, -14), rot(67, -6, 37), TUCK), back),
		key(0.39, pose(body(-49, -31, -18, -0.25, 0.34), rot(69, -25, 3), rot(-28, 7, 31), TRAIL), drive),
		key(0.51, pose(body(-51, -18, -9, -0.38, 0.29), rot(53, 4, 3), rot(-16, -6, 46), LOW), expo),
		key(0.76, RECOIL),
	},
	Rise = {
		key(0.12, CRATER),
		key(0.34, pose(body(-19, 29, 9, -0.24), rot(14, 6, -32), rot(86, 21, 1), SWITCH), drive),
		key(0.52, pose(body(16, -24, 6, 0.32), rot(159, -8, -16), rot(6, -5, 34), TRAIL, rot(6, 18, 3)), expo),
		key(0.74, pose(body(-5, -19, 4, 0.07), rot(113, -7, -31), rot(33, 7, 24), FLOAT), back),
	},
}
CLIPS.Right = mirror(CLIPS.Left)

local ROOK_FINISH = strike(
	0.43,
	pose(body(7, -38, -11, -0.12), rot(95, -27, 8), rot(159, -7, 23), LOAD),
	pose(body(-26, 36, 14, -0.26, 0.32), rot(-4, 12, -31), rot(109, 24, -8), SWITCH),
	pose(body(-34, 54, 8, -0.29, 0.17), rot(-25, 6, -42), rot(61, 37, -16), LOW)
)
local KITE_FINISH = strike(
	0.38,
	pose(body(-19, -36, 5, -0.26), rot(83, -23, 3), rot(54, 18, 9), LOAD),
	pose(body(17, 24, -23, 0.19, 0.29), rot(89, -27, 6), rot(-28, -7, 46), air(rot(-29, 9, -14), rot(104, -4, 4))),
	pose(body(13, 47, -22, 0.14, 0.18), rot(68, -4, -21), rot(-46, 11, 18), SKIP)
)
local VESPER_FINISH = strike(
	0.4,
	pose(body(-36, 19, -19, -0.32), rot(-22, 6, -48), rot(92, 26, 1), LOW),
	pose(body(-9, -45, 17, 0.18, 0.3), rot(137, -4, 8), rot(61, -6, 56), TRAIL),
	pose(body(17, -58, 18, 0.22, 0.14), rot(159, -5, -14), rot(-18, -7, 46), TUCK)
)
local ATLAS_FINISH = strike(
	0.46,
	pose(body(13, 12, 6, -0.18, -0.12), rot(125, 16, -58), rot(135, -16, 51), WIDE),
	pose(body(-33, -9, 3, -0.36, 0.38), rot(92, -24, 3), rot(96, 27, -3), LOW),
	CRATER
)

local function style(
	lean: number,
	yaw: number,
	left: number,
	right: number,
	width: number,
	cadence: number,
	moves: { [string]: Clip }
): Style
	return { lean = lean, yaw = yaw, left = left, right = right, width = width, cadence = cadence, moves = moves }
end

local STYLES: { [string]: Style } = {
	Mira = style(-2, -19, 52, 13, 13, 1, {}),
	Rook = style(-8, 21, 22, 58, 17, 0.93, { Finish = ROOK_FINISH }),
	Kite = style(-11, -16, 76, 64, 6, 1.18, { Finish = KITE_FINISH }),
	Vesper = style(-6, 27, 14, 43, 22, 0.87, { Finish = VESPER_FINISH }),
}
local ATLAS = style(-13, 8, 28, 22, 33, 0.7, { Finish = ATLAS_FINISH })
local RELICS: { Style } = {
	style(-10, -23, 66, 29, 10, 1.08, {
		Jab = CLIPS.Thrust,
		Cross = strike(0.34, OPEN, CUT, DRAWN),
		Hook = CLIPS.Crescent,
		Finish = strike(0.41, HIGH, REACH, CROSS),
	}),
	style(-3, 31, 23, 63, 14, 0.97, {
		Jab = CLIPS.Carve,
		Cross = CLIPS.Crescent,
		Hook = strike(0.36, OPEN, pose(body(-7, -39, -13, -0.14, 0.17), rot(4, 5, -38), rot(98, 41, -12), WIDE), DRAWN),
		Finish = turningCut(0.42),
	}),
	style(-13, 13, 49, 51, 26, 0.91, {
		Jab = strike(0.33, DRAWN, CROSS, OPEN),
		Cross = strike(0.36, HIGH, pose(body(-18, 7, 8, -0.24, 0.21), rot(92, -8, -6), rot(105, 9, 5), LOAD), CUT),
		Hook = strike(
			0.39,
			RELOAD,
			pose(body(-6, 48, -11, -0.15, 0.22), rot(15, 6, -48), rot(95, -16, 28), SWITCH),
			OPEN
		),
		Finish = CLIPS.Slam,
	}),
}

local function readStyle(model: Model): Style
	if model:GetAttribute("Atlas") == true then
		return ATLAS
	end
	local fighter = model:GetAttribute("Fighter")
	if fighter == "Flint" then
		local relic = model:GetAttribute("Relic")
		return if type(relic) == "number" then RELICS[relic] or RELICS[1] else RELICS[1]
	end
	return if type(fighter) == "string" then STYLES[fighter] or STYLES.Mira else STYLES.Mira
end

type Track = { clip: Clip, at: number, duration: number }
type Actor = {
	motors: { Motor6D },
	root: BasePart?,
	humanoid: Humanoid?,
	bag: { RBXScriptConnection },
	style: Style,
	blocking: boolean,
	ascended: boolean,
	ragdoll: boolean,
	posed: boolean,
	out: Pose,
	entry: Pose,
	active: Track?,
	pending: Track?,
	lastStamp: number,
	frozenUntil: number,
	breath: number,
	stride: number,
	forward: number,
	side: number,
	speed: number,
	vertical: number,
	airborne: boolean,
	flight: number,
	landing: number,
	guard: number,
	power: number,
}

local actors: { [Model]: Actor } = {}
local started = false

local function advance(s: Actor, root: BasePart, dt: number)
	local v = root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
	local horizontal = math.sqrt(v.X * v.X + v.Z * v.Z)
	local hum = s.humanoid
	local mode = if hum then hum:GetState() else nil
	local airborne = not root.Anchored
		and (mode == Enum.HumanoidStateType.Jumping or mode == Enum.HumanoidStateType.Freefall or math.abs(v.Y) > 12)
	local response = 1 - math.exp(-15 * dt)
	local fast = 1 - math.exp(-27 * dt)

	if s.airborne and not airborne then
		s.landing = math.clamp(-s.vertical / 49, 0, 1)
	else
		s.landing *= math.exp(-12 * dt)
	end
	s.airborne = airborne
	s.vertical = v.Y
	s.flight = math.lerp(s.flight, if airborne then 1 else 0, fast)
	s.guard = math.lerp(s.guard, if s.blocking then 1 else 0, fast)
	s.power = math.lerp(s.power, if s.ascended then 1 else 0, response)
	s.speed = math.lerp(s.speed, math.min(horizontal, 26), response)
	s.side = math.lerp(s.side, v.X / math.max(5, horizontal), response)
	s.forward = math.lerp(s.forward, -v.Z / math.max(5, horizontal), response)
	s.stride += dt * math.min(17, s.speed * 0.43 + 5.7) * math.min(1, s.speed / 2) * (1 - s.flight)
	s.breath += dt * s.style.cadence * (3.4 + s.power)
end

local function locomotion(s: Actor)
	local profile = s.style
	local guard, jump, land = s.guard, s.flight, s.landing
	local move = math.clamp((s.speed - 0.35) / 5, 0, 1) * (1 - jump)
	local run = math.clamp((s.speed - 10) / 10, 0, 1)
	local rising = math.clamp(0.5 + s.vertical / 60, 0, 1)
	local breath = math.sin(s.breath)
	local swing = math.sin(s.stride) * move
	local step = math.cos(s.stride) * move
	local driveLeg = swing * s.forward * (22 + run * 21)
	local sway = math.sin(s.breath * 0.5) * (1 - move)
	local lean = profile.lean * (1 - move) - move * s.forward * (7 + 10 * run) - 12 * land - guard * 7
	local yaw = profile.yaw * (1 - 0.82 * move) + swing * 11 + s.side * 8 + sway * 2
	local bank = -s.side * 12 + swing * 3 + sway * 1.8
	local lift = breath * 0.035 + (swing * swing * 0.14 - move * 0.07) - guard * 0.1 - land * 0.19
	local torso = body(lean + jump * (9 - 11 * rising), yaw, bank, lift, -lean * 0.004, step * 0.055)
	local p = s.out
	p[1] = torso
	p[2] = rot(-lean * 0.75 + jump * (11 * rising - 7) - guard * 8 + breath, -yaw * 0.77, -bank * 0.65)

	local armSwing = swing * (25 + run * 29) * s.forward
	local width = math.lerp(profile.width, 12 + 8 * run, move) + breath * 2 + 9 * s.power + land * 14
	local left = math.lerp(profile.left + 3 * breath, 7 - 16 * run, move) - armSwing
	local right = math.lerp(profile.right - 2 * breath, 7 - 16 * run, move) + armSwing
	left = math.lerp(left, 14 - rising * 51, jump)
	right = math.lerp(right, 5 + rising * 76, jump)
	width = math.lerp(width, 54 - rising * 22, jump)
	p[3] = rot(math.lerp(left, 121, guard), math.lerp(-9, -33, guard), math.lerp(-width, 14, guard))
	p[4] = rot(math.lerp(right, 103, guard), math.lerp(11, 32, guard), math.lerp(width, -12, guard))

	local split = (1 - move) * 10 + guard * 13 + land * 14
	local spread = 4 + (1 - move) * 3 + math.abs(s.side) * (11 - swing * 9) + guard * 7 + land * 8
	local liftFoot = 0.12 + 0.08 * run
	local l = math.lerp(split + driveLeg, 21 + 41 * rising, jump)
	local r = math.lerp(-split - driveLeg, -9 - 34 * rising, jump)
	local counter = torso.Rotation:Inverse()
	p[5] = counter * (rot(l, 6, -spread) + Vector3.new(0, math.max(step, 0) * liftFoot, 0))
	p[6] = counter * (rot(r, -6, spread) + Vector3.new(0, math.max(-step, 0) * liftFoot, 0))
end

local function blend(out: Pose, a: Pose, b: Pose, alpha: number)
	for i = 1, 6 do
		out[i] = if a == b then a[i] else a[i]:Lerp(b[i], alpha)
	end
end

local function sample(s: Actor, now: number)
	local nextTrack = s.pending
	if nextTrack and now >= nextTrack.at then
		table.move(s.out, 1, 6, 1, s.entry)
		s.active = nextTrack
		s.pending = nil
	end
	local track = s.active
	if track then
		local t = (now - track.at) / track.duration
		if t < 1 then
			local start, from = 0, s.entry
			for _, frame in track.clip do
				if t < frame.at then
					blend(s.out, from, frame.pose, frame.ease((t - start) / (frame.at - start)))
					return
				end
				start, from = frame.at, frame.pose
			end
			locomotion(s)
			blend(s.out, from, s.out, cubic((t - start) / (1 - start)))
			return
		end
		s.active = nil
	end
	locomotion(s)
end

local function release(s: Actor)
	s.active = nil
	s.pending = nil
	s.frozenUntil = 0
	s.posed = false
	s.airborne = false
	s.guard, s.flight, s.landing = 0, 0, 0
	s.speed, s.forward, s.side = 0, 0, 0
	for i = 1, 6 do
		s.out[i] = ID
		local motor = s.motors[i]
		if motor and motor.Parent then
			motor.Transform = ID
		end
	end
end

-- A tag may arrive before all six joints or their part references.
local function resolve(s: Actor): BasePart?
	local base = s.motors[1]
	if not base or not base.Part0 or not base.Part1 then
		return nil
	end
	for i = 2, 6 do
		local motor = s.motors[i]
		if not motor or motor.Part0 ~= base.Part1 or not motor.Part1 then
			return nil
		end
	end
	s.root = base.Part0
	return s.root
end

local function step(dt: number)
	local now = Workspace:GetServerTimeNow()
	for model, s in actors do
		local hum = s.humanoid
		if s.ragdoll or (hum and hum.Health <= 0) or not model:IsDescendantOf(Workspace) then
			if s.posed or s.pending then
				release(s)
			end
			continue
		end
		local root = s.root or resolve(s)
		if not root then
			continue
		end
		if now >= s.frozenUntil then
			advance(s, root, math.min(dt, 0.1))
			sample(s, now)
		end
		for i = 1, 6 do
			s.motors[i].Transform = s.out[i]
		end
		s.posed = true
	end
end

local function attach(item: Instance)
	if not item:IsA("Model") or actors[item] then
		return
	end
	local s: Actor = {
		motors = {},
		root = nil,
		humanoid = nil,
		bag = {},
		style = readStyle(item),
		blocking = item:GetAttribute("Blocking") == true,
		ascended = item:GetAttribute("Ascended") == true,
		ragdoll = item:GetAttribute("Ragdoll") == true,
		posed = false,
		out = table.create(6, ID),
		entry = table.create(6, ID),
		active = nil,
		pending = nil,
		lastStamp = -math.huge,
		frozenUntil = 0,
		breath = #item.Name,
		stride = 0,
		forward = 0,
		side = 0,
		speed = 0,
		vertical = 0,
		airborne = false,
		flight = 0,
		landing = 0,
		guard = 0,
		power = 0,
	}
	actors[item] = s

	local function added(child: Instance)
		if child:IsA("Motor6D") then
			local slot = SLOT[child.Name]
			if slot then
				s.motors[slot] = child
				s.root = nil
			end
		elseif child:IsA("Humanoid") then
			s.humanoid = child
		end
	end
	s.bag[1] = item.DescendantAdded:Connect(added)
	s.bag[2] = item.DescendantRemoving:Connect(function(child: Instance)
		local slot = SLOT[child.Name]
		if slot and s.motors[slot] == child then
			s.motors[slot] = nil
			s.root = nil
		elseif child == s.humanoid then
			s.humanoid = nil
		elseif child:IsA("BasePart") then
			s.root = nil
		end
	end)
	s.bag[3] = item.AttributeChanged:Connect(function(name: string)
		if name == "Blocking" then
			s.blocking = item:GetAttribute(name) == true
		elseif name == "Ragdoll" then
			s.ragdoll = item:GetAttribute(name) == true
		elseif name == "Ascended" then
			s.ascended = item:GetAttribute(name) == true
		elseif name == "Fighter" or name == "Relic" or name == "Atlas" then
			s.style = readStyle(item)
		end
	end)
	for _, child in item:GetDescendants() do
		added(child)
	end
end

local function detach(item: Instance)
	if not item:IsA("Model") then
		return
	end
	local s = actors[item]
	if s then
		actors[item] = nil
		for _, connection in s.bag do
			connection:Disconnect()
		end
		table.clear(s.bag)
		release(s)
	end
end

function AnimController.start()
	if started then
		return
	end
	started = true
	CollectionService:GetInstanceAddedSignal(TAG):Connect(attach)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(detach)
	for _, instance in CollectionService:GetTagged(TAG) do
		attach(instance)
	end
	RunService.PreSimulation:Connect(step)
end

function AnimController.play(model: Model, poseName: string, duration: number, startedAt: number?)
	local s = actors[model]
	if not s or s.ragdoll or not (duration > 0 and duration < math.huge) then
		return
	end
	local clip = s.style.moves[poseName] or CLIPS[poseName]
	local now = Workspace:GetServerTimeNow()
	local stamp = startedAt or now
	if not clip or not (stamp >= s.lastStamp and stamp < math.huge and stamp + duration > now) then
		return
	end
	s.lastStamp = stamp
	local pause = math.max(0, s.frozenUntil - math.max(now, stamp))
	s.pending = { clip = clip, at = stamp + pause, duration = duration }
end

function AnimController.freeze(model: Model, seconds: number)
	local s = actors[model]
	if not s or s.ragdoll or not (seconds > 0 and seconds < math.huge) then
		return
	end
	local now = Workspace:GetServerTimeNow()
	local start = math.max(s.frozenUntil, now)
	local finish = now + seconds
	if finish <= start then
		return
	end

	-- Keep the last sampled transforms, and pause both timelines only for uncovered time.
	s.frozenUntil = finish
	local active, pending = s.active, s.pending
	if active then
		active.at += finish - start
	end
	if pending then
		pending.at += math.max(0, finish - math.max(start, pending.at))
	end
end

return AnimController

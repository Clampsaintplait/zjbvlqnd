--!strict
local Kit = require(script.Parent.Kit)
local v, cf, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local m = Enum.Material
local stone, blue, light = rgb(106, 102, 110), rgb(55, 62, 78), rgb(164, 150, 136)
local scarlet, red, wood = rgb(184, 59, 38), rgb(134, 41, 32), rgb(89, 54, 43)
local gold, cream = rgb(193, 141, 69), rgb(244, 221, 182)
local pine = rgb(79, 103, 71)
local pipe = Enum.PartType.Cylinder
local turn = CFrame.Angles
local vertical = turn(0, 0, math.pi / 2)
local block = Kit.part
local Approach = {}

local function land(parent: Instance)
	local terrain = Kit.model(parent, "Terraces")
	local function shelf(
		x1: number,
		x2: number,
		z1: number,
		z2: number,
		top: number,
		kind: Enum.Material,
		shade: Color3
	)
		block(
			terrain,
			"Bed",
			v(x2 - x1, top + 25, z2 - z1),
			cf((x1 + x2) / 2, (top - 25) / 2, (z1 + z2) / 2),
			shade,
			kind,
			true
		)
	end
	shelf(-162, 162, -163, -52, 0, m.Grass, pine)
	shelf(64, 162, -52, 60, 0, m.Grass, pine)
	shelf(-162, -64, -52, -32, 0, m.Grass, pine)
	shelf(-162, -64, 32, 60, 0, m.Grass, pine)
	shelf(-162, -126, -32, 32, 0, m.Grass, pine)
	shelf(-70, -64, -32, 32, 0, m.Grass, pine)
	shelf(-126, -70, -32, 32, -4, m.Slate, blue)
	shelf(-64, 64, -52, 60, -0.89, m.Cobblestone, blue)
	shelf(-162, 162, 60, 170, -16, m.Ground, pine)
	for _, sign in { -1, 1 } do
		block(terrain, "Bluff", v(138, 15.94, 1.5), cf(sign * 93, -8.03, 60.7), stone, m.Rock, true)
		block(terrain, "Lip", v(138, 0.76, 2.4), cf(sign * 93, -0.39, 61), pine, m.Grass, true)
	end
	for i = 0, 11 do
		local a = math.pi / 6 * i
		local cliff = block(terrain, "Boundary", v(87, 99, 2), turn(0, a, 0) * cf(0, 26, -153), pine, m.Rock, true)
		cliff.Transparency = 1
		cliff.CastShadow = false
	end
end

local function court(parent: Instance)
	local yard = Kit.model(parent, "SunCourt")
	local rng = Random.new(817)
	for x = 0, 15 do
		for z = 0, 13 do
			local edge = (x == 1 or x == 14) or (z == 1 or z == 12)
			local pos = cf(-60 + x * 8, -0.45, -48 + z * 8)
			local grey = if edge
				then rgb(108, 108, 118)
				elseif x == 7 or x == 8 then rgb(174, 158, 143)
				else rgb(153, 145, 140)
			local group = Kit.model(yard, "Paver", true)
			local tile = block(
				group,
				"Stone",
				v(7.96, 0.9, 7.96),
				pos,
				grey:Lerp(stone, rng:NextNumber(0, 0.24)),
				if edge then m.Slate else m.Pavement,
				true
			)
			if edge or ((x == 7 or x == 8) and z % 2 == 0) then
				local north = (z == 1 or z == 12)
				block(
					group,
					"Inlay",
					if north then v(7.96, 0.035, 0.17) else v(0.17, 0.035, 7.96),
					pos * cf(0, 0.455, 0),
					gold,
					m.Metal
				)
			end
			if (x == 0 or x == 15 or z == 13) and rng:NextNumber() < 0.59 then
				block(
					group,
					"Moss",
					v(rng:NextNumber(0.8, 3.5), 0.06, rng:NextNumber(0.35, 1.1)),
					tile.CFrame * cf(1, 0.44, 3.38),
					pine,
					m.Grass,
					false,
					false,
					Enum.PartType.Ball
				)
			end
		end
	end
	for z = 0, 9 do
		block(
			yard,
			"Processional",
			v(28, 0.38, 5.96),
			cf(0, -16.16, 111 + z * 6),
			light:Lerp(stone, rng:NextNumber()),
			m.Cobblestone,
			true,
			true
		)
	end
end

local function toro(parent: Instance, at: CFrame, lit: boolean)
	local h = Kit.model(parent, "StoneLantern", true)
	local function course(y: number, w: number, t: number, c: Color3, kind: Enum.Material)
		return block(h, "Tier", v(w, t, w), at * cf(0, y, 0), c, kind, true)
	end
	course(0.24, 3, 0.52, stone, m.Cobblestone)
	course(0.78, 2.38, 0.68, light, m.Slate)
	block(h, "Stem", v(2.88, 1.4, 1.4), at * cf(0, 2.39, 0) * vertical, stone, m.Slate, true, false, pipe)
	course(3.78, 2.33, 0.43, light, m.Slate)
	local core = course(4.78, 1.82, 1.55, rgb(255, 180, 94), m.Neon)
	if lit then
		Kit.light(core, rgb(255, 149, 70), 16, 1.8)
	end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			block(h, "Stile", v(0.24, 1.72, 0.24), at * cf(x * 0.93, 4.78, z * 0.93), blue, m.Slate)
		end
	end
	course(5.65, 3.45, 0.32, blue, m.Slate)
	course(5.95, 2.84, 0.32, stone, m.Slate)
	course(6.23, 2.05, 0.24, stone, m.Slate)
	course(6.49, 1.2, 0.28, blue, m.Slate)
	block(h, "Pearl", v(0.73, 0.94, 0.73), at * cf(0, 7, 0), light, m.Slate, false, false, Enum.PartType.Ball)
end

local function gate(parent: Instance, base: CFrame, s: number)
	local gateModel = Kit.model(parent, "VermilionGate")
	for _, k in { -1, 1 } do
		local pillar = Kit.model(gateModel, "Cypress", true)
		local axis = base * cf(k * 14 * s, 0, 0) * turn(0, 0, k * 0.042)
		local function ring(y: number, length: number, d: number, color: Color3, mat: Enum.Material)
			block(
				pillar,
				"Column",
				v(length, d, d) * s,
				axis * cf(0, y * s, 0) * vertical,
				color,
				mat,
				true,
				false,
				pipe
			)
		end
		ring(12, 24.1, 2.7, scarlet, m.Wood)
		ring(0.55, 1.35, 4.54, stone, m.Slate)
		ring(2.55, 3.33, 3.22, blue, m.Metal)
		for _, y in { 1.86, 4.2, 17.58, 21.9 } do
			ring(y, 0.26, 3.27, gold, m.Metal)
		end
		ring(23.22, 1.24, 4.16, red, m.Wood)
		block(pillar, "Head", v(5.7, 0.57, 4.21) * s, axis * cf(0, 23.95 * s, 0), gold, m.Metal, true)
	end
	local lintel = Kit.model(gateModel, "Lintel", true)
	block(lintel, "Tie", v(38, 1.89, 1.66) * s, base * cf(0, 18.8 * s, 0), scarlet, m.Wood, true)
	block(lintel, "Keystone", v(4.14, 4.65, 2.2) * s, base * cf(0, 21.85 * s, 0), red, m.Wood, true)
	for _, k in { -1, 1 } do
		local plaque = base * cf(0, 21.71 * s, k * 1.23 * s)
		block(lintel, "Tablet", v(3.19, 4.02, 0.37) * s, plaque, blue, m.Metal)
		block(
			lintel,
			"Star",
			v(1.9, 1.9, 0.34) * s,
			plaque * cf(0, 0, k * 0.09 * s) * turn(0, 0, math.pi / 4),
			gold,
			m.Metal
		)
		block(
			lintel,
			"Eclipse",
			v(1.12, 1.12, 0.38) * s,
			plaque * cf(0, 0, k * 0.11 * s) * turn(0, 0, math.pi / 4),
			blue,
			m.Metal
		)
	end
	for i = -4, 4 do
		local head = Kit.model(gateModel, "Eave", true)
		local axis = base * cf(i * 5.25 * s, (24.78 + (i / 4) ^ 4 * 1.75) * s, 0) * turn(0, 0, 0.0062 * i ^ 3)
		block(head, "Kasagi", v(5.33, 1.88, 3.5) * s, axis, scarlet, m.Wood, true)
		block(head, "Gilt", v(5.41, 0.19, 3.93) * s, axis * cf(0, 0.98 * s, 0), gold, m.Metal)
		block(head, "Cap", v(5.47, 0.75, 4.18) * s, axis * cf(0, 1.42 * s, 0), blue, m.Slate, true)
	end
	local function swag(x: number): Vector3
		return base * v(x * s, (15.6 + x * x * 0.011) * s, 0)
	end
	for i = -5, 4 do
		local x = i * 2.6
		Kit.beam(lintel, "Straw", swag(x), swag(x + 2.6), 0.39 * s, 0.42 * s, rgb(201, 157, 100), m.Fabric)
		if i % 2 == 0 then
			for n = 0, 2 do
				block(
					lintel,
					"PrayerFold",
					v(0.56, 0.88, 0.095) * s,
					cf(swag(x)) * cf((n % 2) * 0.26 * s, -(0.4 + 0.56 * n) * s, 0) * turn(0, 0, (-1) ^ n * 0.52),
					cream,
					m.Fabric
				)
			end
		end
	end
end

local function stairs(parent: Instance)
	local rise = Kit.model(parent, "PilgrimSteps")
	for i = 0, 29 do
		local at = cf(0, -(i + 1) * 16 / 30, 60.8 + i * 1.6)
		for _, k in { -1, 1 } do
			block(
				rise,
				"Granite",
				v(21.99, 0.72, 1.59),
				at * cf(11 * k, -0.36, 0),
				if i % 2 == 0 then stone else light,
				m.Slate,
				true,
				true
			)
			if i % 5 == 0 then
				local plinth = at * cf(22 * k, 0, 0)
				toro(rise, plinth, i % 10 == 0)
				local endPt = plinth * cf(0, -16 / 6, 8)
				Kit.beam(rise, "Parapet", plinth.Position, endPt.Position, 1.6, 3.6, stone, m.Brick, true, true)
				Kit.beam(
					rise,
					"Handrail",
					plinth.Position + v(0, 2.96, 0),
					endPt.Position + v(0, 2.96, 0),
					1.12,
					0.72,
					light,
					m.Slate,
					true,
					true
				)
			end
		end
	end
	block(
		rise,
		"Subgrade",
		v(44, 2.4, 50.65),
		cf(0, -10.42, 84) * turn(math.atan(1 / 3), 0, 0),
		blue,
		m.Cobblestone,
		true
	)
	gate(rise, cf(0, 0, 57.5), 1)
	gate(rise, cf(0, -16, 115), 0.86)
	for _, k in { -1, 1 } do
		toro(rise, cf(18 * k, 0, 53), true)
		toro(rise, cf(17 * k, -16, 126), true)
	end
end

local function walls(parent: Instance)
	local rim = Kit.model(parent, "GardenWall")
	for _, k in { -1, 1 } do
		for _, z in { -42, -32, -22, 22, 32, 42 } do
			local at = cf(k * 63, 0, z)
			local wall = Kit.model(rim, "Panel", true)
			block(wall, "Plinth", v(2.4, 2.5, 9.95), at * cf(0, 1.21, 0), stone, m.Cobblestone, true)
			block(wall, "Plaster", v(1.34, 4.6, 9.95), at * cf(0, 4.7, 0), cream, m.Limestone, true)
			block(wall, "Timber", v(1.68, 7.19, 0.69), at * cf(0, 3.53, 4.6), wood, m.Wood)
			for _, side in { -1, 1 } do
				block(
					wall,
					"Tile",
					v(1.76, 0.42, 9.95),
					at * cf(side * 0.79, 7.3, 0) * turn(0, 0, -side * 0.35),
					blue,
					m.Slate,
					true
				)
			end
		end
		toro(rim, cf(60 * k, 0, 14), true)
		toro(rim, cf(60 * k, 0, -14), true)
	end
	local yard = Kit.model(parent, "TrainingGround")
	for _, z in { -22, 24 } do
		for j = 0, 2 do
			local post = Kit.model(yard, "Striker", true)
			local axis = cf(39 + j * 7, 0, z)
			block(post, "Post", v(6, 1.6, 1.6), axis * cf(0, 3, 0) * vertical, wood, m.Wood, true, false, pipe)
			for _, y in { 1.3, 4.2, 4.55, 4.9 } do
				block(
					post,
					"Cord",
					v(0.28, 1.71, 1.71),
					axis * cf(0, y, 0) * vertical,
					cream,
					m.Fabric,
					false,
					false,
					pipe
				)
			end
			block(post, "Crossbar", v(4, 0.55, 0.55), axis * cf(0, 3, 0) * turn(0, j * 0.76, 0), red, m.Wood, true)
		end
	end
	for _, sign in { -1, 1 } do
		local rack = Kit.model(yard, "PracticeRack", true)
		local at = cf(58, 0, sign * 29)
		for _, z in { -3, 3 } do
			block(rack, "Rail", v(0.8, 5, 0.8), at * cf(0, 2.5, z), wood, m.Wood, true)
		end
		for i = 1, 3 do
			block(rack, "Baton", v(0.32, 0.32, 8.6), at * cf(-0.52, i * 1.2, 0), gold, m.Wood, true)
		end
	end
end
function Approach.build(parent: Instance)
	land(parent)
	court(parent)
	stairs(parent)
	walls(parent)
end
return Approach

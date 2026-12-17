--!strict
local Debris = game:GetService("Debris")
local State = require(script.Parent.State)
local Destruction = require(script.Parent.DestructionService)
type Actor = State.Actor
export type Strike = {
	damage: number,
	category: string?,
	stun: number?,
	power: number?,
	lift: number?,
	down: boolean?,
	heavy: boolean?,
	bypass: boolean?,
	sure: boolean?,
	tag: string?,
	direction: Vector3?,
	impact: number?,
}
local Battle = {}
local UP = Vector3.yAxis
local ray = RaycastParams.new()
ray.RespectCanCollide = true
local search = OverlapParams.new()
local terrain = workspace:FindFirstChild("Starfall")
if terrain then
	ray.IncludeInstances = { terrain }
end

local function resolve(parts: { BasePart }, a: Actor, origin: Vector3, reach: number, through: boolean?): { Actor }
	local seen: { [Model]: boolean } = { [a.body] = true }
	local found: { Actor } = {}
	for _, part in parts do
		local model = part.Parent
		if not model or not model:IsA("Model") or seen[model] then
			continue
		end
		seen[model] = true
		local other = State.get(model)
		if not other or not State.live(other) then
			continue
		end
		local delta = other.root.Position - origin
		if delta.Magnitude > reach or (not through and workspace:Raycast(origin, delta, ray)) then
			continue
		end
		table.insert(found, other)
	end
	table.sort(found, function(x: Actor, y: Actor)
		return (x.root.Position - origin).Magnitude < (y.root.Position - origin).Magnitude
	end)
	return found
end

function Battle.radius(a: Actor, center: Vector3, radius: number, through: boolean?): { Actor }
	return resolve(workspace:GetPartBoundsInRadius(center, radius, search), a, center, radius, through)
end

function Battle.line(
	a: Actor,
	dir: Vector3,
	reach: number,
	width: number,
	through: boolean?,
	height: number?
): { Actor }
	local origin = a.root.Position
	local box = CFrame.lookAt(origin, origin + dir) * CFrame.new(0, 0, -reach / 2)
	local found = resolve(
		workspace:GetPartBoundsInBox(box, Vector3.new(width, height or 7, reach), search),
		a,
		origin,
		reach + 1.4,
		through
	)
	for n = #found, 1, -1 do
		if dir:Dot(found[n].root.Position - origin) < -0.2 then
			table.remove(found, n)
		end
	end
	return found
end

function Battle.move(a: Actor, point: Vector3, facing: Vector3)
	local delta = point - a.root.Position
	local wall = if delta.Magnitude > 0.1 then workspace:Spherecast(a.root.Position, 1.15, delta, ray) else nil
	local safe = if wall then a.root.Position + delta.Unit * math.max(wall.Distance - 0.2, 0) else point
	State.force(a, 0.14)
	a.root.AssemblyLinearVelocity = Vector3.zero
	a.body:PivotTo(CFrame.lookAt(safe, safe + State.flat(facing)))
	a.lastSafe = a.root.CFrame
end

function Battle.dash(a: Actor, velocity: Vector3, time: number)
	State.force(a, time + 0.09)
	if a.dashMover then
		a.dashMover:Destroy()
	end
	local point = Instance.new("Attachment")
	point.Name = "Stride"
	point.Parent = a.root
	local motor = Instance.new("LinearVelocity")
	motor.Name = "Stride"
	motor.Attachment0 = point
	motor.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	motor.PrimaryTangentAxis = Vector3.xAxis
	motor.SecondaryTangentAxis = Vector3.zAxis
	motor.RelativeTo = Enum.ActuatorRelativeTo.World
	motor.PlaneVelocity = Vector2.new(velocity.X, velocity.Z)
	motor.MaxForce = a.root.AssemblyMass * 2600
	motor.Parent = a.root
	a.dashMover = motor
	Debris:AddItem(point, time + 0.1)
	task.delay(time, function()
		if a.dashMover == motor then
			a.dashMover = nil
			motor:Destroy()
			if State.live(a) then
				local v = a.root.AssemblyLinearVelocity
				a.root.AssemblyLinearVelocity = Vector3.new(v.X * 0.17, v.Y, v.Z * 0.17)
			end
		end
	end)
end

local function launch(a: Actor, b: Actor, hit: Strike)
	local dir = hit.direction or State.flat(b.root.Position - a.root.Position)
	local power = hit.power or 0
	local lift = hit.lift or 0
	if power == 0 and lift == 0 then
		return
	end
	State.force(b, 0.45)
	b.root.AssemblyLinearVelocity = dir * power + UP * lift
	if power >= 34 then
		local distance = power * 0.38
		local wall = workspace:Spherecast(b.root.Position, 1.04, dir * distance, ray)
		if wall and math.abs(wall.Normal.Y) < 0.62 then
			local contact = wall.Position
			task.delay(math.max(0.02, wall.Distance / power - 0.015), function()
				if not State.live(b) or (contact - b.root.Position).Magnitude > 8 or b.invulnerable > State.now() then
					return
				end
				Destruction.hit(contact, hit.impact or 7, dir * 16)
				b.root.AssemblyLinearVelocity = wall.Normal * math.min(42, power * 0.38) + UP * 19
				State.effect(b, "Smash", contact, contact, 0.32)
				b.body:SetAttribute("WallTime", State.now())
			end)
		end
	end
end

local function credit(a: Actor, b: Actor, damage: number)
	local now = State.now()
	a.lastCombat = now
	b.lastCombat = now
	a.lastContact = now
	a.contacts += 1
	a.total += damage
	b.lastSource = a.body
	b.lastHit = now
	State.meter(a, damage * 0.94)
	State.meter(b, damage * 0.49)
	if b.bot then
		b.body:SetAttribute("ComboTaken", math.round(a.total))
	end
	local p = a.player
	if not p then
		return
	end
	p:SetAttribute("TotalDamage", (p:GetAttribute("TotalDamage") :: number) + damage)
	State.feedback:FireClient(p, "Combo", a.contacts, math.round(a.total))
	if b.h.Health <= 0 and b.player then
		p:SetAttribute("Kills", (p:GetAttribute("Kills") :: number) + 1)
		State.feedback:FireAllClients("Feed", a.style .. " defeated " .. b.style)
	end
end

function Battle.hit(a: Actor, b: Actor, hit: Strike): boolean
	local now = State.now()
	if a == b or not State.live(a) or not State.live(b) or b.invulnerable > now then
		return false
	end
	local point = b.root.Position
	local tag = hit.tag or "Hit"
	if not hit.sure and not hit.bypass then
		local toward = State.flat(a.root.Position - point)
		if b.counter > now then
			b.counter = 0
			State.pose(b, "Kick", 0.52)
			Battle.hit(
				b,
				a,
				{ damage = 18, stun = 0.96, power = 54, lift = 23, down = true, bypass = true, tag = "Counter" }
			)
			return false
		end
		if b.blocking and State.flat(b.root.CFrame.LookVector):Dot(toward) > 0.14 then
			if b.parry > now then
				b.parry = 0
				State.stun(a, 0.63)
				State.pose(b, "Parry", 0.38)
				State.feedback:FireAllClients("Hit", b.body, a.body, point, 0, "Parry", 0.055)
				return false
			end
			b.guard = math.max(0, b.guard - (if hit.heavy then 100 else 17 + hit.damage * 0.25))
			b.guardTime = now + 1.3
			b.body:SetAttribute("Guard", math.round(b.guard))
			if b.guard > 0 then
				State.feedback:FireAllClients("Hit", a.body, b.body, point, 0, "Guard", 0.035)
				return false
			end
			tag = "Break"
		end
	end
	local damage = math.min(b.h.Health, hit.damage * (if a.ascended then 1.13 else 1))
	if damage <= 0 then
		return false
	end
	local time = if tag == "Break" then 1.15 else hit.stun or 0.32
	State.stun(b, time, hit.down)
	if not hit.down then
		State.pose(b, "Hurt", math.min(0.36, math.max(0.12, time)))
	end
	launch(a, b, hit)
	b.h:TakeDamage(damage)
	credit(a, b, damage)
	local freeze = if tag == "Pulse" then 0.09 elseif hit.down or hit.heavy then 0.071 else 0.04
	State.feedback:FireAllClients("Hit", a.body, b.body, point, damage, tag, freeze)
	if hit.impact then
		Destruction.hit(point - 2 * UP, hit.impact)
	end
	return true
end

function Battle.sweep(a: Actor, targets: { Actor }, hit: Strike): number
	local count = 0
	for _, b in targets do
		if Battle.hit(a, b, hit) then
			count += 1
		end
	end
	return count
end
return Battle

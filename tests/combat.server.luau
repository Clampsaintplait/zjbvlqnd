--!strict
local services = game:GetService("ServerScriptService").Services
local State = require(services.State)
local Combat = require(services.Combat)
local Battle = require(services.Battle)
local Destruction = require(services.DestructionService)
local player = assert(game:GetService("Players"):GetPlayers()[1])
local a = assert(State.get(assert(player.Character)))
local b = assert(State.get(workspace:WaitForChild("Practice"):WaitForChild("Weakest Dummy") :: Model))
local forward = -Vector3.zAxis
local function setup(at: Vector3, range: number)
	for _, actor in { a, b } do
		State.cancel(actor)
		State.stand(actor)
		State.force(actor, 4)
		actor.invulnerable = 0
		actor.parry = 0
		actor.h.Health = actor.h.MaxHealth
		actor.root.AssemblyAngularVelocity = Vector3.zero
		actor.root.AssemblyLinearVelocity = Vector3.zero
		actor.lastCombat = State.now()
		actor.guard = 100
	end
	local target = at + forward * range
	a.body:PivotTo(CFrame.lookAt(at, target))
	b.body:PivotTo(CFrame.lookAt(target, at))
	task.wait(0.095)
end
local base = Vector3.new(-14, 3, 10.5)
local function press(name: string, option: string?)
	Combat.input(player, name, forward, option or "")
end
local function chain()
	for n = 1, 3 do
		press("M1")
		task.wait(0.345)
		assert(a.combo == n, `M1 sequence {n}`)
	end
end
setup(base, 4.5)
chain()
press("M1")
task.wait(0.246)
local total = b.h.MaxHealth - b.h.Health
assert(total == 26, `combo dealt {total}`)
assert(b.body:GetAttribute("Ragdoll") == true)
assert(not b.h:FindFirstChildOfClass("Animator"))
Combat.action(b, "Dash", -forward, "Back")
assert(not b.h.PlatformStand and not State.ready(b, "Evasive"))
setup(base, 4.5)
chain()
press("M1", "Rise")
task.wait(0.257)
assert(a.body:GetAttribute("LastStrike") == "Uppercut" and b.root.AssemblyLinearVelocity.Y > 18, "uppercut")
setup(base, 4.5)
chain()
a.root.AssemblyLinearVelocity = Vector3.new(0, 46, 0)
task.wait(0.135)
assert(a.h.FloorMaterial == Enum.Material.Air)
press("M1")
task.wait(0.24)
assert(a.body:GetAttribute("LastStrike") == "Downslam" and b.h.PlatformStand and Destruction.count() > 0, "downslam")
setup(base, 4.5)
State.block(b, true)
assert(not Battle.hit(a, b, { damage = 10 }) and b.guard < 100 and b.h.Health == b.h.MaxHealth, "block")
assert(Battle.hit(a, b, { damage = 8, heavy = true }) and not b.blocking and b.stunned > State.now(), "break")
setup(base, 4.5)
press("Block")
assert(not Battle.hit(b, a, { damage = 12 }) and b.stunned > State.now(), "parry")
press("StopBlock")
setup(base, 16)
press("Dash", "Dash")
task.wait(0.37)
assert(b.h.Health < b.h.MaxHealth, "dash confirm")
local forwardTravel = (a.root.Position - base).Magnitude
assert(forwardTravel > 7, "dash motion")
for _, choice in { "Left", "Right", "Back" } do
	setup(base, 4.5)
	State.cool(a, "Dash", 0)
	press("Dash", choice)
	assert(a.invulnerable > State.now())
	task.wait(0.26)
	local delta = a.root.Position - base
	assert(
		(choice == "Left" and delta.X < -4) or (choice == "Right" and delta.X > 4) or (choice == "Back" and delta.Z > 4),
		choice
	)
end
setup(Vector3.new(51, 3, 32), 4)
b.body:PivotTo(CFrame.new(56, 3, 32))
assert(Battle.hit(a, b, { damage = 10, stun = 0.9, power = 58, direction = Vector3.xAxis }))
task.wait(0.34)
assert(b.body:GetAttribute("WallTime"), "wall contact")
setup(base, 4.5)
State.meter(a, 100)
press("Awaken")
task.wait(0.62)
assert(a.ascended and a.meter < 100)
State.form(a, false)
return {
	comboDamage = total,
	uppercut = true,
	downslam = true,
	parry = true,
	guardBreak = true,
	evasive = true,
	dashes = 4,
	forwardTravel = forwardTravel,
	wall = true,
	awakening = true,
}

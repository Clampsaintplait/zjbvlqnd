--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Maid = require(Shared.Maid)
local Net = require(Shared.Net)
local Ragdoll = require(script.Parent.Ragdoll)
local Codex = require(Shared.Codex)

export type Actor = {
	body: Model,
	root: BasePart,
	h: Humanoid,
	player: Player?,
	style: string,
	bot: string?,
	connections: Maid.Bag,
	busy: number,
	stunned: number,
	down: number,
	invulnerable: number,
	guard: number,
	parry: number,
	blocking: boolean,
	guardTime: number,
	energy: number,
	meter: number,
	ascended: boolean,
	serial: number,
	combo: number,
	lastM1: number,
	contacts: number,
	total: number,
	lastContact: number,
	lastCombat: number,
	deadlines: { [string]: number },
	home: CFrame,
	lastSafe: CFrame,
	forcedUntil: number,
	owned: boolean,
	aim: Vector3,
	counter: number,
	dashMover: LinearVelocity?,
	lastSource: Model?,
	lastHit: number,
}

local State = {}
local actors: { [Model]: Actor } = {}
State.all = actors
local wire = Net.open()
State.feedback = wire.Feedback

function State.now(): number
	return workspace:GetServerTimeNow()
end

function State.live(a: Actor): boolean
	return actors[a.body] == a and a.h.Health > 0 and a.body.Parent ~= nil
end

function State.get(body: Model): Actor?
	return actors[body]
end

function State.flat(d: Vector3): Vector3
	local f = Vector3.new(d.X, 0, d.Z)
	return if f.Magnitude > 0.01 then f.Unit else -Vector3.zAxis
end

function State.color(a: Actor): Color3
	local card = Codex.cards[a.style]
	return if card then card.color else Color3.fromRGB(246, 192, 116)
end

function State.effect(a: Actor, key: string, origin: Vector3, goal: Vector3, duration: number, color: Color3?)
	State.feedback:FireAllClients("Spell", key, origin, goal, color or State.color(a), duration, a.body)
end

function State.notify(a: Actor, words: string)
	if a.player then
		State.feedback:FireClient(a.player, "Notice", words, State.color(a))
	end
end

function State.pose(a: Actor, pose: string, duration: number)
	State.feedback:FireAllClients("Motion", a.body, pose, duration, State.now())
end

function State.begin(a: Actor, pose: string, duration: number, recovery: number?)
	a.serial += 1
	a.busy = State.now() + (recovery or duration)
	State.pose(a, pose, duration)
end

function State.after(a: Actor, delayTime: number, action: () -> ())
	local serial = a.serial
	task.delay(delayTime, function()
		if State.live(a) and a.serial == serial then
			action()
		end
	end)
end

function State.cool(a: Actor, key: string, span: number)
	local deadline = State.now() + span
	a.deadlines[key] = deadline
	a.body:SetAttribute("CD" .. key, deadline)
	a.body:SetAttribute("Span" .. key, span)
end

function State.ready(a: Actor, key: string): boolean
	return State.now() >= (a.deadlines[key] or 0)
end

function State.block(a: Actor, on: boolean)
	if a.blocking == on then
		return
	end
	a.blocking = on
	a.body:SetAttribute("Blocking", on)
	if on and not a.bot then
		a.parry = State.now() + 0.155
	end
end

function State.cancel(a: Actor)
	a.serial += 1
	a.counter = 0
	a.combo = 0
	a.busy = 0
	State.block(a, false)
	if a.dashMover then
		a.dashMover:Destroy()
		a.dashMover = nil
	end
end

function State.force(a: Actor, duration: number)
	if a.player and not a.owned and not a.root.Anchored then
		a.root:SetNetworkOwner(nil)
		a.owned = true
	end
	a.forcedUntil = math.max(a.forcedUntil, State.now() + duration)
end

function State.refresh(a: Actor)
	local now = State.now()
	local disabled = now < a.stunned or now < a.down
	local walking = if a.ascended then Config.Walk + 3 else Config.Walk
	a.h.WalkSpeed = if disabled
		then 0
		elseif a.blocking then 6
		elseif a.bot and a.bot ~= "Sparring Bot" then 0
		else walking
	a.h.JumpPower = if disabled or a.blocking then 0 else Config.Jump
	a.body:SetAttribute("Stunned", disabled)
end

function State.stun(a: Actor, duration: number, down: boolean?)
	if duration <= 0 then
		return
	end
	State.cancel(a)
	a.stunned = math.max(a.stunned, State.now() + duration)
	State.force(a, duration + 0.08)
	if down then
		a.down = a.stunned
		Ragdoll.set(a.body, true)
	end
	State.refresh(a)
end

function State.stand(a: Actor)
	a.down = 0
	a.stunned = 0
	Ragdoll.set(a.body, false)
	State.refresh(a)
end

function State.meter(a: Actor, change: number)
	if a.ascended and change > 0 then
		return
	end
	a.meter = math.clamp(a.meter + change, 0, 100)
	a.body:SetAttribute("Meter", math.floor(a.meter))
end

function State.form(a: Actor, ascended: boolean)
	a.ascended = ascended
	a.body:SetAttribute("Ascended", ascended)
	for slot = 1, 4 do
		State.cool(a, tostring(slot), 0)
	end
	if ascended then
		a.h.Health = math.min(a.h.MaxHealth, a.h.Health + 18)
		local point = a.root.Position
		State.effect(a, "Wake", point, point, 1)
	else
		State.cancel(a)
		State.meter(a, -100)
	end
	State.refresh(a)
end

function State.add(body: Model, player: Player?, bot: string?): Actor
	local h = assert(body:FindFirstChildOfClass("Humanoid"))
	local root = assert(body.PrimaryPart)
	local a: Actor = {
		body = body,
		root = root,
		h = h,
		player = player,
		style = (body:GetAttribute("Fighter") :: string?) or "Training",
		bot = bot,
		connections = {},
		busy = 0,
		stunned = 0,
		down = 0,
		invulnerable = 0,
		guard = 100,
		parry = 0,
		blocking = false,
		guardTime = 0,
		energy = 100,
		meter = 0,
		ascended = false,
		serial = 0,
		combo = 0,
		lastM1 = 0,
		contacts = 0,
		total = 0,
		lastContact = 0,
		lastCombat = 0,
		deadlines = {},
		home = root.CFrame,
		lastSafe = root.CFrame,
		forcedUntil = 0,
		owned = false,
		aim = root.CFrame.LookVector,
		counter = 0,
		dashMover = nil,
		lastSource = nil,
		lastHit = 0,
	}
	Ragdoll.prepare(body)
	actors[body] = a
	body:SetAttribute("Meter", 0)
	body:SetAttribute("Energy", 100)
	body:SetAttribute("Guard", 100)
	body:SetAttribute("Ascended", false)
	body:SetAttribute("Ragdoll", false)
	local function remove()
		actors[body] = nil
		a.serial += 1
		Maid.clean(a.connections)
	end
	table.insert(a.connections, body.Destroying:Connect(remove))
	table.insert(a.connections, h.Died:Connect(remove))
	State.refresh(a)
	return a
end

function State.step(a: Actor, dt: number)
	local now = State.now()
	if a.down > 0 and now >= a.down then
		State.stand(a)
	end
	if a.stunned > 0 and now >= a.stunned then
		a.stunned = 0
		State.refresh(a)
	end
	if a.guard < 100 and now > a.guardTime and not a.blocking then
		a.guard = math.min(100, a.guard + dt * 15)
		a.body:SetAttribute("Guard", math.ceil(a.guard))
	end
	if a.ascended then
		State.meter(a, -dt * 2.5)
		if a.meter <= 0 then
			State.form(a, false)
		end
	end
	if a.contacts > 0 and now - a.lastContact > 1.65 then
		a.contacts = 0
		a.total = 0
	end
	local player = a.player
	if not player then
		return
	end
	if now > a.forcedUntil then
		if a.owned and player.Parent == Players then
			a.root:SetNetworkOwner(player)
			a.owned = false
		else
			local delta = a.root.Position - a.lastSafe.Position
			if Vector3.new(delta.X, 0, delta.Z).Magnitude > math.max(8, 48 * dt) or delta.Y > math.max(15, 90 * dt) then
				a.body:PivotTo(a.lastSafe)
				a.root.AssemblyLinearVelocity = Vector3.zero
				State.cancel(a)
			end
		end
	end
	a.lastSafe = a.root.CFrame
end

return State

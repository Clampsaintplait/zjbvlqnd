--!strict
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Codex = require(Shared.Codex)
local State = require(script.Parent.State)
local Battle = require(script.Parent.Battle)
local Destruction = require(script.Parent.DestructionService)
type Actor = State.Actor
local Combat = {}
local UP = Vector3.yAxis
local comboPoses = { "Jab", "Cross", "Hook", "Finish" }
local trainingMoves = { "Uppercut", "Rush", "Kick", "Slam" }
local dashOptions: { [string]: boolean } = { Dash = true, Back = true, Left = true, Right = true }
local settings: { [string]: boolean } = { Shake = true, Sound = true, Debris = true }
local changeFighter: (Player) -> ()

local function melee(a: Actor, option: string)
	local now = State.now()
	a.combo = if now - a.lastM1 > 1.22 then 1 else a.combo % 4 + 1
	a.lastM1 = now
	local stage = a.combo
	local last = stage == 4
	local dir = State.flat(a.root.CFrame.LookVector)
	local air = a.h.FloorMaterial == Enum.Material.Air
	local variant = comboPoses[stage]
	if last then
		if option == "Rise" and (not air or a.root.AssemblyLinearVelocity.Y > 18) then
			variant = "Uppercut"
		elseif air then
			variant = "Downslam"
		end
	end
	local duration = if last then 0.65 else 0.31
	State.begin(a, variant, duration)
	a.body:SetAttribute("LastStrike", variant)
	a.body:SetAttribute("LastStrikeTime", now)
	State.after(a, if last then 0.19 else 0.104, function()
		local down = variant == "Downslam"
		local upper = variant == "Uppercut"
		local hit: Battle.Strike = {
			damage = if last then 10 else (if stage == 3 then 6 else 5),
			stun = if last then 1.14 else 0.405,
			power = if last then (if down or upper then 5 else 54) else 2,
			lift = if upper then 77 elseif down then -92 elseif last then 20 else 0,
			heavy = down,
			down = last,
			tag = if last then variant else "Hit",
			direction = dir,
			impact = if down then 7 else nil,
		}
		local targets = Battle.line(a, dir, 6.3, 5.4, false, if down then 19 else 7)
		Battle.sweep(a, targets, hit)
		if down then
			local ground = a.root.Position + dir * 3.2 - UP * 5.5
			State.effect(a, "Smash", a.root.Position, ground, 0.35)
			Destruction.hit(ground, 6)
		end
	end)
end

local function dash(a: Actor, option: string, cancel: boolean)
	local now = State.now()
	local direction = if dashOptions[option] then option else "Dash"
	local front = direction == "Dash" and not cancel
	local axis = State.flat(a.aim)
	local right = axis:Cross(UP)
	local dir = if direction == "Left"
		then -right
		elseif direction == "Right" then right
		elseif direction == "Back" or cancel then -axis
		else axis
	if cancel then
		State.stand(a)
		direction = "Back"
		a.body:SetAttribute("EvasiveUntil", now + 16)
		State.cool(a, "Evasive", 16)
	elseif not State.ready(a, "Dash") then
		return
	end
	State.cool(a, "Dash", if front then 3.6 else 1.9)
	State.begin(a, direction, if front then 0.48 else 0.33)
	if not front then
		a.invulnerable = now + (if cancel then 0.42 else 0.16)
	end
	local start = a.root.Position
	Battle.dash(a, dir * (if front then 78 else 72), if front then 0.26 else 0.19)
	State.effect(a, "Blink", start, start + dir * (if front then 18 else 12), 0.27)
	if not front then
		return
	end
	local contacted = false
	for i = 1, 5 do
		State.after(a, i * 0.051, function()
			if contacted then
				return
			end
			local other = Battle.line(a, dir, 6.4, 5.2)[1]
			if not other then
				return
			end
			contacted = true
			if a.dashMover then
				a.dashMover:Destroy()
				a.dashMover = nil
			end
			a.root.AssemblyLinearVelocity = Vector3.zero
			State.pose(a, "Palm", 0.27)
			Battle.hit(a, other, { damage = 9, stun = 0.56, power = 6, tag = "Dash" })
		end)
	end
end

local function skill(a: Actor, slot: number)
	local scale = if a.ascended then 1.42 else 1
	local dir = State.flat(a.aim)
	State.cool(a, tostring(slot), if slot == 4 then 9 else 6)
	State.begin(a, trainingMoves[slot], 0.62)
	if slot == 2 then
		Battle.dash(a, dir * 71, 0.2)
	end
	State.after(a, 0.245, function()
		local point = a.root.Position + dir * 3
		State.effect(a, if slot == 3 then "Crescent" else "Smash", a.root.Position, point, 0.42)
		local targets = if slot == 4 then Battle.radius(a, point, 10 * scale) else Battle.line(a, dir, 7 * scale, 6.7)
		Battle.sweep(a, targets, {
			damage = (12 + slot) * scale,
			power = if slot == 1 then 6 else 45 * scale,
			lift = if slot == 1 then 66 else 21,
			down = true,
			heavy = true,
			stun = 1.12,
			tag = "Finish",
			impact = 6 * scale,
		})
		Destruction.hit(point, 6 * scale)
	end)
end

function Combat.action(a: Actor, action: string, aim: Vector3, option: string)
	if not State.live(a) then
		return
	end
	local now = State.now()
	if action == "StopBlock" then
		State.block(a, false)
		State.refresh(a)
		return
	end
	if a.down > now and action == "Dash" and State.ready(a, "Evasive") then
		a.aim = aim
		dash(a, option, true)
		return
	end
	if now < math.max(a.stunned, a.down, a.busy) then
		return
	end
	a.aim = aim
	if action == "Block" then
		if not a.blocking and State.ready(a, "Guard") and a.guard >= 12 then
			State.block(a, true)
			State.cool(a, "Guard", 0.48)
			State.refresh(a)
		end
		return
	end
	if a.blocking then
		return
	end
	if action == "M1" then
		melee(a, option)
	elseif action == "Dash" then
		dash(a, option, false)
	elseif action == "Awaken" and a.meter >= 100 and not a.ascended then
		State.begin(a, "Awaken", 1.1)
		State.after(a, 0.44, function()
			State.form(a, true)
		end)
	elseif action == "Skill" and option:match("^[1-4]$") and State.ready(a, option) then
		skill(a, assert(tonumber(option)))
	end
end

function Combat.input(player: Player, action: string, aim: Vector3, option: string)
	local character = player.Character
	if not character then
		return
	end
	local a = State.get(character)
	if not a or a.player ~= player then
		return
	end
	if action == "Setting" and settings[option] then
		if State.ready(a, "Setting") then
			State.cool(a, "Setting", 0.22)
			player:SetAttribute(option, not player:GetAttribute(option))
		end
		return
	end
	if action == "Select" and table.find(Codex.order, option) and option ~= a.style then
		if State.now() - a.lastCombat < 8 or a.ascended or a.busy > State.now() then
			State.notify(a, "Switch after combat")
			return
		end
		local last = (player:GetAttribute("LastSelection") :: number?) or 0
		if State.now() - last < 2 then
			return
		end
		player:SetAttribute("LastSelection", State.now())
		player:SetAttribute("Fighter", option)
		changeFighter(player)
		return
	end
	Combat.action(a, action, aim, option)
end

function Combat.start(spawnFighter: (Player) -> ())
	changeFighter = spawnFighter
	local timer = 0
	RunService.Heartbeat:Connect(function(dt)
		timer += dt
		if timer < 0.05 then
			return
		end
		local elapsed = timer
		timer = 0
		for _, a in State.all do
			if State.live(a) then
				State.step(a, elapsed)
			end
		end
	end)
end
return Combat

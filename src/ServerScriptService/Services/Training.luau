--!strict
local RunService = game:GetService("RunService")
local Rig = require(game:GetService("ServerStorage").Builders.Rig)
local State = require(script.Parent.State)
local Battle = require(script.Parent.Battle)
local Combat = require(script.Parent.Combat)
type Actor = State.Actor
local Training = {}
local posts: { [Model]: TextLabel } = {}
local yard = Instance.new("Folder")
local function tag(model: Model): TextLabel
	local label = Instance.new("BillboardGui")
	label.Name = "Training"
	label.Adornee = model:FindFirstChild("Head") :: BasePart
	label.Size = UDim2.fromOffset(176, 46)
	label.StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0)
	label.MaxDistance = 65
	label.LightInfluence = 0
	label.Parent = model
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.GothamBold
	text.TextSize = 14
	text.Size = UDim2.fromScale(1, 1)
	text.TextColor3 = Color3.fromRGB(255, 239, 207)
	text.TextStrokeColor3 = Color3.fromRGB(25, 20, 42)
	text.TextStrokeTransparency = 0.21
	text.Parent = label
	return text
end

local function spawnBot(name: string, point: Vector3)
	local rig, h, root = Rig.create(name, CFrame.lookAt(point, point + Vector3.zAxis))
	rig:SetAttribute("Fighter", "Training")
	h.MaxHealth = if name == "Sparring Bot" then 160 else 240
	h.Health = h.MaxHealth
	local torso = rig:FindFirstChild("Torso") :: BasePart
	torso.Color = if name == "Blocking Dummy"
		then Color3.fromRGB(79, 107, 168)
		elseif name == "Sparring Bot" then Color3.fromRGB(158, 63, 55)
		else Color3.fromRGB(127, 99, 78)
	rig.Parent = yard
	root:SetNetworkOwner(nil)
	local a = State.add(rig, nil, name)
	posts[rig] = tag(rig)
	if name == "Blocking Dummy" then
		State.block(a, true)
	end
	h.Died:Once(function()
		posts[rig] = nil
		task.delay(1.6, function()
			rig:Destroy()
			spawnBot(name, point)
		end)
	end)
end

local function think(a: Actor, label: TextLabel)
	local now = State.now()
	local idle = now - a.lastCombat
	local hp = math.ceil(a.h.Health)
	local combo = if idle < 1.65 then (a.body:GetAttribute("ComboTaken") :: number? or 0) else 0
	local line = if combo > 0 then `{combo} DAMAGE` elseif a.blocking then "GUARD UP" else `{hp} HP`
	label.Text = `{a.body.Name}\n{line}`
	if now < a.stunned then
		return
	end
	local spar = a.bot == "Sparring Bot"
	if idle > 6 and a.h.Health < a.h.MaxHealth then
		a.h.Health = a.h.MaxHealth
	end
	local pos = a.root.Position
	if (pos - a.home.Position).Magnitude > (if spar then 32 else 4) and (idle > 3 or pos.Y < -12) then
		a.body:PivotTo(a.home)
		a.root.AssemblyLinearVelocity = Vector3.zero
		return
	end
	if a.bot == "Blocking Dummy" and not a.blocking and a.guard >= 15 then
		State.block(a, true)
		State.refresh(a)
	end
	if a.bot == "Weakest Dummy" then
		return
	end
	local target: Actor? = nil
	for _, candidate in Battle.radius(a, pos, if spar then 21 else 14) do
		if candidate.player then
			target = candidate
			break
		end
	end
	if not target then
		if spar and (pos - a.home.Position).Magnitude > 2 then
			a.h:MoveTo(a.home.Position)
		end
		return
	end
	local offset = target.root.Position - pos
	local dir = State.flat(offset)
	a.root.CFrame = CFrame.lookAt(pos, pos + dir)
	if not spar then
		return
	end
	if offset.Magnitude > 5 then
		a.h:MoveTo(target.root.Position - dir * 3)
	elseif now > a.busy and State.ready(a, "Think") then
		State.cool(a, "Think", if a.combo == 3 then 0.67 else 0.46)
		Combat.action(a, "M1", dir, "")
	end
end

function Training.start()
	yard.Name = "Practice"
	yard.Parent = workspace
	spawnBot("Weakest Dummy", Vector3.new(-14, 3.1, 6))
	spawnBot("Blocking Dummy", Vector3.new(38, 3.1, 9))
	spawnBot("Sparring Bot", Vector3.new(49, 3.1, -11))
	local timer = 0
	RunService.Heartbeat:Connect(function(dt)
		timer += dt
		if timer < 0.14 then
			return
		end
		timer = 0
		for body, label in posts do
			local actor = State.get(body)
			if actor and State.live(actor) then
				think(actor, label)
			end
		end
	end)
end
return Training

--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Tween = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Codex = require(game:GetService("ReplicatedStorage").Shared.Codex)
local Anim = require(script.Parent.AnimController)
local Audio = require(script.Parent.AudioController)
local me = Players.LocalPlayer
local VFX = {}
local tint = Instance.new("ColorCorrectionEffect")
local folder = Instance.new("Folder")
local kick = 0
local zoom = 0
local side = 1
local rng = Random.new()
local white = Color3.fromRGB(255, 245, 213)
local red = Color3.fromRGB(241, 43, 71)
local v = Vector3.new
local cf = CFrame.new
local rot = CFrame.Angles

local function visible(point: Vector3): boolean
	local cam = workspace.CurrentCamera
	return cam ~= nil
		and (cam.CFrame.Position - point).Magnitude < 140
		and #folder:GetChildren() < (if me:GetAttribute("Debris") == false then 42 else 120)
end

local function shard(frame: CFrame, size: Vector3, color: Color3, life: number): Part
	local p = Instance.new("Part")
	p.CFrame = frame
	p.Size = size
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Name = "Accent"
	p.CanQuery = false
	p.CanTouch = false
	p.CanCollide = false
	p.CastShadow = false
	p.Anchored = true
	p.Parent = folder
	Debris:AddItem(p, life + 0.04)
	return p
end

local function ring(pos: Vector3, radius: number, col: Color3, life: number)
	local segments = if me:GetAttribute("Debris") == false then 10 else 18
	for i = 1, segments do
		local axis = cf(pos) * rot(0, 2 * math.pi * i / segments, 0)
		local p = shard(axis * cf(0, 0, -0.85), v(0.45, 0.12, 0.15), col, life)
		Tween:Create(p, TweenInfo.new(life, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			CFrame = axis * cf(0, 0.38, -radius),
			Size = v(radius * 6.35 / segments, 0.018, 0.04),
			Transparency = 1,
		}):Play()
	end
end

function VFX.start()
	folder.Name = "Accents"
	folder.Parent = workspace
	tint.Name = "Impact"
	tint.Parent = Lighting
	RunService:BindToRenderStep("BellfallImpulse", Enum.RenderPriority.Camera.Value + 3, function(dt)
		local c = workspace.CurrentCamera
		if not c or c.CameraType ~= Enum.CameraType.Custom then
			return
		end
		kick *= math.exp(-13 * dt)
		zoom *= math.exp(-8 * dt)
		c.FieldOfView = 68 + zoom
		if kick < 0.003 or me:GetAttribute("Shake") == false then
			return
		end
		local wave = os.clock() * 48
		c.CFrame *= cf(kick * side * math.cos(wave), kick * math.sin(wave * 1.2), 0) * rot(0, 0, kick * side * 0.045)
	end)
end

local function flash(pulse: boolean)
	if me:GetAttribute("Shake") == false then
		return
	end
	tint.Contrast = if pulse then -3.7 else 1.5
	tint.Saturation = -1
	tint.Brightness = if pulse then -0.17 else 0.19
	tint.TintColor = if pulse then red else white
	Tween:Create(
		tint,
		TweenInfo.new(if pulse then 0.147 else 0.11),
		{ Contrast = 0, Brightness = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) }
	):Play()
end

local function popup(anchor: BasePart, amount: number, label: string, color: Color3)
	local wrap = Instance.new("BillboardGui")
	wrap.Name = "Hit"
	wrap.AlwaysOnTop = true
	wrap.Adornee = anchor
	wrap.Size = UDim2.fromOffset(150, 42)
	wrap.StudsOffsetWorldSpace = v(rng:NextNumber(-1.5, 1.5), 1.9, 0)
	wrap.Parent = anchor
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextColor3 = color
	t.TextStrokeColor3 = Color3.fromRGB(26, 18, 38)
	t.TextStrokeTransparency = 0.04
	t.Font = Enum.Font.GothamBlack
	t.TextSize = if amount > 9 then 25 else 20
	t.Text = if label == "Break"
		then "GUARD BREAK"
		elseif label == "Pulse" then "SYNC BREAK!"
		elseif amount == 0 then string.upper(label)
		else tostring(math.round(amount))
	t.Rotation = -6
	t.Parent = wrap
	Tween:Create(
		wrap,
		TweenInfo.new(0.61, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out),
		{ StudsOffsetWorldSpace = wrap.StudsOffsetWorldSpace + v(0.54, 2.5, 0) }
	):Play()
	Tween:Create(
		t,
		TweenInfo.new(0.23, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.35),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }
	):Play()
end

function VFX.motion(actor: Model?, pose: string, duration: number, start: number)
	if not actor then
		return
	end
	Anim.play(actor, pose, duration, start)
	local point = actor:GetPivot().Position
	if pose == "Hurt" or not visible(point) then
		return
	end
	local trail = actor:FindFirstChild("Streak", true)
	if trail and trail:IsA("Trail") then
		trail.Enabled = true
		task.delay(duration * 0.78, function()
			if trail.Parent then
				trail.Enabled = false
			end
		end)
	end
	if pose == "Awaken" or pose == "Seal" then
		Audio.play("Rise", 0.61, 0.76, point)
		if me.Character == actor then
			zoom = -13
		end
	elseif pose == "Dash" or pose == "Left" or pose == "Right" or pose == "Back" then
		Audio.play("Rush", 2.2, 0.18, point)
		if me.Character == actor then
			zoom = 6
		end
	else
		Audio.play("Impact", 1.86, 0.19, point)
	end
end

function VFX.hit(a: Model?, b: Model?, pos: Vector3, amount: number, tag: string, stop: number)
	if a then
		Anim.freeze(a, stop)
	end
	if b then
		Anim.freeze(b, stop)
	end
	local heavy = stop >= 0.07
	local pulse = tag == "Pulse"
	local close = me.Character ~= nil and (me.Character == a or me.Character == b)
	if close then
		side = if a == me.Character then 1 else -1
		kick = if pulse then 0.49 elseif heavy then 0.35 else 0.125
		zoom = if heavy then 9 else 3
		if heavy then
			flash(pulse)
		end
	end
	if not visible(pos) then
		return
	end
	local card = if a then Codex.cards[a:GetAttribute("Fighter") :: string] else nil
	local col = if pulse
		then red
		elseif amount == 0 then Color3.fromRGB(255, 194, 101)
		elseif card then card.color
		else white
	Audio.play(if amount == 0 then "Wood" else "Impact", if heavy then 0.58 else 0.92, 0.7, pos)
	if heavy then
		Audio.play("Stone", 0.64, 0.53, pos)
		ring(pos - v(0, 1.4, 0), 6, col, 0.35)
	end
	local core = shard(cf(pos), v(0.6, 0.6, 0.6), col, 0.63)
	core.Shape = Enum.PartType.Ball
	Tween:Create(core, TweenInfo.new(0.14), { Size = v(2.7, 2.7, 2.7), Transparency = 1 }):Play()
	if close then
		popup(core, amount, tag, if pulse or amount == 0 then col else white)
	end
	for i = 1, if heavy then 13 else 7 do
		local dir = rng:NextUnitVector()
		local p = shard(CFrame.lookAt(pos, pos + dir), v(0.125, 0.11, 1.5), if i % 2 == 0 then col else white, 0.205)
		Tween:Create(p, TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			CFrame = p.CFrame * cf(0, 0, -rng:NextNumber(1.9, if heavy then 6 else 3.7)),
			Size = v(0.03, 0.03, 0.72),
			Transparency = 1,
		}):Play()
	end
end

function VFX.spell(key: string, origin: Vector3, goal: Vector3, color: Color3, duration: number, actor: Model?)
	if not visible(origin) and not visible(goal) then
		return
	end
	if key == "Wake" then
		ring(origin, 11, color, 0.68)
		Audio.play("Rise", 0.67, 0.78, origin)
		if actor == me.Character then
			flash(false)
			zoom = 12
		end
	elseif key == "Blink" or key == "Crescent" then
		local axis = if (goal - origin).Magnitude > 0.01 then CFrame.lookAt(origin, goal) else cf(origin)
		for i = 1, 8 do
			local frame = axis * rot(0, 0, i * math.pi / 4) * cf(0, 1.8, -1)
			local p = shard(frame, v(0.05, 0.08, 4), if i % 2 == 0 then color else white, duration)
			Tween:Create(p, TweenInfo.new(duration), { CFrame = frame + (goal - origin), Transparency = 1 }):Play()
		end
	else
		ring(goal, 7, color, 0.38)
	end
end
return VFX

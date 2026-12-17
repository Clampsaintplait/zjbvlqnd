--!strict
local Collection = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Config = require(Shared.Config)
local Destruction = {}
local feedback: RemoteEvent
local bounds = OverlapParams.new()
local rng = Random.new()
local UP = Vector3.yAxis
local rubble = Instance.new("Folder")

type Piece = {
	part: BasePart,
	frame: CFrame,
	size: Vector3,
	color: Color3,
	alpha: number,
	solid: boolean,
	query: boolean,
	material: Enum.Material,
	lights: { Light },
}
type Break = { parts: { Piece }, due: number, forming: boolean }
local active: { [Instance]: Break } = {}
local activeCount = 0
local chunkLimit = 22
local maxZones = 160

local function chip(p: BasePart, center: Vector3, force: Vector3)
	if #rubble:GetChildren() >= chunkLimit then
		return
	end
	local fragment = Instance.new("Part")
	fragment.Name = "Spall"
	fragment.Color = p.Color
	fragment.Material = p.Material
	fragment.CanTouch = false
	fragment.CanQuery = false
	fragment.CanCollide = false
	fragment.Massless = true
	fragment.Size =
		Vector3.new(math.min(2.24, p.Size.X * 0.56), math.min(1.61, p.Size.Y * 0.67), math.min(1.5, p.Size.Z * 0.62))
	fragment.CFrame = p.CFrame
	fragment.Parent = rubble
	fragment:SetNetworkOwner(nil)
	local delta = p.Position - center
	local dir = if delta.Magnitude > 0.1 then delta.Unit else Vector3.xAxis
	fragment.AssemblyLinearVelocity = force + dir * rng:NextNumber(15, 25) + UP * rng:NextNumber(21, 39)
	fragment.AssemblyAngularVelocity = rng:NextUnitVector() * 12
	TweenService:Create(
		fragment,
		TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.25),
		{ Transparency = 1 }
	):Play()
	Debris:AddItem(fragment, 0.75)
end

local function conceal(p: BasePart): Piece
	local saved: Piece = {
		part = p,
		frame = p.CFrame,
		size = p.Size,
		color = p.Color,
		alpha = p.Transparency,
		material = p.Material,
		solid = p.CanCollide,
		query = p.CanQuery,
		lights = {},
	}
	for _, lamp in p:GetChildren() do
		if lamp:IsA("Light") and lamp.Enabled then
			lamp.Enabled = false
			table.insert(saved.lights, lamp)
		end
	end
	p.CanCollide = false
	p.CanQuery = false
	p.Transparency = 1
	return saved
end

local function clear(piece: Piece)
	if not piece.solid then
		return
	end
	local cf = piece.frame
	local half = (cf.XVector:Abs() * piece.size.X + cf.YVector:Abs() * piece.size.Y + cf.ZVector:Abs() * piece.size.Z)
		/ 2
	for _, fighter in Collection:GetTagged("Fighter") do
		if not fighter:IsA("Model") or not fighter.PrimaryPart or not fighter:IsDescendantOf(workspace) then
			continue
		end
		local root = assert(fighter.PrimaryPart)
		local d = root.Position - cf.Position
		local radius = fighter:GetScale()
		local lift = half.Y + 3 * radius - d.Y
		local dx = half.X + 1.16 * radius - math.abs(d.X)
		local dz = half.Z + 1.16 * radius - math.abs(d.Z)
		if dx <= 0 or dz <= 0 or lift < 0.01 or d.Y < -half.Y - 2 * radius then
			continue
		end
		local shift = if lift < 3.6 or lift < math.min(dx, dz)
			then UP * (lift + 0.2)
			elseif dx < dz then Vector3.xAxis * (if d.X < 0 then -dx - 0.1 else dx + 0.1)
			else Vector3.zAxis * (if d.Z < 0 then -dz - 0.1 else dz + 0.1)
		fighter:PivotTo(fighter:GetPivot() + shift)
	end
end

local function restore(group: Instance, zone: Break)
	zone.forming = true
	for _, piece in zone.parts do
		local p = piece.part
		p.Size = piece.size * 0.8
		p.CFrame = piece.frame - UP * 0.42
		p.Color = Color3.fromRGB(112, 214, 235)
		p.Material = Enum.Material.Neon
		TweenService:Create(p, TweenInfo.new(0.55, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Size = piece.size,
			CFrame = piece.frame,
			Color = piece.color,
			Transparency = piece.alpha + 0.22 * (1 - piece.alpha),
		}):Play()
	end
	task.delay(0.57, function()
		for _, piece in zone.parts do
			local p = piece.part
			if not p.Parent then
				continue
			end
			clear(piece)
			p.Size = piece.size
			p.CFrame = piece.frame
			p.Material = piece.material
			p.Color = piece.color
			p.Transparency = piece.alpha
			p.CanQuery = piece.query
			p.CanCollide = piece.solid
			for _, lamp in piece.lights do
				lamp.Enabled = true
			end
		end
		active[group] = nil
		activeCount -= 1
	end)
end

function Destruction.hit(center: Vector3, radius: number, force: Vector3?, budget: number?): number
	local total = 0
	local hasWood = false
	local now = os.clock()
	local limit = math.min(44, budget or 18)
	local range = math.clamp(radius, 1, 60)
	local pool = workspace:GetPartBoundsInRadius(center, range, bounds)
	table.sort(pool, function(a: BasePart, b: BasePart)
		return (a.Position - center).Magnitude < (b.Position - center).Magnitude
	end)
	for _, p in pool do
		if total >= limit or activeCount >= maxZones then
			break
		end
		local group: Instance? = if p:HasTag("Fracture") then p else p.Parent
		if not group or not group:HasTag("Fracture") or active[group] then
			continue
		end
		local parts: { Piece } = {}
		if group:IsA("BasePart") then
			table.insert(parts, conceal(group))
		else
			for _, item in group:GetDescendants() do
				if item:IsA("BasePart") then
					table.insert(parts, conceal(item))
				end
			end
		end
		active[group] = { parts = parts, due = now + Config.Rebuild, forming = false }
		activeCount += 1
		total += 1
		hasWood = hasWood or p.Material == Enum.Material.Wood or p.Material == Enum.Material.WoodPlanks
		if total <= 10 then
			chip(p, center, force or Vector3.zero)
		end
	end
	if total > 0 then
		if activeCount >= 120 then
			for _, zone in active do
				zone.due = math.min(zone.due, now + 6 + rng:NextNumber())
			end
		end
		feedback:FireAllClients("Fracture", center, range, hasWood)
	end
	return total
end

function Destruction.count(): number
	return activeCount
end

function Destruction.start(net: Net.Channels, arena: Model)
	feedback = net.Feedback
	bounds.IncludeInstances = { arena }
	rubble.Name = "Fragments"
	rubble.Parent = workspace
	local timer = 0
	RunService.Heartbeat:Connect(function(dt)
		timer += dt
		if activeCount == 0 or timer < 0.1 then
			return
		end
		timer = 0
		local quota = 7
		for group, zone in active do
			if not zone.forming and zone.due <= os.clock() then
				restore(group, zone)
				quota -= 1
				if quota <= 0 then
					break
				end
			end
		end
	end)
end
return Destruction

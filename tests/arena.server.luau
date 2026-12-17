--!strict
local ServerStorage = game:GetService("ServerStorage")
local Collection = game:GetService("CollectionService")
local Destruction = require(game:GetService("ServerScriptService").Services.DestructionService)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Arena = require(ServerStorage.Builders.Arena)
local root = Arena.install()
Arena.verify()
assert(root == Arena.install())
local count = 0
local snapshot: {
	[BasePart]: {
		CFrame: CFrame,
		Size: Vector3,
		Color: Color3,
		Alpha: number,
		Material: Enum.Material,
		Solid: boolean,
		Query: boolean,
	},
} =
	{}
for _, p in root:GetDescendants() do
	if p:IsA("BasePart") then
		assert(p.Anchored)
		count += 1
		if p:HasTag("Fracture") or (p.Parent and p.Parent:HasTag("Fracture")) then
			snapshot[p] = {
				CFrame = p.CFrame,
				Size = p.Size,
				Color = p.Color,
				Alpha = p.Transparency,
				Material = p.Material,
				Solid = p.CanCollide,
				Query = p.CanQuery,
			}
		end
	end
end
local function landmark(name: string): Vector3
	for _, group in Collection:GetTagged("Fracture") do
		if group:IsDescendantOf(root) and group.Name == name then
			if group:IsA("Model") then
				return group:GetPivot().Position
			end
			if group:IsA("BasePart") then
				return group.Position
			end
		end
	end
	error("Missing fracture group " .. name)
end
local near = Vector3.new(63, 3, 32)
assert(Destruction.hit(near, 9) > 0)
assert(Destruction.hit(landmark("Shoji"), 4) > 0)
assert(Destruction.hit(landmark("Cypress"), 4) > 0)
assert(Destruction.hit(Vector3.new(0, 0, 0), 12) > 0)
local broken = 0
for p, info in snapshot do
	if p.Transparency == 1 and info.Alpha < 1 then
		assert(not p.CanCollide and not p.CanQuery)
		broken += 1
	end
end
assert(broken > 10)
local fragments = assert(workspace:FindFirstChild("Fragments"))
local chips = #fragments:GetChildren()
assert(chips > 0 and chips <= 22)
workspace:SetAttribute("Cycle", "rebuilding")
task.delay(Config.Rebuild + 2, function()
	local mismatches = 0
	for p, info in snapshot do
		if
			not p.CFrame:FuzzyEq(info.CFrame)
			or p.Size ~= info.Size
			or p.Color ~= info.Color
			or p.Transparency ~= info.Alpha
			or p.Material ~= info.Material
			or p.CanCollide ~= info.Solid
			or p.CanQuery ~= info.Query
		then
			mismatches += 1
		end
	end
	workspace:SetAttribute(
		"Cycle",
		if mismatches == 0
				and Destruction.count() == 0
				and #fragments:GetChildren() == 0
			then "restored"
			else `mismatch {mismatches}`
	)
end)
return {
	parts = count,
	groups = #Collection:GetTagged("Fracture"),
	broken = broken,
	chips = chips,
	zones = Destruction.count(),
}

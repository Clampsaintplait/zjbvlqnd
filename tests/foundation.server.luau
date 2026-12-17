--!strict
local Players = game:GetService("Players")
local player = assert(Players:GetPlayers()[1])
local character = assert(player.Character)
local h = assert(character:FindFirstChildOfClass("Humanoid"))
assert(h.RigType == Enum.HumanoidRigType.R6 and h.Health > 0 and h.WalkSpeed == 19)
assert(player:GetAttribute("Ready") and player:GetAttribute("StudioMock"))
local motors = 0
for _, node in character:GetDescendants() do
	if node:IsA("Motor6D") then
		assert(node.Part0 and node.Part1 and node.Enabled)
		motors += 1
	end
end
assert(motors == 6)
local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
assert(not Net.valid("Hit", Vector3.new(0 / 0, 0, 0), ""))
assert(not Net.valid("Hit", Vector3.zero, ""))
assert(not Net.valid("Hit", Vector3.xAxis, character))
local Profile = require(game:GetService("ServerScriptService").Services.ProfileService)
assert(Profile.save(player))
return { rig = h.RigType.Name, motors = motors, ready = true, mockSaved = true, invalidRejected = 3 }

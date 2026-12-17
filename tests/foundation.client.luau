--!strict
local player = game:GetService("Players").LocalPlayer
local net = require(game:GetService("ReplicatedStorage").Shared.Net).open()
local r = net.Snapshot:InvokeServer()
assert(r and r.protocol == 1 and r.fighter == player:GetAttribute("Fighter"))
local rig = assert(player.Character)
local cam = assert(workspace.CurrentCamera)
assert(rig.PrimaryPart and cam.CameraSubject == rig:FindFirstChildOfClass("Humanoid"))
local hud = player:WaitForChild("PlayerGui"):WaitForChild("Bellfall")
assert(hud:FindFirstChild("Aim"))
return {
	fighter = r.fighter,
	camera = cam.CameraType.Name,
	protocol = r.protocol,
	shift = player:GetAttribute("CameraLock") == true,
}

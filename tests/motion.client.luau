--!strict
local player = game:GetService("Players").LocalPlayer
local anim = (require :: any)(
	player:WaitForChild("PlayerScripts"):WaitForChild("Controllers"):WaitForChild("AnimController")
)
local rig = assert(player.Character)
local shoulder = rig:FindFirstChild("Right Shoulder", true) :: Motor6D
local before = shoulder.Transform
anim.play(rig, "Cross", 0.7)
task.wait(0.18)
local mid = shoulder.Transform
assert(not before:FuzzyEq(mid))
anim.freeze(rig, 0.09)
task.wait(0.045)
local paused = shoulder.Transform
assert(mid:FuzzyEq(paused), "hitstop did not hold")
task.wait(0.14)
assert(not shoulder.Transform:FuzzyEq(paused))
return { driven = true, frozen = true, resumed = true }

--!strict
local Destruction = require(game:GetService("ServerScriptService").Services.DestructionService)
local cycle = workspace:GetAttribute("Cycle")
assert(cycle == "restored", tostring(cycle))
local fragments = assert(workspace:FindFirstChild("Fragments"))
assert(Destruction.count() == 0 and #fragments:GetChildren() == 0)
return { cycle = cycle, zones = Destruction.count(), fragments = #fragments:GetChildren() }

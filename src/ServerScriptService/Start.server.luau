--!strict
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = game:GetService("ReplicatedStorage").Shared
Players.CharacterAutoLoads = false

local Net = require(Shared.Net)
local Services = ServerScriptService.Services
local Profile = require(Services.ProfileService)
local Roster = require(Services.Roster)
local Gateway = require(Services.Gateway)
local net = Net.open()
if not workspace:FindFirstChild("Baseplate") then
	local floor = Instance.new("Part")
	floor.Name = "PracticeFloor"
	floor.Anchored = true
	floor.Size = Vector3.new(190, 1, 190)
	floor.CFrame = CFrame.new(0, -0.5, 0)
	floor.Material = Enum.Material.Pavement
	floor.Color = Color3.fromRGB(90, 96, 112)
	floor.Parent = workspace
end
Profile.start()
Gateway.bind(net, function(_player, _action, _aim, _option) end)
Roster.start()

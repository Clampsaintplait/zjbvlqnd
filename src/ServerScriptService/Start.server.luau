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
local Arena = require(game:GetService("ServerStorage").Builders.Arena)
local Destruction = require(Services.DestructionService)
Destruction.start(net, Arena.install())
Profile.start()
Gateway.bind(net, function(_player, _action, _aim, _option) end)
Roster.start()

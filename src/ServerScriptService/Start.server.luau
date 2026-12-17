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
local Combat = require(Services.Combat)
local Training = require(Services.Training)
Profile.start()
Combat.start(Roster.spawn)
Gateway.bind(net, Combat.input)
Training.start()
Roster.start()

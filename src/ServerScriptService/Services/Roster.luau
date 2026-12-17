--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Maid = require(Shared.Maid)
local Config = require(Shared.Config)
local Rig = require(game:GetService("ServerStorage").Builders.Rig)
local Profile = require(script.Parent.ProfileService)
local State = require(script.Parent.State)
local Roster = {}
local bags: { [Player]: Maid.Bag } = {}
local sequence = 0

function Roster.spawn(player: Player)
	local bag = bags[player]
	if not bag or not player:GetAttribute("Ready") or player.Parent ~= Players then
		return
	end
	Maid.clean(bag)
	local previous = player.Character
	if previous then
		player.Character = nil
		previous:Destroy()
	end
	local cf = Config.Spawn * CFrame.new((sequence % 5 - 2) * 7, 0, (sequence // 5 % 2) * 7)
	sequence += 1
	local character, h, root = Rig.create(player.Name, cf)
	character:SetAttribute("Fighter", player:GetAttribute("Fighter"))
	character.Parent = workspace
	player.Character = character
	root:SetNetworkOwner(player)
	State.add(character, player, nil)
	table.insert(
		bag,
		h.Died:Once(function()
			task.delay(Config.Respawn, function()
				if bags[player] == bag and player.Character == character then
					Roster.spawn(player)
				end
			end)
		end)
	)
end

function Roster.start()
	local function join(player: Player)
		if bags[player] then
			return
		end
		bags[player] = {}
		if Profile.load(player) then
			Roster.spawn(player)
		end
	end
	Players.PlayerRemoving:Connect(function(player)
		local bag = bags[player]
		if bag then
			Maid.clean(bag)
		end
		bags[player] = nil
		if player.Character then
			player.Character:Destroy()
		end
	end)
	Players.PlayerAdded:Connect(join)
	for _, player in Players:GetPlayers() do
		task.spawn(join, player)
	end
end
return Roster

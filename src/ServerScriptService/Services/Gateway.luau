--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Config = require(Shared.Config)
local Gateway = {}
type Bucket = { time: number, tokens: number }
local buckets: { [Player]: Bucket } = {}

local function accept(player: Player): boolean
	if not player:GetAttribute("Ready") or player.Parent ~= Players then
		return false
	end
	local now = os.clock()
	local bucket = buckets[player] or { time = now, tokens = 18 }
	buckets[player] = bucket
	bucket.tokens = math.min(18, bucket.tokens + (now - bucket.time) * 22)
	bucket.time = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

function Gateway.bind(net: Net.Channels, receive: Net.Receiver)
	net.Intent.OnServerEvent:Connect(function(player: Player, action: any, aim: any, option: any)
		if accept(player) and Net.valid(action, aim, option) then
			receive(player, action, aim.Unit, option)
		end
	end)
	net.Snapshot.OnServerInvoke = function(player: Player): { protocol: number, fighter: unknown, now: number }?
		if not accept(player) then
			return nil
		end
		return {
			protocol = Config.Protocol,
			fighter = player:GetAttribute("Fighter"),
			now = workspace:GetServerTimeNow(),
		}
	end
	Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)
end

return Gateway

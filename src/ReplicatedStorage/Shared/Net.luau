--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

export type Channels = {
	Intent: RemoteEvent,
	Feedback: RemoteEvent,
	Snapshot: RemoteFunction,
}
export type Receiver = (Player, string, Vector3, string) -> ()
local Net = {}

local function endpoint(parent: Instance, name: string, kind: string): Instance
	local child = parent:FindFirstChild(name)
	if not child and RunService:IsServer() then
		child = Instance.new(kind)
		child.Name = name
		child.Parent = parent
	end
	local value = child or parent:WaitForChild(name, 20)
	assert(value and value:IsA(kind), "Missing or mismatched endpoint: " .. name)
	return value
end

function Net.open(): Channels
	local folder = endpoint(ReplicatedStorage, "Net", "Folder")
	return {
		Intent = endpoint(folder, "Intent", "RemoteEvent") :: RemoteEvent,
		Feedback = endpoint(folder, "Feedback", "RemoteEvent") :: RemoteEvent,
		Snapshot = endpoint(folder, "Snapshot", "RemoteFunction") :: RemoteFunction,
	}
end

function Net.valid(intent: unknown, aim: unknown, option: unknown): boolean
	if
		typeof(intent) ~= "string"
		or #intent > 20
		or typeof(aim) ~= "Vector3"
		or typeof(option) ~= "string"
		or #option > 16
	then
		return false
	end
	local length = aim.Magnitude
	return length > 0.9 and length < 1.1
end

return Net

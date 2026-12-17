--!strict
local Maid = {}
export type Bag = { RBXScriptConnection }

function Maid.clean(bag: Bag)
	for _, connection in bag do
		connection:Disconnect()
	end
	table.clear(bag)
end

return Maid

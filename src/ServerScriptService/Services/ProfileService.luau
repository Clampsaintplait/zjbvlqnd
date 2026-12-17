--!strict
local Players = game:GetService("Players")
local STUDIO = game:GetService("RunService"):IsStudio()
local LEASE_SECONDS = 360
local FIGHTERS: { [string]: boolean } = { Mira = true, Rook = true, Kite = true, Vesper = true, Flint = true }
local DEFAULTS = { Kills = 0, Wins = 0, TotalDamage = 0, Fighter = "Mira", Shake = true, Sound = true, Debris = true }

type Data = typeof(DEFAULTS)
type Record = { version: number, data: Data, lock: { owner: string, expires: number }? }
type Session = {
	owner: string,
	state: "Loading" | "Active" | "Saving" | "Closing",
	nextSave: number,
	final: Data?,
}

local ProfileService = {}
local sessions: { [Player]: Session } = {}
local mock: { [number]: Record } = {}
local started, shuttingDown = false, false
local sequence = 0

local function validNumber(value: unknown): boolean
	return type(value) == "number" and math.isfinite(value) and value >= 0 and value < 2 ^ 53
end

local function decode(raw: any): Data?
	if
		type(raw) ~= "table"
		or not validNumber(raw.Kills)
		or raw.Kills % 1 ~= 0
		or not validNumber(raw.Wins)
		or raw.Wins % 1 ~= 0
		or not validNumber(raw.TotalDamage)
		or type(raw.Fighter) ~= "string"
		or not FIGHTERS[raw.Fighter]
		or type(raw.Shake) ~= "boolean"
		or type(raw.Sound) ~= "boolean"
		or type(raw.Debris) ~= "boolean"
	then
		return nil
	end
	return {
		Kills = raw.Kills,
		Wins = raw.Wins,
		TotalDamage = raw.TotalDamage,
		Fighter = raw.Fighter,
		Shake = raw.Shake,
		Sound = raw.Sound,
		Debris = raw.Debris,
	}
end

-- The second result distinguishes a cancelled update from an unknown write outcome.
local function update(
	player: Player,
	session: Session,
	action: "load" | "save" | "release",
	data: Data?
): (Record?, boolean)
	local id = player.UserId
	local function transform(raw: any): Record?
		if raw == nil and action == "load" then
			raw = { version = 1, data = DEFAULTS }
		end
		if type(raw) ~= "table" or raw.version ~= 1 then
			return nil
		end
		local previous = decode(raw.data)
		local lock = raw.lock
		if
			not previous
			or (
				lock ~= nil and (type(lock) ~= "table" or type(lock.owner) ~= "string" or not validNumber(lock.expires))
			)
		then
			return nil
		end
		local now = os.time()
		if action == "load" then
			if lock and lock.owner ~= session.owner and lock.expires > now then
				return nil
			end
		elseif not lock or lock.owner ~= session.owner then
			return nil
		end
		return {
			version = 1,
			data = data or previous,
			lock = if action == "release" then nil else { owner = session.owner, expires = now + LEASE_SECONDS },
		}
	end

	if STUDIO then
		local result = transform(mock[id])
		if result then
			mock[id] = result
		end
		return result, true
	end
	for attempt = 1, 4 do
		if session.state == "Closing" and action ~= "release" then
			break
		end
		local ok, result = pcall(function()
			local store = game:GetService("DataStoreService"):GetDataStore("BellfallProfiles")
			return store:UpdateAsync(`User_{id}`, function(old, info)
				return transform(old), { id }, if info then info:GetMetadata() else nil
			end)
		end)
		if ok then
			return result, true
		end
		if attempt == 4 then
			warn(`Bellfall profile {action} failed: {result}`)
		else
			task.wait(2 ^ (attempt - 1) + math.random())
		end
	end
	return nil, false
end

local function release(player: Player, session: Session)
	update(player, session, "release", session.final)
	sessions[player] = nil
end

local function leave(player: Player)
	local session = sessions[player]
	if not session or session.state == "Closing" then
		return
	end
	local state = session.state
	session.state = "Closing"
	if state ~= "Loading" then
		session.final = decode(player:GetAttributes())
		player:SetAttribute("Ready", false)
	end
	-- An in-flight load/save must finish before the final snapshot can be written.
	if state == "Active" then
		release(player, session)
	end
end

local function request(player: Player, session: Session, action: "load" | "save", data: Data?): Record?
	local record, confirmed = update(player, session, action, data)
	if session.state ~= "Closing" then
		if record and not shuttingDown and player.Parent == Players then
			session.state = "Active"
			session.nextSave = os.clock() + math.random(90, 120)
			return record
		end
		leave(player)
		if not record and not shuttingDown and player.Parent == Players then
			player:Kick("We couldn't safely open your Bellfall profile. Please wait a moment and rejoin.")
		end
	end
	if record or not confirmed then
		release(player, session)
	else
		sessions[player] = nil
	end
	return nil
end

function ProfileService.load(player: Player): boolean
	if shuttingDown or player.Parent ~= Players then
		return false
	end
	local current = sessions[player]
	if current then
		return current.state == "Active" or current.state == "Saving"
	end
	sequence += 1
	local session: Session = { owner = `{game.JobId}:{sequence}`, state = "Loading", nextSave = 0 }
	sessions[player] = session
	local record = request(player, session, "load", nil)
	if not record then
		return false
	end
	for key, value in record.data :: { [string]: number | boolean | string } do
		player:SetAttribute(key, value)
	end
	player:SetAttribute("StudioMock", STUDIO)
	player:SetAttribute("Ready", true)
	return true
end

function ProfileService.save(player: Player): boolean
	local session = sessions[player]
	if shuttingDown or not session or session.state ~= "Active" then
		return false
	end
	session.state = "Saving"
	local data = decode(player:GetAttributes())
	return request(player, session, "save", data) ~= nil and data ~= nil
end

function ProfileService.start()
	if started then
		return
	end
	started = true
	Players.PlayerRemoving:Connect(leave)
	game:BindToClose(function()
		shuttingDown = true
		local deadline = os.clock() + 28
		for player in sessions do
			task.spawn(leave, player)
		end
		while next(sessions) and os.clock() < deadline do
			task.wait()
		end
	end)
	task.spawn(function()
		while not shuttingDown do
			task.wait(5)
			for player, session in sessions do
				if session.state == "Active" and os.clock() >= session.nextSave then
					task.spawn(ProfileService.save, player)
				end
			end
		end
	end)
end

return ProfileService

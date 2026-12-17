--!strict
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")
local Audio = {}
local bank: { [string]: { Sound } } = {}
local files: { [string]: string } = {
	Impact = "action_jump.mp3",
	Stone = "impact_water.mp3",
	Wood = "action_footsteps_plastic.mp3",
	Rush = "action_falling.mp3",
	Rise = "action_get_up.mp3",
}
local rng = Random.new()

function Audio.start()
	local preload: { Instance } = {}
	for key, file in files do
		local pool: { Sound } = {}
		for _ = 1, 4 do
			local s = Instance.new("Sound")
			s.Name = key
			s.SoundId = "rbxasset://sounds/" .. file
			s.Parent = SoundService
			table.insert(pool, s)
		end
		bank[key] = pool
		table.insert(preload, pool[1])
	end
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(preload)
		end)
	end)
end

function Audio.play(key: string, pitch: number, volume: number, position: Vector3?)
	if Players.LocalPlayer:GetAttribute("Sound") == false then
		return
	end
	local camera = workspace.CurrentCamera
	local attenuation = if camera and position
		then math.clamp(1 - (camera.CFrame.Position - position).Magnitude / 145, 0, 1)
		else 1
	if attenuation == 0 then
		return
	end
	local pool = bank[key]
	if not pool then
		return
	end
	for _, s in pool do
		if s.IsLoaded and not s.IsPlaying then
			s.PlaybackSpeed = pitch * rng:NextNumber(0.94, 1.06)
			s.Volume = math.clamp(volume * attenuation, 0, 0.85)
			s:Play()
			local life = if key == "Rush" then 0.28 elseif key == "Wood" then 0.22 else 0.74
			if s.TimeLength / s.PlaybackSpeed > life then
				task.delay(life, function()
					s:Stop()
				end)
			end
			return
		end
	end
end
return Audio

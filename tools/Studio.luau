--!strict
-- Edit-mode installer. tools/studio.py supplies the sorted Rojo manifest and the entry point.
local RunService = game:GetService("RunService")
local History = game:GetService("ChangeHistoryService")
local Editor = game:GetService("ScriptEditorService")
type Entry = { path: string, kind: string, source: string?, properties: { [string]: any }? }

local function run(entries: { Entry }, verify: boolean, finish: boolean): string
	assert(RunService:IsStudio() and RunService:IsEdit(), "Stop play before restoring Bellfall")
	local changed, checked = 0, 0
	local function visit(row: Entry)
		local names = row.path:split("/")
		local target: Instance = game:GetService(names[1])
		for index = 2, #names do
			local child = target:FindFirstChild(names[index])
			if not child then
				assert(not verify and index == #names, "Missing " .. row.path)
				child = Instance.new(row.kind)
				child.Name = names[index]
				child:SetAttribute("BellfallManaged", true)
				child.Parent = target
				changed += 1
			end
			target = assert(child)
		end
		assert(target.ClassName == row.kind, "Class mismatch at " .. row.path)
		if row.properties then
			for key, value in row.properties do
				if (target :: any)[key] ~= value then
					assert(not verify, "Different " .. row.path .. "." .. key)
					local receiver: any = target
					receiver[key] = value
					assert((target :: any)[key] == value, row.path .. "." .. key)
					changed += 1
				end
			end
		end
		local source = row.source
		if not source then
			return
		end
		assert(target:IsA("LuaSourceContainer"), row.path)
		if Editor:GetEditorSource(target) ~= source then
			assert(not verify, "Source drift: " .. row.path)
			assert(target:GetAttribute("BellfallManaged"), "Refusing to replace unmanaged " .. row.path)
			Editor:UpdateSourceAsync(target, function()
				return source
			end)
			changed += 1
		end
		assert(Editor:GetEditorSource(target) == source, "Readback mismatch: " .. row.path)
		checked += 1
	end

	local function apply()
		for _, row in entries do
			visit(row)
		end
		if not finish then
			return true
		end
		local storage = game:GetService("ServerStorage")
		local builders = storage:FindFirstChild("Builders")
		if builders and builders:FindFirstChild("Arena") then
			-- Edit VM module caches can outlive a sync.
			local fresh = builders:Clone()
			local arena = (require :: any)(fresh:FindFirstChild("Arena"))
			if not verify then
				arena.install()
			end
			arena.verify()
			fresh:Destroy()
		end
		return true
	end
	if verify then
		apply()
	else
		local recording = assert(History:TryBeginRecording("BellfallSync", "Sync Bellfall"))
		local ok, why = xpcall(apply, debug.traceback)
		History:FinishRecording(
			recording,
			if ok then Enum.FinishRecordingOperation.Commit else Enum.FinishRecordingOperation.Cancel
		)
		assert(ok, tostring(why))
	end
	return `Verified {checked} scripts; {changed} changes`
end

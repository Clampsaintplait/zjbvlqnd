--!strict
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Camera = require(script.Parent.Camera)
local player = Players.LocalPlayer
local Input = {}
local remote: RemoteEvent
local key = Enum.KeyCode
local slots: { [Enum.KeyCode]: string } = {
	[key.One] = "1",
	[key.Two] = "2",
	[key.Three] = "3",
	[key.Four] = "4",
	[key.DPadLeft] = "1",
	[key.DPadUp] = "2",
	[key.DPadRight] = "3",
	[key.DPadDown] = "4",
}
local actions: { [Enum.KeyCode]: string } = {
	[key.Q] = "Dash",
	[key.ButtonB] = "Dash",
	[key.F] = "Block",
	[key.ButtonL2] = "Block",
	[key.G] = "Awaken",
	[key.ButtonY] = "Awaken",
	[key.R] = "Special",
	[key.ButtonX] = "Special",
	[key.ButtonR2] = "M1",
}
local function direction(cam: Camera, h: Humanoid): string
	local input = h.MoveDirection
	if input.Magnitude < 0.25 then
		return "Dash"
	end
	local x = cam.CFrame.RightVector:Dot(input)
	local z = cam.CFrame.LookVector:Dot(input)
	if math.abs(x) > math.abs(z) then
		return if x < 0 then "Left" else "Right"
	end
	return if z < 0 then "Back" else "Dash"
end

function Input.send(action: string, option: string?)
	if action == "Lock" then
		Camera.toggle()
		return
	end
	local camera = workspace.CurrentCamera
	local character = player.Character
	if not character or not camera then
		return
	end
	local h = character:FindFirstChildOfClass("Humanoid")
	if not h or h.Health <= 0 then
		return
	end
	if action == "Dash" then
		option = direction(camera, h)
	end
	if
		action == "M1"
		and (
			UserInputService:IsKeyDown(key.Space)
			or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, key.ButtonA)
			or h.Jump
		)
	then
		option = "Rise"
	end
	remote:FireServer(action, camera.CFrame.LookVector, option or "")
end

function Input.start(wire: RemoteEvent, roster: () -> (), settings: () -> ())
	remote = wire
	UserInputService.InputBegan:Connect(function(input, used)
		if used or UserInputService:GetFocusedTextBox() then
			return
		end
		local k = input.KeyCode
		if k == key.C or k == key.ButtonSelect then
			roster()
		elseif k == key.H then
			settings()
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			Input.send("M1")
		elseif slots[k] then
			Input.send("Skill", slots[k])
		elseif actions[k] then
			Input.send(actions[k])
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if actions[input.KeyCode] == "Block" then
			Input.send("StopBlock")
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		Input.send("StopBlock")
	end)
end
return Input

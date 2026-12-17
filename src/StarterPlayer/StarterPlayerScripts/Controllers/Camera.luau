--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local player = Players.LocalPlayer
local Camera = {}
local locked = false

function Camera.lock(enable: boolean)
	locked = enable
	player:SetAttribute("CameraLock", enable)
	if not enable then
		Input.MouseBehavior = Enum.MouseBehavior.Default
	end
end

function Camera.toggle()
	Camera.lock(not locked)
end

function Camera.start()
	local function spawnView(character: Model)
		local h = character:WaitForChild("Humanoid", 10)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if h and h:IsA("Humanoid") and root and root:IsA("BasePart") and character == player.Character then
			local camera = workspace.CurrentCamera
			if not camera then
				return
			end
			camera.CameraType = Enum.CameraType.Custom
			camera.CameraSubject = h
			camera.CFrame = CFrame.lookAt(root.Position + Vector3.new(0, 5.5, 13), root.Position + Vector3.new(0, 1, 0))
			camera.FieldOfView = 68
		end
	end
	player.CharacterAdded:Connect(spawnView)
	if player.Character then
		task.spawn(spawnView, player.Character)
	end
	Input.InputBegan:Connect(function(key, used)
		if not used and (key.KeyCode == Enum.KeyCode.LeftShift or key.KeyCode == Enum.KeyCode.ButtonR3) then
			Camera.toggle()
		end
	end)
	RunService:BindToRenderStep("BellfallLock", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local camera = workspace.CurrentCamera
		local character = player.Character
		if not camera or camera.CameraType ~= Enum.CameraType.Custom or not character then
			return
		end
		local h = character:FindFirstChildOfClass("Humanoid")
		local root = character.PrimaryPart
		if not h or not root or h.Health <= 0 then
			return
		end
		local active = locked and not Input:GetFocusedTextBox()
		local offset = if active then Vector3.new(1.65, 0.42, 0) else Vector3.zero
		h.CameraOffset = h.CameraOffset:Lerp(offset, 1 - math.exp(-15 * dt))
		if h.PlatformStand or character:GetAttribute("Stunned") then
			return
		end
		h.AutoRotate = not active
		if not active then
			return
		end
		if Input.MouseEnabled then
			Input.MouseBehavior = Enum.MouseBehavior.LockCenter
		end
		local flat = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
		if flat.Magnitude > 0.01 then
			root.CFrame = CFrame.lookAt(root.Position, root.Position + flat)
		end
	end)
end
return Camera

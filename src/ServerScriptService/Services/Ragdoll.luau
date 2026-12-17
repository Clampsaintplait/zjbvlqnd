--!strict
local Ragdoll = {}

function Ragdoll.prepare(model: Model)
	local h = assert(model:FindFirstChildOfClass("Humanoid"))
	h.RequiresNeck = false
	for _, motor in model:GetDescendants() do
		if not motor:IsA("Motor6D") or motor.Name == "RootJoint" or motor.Name == "Dial" then
			continue
		end
		local a, b = motor.Part0, motor.Part1
		if not a or not b then
			continue
		end
		local a0 = Instance.new("Attachment")
		a0.Name = "Hinge_" .. motor.Name
		a0.CFrame = motor.C0
		a0.Parent = a
		local a1 = Instance.new("Attachment")
		a1.Name = "Pivot"
		a1.CFrame = motor.C1
		a1.Parent = b
		local socket = Instance.new("BallSocketConstraint")
		socket.Name = "Tumble"
		socket.Attachment0 = a0
		socket.Attachment1 = a1
		socket.LimitsEnabled = true
		socket.UpperAngle = if motor.Name == "Neck" then 28 else 65
		socket.TwistLimitsEnabled = true
		socket.TwistLowerAngle = -38
		socket.TwistUpperAngle = 38
		socket.Enabled = false
		socket.Parent = motor
		local collision = Instance.new("NoCollisionConstraint")
		collision.Part0 = a
		collision.Part1 = b
		collision.Parent = motor
	end
end

function Ragdoll.set(model: Model, active: boolean)
	local h = model:FindFirstChildOfClass("Humanoid")
	local root = model.PrimaryPart
	if not h or not root or (model:GetAttribute("Ragdoll") == true) == active then
		return
	end
	model:SetAttribute("Ragdoll", active)
	h.PlatformStand = active
	h.AutoRotate = not active
	for _, item in model:GetDescendants() do
		if item:IsA("BallSocketConstraint") and item.Name == "Tumble" then
			local motor = item.Parent :: Motor6D
			item.Enabled = active
			motor.Enabled = not active
			local limb = motor.Part1
			if limb and limb.Name ~= "Head" then
				limb.CanCollide = active
			end
		end
	end
	if active then
		h:ChangeState(Enum.HumanoidStateType.Physics)
	else
		local facing = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		if facing.Magnitude < 0.1 then
			facing = -Vector3.zAxis
		end
		local at = root.Position + Vector3.yAxis * 1.3
		root.AssemblyAngularVelocity = Vector3.zero
		model:PivotTo(CFrame.lookAt(at, at + facing))
		h:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
end
return Ragdoll

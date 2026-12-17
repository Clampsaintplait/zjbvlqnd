--!strict
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui"):WaitForChild("Bellfall") :: ScreenGui
local Camera = require(script.Parent.Controllers.Camera)
local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
local net = Net.open()
local World = require(script.Parent.Controllers.WorldEffects)
local Audio = require(script.Parent.Controllers.AudioController)
Camera.start()
Audio.start()
World.start()
net.Feedback.OnClientEvent:Connect(function(kind: string, ...)
	if kind == "Fracture" then
		World.breakAt(...)
	end
end)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
local reticle = Instance.new("Frame")
reticle.Name = "Aim"
reticle.AnchorPoint = Vector2.new(0.5, 0.5)
reticle.Size = UDim2.fromOffset(6, 6)
reticle.Position = UDim2.fromScale(0.5, 0.5)
reticle.Rotation = 45
reticle.BorderSizePixel = 0
reticle.BackgroundColor3 = Color3.fromRGB(245, 230, 182)
reticle.Visible = false
reticle.Parent = gui
local outline = Instance.new("UIStroke")
outline.Color = Color3.fromRGB(39, 29, 48)
outline.Parent = reticle
player:GetAttributeChangedSignal("CameraLock"):Connect(function()
	reticle.Visible = player:GetAttribute("CameraLock") == true
end)

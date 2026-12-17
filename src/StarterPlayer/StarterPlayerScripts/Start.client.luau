--!strict
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui"):WaitForChild("Bellfall") :: ScreenGui
local Controllers = script.Parent.Controllers
local Camera = require(Controllers.Camera)
local Anim = require(Controllers.AnimController)
local Input = require(Controllers.Input)
local VFX = require(Controllers.VFXController)
local Hud = require(Controllers.Hud)
local Codex = require(game:GetService("ReplicatedStorage").Shared.Codex)
local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
local net = Net.open()
local World = require(Controllers.WorldEffects)
local Audio = require(Controllers.AudioController)
Camera.start()
Audio.start()
World.start()
Anim.start()
VFX.start()
Input.start(net.Intent, Hud.toggle, Hud.settings)
Hud.start(gui, Input.send, Codex.cards, Codex.order)
net.Feedback.OnClientEvent:Connect(function(kind: string, ...)
	if kind == "Fracture" then
		World.breakAt(...)
	elseif kind == "Motion" then
		VFX.motion(...)
	elseif kind == "Hit" then
		VFX.hit(...)
	elseif kind == "Spell" then
		VFX.spell(...)
	elseif kind == "Combo" then
		Hud.combo(...)
	elseif kind == "Notice" then
		Hud.notice(...)
	elseif kind == "Feed" then
		Hud.feed(...)
	elseif kind == "Rhythm" then
		Hud.rhythm(...)
	elseif kind == "Spin" then
		Hud.spin(...)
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

local core = ...
local tab = core.Legit[1]

local Players = game:GetService("Players")
local VirtualUser = game:GetService("VirtualUser")

local connection
local antiafk

local function Apply(enabled)
	if connection then
		connection:Disconnect()
		connection = nil
	end
	if not enabled then
		return
	end
	connection = Players.LocalPlayer.Idled:Connect(function()
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end)
end

antiafk = tab:CreateModule({
	Name = "Anti AFK",
	Description = "Stay connected while idle",
	Default = true,
	Callback = Apply,
})

if antiafk.Enabled then
	Apply(true)
end
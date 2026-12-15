local core, tab = ...
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local connection

local timechanger
timechanger = tab:CreateModule({
	Name = "Time Changer",
	Description = "Force the game time",
	Callback = function(enabled)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if enabled then
			connection = RunService.Heartbeat:Connect(function()
				Lighting.ClockTime = timechanger.Options["Hour"]:Get()
			end)
		end
	end,
})

timechanger:AddSlider({
	Name = "Hour",
	Min = 0,
	Max = 24,
	Default = 14,
	Decimals = 1,
})
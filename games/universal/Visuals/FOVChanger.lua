local core, tab = ...
local RunService = game:GetService("RunService")
local connection

local fovchanger
fovchanger = tab:CreateModule({
	Name = "FOV Changer",
	Description = "Camera field of view",
	Callback = function(enabled)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if enabled then
			connection = RunService.RenderStepped:Connect(function()
				workspace.CurrentCamera.FieldOfView = fovchanger.Options["FOV"]:Get()
			end)
		else
			workspace.CurrentCamera.FieldOfView = 70
		end
	end,
})

fovchanger:AddSlider({
	Name = "FOV",
	Min = 40,
	Max = 120,
	Default = 90,
})

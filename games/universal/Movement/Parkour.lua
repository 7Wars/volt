local core, tab = ...

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer

local connection
local previousFloor

local parkour = tab:CreateModule({
	Name = "Parkour",
	Description = "Automatically jumps after reaching the edge",
	Default = false,
	Callback = function(enabled)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		previousFloor = nil

		if not enabled then return end

		connection = RunService.RenderStepped:Connect(function()
			local character = LocalPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if not humanoid or humanoid.Health <= 0 then return end

			local floor = humanoid.FloorMaterial
			if floor == Enum.Material.Air and previousFloor ~= nil and previousFloor ~= Enum.Material.Air then
				humanoid.Jump = true
			end
			previousFloor = floor
		end)
	end,
})
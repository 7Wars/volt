local core, tab = ...

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

local connection
local angle = 0
local spinbot

local function getNeck(character)
	local head = character:FindFirstChild("Head")
	local neck = head and head:FindFirstChild("Neck")
	if neck then
		return neck
	end
	local torso = character:FindFirstChild("Torso")
	return torso and torso:FindFirstChild("Neck")
end

local function resetNeck()
	local character = LocalPlayer.Character
	local neck = character and getNeck(character)
	if neck then
		neck.Transform = CFrame.new()
	end
end

spinbot = tab:CreateModule({
	Name = "SpinBot",
	Description = "Spins your body or only your head",
	Suffix = "Body",
	Callback = function(enabled)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		angle = 0
		resetNeck()
		if not enabled then
			return
		end

		connection = RunService.PreSimulation:Connect(function()
			local character = LocalPlayer.Character
			if not character then
				return
			end

			local speed = spinbot.Options["Spin Speed"]:Get()
			if spinbot.Options["Spin Target"]:Get() == "Head" then
				local neck = getNeck(character)
				if neck then
					angle = (angle + math.rad(speed)) % (math.pi * 2)
					neck.Transform = CFrame.Angles(0, angle, 0)
				end
			else
				local root = character:FindFirstChild("HumanoidRootPart")
				if root then
					root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(speed), 0)
				end
			end
		end)
	end,
})

spinbot:AddSegment({
	Name = "Spin Target",
	Description = "Body spins your whole character. Head only turns your head",
	Options = {"Body", "Head"},
	Default = "Body",
	Callback = function(value)
		spinbot:SetSuffix(value)
		if value == "Body" then
			resetNeck()
		end
	end,
})

spinbot:AddSlider({
	Name = "Spin Speed",
	Description = "Degrees turned every frame",
	Min = 1,
	Max = 150,
	Default = 50,
	Step = 1,
	Suffix = "°",
})
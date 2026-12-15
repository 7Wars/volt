local core = ...
local tab = core.Legit[1]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer

local connection
local antiragdoll

local function Humanoid()
	local character = LocalPlayer.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local function SetStates(humanoid, enabled)
	pcall(function()
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, enabled)
		humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, enabled)
	end)
end

local function Apply(enabled)
	if connection then
		connection:Disconnect()
		connection = nil
	end
	if not enabled then
		local humanoid = Humanoid()
		if humanoid then
			SetStates(humanoid, true)
		end
		return
	end
	connection = RunService.Heartbeat:Connect(function()
		local humanoid = Humanoid()
		if not humanoid then
			return
		end
		SetStates(humanoid, false)
		local state = humanoid:GetState()
		if state == Enum.HumanoidStateType.Ragdoll or state == Enum.HumanoidStateType.FallingDown then
			humanoid:ChangeState(Enum.HumanoidStateType.Running)
		end
	end)
end

antiragdoll = tab:CreateModule({
	Name = "Anti Ragdoll",
	Description = "Stops you from ragdolling and falling over",
	Default = false,
	Callback = Apply,
})

if antiragdoll.Enabled then
	Apply(true)
end
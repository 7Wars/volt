local core, tab = ...
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local jumpConnection, holdConnection

local infinitejump

local function jump()
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return
	end

	if infinitejump.Options["Animation"]:Get() == "Anim" then
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	else
		local power = humanoid.UseJumpPower and humanoid.JumpPower or math.sqrt(2 * workspace.Gravity * humanoid.JumpHeight)
		local velocity = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(velocity.X, power, velocity.Z)
	end
end

infinitejump = tab:CreateModule({
	Name = "Infinite Jump",
	Callback = function(enabled)
		if jumpConnection then
			jumpConnection:Disconnect()
			jumpConnection = nil
		end
		if holdConnection then
			holdConnection:Disconnect()
			holdConnection = nil
		end
		if not enabled then
			return
		end

		jumpConnection = UserInputService.JumpRequest:Connect(function()
			if infinitejump.Options["Activation"]:Get() == "Spam" then
				jump()
			end
		end)

		holdConnection = RunService.Heartbeat:Connect(function()
			if infinitejump.Options["Activation"]:Get() ~= "Hold" then
				return
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
				jump()
			end
		end)
	end,
})

infinitejump:AddSegment({
	Name = "Activation",
	Description = "Spam: each press jumps once. Hold: keep jumping while Space is held",
	Options = {"Spam", "Hold"},
	Default = "Spam",
	Callback = function(value)
		infinitejump:SetSuffix(value)
	end,
})

infinitejump:AddSegment({
	Name = "Animation",
	Description = "Anim plays the jump animation. NoAnim jumps without it",
	Options = {"Anim", "NoAnim"},
	Default = "Anim",
})

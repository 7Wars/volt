local core, tab = ...
local Players = game:GetService("Players")

local highjump

highjump = tab:CreateModule({
	Name = "HighJump",
	Description = "Boosts one jump, then turns itself off",
	NoAlert = true,
	Callback = function(enabled)
		if not enabled then
			return
		end

		local function finish(delay)
			task.delay(delay, function()
				if highjump.Enabled then
					highjump:SetEnabled(false)
				end
			end)
		end

		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not (character and humanoid and root and humanoid.Health > 0) then
			core:Notify("HighJump", "No character found", "Warning")
			finish(0.3)
			return
		end

		local state = humanoid:GetState()
		if state ~= Enum.HumanoidStateType.Running and state ~= Enum.HumanoidStateType.Landed then
			core:Notify("HighJump", "You must be grounded to jump", "Warning")
			finish(0.3)
			return
		end

		local mode = highjump.Options["Mode"]:Get()
		local power = highjump.Options["Jump Power"]:Get()
		local velocity = root.AssemblyLinearVelocity

		if mode == "Velocity" then
			humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
			root.AssemblyLinearVelocity = Vector3.new(velocity.X, power, velocity.Z)
			finish(0.3)
		elseif mode == "Impulse" then
			humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
			task.defer(function()
				if root.Parent == character then
					local currentY = root.AssemblyLinearVelocity.Y
					root:ApplyImpulse(Vector3.new(0, power - currentY, 0) * root.AssemblyMass)
				end
			end)
			finish(0.3)
		elseif mode == "Instant" then
			humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
			local extraHeight = math.max(power - humanoid.JumpHeight, 0)
			root.CFrame = root.CFrame + Vector3.new(0, extraHeight, 0)
			finish(0.3)
		else
			local verticalSpeed = math.max(power - humanoid.JumpHeight, 0)
			if verticalSpeed <= 0 then
				finish(0.3)
				return
			end

			humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
			task.spawn(function()
				while verticalSpeed > 0 and character.Parent and root.Parent == character and humanoid.Health > 0 do
					local deltaTime = math.min(task.wait(), 1 / 20)
					root.CFrame = root.CFrame + Vector3.new(0, verticalSpeed * deltaTime, 0)
					verticalSpeed = verticalSpeed - workspace.Gravity * deltaTime
				end
				finish(0)
			end)
		end
	end,
})

highjump:AddDropdown({
	Name = "Mode",
	Description = "Velocity sets upward speed. Impulse applies force. CFrame adds height smoothly. Instant jumps to the boost height.",
	Options = {"Velocity", "Impulse", "CFrame", "Instant"},
	Default = "Velocity",
	Callback = function(value)
		highjump:SetSuffix(value)
	end,
})

highjump:AddSlider({
	Name = "Jump Power",
	Description = "Upward speed for Velocity and Impulse; boost amount for CFrame and Instant",
	Min = 1,
	Max = 150,
	Default = 50,
	Suffix = " studs",
})
local core, tab = ...
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local timeScale
local valueOption
local slowed
local connections = {}

local function getRoot()
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character and humanoid and humanoid.Health > 0 and root and root.Parent and not root.Anchored then
		return root, humanoid
	end
end

local function restoreCharacter()
	local state = slowed
	slowed = nil
	if not state then
		return
	end
	if state.Force then
		state.Force:Destroy()
	end
	if state.Attachment then
		state.Attachment:Destroy()
	end

	local root, humanoid = state.RootPart, state.Humanoid
	if humanoid and humanoid.Parent then
		for property, saved in pairs(state.Properties) do
			if humanoid[property] == saved.Applied then
				humanoid[property] = saved.Original
			end
		end
	end
	if root and root.Parent and not root.Anchored and humanoid and humanoid.Parent and humanoid.Health > 0 and not humanoid.SeatPart then
		root.AssemblyLinearVelocity = root.AssemblyLinearVelocity / state.Rate
	end
end

local function scaleProperty(state, property, multiplier)
	local humanoid = state.Humanoid
	local current = humanoid[property]
	local saved = state.Properties[property]
	if not saved then
		saved = {Original = current}
		state.Properties[property] = saved
	elseif current ~= saved.Applied then
		saved.Original = current
	end
	humanoid[property] = saved.Original * multiplier
	saved.Applied = humanoid[property]
end

local function updateSlowMotion()
	local root, humanoid = getRoot()
	local rate = valueOption.Value
	if not timeScale.Enabled or rate >= 1 or not root or not humanoid.Parent or humanoid.Health <= 0
		or not humanoid.EvaluateStateMachine or humanoid.SeatPart or root.AssemblyMass == math.huge then
		restoreCharacter()
		return
	end
	if slowed and (slowed.RootPart ~= root or slowed.Humanoid ~= humanoid) then
		restoreCharacter()
	end

	if not slowed then
		local attachment = Instance.new("Attachment")
		attachment.Name = "VoltTimeScaleAttachment"
		attachment.Parent = root
		local force = Instance.new("VectorForce")
		force.Name = "VoltTimeScaleGravity"
		force.Attachment0 = attachment
		force.RelativeTo = Enum.ActuatorRelativeTo.World
		force.ApplyAtCenterOfMass = true
		force.Parent = root
		slowed = {
			RootPart = root,
			Humanoid = humanoid,
			Attachment = attachment,
			Force = force,
			Rate = 1,
			Properties = {},
		}
	end

	local state = slowed
	if rate ~= state.Rate then
		root.AssemblyLinearVelocity = root.AssemblyLinearVelocity * (rate / state.Rate)
		state.Rate = rate
	end
	scaleProperty(state, "WalkSpeed", rate)
	scaleProperty(state, "JumpPower", rate)
	scaleProperty(state, "JumpHeight", rate * rate)
	state.Force.Force = Vector3.new(0, root.AssemblyMass * workspace.Gravity * (1 - rate * rate), 0)
	local movementState = humanoid:GetState()
	state.Force.Enabled = humanoid.FloorMaterial == Enum.Material.Air or humanoid.Jump
		or movementState == Enum.HumanoidStateType.Jumping or movementState == Enum.HumanoidStateType.Freefall
end

local function disconnectAll()
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
	table.clear(connections)
end

timeScale = tab:CreateModule({
	Name = "Time Scale",
	Description = "Below 1 slows local movement and falling; above 1 adds character physics steps",
	Suffix = "1x",
	NoAlert = true,
	Callback = function(enabled)
		disconnectAll()
		if not enabled then
			restoreCharacter()
			return
		end

		table.insert(connections, RunService.PreSimulation:Connect(updateSlowMotion))
		table.insert(connections, RunService.PostSimulation:Connect(function()
			local state = slowed
			local root = getRoot()
			if not state or not timeScale.Enabled or not root or root ~= state.RootPart then
				return
			end
			local humanoid = state.Humanoid
			if humanoid:GetState() ~= Enum.HumanoidStateType.Jumping then
				return
			end
			local jumpSpeed = humanoid.UseJumpPower and humanoid.JumpPower or math.sqrt(2 * workspace.Gravity * humanoid.JumpHeight)
			local velocity = root.AssemblyLinearVelocity
			if velocity.Y > jumpSpeed then
				root.AssemblyLinearVelocity = Vector3.new(velocity.X, jumpSpeed, velocity.Z)
			end
		end))
		table.insert(connections, LocalPlayer.CharacterAdded:Connect(restoreCharacter))
		table.insert(connections, LocalPlayer.CharacterRemoving:Connect(restoreCharacter))

		updateSlowMotion()
		table.insert(connections, RunService.RenderStepped:Connect(function(deltaTime)
			local rate = valueOption.Value
			if not timeScale.Enabled or rate <= 1 or deltaTime <= 0 or deltaTime ~= deltaTime or deltaTime == math.huge then
				return
			end
			local root = getRoot()
			if not root then
				return
			end

			local paused = false
			local ok, err = pcall(function()
				if type(RunService.Pause) ~= "function" or type(RunService.Run) ~= "function" or type(workspace.StepPhysics) ~= "function" then
					error("This executor does not support character physics stepping")
				end
				RunService:Pause()
				paused = true
				workspace:StepPhysics(deltaTime * (rate - 1), {root})
			end)
			if paused then
				local resumed, resumeError = pcall(function()
					RunService:Run()
				end)
				if not resumed then
					ok, err = false, resumeError
				end
			end
			if not ok and timeScale.Enabled then
				timeScale:SetEnabled(false)
				core:Notify("Time Scale", "Unable to step character physics: " .. tostring(err), "Warning")
			end
		end))
	end,
})

valueOption = timeScale:AddSlider({
	Name = "Multiplier",
	Description = "Below 1 slows time for your character; above 1 requests extra physics steps",
	Min = 0.1,
	Max = 3,
	Default = 1,
	Step = 0.1,
	Decimals = 1,
	Suffix = "x",
	Callback = function(value)
		timeScale:SetSuffix(string.format("%.1fx", value))
		if timeScale.Enabled then
			updateSlowMotion()
		end
	end,
})
local core, tab = ...
local BridgeDuel = core.BridgeDuel
local services = BridgeDuel.services

local connection
local current
local airTime = tick()
local lastJump = 0

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local speed
speed = tab:CreateModule({
	Name = "Speed",
	Description = "Ground speed with air friction",
	Suffix = "Ground",
	Callback = function(enabled)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if not enabled then
			return
		end
		connection = services.RunService.Heartbeat:Connect(function(deltaTime)
			local character = services.LocalPlayer.Character
			if not BridgeDuel.isAlive(character) then
				return
			end
			local root = character.PrimaryPart
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local baseSpeed = speed.Options["Speed"]:Get()
			params.FilterDescendantsInstances = {character}
			local grounded = workspace:Raycast(root.Position, Vector3.new(0, -4.5, 0), params) or humanoid.FloorMaterial ~= Enum.Material.Air
			if grounded then
				current = baseSpeed
				airTime = tick()
			else
				current = math.max(23, (current or baseSpeed) - speed.Options["Air Friction"]:Get() * deltaTime)
			end
			local velocity = root.AssemblyLinearVelocity
			if speed.Options["Fast Fall"]:Get() and not grounded then
				local airDuration = tick() - airTime
				local fallTime = speed.Options["Fall Time"]:Get()
				if airDuration > fallTime - 0.05 and airDuration < fallTime + 0.05 then
					velocity = Vector3.new(velocity.X, -speed.Options["Fall Velocity"]:Get(), velocity.Z)
				end
			end
			local moveDirection = humanoid.MoveDirection
			local move = moveDirection.Magnitude > 0 and current or 0
			root.AssemblyLinearVelocity = Vector3.new(moveDirection.X * move, velocity.Y, moveDirection.Z * move)
			if
				speed.Options["Auto Jump"]:Get()
				and tick() - lastJump >= 0.25
				and humanoid.FloorMaterial ~= Enum.Material.Air
				and moveDirection.Magnitude > 0.1
				and humanoid:GetState() ~= Enum.HumanoidStateType.Jumping
			then
				lastJump = tick()
				humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
				task.delay(0.02, function()
					if root.Parent then
						root.AssemblyLinearVelocity += Vector3.new(0, 8, 0)
					end
				end)
			end
		end)
	end,
})

speed:AddDropdown({
	Name = "Mode",
	Options = {"Ground", "Bolar"},
	Default = "Ground",
	Callback = function(value)
		speed:SetSuffix(value)
		speed.Options["Speed"]:Set(value == "Bolar" and 33 or 28)
	end,
})
speed:AddSlider({
	Name = "Speed",
	Min = 16,
	Max = 40,
	Default = 28,
})
speed:AddSlider({
	Name = "Air Friction",
	Min = 0,
	Max = 40,
	Default = 25,
})
speed:AddToggle({
	Name = "Fast Fall"
})
speed:AddSlider({
	Name = "Fall Time",
	Min = 0,
	Max = 1,
	Default = 0.2,
	Decimals = 2,
})
speed:AddSlider({
	Name = "Fall Velocity",
	Min = 0,
	Max = 40,
	Default = 20,
})
speed:AddToggle({
	Name = "Auto Jump"
})

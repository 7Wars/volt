local core, tab = ...
local BridgeDuel = core.BridgeDuel
local services = BridgeDuel.services

local connection

local flight
flight = tab:CreateModule({
	Name = "Flight",
	Description = "Hover in place, optionally move up and down",
	Callback = function(enabled)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		BridgeDuel.State.flying = enabled
		if not enabled then
			local root = BridgeDuel.root()
			if root then
				local velocity = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(velocity.X, 0, velocity.Z)
			end
			return
		end
		local root = BridgeDuel.root()
		if not root then
			return
		end
		local storedY = root.Position.Y
		connection = services.RunService.Heartbeat:Connect(function()
			local root = BridgeDuel.root()
			if not root then
				return
			end
			local velocity = root.AssemblyLinearVelocity
			if flight.Options["Vertical"]:Get() then
				local speed = flight.Options["Vertical Speed"]:Get()
				if services.UserInputService:IsKeyDown(Enum.KeyCode.Space) then
					storedY = storedY + speed
				elseif services.UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
					storedY = storedY - speed
				end
			end
			root.CFrame = CFrame.new(root.Position.X, storedY, root.Position.Z) * root.CFrame.Rotation
			root.AssemblyLinearVelocity = Vector3.new(velocity.X, 0, velocity.Z)
		end)
	end,
})

flight:AddToggle({
	Name = "Vertical"
})

flight:AddSlider({
	Name = "Vertical Speed",
	Min = 0.1,
	Max = 5,
	Default = 0.5,
	Step = 0.1,
	Decimals = 1,
})
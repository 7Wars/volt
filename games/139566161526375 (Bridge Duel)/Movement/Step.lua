local core, tab = ...
local BridgeDuel = core.BridgeDuel
local services = BridgeDuel.services

local running = false
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

tab:CreateModule({
	Name = "Step",
	Description = "Climb blocks in front of you",
	Callback = function(enabled)
		running = enabled
		if not enabled then
			return
		end
		local ignore = {}
		for _, descendant in ipairs(services.Workspace:GetDescendants()) do
			if descendant:IsA("Model") and BridgeDuel.isAlive(descendant) then
				ignore[#ignore + 1] = descendant
			end
		end
		params.FilterDescendantsInstances = ignore
		task.spawn(function()
			while running do
				task.wait()
				local character = services.LocalPlayer.Character
				if BridgeDuel.isAlive(character) then
					local root = character.PrimaryPart
					local direction = character:FindFirstChildOfClass("Humanoid").MoveDirection * 1.8
					if direction.Magnitude > 0 then
						local result = services.Workspace:Raycast(root.Position, direction, params)
						if result and result.Instance then
							local velocity = root.AssemblyLinearVelocity
							root.AssemblyLinearVelocity = Vector3.new(velocity.X, 28, velocity.Z)
						end
					end
				end
			end
		end)
	end,
})

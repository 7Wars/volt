local core, tab = ...
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local terrain = workspace:FindFirstChildWhichIsA("Terrain")
local connection
local modeOption
local lastRegion
local originalMaterials
local originalOccupancy
local floatState
local swim

local function restoreRegion()
	if terrain and lastRegion and originalMaterials and originalOccupancy then
		pcall(function()
			terrain:WriteVoxels(lastRegion, 4, originalMaterials, originalOccupancy)
		end)
	end
	lastRegion = nil
	originalMaterials = nil
	originalOccupancy = nil
end

local function clearFloat()
	local state = floatState
	floatState = nil
	if state then
		if state.Force then
			state.Force:Destroy()
		end
		if state.Attachment then
			state.Attachment:Destroy()
		end
	end
end

local function sameRegion(first, second)
	return first and second and first.CFrame == second.CFrame and first.Size == second.Size
end

local function updateWater()
	if not terrain then
		return
	end
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (humanoid and humanoid.Health > 0 and root and root.Parent) then
		restoreRegion()
		return
	end

	local moving = humanoid.MoveDirection.Magnitude > 0
	local jumping = UserInputService:IsKeyDown(Enum.KeyCode.Space)
	local padding = (moving or jumping) and Vector3.new(6, 6, 6) or Vector3.new(2, 1, 2)
	local center = root.Position - Vector3.new(0, 1, 0)
	local region = Region3.new(center - padding, center + padding):ExpandToGrid(4)
	if sameRegion(lastRegion, region) then
		return
	end

	restoreRegion()
	local ok, materials, occupancy = pcall(function()
		return terrain:ReadVoxels(region, 4)
	end)
	if not ok then
		core:Notify("Swim", "Could not read terrain: " .. tostring(materials), "Warning")
		swim:SetEnabled(false)
		return
	end

	lastRegion = region
	originalMaterials = materials
	originalOccupancy = occupancy
	local filled, fillError = pcall(function()
		terrain:FillRegion(region, 4, Enum.Material.Water)
	end)
	if not filled then
		restoreRegion()
		core:Notify("Swim", "Could not create temporary water: " .. tostring(fillError), "Warning")
		swim:SetEnabled(false)
	end
end

local function updateNoWater()
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (humanoid and humanoid.Health > 0 and root and root.Parent and not root.Anchored) then
		clearFloat()
		return
	end

	if floatState and (floatState.Root ~= root or floatState.Humanoid ~= humanoid) then
		clearFloat()
	end
	if not floatState then
		local attachment = Instance.new("Attachment")
		attachment.Name = "VoltSwimAttachment"
		attachment.Parent = root
		local force = Instance.new("VectorForce")
		force.Name = "VoltSwimBuoyancy"
		force.Attachment0 = attachment
		force.RelativeTo = Enum.ActuatorRelativeTo.World
		force.ApplyAtCenterOfMass = true
		force.Parent = root
		floatState = {Root = root, Humanoid = humanoid, Attachment = attachment, Force = force}
	end

	floatState.Force.Force = Vector3.new(0, root.AssemblyMass * workspace.Gravity, 0)
	if humanoid:GetState() ~= Enum.HumanoidStateType.Swimming then
		humanoid:ChangeState(Enum.HumanoidStateType.Swimming)
	end

	local move = humanoid.MoveDirection
	local horizontal = Vector3.new(move.X, 0, move.Z) * humanoid.WalkSpeed
	local vertical = 0
	if not UserInputService:GetFocusedTextBox() then
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
			vertical = humanoid.WalkSpeed
		elseif UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl) then
			vertical = -humanoid.WalkSpeed
		end
	end
	root.AssemblyLinearVelocity = Vector3.new(horizontal.X, vertical, horizontal.Z)
end

local function updateMode()
	if modeOption.Value == "Water" then
		clearFloat()
		updateWater()
	else
		restoreRegion()
		updateNoWater()
	end
end

local function stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	clearFloat()
	restoreRegion()
end

swim = tab:CreateModule({
	Name = "Swim",
	Description = "Swim in temporary terrain water or use buoyancy without water",
	NoAlert = true,
	Callback = function(enabled)
		stop()
		if not enabled then
			return
		end
		terrain = workspace:FindFirstChildWhichIsA("Terrain")
		if modeOption.Value == "Water" and not terrain then
			core:Notify("Swim", "Terrain was not found", "Warning")
			swim:SetEnabled(false)
			return
		end
		updateMode()
		connection = RunService.PreSimulation:Connect(updateMode)
	end,
})

modeOption = swim:AddDropdown({
	Name = "Mode",
	Description = "Water creates a temporary water region. No Water lets you swim in air; use Space to rise and Left Control to descend.",
	Options = {"Water", "No Water"},
	Default = "Water",
	Callback = function()
		if swim.Enabled then
			updateMode()
		end
	end,
})
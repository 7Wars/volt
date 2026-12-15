local core, tab = ...

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Volt = core.Volt
local connection
local currentVelocity = Vector3.zero
local platform
local platformLevel
local partVisibleOption
local partSizeOption
local fly
local partHeader
local originalWalkSpeed

local RestrictedStates = {
	Enum.HumanoidStateType.Freefall,
	Enum.HumanoidStateType.FallingDown,
	Enum.HumanoidStateType.Jumping,
}

local function getCharacterParts()
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	return humanoid, rootPart
end

local function setStatesEnabled(humanoid, enabled)
	for _, state in ipairs(RestrictedStates) do
		humanoid:SetStateEnabled(state, enabled)
	end
end

local function restoreWalkSpeed(humanoid)
	if originalWalkSpeed and humanoid then
		humanoid.WalkSpeed = originalWalkSpeed
	end
	originalWalkSpeed = nil
end

local function destroyPlatform()
	if platform then
		platform:Destroy()
		platform = nil
	end
	platformLevel = nil
end

local function createPlatform()
	platform = Instance.new("Part")
	platform.Name = "VoltPlatform"
	platform.Anchored = true
	platform.CanCollide = true
	platform.CanQuery = false
	platform.CastShadow = false
	platform.Material = Enum.Material.SmoothPlastic
	platform.Parent = workspace
end

fly = tab:CreateModule({
	Name = "Fly",
	Suffix = "Velocity",
	Callback = function(enabled)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		currentVelocity = Vector3.zero
		destroyPlatform()
		if not enabled then
			local humanoid, rootPart = getCharacterParts()
			restoreWalkSpeed(humanoid)
			if humanoid then
				setStatesEnabled(humanoid, true)
			end
			if rootPart then
				rootPart.AssemblyLinearVelocity = Vector3.zero
			end
			return
		end
		connection = RunService.Heartbeat:Connect(function(deltaTime)
			fly:Step(deltaTime)
		end)
	end,
})

fly:AddHeader({
	Name = "Movement"
})

local modeOption = fly:AddDropdown({
	Name = "Mode",
	Description = "Velocity pushes you, CFrame moves you directly, Float hovers while you walk, Part puts an invisible platform under you",
	Options = {"Velocity", "CFrame", "Float", "Part"},
	Default = "Velocity",
	Callback = function(value)
		fly:SetSuffix(value)
		destroyPlatform()
		currentVelocity = Vector3.zero
		restoreWalkSpeed(select(1, getCharacterParts()))
		if partHeader then
			partHeader:SetVisible(value == "Part")
		end
		if partVisibleOption then
			partVisibleOption:SetVisible(value == "Part")
		end
		if partSizeOption then
			partSizeOption:SetVisible(value == "Part")
		end
	end,
})

local speedOption = fly:AddSlider({
	Name = "Speed",
	Description = "Horizontal flying speed in studs per second",
	Min = 16,
	Max = 100,
	ExceedMax = true,
	Default = 60,
})

local smoothingOption = fly:AddSlider({
	Name = "Smoothing",
	Description = "Higher values make you speed up and slow down gradually",
	Min = 0,
	Max = 0.9,
	Step = 0.05,
	Default = 0,
})

local pitchOption = fly:AddToggle({
	Name = "Follow Camera Pitch",
	Description = "Looking up while pressing W makes you rise, looking down makes you dive",
	Default = true,
})

fly:AddHeader({
	Name = "Vertical"
})

local verticalOption = fly:AddToggle({
	Name = "Vertical",
	Description = "Space goes up, Shift goes down",
	Default = true,
})

local verticalSpeedOption = fly:AddSlider({
	Name = "Vertical Speed",
	Description = "Up and down speed in studs per second",
	Min = 16,
	Max = 100,
	ExceedMax = true,
	Default = 40,
})

partHeader = fly:AddHeader({
	Name = "Part"
})

partVisibleOption = fly:AddToggle({
	Name = "Show Part",
	Description = "Makes the platform visible",
	Default = false,
})

partSizeOption = fly:AddSlider({
	Name = "Part Size",
	Description = "Width and depth of the platform",
	Min = 4,
	Max = 40,
	Default = 12,
})

partHeader:SetVisible(modeOption.Value == "Part")
partVisibleOption:SetVisible(modeOption.Value == "Part")
partSizeOption:SetVisible(modeOption.Value == "Part")

local function feetHeight(humanoid, rootPart)
	return rootPart.Position.Y - humanoid.HipHeight - rootPart.Size.Y / 2
end

function fly:Step(deltaTime)
	local humanoid, rootPart = getCharacterParts()
	local camera = workspace.CurrentCamera
	if not (humanoid and rootPart and camera) then
		return
	end

	local mode = modeOption.Value
	local typing = UserInputService:GetFocusedTextBox() ~= nil

	local vertical = 0
	if not typing and verticalOption.Value then
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
			vertical = vertical + 1
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
			vertical = vertical - 1
		end
	end
	local verticalSpeed = vertical * verticalSpeedOption.Value

	if mode == "Part" then
		setStatesEnabled(humanoid, true)
		if not originalWalkSpeed then
			originalWalkSpeed = humanoid.WalkSpeed
		end
		humanoid.WalkSpeed = speedOption.Value
		if not platform then
			createPlatform()
		end
		if not platformLevel then
			platformLevel = feetHeight(humanoid, rootPart)
		end
		platformLevel = platformLevel + verticalSpeed * deltaTime
		local size = partSizeOption.Value
		platform.Size = Vector3.new(size, 1, size)
		platform.Transparency = partVisibleOption.Value and 0.5 or 1
		platform.Color = Volt.Accent
		platform.CFrame = CFrame.new(rootPart.Position.X, platformLevel - 0.5, rootPart.Position.Z)
		return
	end

	destroyPlatform()
	restoreWalkSpeed(humanoid)
	setStatesEnabled(humanoid, false)
	if humanoid:GetState() ~= Enum.HumanoidStateType.Running then
		humanoid:ChangeState(Enum.HumanoidStateType.Running)
	end

	local gravityOffset = workspace.Gravity * deltaTime

	if mode == "Float" then
		local walk = typing and Vector3.zero or humanoid.MoveDirection * speedOption.Value
		rootPart.AssemblyLinearVelocity = Vector3.new(walk.X, verticalSpeed + gravityOffset, walk.Z)
		return
	end

	local look = camera.CFrame.LookVector
	if not pitchOption.Value then
		look = Vector3.new(look.X, 0, look.Z)
		if look.Magnitude > 0 then
			look = look.Unit
		end
	end
	local right = camera.CFrame.RightVector

	local direction = Vector3.zero
	if not typing then
		if UserInputService:IsKeyDown(Enum.KeyCode.W) then
			direction = direction + look
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) then
			direction = direction - look
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) then
			direction = direction + right
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) then
			direction = direction - right
		end
	end

	local horizontalVelocity = Vector3.zero
	if direction.Magnitude > 0 then
		horizontalVelocity = direction.Unit * speedOption.Value
	end
	local targetVelocity = horizontalVelocity + Vector3.new(0, verticalSpeed, 0)
	currentVelocity = currentVelocity:Lerp(targetVelocity, 1 - smoothingOption.Value)

	if mode == "CFrame" then
		local walk = typing and Vector3.zero or humanoid.MoveDirection * humanoid.WalkSpeed
		local extra = currentVelocity - Vector3.new(walk.X, 0, walk.Z)
		local current = rootPart.AssemblyLinearVelocity
		rootPart.AssemblyLinearVelocity = Vector3.new(current.X, gravityOffset, current.Z)
		rootPart.CFrame = rootPart.CFrame + extra * deltaTime
	else
		rootPart.AssemblyLinearVelocity = currentVelocity + Vector3.new(0, gravityOffset, 0)
	end
end

Volt:OnUnload(function()
	if connection then
		connection:Disconnect()
	end
	destroyPlatform()
	local humanoid = getCharacterParts()
	restoreWalkSpeed(humanoid)
	if humanoid then
		setStatesEnabled(humanoid, true)
	end
end)

local core, tab = ...
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local connection
local spider
local truss
local active
local isEnabled = false
local methodOption
local speedOption
local rangeOption
local climbOption
local shiftOption

local rayParams = RaycastParams.new()
rayParams.RespectCanCollide = true
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function createTruss()
	truss = Instance.new("TrussPart")
	truss.Name = "SpiderTruss"
	truss.Size = Vector3.new(2, 2, 2)
	truss.Transparency = 1
	truss.Anchored = true
	truss.CanCollide = true
	truss.CanTouch = false
	truss.Parent = isEnabled and Workspace.CurrentCamera or nil
end

local function destroyTruss()
	if truss then
		truss:Destroy()
		truss = nil
	end
end

local function updateVisibility()
	if not methodOption then
		return
	end
	local isPart = methodOption.Value == "Part"
	if speedOption then
		speedOption:SetVisible(not isPart)
	end
	if rangeOption then
		rangeOption:SetVisible(not isPart)
	end
	if climbOption then
		climbOption:SetVisible(not isPart)
	end
end

local function buildFilter(character)
	local filter = {Workspace.CurrentCamera, character}
	if truss then
		table.insert(filter, truss)
	end
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= Players.LocalPlayer and player.Character then
			table.insert(filter, player.Character)
		end
	end
	return filter
end

local function step(deltaTime)
	local character = Players.LocalPlayer.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (rootPart and humanoid) or humanoid.Health <= 0 then
		return
	end

	local hipHeight = humanoid.HipHeight
	if humanoid.RigType == Enum.HumanoidRigType.R6 or hipHeight <= 0 then
		hipHeight = 2
	end

	rayParams.FilterDescendantsInstances = buildFilter(character)
	rayParams.CollisionGroup = rootPart.CollisionGroup

	local method = methodOption.Value
	local holding = shiftOption.Value and UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
	local origin = rootPart.Position - Vector3.new(0, hipHeight - 0.5, 0)

	if method ~= "Part" then
		local ray = Workspace:Raycast(origin, humanoid.MoveDirection * rangeOption.Value, rayParams)
		if active and not ray then
			local current = rootPart.AssemblyLinearVelocity
			rootPart.AssemblyLinearVelocity = Vector3.new(current.X, 0, current.Z)
		end
		active = ray
		if ray and ray.Normal.Y == 0 and not holding then
			if climbOption.Value then
				humanoid:ChangeState(Enum.HumanoidStateType.Climbing)
			end
			rootPart.AssemblyLinearVelocity *= Vector3.new(1, 0, 1)
			local speed = speedOption.Value
			if method == "CFrame" then
				rootPart.CFrame += Vector3.new(0, speed * deltaTime, 0)
			elseif method == "Impulse" then
				rootPart:ApplyImpulse(Vector3.new(0, speed, 0) * rootPart.AssemblyMass)
			else
				rootPart.AssemblyLinearVelocity += Vector3.new(0, speed, 0)
			end
		end
	elseif truss then
		local ray = Workspace:Raycast(origin, rootPart.CFrame.LookVector * 2, rayParams)
		if ray and not holding then
			truss.Position = ray.Position - ray.Normal * 0.9
		else
			truss.Position = Vector3.zero
		end
	end
end

spider = tab:CreateModule({
	Name = "Spider",
	Description = "Climb up walls",
	Suffix = "Velocity",
	Callback = function(enabled)
		isEnabled = enabled
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if not enabled then
			active = nil
			if truss then
				truss.Parent = nil
				truss.Position = Vector3.zero
			end
			return
		end
		if methodOption.Value == "Part" then
			if not truss then
				createTruss()
			end
			truss.Parent = Workspace.CurrentCamera
		end
		connection = RunService.PreSimulation:Connect(step)
	end,
})

spider:AddHeader({
	Name = "Movement"
})

methodOption = spider:AddDropdown({
	Name = "Method",
	Description = "Velocity, Impulse and CFrame push you up the wall, Part places an invisible truss in front of you to climb",
	Options = {"Velocity", "Impulse", "CFrame", "Part"},
	Default = "Velocity",
	Callback = function(value)
		spider:SetSuffix(value)
		active = nil
		destroyTruss()
		if value == "Part" then
			createTruss()
		end
		updateVisibility()
	end,
})

speedOption = spider:AddSlider({
	Name = "Speed",
	Description = "How fast you climb",
	Min = 16,
	Max = 100,
    ExceedMax = true,
	Default = 30,
})

rangeOption = spider:AddSlider({
	Name = "Range",
	Description = "How far from a wall you start climbing",
	Min = 0.5,
	Max = 6,
	Step = 0.1,
	Default = 2.5,
})

climbOption = spider:AddToggle({
	Name = "ClimbState",
	Description = "Switches your humanoid into the climbing state while on a wall",
	Default = false,
})

shiftOption = spider:AddToggle({
	Name = "ShiftPause",
	Description = "Hold Left Shift to stop climbing",
	Default = false,
})

updateVisibility()
local core, tab = ...
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local connection
local isEnabled = false
local methodOption

local function getCharacterParts()
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	return character, humanoid, rootPart
end

local function setCollision(character, canCollide)
	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.CanCollide = canCollide
		end
	end
end

local function resetState()
	local character, humanoid = getCharacterParts()
	if character then
		setCollision(character, true)
	end
	if humanoid then
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end

local function stepMode()
	local character = getCharacterParts()
	if character then
		setCollision(character, false)
	end
end

local function tpMode()
	local character, humanoid, rootPart = getCharacterParts()
	if not (humanoid and rootPart) or humanoid.Health <= 0 then
		return
	end
	local direction = humanoid.MoveDirection
	if direction.Magnitude <= 0 then
		return
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = {character}
	params.FilterType = Enum.RaycastFilterType.Exclude
	local result = Workspace:Raycast(rootPart.Position, direction * 4, params)
	if result and result.Instance and result.Instance.CanCollide then
		local wall = result.Instance
		local alongX = math.abs(direction:Dot(wall.CFrame.RightVector)) > math.abs(direction:Dot(wall.CFrame.LookVector))
		local thickness = alongX and wall.Size.X or wall.Size.Z
		rootPart.CFrame = rootPart.CFrame + direction * (thickness + 3)
	else
		rootPart.CFrame = rootPart.CFrame + direction * 0.2
	end
end

local function disconnect()
	if connection then
		connection:Disconnect()
		connection = nil
	end
end

local function connect()
	disconnect()
	if methodOption.Value == "TP" then
		connection = RunService.Heartbeat:Connect(tpMode)
	else
		connection = RunService.Stepped:Connect(stepMode)
	end
end

local phase = tab:CreateModule({
	Name = "Phase",
	Description = "Walk through walls",
	Callback = function(enabled)
		isEnabled = enabled
		disconnect()
		if not enabled then
			resetState()
			return
		end
		connect()
	end,
})

phase:AddHeader({
	Name = "Movement"
})

methodOption = phase:AddDropdown({
	Name = "Phase Method",
	Description = "Stepped disables collision on your character, TP pushes you through walls in your move direction",
	Options = {"Stepped", "TP"},
	Default = "Stepped",
	Callback = function(value)
		phase:SetSuffix(value)
		resetState()
		if isEnabled then
			connect()
		end
	end,
})
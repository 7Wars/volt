local core, tab = ...
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local connection
local speed
local methodOption
local cframeOption
local walkSpeedOption
local velocityOption
local bunnyHeader
local bunnySpeedOption
local bunnyHeightOption

local function getCharacterParts()
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	return humanoid, rootPart
end

local function resetWalkSpeed()
	local humanoid = getCharacterParts()
	if humanoid then
		humanoid.WalkSpeed = 16
	end
end

local function updateVisibility()
	if not methodOption then
		return
	end
	local method = methodOption.Value
	if cframeOption then
		cframeOption:SetVisible(method == "CFrame")
	end
	if walkSpeedOption then
		walkSpeedOption:SetVisible(method == "WalkSpeed")
	end
	if velocityOption then
		velocityOption:SetVisible(method == "Velocity")
	end
	if bunnyHeader then
		bunnyHeader:SetVisible(method == "BunnyHop")
	end
	if bunnySpeedOption then
		bunnySpeedOption:SetVisible(method == "BunnyHop")
	end
	if bunnyHeightOption then
		bunnyHeightOption:SetVisible(method == "BunnyHop")
	end
end

local function setHorizontalVelocity(rootPart, direction, amount)
	local current = rootPart.AssemblyLinearVelocity
	rootPart.AssemblyLinearVelocity = Vector3.new(direction.X * amount, current.Y, direction.Z * amount)
end

local function step(deltaTime)
	local humanoid, rootPart = getCharacterParts()
	if not (humanoid and rootPart) or humanoid.Health <= 0 then
		return
	end
	local method = methodOption.Value
	local direction = humanoid.MoveDirection
	if method == "WalkSpeed" then
		humanoid.WalkSpeed = walkSpeedOption.Value
		return
	end
	if direction.Magnitude <= 0 then
		return
	end
	if method == "CFrame" then
		rootPart.CFrame = rootPart.CFrame + direction * (cframeOption.Value * deltaTime)
	elseif method == "Velocity" then
		setHorizontalVelocity(rootPart, direction, velocityOption.Value)
	elseif method == "BunnyHop" then
		setHorizontalVelocity(rootPart, direction, bunnySpeedOption.Value)
		if humanoid.FloorMaterial ~= Enum.Material.Air then
			local current = rootPart.AssemblyLinearVelocity
			rootPart.AssemblyLinearVelocity = Vector3.new(current.X, bunnyHeightOption.Value, current.Z)
		end
	end
end

speed = tab:CreateModule({
	Name = "Speed",
	Description = "Move faster than normal",
	Suffix = "CFrame",
	Callback = function(enabled)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if enabled then
			connection = RunService.Heartbeat:Connect(step)
		else
			resetWalkSpeed()
		end
	end,
})

speed:AddHeader({
	Name = "Movement"
})

methodOption = speed:AddDropdown({
	Name = "Speed Method",
	Description = "CFrame moves you directly, WalkSpeed changes your humanoid speed, Velocity pushes you, BunnyHop keeps you jumping at speed",
	Options = {"CFrame", "WalkSpeed", "Velocity", "BunnyHop"},
	Default = "CFrame",
	Callback = function(value)
		speed:SetSuffix(value)
		if value ~= "WalkSpeed" then
			resetWalkSpeed()
		end
		updateVisibility()
	end,
})

cframeOption = speed:AddSlider({
	Name = "CFrame Speed",
	Description = "Studs per second added while moving",
	Min = 16,
	Max = 100,
	ExceedMax = true,
	Default = 16,
})

walkSpeedOption = speed:AddSlider({
	Name = "WalkSpeed",
	Description = "Value set on your humanoid's WalkSpeed",
	Min = 16,
	Max = 100,
	ExceedMax = true,
	Default = 16,
})

velocityOption = speed:AddSlider({
	Name = "Velocity Speed",
	Description = "Horizontal velocity while moving",
	Min = 16,
	Max = 100,
	ExceedMax = true,
	Default = 16,
})

bunnyHeader = speed:AddHeader({
	Name = "BunnyHop"
})

bunnySpeedOption = speed:AddSlider({
	Name = "BunnyHop Speed",
	Description = "Horizontal velocity while hopping",
	Min = 16,
	Max = 100,
	ExceedMax = true,
	Default = 16,
})

bunnyHeightOption = speed:AddSlider({
	Name = "BunnyHop Height",
	Description = "Upward velocity applied on each hop",
	Min = 1,
	Max = 200,
	ExceedMax = true,
	Default = 50,
})

updateVisibility()
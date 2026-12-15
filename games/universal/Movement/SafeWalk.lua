local core, tab = ...
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local controlModule
local originalMove

local rayParams = RaycastParams.new()
rayParams.RespectCanCollide = true
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function getControlModule()
	if controlModule then
		return controlModule
	end
	local playerScripts = Players.LocalPlayer:FindFirstChild("PlayerScripts")
	local playerModule = playerScripts and playerScripts:FindFirstChild("PlayerModule")
	if not playerModule then
		return nil
	end
	local success, result = pcall(function()
		return require(playerModule).controls
	end)
	if success and result then
		controlModule = result
		return controlModule
	end
	return nil
end

local function adjustMovement(moveVector)
	local character = Players.LocalPlayer.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (rootPart and humanoid) or humanoid.Health <= 0 then
		return moveVector
	end

	rayParams.FilterDescendantsInstances = {character, Workspace.CurrentCamera}
	local targetPosition = rootPart.Position + moveVector
	local ground = Workspace:Raycast(targetPosition, Vector3.new(0, -15, 0), rayParams)
	if ground then
		return moveVector
	end

	local hipHeight = humanoid.HipHeight
	if humanoid.RigType == Enum.HumanoidRigType.R6 or hipHeight <= 0 then
		hipHeight = 2
	end
	local below = Workspace:Blockcast(rootPart.CFrame, Vector3.new(3, 1, 3), Vector3.new(0, -(hipHeight + 1), 0), rayParams)
	if below and below.Instance then
		local closestPoint = below.Instance:GetClosestPointOnSurface(targetPosition)
		return (closestPoint - rootPart.Position) * Vector3.new(1, 0, 1)
	end
	return moveVector
end

local function unhook()
	local controls = getControlModule()
	if controls and originalMove then
		controls.moveFunction = originalMove
	end
	originalMove = nil
end

tab:CreateModule({
	Name = "SafeWalk",
	Description = "Stops you from walking off ledges",
	Callback = function(enabled)
		if not enabled then
			unhook()
			return
		end
		local controls = getControlModule()
		if not controls or originalMove or not controls.moveFunction then
			return
		end
		local original = controls.moveFunction
		originalMove = original
		controls.moveFunction = function(self, moveVector, relativeToCamera)
			return original(self, adjustMovement(moveVector), relativeToCamera)
		end
	end,
})
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

local Entity = {}

function Entity.isAlive(character)
	if not character then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

function Entity.isDead(character)
	return not Entity.isAlive(character)
end

function Entity.getAlivePlayers(includeTeammates)
	local aliveList = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer then
			if not includeTeammates and player.Team == LocalPlayer.Team and LocalPlayer.Team ~= nil then
				continue
			end
			if player.Character and Entity.isAlive(player.Character) then
				table.insert(aliveList, player)
			end
		end
	end
	return aliveList
end

function Entity.getTargetPart(character, partName)
	if not character then
		return nil
	end
	return character:FindFirstChild(partName or "HumanoidRootPart")
		or character:FindFirstChild("HumanoidRootPart")
		or character:FindFirstChild("Head")
end

function Entity.getClosestPlayer(maxDistance, includeTeammates)
	maxDistance = maxDistance or math.huge
	local closestPlayer, closestDistance = nil, maxDistance
	local myCharacter = LocalPlayer.Character
	if not (myCharacter and myCharacter:FindFirstChild("HumanoidRootPart")) then
		return nil
	end
	local myRoot = myCharacter.HumanoidRootPart
	for _, player in ipairs(Entity.getAlivePlayers(includeTeammates)) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local distance = (root.Position - myRoot.Position).Magnitude
			if distance < closestDistance then
				closestDistance, closestPlayer = distance, player
			end
		end
	end
	return closestPlayer, closestDistance
end

local function getClosestByDirection(maxDistance, includeTeammates, directionCondition)
	maxDistance = maxDistance or math.huge
	local closestPlayer, closestDistance = nil, maxDistance
	local myCharacter = LocalPlayer.Character
	if not (myCharacter and myCharacter:FindFirstChild("HumanoidRootPart")) then
		return nil
	end
	local myRoot = myCharacter.HumanoidRootPart
	for _, player in ipairs(Entity.getAlivePlayers(includeTeammates)) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local relativePosition = myRoot.CFrame:ToObjectSpace(root.CFrame).Position
			if directionCondition(relativePosition) then
				local distance = (root.Position - myRoot.Position).Magnitude
				if distance < closestDistance then
					closestDistance, closestPlayer = distance, player
				end
			end
		end
	end
	return closestPlayer, closestDistance
end

function Entity.getClosestFrontPlayer(maxDistance, includeTeammates)
	return getClosestByDirection(maxDistance, includeTeammates, function(relPosition)
		return relPosition.Z < 0 and math.abs(relPosition.Z) > math.abs(relPosition.X)
	end)
end

function Entity.getClosestPlayerToCursor(maxDistance, includeTeammates, partName)
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end
	maxDistance = maxDistance or math.huge
	local closestPlayer, closestDistance = nil, maxDistance
	local mousePosition = UserInputService:GetMouseLocation()
	for _, player in ipairs(Entity.getAlivePlayers(includeTeammates)) do
		if player.Character then
			local part = player.Character:FindFirstChild(partName or "HumanoidRootPart")
				or player.Character:FindFirstChild("HumanoidRootPart")
				or player.Character:FindFirstChild("Head")
			if part then
				local screenPosition, onScreen = camera:WorldToViewportPoint(part.Position)
				if onScreen then
					local distance = (Vector2.new(screenPosition.X, screenPosition.Y) - mousePosition).Magnitude
					if distance < closestDistance then
						closestDistance, closestPlayer = distance, player
					end
				end
			end
		end
	end
	return closestPlayer, closestDistance
end

return Entity

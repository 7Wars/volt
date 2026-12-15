local core, tab = ...

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

local references = {}
local connection
local elapsed = 0
local tracers

local function isCustomTeammate(player)
	if not player or player == LocalPlayer then
		return false
	end

	local ownValue = LocalPlayer:FindFirstChild("TeamValue")
	local theirValue = player:FindFirstChild("TeamValue")
	if ownValue and theirValue and ownValue.Value == theirValue.Value then
		return true
	end

	local ownStats = LocalPlayer:FindFirstChild("Leaderstats")
	local theirStats = player:FindFirstChild("Leaderstats")
	local ownTeam = ownStats and ownStats:FindFirstChild("Team")
	local theirTeam = theirStats and theirStats:FindFirstChild("Team")
	if ownTeam and theirTeam and ownTeam.Value == theirTeam.Value then
		return true
	end

	return LocalPlayer.TeamColor == player.TeamColor and LocalPlayer.TeamColor ~= BrickColor.new("White")
end

local function removeTracer(character)
	local line = references[character]
	if not line then return end

	references[character] = nil
	pcall(function()
		line.Visible = false
		line:Remove()
	end)
end

local function clearAll()
	for character in references do
		removeTracer(character)
	end
end

local function createTracer()
	local line = Drawing.new("Line")
	line.Thickness = 1
	line.Visible = false
	return line
end

local function updateEntities()
	local seen = {}
	local teamCheck = tracers.Options["Team Check"]:Get()

	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		if player ~= LocalPlayer and character and character:FindFirstChild("HumanoidRootPart") then
			if not teamCheck or not isCustomTeammate(player) then
				seen[character] = true
				if not references[character] then
					references[character] = createTracer()
				end
			end
		end
	end

	for character in references do
		if not seen[character] then
			removeTracer(character)
		end
	end
end

local function render()
	local camera = workspace.CurrentCamera
	if not camera then return end

	local character = LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local screenSize = camera.ViewportSize
	local startMode = tracers.Options["Start Position"]:Get()
	local startVector

	if startMode == "Mouse" then
		startVector = UserInputService:GetMouseLocation()
	else
		startVector = Vector2.new(screenSize.X / 2, startMode == "Middle" and screenSize.Y / 2 or screenSize.Y)
	end

	local endName = tracers.Options["End Position"]:Get() == "Torso" and "HumanoidRootPart" or "Head"
	local transparency = 1 - tracers.Options["Transparency"]:Get()
	local colorByDistance = tracers.Options["Color by Distance"]:Get()
	local behind = tracers.Options["Behind"]:Get()
	local playerColor = tracers.Options["Player Color"]:Get()

	for targetCharacter, line in references do
		local part = targetCharacter:FindFirstChild(endName)
		if not part then
			line.Visible = false
			continue
		end

		local position, visible = camera:WorldToViewportPoint(part.Position)
		if not visible and behind then
			local localPosition = camera.CFrame:PointToObjectSpace(part.Position)
			local rotation = CFrame.Angles(0, 0, math.atan2(localPosition.Y, localPosition.X) + math.pi)
			localPosition = rotation:VectorToWorldSpace(CFrame.Angles(0, math.rad(89.9), 0):VectorToWorldSpace(Vector3.new(0, 0, -1)))
			position = camera:WorldToViewportPoint(camera.CFrame:PointToWorldSpace(localPosition))
			visible = true
		end

		line.Visible = visible
		line.From = startVector
		line.To = Vector2.new(position.X, position.Y)
		line.Transparency = transparency

		if colorByDistance and root then
			local distance = (root.Position - part.Position).Magnitude
			line.Color = Color3.fromHSV(math.min((distance / 128) / 2.8, 0.4), 0.89, 0.75)
		else
			line.Color = playerColor
		end
	end
end

tracers = tab:CreateModule({
	Name = "Tracers",
	Description = "Renders tracers on players",
	Suffix = "Middle",
	Default = false,
	Callback = function(enabled)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		clearAll()

		if not enabled then return end

		if type(Drawing) ~= "table" then
			core:Notify("Tracers", "Drawing library not supported", "Warning")
			return
		end

		elapsed = 0
		connection = RunService.RenderStepped:Connect(function(deltaTime)
			elapsed = elapsed + deltaTime
			if elapsed >= 0.1 then
				elapsed = 0
				updateEntities()
			end
			render()
		end)
	end,
})

tracers:AddDropdown({
	Name = "Start Position",
	Description = "Where the tracers start",
	Options = { "Middle", "Bottom", "Mouse" },
	Default = "Middle",
	Callback = function(value)
		tracers:SetSuffix(value)
	end,
})

tracers:AddDropdown({
	Name = "End Position",
	Description = "Which body part the tracers point to",
	Options = { "Head", "Torso" },
	Default = "Head",
})

tracers:AddToggle({
	Name = "Team Check",
	Description = "Ignore teammates, including custom team systems",
	Default = false,
})

tracers:AddToggle({
	Name = "Behind",
	Description = "Shows tracers for players behind you on the edge of the screen",
	Default = true,
})

tracers:AddColorPicker({
	Name = "Player Color",
	Description = "Color of the tracers",
	Default = Color3.fromRGB(255, 60, 60),
})

tracers:AddToggle({
	Name = "Color by Distance",
	Description = "Green when far, red when close. Replaces Player Color",
	Default = false,
})

tracers:AddSlider({
	Name = "Transparency",
	Description = "Tracer transparency",
	Min = 0,
	Max = 1,
	Default = 0,
	Step = 0.05,
})
local core, tab = ...

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer

local ArrowPath = "Volt/assets/icons/arrowmodule.png"

local arrowAsset

local function customAsset(path)
	local source = core.Source
	if source and source.Asset then
		return source.Asset(path)
	end
	if type(getcustomasset) == "function" and type(isfile) == "function" and isfile(path) then
		local success, asset = pcall(getcustomasset, path)
		if success and asset and asset ~= "" then
			return asset
		end
	end
	return nil
end

local references = {}
local connection
local elapsed = 0
local arrows
local screenGui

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

local function getScreenGui()
	if screenGui and screenGui.Parent then
		return screenGui
	end

	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "VoltArrows"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.DisplayOrder = 10
	screenGui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
	return screenGui
end

local function removeArrow(character)
	local arrow = references[character]
	if not arrow then return end

	references[character] = nil
	arrow:Destroy()
end

local function clearAll()
	for character in references do
		removeArrow(character)
	end
end

local function createArrow()
	local arrow = Instance.new("ImageLabel")
	arrow.Size = UDim2.fromOffset(256, 256)
	arrow.Position = UDim2.fromScale(0.5, 0.5)
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.BackgroundTransparency = 1
	arrow.BorderSizePixel = 0
	arrow.Visible = false
	arrow.Image = arrowAsset
	arrow.ImageColor3 = arrows.Options["Player Color"]:Get()
	arrow.Parent = getScreenGui()
	return arrow
end

local function updateEntities()
	local seen = {}
	local teamCheck = arrows.Options["Team Check"]:Get()
	local color = arrows.Options["Player Color"]:Get()

	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		if player ~= LocalPlayer and character and character:FindFirstChild("HumanoidRootPart") then
			if not teamCheck or not isCustomTeammate(player) then
				seen[character] = true
				if not references[character] then
					references[character] = createArrow()
				end
				references[character].ImageColor3 = color
			end
		end
	end

	for character in references do
		if not seen[character] then
			removeArrow(character)
		end
	end
end

local function render()
	local camera = workspace.CurrentCamera
	if not camera then return end

	local character = LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local distanceCheck = arrows.Options["Distance Check"]:Get()
	local maximum = arrows.Options["Player Distance"]:Get()
	local flatLook = camera.CFrame.LookVector * Vector3.new(1, 0, 1)

	if flatLook.Magnitude < 0.001 then return end

	local origin = CFrame.lookAlong(camera.CFrame.Position, flatLook)

	for targetCharacter, arrow in references do
		local targetRoot = targetCharacter:FindFirstChild("HumanoidRootPart")
		if not targetRoot then
			arrow.Visible = false
			continue
		end

		if distanceCheck then
			local distance = root and (root.Position - targetRoot.Position).Magnitude or math.huge
			if distance > maximum then
				arrow.Visible = false
				continue
			end
		end

		local _, onScreen = camera:WorldToScreenPoint(targetRoot.Position)
		arrow.Visible = not onScreen
		if onScreen then continue end

		local direction = origin:PointToObjectSpace(targetRoot.Position)
		arrow.Rotation = math.deg(math.atan2(direction.Z, direction.X))
	end
end

arrows = tab:CreateModule({
	Name = "Arrows",
	Description = "Draws arrows on screen when players are out of your field of view",
	Default = false,
	Callback = function(enabled)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		clearAll()

		if not enabled then return end

		arrowAsset = customAsset(ArrowPath)
		if not arrowAsset then
			core:Notify("Arrows", "Missing " .. ArrowPath, "Warning")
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

arrows:AddColorPicker({
	Name = "Player Color",
	Description = "Color of the arrows",
	Default = Color3.fromRGB(255, 60, 60),
})

arrows:AddToggle({
	Name = "Team Check",
	Description = "Ignore teammates, including custom team systems",
	Default = false,
})

arrows:AddToggle({
	Name = "Distance Check",
	Description = "Only show arrows for players closer than Player Distance",
	Default = false,
	Callback = function(value)
		arrows.Options["Player Distance"]:SetVisible(value)
	end,
})

arrows:AddSlider({
	Name = "Player Distance",
	Description = "Maximum distance of players that get an arrow",
	Min = 1,
	Max = 256,
	Default = 64,
	Step = 1,
	Suffix = " studs",
})

arrows.Options["Player Distance"]:SetVisible(false)
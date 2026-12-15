local core, tab = ...

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Teams = game:GetService("Teams")
local VirtualInputManager = game:GetService("VirtualInputManager")

local targeting = core.Targeting
local volt = core.Volt
local LocalPlayer = Players.LocalPlayer

local priorities = {
	Cursor = "Cursor",
	Character = "Distance",
	InFront = "Angle",
}

local connection, circle
local silentaim
local aimModeOption

local function removeCircle()
	if circle then
		circle:Remove()
		circle = nil
	end
end

local function isHeld()
	local mode = silentaim.Options["Aim Key"]:Get()
	if mode == "Always" then
		return true
	end
	if mode == "Left Click" then
		return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
	end
	if mode == "Keybind" then
		local key = silentaim.Options["Key"]:Get()
		return key ~= nil and UserInputService:IsKeyDown(key)
	end
	return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
end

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

local function checkTeams()
	if #Teams:GetTeams() > 0 and LocalPlayer.Team then
		return
	end

	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer then
			local custom = player:FindFirstChild("TeamValue") or player:FindFirstChild("Leaderstats")
			local colored = player.TeamColor ~= LocalPlayer.TeamColor and player.TeamColor ~= BrickColor.new("White")
			if custom or colored then
				return
			end
		end
	end
	core:Notify("SilentAim", "Teams not found.", "Warning")
end

local function getPart(character)
	local name = silentaim.Options["Target Hitbox"]:Get() == "Torso" and "UpperTorso" or "Head"
	local part = character:FindFirstChild(name)
	if not part and name == "UpperTorso" then
		part = character:FindFirstChild("Torso")
	end
	return part or character:FindFirstChild("HumanoidRootPart")
end

local function inFov(camera, position, radius)
	local point, onScreen = camera:WorldToViewportPoint(position)
	if not onScreen then
		return false
	end
	local mouse = UserInputService:GetMouseLocation()
	return (Vector2.new(point.X, point.Y) - mouse).Magnitude <= radius
end

local function buildQuery(method, teamCheck)
	local sync = core.TargetSync
	local query = {}
	if sync then
		for key, value in pairs(sync.Query) do
			query[key] = value
		end
	end
	query.Range = 0
	if sync and silentaim.Options["Target Range"]:Get() then
		query.Range = sync.Reach() or 0
	end
	query.Limit = 8
	query.Priority = priorities[method]
	query.TeamCheck = teamCheck
	return query
end

local function getTarget(camera)
	local method = silentaim.Options["Detect Method"]:Get()
	local teamCheck = silentaim.Options["Team Check"]:Get()
	local radius = silentaim.Options["FOV Size"]:Get()
	local list = targeting.List(buildQuery(method, teamCheck))

	for _, info in ipairs(list) do
		if not teamCheck or not isCustomTeammate(info.Player) then
			local part = getPart(info.Character)
			if part and (method ~= "Cursor" or inFov(camera, part.Position, radius)) then
				return part
			end
		end
	end
	return nil
end

local function moveCursor(camera, part)
	local point, onScreen = camera:WorldToScreenPoint(part.Position)
	if not onScreen then
		return
	end
	local mouse = UserInputService:GetMouseLocation()
	local delta = Vector2.new(point.X, point.Y) - mouse
	local smoothness = math.max(silentaim.Options["Smoothness"]:Get(), 1)
	local move = delta / smoothness
	if move.Magnitude < 0.5 then
		return
	end

	if type(mousemoverel) == "function" then
		pcall(mousemoverel, move.X, move.Y)
	else
		pcall(function()
			VirtualInputManager:SendMouseMoveEvent(mouse.X + move.X, mouse.Y + move.Y, game)
		end)
	end
end

local function moveCharacter(part)
	local character = LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local target = Vector3.new(part.Position.X, root.Position.Y, part.Position.Z)
	local direction = target - root.Position
	if direction.Magnitude < 0.01 then
		return
	end
	local goal = CFrame.lookAt(root.Position, target)
	local smoothness = math.max(silentaim.Options["Smoothness"]:Get(), 1)
	root.CFrame = root.CFrame:Lerp(goal, 1 / smoothness)
end

silentaim = tab:CreateModule({
	Name = "SilentAim",
	Description = "Aims at the selected target while your aim key is held. Paused while the menu is open",
	Suffix = "Cursor",
	Callback = function(enabled)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		removeCircle()
		if not enabled then
			return
		end

		if type(Drawing) == "table" then
			circle = Drawing.new("Circle")
			circle.Thickness = 1
			circle.Transparency = 0.7
			circle.Filled = false
			circle.NumSides = 64
			circle.Visible = false
		end

		connection = RunService.RenderStepped:Connect(function()
			local camera = workspace.CurrentCamera
			if circle then
				circle.Position = UserInputService:GetMouseLocation()
				circle.Radius = silentaim.Options["FOV Size"]:Get()
				if silentaim.Options["Theme Color"]:Get() then
					circle.Color = volt.Accent
				else
					circle.Color = silentaim.Options["FOV Color"]:Get()
				end
				circle.Visible = silentaim.Options["Draw FOV"]:Get()
			end

			if not camera or volt.Visible or not isHeld() then
				return
			end
			local part = getTarget(camera)
			if not part then
				return
			end

			local mode = aimModeOption:Get()
			if mode == "Camera + Cursor" then
				moveCursor(camera, part)
				local goal = CFrame.lookAt(camera.CFrame.Position, part.Position)
				camera.CFrame = camera.CFrame:Lerp(goal, 1 / math.max(silentaim.Options["Smoothness"]:Get(), 1))
			elseif mode == "Character" then
				moveCharacter(part)
			end
		end)
	end,
})

local function applyKey()
	silentaim.Options["Key"]:SetVisible(silentaim.Options["Aim Key"]:Get() == "Keybind")
end

local function applyColor()
	silentaim.Options["FOV Color"]:SetVisible(not silentaim.Options["Theme Color"]:Get())
end

silentaim:AddDropdown({
	Name = "Aim Key",
	Description = "What you hold to aim. Keybind lets you pick any keyboard key",
	Options = {"Left Click", "Right Click", "Keybind", "Always"},
	Default = "Left Click",
	Callback = applyKey,
})

silentaim:AddKeybind({
	Name = "Key",
	Description = "Hold this key to aim",
	Default = Enum.KeyCode.Q,
})

silentaim:AddDropdown({
	Name = "Detect Method",
	Description = "Cursor: closest to your cursor inside the FOV. Character: closest to you. InFront: closest to where you look",
	Options = {"Cursor", "Character", "InFront"},
	Default = "Cursor",
	Callback = function(value)
		silentaim:SetSuffix(value)
	end,
})

aimModeOption = silentaim:AddDropdown({
	Name = "Aim Mode",
	Description = "Camera + Cursor aims with both your view and mouse. Character turns your character toward the target.",
	Options = {"Camera + Cursor", "Character"},
	Default = "Camera + Cursor",
})

silentaim:AddDropdown({
	Name = "Target Hitbox",
	Description = "Which body part to aim at",
	Options = {"Head", "Torso"},
	Default = "Head",
})

silentaim:AddSlider({
	Name = "Smoothness",
	Description = "Higher is slower and looks more natural. 1 snaps instantly",
	Min = 1,
	Max = 10,
	Default = 1,
	Step = 1,
})

silentaim:AddToggle({
	Name = "Target Range",
	Description = "Only aim at players inside the Targets module reach. Also follows its wall check and filters",
	Default = true,
})

silentaim:AddToggle({
	Name = "Team Check",
	Description = "Ignore teammates, including custom team systems",
	Default = false,
	Callback = function(value)
		if value then
			checkTeams()
		end
	end,
})

silentaim:AddToggle({
	Name = "Draw FOV",
	Description = "Show the FOV circle around your cursor",
	Default = false,
})

silentaim:AddSlider({
	Name = "FOV Size",
	Description = "Radius of the circle in pixels. Only targets inside it are used by the Cursor method",
	Min = 1,
	Max = 800,
	Default = 180,
	Step = 1,
	Suffix = " px",
})

silentaim:AddToggle({
	Name = "Theme Color",
	Description = "Color the FOV circle with the menu theme. Turn off to pick your own color",
	Default = true,
	Callback = applyColor,
})

silentaim:AddColorPicker({
	Name = "FOV Color",
	Default = Color3.fromRGB(0, 170, 255),
})

applyKey()
applyColor()
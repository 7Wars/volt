local core = ...

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Volt = core.Volt
local targeting = core.Targeting
local Hud = Volt.Hud
local LocalPlayer = Players.LocalPlayer

local column = core.Settings and core.Settings[3]
assert(column, "Targets needs the Settings tab")

local config = {
	Modes = {Box = true},
	ColorMode = "Theme",
	StatusColors = true,
	Color = Color3.fromRGB(255, 70, 90),
	Circle = false,
	RangeMode = "Auto",
	Manual = 8,
	CircleTheme = true,
	CircleColor = Color3.fromRGB(255, 255, 255),
	CircleReacts = true,
	Fill = 0.88,
}

local query = {
	Range = 8,
	Priority = "Distance",
	TeamCheck = true,
	IgnoreFriends = false,
	IgnoreForceField = false,
	WallCheck = false,
	Fov = 0,
	Sticky = 0.1,
	HealthWeight = 0.5,
	Limit = 1,
}

local function guiParent()
	local ok, interface = pcall(function()
		return (gethui and gethui()) or game:GetService("CoreGui")
	end)
	if ok and interface then
		return interface
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local folder = Instance.new("Folder")
folder.Name = "VoltTargets"
folder.Parent = guiParent()

local pool = {}
local ring, fill
local shownReach = 8
local glow = 0
local connection
local targets
local hooks = {}

local function accent(theme, custom)
	return theme and Volt.Accent or custom
end

local ReachOptions = {"Distance", "Range", "Reach"}

local function isCombatModule(module)
	local tab = module.Tab
	return tab ~= nil and tab.Name == "Combat"
end

local function combatReach()
	local fallback
	for _, module in ipairs(Volt.ModuleList) do
		if isCombatModule(module) then
			local option
			for _, name in ipairs(ReachOptions) do
				option = module.Options[name]
				if option then
					break
				end
			end
			local value = option and tonumber(option:Get())
			if value then
				if module.Enabled then
					return value
				end
				fallback = fallback or value
			end
		end
	end
	return fallback
end

local function toolReach()
	local character = LocalPlayer.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if not tool then
		return nil
	end
	for _, name in ipairs({"Range", "Reach", "AttackRange", "Distance"}) do
		local attribute = tool:GetAttribute(name)
		if type(attribute) == "number" then
			return attribute
		end
		local child = tool:FindFirstChild(name)
		if child and (child:IsA("NumberValue") or child:IsA("IntValue")) then
			return child.Value
		end
	end
	local handle = tool:FindFirstChild("Handle")
	if handle and handle:IsA("BasePart") then
		return 2 + math.max(handle.Size.X, handle.Size.Y, handle.Size.Z) + 3
	end
	return nil
end

local function currentReach()
	if config.RangeMode == "Manual" then
		return config.Manual
	end
	return core.AutoRange or combatReach() or toolReach() or config.Manual
end

local function pick()
	query.Range = currentReach()
	local info = targeting.Get(query)
	targeting.Current = info
	core.HudTarget = info
	return info
end

core.TargetSync = {
	Query = query,
	Reach = currentReach,
	Pick = function()
		return targeting.Current
	end,
}

local function newEntry()
	local entry = {}
	entry.box = Instance.new("BoxHandleAdornment")
	entry.box.AlwaysOnTop = true
	entry.box.ZIndex = 1
	entry.box.Transparency = 0.65
	entry.box.Visible = false
	entry.box.Parent = folder

	entry.disc = Instance.new("CylinderHandleAdornment")
	entry.disc.AlwaysOnTop = true
	entry.disc.ZIndex = 1
	entry.disc.Height = 0.08
	entry.disc.Radius = 2.4
	entry.disc.InnerRadius = 1.9
	entry.disc.Transparency = 0.25
	entry.disc.CFrame = CFrame.new(0, -3, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	entry.disc.Visible = false
	entry.disc.Parent = folder

	entry.hl = Instance.new("Highlight")
	entry.hl.FillTransparency = 0.7
	entry.hl.OutlineTransparency = 0
	entry.hl.Enabled = false
	entry.hl.Parent = folder

	entry.line = Instance.new("Frame")
	entry.line.AnchorPoint = Vector2.new(0.5, 0.5)
	entry.line.BorderSizePixel = 0
	entry.line.Visible = false
	entry.line.Parent = Hud
	return entry
end

local function destroyEntry(entry)
	entry.box:Destroy()
	entry.disc:Destroy()
	entry.hl:Destroy()
	entry.line:Destroy()
end

local function makeCircle()
	ring = Instance.new("CylinderHandleAdornment")
	ring.AlwaysOnTop = true
	ring.ZIndex = 1
	ring.Height = 0.06
	ring.Transparency = 0.1
	ring.CFrame = CFrame.new(0, -3, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	ring.Parent = folder
	fill = Instance.new("CylinderHandleAdornment")
	fill.AlwaysOnTop = true
	fill.ZIndex = 0
	fill.Height = 0.02
	fill.CFrame = CFrame.new(0, -3, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	fill.Parent = folder
end

local FriendColor, StaffColor = Color3.fromRGB(80, 220, 130), Color3.fromRGB(255, 64, 64)
local friendCache = {}

local function robloxFriend(player)
	local isFriend = friendCache[player.UserId]
	if isFriend ~= nil then
		return isFriend
	end
	friendCache[player.UserId] = false
	task.spawn(function()
		local ok, result = pcall(LocalPlayer.IsFriendsWith, LocalPlayer, player.UserId)
		friendCache[player.UserId] = ok and result == true
	end)
	return false
end

local function statusColor(info)
	local player = info and info.Player
	if not (config.StatusColors and player and not info.IsNPC) then
		return nil
	end
	local isStaff = core.IsStaff
	if isStaff then
		local ok, result = pcall(isStaff, player)
		if ok and result then
			return StaffColor
		end
	end
	local ok, result = pcall(function()
		return Volt.Friends:IsFriend(player)
	end)
	if (ok and result) or robloxFriend(player) then
		return FriendColor
	end
	return nil
end

local function highlightColor(info)
	local status = statusColor(info)
	if status then
		return status
	end
	if config.ColorMode == "Custom" then
		return config.Color
	end
	if config.ColorMode == "Team" and info and info.Player and info.Player.Team then
		return info.Player.TeamColor.Color
	end
	return Volt.Accent
end

local function updateCircle(deltaTime, info)
	local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if not (config.Circle and root) then
		if ring then
			ring.Visible = false
		end
		if fill then
			fill.Visible = false
		end
		return
	end
	if not ring then
		makeCircle()
	end

	shownReach = shownReach + (query.Range - shownReach) * (1 - math.exp(-deltaTime * 14))
	local goal = (config.CircleReacts and info) and 1 or 0
	glow = glow + (goal - glow) * (1 - math.exp(-deltaTime * 12))

	local radius = math.max(shownReach, 0.5)
	local base = accent(config.CircleTheme, config.CircleColor)
	local color = base:Lerp(highlightColor(info or targeting.Current), glow)
	local edge = 0.2 + 0.18 * glow

	ring.Adornee = root
	ring.Radius = radius
	ring.InnerRadius = math.max(radius - edge, 0)
	ring.Color3 = color
	ring.Transparency = 0.1 - 0.1 * glow
	ring.Visible = true

	fill.Adornee = root
	fill.Radius = radius
	fill.Color3 = color
	fill.Transparency = math.clamp(config.Fill - 0.12 * glow, 0, 1)
	fill.Visible = config.Fill < 1
end

local function updateHighlights(info)
	local anyMode = false
	for _ in pairs(config.Modes) do
		anyMode = true
		break
	end

	local used = {}
	if info and anyMode then
		local camera = Workspace.CurrentCamera
		local color = highlightColor(info)
		local character = info.Character
		used[character] = true
		local entry = pool[character]
		if not entry then
			entry = newEntry()
			pool[character] = entry
		end

		if config.Modes.Box then
			entry.box.Adornee = info.Root
			entry.box.Size = character:GetExtentsSize()
			entry.box.Color3 = color
			entry.box.Visible = true
		else
			entry.box.Visible = false
		end

		if config.Modes.Circle then
			entry.disc.Adornee = info.Root
			entry.disc.Color3 = color
			entry.disc.Visible = true
		else
			entry.disc.Visible = false
		end

		if config.Modes.Chams then
			entry.hl.Adornee = character
			entry.hl.FillColor = color
			entry.hl.OutlineColor = color
			entry.hl.Enabled = true
		else
			entry.hl.Enabled = false
		end

		if config.Modes.Tracer and camera then
			local point, onScreen = camera:WorldToViewportPoint(info.Position)
			if onScreen then
				local from = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y)
				local screenPoint = Vector2.new(point.X, point.Y)
				local delta = screenPoint - from
				entry.line.Size = UDim2.fromOffset(delta.Magnitude, 1.5)
				entry.line.Position = UDim2.fromOffset((from.X + screenPoint.X) / 2, (from.Y + screenPoint.Y) / 2)
				entry.line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
				entry.line.BackgroundColor3 = color
				entry.line.Visible = true
			else
				entry.line.Visible = false
			end
		else
			entry.line.Visible = false
		end
	end

	for character, entry in pairs(pool) do
		if not used[character] or not character.Parent then
			destroyEntry(entry)
			pool[character] = nil
		end
	end
end

local function clearAll()
	for character, entry in pairs(pool) do
		destroyEntry(entry)
		pool[character] = nil
	end
	if ring then
		ring:Destroy()
		ring = nil
	end
	if fill then
		fill:Destroy()
		fill = nil
	end
	glow = 0
end

local function stop()
	if connection then
		connection:Disconnect()
	end
	connection = nil
	clearAll()
	targeting.Current = nil
	core.HudTarget = nil
end

local function start()
	stop()
	shownReach = currentReach()
	connection = RunService.RenderStepped:Connect(function(deltaTime)
		local info = pick()
		updateHighlights(info)
		updateCircle(deltaTime, info)
		if core.TargetsStep then
			core.TargetsStep(deltaTime, info)
		end
	end)
end

local filters = {
	Players = true,
	NPCs = false,
	IgnoreInvisible = false,
}

local function applyFilters()
	if targets and targets.Enabled then
		targeting.SetConfig({
			Players = filters.Players,
			NPCs = filters.NPCs,
			IgnoreInvisible = filters.IgnoreInvisible,
		})
	else
		targeting.SetConfig({
			Players = true,
			NPCs = false,
			IgnoreInvisible = false,
		})
	end
end

core.TargetsHooks = hooks

targets = column:CreateModule({
	Name = "Targets",
	Description = "One target for everything: range circle, highlight and TargetHUD all read the same reach and the same player",
	AlwaysOn = true,
	Callback = function(enabled)
		if enabled then
			start()
		else
			stop()
		end
		applyFilters()
		for _, callback in ipairs(hooks) do
			pcall(callback, enabled)
		end
	end,
})
core.TargetsModule = targets

local function setQuery(key)
	return function(value)
		query[key] = value
		targeting.Invalidate()
	end
end

targets:AddHeader({
	Name = "Targeting"
})
targets:AddToggle({
	Name = "Players",
	Description = "Target other players",
	Default = true,
	Callback = function(value)
		filters.Players = value
		applyFilters()
	end,
})
targets:AddToggle({
	Name = "NPCs",
	Description = "Target NPCs and mobs with a Humanoid",
	Default = false,
	Callback = function(value)
		filters.NPCs = value
		applyFilters()
	end,
})
targets:AddToggle({
	Name = "Team Check",
	Description = "Ignore players on your team",
	Default = true,
	Callback = setQuery("TeamCheck"),
})
targets:AddToggle({
	Name = "Ignore Friends",
	Description = "Ignore your Roblox friends",
	Default = false,
	Callback = setQuery("IgnoreFriends"),
})
targets:AddToggle({
	Name = "Ignore Forcefield",
	Description = "Ignore players with a forcefield",
	Default = false,
	Callback = setQuery("IgnoreForceField"),
})
targets:AddToggle({
	Name = "Ignore Invisible",
	Description = "Skip players whose body is fully transparent",
	Default = false,
	Callback = function(value)
		filters.IgnoreInvisible = value
		applyFilters()
	end,
})
targets:AddToggle({
	Name = "Wall Check",
	Description = "Ignore targets behind walls",
	Default = false,
	Callback = setQuery("WallCheck"),
})

local weight
targets:AddDropdown({
	Name = "Priority",
	Description = "How the target is picked when more than one is in reach",
	Options = targeting.Priorities,
	Default = "Distance",
	Callback = function(value)
		query.Priority = value
		if weight then
			weight:SetVisible(value == "Balanced")
		end
		targeting.Invalidate()
	end,
})
weight = targets:AddSlider({
	Name = "Health Weight",
	Description = "Balanced priority: how much health matters over distance",
	Min = 0,
	Max = 1,
	Default = 0.5,
	Decimals = 2,
	Callback = setQuery("HealthWeight"),
})
weight:SetVisible(false)
targets:AddSlider({
	Name = "FOV Limit",
	Description = "Only targets inside this angle from your camera, 0 is off",
	Min = 0,
	Max = 180,
	Default = 0,
	Callback = setQuery("Fov"),
})
targets:AddSlider({
	Name = "Sticky",
	Description = "Seconds to keep the current target before switching",
	Min = 0,
	Max = 0.5,
	Default = 0.1,
	Decimals = 2,
	Callback = setQuery("Sticky"),
})

targets:AddHeader({
	Name = "Range"
})
targets:AddSegment({
	Name = "Range Mode",
	Description = "Auto uses the fixed range of the game when it has one, otherwise the range of your enabled combat module, then your tool reach. Manual always uses the slider below",
	Options = {"Auto", "Manual"},
	Default = "Auto",
	Callback = function(value)
		config.RangeMode = value
		targeting.Invalidate()
	end,
})
targets:AddSlider({
	Name = "Manual Range",
	Description = "Reach in studs. Also the fallback when Auto finds nothing",
	Min = 2,
	Max = 60,
	ExceedMax = true,
	Default = 8,
	Decimals = 1,
	Callback = function(value)
		config.Manual = value
	end,
})

local circleOptions = {}
local circleColor
local function showCircleOptions(visible)
	for _, circleOption in ipairs(circleOptions) do
		circleOption:SetVisible(visible)
	end
	if circleColor then
		circleColor:SetVisible(visible and not config.CircleTheme)
	end
end
targets:AddToggle({
	Name = "Range Circle",
	Description = "Draws your reach on the ground. It lights up when a player is inside it",
	Default = false,
	Callback = function(value)
		config.Circle = value
		showCircleOptions(value)
	end,
})
circleOptions[#circleOptions + 1] = targets:AddToggle({
	Name = "Circle Reacts",
	Description = "Circle takes the highlight color while a target is in reach",
	Default = true,
	Callback = function(value)
		config.CircleReacts = value
	end,
})
circleOptions[#circleOptions + 1] = targets:AddSlider({
	Name = "Circle Fill",
	Min = 0,
	Max = 1,
	Default = 0.88,
	Decimals = 2,
	Callback = function(value)
		config.Fill = value
	end,
})
circleOptions[#circleOptions + 1] = targets:AddToggle({
	Name = "Circle Theme Color",
	Default = true,
	Callback = function(value)
		config.CircleTheme = value
		if circleColor then
			circleColor:SetVisible(config.Circle and not value)
		end
	end,
})
circleColor = targets:AddColorPicker({
	Name = "Circle Color",
	Default = config.CircleColor,
	Callback = function(color)
		config.CircleColor = color
	end,
})
showCircleOptions(false)

targets:AddHeader({
	Name = "Highlight"
})
targets:AddMultiDropdown({
	Name = "Highlight",
	Description = "Marks the player inside your reach: Box, Circle under feet, Chams outline, Tracer line",
	Options = {"Box", "Circle", "Chams", "Tracer"},
	Default = {"Box"},
	Callback = function(list)
		local set = {}
		for _, name in ipairs(list) do
			set[name] = true
		end
		config.Modes = set
	end,
})
local hlColor
targets:AddDropdown({
	Name = "Highlight Color Mode",
	Options = {"Theme", "Custom", "Team"},
	Default = "Theme",
	Description = "Theme uses the UI accent, Custom uses the picker, Team uses the target's team color (Theme if the game has no teams)",
	Callback = function(value)
		config.ColorMode = value
		if hlColor then
			hlColor:SetVisible(value == "Custom")
		end
	end,
})
hlColor = targets:AddColorPicker({
	Name = "Highlight Color",
	Default = config.Color,
	Callback = function(color)
		config.Color = color
	end,
})
hlColor:SetVisible(false)
targets:AddToggle({
	Name = "Friend & Staff Colors",
	Description = "Friends light up green and game staff red, whatever the color mode is",
	Default = true,
	Callback = function(value)
		config.StatusColors = value
	end,
})

Volt:OnUnload(function()
	stop()
	pcall(function()
		folder:Destroy()
	end)
	core.TargetsStep = nil
	core.TargetsHooks = nil
	core.TargetSync = nil
	core.TargetsModule = nil
end)

local core, tab = ...
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local LocalPlayer = Players.LocalPlayer
local targeting = core.Targeting
local volt = core.Volt
local triggerbot
local connection
local playersOption
local npcsOption
local shootDelayOption
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local nextShot = 0

local function isWindowActive()
	local activeCheck = isrbxactive or iswindowactive
	if type(activeCheck) == "function" then
		local ok, active = pcall(activeCheck)
		if ok then
			return active == true
		end
	end
	return true
end

local function targetRange()
	local sync = core.TargetSync
	if sync and type(sync.Reach) == "function" then
		local ok, value = pcall(sync.Reach)
		if ok and type(value) == "number" and value > 0 then
			return value
		end
	end
	local configured = targeting.Config and targeting.Config.Range
	return type(configured) == "number" and configured > 0 and configured or 1000
end

local function getTarget()
	local camera = workspace.CurrentCamera
	local character = LocalPlayer.Character
	if not camera then
		return nil
	end
	local range = targetRange()
	rayParams.FilterDescendantsInstances = character and {character} or {}
	local ray = workspace:Raycast(camera.CFrame.Position, camera.CFrame.LookVector * range, rayParams)
	if not (ray and ray.Instance) then
		return nil
	end

	local query = {}
	local sync = core.TargetSync
	if sync and type(sync.Query) == "table" then
		for key, value in pairs(sync.Query) do
			query[key] = value
		end
	end
	query.Range = range
	query.Limit = 0
	query.Players = playersOption.Value
	query.NPCs = npcsOption.Value

	for _, info in ipairs(targeting.List(query)) do
		if info.Character and info.Health > 0 and ray.Instance:IsDescendantOf(info.Character) then
			return info
		end
	end
end

local function click()
	if type(mouse1click) == "function" then
		local ok = pcall(mouse1click)
		if ok then
			return true
		end
	end
	local position = UserInputService:GetMouseLocation()
	local ok = pcall(function()
		VirtualInputManager:SendMouseButtonEvent(position.X, position.Y, 0, true, game, 0)
		VirtualInputManager:SendMouseButtonEvent(position.X, position.Y, 0, false, game, 0)
	end)
	return ok
end

local function stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	nextShot = 0
end

triggerbot = tab:CreateModule({
	Name = "TriggerBot",
	Description = "Clicks when an eligible target is under your crosshair, within the Targets reach",
	NoAlert = true,
	Callback = function(enabled)
		stop()
		if not enabled then
			return
		end

		connection = RunService.Heartbeat:Connect(function()
			if volt.Visible or UserInputService:GetFocusedTextBox() or not isWindowActive() then
				return
			end
			local now = os.clock()
			if now < nextShot then
				return
			end
			if not getTarget() then
				return
			end
			if not click() then
				triggerbot:SetEnabled(false)
				core:Notify("TriggerBot", "Could not send a click", "Warning")
				return
			end
			nextShot = now + shootDelayOption.Value
		end)
	end,
})

playersOption = triggerbot:AddToggle({
	Name = "Players",
	Description = "Trigger on players",
	Default = true,
})

npcsOption = triggerbot:AddToggle({
	Name = "NPCs",
	Description = "Trigger on NPCs when NPC tracking is enabled in Targets",
	Default = true,
})

shootDelayOption = triggerbot:AddSlider({
	Name = "Next Shot Delay",
	Description = "Minimum time between shots",
	Min = 0,
	Max = 1,
	Default = 0.1,
	Step = 0.01,
	Decimals = 2,
	Suffix = " s",
})
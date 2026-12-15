local core, tab = ...
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local mousetp

local function getTargetPosition(character)
	local camera = workspace.CurrentCamera
	local origin
	local direction
	if mousetp.Options["Source"]:Get() == "Camera" then
		origin = camera.CFrame.Position
		direction = camera.CFrame.LookVector
	else
		local mouseLocation = UserInputService:GetMouseLocation()
		local ray = camera:ViewportPointToRay(mouseLocation.X, mouseLocation.Y)
		origin = ray.Origin
		direction = ray.Direction
	end

	local params = RaycastParams.new()
	params.FilterDescendantsInstances = {character}
	params.FilterType = Enum.RaycastFilterType.Exclude

	local result = workspace:Raycast(origin, direction * mousetp.Options["Max Distance"]:Get(), params)
	return result and result.Position
end

mousetp = tab:CreateModule({
	Name = "MouseTP",
	Description = "Teleports you to where you are pointing, then turns itself off",
	NoAlert = true,
	Callback = function(enabled)
		if not enabled then
			return
		end

		local function finish(delay)
			task.delay(delay, function()
				if mousetp.Enabled then
					mousetp:SetEnabled(false)
				end
			end)
		end

		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then
			core:Notify("MouseTP", "No character found", "Warning")
			finish(0.3)
			return
		end

		local position = getTargetPosition(character)
		if not position then
			core:Notify("MouseTP", "No target found", "Warning")
			finish(0.3)
			return
		end

		local destination = CFrame.new(position + Vector3.new(0, mousetp.Options["Height Offset"]:Get(), 0))
		local wait = 0.3
		if mousetp.Options["TP Method"]:Get() == "Tween" then
			wait = mousetp.Options["Tween Time"]:Get()
			TweenService:Create(root, TweenInfo.new(wait, Enum.EasingStyle.Linear), {CFrame = destination}):Play()
		else
			root.CFrame = destination
		end

		core:Notify("MouseTP", "Teleported", "Success")
		finish(wait + 0.1)
	end,
})

mousetp:AddDropdown({
	Name = "Source",
	Options = {"Cursor", "Camera"},
	Default = "Cursor",
})
mousetp:AddDropdown({
	Name = "TP Method",
	Options = {"CFrame", "Tween"},
	Default = "CFrame",
})
mousetp:AddSlider({
	Name = "Tween Time",
	Min = 0.1,
	Max = 3,
	Default = 0.5,
	Suffix = "s",
})
mousetp:AddSlider({
	Name = "Max Distance",
	Min = 50,
	Max = 2000,
	Default = 1000,
	Suffix = " studs",
})
mousetp:AddSlider({
	Name = "Height Offset",
	Min = 0,
	Max = 10,
	Default = 3.5,
	Suffix = " studs",
})
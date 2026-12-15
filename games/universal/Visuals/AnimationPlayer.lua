local core, tab = ...

local Players = game:GetService("Players")

local LocalPlayer = Players.LocalPlayer

local session = 0
local animationObject
local animationTrack
local connections = {}
local animationPlayer

local function stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)

	if animationTrack then
		local track = animationTrack
		animationTrack = nil
		track:Stop()
	end

	if animationObject then
		animationObject:Destroy()
		animationObject = nil
	end
end

local function playAnimation(character, current)
	if animationTrack then
		local oldTrack = animationTrack
		animationTrack = nil
		oldTrack:Stop()
	end

	local humanoid = character:WaitForChild("Humanoid", 5)
	local animator = humanoid and (humanoid:FindFirstChildOfClass("Animator") or humanoid:WaitForChild("Animator", 5))
	if session ~= current or not animator or not animationObject then return end

	local success, result = pcall(function()
		return animator:LoadAnimation(animationObject)
	end)

	if not success then
		core:Notify("AnimationPlayer", "Failed to load animation: " .. tostring(result or "invalid animation id"), "Warning")
		return
	end

	local track = result
	animationTrack = track
	track.Priority = Enum.AnimationPriority[animationPlayer.Options["Priority"]:Get()]
	track:Play()
	track:AdjustSpeed(animationPlayer.Options["Speed"]:Get())

	table.insert(connections, track.Stopped:Connect(function()
		if animationTrack == track then
			track:Play()
		end
	end))
end

local function start()
	session = session + 1
	local current = session
	local identifier = animationPlayer.Options["Animation"]:Get()

	animationObject = Instance.new("Animation")
	local success, resolved = pcall(function()
		return string.match(game:GetObjects("rbxassetid://" .. identifier)[1].AnimationId, "%?id=(%d+)")
	end)
	animationObject.AnimationId = "rbxassetid://" .. ((success and resolved) or identifier)

	if LocalPlayer.Character then
		task.spawn(playAnimation, LocalPlayer.Character, current)
	end

	table.insert(connections, LocalPlayer.CharacterAdded:Connect(function(character)
		task.spawn(playAnimation, character, current)
	end))
end

local function restart()
	if not animationPlayer or not animationPlayer.Enabled then return end

	stop()
	start()
end

local priorities = { "Action4" }
for _, item in ipairs(Enum.AnimationPriority:GetEnumItems()) do
	if item.Name ~= "Action4" then
		table.insert(priorities, item.Name)
	end
end

animationPlayer = tab:CreateModule({
	Name = "AnimationPlayer",
	Description = "Plays a specific animation of your choosing at a certain speed",
	Default = false,
	Callback = function(enabled)
		session = session + 1
		stop()

		if enabled then
			start()
		end
	end,
})

animationPlayer:AddTextBox({
	Name = "Animation",
	Description = "Animation id (numbers only). Press Enter to apply",
	Default = "",
	Placeholder = "anim (num only)",
	Callback = function()
		restart()
	end,
})

animationPlayer:AddDropdown({
	Name = "Priority",
	Description = "Animation priority",
	Options = priorities,
	Default = "Action4",
	Callback = function(value)
		if animationTrack then
			animationTrack.Priority = Enum.AnimationPriority[value]
		end
	end,
})

animationPlayer:AddSlider({
	Name = "Speed",
	Description = "Playback speed of the animation",
	Min = 0.1,
	Max = 2,
	Default = 1,
	Step = 0.1,
	Callback = function(value)
		if animationTrack then
			animationTrack:AdjustSpeed(value)
		end
	end,
})
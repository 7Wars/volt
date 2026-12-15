local core, tab = ...

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local volt = core.Volt

local connection, beganConnection, endedConnection
local holding = false
local pending = 0
local lastInject = 0

local function click()
	pending = 2
	lastInject = os.clock()
	if type(mouse1click) == "function" and pcall(mouse1click) then
		return
	end
	local position = UserInputService:GetMouseLocation()
	VirtualInputManager:SendMouseButtonEvent(position.X, position.Y, 0, true, game, 0)
	VirtualInputManager:SendMouseButtonEvent(position.X, position.Y, 0, false, game, 0)
end

local function cleanup()
	for _, link in ipairs({connection, beganConnection, endedConnection}) do
		link:Disconnect()
	end
	connection, beganConnection, endedConnection = nil, nil, nil
end

local autoclicker

local function isSimple()
	return autoclicker.Options["Type"]:Get() == "Simple"
end

local function getInterval()
	if isSimple() then
		return 1 / math.max(autoclicker.Options["Speed"]:Get(), 1)
	end
	local interval = 1 / math.max(autoclicker.Options["CPS"]:GetRandomValue(), 1)
	local jitter = autoclicker.Options["Jitter"]:Get() / 100
	return interval * (1 + (math.random() * 2 - 1) * jitter)
end

local function getStartDelay()
	if isSimple() then
		return 0
	end
	return autoclicker.Options["Start Delay"]:Get() / 1000
end

local function applyType()
	local simple = isSimple()
	autoclicker.Options["Speed"]:SetVisible(simple)
	autoclicker.Options["CPS"]:SetVisible(not simple)
	autoclicker.Options["Jitter"]:SetVisible(not simple)
	autoclicker.Options["Start Delay"]:SetVisible(not simple)
end

autoclicker = tab:CreateModule({
	Name = "AutoClicker",
	Description = "Clicks automatically while you hold left click. Paused while the menu is open",
	Suffix = "Tool",
	Callback = function(enabled)
		if connection then
			cleanup()
		end
		holding = false
		pending = 0
		if not enabled then
			return
		end

		holding = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)

		beganConnection = UserInputService.InputBegan:Connect(function(input, processed)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
				return
			end
			if pending > 0 then
				pending -= 1
				return
			end
			holding = not processed and not volt.Visible
		end)

		endedConnection = UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
				return
			end
			if pending > 0 then
				pending -= 1
				return
			end
			holding = false
		end)

		local nextClick = 0
		connection = RunService.Heartbeat:Connect(function()
			if pending > 0 and os.clock() - lastInject > 0.05 then
				pending = 0
			end

			local character = Players.LocalPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if not humanoid or humanoid.Health <= 0 then
				return
			end
			if not holding or volt.Visible then
				nextClick = 0
				return
			end

			local now = os.clock()
			if nextClick == 0 then
				nextClick = now + getStartDelay()
			end
			if now < nextClick then
				return
			end

			local toolMode = autoclicker.Options["Mode"]:Get() == "Tool"
			local tool = character:FindFirstChildWhichIsA("Tool")
			if toolMode and not tool then
				return
			end

			local interval = getInterval()
			nextClick = now - nextClick > interval and now + interval or nextClick + interval

			if toolMode then
				tool:Activate()
			else
				click()
			end
		end)
	end,
})

autoclicker:AddSegment({
	Name = "Type",
	Description = "Simple: one speed slider. Advanced: random CPS range, jitter and start delay",
	Options = {"Simple", "Advanced"},
	Default = "Simple",
	Callback = applyType,
})

autoclicker:AddDropdown({
	Name = "Mode",
	Description = "Tool: only clicks with a tool equipped. Normal: clicks even without a tool",
	Options = {"Tool", "Normal"},
	Default = "Tool",
	Callback = function(value)
		autoclicker:SetSuffix(value)
	end,
})

autoclicker:AddSlider({
	Name = "Speed",
	Description = "How many clicks per second",
	Min = 1,
	Max = 20,
	Default = 10,
	Step = 1,
	Suffix = " cps",
})

autoclicker:AddTwoSlider({
	Name = "CPS",
	Description = "Each click picks a random speed between the two knobs. Put both on the same value for a fixed speed",
	Min = 1,
	Max = 20,
	DefaultMin = 8,
	DefaultMax = 12,
	Decimals = 0,
})

autoclicker:AddSlider({
	Name = "Jitter",
	Description = "Random timing variation on every click so the rhythm is not perfectly even",
	Min = 0,
	Max = 50,
	Default = 10,
	Step = 1,
	Suffix = "%",
})

autoclicker:AddSlider({
	Name = "Start Delay",
	Description = "Wait before the first click after you press left click",
	Min = 0,
	Max = 300,
	Default = 0,
	Step = 10,
	Suffix = " ms",
})

applyType()

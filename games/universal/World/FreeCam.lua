local core, tab = ...

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")

local randomKey = HttpService:GenerateGUID(false)
local actionName = "FreecamKeyboard" .. randomKey
local session = 0
local cameraModule
local originalGetSubjectPosition
local connection
local freecam

local function stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end

	pcall(function()
		ContextActionService:UnbindAction(actionName)
	end)

	if cameraModule and originalGetSubjectPosition and cameraModule.activeCameraController then
		cameraModule.activeCameraController.GetSubjectPosition = originalGetSubjectPosition
	end
	cameraModule = nil
	originalGetSubjectPosition = nil
end

local function axis(negativeKey, positiveKey)
	local negative = UserInputService:IsKeyDown(negativeKey) and -1 or 0
	local positive = UserInputService:IsKeyDown(positiveKey) and 1 or 0
	return negative + positive
end

local function start(current)
	local found
	repeat
		task.wait(0.1)
		local camera = workspace.CurrentCamera
		if camera then
			for _, signalConnection in getconnections(camera:GetPropertyChangedSignal("CameraType")) do
				if signalConnection.Function then
					found = debug.getupvalue(signalConnection.Function, 1)
				end
			end
		end
	until found or session ~= current

	if session ~= current or not found or not found.activeCameraController then return end

	cameraModule = found
	originalGetSubjectPosition = cameraModule.activeCameraController.GetSubjectPosition
	local position = originalGetSubjectPosition(cameraModule.activeCameraController) or Vector3.zero
	cameraModule.activeCameraController.GetSubjectPosition = function()
		return position
	end

	connection = RunService.PreSimulation:Connect(function(deltaTime)
		local camera = workspace.CurrentCamera
		if not camera or UserInputService:GetFocusedTextBox() then return end

		local forward = axis(Enum.KeyCode.W, Enum.KeyCode.S)
		local side = axis(Enum.KeyCode.A, Enum.KeyCode.D)
		local vertical = axis(Enum.KeyCode.Q, Enum.KeyCode.E)
		local slowdown = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) and 0.25 or 1
		local speed = freecam.Options["Speed"]:Get() * deltaTime * slowdown
		local offset = Vector3.new(side, vertical, forward) * speed

		position = (CFrame.lookAlong(position, camera.CFrame.LookVector) * CFrame.new(offset)).Position
	end)

	ContextActionService:BindActionAtPriority(actionName, function()
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value,
		Enum.KeyCode.W,
		Enum.KeyCode.A,
		Enum.KeyCode.S,
		Enum.KeyCode.D,
		Enum.KeyCode.E,
		Enum.KeyCode.Q,
		Enum.KeyCode.Up,
		Enum.KeyCode.Down
	)
end

freecam = tab:CreateModule({
	Name = "Freecam",
	Description = "Lets you fly and clip through walls freely without moving your player server-sided",
	Default = false,
	Callback = function(enabled)
		session = session + 1
		stop()

		if not enabled then return end

		if type(getconnections) ~= "function" or type(debug.getupvalue) ~= "function" then
			core:Notify("Freecam", "Your executor does not support Freecam", "Warning")
			return
		end

		task.spawn(start, session)
	end,
})

freecam:AddSlider({
	Name = "Speed",
	Description = "How fast the camera moves. Hold Shift to slow down. Controls are W A S D Q E",
	Min = 1,
	Max = 150,
	Default = 50,
	Step = 1,
	Suffix = " studs",
})
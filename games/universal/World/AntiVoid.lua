local core, tab = ...
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Entity = core.Entity
local LocalPlayer = Players.LocalPlayer

local connections = {}
local floorPart
local token = 0

local rayParams = RaycastParams.new()
rayParams.RespectCanCollide = true

local antivoid

local function option(name)
	return antivoid and antivoid.Options[name]
end

local function stop()
	token = token + 1
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
	connections = {}
	if floorPart then
		floorPart:Destroy()
		floorPart = nil
	end
end

local function startPart(current)
	local debounce = os.clock()
	local moveMode = option("Move Mode"):Get()

	floorPart = Instance.new("Part")
	floorPart.Size = Vector3.new(10000, 1, 10000)
	floorPart.Transparency = 1 - option("Opacity"):Get()
	floorPart.Material = Enum.Material.ForceField
	floorPart.Color = option("Color"):Get()
	floorPart.CanCollide = moveMode == "Collide"
	floorPart.Anchored = true
	floorPart.CanQuery = false
	floorPart.Parent = Workspace

	connections[#connections + 1] = floorPart.Touched:Connect(function(hit)
		local character = LocalPlayer.Character
		if not (character and hit:IsDescendantOf(character)) then
			return
		end
		if not Entity.isAlive(character) or os.clock() < debounce then
			return
		end
		local root = character:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		debounce = os.clock() + 0.1
		local mode = option("Move Mode"):Get()
		if mode == "Velocity" then
			local velocity = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(velocity.X, 100, velocity.Z)
		elseif mode == "Impulse" then
			root:ApplyImpulse(Vector3.new(0, 100 - root.AssemblyLinearVelocity.Y, 0) * root.AssemblyMass)
		end
	end)

	task.spawn(function()
		while token == current and floorPart do
			local character = LocalPlayer.Character
			if character and Entity.isAlive(character) then
				local root = character:FindFirstChild("HumanoidRootPart")
				if root then
					rayParams.FilterDescendantsInstances = {Workspace.CurrentCamera, character, floorPart}
					rayParams.CollisionGroup = root.CollisionGroup
					local result = Workspace:Raycast(root.Position, Vector3.new(0, -1000, 0), rayParams)
					if result then
						floorPart.Position = result.Position - Vector3.new(0, 15, 0)
					end
				end
			end
			task.wait(0.1)
		end
	end)
end

local function startClassic()
	local lastPosition
	connections[#connections + 1] = RunService.PreSimulation:Connect(function()
		local character = LocalPlayer.Character
		if not (character and Entity.isAlive(character)) then
			lastPosition = nil
			return
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local root = character:FindFirstChild("HumanoidRootPart")
		if not (humanoid and root) then
			return
		end
		if humanoid.FloorMaterial ~= Enum.Material.Air then
			lastPosition = root.Position
		end
		local destroyHeight = Workspace.FallenPartsDestroyHeight + 10
		if root.Position.Y + root.AssemblyLinearVelocity.Y * 0.016 <= destroyHeight then
			lastPosition = lastPosition or Vector3.new(root.Position.X, Workspace.FallenPartsDestroyHeight + 20, root.Position.Z)
			root.CFrame += lastPosition - root.Position
			root.AssemblyLinearVelocity *= Vector3.new(1, 0, 1)
		end
	end)
end

local function start()
	stop()
	local current = token
	if option("Method"):Get() == "Part" then
		startPart(current)
	else
		startClassic()
	end
end

local function restart()
	if antivoid and antivoid.Enabled then
		start()
	end
end

antivoid = tab:CreateModule({
	Name = "AntiVoid",
	Description = "Stops you from falling into the void",
	Suffix = "Part",
	Callback = function(enabled)
		if enabled then
			start()
		else
			stop()
		end
	end,
})

antivoid:AddDropdown({
	Name = "Method",
	Description = "Part puts a floor under the map, Classic pulls you back to your last safe position",
	Options = {"Part", "Classic"},
	Default = "Part",
	Callback = function(value)
		antivoid:SetSuffix(value)
		restart()
	end,
})

antivoid:AddDropdown({
	Name = "Move Mode",
	Description = "What the floor does when you touch it",
	Options = {"Impulse", "Velocity", "Collide"},
	Default = "Impulse",
	Callback = function(value)
		if floorPart then
			floorPart.CanCollide = value == "Collide"
		end
	end,
})

antivoid:AddColorPicker({
	Name = "Color",
	Default = Color3.fromRGB(255, 255, 255),
	Callback = function(color)
		if floorPart then
			floorPart.Color = color
		end
	end,
})

antivoid:AddSlider({
	Name = "Opacity",
	Min = 0,
	Max = 1,
	Step = 0.05,
	Default = 0.5,
	Callback = function(value)
		if floorPart then
			floorPart.Transparency = 1 - value
		end
	end,
})
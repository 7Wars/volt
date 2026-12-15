local core, tab = ...
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local connection
local platform
local terrain = workspace:FindFirstChildWhichIsA("Terrain")
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = terrain and {terrain} or {}
params.IgnoreWater = false

local function removePlatform()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	if platform then
		platform:Destroy()
		platform = nil
	end
end

local function updatePlatform()
	if not platform then
		return
	end
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (humanoid and humanoid.Health > 0 and root and terrain) then
		platform.CanCollide = false
		return
	end

	local rayLength = root.Size.Y / 2 + humanoid.HipHeight + math.abs(root.AssemblyLinearVelocity.Y * 0.032) + 1
	local result = workspace:Raycast(root.Position, Vector3.new(0, -rayLength, 0), params)
	if result and result.Material == Enum.Material.Water then
		platform.CFrame = CFrame.new(result.Position - Vector3.new(0, platform.Size.Y / 2, 0))
		platform.CanCollide = true
	else
		platform.CanCollide = false
	end
end

local jesus = tab:CreateModule({
	Name = "Jesus",
	Description = "Lets you stand on terrain water",
	Suffix = "Water",
	NoAlert = true,
	Callback = function(enabled)
		removePlatform()
		if not enabled then
			return
		end

		terrain = workspace:FindFirstChildWhichIsA("Terrain")
		params.FilterDescendantsInstances = terrain and {terrain} or {}
		platform = Instance.new("Part")
		platform.Name = "VoltJesusPlatform"
		platform.Anchored = true
		platform.CanCollide = false
		platform.CanTouch = false
		platform.CanQuery = false
		platform.Size = Vector3.new(6, 1, 6)
		platform.Transparency = 1
		platform.Parent = workspace.CurrentCamera or workspace

		updatePlatform()
		connection = RunService.PreSimulation:Connect(updatePlatform)
	end,
})

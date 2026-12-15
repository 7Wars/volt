local core, tab = ...
local BridgeDuel = core.BridgeDuel
local services = BridgeDuel.services

local Methods = {
	Bypass = {
		height = 0,
		distance = 90,
	},
	BedFight = {
		height = 20,
		distance = 75,
	},
}
local FreezeTime = 0.5

local saved
local token = 0

local function restore()
	local character = services.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if saved then
		if humanoid then
			humanoid.WalkSpeed = saved.walk
			humanoid.JumpPower = saved.jump
			humanoid.AutoRotate = saved.rotate
			humanoid.PlatformStand = saved.stand
		end
		if root then
			root.Anchored = saved.anchored
		end
		saved = nil
	end
end

local longjump
longjump = tab:CreateModule({
	Name = "LongJump",
	Description = "Launches you forward after a short freeze",
	Suffix = "Bypass",
	Callback = function(enabled)
		token = token + 1
		local mine = token
		if not enabled then
			services.RunService:UnbindFromRenderStep("LongJumpBinding")
			BridgeDuel.State.overRiding = false
			local root = BridgeDuel.root()
			if root then
				root.AssemblyLinearVelocity = Vector3.zero
			end
			restore()
			return
		end

		local function off()
			task.defer(function()
				if longjump.Enabled then
					longjump:SetEnabled(false)
				end
			end)
		end

		task.spawn(function()
			local character = services.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if not (root and humanoid) then
				return off()
			end

			local method = longjump.Options["Method"]:Get()
			local height, distance
			if method == "Custom" then
				height, distance = longjump.Options["Height"]:Get(), longjump.Options["Distance"]:Get()
			else
				height, distance = Methods[method].height, Methods[method].distance
			end

			saved = {
				walk = humanoid.WalkSpeed,
				jump = humanoid.JumpPower,
				rotate = humanoid.AutoRotate,
				stand = humanoid.PlatformStand,
				anchored = root.Anchored,
			}
			local direction = humanoid.MoveDirection
			if direction.Magnitude < 0.1 then
				direction = root.CFrame.LookVector
			end
			direction = Vector3.new(direction.X, 0, direction.Z).Unit
			humanoid.AutoRotate = false
			humanoid.WalkSpeed = 0
			humanoid.JumpPower = 0
			humanoid.PlatformStand = true
			root.Anchored = true
			root.AssemblyLinearVelocity = Vector3.zero

			task.wait(FreezeTime)
			if mine ~= token or not longjump.Enabled then
				return
			end

			local char2 = services.LocalPlayer.Character
			local root2 = char2 and char2:FindFirstChild("HumanoidRootPart")
			local hum2 = char2 and char2:FindFirstChildOfClass("Humanoid")
			if not (root2 and hum2) then
				return off()
			end
			root2.Anchored = false
			hum2.PlatformStand = false

			if longjump.Options["Damage"]:Get() then
				local damage = BridgeDuel.data("damage")
				if damage and damage.new then
					pcall(damage.new)
				end
			end

			local jumpHeight = height
			local start = tick()
			local origin = root2.Position
			local finished = false
			services.RunService:BindToRenderStep("LongJumpBinding", 1, function(deltaTime)
				if finished then
					return
				end
				local root = BridgeDuel.root()
				if not root then
					finished = true
					return off()
				end
				BridgeDuel.State.overRiding = true
				local elapsed = tick() - start
				if elapsed > 0.35 or (services.LocalPlayer:DistanceFromCharacter(origin) or 0) >= distance then
					finished = true
					return off()
				end
				local ramp = math.min(elapsed / 0.1, 1)
				jumpHeight = jumpHeight - 40 * deltaTime
				root.AssemblyLinearVelocity = Vector3.new(direction.X * distance * ramp, jumpHeight, direction.Z * distance * ramp)
			end)
		end)
	end,
})

local function refresh()
	local custom = longjump.Options["Method"]:Get() == "Custom"
	longjump.Options["Height"]:SetVisible(custom)
	longjump.Options["Distance"]:SetVisible(custom)
end

longjump:AddDropdown({
	Name = "Method",
	Options = {"Bypass", "BedFight", "Custom"},
	Default = "Bypass",
	Callback = function(value)
		longjump:SetSuffix(value)
		refresh()
	end,
})
longjump:AddSlider({
	Name = "Height",
	Min = 0,
	Max = 50,
	Default = 12,
})
longjump:AddSlider({
	Name = "Distance",
	Min = 0,
	Max = 200,
	Default = 60,
})
longjump:AddToggle({
	Name = "Damage"
})
refresh()

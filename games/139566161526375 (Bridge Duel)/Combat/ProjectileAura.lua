local core, tab = ...
local BridgeDuel = core.BridgeDuel
local services = BridgeDuel.services
local targeting = core.Targeting

local running = false
local nextShot = 0
local warnedMissingFire = false

local function findFireRemote(tool)
	local comm = tool:FindFirstChild("__comm__") or tool:FindFirstChild("comm") or tool:FindFirstChild("Comm")
	local rf = comm and (comm:FindFirstChild("RF") or comm:FindFirstChild("RF", true))
	local fire = rf and rf:FindFirstChild("Fire")
	if fire and (fire:IsA("RemoteFunction") or fire:IsA("RemoteEvent")) then
		return fire
	end
	for _, descendant in ipairs(tool:GetDescendants()) do
		if descendant.Name:lower() == "fire" and (descendant:IsA("RemoteFunction") or descendant:IsA("RemoteEvent")) then
			return descendant
		end
	end
	return nil
end

local function fireBow(tool, position, power)
	local remote = findFireRemote(tool)
	if not remote then
		if not warnedMissingFire then
			warnedMissingFire = true
			warn("ProjectileAura: Bow Fire remote was not found")
		end
		return false
	end
	local ok = pcall(function()
		if remote:IsA("RemoteFunction") then
			remote:InvokeServer(position, power)
		else
			remote:FireServer(position, power)
		end
	end)
	return ok
end

local projectileaura

local function reach()
	if projectileaura.Options["Target Range"]:Get() then
		local sync = core.TargetSync
		local value = sync and sync.Reach()
		if type(value) == "number" and value > 0 then
			return value
		end
	end
	return projectileaura.Options["Range"]:Get()
end

projectileaura = tab:CreateModule({
	Name = "ProjectileAura",
	Description = "Shoots the bow at the closest player with prediction",
	Callback = function(enabled)
		running = enabled
		if not enabled then
			return
		end
		local rangedConstants = BridgeDuel.RangedConstants
		if not rangedConstants then
			return BridgeDuel.missing(projectileaura, "RangedConstants")
		end
		task.spawn(function()
			warnedMissingFire = false
			while running do
				task.wait()
				if BridgeDuel.isAlive(services.LocalPlayer.Character) and tick() >= nextShot then
					local bow = BridgeDuel.getTool("^defaultbow$")
					local target = bow
						and targeting.Get({
							Range = reach(),
							WallCheck = projectileaura.Options["Wallcheck"]:Get(),
							TeamCheck = false,
							Sticky = 0,
						})
					if target and target.Root then
						local origin = BridgeDuel.root().Position
						local velocity = target.Root.AssemblyLinearVelocity
						local gravity = workspace.Gravity
						local speed = rangedConstants.BOW_SPEED
						local drop = -rangedConstants.BOW_DROP
						local hip = target.Humanoid and target.Humanoid.HipHeight or 0
						local deltaTime = target.Distance / speed
						local predicted = target.Root.Position
							+ Vector3.new(
								velocity.X * deltaTime,
								velocity.Y * deltaTime + 0.5 * gravity * deltaTime * deltaTime + hip,
								velocity.Z * deltaTime
							)
						local direction = (predicted - origin).Unit
						local calc = origin + Vector3.new(direction.X * speed, direction.Y * speed - drop, direction.Z * speed)
						nextShot = tick() + rangedConstants.BOW_COOLDOWN
						task.spawn(function()
							fireBow(bow, calc, 9e9)
						end)
					end
				end
			end
		end)
	end,
})

local rangeSlider
projectileaura:AddToggle({
	Name = "Target Range",
	Description = "Use the reach from the Targets module",
	Default = true,
	Callback = function(value)
		if rangeSlider then
			rangeSlider:SetVisible(not value)
		end
	end,
})
rangeSlider = projectileaura:AddSlider({
	Name = "Range",
	Min = 1,
	Max = 50,
	Default = 50,
})
rangeSlider:SetVisible(false)
projectileaura:AddToggle({
	Name = "Wallcheck"
})
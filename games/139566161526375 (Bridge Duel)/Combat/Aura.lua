local core, tab = ...
local BridgeDuel = core.BridgeDuel
local services = BridgeDuel.services
local targeting = core.Targeting

local SortModes = {
	Distance = "Distance",
	Health = "Health",
	Threat = "Highest Health",
	Cursor = "Cursor",
}

local running = false
local target
local swingAnim
local sword
local neckActive = false
local neckCF = CFrame.identity
local rotated = false

local function getNeck(character)
	local head = character:FindFirstChild("Head")
	if head and head:FindFirstChild("Neck") then
		return head.Neck
	end
	local torso = character:FindFirstChild("Torso")
	if torso and torso:FindFirstChild("Neck") then
		return torso.Neck
	end
end

local function resetNeck()
	if not neckActive then
		return
	end
	neckActive = false
	neckCF = CFrame.identity
	local character = services.LocalPlayer.Character
	local neck = character and getNeck(character)
	if neck then
		neck.Transform = CFrame.new()
	end
end

local function restoreRotation()
	if not rotated then
		return
	end
	rotated = false
	local humanoid = BridgeDuel.humanoid()
	if humanoid then
		humanoid.AutoRotate = true
	end
end

local aura
aura = tab:CreateModule({
	Name = "Aura",
	Description = "Attacks the closest player in range",
	Suffix = "Blatant",
	Callback = function(enabled)
		running = enabled
		if not enabled then
			target = nil
			BridgeDuel.State.auraCFrame = nil
			restoreRotation()
			resetNeck()
			return
		end
		local Blink, Knit, Entity = BridgeDuel.Blink, BridgeDuel.Knit, BridgeDuel.BDEntity
		if not (Blink and Knit and Entity) then
			return BridgeDuel.missing(aura, not Blink and "Blink" or not Knit and "Knit" or "Entity module")
		end
		local function option(name)
			return aura.Options[name]:Get()
		end

		local function reach()
			if option("Target Range") then
				local sync = core.TargetSync
				local value = sync and sync.Reach()
				if type(value) == "number" and value > 0 then
					return value
				end
			end
			return option("Distance")
		end

		local function pick()
			local range = reach()
			local fov = option("FOV")
			local query = {
				Range = range,
				Priority = SortModes[option("Sort")] or "Distance",
				TeamCheck = option("Team"),
				WallCheck = not option("Through Walls"),
				Fov = fov >= 360 and 0 or fov / 2,
				Sticky = 0,
			}
			if option("Sort") == "Furthest" then
				query.Priority = "Distance"
				local list = targeting.List(query)
				return list[#list]
			end
			return targeting.Get(query)
		end

		task.spawn(function()
			local blocking = false
			while running do
				local blatant = option("Type") == "Blatant"
				if BridgeDuel.isAlive(services.LocalPlayer.Character) then
					local bestTarget = pick()
					if bestTarget and bestTarget.Character and bestTarget.Character.PrimaryPart then
						target = bestTarget.Character
						sword = BridgeDuel.getTool("sword")
						if sword then
							if not swingAnim then
								local anims = sword:FindFirstChild("Animations")
								local swing = anims and anims:FindFirstChild("Swing")
								if swing then
									swingAnim = BridgeDuel.humanoid():LoadAnimation(swing)
									swingAnim.Looped = true
								end
							end
							local localEnt = Entity.LocalEntity
							if option("Auto Block") and not localEnt.IsBlocking then
								Knit.GetController("ViewmodelController"):ToggleLoopedAnimation(sword.Name, true)
								Knit.GetService("ToolService"):ToggleBlockSword(true, sword.Name)
								blocking = true
							end
							if option("Swing") and swingAnim and not swingAnim.IsPlaying and not (option("Auto Block") and localEnt.IsBlocking) then
								swingAnim:Play()
							end
							local ent = Entity.FindByCharacter(target)
							if ent and ent.Id then
								Blink.item_action.attack_entity.fire({
									target_entity_id = ent.Id,
									is_crit = BridgeDuel.root().AssemblyLinearVelocity.Y < 0,
									weapon_name = sword.Name,
									extra = {
										rizz = "Bro.",
										owo = "h-hi sevengwanddad~",
										those = workspace.Name == "Okay",
									},
								})
							end
							if option("Swing") and not (option("Auto Block") and localEnt.IsBlocking) then
								Knit.GetController("ViewmodelController"):PlayAnimation(sword.Name)
							end
						elseif swingAnim and swingAnim.IsPlaying then
							swingAnim:Stop()
						end
					else
						target = nil
						if blocking and sword then
							Knit.GetController("ViewmodelController"):ToggleLoopedAnimation(sword.Name, false)
							Knit.GetService("ToolService"):ToggleBlockSword(false, sword.Name)
							blocking = false
						end
						if swingAnim and swingAnim.IsPlaying then
							swingAnim:Stop()
						end
					end
				end
				task.wait(blatant and 0.1 or math.random(10, 40) / 100)
			end
			target = nil
			if blocking and sword then
				Knit.GetController("ViewmodelController"):ToggleLoopedAnimation(sword.Name, false)
				Knit.GetService("ToolService"):ToggleBlockSword(false, sword.Name)
			end
			if swingAnim and swingAnim.IsPlaying then
				swingAnim:Stop()
			end
		end)

		task.spawn(function()
			while running do
				local deltaTime = services.RunService.PreSimulation:Wait()
				local character = services.LocalPlayer.Character
				if BridgeDuel.isAlive(character) and target and BridgeDuel.isAlive(target) then
					local root = character.PrimaryPart
					local humanoid = character:FindFirstChildOfClass("Humanoid")
					local head = target:FindFirstChild("Head")
					local position = head and head.Position or target.PrimaryPart.Position
					local cframe = CFrame.lookAt(root.Position, Vector3.new(position.X, root.Position.Y, position.Z))
					BridgeDuel.State.auraCFrame = cframe
					if option("Face Target") then
						local mode = option("Face Mode")
						local smooth = option("Face Smooth")
						local alpha = smooth >= 1 and 1 or math.clamp(smooth * deltaTime * 60, 0, 1)
						if mode == "Head" or mode == "Head + Body" or mode == "All" then
							local neck = getNeck(character)
							if neck and neck.Part0 then
								local joint = neck.Part0.CFrame * neck.C0
								local origin = (joint * neck.C1:Inverse()).Position
								local direction = position - origin
								if direction.Magnitude > 0.01 then
									local localDirection = neck.Part0.CFrame:VectorToObjectSpace(direction.Unit)
									local yaw = math.clamp(
										math.atan2(-localDirection.X, -localDirection.Z),
										-math.rad(option("Max Yaw")),
										math.rad(option("Max Yaw"))
									)
									local pitch = math.clamp(
										math.asin(math.clamp(localDirection.Y, -1, 1)),
										-math.rad(option("Max Pitch")),
										math.rad(option("Max Pitch"))
									)
									local rot = neck.Part0.CFrame.Rotation * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
									local desired = joint:Inverse() * (CFrame.new(origin) * rot) * neck.C1
									if not neckActive then
										neckActive = true
										neckCF = neck.Transform
									end
									neckCF = alpha >= 1 and desired or neckCF:Lerp(desired, alpha)
									neck.Transform = neckCF
								end
							end
						else
							resetNeck()
						end
						if mode == "Body" or mode == "Head + Body" or mode == "All" then
							if humanoid and humanoid.AutoRotate then
								humanoid.AutoRotate = false
								rotated = true
							end
							root.CFrame = alpha >= 1 and cframe or root.CFrame:Lerp(cframe, alpha)
						else
							restoreRotation()
						end
					else
						restoreRotation()
						resetNeck()
					end
				else
					BridgeDuel.State.auraCFrame = nil
					restoreRotation()
					resetNeck()
				end
			end
			BridgeDuel.State.auraCFrame = nil
			restoreRotation()
			resetNeck()
		end)

		task.spawn(function()
			while running do
				local deltaTime = services.RunService.RenderStepped:Wait()
				local mode = option("Face Mode")
				if
					option("Face Target")
					and (mode == "Camera" or mode == "All")
					and BridgeDuel.isAlive(services.LocalPlayer.Character)
					and target
					and BridgeDuel.isAlive(target)
				then
					local smooth = option("Face Smooth")
					local alpha = smooth >= 1 and 1 or math.clamp(smooth * deltaTime * 60, 0, 1)
					local camera = workspace.CurrentCamera
					local head = target:FindFirstChild("Head") or target.PrimaryPart
					local look = CFrame.lookAt(camera.CFrame.Position, head.Position)
					camera.CFrame = alpha >= 1 and look or camera.CFrame:Lerp(look, alpha)
				end
			end
		end)
	end,
})

aura:AddHeader({
	Name = "Targeting"
})
aura:AddDropdown({
	Name = "Sort",
	Options = {"Distance", "Health", "Threat", "Cursor", "Furthest"},
	Default = "Distance",
})
local distance
aura:AddToggle({
	Name = "Target Range",
	Description = "Use the reach from the Targets module",
	Default = true,
	Callback = function(value)
		if distance then
			distance:SetVisible(not value)
		end
	end,
})
distance = aura:AddSlider({
	Name = "Distance",
	Min = 1,
	Max = 22,
	Default = 18,
})
distance:SetVisible(false)
aura:AddSlider({
	Name = "FOV",
	Min = 1,
	Max = 360,
	Default = 360,
})
aura:AddToggle({
	Name = "Team"
})
aura:AddToggle({
	Name = "Through Walls"
})

aura:AddHeader({
	Name = "Attack"
})
aura:AddDropdown({
	Name = "Type",
	Options = {"Legit", "Blatant"},
	Default = "Blatant",
	Callback = function(value)
		aura:SetSuffix(value)
	end,
})
aura:AddToggle({
	Name = "Swing"
})
aura:AddToggle({
	Name = "Auto Block"
})
aura:AddHeader({
	Name = "Rotation"
})
local faceMode, faceSmooth, faceYaw, facePitch
aura:AddToggle({
	Name = "Face Target",
	Callback = function(value)
		if not value then
			restoreRotation()
			resetNeck()
		end
		for _, option in ipairs({faceMode, faceSmooth, faceYaw, facePitch}) do
			if option then
				option:SetVisible(value)
			end
		end
	end,
})
faceMode = aura:AddDropdown({
	Name = "Face Mode",
	Options = {"Head", "Body", "Head + Body", "Camera", "All"},
	Default = "Head",
	Callback = function(value)
		if value == "Body" or value == "Camera" then
			resetNeck()
		end
		if value == "Head" or value == "Camera" then
			restoreRotation()
		end
	end,
})
faceSmooth = aura:AddSlider({
	Name = "Face Smooth",
	Min = 0.05,
	Max = 1,
	Default = 1,
	Decimals = 2,
})
faceYaw = aura:AddSlider({
	Name = "Max Yaw",
	Min = 0,
	Max = 180,
	Default = 90,
})
facePitch = aura:AddSlider({
	Name = "Max Pitch",
	Min = 0,
	Max = 90,
	Default = 60,
})
for _, option in ipairs({faceMode, faceSmooth, faceYaw, facePitch}) do
	option:SetVisible(false)
end

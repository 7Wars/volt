local core, tab = ...

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local Volt = core.Volt
local LocalPlayer = Players.LocalPlayer

local headlessIds = {
	[134082579] = true,
	[15093053680] = true,
}

local animationBundles = {
	Toy = 973784877,
	Stylish = 619520125,
	Ninja = 658839027,
	Vampire = 1113748071,
	Zombie = 619540515,
	Astronaut = 1090142671,
	Bubbly = 1018570389,
	Cartoony = 837018588,
	Elder = 892276056,
	Knight = 734338331,
	Levitation = 619547874,
	Mage = 754668466,
	Pirate = 837029051,
	Robot = 619526284,
	Superhero = 619533495,
	Werewolf = 1113761759,
}

local bundleNames = {
	"Toy",
	"Stylish",
	"Ninja",
	"Vampire",
	"Zombie",
	"Astronaut",
	"Bubbly",
	"Cartoony",
	"Elder",
	"Knight",
	"Levitation",
	"Mage",
	"Pirate",
	"Robot",
	"Superhero",
	"Werewolf",
	"Custom",
}

local disguise
local applyToken = 0
local charAddedConn
local charRemovingConn
local childAddedConn
local snapshot

local function isAppearanceItem(instance)
	if not instance or instance:GetAttribute("VoltDisguise") then
		return false
	end
	return (instance:IsA("Accessory") and not instance:GetAttribute("InvItem") and not instance:GetAttribute("ArmorSlot"))
		or instance:IsA("ShirtGraphic")
		or instance:IsA("Shirt")
		or instance:IsA("Pants")
		or instance:IsA("BodyColors")
		or instance:IsA("CharacterMesh")
end

local function clearSnapshotItems()
	if not snapshot then
		return
	end
	for _, entry in ipairs(snapshot.items) do
		if entry.instance then
			pcall(function()
				entry.instance:Destroy()
			end)
		end
	end
	if snapshot.headBackup then
		pcall(function()
			snapshot.headBackup:Destroy()
		end)
	end
	snapshot = nil
end

local function restoreSnapshot()
	local snap = snapshot
	if not snap then
		return
	end
	snapshot = nil
	local char = snap.character
	if not char or not char.Parent then
		for _, entry in ipairs(snap.items) do
			pcall(function()
				entry.instance:Destroy()
			end)
		end
		if snap.headBackup then
			pcall(function()
				snap.headBackup:Destroy()
			end)
		end
		return
	end
	for _, child in ipairs(char:GetDescendants()) do
		if child:GetAttribute("VoltDisguise") then
			pcall(function()
				child:Destroy()
			end)
		end
	end
	local head = char:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		if snap.headTransparency ~= nil then
			head.Transparency = snap.headTransparency
		end
		if head:IsA("MeshPart") and snap.headBackup and snap.headBackup:IsA("MeshPart") then
			pcall(function()
				head:ApplyMesh(snap.headBackup)
			end)
		end
	end
	if snap.headBackup then
		pcall(function()
			snap.headBackup:Destroy()
		end)
	end
	local animate = char:FindFirstChild("Animate")
	if animate then
		for holderName, animId in pairs(snap.animations) do
			local holder = animate:FindFirstChild(holderName)
			local anim = holder and holder:FindFirstChildWhichIsA("Animation")
			if anim then
				anim.AnimationId = animId
			end
		end
	end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	local desc = humanoid and humanoid:FindFirstChildOfClass("HumanoidDescription")
	if desc and snap.jumpAnimation then
		pcall(function()
			desc.JumpAnimation = snap.jumpAnimation
		end)
	end
	for _, entry in ipairs(snap.items) do
		local inst = entry.instance
		local parent = entry.parent
		if inst and parent and parent.Parent then
			for _, link in ipairs(entry.links) do
				if link.kind == "Weld" and link.part1 then
					link.obj.Part1 = link.part1
				elseif link.kind == "RigidConstraint" and link.att1 then
					link.obj.Attachment1 = link.att1
				end
			end
			pcall(function()
				inst.Parent = parent
			end)
		else
			pcall(function()
				inst:Destroy()
			end)
		end
	end
end

local function captureSnapshot(char)
	if snapshot and snapshot.character == char then
		return snapshot
	end
	clearSnapshotItems()
	local head = char:FindFirstChild("Head")
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	local desc = humanoid and humanoid:FindFirstChildOfClass("HumanoidDescription")
	local headBackup
	if head and head:IsA("MeshPart") then
		head.Archivable = true
		headBackup = head:Clone()
		if headBackup then
			headBackup:ClearAllChildren()
		end
	end
	local snap = {
		character = char,
		items = {},
		animations = {},
		headBackup = headBackup,
		headTransparency = head and head:IsA("BasePart") and head.Transparency or nil,
		jumpAnimation = desc and desc.JumpAnimation or nil,
	}
	local animate = char:FindFirstChild("Animate")
	if animate then
		for _, holder in ipairs(animate:GetChildren()) do
			local anim = holder:FindFirstChildWhichIsA("Animation")
			if anim then
				snap.animations[holder.Name] = anim.AnimationId
			end
		end
	end
	snapshot = snap
	return snap
end

local function stashItem(item, snap)
	if not item or not item.Parent or item:GetAttribute("VoltDisguise") then
		return
	end
	local links = {}
	for _, d in ipairs(item:GetDescendants()) do
		if d:IsA("Weld") and d.Part1 then
			links[#links + 1] = {kind = "Weld", obj = d, part1 = d.Part1}
		elseif d:IsA("RigidConstraint") and d.Attachment1 then
			links[#links + 1] = {kind = "RigidConstraint", obj = d, att1 = d.Attachment1}
		end
	end
	snap.items[#snap.items + 1] = {
		instance = item,
		parent = item.Parent,
		links = links,
	}
	pcall(function()
		item.Parent = nil
	end)
end

local function resolveUserId(input)
	local trimmed = tostring(input or ""):match("^%s*(.-)%s*$")
	if trimmed == "" then
		return LocalPlayer.UserId
	end
	local numeric = tonumber(trimmed)
	if numeric then
		return math.floor(numeric)
	end
	local ok, id = pcall(function()
		return Players:GetUserIdFromNameAsync(trimmed)
	end)
	if ok and type(id) == "number" then
		return id
	end
	return LocalPlayer.UserId
end

local function applyHead(char, cloneHead, desc, snap)
	local realHead = char:FindFirstChild("Head")
	if not realHead or not realHead:IsA("BasePart") then
		return
	end
	local isHeadless = headlessIds[desc.Head] == true or (cloneHead and cloneHead:IsA("BasePart") and cloneHead.Transparency >= 0.99)
	if isHeadless then
		realHead.Transparency = 1
		for _, child in ipairs(realHead:GetChildren()) do
			if (child:IsA("Decal") or child:IsA("Texture") or child:IsA("SpecialMesh") or child:IsA("SurfaceAppearance")) and not child:GetAttribute("VoltDisguise") then
				stashItem(child, snap)
			end
		end
		if realHead:IsA("MeshPart") and cloneHead and cloneHead:IsA("MeshPart") then
			pcall(function()
				realHead:ApplyMesh(cloneHead)
			end)
		end
		return
	end

	if cloneHead and cloneHead:IsA("BasePart") then
		realHead.Transparency = cloneHead.Transparency
	end
	if realHead:IsA("MeshPart") and cloneHead and cloneHead:IsA("MeshPart") then
		pcall(function()
			realHead:ApplyMesh(cloneHead)
		end)
	end

	local cloneMesh = cloneHead and cloneHead:FindFirstChildOfClass("SpecialMesh")
	local realMesh = realHead:FindFirstChildOfClass("SpecialMesh")
	if cloneMesh then
		if realMesh and not realMesh:GetAttribute("VoltDisguise") then
			stashItem(realMesh, snap)
		end
		local copyMesh = cloneMesh:Clone()
		copyMesh:SetAttribute("VoltDisguise", true)
		copyMesh.Parent = realHead
	elseif realMesh and not realMesh:GetAttribute("VoltDisguise") then
		stashItem(realMesh, snap)
	end

	local localFace = realHead:FindFirstChild("face") or char:FindFirstChild("face", true)
	local cloneFace = cloneHead and cloneHead:FindFirstChild("face")
	if localFace and not localFace:GetAttribute("VoltDisguise") then
		stashItem(localFace, snap)
	end
	if cloneFace then
		cloneFace:SetAttribute("VoltDisguise", true)
		cloneFace.Parent = realHead
	end
end

local function applyCharacter(char, token)
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return
	end
	local userId = resolveUserId(disguise.Options["Target"]:Get())
	local desc
	repeat
		local ok, result = pcall(function()
			return Players:GetHumanoidDescriptionFromUserIdAsync(userId)
		end)
		if ok and result then
			desc = result
			break
		end
		task.wait(1)
	until not disguise.Enabled or token ~= applyToken or LocalPlayer.Character ~= char

	if not disguise.Enabled or token ~= applyToken or LocalPlayer.Character ~= char or not desc then
		if desc then
			desc:Destroy()
		end
		return
	end

	char.Archivable = true
	local clone = char:Clone()
	clone.Parent = game

	local originalDesc = humanoid:FindFirstChildOfClass("HumanoidDescription")
	if originalDesc and disguise.Options["Keep Scale"]:Get() then
		pcall(function()
			desc.HeightScale = originalDesc.HeightScale
			desc.WidthScale = originalDesc.WidthScale
			desc.DepthScale = originalDesc.DepthScale
			desc.HeadScale = originalDesc.HeadScale
		end)
	end

	for _, child in ipairs(clone:GetChildren()) do
		if child:IsA("Accessory") or child:IsA("ShirtGraphic") or child:IsA("Shirt") or child:IsA("Pants") or child:IsA("CharacterMesh") or child:IsA("BodyColors") then
			child:Destroy()
		end
	end

	local cloneHum = clone:FindFirstChildOfClass("Humanoid")
	if not cloneHum then
		clone:Destroy()
		desc:Destroy()
		return
	end

	if not pcall(function()
		cloneHum:ApplyDescriptionResetAsync(desc)
	end) then
		pcall(function()
			cloneHum:ApplyDescription(desc)
		end)
	end

	if not disguise.Enabled or token ~= applyToken or LocalPlayer.Character ~= char then
		clone:Destroy()
		desc:Destroy()
		return
	end

	local snap = captureSnapshot(char)
	for _, child in ipairs(char:GetChildren()) do
		if isAppearanceItem(child) then
			stashItem(child, snap)
		end
	end

	if childAddedConn then
		childAddedConn:Disconnect()
	end
	childAddedConn = char.ChildAdded:Connect(function(child)
		if disguise.Enabled and token == applyToken and isAppearanceItem(child) then
			task.defer(stashItem, child, snap)
		end
	end)

	if disguise.Options["Copy Animations"]:Get() then
		if originalDesc then
			pcall(function()
				originalDesc.JumpAnimation = desc.JumpAnimation
			end)
		end
		local cloneAnimate = clone:FindFirstChild("Animate")
		local realAnimate = char:FindFirstChild("Animate")
		if cloneAnimate and realAnimate then
			for _, holder in ipairs(cloneAnimate:GetChildren()) do
				local real = realAnimate:FindFirstChild(holder.Name)
				if real then
					local anim = holder:FindFirstChildWhichIsA("Animation")
					local realAnim = real:FindFirstChildWhichIsA("Animation")
					if anim and realAnim then
						realAnim.AnimationId = anim.AnimationId
					end
				end
			end
		end
	end

	for _, child in ipairs(clone:GetChildren()) do
		if child:IsA("Accessory") then
			child:SetAttribute("VoltDisguise", true)
			for _, descObj in ipairs(child:GetDescendants()) do
				if descObj:IsA("Weld") and descObj.Part1 then
					local part = char:FindFirstChild(descObj.Part1.Name)
					if part then
						descObj.Part1 = part
					end
				elseif descObj:IsA("RigidConstraint") and descObj.Attachment1 then
					local att = char:FindFirstChild(descObj.Attachment1.Name, true)
					if att then
						descObj.Attachment1 = att
					end
				end
			end
			child.Parent = char
		elseif child:IsA("ShirtGraphic") or child:IsA("Shirt") or child:IsA("Pants") or child:IsA("BodyColors") or child:IsA("CharacterMesh") then
			child:SetAttribute("VoltDisguise", true)
			child.Parent = char
		end
	end

	applyHead(char, clone:FindFirstChild("Head"), desc, snap)

	if desc.Shirt ~= 0 and not char:FindFirstChildOfClass("Shirt") then
		local shirt = Instance.new("Shirt")
		shirt.ShirtTemplate = "rbxassetid://" .. tostring(desc.Shirt)
		shirt:SetAttribute("VoltDisguise", true)
		shirt.Parent = char
	end
	if desc.Pants ~= 0 and not char:FindFirstChildOfClass("Pants") then
		local pants = Instance.new("Pants")
		pants.PantsTemplate = "rbxassetid://" .. tostring(desc.Pants)
		pants:SetAttribute("VoltDisguise", true)
		pants.Parent = char
	end
	if desc.GraphicTShirt ~= 0 and not char:FindFirstChildOfClass("ShirtGraphic") then
		local graphic = Instance.new("ShirtGraphic")
		graphic.Graphic = "rbxassetid://" .. tostring(desc.GraphicTShirt)
		graphic:SetAttribute("VoltDisguise", true)
		graphic.Parent = char
	end
	if not char:FindFirstChildOfClass("BodyColors") then
		local colors = Instance.new("BodyColors")
		colors.HeadColor3 = desc.HeadColor
		colors.TorsoColor3 = desc.TorsoColor
		colors.LeftArmColor3 = desc.LeftArmColor
		colors.RightArmColor3 = desc.RightArmColor
		colors.LeftLegColor3 = desc.LeftLegColor
		colors.RightLegColor3 = desc.RightLegColor
		colors:SetAttribute("VoltDisguise", true)
		colors.Parent = char
	end

	if originalDesc then
		pcall(function()
			originalDesc:SetEmotes(desc:GetEmotes())
			originalDesc:SetEquippedEmotes(desc:GetEquippedEmotes())
		end)
	end

	clone:ClearAllChildren()
	clone:Destroy()
	desc:Destroy()
end

local function resolveBundleId()
	local choice = disguise.Options["Bundle"]:Get()
	if choice ~= "Custom" and animationBundles[choice] then
		return animationBundles[choice]
	end
	return tonumber(disguise.Options["Bundle ID"]:Get()) or animationBundles.Toy
end

local function applyAnimation(char, token)
	local animate = char:FindFirstChild("Animate")
	if not animate then
		return
	end
	local bundleId = resolveBundleId()
	local data
	repeat
		local ok, result = pcall(function()
			return MarketplaceService:GetProductInfoAsync(bundleId, Enum.InfoType.Bundle)
		end)
		if ok and result then
			data = result
			break
		end
		task.wait(1)
	until not disguise.Enabled or token ~= applyToken or LocalPlayer.Character ~= char

	if not disguise.Enabled or token ~= applyToken or not data or data.BundleType ~= "AvatarAnimations" then
		return
	end

	captureSnapshot(char)
	for _, item in ipairs(data.Items or {}) do
		if item.Type == "Asset" then
			local parts = tostring(item.Name):split(" ")
			local animType = parts[2] and parts[2]:lower() or nil
			if animType and animType ~= "animation" then
				local holder = animate:FindFirstChild(animType)
				if holder then
					local ok, objects = pcall(function()
						return game:GetObjects("rbxassetid://" .. tostring(item.Id))
					end)
					if ok and objects and objects[1] then
						local source = objects[1]:IsA("Animation") and objects[1] or objects[1]:FindFirstChildWhichIsA("Animation", true)
						local target = holder:FindFirstChildWhichIsA("Animation")
						if source and target then
							target.AnimationId = source.AnimationId
						end
					end
				end
			end
		end
	end
end

local function apply()
	applyToken = applyToken + 1
	local token = applyToken
	if childAddedConn then
		childAddedConn:Disconnect()
		childAddedConn = nil
	end
	restoreSnapshot()
	task.spawn(function()
		if not disguise.Enabled then
			return
		end
		local char = LocalPlayer.Character
		if not char then
			return
		end
		char:WaitForChild("Humanoid", 5)
		char:WaitForChild("HumanoidRootPart", 5)
		task.wait(0.2)
		if not disguise.Enabled or token ~= applyToken or LocalPlayer.Character ~= char then
			return
		end
		if disguise.Options["Method"]:Get() == "Character" then
			applyCharacter(char, token)
		else
			applyAnimation(char, token)
		end
	end)
end

local function stopDisguise()
	applyToken = applyToken + 1
	if childAddedConn then
		childAddedConn:Disconnect()
		childAddedConn = nil
	end
	if charAddedConn then
		charAddedConn:Disconnect()
		charAddedConn = nil
	end
	if charRemovingConn then
		charRemovingConn:Disconnect()
		charRemovingConn = nil
	end
	restoreSnapshot()
end

disguise = tab:CreateModule({
	Name = "Disguise",
	Description = "Spoofs your character appearance or animations locally",
	Callback = function(enabled)
		if not enabled then
			stopDisguise()
			return
		end
		if not charAddedConn then
			charAddedConn = LocalPlayer.CharacterAdded:Connect(function()
				if disguise.Enabled then
					apply()
				end
			end)
		end
		if not charRemovingConn then
			charRemovingConn = LocalPlayer.CharacterRemoving:Connect(function()
				clearSnapshotItems()
			end)
		end
		apply()
	end,
})

local targetOption, keepScaleOption, copyAnimOption, bundleOption, bundleIdOption
local function syncVisibility()
	local isChar = disguise.Options["Method"]:Get() == "Character"
	local isCustom = not isChar and disguise.Options["Bundle"]:Get() == "Custom"
	if targetOption then
		targetOption:SetVisible(isChar)
	end
	if keepScaleOption then
		keepScaleOption:SetVisible(isChar)
	end
	if copyAnimOption then
		copyAnimOption:SetVisible(isChar)
	end
	if bundleOption then
		bundleOption:SetVisible(not isChar)
	end
	if bundleIdOption then
		bundleIdOption:SetVisible(isCustom)
	end
end

disguise:AddSegment({
	Name = "Method",
	Options = {"Character", "Animation"},
	Default = "Character",
	Callback = function(value)
		syncVisibility()
		if disguise.Enabled then
			apply()
		end
	end,
})

targetOption = disguise:AddTextBox({
	Name = "Target",
	Description = "Username or UserId to disguise as",
	Default = LocalPlayer.Name,
	Placeholder = "Username or UserId",
	Callback = function()
		if disguise.Enabled then
			apply()
		end
	end,
})

keepScaleOption = disguise:AddToggle({
	Name = "Keep Scale",
	Description = "Keep your original character proportions",
	Default = true,
	Callback = function()
		if disguise.Enabled then
			apply()
		end
	end,
})

copyAnimOption = disguise:AddToggle({
	Name = "Copy Animations",
	Description = "Also copy the target player's animations",
	Default = true,
	Callback = function()
		if disguise.Enabled then
			apply()
		end
	end,
})

bundleOption = disguise:AddDropdown({
	Name = "Bundle",
	Description = "Animation bundle to apply",
	Options = bundleNames,
	Default = "Toy",
	Callback = function()
		syncVisibility()
		if disguise.Enabled then
			apply()
		end
	end,
})

bundleIdOption = disguise:AddTextBox({
	Name = "Bundle ID",
	Description = "Custom Roblox AvatarAnimations bundle ID",
	Default = tostring(animationBundles.Toy),
	Placeholder = "Bundle ID",
	Callback = function()
		if disguise.Enabled then
			apply()
		end
	end,
})

disguise:AddButton({
	Name = "Reapply",
	Description = "Reapply the current disguise",
	Callback = function()
		if disguise.Enabled then
			apply()
		end
	end,
})

syncVisibility()

Volt:OnUnload(stopDisguise)

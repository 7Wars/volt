local core = ...
local tab = core.Legit[1]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")

local LocalPlayer = Players.LocalPlayer

local HeadlessId = 15093053680
local KorbloxId = 139607718
local Reserved = {
	[HeadlessId] = "Headless",
	[134082579] = "Headless",
	[KorbloxId] = "Korblox",
}

local Accessory = {
	[8] = "HatAccessory",
	[41] = "HairAccessory",
	[42] = "FaceAccessory",
	[43] = "NeckAccessory",
	[44] = "ShoulderAccessory",
	[45] = "FrontAccessory",
	[46] = "BackAccessory",
	[47] = "WaistAccessory",
}
local Single = {
	[17] = "Head",
	[79] = "Head",
	[18] = "Face",
	[27] = "Torso",
	[28] = "RightArm",
	[29] = "LeftArm",
	[30] = "LeftLeg",
	[31] = "RightLeg",
	[11] = "Shirt",
	[12] = "Pants",
	[2] = "GraphicTShirt",
	[48] = "ClimbAnimation",
	[50] = "FallAnimation",
	[51] = "IdleAnimation",
	[52] = "JumpAnimation",
	[53] = "RunAnimation",
	[54] = "SwimAnimation",
	[55] = "WalkAnimation",
}

local HeadTypes = {[17] = true, [79] = true, [18] = true}
local LegTypes = {[31] = true}

local larp, headless, headlessMethod, depthOption, korblox, itemList
local items = {}
local infoCache = {}
local syncToken = 0
local refreshToken = 0
local charConn
local feConn
local neckData

local function Notify(text)
	core:Notify("Larp", text, "Warning")
end

local function Humanoid()
	local character = LocalPlayer.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local function FindNeck(character)
	local motor = character:FindFirstChild("Neck", true)
	if motor and motor:IsA("Motor6D") then
		return motor
	end
end

local function RestoreNeck()
	local data = neckData
	neckData = nil
	if not data then
		return
	end
	pcall(function()
		if data.motor.Parent then
			data.motor.C0 = data.c0
		end
		if data.head and data.head.Parent and data.collide ~= nil then
			data.head.CanCollide = data.collide
		end
	end)
end

local function StopFE()
	if feConn then
		feConn:Disconnect()
		feConn = nil
	end
	RestoreNeck()
end

local function StartFE()
	if feConn then
		return
	end
	feConn = RunService.Stepped:Connect(function()
		local character = LocalPlayer.Character
		if not character then
			return
		end
		if neckData and (neckData.character ~= character or not neckData.motor.Parent) then
			neckData = nil
		end
		if not neckData then
			local motor = FindNeck(character)
			if not motor then
				return
			end
			local head = motor.Part1
			neckData = {
				character = character,
				motor = motor,
				c0 = motor.C0,
				head = head,
				collide = head and head.CanCollide,
			}
		end
		local depth = tonumber(depthOption:Get()) or 8
		local target = CFrame.new(0, -depth, 0) * neckData.c0
		if neckData.motor.C0 ~= target then
			neckData.motor.C0 = target
		end
		if neckData.head then
			neckData.head.CanCollide = false
		end
	end)
end

local function SyncFE()
	if larp.Enabled and headless:Get() and headlessMethod:Get() == "FE" then
		StartFE()
	else
		StopFE()
	end
end

local TAG = "VoltLarp"
local state

local function IsAppearanceItem(inst)
	if not inst or inst:GetAttribute(TAG) then
		return false
	end
	return (inst:IsA("Accessory") and not inst:GetAttribute("InvItem") and not inst:GetAttribute("ArmorSlot"))
		or inst:IsA("ShirtGraphic")
		or inst:IsA("Shirt")
		or inst:IsA("Pants")
		or inst:IsA("BodyColors")
		or inst:IsA("CharacterMesh")
end

local function AddToList(desc, property, id)
	local current = desc[property]
	desc[property] = (current ~= nil and current ~= "") and (current .. "," .. id) or tostring(id)
end

local function Stash(item, snap)
	if not item or not item.Parent or item:GetAttribute(TAG) then
		return
	end
	local links = {}
	for _, d in ipairs(item:GetDescendants()) do
		if d:IsA("Weld") and d.Part1 then
			links[#links + 1] = {obj = d, key = "Part1", value = d.Part1}
		elseif d:IsA("RigidConstraint") and d.Attachment1 then
			links[#links + 1] = {obj = d, key = "Attachment1", value = d.Attachment1}
		end
	end
	snap.items[#snap.items + 1] = {instance = item, parent = item.Parent, links = links}
	pcall(function()
		item.Parent = nil
	end)
end

local function Revert()
	local snap = state
	state = nil
	if not snap then
		return
	end
	local character = snap.character
	if character and character.Parent then
		for _, child in ipairs(character:GetDescendants()) do
			if child:GetAttribute(TAG) then
				pcall(function()
					child:Destroy()
				end)
			end
		end
		for _, entry in ipairs(snap.parts) do
			pcall(function()
				if entry.part.Parent then
					entry.part.Transparency = entry.transparency
					if entry.backup then
						entry.part:ApplyMesh(entry.backup)
					end
				end
			end)
		end
		for _, entry in ipairs(snap.items) do
			local inst, parent = entry.instance, entry.parent
			if inst and parent and parent.Parent then
				for _, link in ipairs(entry.links) do
					pcall(function()
						link.obj[link.key] = link.value
					end)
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
	else
		for _, entry in ipairs(snap.items) do
			pcall(function()
				entry.instance:Destroy()
			end)
		end
	end
	for _, entry in ipairs(snap.parts) do
		if entry.backup then
			pcall(function()
				entry.backup:Destroy()
			end)
		end
	end
end

local function BackupPart(part, snap)
	local backup
	if part:IsA("MeshPart") then
		part.Archivable = true
		backup = part:Clone()
		if backup then
			backup:ClearAllChildren()
		end
	end
	snap.parts[#snap.parts + 1] = {part = part, backup = backup, transparency = part.Transparency}
end

local function ApplyHead(character, cloneHead, headlessWanted, snap)
	local realHead = character:FindFirstChild("Head")
	if not realHead or not realHead:IsA("BasePart") then
		return
	end
	BackupPart(realHead, snap)
	local cloneMeshPart = cloneHead and cloneHead:IsA("MeshPart") and realHead:IsA("MeshPart")
	local isHeadless = headlessWanted or (cloneHead and cloneHead:IsA("BasePart") and cloneHead.Transparency >= 0.99)
	if isHeadless then
		realHead.Transparency = 1
		for _, child in ipairs(realHead:GetChildren()) do
			if child:IsA("Decal") or child:IsA("Texture") or child:IsA("SpecialMesh") or child:IsA("SurfaceAppearance") then
				Stash(child, snap)
			end
		end
		if cloneMeshPart then
			pcall(function()
				realHead:ApplyMesh(cloneHead)
			end)
		end
		return
	end
	if cloneHead and cloneHead:IsA("BasePart") then
		realHead.Transparency = cloneHead.Transparency
	end
	if cloneMeshPart then
		pcall(function()
			realHead:ApplyMesh(cloneHead)
		end)
	end
	local cloneMesh = cloneHead and cloneHead:FindFirstChildOfClass("SpecialMesh")
	local realMesh = realHead:FindFirstChildOfClass("SpecialMesh")
	if cloneMesh then
		if realMesh then
			Stash(realMesh, snap)
		end
		local copy = cloneMesh:Clone()
		copy:SetAttribute(TAG, true)
		copy.Parent = realHead
	end
	local realFace = realHead:FindFirstChild("face")
	local cloneFace = cloneHead and cloneHead:FindFirstChild("face")
	if realFace then
		Stash(realFace, snap)
	end
	if cloneFace then
		cloneFace:SetAttribute(TAG, true)
		cloneFace.Parent = realHead
	end
end

local function ApplyBodyParts(character, clone, snap)
	for _, cloneChild in ipairs(clone:GetChildren()) do
		local name = cloneChild.Name
		if name ~= "Head" and name ~= "HumanoidRootPart" and cloneChild:IsA("MeshPart") then
			local real = character:FindFirstChild(name)
			if real and real:IsA("MeshPart")
				and (real.MeshId ~= cloneChild.MeshId or real.TextureID ~= cloneChild.TextureID) then
				BackupPart(real, snap)
				pcall(function()
					real:ApplyMesh(cloneChild)
				end)
				real.Transparency = cloneChild.Transparency
			end
		end
	end
end

local function Transplant(character, clone, snap, includeClothes)
	for _, child in ipairs(character:GetChildren()) do
		if IsAppearanceItem(child) and (includeClothes or child:IsA("CharacterMesh")) then
			Stash(child, snap)
		end
	end
	for _, child in ipairs(clone:GetChildren()) do
		local isMesh = child:IsA("CharacterMesh")
		local isClothes = child:IsA("Accessory") or child:IsA("ShirtGraphic") or child:IsA("Shirt")
			or child:IsA("Pants") or child:IsA("BodyColors")
		if (isMesh or (includeClothes and isClothes)) then
			child:SetAttribute(TAG, true)
			for _, d in ipairs(child:GetDescendants()) do
				if d:IsA("Weld") and d.Part1 then
					local part = character:FindFirstChild(d.Part1.Name)
					if part then
						d.Part1 = part
					end
				elseif d:IsA("RigidConstraint") and d.Attachment1 then
					local attachment = character:FindFirstChild(d.Attachment1.Name, true)
					if attachment then
						d.Attachment1 = attachment
					end
				end
			end
			child.Parent = character
		end
	end
end

local function RestoreAppearance()
	Revert()
end

local function ApplyAppearance(token)
	Revert()
	local character = LocalPlayer.Character
	local humanoid = Humanoid()
	if not humanoid or not character then
		return
	end
	local visualHead = headless:Get() and headlessMethod:Get() == "Visual"
	local wantKorblox = korblox:Get()
	if not (visualHead or wantKorblox or #items > 0) then
		return
	end

	local ok, original = pcall(function()
		return humanoid:GetAppliedDescription()
	end)
	if not ok or not original then
		Notify("Could not read your current avatar")
		return
	end
	local desc = original:Clone()
	local headChanged = false
	if visualHead then
		desc.Head = HeadlessId
		headChanged = true
	end
	if wantKorblox then
		desc.RightLeg = KorbloxId
	end
	for _, item in ipairs(items) do
		if Accessory[item.Type] then
			AddToList(desc, Accessory[item.Type], item.Id)
		elseif Single[item.Type] then
			desc[Single[item.Type]] = item.Id
			if HeadTypes[item.Type] then
				headChanged = true
			end
		end
	end

	character.Archivable = true
	local clone = character:Clone()
	if not clone then
		Notify("Could not copy your character")
		desc:Destroy()
		original:Destroy()
		return
	end
	clone.Parent = game
	for _, child in ipairs(clone:GetChildren()) do
		if child:IsA("Accessory") or child:IsA("ShirtGraphic") or child:IsA("Shirt") or child:IsA("Pants")
			or child:IsA("CharacterMesh") or child:IsA("BodyColors") then
			child:Destroy()
		end
	end
	local cloneHumanoid = clone:FindFirstChildOfClass("Humanoid")
	local applied, err = false, nil
	if cloneHumanoid then
		applied, err = pcall(function()
			cloneHumanoid:ApplyDescriptionResetAsync(desc)
		end)
		if not applied then
			applied, err = pcall(function()
				cloneHumanoid:ApplyDescription(desc)
			end)
		end
	end
	if not applied or token ~= refreshToken or LocalPlayer.Character ~= character or not larp.Enabled then
		if not applied and token == refreshToken then
			Notify("Could not build the avatar: " .. tostring(err or "no humanoid"))
		end
		clone:Destroy()
		desc:Destroy()
		original:Destroy()
		return
	end

	local snap = {character = character, items = {}, parts = {}}
	state = snap
	Transplant(character, clone, snap, #items > 0)
	ApplyBodyParts(character, clone, snap)
	if headChanged then
		ApplyHead(character, clone:FindFirstChild("Head"), visualHead, snap)
	end

	clone:ClearAllChildren()
	clone:Destroy()
	desc:Destroy()
	original:Destroy()
end

local function Ready()
	return larp and headless and headlessMethod and depthOption and korblox and itemList
end

local function Refresh()
	if not Ready() then
		return
	end
	refreshToken = refreshToken + 1
	local token = refreshToken
	task.spawn(function()
		SyncFE()
		if larp.Enabled then
			ApplyAppearance(token)
		end
	end)
end

local function ParseId(text)
	text = tostring(text)
	if text:find("/bundles/", 1, true) then
		return nil, "bundles are not supported, use a single item"
	end
	local id = text:match("catalog/(%d+)") or text:match("library/(%d+)") or text:match("rbxassetid://(%d+)") or text:match("^%s*(%d+)%s*$")
	id = tonumber(id)
	if not id then
		return nil, "not a catalog link or id"
	end
	return id
end

local function Resolve(id)
	if infoCache[id] ~= nil then
		return infoCache[id] or nil
	end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(id, Enum.InfoType.Asset)
	end)
	if ok and type(info) == "table" and info.AssetTypeId then
		infoCache[id] = {Type = info.AssetTypeId, Name = tostring(info.Name or id)}
	else
		infoCache[id] = false
	end
	return infoCache[id] or nil
end

local function SlotConflict(assetType)
	if headless:Get() and HeadTypes[assetType] then
		return "Headless"
	end
	if korblox:Get() and LegTypes[assetType] then
		return "Korblox"
	end
end

local function HasItemOfTypes(types)
	for _, item in ipairs(items) do
		if types[item.Type] then
			return item
		end
	end
end

local function Sync(values)
	if not Ready() then
		return
	end
	syncToken = syncToken + 1
	local token = syncToken
	task.spawn(function()
		local accepted, resolved, rejected = {}, {}, false
		for _, entry in ipairs(values) do
			local id, reason = ParseId(entry)
			local item
			if id then
				if Reserved[id] then
					reason = "use the " .. Reserved[id] .. " toggle for that one"
				else
					item = Resolve(id)
					if not item then
						reason = "could not load that item"
					elseif not (Accessory[item.Type] or Single[item.Type]) then
						reason = "that item type is not supported"
					else
						local owner = SlotConflict(item.Type)
						if owner then
							reason = owner .. " is enabled, turn it off to use " .. item.Name
						end
					end
				end
			end
			if token ~= syncToken then
				return
			end
			if reason then
				rejected = true
				Notify(reason)
			else
				accepted[#accepted + 1] = entry
				resolved[#resolved + 1] = {Id = id, Type = item.Type, Name = item.Name}
			end
		end
		items = resolved
		if rejected then
			itemList:Set(accepted, true)
		end
		Refresh()
	end)
end

local function Start()
	if not charConn then
		charConn = LocalPlayer.CharacterAdded:Connect(function()
			state = nil
			StopFE()
			task.spawn(function()
				local loaded = false
				local conn = LocalPlayer.CharacterAppearanceLoaded:Connect(function()
					loaded = true
				end)
				local waited = 0
				while not loaded and waited < 6 do
					task.wait(0.1)
					waited = waited + 0.1
				end
				conn:Disconnect()
				if larp.Enabled then
					Refresh()
				end
			end)
		end)
	end
	Sync(itemList:Get())
end

local function Stop()
	if charConn then
		charConn:Disconnect()
		charConn = nil
	end
	refreshToken = refreshToken + 1
	StopFE()
	task.spawn(RestoreAppearance)
end

larp = tab:CreateModule({
	Name = "Larp",
	Description = "Fake headless, Korblox and catalog items on your avatar",
	Default = false,
	Callback = function(enabled)
		if enabled then
			Start()
		else
			Stop()
		end
	end,
})

headless = larp:AddToggle({
	Name = "Headless",
	Description = "Gives you the headless head",
	Default = false,
	Callback = function(value)
		if value and Ready() then
			local clash = HasItemOfTypes(HeadTypes)
			if clash then
				headless:Set(false, true)
				Notify("Remove " .. clash.Name .. " from the list first, it uses the head slot")
				return
			end
		end
		Refresh()
	end,
})

headlessMethod = larp:AddSegment({
	Name = "Headless Method",
	Options = {"Visual", "FE"},
	Default = "Visual",
	Callback = function(value)
		if depthOption then
			depthOption:SetVisible(value == "FE")
		end
		Refresh()
	end,
})

depthOption = larp:AddSlider({
	Name = "Depth",
	Description = "FE only: how far under the ground your head goes",
	Min = 3,
	Max = 30,
	Step = 1,
	Default = 8,
	Callback = function() end,
})

korblox = larp:AddToggle({
	Name = "Korblox",
	Description = "Gives you the Korblox right leg",
	Default = false,
	Callback = function(value)
		if value and Ready() then
			local clash = HasItemOfTypes(LegTypes)
			if clash then
				korblox:Set(false, true)
				Notify("Remove " .. clash.Name .. " from the list first, it uses the right leg slot")
				return
			end
		end
		Refresh()
	end,
})

itemList = larp:AddTextList({
	Name = "Items",
	Description = "Catalog links or IDs: accessories, body parts, clothing",
	Default = {},
	Placeholder = "Add catalog link or ID...",
	Callback = function(values)
		Sync(values)
	end,
})

depthOption:SetVisible(headlessMethod:Get() == "FE")

if core.Volt and core.Volt.OnUnload then
	core.Volt:OnUnload(Stop)
end

if larp.Enabled then
	Start()
end
local core, tab = ...
local RunService = game:GetService("RunService")

local targeting = core.Targeting
local hitboxes
local connection
local playersOption
local npcsOption
local partOption
local expandOption
local modified = {}

local function restorePart(part, originalSize)
	if part and part.Parent then
		pcall(function()
			part.Size = originalSize
		end)
	end
end

local function restoreAll()
	for part, originalSize in pairs(modified) do
		restorePart(part, originalSize)
	end
	table.clear(modified)
end

local function getPart(info, name)
	local character = info and info.Character
	if not character then
		return nil
	end
	if name == "Head" then
		return character:FindFirstChild("Head")
	end
	return info.Root or character:FindFirstChild("HumanoidRootPart")
end

local function updateHitboxes()
	local seen = {}
	local list = targeting.List({
		Range = math.huge,
		Limit = 0,
		Players = playersOption.Value,
		NPCs = npcsOption.Value,
		TeamCheck = false,
		IgnoreFriends = false,
		IgnoreVoltFriends = false,
		IgnoreForceField = false,
		IgnoreInvisible = false,
		WallCheck = false,
		Fov = 0,
	})
	local partName = partOption.Value
	local expand = expandOption.Value

	for _, info in ipairs(list) do
		local part = getPart(info, partName)
		if part and part:IsA("BasePart") then
			local originalSize = modified[part]
			if not originalSize then
				originalSize = part.Size
				modified[part] = originalSize
			end
			seen[part] = true
			part.Size = originalSize + Vector3.new(expand, expand, expand)
		end
	end

	for part, originalSize in pairs(modified) do
		if not seen[part] or not part.Parent then
			restorePart(part, originalSize)
			modified[part] = nil
		end
	end
end

hitboxes = tab:CreateModule({
	Name = "HitBoxes",
	Description = "Expands the selected character part sizes",
	NoAlert = true,
	Callback = function(enabled)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if not enabled then
			restoreAll()
			return
		end
		updateHitboxes()
		connection = RunService.Heartbeat:Connect(updateHitboxes)
	end,
})

playersOption = hitboxes:AddToggle({
	Name = "Players",
	Description = "Expand player hitboxes",
	Default = true,
})

npcsOption = hitboxes:AddToggle({
	Name = "NPCs",
	Description = "Expand NPC hitboxes",
	Default = false,
})

partOption = hitboxes:AddDropdown({
	Name = "Part",
	Options = {"RootPart", "Head"},
	Default = "RootPart",
	Callback = function(value)
		hitboxes:SetSuffix(value)
	end,
})

expandOption = hitboxes:AddSlider({
	Name = "Expand Amount",
	Description = "Extra size added to each side of the selected part",
	Min = 0,
	Max = 2,
	Default = 1,
	Step = 0.1,
	Decimals = 1,
	Suffix = " studs",
})
local core, tab = ...
local Players = game:GetService("Players")

local LocalPlayer = Players.LocalPlayer
local targeting = core.Targeting
local range
local modeOption
local playerOption
local npcOption
local rangeOption
local chanceOption
local generation = 0
local modified = {}
local random = Random.new()

local function getToolPart()
	local containers = {}
	local character = LocalPlayer.Character
	local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
	if character then
		containers[#containers + 1] = character
	end
	if backpack then
		containers[#containers + 1] = backpack
	end
	for _, container in ipairs(containers) do
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Tool") then
				local transmitter = child:FindFirstChildWhichIsA("TouchTransmitter", true)
				local part = transmitter and transmitter.Parent
				if part and part:IsA("BasePart") then
					return part
				end
			end
		end
	end
end

local function restorePart(part, state)
	if part and part.Parent then
		pcall(function()
			part.Size = state.Size
			part.Massless = state.Massless
		end)
	end
end

local function restoreAll()
	for part, state in pairs(modified) do
		restorePart(part, state)
	end
	table.clear(modified)
end

local function targetCharacters()
	local characters = {}
	for _, info in ipairs(targeting.List({
		Range = math.huge,
		Limit = 0,
		Players = playerOption.Value,
		NPCs = npcOption.Value,
		TeamCheck = false,
		IgnoreFriends = false,
		IgnoreVoltFriends = false,
		IgnoreForceField = false,
		IgnoreInvisible = false,
		WallCheck = false,
		Fov = 0,
	})) do
		if info.Character then
			characters[#characters + 1] = info.Character
		end
	end
	return characters
end

local function updateRange()
	if not range.Enabled then
		return
	end
	local part = getToolPart()
	if not part then
		restoreAll()
		return
	end

	if modeOption.Value == "Tool" then
		for existing, state in pairs(modified) do
			if existing ~= part then
				restorePart(existing, state)
				modified[existing] = nil
			end
		end
		local state = modified[part]
		if not state then
			state = {Size = part.Size, Massless = part.Massless}
			modified[part] = state
		end
		part.Size = state.Size + Vector3.new(0, 0, rangeOption.Value)
		part.Massless = true
		return
	end

	restoreAll()
	local transmitter = part:FindFirstChildWhichIsA("TouchTransmitter", true)
	if not transmitter or type(firetouchinterest) ~= "function" then
		return
	end
	local overlay = OverlapParams.new()
	overlay.FilterType = Enum.RaycastFilterType.Include
	overlay.FilterDescendantsInstances = targetCharacters()
	local parts = workspace:GetPartBoundsInBox(
		part.CFrame * CFrame.new(0, 0, rangeOption.Value / 2),
		part.Size + Vector3.new(0, 0, rangeOption.Value),
		overlay
	)
	for _, targetPart in ipairs(parts) do
		if random:NextNumber(0, 100) <= chanceOption.Value then
			pcall(function()
				firetouchinterest(part, targetPart, 1)
				firetouchinterest(part, targetPart, 0)
			end)
		else
			task.wait(0.2)
		end
	end
end

range = tab:CreateModule({
	Name = "Range",
	Description = "Extends tool attack range using touch checks or a resized tool part",
	NoAlert = true,
	Callback = function(enabled)
		generation = generation + 1
		local mine = generation
		if not enabled then
			restoreAll()
			return
		end
		task.spawn(function()
			while range.Enabled and mine == generation do
				updateRange()
				task.wait()
			end
			if mine == generation then
				restoreAll()
			end
		end)
	end,
})

playerOption = range:AddToggle({
	Name = "Players",
	Description = "Include players in touch checks",
	Default = true,
})

npcOption = range:AddToggle({
	Name = "NPCs",
	Description = "Include NPCs when NPC tracking is enabled in Targets",
	Default = false,
})

modeOption = range:AddDropdown({
	Name = "Mode",
	Description = "TouchInterest checks nearby target parts. Tool expands the equipped tool part",
	Options = {"TouchInterest", "Tool"},
	Default = "TouchInterest",
	Callback = function(value)
		range:SetSuffix(value)
		if chanceOption then
			chanceOption:SetVisible(value == "TouchInterest")
		end
		if value ~= "Tool" then
			restoreAll()
		end
	end,
})

rangeOption = range:AddSlider({
	Name = "Range",
	Min = 0,
	Max = 2,
	Default = 1,
	Step = 0.1,
	Decimals = 1,
	Suffix = " studs",
})

chanceOption = range:AddSlider({
	Name = "Chance",
	Min = 0,
	Max = 100,
	Default = 100,
	Step = 1,
	Decimals = 0,
	Suffix = "%",
})
chanceOption:SetVisible(modeOption.Value == "TouchInterest")
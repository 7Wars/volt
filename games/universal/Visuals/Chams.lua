local core, tab = ...
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local targeting = core.Targeting
local LocalPlayer = Players.LocalPlayer
local folder = Instance.new("Folder")
folder.Name = "VoltChams"
folder.Parent = (gethui and gethui()) or game:GetService("CoreGui")
local references = {}
local connection
local elapsed = 0
local chams
local function isCustomTeammate(player)
	if not player or player == LocalPlayer then
		return false
	end
	local ownValue = LocalPlayer:FindFirstChild("TeamValue")
	local theirValue = player:FindFirstChild("TeamValue")
	if ownValue and theirValue and ownValue.Value == theirValue.Value then
		return true
	end
	local ownStats = LocalPlayer:FindFirstChild("Leaderstats")
	local theirStats = player:FindFirstChild("Leaderstats")
	local ownTeam = ownStats and ownStats:FindFirstChild("Team")
	local theirTeam = theirStats and theirStats:FindFirstChild("Team")
	if ownTeam and theirTeam and ownTeam.Value == theirTeam.Value then
		return true
	end
	return LocalPlayer.TeamColor == player.TeamColor and LocalPlayer.TeamColor ~= BrickColor.new("White")
end
local function clear(model)
	local objects = references[model]
	if not objects then return end
	for _, object in objects do
		object:Destroy()
	end
	references[model] = nil
end
local function clearAll()
	for model in references do
		clear(model)
	end
end
local function build(model)
	clear(model)
	local objects = {}
	local fillColor = chams.Options["Color"]:Get()
	local fillTransparency = chams.Options["Transparency"]:Get()
	if chams.Options["Mode"]:Get() == "Highlight" then
		local highlight = Instance.new("Highlight")
		highlight.Adornee = model
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.FillColor = fillColor
		highlight.OutlineColor = chams.Options["Outline Color"]:Get()
		highlight.FillTransparency = fillTransparency
		highlight.OutlineTransparency = chams.Options["Outline Transparency"]:Get()
		highlight.Parent = folder
		table.insert(objects, highlight)
	else
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") and (part.Name:find("Arm") or part.Name:find("Leg") or part.Name:find("Hand") or part.Name:find("Foot") or part.Name:find("Feet") or part.Name:find("Torso") or part.Name == "Head") then
				local adornment = Instance.new(part.Name == "Head" and "SphereHandleAdornment" or "BoxHandleAdornment")
				if part.Name == "Head" then
					adornment.Radius = 0.75
				else
					adornment.Size = part.Size
				end
				adornment.AlwaysOnTop = true
				adornment.Adornee = part
				adornment.ZIndex = 0
				adornment.Transparency = fillTransparency
				adornment.Color3 = fillColor
				adornment.Parent = folder
				table.insert(objects, adornment)
			end
		end
	end
	references[model] = objects
end
local function buildQuery(teamCheck)
	local sync = core.TargetSync
	local query = {}
	if sync then
		for key, value in pairs(sync.Query) do
			query[key] = value
		end
	end
	query.Range = 0
	if sync and chams.Options["Target Range"]:Get() then
		query.Range = sync.Reach() or 0
	end
	query.Priority = "Distance"
	query.TeamCheck = teamCheck
	return query
end
local function update()
	local seen = {}
	local teamCheck = chams.Options["Team Check"]:Get()
	local list = targeting.List(buildQuery(teamCheck))
	for _, info in ipairs(list) do
		if info.Character and (not teamCheck or not isCustomTeammate(info.Player)) then
			seen[info.Character] = true
			if not references[info.Character] then
				build(info.Character)
			end
		end
	end
	for model in references do
		if not seen[model] then
			clear(model)
		end
	end
end
local function refresh()
	if not chams or not chams.Enabled then return end
	clearAll()
	update()
end
chams = tab:CreateModule({
	Name = "Chams",
	Description = "Render players through walls",
	Suffix = "Highlight",
	Default = false,
	Callback = function(enabled)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		clearAll()
		if not enabled then return end
		elapsed = 0
		connection = RunService.Heartbeat:Connect(function(deltaTime)
			elapsed += deltaTime
			if elapsed < 0.1 then return end
			elapsed = 0
			update()
		end)
	end,
})
chams:AddDropdown({
	Name = "Mode",
	Description = "Highlight uses a Highlight instance, BoxHandles draws boxes on body parts",
	Options = { "Highlight", "BoxHandles" },
	Default = "Highlight",
	Callback = function(value)
		if chams then
			chams:SetSuffix(value)
			local options = chams.Options
			if options["Outline Color"] then
				options["Outline Color"]:SetVisible(value == "Highlight")
			end
			if options["Outline Transparency"] then
				options["Outline Transparency"]:SetVisible(value == "Highlight")
			end
			refresh()
		end
	end,
})
chams:AddToggle({
	Name = "Target Range",
	Description = "Only players inside the Targets module reach. Also follows its wall check and filters",
	Default = true,
})
chams:AddToggle({
	Name = "Team Check",
	Description = "Ignore teammates, including custom team systems",
	Default = false,
})
chams:AddColorPicker({
	Name = "Color",
	Description = "Fill color",
	Default = Color3.fromRGB(70, 119, 255),
	Callback = function()
		refresh()
	end,
})
chams:AddColorPicker({
	Name = "Outline Color",
	Description = "Outline color (Highlight mode only)",
	Default = Color3.fromRGB(255, 255, 255),
	Callback = function()
		refresh()
	end,
})
chams:AddSlider({
	Name = "Transparency",
	Description = "Fill transparency",
	Min = 0,
	Max = 1,
	Default = 0.5,
	Step = 0.05,
	Callback = function()
		refresh()
	end,
})
chams:AddSlider({
	Name = "Outline Transparency",
	Description = "Outline transparency (Highlight mode only)",
	Min = 0,
	Max = 1,
	Default = 0.5,
	Step = 0.05,
	Callback = function()
		refresh()
	end,
})
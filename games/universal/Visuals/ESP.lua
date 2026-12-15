local core, tab = ...

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local Volt = core.Volt
local Theme = Volt.Theme
local LocalPlayer = Players.LocalPlayer

local White = Color3.new(1, 1, 1)
local Black = Color3.new(0, 0, 0)

local Status = {
	Blacklisted = { Text = "BLACKLISTED", Color = Color3.fromRGB(255, 72, 84), Fill = Black },
	Staff = {
		Text = "STAFF MEMBER",
		Color = Color3.fromRGB(255, 64, 64),
		Fill = Color3.fromRGB(255, 64, 64):Lerp(Theme.Window, 0.82),
	},
	Friend = { Text = "FRIEND", Color = Theme.Success, Fill = Theme.Success:Lerp(Theme.Window, 0.82) },
}
local PrivateFallback = Color3.fromRGB(62, 125, 255)
local privateCache = {}

local R15 = {
	{ "Head", "UpperTorso" },
	{ "UpperTorso", "LowerTorso" },
	{ "UpperTorso", "LeftUpperArm" },
	{ "LeftUpperArm", "LeftLowerArm" },
	{ "LeftLowerArm", "LeftHand" },
	{ "UpperTorso", "RightUpperArm" },
	{ "RightUpperArm", "RightLowerArm" },
	{ "RightLowerArm", "RightHand" },
	{ "LowerTorso", "LeftUpperLeg" },
	{ "LeftUpperLeg", "LeftLowerLeg" },
	{ "LeftLowerLeg", "LeftFoot" },
	{ "LowerTorso", "RightUpperLeg" },
	{ "RightUpperLeg", "RightLowerLeg" },
	{ "RightLowerLeg", "RightFoot" },
}
local R6 = {
	{ "Head", "Torso" },
	{ "Torso", "Left Arm" },
	{ "Torso", "Right Arm" },
	{ "Torso", "Left Leg" },
	{ "Torso", "Right Leg" },
}
local FootNames = { "LeftFoot", "RightFoot", "Left Leg", "Right Leg" }

local folder = Instance.new("Folder")
folder.Name = "VoltESP"
folder.Parent = (gethui and gethui()) or CoreGui

local references = {}
local connection
local elapsed = 0
local esp
local cfg = { show = {} }

local function escape(text)
	return (tostring(text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function parseColor(value, fallback)
	if typeof(value) == "Color3" then
		return value
	end
	if type(value) == "string" then
		local ok, color = pcall(Color3.fromHex, value)
		if ok and typeof(color) == "Color3" then
			return color
		end
	end
	return fallback
end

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

local function getStatus(player)
	local blacklist = Volt.Blacklist
	if blacklist then
		local ok, listed = pcall(blacklist.IsBlacklisted, blacklist, player)
		if ok and listed then
			return Status.Blacklisted
		end
	end

	local isStaff = core.IsStaff
	if isStaff then
		local ok, staff = pcall(isStaff, player)
		if ok and staff then
			return Status.Staff
		end
	end

	local whitelist = core.Whitelist
	if whitelist and whitelist.Get then
		local ok, entry = pcall(whitelist.Get, player)
		if ok and entry then
			local tag = tostring(entry.Tag or "")
			local text = (tag == "" or tag:upper() == "VOLT") and "VOLT PRIVATE" or tag:upper()
			local key = text .. "|" .. tostring(entry.Color)
			local cached = privateCache[key]
			if not cached then
				local color = parseColor(entry.Color, PrivateFallback)
				cached = { Text = text, Color = color, Fill = color:Lerp(Theme.Window, 0.82) }
				privateCache[key] = cached
			end
			return cached
		end
	end

	local ok, friend = pcall(function()
		return Volt.Friends:IsFriend(player)
	end)
	if ok and friend then
		return Status.Friend
	end

	return nil
end

local function round(parent, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function rect(parent)
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = White
	frame.Visible = false
	frame.Parent = parent
	return frame
end

local function setRect(frame, x, y, w, h)
	frame.Position = UDim2.fromOffset(math.floor(x), math.floor(y))
	frame.Size = UDim2.fromOffset(math.max(1, math.floor(w)), math.max(1, math.floor(h)))
end

local function line(parent)
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = White
	frame.Visible = false
	frame.Parent = parent
	return frame
end

local function setLine(frame, a, b, thickness)
	local delta = b - a
	frame.Size = UDim2.fromOffset(delta.Magnitude, thickness)
	frame.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
	frame.Rotation = math.deg(math.atan2(delta.Y, delta.X))
end

local function makeLabel(parent, size)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.Size = UDim2.fromOffset(0, 0)
	label.Font = Theme.FontBold
	label.TextSize = size
	label.TextColor3 = Theme.Text
	label.Text = ""
	label.Parent = parent
	return label
end

local function createEntry(player)
	local root = Instance.new("Frame")
	root.Name = "VoltESP"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Size = UDim2.fromScale(1, 1)
	root.Visible = false

	local box = Instance.new("Frame")
	box.Name = "Box"
	box.BorderSizePixel = 0
	box.BackgroundColor3 = White
	box.Parent = root
	local boxStroke = Instance.new("UIStroke")
	boxStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	boxStroke.Parent = box
	local strokeGradient = Instance.new("UIGradient")
	strokeGradient.Rotation = 90
	strokeGradient.Enabled = false
	strokeGradient.Parent = boxStroke
	local fillGradient = Instance.new("UIGradient")
	fillGradient.Rotation = 90
	fillGradient.Enabled = false
	fillGradient.Parent = box

	local corners = {}
	for index = 1, 8 do
		corners[index] = rect(root)
	end

	local healthBack = Instance.new("Frame")
	healthBack.BackgroundColor3 = Black
	healthBack.BackgroundTransparency = 0.35
	healthBack.BorderSizePixel = 0
	healthBack.Visible = false
	healthBack.Parent = root
	local healthFill = Instance.new("Frame")
	healthFill.AnchorPoint = Vector2.new(0, 1)
	healthFill.Position = UDim2.fromScale(0, 1)
	healthFill.Size = UDim2.fromScale(1, 1)
	healthFill.BorderSizePixel = 0
	healthFill.Parent = healthBack

	local chip = Instance.new("Frame")
	chip.AnchorPoint = Vector2.new(0.5, 1)
	chip.AutomaticSize = Enum.AutomaticSize.XY
	chip.Size = UDim2.fromOffset(0, 0)
	chip.BorderSizePixel = 0
	chip.Visible = false
	chip.Parent = root
	round(chip, 4)
	local chipStroke = Instance.new("UIStroke")
	chipStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	chipStroke.Parent = chip
	local chipPad = Instance.new("UIPadding")
	chipPad.PaddingLeft = UDim.new(0, 5)
	chipPad.PaddingRight = UDim.new(0, 5)
	chipPad.PaddingTop = UDim.new(0, 1)
	chipPad.PaddingBottom = UDim.new(0, 1)
	chipPad.Parent = chip
	local chipLabel = makeLabel(chip, 9)

	local info = makeLabel(root, 11)
	info.AnchorPoint = Vector2.new(0.5, 0)
	info.RichText = true
	info.Visible = false

	local bones = {}

	root.Parent = Volt.Hud

	return {
		Player = player,
		Root = root,
		Box = box,
		BoxStroke = boxStroke,
		StrokeGradient = strokeGradient,
		FillGradient = fillGradient,
		Corners = corners,
		HealthBack = healthBack,
		HealthFill = healthFill,
		Chip = chip,
		ChipStroke = chipStroke,
		ChipLabel = chipLabel,
		Info = info,
		Bones = bones,
		Feet = {},
		Status = nil,
		ChipText = "",
	}
end

local function removeEntry(character)
	local entry = references[character]
	if not entry then
		return
	end
	references[character] = nil
	entry.Root:Destroy()
	if entry.Highlight then
		entry.Highlight:Destroy()
	end
end

local function clearAll()
	for character in references do
		removeEntry(character)
	end
end

local function refreshFeet(entry, character)
	table.clear(entry.Feet)
	for _, name in ipairs(FootNames) do
		local part = character:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			entry.Feet[#entry.Feet + 1] = part
		end
	end
end

local function updateEntities()
	local seen = {}
	local teamCheck = esp.Options["Team Check"]:Get()

	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if
			player ~= LocalPlayer
			and humanoid
			and humanoid.Health > 0
			and character:FindFirstChild("Head")
			and character:FindFirstChild("HumanoidRootPart")
		then
			if not teamCheck or not isCustomTeammate(player) then
				seen[character] = true
				local entry = references[character]
				if not entry then
					entry = createEntry(player)
					references[character] = entry
				end
				entry.Status = getStatus(player)
				refreshFeet(entry, character)
			end
		end
	end

	for character in references do
		if not seen[character] then
			removeEntry(character)
		end
	end
end

local function readConfig()
	local options = esp.Options
	table.clear(cfg.show)
	for _, name in ipairs(options["Show"]:Get()) do
		cfg.show[name] = true
	end
	cfg.style = options["Box Style"]:Get()
	cfg.listCheck = options["ListCheck"]:Get()
	cfg.mode = options["Color Mode"]:Get()
	cfg.custom = options["Color"]:Get()
	cfg.gradEnd = options["Gradient Color"]:Get()
	cfg.gradSpeed = options["Gradient Speed"]:Get()
	cfg.fill = options["Fill"]:Get()
	cfg.thickness = math.floor(options["Thickness"]:Get())
	cfg.highlightFill = options["Highlight Fill"]:Get()
	cfg.maxDistance = options["Max Distance"]:Get()
end

local function hideDrawing(entry)
	entry.Root.Visible = false
end

local function render()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end

	readConfig()
	local show = cfg.show
	local thickness = cfg.thickness
	local isGradient = cfg.mode == "Gradient"
	local viewport = camera.ViewportSize
	local cameraPosition = camera.CFrame.Position

	local wave = (math.sin(os.clock() * cfg.gradSpeed * 0.45) + 1) / 2
	local topColor, bottomColor = Volt.Accent, cfg.gradEnd
	local sequence, offset
	if isGradient then
		sequence = ColorSequence.new(Volt.Accent, cfg.gradEnd)
		offset = Vector2.new(0, math.sin(os.clock() * cfg.gradSpeed * 0.45) * 0.5)
		topColor = Volt.Accent:Lerp(cfg.gradEnd, wave)
		bottomColor = cfg.gradEnd:Lerp(Volt.Accent, wave)
	end

	for character, entry in references do
		local player = entry.Player
		local head = character:FindFirstChild("Head")
		local root = character:FindFirstChild("HumanoidRootPart")
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not (head and root and humanoid) then
			hideDrawing(entry)
			continue
		end

		local distance = (cameraPosition - root.Position).Magnitude
		local inRange = distance <= cfg.maxDistance
		local status = cfg.listCheck and entry.Status or nil

		local color
		if status then
			color = status.Color
		elseif cfg.mode == "Team" and player.Team then
			color = player.TeamColor.Color
		elseif cfg.mode == "Custom" then
			color = cfg.custom
		else
			color = Volt.Accent
		end
		local useGradient = isGradient and not status

		if show.Highlight and inRange then
			local highlight = entry.Highlight
			if not highlight then
				highlight = Instance.new("Highlight")
				highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				highlight.Parent = folder
				entry.Highlight = highlight
			end
			highlight.Adornee = character
			highlight.FillColor = useGradient and topColor or color
			highlight.OutlineColor = useGradient and bottomColor or color
			highlight.FillTransparency = cfg.highlightFill
			highlight.OutlineTransparency = 0.15
			highlight.Enabled = true
		elseif entry.Highlight then
			entry.Highlight:Destroy()
			entry.Highlight = nil
		end

		if not inRange then
			hideDrawing(entry)
			continue
		end

		local bottomY = root.Position.Y - 3
		if #entry.Feet > 0 then
			bottomY = math.huge
			for _, foot in ipairs(entry.Feet) do
				bottomY = math.min(bottomY, foot.Position.Y - foot.Size.Y / 2)
			end
		end
		local topPoint = camera:WorldToViewportPoint(head.Position + Vector3.new(0, head.Size.Y / 2 + 0.1, 0))
		local bottomPoint = camera:WorldToViewportPoint(Vector3.new(root.Position.X, bottomY, root.Position.Z))

		if topPoint.Z <= 0 or bottomPoint.Z <= 0 then
			hideDrawing(entry)
			continue
		end

		local height = math.abs(bottomPoint.Y - topPoint.Y)
		local width = height * 0.55
		local x = (topPoint.X + bottomPoint.X) / 2 - width / 2
		local y = math.min(topPoint.Y, bottomPoint.Y)

		if x + width < 0 or x > viewport.X or y + height < 0 or y > viewport.Y or height < 4 then
			hideDrawing(entry)
			continue
		end
		entry.Root.Visible = true

		local box = entry.Box
		setRect(box, x, y, width, height)
		local wantBox = show.Box
		entry.BoxStroke.Enabled = wantBox and cfg.style == "Box"
		entry.BoxStroke.Thickness = thickness
		box.BackgroundTransparency = wantBox and cfg.fill or 1
		box.Visible = wantBox == true

		if useGradient then
			entry.StrokeGradient.Enabled = true
			entry.StrokeGradient.Color = sequence
			entry.StrokeGradient.Offset = offset
			entry.FillGradient.Enabled = true
			entry.FillGradient.Color = sequence
			entry.FillGradient.Offset = offset
			entry.BoxStroke.Color = White
			box.BackgroundColor3 = White
		else
			entry.StrokeGradient.Enabled = false
			entry.FillGradient.Enabled = false
			entry.BoxStroke.Color = color
			box.BackgroundColor3 = color
		end

		local showCorners = wantBox and cfg.style == "Corners"
		local corners = entry.Corners
		if showCorners then
			local lenH = math.clamp(width * 0.3, 4, 18)
			local lenV = math.clamp(height * 0.2, 4, 22)
			local t = thickness
			local top = useGradient and topColor or color
			local bottom = useGradient and bottomColor or color
			local layoutRects = {
				{ x, y, lenH, t, top },
				{ x, y, t, lenV, top },
				{ x + width - lenH, y, lenH, t, top },
				{ x + width - t, y, t, lenV, top },
				{ x, y + height - t, lenH, t, bottom },
				{ x, y + height - lenV, t, lenV, bottom },
				{ x + width - lenH, y + height - t, lenH, t, bottom },
				{ x + width - t, y + height - lenV, t, lenV, bottom },
			}
			for index, data in ipairs(layoutRects) do
				local frame = corners[index]
				setRect(frame, data[1], data[2], data[3], data[4])
				frame.BackgroundColor3 = data[5]
				frame.Visible = true
			end
		else
			for index = 1, 8 do
				corners[index].Visible = false
			end
		end

		local ratio = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)
		local healthColor = Color3.fromHSV(ratio / 2.8, 0.86, 1)
		entry.HealthBack.Visible = show["Health Bar"] == true
		if show["Health Bar"] then
			setRect(entry.HealthBack, x - 6, y, 3, height)
			entry.HealthFill.Size = UDim2.fromScale(1, ratio)
			entry.HealthFill.BackgroundColor3 = healthColor
		end

		local chipVisible = status ~= nil
		entry.Chip.Visible = chipVisible == true
		if chipVisible then
			if entry.ChipText ~= status.Text then
				entry.ChipText = status.Text
				entry.ChipLabel.Text = status.Text
			end
			entry.Chip.Position = UDim2.fromOffset(math.floor(x + width / 2), math.floor(y - 3))
			entry.Chip.BackgroundColor3 = status.Fill
			entry.Chip.BackgroundTransparency = 0.05
			entry.ChipStroke.Color = status.Color
			entry.ChipLabel.TextColor3 = status.Color:Lerp(White, status == Status.Blacklisted and 0 or 0.25)
		end

		local text = ""
		if show.Name then
			text = escape(player.DisplayName)
		end
		if show.Distance then
			local meters = string.format("%dm", math.floor(distance))
			text = text == "" and meters or (text .. "  " .. meters)
		end
		entry.Info.Visible = text ~= ""
		if text ~= "" then
			entry.Info.Text = text
			entry.Info.Position = UDim2.fromOffset(math.floor(x + width / 2), math.floor(y + height + 2))
			entry.Info.TextStrokeTransparency = 0.45
		end

		if show.Skeleton then
			local rig = humanoid.RigType == Enum.HumanoidRigType.R15 and R15 or R6
			local bones = entry.Bones
			for index, pair in ipairs(rig) do
				local frame = bones[index]
				if not frame then
					frame = line(entry.Root)
					bones[index] = frame
				end
				local a = character:FindFirstChild(pair[1])
				local b = character:FindFirstChild(pair[2])
				local drawn = false
				if a and b then
					local pa = camera:WorldToViewportPoint(a.Position)
					local pb = camera:WorldToViewportPoint(b.Position)
					if pa.Z > 0 and pb.Z > 0 then
						setLine(frame, Vector2.new(pa.X, pa.Y), Vector2.new(pb.X, pb.Y), 1)
						frame.BackgroundColor3 = useGradient and topColor:Lerp(bottomColor, index / #rig) or color
						frame.Visible = true
						drawn = true
					end
				end
				if not drawn then
					frame.Visible = false
				end
			end
			for index = #rig + 1, #bones do
				bones[index].Visible = false
			end
		else
			for _, frame in ipairs(entry.Bones) do
				frame.Visible = false
			end
		end
	end
end

local function stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	clearAll()
end

esp = tab:CreateModule({
	Name = "ESP",
	Description = "Boxes, health bars, skeletons and status tags on other players",
	Suffix = "Box",
	Default = false,
	Callback = function(enabled)
		stop()
		if not enabled then
			return
		end

		readConfig()
		elapsed = 1
		connection = RunService.RenderStepped:Connect(function(deltaTime)
			elapsed = elapsed + deltaTime
			if elapsed >= 0.1 then
				elapsed = 0
				readConfig()
				updateEntities()
			end
			render()
		end)
	end,
})

Volt:OnUnload(function()
	stop()
	pcall(function()
		folder:Destroy()
	end)
end)

local function applyVisibility()
	local options = esp.Options
	local modeOption = options["Color Mode"]
	local mode = modeOption and modeOption:Get() or "Theme"
	if options["Color"] then
		options["Color"]:SetVisible(mode == "Custom")
	end
	if options["Gradient Color"] then
		options["Gradient Color"]:SetVisible(mode == "Gradient")
	end
	if options["Gradient Speed"] then
		options["Gradient Speed"]:SetVisible(mode == "Gradient")
	end

	local boxOn = false
	for _, name in ipairs(options["Show"] and options["Show"]:Get() or {}) do
		if name == "Box" then
			boxOn = true
		end
	end
	for _, name in ipairs({ "Box Style", "Fill", "Thickness" }) do
		if options[name] then
			options[name]:SetVisible(boxOn)
		end
	end
end

esp:AddMultiDropdown({
	Name = "Show",
	Description = "Pick what gets drawn. Highlight renders players through walls",
	Options = { "Box", "Health Bar", "Skeleton", "Highlight", "Name", "Distance" },
	Default = { "Box", "Health Bar" },
	Callback = function()
		if esp then
			applyVisibility()
		end
	end,
})

esp:AddToggle({
	Name = "ListCheck",
	Description = "Marks blacklisted, staff, Volt private and friend players with a tag and their own color",
	Default = true,
})

esp:AddDropdown({
	Name = "Box Style",
	Description = "Full box or just the corners",
	Options = { "Box", "Corners" },
	Default = "Box",
	Callback = function(value)
		if esp then
			esp:SetSuffix(value)
		end
	end,
})

esp:AddDropdown({
	Name = "Color Mode",
	Description = "Theme follows the menu accent, Gradient blends accent into a second color, Team uses team colors",
	Options = { "Theme", "Gradient", "Team", "Custom" },
	Default = "Theme",
	Callback = function()
		if esp then
			applyVisibility()
		end
	end,
})

esp:AddColorPicker({
	Name = "Color",
	Description = "Color of the boxes, skeleton and highlight",
	Default = Color3.fromRGB(62, 125, 255),
})

esp:AddColorPicker({
	Name = "Gradient Color",
	Description = "Second color of the gradient (the first one is the menu accent)",
	Default = Volt.GradientColor or Color3.fromRGB(140, 180, 255),
})

esp:AddSlider({
	Name = "Gradient Speed",
	Description = "How fast the gradient moves",
	Min = 0,
	Max = 10,
	Step = 0.5,
	Default = 3,
})

esp:AddSlider({
	Name = "Fill",
	Description = "Transparency of the box fill, 1 is empty",
	Min = 0,
	Max = 1,
	Default = 0.9,
	Step = 0.05,
})

esp:AddSlider({
	Name = "Thickness",
	Description = "Line thickness of the box and corners",
	Min = 1,
	Max = 3,
	Default = 1,
	Step = 1,
})

esp:AddSlider({
	Name = "Highlight Fill",
	Description = "Transparency of the Highlight fill",
	Min = 0,
	Max = 1,
	Default = 0.75,
	Step = 0.05,
})

esp:AddSlider({
	Name = "Max Distance",
	Description = "Players farther than this are not drawn",
	Min = 50,
	Max = 500,
	Step = 10,
	Default = math.huge,
	Suffix = " studs",
	Special = { Value = math.huge, Label = "Inf" },
})

esp:AddToggle({
	Name = "Team Check",
	Description = "Ignore teammates, including custom team systems",
	Default = false,
})

applyVisibility()
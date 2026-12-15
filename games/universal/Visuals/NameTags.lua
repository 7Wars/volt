local core, tab = ...

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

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

local PAD, GAP = 5, 5
local ITEM, ITEM_GAP = 16, 2
local NAME_SIZE, INFO_SIZE, CHIP_SIZE = 12, 10, 9
local CHIP_H = 13

local references = {}
local connection
local elapsed = 0
local nametags
local cfg = { show = {} }

local function rich(color)
	return string.format(
		"rgb(%d,%d,%d)",
		math.floor(color.R * 255 + 0.5),
		math.floor(color.G * 255 + 0.5),
		math.floor(color.B * 255 + 0.5)
	)
end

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

local function collectItems(player, character, limit)
	local list, sig = {}, {}
	local function add(tool, held)
		if #list >= limit then
			return
		end
		list[#list + 1] = { Name = tool.Name, Icon = tool.TextureId, Held = held }
		sig[#sig + 1] = tool.Name .. (held and "*" or "") .. tool.TextureId
	end

	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Tool") then
			add(child, true)
		end
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		for _, child in ipairs(backpack:GetChildren()) do
			if child:IsA("Tool") then
				add(child, false)
			end
		end
	end
	return list, table.concat(sig, ";")
end

local function measure(label, text)
	if text == "" then
		return 0, 0
	end
	local bounds = label.TextBounds
	local width, height = bounds.X, bounds.Y

	local plain = text:gsub("<[^>]+>", "")
	plain = plain:gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&amp;", "&")
	local ok, size = pcall(TextService.GetTextSize, TextService, plain, label.TextSize, label.Font, Vector2.new(1000, 100))
	if ok then
		width = math.max(width, size.X)
		height = math.max(height, size.Y)
	end

	if height <= 0 then
		height = label.TextSize
	end
	return math.ceil(width) + 2, math.ceil(height)
end

local function makeLabel(parent, font, size, color)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = font
	label.TextSize = size
	label.TextColor3 = color
	label.RichText = true
	label.Text = ""
	label.TextWrapped = false
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.Size = UDim2.fromOffset(0, 0)
	label.Parent = parent
	return label
end

local function round(parent, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = parent
	return corner
end

local function makeSlot(parent)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(ITEM, ITEM)
	frame.BackgroundColor3 = Theme.Element
	frame.BorderSizePixel = 0
	frame.Visible = false
	round(frame, UDim.new(0, 3))

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.Color = Theme.Stroke
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = frame

	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Position = UDim2.fromOffset(1, 1)
	image.Size = UDim2.new(1, -2, 1, -2)
	image.ScaleType = Enum.ScaleType.Fit
	image.Visible = false
	image.Parent = frame

	local letter = Instance.new("TextLabel")
	letter.BackgroundTransparency = 1
	letter.Size = UDim2.fromScale(1, 1)
	letter.Font = Theme.FontBold
	letter.TextSize = 10
	letter.TextColor3 = Theme.SubText
	letter.Text = ""
	letter.Parent = frame

	frame.Parent = parent
	return { Frame = frame, Stroke = stroke, Image = image, Letter = letter }
end

local function createTag(player)
	local holder = Instance.new("Frame")
	holder.Name = "VoltNameTag"
	holder.AnchorPoint = Vector2.new(0.5, 1)
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.Size = UDim2.fromOffset(60, 30)
	holder.Visible = false

	local scale = Instance.new("UIScale")
	scale.Parent = holder

	local chip = Instance.new("Frame")
	chip.Name = "Chip"
	chip.AnchorPoint = Vector2.new(0.5, 0)
	chip.BorderSizePixel = 0
	chip.Visible = false
	chip.Parent = holder
	round(chip, UDim.new(0, 4))
	local chipStroke = Instance.new("UIStroke")
	chipStroke.Thickness = 1
	chipStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	chipStroke.Parent = chip
	local chipLabel = makeLabel(chip, Theme.FontBold, CHIP_SIZE, White)
	chipLabel.TextXAlignment = Enum.TextXAlignment.Center

	local card = Instance.new("Frame")
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(0.5, 0)
	card.BackgroundColor3 = Theme.Card
	card.BackgroundTransparency = 0.12
	card.BorderSizePixel = 0
	card.Parent = holder
	round(card, UDim.new(0, 6))

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = card
	local gradient = Instance.new("UIGradient")
	gradient.Enabled = false
	gradient.Parent = stroke

	local avatar = Instance.new("ImageLabel")
	avatar.Name = "Avatar"
	avatar.BackgroundColor3 = Theme.Element
	avatar.BorderSizePixel = 0
	avatar.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48", player.UserId)
	avatar.Visible = false
	avatar.Parent = card
	round(avatar, UDim.new(1, 0))

	local nameLabel = makeLabel(card, Theme.FontBold, NAME_SIZE, Theme.Text)
	local infoLabel = makeLabel(card, Theme.FontMed, INFO_SIZE, Theme.SubText)

	local items = Instance.new("Frame")
	items.Name = "Items"
	items.BackgroundTransparency = 1
	items.Visible = false
	items.Parent = card

	local barBack = Instance.new("Frame")
	barBack.Name = "BarBack"
	barBack.BackgroundColor3 = Theme.Track
	barBack.BorderSizePixel = 0
	barBack.Visible = false
	barBack.Parent = card
	round(barBack, UDim.new(1, 0))
	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.fromScale(1, 1)
	barFill.BorderSizePixel = 0
	barFill.Parent = barBack
	round(barFill, UDim.new(1, 0))

	holder.Parent = Volt.Hud

	return {
		Player = player,
		Holder = holder,
		Scale = scale,
		Chip = chip,
		ChipStroke = chipStroke,
		ChipLabel = chipLabel,
		Card = card,
		Stroke = stroke,
		Gradient = gradient,
		Avatar = avatar,
		NameLabel = nameLabel,
		InfoLabel = infoLabel,
		Items = items,
		Slots = {},
		BarBack = barBack,
		BarFill = barFill,
		ItemList = {},
		ItemSig = "",
		Key = "",
		Settle = 0,
		CardW = 0,
	}
end

local function removeTag(character)
	local tag = references[character]
	if not tag then
		return
	end
	references[character] = nil
	tag.Holder:Destroy()
end

local function clearAll()
	for character in references do
		removeTag(character)
	end
end

local function applyItems(tag, list)
	local pool = tag.Slots
	for index, item in ipairs(list) do
		local slot = pool[index]
		if not slot then
			slot = makeSlot(tag.Items)
			pool[index] = slot
		end
		slot.Frame.Visible = true
		slot.Frame.Position = UDim2.fromOffset((index - 1) * (ITEM + ITEM_GAP), 0)
		local hasIcon = type(item.Icon) == "string" and item.Icon ~= ""
		slot.Image.Image = hasIcon and item.Icon or ""
		slot.Image.Visible = hasIcon
		slot.Letter.Visible = not hasIcon
		slot.Letter.Text = item.Name:sub(1, 1):upper()
		slot.Stroke.Color = item.Held and Volt.Accent or Theme.Stroke
	end
	for index = #list + 1, #pool do
		pool[index].Frame.Visible = false
	end
end

local function layout(tag, v)
	local nameLabel, infoLabel = tag.NameLabel, tag.InfoLabel
	local nameW, nameH, infoW, infoH = 0, 0, 0, 0

	nameLabel.Visible = v.nameText ~= nil
	if v.nameText then
		nameLabel.Text = v.nameText
		nameW, nameH = measure(nameLabel, v.nameText)
		nameLabel.Size = UDim2.fromOffset(nameW, nameH)
		nameLabel.TextColor3 = v.status and v.status.Color:Lerp(White, 0.3) or Theme.Text
	end

	infoLabel.Visible = v.infoText ~= ""
	if v.infoText ~= "" then
		infoLabel.Text = v.infoText
		infoW, infoH = measure(infoLabel, v.infoText)
		infoLabel.Size = UDim2.fromOffset(infoW, infoH)
	end

	local textW = math.max(nameW, infoW)
	local textH = nameH + infoH + ((nameH > 0 and infoH > 0) and 1 or 0)
	local avatarSize = v.avatar and math.clamp(textH, 22, 30) or 0
	local blockH = math.max(textH, avatarSize)
	local blockW = (v.avatar and (avatarSize + (textW > 0 and GAP or 0)) or 0) + textW

	local count = #v.items
	local itemsW = count > 0 and (count * ITEM + (count - 1) * ITEM_GAP) or 0

	local cardW = math.max(34, math.max(blockW, itemsW) + PAD * 2)
	local blockX = math.floor((cardW - blockW) / 2)
	local y = 4

	tag.Avatar.Visible = v.avatar
	if v.avatar then
		tag.Avatar.Size = UDim2.fromOffset(avatarSize, avatarSize)
		tag.Avatar.Position = UDim2.fromOffset(blockX, y + math.floor((blockH - avatarSize) / 2))
	end

	local textX = blockX + (v.avatar and (avatarSize + (textW > 0 and GAP or 0)) or 0)
	local textY = y + math.floor((blockH - textH) / 2)
	nameLabel.Position = UDim2.fromOffset(textX, textY)
	infoLabel.Position = UDim2.fromOffset(textX, textY + nameH + (nameH > 0 and 1 or 0))
	y = y + blockH

	tag.Items.Visible = count > 0
	if count > 0 then
		y = y + 3
		tag.Items.Position = UDim2.fromOffset(math.floor((cardW - itemsW) / 2), y)
		tag.Items.Size = UDim2.fromOffset(itemsW, ITEM)
		applyItems(tag, v.items)
		y = y + ITEM
	else
		applyItems(tag, {})
	end

	tag.BarBack.Visible = v.bar
	if v.bar then
		y = y + 3
		tag.BarBack.Position = UDim2.fromOffset(PAD, y)
		tag.BarBack.Size = UDim2.fromOffset(cardW - PAD * 2, 2)
		y = y + 2
	end

	local cardH = y + 4
	tag.CardW = cardW

	local chipW, chipY = 0, 0
	if v.status then
		tag.ChipLabel.Text = v.status.Text
		local tw, th = measure(tag.ChipLabel, v.status.Text)
		chipW = tw + 10
		tag.ChipLabel.Size = UDim2.fromOffset(tw, th)
		tag.ChipLabel.Position = UDim2.fromOffset(5, math.floor((CHIP_H - th) / 2))
		tag.Chip.Size = UDim2.fromOffset(chipW, CHIP_H)
		tag.Chip.BackgroundColor3 = v.status.Fill
		tag.Chip.BackgroundTransparency = 0.05
		tag.ChipStroke.Color = v.status.Color
		tag.ChipLabel.TextColor3 = v.status.Color:Lerp(White, v.status == Status.Blacklisted and 0 or 0.25)
		chipY = CHIP_H + 2
	end
	tag.Chip.Visible = v.status ~= nil

	local holderW = math.max(cardW, chipW)
	tag.Holder.Size = UDim2.fromOffset(holderW, chipY + cardH)
	tag.Chip.Position = UDim2.new(0.5, 0, 0, 0)
	tag.Card.Position = UDim2.new(0.5, 0, 0, chipY)
	tag.Card.Size = UDim2.fromOffset(cardW, cardH)
end

local function updateEntities()
	local seen = {}
	local options = nametags.Options
	local teamCheck = options["Team Check"]:Get()
	local wantItems = cfg.show.Items
	local limit = options["Max Items"]:Get()

	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if player ~= LocalPlayer and humanoid and humanoid.Health > 0 and character:FindFirstChild("Head") then
			if not teamCheck or not isCustomTeammate(player) then
				seen[character] = true
				local tag = references[character]
				if not tag then
					tag = createTag(player)
					references[character] = tag
				end
				tag.Status = getStatus(player)
				if wantItems then
					tag.ItemList, tag.ItemSig = collectItems(player, character, limit)
				else
					tag.ItemList, tag.ItemSig = {}, ""
				end
			end
		end
	end

	for character in references do
		if not seen[character] then
			removeTag(character)
		end
	end
end

local function readConfig()
	local options = nametags.Options
	table.clear(cfg.show)
	for _, name in ipairs(options["Show"]:Get()) do
		cfg.show[name] = true
	end
	cfg.listCheck = options["ListCheck"]:Get()
	cfg.mode = options["Color Mode"]:Get()
	cfg.custom = options["Color"]:Get()
	cfg.gradEnd = options["Gradient Color"]:Get()
	cfg.gradSpeed = options["Gradient Speed"]:Get()
	cfg.scale = options["Scale"]:Get()
	cfg.scaling = options["Distance Scaling"]:Get()
	cfg.maxDistance = options["Max Distance"]:Get()
	cfg.background = options["Background"]:Get()
	cfg.outline = options["Outline"]:Get()
end

local function render()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end

	readConfig()
	local show = cfg.show
	local isGradient = cfg.mode == "Gradient"
	local sequence, offset
	if isGradient then
		sequence = ColorSequence.new(Volt.Accent, cfg.gradEnd)
		offset = Vector2.new(math.sin(os.clock() * cfg.gradSpeed * 0.45), 0)
	end

	local cameraPosition = camera.CFrame.Position
	local fontName = Volt.FontName or "Gotham"

	for character, tag in references do
		local player = tag.Player
		local head = character:FindFirstChild("Head")
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local holder = tag.Holder
		if not head or not humanoid then
			holder.Visible = false
			continue
		end

		local distance = (cameraPosition - head.Position).Magnitude
		if distance > cfg.maxDistance then
			holder.Visible = false
			continue
		end

		local point, onScreen = camera:WorldToViewportPoint(head.Position + Vector3.new(0, head.Size.Y / 2 + 0.7, 0))
		if not onScreen or point.Z <= 0 then
			holder.Visible = false
			continue
		end
		holder.Visible = true

		local status = cfg.listCheck and tag.Status or nil

		local nameText
		if show["Display Name"] and show.Name and player.DisplayName ~= player.Name then
			nameText = escape(player.DisplayName)
				.. ' <font color="'
				.. rich(Theme.SubText)
				.. '">@'
				.. escape(player.Name)
				.. "</font>"
		elseif show["Display Name"] then
			nameText = escape(player.DisplayName)
		elseif show.Name then
			nameText = escape(player.Name)
		end

		local ratio = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)
		local healthColor = Color3.fromHSV(ratio / 2.8, 0.86, 1)

		local info = ""
		if show.Distance then
			info = string.format("%dm", math.floor(distance))
		end
		if show.Health then
			local health = '<font color="' .. rich(healthColor) .. '">' .. math.ceil(humanoid.Health) .. "</font>"
			info = info == "" and health or (info .. "   " .. health)
		end

		local itemList = show.Items and tag.ItemList or {}
		local key = table.concat({
			nameText or "",
			info,
			show.Avatar and "1" or "0",
			show.Items and tag.ItemSig or "",
			show["Health Bar"] and "1" or "0",
			status and status.Text or "",
			fontName,
		}, "|")

		local changed = key ~= tag.Key
		if changed or tag.Settle > 0 then
			tag.Key = key
			tag.Settle = changed and 2 or tag.Settle - 1
			layout(tag, {
				nameText = nameText,
				infoText = info,
				avatar = show.Avatar == true,
				items = itemList,
				bar = show["Health Bar"] == true,
				status = status,
			})
		end

		holder.Position = UDim2.fromOffset(math.floor(point.X), math.floor(point.Y))
		tag.Scale.Scale = cfg.scaling and cfg.scale * math.clamp(60 / math.max(distance, 1), 0.6, 1.15) or cfg.scale

		tag.Card.BackgroundTransparency = cfg.background and 0.12 or 1
		tag.Stroke.Transparency = cfg.outline and 0 or 1
		local textStroke = cfg.background and 1 or 0.45
		tag.NameLabel.TextStrokeTransparency = textStroke
		tag.InfoLabel.TextStrokeTransparency = textStroke

		if status then
			tag.Gradient.Enabled = false
			tag.Stroke.Color = status.Color
		elseif isGradient then
			tag.Gradient.Enabled = true
			tag.Gradient.Color = sequence
			tag.Gradient.Offset = offset
			tag.Stroke.Color = White
		else
			tag.Gradient.Enabled = false
			if cfg.mode == "Team" and player.Team then
				tag.Stroke.Color = player.TeamColor.Color
			elseif cfg.mode == "Custom" then
				tag.Stroke.Color = cfg.custom
			else
				tag.Stroke.Color = Volt.Accent
			end
		end

		if show["Health Bar"] then
			tag.BarFill.Size = UDim2.fromScale(ratio, 1)
			tag.BarFill.BackgroundColor3 = healthColor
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

nametags = tab:CreateModule({
	Name = "NameTags",
	Description = "Compact tags above players with avatar, name, health, distance, items and status",
	Suffix = "Theme",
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

Volt:OnUnload(stop)

local function applyColorMode()
	local options = nametags.Options
	local mode = options["Color Mode"]:Get()
	if options["Color"] then
		options["Color"]:SetVisible(mode == "Custom")
	end
	if options["Gradient Color"] then
		options["Gradient Color"]:SetVisible(mode == "Gradient")
	end
	if options["Gradient Speed"] then
		options["Gradient Speed"]:SetVisible(mode == "Gradient")
	end
end

nametags:AddMultiDropdown({
	Name = "Show",
	Description = "Pick what each tag displays. Name and Display Name can be combined",
	Options = { "Avatar", "Name", "Display Name", "Health", "Health Bar", "Distance", "Items" },
	Default = { "Avatar", "Display Name", "Health", "Health Bar", "Distance", "Items" },
})

nametags:AddToggle({
	Name = "ListCheck",
	Description = "Marks blacklisted, staff, Volt private and friend players with a tag and their own color",
	Default = true,
})

nametags:AddDropdown({
	Name = "Color Mode",
	Description = "Theme follows the menu accent, Gradient blends accent into a second color, Team uses team colors",
	Options = { "Theme", "Gradient", "Team", "Custom" },
	Default = "Theme",
	Callback = function(value)
		if nametags then
			nametags:SetSuffix(value)
			applyColorMode()
		end
	end,
})

nametags:AddColorPicker({
	Name = "Color",
	Description = "Outline color of the tags",
	Default = Color3.fromRGB(62, 125, 255),
})

nametags:AddColorPicker({
	Name = "Gradient Color",
	Description = "Second color of the gradient (the first one is the menu accent)",
	Default = Volt.GradientColor or Color3.fromRGB(140, 180, 255),
})

nametags:AddSlider({
	Name = "Gradient Speed",
	Description = "How fast the gradient moves",
	Min = 0,
	Max = 10,
	Step = 0.5,
	Default = 3,
})

nametags:AddToggle({
	Name = "Background",
	Description = "Dark card behind the text",
	Default = true,
})

nametags:AddToggle({
	Name = "Outline",
	Description = "Thin outline around the card",
	Default = true,
})

nametags:AddToggle({
	Name = "Distance Scaling",
	Description = "Far tags get a bit smaller, close tags a bit bigger",
	Default = true,
})

nametags:AddSlider({
	Name = "Scale",
	Description = "Overall size of the tags",
	Min = 0.5,
	Max = 1.5,
	Default = 1,
	Step = 0.05,
})

nametags:AddSlider({
	Name = "Max Items",
	Description = "How many item icons are shown per player",
	Min = 1,
	Max = 8,
	Default = 4,
	Step = 1,
})

nametags:AddSlider({
	Name = "Max Distance",
	Description = "Players farther than this get no tag",
	Min = 50,
	Max = 500,
	Step = 10,
	Default = math.huge,
	Suffix = " studs",
	Special = { Value = math.huge, Label = "Inf" },
})

nametags:AddToggle({
	Name = "Team Check",
	Description = "Ignore teammates, including custom team systems",
	Default = false,
})

applyColorMode()
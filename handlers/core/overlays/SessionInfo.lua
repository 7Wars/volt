local core = ...
local tab = core.Overlays[3]
local Volt = core.Volt
local Theme = Volt.Theme
local Hud = Volt.Hud

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

local Black = Color3.fromRGB(8, 8, 10)
local Line = Color3.fromRGB(38, 38, 48)
local BaseX = 12

local startClock = os.clock()
local baseValues = setmetatable({}, {__mode = "k"})

local config = {
	Time = true,
	Stats = true,
	Game = true,
	Gains = true,
	Line = true,
	Background = 0.15,
	OffX = 0,
	OffY = 0,
	Locked = false,
}

local lift = 0

local function basePosition()
	return UDim2.new(0, BaseX + config.OffX, 0.5, config.OffY + lift)
end

local sessioninfo

local root = Instance.new("Frame")
root.Name = "VoltSessionInfo"
root.AnchorPoint = Vector2.new(0, 0.5)
root.Position = basePosition()
root.Size = UDim2.fromOffset(170, 0)
root.AutomaticSize = Enum.AutomaticSize.Y
root.BackgroundColor3 = Black
root.BackgroundTransparency = config.Background
root.BorderSizePixel = 0
root.Visible = false
root.Parent = Hud

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 6)
corner.Parent = root

local stroke = Instance.new("UIStroke")
stroke.Color = Line
stroke.Thickness = 1
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Parent = root

local accentLine = Instance.new("Frame")
accentLine.Size = UDim2.new(1, 0, 0, 2)
accentLine.BorderSizePixel = 0
accentLine.BackgroundColor3 = Volt.Accent
accentLine.ZIndex = 3
accentLine.Parent = root

local body = Instance.new("Frame")
body.BackgroundTransparency = 1
body.Size = UDim2.new(1, 0, 0, 0)
body.AutomaticSize = Enum.AutomaticSize.Y
body.Parent = root

local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 10)
pad.PaddingRight = UDim.new(0, 10)
pad.PaddingTop = UDim.new(0, 8)
pad.PaddingBottom = UDim.new(0, 8)
pad.Parent = body

local list = Instance.new("UIListLayout")
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Padding = UDim.new(0, 3)
list.Parent = body

local function makeLabel(text, size, font, order)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, 0, 0, size + 4)
	label.Text = text
	label.TextSize = size
	label.Font = font
	label.TextColor3 = Theme.Text
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.LayoutOrder = order
	label.Parent = body
	return label
end

local title = makeLabel("Session Info", 14, Theme.FontBold, 0)

local function formatTime(sec)
	sec = math.max(0, math.floor(sec))
	return string.format("%02d:%02d:%02d", math.floor(sec / 3600), math.floor(sec / 60) % 60, sec % 60)
end

local function formatNumber(number)
	if number ~= number or number == math.huge or number == -math.huge then
		return "0"
	end
	local neg = number < 0
	local absoluteSize = math.abs(number)
	local text
	if absoluteSize % 1 == 0 then
		text = tostring(math.floor(absoluteSize))
		text = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
		text = text:gsub("^,", "")
	else
		text = string.format("%.1f", absoluteSize)
	end
	return (neg and "-" or "") .. text
end

local function formatValue(instance)
	local ok, value = pcall(function()
		return instance.Value
	end)
	if not ok then
		return "?", nil
	end
	if type(value) == "number" then
		local text = formatNumber(value)
		if config.Gains then
			if baseValues[instance] == nil then
				baseValues[instance] = value
			end
			local delta = value - baseValues[instance]
			if delta ~= 0 then
				text = text .. " (" .. (delta > 0 and "+" or "-") .. formatNumber(math.abs(delta)) .. ")"
			end
		end
		return text, value
	end
	return tostring(value), nil
end

local rows = {}
local signature = ""
local width = 170

local function entries()
	local out = {}
	if config.Time then
		out[#out + 1] = {
			key = "time",
			name = "Time Played",
			get = function()
				return formatTime(os.clock() - startClock)
			end,
		}
	end
	if config.Stats then
		local leaderstats = LocalPlayer:FindFirstChild("leaderstats")
		if leaderstats then
			for _, child in ipairs(leaderstats:GetChildren()) do
				if child:IsA("ValueBase") then
					out[#out + 1] = {
						key = "stat:" .. child.Name,
						name = child.Name,
						get = function()
							return (formatValue(child))
						end,
					}
				end
			end
		end
	end
	if config.Game then
		out[#out + 1] = {
			key = "game",
			name = "Game",
			get = function()
				return tostring(core.GameName or game.Name)
			end,
		}
	end
	return out
end

local function measure(text)
	local ok, size = pcall(function()
		return TextService:GetTextSize(text, 13, Theme.FontMed, Vector2.new(1000, 100))
	end)
	return ok and size.X or 120
end

local function refresh(force)
	local list2 = entries()
	local keys = {}
	for _, entry in ipairs(list2) do
		keys[#keys + 1] = entry.key
	end
	local signal = table.concat(keys, "|")
	if signal ~= signature or force then
		signature = signal
		for _, row in ipairs(rows) do
			row.label:Destroy()
		end
		rows = {}
		width = 170
		for index, entry in ipairs(list2) do
			rows[index] = {
				label = makeLabel("", 13, Theme.FontMed, index),
				entry = entry,
			}
		end
	end
	local need = 170
	for index, entry in ipairs(list2) do
		local row = rows[index]
		if row then
			row.entry = entry
			local text = entry.name .. " : " .. entry.get()
			if row.label.Text ~= text then
				row.label.Text = text
			end
			need = math.max(need, measure(text) + 24)
		end
	end
	if need > width then
		width = math.min(need, 320)
		root.Size = UDim2.fromOffset(width, 0)
	end
end

local function beginDrag(input)
	if not Volt.Visible or config.Locked then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local from, offX, offY = input.Position, config.OffX, config.OffY
	local move
	move = UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local delta = input.Position - from
		config.OffX = math.clamp(math.floor(offX + delta.X + 0.5), -12, 1900)
		config.OffY = math.clamp(math.floor(offY + delta.Y + 0.5), -500, 500)
		root.Position = basePosition()
	end)
	local stop
	stop = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		move:Disconnect()
		stop:Disconnect()
		if sessioninfo then
			sessioninfo.Options["Offset X"]:Set(config.OffX, true)
			sessioninfo.Options["Offset Y"]:Set(config.OffY, true)
		end
	end)
end
root.InputBegan:Connect(beginDrag)

local handle = Volt:CreateHandle({
	Title = "Session Info",
	Parent = root,
	Lift = true,
	OnLift = function(offset)
		lift = offset
		root.Position = basePosition()
	end,
	Locked = config.Locked,
	OnLock = function(locked)
		config.Locked = locked
		if sessioninfo and sessioninfo.Options["Locked"] then
			sessioninfo.Options["Locked"]:Set(locked, true)
		end
	end,
	OnDots = function()
		if sessioninfo and Volt.Window then
			Volt.Window:Teleport(sessioninfo)
		end
	end,
})
handle.Container.AnchorPoint = Vector2.new(0, 1)
handle.Container.Position = UDim2.new(0, -1, 0, 0)
handle.Grab.InputBegan:Connect(beginDrag)

local acc = 0
local connection = RunService.Heartbeat:Connect(function(deltaTime)
	if not root.Visible then
		return
	end
	handle:SetOpen(Volt.Visible)
	accentLine.BackgroundColor3 = Volt.Accent
	acc = acc + deltaTime
	if acc < 0.25 then
		return
	end
	acc = 0
	refresh(false)
end)

sessioninfo = tab:CreateModule({
	Name = "Session Info",
	Description = "Time played and your leaderstats, picked up automatically",
	Default = false,
	HideFromArraylist = true,
	Callback = function(enabled)
		root.Visible = enabled
		if enabled then
			handle:SetOpen(Volt.Visible, true)
			refresh(true)
		end
	end,
})

sessioninfo:AddToggle({
	Name = "Time Played",
	Description = "Shows how long you have been playing this session",
	Default = true,
	Callback = function(value)
		config.Time = value
		refresh(true)
	end,
})
sessioninfo:AddToggle({
	Name = "Stats",
	Description = "Reads the game's leaderstats automatically (kills, wins, coins...)",
	Default = true,
	Callback = function(value)
		config.Stats = value
		refresh(true)
	end,
})
sessioninfo:AddToggle({
	Name = "Game",
	Description = "Shows the game name",
	Default = true,
	Callback = function(value)
		config.Game = value
		refresh(true)
	end,
})
sessioninfo:AddToggle({
	Name = "Show Gains",
	Description = "Adds how much each stat changed since you injected",
	Default = true,
	Callback = function(value)
		config.Gains = value
	end,
})
sessioninfo:AddToggle({
	Name = "Accent Line",
	Description = "Colored line on top of the panel",
	Default = true,
	Callback = function(value)
		config.Line = value
		accentLine.Visible = value
	end,
})
sessioninfo:AddSlider({
	Name = "Background",
	Min = 0,
	Max = 1,
	Default = 0.15,
	Decimals = 2,
	Callback = function(value)
		config.Background = value
		root.BackgroundTransparency = value
	end,
})
sessioninfo:AddToggle({
	Name = "Locked",
	Description = "Stops the panel from being dragged",
	Default = false,
	Callback = function(value)
		config.Locked = value
		handle:SetLocked(value)
	end,
})
sessioninfo:AddSlider({
	Name = "Offset X",
	Min = -12,
	Max = 1900,
	Default = 0,
	Callback = function(value)
		config.OffX = value
		root.Position = basePosition()
	end,
}):SetVisible(false)
sessioninfo:AddSlider({
	Name = "Offset Y",
	Min = -500,
	Max = 500,
	Default = 0,
	Callback = function(value)
		config.OffY = value
		root.Position = basePosition()
	end,
}):SetVisible(false)
sessioninfo:AddButton({
	Name = "Reset Timer",
	Description = "Restarts Time Played and the gains",
	Callback = function()
		startClock = os.clock()
		for key in pairs(baseValues) do
			baseValues[key] = nil
		end
		refresh(true)
	end,
})

local sortStartX, sortStartY
Volt:OnSortUI(function(alpha)
	alpha = alpha or 1
	if alpha <= 0 or not sortStartX then
		sortStartX, sortStartY = sessioninfo.Options["Offset X"].Value, sessioninfo.Options["Offset Y"].Value
	end
	sessioninfo.Options["Offset X"]:Set(sortStartX * (1 - alpha))
	sessioninfo.Options["Offset Y"]:Set(sortStartY * (1 - alpha))
	if alpha >= 1 then
		sortStartX, sortStartY = nil, nil
	end
end)

Volt:OnUnload(function()
	connection:Disconnect()
	root:Destroy()
end)

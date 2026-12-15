local core = ...

local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Volt = core.Volt
local Theme = Volt.Theme

local KeySize = 34
local KeyGap = 4
local Pitch = KeySize + KeyGap
local Dark = Color3.fromRGB(8, 8, 10)

local overlay
local layoutName = "WASD"
local showMouse = false
local showClicksPerSecond = true
local pressedColorName = "Accent"
local keyList = {}
local lookup = {}
local connections = {}

local function keyEntry(code, text, column, row, span)
	return {
		Code = code,
		Text = text,
		Column = column,
		Row = row,
		Span = span or 1,
	}
end

local function letterRow(letters, firstColumn, row)
	local entries = {}
	for index = 1, #letters do
		local letter = letters:sub(index, index)
		entries[#entries + 1] = keyEntry(Enum.KeyCode[letter], letter, firstColumn + index - 1, row)
	end
	return entries
end

local function wasd()
	return {
		keyEntry(Enum.KeyCode.W, "W", 1, 0),
		keyEntry(Enum.KeyCode.A, "A", 0, 1),
		keyEntry(Enum.KeyCode.S, "S", 1, 1),
		keyEntry(Enum.KeyCode.D, "D", 2, 1),
	}
end

local Layouts = {
	["WASD"] = wasd,
	["WASD + Space"] = function()
		local entries = wasd()
		entries[#entries + 1] = keyEntry(Enum.KeyCode.Space, "SPACE", 0, 2, 3)
		return entries
	end,
	["Arrows"] = function()
		return {
			keyEntry(Enum.KeyCode.Up, "↑", 1, 0),
			keyEntry(Enum.KeyCode.Left, "←", 0, 1),
			keyEntry(Enum.KeyCode.Down, "↓", 1, 1),
			keyEntry(Enum.KeyCode.Right, "→", 2, 1),
		}
	end,
	["Full Keyboard"] = function()
		local entries = letterRow("QWERTYUIOP", 0, 0)
		for _, entry in ipairs(letterRow("ASDFGHJKL", 0.5, 1)) do
			entries[#entries + 1] = entry
		end
		for _, entry in ipairs(letterRow("ZXCVBNM", 1, 2)) do
			entries[#entries + 1] = entry
		end
		entries[#entries + 1] = keyEntry(Enum.KeyCode.LeftShift, "SHIFT", 0, 3, 2)
		entries[#entries + 1] = keyEntry(Enum.KeyCode.Space, "SPACE", 2, 3, 5)
		entries[#entries + 1] = keyEntry(Enum.KeyCode.LeftControl, "CTRL", 7, 3, 2)
		return entries
	end,
}

local LayoutNames = {"WASD", "WASD + Space", "Arrows", "Full Keyboard"}

local function pressedColor()
	if pressedColorName == "White" then
		return Color3.new(1, 1, 1)
	end
	return Volt.Accent
end

local function paintKey(key)
	local pressed = key.Pressed
	TweenService:Create(key.Frame, TweenInfo.new(0.1), {
		BackgroundColor3 = pressed and pressedColor() or Dark,
		BackgroundTransparency = pressed and 0 or overlay.Config.Background,
	}):Play()
	TweenService:Create(key.Label, TweenInfo.new(0.1), {
		TextColor3 = pressed and Dark or Theme.Text,
	}):Play()
end

local function clearKeys()
	for _, key in ipairs(keyList) do
		key.Frame:Destroy()
	end
	keyList = {}
	lookup = {}
end

local function build()
	if not overlay then
		return
	end
	clearKeys()
	local entries = Layouts[layoutName]()
	local lastRow = 0
	for _, entry in ipairs(entries) do
		lastRow = math.max(lastRow, entry.Row)
	end
	if showMouse then
		local first = keyEntry(Enum.UserInputType.MouseButton1, "LMB", 0, lastRow + 1, 1.5)
		local second = keyEntry(Enum.UserInputType.MouseButton2, "RMB", 1.5, lastRow + 1, 1.5)
		first.Mouse = true
		second.Mouse = true
		entries[#entries + 1] = first
		entries[#entries + 1] = second
	end

	local width = 0
	local height = 0
	for _, entry in ipairs(entries) do
		local keyWidth = entry.Span * KeySize + (entry.Span - 1) * KeyGap
		local x = entry.Column * Pitch
		local y = entry.Row * Pitch

		local frame = Instance.new("Frame")
		frame.Name = entry.Text
		frame.Size = UDim2.fromOffset(keyWidth, KeySize)
		frame.Position = UDim2.fromOffset(x, y)
		frame.BackgroundColor3 = Dark
		frame.BackgroundTransparency = overlay.Config.Background
		frame.BorderSizePixel = 0
		frame.Parent = overlay.Root

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 5)
		corner.Parent = frame

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(38, 38, 48)
		stroke.Thickness = 1
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = frame

		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font[overlay.Config.Font]
		label.Text = entry.Text
		label.TextSize = entry.Span > 1 and 12 or 15
		label.TextColor3 = Theme.Text
		label.Parent = frame

		local key = {
			Frame = frame,
			Label = label,
			Entry = entry,
			Pressed = false,
			Clicks = {},
		}
		keyList[#keyList + 1] = key
		lookup[entry.Code] = key

		width = math.max(width, x + keyWidth)
		height = math.max(height, y + KeySize)
	end
	overlay:Resize(width, height)
end

local function handleInput(input, pressed)
	local code = input.KeyCode
	if code == Enum.KeyCode.Unknown then
		code = input.UserInputType
	end
	local key = lookup[code]
	if not key then
		return
	end
	key.Pressed = pressed
	if pressed and key.Entry.Mouse then
		key.Clicks[#key.Clicks + 1] = os.clock()
	end
	paintKey(key)
end

local function disconnectAll()
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
	connections = {}
end

overlay = core.CreateOverlay({
	Name = "Keystrokes",
	Description = "Shows the keys and mouse buttons you are pressing",
	Slot = 0,
	BaseX = 160,
	Plain = true,
	Label = false,
	OnEnabled = function(created, enabled)
		disconnectAll()
		if not enabled then
			return
		end
		build()
		connections[1] = UserInputService.InputBegan:Connect(function(input)
			handleInput(input, true)
		end)
		connections[2] = UserInputService.InputEnded:Connect(function(input)
			handleInput(input, false)
		end)
	end,
	OnBackground = function(created, value)
		for _, key in ipairs(keyList) do
			if not key.Pressed then
				key.Frame.BackgroundTransparency = value
			end
		end
	end,
	OnFont = function(created, font)
		for _, key in ipairs(keyList) do
			key.Label.Font = font
		end
	end,
	Update = function()
		for _, key in ipairs(keyList) do
			if key.Entry.Mouse then
				local now = os.clock()
				while key.Clicks[1] and now - key.Clicks[1] > 1 do
					table.remove(key.Clicks, 1)
				end
				local text = showClicksPerSecond and (key.Entry.Text .. " " .. #key.Clicks) or key.Entry.Text
				if key.Label.Text ~= text then
					key.Label.Text = text
				end
			end
		end
	end,
	Setup = function(created)
		overlay = created
		local module = created.Module
		module:AddDropdown({
			Name = "Layout",
			Description = "Simple shows only the movement keys, Full Keyboard shows the letters too",
			Options = LayoutNames,
			Default = "WASD",
			Callback = function(value)
				layoutName = value
				build()
			end,
		})
		module:AddToggle({
			Name = "Mouse Buttons",
			Description = "Adds the left and right mouse buttons under the keys",
			Default = false,
			Callback = function(value)
				showMouse = value
				build()
			end,
		})
		module:AddToggle({
			Name = "Clicks Per Second",
			Description = "Shows how many times per second each mouse button is clicked",
			Default = true,
			Callback = function(value)
				showClicksPerSecond = value
			end,
		})
		module:AddDropdown({
			Name = "Pressed Color",
			Description = "Color of a key while you hold it",
			Options = {"Accent", "White"},
			Default = "Accent",
			Callback = function(value)
				pressedColorName = value
			end,
		})
	end,
})

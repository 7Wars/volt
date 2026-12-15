local core = ...

local Lighting = game:GetService("Lighting")

local elapsed = 1
local sourceOption
local formatOption
local secondsOption
local iconOption
local icon
local iconStroke
local iconHands = {}

local function currentTime()
	if sourceOption.Value == "Game" then
		local clockTime = Lighting.ClockTime
		local hour = math.floor(clockTime) % 24
		local minute = math.floor((clockTime % 1) * 60)
		local second = math.floor(((clockTime % 1) * 3600) % 60)
		return hour, minute, second
	end
	local now = os.date("*t")
	return now.hour, now.min, now.sec
end

local function formatTime()
	local hour, minute, second = currentTime()
	local suffix = ""
	if formatOption.Value == "12 Hour" then
		suffix = hour >= 12 and " PM" or " AM"
		hour = hour % 12
		if hour == 0 then
			hour = 12
		end
	end
	if secondsOption.Value then
		return string.format("%d:%02d:%02d%s", hour, minute, second, suffix)
	end
	return string.format("%d:%02d%s", hour, minute, suffix)
end

local function buildIcon(parent)
	icon = Instance.new("Frame")
	icon.Name = "ClockIcon"
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 9, 0.5, 0)
	icon.Size = UDim2.fromOffset(14, 14)
	icon.BackgroundTransparency = 1
	icon.Visible = false
	icon.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = icon

	iconStroke = Instance.new("UIStroke")
	iconStroke.Thickness = 1.5
	iconStroke.Parent = icon

	local minuteHand = Instance.new("Frame")
	minuteHand.AnchorPoint = Vector2.new(0.5, 1)
	minuteHand.Position = UDim2.fromScale(0.5, 0.5)
	minuteHand.Size = UDim2.fromOffset(2, 5)
	minuteHand.BorderSizePixel = 0
	minuteHand.Parent = icon

	local hourHand = Instance.new("Frame")
	hourHand.AnchorPoint = Vector2.new(0, 0.5)
	hourHand.Position = UDim2.fromScale(0.5, 0.5)
	hourHand.Size = UDim2.fromOffset(4, 2)
	hourHand.BorderSizePixel = 0
	hourHand.Parent = icon

	iconHands = {minuteHand, hourHand}
end

core.CreateOverlay({
	Name = "Clock",
	Description = "Shows the current time",
	Slot = 2,
	Text = "0:00 AM",
	Setup = function(overlay)
		local module = overlay.Module
		buildIcon(overlay.Root)
		sourceOption = module:AddDropdown({
			Name = "Time Source",
			Description = "Your computer's time or the time of day inside the game",
			Options = {"Local", "Game"},
			Default = "Local",
		})
		formatOption = module:AddDropdown({
			Name = "Format",
			Description = "12 or 24 hour clock",
			Options = {"12 Hour", "24 Hour"},
			Default = "12 Hour",
		})
		secondsOption = module:AddToggle({
			Name = "Show Seconds",
			Description = "Adds seconds to the time",
			Default = false,
		})
		iconOption = module:AddToggle({
			Name = "Show Icon",
			Description = "Draws a small clock before the time",
			Default = false,
			Callback = function(value)
				icon.Visible = value
				overlay:SetInset(value and 22 or 0)
			end,
		})
	end,
	Update = function(overlay, deltaTime)
		local color = overlay.Label.TextColor3
		iconStroke.Color = color
		for _, hand in ipairs(iconHands) do
			hand.BackgroundColor3 = color
		end
		elapsed = elapsed + deltaTime
		if elapsed < 0.25 then
			return
		end
		elapsed = 0
		overlay:SetText(formatTime())
	end,
})

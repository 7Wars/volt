local core, tab = ...

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Volt = core.Volt
local LocalPlayer = Players.LocalPlayer

local connection
local label
local health
local selectedFont = Enum.Font.GothamBold

local function ensureLabel()
	if label and label.Parent then
		return label
	end
	label = Instance.new("TextLabel")
	label.Name = "VoltHealth"
	label.Size = UDim2.fromOffset(180, 28)
	label.Position = UDim2.new(0.5, 0, 0.5, 30)
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.BackgroundTransparency = 1
	label.Font = selectedFont
	label.TextSize = 18
	label.Text = ""
	label.Visible = false
	label.Parent = Volt.Hud
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1.5
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Transparency = 0.35
	stroke.Parent = label
	return label
end

local function destroyLabel()
	if label then
		label:Destroy()
		label = nil
	end
end

local function formatHealth(amount)
	local style = health.Options["Style"]:Get()
	local rounded = math.round(amount)
	if style == "HP" then
		return tostring(rounded) .. " HP"
	elseif style == "Number" then
		return tostring(rounded)
	end
	return tostring(rounded) .. " ❤️"
end

local function resolveColor(ratio)
	local mode = health.Options["Color Mode"]:Get()
	if mode == "Theme" then
		return Volt.Accent
	elseif mode == "Custom" then
		return health.Options["Color"]:Get()
	end
	return Color3.fromHSV(math.clamp(ratio, 0, 1) / 2.8, 0.86, 1)
end

health = tab:CreateModule({
	Name = "Health",
	Description = "Shows your current health near the crosshair",
	Callback = function(enabled)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if not enabled then
			destroyLabel()
			return
		end
		ensureLabel()
		connection = RunService.Heartbeat:Connect(function()
			local textLabel = ensureLabel()
			local character = LocalPlayer.Character
			if not core.Entity.isAlive(character) then
				textLabel.Visible = false
				return
			end
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local maxHealth = humanoid.MaxHealth > 0 and humanoid.MaxHealth or 100
			textLabel.Text = formatHealth(humanoid.Health)
			textLabel.TextColor3 = resolveColor(humanoid.Health / maxHealth)
			textLabel.Visible = true
		end)
	end,
})

health:AddDropdown({
	Name = "Style",
	Description = "How your health value is formatted",
	Options = {"Heart", "HP", "Number"},
	Default = "Heart",
})

health:AddDropdown({
	Name = "Font",
	Description = "Font used for the health display",
	Options = {"Gotham", "GothamBold", "GothamMedium", "SourceSans", "SourceSansBold", "Arial", "ArialBold", "Code", "SciFi", "Fantasy", "Cartoon", "Arcade"},
	Default = "GothamBold",
	Callback = function(value)
		selectedFont = Enum.Font[value] or Enum.Font.GothamBold
		if label then
			label.Font = selectedFont
		end
	end,
})

local colorPicker
health:AddDropdown({
	Name = "Color Mode",
	Description = "Health shifts from green to red, Theme matches the UI accent",
	Options = {"Health", "Theme", "Custom"},
	Default = "Health",
	Callback = function(value)
		if colorPicker then
			colorPicker:SetVisible(value == "Custom")
		end
	end,
})

colorPicker = health:AddColorPicker({
	Name = "Color",
	Default = Color3.fromRGB(80, 220, 130),
})
colorPicker:SetVisible(false)

Volt:OnUnload(function()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	destroyLabel()
end)

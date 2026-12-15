local core = ...

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local elapsed = 1
local references = {}
local npcModels = {}
local showPlayersOption
local showNpcsOption
local teamColorsOption
local playerColorOption
local npcColorOption
local dotStyleOption
local clampOption
local barModeOption
local barColorOption
local gradientStartOption
local gradientEndOption
local background
local backgroundStroke
local bar
local barGradient
local crossVertical
local crossHorizontal

local function trackNpc(descendant)
	if not descendant:IsA("Humanoid") then return end
	local model = descendant.Parent
	if model and model:IsA("Model") and not Players:GetPlayerFromCharacter(model) then
		npcModels[model] = descendant
	end
end
local function cornerRadius()
	return UDim.new(dotStyleOption:Get() == "Circles" and 1 or 0, 0)
end
local function createDot()
	local dot = Instance.new("Frame")
	dot.Size = UDim2.fromOffset(4, 4)
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Parent = background
	local corner = Instance.new("UICorner")
	corner.Name = "Corner"
	corner.CornerRadius = cornerRadius()
	corner.Parent = dot
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new()
	stroke.Thickness = 1
	stroke.Transparency = 0.8
	stroke.Parent = dot
	return dot
end
local function clearAll()
	for character, dot in references do
		dot:Destroy()
		references[character] = nil
	end
end
local function collectEntries()
	local entries = {}
	if showPlayersOption:Get() then
		local teamColors = teamColorsOption:Get()
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			if player ~= LocalPlayer and character and character:FindFirstChild("HumanoidRootPart") then
				local color = playerColorOption:Get()
				if teamColors and player.Team then
					color = player.TeamColor.Color
				end
				entries[character] = color
			end
		end
	end
	if showNpcsOption:Get() then
		local color = npcColorOption:Get()
		for model, humanoid in npcModels do
			if not model:IsDescendantOf(workspace) then
				npcModels[model] = nil
			elseif humanoid.Health > 0 and model:FindFirstChild("HumanoidRootPart") then
				entries[model] = color
			end
		end
	end
	return entries
end
local function updateDots()
	local entries = collectEntries()
	for character, color in entries do
		if not references[character] then
			references[character] = createDot()
		end
		references[character].BackgroundColor3 = color
	end
	for character, dot in references do
		if not entries[character] then
			dot:Destroy()
			references[character] = nil
		end
	end
end
local function positionDots()
	local camera = workspace.CurrentCamera
	local character = LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not camera or not root then return end
	local look = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.001 then return end
	local origin = CFrame.lookAlong(root.Position, look)
	local clamp = clampOption:Get()
	for targetCharacter, dot in references do
		local targetRoot = targetCharacter:FindFirstChild("HumanoidRootPart")
		if targetRoot then
			local offset = origin:PointToObjectSpace(targetRoot.Position)
			local x = 108 + offset.X
			local y = 108 + offset.Z
			if clamp then
				x = math.clamp(x, 2, 214)
				y = math.clamp(y, 8, 214)
			end
			dot.Position = UDim2.fromOffset(x, y)
		end
	end
end
local function updateBar()
	local mode = barModeOption:Get()
	if mode == "Gradient" then
		barGradient.Enabled = true
		barGradient.Color = ColorSequence.new(gradientStartOption:Get(), gradientEndOption:Get())
		bar.BackgroundColor3 = Color3.new(1, 1, 1)
	else
		barGradient.Enabled = false
		if mode == "Custom" then
			bar.BackgroundColor3 = barColorOption:Get()
		else
			bar.BackgroundColor3 = (core.Volt and core.Volt.Accent) or Color3.fromRGB(0, 170, 255)
		end
	end
end
local function applyBarMode()
	local mode = barModeOption:Get()
	barColorOption:SetVisible(mode == "Custom")
	gradientStartOption:SetVisible(mode == "Gradient")
	gradientEndOption:SetVisible(mode == "Gradient")
end
local function buildRadar(parent)
	background = Instance.new("Frame")
	background.Name = "Radar"
	background.Size = UDim2.fromOffset(216, 216)
	background.BackgroundColor3 = Color3.new()
	background.BackgroundTransparency = 0.5
	background.ClipsDescendants = true
	background.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = background
	backgroundStroke = Instance.new("UIStroke")
	backgroundStroke.Thickness = 2
	backgroundStroke.Color = Color3.new()
	backgroundStroke.Transparency = 0.4
	backgroundStroke.Parent = background
	crossVertical = Instance.new("Frame")
	crossVertical.Size = UDim2.new(0, 2, 1, 0)
	crossVertical.Position = UDim2.fromScale(0.5, 0.5)
	crossVertical.AnchorPoint = Vector2.new(0.5, 0.5)
	crossVertical.ZIndex = 0
	crossVertical.BackgroundColor3 = Color3.new(1, 1, 1)
	crossVertical.BackgroundTransparency = 0.5
	crossVertical.BorderSizePixel = 0
	crossVertical.Parent = background
	crossHorizontal = crossVertical:Clone()
	crossHorizontal.Size = UDim2.new(1, 0, 0, 2)
	crossHorizontal.Parent = background
	bar = Instance.new("Frame")
	bar.Size = UDim2.new(1, -6, 0, 4)
	bar.Position = UDim2.fromOffset(3, 0)
	bar.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
	bar.Parent = background
	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(0, 8)
	barCorner.Parent = bar
	barGradient = Instance.new("UIGradient")
	barGradient.Enabled = false
	barGradient.Parent = bar
end
core.CreateOverlay({
	Name = "Radar",
	Description = "Shows every player and NPC on a radar",
	Slot = 3,
	Text = "",
	Setup = function(overlay)
		local module = overlay.Module
		overlay.Label.Visible = false
		overlay.Root.Size = UDim2.fromOffset(216, 216)
		buildRadar(overlay.Root)
		for _, descendant in ipairs(workspace:GetDescendants()) do
			trackNpc(descendant)
		end
		workspace.DescendantAdded:Connect(trackNpc)
		showPlayersOption = module:AddToggle({
			Name = "Show Players",
			Description = "Show players on the radar",
			Default = true,
		})
		showNpcsOption = module:AddToggle({
			Name = "Show NPCs",
			Description = "Show NPCs and bots on the radar",
			Default = true,
		})
		teamColorsOption = module:AddToggle({
			Name = "Team Colors",
			Description = "Color players with their team color. Players without a team use Player Color",
			Default = false,
		})
		playerColorOption = module:AddColorPicker({
			Name = "Player Color",
			Description = "Color of player dots",
			Default = Color3.fromRGB(255, 60, 60),
		})
		npcColorOption = module:AddColorPicker({
			Name = "NPC Color",
			Description = "Color of NPC dots",
			Default = Color3.fromRGB(60, 220, 100),
		})
		dotStyleOption = module:AddDropdown({
			Name = "Dot Style",
			Description = "Shape of the dots",
			Options = { "Circles", "Squares" },
			Default = "Circles",
			Callback = function()
				for _, dot in references do
					dot.Corner.CornerRadius = cornerRadius()
				end
			end,
		})
		barModeOption = module:AddDropdown({
			Name = "Bar Mode",
			Description = "Theme follows the menu theme. Gradient blends two colors. Custom uses one color",
			Options = { "Theme", "Gradient", "Custom" },
			Default = "Theme",
			Callback = function()
				applyBarMode()
			end,
		})
		barColorOption = module:AddColorPicker({
			Name = "Bar Color",
			Description = "Color of the bar at the top",
			Default = Color3.fromRGB(0, 170, 255),
		})
		gradientStartOption = module:AddColorPicker({
			Name = "Gradient Start",
			Description = "First color of the bar gradient",
			Default = Color3.fromRGB(0, 170, 255),
		})
		gradientEndOption = module:AddColorPicker({
			Name = "Gradient End",
			Description = "Second color of the bar gradient",
			Default = Color3.fromRGB(170, 70, 255),
		})
		module:AddToggle({
			Name = "Show Cross",
			Description = "Shows the cross in the middle of the radar",
			Default = true,
			Callback = function(value)
				crossVertical.BackgroundTransparency = value and 0.5 or 1
				crossHorizontal.BackgroundTransparency = value and 0.5 or 1
			end,
		})
		clampOption = module:AddToggle({
			Name = "Clamp Radar",
			Description = "Keeps far entities on the edge of the radar",
			Default = true,
		})
		applyBarMode()
		for _, name in ipairs({ "Accent Text", "Font" }) do
			local option = module.Options[name]
			if option then
				option:SetVisible(false)
			end
		end
	end,
	Update = function(overlay, deltaTime)
		if not overlay.Module.Enabled then
			clearAll()
			return
		end
		updateBar()
		elapsed = elapsed + deltaTime
		if elapsed >= 0.1 then
			elapsed = 0
			updateDots()
		end
		positionDots()
	end,
})
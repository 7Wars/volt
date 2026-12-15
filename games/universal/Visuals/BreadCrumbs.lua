local core, tab = ...

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Volt = core.Volt
local LocalPlayer = Players.LocalPlayer

local connection
local trail
local attTop
local attBottom
local breadcrumbs

local function destroyTrail()
	if trail then
		trail:Destroy()
		trail = nil
	end
	if attTop then
		attTop:Destroy()
		attTop = nil
	end
	if attBottom then
		attBottom:Destroy()
		attBottom = nil
	end
end

local function buildTransparency()
	local alpha = 1 - breadcrumbs.Options["Opacity"]:Get()
	if breadcrumbs.Options["Fade Out"]:Get() then
		return NumberSequence.new({
			NumberSequenceKeypoint.new(0, alpha),
			NumberSequenceKeypoint.new(1, 1),
		})
	end
	return NumberSequence.new(alpha)
end

local function buildColor()
	local mode = breadcrumbs.Options["Color Mode"]:Get()
	if mode == "Theme" then
		return ColorSequence.new(Volt.Accent)
	elseif mode == "Custom" then
		return ColorSequence.new(breadcrumbs.Options["Color"]:Get())
	elseif mode == "Gradient" then
		return ColorSequence.new(breadcrumbs.Options["Color"]:Get(), breadcrumbs.Options["Fade Color"]:Get())
	end
	local speed = breadcrumbs.Options["Rainbow Speed"]:Get() * 0.08
	local base = (os.clock() * speed) % 1
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHSV(base, 0.85, 1)),
		ColorSequenceKeypoint.new(0.33, Color3.fromHSV((base + 0.33) % 1, 0.85, 1)),
		ColorSequenceKeypoint.new(0.66, Color3.fromHSV((base + 0.66) % 1, 0.85, 1)),
		ColorSequenceKeypoint.new(1, Color3.fromHSV(base, 0.85, 1)),
	})
end

local function updateAttachments(root)
	local thickness = breadcrumbs.Options["Thickness"]:Get()
	local height = breadcrumbs.Options["Height"]:Get()
	if not attTop or attTop.Parent ~= root then
		if attTop then
			attTop:Destroy()
		end
		attTop = Instance.new("Attachment")
		attTop.Name = "VoltBreadcrumbTop"
		attTop.Parent = root
	end
	if not attBottom or attBottom.Parent ~= root then
		if attBottom then
			attBottom:Destroy()
		end
		attBottom = Instance.new("Attachment")
		attBottom.Name = "VoltBreadcrumbBottom"
		attBottom.Parent = root
	end
	attTop.Position = Vector3.new(0, height + thickness * 0.5, 0)
	attBottom.Position = Vector3.new(0, height - thickness * 0.5, 0)
end

local function ensureTrail(root)
	updateAttachments(root)
	if not trail or trail.Parent ~= root then
		if trail then
			trail:Destroy()
		end
		trail = Instance.new("Trail")
		trail.Name = "VoltBreadcrumbs"
		trail.TextureMode = Enum.TextureMode.Static
		trail.TextureLength = 2
		trail.FaceCamera = true
		trail.LightEmission = 1
		trail.LightInfluence = 0
		trail.MinLength = 0.05
		trail.WidthScale = NumberSequence.new(1)
		trail.Enabled = true
		trail.Parent = root
	end
	if trail.Attachment0 ~= attTop then
		trail.Attachment0 = attTop
	end
	if trail.Attachment1 ~= attBottom then
		trail.Attachment1 = attBottom
	end
	trail.Lifetime = breadcrumbs.Options["Lifetime"]:Get()
	trail.Transparency = buildTransparency()
	trail.Color = buildColor()
end

breadcrumbs = tab:CreateModule({
	Name = "BreadCrumbs",
	Description = "Leaves a smooth trail behind your character",
	Suffix = "Theme",
	Callback = function(enabled)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if not enabled then
			destroyTrail()
			return
		end
		connection = RunService.Heartbeat:Connect(function()
			local character = LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not root or not core.Entity.isAlive(character) then
				return
			end
			ensureTrail(root)
		end)
	end,
})

local colorOption, fadeOption, speedOption
local function syncColorOptions(mode)
	if colorOption then
		colorOption:SetVisible(mode == "Custom" or mode == "Gradient")
	end
	if fadeOption then
		fadeOption:SetVisible(mode == "Gradient")
	end
	if speedOption then
		speedOption:SetVisible(mode == "Rainbow")
	end
end

breadcrumbs:AddDropdown({
	Name = "Color Mode",
	Options = {"Theme", "Gradient", "Rainbow", "Custom"},
	Default = "Theme",
	Callback = function(value)
		breadcrumbs:SetSuffix(value)
		syncColorOptions(value)
	end,
})

colorOption = breadcrumbs:AddColorPicker({
	Name = "Color",
	Default = Color3.fromRGB(0, 170, 255),
})

fadeOption = breadcrumbs:AddColorPicker({
	Name = "Fade Color",
	Default = Color3.fromRGB(255, 0, 170),
})

speedOption = breadcrumbs:AddSlider({
	Name = "Rainbow Speed",
	Min = 1,
	Max = 10,
	Default = 3,
	Step = 1,
})

breadcrumbs:AddToggle({
	Name = "Fade Out",
	Description = "Smoothly fades the tail of the trail",
	Default = true,
})

breadcrumbs:AddSlider({
	Name = "Opacity",
	Min = 0.1,
	Max = 1,
	Default = 0.9,
	Decimals = 2,
})

breadcrumbs:AddSlider({
	Name = "Lifetime",
	Min = 0.5,
	Max = 10,
	Default = 2.5,
	Decimals = 1,
	Suffix = "s",
})

breadcrumbs:AddSlider({
	Name = "Thickness",
	Min = 0.1,
	Max = 5,
	Default = 0.5,
	Decimals = 1,
})

breadcrumbs:AddSlider({
	Name = "Height",
	Min = -5,
	Max = 5,
	Default = -2.5,
	Decimals = 1,
})

syncColorOptions("Theme")

Volt:OnUnload(function()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	destroyTrail()
end)

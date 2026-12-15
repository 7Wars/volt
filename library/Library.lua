local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")
local StatsService = game:GetService("Stats")

local LocalPlayer = Players.LocalPlayer
local GlobalEnvironment = (getgenv and getgenv()) or _G

if GlobalEnvironment.VoltLib and type(GlobalEnvironment.VoltLib.Unload) == "function" then
	pcall(function()
		GlobalEnvironment.VoltLib:Unload()
	end)
end

local Volt = {
	Version = nil,
	VersionUrl = "https://raw.githubusercontent.com/7Wars/private/refs/heads/main/version.volt",
	SearchMode = "Both",
	BlockInput = true,
	Name = "VOLT",
	Folder = "Volt",
	Modules = {},
	ModuleList = {},
	Tabs = {},
	Flags = {},
	Profile = "default",
	MenuKey = Enum.KeyCode.RightShift,
	Accent = Color3.fromHSV(0.6, 0.72, 1),
	Rainbow = false,
	RainbowSpeed = 3,
	Gradient = false,
	GradientColor = Color3.fromRGB(140, 180, 255),
	GradientSpeed = 3,
	AccentOutlines = false,
	UserScale = 1,
	BlurEnabled = false,
	NotificationsEnabled = true,
	Quiet = true,
	ModuleAlerts = true,
	AutoSave = true,
	Visible = false,
	_connections = {},
	_binds = {},
	_profileListeners = {},
	_unloadHooks = {},
	_sortHooks = {},
	_listening = false,
	_ready = false,
	_loading = false,
}

local Theme = {
	Window = Color3.fromRGB(8, 8, 8),
	Sidebar = Color3.fromRGB(14, 14, 14),
	Panel = Color3.fromRGB(12, 12, 12),
	Card = Color3.fromRGB(16, 16, 16),
	Element = Color3.fromRGB(24, 24, 24),
	Hover = Color3.fromRGB(34, 34, 34),
	Track = Color3.fromRGB(48, 48, 48),
	Stroke = Color3.fromRGB(36, 36, 36),
	Text = Color3.fromRGB(240, 240, 240),
	SubText = Color3.fromRGB(135, 135, 135),
	Success = Color3.fromRGB(80, 220, 130),
	Warning = Color3.fromRGB(255, 184, 76),
	Error = Color3.fromRGB(255, 92, 100),
	FontBold = Enum.Font.GothamBold,
	FontMed = Enum.Font.GothamMedium,
	Font = Enum.Font.Gotham,
}

local Presets = {
	["Black & Blue"] = Color3.fromRGB(62, 125, 255),
	["Black & White"] = Color3.fromRGB(245, 245, 245),
	Ocean = Color3.fromRGB(70, 119, 255),
	Violet = Color3.fromRGB(158, 98, 255),
	Crimson = Color3.fromRGB(255, 70, 92),
	Emerald = Color3.fromRGB(52, 211, 140),
	Sunset = Color3.fromRGB(255, 140, 66),
	Winter = Color3.fromRGB(150, 214, 255),
}
local PresetOrder = {
	"Black & Blue",
	"Black & White",
	"Ocean",
	"Violet",
	"Crimson",
	"Emerald",
	"Sunset",
	"Winter",
	"Custom",
}
Volt.Accent = Presets["Black & Blue"]
Volt.IconFolder = "Volt/assets/icons"
Volt.AssetFolder = "Volt/assets"
Volt.LogoFile = "Volt/assets/logo.png"
Volt.SnowAmount = 70

local function New(class, props)
	local instance = Instance.new(class)
	local parent
	for key, value in pairs(props or {}) do
		if key == "Parent" then
			parent = value
		else
			instance[key] = value
		end
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

local function Corner(parent, radius)
	return New("UICorner", {
		CornerRadius = UDim.new(0, radius or 6),
		Parent = parent,
	})
end

local function Stroke(parent, color, transparency, thickness)
	return New("UIStroke", {
		Color = color or Theme.Stroke,
		Transparency = transparency or 0,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

local function Padding(parent, left, top, right, bottom)
	return New("UIPadding", {
		PaddingLeft = UDim.new(0, left or 0),
		PaddingTop = UDim.new(0, top or 0),
		PaddingRight = UDim.new(0, right or 0),
		PaddingBottom = UDim.new(0, bottom or 0),
		Parent = parent,
	})
end

local function List(parent, padding, direction)
	return New("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, padding or 0),
		FillDirection = direction or Enum.FillDirection.Vertical,
		Parent = parent,
	})
end

local function Label(parent, text, size, color, font, props)
	local label = New("TextLabel", {
		BackgroundTransparency = 1,
		Text = text or "",
		TextSize = size or 13,
		TextColor3 = color or Theme.Text,
		Font = font or Theme.FontMed,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = parent,
	})
	if props then
		for key, value in pairs(props) do
			label[key] = value
		end
	end
	return label
end

local function Tween(object, duration, props, style, direction)
	local tween =
		TweenService:Create(object, TweenInfo.new(duration or 0.15, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), props)
	tween:Play()
	return tween
end

local function Connect(signal, callback)
	local connection = signal:Connect(callback)
	table.insert(Volt._connections, connection)
	return connection
end

local function Fire(callback, ...)
	if type(callback) ~= "function" then
		return
	end
	task.spawn(function(...)
		local ok, err = pcall(callback, ...)
		if not ok then
			warn("Callback error: " .. tostring(err))
		end
	end, ...)
end

local function RoundTo(value, decimals)
	local multiplier = 10 ^ (decimals or 0)
	return math.floor(value * multiplier + 0.5) / multiplier
end

local function Clamp(value, minimum, maximum)
	return math.max(minimum, math.min(maximum, value))
end

local function Bind(instance, callback)
	callback(Volt.Accent)
	table.insert(Volt._binds, {
		inst = instance,
		fn = callback,
	})
end
local function BindProp(instance, prop)
	Bind(instance, function(color)
		instance[prop] = color
	end)
end

local function ApplyAccent()
	local alive = {}
	for _, binding in ipairs(Volt._binds) do
		if binding.inst and binding.inst.Parent then
			pcall(binding.fn, Volt.Accent)
			table.insert(alive, binding)
		end
	end
	Volt._binds = alive
end

local function AccentStroke(parent, transparency, thickness)
	if not Volt.AccentOutlines then
		return New("UIStroke", {
			Color = Theme.Stroke,
			Transparency = 0,
			Thickness = thickness or 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = parent,
		})
	end
	local stroke = New("UIStroke", {
		Color = Volt.Accent,
		Transparency = transparency or 0.5,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
	Bind(stroke, function(color)
		stroke.Color = color
	end)
	return stroke
end

local function OnAccent(color)
	color = color or Volt.Accent
	local luminance = 0.299 * color.R + 0.587 * color.G + 0.114 * color.B
	return luminance > 0.6 and Color3.fromRGB(10, 10, 10) or Color3.new(1, 1, 1)
end
Volt.OnAccent = OnAccent

local function Escape(text)
	return (tostring(text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function RainbowSequence()
	local pts = {}
	for index = 0, 6 do
		pts[#pts + 1] = ColorSequenceKeypoint.new(index / 6, Color3.fromHSV(index / 6, 0.85, 1))
	end
	return ColorSequence.new(pts)
end

local IconCache = {}

local function ResolveAsset(path)
	local source = GlobalEnvironment.VoltSource
	if source and source.Asset then
		local success, asset = pcall(source.Asset, path)
		return success and asset or nil
	end
	if type(getcustomasset) == "function" and type(isfile) == "function" then
		local success, asset = pcall(function()
			if isfile(path) then
				return getcustomasset(path)
			end
		end)
		if success and asset then
			return asset
		end
	end
	return nil
end

local function GetIcon(name)
	if type(name) ~= "string" or name == "" then
		return nil
	end
	if name:find("rbxasset") then
		return name
	end
	local key = name:lower()
	if IconCache[key] ~= nil then
		return IconCache[key] or nil
	end
	local result = ResolveAsset(Volt.IconFolder .. "/" .. key .. ".png") or false
	IconCache[key] = result
	return result or nil
end

local function MakeIcon(parent, name, size, fallback, color)
	local asset = GetIcon(name)
	local icon
	if asset then
		icon = New("ImageLabel", {
			BackgroundTransparency = 1,
			Image = asset,
			Size = UDim2.fromOffset(size, size),
			ImageColor3 = color or Volt.Accent,
			Parent = parent,
		})
		if not color then
			BindProp(icon, "ImageColor3")
		end
	else
		icon = Label(parent, tostring(fallback or name or "?"):sub(1, 1):upper(), math.floor(size * 0.9), color or Volt.Accent, Theme.FontBold, {
			Size = UDim2.fromOffset(size, size),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		if not color then
			BindProp(icon, "TextColor3")
		end
	end
	return icon
end

local function SetIconColor(icon, color)
	if icon:IsA("ImageLabel") then
		icon.ImageColor3 = color
	else
		icon.TextColor3 = color
	end
end

local function MakeCloseIcon(button, size, color)
	local asset = GetIcon("x")
	if not asset then
		return nil
	end
	button.Text = ""
	return New("ImageLabel", {
		BackgroundTransparency = 1,
		Image = asset,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		ImageColor3 = color,
		ZIndex = button.ZIndex + 1,
		Parent = button,
	})
end

local LogoAspect = 4.25
local LogoAsset

local function GetLogoAsset()
	if LogoAsset ~= nil then
		return LogoAsset or nil
	end
	LogoAsset = ResolveAsset(Volt.LogoFile) or false
	return LogoAsset or nil
end

local function MakeLogo(parent, height, props, bindToAccent)
	local asset = GetLogoAsset()
	if not asset then
		return nil
	end
	local logo = New("ImageLabel", {
		BackgroundTransparency = 1,
		Image = asset,
		ImageColor3 = Volt.Accent,
		ScaleType = Enum.ScaleType.Fit,
		Size = UDim2.fromOffset(math.floor(height * LogoAspect + 0.5), height),
		Parent = parent,
	})
	if props then
		for key, value in pairs(props) do
			logo[key] = value
		end
	end
	if bindToAccent ~= false then
		BindProp(logo, "ImageColor3")
	end
	return logo
end

local function Shine(target, options)
	if not target or not target.Parent then
		return
	end
	options = options or {}
	local overlay = target:Clone()
	overlay.Name = "Shine"
	for _, child in ipairs(overlay:GetChildren()) do
		child:Destroy()
	end
	if overlay:IsA("ImageLabel") then
		overlay.ImageColor3 = Color3.new(1, 1, 1)
		overlay.ImageTransparency = 0
	else
		overlay.TextColor3 = Color3.new(1, 1, 1)
		overlay.TextTransparency = 0
	end
	overlay.ZIndex = target.ZIndex + 1
	local width = options.Width or 0.12
	local grad = New("UIGradient", {
		Rotation = options.Rotation or 22,
		Offset = Vector2.new(-1.2, 0),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(math.max(0.5 - width, 0.01), 1),
			NumberSequenceKeypoint.new(0.5, options.Strength or 0.05),
			NumberSequenceKeypoint.new(math.min(0.5 + width, 0.99), 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = overlay,
	})
	overlay.Parent = target.Parent
	local tween = Tween(grad, options.Duration or 0.9, {Offset = Vector2.new(1.2, 0)}, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
	tween.Completed:Connect(function()
		overlay:Destroy()
	end)
end

Volt.Shine = function(_, target, options)
	Shine(target, options)
end

local function GetGuiParent()
	local ok, interface = pcall(function()
		return (gethui and gethui()) or CoreGui
	end)
	if ok and interface then
		return interface
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local Gui = New("ScreenGui", {
	Name = "VoltUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 2147483647,
	OnTopOfCoreBlur = true,
	Parent = GetGuiParent(),
})

Gui:GetPropertyChangedSignal("DisplayOrder"):Connect(function()
	if Gui.DisplayOrder ~= 2147483647 then
		Gui.DisplayOrder = 2147483647
	end
end)
Gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not Gui.Enabled and not Volt._unloaded then
		Gui.Enabled = true
	end
end)
do
	local fontEnum = Enum.Font
	local families = {
		Gotham = {
			b = fontEnum.GothamBold,
			m = fontEnum.GothamMedium,
			r = fontEnum.Gotham,
		},
		Montserrat = {
			b = fontEnum.MontserratBold,
			m = fontEnum.MontserratMedium,
			r = fontEnum.Montserrat,
		},
		["Source Sans"] = {
			b = fontEnum.SourceSansBold,
			m = fontEnum.SourceSansSemibold,
			r = fontEnum.SourceSans,
		},
		Arial = {
			b = fontEnum.ArialBold,
			m = fontEnum.Arial,
			r = fontEnum.Arial,
		},
		Ubuntu = {
			b = fontEnum.Ubuntu,
			m = fontEnum.Ubuntu,
			r = fontEnum.Ubuntu,
		},
		Mono = {
			b = fontEnum.RobotoMono,
			m = fontEnum.RobotoMono,
			r = fontEnum.RobotoMono,
		},
	}
	local token = {
		[fontEnum.GothamBold] = "b",
		[fontEnum.GothamMedium] = "m",
		[fontEnum.Gotham] = "r",
	}
	local reverse = {}
	for _, weight in ipairs({"b", "m", "r"}) do
		for _, fam in pairs(families) do
			reverse[fam[weight]] = weight
		end
	end
	local skinned = setmetatable({}, {__mode = "k"})
	local function isText(instance)
		return instance:IsA("TextLabel") or instance:IsA("TextButton") or instance:IsA("TextBox")
	end
	local function skin(instance)
		if skinned[instance] or not isText(instance) then
			return
		end
		skinned[instance] = true
		local function fix()
			local weight = token[instance.Font]
			if not weight then
				return
			end
			instance:SetAttribute("VoltW", weight)
			local family = families[Volt.FontName][weight]
			if family ~= instance.Font then
				instance.Font = family
			end
		end
		fix()
		instance:GetPropertyChangedSignal("Font"):Connect(fix)
	end
	Volt.FontName = "Gotham"
	Volt.FontFamilies = families
	Volt.FontOrder = {"Gotham", "Montserrat", "Source Sans", "Arial", "Ubuntu", "Mono"}
	Gui.DescendantAdded:Connect(skin)

	function Volt:CurFont(weight)
		return families[self.FontName][weight or "m"]
	end

	function Volt:SetFont(name)
		local fam = families[name]
		if not fam then
			return
		end
		self.FontName = name
		for _, descendant in ipairs(Gui:GetDescendants()) do
			if isText(descendant) then
				skin(descendant)
				local weight = descendant:GetAttribute("VoltW") or token[descendant.Font] or reverse[descendant.Font] or "r"
				descendant:SetAttribute("VoltW", weight)
				descendant.Font = fam[weight]
			end
		end
		if self.Arraylist then
			self.Arraylist:Refresh()
		end
	end
end

local Hud = New("Frame", {
	Name = "Hud",
	BackgroundTransparency = 1,
	Size = UDim2.fromScale(1, 1),
	Parent = Gui,
})
Volt.Hud = Hud
Volt.Theme = Theme
local Tip = New("Frame", {
	Name = "Tooltip",
	BackgroundColor3 = Theme.Window,
	BorderSizePixel = 0,
	AutomaticSize = Enum.AutomaticSize.XY,
	Visible = false,
	ZIndex = 100000,
	Parent = Gui,
})
Corner(Tip, 6)
Stroke(Tip, Theme.Stroke, 0)
New("UISizeConstraint", {
	MaxSize = Vector2.new(260, 400),
	Parent = Tip,
})
Padding(Tip, 9, 6, 9, 6)
local TipLabel = Label(Tip, "", 12, Theme.Text, Theme.Font, {
	AutomaticSize = Enum.AutomaticSize.XY,
	Size = UDim2.fromOffset(0, 0),
	TextWrapped = true,
	ZIndex = 100001,
})
local tipToken = 0

local function HideTip()
	tipToken = tipToken + 1
	Tip.Visible = false
end

local function PlaceTip()
	local mouse = UserInputService:GetMouseLocation()
	local viewport = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
	local size = Tip.AbsoluteSize
	local x = Clamp(mouse.X + 14, 4, math.max(4, viewport.X - size.X - 4))
	local y = mouse.Y + 18
	if y + size.Y > viewport.Y - 4 then
		y = mouse.Y - size.Y - 10
	end
	Tip.Position = UDim2.fromOffset(x, math.max(4, y))
end

Connect(RunService.RenderStepped, function()
	if not Tip.Visible then
		return
	end
	if not Volt.Visible then
		HideTip()
		return
	end
	PlaceTip()
end)

function Volt:AttachTooltip(instance, getText)
	if not instance then
		return
	end
	instance.MouseEnter:Connect(function()
		tipToken = tipToken + 1
		local token = tipToken
		task.delay(0.35, function()
			if token ~= tipToken or not Volt.Visible then
				return
			end
			local text = type(getText) == "function" and getText() or getText
			if type(text) ~= "string" or text == "" then
				return
			end
			TipLabel.Text = text
			PlaceTip()
			Tip.Visible = true
		end)
	end)
	instance.MouseLeave:Connect(HideTip)
end

local Blur = New("BlurEffect", {
	Name = "VoltBlur",
	Size = 0,
	Parent = Lighting,
})

local NotifHolder = New("Frame", {
	Name = "Notifications",
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -14, 1, -14),
	Size = UDim2.new(0, 300, 1, -28),
	Parent = Hud,
})
New("UIListLayout", {
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 8),
	VerticalAlignment = Enum.VerticalAlignment.Bottom,
	HorizontalAlignment = Enum.HorizontalAlignment.Right,
	Parent = NotifHolder,
})
local notifCounter = 0
local NotifStyles = {
	Info = {
		icon = "notif_info",
		color = Color3.fromRGB(170, 170, 170),
	},
	Success = {
		icon = "notif_info",
		color = Color3.fromRGB(80, 220, 130),
	},
	Warning = {
		icon = "notif_warning",
		color = Color3.fromRGB(255, 150, 50),
	},
	Alert = {
		icon = "notif_alert",
		color = Color3.fromRGB(255, 72, 84),
	},
}
NotifStyles.Error = NotifStyles.Alert

function Volt:Notify(options)
	if not self.NotificationsEnabled then
		return
	end
	options = options or {}
	if self.Quiet and not options.Force then
		return
	end
	notifCounter = notifCounter + 1
	local duration = options.Duration or 4
	local style = NotifStyles[options.Type or "Info"] or NotifStyles.Info
	local col = style.color
	local width, height = 270, 56

	local wrap = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(0, width, 0, 0),
		LayoutOrder = notifCounter,
		Parent = NotifHolder,
	})
	local card = New("Frame", {
		BackgroundColor3 = Theme.Window,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Size = UDim2.new(1, 0, 0, height),
		Position = UDim2.new(1, width + 40, 0, 0),
		Parent = wrap,
	})
	Corner(card, 8)
	Stroke(card, Theme.Stroke, 0.15)

	local textWidth = width - 66
	local titleStr = tostring(options.Title or Volt.Name)
	local bodyStr = tostring(options.Text or "")
	local titleLabel = Label(card, titleStr, 13, Theme.Text, Theme.FontBold, {
		Position = UDim2.fromOffset(54, 9),
		Size = UDim2.new(1, -66, 0, 16),
		TextWrapped = false,
	})
	local bodyLabel = Label(card, bodyStr, 12, Theme.SubText, Theme.Font, {
		Position = UDim2.fromOffset(54, 27),
		Size = UDim2.new(1, -66, 0, 16),
		TextWrapped = false,
	})
	local function fitSize(label, text, maxSize, minSize)
		for size = maxSize, minSize, -1 do
			local measured = TextService:GetTextSize(text, size, label.Font, Vector2.new(10000, 100)).X
			if measured <= textWidth - 2 then
				return size, true
			end
		end
		return minSize, false
	end
	local titleSize = fitSize(titleLabel, titleStr, 13, 7)
	titleLabel.TextSize = titleSize
	local bodySize, bodyFits = fitSize(bodyLabel, bodyStr, 12, 8)
	if bodyFits then
		bodyLabel.TextSize = bodySize
	else
		bodyLabel.TextSize = 10
		bodyLabel.TextWrapped = true
		bodyLabel.TextYAlignment = Enum.TextYAlignment.Top
		local wrapped = TextService:GetTextSize(bodyStr, 10, bodyLabel.Font, Vector2.new(textWidth, 1000)).Y
		wrapped = math.min(wrapped, 60)
		bodyLabel.Size = UDim2.new(1, -66, 0, wrapped)
		height = math.max(height, 27 + wrapped + 13)
	end
	card.Size = UDim2.new(1, 0, 0, height)

	local asset = GetIcon(style.icon)
	if asset then
		New("ImageLabel", {
			BackgroundTransparency = 1,
			Image = asset,
			Size = UDim2.fromOffset(30, 30),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(30, height / 2 - 1),
			Parent = card,
		})
	else
		Label(card, "!", 20, col, Theme.FontBold, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(29, height / 2 - 1),
			Size = UDim2.fromOffset(26, 26),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	end
	local prog = New("Frame", {
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = col,
		Parent = card,
	})
	local click = New("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 10,
		Parent = card,
	})

	local dead = false
	local function dismiss()
		if dead then
			return
		end
		dead = true
		Tween(card, 0.35, {Position = UDim2.new(1, width + 40, 0, 0)}, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		task.wait(0.3)
		Tween(wrap, 0.25, {Size = UDim2.new(0, width, 0, 0)}, Enum.EasingStyle.Quint)
		task.wait(0.27)
		wrap:Destroy()
	end
	click.MouseButton1Click:Connect(function()
		task.spawn(dismiss)
	end)

	task.spawn(function()
		Tween(wrap, 0.25, {Size = UDim2.new(0, width, 0, height)}, Enum.EasingStyle.Quint)
		task.wait(0.08)
		Tween(card, 0.6, {Position = UDim2.fromOffset(0, 0)}, Enum.EasingStyle.Quint)
		Tween(prog, duration, {Size = UDim2.new(0, 0, 0, 2)}, Enum.EasingStyle.Linear)
	end)
	task.delay(duration + 0.4, function()
		task.spawn(dismiss)
	end)
end

local Arraylist = {
	Entries = {},
	Settings = {
		Enabled = false,
		Watermark = false,
		Position = "Right",
		Sort = "Length",
		Outline = "Side Bar",
		ColorMode = "Accent",
		ColorSpeed = 3,
		GradColor = Color3.fromRGB(140, 180, 255),
		SuffixFormat = "Module Suffix",
		SuffixColorMode = "Default",
		SuffixColor = Color3.fromRGB(150, 150, 150),
		WatermarkColorMode = "Theme",
		WatermarkColor = Color3.fromRGB(62, 125, 255),
		WatermarkGradientColor = Color3.fromRGB(140, 180, 255),
		WatermarkGradientSpeed = 3,
		BackgroundColorMode = "Black",
		BackgroundColor = Color3.new(0, 0, 0),
		Locked = false,
		Lowercase = false,
		Suffix = true,
		Background = 0.5,
		TextSize = 14,
		Hidden = {},
	},
}
Volt.Arraylist = Arraylist
Arraylist.Offset = Vector2.new(0, 0)

local ALHolder = New("Frame", {
	Name = "Arraylist",
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -8, 0, 8),
	Size = UDim2.new(0, 320, 1, -16),
	Parent = Hud,
})
local ALLayout = New("UIListLayout", {
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 0),
	HorizontalAlignment = Enum.HorizontalAlignment.Right,
	Parent = ALHolder,
})

local ALLogoFrame = New("Frame", {
	Name = "Logo",
	BackgroundTransparency = 1,
	LayoutOrder = 0,
	Size = UDim2.new(0, 160, 0, 40),
	Parent = ALHolder,
})
local ALLogo = MakeLogo(ALLogoFrame, 30, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -2, 0, 2),
}, false)
if ALLogo then
	ALLogoFrame.Size = UDim2.new(0, ALLogo.Size.X.Offset + 6, 0, 38)
else
	ALLogo = Label(ALLogoFrame, "VOLT", 26, Volt.Accent, Theme.FontBold, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -2, 0, 2),
		Size = UDim2.fromOffset(120, 30),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	ALLogoFrame.Size = UDim2.fromOffset(126, 38)
end
local ALLogoGradient = New("UIGradient", {
	Color = ColorSequence.new(Color3.new(1, 1, 1)),
	Parent = ALLogo,
})

local TabGui = {
	Enabled = false,
	InMods = false,
	Cat = 1,
	Mod = 1,
	CatW = 150,
	ModW = 176,
	DefaultOffset = Vector2.new(0, 62),
	Locked = false,
	Settings = {
		Position = "Left",
		Background = 0.25,
		BlockInput = true,
		Wrap = true,
	},
}
TabGui.Offset = TabGui.DefaultOffset
Volt.TabGui = TabGui

function Arraylist:ApplyPosition()
	local offset = self.Offset
	local right = self.Settings.Position == "Right"
	local stacked = TabGui.Enabled and TabGui.Settings.Position == self.Settings.Position and math.abs(TabGui.Offset.X) < 1 and math.abs(offset.X) < 1
	local shift = stacked and (TabGui.CatW + 8) or 0
	ALHolder.Position = right and UDim2.new(1, -8 + offset.X - shift, 0, 8 + offset.Y) or UDim2.new(0, 8 + offset.X + shift, 0, 8 + offset.Y)
end

function Arraylist:ColorAt(index)
	local settings = self.Settings
	local elapsed = os.clock() * settings.ColorSpeed * 0.15
	if settings.ColorMode == "Rainbow" then
		return Color3.fromHSV((elapsed * 0.5 + index * 0.035) % 1, 0.8, 1)
	elseif settings.ColorMode == "Gradient" then
		local wave = (math.sin(elapsed * 6 - index * 0.4) + 1) / 2
		return Volt.Accent:Lerp(settings.GradColor, wave)
	end
	return Volt.Accent
end

function Arraylist:SuffixColorAt(index)
	local settings = self.Settings
	if settings.SuffixColorMode == "Module" then
		return self:ColorAt(index)
	elseif settings.SuffixColorMode == "Theme" then
		return Volt.Accent
	elseif settings.SuffixColorMode == "Custom" then
		return settings.SuffixColor or Color3.fromRGB(150, 150, 150)
	end
	return Color3.fromRGB(150, 150, 150)
end

function Arraylist:WatermarkColor()
	if self.Settings.WatermarkColorMode == "Custom" then
		return self.Settings.WatermarkColor or Volt.Accent
	end
	return Volt.Accent
end

function Arraylist:ApplyWatermarkColor()
	if self.Settings.WatermarkColorMode == "Gradient" then
		if ALLogo:IsA("ImageLabel") then
			ALLogo.ImageColor3 = Color3.new(1, 1, 1)
		else
			ALLogo.TextColor3 = Color3.new(1, 1, 1)
		end
		ALLogoGradient.Color = ColorSequence.new(Volt.Accent, self.Settings.WatermarkGradientColor or Color3.fromRGB(140, 180, 255))
	else
		local color = self:WatermarkColor()
		if ALLogo:IsA("ImageLabel") then
			ALLogo.ImageColor3 = color
		else
			ALLogo.TextColor3 = color
		end
		ALLogoGradient.Color = ColorSequence.new(Color3.new(1, 1, 1))
	end
end

function Arraylist:BackgroundColor()
	local mode = self.Settings.BackgroundColorMode
	if mode == "Theme" then
		return Theme.Window
	elseif mode == "Accent" then
		return Volt.Accent
	elseif mode == "Custom" then
		return self.Settings.BackgroundColor or Color3.new(0, 0, 0)
	end
	return Color3.new(0, 0, 0)
end

local function RichColor(color)
	return string.format(
		"rgb(%d,%d,%d)",
		math.floor(color.R * 255 + 0.5),
		math.floor(color.G * 255 + 0.5),
		math.floor(color.B * 255 + 0.5)
	)
end

Arraylist.Styles = {
	["None"] = {},
	["Side Bar"] = {outer = true},
	["Inner Bar"] = {inner = true},
	["Both Sides"] = {
		outer = true,
		inner = true,
	},
	["Connected"] = {
		inner = true,
		top = true,
		bottom = true,
	},
	["Outline"] = {
		outer = true,
		inner = true,
		top = true,
		bottom = true,
	},
	["Underline"] = {bottomFull = true},
	["Top Line"] = {topFull = true},
}
Arraylist.StyleOrder = {"None", "Side Bar", "Inner Bar", "Both Sides", "Connected", "Outline", "Underline", "Top Line"}

local function ArraylistRichText(entry, suffixColor)
	local name = Escape(entry.NameStr or entry.Text or entry.Key)
	local suffix = Escape(entry.SufStr or "")
	if suffix == "" then
		return name
	end
	local color = RichColor(suffixColor)
	if entry.SuffixFormat == "Suffix Only" then
		return '<font color="' .. color .. '">' .. suffix .. "</font>"
	elseif entry.SuffixFormat == "Module [Suffix]" then
		return name .. '<font color="' .. color .. '"> [' .. suffix .. "]</font>"
	end
	return name .. '<font color="' .. color .. '"> ' .. suffix .. "</font>"
end

function Arraylist:Recolor()
	local backgroundColor = self:BackgroundColor()
	self:ApplyWatermarkColor()
	for _, entry in pairs(self.Entries) do
		if entry.Label and entry.Label.Parent then
			local index = entry.Index or 1
			local color = self:ColorAt(index)
			local suffixColor = self:SuffixColorAt(index)
			entry.Bg.BackgroundColor3 = backgroundColor
			entry.Bg.BackgroundTransparency = self.Settings.Background
			entry.Label.TextColor3 = entry.SuffixOnly and suffixColor or color
			entry.Label.Text = ArraylistRichText(entry, suffixColor)
			for _, line in ipairs(entry.Lines) do
				line.BackgroundColor3 = color
			end
		end
	end
end

function Arraylist:IsHidden(name)
	return self.Settings.Hidden[tostring(name):lower()] == true
end

function Arraylist:Refresh()
	local settings = self.Settings
	local right = settings.Position == "Right"
	ALHolder.Visible = settings.Enabled
	ALLogoFrame.Visible = settings.Enabled and settings.Watermark == true
	self:ApplyWatermarkColor()
	ALLogo.AnchorPoint = Vector2.new(right and 1 or 0, 0)
	ALLogo.Position = right and UDim2.new(1, -2, 0, 2) or UDim2.new(0, 2, 0, 2)
	if ALLogo:IsA("TextLabel") then
		ALLogo.TextXAlignment = right and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
	end
	ALHolder.AnchorPoint = Vector2.new(right and 1 or 0, 0)
	self:ApplyPosition()
	ALLayout.HorizontalAlignment = right and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left

	local list = {}
	for _, entry in pairs(self.Entries) do
		if self:IsHidden(entry.Key) then
			entry.Frame.Visible = false
		else
			list[#list + 1] = entry
		end
	end
	local style = self.Styles[settings.Outline] or self.Styles["Side Bar"]
	local LineThickness = 2
	local padL = 10 + (((right and style.inner) or (not right and style.outer)) and 3 or 0)
	local padR = 10 + (((right and style.outer) or (not right and style.inner)) and 3 or 0)
	for _, entry in ipairs(list) do
		local name = settings.Lowercase and entry.Text:lower() or entry.Text
		local suffix = (settings.Suffix and entry.Suffix ~= "") and (settings.Lowercase and entry.Suffix:lower() or entry.Suffix) or ""
		local suffixFormat = settings.SuffixFormat or "Module Suffix"
		entry.NameStr, entry.SufStr, entry.SuffixFormat = name, suffix, suffixFormat
		entry.SuffixOnly = suffix ~= "" and suffixFormat == "Suffix Only"
		if suffix == "" then
			entry.Plain = name
		elseif suffixFormat == "Suffix Only" then
			entry.Plain = suffix
		elseif suffixFormat == "Module [Suffix]" then
			entry.Plain = name .. " [" .. suffix .. "]"
		else
			entry.Plain = name .. " " .. suffix
		end
		entry.Width = TextService:GetTextSize(entry.Plain, settings.TextSize, Volt:CurFont("m"), Vector2.new(1000, 100)).X + padL + padR
	end
	table.sort(list, function(first, second)
		if settings.Sort == "Length" and first.Width ~= second.Width then
			return first.Width > second.Width
		end
		return first.Plain:lower() < second.Plain:lower()
	end)
	local innerAnchor = right and 0 or 1
	for index, entry in ipairs(list) do
		entry.Index = index
		entry.Frame.LayoutOrder = index
		entry.Frame.Visible = settings.Enabled
		entry.Bg.BackgroundTransparency = settings.Background
		entry.Bg.BackgroundColor3 = self:BackgroundColor()
		local target = UDim2.new(0, entry.Width, 0, settings.TextSize + 6)
		entry.Bg.Size = UDim2.new(1, 0, 0, settings.TextSize + 6)
		Tween(entry.Frame, 0.3, {Size = target}, Enum.EasingStyle.Quint)
		if not entry.Spawned then
			entry.Spawned = true
			entry.Frame.Size = UDim2.new(0, entry.Width, 0, 0)
			entry.Bg.Position = UDim2.fromOffset((right and 1 or -1) * (entry.Width + 24), 0)
			Tween(entry.Frame, 0.3, {Size = target}, Enum.EasingStyle.Quint)
			task.delay(0.06, function()
				if entry.Bg and entry.Bg.Parent then
					Tween(entry.Bg, 0.6, {Position = UDim2.fromOffset(0, 0)}, Enum.EasingStyle.Quint)
				end
			end)
		end
		entry.Label.TextSize = settings.TextSize
		entry.Label.Position = UDim2.new(0, padL, 0, 0)
		entry.Label.Size = UDim2.new(1, -(padL + padR), 1, 0)
		entry.Bar.Visible = style.outer and true or false
		entry.Bar.Size = UDim2.new(0, LineThickness, 1, 0)
		entry.Bar.Position = right and UDim2.new(1, -LineThickness, 0, 0) or UDim2.new(0, 0, 0, 0)
		entry.Bar2.Visible = style.inner and true or false
		entry.Bar2.Size = UDim2.new(0, LineThickness, 1, 0)
		entry.Bar2.Position = right and UDim2.new(0, 0, 0, 0) or UDim2.new(1, -LineThickness, 0, 0)
		local nextW = list[index + 1] and list[index + 1].Width or 0
		local prevW = list[index - 1] and list[index - 1].Width or 0
		local topLen, botLen = 0, 0
		if style.top then
			topLen = (index == 1) and entry.Width or math.max(0, entry.Width - prevW)
		end
		if style.bottom then
			botLen = math.max(0, entry.Width - nextW)
		end
		entry.Top.Visible = style.topFull or topLen > 0
		entry.Top.AnchorPoint = Vector2.new(innerAnchor, 0)
		entry.Top.Position = UDim2.new(innerAnchor, 0, 0, 0)
		entry.Top.Size = style.topFull and UDim2.new(1, 0, 0, LineThickness) or UDim2.new(0, topLen, 0, LineThickness)
		entry.Bottom.Visible = style.bottomFull or botLen > 0
		entry.Bottom.AnchorPoint = Vector2.new(innerAnchor, 1)
		entry.Bottom.Position = UDim2.new(innerAnchor, 0, 1, 0)
		entry.Bottom.Size = style.bottomFull and UDim2.new(1, 0, 0, LineThickness) or UDim2.new(0, botLen, 0, LineThickness)
	end
	self:Recolor()
end

function Arraylist:Add(key, text, suffix)
	local entry = self.Entries[key]
	if entry then
		entry.Text, entry.Suffix = text or entry.Text, suffix or entry.Suffix
		return self:Refresh()
	end
	entry = {
		Key = key,
		Text = text or key,
		Suffix = suffix or "",
	}
	entry.Frame = New("Frame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 10, 0, 0),
		Parent = ALHolder,
	})
	entry.Bg = New("Frame", {
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = entry.Frame,
	})
	entry.Label = New("TextLabel", {
		BackgroundTransparency = 1,
		RichText = true,
		Font = Theme.FontMed,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Volt.Accent,
		TextTransparency = 1,
		Parent = entry.Bg,
	})
	local function line()
		return New("Frame", {
			BorderSizePixel = 0,
			BackgroundColor3 = Volt.Accent,
			Visible = false,
			Parent = entry.Bg,
		})
	end
	entry.Bar, entry.Bar2, entry.Top, entry.Bottom = line(), line(), line(), line()
	entry.Lines = {entry.Bar, entry.Bar2, entry.Top, entry.Bottom}
	self.Entries[key] = entry
	self:Refresh()
	Tween(entry.Label, 0.15, {TextTransparency = 0})
end

function Arraylist:Remove(key)
	local entry = self.Entries[key]
	if not entry then
		return
	end
	self.Entries[key] = nil
	local right = self.Settings.Position == "Right"
	Tween(
		entry.Bg,
		0.4,
		{Position = UDim2.fromOffset((right and 1 or -1) * ((entry.Width or 60) + 24), 0)},
		Enum.EasingStyle.Quint,
		Enum.EasingDirection.In
	)
	task.delay(0.22, function()
		if entry.Frame and entry.Frame.Parent then
			Tween(entry.Frame, 0.3, {Size = UDim2.new(0, entry.Width or 10, 0, 0)}, Enum.EasingStyle.Quint)
		end
	end)
	task.delay(0.55, function()
		if entry.Frame then
			entry.Frame:Destroy()
		end
	end)
	self:Refresh()
end

function Arraylist:Clear()
	for key in pairs(self.Entries) do
		self:Remove(key)
	end
end

Connect(RunService.Heartbeat, function()
	local settings = Arraylist.Settings
	if settings.Enabled and settings.Watermark and settings.WatermarkColorMode == "Gradient" then
		ALLogoGradient.Offset = Vector2.new(math.sin(os.clock() * settings.WatermarkGradientSpeed * 0.45), 0)
	else
		ALLogoGradient.Offset = Vector2.new(0, 0)
	end
	if Arraylist.Settings.ColorMode ~= "Accent" and Arraylist.Settings.Enabled and next(Arraylist.Entries) then
		Arraylist:Recolor()
	end
end)

function Volt:SetWatermark(visible)
	Arraylist.Settings.Watermark = visible and true or false
	Arraylist:Refresh()
end

do
	local HandleWidth, HandleHeight, HandleGap = 156, 30, 6
	local handleHolder = New("Frame", {
		Name = "TextGuiHandle",
		LayoutOrder = -1,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Size = UDim2.fromOffset(HandleWidth, 0),
		Visible = false,
		Parent = ALHolder,
	})
	local handleFrame = New("Frame", {
		Size = UDim2.new(1, 0, 0, HandleHeight),
		BackgroundColor3 = Theme.Window,
		BorderSizePixel = 0,
		Parent = handleHolder,
	})
	Corner(handleFrame, 6)
	Stroke(handleFrame, Theme.Stroke, 0)
	local grab = New("TextButton", {
		Size = UDim2.new(1, -56, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Parent = handleFrame,
	})
	local icon = MakeIcon(grab, "textgui", 14, "T", Theme.SubText)
	icon.Position = UDim2.fromOffset(11, 8)
	Label(grab, "Text GUI", 13, Theme.Text, Theme.FontMed, {
		Position = UDim2.fromOffset(33, 0),
		Size = UDim2.new(1, -36, 1, 0),
	})

	local function setCol(button, color)
		if button:IsA("ImageButton") then
			button.ImageColor3 = color
		else
			button.TextColor3 = color
		end
	end
	local function IconButton(name, fallback, x)
		local asset = GetIcon(name)
		local button
		if asset then
			button = New("ImageButton", {
				BackgroundTransparency = 1,
				AutoButtonColor = false,
				Image = asset,
				ImageColor3 = Theme.SubText,
				Parent = handleFrame,
			})
		else
			button = New("TextButton", {
				BackgroundTransparency = 1,
				AutoButtonColor = false,
				Text = fallback,
				TextColor3 = Theme.SubText,
				Font = Theme.FontBold,
				TextSize = 12,
				Parent = handleFrame,
			})
		end
		button.AnchorPoint, button.Position, button.Size = Vector2.new(1, 0.5), UDim2.new(1, x, 0.5, 0), UDim2.fromOffset(14, 14)
		return button
	end
	local pin = IconButton("pin", "P", -32)
	local dots = IconButton("dots", "...", -10)
	local function paintPin()
		setCol(pin, Arraylist.Settings.Locked and Volt.Accent or Theme.SubText)
	end
	Bind(pin, paintPin)
	dots.MouseEnter:Connect(function()
		setCol(dots, Theme.Text)
	end)
	dots.MouseLeave:Connect(function()
		setCol(dots, Theme.SubText)
	end)
	pin.MouseButton1Click:Connect(function()
		Arraylist.Settings.Locked = not Arraylist.Settings.Locked
		paintPin()
		Volt:_autosave()
	end)
	dots.MouseButton1Click:Connect(function()
		if Volt.Window and Arraylist._module then
			Volt.Window:Teleport(Arraylist._module)
		end
	end)

	function Arraylist._syncUi()
		if Arraylist._posOpt then
			pcall(function()
				Arraylist._posOpt:Set(Arraylist.Settings.Position, true)
			end)
		end
		paintPin()
	end

	local function viewport()
		local camera = workspace.CurrentCamera
		return camera and camera.ViewportSize or Vector2.new(1280, 720)
	end

	local dragging, startMouse, startOff
	grab.InputBegan:Connect(function(input)
		if Arraylist.Settings.Locked then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			startMouse = Vector2.new(input.Position.X, input.Position.Y)
			startOff = Arraylist.Offset
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End and dragging then
					dragging = false
					Arraylist._syncUi()
					Volt:_autosave()
				end
			end)
		end
	end)
	Connect(UserInputService.InputChanged, function(input)
		if not dragging then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local position = Vector2.new(input.Position.X, input.Position.Y)
		local offset = startOff + (position - startMouse)
		local screenSize = viewport()
		local right = Arraylist.Settings.Position == "Right"
		local minX, maxX
		if right then
			minX, maxX = -(screenSize.X - 8 - HandleWidth), 8
		else
			minX, maxX = -8, screenSize.X - 8 - HandleWidth
		end
		offset = Vector2.new(Clamp(offset.X, minX, maxX), Clamp(offset.Y, -8, screenSize.Y - 90))
		Arraylist.Offset = offset
		local centerX = right and (screenSize.X - 8 + offset.X - HandleWidth / 2) or (8 + offset.X + HandleWidth / 2)
		local want = centerX > screenSize.X / 2 and "Right" or "Left"
		if want ~= Arraylist.Settings.Position then
			local newX = want == "Right" and (centerX - screenSize.X + 8 + HandleWidth / 2) or (centerX - 8 - HandleWidth / 2)
			Arraylist.Settings.Position = want
			Arraylist.Offset = Vector2.new(newX, offset.Y)
			startOff, startMouse = Arraylist.Offset, position
			Arraylist:Refresh()
		else
			Arraylist:ApplyPosition()
		end
	end)

	local editToken = 0
	function Arraylist:SetEditing(enabled)
		editToken = editToken + 1
		local token = editToken
		if enabled then
			handleHolder.Visible = true
			Tween(handleHolder, 0.25, {Size = UDim2.fromOffset(HandleWidth, HandleHeight + HandleGap)}, Enum.EasingStyle.Quint)
		else
			dragging = false
			Tween(handleHolder, 0.2, {Size = UDim2.fromOffset(HandleWidth, 0)}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.22, function()
				if editToken == token then
					handleHolder.Visible = false
				end
			end)
		end
	end
end

function Volt:CreateHandle(options)
	options = options or {}
	local width, height = options.Width or 156, 30
	local HandleLift = height + 6
	local box, liftValue
	local frame = New("Frame", {
		Name = "VoltHandle",
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = Theme.Window,
		BorderSizePixel = 0,
		Parent = options.Parent,
	})
	if options.Lift then
		box = New("Frame", {
			Name = "VoltHandleBox",
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Size = UDim2.fromOffset(width + 2, 0),
			Visible = false,
			Parent = options.Parent,
		})
		frame.Parent = box
		frame.Position = UDim2.fromOffset(1, 1)
		liftValue = New("NumberValue", {
			Value = 0,
			Parent = box,
		})
	end
	Corner(frame, 6)
	Stroke(frame, Theme.Stroke, 0)
	local grab = New("TextButton", {
		Size = UDim2.new(1, -56, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Parent = frame,
	})
	local icon = MakeIcon(grab, options.Icon or "textgui", 14, "T", Theme.SubText)
	icon.Position = UDim2.fromOffset(11, 8)
	Label(grab, options.Title or "Handle", 13, Theme.Text, Theme.FontMed, {
		Position = UDim2.fromOffset(33, 0),
		Size = UDim2.new(1, -36, 1, 0),
	})

	local function setCol(button, color)
		if button:IsA("ImageButton") then
			button.ImageColor3 = color
		else
			button.TextColor3 = color
		end
	end
	local function iconButton(name, fallback, x)
		local asset = GetIcon(name)
		local button
		if asset then
			button = New("ImageButton", {
				BackgroundTransparency = 1,
				AutoButtonColor = false,
				Image = asset,
				ImageColor3 = Theme.SubText,
				Parent = frame,
			})
		else
			button = New("TextButton", {
				BackgroundTransparency = 1,
				AutoButtonColor = false,
				Text = fallback,
				TextColor3 = Theme.SubText,
				Font = Theme.FontBold,
				TextSize = 12,
				Parent = frame,
			})
		end
		button.AnchorPoint, button.Position, button.Size = Vector2.new(1, 0.5), UDim2.new(1, x, 0.5, 0), UDim2.fromOffset(14, 14)
		return button
	end
	local pin = iconButton("pin", "P", -32)
	local dots = iconButton("dots", "...", -10)
	local handle = {
		Frame = frame,
		Grab = grab,
		Container = box or frame,
		Locked = options.Locked and true or false,
	}
	local function paint()
		setCol(pin, handle.Locked and Volt.Accent or Theme.SubText)
	end
	Bind(pin, paint)
	dots.MouseEnter:Connect(function()
		setCol(dots, Theme.Text)
	end)
	dots.MouseLeave:Connect(function()
		setCol(dots, Theme.SubText)
	end)
	pin.MouseButton1Click:Connect(function()
		handle.Locked = not handle.Locked
		paint()
		if options.OnLock then
			options.OnLock(handle.Locked)
		end
	end)
	dots.MouseButton1Click:Connect(function()
		if options.OnDots then
			options.OnDots()
		end
	end)
	function handle:SetLocked(locked)
		self.Locked = locked and true or false
		paint()
	end
	local function applyLift(lifted)
		box.Size = UDim2.fromOffset(width + 2, lifted)
		box.Visible = lifted > 0.5
		if options.OnLift then
			options.OnLift(lifted)
		end
	end
	if liftValue then
		liftValue.Changed:Connect(applyLift)
	end
	function handle:SetOpen(enabled, instant)
		enabled = enabled and true or false
		if not liftValue then
			frame.Visible = enabled
			return
		end
		if self._open == enabled and not instant then
			return
		end
		self._open = enabled
		if self._tween then
			self._tween:Cancel()
			self._tween = nil
		end
		local goal = enabled and HandleLift or 0
		if instant then
			liftValue.Value = goal
			applyLift(goal)
			return
		end
		local tween = TweenService:Create(
			liftValue,
			TweenInfo.new(
				enabled and 0.25 or 0.2,
				enabled and Enum.EasingStyle.Quint or Enum.EasingStyle.Quad,
				enabled and Enum.EasingDirection.Out or Enum.EasingDirection.In
			),
			{Value = goal}
		)
		self._tween = tween
		tween:Play()
	end
	paint()
	return handle
end

function Volt:OnUnload(callback)
	table.insert(self._unloadHooks, callback)
end

function Volt:OnSortUI(callback)
	table.insert(self._sortHooks, callback)
end

function Volt:Confirm(options)
	options = options or {}
	if self._unloaded or self._confirmOpen then
		return
	end
	self._confirmOpen = true
	local width, height = 310, 142

	local overlay = New("TextButton", {
		Name = "VoltConfirm",
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 500,
		Parent = Gui,
	})
	local card = New("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 14),
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = Theme.Window,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Active = true,
		ZIndex = 501,
		Parent = overlay,
	})
	Corner(card, 10)
	Stroke(card, Theme.Stroke, 0.1)

	local textX = 20
	local icon = GetIcon("notif_warning")
	if icon then
		New("ImageLabel", {
			BackgroundTransparency = 1,
			Image = icon,
			Position = UDim2.fromOffset(20, 17),
			Size = UDim2.fromOffset(22, 22),
			Parent = card,
		})
		textX = 52
	end
	Label(card, options.Title or "Are you sure?", 15, Theme.Text, Theme.FontBold, {
		Position = UDim2.fromOffset(textX, 18),
		Size = UDim2.new(1, -(textX + 16), 0, 20),
	})
	Label(card, options.Text or "", 12, Theme.SubText, Theme.Font, {
		Position = UDim2.fromOffset(20, 50),
		Size = UDim2.new(1, -40, 0, 36),
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})

	local function makeButton(text, position, primary)
		local button = New("TextButton", {
			AutoButtonColor = false,
			Text = text,
			Font = Theme.FontBold,
			TextSize = 12,
			TextColor3 = Theme.Text,
			BackgroundColor3 = primary and Volt.Accent or Theme.Element,
			BorderSizePixel = 0,
			Position = position,
			Size = UDim2.new(0.5, -26, 0, 32),
			Parent = card,
		})
		Corner(button, 6)
		if primary then
			Bind(button, function(color)
				button.BackgroundColor3 = color
				local luma = color.R * 0.299 + color.G * 0.587 + color.B * 0.114
				button.TextColor3 = luma > 0.6 and Color3.fromRGB(12, 12, 12) or Color3.new(1, 1, 1)
			end)
			button.MouseEnter:Connect(function()
				Tween(button, 0.12, {BackgroundTransparency = 0.15})
			end)
			button.MouseLeave:Connect(function()
				Tween(button, 0.12, {BackgroundTransparency = 0})
			end)
		else
			Stroke(button, Theme.Stroke, 0.1)
			button.MouseEnter:Connect(function()
				Tween(button, 0.12, {BackgroundColor3 = Theme.Hover})
			end)
			button.MouseLeave:Connect(function()
				Tween(button, 0.12, {BackgroundColor3 = Theme.Element})
			end)
		end
		return button
	end
	local cancelButton = makeButton(options.CancelText or "Cancel", UDim2.new(0, 20, 1, -48), false)
	local confirmButton = makeButton(options.ConfirmText or "Yes", UDim2.new(0.5, 6, 1, -48), true)

	local closed = false
	local escapeConnection
	local function close(confirmed)
		if closed then
			return
		end
		closed = true
		if escapeConnection then
			escapeConnection:Disconnect()
		end
		Tween(overlay, 0.2, {BackgroundTransparency = 1})
		Tween(card, 0.2, {GroupTransparency = 1, Position = UDim2.new(0.5, 0, 0.5, 10)}, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		task.delay(0.22, function()
			overlay:Destroy()
			Volt._confirmOpen = false
			if confirmed and options.OnConfirm then
				task.spawn(options.OnConfirm)
			end
		end)
	end
	cancelButton.MouseButton1Click:Connect(function()
		close(false)
	end)
	confirmButton.MouseButton1Click:Connect(function()
		close(true)
	end)
	overlay.MouseButton1Click:Connect(function()
		close(false)
	end)
	escapeConnection = UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Escape then
			close(false)
		end
	end)

	Tween(overlay, 0.25, {BackgroundTransparency = 0.55})
	Tween(card, 0.35, {GroupTransparency = 0, Position = UDim2.fromScale(0.5, 0.5)}, Enum.EasingStyle.Quint)
end

function Volt:SortUI(skipConfirm)
	if self._sorting then
		return
	end
	if skipConfirm then
		return self:_sortNow()
	end
	self:Confirm({
		Title = "Are you sure?",
		Text = "Every HUD will slide back to its default position.",
		ConfirmText = "Sort UI",
		CancelText = "Cancel",
		OnConfirm = function()
			self:_sortNow()
		end,
	})
end

function Volt:_sortNow()
	if self._sorting or self._unloaded then
		return
	end
	self._sorting = true
	local ok, err = pcall(function()
		local camera = workspace.CurrentCamera
		local screen = camera and camera.ViewportSize or Vector2.new(1280, 720)

		local alRight = Arraylist.Settings.Position == "Right"
		local alStacked = TabGui.Enabled
			and TabGui.Settings.Position == Arraylist.Settings.Position
			and math.abs(TabGui.Offset.X) < 1
			and math.abs(Arraylist.Offset.X) < 1
		local alShift = alStacked and (TabGui.CatW + 8) or 0
		local contentW = 0
		for _, entry in pairs(Arraylist.Entries) do
			contentW = math.max(contentW, entry.Width or 0)
		end
		if contentW <= 0 then
			contentW = 160
		end
		local alOffX = Arraylist.Offset.X + (alRight and -alShift or alShift)
		local alStart
		if alRight then
			alStart = Vector2.new(alOffX, Arraylist.Offset.Y)
		else
			local rightEdge = 8 + alOffX + contentW
			alStart = Vector2.new(rightEdge - screen.X + 8, Arraylist.Offset.Y)
			Arraylist.Settings.Position = "Right"
		end
		Arraylist.Offset = alStart
		Arraylist:Refresh()

		local tgStart = TabGui.Offset
		if TabGui.Settings.Position == "Right" then
			local rightEdge = screen.X - 8 + TabGui.Offset.X
			tgStart = Vector2.new(rightEdge - TabGui.CatW - 8, TabGui.Offset.Y)
			TabGui.Settings.Position = "Left"
			TabGui.Offset = tgStart
			TabGui:ApplySettings()
		end

		local function step(alpha)
			Arraylist.Offset = alStart:Lerp(Vector2.new(0, 0), alpha)
			Arraylist:ApplyPosition()
			TabGui.Offset = tgStart:Lerp(TabGui.DefaultOffset, alpha)
			TabGui:ApplySettings()
			for _, callback in ipairs(self._sortHooks) do
				pcall(callback, alpha)
			end
		end

		local duration = 0.5
		local startedAt = os.clock()
		step(0)
		while not self._unloaded do
			RunService.RenderStepped:Wait()
			local t = Clamp((os.clock() - startedAt) / duration, 0, 1)
			if t >= 1 then
				break
			end
			step(1 - (1 - t) ^ 4)
		end
		if self._unloaded then
			return
		end
		step(1)

		Arraylist.Offset = Vector2.new(0, 0)
		Arraylist.Settings.Position = "Right"
		TabGui.Offset = TabGui.DefaultOffset
		TabGui.Settings.Position = "Left"
		TabGui:ApplySettings()
		Arraylist:Refresh()
		if Arraylist._syncUi then
			pcall(Arraylist._syncUi)
		end
		if TabGui._syncUi then
			pcall(TabGui._syncUi)
		end
		self:_autosave()
		self:Notify({
			Title = "Sort UI",
			Text = "Everything is back at its default position",
			Type = "Success",
			Duration = 3,
		})
	end)
	self._sorting = false
	if not ok then
		warn("Sort UI failed: " .. tostring(err))
	end
end

do
	local ContextAction = game:GetService("ContextActionService")
	local RowHeight, ModuleRowHeight, PaddingY, Gap, MaxRows = 28, 26, 6, 6, 10
	local HeaderHeight, LiftHeight = 38, 40
	local CategoryWidth, ModuleWidth = TabGui.CatW, TabGui.ModW
	local White = Color3.new(1, 1, 1)
	local Sink, Pass = Enum.ContextActionResult.Sink, Enum.ContextActionResult.Pass
	local ArrowKeys = {Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right}

	local Holder = New("Frame", {
		Name = "TabGui",
		BackgroundTransparency = 1,
		Visible = false,
		Size = UDim2.fromOffset(CategoryWidth + Gap + ModuleWidth, 10),
		Parent = Hud,
	})

	local Body = New("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = Holder,
	})

	local CatFrame = New("Frame", {
		Name = "Categories",
		BackgroundColor3 = Theme.Window,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(CategoryWidth, 40),
		Parent = Body,
	})
	Corner(CatFrame, 8)
	AccentStroke(CatFrame, 0.6)
	local CatSelection = New("Frame", {
		BorderSizePixel = 0,
		Size = UDim2.new(1, -8, 0, RowHeight),
		Position = UDim2.fromOffset(4, HeaderHeight + PaddingY),
		ZIndex = 1,
		Parent = CatFrame,
	})
	Corner(CatSelection, 6)
	BindProp(CatSelection, "BackgroundColor3")
	local CatRows = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
		Parent = CatFrame,
	})

	local CatHead = New("Frame", {
		Name = "Header",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, HeaderHeight),
		ZIndex = 2,
		Parent = CatFrame,
	})
	local CatLogo = MakeLogo(CatHead, 16, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 1),
		ZIndex = 2,
	})
	if not CatLogo then
		CatLogo = Label(CatHead, "VOLT", 17, Volt.Accent, Theme.FontBold, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 1),
			Size = UDim2.fromOffset(CategoryWidth - 20, 22),
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 2,
		})
		BindProp(CatLogo, "TextColor3")
	end
	New("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 0),
		Size = UDim2.new(1, -16, 0, 1),
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = CatHead,
	})

	local ModFrame = New("CanvasGroup", {
		Name = "Modules",
		BackgroundColor3 = Theme.Window,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Visible = false,
		Size = UDim2.fromOffset(ModuleWidth, 40),
		Parent = Body,
	})
	Corner(ModFrame, 8)
	AccentStroke(ModFrame, 0.6)
	local ModScroll = New("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 0,
		ScrollingEnabled = false,
		Position = UDim2.fromOffset(0, PaddingY),
		Size = UDim2.new(1, 0, 0, 10),
		CanvasSize = UDim2.new(),
		Parent = ModFrame,
	})
	local ModSelection = New("Frame", {
		BorderSizePixel = 0,
		Size = UDim2.new(1, -8, 0, ModuleRowHeight),
		Position = UDim2.fromOffset(4, 0),
		ZIndex = 1,
		Parent = ModScroll,
	})
	Corner(ModSelection, 6)
	BindProp(ModSelection, "BackgroundColor3")

	TabGui._catRows, TabGui._modRows, TabGui._cats = {}, {}, {}
	TabGui._memo = {}
	TabGui._dirty = true

	local function makeCatRow(index, tab)
		local row = New("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(4, HeaderHeight + PaddingY + (index - 1) * RowHeight),
			Size = UDim2.new(1, -8, 0, RowHeight),
			Parent = CatRows,
		})
		local icon = MakeIcon(row, tab.Icon or tostring(tab.Name):lower(), 16, tab.Name, Theme.SubText)
		icon.Position = UDim2.fromOffset(10, 6)
		local label = Label(row, tab.Name, 14, Theme.SubText, Theme.FontBold, {
			Position = UDim2.fromOffset(36, 0),
			Size = UDim2.new(1, -58, 1, 0),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local arrow = Label(row, ">", 12, Theme.SubText, Theme.FontBold, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -6, 0, 0),
			Size = UDim2.fromOffset(14, RowHeight),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		return {
			Frame = row,
			Icon = icon,
			Label = label,
			Arrow = arrow,
			Tab = tab,
		}
	end

	local function makeModRow(index, module)
		local row = New("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(4, (index - 1) * ModuleRowHeight),
			Size = UDim2.new(1, -8, 0, ModuleRowHeight),
			ZIndex = 2,
			Parent = ModScroll,
		})
		local dot = New("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 9, 0.5, 0),
			Size = UDim2.fromOffset(6, 6),
			BorderSizePixel = 0,
			Visible = false,
			Parent = row,
		})
		Corner(dot, 3)
		local label = Label(row, module.Name, 13, Theme.SubText, Theme.FontMed, {
			Position = UDim2.fromOffset(22, 0),
			Size = UDim2.new(1, -28, 1, 0),
			TextScaled = true,
			TextTruncate = Enum.TextTruncate.None,
		})
		New("UITextSizeConstraint", {
			MaxTextSize = 13,
			MinTextSize = 6,
			Parent = label,
		})
		return {
			Frame = row,
			Dot = dot,
			Label = label,
			Module = module,
		}
	end

	function TabGui:Paint()
		for index, row in ipairs(self._catRows) do
			local selection = index == self.Cat
			local color = selection and OnAccent() or Theme.SubText
			row.Label.TextColor3 = color
			SetIconColor(row.Icon, color)
			row.Arrow.TextColor3 = color
			row.Arrow.Visible = selection
		end
		for index, row in ipairs(self._modRows) do
			local module = row.Module
			local selection = self.InMods and index == self.Mod
			local enabled = module.Enabled
			row.Label.TextColor3 = selection and OnAccent() or (enabled and White or Theme.SubText)
			row.Label.Font = enabled and Theme.FontBold or Theme.FontMed
			row.Dot.Visible = enabled and true or false
			row.Dot.BackgroundColor3 = selection and OnAccent() or Volt.Accent
		end
	end
	Bind(Holder, function()
		if TabGui.Enabled then
			TabGui:Paint()
		end
	end)

	function TabGui:ApplySettings()
		local settings = self.Settings
		local right = settings.Position == "Right"
		local offset = self.Offset
		Holder.AnchorPoint = Vector2.new(right and 1 or 0, 0)
		Holder.Position = right and UDim2.new(1, -8 + offset.X, 0, 8 + offset.Y) or UDim2.new(0, 8 + offset.X, 0, 8 + offset.Y)
		CatFrame.AnchorPoint = Vector2.new(right and 1 or 0, 0)
		CatFrame.Position = UDim2.new(right and 1 or 0, 0, 0, 0)
		ModFrame.Position = right and UDim2.fromOffset(0, HeaderHeight) or UDim2.fromOffset(CategoryWidth + Gap, HeaderHeight)
		CatFrame.BackgroundTransparency = settings.Background
		ModFrame.BackgroundTransparency = settings.Background
		if self._placeHandle then
			self._placeHandle()
		end
		Arraylist:ApplyPosition()
	end

	function TabGui:_collect()
		local list = {}
		local window = Volt.Window
		if window then
			for _, tab in ipairs(window.Tabs) do
			if not tab.IsFavorites then
					list[#list + 1] = tab
				end
			end
		end
		return list
	end

	function TabGui:_buildMods()
		for _, row in ipairs(self._modRows) do
			row.Frame:Destroy()
		end
		self._modRows = {}
		local tab = self._cats[self.Cat]
		local mods = tab and tab.Modules or {}
		for index, module in ipairs(mods) do
			self._modRows[index] = makeModRow(index, module)
		end
		self.Mod = Clamp(self.Mod, 1, math.max(#mods, 1))
		local vis = math.min(#mods, MaxRows)
		ModFrame.Size = UDim2.fromOffset(ModuleWidth, vis * ModuleRowHeight + PaddingY * 2)
		ModScroll.Size = UDim2.new(1, 0, 0, vis * ModuleRowHeight)
		ModScroll.CanvasSize = UDim2.fromOffset(0, #mods * ModuleRowHeight)
		ModScroll.CanvasPosition = Vector2.new(0, 0)
		ModSelection.Position = UDim2.fromOffset(4, (self.Mod - 1) * ModuleRowHeight)
		self:_scroll(true)
	end

	function TabGui:_scroll(instant)
		local count = #self._modRows
		local viewH = math.min(count, MaxRows) * ModuleRowHeight
		local y = ModScroll.CanvasPosition.Y
		local top, bot = (self.Mod - 1) * ModuleRowHeight, self.Mod * ModuleRowHeight
		local newY = y
		if top < y then
			newY = top
		elseif bot > y + viewH then
			newY = bot - viewH
		end
		newY = Clamp(newY, 0, math.max(0, count * ModuleRowHeight - viewH))
		if newY == y then
			return
		end
		if instant then
			ModScroll.CanvasPosition = Vector2.new(0, newY)
		else
			Tween(ModScroll, 0.15, {CanvasPosition = Vector2.new(0, newY)}, Enum.EasingStyle.Quint)
		end
	end

	function TabGui:Rebuild()
		self._dirty = false
		local prev = self._cats[self.Cat]
		for _, row in ipairs(self._catRows) do
			row.Frame:Destroy()
		end
		self._catRows = {}
		self._cats = self:_collect()
		self.Cat = (prev and table.find(self._cats, prev)) or Clamp(self.Cat, 1, math.max(#self._cats, 1))
		for index, tab in ipairs(self._cats) do
			self._catRows[index] = makeCatRow(index, tab)
		end
		CatFrame.Size = UDim2.fromOffset(CategoryWidth, HeaderHeight + math.max(#self._cats, 1) * RowHeight + PaddingY * 2)
		CatFrame.Visible = #self._cats > 0
		CatSelection.Visible = #self._cats > 0
		CatSelection.Position = UDim2.fromOffset(4, HeaderHeight + PaddingY + (self.Cat - 1) * RowHeight)
		if self.InMods then
			if self._cats[self.Cat] and #self._cats[self.Cat].Modules > 0 then
				self:_buildMods()
			else
				self:CloseMods()
			end
		end
		self:Paint()
	end

	function TabGui:MarkDirty()
		self._dirty = true
	end

	local modToken = 0
	function TabGui:OpenMods()
		local tab = self._cats[self.Cat]
		if not tab or #tab.Modules == 0 then
			return
		end
		modToken = modToken + 1
		self.InMods = true
		self.Mod = self._memo[tab] or 1
		self:_buildMods()
		local right = self.Settings.Position == "Right"
		local rest = right and UDim2.fromOffset(0, HeaderHeight) or UDim2.fromOffset(CategoryWidth + Gap, HeaderHeight)
		ModFrame.Position = UDim2.fromOffset(rest.X.Offset + (right and 14 or -14), HeaderHeight)
		ModFrame.GroupTransparency = 1
		ModFrame.Visible = true
		Tween(ModFrame, 0.22, {
			GroupTransparency = 0,
			Position = rest,
		}, Enum.EasingStyle.Quint)
		Tween(CatSelection, 0.15, {BackgroundTransparency = 0.65})
		self:Paint()
	end

	function TabGui:CloseMods()
		if not self.InMods then
			return
		end
		modToken = modToken + 1
		local token = modToken
		self.InMods = false
		Tween(ModFrame, 0.18, {GroupTransparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Tween(CatSelection, 0.15, {BackgroundTransparency = 0})
		task.delay(0.2, function()
			if modToken == token then
				ModFrame.Visible = false
			end
		end)
		self:Paint()
	end

	local function step(index, count, direction, wrap)
		index = index + direction
		if index < 1 then
			return wrap and count or 1
		end
		if index > count then
			return wrap and 1 or count
		end
		return index
	end

	function TabGui:Press(keyCode)
		if not self.Enabled then
			return
		end
		local wrap = self.Settings.Wrap
		if keyCode == Enum.KeyCode.Up or keyCode == Enum.KeyCode.Down then
			local direction = keyCode == Enum.KeyCode.Up and -1 or 1
			if self.InMods then
				local count = #self._modRows
				if count == 0 then
					return
				end
				self.Mod = step(self.Mod, count, direction, wrap)
				self._memo[self._cats[self.Cat]] = self.Mod
				Tween(ModSelection, 0.12, {Position = UDim2.fromOffset(4, (self.Mod - 1) * ModuleRowHeight)}, Enum.EasingStyle.Quint)
				self:_scroll(false)
			else
				local count = #self._cats
				if count == 0 then
					return
				end
				self.Cat = step(self.Cat, count, direction, wrap)
				Tween(
					CatSelection,
					0.12,
					{Position = UDim2.fromOffset(4, HeaderHeight + PaddingY + (self.Cat - 1) * RowHeight)},
					Enum.EasingStyle.Quint
				)
			end
			self:Paint()
		elseif keyCode == Enum.KeyCode.Right then
			if self.InMods then
				local module = self._modRows[self.Mod] and self._modRows[self.Mod].Module
				if module then
					module:Toggle()
				end
			else
				self:OpenMods()
			end
		elseif keyCode == Enum.KeyCode.Left then
			self:CloseMods()
		end
	end

	local held, nextAt
	local function handler(_, state, input)
		if not TabGui.Enabled or Volt._listening or UserInputService:GetFocusedTextBox() then
			return Pass
		end
		local keyCode = input.KeyCode
		if state == Enum.UserInputState.Begin then
			TabGui:Press(keyCode)
			if keyCode == Enum.KeyCode.Up or keyCode == Enum.KeyCode.Down then
				held, nextAt = keyCode, os.clock() + 0.35
			end
		elseif held == keyCode then
			held = nil
		end
		return TabGui.Settings.BlockInput and Sink or Pass
	end

	function TabGui:_unbindInput()
		held = nil
		pcall(function()
			ContextAction:UnbindAction("VoltTabGui")
		end)
		for _, connection in ipairs(self._uis or {}) do
			pcall(function()
				connection:Disconnect()
			end)
		end
		self._uis = nil
	end

	function TabGui:_bindInput()
		self:_unbindInput()
		local ok = pcall(function()
			ContextAction:BindActionAtPriority("VoltTabGui", handler, false, Enum.ContextActionPriority.High.Value, unpack(ArrowKeys))
		end)
		if ok then
			return
		end
		local function isKey(input)
			return input.UserInputType == Enum.UserInputType.Keyboard and table.find(ArrowKeys, input.KeyCode)
		end
		self._uis = {
			UserInputService.InputBegan:Connect(function(input, gameProcessed)
				if not gameProcessed and isKey(input) then
					handler(nil, Enum.UserInputState.Begin, input)
				end
			end),
			UserInputService.InputEnded:Connect(function(input)
				if isKey(input) then
					handler(nil, Enum.UserInputState.End, input)
				end
			end),
		}
	end

	Connect(RunService.Heartbeat, function()
		if not TabGui.Enabled then
			return
		end
		if TabGui._dirty then
			TabGui:Rebuild()
		end
		if held and os.clock() >= nextAt then
			nextAt = os.clock() + 0.075
			TabGui:Press(held)
		end
	end)

	local Handle = Volt:CreateHandle({
		Parent = Holder,
		Title = "Tab GUI",
		Width = CategoryWidth,
		Locked = TabGui.Locked,
		Lift = true,
		OnLift = function(offset)
			Body.Position = UDim2.fromOffset(0, offset)
		end,
		OnLock = function(locked)
			TabGui.Locked = locked
			Volt:_autosave()
		end,
		OnDots = function()
			if Volt.Window and TabGui._module then
				Volt.Window:Teleport(TabGui._module)
			end
		end,
	})
	Handle.Frame.Name = "TabGuiHandle"

	function TabGui._placeHandle()
		local right = TabGui.Settings.Position == "Right"
		Handle.Container.AnchorPoint = Vector2.new(right and 1 or 0, 0)
		Handle.Container.Position = UDim2.new(right and 1 or 0, right and 1 or -1, 0, 0)
	end

	function TabGui._syncUi()
		Handle:SetLocked(TabGui.Locked)
		TabGui:ApplySettings()
	end

	local function viewport()
		local camera = workspace.CurrentCamera
		return camera and camera.ViewportSize or Vector2.new(1280, 720)
	end

	local dragging, startMouse, startOff
	Handle.Grab.InputBegan:Connect(function(input)
		if TabGui.Locked then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			startMouse = Vector2.new(input.Position.X, input.Position.Y)
			startOff = TabGui.Offset
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End and dragging then
					dragging = false
					TabGui._syncUi()
					Volt:_autosave()
				end
			end)
		end
	end)
	Connect(UserInputService.InputChanged, function(input)
		if not dragging then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local position = Vector2.new(input.Position.X, input.Position.Y)
		local offset = startOff + (position - startMouse)
		local screenSize = viewport()
		local right = TabGui.Settings.Position == "Right"
		local minX, maxX
		if right then
			minX, maxX = -(screenSize.X - 8 - CategoryWidth), 8
		else
			minX, maxX = -8, screenSize.X - 8 - CategoryWidth
		end
		offset = Vector2.new(Clamp(offset.X, minX, maxX), Clamp(offset.Y, -8, screenSize.Y - 120))
		TabGui.Offset = offset
		local centerX = right and (screenSize.X - 8 + offset.X - CategoryWidth / 2) or (8 + offset.X + CategoryWidth / 2)
		local want = centerX > screenSize.X / 2 and "Right" or "Left"
		if want ~= TabGui.Settings.Position then
			local newX = want == "Right" and (centerX - screenSize.X + 8 + CategoryWidth / 2) or (centerX - 8 - CategoryWidth / 2)
			TabGui.Settings.Position = want
			TabGui.Offset = Vector2.new(newX, offset.Y)
			startOff, startMouse = TabGui.Offset, position
			if TabGui.InMods then
				ModFrame.Position = want == "Right" and UDim2.fromOffset(0, HeaderHeight) or UDim2.fromOffset(CategoryWidth + Gap, HeaderHeight)
			end
		end
		TabGui:ApplySettings()
	end)

	function TabGui:SetEditing(enabled, instant)
		enabled = enabled and self.Enabled and true or false
		if not enabled then
			dragging = false
		end
		Handle:SetOpen(enabled, instant)
	end

	function TabGui:SetEnabled(enabled)
		enabled = enabled and true or false
		self.Enabled = enabled
		Holder.Visible = enabled
		if enabled then
			self:ApplySettings()
			self:Rebuild()
			self:_bindInput()
		else
			self:_unbindInput()
			modToken = modToken + 1
			self.InMods = false
			ModFrame.Visible = false
			Arraylist:ApplyPosition()
		end
		self:SetEditing(enabled and Volt.Visible, true)
	end

	function TabGui:Destroy()
		self.Enabled = false
		self:_unbindInput()
	end

	TabGui:ApplySettings()
end

local Options = {}

local function OptionBase(obj, options)
	obj.Name = options.Name or "Option"
	obj.Callback = options.Callback
	obj.Save = options.Save ~= false
	function obj:Get()
		return self.Value
	end
	function obj:Reset()
		self:Set(self.Default, false)
	end
	function obj:SetVisible(visible)
		if self.Frame then
			self.Frame.Visible = visible and true or false
		end
	end
	return obj
end

local FieldColor = Color3.fromRGB(6, 6, 6)
local DimColor = Color3.fromRGB(160, 160, 160)
local White = Color3.new(1, 1, 1)
local Black = Color3.new(0, 0, 0)

local function Strip(row)
	local stripe = New("Frame", {
		Size = UDim2.new(0, 3, 1, 0),
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
		Parent = row,
	})
	Bind(stripe, function(color)
		if stripe:GetAttribute("lit") then
			stripe.BackgroundColor3 = color
		end
	end)
	return stripe
end

local function Light(stripe, enabled)
	stripe:SetAttribute("lit", enabled and true or false)
	Tween(stripe, 0.15, {BackgroundColor3 = enabled and Volt.Accent or Theme.Stroke})
end

local function Field(class, props)
	props.BackgroundColor3 = FieldColor
	props.BorderSizePixel = 0
	local frame = New(class, props)
	Corner(frame, 4)
	local stroke = Stroke(frame, Theme.Stroke, 0)
	return frame, stroke
end

local function Dragger(hit, update, onEnd)
	local dragging = false
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			update(input, true)
		end
	end)
	Connect(UserInputService.InputEnded, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			if onEnd then
				onEnd()
			end
		end
	end)
	Connect(UserInputService.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			update(input, false)
		end
	end)
	return function()
		return dragging
	end
end

local function ValueBox(row, position, size)
	local button = New("TextButton", {
		BackgroundTransparency = 1,
		Text = "",
		Position = position,
		Size = size,
		Parent = row,
	})
	local label = Label(button, "", 12, Theme.SubText, Theme.FontMed, {
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local box = New("TextBox", {
		BackgroundTransparency = 1,
		Visible = false,
		Position = position,
		Size = size,
		Text = "",
		TextColor3 = Theme.Text,
		Font = Theme.FontMed,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right,
		ClearTextOnFocus = false,
		Parent = row,
	})
	return button, label, box
end

function Options.Toggle(parent, options)
	local obj = OptionBase({
		Type = "Toggle",
		Default = options.Default and true or false,
	}, options)
	obj.Value = obj.Default
	local row = New("TextButton", {
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Parent = parent,
	})
	obj.Frame = row
	local strip = Strip(row)
	local title = Label(row, obj.Name, 13, DimColor, Theme.FontMed, {
		Position = UDim2.fromOffset(42, 0),
		Size = UDim2.new(1, -52, 1, 0),
	})
	local track = New("Frame", {
		Position = UDim2.fromOffset(12, 10),
		Size = UDim2.fromOffset(22, 8),
		BackgroundColor3 = Theme.Track,
		BorderSizePixel = 0,
		Parent = row,
	})
	Corner(track, 4)
	local knob = New("Frame", {
		Position = UDim2.fromOffset(0, -2),
		Size = UDim2.fromOffset(12, 12),
		BackgroundColor3 = Color3.fromRGB(205, 205, 205),
		BorderSizePixel = 0,
		Parent = track,
	})
	Corner(knob, 6)

	local function colors()
		if obj.Value then
			return Volt.Accent, Volt.Accent:Lerp(Black, 0.55), Theme.Text
		end
		return Color3.fromRGB(205, 205, 205), Theme.Track, DimColor
	end
	Bind(track, function()
		local knobColor, trackColor = colors()
		knob.BackgroundColor3, track.BackgroundColor3 = knobColor, trackColor
	end)

	function obj:Set(value, silent)
		self.Value = value and true or false
		local knobColor, trackColor, textColor = colors()
		Tween(knob, 0.18, {
			Position = UDim2.fromOffset(self.Value and 10 or 0, -2),
			BackgroundColor3 = knobColor,
		})
		Tween(track, 0.18, {BackgroundColor3 = trackColor})
		Tween(title, 0.18, {TextColor3 = textColor})
		Light(strip, self.Value)
		if not silent then
			Fire(self.Callback, self.Value)
		end
	end
	function obj:Serialize()
		return self.Value
	end
	function obj:Deserialize(value)
		self:Set(value == true)
	end
	row.MouseButton1Click:Connect(function()
		obj:Set(not obj.Value)
	end)
	row.MouseEnter:Connect(function()
		if not obj.Value then
			Tween(title, 0.12, {TextColor3 = Theme.Text})
		end
	end)
	row.MouseLeave:Connect(function()
		if not obj.Value then
			Tween(title, 0.12, {TextColor3 = DimColor})
		end
	end)
	if obj.Default then
		obj:Set(true, true)
	end
	return obj
end

local function DecimalsOf(number)
	local text = tostring(number)
	local fraction = text:match("%.(%d+)")
	return fraction and #fraction or 0
end

function Options.Slider(parent, options)
	local min, max = options.Min or 0, options.Max or 100
	local step = tonumber(options.Step)
	if step and step <= 0 then
		step = nil
	end
	local decimals = options.Decimals or (step and DecimalsOf(step)) or 0
	local exceedMax = (options.ExceedMax or options.AllowOver) and true or false
	local exceedMin = options.ExceedMin and true or false
	local special = type(options.Special) == "table" and options.Special or nil
	local specialValue = special and special.Value
	local specialLabel = special and (special.Label or tostring(special.Value))
	local trackGap = special and 0.06 or 0
	local function Snap(raw)
		raw = tonumber(raw) or min
		if specialValue and raw >= specialValue then
			return specialValue
		end
		if step then
			raw = min + math.floor((raw - min) / step + 0.5) * step
		end
		raw = RoundTo(raw, decimals)
		if not exceedMin then
			raw = math.max(raw, min)
		end
		if not exceedMax then
			raw = math.min(raw, max)
		end
		return raw
	end
	local obj = OptionBase({
		Type = "Slider",
		Default = Snap(options.Default or min),
	}, options)
	obj.Value = obj.Default
	local row = New("Frame", {
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	obj.Frame = row
	local strip = Strip(row)
	Label(row, obj.Name, 13, Theme.Text, Theme.FontMed, {
		Position = UDim2.fromOffset(11, 6),
		Size = UDim2.new(1, -96, 0, 16),
	})
	local valueButton, value, box = ValueBox(row, UDim2.new(1, -78, 0, 6), UDim2.fromOffset(68, 16))
	local bar = New("Frame", {
		Position = UDim2.new(0, 11, 0, 31),
		Size = UDim2.new(1, -22, 0, 2),
		BackgroundColor3 = options.Gradient and White or Theme.Track,
		BorderSizePixel = 0,
		Parent = row,
	})
	local grad
	if options.Gradient then
		grad = New("UIGradient", {
			Color = options.Gradient,
			Parent = bar,
		})
	end
	local fill = New("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BorderSizePixel = 0,
		BackgroundTransparency = options.Gradient and 1 or 0,
		Parent = bar,
	})
	if not options.Gradient then
		BindProp(fill, "BackgroundColor3")
	end
	if special then
		New("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1 - trackGap, 0, 0.5, 0),
			Size = UDim2.fromOffset(2, 8),
			BackgroundColor3 = Theme.SubText,
			BackgroundTransparency = 0.4,
			BorderSizePixel = 0,
			Parent = bar,
		})
	end
	local knob = New("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(12, 12),
		Position = UDim2.fromScale(0, 0.5),
		BackgroundColor3 = options.Gradient and White or Volt.Accent,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = bar,
	})
	Corner(knob, 6)
	if not options.Gradient then
		BindProp(knob, "BackgroundColor3")
	end
	local hit = New("TextButton", {
		BackgroundTransparency = 1,
		Text = "",
		Position = UDim2.fromOffset(0, 20),
		Size = UDim2.new(1, 0, 0, 24),
		Parent = row,
	})
	obj.Bar = bar

	local function FractionOf(newValue)
		if specialValue and newValue == specialValue then
			return 1
		end
		if max == min then
			return 0
		end
		local fraction = (newValue - min) / (max - min)
		return Clamp(fraction, 0, 1) * (1 - trackGap)
	end
	local function Display(newValue)
		if specialValue and newValue == specialValue then
			return specialLabel
		end
		return tostring(newValue) .. (options.Suffix or "")
	end

	function obj:SetGradient(seq)
		if grad then
			grad.Color = seq
		end
	end
	function obj:Set(newValue, silent)
		newValue = Snap(newValue)
		self.Value = newValue
		local fraction = FractionOf(newValue)
		fill.Size = UDim2.new(fraction, 0, 1, 0)
		knob.Position = UDim2.new(fraction, 0, 0.5, 0)
		value.Text = Display(newValue)
		if not silent then
			Fire(self.Callback, newValue)
		end
	end
	function obj:Serialize()
		return self.Value
	end
	function obj:Deserialize(value)
		self:Set(value)
	end

	local hover = false
	local isDragging = Dragger(hit, function(input)
		local fraction = Clamp((input.Position.X - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
		if specialValue and fraction >= 1 - trackGap / 2 then
			obj:Set(specialValue)
		elseif specialValue then
			obj:Set(min + (max - min) * math.min(fraction / (1 - trackGap), 1))
		else
			obj:Set(min + (max - min) * fraction)
		end
	end, function()
		if not hover then
			Tween(knob, 0.12, {Size = UDim2.fromOffset(12, 12)})
			Light(strip, false)
		end
	end)
	hit.MouseEnter:Connect(function()
		hover = true
		Tween(knob, 0.12, {Size = UDim2.fromOffset(14, 14)})
		Light(strip, true)
	end)
	hit.MouseLeave:Connect(function()
		hover = false
		if not isDragging() then
			Tween(knob, 0.12, {Size = UDim2.fromOffset(12, 12)})
			Light(strip, false)
		end
	end)
	valueButton.MouseButton1Click:Connect(function()
		valueButton.Visible = false
		box.Visible = true
		box.Text = tostring(obj.Value)
		box:CaptureFocus()
	end)
	box.FocusLost:Connect(function(enter)
		valueButton.Visible = true
		box.Visible = false
		if not enter then
			return
		end
		local typed = box.Text
		if specialValue and typed:lower():gsub("%s", "") == tostring(specialLabel):lower():gsub("%s", "") then
			obj:Set(specialValue)
		elseif tonumber(typed) then
			obj:Set(tonumber(typed))
		end
	end)
	obj:Set(obj.Default, true)
	return obj
end

function Options.TwoSlider(parent, options)
	local min, max = options.Min or 0, options.Max or 100
	local decimals = options.Decimals or 0
	local dmin, dmax = Clamp(options.DefaultMin or min, min, max), Clamp(options.DefaultMax or max, min, max)
	local obj = OptionBase({
		Type = "TwoSlider",
		Default = dmin,
	}, options)
	obj.ValueMin, obj.ValueMax = dmin, dmax
	local row = New("Frame", {
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	obj.Frame = row
	local strip = Strip(row)
	Label(row, obj.Name, 13, Theme.Text, Theme.FontMed, {
		Position = UDim2.fromOffset(11, 6),
		Size = UDim2.new(1, -110, 0, 16),
	})
	local rangeImage, arrowImage = GetIcon("range"), GetIcon("rangearrow")
	local group = New("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 6),
		Size = UDim2.fromOffset(0, 16),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Parent = row,
	})
	New("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 5),
		Parent = group,
	})
	local function makeValue(order, current, commit)
		local button = New("TextButton", {
			BackgroundTransparency = 1,
			Text = "",
			TextSize = 12,
			TextColor3 = Theme.SubText,
			Font = Theme.FontMed,
			Size = UDim2.fromOffset(0, 16),
			AutomaticSize = Enum.AutomaticSize.X,
			AutoButtonColor = false,
			LayoutOrder = order,
			Parent = group,
		})
		local box = New("TextBox", {
			BackgroundTransparency = 1,
			Visible = false,
			Text = "",
			TextSize = 12,
			TextColor3 = Theme.Text,
			Font = Theme.FontMed,
			Size = UDim2.fromOffset(36, 16),
			TextXAlignment = Enum.TextXAlignment.Center,
			ClearTextOnFocus = false,
			LayoutOrder = order,
			Parent = group,
		})
		button.MouseButton1Click:Connect(function()
			button.Visible = false
			box.Visible = true
			box.Text = tostring(current())
			box:CaptureFocus()
		end)
		box.FocusLost:Connect(function(enter)
			button.Visible = true
			box.Visible = false
			local typed = enter and tonumber(box.Text)
			if typed then
				commit(typed)
			end
		end)
		return button
	end
	local lowText = makeValue(1, function()
		return obj.ValueMin
	end, function(typed)
		obj:Set(typed, obj.ValueMax)
	end)
	if arrowImage then
		New("ImageLabel", {
			Image = arrowImage,
			Size = UDim2.fromOffset(12, 6),
			BackgroundTransparency = 1,
			ImageColor3 = Theme.SubText,
			LayoutOrder = 2,
			Parent = group,
		})
	else
		Label(group, "-", 12, Theme.SubText, Theme.FontMed, {
			Size = UDim2.fromOffset(6, 16),
			TextXAlignment = Enum.TextXAlignment.Center,
			LayoutOrder = 2,
		})
	end
	local highText = makeValue(3, function()
		return obj.ValueMax
	end, function(typed)
		obj:Set(obj.ValueMin, typed)
	end)
	local bar = New("Frame", {
		Position = UDim2.new(0, 11, 0, 31),
		Size = UDim2.new(1, -22, 0, 2),
		BackgroundColor3 = Theme.Track,
		BorderSizePixel = 0,
		Parent = row,
	})
	local fill = New("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BorderSizePixel = 0,
		Parent = bar,
	})
	BindProp(fill, "BackgroundColor3")
	local function makeKnob(right)
		if rangeImage then
			local image = New("ImageLabel", {
				AnchorPoint = Vector2.new(right and 0 or 1, 0.5),
				Size = UDim2.fromOffset(9, 16),
				BackgroundTransparency = 1,
				Image = rangeImage,
				ImageColor3 = Volt.Accent,
				Rotation = right and 180 or 0,
				ZIndex = 2,
				Parent = bar,
			})
			BindProp(image, "ImageColor3")
			return image
		end
		local knob = New("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(12, 12),
			BackgroundColor3 = Volt.Accent,
			BorderSizePixel = 0,
			ZIndex = 2,
			Parent = bar,
		})
		Corner(knob, 6)
		BindProp(knob, "BackgroundColor3")
		return knob
	end
	local knobA, knobB = makeKnob(false), makeKnob(true)
	local hit = New("TextButton", {
		BackgroundTransparency = 1,
		Text = "",
		Position = UDim2.fromOffset(0, 20),
		Size = UDim2.new(1, 0, 0, 24),
		Parent = row,
	})

	local function frac(value)
		return (max == min) and 0 or (value - min) / (max - min)
	end

	function obj:Set(low, high, silent)
		low = Clamp(RoundTo(tonumber(low) or min, decimals), min, max)
		high = Clamp(RoundTo(tonumber(high) or max, decimals), min, max)
		if low > high then
			low, high = high, low
		end
		self.ValueMin, self.ValueMax = low, high
		local lowFraction, highFraction = frac(low), frac(high)
		fill.Position = UDim2.fromScale(lowFraction, 0)
		fill.Size = UDim2.new(highFraction - lowFraction, 0, 1, 0)
		knobA.Position = UDim2.fromScale(lowFraction, 0.5)
		knobB.Position = UDim2.fromScale(highFraction, 0.5)
		lowText.Text = tostring(low)
		highText.Text = tostring(high) .. (options.Suffix or "")
		if not silent then
			Fire(self.Callback, low, high)
		end
	end
	function obj:Get()
		return self.ValueMin, self.ValueMax
	end
	function obj:Reset()
		self:Set(dmin, dmax, false)
	end
	function obj:GetRandomValue()
		return self.ValueMin + (self.ValueMax - self.ValueMin) * math.random()
	end
	function obj:Serialize()
		return {
			min = self.ValueMin,
			max = self.ValueMax,
		}
	end
	function obj:Deserialize(value)
		if type(value) == "table" and value.min and value.max then
			self:Set(value.min, value.max)
		end
	end

	local active
	local function valueAt(input)
		return min + (max - min) * Clamp((input.Position.X - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
	end
	Dragger(hit, function(input, first)
		local value = valueAt(input)
		if first then
			active = math.abs(value - obj.ValueMin) <= math.abs(value - obj.ValueMax) and "min" or "max"
			if obj.ValueMin == obj.ValueMax then
				active = value < obj.ValueMin and "min" or "max"
			end
		end
		if active == "min" then
			obj:Set(value, obj.ValueMax)
		else
			obj:Set(obj.ValueMin, value)
		end
	end)
	hit.MouseEnter:Connect(function()
		Light(strip, true)
	end)
	hit.MouseLeave:Connect(function()
		Light(strip, false)
	end)
	obj:Set(dmin, dmax, true)
	return obj
end

local function BuildDropdown(parent, options, multi)
	local choices = options.Options or {}
	local obj = OptionBase({
		Type = multi and "MultiDropdown" or "Dropdown",
		Options = choices,
	}, options)
	if multi then
		obj.Default = {}
		for _, choice in ipairs(options.Default or {}) do
			obj.Default[choice] = true
		end
		obj.Value = {}
		for key in pairs(obj.Default) do
			obj.Value[key] = true
		end
	else
		obj.Default = options.Default or choices[1]
		obj.Value = obj.Default
	end

	local row = New("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = parent,
	})
	obj.Frame = row
	List(row, 0)
	local head = New("TextButton", {
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = 1,
		Parent = row,
	})
	local strip = Strip(head)
	local button, buttonStroke = Field("Frame", {
		Position = UDim2.fromOffset(11, 5),
		Size = UDim2.new(1, -22, 1, -10),
		Parent = head,
	})
	local label = Label(button, "", 13, Theme.Text, Theme.FontMed, {
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -32, 1, 0),
		RichText = true,
		TextScaled = true,
	})
	New("UITextSizeConstraint", {
		MaxTextSize = 13,
		MinTextSize = 7,
		Parent = label,
	})
	local chev = Label(button, ">", 13, Theme.SubText, Theme.FontBold, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(14, 14),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local listF = New("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = false,
		LayoutOrder = 2,
		Parent = row,
	})
	Padding(listF, 11, 0, 11, 6)
	local box = Field("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = listF,
	})
	List(box, 0)
	Padding(box, 0, 2, 0, 2)

	local buttons = {}
	local open = false
	local function selectedArray()
		local arr = {}
		for _, name in ipairs(obj.Options) do
			if obj.Value[name] then
				arr[#arr + 1] = name
			end
		end
		return arr
	end
	local function refreshVisual()
		local shown
		if multi then
			local arr = selectedArray()
			shown = #arr == 0 and "None" or table.concat(arr, ", ")
		else
			shown = tostring(obj.Value or "None")
		end
		label.Text = Escape(obj.Name) .. ' <font color="rgb(138,138,156)">· ' .. Escape(shown) .. "</font>"
		for name, button in pairs(buttons) do
			local enabled = multi and obj.Value[name] or (not multi and obj.Value == name)
			button.TextColor3 = enabled and Volt.Accent or DimColor
		end
	end
	Bind(head, function()
		refreshVisual()
	end)

	local function setOpen(isOpen)
		open = isOpen
		listF.Visible = isOpen
		Tween(chev, 0.2, {Rotation = isOpen and 90 or 0}, Enum.EasingStyle.Quint)
		Tween(buttonStroke, 0.15, {Color = isOpen and Volt.Accent or Theme.Stroke})
		Light(strip, isOpen)
	end

	local function rebuildButtons()
		for _, button in pairs(buttons) do
			button:Destroy()
		end
		buttons = {}
		for index, name in ipairs(obj.Options) do
			local button = New("TextButton", {
				Size = UDim2.new(1, 0, 0, 26),
				BackgroundColor3 = Theme.Hover,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Text = name,
				TextSize = 12,
				Font = Theme.FontMed,
				TextColor3 = DimColor,
				LayoutOrder = index,
				Parent = box,
			})
			buttons[name] = button
			button.MouseEnter:Connect(function()
				Tween(button, 0.1, {BackgroundTransparency = 0.4})
			end)
			button.MouseLeave:Connect(function()
				Tween(button, 0.1, {BackgroundTransparency = 1})
			end)
			button.MouseButton1Click:Connect(function()
				if multi then
					obj.Value[name] = (not obj.Value[name]) or nil
					refreshVisual()
					Fire(obj.Callback, selectedArray())
				else
					obj:Set(name)
					setOpen(false)
				end
			end)
		end
		refreshVisual()
	end

	function obj:SetOptions(newOptions, keep)
		self.Options = newOptions
		if not keep then
			if multi then
				self.Value = {}
			else
				self.Value = newOptions[1]
			end
		end
		rebuildButtons()
	end
	function obj:Set(value, silent)
		if multi then
			local set = {}
			if type(value) == "table" then
				for key, item in pairs(value) do
					if type(key) == "number" then
						set[item] = true
					elseif item then
						set[key] = true
					end
				end
			end
			self.Value = set
			refreshVisual()
			if not silent then
				Fire(self.Callback, selectedArray())
			end
		else
			if table.find(self.Options, value) == nil then
				return
			end
			self.Value = value
			refreshVisual()
			if not silent then
				Fire(self.Callback, value)
			end
		end
	end
	function obj:Get()
		if multi then
			return selectedArray()
		end
		return self.Value
	end
	function obj:Serialize()
		if multi then
			return selectedArray()
		end
		return self.Value
	end
	function obj:Deserialize(value)
		self:Set(value)
	end
	head.MouseButton1Click:Connect(function()
		setOpen(not open)
	end)
	head.MouseEnter:Connect(function()
		if not open then
			Light(strip, true)
		end
	end)
	head.MouseLeave:Connect(function()
		if not open then
			Light(strip, false)
		end
	end)
	rebuildButtons()
	return obj
end
function Options.Dropdown(parent, options)
	return BuildDropdown(parent, options, false)
end
function Options.MultiDropdown(parent, options)
	return BuildDropdown(parent, options, true)
end

function Options.TextBox(parent, options)
	local obj = OptionBase({
		Type = "TextBox",
		Default = options.Default or "",
	}, options)
	obj.Value = obj.Default
	local row = New("Frame", {
		Size = UDim2.new(1, 0, 0, 54),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	obj.Frame = row
	local strip = Strip(row)
	Label(row, obj.Name, 13, Theme.Text, Theme.FontMed, {
		Position = UDim2.fromOffset(11, 5),
		Size = UDim2.new(1, -22, 0, 16),
	})
	local field, stroke = Field("Frame", {
		Position = UDim2.fromOffset(11, 25),
		Size = UDim2.new(1, -22, 0, 24),
		Parent = row,
	})
	local box = New("TextBox", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(8, 0),
		Size = UDim2.new(1, -16, 1, 0),
		Text = obj.Default,
		PlaceholderText = options.Placeholder or "Click to set",
		PlaceholderColor3 = Color3.fromRGB(88, 88, 104),
		TextColor3 = Theme.Text,
		Font = Theme.FontMed,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ClipsDescendants = true,
		Parent = field,
	})
	function obj:Set(value, silent)
		self.Value = tostring(value or "")
		box.Text = self.Value
		if not silent then
			Fire(self.Callback, self.Value)
		end
	end
	function obj:Serialize()
		return self.Value
	end
	function obj:Deserialize(value)
		self:Set(value)
	end
	box.Focused:Connect(function()
		Light(strip, true)
		Tween(stroke, 0.15, {Color = Volt.Accent})
	end)
	box.FocusLost:Connect(function(enter)
		Light(strip, false)
		Tween(stroke, 0.15, {Color = Theme.Stroke})
		if options.Finished and not enter then
			box.Text = obj.Value
			return
		end
		obj:Set(box.Text)
	end)
	return obj
end

function Options.TextList(parent, options)
	local obj = OptionBase({
		Type = "TextList",
		Default = options.Default or {},
	}, options)
	obj.Value = {}
	for _, item in ipairs(obj.Default) do
		obj.Value[#obj.Value + 1] = tostring(item)
	end
	local listRow = New("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = parent,
	})
	obj.Frame = listRow
	List(listRow, 0)
	local head = New("Frame", {
		Size = UDim2.new(1, 0, 0, 54),
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		Parent = listRow,
	})
	local strip = Strip(head)
	local labelX = 11
	if options.Icon then
		local iconSize = 14
		local iconColor = options.IconColor or Theme.Error
		local holder = New("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(11, 6),
			Size = UDim2.fromOffset(iconSize, iconSize),
			Parent = head,
		})
		local asset = options.Icon ~= "blocked" and GetIcon(options.Icon) or nil
		if asset then
			New("ImageLabel", {
				BackgroundTransparency = 1,
				Image = asset,
				Size = UDim2.fromScale(1, 1),
				ImageColor3 = options.IconColor or Color3.new(1, 1, 1),
				Parent = holder,
			})
		else
			local ring = New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				Parent = holder,
			})
			New("UICorner", {CornerRadius = UDim.new(1, 0), Parent = ring})
			New("UIStroke", {
				Color = iconColor,
				Thickness = 1.5,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Parent = ring,
			})
			local slash = New("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(1, -3, 0, 1.5),
				Rotation = -45,
				BackgroundColor3 = iconColor,
				BorderSizePixel = 0,
				Parent = holder,
			})
			New("UICorner", {CornerRadius = UDim.new(1, 0), Parent = slash})
		end
		labelX = 11 + iconSize + 6
	end
	Label(head, obj.Name, 13, Theme.Text, Theme.FontMed, {
		Position = UDim2.fromOffset(labelX, 5),
		Size = UDim2.new(1, -(labelX + 59), 0, 16),
	})
	local count = Label(head, "0", 12, Theme.SubText, Theme.FontMed, {
		Position = UDim2.new(1, -60, 0, 5),
		Size = UDim2.fromOffset(50, 16),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local field, stroke = Field("Frame", {
		Position = UDim2.fromOffset(11, 25),
		Size = UDim2.new(1, -22, 0, 24),
		Parent = head,
	})
	local box = New("TextBox", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(8, 0),
		Size = UDim2.new(1, -36, 1, 0),
		Text = "",
		PlaceholderText = options.Placeholder or "Add entry...",
		PlaceholderColor3 = Color3.fromRGB(88, 88, 104),
		TextColor3 = Theme.Text,
		Font = Theme.FontMed,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ClipsDescendants = true,
		Parent = field,
	})
	local add = New("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(26, 24),
		BackgroundTransparency = 1,
		Text = "+",
		TextColor3 = Theme.SubText,
		Font = Theme.FontBold,
		TextSize = 16,
		AutoButtonColor = false,
		Parent = field,
	})
	local listF = New("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		Parent = listRow,
	})
	List(listF, 3)
	Padding(listF, 11, 0, 11, 6)

	local function copy()
		local copy = {}
		for index, item in ipairs(obj.Value) do
			copy[index] = item
		end
		return copy
	end
	local render
	local function commit(silent)
		render()
		if not silent then
			Fire(obj.Callback, copy())
		end
	end
	function render()
		for _, child in ipairs(listF:GetChildren()) do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		count.Text = tostring(#obj.Value)
		for index, name in ipairs(obj.Value) do
			local row = Field("Frame", {
				Size = UDim2.new(1, 0, 0, 24),
				LayoutOrder = index,
				Parent = listF,
			})
			Label(row, name, 12, DimColor, Theme.FontMed, {
				Position = UDim2.fromOffset(8, 0),
				Size = UDim2.new(1, -34, 1, 0),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			local removeButton = New("TextButton", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, 0, 0, 0),
				Size = UDim2.fromOffset(26, 24),
				BackgroundTransparency = 1,
				Text = "x",
				TextColor3 = Theme.SubText,
				Font = Theme.FontBold,
				TextSize = 12,
				AutoButtonColor = false,
				Parent = row,
			})
			local removeIcon = MakeCloseIcon(removeButton, 10, Theme.SubText)
			removeButton.MouseEnter:Connect(function()
				if removeIcon then
					Tween(removeIcon, 0.1, {ImageColor3 = Theme.Error})
				else
					Tween(removeButton, 0.1, {TextColor3 = Theme.Error})
				end
			end)
			removeButton.MouseLeave:Connect(function()
				if removeIcon then
					Tween(removeIcon, 0.1, {ImageColor3 = Theme.SubText})
				else
					Tween(removeButton, 0.1, {TextColor3 = Theme.SubText})
				end
			end)
			removeButton.MouseButton1Click:Connect(function()
				table.remove(obj.Value, index)
				commit()
			end)
		end
	end
	local function addEntry()
		local text = box.Text:gsub("^%s+", ""):gsub("%s+$", "")
		box.Text = ""
		if text == "" then
			return
		end
		for _, item in ipairs(obj.Value) do
			if item:lower() == text:lower() then
				return
			end
		end
		obj.Value[#obj.Value + 1] = text
		commit()
	end

	function obj:Set(value, silent)
		self.Value = {}
		if type(value) == "table" then
			for _, item in ipairs(value) do
				self.Value[#self.Value + 1] = tostring(item)
			end
		end
		commit(silent)
	end
	function obj:Get()
		return copy()
	end
	function obj:Serialize()
		return copy()
	end
	function obj:Deserialize(value)
		self:Set(value)
	end
	function obj:Reset()
		self:Set(self.Default, false)
	end

	box.Focused:Connect(function()
		Light(strip, true)
		Tween(stroke, 0.15, {Color = Volt.Accent})
	end)
	box.FocusLost:Connect(function(enter)
		Light(strip, false)
		Tween(stroke, 0.15, {Color = Theme.Stroke})
		if enter then
			addEntry()
		end
	end)
	add.MouseButton1Click:Connect(addEntry)
	add.MouseEnter:Connect(function()
		Tween(add, 0.1, {TextColor3 = Volt.Accent})
	end)
	add.MouseLeave:Connect(function()
		Tween(add, 0.1, {TextColor3 = Theme.SubText})
	end)
	render()
	return obj
end

function Options.Keybind(parent, options)
	local obj = OptionBase({
		Type = "Keybind",
		Default = options.Default,
	}, options)
	obj.Value = obj.Default
	local row = New("Frame", {
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	obj.Frame = row
	local strip = Strip(row)
	local button, stroke = Field("TextButton", {
		Position = UDim2.fromOffset(11, 4),
		Size = UDim2.new(1, -22, 1, -8),
		AutoButtonColor = false,
		Text = "Bind: None",
		TextColor3 = Theme.SubText,
		Font = Theme.FontMed,
		TextSize = 12,
		Parent = row,
	})
	local function show()
		button.Text = "Bind: " .. (obj.Value and obj.Value.Name or "None")
		button.TextColor3 = obj.Value and Theme.Text or Theme.SubText
		if obj.OnDisplay then
			obj.OnDisplay(obj.Value)
		end
	end
	function obj:Set(value, silent)
		self.Value = value
		show()
		if not silent then
			Fire(self.Callback, value)
		end
	end
	function obj:Serialize()
		return self.Value and self.Value.Name or ""
	end
	function obj:Deserialize(value)
		local keyCode
		if type(value) == "string" and value ~= "" then
			pcall(function()
				keyCode = Enum.KeyCode[value]
			end)
		end
		self:Set(keyCode)
	end
	local listening = false
	button.MouseButton1Click:Connect(function()
		if listening then
			return
		end
		listening = true
		Volt._listening = true
		button.Text = "Press any key"
		button.TextColor3 = Volt.Accent
		Tween(stroke, 0.15, {Color = Volt.Accent})
		local connection
		connection = UserInputService.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.Keyboard then
				return
			end
			connection:Disconnect()
			listening = false
			Tween(stroke, 0.15, {Color = Theme.Stroke})
			task.delay(0.05, function()
				Volt._listening = false
			end)
			local keyCode = input.KeyCode
			local clear = keyCode == Enum.KeyCode.Delete
				or keyCode == Enum.KeyCode.Backspace
				or keyCode == Enum.KeyCode.Escape
				or keyCode == obj.Value
			if clear then
				if options.NoClear then
					show()
				else
					obj:Set(nil)
				end
			else
				obj:Set(keyCode)
			end
		end)
	end)
	button.MouseEnter:Connect(function()
		if not listening then
			Light(strip, true)
		end
	end)
	button.MouseLeave:Connect(function()
		Light(strip, false)
	end)
	show()
	return obj
end

function Options.Button(parent, options)
	local obj = OptionBase({Type = "Button"}, options)
	local row = New("Frame", {
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	obj.Frame = row
	local strip = Strip(row)
	local button, stroke = Field("TextButton", {
		Position = UDim2.fromOffset(11, 5),
		Size = UDim2.new(1, -22, 1, -10),
		AutoButtonColor = false,
		Text = obj.Name,
		TextColor3 = Theme.Text,
		Font = Theme.FontMed,
		TextSize = 13,
		Parent = row,
	})
	button.MouseEnter:Connect(function()
		Tween(stroke, 0.12, {Color = Volt.Accent})
		Light(strip, true)
	end)
	button.MouseLeave:Connect(function()
		Tween(stroke, 0.12, {Color = Theme.Stroke})
		Light(strip, false)
	end)
	button.MouseButton1Down:Connect(function()
		Tween(button, 0.06, {BackgroundColor3 = Theme.Element})
	end)
	button.MouseButton1Up:Connect(function()
		Tween(button, 0.15, {BackgroundColor3 = FieldColor})
	end)
	button.MouseButton1Click:Connect(function()
		Fire(obj.Callback)
	end)
	function obj:Set() end
	function obj:Reset() end
	function obj:Serialize()
		return nil
	end
	function obj:Deserialize() end
	return obj
end

function Options.Label(parent, options)
	local obj = OptionBase({Type = "Label"}, options)
	local label = Label(parent, options.Text or options.Name, 12, Theme.SubText, Theme.Font, {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
	})
	Padding(label, 11, 3, 10, 3)
	obj.Frame = label
	function obj:Set(value)
		label.Text = tostring(value)
	end
	function obj:Reset() end
	function obj:Serialize()
		return nil
	end
	function obj:Deserialize() end
	return obj
end

function Options.Header(parent, options)
	local obj = OptionBase({Type = "Header"}, options)
	local row = New("Frame", {
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	obj.Frame = row
	local tick = New("Frame", {
		Position = UDim2.fromOffset(11, 12),
		Size = UDim2.fromOffset(2, 9),
		BorderSizePixel = 0,
		Parent = row,
	})
	BindProp(tick, "BackgroundColor3")
	Label(row, string.upper(obj.Name), 10, Theme.SubText, Theme.FontBold, {
		Position = UDim2.fromOffset(20, 8),
		Size = UDim2.new(1, -32, 0, 16),
	})
	New("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 11, 1, 0),
		Size = UDim2.new(1, -22, 0, 1),
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
		Parent = row,
	})
	function obj:Set() end
	function obj:Reset() end
	function obj:Serialize()
		return nil
	end
	function obj:Deserialize() end
	return obj
end

function Options.Segment(parent, options)
	local choices = options.Options or {}
	local obj = OptionBase({
		Type = "Segment",
		Options = choices,
	}, options)
	obj.Default = options.Default or choices[1]
	obj.Value = obj.Default
	local count = math.max(#choices, 1)

	local row = New("Frame", {
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	obj.Frame = row
	local strip = Strip(row)
	local track, trackStroke = Field("Frame", {
		Position = UDim2.fromOffset(11, 5),
		Size = UDim2.new(1, -22, 1, -10),
		ClipsDescendants = true,
		Parent = row,
	})
	local ind = New("Frame", {
		Size = UDim2.new(1 / count, -4, 1, -4),
		Position = UDim2.new(0, 2, 0, 2),
		BorderSizePixel = 0,
		Parent = track,
	})
	Corner(ind, 3)

	local buttons = {}
	local function index()
		return table.find(choices, obj.Value) or 1
	end
	local function paint()
		ind.BackgroundColor3 = Volt.Accent:Lerp(Black, 0.6)
		for name, button in pairs(buttons) do
			button.TextColor3 = name == obj.Value and Theme.Text or DimColor
		end
	end
	Bind(ind, paint)

	for index, name in ipairs(choices) do
		local button = New("TextButton", {
			Position = UDim2.new((index - 1) / count, 0, 0, 0),
			Size = UDim2.new(1 / count, 0, 1, 0),
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = name,
			TextSize = 12,
			Font = Theme.FontMed,
			TextColor3 = DimColor,
			ZIndex = 2,
			Parent = track,
		})
		buttons[name] = button
		button.MouseEnter:Connect(function()
			if obj.Value ~= name then
				Tween(button, 0.1, {TextColor3 = Theme.Text})
			end
		end)
		button.MouseLeave:Connect(function()
			if obj.Value ~= name then
				Tween(button, 0.1, {TextColor3 = DimColor})
			end
		end)
		button.MouseButton1Click:Connect(function()
			obj:Set(name)
		end)
	end

	function obj:Set(value, silent)
		if table.find(choices, value) == nil then
			return
		end
		self.Value = value
		Tween(ind, 0.22, {Position = UDim2.new((index() - 1) / count, 2, 0, 2)}, Enum.EasingStyle.Quint)
		for name, button in pairs(buttons) do
			Tween(button, 0.12, {TextColor3 = name == value and Theme.Text or DimColor})
		end
		if not silent then
			Fire(self.Callback, value)
		end
	end
	function obj:Serialize()
		return self.Value
	end
	function obj:Deserialize(value)
		self:Set(value)
	end
	row.MouseEnter:Connect(function()
		Light(strip, true)
		Tween(trackStroke, 0.12, {Color = Volt.Accent})
	end)
	row.MouseLeave:Connect(function()
		Light(strip, false)
		Tween(trackStroke, 0.12, {Color = Theme.Stroke})
	end)
	ind.Position = UDim2.new((index() - 1) / count, 2, 0, 2)
	paint()
	return obj
end

local rainbowPickers = {}

local function ParseColor(text)
	local red, green, blue = text:match("^%s*(%d+)%s*[, ]%s*(%d+)%s*[, ]%s*(%d+)%s*$")
	if red then
		return Color3.fromRGB(math.min(tonumber(red), 255), math.min(tonumber(green), 255), math.min(tonumber(blue), 255))
	end
	local hex = text:match("^%s*#?(%x%x%x%x%x%x)%s*$")
	if hex then
		return Color3.fromRGB(tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16))
	end
end

function Options.ColorPicker(parent, options)
	local obj = OptionBase({
		Type = "ColorPicker",
		Default = options.Default or Color3.fromRGB(255, 255, 255),
	}, options)
	obj.Value = obj.Default
	obj.Rainbow = false
	local row = New("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = parent,
	})
	obj.Frame = row
	List(row, 0)
	local head = New("TextButton", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = 1,
		Parent = row,
	})
	local strip = Strip(head)
	Label(head, obj.Name, 13, Theme.Text, Theme.FontMed, {
		Position = UDim2.fromOffset(11, 0),
		Size = UDim2.new(1, -90, 1, 0),
	})
	local swatch = New("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -30, 0.5, 0),
		Size = UDim2.fromOffset(28, 14),
		BackgroundColor3 = obj.Value,
		BorderSizePixel = 0,
		Parent = head,
	})
	Corner(swatch, 3)
	Stroke(swatch, Theme.Stroke, 0)
	local chev = Label(head, ">", 13, Theme.SubText, Theme.FontBold, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(14, 14),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local panel = New("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = false,
		LayoutOrder = 2,
		Parent = row,
	})
	List(panel, 0)

	local hueSlider, saturationSlider, valueSlider, hex, rainbowToggle
	local function sync(color)
		local hue, saturation, brightness = color:ToHSV()
		hueSlider:Set(hue * 360, true)
		saturationSlider:Set(saturation * 100, true)
		valueSlider:Set(brightness * 100, true)
		saturationSlider:SetGradient(ColorSequence.new(Color3.fromHSV(hue, 0, brightness), Color3.fromHSV(hue, 1, brightness)))
		valueSlider:SetGradient(ColorSequence.new(Black, Color3.fromHSV(hue, saturation, 1)))
		hex:Set(math.floor(color.R * 255 + 0.5) .. ", " .. math.floor(color.G * 255 + 0.5) .. ", " .. math.floor(color.B * 255 + 0.5), true)
	end
	function obj:_apply(color, silent)
		self.Value = color
		swatch.BackgroundColor3 = color
		sync(color)
		if not silent then
			Fire(self.Callback, color)
		end
	end
	function obj:SetRainbow(enabled)
		enabled = enabled and true or false
		if enabled == self.Rainbow then
			return
		end
		self.Rainbow = enabled
		rainbowToggle:Set(enabled, true)
		local index = table.find(rainbowPickers, self)
		if enabled and not index then
			table.insert(rainbowPickers, self)
		end
		if not enabled and index then
			table.remove(rainbowPickers, index)
		end
	end
	local function onSlide()
		if obj.Rainbow then
			obj:SetRainbow(false)
		end
		obj:_apply(Color3.fromHSV(hueSlider.Value / 360, saturationSlider.Value / 100, valueSlider.Value / 100))
	end
	hueSlider = Options.Slider(panel, {
		Name = "Hue",
		Min = 0,
		Max = 360,
		Default = 0,
		Gradient = RainbowSequence(),
		Callback = onSlide,
	})
	saturationSlider = Options.Slider(panel, {
		Name = "Saturation",
		Min = 0,
		Max = 100,
		Default = 0,
		Suffix = "%",
		Gradient = ColorSequence.new(Black, White),
		Callback = onSlide,
	})
	valueSlider = Options.Slider(panel, {
		Name = "Brightness",
		Min = 0,
		Max = 100,
		Default = 100,
		Suffix = "%",
		Gradient = ColorSequence.new(Black, White),
		Callback = onSlide,
	})
	hex = Options.TextBox(panel, {
		Name = "RGB / Hex",
		Placeholder = "255, 255, 255",
		Finished = true,
		Callback = function(text)
			local color = ParseColor(text)
			if color then
				if obj.Rainbow then
					obj:SetRainbow(false)
				end
				obj:_apply(color)
			else
				sync(obj.Value)
			end
		end,
	})
	rainbowToggle = Options.Toggle(panel, {
		Name = "Rainbow",
		Callback = function(value)
			obj:SetRainbow(value)
		end,
	})
	if options.HideRainbow and rainbowToggle.Frame then
		rainbowToggle.Frame.Visible = false
	end

	function obj:Set(color, silent)
		if typeof(color) ~= "Color3" then
			return
		end
		if self.Rainbow then
			self:SetRainbow(false)
		end
		self:_apply(color, silent)
	end
	function obj:Serialize()
		local hue, saturation, brightness = self.Value:ToHSV()
		return {
			h = RoundTo(hue, 4),
			s = RoundTo(saturation, 4),
			v = RoundTo(brightness, 4),
			r = self.Rainbow or nil,
		}
	end
	function obj:Deserialize(value)
		if type(value) == "table" and value.h and value.s and value.v then
			self:Set(Color3.fromHSV(value.h, value.s, value.v))
			if value.r then
				self:SetRainbow(true)
			end
		end
	end
	local open = false
	head.MouseButton1Click:Connect(function()
		open = not open
		panel.Visible = open
		Tween(chev, 0.2, {Rotation = open and 90 or 0}, Enum.EasingStyle.Quint)
		Light(strip, open)
	end)
	head.MouseEnter:Connect(function()
		if not open then
			Light(strip, true)
		end
	end)
	head.MouseLeave:Connect(function()
		if not open then
			Light(strip, false)
		end
	end)
	obj:_apply(obj.Default, true)
	return obj
end

do
	local acc = 0
	Connect(RunService.Heartbeat, function(deltaTime)
		if #rainbowPickers == 0 then
			return
		end
		acc = acc + deltaTime
		if acc < 0.05 then
			return
		end
		acc = 0
		local hue = (tick() * 0.03 * Volt.RainbowSpeed) % 1
		for index = #rainbowPickers, 1, -1 do
			local picker = rainbowPickers[index]
			if not picker.Frame.Parent then
				table.remove(rainbowPickers, index)
			else
				local _, saturation, brightness = picker.Value:ToHSV()
				picker:_apply(Color3.fromHSV(hue, math.max(saturation, 0.55), math.max(brightness, 0.7)))
			end
		end
	end)
end

Volt.Options = Options

local Module = {}
Module.__index = Module

function Module:_add(option, options)
	option.Module = self
	option.Description = options.Description or options.Tooltip
	local tip = options.Description or options.Tooltip
	if type(tip) == "string" and tip ~= "" and option.Frame then
		Volt:AttachTooltip(option.Frame, function()
			return tip
		end)
	end
	if self.Options[option.Name] == nil then
		self.Options[option.Name] = option
	end
	table.insert(self.OptionList, option)
	if options.Flag then
		Volt.Flags[options.Flag] = option
	end
	if option.Save ~= false and option.Type ~= "Button" and option.Type ~= "Label" and option.Type ~= "Header" then
		local inner = option.Callback
		option.Callback = function(...)
			if type(inner) == "function" then
				inner(...)
			end
			Volt:_autosave()
		end
	end
	return option
end

for _, kind in ipairs({
	"Toggle",
	"Slider",
	"TwoSlider",
	"Dropdown",
	"MultiDropdown",
	"Segment",
	"TextBox",
	"TextList",
	"Keybind",
	"Button",
	"Label",
	"Header",
	"ColorPicker",
}) do
	Module["Add" .. kind] = function(self, options)
		return self:_add(Options[kind](self.OptionsFrame, options or {}), options or {})
	end
end

function Module:GetOption(name)
	return self.Options[name]
end

function Module:_paint()
	local enabled = self.Enabled and not self.AlwaysOn
	local foreground = OnAccent()
	self._name.TextColor3 = enabled and foreground or Color3.fromRGB(170, 170, 170)
	local sub = enabled and foreground:Lerp(Volt.Accent, 0.3) or Theme.SubText
	self._chev.TextColor3 = sub
	self._bindLbl.TextColor3 = sub
	if self._badge then
		local badgeColor = self._badgeColor or Volt.Accent
		if enabled then
			local diff = math.abs(badgeColor.R - Volt.Accent.R) + math.abs(badgeColor.G - Volt.Accent.G) + math.abs(badgeColor.B - Volt.Accent.B)
			if not self._badgeColor or diff < 0.35 then
				badgeColor = foreground
			end
		end
		self._badge.TextColor3 = badgeColor
	end
	if self._starBtn then
		self._starBtn.Color(self.Favorite and (enabled and foreground or Volt.Accent) or sub)
	end
end

function Module:_updateStar()
	if not self._starBtn then
		return
	end
	local show = self.Favorite or self._hoverHead or self._hoverStar
	self._starBtn.Fav(self.Favorite and true or false)
	self._starBtn.Show(show and true or false)
	if self._slot then
		if show then
			self._starBtn.Button.Visible = true
		end
		Tween(self._slot, 0.16, {Value = show and 20 or 0})
	end
	self:_paint()
end

function Module:_visual()
	Tween(self._tint, 0.15, {BackgroundTransparency = (self.Enabled and not self.AlwaysOn) and 0 or 1})
	self._bar.Visible = false
	self:_paint()
	if Volt._favPaint then
		Volt._favPaint(self)
	end
	if TabGui.Enabled then
		TabGui:Paint()
	end
end

local function MakeStarButton(parent, props)
	local starFilled, starOutline = GetIcon("star"), GetIcon("star_outline")
	local button
	if starFilled and starOutline then
		button = New("ImageButton", {
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Image = starOutline,
			ScaleType = Enum.ScaleType.Fit,
			Parent = parent,
		})
	else
		button = New("TextButton", {
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = "+",
			Font = Theme.FontBold,
			TextSize = 14,
			Parent = parent,
		})
	end
	for key, value in pairs(props or {}) do
		button[key] = value
	end
	local api = {Button = button}
	function api.Fav(favorite)
		if button:IsA("ImageButton") then
			button.Image = favorite and starFilled or starOutline
		else
			button.Text = favorite and "*" or "+"
		end
	end
	function api.Color(color)
		if button:IsA("ImageButton") then
			button.ImageColor3 = color
		else
			button.TextColor3 = color
		end
	end
	function api.Show(visible)
		local transparency = visible and 0 or 1
		if button:IsA("ImageButton") then
			Tween(button, 0.16, {ImageTransparency = transparency})
		else
			Tween(button, 0.16, {TextTransparency = transparency})
		end
	end
	return api
end

function Volt:_flushSave()
	if self._ready and not self._loading and not self._unloaded and self.Profile then
		pcall(function()
			self:SaveProfile(self.Profile, true)
		end)
	end
end

function Volt:_autosave(now)
	if not self._ready or self._loading or self._unloaded or not self.Profile then
		return
	end
	if now then
		self._saveTok = (self._saveTok or 0) + 1
		self:_flushSave()
		return
	end
	self._saveTok = (self._saveTok or 0) + 1
	local token = self._saveTok
	task.delay(0.3, function()
		if self._saveTok == token then
			self:_flushSave()
		end
	end)
end

function Volt:SetFavorite(ref, favorite, silent)
	local module = type(ref) == "table" and ref or self:GetModule(ref)
	if not module or module.AlwaysOn then
		return false
	end
	favorite = favorite and true or false
	if module.Favorite == favorite then
		return true
	end
	module.Favorite = favorite
	module:_updateStar()
	if self._refreshFavorites then
		self:_refreshFavorites()
	end
	if not silent then
		self:_autosave()
	end
	return true
end

function Volt:GetFavorites()
	local out = {}
	for _, module in ipairs(self.ModuleList) do
		if module.Favorite then
			out[#out + 1] = module
		end
	end
	return out
end

function Module:SetEnabled(enabled, silent)
	enabled = enabled and true or false
	if self.AlwaysOn then
		enabled = true
	end
	local changed = enabled ~= self.Enabled
	self.Enabled = enabled
	self:_visual()
	if not self.HideFromArraylist then
		if enabled then
			Arraylist:Add(self.Name, self.Name, self.Suffix)
		else
			Arraylist:Remove(self.Name)
		end
	end
	if changed and not silent then
		Fire(self.Callback, enabled)
		if self.Save then
			Volt:_autosave()
		end
	end
end

function Module:Toggle()
	local target = not self.Enabled
	self:SetEnabled(target)
	if self.Enabled ~= target then
		return
	end
	if Volt.ModuleAlerts and not self.AlwaysOn and not self.NoAlert then
		Volt:Notify({
			Title = self.Name,
			Text = self.Enabled and "Enabled" or "Disabled",
			Type = self.Enabled and "Success" or "Info",
			Duration = 2,
		})
	end
end

function Module:SetSuffix(text)
	self.Suffix = text or ""
	if self.Enabled and not self.HideFromArraylist then
		Arraylist:Add(self.Name, self.Name, self.Suffix)
	end
end

function Module:SetExpanded(expanded, instant)
	expanded = expanded and true or false
	if expanded == self.Expanded and not instant then
		return
	end
	self.Expanded = expanded
	self._chev.Text = expanded and "-" or "+"
	local clip = self._clip
	local token = (self._xtoken or 0) + 1
	self._xtoken = token
	local scale = math.max((Volt._scaleObj and Volt._scaleObj.Scale) or 1, 0.01)

	if instant then
		clip.AutomaticSize = Enum.AutomaticSize.Y
		clip.Size = UDim2.new(1, 0, 0, 0)
		clip.Visible = expanded
		return
	end

	if expanded then
		local startHeight = clip.Visible and clip.AbsoluteSize.Y / scale or 0
		clip.Visible = true
		clip.AutomaticSize = Enum.AutomaticSize.None
		clip.Size = UDim2.new(1, 0, 0, startHeight)

		task.spawn(function()
			task.wait()
			if self._xtoken ~= token or not clip.Parent then
				return
			end
			local layout = self.OptionsFrame:FindFirstChildOfClass("UIListLayout")
			local targetHeight = layout and layout.AbsoluteContentSize.Y / scale or self.OptionsFrame.AbsoluteSize.Y / scale
			local padding = self.OptionsFrame:FindFirstChildOfClass("UIPadding")
			if padding then
				targetHeight = targetHeight + padding.PaddingTop.Offset + padding.PaddingBottom.Offset
			end
			local opening = Tween(clip, 0.28, {
				Size = UDim2.new(1, 0, 0, math.max(0, targetHeight)),
			}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			opening.Completed:Connect(function(state)
				if state == Enum.PlaybackState.Completed and self._xtoken == token and clip.Parent then
					clip.AutomaticSize = Enum.AutomaticSize.Y
					clip.Size = UDim2.new(1, 0, 0, 0)
				end
			end)
		end)
		return
	end

	local height = clip.AbsoluteSize.Y / scale
	clip.AutomaticSize = Enum.AutomaticSize.None
	clip.Size = UDim2.new(1, 0, 0, height)
	local closing = Tween(clip, 0.24, {
		Size = UDim2.new(1, 0, 0, 0),
	}, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	closing.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed and self._xtoken == token and clip.Parent then
			clip.Visible = false
			clip.AutomaticSize = Enum.AutomaticSize.Y
			clip.Size = UDim2.new(1, 0, 0, 0)
		end
	end)
end

function Module:SetKeybind(keyCode)
	if self.Bind then
		self.Bind:Set(keyCode, true)
	end
end

function Volt:RemoveModule(ref)
	local module = ref
	if type(ref) == "string" then
		module = self.Modules[ref]
		if not module then
			for _, candidate in ipairs(self.ModuleList) do
				if candidate.Name == ref then
					module = candidate
					break
				end
			end
		end
	end
	if type(module) ~= "table" or not module.Key then
		return false
	end
	if module.Enabled and not module.AlwaysOn then
		pcall(function()
			module:SetEnabled(false)
		end)
	end
	Arraylist:Remove(module.Name)
	for index, listed in ipairs(self.ModuleList) do
		if listed == module then
			table.remove(self.ModuleList, index)
			break
		end
	end
	self.Modules[module.Key] = nil
	for index, listed in ipairs(module.Tab.Modules) do
		if listed == module then
			table.remove(module.Tab.Modules, index)
			break
		end
	end
	for flag, option in pairs(self.Flags) do
		if option.Module == module then
			self.Flags[flag] = nil
		end
	end
	pcall(function()
		module.Card:Destroy()
	end)
	if module._tileClip then
		pcall(function()
			module._tileClip:Destroy()
		end)
	end
	TabGui._dirty = true
	if self._refreshFavorites then
		task.defer(function()
			self:_refreshFavorites()
		end)
	end
	local emptiedTab = module.Tab
	if emptiedTab and #emptiedTab.Modules == 0 and type(self._removeEmptyTab) == "function" then
		task.defer(self._removeEmptyTab, emptiedTab)
	end
	return true
end

function Volt:GetModule(ref)
	if self.Modules[ref] then
		return self.Modules[ref]
	end
	for _, candidate in ipairs(self.ModuleList) do
		if candidate.Name == ref then
			return candidate
		end
	end
end

local Tab = {}
Tab.__index = Tab

function Tab:_createTile(module, options, key)
	local tab = self
	local tile = New("TextButton", {
		Name = module.Name,
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = #self.Modules + 1,
		Parent = self.Body,
	})
	Corner(tile, 10)
	New("UIGradient", {
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190)),
		Rotation = 90,
		Parent = tile,
	})
	module._stroke = Stroke(tile, Theme.Stroke, 0.35)
	module.Card, module._head = tile, tile
	module._tint = New("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Volt.Accent,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = tile,
	})
	Corner(module._tint, 10)
	module._name = Label(tile, module.Name, 13, Theme.SubText, Theme.FontMed, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, -12),
		Size = UDim2.new(1, -24, 0, 16),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	module._track = New("Frame", {
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.fromOffset(30, 16),
		BackgroundColor3 = Theme.Track,
		BorderSizePixel = 0,
		Visible = not module.AlwaysOn,
		Parent = tile,
	})
	Corner(module._track, 8)
	module._knob = New("Frame", {
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.fromOffset(12, 12),
		BackgroundColor3 = Color3.fromRGB(150, 150, 150),
		BorderSizePixel = 0,
		Parent = module._track,
	})
	Corner(module._knob, 6)
	local dots = New("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 10),
		Size = UDim2.fromOffset(20, 20),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 3,
		Parent = tile,
	})
	local dotsIcon = MakeIcon(dots, "dots", 14, ":", Theme.SubText)
	dotsIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	dotsIcon.Position = UDim2.fromScale(0.5, 0.5)
	dotsIcon.ZIndex = 3
	module._chev = New("TextLabel", {Visible = false, Parent = tile})
	module._bindLbl = New("TextLabel", {Visible = false, Parent = tile})
	module._badge = New("TextLabel", {Visible = false, Parent = tile})
	function module:SetBadge() end
	function module:_layoutHead() end

	module._tileClip = New("Frame", {
		Name = module.Name,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		Parent = self.DetailBody,
	})
	module._clip = module._tileClip
	module.OptionsFrame = New("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = module._clip,
	})
	List(module.OptionsFrame, 0)
	Padding(module.OptionsFrame, 0, 2, 0, 8)

	function module:_paint()
		local on = self.Enabled and not self.AlwaysOn
		Tween(self._name, 0.15, {TextColor3 = on and Theme.Text or Theme.SubText})
		Tween(self._track, 0.18, {BackgroundColor3 = on and Volt.Accent or Theme.Track})
		Tween(self._knob, 0.18, {
			Position = UDim2.fromOffset(on and 16 or 2, 2),
			BackgroundColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(150, 150, 150),
		})
		self._stroke.Color = on and Volt.Accent or Theme.Stroke
		self._stroke.Transparency = on and 0.55 or 0.35
	end
	function module:_visual()
		Tween(self._tint, 0.15, {BackgroundTransparency = (self.Enabled and not self.AlwaysOn) and 0.88 or 1})
		self:_paint()
		if Volt._favPaint then
			Volt._favPaint(self)
		end
		if TabGui.Enabled then
			TabGui:Paint()
		end
	end
	function module:SetExpanded(expanded)
		if expanded then
			if tab.OpenDetail then
				tab.OpenDetail(self)
			end
		elseif tab.Active == self and tab.CloseDetail then
			tab.CloseDetail()
		end
	end
	Bind(tile, function()
		if module._tint and module._tint.Parent then
			module._tint.BackgroundColor3 = Volt.Accent
			module:_paint()
		end
	end)

	tile.MouseEnter:Connect(function()
		if not (module.Enabled and not module.AlwaysOn) then
			Tween(tile, 0.1, {BackgroundColor3 = Theme.Hover})
		end
	end)
	tile.MouseLeave:Connect(function()
		Tween(tile, 0.1, {BackgroundColor3 = Theme.Element})
	end)
	tile.MouseButton1Click:Connect(function()
		if module.AlwaysOn then
			module:SetExpanded(true)
		else
			module:Toggle()
		end
	end)
	tile.MouseButton2Click:Connect(function()
		module:SetExpanded(true)
	end)
	dots.MouseButton1Click:Connect(function()
		module:SetExpanded(true)
	end)
	if module.Description and module.Description ~= "" then
		Volt:AttachTooltip(tile, function()
			return module.Description
		end)
	end

	table.insert(self.Modules, module)
	table.insert(Volt.ModuleList, module)
	Volt.Modules[key] = module
	if module.DefaultEnabled or module.AlwaysOn then
		module:SetEnabled(true)
	end
	TabGui._dirty = true
	return module
end

function Tab:CreateModule(options)
	options = options or {}
	local name = options.Name or "Module"
	local key = self.Name .. "/" .. name
	if Volt.Modules[key] then
		Volt:RemoveModule(key)
	end
	local module = setmetatable({
		Name = name,
		Tab = self,
		Description = options.Description,
		Options = {},
		OptionList = {},
		Enabled = false,
		Callback = options.Callback,
		Suffix = options.Suffix or "",
		AlwaysOn = options.AlwaysOn and true or false,
		HideFromArraylist = (options.HideFromArraylist or options.AlwaysOn) and true or false,
		DefaultEnabled = options.Default and true or false,
		Expanded = false,
		Key = key,
		Favorite = false,
		Save = options.Save ~= false,
		NoAlert = options.NoAlert and true or false,
	}, Module)

	if self.Style == "Grid" then
		return self:_createTile(module, options, key)
	end

	module.Card = New("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = #self.Modules + 1,
		Parent = self.Body,
	})
	List(module.Card, 0)

	local head = New("TextButton", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = Theme.Hover,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = 1,
		Parent = module.Card,
	})
	module._head = head
	module._tint = New("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = head,
	})
	module._bar = New("Frame", {
		Size = UDim2.new(0, 3, 1, 0),
		BorderSizePixel = 0,
		Visible = false,
		Parent = head,
	})
	BindProp(module._bar, "BackgroundColor3")
	module._name = Label(head, name, 13, Color3.fromRGB(170, 170, 170), Theme.FontMed, {
		Position = UDim2.fromOffset(13, 0),
		Size = UDim2.fromOffset(121, 30),
		TextScaled = true,
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.None,
	})
	New("UITextSizeConstraint", {
		MaxTextSize = 13,
		MinTextSize = 6,
		Parent = module._name,
	})
	module._hasBind = false
	function module:_fitName(hasBind)
		self._hasBind = hasBind and true or false
		self:_layoutHead()
	end
	module._bindLbl = Label(head, "", 10, Theme.SubText, Theme.FontMed, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -28, 0, 0),
		Size = UDim2.fromOffset(0, 30),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextTruncate = Enum.TextTruncate.None,
	})
	module._badge = Label(head, "", 9, Volt.Accent, Theme.FontBold, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -24, 0.5, 0),
		Size = UDim2.fromOffset(24, 14),
		TextXAlignment = Enum.TextXAlignment.Right,
		Visible = false,
	})
	module._badgeLbl = module._badge
	Bind(module._badge, function()
		if module._chev and module._bindLbl then
			module:_paint()
		end
	end)
	function module:SetBadge(text, color)
		text = text and tostring(text) or ""
		self._badgeColor = color
		self._badge.Visible = text ~= ""
		self._badge.Text = text
		local width = TextService:GetTextSize(text, 9, Theme.FontBold, Vector2.new(200, 14)).X + 2
		self._badge.Size = UDim2.fromOffset(math.max(width, 16), 14)
		self:_layoutHead()
		self:_paint()
	end
	function module:_layoutHead()
		local scale = math.max(Volt:_effectiveScale(), 0.01)
		local width = self._head.AbsoluteSize.X / scale
		if width < 60 then
			width = 186
		end
		local offsetX = 0
		if self._chev then
			self._chev.Position = UDim2.new(1, 0, 0, 0)
		end
		offsetX = 24
		if self._starBtn then
			local slot = self._slot and self._slot.Value or 0
			self._starBtn.Button.Position = UDim2.new(1, -(offsetX - 18 + slot), 0.5, 0)
			self._starBtn.Button.Visible = slot > 0.5 or (self.Favorite or self._hoverHead or self._hoverStar) and true or false
			offsetX = offsetX + slot
		end
		local badgeW = self._badge.Visible and (self._badge.Size.X.Offset + 4) or 0
		self._badge.Position = UDim2.new(1, -offsetX, 0.5, 0)
		offsetX = offsetX + badgeW
		local bindText = self._bindLbl.Text
		local bindW = 0
		if self._hasBind and bindText ~= "" then
			bindW = TextService:GetTextSize(bindText, 10, Theme.FontMed, Vector2.new(300, 30)).X + 4
		end
		self._bindLbl.Size = UDim2.fromOffset(bindW, 30)
		self._bindLbl.Position = UDim2.new(1, -offsetX, 0, 0)
		offsetX = offsetX + bindW + (bindW > 0 and 4 or 0)
		local avail = width - 13 - offsetX
		local tween = TextService:GetTextSize(self.Name, 13, Theme.FontMed, Vector2.new(1000, 30)).X + 2
		self._name.Size = UDim2.fromOffset(math.max(12, math.min(tween, avail)), 30)
	end
	head:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		module:_layoutHead()
	end)
	module._chev = New("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(24, 30),
		BackgroundTransparency = 1,
		Text = "+",
		TextColor3 = Theme.SubText,
		Font = Theme.FontBold,
		TextSize = 14,
		AutoButtonColor = false,
		Parent = head,
	})
	if not module.AlwaysOn then
		module._starBtn = MakeStarButton(head, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -26, 0.5, 0),
			Size = UDim2.fromOffset(14, 14),
			ZIndex = 3,
		})
		module._starBtn.Show(false)
		module._slot = Instance.new("NumberValue")
		module._slot.Value = 0
		module._slot.Changed:Connect(function()
			module:_layoutHead()
		end)
		module._starBtn.Button.Visible = false
		module._starBtn.Button.MouseEnter:Connect(function()
			module._hoverStar = true
			module:_updateStar()
		end)
		module._starBtn.Button.MouseLeave:Connect(function()
			module._hoverStar = false
			module:_updateStar()
		end)
		module._starBtn.Button.MouseButton1Click:Connect(function()
			Volt:SetFavorite(module, not module.Favorite)
		end)
	end
	Bind(module._tint, function(color)
		module._tint.BackgroundColor3 = color
		module:_paint()
	end)
	module._clip = New("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Visible = false,
		LayoutOrder = 2,
		Parent = module.Card,
	})
	module.OptionsFrame = New("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Window,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		Parent = module._clip,
	})
	List(module.OptionsFrame, 0)
	Padding(module.OptionsFrame, 0, 4, 0, 6)

	if not module.AlwaysOn and options.NoBind ~= true then
		module.Bind = Options.Keybind(module.OptionsFrame, {
			Name = "Keybind",
			Default = options.Keybind,
		})
		module.Bind.OnDisplay = function(keyCode)
			module._bindLbl.Text = keyCode and ("[" .. keyCode.Name .. "]") or ""
			module:_fitName(keyCode ~= nil)
		end
		module.Bind.OnDisplay(module.Bind.Value)
		if module.Save then
			module.Bind.Callback = function()
				Volt:_autosave()
			end
		end
	end

	module._badgeColor = options.ExtraMessageColor
	module:SetBadge(options.ExtraMessage, options.ExtraMessageColor)
	head.MouseEnter:Connect(function()
		module._hoverHead = true
		module:_updateStar()
		if not module.Enabled then
			Tween(head, 0.1, {BackgroundTransparency = 0.7})
		end
	end)
	head.MouseLeave:Connect(function()
		module._hoverHead = false
		module:_updateStar()
		Tween(head, 0.1, {BackgroundTransparency = 1})
	end)
	if module.Description and module.Description ~= "" then
		Volt:AttachTooltip(head, function()
			return module.Description
		end)
	end
	head.MouseButton1Click:Connect(function()
		if module.AlwaysOn then
			module:SetExpanded(not module.Expanded)
		else
			module:Toggle()
		end
	end)
	head.MouseButton2Click:Connect(function()
		module:SetExpanded(not module.Expanded)
	end)
	module._chev.MouseButton1Click:Connect(function()
		module:SetExpanded(not module.Expanded)
	end)

	table.insert(self.Modules, module)
	table.insert(Volt.ModuleList, module)
	Volt.Modules[key] = module
	if module.DefaultEnabled or module.AlwaysOn then
		module:SetEnabled(true)
	end
	TabGui._dirty = true
	return module
end

local HasFileSystem = type(writefile) == "function"
	and type(readfile) == "function"
	and type(isfile) == "function"
	and type(isfolder) == "function"
	and type(makefolder) == "function"
local Mem = {
	profiles = {},
	autoload = nil,
}
local Store = {}

local function Sanitize(name)
	name = tostring(name or ""):gsub("[^%w%-_ ]", "")
	name = name:match("^%s*(.-)%s*$") or ""
	return name:sub(1, 24)
end

local function EnsureFolders()
	if not HasFileSystem then
		return
	end
	pcall(function()
		local path = ""
		for part in tostring(Volt.Folder):gmatch("[^/]+") do
			path = path == "" and part or (path .. "/" .. part)
			if not isfolder(path) then
				makefolder(path)
			end
		end
	end)
end
local function ProfilePath(name)
	return Volt.Folder .. "/" .. name .. ".json"
end

function Store.GetOrder()
	if HasFileSystem then
		local ok, data = pcall(function()
			local path = Volt.Folder .. "/profile_order.json"
			if isfile(path) then
				return HttpService:JSONDecode(readfile(path))
			end
		end)
		if ok and type(data) == "table" then
			return data
		end
	end
	return Mem.order or {}
end

function Store.SetOrder(list)
	Mem.order = list
	if HasFileSystem then
		pcall(function()
			EnsureFolders()
			writefile(Volt.Folder .. "/profile_order.json", HttpService:JSONEncode(list))
		end)
	end
end

function Store.List()
	local set, out = {}, {}
	for name in pairs(Mem.profiles) do
		set[name] = true
	end
	if HasFileSystem and type(listfiles) == "function" then
		local ok, files = pcall(listfiles, Volt.Folder)
		if ok and type(files) == "table" then
			for _, file in ipairs(files) do
				local name = tostring(file):match("([^/\\]+)%.json$")
				if name and name ~= "profile_order" then
					set[name] = true
				end
			end
		end
	end
	local used = {}
	for _, name in ipairs(Store.GetOrder()) do
		if type(name) == "string" and set[name] and not used[name] then
			out[#out + 1] = name
			used[name] = true
		end
	end
	local rest = {}
	for name in pairs(set) do
		if not used[name] then
			rest[#rest + 1] = name
		end
	end
	table.sort(rest, function(first, second)
		return first:lower() < second:lower()
	end)
	for _, name in ipairs(rest) do
		out[#out + 1] = name
	end
	return out
end

function Store.Read(name)
	if HasFileSystem then
		local ok, data = pcall(function()
			if isfile(ProfilePath(name)) then
				return HttpService:JSONDecode(readfile(ProfilePath(name)))
			end
		end)
		if ok and data then
			return data
		end
	end
	if Mem.profiles[name] then
		local ok, data = pcall(HttpService.JSONDecode, HttpService, Mem.profiles[name])
		if ok then
			return data
		end
	end
	return nil
end

function Store.Write(name, tbl)
	local ok, json = pcall(HttpService.JSONEncode, HttpService, tbl)
	if not ok then
		return false
	end
	Mem.profiles[name] = json
	if HasFileSystem then
		EnsureFolders()
		return (pcall(writefile, ProfilePath(name), json))
	end
	return true
end

function Store.Delete(name)
	Mem.profiles[name] = nil
	if HasFileSystem and type(delfile) == "function" then
		pcall(function()
			if isfile(ProfilePath(name)) then
				delfile(ProfilePath(name))
			end
		end)
	end
end

function Store.SetAutoload(name)
	Mem.autoload = name
	if HasFileSystem then
		pcall(function()
			EnsureFolders()
			writefile(Volt.Folder .. "/autoload.txt", name)
		end)
	end
end
function Store.GetAutoload()
	if HasFileSystem then
		local ok, profileName = pcall(function()
			if isfile(Volt.Folder .. "/autoload.txt") then
				return readfile(Volt.Folder .. "/autoload.txt")
			end
		end)
		if ok and profileName and profileName ~= "" then
			return Sanitize(profileName)
		end
	end
	return Mem.autoload
end

function Volt:GetConfig()
	local config = {
		version = 1,
		modules = {},
	}
	for _, module in ipairs(self.ModuleList) do
		local data = {
			enabled = module.Save and module.Enabled or false,
			options = {},
		}
		if module.Favorite then
			data.favorite = true
		end
		if module.Bind then
			data.bind = module.Bind:Serialize()
		end
		for _, option in ipairs(module.OptionList) do
			if option.Save ~= false then
				local value = option:Serialize()
				if value ~= nil then
					data.options[option.Name] = value
				end
			end
		end
		config.modules[module.Key] = data
	end
	config.ui = {
		arraylist = {
			x = Arraylist.Offset.X,
			y = Arraylist.Offset.Y,
			side = Arraylist.Settings.Position,
			locked = Arraylist.Settings.Locked and true or nil,
		},
		tabgui = {
			x = TabGui.Offset.X,
			y = TabGui.Offset.Y,
			side = TabGui.Settings.Position,
			locked = TabGui.Locked and true or nil,
		},
	}
	return config
end

Volt._themeKeys = {
	["Theme"] = true,
	["Accent Color"] = true,
	["Rainbow"] = true,
	["Gradient"] = true,
	["Gradient Color"] = true,
	["Gradient Speed"] = true,
	["Rainbow Speed"] = true,
	["Snow Background"] = true,
	["Font"] = true,
}
Volt._globalTheme = {
	enabled = false,
	options = {},
}

local function GlobalThemePath()
	local base = tostring(Volt.Folder):match("^(.*)/[^/]+$") or Volt.Folder
	return base .. "/theme.json"
end

function Volt:LoadGlobalTheme()
	local data
	if HasFileSystem then
		local ok, decoded = pcall(function()
			local path = GlobalThemePath()
			if isfile(path) then
				return HttpService:JSONDecode(readfile(path))
			end
		end)
		if ok and type(decoded) == "table" then
			data = decoded
		end
	end
	data = data or GlobalEnvironment.VoltGlobalTheme
	if type(data) == "table" then
		self._globalTheme = {
			enabled = data.enabled == true,
			options = type(data.options) == "table" and data.options or {},
		}
	end
end

local function ThemeSnapshot()
	local snap = {}
	local themeModule = Volt._themeModule
	if not themeModule then
		return snap
	end
	for _, option in ipairs(themeModule.OptionList) do
		if option ~= Volt._globalThemeToggle and Volt._themeKeys[option.Name] then
			local value = option:Serialize()
			if value ~= nil then
				snap[option.Name] = value
			end
		end
	end
	return snap
end

function Volt:SaveGlobalTheme(flagOnly)
	if not self._themeModule then
		return
	end
	local data = {
		enabled = self._globalTheme.enabled,
		options = flagOnly and self._globalTheme.options or ThemeSnapshot(),
	}
	self._globalTheme = data
	GlobalEnvironment.VoltGlobalTheme = data
	if HasFileSystem then
		pcall(function()
			writefile(GlobalThemePath(), HttpService:JSONEncode(data))
		end)
	end
end

function Volt:QueueGlobalSave()
	if not self._globalTheme.enabled or self._loading or self._applyingGlobal then
		return
	end
	self._gtTok = (self._gtTok or 0) + 1
	local token = self._gtTok
	task.delay(0.5, function()
		if self._gtTok == token and self._globalTheme.enabled then
			self:SaveGlobalTheme()
		end
	end)
end

function Volt:ApplyGlobalTheme()
	local globalTheme, themeModule = self._globalTheme, self._themeModule
	if not (globalTheme and globalTheme.enabled and themeModule) then
		return false
	end
	local prev = self._loading
	self._applyingGlobal = true
	self._loading = true
	for _, option in ipairs(themeModule.OptionList) do
		if option ~= self._globalThemeToggle and self._themeKeys[option.Name] then
			local value = globalTheme.options[option.Name]
			if value ~= nil then
				pcall(function()
					option:Deserialize(value)
				end)
			end
		end
	end
	self._loading = prev
	self._applyingGlobal = false
	return true
end

function Volt:ApplyThemeToAllProfiles()
	local themeModule = self._themeModule
	if not themeModule then
		return 0
	end
	if self._ready and self.Profile then
		self:SaveProfile(self.Profile, true)
	end
	local snap = ThemeSnapshot()
	local count = 0
	for _, name in ipairs(Store.List()) do
		local config = Store.Read(name)
		if config then
			config.modules = config.modules or {}
			local entry = config.modules[themeModule.Key] or {
				enabled = true,
				options = {},
			}
			entry.options = entry.options or {}
			for key, value in pairs(snap) do
				entry.options[key] = value
			end
			config.modules[themeModule.Key] = entry
			if Store.Write(name, config) then
				count = count + 1
			end
		end
	end
	self:_profilesChanged()
	return count
end

function Volt:ApplyConfig(config)
	config = config or {}
	local oldTheme = config.modules and config.modules["Settings/Theme"]
	if oldTheme and oldTheme.options then
		local entry = config.modules["Settings/Interface"] or {
			enabled = true,
			options = {},
		}
		entry.options = entry.options or {}
		for name, value in pairs(oldTheme.options) do
			if entry.options[name] == nil then
				entry.options[name] = value
			end
		end
		config.modules["Settings/Interface"] = entry
		config.modules["Settings/Theme"] = nil
	end
	if config.modules then
		local moved = {
			["Legit/Targets"] = "Settings/Targets",
			["Legit/Server"] = "Settings/Server",
			["Legit/Session Info"] = "Overlays/Session Info",
			["Settings/Arraylist"] = "Overlays/Arraylist",
			["Settings/Tab GUI"] = "Overlays/Tab GUI",
		}
		for old, new in pairs(moved) do
			if config.modules[old] ~= nil and config.modules[new] == nil then
				config.modules[new] = config.modules[old]
			end
			config.modules[old] = nil
		end
	end
	self._loading = true
	for _, module in ipairs(self.ModuleList) do
		local ok, err = pcall(function()
			local saved = config.modules and config.modules[module.Key]
			for _, option in ipairs(module.OptionList) do
				local value = saved and saved.options and saved.options[option.Name]
				if option.Save == false then
				elseif value ~= nil then
					option:Deserialize(value)
				else
					option:Reset()
				end
			end
			if module.Bind then
				if saved and saved.bind ~= nil then
					module.Bind:Deserialize(saved.bind)
				else
					module.Bind:Reset()
				end
			end
			local enabled = saved and saved.enabled
			if enabled == nil then
				enabled = module.DefaultEnabled
			end
			if not module.Save then
				enabled = module.DefaultEnabled
			end
			module:SetEnabled(enabled)
			self:SetFavorite(module, saved and saved.favorite, true)
		end)
		if not ok then
			warn("Failed to apply '" .. module.Key .. "': " .. tostring(err))
		end
	end
	local arraylist = config.ui and config.ui.arraylist
	if arraylist then
		Arraylist.Offset = Vector2.new(tonumber(arraylist.x) or 0, tonumber(arraylist.y) or 0)
		if arraylist.side == "Left" or arraylist.side == "Right" then
			Arraylist.Settings.Position = arraylist.side
		end
		Arraylist.Settings.Locked = arraylist.locked and true or false
		if Arraylist._syncUi then
			Arraylist._syncUi()
		end
		Arraylist:Refresh()
	end
	local tabGui = config.ui and config.ui.tabgui
	if tabGui then
		TabGui.Offset = Vector2.new(tonumber(tabGui.x) or 0, tonumber(tabGui.y) or TabGui.DefaultOffset.Y)
		if tabGui.side == "Left" or tabGui.side == "Right" then
			TabGui.Settings.Position = tabGui.side
		end
		TabGui.Locked = tabGui.locked and true or false
		if TabGui._syncUi then
			TabGui._syncUi()
		end
	end
	self:ApplyGlobalTheme()
	self._loading = false
	if self._refreshFavorites then
		self:_refreshFavorites()
	end
end

function Volt:ResetToDefaults()
	self:ApplyConfig({modules = {}})
	self:_autosave(true)
	self:Notify({
		Title = "Config",
		Text = "Reset '" .. tostring(self.Profile) .. "' to defaults",
		Type = "Warning",
	})
end

function Volt:GetProfiles()
	return Store.List()
end

function Volt:OnProfileChanged(callback)
	table.insert(self._profileListeners, callback)
end

function Volt:_profilesChanged()
	for _, callback in ipairs(self._profileListeners) do
		pcall(callback, self.Profile)
	end
end

function Volt:SaveProfile(name, silent)
	name = Sanitize(name or self.Profile)
	if name == "" then
		return false
	end
	local ok = Store.Write(name, self:GetConfig())
	if not silent then
		self:Notify({
			Title = "Profile",
			Text = ok and ("Saved '" .. name .. "'") or "Could not save profile",
			Type = ok and "Success" or "Error",
			Duration = 3,
		})
	end
	self:_profilesChanged()
	return ok
end

function Volt:LoadProfile(name, silent)
	name = Sanitize(name)
	local config = Store.Read(name)
	if not config then
		self:Notify({
			Title = "Profile",
			Text = "Profile '" .. name .. "' not found",
			Type = "Error",
		})
		return false
	end
	if self._ready and self.Profile and self.Profile ~= name then
		self:SaveProfile(self.Profile, true)
	end
	if self._onSwitch and self.Profile ~= name then
		local list = Store.List()
		local current, target = table.find(list, self.Profile), table.find(list, name)
		pcall(self._onSwitch, name, (current and target and target < current) and -1 or 1)
	end
	self.Profile = name
	self:ApplyConfig(config)
	Store.SetAutoload(name)
	self:_profilesChanged()
	if not silent then
		self:Notify({
			Title = "Profile",
			Text = "Loaded '" .. name .. "'",
			Type = "Success",
			Duration = 3,
		})
	end
	return true
end

function Volt:CreateProfile(name)
	name = Sanitize(name)
	if name == "" then
		self:Notify({
			Title = "Profile",
			Text = "Enter a profile name first",
			Type = "Warning",
		})
		return false
	end
	if Store.Read(name) then
		self:Notify({
			Title = "Profile",
			Text = "'" .. name .. "' already exists",
			Type = "Error",
		})
		return false
	end
	if self._ready and self.Profile then
		self:SaveProfile(self.Profile, true)
	end
	Store.Write(name, self:GetConfig())
	self.Profile = name
	Store.SetAutoload(name)
	self:_profilesChanged()
	self:Notify({
		Title = "Profile",
		Text = "Created '" .. name .. "'",
		Type = "Success",
		Duration = 3,
	})
	return true
end

function Volt:DeleteProfile(name)
	name = Sanitize(name)
	if name == "default" then
		self:Notify({
			Title = "Profile",
			Text = "The default profile can't be deleted",
			Type = "Error",
		})
		return false
	end
	Store.Delete(name)
	if self.Profile == name then
		self.Profile = nil
		self:LoadProfile("default", true)
	end
	self:_profilesChanged()
	self:Notify({
		Title = "Profile",
		Text = "Deleted '" .. name .. "'",
		Type = "Warning",
		Duration = 3,
	})
	return true
end

function Volt:RenameProfile(old, new)
	old, new = Sanitize(old), Sanitize(new)
	if old == new then
		return false
	end
	if old == "default" then
		self:Notify({
			Title = "Profile",
			Text = "The default profile can't be renamed",
			Type = "Error",
		})
		return false
	end
	if new == "" then
		self:Notify({
			Title = "Profile",
			Text = "Enter a profile name first",
			Type = "Warning",
		})
		return false
	end
	if Store.Read(new) then
		self:Notify({
			Title = "Profile",
			Text = "'" .. new .. "' already exists",
			Type = "Error",
		})
		return false
	end
	local config = (old == self.Profile) and self:GetConfig() or Store.Read(old)
	if not config then
		self:Notify({
			Title = "Profile",
			Text = "Profile '" .. old .. "' not found",
			Type = "Error",
		})
		return false
	end
	local order = Store.List()
	if not Store.Write(new, config) then
		self:Notify({
			Title = "Profile",
			Text = "Could not rename profile",
			Type = "Error",
		})
		return false
	end
	Store.Delete(old)
	for index, name in ipairs(order) do
		if name == old then
			order[index] = new
		end
	end
	Store.SetOrder(order)
	local wasAuto = Store.GetAutoload() == old
	if self.Profile == old then
		self.Profile = new
	end
	if wasAuto or self.Profile == new then
		Store.SetAutoload(self.Profile)
	end
	self:_profilesChanged()
	self:Notify({
		Title = "Profile",
		Text = "Renamed '" .. old .. "' to '" .. new .. "'",
		Type = "Success",
		Duration = 3,
	})
	return true
end

function Volt:ReorderProfiles(names)
	local valid, out, used = {}, {}, {}
	for _, name in ipairs(Store.List()) do
		valid[name] = true
	end
	for _, name in ipairs(names or {}) do
		if valid[name] and not used[name] then
			out[#out + 1] = name
			used[name] = true
		end
	end
	for _, name in ipairs(Store.List()) do
		if not used[name] then
			out[#out + 1] = name
		end
	end
	Store.SetOrder(out)
	self:_profilesChanged()
end

function Volt:CycleProfile(direction)
	local list = Store.List()
	if #list < 2 then
		return
	end
	local index = table.find(list, self.Profile) or 1
	self:LoadProfile(list[((index - 1 + direction) % #list) + 1])
end

local Friends = {
	_entries = {},
	_byId = {},
	_byName = {},
	_listeners = {},
	_loaded = false,
}
Volt.friends = setmetatable(Friends, {
	__call = function(self, who)
		if who == nil then
			return self:List()
		end
		return self:IsFriend(who)
	end,
})
Volt.Friends = Friends

local function FriendsPath()
	local parent = tostring(Volt.Folder):match("^(.*)/[^/]+$") or tostring(Volt.Folder)
	return parent .. "/friends.json"
end

function Friends:_reindex()
	self._byId, self._byName = {}, {}
	for _, entry in ipairs(self._entries) do
		self._byId[entry.Id] = entry
		self._byName[entry.Name:lower()] = entry
	end
end

function Friends:_fire()
	for _, callback in ipairs(self._listeners) do
		pcall(callback)
	end
end

function Friends:Load()
	self._loaded = true
	local data
	if HasFileSystem then
		local ok, result = pcall(function()
			local path = FriendsPath()
			if isfile(path) then
				return HttpService:JSONDecode(readfile(path))
			end
		end)
		if ok then
			data = result
		end
	end
	if type(data) ~= "table" and Mem.friends then
		local ok, result = pcall(HttpService.JSONDecode, HttpService, Mem.friends)
		if ok then
			data = result
		end
	end
	self._entries = {}
	if type(data) == "table" then
		for _, entry in ipairs(data) do
			local id = tonumber(entry.Id)
			if id and type(entry.Name) == "string" then
				self._entries[#self._entries + 1] = {
					Id = id,
					Name = entry.Name,
					Enabled = entry.Enabled ~= false,
				}
			end
		end
	end
	self:_reindex()
	self:_fire()
end

function Friends:Save()
	local ok, json = pcall(HttpService.JSONEncode, HttpService, self._entries)
	if not ok then
		return false
	end
	Mem.friends = json
	if HasFileSystem then
		EnsureFolders()
		return (pcall(writefile, FriendsPath(), json))
	end
	return true
end

function Friends:_changed()
	self:_reindex()
	self:Save()
	self:_fire()
end

function Friends:_ensure()
	if not self._loaded then
		self:Load()
	end
end

function Friends:OnChanged(callback)
	table.insert(self._listeners, callback)
	return {
		Disconnect = function()
			local index = table.find(self._listeners, callback)
			if index then
				table.remove(self._listeners, index)
			end
		end,
	}
end

function Friends:List()
	self:_ensure()
	local out = {}
	for index, entry in ipairs(self._entries) do
		out[index] = {
			Id = entry.Id,
			Name = entry.Name,
			Enabled = entry.Enabled,
		}
	end
	return out
end

function Friends:Get(who)
	self:_ensure()
	local kind = typeof(who)
	if kind == "Instance" and who:IsA("Player") then
		return self._byId[who.UserId]
	end
	if kind == "number" then
		return self._byId[who]
	end
	if kind == "string" then
		local userId = tonumber(who)
		if userId and who:match("^%s*%d+%s*$") then
			return self._byId[userId]
		end
		return self._byName[who:lower()]
	end
	if kind == "table" and who.Id then
		return self._byId[who.Id]
	end
end

function Friends:IsFriend(who)
	local entry = self:Get(who)
	return entry ~= nil and entry.Enabled == true
end

function Friends:SetEnabled(who, state)
	local entry = self:Get(who)
	if not entry then
		return false
	end
	state = state and true or false
	if entry.Enabled ~= state then
		entry.Enabled = state
		self:_changed()
	end
	return true
end

function Friends:Toggle(who)
	local entry = self:Get(who)
	if not entry then
		return false
	end
	return self:SetEnabled(entry.Id, not entry.Enabled)
end

function Friends:Remove(who)
	local entry = self:Get(who)
	if not entry then
		return false
	end
	table.remove(self._entries, table.find(self._entries, entry))
	self:_changed()
	return true
end

function Friends:Resolve(input)
	input = tostring(input or ""):gsub("^%s*@?", ""):gsub("%s+$", "")
	if input == "" then
		return nil, nil, "Enter a username or UserId"
	end
	if input:match("^%d+$") then
		local id = tonumber(input)
		local player = Players:GetPlayerByUserId(id)
		if player then
			return id, player.Name
		end
		local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, id)
		if ok and name then
			return id, name
		end
		return nil, nil, "No Roblox user with that id"
	end
	local lower = input:lower()
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Name:lower() == lower then
			return player.UserId, player.Name
		end
	end
	local ok, id = pcall(Players.GetUserIdFromNameAsync, Players, input)
	if ok and id then
		local ok2, name = pcall(Players.GetNameFromUserIdAsync, Players, id)
		return id, (ok2 and name) or input
	end
	return nil, nil, "No Roblox user named '" .. input .. "'"
end

function Friends:Add(input, callback)
	self:_ensure()
	task.spawn(function()
		local id, name, err = self:Resolve(input)
		local result, entry
		if not id then
			result = err
		elseif id == LocalPlayer.UserId then
			result = "That's you"
		elseif self._byId[id] then
			result = name .. " is already in your list"
		elseif Volt.Blacklist and Volt.Blacklist:Get(id) then
			result = name .. " is blacklisted, remove them from the Blacklist first"
		else
			entry = {
				Id = id,
				Name = name,
				Enabled = true,
			}
			table.insert(self._entries, entry)
			self:_changed()
		end
		if callback then
			pcall(callback, entry ~= nil, entry or result)
		end
	end)
end

local BlacklistActions = {"Notify", "Popup", "Highlight"}
local DefaultBlacklistActions = {
	Notify = true,
	Popup = true,
	Highlight = true,
}
local OnJoinActions = {"None", "Leave", "Server Hop", "Uninject"}
local Blacklist = {
	_entries = {},
	_byId = {},
	_byName = {},
	_listeners = {},
	_loaded = false,
	Actions = BlacklistActions,
	OnJoinModes = OnJoinActions,
}
Volt.Blacklist = Blacklist

local function BlacklistPath()
	local parent = tostring(Volt.Folder):match("^(.*)/[^/]+$") or tostring(Volt.Folder)
	return parent .. "/blacklist.json"
end

function Blacklist:_reindex()
	self._byId, self._byName = {}, {}
	for _, entry in ipairs(self._entries) do
		self._byId[entry.Id] = entry
		self._byName[entry.Name:lower()] = entry
	end
end

function Blacklist:_fire()
	for _, callback in ipairs(self._listeners) do
		pcall(callback)
	end
end

function Blacklist:Load()
	self._loaded = true
	local data
	if HasFileSystem then
		local ok, result = pcall(function()
			local path = BlacklistPath()
			if isfile(path) then
				return HttpService:JSONDecode(readfile(path))
			end
		end)
		if ok then
			data = result
		end
	end
	if type(data) ~= "table" and Mem.blacklist then
		local ok, result = pcall(HttpService.JSONDecode, HttpService, Mem.blacklist)
		if ok then
			data = result
		end
	end
	self._entries = {}
	if type(data) == "table" then
		for _, entry in ipairs(type(data.entries) == "table" and data.entries or {}) do
			local id = tonumber(entry.Id)
			if id and type(entry.Name) == "string" then
				local acts = {}
				for _, action in ipairs(BlacklistActions) do
					local active = type(entry.Actions) == "table" and entry.Actions[action]
					if type(active) ~= "boolean" then
						active = DefaultBlacklistActions[action]
					end
					acts[action] = active
				end
				local onJoin = table.find(OnJoinActions, entry.OnJoin) and entry.OnJoin or nil
				if not onJoin and type(entry.Actions) == "table" then
					if entry.Actions.Uninject == true then
						onJoin = "Uninject"
					elseif entry.Actions.Leave == true then
						onJoin = "Leave"
					end
				end
				self._entries[#self._entries + 1] = {
					Id = id,
					Name = entry.Name,
					Enabled = entry.Enabled ~= false,
					Actions = acts,
					OnJoin = onJoin or "None",
				}
			end
		end
	end
	self:_reindex()
	self:_fire()
end

function Blacklist:Save()
	local ok, json = pcall(HttpService.JSONEncode, HttpService, {entries = self._entries})
	if not ok then
		return false
	end
	Mem.blacklist = json
	if HasFileSystem then
		EnsureFolders()
		return (pcall(writefile, BlacklistPath(), json))
	end
	return true
end

function Blacklist:_changed()
	self:_reindex()
	self:Save()
	self:_fire()
end

function Blacklist:_ensure()
	if not self._loaded then
		self:Load()
	end
end

function Blacklist:OnChanged(callback)
	table.insert(self._listeners, callback)
	return {
		Disconnect = function()
			local index = table.find(self._listeners, callback)
			if index then
				table.remove(self._listeners, index)
			end
		end,
	}
end

local function CopyEntry(entry)
	local acts = {}
	for key, value in pairs(entry.Actions) do
		acts[key] = value
	end
	return {
		Id = entry.Id,
		Name = entry.Name,
		Enabled = entry.Enabled,
		Actions = acts,
		OnJoin = entry.OnJoin,
	}
end

function Blacklist:List()
	self:_ensure()
	local out = {}
	for index, entry in ipairs(self._entries) do
		out[index] = CopyEntry(entry)
	end
	return out
end

function Blacklist:Get(who)
	self:_ensure()
	local kind = typeof(who)
	if kind == "Instance" and who:IsA("Player") then
		return self._byId[who.UserId]
	end
	if kind == "number" then
		return self._byId[who]
	end
	if kind == "string" then
		local userId = tonumber(who)
		if userId and who:match("^%s*%d+%s*$") then
			return self._byId[userId]
		end
		return self._byName[who:lower()]
	end
	if kind == "table" and who.Id then
		return self._byId[who.Id]
	end
end

function Blacklist:IsBlacklisted(who)
	local entry = self:Get(who)
	return entry ~= nil and entry.Enabled == true
end

function Blacklist:SetEnabled(who, state)
	local entry = self:Get(who)
	if not entry then
		return false
	end
	state = state and true or false
	if entry.Enabled ~= state then
		entry.Enabled = state
		self:_changed()
	end
	return true
end

function Blacklist:SetAction(who, action, state)
	local entry = self:Get(who)
	if not (entry and DefaultBlacklistActions[action] ~= nil) then
		return false
	end
	state = state and true or false
	if entry.Actions[action] ~= state then
		entry.Actions[action] = state
		self:_changed()
	end
	return true
end

function Blacklist:SetOnJoin(who, mode)
	local entry = self:Get(who)
	if not (entry and table.find(OnJoinActions, mode)) then
		return false
	end
	if entry.OnJoin ~= mode then
		entry.OnJoin = mode
		self:_changed()
	end
	return true
end

function Blacklist:Remove(who)
	local entry = self:Get(who)
	if not entry then
		return false
	end
	table.remove(self._entries, table.find(self._entries, entry))
	self:_changed()
	return true
end

Blacklist.Resolve = function(_, input)
	return Friends:Resolve(input)
end

function Blacklist:Add(input, callback)
	self:_ensure()
	Friends:_ensure()
	task.spawn(function()
		local id, name, err = Friends:Resolve(input)
		local result, entry
		if not id then
			result = err
		elseif id == LocalPlayer.UserId then
			result = "That's you"
		elseif self._byId[id] then
			result = name .. " is already blacklisted"
		elseif Friends._byId[id] then
			result = name .. " is in your Friends, remove them there first"
		else
			local acts = {}
			for key, value in pairs(DefaultBlacklistActions) do
				acts[key] = value
			end
			entry = {
				Id = id,
				Name = name,
				Enabled = true,
				Actions = acts,
				OnJoin = "None",
			}
			table.insert(self._entries, entry)
			self:_changed()
		end
		if callback then
			pcall(callback, entry ~= nil, entry or result)
		end
	end)
end

local MarkRoot
local Marks = {}

local function GetMarkRoot()
	if MarkRoot and MarkRoot.Parent then
		return MarkRoot
	end
	MarkRoot = New("Folder", {
		Name = "VoltMarks",
		Parent = Gui.Parent or GetGuiParent(),
	})
	return MarkRoot
end

local function ClearMarkVisuals(state)
	if state.hl then
		pcall(function()
			state.hl:Destroy()
		end)
		state.hl = nil
	end
	if state.bb then
		pcall(function()
			state.bb:Destroy()
		end)
		state.bb = nil
	end
end

local function ApplyMark(player)
	local state = Marks[player]
	if not state then
		return
	end
	ClearMarkVisuals(state)
	if Volt._unloaded then
		return
	end
	local top
	for _, object in pairs(state.list) do
		if not top or (object.Priority or 0) > (top.Priority or 0) then
			top = object
		end
	end
	local character = player.Character
	if not (top and character and character.Parent) then
		return
	end
	state.hl = New("Highlight", {
		Name = "VoltMark",
		Adornee = character,
		FillColor = top.Color,
		OutlineColor = top.OutlineColor or top.Color,
		FillTransparency = top.FillTransparency or 0.45,
		OutlineTransparency = 0,
		DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
		Parent = GetMarkRoot(),
	})
	local head = character:FindFirstChild("Head")
	if head and top.Label and top.Label ~= "" then
		local billboard = New("BillboardGui", {
			Name = "VoltMarkTag",
			Adornee = head,
			AlwaysOnTop = true,
			LightInfluence = 0,
			Size = UDim2.fromOffset(124, 20),
			StudsOffset = Vector3.new(0, 3.1, 0),
			Parent = GetMarkRoot(),
		})
		local background = New("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = top.TagColor or top.Color,
			BackgroundTransparency = 0.12,
			BorderSizePixel = 0,
			Parent = billboard,
		})
		Corner(background, 4)
		New("UIStroke", {
			Color = top.Color,
			Thickness = 1,
			Transparency = 0.2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = background,
		})
		local icon = GetIcon("notif_alert")
		local textX = 0
		if icon then
			New("ImageLabel", {
				BackgroundTransparency = 1,
				Image = icon,
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 7, 0.5, 0),
				Size = UDim2.fromOffset(12, 12),
				ImageColor3 = top.IconColor or Color3.fromRGB(255, 72, 84),
				Parent = background,
			})
			textX = 10
		end
		Label(background, top.Label, 10, top.TagText or Color3.new(1, 1, 1), Theme.FontBold, {
			Position = UDim2.fromOffset(textX, 0),
			Size = UDim2.new(1, -textX, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		state.bb = billboard
	end
end

function Volt:MarkPlayer(player, key, options)
	if not (typeof(player) == "Instance" and player:IsA("Player")) or self._unloaded then
		return
	end
	options = options or {}
	options.Color = options.Color or Color3.fromRGB(255, 64, 64)
	local state = Marks[player]
	if not state then
		state = {list = {}}
		Marks[player] = state
		state.conn = player.CharacterAdded:Connect(function()
			task.spawn(function()
				local character = player.Character
				if character then
					character:WaitForChild("Head", 5)
				end
				ApplyMark(player)
			end)
		end)
	end
	state.list[key] = options
	ApplyMark(player)
end

function Volt:UnmarkPlayer(player, key)
	local state = Marks[player]
	if not state then
		return
	end
	if key then
		state.list[key] = nil
	else
		state.list = {}
	end
	if next(state.list) == nil then
		ClearMarkVisuals(state)
		if state.conn then
			state.conn:Disconnect()
		end
		Marks[player] = nil
	else
		ApplyMark(player)
	end
end

function Volt:UnmarkAll(key)
	local players = {}
	for player in pairs(Marks) do
		players[#players + 1] = player
	end
	for _, player in ipairs(players) do
		self:UnmarkPlayer(player, key)
	end
end

Connect(Players.PlayerRemoving, function(player)
	Volt:UnmarkPlayer(player)
end)
Volt:OnUnload(function()
	for player, mark in pairs(Marks) do
		ClearMarkVisuals(mark)
		if mark.conn then
			mark.conn:Disconnect()
		end
		Marks[player] = nil
	end
	pcall(function()
		if MarkRoot then
			MarkRoot:Destroy()
		end
	end)
end)

local PopupHolder = New("Frame", {
	Name = "Popups",
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 14),
	Size = UDim2.new(0, 330, 1, -28),
	Parent = Hud,
})
New("UIListLayout", {
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 8),
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Parent = PopupHolder,
})
local popupCounter = 0

function Volt:ShowPlayerPopup(options)
	if self._unloaded then
		return
	end
	options = options or {}
	local player = options.Player
	local userId = options.UserId or (player and player.UserId)
	local name = options.Name or (player and player.Name) or "Unknown"
	local col = options.Color or Color3.fromRGB(255, 72, 84)
	local duration = options.Duration or 9
	local width, height = 330, 82
	popupCounter = popupCounter + 1

	local wrap = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(0, width, 0, 0),
		LayoutOrder = popupCounter,
		Parent = PopupHolder,
	})
	local card = New("CanvasGroup", {
		Size = UDim2.new(1, 0, 0, height),
		Position = UDim2.fromOffset(0, -30),
		GroupTransparency = 1,
		BackgroundColor3 = Color3.fromRGB(10, 10, 12),
		BorderSizePixel = 0,
		Parent = wrap,
	})
	Corner(card, 12)
	New("UIStroke", {
		Color = Color3.fromRGB(58, 58, 64),
		Transparency = 0.2,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = card,
	})
	local wash = New("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = col,
		BorderSizePixel = 0,
		Parent = card,
	})
	New("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.82),
			NumberSequenceKeypoint.new(0.55, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = wash,
	})

	local avatar = New("ImageLabel", {
		Position = UDim2.fromOffset(14, 13),
		Size = UDim2.fromOffset(56, 56),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		Image = "",
		Parent = card,
	})
	Corner(avatar, 28)
	New("UIStroke", {
		Color = col,
		Transparency = 0.15,
		Thickness = 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = avatar,
	})
	if userId then
		task.spawn(function()
			local ok, image = pcall(function()
				return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
			end)
			if ok and image and avatar.Parent then
				avatar.Image = image
			end
		end)
	end

	local textOffset = 84
	local icon = GetIcon("notif_alert")
	if icon then
		New("ImageLabel", {
			BackgroundTransparency = 1,
			Image = icon,
			Position = UDim2.fromOffset(textOffset, 13),
			Size = UDim2.fromOffset(12, 12),
			ImageColor3 = options.IconColor or col,
			Parent = card,
		})
		textOffset = textOffset + 17
	end
	Label(card, string.upper(options.Title or "PLAYER"), 10, options.TitleColor or col, Theme.FontBold, {
		Position = UDim2.fromOffset(textOffset, 12),
		Size = UDim2.new(1, -(textOffset + 12), 0, 14),
	})
	Label(card, name, 17, Theme.Text, Theme.FontBold, {
		Position = UDim2.fromOffset(84, 27),
		Size = UDim2.new(1, -96, 0, 22),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local reason = options.Reason or options.Detail
	if reason and reason ~= "" then
		Label(card, reason, 11, Theme.SubText, Theme.FontMed, {
			Position = UDim2.fromOffset(84, 50),
			Size = UDim2.new(1, -96, 0, 14),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
	end

	local prog = New("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = col,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Parent = card,
	})

	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		Tween(card, 0.3, {
			Position = UDim2.fromOffset(0, -30),
			GroupTransparency = 1,
		}, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		task.delay(0.15, function()
			Tween(wrap, 0.25, {Size = UDim2.new(0, width, 0, 0)}, Enum.EasingStyle.Quint)
		end)
		task.delay(0.55, function()
			wrap:Destroy()
		end)
	end

	Tween(wrap, 0.3, {Size = UDim2.new(0, width, 0, height)}, Enum.EasingStyle.Quint)
	Tween(card, 0.5, {
		Position = UDim2.fromOffset(0, 0),
		GroupTransparency = 0,
	}, Enum.EasingStyle.Quint)
	Tween(prog, duration, {Size = UDim2.new(0, 0, 0, 2)}, Enum.EasingStyle.Linear)
	task.delay(duration, close)
	return {Close = close}
end

function Volt:LeaveGame(reason)
	pcall(function()
		LocalPlayer:Kick(reason or "Left the server")
	end)
end

function Volt:ServerHop()
	local TeleportService = game:GetService("TeleportService")
	task.spawn(function()
		local placeId, jobId = game.PlaceId, game.JobId
		local best
		local ok, body = pcall(function()
			return game:HttpGet("https://games.roblox.com/v1/games/" .. placeId .. "/servers/Public?sortOrder=Asc&limit=100")
		end)
		if ok and type(body) == "string" then
			local ok2, data = pcall(HttpService.JSONDecode, HttpService, body)
			if ok2 and type(data) == "table" and type(data.data) == "table" then
				for _, saved in ipairs(data.data) do
					if saved.id ~= jobId and (saved.playing or 0) < (saved.maxPlayers or 0) - 1 then
						if not best or (saved.playing or 0) > (best.playing or 0) then
							best = saved
						end
					end
				end
			end
		end
		if best then
			if pcall(TeleportService.TeleportToPlaceInstance, TeleportService, placeId, best.id, LocalPlayer) then
				return
			end
		end
		pcall(TeleportService.Teleport, TeleportService, placeId, LocalPlayer)
	end)
end

function Volt:RunLeaveMode(mode, reason)
	if mode == "Leave" then
		self:LeaveGame(reason)
	elseif mode == "Server Hop" then
		self:ServerHop()
	elseif mode == "Uninject" then
		self:Uninject()
	end
end

function Volt:SetAccent(color)
	self.Accent = color
	ApplyAccent()
	Arraylist:Recolor()
end

function Volt:SetRainbow(enabled)
	self.Rainbow = enabled and true or false
	if self.Rainbow then
		self.Gradient = false
	end
	if not self.Rainbow and not self.Gradient and self._accentPicker then
		self:SetAccent(self._accentPicker.Value)
	end
end

function Volt:SetGradient(enabled)
	self.Gradient = enabled and true or false
	if not self.Gradient and not self.Rainbow and self._accentPicker then
		self:SetAccent(self._accentPicker.Value)
	end
end

do
	local acc = 0
	Connect(RunService.Heartbeat, function(deltaTime)
		if not Volt.Rainbow and not Volt.Gradient then
			return
		end
		acc = acc + deltaTime
		if acc < 0.03 then
			return
		end
		acc = 0
		if Volt.Rainbow then
			Volt:SetAccent(Color3.fromHSV((tick() * 0.03 * Volt.RainbowSpeed) % 1, 0.7, 1))
		elseif Volt._accentPicker and Volt.GradientColor then
			local blend = (math.sin(tick() * 0.35 * (Volt.GradientSpeed or 3)) + 1) / 2
			Volt:SetAccent(Volt._accentPicker.Value:Lerp(Volt.GradientColor, blend))
		end
	end)
end

local function AutoScale()
	local camera = workspace.CurrentCamera
	if not camera then
		return 1
	end
	local viewport = camera.ViewportSize
	return Clamp(math.min(viewport.X / 1000, viewport.Y / 560, 1), 0.5, 1)
end

function Volt:_effectiveScale()
	return self.UserScale * AutoScale()
end

function Volt:_applyScale()
	if not self._scaleObj then
		return
	end
	local scale = self:_effectiveScale()
	self._scaleObj.Scale = scale
	self._root.Size = UDim2.fromScale(1 / scale, 1 / scale)
end

function Volt:SetScale(scale)
	self.UserScale = scale
	if self.Window and self.Window.Relayout then
		self.Window:Relayout()
	else
		self:_applyScale()
	end
end

function Volt:Toggle(state)
	if state == nil then
		state = not self.Visible
	end
	state = state and true or false
	if state == self.Visible then
		return
	end
	self.Visible = state
	local window = self.Window
	if window and window._setOpen then
		window:_setOpen(state)
	end
	Tween(Blur, 0.3, {Size = (state and self.BlurEnabled) and 18 or 0})
end

local function MakeDraggable(handle, target, scaleObj, onBegin, onMove)
	local dragging, startInput, startPosition
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, startInput, startPosition = true, input.Position, target.Position
			if onBegin then
				onBegin()
			end
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	Connect(UserInputService.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = (input.Position - startInput) / math.max(scaleObj.Scale, 0.01)
			target.Position =
				UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
			if onMove then
				onMove()
			end
		end
	end)
end

local function StyledButton(parent, text, accent)
	local button = New("TextButton", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = accent and Volt.Accent or Theme.Element,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = text,
		TextColor3 = accent and Color3.new(1, 1, 1) or Theme.Text,
		Font = Theme.FontBold,
		TextSize = 12,
		Parent = parent,
	})
	Corner(button, 5)
	if accent then
		Bind(button, function(color)
			button.BackgroundColor3 = color
			button.TextColor3 = OnAccent(color)
		end)
	else
		button.MouseEnter:Connect(function()
			Tween(button, 0.1, {BackgroundColor3 = Theme.Hover})
		end)
		button.MouseLeave:Connect(function()
			Tween(button, 0.1, {BackgroundColor3 = Theme.Element})
		end)
	end
	return button
end

local function FormatDuration(seconds)
	seconds = math.max(0, math.floor(seconds))
	return string.format("%dh %02dm %02ds", math.floor(seconds / 3600), math.floor(seconds % 3600 / 60), seconds % 60)
end

local function FormatAge(days)
	days = math.floor(days or 0)
	local years = math.floor(days / 365)
	local remainingDays = days % 365
	if years > 0 then
		return string.format("%dy %dd  (%d days)", years, remainingDays, days)
	end
	return string.format("%d days", days)
end

local ShadowAsset
local function GetShadowAsset()
	if ShadowAsset ~= nil then
		return ShadowAsset or nil
	end
	ShadowAsset = ResolveAsset(tostring(Volt.AssetFolder) .. "/blur.png") or false
	return ShadowAsset or nil
end

local function AddShadow(target, parent, strength, layer)
	local asset = GetShadowAsset()
	if not (asset and target and parent) then
		return nil
	end
	local base = strength or 0.25
	local shadow = New("ImageLabel", {
		Name = "Shadow",
		BackgroundTransparency = 1,
		Image = asset,
		ImageColor3 = Color3.new(0, 0, 0),
		ImageTransparency = base,
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(52, 31, 261, 502),
		Active = false,
		ZIndex = 0,
		Parent = parent,
	})
	local function sync()
		if not (target.Parent and shadow.Parent) then
			return
		end
		local scale = math.max((Volt._scaleObj and Volt._scaleObj.Scale) or 1, 0.01)
		local targetPos, targetSize, parentPos = target.AbsolutePosition, target.AbsoluteSize, parent.AbsolutePosition
		shadow.Position = UDim2.fromOffset((targetPos.X - parentPos.X) / scale - 48, (targetPos.Y - parentPos.Y) / scale - 31)
		shadow.Size = UDim2.fromOffset(targetSize.X / scale + 89, targetSize.Y / scale + 52)
		shadow.Visible = target.Visible
		shadow.ZIndex = layer or math.max(0, target.ZIndex - 1)
		local fade = target:IsA("CanvasGroup") and target.GroupTransparency or 0
		shadow.ImageTransparency = base + (1 - base) * fade
	end
	for _, property in ipairs({"AbsolutePosition", "AbsoluteSize", "Visible", "ZIndex"}) do
		target:GetPropertyChangedSignal(property):Connect(sync)
	end
	if target:IsA("CanvasGroup") then
		target:GetPropertyChangedSignal("GroupTransparency"):Connect(sync)
	end
	target.Destroying:Connect(function()
		shadow:Destroy()
	end)
	sync()
	task.defer(sync)
	return shadow
end

local Streamer = {
	Enabled = false,
	HideIngame = true,
	NameMode = "Random",
	CustomDisplay = "",
	CustomUser = "",
	Real = {
		Name = LocalPlayer.Name,
		Display = LocalPlayer.DisplayName,
		Id = LocalPlayer.UserId,
	},
	_listeners = {},
	_hooked = setmetatable({}, {__mode = "k"}),
	_replaced = {},
	_conns = {},
	_hiding = false,
	_token = 0,
}
Volt.Streamer = Streamer

local function RandomLetters(length)
	local letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
	local out = {}
	for index = 1, length do
		local pick = math.random(1, #letters)
		out[index] = letters:sub(pick, pick)
	end
	return table.concat(out)
end

local function Trim(text)
	return (tostring(text or ""):match("^%s*(.-)%s*$"))
end

local function EscapePattern(text)
	return (text:gsub("%p", "%%%0"))
end

function Streamer:Listen(callback)
	table.insert(self._listeners, callback)
end

function Streamer:_notify()
	for _, callback in ipairs(self._listeners) do
		pcall(callback)
	end
end

function Streamer:Reroll()
	self._display = "VOLT-" .. RandomLetters(math.random(6, 8))
	self._user = "VOLT-" .. RandomLetters(math.random(6, 8))
	if self.Enabled then
		self:_syncHiding(true)
	end
	self:_notify()
end

function Streamer:DisplayName()
	if not self._display then
		self:Reroll()
	end
	if self.NameMode == "Custom" then
		local custom = Trim(self.CustomDisplay)
		if custom ~= "" then
			return custom
		end
		local user = Trim(self.CustomUser)
		if user ~= "" then
			return user
		end
	end
	return self._display
end

function Streamer:UserName()
	if not self._user then
		self:Reroll()
	end
	if self.NameMode == "Custom" then
		local custom = Trim(self.CustomUser)
		if custom ~= "" then
			return custom
		end
		local display = Trim(self.CustomDisplay)
		if display ~= "" then
			return display
		end
	end
	return self._user
end

function Streamer:_buildReplacements()
	local list = {}
	local function add(real, fake)
		if real and real ~= "" then
			list[#list + 1] = {real, (tostring(fake):gsub("%%", "%%%%"))}
		end
	end
	add(self.Real.Display, self:DisplayName())
	add(self.Real.Name, self:UserName())
	add(tostring(self.Real.Id), "1")
	table.sort(list, function(a, b)
		return #a[1] > #b[1]
	end)
	self._repl = list
end

function Streamer:_process(text)
	for _, pair in ipairs(self._repl) do
		if text:find(pair[1], 1, true) then
			text = text:gsub(EscapePattern(pair[1]), pair[2])
		end
	end
	return text
end

function Streamer:_hook(inst)
	if self._hooked[inst] then
		return
	end
	if not (inst:IsA("TextLabel") or inst:IsA("TextButton")) then
		return
	end
	if inst:IsDescendantOf(Gui) then
		return
	end
	self._hooked[inst] = true
	local function update()
		local current = inst.Text
		local replaced = self:_process(current)
		if replaced ~= current then
			self._replaced[inst] = {real = current, fake = replaced}
			inst.Text = replaced
		end
	end
	update()
	table.insert(self._conns, inst:GetPropertyChangedSignal("Text"):Connect(update))
end

function Streamer:_hookHumanoid(char)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	if self._humOriginal == nil then
		self._humOriginal = hum.DisplayName
	end
	self._humanoid = hum
	pcall(function()
		hum.DisplayName = self:DisplayName()
	end)
end

function Streamer:_startHiding()
	if self._hiding then
		return
	end
	self._hiding = true
	self._hideToken = (self._hideToken or 0) + 1
	local token = self._hideToken
	self:_buildReplacements()
	local roots = {}
	local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui then
		roots[#roots + 1] = playerGui
	end
	roots[#roots + 1] = CoreGui
	roots[#roots + 1] = workspace
	for _, root in ipairs(roots) do
		table.insert(self._conns, root.DescendantAdded:Connect(function(inst)
			task.defer(function()
				if self._hiding and token == self._hideToken then
					self:_hook(inst)
				end
			end)
		end))
	end
	task.spawn(function()
		local count = 0
		for _, root in ipairs(roots) do
			local ok, descendants = pcall(function()
				return root:GetDescendants()
			end)
			if ok then
				for _, inst in ipairs(descendants) do
					if not self._hiding or token ~= self._hideToken then
						return
					end
					self:_hook(inst)
					count = count + 1
					if count % 400 == 0 then
						task.wait()
					end
				end
			end
		end
	end)
	table.insert(self._conns, LocalPlayer.CharacterAdded:Connect(function(char)
		task.wait(0.5)
		if self._hiding then
			self:_hookHumanoid(char)
		end
	end))
	self:_hookHumanoid(LocalPlayer.Character)
end

function Streamer:_stopHiding()
	if not self._hiding then
		return
	end
	self._hiding = false
	self._hideToken = (self._hideToken or 0) + 1
	for _, connection in ipairs(self._conns) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	self._conns = {}
	for inst, info in pairs(self._replaced) do
		pcall(function()
			if inst.Parent and inst.Text == info.fake then
				inst.Text = info.real
			end
		end)
	end
	self._replaced = {}
	self._hooked = setmetatable({}, {__mode = "k"})
	if self._humanoid and self._humOriginal ~= nil then
		pcall(function()
			self._humanoid.DisplayName = self._humOriginal
		end)
	end
	self._humanoid = nil
	self._humOriginal = nil
end

function Streamer:_syncHiding(force)
	local want = self.Enabled and self.HideIngame
	if self._hiding and (force or not want) then
		self:_stopHiding()
	end
	if want and not self._hiding then
		self:_startHiding()
	end
end

function Streamer:SetEnabled(enabled)
	enabled = enabled and true or false
	if enabled == self.Enabled then
		return
	end
	if enabled then
		self:Reroll()
	end
	self.Enabled = enabled
	self:_syncHiding(true)
	self:_notify()
end

function Volt:CreateWindow(options)
	assert(not self.Window, "A window already exists")
	options = options or {}
	self.Name = options.Name or self.Name
	self.Folder = options.Folder or self.Folder
	if options.IconFolder then
		self.IconFolder = options.IconFolder
	end
	if options.AssetFolder then
		self.AssetFolder = options.AssetFolder
	elseif options.IconFolder then
		self.AssetFolder = (options.IconFolder:gsub("/icons/?$", ""))
	end
	if options.MenuKey then
		self.MenuKey = options.MenuKey
	end
	if options.LogoFile then
		self.LogoFile = options.LogoFile
		LogoAsset = nil
	end
	Arraylist:Refresh()

	local Window = {
		Tabs = {},
		Panels = {},
	}
	self.Window = Window
	local sessionStart = os.time()
	local hubOpen, hubPage = false, nil
	local PanelWidth, HeaderHeight, Gap, TopOffset = 190, 32, 12, 104
	local layerCounter = 10

	local Dim = New("Frame", {
		Name = "Dim",
		ZIndex = 0,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		Parent = Gui,
	})
	Dim.Active = true
	local Blocker = New("TextButton", {
		Name = "InputBlocker",
		ZIndex = 0,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Active = true,
		Modal = true,
		Visible = false,
		Parent = Gui,
	})
	local ContextActionService = game:GetService("ContextActionService")
	local function SinkGameInput(enabled)
		pcall(function()
			ContextActionService:UnbindAction("VoltMenuBlock")
		end)
		Blocker.Visible = enabled and true or false
		if enabled then
			pcall(function()
				ContextActionService:BindActionAtPriority(
					"VoltMenuBlock",
					function()
						return Enum.ContextActionResult.Sink
					end,
					false,
					Enum.ContextActionPriority.High.Value,
					Enum.UserInputType.MouseButton1,
					Enum.UserInputType.MouseButton2,
					Enum.UserInputType.MouseWheel
				)
			end)
		end
	end
	Volt._sinkInput = function()
		SinkGameInput(Volt.Visible and Volt.BlockInput)
	end
	table.insert(Volt._unloadHooks, function()
		pcall(function()
			ContextActionService:UnbindAction("VoltMenuBlock")
		end)
	end)
	local Root = New("Frame", {
		Name = "ClickGui",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = Gui,
	})
	local ScaleObj = New("UIScale", {
		Scale = self:_effectiveScale(),
		Parent = Root,
	})
	self._root, self._dim, self._scaleObj = Root, Dim, ScaleObj
	self._dimT = 0.55
	Connect(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
		Window:Relayout()
	end)
	if workspace.CurrentCamera then
		Connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function()
			Window:Relayout()
		end)
	end

	local SnowLayer = New("Frame", {
		Name = "Snow",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = Root,
	})
	local flakes = {}
	local function BuildFlakes(count)
		for index = #flakes, count + 1, -1 do
			flakes[index].f:Destroy()
			flakes[index] = nil
		end
		for index = #flakes + 1, count do
			local size = math.random(2, 5)
			local flake = New("Frame", {
				Size = UDim2.fromOffset(size, size),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = math.random(10, 60) / 100,
				BorderSizePixel = 0,
				Parent = SnowLayer,
			})
			Corner(flake, size)
			flakes[index] = {
				f = flake,
				x = math.random(),
				y = math.random(),
				s = 0.05 + size * 0.012 + math.random() * 0.03,
				d = math.random(6, 22) / 1000,
				p = math.random() * 6.28,
			}
		end
	end
	Connect(RunService.Heartbeat, function(deltaTime)
		if not Volt._snow or not Root.Visible then
			return
		end
		local now = tick()
		for _, flake in ipairs(flakes) do
			flake.y = flake.y + flake.s * deltaTime
			if flake.y > 1.02 then
				flake.y = -0.02
				flake.x = math.random()
			end
			flake.f.Position = UDim2.fromScale(flake.x + math.sin(now * 0.8 + flake.p) * flake.d, flake.y)
		end
	end)
	function Volt:SetSnow(enabled)
		self._snow = enabled and true or false
		SnowLayer.Visible = self._snow
		if self._snow and #flakes == 0 then
			BuildFlakes(self.SnowAmount)
		end
	end
	function Volt:SetSnowAmount(count)
		self.SnowAmount = count
		if #flakes > 0 then
			BuildFlakes(count)
		end
	end

	local Bar = New("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, -50),
		Size = UDim2.fromOffset(560, 40),
		BackgroundColor3 = Theme.Window,
		BorderSizePixel = 0,
		ZIndex = 50000,
		Parent = Root,
	})
	Corner(Bar, 8)
	AccentStroke(Bar, 0.5)
	AddShadow(Bar, Root, 0.2)
	local BarLine = New("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 2),
		BorderSizePixel = 0,
		Parent = Bar,
	})
	BindProp(BarLine, "BackgroundColor3")
	local logo = MakeLogo(Bar, 18, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 14, 0.5, 0),
	})
	if not logo then
		logo = Label(Bar, self.Name, 18, Volt.Accent, Theme.FontBold, {
			Position = UDim2.fromOffset(14, 0),
			Size = UDim2.fromOffset(100, 38),
		})
		BindProp(logo, "TextColor3")
	end

	local SearchBox = New("TextBox", {
		Position = UDim2.fromOffset(104, 7),
		Size = UDim2.fromOffset(220, 26),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		Text = "",
		PlaceholderText = "Search modules & settings...",
		PlaceholderColor3 = Theme.SubText,
		TextColor3 = Theme.Text,
		Font = Theme.FontMed,
		TextSize = 12,
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = Bar,
	})
	Corner(SearchBox, 5)
	Padding(SearchBox, 28, 0, 8, 0)
	local sIcon = MakeIcon(SearchBox, "search", 13, "?", Theme.SubText)
	sIcon.Position = UDim2.fromOffset(-20, 6)

	local function BarButton(iconName, fallback, offsetX)
		local button = New("TextButton", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, offsetX, 0, 6),
			Size = UDim2.fromOffset(28, 28),
			BackgroundColor3 = Theme.Element,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			Parent = Bar,
		})
		Corner(button, 6)
		local icon = MakeIcon(button, iconName, 16, fallback, Theme.SubText)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		button.MouseEnter:Connect(function()
			Tween(button, 0.1, {BackgroundColor3 = Theme.Hover})
		end)
		button.MouseLeave:Connect(function()
			Tween(button, 0.1, {BackgroundColor3 = Theme.Element})
		end)
		return button, icon
	end
	local settingsButton, settingsIcon = BarButton("settings", "S", -8)
	local profileButton, profileIcon = BarButton("account", "P", -42)
	Volt:AttachTooltip(settingsButton, "Settings")
	Volt:AttachTooltip(profileButton, "Profile")

	local Chip = New("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -78, 0, 7),
		Size = UDim2.fromOffset(140, 26),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		Parent = Bar,
	})
	Corner(Chip, 5)
	local ChipPrev = New("TextButton", {
		Size = UDim2.fromOffset(24, 26),
		BackgroundTransparency = 1,
		Text = "<",
		TextColor3 = Theme.SubText,
		Font = Theme.FontBold,
		TextSize = 14,
		Parent = Chip,
	})
	local ChipNext = New("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(24, 26),
		BackgroundTransparency = 1,
		Text = ">",
		TextColor3 = Theme.SubText,
		Font = Theme.FontBold,
		TextSize = 14,
		Parent = Chip,
	})
	local ChipName = Label(Chip, "", 12, Theme.Text, Theme.FontBold, {
		Position = UDim2.fromOffset(24, 0),
		Size = UDim2.new(1, -48, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	ChipPrev.MouseButton1Click:Connect(function()
		Volt:CycleProfile(-1)
	end)
	ChipNext.MouseButton1Click:Connect(function()
		Volt:CycleProfile(1)
	end)

	Volt._onSwitch = function(name, direction)
		ChipName.Position = UDim2.fromOffset(24 + direction * 22, 0)
		ChipName.TextTransparency = 1
		Tween(ChipName, 0.4, {
			Position = UDim2.fromOffset(24, 0),
			TextTransparency = 0,
		}, Enum.EasingStyle.Quint)
		Chip.BackgroundColor3 = Volt.Accent
		Tween(Chip, 0.55, {BackgroundColor3 = Theme.Element})
		if Volt.Visible and not hubOpen then
			for index, panel in ipairs(Window.Panels) do
				task.delay((index - 1) * 0.045, function()
					if not panel.Panel.Parent or hubOpen then
						return
					end
					Tween(panel.Panel, 0.14, {GroupTransparency = 0.6}, Enum.EasingStyle.Quad)
					task.wait(0.14)
					Tween(panel.Panel, 0.4, {GroupTransparency = 0}, Enum.EasingStyle.Quint)
				end)
			end
		end
	end

	local stripButtons = {}
	local function RefreshBar()
		SetIconColor(settingsIcon, (hubOpen and hubPage == "Settings") and Volt.Accent or Theme.SubText)
		SetIconColor(profileIcon, (hubOpen and hubPage == "Account") and Volt.Accent or Theme.SubText)
		for name, entry in pairs(stripButtons) do
			local active = hubOpen and hubPage == name
			entry.active = active
			SetIconColor(entry.icon, active and Volt.Accent or Theme.SubText)
			entry.label.TextColor3 = active and Volt.Accent or Theme.SubText
			Tween(entry.button, 0.12, {BackgroundColor3 = active and Theme.Hover or Theme.Element})
			if entry.refreshLabel then
				entry.refreshLabel()
			end
		end
	end
	Bind(Bar, RefreshBar)

	local Results = New("Frame", {
		Name = "SearchResults",
		Position = UDim2.fromOffset(104, 36),
		Size = UDim2.fromOffset(270, 0),
		BackgroundColor3 = Theme.Window,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Visible = false,
		ZIndex = 5,
		Parent = Bar,
	})
	Corner(Results, 7)
	AccentStroke(Results, 0.45)
	local ResultWidth = 270
	local rows, firstMatch = {}, nil
	local function ShowRows(found)
		for _, row in ipairs(rows) do
			row:Destroy()
		end
		rows = {}
		firstMatch = found[1]
		local count = math.min(#found, 8)
		if count == 0 then
			local what = Volt.SearchMode == "Modules" and "modules" or (Volt.SearchMode == "Settings" and "settings" or "modules or settings")
			rows[1] = Label(Results, "No " .. what .. " found", 12, Theme.SubText, Theme.Font, {
				Position = UDim2.fromOffset(10, 4),
				Size = UDim2.new(1, -20, 0, 24),
			})
		end
		for index = 1, count do
			local match = found[index]
			local module = match.m
			local button = New("TextButton", {
				Position = UDim2.fromOffset(4, 4 + (index - 1) * 28),
				Size = UDim2.new(1, -8, 0, 26),
				BackgroundColor3 = Theme.Hover,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Text = "",
				Parent = Results,
			})
			Corner(button, 5)
			if match.opt then
				local dia = New("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(0, 11, 0.5, 0),
					Size = UDim2.fromOffset(5, 5),
					Rotation = 45,
					BackgroundColor3 = Volt.Accent,
					BorderSizePixel = 0,
					Parent = button,
				})
				BindProp(dia, "BackgroundColor3")
			else
				local dot = New("Frame", {
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, 8, 0.5, 0),
					Size = UDim2.fromOffset(6, 6),
					BackgroundColor3 = module.Enabled and Theme.Success or Theme.Track,
					BorderSizePixel = 0,
					Parent = button,
				})
				Corner(dot, 3)
			end
			Label(button, match.opt and match.opt.Name or module.Name, 12, Theme.Text, Theme.FontMed, {
				Position = UDim2.fromOffset(22, 0),
				Size = UDim2.new(1, -108, 1, 0),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			Label(button, match.opt and module.Name or (module.Tab and module.Tab.Name or ""), 11, Theme.SubText, Theme.Font, {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -8, 0, 0),
				Size = UDim2.fromOffset(84, 26),
				TextXAlignment = Enum.TextXAlignment.Right,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			button.MouseEnter:Connect(function()
				Tween(button, 0.1, {BackgroundTransparency = 0.3})
			end)
			button.MouseLeave:Connect(function()
				Tween(button, 0.1, {BackgroundTransparency = 1})
			end)
			local function openMatch()
				local selectedModule, selectedOption = module, match.opt
				Window:Teleport(selectedModule, selectedOption)
				task.defer(function()
					SearchBox.Text = ""
					SearchBox:ReleaseFocus()
				end)
			end
			button.MouseButton1Click:Connect(openMatch)
			rows[#rows + 1] = button
		end
		if not Results.Visible then
			Results.Size = UDim2.fromOffset(ResultWidth, 0)
			Results.Visible = true
		end
		Tween(Results, 0.2, {Size = UDim2.fromOffset(ResultWidth, math.max(count, 1) * 28 + 8)}, Enum.EasingStyle.Quint)
	end

	local function scoreOf(name, description, query)
		local matchIndex = name and name:lower():find(query, 1, true)
		if matchIndex then
			return matchIndex == 1 and 0 or 1
		end
		if description and description:lower():find(query, 1, true) then
			return 2
		end
		return nil
	end
	local function ApplySearch()
		local query = (SearchBox.Text:lower():match("^%s*(.-)%s*$")) or ""
		if query == "" then
			Results.Visible = false
			firstMatch = nil
			return
		end
		local mode = Volt.SearchMode
		local found = {}
		for _, module in ipairs(Volt.ModuleList) do
			if mode ~= "Settings" then
				local score = scoreOf(module.Name, module.Description, query)
				if score then
					found[#found + 1] = {
						m = module,
						score = score,
						kind = 0,
						sort = module.Name:lower(),
					}
				end
			end
			if mode ~= "Modules" then
				for _, option in ipairs(module.OptionList) do
					local frame = option.Frame
					if
						option.Name
						and option.Type ~= "Header"
						and option.Type ~= "Label"
						and option.Type ~= "Keybind"
						and frame
						and frame.Parent
						and frame.Visible
					then
						local score = scoreOf(option.Name, option.Description, query)
						if score then
							found[#found + 1] = {
								m = module,
								opt = option,
								score = score,
								kind = 1,
								sort = option.Name:lower() .. module.Name:lower(),
							}
						end
					end
				end
			end
		end
		table.sort(found, function(first, second)
			if first.score ~= second.score then
				return first.score < second.score
			end
			if first.kind ~= second.kind then
				return first.kind < second.kind
			end
			return first.sort < second.sort
		end)
		ShowRows(found)
	end
	function Volt._applySearchMode()
		local mode = Volt.SearchMode
		SearchBox.PlaceholderText = mode == "Modules" and "Search modules..."
			or (mode == "Settings" and "Search settings..." or "Search modules & settings...")
		if SearchBox.Text ~= "" then
			ApplySearch()
		end
	end
	Volt._applySearchMode()
	SearchBox:GetPropertyChangedSignal("Text"):Connect(ApplySearch)
	SearchBox.Focused:Connect(ApplySearch)
	SearchBox.FocusLost:Connect(function(enter)
		if enter and firstMatch then
			local match = firstMatch
			Window:Teleport(match.m, match.opt)
			task.defer(function()
				SearchBox.Text = ""
				SearchBox:ReleaseFocus()
			end)
		end
		task.delay(0.25, function()
			if not SearchBox:IsFocused() then
				Results.Visible = false
			end
		end)
	end)

	local function Highlight(module)
		local head = module._head
		if not (head and head.Parent) then
			return
		end
		local flash = New("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Volt.Accent,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 20,
			Parent = head,
		})
		local shine = New("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			ZIndex = 21,
			Parent = head,
		})
		local keypoint = NumberSequenceKeypoint.new
		local gradient = New("UIGradient", {
			Rotation = 20,
			Offset = Vector2.new(-1, 0),
			Parent = shine,
			Transparency = NumberSequence.new({
				keypoint(0, 1),
				keypoint(0.35, 1),
				keypoint(0.5, 0.3),
				keypoint(0.65, 1),
				keypoint(1, 1),
			}),
		})
		local ring = New("UIStroke", {
			Color = Volt.Accent,
			Thickness = 2,
			Transparency = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = head,
		})
		task.spawn(function()
			for _ = 1, 2 do
				gradient.Offset = Vector2.new(-1, 0)
				flash.BackgroundTransparency = 0.45
				ring.Transparency = 0
				Tween(flash, 0.55, {BackgroundTransparency = 1})
				Tween(ring, 0.55, {Transparency = 1})
				Tween(gradient, 0.55, {Offset = Vector2.new(1, 0)})
				task.wait(0.55)
			end
			flash:Destroy()
			shine:Destroy()
			ring:Destroy()
		end)
	end

	local function FlashOption(frame)
		if not (frame and frame.Parent and frame:IsA("GuiObject")) then
			return
		end
		local originalTransparency, originalColor = frame.BackgroundTransparency, frame.BackgroundColor3
		frame.BackgroundColor3 = Volt.Accent
		frame.BackgroundTransparency = 0.6
		Tween(frame, 0.9, {BackgroundTransparency = originalTransparency}, Enum.EasingStyle.Quint)
		task.delay(1, function()
			if frame.Parent then
				frame.BackgroundColor3 = originalColor
			end
		end)
	end

	function Window:Teleport(module, option)
		if not (module and module.Card and module.Card.Parent) then
			return
		end
		local tab = module.Tab
		if tab and tab.Panel then
			if hubOpen then
				Window:CloseHub()
			end
			if tab.SetCollapsed then
				tab.SetCollapsed(false)
			end
			layerCounter = layerCounter + 1
			tab.Panel.ZIndex = layerCounter
		else
			local page = (tab and tab.Name) or "Settings"
			if not (hubOpen and hubPage == page) then
				Window:OpenHub(page)
			end
		end

		task.spawn(function()
			if tab and tab.Panel then
				local started = os.clock()
				while tab.Panel.Parent and (not tab.Panel.Visible or tab.Panel.GroupTransparency > 0.05) and os.clock() - started < 1.5 do
					task.wait()
				end
		end
		if not (module.Card and module.Card.Parent) then
			return
		end
		module:SetExpanded(false, true)
		local body = tab and tab.Body

			if body then
				local previousCardHeight, previousCanvasHeight
				local stableFrames, elapsed = 0, 0
				while elapsed < 2 and stableFrames < 5 do
					task.wait()
					elapsed = elapsed + 1 / 60
					if not (module.Card and module.Card.Parent and body.Parent) then
						return
					end
					local cardHeightNow = module.Card.AbsoluteSize.Y
					local canvasHeightNow = body.AbsoluteCanvasSize.Y
					local windowHeightNow = body.AbsoluteWindowSize.Y
					if cardHeightNow > 0 and windowHeightNow > 0
						and previousCardHeight
						and math.abs(cardHeightNow - previousCardHeight) < 1
						and math.abs(canvasHeightNow - previousCanvasHeight) < 1 then
						stableFrames = stableFrames + 1
					else
						stableFrames = 0
					end
					previousCardHeight, previousCanvasHeight = cardHeightNow, canvasHeightNow
				end

				local function scrollTo(guiObject, center)
					if not (guiObject and guiObject.Parent and body.Parent) then
						return
					end
					local scale = math.max(ScaleObj.Scale, 0.01)
					local top = (guiObject.AbsolutePosition.Y - body.AbsolutePosition.Y) / scale + body.CanvasPosition.Y
					local objectHeight = guiObject.AbsoluteSize.Y / scale
					local viewHeight = body.AbsoluteWindowSize.Y / scale
					local targetY = center and (top - (viewHeight - objectHeight) / 2) or (top - 60)
					local maxY = math.max(0, (body.AbsoluteCanvasSize.Y - body.AbsoluteWindowSize.Y) / scale)
					body.CanvasPosition = Vector2.new(0, Clamp(targetY, 0, maxY))
				end

				scrollTo(module.Card, module.Card.AbsoluteSize.Y <= body.AbsoluteWindowSize.Y / math.max(ScaleObj.Scale, 0.01))
				task.wait(0.3)
				if module.Card and module.Card.Parent then
					scrollTo(module.Card, module.Card.AbsoluteSize.Y <= body.AbsoluteWindowSize.Y / math.max(ScaleObj.Scale, 0.01))
				end
			end

			Highlight(module)
		end)
	end

	local animToken = 0
	local function PanelsAnimate(show)
		animToken = animToken + 1
		local token = animToken
		for index, panel in ipairs(Window.Panels) do
			local panelFrame, home = panel.Panel, panel.Home
			if show then
				panelFrame.Visible = true
				panelFrame.GroupTransparency = 1
				panelFrame.Position = UDim2.new(home.X.Scale, home.X.Offset, home.Y.Scale, home.Y.Offset - 24)
				task.delay((index - 1) * 0.05, function()
					if token ~= animToken then
						return
					end
					Tween(panelFrame, 0.35, {
						GroupTransparency = 0,
						Position = panel.Home,
					}, Enum.EasingStyle.Quint)
				end)
			else
				Tween(panelFrame, 0.2, {
					GroupTransparency = 1,
					Position = UDim2.new(home.X.Scale, home.X.Offset, home.Y.Scale, home.Y.Offset - 14),
				}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end
		end
		if not show then
			task.delay(0.22, function()
				if token ~= animToken then
					return
				end
				for _, panel in ipairs(Window.Panels) do
					panel.Panel.Visible = false
				end
			end)
		end
	end

	function Window:Relayout()
		Volt:_applyScale()
		local eff = Volt:_effectiveScale()
		local camera = workspace.CurrentCamera
		local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
		local width, height = viewport.X / eff, viewport.Y / eff
		local ordered = {}
		for _, panel in ipairs(Window.Panels) do
			if not panel.IsFavorites then
				ordered[#ordered + 1] = panel
			end
		end
		for _, panel in ipairs(Window.Panels) do
			if panel.IsFavorites then
				ordered[#ordered + 1] = panel
			end
		end
		local count = #ordered
		local perRow = math.max(1, math.floor((width - Gap) / (PanelWidth + Gap)))
		local cols = math.min(math.max(count, 1), perRow)
		local rows = math.max(1, math.ceil(count / perRow))
		Volt._maxH = math.max(110, math.floor((height - TopOffset - 14) / rows - HeaderHeight - Gap))
		local startX = math.floor((width - (cols * (PanelWidth + Gap) - Gap)) / 2)
		for index, panel in ipairs(ordered) do
			if not panel.Moved then
				local column, row = (index - 1) % perRow, math.floor((index - 1) / perRow)
				panel.Home = UDim2.fromOffset(startX + column * (PanelWidth + Gap), TopOffset + row * (HeaderHeight + Volt._maxH + Gap))
				if not Window._animating then
					panel.Panel.Position = panel.Home
				end
			end
			panel.Fit()
		end
	end

	local function NewPanel(name, icon)
		local tab = setmetatable({
			Name = name,
			Icon = icon,
			Modules = {},
		}, Tab)
		local shown = Volt.Visible and not hubOpen
		local panel = New("CanvasGroup", {
			Name = name,
			Size = UDim2.fromOffset(PanelWidth, HeaderHeight),
			Position = UDim2.fromOffset(12, TopOffset),
			BackgroundColor3 = Theme.Card,
			BorderSizePixel = 0,
			GroupTransparency = shown and 0 or 1,
			Visible = shown,
			Parent = Root,
		})
		Corner(panel, 8)
		AccentStroke(panel, 0.55)
		AddShadow(panel, Root, 0.3)
		local head = New("TextButton", {
			Size = UDim2.new(1, 0, 0, HeaderHeight),
			BackgroundColor3 = Theme.Sidebar,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			Parent = panel,
		})
		local line = New("Frame", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = Theme.Stroke,
			BorderSizePixel = 0,
			Parent = head,
		})
		local iconImage = MakeIcon(head, icon, 16, name)
		iconImage.Position = UDim2.fromOffset(10, 8)
		Label(head, name, 14, Theme.Text, Theme.FontBold, {
			Position = UDim2.fromOffset(34, 0),
			Size = UDim2.new(1, -66, 1, 0),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local arrow = New("TextButton", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromOffset(28, HeaderHeight),
			BackgroundTransparency = 1,
			Text = "v",
			TextColor3 = Theme.SubText,
			Font = Theme.FontBold,
			TextSize = 12,
			AutoButtonColor = false,
			Parent = head,
		})
		local body = New("ScrollingFrame", {
			Position = UDim2.fromOffset(0, HeaderHeight),
			Size = UDim2.new(1, 0, 0, 0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 4,
			ScrollBarImageColor3 = Theme.Track,
			ScrollBarImageTransparency = 0,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ElasticBehavior = Enum.ElasticBehavior.Never,
			ScrollingEnabled = true,
			Active = true,
			CanvasSize = UDim2.new(),
			Parent = panel,
		})
		local layout = List(body, 0)
		local collapsed = false
		local function Fit(animate)
			local contentSize = layout.AbsoluteContentSize
			local contentHeight = contentSize and contentSize.Y or 0
			local height = math.min(contentHeight, Volt._maxH or 400)
			body.CanvasSize = UDim2.fromOffset(0, contentHeight)
			body.Size = UDim2.new(1, 0, 0, height)
			local target = UDim2.fromOffset(PanelWidth, collapsed and HeaderHeight or HeaderHeight + height)
			if animate then
				Tween(panel, 0.28, {Size = target}, Enum.EasingStyle.Quint)
			else
				panel.Size = target
			end
		end
		layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			Fit(false)
		end)
		local function SetCollapsed(isCollapsed)
			collapsed = isCollapsed
			Tween(arrow, 0.2, {Rotation = isCollapsed and -90 or 0})
			Fit(true)
		end
		arrow.MouseButton1Click:Connect(function()
			SetCollapsed(not collapsed)
		end)
		head.MouseButton2Click:Connect(function()
			SetCollapsed(not collapsed)
		end)
		MakeDraggable(head, panel, ScaleObj, function()
			layerCounter = layerCounter + 1
			panel.ZIndex = layerCounter
		end, function()
			tab.Moved = true
			tab.Home = panel.Position
		end)
		tab.Panel, tab.Body, tab.Fit, tab.SetCollapsed = panel, body, Fit, SetCollapsed
		tab.Home = panel.Position
		table.insert(Window.Panels, tab)
		table.insert(Window.Tabs, tab)
		Volt.Tabs[name] = tab
		TabGui._dirty = true
		Fit(false)
		Window:Relayout()
		return tab
	end

	do
		local favTab = NewPanel("Favorites", "star")
		favTab.IsFavorites = true
		favTab._rows = {}
		Volt._favTab = favTab
		local DimText = Color3.fromRGB(170, 170, 170)

		local function paintRow(module)
			local row = favTab._rows[module]
			if not (row and row.row.Parent) then
				return
			end
			local enabled = module.Enabled
			row.row.BackgroundColor3 = Volt.Accent
			row.row.BackgroundTransparency = enabled and 0 or 1
			row.label.TextColor3 = enabled and OnAccent() or DimText
			row.star.Color(enabled and OnAccent() or Volt.Accent)
		end
		Volt._favPaint = paintRow

		function Volt:_refreshFavorites()
			if self._unloaded or not (favTab.Body and favTab.Body.Parent) then
				return
			end
			for _, child in ipairs(favTab.Body:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
			favTab._rows = {}
			local favs = self:GetFavorites()
			if #favs == 0 then
				Label(favTab.Body, "Hover a module and click the star to pin it here", 11, Theme.SubText, Theme.FontMed, {
					Size = UDim2.new(1, 0, 0, 44),
					TextWrapped = true,
					TextXAlignment = Enum.TextXAlignment.Center,
					LayoutOrder = 1,
				})
				return
			end
			for index, favorite in ipairs(favs) do
				local row = New("TextButton", {
					Size = UDim2.new(1, 0, 0, 30),
					BackgroundColor3 = Volt.Accent,
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Text = "",
					AutoButtonColor = false,
					LayoutOrder = index,
					Parent = favTab.Body,
				})
				local label = Label(row, favorite.Name, 13, DimText, Theme.FontMed, {
					Position = UDim2.fromOffset(13, 0),
					Size = UDim2.new(1, -40, 1, 0),
					TextTruncate = Enum.TextTruncate.AtEnd,
				})
				local star = MakeStarButton(row, {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -10, 0.5, 0),
					Size = UDim2.fromOffset(14, 14),
					ZIndex = 3,
				})
				star.Fav(true)
				star.Show(true)
				star.Button.MouseButton1Click:Connect(function()
					Volt:SetFavorite(favorite, false)
				end)
				favTab._rows[favorite] = {
					row = row,
					label = label,
					star = star,
				}
				row.MouseButton1Click:Connect(function()
					Window:Teleport(favorite)
				end)
				row.MouseButton2Click:Connect(function()
					Window:Teleport(favorite)
				end)
				row.MouseEnter:Connect(function()
					if not favorite.Enabled then
						row.BackgroundColor3 = Theme.Hover
						row.BackgroundTransparency = 0.5
					end
				end)
				row.MouseLeave:Connect(function()
					paintRow(favorite)
				end)
				Bind(row, function()
					paintRow(favorite)
				end)
			end
		end
		Volt:_refreshFavorites()
	end

	function Window:CreateTab(options)
		options = options or {}
		local name = options.Name or "Tab"
		if Volt.Tabs[name] then
			return Volt.Tabs[name]
		end
		return NewPanel(name, options.Icon or name:lower())
	end
	function Window:GetTab(name, icon)
		return Volt.Tabs[name] or Window:CreateTab({
			Name = name,
			Icon = icon,
		})
	end
	function Window:RemoveTab(name)
		local tab = Volt.Tabs[name]
		if not tab then
			return false
		end
		for index = #tab.Modules, 1, -1 do
			Volt:RemoveModule(tab.Modules[index])
		end
		pcall(function()
			tab.Panel:Destroy()
		end)
		for index, panel in ipairs(Window.Panels) do
			if panel == tab then
				table.remove(Window.Panels, index)
				break
			end
		end
		for index, listedTab in ipairs(Window.Tabs) do
			if listedTab == tab then
				table.remove(Window.Tabs, index)
				break
			end
		end
		Volt.Tabs[name] = nil
		TabGui._dirty = true
		Window:Relayout()
		return true
	end
	Volt._removeEmptyTab = function(tab)
		if not tab or Volt.Tabs[tab.Name] ~= tab or #tab.Modules > 0 then
			return false
		end
		return Window:RemoveTab(tab.Name)
	end
	function Window:Toggle(state)
		Volt:Toggle(state)
	end
	function Window:Notify(options)
		Volt:Notify(options)
	end

	local HubW, HubH = 760, 400
	local Hub = New("CanvasGroup", {
		Name = "Hub",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 34),
		Size = UDim2.fromOffset(HubW, HubH),
		BackgroundColor3 = Theme.Window,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Visible = false,
		Parent = Root,
	})
	Corner(Hub, 10)
	AccentStroke(Hub, 0.5)
	AddShadow(Hub, Root, 0.2)
	local HubScale = New("UIScale", {
		Scale = 0.94,
		Parent = Hub,
	})
	local HubTop = New("Frame", {
		Size = UDim2.new(1, 0, 0, 2),
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = Hub,
	})
	BindProp(HubTop, "BackgroundColor3")

	local Nav = New("Frame", {
		Size = UDim2.new(0, 150, 1, 0),
		BackgroundColor3 = Theme.Sidebar,
		BorderSizePixel = 0,
		Parent = Hub,
	})
	local hubLogo = MakeLogo(Nav, 22, {Position = UDim2.fromOffset(16, 18)})
	if not hubLogo then
		hubLogo = Label(Nav, self.Name, 20, Volt.Accent, Theme.FontBold, {
			Position = UDim2.fromOffset(16, 16),
			Size = UDim2.new(1, -32, 0, 24),
		})
		BindProp(hubLogo, "TextColor3")
	end
	local logoW = (hubLogo:IsA("GuiObject") and hubLogo.Size.X.Offset > 0) and hubLogo.Size.X.Offset or 64
	local VerLabel = Label(Nav, "", 11, Theme.SubText, Theme.FontBold, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(16 + logoW / 2, 46),
		Size = UDim2.fromOffset(logoW + 24, 14),
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
	})
	local function ShowVersion()
		local version = Volt.Version
		if not version then
			return
		end
		VerLabel.Text = "v" .. version
		VerLabel.Visible = true
	end
	Volt._showVersion = ShowVersion
	ShowVersion()
	task.spawn(function()
		local body
		local ok, result = pcall(function()
			return game:HttpGet(Volt.VersionUrl .. "?t=" .. os.time(), true)
		end)
		if ok and type(result) == "string" then
			body = result
		end
		if not body then
			local req = (syn and syn.request) or http_request or request
			if req then
				local ok2, response = pcall(req, {
					Url = Volt.VersionUrl,
					Method = "GET",
				})
				if ok2 and type(response) == "table" and type(response.Body) == "string" then
					body = response.Body
				end
			end
		end
		local version = body and body:gsub("%s", "")
		if version and version ~= "" and #version <= 16 and version:match("^[%w%.%-%+]+$") then
			Volt.Version = version
			if not Volt._unloaded then
				ShowVersion()
			end
		end
	end)
	local HubPages = New("Frame", {
		Position = UDim2.fromOffset(150, 0),
		Size = UDim2.new(1, -150, 1, 0),
		BackgroundTransparency = 1,
		Parent = Hub,
	})
	MakeDraggable(Nav, Hub, ScaleObj)

	local navButtons, pages = {}, {}
	local function RefreshNav()
		for name, navButton in pairs(navButtons) do
			local selection = hubPage == name
			Tween(navButton.b, 0.2, {BackgroundTransparency = selection and 0.55 or 1})
			SetIconColor(navButton.ic, selection and Volt.Accent or Theme.SubText)
			navButton.lbl.TextColor3 = selection and Theme.Text or Theme.SubText
			if selection and not navButton.ind.Visible then
				navButton.ind.Size = UDim2.fromOffset(3, 0)
				Tween(navButton.ind, 0.35, {Size = UDim2.fromOffset(3, 16)}, Enum.EasingStyle.Back)
			end
			navButton.ind.Visible = selection
		end
	end
	Bind(Nav, RefreshNav)

	local UpdateInfo
	local PageCover = New("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Window,
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		ZIndex = 50,
		Visible = false,
		Parent = HubPages,
	})
	local coverToken = 0
	local function SelectHubPage(name)
		local changed = hubPage ~= name
		hubPage = name
		if changed and Window._closeDetail then
			Window._closeDetail(true)
		end
		for key, page in pairs(pages) do
			page.Visible = key == name
		end
		if changed and hubOpen and pages[name] then
			local page = pages[name]
			coverToken = coverToken + 1
			local token = coverToken
			page.Position = UDim2.fromOffset(0, 18)
			Tween(page, 0.45, {Position = UDim2.fromOffset(0, 0)}, Enum.EasingStyle.Quint)
			PageCover.Visible = true
			PageCover.BackgroundTransparency = 0
			Tween(PageCover, 0.35, {BackgroundTransparency = 1})
			task.delay(0.37, function()
				if coverToken == token then
					PageCover.Visible = false
				end
			end)
		end
		RefreshNav()
		RefreshBar()
		if UpdateInfo then
			UpdateInfo()
		end
	end

	local function AddNav(name, icon, order)
		local button = New("TextButton", {
			Position = UDim2.fromOffset(8, 72 + (order - 1) * 36),
			Size = UDim2.new(1, -16, 0, 32),
			BackgroundColor3 = Theme.Hover,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			Parent = Nav,
		})
		Corner(button, 6)
		local iconImage = MakeIcon(button, icon, 16, name, Theme.SubText)
		iconImage.Position = UDim2.fromOffset(12, 8)
		local label = Label(button, name, 13, Theme.SubText, Theme.FontMed, {
			Position = UDim2.fromOffset(38, 0),
			Size = UDim2.new(1, -44, 1, 0),
		})
		local ind = New("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 0, 0.5, 0),
			Size = UDim2.fromOffset(3, 16),
			BorderSizePixel = 0,
			Visible = false,
			Parent = button,
		})
		BindProp(ind, "BackgroundColor3")
		navButtons[name] = {
			b = button,
			ic = iconImage,
			lbl = label,
			ind = ind,
			base = button.Position,
			order = order,
		}
		button.MouseButton1Click:Connect(function()
			SelectHubPage(name)
		end)
	end
	AddNav("Account", "account", 1)
	AddNav("Profiles", "profiles", 2)
	AddNav("Friends", "friends", 3)
	AddNav("Blacklist", "blacklist", 4)
	AddNav("Legit", "legit", 5)
	AddNav("Overlays", "overlays", 6)
	AddNav("Settings", "settings", 7)

	local BackButton = New("TextButton", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, -10),
		Size = UDim2.new(1, -16, 0, 32),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Parent = Nav,
	})
	Corner(BackButton, 6)
	local bIcon = MakeIcon(BackButton, "back", 14, "<", Theme.SubText)
	bIcon.Position = UDim2.fromOffset(12, 9)
	Label(BackButton, "Modules", 12, Theme.Text, Theme.FontMed, {
		Position = UDim2.fromOffset(34, 0),
		Size = UDim2.new(1, -40, 1, 0),
	})
	BackButton.MouseEnter:Connect(function()
		Tween(BackButton, 0.1, {BackgroundColor3 = Theme.Hover})
	end)
	BackButton.MouseLeave:Connect(function()
		Tween(BackButton, 0.1, {BackgroundColor3 = Theme.Element})
	end)

	local function AddNavAction(iconName, fallback, tip, slot, callback)
		local button = New("TextButton", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(slot == 1 and 0 or 0.5, slot == 1 and 8 or 3, 1, -46),
			Size = UDim2.new(0.5, -11, 0, 28),
			BackgroundColor3 = Theme.Element,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			Parent = Nav,
		})
		Corner(button, 6)
		local actionIcon = MakeIcon(button, iconName, 15, fallback, Theme.SubText)
		actionIcon.AnchorPoint = Vector2.new(0.5, 0.5)
		actionIcon.Position = UDim2.fromScale(0.5, 0.5)
		button.MouseEnter:Connect(function()
			Tween(button, 0.1, {BackgroundColor3 = Theme.Hover})
			SetIconColor(actionIcon, Theme.Text)
		end)
		button.MouseLeave:Connect(function()
			Tween(button, 0.1, {BackgroundColor3 = Theme.Element})
			SetIconColor(actionIcon, Theme.SubText)
		end)
		button.MouseButton1Click:Connect(callback)
		Volt:AttachTooltip(button, tip)
		return button
	end
	AddNavAction("uninject", "U", "Uninject", 1, function()
		Volt:Confirm({
			Title = "Uninject Volt?",
			Text = "Warning: this removes Volt completely. Your options are saved first.",
			ConfirmText = "Uninject",
			CancelText = "Cancel",
			OnConfirm = function()
				Volt:Uninject()
			end,
		})
	end)
	AddNavAction("reload", "R", "Reload", 2, function()
		Volt:Confirm({
			Title = "Reload Volt?",
			Text = "Warning: Volt unloads and loads again. Your options are saved first.",
			ConfirmText = "Reload",
			CancelText = "Cancel",
			OnConfirm = function()
				Volt:Reload()
			end,
		})
	end)

	local function HubShow(page)
		SelectHubPage(page)
		if hubOpen then
			return
		end
		hubOpen = true
		Window._hubTok = (Window._hubTok or 0) + 1
		PanelsAnimate(false)
		Hub.Visible = true
		Hub.GroupTransparency = 1
		HubScale.Scale = 0.9
		local base = Hub.Position
		Hub.Position = UDim2.new(base.X.Scale, base.X.Offset, base.Y.Scale, base.Y.Offset + 44)
		Tween(Hub, 0.35, {GroupTransparency = 0}, Enum.EasingStyle.Quint)
		Tween(Hub, 0.5, {Position = base}, Enum.EasingStyle.Quint)
		Tween(HubScale, 0.5, {Scale = 1}, Enum.EasingStyle.Back)
		HubTop.Size = UDim2.new(0, 0, 0, 2)
		Tween(HubTop, 0.7, {Size = UDim2.new(1, 0, 0, 2)}, Enum.EasingStyle.Quint)
		for _, navButton in pairs(navButtons) do
			navButton.b.Position = UDim2.new(0, -24, navButton.base.Y.Scale, navButton.base.Y.Offset)
			task.delay(0.08 + (navButton.order - 1) * 0.07, function()
				Tween(navButton.b, 0.45, {Position = navButton.base}, Enum.EasingStyle.Quint)
			end)
		end
		RefreshBar()
	end
	local function HubHide(showPanels)
		if not hubOpen then
			return
		end
		hubOpen = false
		if Window._closeDetail then
			Window._closeDetail(true)
		end
		local token = (Window._hubTok or 0) + 1
		Window._hubTok = token
		Tween(Hub, 0.2, {GroupTransparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Tween(HubScale, 0.22, {Scale = 0.92}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.22, function()
			if Window._hubTok == token and not hubOpen then
				Hub.Visible = false
			end
		end)
		if showPanels then
			PanelsAnimate(true)
		end
		RefreshBar()
	end
	function Window:OpenHub(page)
		if not Volt.Visible then
			Volt:Toggle(true)
		end
		HubShow(page or "Account")
	end
	function Window:CloseHub()
		HubHide(true)
	end
	BackButton.MouseButton1Click:Connect(function()
		HubHide(true)
	end)
	settingsButton.MouseButton1Click:Connect(function()
		if hubOpen and hubPage == "Settings" then
			HubHide(true)
		else
			HubShow("Settings")
		end
	end)
	profileButton.MouseButton1Click:Connect(function()
		if hubOpen and hubPage == "Account" then
			HubHide(true)
		else
			HubShow("Account")
		end
	end)

	do
		local items = {
			{"Profiles", "profiles"},
			{"Friends", "friends"},
			{"Blacklist", "blacklist"},
			{"Legit", "legit"},
			{"Overlays", "overlays"},
		}
		local NavStrip = New("Frame", {
			Name = "NavStrip",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 46),
			Size = UDim2.fromOffset(0, 30),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = Theme.Window,
			BorderSizePixel = 0,
			Parent = Bar,
		})
		Corner(NavStrip, 8)
		AccentStroke(NavStrip, 0.5)
		AddShadow(NavStrip, Root, 0.25, 49999)
		Padding(NavStrip, 3, 0, 3, 0)
		New("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 4),
			Parent = NavStrip,
		})
		for index, item in ipairs(items) do
			local name, iconName = item[1], item[2]
			local button = New("TextButton", {
				Name = name,
				Size = UDim2.fromOffset(0, 24),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundColor3 = Theme.Element,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Text = "",
				LayoutOrder = index,
				Parent = NavStrip,
			})
			Corner(button, 6)
			New("UISizeConstraint", {MinSize = Vector2.new(28, 24), Parent = button})
			Padding(button, 6, 0, 6, 0)
			New("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 0),
				Parent = button,
			})
			local icon = MakeIcon(button, iconName, 15, name, Theme.SubText)
			icon.LayoutOrder = 1
			local clip = New("Frame", {
				Size = UDim2.fromOffset(0, 16),
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				LayoutOrder = 2,
				Parent = button,
			})
			local label = Label(clip, name, 12, Theme.SubText, Theme.FontMed, {
				Position = UDim2.fromOffset(6, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 16),
				TextTransparency = 1,
			})
			local entry = {button = button, icon = icon, label = label, active = false, hover = false}
			function entry.refreshLabel()
				local open = entry.active or entry.hover
				Tween(clip, 0.18, {Size = UDim2.fromOffset(open and (label.TextBounds.X + 6) or 0, 16)}, Enum.EasingStyle.Quint)
				Tween(label, 0.18, {TextTransparency = open and 0 or 1})
			end
			stripButtons[name] = entry
			button.MouseEnter:Connect(function()
				entry.hover = true
				entry.refreshLabel()
				if not entry.active then
					Tween(button, 0.1, {BackgroundColor3 = Theme.Hover})
				end
			end)
			button.MouseLeave:Connect(function()
				entry.hover = false
				entry.refreshLabel()
				if not entry.active then
					Tween(button, 0.1, {BackgroundColor3 = Theme.Element})
				end
			end)
			button.MouseButton1Click:Connect(function()
				if hubOpen and hubPage == name then
					HubHide(true)
				else
					HubShow(name)
				end
			end)
		end
		function Window._setQuickButtons(list)
			local set = {}
			for _, shown in ipairs(list or {}) do
				set[shown] = true
			end
			local any = false
			for name, entry in pairs(stripButtons) do
				entry.button.Visible = set[name] == true
				if set[name] then
					any = true
				end
			end
			NavStrip.Visible = any
		end
		RefreshBar()
	end

	do
		local page = New("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Visible = false,
			Parent = HubPages,
		})
		pages.Account = page
		Padding(page, 14, 16, 14, 14)
		local card = New("Frame", {
			Size = UDim2.new(0, 210, 1, 0),
			BackgroundColor3 = Theme.Card,
			BorderSizePixel = 0,
			Parent = page,
		})
		Corner(card, 8)
		Stroke(card, Theme.Stroke, 0.3)
		local avatar = New("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 24),
			Size = UDim2.fromOffset(100, 100),
			BackgroundColor3 = Theme.Element,
			BorderSizePixel = 0,
			Image = "",
			ClipsDescendants = true,
			Parent = card,
		})
		Corner(avatar, 50)
		local anon = New("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Visible = false,
			Parent = avatar,
		})
		local anonAsset = GetIcon("anonymous")
		if not anonAsset then
			local anonHead = New("Frame", {
				Position = UDim2.fromOffset(33, 22),
				Size = UDim2.fromOffset(34, 34),
				BackgroundColor3 = Theme.SubText,
				BorderSizePixel = 0,
				Parent = anon,
			})
			Corner(anonHead, 17)
			local anonBody = New("Frame", {
				Position = UDim2.fromOffset(24, 62),
				Size = UDim2.fromOffset(52, 28),
				BackgroundColor3 = Theme.SubText,
				BorderSizePixel = 0,
				Parent = anon,
			})
			Corner(anonBody, 26)
		end
		local realImage
		local avStroke = Stroke(avatar, Volt.Accent, 0, 2)
		Bind(avatar, function(color)
			avStroke.Color = color
		end)
		task.spawn(function()
			local ok, image = pcall(function()
				return Players:GetUserThumbnailAsync(
					(Volt.KeyInfo and Volt.KeyInfo.UserId) or LocalPlayer.UserId,
					Enum.ThumbnailType.HeadShot,
					Enum.ThumbnailSize.Size150x150
				)
			end)
			if ok and image and avatar.Parent then
				realImage = image
				if not Volt.Streamer.Enabled then
					avatar.Image = image
				end
			end
		end)
		local mainId = (Volt.KeyInfo and Volt.KeyInfo.UserId) or LocalPlayer.UserId
		local nameLabel = Label(
			card,
			tostring((Volt.KeyInfo and (Volt.KeyInfo.DisplayName or Volt.KeyInfo.Username)) or LocalPlayer.DisplayName or "Player"),
			17,
			Theme.Text,
			Theme.FontBold,
			{
				Position = UDim2.fromOffset(10, 136),
				Size = UDim2.new(1, -20, 0, 22),
				TextXAlignment = Enum.TextXAlignment.Center,
				TextTruncate = Enum.TextTruncate.AtEnd,
			}
		)
		local subLabel =
			Label(card, "@" .. tostring((Volt.KeyInfo and Volt.KeyInfo.Username) or LocalPlayer.Name or "player"), 12, Theme.SubText, Theme.Font, {
				Position = UDim2.fromOffset(10, 158),
				Size = UDim2.new(1, -20, 0, 16),
				TextXAlignment = Enum.TextXAlignment.Center,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
		local realDisplayText, realUserText = nameLabel.Text, subLabel.Text
		local pill = New("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 188),
			Size = UDim2.fromOffset(120, 24),
			BackgroundColor3 = Theme.Element,
			BorderSizePixel = 0,
			Parent = card,
		})
		Corner(pill, 12)
		local pillLabel = Label(pill, "", 11, Theme.Text, Theme.FontBold, {
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		local pillDot = New("Frame", {
			Position = UDim2.fromOffset(10, 9),
			Size = UDim2.fromOffset(6, 6),
			BorderSizePixel = 0,
			Parent = pill,
		})
		Corner(pillDot, 3)
		BindProp(pillDot, "BackgroundColor3")

		local info = New("Frame", {
			Position = UDim2.fromOffset(222, 0),
			Size = UDim2.new(1, -222, 1, 0),
			BackgroundColor3 = Theme.Card,
			BorderSizePixel = 0,
			Parent = page,
		})
		Corner(info, 8)
		Stroke(info, Theme.Stroke, 0.3)
		Label(info, "Account & session", 14, Theme.Text, Theme.FontBold, {
			Position = UDim2.fromOffset(16, 12),
			Size = UDim2.new(1, -32, 0, 18),
		})
		local rowsF = New("Frame", {
			Position = UDim2.fromOffset(0, 42),
			Size = UDim2.new(1, 0, 1, -48),
			BackgroundTransparency = 1,
			Parent = info,
		})
		List(rowsF, 1)
		Padding(rowsF, 16, 0, 16, 0)
		local vals = {}
		local function Row(key, order)
			local row = New("Frame", {
				Size = UDim2.new(1, 0, 0, 27),
				BackgroundTransparency = 1,
				LayoutOrder = order,
				Parent = rowsF,
			})
			New("Frame", {
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, 1),
				BackgroundColor3 = Theme.Stroke,
				BackgroundTransparency = 0.6,
				BorderSizePixel = 0,
				Parent = row,
			})
			Label(row, key, 12, Theme.SubText, Theme.FontMed, {Size = UDim2.new(0.4, 0, 1, 0)})
			vals[key] = Label(row, "-", 12, Theme.Text, Theme.FontBold, {
				Position = UDim2.fromScale(0.4, 0),
				Size = UDim2.fromScale(0.6, 1),
				TextXAlignment = Enum.TextXAlignment.Right,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
		end
		local keys = {
			"Main UserID",
			"Current UserID",
			"Account age",
			"Joined",
			"Membership",
			"Game",
			"Place ID",
			"Players",
			"Session",
			"Profile",
		}
		for index, key in ipairs(keys) do
			Row(key, index)
		end
		local gameName = "-"
		task.spawn(function()
			local ok, result = pcall(function()
				return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name
			end)
			if ok and result then
				gameName = result
			end
		end)
		function UpdateInfo()
			if not hubOpen or hubPage ~= "Account" then
				return
			end
			local days = LocalPlayer.AccountAge or 0
			local mem = tostring(LocalPlayer.MembershipType or "None"):gsub("Enum.MembershipType.", "")
			if Volt.Streamer.Enabled then
				vals["Main UserID"].Text = "Hidden"
				vals["Current UserID"].Text = "Hidden"
			else
				vals["Main UserID"].Text = tostring((Volt.KeyInfo and Volt.KeyInfo.UserId) or LocalPlayer.UserId or "-")
				vals["Current UserID"].Text = tostring(LocalPlayer.UserId or "-")
			end
			vals["Account age"].Text = FormatAge(days)
			vals["Joined"].Text = os.date("%d %b %Y", os.time() - math.floor(days) * 86400)
			vals["Membership"].Text = mem
			vals["Game"].Text = gameName
			vals["Place ID"].Text = tostring(game.PlaceId)
			vals["Players"].Text = tostring(#Players:GetPlayers())
			vals["Session"].Text = FormatDuration(os.time() - sessionStart)
			vals["Profile"].Text = tostring(Volt.Profile or "-")
			pillLabel.Text = (Volt.KeyInfo and Volt.KeyInfo.Role) or "Member"
		end
		local function ApplyStreamer()
			local streamer = Volt.Streamer
			anon.Visible = streamer.Enabled and not anonAsset
			if streamer.Enabled then
				avatar.Image = anonAsset or ""
				nameLabel.Text = streamer:DisplayName()
				subLabel.Text = "@" .. streamer:UserName()
			else
				avatar.Image = realImage or ""
				nameLabel.Text = realDisplayText
				subLabel.Text = realUserText
			end
			pcall(UpdateInfo)
		end
		Volt.Streamer:Listen(ApplyStreamer)
		ApplyStreamer()
		local acc = 0
		Connect(RunService.Heartbeat, function(deltaTime)
			acc = acc + deltaTime
			if acc < 1 then
				return
			end
			acc = 0
			if hubOpen then
				pcall(UpdateInfo)
			end
		end)
	end

	do
		local page = New("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Visible = false,
			Parent = HubPages,
		})
		pages.Profiles = page
		Padding(page, 14, 16, 14, 14)
		local left = New("Frame", {
			Size = UDim2.new(0.6, -6, 1, 0),
			BackgroundColor3 = Theme.Card,
			BorderSizePixel = 0,
			Parent = page,
		})
		Corner(left, 8)
		Stroke(left, Theme.Stroke, 0.3)
		Label(left, "Your profiles", 14, Theme.Text, Theme.FontBold, {
			Position = UDim2.fromOffset(14, 10),
			Size = UDim2.new(1, -28, 0, 18),
		})
		local countLabel = Label(left, "", 11, Theme.SubText, Theme.Font, {
			Position = UDim2.fromOffset(14, 28),
			Size = UDim2.new(1, -28, 0, 14),
		})
		local listScroll = New("ScrollingFrame", {
			Position = UDim2.fromOffset(0, 50),
			Size = UDim2.new(1, 0, 1, -54),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 2,
			ScrollBarImageColor3 = Theme.Track,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Parent = left,
		})
		Padding(listScroll, 10, 4, 10, 8)
		List(listScroll, 4)

		local right = New("Frame", {
			Position = UDim2.new(0.6, 6, 0, 0),
			Size = UDim2.new(0.4, -6, 1, 0),
			BackgroundColor3 = Theme.Card,
			BorderSizePixel = 0,
			Parent = page,
		})
		Corner(right, 8)
		Stroke(right, Theme.Stroke, 0.3)
		Label(right, "Manage", 14, Theme.Text, Theme.FontBold, {
			Position = UDim2.fromOffset(14, 10),
			Size = UDim2.new(1, -28, 0, 18),
		})
		local box = New("TextBox", {
			Position = UDim2.fromOffset(12, 40),
			Size = UDim2.new(1, -24, 0, 30),
			BackgroundColor3 = Theme.Element,
			BorderSizePixel = 0,
			Text = "",
			PlaceholderText = "New profile name...",
			PlaceholderColor3 = Theme.SubText,
			TextColor3 = Theme.Text,
			Font = Theme.FontMed,
			TextSize = 12,
			ClearTextOnFocus = false,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = right,
		})
		Corner(box, 5)
		Padding(box, 8, 0, 8, 0)
		local buttonHolder = New("Frame", {
			Position = UDim2.fromOffset(12, 78),
			Size = UDim2.new(1, -24, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Parent = right,
		})
		List(buttonHolder, 6)
		local create = StyledButton(buttonHolder, "Create profile", true)
		local save = StyledButton(buttonHolder, "Save current", false)
		local refresh = StyledButton(buttonHolder, "Refresh list", false)
		if not HasFileSystem then
			Label(right, "No file access in this executor: profiles live in memory until you rejoin.", 11, Theme.SubText, Theme.Font, {
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 14, 1, -12),
				Size = UDim2.new(1, -28, 0, 44),
				TextWrapped = true,
				TextYAlignment = Enum.TextYAlignment.Bottom,
			})
		end
		create.MouseButton1Click:Connect(function()
			if Volt:CreateProfile(box.Text) then
				box.Text = ""
			end
		end)
		box.FocusLost:Connect(function(enter)
			if enter and Volt:CreateProfile(box.Text) then
				box.Text = ""
			end
		end)
		save.MouseButton1Click:Connect(function()
			Volt:SaveProfile()
		end)

		local RowHeight = 36
		local rows = {}
		local drag
		local Rebuild

		local function CancelDrag()
			if not drag then
				return
			end
			for _, connection in ipairs(drag.conns) do
				connection:Disconnect()
			end
			if drag.placeholder then
				drag.placeholder:Destroy()
			end
			if drag.frame then
				drag.frame:Destroy()
			end
			drag = nil
		end

		local function FinishDrag()
			local dragState = drag
			if not dragState then
				return
			end
			for _, connection in ipairs(dragState.conns) do
				connection:Disconnect()
			end
			drag = nil
			local order = dragState.placeholder.LayoutOrder
			dragState.placeholder:Destroy()
			dragState.frame.Parent = listScroll
			dragState.frame.ZIndex = 1
			dragState.frame.Size = UDim2.new(1, 0, 0, RowHeight)
			dragState.frame.LayoutOrder = order
			if dragState.stroke then
				dragState.stroke:Destroy()
			end
			local sorted = {}
			for _, row in ipairs(rows) do
				sorted[#sorted + 1] = row
			end
			table.sort(sorted, function(first, second)
				return first.Frame.LayoutOrder < second.Frame.LayoutOrder
			end)
			local names = {}
			for _, row in ipairs(sorted) do
				names[#names + 1] = row.Name
			end
			Volt:ReorderProfiles(names)
		end

		local function UpdateDrag(mouseY)
			local dragState = drag
			if not dragState then
				return
			end
			local scale = dragState.scale
			local top = (listScroll.AbsolutePosition.Y - left.AbsolutePosition.Y) / scale
			local bottom = top + listScroll.AbsoluteSize.Y / scale - RowHeight
			local targetY = Clamp((mouseY - dragState.grabY - left.AbsolutePosition.Y) / scale, top, math.max(top, bottom))
			dragState.frame.Position = UDim2.fromOffset(dragState.x, targetY)
			local centre = left.AbsolutePosition.Y + targetY * scale + (RowHeight * scale) / 2
			local others = {}
			for _, row in ipairs(rows) do
				if row ~= dragState.row then
					others[#others + 1] = row
				end
			end
			table.sort(others, function(first, second)
				return first.Frame.LayoutOrder < second.Frame.LayoutOrder
			end)
			local order = 0
			for _, other in ipairs(others) do
				if other.Frame.AbsolutePosition.Y + other.Frame.AbsoluteSize.Y / 2 < centre then
					order = order + 1
				end
			end
			local count = 0
			for index, other in ipairs(others) do
				if index == order + 1 then
					count = count + 1
					dragState.placeholder.LayoutOrder = count
				end
				count = count + 1
				other.Frame.LayoutOrder = count
			end
			if order >= #others then
				count = count + 1
				dragState.placeholder.LayoutOrder = count
			end
		end

		local function StartDrag(row, pressPosition)
			local frame = row.Frame
			local scale = math.max(frame.AbsoluteSize.Y / RowHeight, 0.01)
			local placeholder = New("Frame", {
				Size = UDim2.new(1, 0, 0, RowHeight),
				BackgroundTransparency = 1,
				LayoutOrder = frame.LayoutOrder,
				Parent = listScroll,
			})
			local dragData = {
				row = row,
				frame = frame,
				placeholder = placeholder,
				scale = scale,
				conns = {},
				grabY = pressPosition.Y - frame.AbsolutePosition.Y,
				x = (frame.AbsolutePosition.X - left.AbsolutePosition.X) / scale,
			}
			dragData.width = frame.AbsoluteSize.X / scale
			drag = dragData
			frame.Parent = left
			frame.ZIndex = 20
			frame.Size = UDim2.fromOffset(dragData.width, RowHeight)
			frame.BackgroundColor3 = Theme.Hover
			dragData.stroke = Stroke(frame, Volt.Accent, 0.3)
			UpdateDrag(pressPosition.Y)
			table.insert(
				dragData.conns,
				UserInputService.InputChanged:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
						UpdateDrag(input.Position.Y)
					end
				end)
			)
			table.insert(
				dragData.conns,
				UserInputService.InputEnded:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
						FinishDrag()
					end
				end)
			)
		end

		local function BeginRename(row)
			local name = row.Name
			if row.Editing then
				return
			end
			row.Editing = true
			row.NameLabel.Visible = false
			local textBox = New("TextBox", {
				Position = UDim2.fromOffset(26, 5),
				Size = UDim2.new(1, -row.BtnWidth - 34, 1, -10),
				BackgroundColor3 = Theme.Track,
				BorderSizePixel = 0,
				Text = name,
				PlaceholderText = "Profile name",
				PlaceholderColor3 = Theme.SubText,
				TextColor3 = Theme.Text,
				Font = Theme.FontMed,
				TextSize = 12,
				ClearTextOnFocus = false,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 3,
				Parent = row.Frame,
			})
			Corner(textBox, 4)
			Padding(textBox, 6, 0, 6, 0)
			local stroke = Stroke(textBox, Volt.Accent, 0.2)
			textBox.CursorPosition = #name + 1
			textBox.SelectionStart = 1
			local done = false
			textBox.FocusLost:Connect(function(enter, input)
				if done then
					return
				end
				done = true
				local cancelled = (not enter) and input and input.KeyCode == Enum.KeyCode.Escape
				local value = textBox.Text
				row.Editing = false
				if not cancelled and Sanitize(value) ~= name then
					if not Volt:RenameProfile(name, value) then
						textBox:Destroy()
						row.NameLabel.Visible = true
					end
				else
					textBox:Destroy()
					row.NameLabel.Visible = true
				end
			end)
			textBox:CaptureFocus()
		end

		local function BuildRow(index, name)
			local active = name == Volt.Profile
			local isDefault = name == "default"
			local rowFrame = New("Frame", {
				Size = UDim2.new(1, 0, 0, RowHeight),
				BackgroundColor3 = Theme.Element,
				BorderSizePixel = 0,
				LayoutOrder = index,
				Parent = listScroll,
			})
			Corner(rowFrame, 6)
			if active then
				local stroke = Stroke(rowFrame, Volt.Accent, 0.2)
				Bind(rowFrame, function(color)
					stroke.Color = color
				end)
			end
			local buttonWidth = isDefault and 64 or 148
			local row = {
				Name = name,
				Frame = rowFrame,
				BtnWidth = buttonWidth,
			}
			rows[#rows + 1] = row

			for gridX = 0, 1 do
				for gridY = 0, 2 do
					New("Frame", {
						Position = UDim2.fromOffset(10 + gridX * 5, RowHeight / 2 - 7 + gridY * 5),
						Size = UDim2.fromOffset(2, 2),
						BackgroundColor3 = Theme.SubText,
						BackgroundTransparency = 0.35,
						BorderSizePixel = 0,
						Parent = rowFrame,
					})
				end
			end
			local nameLabel = Label(rowFrame, name, 13, active and Volt.Accent or Theme.Text, Theme.FontBold, {
				Position = UDim2.fromOffset(28, 0),
				Size = UDim2.new(1, -buttonWidth - 34, 1, 0),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			if active then
				BindProp(nameLabel, "TextColor3")
			end
			row.NameLabel = nameLabel

			local zone = New("TextButton", {
				Size = UDim2.new(1, -buttonWidth, 1, 0),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				ZIndex = 2,
				Parent = rowFrame,
			})
			zone.MouseEnter:Connect(function()
				if not drag then
					Tween(rowFrame, 0.1, {BackgroundColor3 = Theme.Hover})
				end
			end)
			zone.MouseLeave:Connect(function()
				if not drag then
					Tween(rowFrame, 0.1, {BackgroundColor3 = Theme.Element})
				end
			end)
			local lastClick = 0
			zone.InputBegan:Connect(function(input)
				if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
					return
				end
				if drag or row.Editing then
					return
				end
				local startPosition = input.Position
				local started = false
				local connections = {}
				local function stop()
					for _, connection in ipairs(connections) do
						connection:Disconnect()
					end
				end
				table.insert(
					connections,
					UserInputService.InputChanged:Connect(function(input)
						if started then
							return
						end
						if
							(input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch)
							and (input.Position - startPosition).Magnitude > 5
						then
							started = true
							stop()
							StartDrag(row, startPosition)
						end
					end)
				)
				table.insert(
					connections,
					UserInputService.InputEnded:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
							stop()
							if not started then
								local now = os.clock()
								if not isDefault and now - lastClick < 0.4 then
									lastClick = 0
									BeginRename(row)
								else
									lastClick = now
								end
							end
						end
					end)
				)
			end)

			local load = New("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, isDefault and -8 or -88, 0.5, 0),
				Size = UDim2.fromOffset(52, 24),
				BackgroundColor3 = Theme.Track,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Text = active and "Reload" or "Load",
				TextColor3 = Theme.Text,
				Font = Theme.FontMed,
				TextSize = 12,
				ZIndex = 2,
				Parent = rowFrame,
			})
			Corner(load, 5)
			load.MouseButton1Click:Connect(function()
				Volt:LoadProfile(name)
			end)
			if not isDefault then
				local ren = New("TextButton", {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -36, 0.5, 0),
					Size = UDim2.fromOffset(48, 24),
					BackgroundColor3 = Theme.Track,
					BorderSizePixel = 0,
					AutoButtonColor = false,
					Text = "Rename",
					TextColor3 = Theme.SubText,
					Font = Theme.FontMed,
					TextSize = 11,
					ZIndex = 2,
					Parent = rowFrame,
				})
				Corner(ren, 5)
				ren.MouseEnter:Connect(function()
					Tween(ren, 0.1, {TextColor3 = Theme.Text})
				end)
				ren.MouseLeave:Connect(function()
					Tween(ren, 0.1, {TextColor3 = Theme.SubText})
				end)
				ren.MouseButton1Click:Connect(function()
					BeginRename(row)
				end)

				local del = New("TextButton", {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -8, 0.5, 0),
					Size = UDim2.fromOffset(24, 24),
					BackgroundColor3 = Theme.Track,
					BorderSizePixel = 0,
					AutoButtonColor = false,
					Text = "x",
					TextColor3 = Theme.Error,
					Font = Theme.FontBold,
					TextSize = 13,
					ZIndex = 2,
					Parent = rowFrame,
				})
				Corner(del, 5)
				local delIcon = MakeCloseIcon(del, 12, Theme.Error)
				local armed = false
				del.MouseButton1Click:Connect(function()
					if armed then
						Volt:DeleteProfile(name)
						return
					end
					armed = true
					del.Text = "?"
					if delIcon then
						delIcon.Visible = false
					end
					del.BackgroundColor3 = Theme.Error
					del.TextColor3 = Color3.new(1, 1, 1)
					task.delay(2, function()
						if del.Parent then
							armed = false
							del.Text = delIcon and "" or "x"
							if delIcon then
								delIcon.Visible = true
							end
							del.BackgroundColor3 = Theme.Track
							del.TextColor3 = Theme.Error
						end
					end)
				end)
			end
		end

		function Rebuild()
			CancelDrag()
			rows = {}
			for _, child in ipairs(listScroll:GetChildren()) do
				if child:IsA("Frame") then
					child:Destroy()
				end
			end
			local list = Store.List()
			countLabel.Text = #list .. (#list == 1 and " profile" or " profiles") .. "  -  active: " .. tostring(Volt.Profile)
			ChipName.Text = tostring(Volt.Profile or "-")
			for index, name in ipairs(list) do
				BuildRow(index, name)
			end
		end
		refresh.MouseButton1Click:Connect(Rebuild)
		Volt:OnProfileChanged(Rebuild)
		Window.RebuildProfiles = Rebuild
	end

	do
		local page = New("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Visible = false,
			Parent = HubPages,
		})
		pages.Friends = page
		Padding(page, 14, 16, 14, 14)
		local left = New("Frame", {
			Size = UDim2.new(0.6, -6, 1, 0),
			BackgroundColor3 = Theme.Card,
			BorderSizePixel = 0,
			Parent = page,
		})
		Corner(left, 8)
		Stroke(left, Theme.Stroke, 0.3)
		Label(left, "Friends", 14, Theme.Text, Theme.FontBold, {
			Position = UDim2.fromOffset(14, 10),
			Size = UDim2.new(1, -28, 0, 18),
		})
		local countLabel = Label(left, "", 11, Theme.SubText, Theme.Font, {
			Position = UDim2.fromOffset(14, 28),
			Size = UDim2.new(1, -28, 0, 14),
		})
		local listScroll = New("ScrollingFrame", {
			Position = UDim2.fromOffset(0, 50),
			Size = UDim2.new(1, 0, 1, -54),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 2,
			ScrollBarImageColor3 = Theme.Track,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Parent = left,
		})
		Padding(listScroll, 10, 4, 10, 8)
		List(listScroll, 4)
		local emptyLabel = Label(left, "No friends yet. Add a username or UserId on the right.", 12, Theme.SubText, Theme.Font, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 10),
			Size = UDim2.new(1, -40, 0, 32),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextWrapped = true,
			Visible = false,
		})

		local right = New("Frame", {
			Position = UDim2.new(0.6, 6, 0, 0),
			Size = UDim2.new(0.4, -6, 1, 0),
			BackgroundColor3 = Theme.Card,
			BorderSizePixel = 0,
			Parent = page,
		})
		Corner(right, 8)
		Stroke(right, Theme.Stroke, 0.3)
		Label(right, "Add friend", 14, Theme.Text, Theme.FontBold, {
			Position = UDim2.fromOffset(14, 10),
			Size = UDim2.new(1, -28, 0, 18),
		})
		local box = New("TextBox", {
			Position = UDim2.fromOffset(12, 40),
			Size = UDim2.new(1, -24, 0, 30),
			BackgroundColor3 = Theme.Element,
			BorderSizePixel = 0,
			Text = "",
			PlaceholderText = "Roblox username or UserId...",
			PlaceholderColor3 = Theme.SubText,
			TextColor3 = Theme.Text,
			Font = Theme.FontMed,
			TextSize = 12,
			ClearTextOnFocus = false,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = right,
		})
		Corner(box, 5)
		Padding(box, 8, 0, 8, 0)
		local buttonHolder = New("Frame", {
			Position = UDim2.fromOffset(12, 78),
			Size = UDim2.new(1, -24, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Parent = right,
		})
		List(buttonHolder, 6)
		local addButton = StyledButton(buttonHolder, "Add friend", true)
		local enableAll = StyledButton(buttonHolder, "Enable all", false)
		local disableAll = StyledButton(buttonHolder, "Disable all", false)
		local status = Label(right, "", 11, Theme.SubText, Theme.Font, {
			Position = UDim2.fromOffset(14, 190),
			Size = UDim2.new(1, -28, 0, 30),
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
		})

		local thumbs = {}
		local suppress = false
		local statusToken = 0
		local function SetStatus(text, color)
			statusToken = statusToken + 1
			local token = statusToken
			status.Text = text
			status.TextColor3 = color or Theme.SubText
			if text ~= "" then
				task.delay(4, function()
					if statusToken == token then
						status.Text = ""
					end
				end)
			end
		end

		local function UpdateCount()
			local list = Friends:List()
			local enabledCount = 0
			for _, entry in ipairs(list) do
				if entry.Enabled then
					enabledCount = enabledCount + 1
				end
			end
			local here = 0
			for _, entry in ipairs(list) do
				if Players:GetPlayerByUserId(entry.Id) then
					here = here + 1
				end
			end
			countLabel.Text = #list
				.. (#list == 1 and " friend" or " friends")
				.. "  -  "
				.. enabledCount
				.. " enabled"
				.. (here > 0 and ("  -  " .. here .. " in this server") or "")
			emptyLabel.Visible = #list == 0
		end

		local function BuildRow(index, entry)
			local row = New("Frame", {
				Size = UDim2.new(1, 0, 0, 40),
				BackgroundColor3 = Theme.Element,
				BorderSizePixel = 0,
				LayoutOrder = index,
				Parent = listScroll,
			})
			Corner(row, 6)
			local avatar = New("ImageLabel", {
				Position = UDim2.fromOffset(8, 6),
				Size = UDim2.fromOffset(28, 28),
				BackgroundColor3 = Theme.Track,
				BorderSizePixel = 0,
				Image = thumbs[entry.Id] or "",
				Parent = row,
			})
			Corner(avatar, 14)
			if not thumbs[entry.Id] then
				task.spawn(function()
					local ok, image = pcall(function()
						return Players:GetUserThumbnailAsync(entry.Id, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
					end)
					if ok and image then
						thumbs[entry.Id] = image
						if avatar.Parent then
							avatar.Image = image
						end
					end
				end)
			end
			local nameLabel = Label(row, entry.Name, 13, Theme.Text, Theme.FontBold, {
				Position = UDim2.fromOffset(44, 4),
				Size = UDim2.new(1, -140, 0, 18),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			local inServer = Players:GetPlayerByUserId(entry.Id) ~= nil
			local idLabel = Label(
				row,
				inServer and ("ID " .. entry.Id .. "  -  in this server") or ("ID " .. entry.Id),
				11,
				inServer and Theme.Success or Theme.SubText,
				Theme.Font,
				{
					Position = UDim2.fromOffset(44, 21),
					Size = UDim2.new(1, -140, 0, 14),
					TextTruncate = Enum.TextTruncate.AtEnd,
				}
			)

			local state = entry.Enabled
			local track = New("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -42, 0.5, 0),
				Size = UDim2.fromOffset(34, 18),
				BackgroundColor3 = state and Volt.Accent or Theme.Track,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Text = "",
				Parent = row,
			})
			Corner(track, 9)
			local knob = New("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = state and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
				Size = UDim2.fromOffset(14, 14),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				Parent = track,
			})
			Corner(knob, 7)
			Bind(track, function(color)
				if state then
					track.BackgroundColor3 = color
				end
			end)
			local function Look()
				Tween(track, 0.15, {BackgroundColor3 = state and Volt.Accent or Theme.Track})
				Tween(knob, 0.15, {Position = state and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)})
				nameLabel.TextTransparency = state and 0 or 0.45
				idLabel.TextTransparency = state and 0 or 0.45
				avatar.ImageTransparency = state and 0 or 0.5
			end
			nameLabel.TextTransparency = state and 0 or 0.45
			idLabel.TextTransparency = state and 0 or 0.45
			avatar.ImageTransparency = state and 0 or 0.5
			track.MouseButton1Click:Connect(function()
				state = not state
				suppress = true
				Friends:SetEnabled(entry.Id, state)
				suppress = false
				Look()
				UpdateCount()
			end)

			local del = New("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -8, 0.5, 0),
				Size = UDim2.fromOffset(24, 24),
				BackgroundColor3 = Theme.Track,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Text = "x",
				TextColor3 = Theme.Error,
				Font = Theme.FontBold,
				TextSize = 13,
				Parent = row,
			})
			Corner(del, 5)
			local delIcon = MakeCloseIcon(del, 12, Theme.Error)
			local armed = false
			del.MouseButton1Click:Connect(function()
				if armed then
					Friends:Remove(entry.Id)
					return
				end
				armed = true
				del.Text = "?"
				if delIcon then
					delIcon.Visible = false
				end
				del.BackgroundColor3 = Theme.Error
				del.TextColor3 = Color3.new(1, 1, 1)
				task.delay(2, function()
					if del.Parent then
						armed = false
						del.Text = delIcon and "" or "x"
						if delIcon then
							delIcon.Visible = true
						end
						del.BackgroundColor3 = Theme.Track
						del.TextColor3 = Theme.Error
					end
				end)
			end)
		end

		local function Rebuild()
			for _, child in ipairs(listScroll:GetChildren()) do
				if child:IsA("Frame") then
					child:Destroy()
				end
			end
			for index, entry in ipairs(Friends:List()) do
				BuildRow(index, entry)
			end
			UpdateCount()
		end

		local adding = false
		local function DoAdd()
			if adding then
				return
			end
			local text = box.Text
			if text:match("^%s*$") then
				SetStatus("Enter a username or UserId first", Theme.Warning)
				return
			end
			adding = true
			SetStatus("Looking up...", Theme.SubText)
			Friends:Add(text, function(ok, result)
				adding = false
				if ok then
					box.Text = ""
					SetStatus("Added " .. result.Name, Theme.Success)
				else
					SetStatus(tostring(result), Theme.Error)
				end
			end)
		end
		addButton.MouseButton1Click:Connect(DoAdd)
		box.FocusLost:Connect(function(enter)
			if enter then
				DoAdd()
			end
		end)
		enableAll.MouseButton1Click:Connect(function()
			for _, entry in ipairs(Friends:List()) do
				Friends:SetEnabled(entry.Id, true)
			end
		end)
		disableAll.MouseButton1Click:Connect(function()
			for _, entry in ipairs(Friends:List()) do
				Friends:SetEnabled(entry.Id, false)
			end
		end)

		Friends:OnChanged(function()
			if not suppress then
				Rebuild()
			end
		end)
		local pendingRefresh = false
		local function SoonRefresh()
			if pendingRefresh or not page.Visible then
				return
			end
			pendingRefresh = true
			task.delay(0.4, function()
				pendingRefresh = false
				if page.Parent then
					Rebuild()
				end
			end)
		end
		Connect(Players.PlayerAdded, SoonRefresh)
		Connect(Players.PlayerRemoving, SoonRefresh)
		Rebuild()
	end

	do
		local page = New("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Visible = false,
			Parent = HubPages,
		})
		pages.Blacklist = page
		Padding(page, 14, 16, 14, 14)
		local left = New("Frame", {
			Size = UDim2.new(0.6, -6, 1, 0),
			BackgroundColor3 = Theme.Card,
			BorderSizePixel = 0,
			Parent = page,
		})
		Corner(left, 8)
		Stroke(left, Theme.Stroke, 0.3)
		Label(left, "Blacklist", 14, Theme.Text, Theme.FontBold, {
			Position = UDim2.fromOffset(14, 10),
			Size = UDim2.new(1, -28, 0, 18),
		})
		local countLabel = Label(left, "", 11, Theme.SubText, Theme.Font, {
			Position = UDim2.fromOffset(14, 28),
			Size = UDim2.new(1, -28, 0, 14),
		})
		local listScroll = New("ScrollingFrame", {
			Position = UDim2.fromOffset(0, 50),
			Size = UDim2.new(1, 0, 1, -54),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 2,
			ScrollBarImageColor3 = Theme.Track,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Parent = left,
		})
		Padding(listScroll, 10, 4, 10, 8)
		List(listScroll, 4)
		local emptyLabel = Label(left, "Nobody blacklisted. Add a username or UserId on the right.", 12, Theme.SubText, Theme.Font, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 10),
			Size = UDim2.new(1, -40, 0, 32),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextWrapped = true,
			Visible = false,
		})

		local right = New("Frame", {
			Position = UDim2.new(0.6, 6, 0, 0),
			Size = UDim2.new(0.4, -6, 1, 0),
			BackgroundColor3 = Theme.Card,
			BorderSizePixel = 0,
			Parent = page,
		})
		Corner(right, 8)
		Stroke(right, Theme.Stroke, 0.3)
		Label(right, "Add to blacklist", 14, Theme.Text, Theme.FontBold, {
			Position = UDim2.fromOffset(14, 10),
			Size = UDim2.new(1, -28, 0, 18),
		})
		local box = New("TextBox", {
			Position = UDim2.fromOffset(12, 40),
			Size = UDim2.new(1, -24, 0, 30),
			BackgroundColor3 = Theme.Element,
			BorderSizePixel = 0,
			Text = "",
			PlaceholderText = "Roblox username or UserId...",
			PlaceholderColor3 = Theme.SubText,
			TextColor3 = Theme.Text,
			Font = Theme.FontMed,
			TextSize = 12,
			ClearTextOnFocus = false,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = right,
		})
		Corner(box, 5)
		Padding(box, 8, 0, 8, 0)
		local buttonHolder = New("Frame", {
			Position = UDim2.fromOffset(12, 78),
			Size = UDim2.new(1, -24, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Parent = right,
		})
		List(buttonHolder, 6)
		local addButton = StyledButton(buttonHolder, "Add to blacklist", true)
		local enableAll = StyledButton(buttonHolder, "Enable all", false)
		local disableAll = StyledButton(buttonHolder, "Disable all", false)
		local status = Label(right, "", 11, Theme.SubText, Theme.Font, {
			Position = UDim2.fromOffset(14, 190),
			Size = UDim2.new(1, -28, 0, 30),
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
		})

		local thumbs = {}
		local statusToken = 0
		local function SetStatus(text, color)
			statusToken = statusToken + 1
			local token = statusToken
			status.Text = text
			status.TextColor3 = color or Theme.SubText
			if text ~= "" then
				task.delay(4, function()
					if statusToken == token then
						status.Text = ""
					end
				end)
			end
		end

		local function UpdateCount()
			local list = Blacklist:List()
			local enabled, here = 0, 0
			for _, entry in ipairs(list) do
				if entry.Enabled then
					enabled = enabled + 1
				end
				if Players:GetPlayerByUserId(entry.Id) then
					here = here + 1
				end
			end
			countLabel.Text = #list .. " blacklisted  -  " .. enabled .. " enabled" .. (here > 0 and ("  -  " .. here .. " in this server") or "")
			emptyLabel.Visible = #list == 0
		end

		local DangerActions = {
			Uninject = true,
			Leave = true,
		}
		local function BuildRow(index, entry)
			local row = New("Frame", {
				Size = UDim2.new(1, 0, 0, 64),
				BackgroundColor3 = Theme.Element,
				BorderSizePixel = 0,
				LayoutOrder = index,
				Parent = listScroll,
			})
			Corner(row, 6)
			local avatar = New("ImageLabel", {
				Position = UDim2.fromOffset(8, 6),
				Size = UDim2.fromOffset(28, 28),
				BackgroundColor3 = Theme.Track,
				BorderSizePixel = 0,
				Image = thumbs[entry.Id] or "",
				Parent = row,
			})
			Corner(avatar, 14)
			if not thumbs[entry.Id] then
				task.spawn(function()
					local ok, image = pcall(function()
						return Players:GetUserThumbnailAsync(entry.Id, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
					end)
					if ok and image then
						thumbs[entry.Id] = image
						if avatar.Parent then
							avatar.Image = image
						end
					end
				end)
			end
			local inServer = Players:GetPlayerByUserId(entry.Id) ~= nil
			local nameLabel = Label(row, entry.Name, 13, Theme.Text, Theme.FontBold, {
				Position = UDim2.fromOffset(44, 4),
				Size = UDim2.new(1, -140, 0, 18),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			local idLabel = Label(
				row,
				inServer and ("ID " .. entry.Id .. "  -  in this server") or ("ID " .. entry.Id),
				11,
				inServer and Theme.Warning or Theme.SubText,
				Theme.Font,
				{
					Position = UDim2.fromOffset(44, 21),
					Size = UDim2.new(1, -140, 0, 14),
					TextTruncate = Enum.TextTruncate.AtEnd,
				}
			)

			local state = entry.Enabled
			local chips = New("Frame", {
				Position = UDim2.fromOffset(8, 42),
				Size = UDim2.new(1, -12, 0, 16),
				BackgroundTransparency = 1,
				Parent = row,
			})
			local chipBtns = {}
			for index, act in ipairs(Blacklist.Actions) do
				local enabled = entry.Actions[act]
				local button = New("TextButton", {
					Position = UDim2.new((index - 1) * 0.22, 0, 0, 0),
					Size = UDim2.new(0.22, -4, 1, 0),
					BorderSizePixel = 0,
					AutoButtonColor = false,
					Text = act,
					Font = Theme.FontBold,
					TextSize = 10,
					Parent = chips,
				})
				Corner(button, 4)
				local function paint()
					button.BackgroundColor3 = enabled and Volt.Accent or Theme.Track
					button.TextColor3 = enabled and OnAccent(Volt.Accent) or Theme.SubText
				end
				Bind(button, paint)
				button.MouseButton1Click:Connect(function()
					enabled = not enabled
					paint()
					Blacklist:SetAction(entry.Id, act, enabled)
				end)
				chipBtns[#chipBtns + 1] = button
			end
			do
				local mode = entry.OnJoin or "None"
				local button = New("TextButton", {
					Position = UDim2.new(0.66, 0, 0, 0),
					Size = UDim2.new(0.34, 0, 1, 0),
					BorderSizePixel = 0,
					AutoButtonColor = false,
					Font = Theme.FontBold,
					TextSize = 10,
					Text = "",
					Parent = chips,
				})
				Corner(button, 4)
				local function paint()
					button.Text = mode
					local danger = mode ~= "None"
					button.BackgroundColor3 = danger and Theme.Error or Theme.Track
					button.TextColor3 = danger and Color3.new(1, 1, 1) or Theme.SubText
				end
				paint()
				button.MouseButton1Click:Connect(function()
					local modes = Blacklist.OnJoinModes
					mode = modes[(table.find(modes, mode) or 1) % #modes + 1]
					paint()
					Blacklist:SetOnJoin(entry.Id, mode)
				end)
				chipBtns[#chipBtns + 1] = button
			end

			local track = New("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -42, 0, 20),
				Size = UDim2.fromOffset(34, 18),
				BackgroundColor3 = state and Volt.Accent or Theme.Track,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Text = "",
				Parent = row,
			})
			Corner(track, 9)
			local knob = New("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = state and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
				Size = UDim2.fromOffset(14, 14),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				Parent = track,
			})
			Corner(knob, 7)
			Bind(track, function(color)
				if state then
					track.BackgroundColor3 = color
				end
			end)
			local function Look(anim)
				local color = state and Volt.Accent or Theme.Track
				local position = state and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
				if anim then
					Tween(track, 0.15, {BackgroundColor3 = color})
					Tween(knob, 0.15, {Position = position})
				end
				nameLabel.TextTransparency = state and 0 or 0.45
				idLabel.TextTransparency = state and 0 or 0.45
				avatar.ImageTransparency = state and 0 or 0.5
				for _, chipButton in ipairs(chipBtns) do
					chipButton.TextTransparency = state and 0 or 0.5
				end
			end
			Look(false)
			track.MouseButton1Click:Connect(function()
				state = not state
				Blacklist:SetEnabled(entry.Id, state)
				Look(true)
				UpdateCount()
			end)

			local del = New("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -8, 0, 20),
				Size = UDim2.fromOffset(24, 24),
				BackgroundColor3 = Theme.Track,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Text = "x",
				TextColor3 = Theme.Error,
				Font = Theme.FontBold,
				TextSize = 13,
				Parent = row,
			})
			Corner(del, 5)
			local delIcon = MakeCloseIcon(del, 12, Theme.Error)
			local armed = false
			del.MouseButton1Click:Connect(function()
				if armed then
					Blacklist:Remove(entry.Id)
					return
				end
				armed = true
				del.Text = "?"
				if delIcon then
					delIcon.Visible = false
				end
				del.BackgroundColor3 = Theme.Error
				del.TextColor3 = Color3.new(1, 1, 1)
				task.delay(2, function()
					if del.Parent then
						armed = false
						del.Text = delIcon and "" or "x"
						if delIcon then
							delIcon.Visible = true
						end
						del.BackgroundColor3 = Theme.Track
						del.TextColor3 = Theme.Error
					end
				end)
			end)
		end

		local suppress = false
		local function Rebuild()
			for _, child in ipairs(listScroll:GetChildren()) do
				if child:IsA("Frame") then
					child:Destroy()
				end
			end
			for index, entry in ipairs(Blacklist:List()) do
				BuildRow(index, entry)
			end
			UpdateCount()
		end

		local adding = false
		local function DoAdd()
			if adding then
				return
			end
			local text = box.Text
			if text:match("^%s*$") then
				SetStatus("Enter a username or UserId first", Theme.Warning)
				return
			end
			adding = true
			SetStatus("Looking up...", Theme.SubText)
			Blacklist:Add(text, function(ok, result)
				adding = false
				if ok then
					box.Text = ""
					SetStatus("Blacklisted " .. result.Name, Theme.Success)
				else
					SetStatus(tostring(result), Theme.Error)
				end
			end)
		end
		addButton.MouseButton1Click:Connect(DoAdd)
		box.FocusLost:Connect(function(enter)
			if enter then
				DoAdd()
			end
		end)
		enableAll.MouseButton1Click:Connect(function()
			for _, entry in ipairs(Blacklist:List()) do
				Blacklist:SetEnabled(entry.Id, true)
			end
		end)
		disableAll.MouseButton1Click:Connect(function()
			for _, entry in ipairs(Blacklist:List()) do
				Blacklist:SetEnabled(entry.Id, false)
			end
		end)

		Blacklist:OnChanged(function()
			if not suppress then
				Rebuild()
			end
		end)
		local pendingRefresh = false
		local function SoonRefresh()
			if pendingRefresh or not page.Visible then
				return
			end
			pendingRefresh = true
			task.delay(0.4, function()
				pendingRefresh = false
				if page.Parent then
					Rebuild()
				end
			end)
		end
		Connect(Players.PlayerAdded, SoonRefresh)
		Connect(Players.PlayerRemoving, SoonRefresh)
		Rebuild()
	end

	local detailClosers = {}
	Window._closeDetail = function(instant)
		for _, close in ipairs(detailClosers) do
			close(instant)
		end
	end
	local function BuildGridPage(name, iconName)
		local page = New("Frame", {
			Name = name,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Visible = false,
			Parent = HubPages,
		})
		pages[name] = page
		Padding(page, 14, 16, 14, 14)
		Label(page, name, 14, Theme.Text, Theme.FontBold, {
			Size = UDim2.new(1, -20, 0, 18),
		})
		local grid = New("ScrollingFrame", {
			Name = "Grid",
			Position = UDim2.fromOffset(0, 28),
			Size = UDim2.new(1, 0, 1, -28),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 2,
			ScrollBarImageColor3 = Theme.Track,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Parent = page,
		})
		Padding(grid, 3, 3, 3, 3)
		New("UIGridLayout", {
			CellSize = UDim2.new(0.25, -8, 0, 80),
			CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = grid,
		})
		local veil = New("TextButton", {
			Name = "Veil",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			Active = true,
			Visible = false,
			ZIndex = 15,
			Parent = page,
		})
		Corner(veil, 8)
		local detail = New("Frame", {
			Name = "Detail",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 290, 0, 0),
			Size = UDim2.new(0, 270, 1, 0),
			BackgroundColor3 = Theme.Window,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Visible = false,
			ZIndex = 20,
			Parent = page,
		})
		Corner(detail, 10)
		AccentStroke(detail, 0.5)
		local back = New("TextButton", {
			Position = UDim2.fromOffset(8, 6),
			Size = UDim2.fromOffset(24, 24),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			Parent = detail,
		})
		local backIcon = MakeIcon(back, "back", 18, "<", Volt.Accent)
		backIcon.AnchorPoint = Vector2.new(0.5, 0.5)
		backIcon.Position = UDim2.fromScale(0.5, 0.5)
		local title = Label(detail, "", 13, Theme.Text, Theme.FontBold, {
			Position = UDim2.fromOffset(40, 0),
			Size = UDim2.new(1, -52, 0, 36),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		New("Frame", {
			Position = UDim2.fromOffset(0, 35),
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = Theme.Stroke,
			BorderSizePixel = 0,
			Parent = detail,
		})
		local body = New("ScrollingFrame", {
			Position = UDim2.fromOffset(0, 37),
			Size = UDim2.new(1, 0, 1, -37),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 2,
			ScrollBarImageColor3 = Theme.Track,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Parent = detail,
		})
		List(body, 0)
		local emptyText = Label(detail, "Nothing in here...", 12, Theme.SubText, Theme.Font, {
			Position = UDim2.fromOffset(0, 37),
			Size = UDim2.new(1, 0, 0, 60),
			TextXAlignment = Enum.TextXAlignment.Center,
			Visible = false,
		})

		local gridTab = setmetatable({
			Name = name,
			Icon = iconName,
			Modules = {},
			Body = grid,
			DetailBody = body,
			Style = "Grid",
			Fit = function() end,
		}, Tab)
		local token = 0
		local function OpenDetail(module)
			if gridTab.Active and gridTab.Active ~= module then
				gridTab.Active.Expanded = false
			end
			gridTab.Active = module
			module.Expanded = true
			for _, listed in ipairs(gridTab.Modules) do
				if listed._clip then
					listed._clip.Visible = listed == module
				end
			end
			title.Text = module.Name
			local hasOptions = false
			if module.OptionsFrame then
				for _, child in ipairs(module.OptionsFrame:GetChildren()) do
					if child:IsA("GuiObject") then
						hasOptions = true
						break
					end
				end
			end
			emptyText.Visible = not hasOptions
			body.CanvasPosition = Vector2.new(0, 0)
			token = token + 1
			detail.Visible = true
			veil.Visible = true
			Tween(detail, 0.32, {Position = UDim2.new(1, 0, 0, 0)}, Enum.EasingStyle.Quint)
			Tween(veil, 0.25, {BackgroundTransparency = 0.5})
		end
		local function CloseDetail(instant)
			local module = gridTab.Active
			if module then
				module.Expanded = false
			end
			gridTab.Active = nil
			token = token + 1
			local mine = token
			if instant then
				detail.Position = UDim2.new(1, 290, 0, 0)
				detail.Visible = false
				veil.Visible = false
				veil.BackgroundTransparency = 1
				return
			end
			Tween(detail, 0.22, {Position = UDim2.new(1, 290, 0, 0)}, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			Tween(veil, 0.2, {BackgroundTransparency = 1})
			task.delay(0.25, function()
				if token == mine and not gridTab.Active then
					detail.Visible = false
					veil.Visible = false
				end
			end)
		end
		gridTab.OpenDetail, gridTab.CloseDetail = OpenDetail, CloseDetail
		table.insert(detailClosers, CloseDetail)
		back.MouseButton1Click:Connect(function()
			CloseDetail()
		end)
		veil.MouseButton1Click:Connect(function()
			CloseDetail()
		end)
		return gridTab
	end

	local SettingsTab = BuildGridPage("Settings", "settings")
	local SetA, SetB, SetC = SettingsTab, SettingsTab, SettingsTab
	Window.Settings = {SettingsTab, SettingsTab, SettingsTab}
	local LegitTab = BuildGridPage("Legit", "legit")
	Window.Legit = {LegitTab}
	local OverlaysTab = BuildGridPage("Overlays", "overlays")
	local OvA, OvB, OvC = OverlaysTab, OverlaysTab, OverlaysTab
	Window.Overlays = {OverlaysTab, OverlaysTab, OverlaysTab}

	local Theming = SetA:CreateModule({
		Name = "Interface",
		Description = "Theme, font, scale and alerts",
		AlwaysOn = true,
	})
	local themeDD, picker, snowT
	themeDD = Theming:AddDropdown({
		Name = "Theme",
		Options = PresetOrder,
		Default = "Black & Blue",
		Callback = function(value)
			if value ~= "Custom" and Presets[value] then
				picker:Set(Presets[value], true)
				if not Volt.Rainbow and not Volt.Gradient then
					Volt:SetAccent(Presets[value])
				end
			end
		end,
	})
	picker = Theming:AddColorPicker({
		Name = "Accent Color",
		HideRainbow = true,
		Default = Presets["Black & Blue"],
		Callback = function(color)
			if not Volt.Rainbow and not Volt.Gradient then
				Volt:SetAccent(color)
			end
			if not Volt._loading then
				themeDD:Set("Custom", true)
			end
		end,
	})
	Volt._accentPicker = picker
	local rainbowT, gradientT
	rainbowT = Theming:AddToggle({
		Name = "Rainbow",
		Default = false,
		Callback = function(value)
			Volt:SetRainbow(value)
			if value and gradientT and gradientT.Value then
				gradientT:Set(false, true)
			end
		end,
	})
	gradientT = Theming:AddToggle({
		Name = "Gradient",
		Default = false,
		Callback = function(value)
			if value and rainbowT.Value then
				rainbowT:Set(false, true)
				Volt.Rainbow = false
			end
			Volt:SetGradient(value)
		end,
	})
	Theming:AddColorPicker({
		Name = "Gradient Color",
		Default = Color3.fromRGB(140, 180, 255),
		Callback = function(color)
			Volt.GradientColor = color
		end,
	})
	Theming:AddSlider({
		Name = "Gradient Speed",
		Min = 1,
		Max = 10,
		Default = 3,
		Callback = function(value)
			Volt.GradientSpeed = value
		end,
	})
	Theming:AddSlider({
		Name = "Rainbow Speed",
		Min = 1,
		Max = 10,
		Default = 3,
		Callback = function(value)
			Volt.RainbowSpeed = value
		end,
	})
	snowT = Theming:AddToggle({
		Name = "Snow Background",
		Description = "Falling snow only, nothing else changes",
		Default = false,
		Callback = function(value)
			Volt:SetSnow(value)
		end,
	})
	Theming:AddDropdown({
		Name = "Font",
		Description = "Font used by the whole UI",
		Options = Volt.FontOrder,
		Default = "Gotham",
		Callback = function(value)
			Volt:SetFont(value)
		end,
	})

	Volt._themeModule = Theming
	Volt:LoadGlobalTheme()
	local globalT = Theming:AddToggle({
		Name = "Global Theme",
		Default = false,
		Callback = function(value)
			Volt._globalTheme.enabled = value
			if value then
				Volt:SaveGlobalTheme()
				Volt:Notify({
					Title = "Theme",
					Text = "This theme now applies to every profile and every game",
					Type = "Success",
					Duration = 3,
				})
			else
				Volt:SaveGlobalTheme(true)
				Volt:Notify({
					Title = "Theme",
					Text = "Each profile keeps its own theme again",
					Type = "Info",
					Duration = 3,
				})
			end
		end,
	})
	function globalT:Serialize()
		return nil
	end
	function globalT:Deserialize() end
	function globalT:Reset() end
	Volt._globalThemeToggle = globalT
	globalT:Set(Volt._globalTheme.enabled, true)
	Theming:AddButton({
		Name = "Apply To All Profiles",
		Callback = function()
			local count = Volt:ApplyThemeToAllProfiles()
			Volt:Notify({
				Title = "Theme",
				Text = "Applied to " .. count .. " profile" .. (count == 1 and "" or "s") .. " in this game",
				Type = "Success",
				Duration = 3,
			})
		end,
	})
	for _, option in ipairs(Theming.OptionList) do
		if option ~= globalT and option.Type ~= "Button" then
			local callback = option.Callback
			option.Callback = function(...)
				if callback then
					callback(...)
				end
				Volt:QueueGlobalSave()
			end
		end
	end

	local Interface = Theming
	Interface:AddSlider({
		Name = "Scale",
		Min = 0.6,
		Max = 1.4,
		Default = 1,
		Step = 0.05,
		Decimals = 2,
		Callback = function(value)
			Volt:SetScale(value)
		end,
	})
	Interface:AddToggle({
		Name = "Background Blur",
		Default = false,
		Callback = function(value)
			Volt.BlurEnabled = value
			if Volt.Visible then
				Tween(Blur, 0.25, {Size = value and 18 or 0})
			end
		end,
	})
	Interface:AddToggle({
		Name = "Notifications",
		Default = true,
		Callback = function(value)
			Volt.NotificationsEnabled = value
		end,
	})
	Interface:AddToggle({
		Name = "Module Alerts",
		Default = true,
		Callback = function(value)
			Volt.ModuleAlerts = value
		end,
	})
	Interface:AddKeybind({
		Name = "Menu Key",
		Default = Volt.MenuKey,
		NoClear = true,
		Callback = function(keyCode)
			if keyCode then
				Volt.MenuKey = keyCode
			end
		end,
	})
	Interface:AddDropdown({
		Name = "Search Mode",
		Description = "What the top search bar looks through: modules, the settings inside them, or both",
		Options = {"Modules", "Settings", "Both"},
		Default = "Both",
		Callback = function(value)
			Volt.SearchMode = (value == "Modules" or value == "Settings") and value or "Both"
			if Volt._applySearchMode then
				Volt._applySearchMode()
			end
		end,
	})
	Interface:AddToggle({
		Name = "Block Game Input",
		Description = "While the menu is open, clicks and scrolling do not reach the game behind it",
		Default = true,
		Callback = function(value)
			Volt.BlockInput = value
			if Volt._sinkInput then
				Volt._sinkInput()
			end
		end,
	})
	Interface:AddMultiDropdown({
		Name = "Quick Buttons",
		Description = "Shortcut buttons under the top bar. Untick the ones you do not want, untick all to hide the row",
		Options = {"Profiles", "Friends", "Blacklist", "Legit", "Overlays"},
		Default = {"Profiles", "Friends", "Blacklist", "Legit", "Overlays"},
		Callback = function(list)
			if Window._setQuickButtons then
				Window._setQuickButtons(list)
			end
		end,
	})
	Interface:AddButton({
		Name = "Sort UI",
		Description = "Asks first, then slides every HUD back to its default position",
		Callback = function()
			Volt:SortUI()
		end,
	})

	local StreamerModule, autoDisguise, customDisplayOption, customUserOption, randomizeOption
	local autoEnabledDisguise = false
	local savedDisguiseTarget

	local function IsOwnTarget(text)
		text = Trim(text)
		if text == "" then
			return true
		end
		local lowered = text:lower()
		return lowered == Streamer.Real.Name:lower()
			or lowered == Streamer.Real.Display:lower()
			or tonumber(text) == Streamer.Real.Id
	end

	local function StartAutoDisguise()
		local disguise = Volt:GetModule("Disguise")
		if not disguise then
			return
		end
		local target = disguise.Options and disguise.Options["Target"]
		if target and IsOwnTarget(target:Get()) then
			savedDisguiseTarget = target:Get()
			target:Set("Roblox", not disguise.Enabled)
		end
		if not disguise.Enabled then
			autoEnabledDisguise = true
			disguise:SetEnabled(true)
		end
	end

	local function StopAutoDisguise()
		local disguise = Volt:GetModule("Disguise")
		if not disguise then
			autoEnabledDisguise, savedDisguiseTarget = false, nil
			return
		end
		local target = disguise.Options and disguise.Options["Target"]
		if autoEnabledDisguise then
			autoEnabledDisguise = false
			disguise:SetEnabled(false)
		end
		if savedDisguiseTarget ~= nil then
			if target and Trim(target:Get()):lower() == "roblox" then
				target:Set(savedDisguiseTarget ~= "" and savedDisguiseTarget or Streamer.Real.Name, true)
			end
			savedDisguiseTarget = nil
		end
	end
	StreamerModule = SetB:CreateModule({
		Name = "Streamer Mode",
		Description = "Hides your name, user ID and avatar on the Account page and in game",
		HideFromArraylist = true,
		Callback = function(enabled)
			Streamer:SetEnabled(enabled)
			if enabled then
				if autoDisguise and autoDisguise.Value then
					StartAutoDisguise()
				end
			else
				StopAutoDisguise()
			end
		end,
	})
	StreamerModule:AddDropdown({
		Name = "Name Mode",
		Options = {"Random", "Custom"},
		Default = "Random",
		Callback = function(value)
			Streamer.NameMode = value
			if customDisplayOption then
				customDisplayOption:SetVisible(value == "Custom")
			end
			if customUserOption then
				customUserOption:SetVisible(value == "Custom")
			end
			if randomizeOption then
				randomizeOption:SetVisible(value == "Random")
			end
			Streamer:_syncHiding(true)
			Streamer:_notify()
		end,
	})
	customDisplayOption = StreamerModule:AddTextBox({
		Name = "Display Name",
		Description = "Shown instead of your display name",
		Placeholder = "Write a display name...",
		Callback = function(value)
			Streamer.CustomDisplay = value
			Streamer:_syncHiding(true)
			Streamer:_notify()
		end,
	})
	customUserOption = StreamerModule:AddTextBox({
		Name = "Username",
		Description = "Shown instead of your username",
		Placeholder = "Write a username...",
		Callback = function(value)
			Streamer.CustomUser = value
			Streamer:_syncHiding(true)
			Streamer:_notify()
		end,
	})
	randomizeOption = StreamerModule:AddButton({
		Name = "Randomize Names",
		Description = "Generates new random letters for the fake names",
		Callback = function()
			Streamer:Reroll()
		end,
	})
	StreamerModule:AddToggle({
		Name = "Hide Ingame Name",
		Description = "Also replaces your name in game UI, chat and your nametag",
		Default = true,
		Callback = function(value)
			Streamer.HideIngame = value
			Streamer:_syncHiding(true)
		end,
	})
	autoDisguise = StreamerModule:AddToggle({
		Name = "Auto Disguise",
		Description = "Turns the Disguise module on with Streamer Mode (Roblox avatar if no target is set)",
		Default = true,
	})
	customDisplayOption:SetVisible(false)
	customUserOption:SetVisible(false)

	local Config = SetB:CreateModule({
		Name = "Config",
		Description = "Profile behaviour",
		AlwaysOn = true,
	})
	Config:AddButton({
		Name = "Reset To Defaults",
		Callback = function()
			Volt:ResetToDefaults()
		end,
	})

	local arraylistModule = OvA:CreateModule({
		Name = "Arraylist",
		Description = "Enabled modules list. Drag it from the Text GUI handle while the menu is open",
		Default = false,
		HideFromArraylist = true,
		NoBind = true,
		Callback = function(value)
			Arraylist.Settings.Enabled = value
			Arraylist:Refresh()
			Arraylist:SetEditing(Volt.Visible and value)
		end,
	})
	local function ALOption(key)
		return function(value)
			Arraylist.Settings[key] = value
			Arraylist:Refresh()
		end
	end
	Arraylist._module = arraylistModule

	arraylistModule:AddHeader({
		Name = "Content"
	})
	arraylistModule:AddToggle({
		Name = "Watermark",
		Description = "VOLT logo above the list, only while Arraylist is on",
		Default = false,
		Callback = function(value)
			Volt:SetWatermark(value)
		end,
	})
	local watermarkColorOption, watermarkGradientOption, watermarkGradientSpeedOption
	arraylistModule:AddDropdown({
		Name = "Watermark Color Mode",
		Options = {"Theme", "Gradient", "Custom"},
		Default = "Theme",
		Callback = function(value)
			Arraylist.Settings.WatermarkColorMode = value
			if watermarkColorOption then
				watermarkColorOption:SetVisible(value == "Custom")
			end
			if watermarkGradientOption then
				watermarkGradientOption:SetVisible(value == "Gradient")
			end
			if watermarkGradientSpeedOption then
				watermarkGradientSpeedOption:SetVisible(value == "Gradient")
			end
			Arraylist:Refresh()
		end,
	})
	watermarkColorOption = arraylistModule:AddColorPicker({
		Name = "Watermark Color",
		Default = Volt.Accent,
		Callback = function(color)
			Arraylist.Settings.WatermarkColor = color
			Arraylist:Refresh()
		end,
	})
	watermarkColorOption:SetVisible(false)
	watermarkGradientOption = arraylistModule:AddColorPicker({
		Name = "Watermark Gradient Color",
		Default = Color3.fromRGB(140, 180, 255),
		Callback = function(color)
			Arraylist.Settings.WatermarkGradientColor = color
			Arraylist:Refresh()
		end,
	})
	watermarkGradientOption:SetVisible(false)
	watermarkGradientSpeedOption = arraylistModule:AddSlider({
		Name = "Watermark Gradient Speed",
		Min = 0,
		Max = 10,
		Default = 3,
		Step = 0.1,
		Decimals = 1,
		Callback = ALOption("WatermarkGradientSpeed"),
	})
	watermarkGradientSpeedOption:SetVisible(false)
	arraylistModule:AddToggle({
		Name = "Suffixes",
		Default = true,
		Callback = ALOption("Suffix"),
	})
	arraylistModule:AddDropdown({
		Name = "Suffix Format",
		Description = "Show the suffix by itself, after the module, or in brackets",
		Options = {"Suffix Only", "Module Suffix", "Module [Suffix]"},
		Default = "Module Suffix",
		Callback = ALOption("SuffixFormat"),
	})
	arraylistModule:AddToggle({
		Name = "Lowercase",
		Default = false,
		Callback = ALOption("Lowercase"),
	})
	arraylistModule:AddDropdown({
		Name = "Sort",
		Options = {"Length", "Alphabetical"},
		Default = "Length",
		Callback = ALOption("Sort"),
	})
	arraylistModule:AddTextList({
		Name = "Hidden Modules",
		Icon = "blockedicon",
		Description = "Modules listed here will not show in the Arraylist",
		Placeholder = "Module name...",
		Callback = function(list)
			local set = {}
			for _, name in ipairs(list) do
				set[tostring(name):lower()] = true
			end
			Arraylist.Settings.Hidden = set
			Arraylist:Refresh()
		end,
	})

	arraylistModule:AddHeader({
		Name = "Style"
	})
	arraylistModule:AddDropdown({
		Name = "Outline",
		Options = Arraylist.StyleOrder,
		Default = "Side Bar",
		Callback = ALOption("Outline"),
	})
	arraylistModule:AddSlider({
		Name = "Background",
		Min = 0,
		Max = 1,
		Default = 0.5,
		Decimals = 2,
		Callback = ALOption("Background"),
	})
	local backgroundColorOption
	arraylistModule:AddDropdown({
		Name = "Background Color Mode",
		Options = {"Black", "Theme", "Accent", "Custom"},
		Default = "Black",
		Callback = function(value)
			Arraylist.Settings.BackgroundColorMode = value
			if backgroundColorOption then
				backgroundColorOption:SetVisible(value == "Custom")
			end
			Arraylist:Refresh()
		end,
	})
	backgroundColorOption = arraylistModule:AddColorPicker({
		Name = "Background Color",
		Default = Color3.new(0, 0, 0),
		Callback = function(color)
			Arraylist.Settings.BackgroundColor = color
			Arraylist:Refresh()
		end,
	})
	backgroundColorOption:SetVisible(false)
	arraylistModule:AddSlider({
		Name = "Text Size",
		Min = 12,
		Max = 20,
		Default = 14,
		Step = 0.5,
		ExceedMax = true,
		Callback = ALOption("TextSize"),
	})

	arraylistModule:AddHeader({
		Name = "Color"
	})
	local alSpeed, alGrad, suffixColorOption
	arraylistModule:AddDropdown({
		Name = "Suffix Color Mode",
		Options = {"Default", "Module", "Theme", "Custom"},
		Default = "Default",
		Callback = function(value)
			Arraylist.Settings.SuffixColorMode = value
			if suffixColorOption then
				suffixColorOption:SetVisible(value == "Custom")
			end
			Arraylist:Refresh()
		end,
	})
	suffixColorOption = arraylistModule:AddColorPicker({
		Name = "Suffix Color",
		Default = Color3.fromRGB(150, 150, 150),
		Callback = function(color)
			Arraylist.Settings.SuffixColor = color
			Arraylist:Refresh()
		end,
	})
	suffixColorOption:SetVisible(false)
	arraylistModule:AddDropdown({
		Name = "Color Mode",
		Options = {"Accent", "Gradient", "Rainbow"},
		Default = "Accent",
		Callback = function(value)
			Arraylist.Settings.ColorMode = value
			if alSpeed then
				alSpeed:SetVisible(value ~= "Accent")
			end
			if alGrad then
				alGrad:SetVisible(value == "Gradient")
			end
			Arraylist:Refresh()
		end,
	})
	alSpeed = arraylistModule:AddSlider({
		Name = "Color Speed",
		Min = 1,
		Max = 10,
		Default = 3,
		Step = 0.1,
		ExceedMax = true,
		Callback = ALOption("ColorSpeed"),
	})
	alGrad = arraylistModule:AddColorPicker({
		Name = "Gradient Color",
		Default = Color3.fromRGB(140, 180, 255),
		Callback = function(color)
			Arraylist.Settings.GradColor = color
		end,
	})
	alSpeed:SetVisible(false)
	alGrad:SetVisible(false)

	local tabGuiModule = OvB:CreateModule({
		Name = "Tab GUI",
		Description = "Arrow-key tab menu. Drag it from the Tab GUI handle while the menu is open",
		HideFromArraylist = true,
		Callback = function(value)
			TabGui:SetEnabled(value)
		end,
	})
	TabGui._module = tabGuiModule
	local function TGOption(key)
		return function(value)
			TabGui.Settings[key] = value
			TabGui:ApplySettings()
		end
	end
	tabGuiModule:AddHeader({
		Name = "Look"
	})
	tabGuiModule:AddSlider({
		Name = "Background",
		Min = 0,
		Max = 1,
		Default = 0.25,
		Decimals = 2,
		Callback = TGOption("Background"),
	})
	tabGuiModule:AddHeader({
		Name = "Input"
	})
	tabGuiModule:AddToggle({
		Name = "Block Game Input",
		Default = true,
		Callback = TGOption("BlockInput"),
	})
	tabGuiModule:AddToggle({
		Name = "Wrap Around",
		Default = true,
		Callback = TGOption("Wrap"),
	})

	Connect(UserInputService.InputBegan, function(input, gameProcessed)
		if Volt._listening or gameProcessed then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		if input.KeyCode == Volt.MenuKey then
			Volt:Toggle()
			return
		end
		if Volt.Visible then
			return
		end
		for _, module in ipairs(Volt.ModuleList) do
			local bind = module.Bind
			if bind and bind.Value and bind.Value == input.KeyCode then
				module:Toggle()
			end
		end
	end)

	if UserInputService.TouchEnabled then
		local menuButton = New("TextButton", {
			Position = UDim2.fromOffset(12, 104),
			Size = UDim2.fromOffset(44, 44),
			BackgroundColor3 = Theme.Window,
			BorderSizePixel = 0,
			Text = tostring(Volt.Name):sub(1, 1),
			TextColor3 = Volt.Accent,
			Font = Theme.FontBold,
			TextSize = 20,
			AutoButtonColor = false,
			Parent = Hud,
		})
		Corner(menuButton, 10)
		Stroke(menuButton, Theme.Stroke, 0.2)
		BindProp(menuButton, "TextColor3")
		menuButton.MouseButton1Click:Connect(function()
			Volt:Toggle()
		end)
	end

	function Window:_setOpen(state)
		Window._tok = (Window._tok or 0) + 1
		local token = Window._tok
		Arraylist:SetEditing(state and Arraylist.Settings.Enabled)
		TabGui:SetEditing(state)
		SinkGameInput(state and Volt.BlockInput)
		if state then
			Root.Visible = true
			Dim.Visible = true
			Dim.BackgroundTransparency = 1
			Tween(Dim, 0.35, {BackgroundTransparency = Volt._dimT})
			Bar.Position = UDim2.new(0.5, 0, 0, -50)
			Tween(Bar, 0.45, {Position = UDim2.new(0.5, 0, 0, 14)}, Enum.EasingStyle.Quint)
			Window._animating = true
			task.delay(0.4, function()
				if Volt.Visible then
					Shine(logo, {Duration = 0.8})
				end
			end)
			PanelsAnimate(true)
			task.delay(0.7, function()
				if Window._tok == token then
					Window._animating = false
				end
			end)
		else
			HubHide(false)
			PanelsAnimate(false)
			Tween(Dim, 0.25, {BackgroundTransparency = 1})
			Tween(Bar, 0.25, {Position = UDim2.new(0.5, 0, 0, -50)}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.3, function()
				if Window._tok == token then
					Root.Visible = false
					Dim.Visible = false
				end
			end)
		end
	end

	function Window:Ready(opts2)
		opts2 = opts2 or {}
		EnsureFolders()
		local list = Store.List()
		local target = Store.GetAutoload()
		if not (target and Store.Read(target)) then
			target = (table.find(list, "default") and "default") or list[1] or "default"
		end
		if Store.Read(target) then
			Volt:LoadProfile(target, true)
		else
			Volt.Profile = target
			Volt._loading = true
			Volt:ApplyGlobalTheme()
			Volt._loading = false
			Store.Write(target, Volt:GetConfig())
			Store.SetAutoload(target)
			Volt:_profilesChanged()
		end
		Volt._ready = true
		Friends:Load()
		Blacklist:Load()
		Window.RebuildProfiles()
		Window:Relayout()
		task.spawn(function()
			task.wait(0.35)
			Shine(ALLogo, {Duration = 1.1})
			task.wait(2.4)
			Shine(ALLogo, {Duration = 1.1})
			while Gui.Parent do
				task.wait(14)
				if Gui.Parent and ALLogoFrame.Visible then
					Shine(ALLogo, {Duration = 1.1})
				end
			end
		end)
		if opts2.OpenOnLoad then
			Volt:Toggle(true)
		end
		Volt:Notify({
			Title = Volt.Name,
			Text = "Loaded profile '" .. tostring(Volt.Profile) .. "'. Press " .. Volt.MenuKey.Name .. " to open.",
			Type = "Info",
			Duration = 6,
			Force = true,
		})
		task.delay(3, function()
			Volt.Quiet = false
		end)
	end

	Window.RebuildProfiles()
	return Window
end

function Volt:Uninject()
	if self._unloaded then
		return
	end
	if self._ready and self.Profile then
		pcall(function()
			self:SaveProfile(self.Profile, true)
		end)
	end
	pcall(function()
		Friends:Save()
	end)
	pcall(function()
		Blacklist:Save()
	end)
	self:Unload()
	GlobalEnvironment.VoltCore = nil
	GlobalEnvironment.VoltKeyInfo = nil
end

function Volt:Reload()
	if self._unloaded then
		return
	end
	local base = self.Folder and tostring(self.Folder):match("^[^/\\]+") or "Volt"
	local path = "Volt/loader.lua"
	if type(isfile) == "function" and not isfile(path) then
		path = base .. "/loader.lua"
	end
	if self._ready and self.Profile then
		pcall(function()
			self:SaveProfile(self.Profile, true)
		end)
	end
	pcall(function()
		Friends:Save()
	end)
	pcall(function()
		Blacklist:Save()
	end)
	self:Unload()
	GlobalEnvironment.VoltCore = nil
	task.defer(function()
		task.wait(0.25)
		local callback
		local Source = GlobalEnvironment.VoltSource
		if Source and Source.Read then
			callback = Source.Read(path)
		else
			if type(loadfile) == "function" then
				local ok, result = pcall(loadfile, path)
				if ok and type(result) == "function" then
					callback = result
				end
			end
			if not callback then
				local ok, source = pcall(readfile, path)
				if ok and source then
					callback = loadstring(source, "@" .. path)
				end
			end
		end
		if callback then
			local ok, err = pcall(callback)
			if not ok then
				warn("Reload failed: " .. tostring(err))
			end
		else
			warn("Reload failed: could not read " .. path)
		end
	end)
end

function Volt:Unload()
	if self._unloaded then
		return
	end
	if self._ready and self.Profile then
		pcall(function()
			self:SaveProfile(self.Profile, true)
		end)
	end
	self._unloaded = true
	for _, callback in ipairs(self._unloadHooks) do
		pcall(callback)
	end
	pcall(function()
		TabGui:Destroy()
	end)
	for _, module in ipairs(self.ModuleList) do
		if module.Enabled and not module.AlwaysOn then
			pcall(function()
				module:SetEnabled(false)
			end)
		end
	end
	for _, connection in ipairs(self._connections) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	self._connections = {}
	self.Rainbow = false
	if type(shared) == "table" and type(shared.TargetHud) == "table" and type(shared.TargetHud.Destroy) == "function" then
		pcall(shared.TargetHud.Destroy)
	end
	pcall(function()
		Blur:Destroy()
	end)
	pcall(function()
		Gui:Destroy()
	end)
	if GlobalEnvironment.VoltLib == self then
		GlobalEnvironment.VoltLib = nil
	end
end

GlobalEnvironment.VoltLib = Volt
return Volt
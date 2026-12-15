local core = ...
local Volt = core.Volt
local Targeting = shared.TargetHud
assert(Targeting, "shared.TargetHud is missing, handlers/Targeting.lua did not load")

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Theme = Volt.Theme
local Hud = Volt.Hud
local localPlayer = Players.LocalPlayer

local Black = Color3.fromRGB(8, 8, 10)
local Track = Color3.fromRGB(26, 26, 32)
local Line = Color3.fromRGB(38, 38, 48)
local Red = Color3.fromRGB(255, 92, 100)
local Green = Color3.fromRGB(80, 220, 130)

local layouts = {
	Full = {
		w = 256,
		h = 82,
		avatar = 52,
		ax = 10,
		ay = 15,
		nameY = 10,
		userY = 27,
		barY = 50,
		barH = 7,
		hpY = 61,
	},
	Slim = {
		w = 206,
		h = 62,
		avatar = 0,
		ax = 8,
		ay = 9,
		nameY = 8,
		userY = 24,
		barY = 42,
		barH = 5,
		hpY = 51,
	},
}

local config = {
	Style = "Full",
	Avatar = true,
	Username = true,
	Distance = true,
	ColorMode = "Theme",
	Custom = Color3.fromRGB(255, 255, 255),
	Secondary = Color3.fromRGB(190, 90, 255),
	Speed = 3,
	BarColor = "Theme",
	Background = 0.15,
	Scale = 1,
	Animations = true,
	Smoothing = 5,
	OffX = 0,
	OffY = 0,
	HideDelay = 0.4,
	Outline = "Top Line",
	Locked = false,
	Mode = "Normal",
	Side3D = "Right",
	Offset3D = 3,
	Height3D = 0.6,
	DistScale3D = true,
	HealthBar = false,
	HealthBarColor = "Health",
	BarOffset = 2.2,
	BarLift = 0.9,
}

local styles = {
	["None"] = {},
	["Top Line"] = {top = true},
	["Underline"] = {bottom = true},
	["Side Bar"] = {left = true},
	["Inner Bar"] = {right = true},
	["Both Sides"] = {left = true, right = true},
	["Outline"] = {border = true},
}
local styleOrder = {"None", "Top Line", "Underline", "Side Bar", "Inner Bar", "Both Sides", "Outline"}

local HudX = 250

local hudLift = 0

local function basePosition()
	return UDim2.new(0, HudX + config.OffX, 0.5, config.OffY + hudLift)
end

local interface, targets, hudOption
local shown = false
local shownPlayer, shownHealth, shownFrac, trailFrac, lastFrac, lastHit = nil, 0, 1, 1, 1, 0
local lostAt
local lastText = {}
local lastCol = {}

local function tween(object, duration, props, style, direction)
	if duration <= 0 then
		for key, value in pairs(props) do
			object[key] = value
		end
		return
	end
	TweenService:Create(object, TweenInfo.new(duration, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out), props):Play()
end

local function make(class, props)
	local instance = Instance.new(class)
	local parent
	for key, value in pairs(props) do
		if key == "Parent" then
			parent = value
		else
			instance[key] = value
		end
	end
	instance.Parent = parent
	return instance
end

local function text(parent, str, size, color, font, props)
	local label = make("TextLabel", {
		BackgroundTransparency = 1,
		Text = str,
		TextSize = size,
		TextColor3 = color,
		Font = font or Theme.FontMed,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = parent,
	})
	for key, value in pairs(props or {}) do
		label[key] = value
	end
	return label
end

local function colorAt(position)
	local mode = config.ColorMode
	if mode == "Rainbow" then
		return Color3.fromHSV((os.clock() * 0.05 * config.Speed + position * 0.25) % 1, 0.75, 1)
	elseif mode == "Gradient" then
		local wave = (math.sin(os.clock() * config.Speed * 0.5 + position * 2) + 1) / 2
		return Volt.Accent:Lerp(config.Secondary, wave)
	elseif mode == "Custom" then
		return config.Custom
	end
	return Volt.Accent
end

local HealthRed, HealthOrange, HealthGreen = Color3.fromRGB(255, 72, 72), Color3.fromRGB(255, 176, 52), Color3.fromRGB(72, 224, 124)
local function healthColor(frac)
	frac = math.clamp(frac, 0, 1)
	if frac < 0.5 then
		return HealthRed:Lerp(HealthOrange, frac / 0.5)
	end
	return HealthOrange:Lerp(HealthGreen, (frac - 0.5) / 0.5)
end

local function destroyUi()
	if interface then
		interface.wrap:Destroy()
	end
	interface = nil
	lastText, lastCol = {}, {}
end

local function setText(key, label, value)
	if not label then
		return
	end
	if lastText[key] ~= value then
		lastText[key] = value
		label.Text = value
	end
end

local function guiParent()
	local ok, gui = pcall(function()
		return (gethui and gethui()) or game:GetService("CoreGui")
	end)
	if ok and gui then
		return gui
	end
	return localPlayer:WaitForChild("PlayerGui")
end

local function studsSide()
	local side = config.Side3D == "Left" and -1 or 1
	return Vector3.new(side * config.Offset3D, config.Height3D, 0)
end

local function studsBar(yOff)
	local side = config.Side3D == "Left" and 1 or -1
	return Vector3.new(side * config.BarOffset, (yOff or 0) + config.BarLift, 0)
end

local function characterExtents(root)
	local character = root and root.Parent
	if character and character:IsA("Model") then
		local head = character:FindFirstChild("Head")
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if head and head:IsA("BasePart") and humanoid then
			local top = head.Position.Y + head.Size.Y / 2
			local bottom = root.Position.Y - root.Size.Y / 2 - (humanoid.HipHeight > 0 and humanoid.HipHeight or 2)
			if top - bottom > 1 then
				return math.clamp(top - bottom, 3, 9), (top + bottom) / 2 - root.Position.Y
			end
		end
		local ok, cframe, size = pcall(character.GetBoundingBox, character)
		if ok and cframe and size then
			return math.clamp(size.Y, 3, 9), cframe.Position.Y - root.Position.Y
		end
	end
	return 5, 0
end

local function popup3D(hud, amount)
	if not hud.holder then
		return
	end
	local label = make("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		ZIndex = 8,
		Position = UDim2.fromOffset(hud.cardCx + math.random(-30, 30), -2),
		Size = UDim2.fromOffset(70, 18),
		Text = "-" .. math.floor(amount + 0.5),
		TextColor3 = Red,
		Font = Theme.FontBold,
		TextSize = 16,
		TextStrokeTransparency = 0.5,
		Parent = hud.holder,
	})
	tween(label, 0.85, {
		Position = label.Position - UDim2.fromOffset(0, 28),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}, Enum.EasingStyle.Quad)
	task.delay(0.9, function()
		label:Destroy()
	end)
end

local function healthBar(parent, hud, position, size, tickCount)
	hud.track = make("Frame", {
		Position = position,
		Size = size,
		BackgroundColor3 = Track,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = parent,
	})
	make("UICorner", {
		CornerRadius = UDim.new(1, 0),
		Parent = hud.track,
	})
	hud.trail = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(235, 235, 245),
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		Parent = hud.track,
	})
	make("UICorner", {
		CornerRadius = UDim.new(1, 0),
		Parent = hud.trail,
	})
	hud.fill = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 2,
		ClipsDescendants = true,
		Parent = hud.track,
	})
	make("UICorner", {
		CornerRadius = UDim.new(1, 0),
		Parent = hud.fill,
	})
	hud.fillGrad = make("UIGradient", {Parent = hud.fill})
	hud.shimmer = make("Frame", {
		Size = UDim2.fromScale(0.35, 1),
		Position = UDim2.fromScale(-0.5, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = hud.fill,
	})
	make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = hud.shimmer,
	})
	for index = 1, tickCount - 1 do
		make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(index / tickCount, 0),
			Size = UDim2.new(0, 1, 1, 0),
			BackgroundColor3 = Black,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			ZIndex = 4,
			Parent = hud.track,
		})
	end
end

local function fx3D(hud, deltaTime, info, now, frac)
	local startColor = colorAt(0)
	if hud.node then
		hud.node.BackgroundColor3 = startColor
		hud.nodeRing.Color = startColor
		hud.link.BackgroundColor3 = startColor
	end
	if hud.avStroke then
		hud.avStroke.Color = startColor
	end
	hud.shimmerT = ((hud.shimmerT or 0) + deltaTime * 0.5) % 2.4
	hud.shimmer.Position = UDim2.fromScale(hud.shimmerT - 0.5, 0)
	if config.DistScale3D then
		hud.distScale.Scale = math.clamp(1.15 - info.Distance / 70, 0.7, 1.05)
	else
		hud.distScale.Scale = 1
	end
	if hud.lastHp and info.Health < hud.lastHp - 0.4 then
		popup3D(hud, hud.lastHp - info.Health)
		hud.flash.BackgroundTransparency = 0.78
		tween(hud.flash, 0.35, {BackgroundTransparency = 1})
	end
	hud.lastHp = info.Health
	if frac < 0.3 then
		hud.stroke.Color = Line:Lerp(Red, (math.sin(now * 8) + 1) / 2)
	else
		hud.stroke.Color = Line
	end
end

local function build3D()
	local Width, Height, SideWidth = 224, 66, 26
	local right = config.Side3D ~= "Left"
	local hasAvatar = config.Avatar
	local avatarSize, avatarX = 40, 12
	local textX = hasAvatar and (avatarX + avatarSize + 10) or 14
	local hud = {
		billboard = true,
		hasAvatar = hasAvatar,
		studs = studsSide,
	}
	hud.cardCx = right and (SideWidth + Width / 2) or (Width / 2)

	hud.wrap = make("BillboardGui", {
		Name = "VoltTargetHud3D",
		AlwaysOnTop = true,
		LightInfluence = 0,
		ResetOnSpawn = false,
		Active = false,
		Size = UDim2.fromOffset(Width + SideWidth, Height + 44),
		SizeOffset = Vector2.new(right and 0.5 or -0.5, 0),
		StudsOffset = studsSide(),
		Parent = guiParent(),
	})
	hud.holder = make("Frame", {
		AnchorPoint = Vector2.new(right and 0 or 1, 0.5),
		Position = UDim2.new(right and 0 or 1, 0, 0.5, 0),
		Size = UDim2.fromOffset(Width + SideWidth, Height),
		BackgroundTransparency = 1,
		Parent = hud.wrap,
	})
	hud.distScale = make("UIScale", {Parent = hud.holder})

	local nodeX = right and 5 or (Width + SideWidth - 5)
	hud.link = make("Frame", {
		AnchorPoint = Vector2.new(right and 0 or 1, 0.5),
		Position = UDim2.new(0, nodeX, 0.5, 0),
		Size = UDim2.fromOffset(SideWidth, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = hud.holder,
	})
	make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, 0.9)
		}),
		Rotation = right and 0 or 180,
		Parent = hud.link,
	})
	local nodeHalo = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, nodeX, 0.5, 0),
		Size = UDim2.fromOffset(15, 15),
		BackgroundTransparency = 1,
		Parent = hud.holder,
	})
	make("UICorner", {
		CornerRadius = UDim.new(1, 0),
		Parent = nodeHalo,
	})
	hud.nodeRing = make("UIStroke", {
		Thickness = 1,
		Transparency = 0.55,
		Color = Color3.new(1, 1, 1),
		Parent = nodeHalo,
	})
	hud.node = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, nodeX, 0.5, 0),
		Size = UDim2.fromOffset(7, 7),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = hud.holder,
	})
	make("UICorner", {
		CornerRadius = UDim.new(1, 0),
		Parent = hud.node,
	})

	hud.root = make("CanvasGroup", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(hud.cardCx, Height / 2),
		Size = UDim2.fromOffset(Width, Height),
		BackgroundColor3 = Black,
		BackgroundTransparency = config.Background,
		BorderSizePixel = 0,
		GroupTransparency = shown and 0 or 1,
		Visible = shown,
		Parent = hud.holder,
	})
	make("UICorner", {
		CornerRadius = UDim.new(0, 8),
		Parent = hud.root,
	})
	hud.stroke = make("UIStroke", {
		Color = Line,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = hud.root,
	})
	hud.scale = make("UIScale", {
		Scale = shown and config.Scale or config.Scale * 0.9,
		Parent = hud.root,
	})
	hud.grads = {}

	local edge = make("Frame", {
		AnchorPoint = Vector2.new(right and 0 or 1, 0),
		Position = UDim2.fromScale(right and 0 or 1, 0),
		Size = UDim2.new(0, 2, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = hud.root,
	})
	hud.grads[#hud.grads + 1] = make("UIGradient", {
		Rotation = 90,
		Parent = edge,
	})

	if hasAvatar then
		hud.avatarFrame = make("Frame", {
			Position = UDim2.fromOffset(avatarX, 8),
			Size = UDim2.fromOffset(avatarSize, avatarSize),
			BackgroundColor3 = Track,
			BorderSizePixel = 0,
			Parent = hud.root,
		})
		make("UICorner", {
			CornerRadius = UDim.new(1, 0),
			Parent = hud.avatarFrame,
		})
		hud.avStroke = make("UIStroke", {
			Color = Color3.new(1, 1, 1),
			Thickness = 1.5,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = hud.avatarFrame,
		})
		hud.avatar = make("ImageLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ScaleType = Enum.ScaleType.Crop,
			Parent = hud.avatarFrame,
		})
		make("UICorner", {
			CornerRadius = UDim.new(1, 0),
			Parent = hud.avatar,
		})
	end

	local side = 64
	hud.name = text(hud.root, "", 14, Theme.Text, Theme.FontBold, {
		Position = UDim2.fromOffset(textX, 9),
		Size = UDim2.new(1, -textX - side, 0, 16),
	})
	hud.user = text(hud.root, "", 11, Theme.SubText, Theme.Font, {
		Position = UDim2.fromOffset(textX, 26),
		Size = UDim2.new(1, -textX - side, 0, 13),
	})
	hud.dist = text(hud.root, "", 11, Theme.SubText, Theme.FontMed, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 10),
		Size = UDim2.fromOffset(side, 14),
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	healthBar(hud.root, hud, UDim2.fromOffset(textX, 46), UDim2.new(1, -textX - 14, 0, 6), 4)

	hud.hp = text(hud.root, "", 10, Theme.SubText, Theme.FontMed, {
		Position = UDim2.fromOffset(textX, 53),
		Size = UDim2.new(0.6, -textX, 0, 11),
	})
	hud.pct = text(hud.root, "", 10, Theme.Text, Theme.FontBold, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 53),
		Size = UDim2.fromOffset(60, 11),
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	hud.flash = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 9,
		Parent = hud.root,
	})

	hud.fx = function(deltaTime, info, now, frac)
		fx3D(hud, deltaTime, info, now, frac)
	end
	interface = hud
end

local function buildNormal()
	local layout = layouts[config.Style] or layouts.Full
	local hasAvatar = config.Avatar and layout.avatar > 0
	local textX = hasAvatar and (layout.ax + layout.avatar + 10) or 12
	local hud = {
		layout = layout,
		hasAvatar = hasAvatar,
	}

	hud.wrap = make("Frame", {
		Name = "VoltTargetHud",
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 1,
		Position = basePosition(),
		Size = UDim2.fromOffset(layout.w, layout.h),
		Parent = Hud,
	})
	hud.root = make("CanvasGroup", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Black,
		BackgroundTransparency = config.Background,
		BorderSizePixel = 0,
		GroupTransparency = shown and 0 or 1,
		Visible = shown,
		Parent = hud.wrap,
	})
	make("UICorner", {
		CornerRadius = UDim.new(0, 6),
		Parent = hud.root,
	})
	hud.line = make("UIStroke", {
		Color = Line,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = hud.root,
	})
	hud.scale = make("UIScale", {
		Scale = shown and config.Scale or config.Scale * 0.92,
		Parent = hud.root,
	})

	local style = styles[config.Outline] or styles["Top Line"]
	hud.grads = {}
	local function bar(size, anchor, position, vertical, enabled)
		local frame = make("Frame", {
			Size = size,
			AnchorPoint = anchor,
			Position = position,
			BorderSizePixel = 0,
			BackgroundColor3 = Color3.new(1, 1, 1),
			Visible = enabled == true,
			ZIndex = 3,
			Parent = hud.root,
		})
		hud.grads[#hud.grads + 1] = make("UIGradient", {
			Rotation = vertical and 90 or 0,
			Parent = frame,
		})
		return frame
	end
	hud.top = bar(UDim2.new(1, 0, 0, 2), Vector2.new(0, 0), UDim2.fromScale(0, 0), false, style.top)
	hud.bottom = bar(UDim2.new(1, 0, 0, 2), Vector2.new(0, 1), UDim2.fromScale(0, 1), false, style.bottom)
	hud.left = bar(UDim2.new(0, 2, 1, 0), Vector2.new(0, 0), UDim2.fromScale(0, 0), true, style.left)
	hud.right = bar(UDim2.new(0, 2, 1, 0), Vector2.new(1, 0), UDim2.fromScale(1, 0), true, style.right)
	hud.border = make("UIStroke", {
		Color = Color3.new(1, 1, 1),
		Thickness = 2,
		Enabled = style.border == true,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = hud.root,
	})
	hud.grads[#hud.grads + 1] = make("UIGradient", {Parent = hud.border})

	if hasAvatar then
		hud.avatarFrame = make("Frame", {
			Position = UDim2.fromOffset(layout.ax, layout.ay),
			Size = UDim2.fromOffset(layout.avatar, layout.avatar),
			BackgroundColor3 = Track,
			BorderSizePixel = 0,
			Parent = hud.root,
		})
		make("UICorner", {
			CornerRadius = UDim.new(0, 5),
			Parent = hud.avatarFrame,
		})
		make("UIStroke", {
			Color = Line,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = hud.avatarFrame,
		})
		hud.avatar = make("ImageLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ScaleType = Enum.ScaleType.Crop,
			Parent = hud.avatarFrame,
		})
		make("UICorner", {
			CornerRadius = UDim.new(0, 5),
			Parent = hud.avatar,
		})
	end

	local side = 74
	hud.name = text(hud.root, "", 14, Theme.Text, Theme.FontBold, {
		Position = UDim2.fromOffset(textX, layout.nameY),
		Size = UDim2.new(1, -textX - side, 0, 16),
	})
	hud.user = text(hud.root, "", 11, Theme.SubText, Theme.Font, {
		Position = UDim2.fromOffset(textX, layout.userY),
		Size = UDim2.new(1, -textX - side, 0, 13),
	})
	hud.dist = text(hud.root, "", 11, Theme.SubText, Theme.FontMed, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, layout.nameY + 1),
		Size = UDim2.fromOffset(side, 14),
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	local barX = textX
	hud.track = make("Frame", {
		Position = UDim2.fromOffset(barX, layout.barY),
		Size = UDim2.new(1, -barX - 12, 0, layout.barH),
		BackgroundColor3 = Track,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = hud.root,
	})
	make("UICorner", {
		CornerRadius = UDim.new(0, 3),
		Parent = hud.track,
	})
	hud.trail = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(230, 230, 238),
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		Parent = hud.track,
	})
	make("UICorner", {
		CornerRadius = UDim.new(0, 3),
		Parent = hud.trail,
	})
	hud.fill = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = hud.track,
	})
	make("UICorner", {
		CornerRadius = UDim.new(0, 3),
		Parent = hud.fill,
	})
	hud.fillGrad = make("UIGradient", {Parent = hud.fill})

	hud.hp = text(hud.root, "", 10, Theme.SubText, Theme.FontMed, {
		Position = UDim2.fromOffset(barX, layout.hpY),
		Size = UDim2.new(0.6, -barX, 0, 12),
	})
	hud.pct = text(hud.root, "", 10, Theme.Text, Theme.FontBold, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, layout.hpY),
		Size = UDim2.fromOffset(60, 12),
		TextXAlignment = Enum.TextXAlignment.Right,
	})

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
			config.OffX = math.clamp(math.floor(offX + delta.X + 0.5), -240, 1700)
			config.OffY = math.clamp(math.floor(offY + delta.Y + 0.5), -600, 600)
			hud.wrap.Position = basePosition()
		end)
		local stop
		stop = UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			move:Disconnect()
			stop:Disconnect()
			if targets then
				targets.Options["Offset X"]:Set(config.OffX, true)
				targets.Options["Offset Y"]:Set(config.OffY, true)
			end
		end)
	end
	hud.root.InputBegan:Connect(beginDrag)

	hud.handle = Volt:CreateHandle({
		Title = "Target HUD",
		Parent = hud.wrap,
		Locked = config.Locked,
		Lift = true,
		OnLift = function(offset)
			hudLift = offset
			if hud.wrap.Parent then
				hud.wrap.Position = basePosition()
			end
		end,
		OnLock = function(locked)
			config.Locked = locked
			if targets and targets.Options["Locked"] then
				targets.Options["Locked"]:Set(locked, true)
			end
		end,
		OnDots = function()
			if targets and Volt.Window then
				Volt.Window:Teleport(targets)
			end
		end,
	})
	hud.handle.Container.AnchorPoint = Vector2.new(0, 1)
	hud.handle:SetOpen(Volt.Visible, true)
	hud.handle.Grab.InputBegan:Connect(beginDrag)
	hud.placeHandle = function()
		local over = math.max(0, (config.Scale - 1) * layout.h / 2)
		hud.handle.Container.Position = UDim2.new(0, -1, 0, -over)
	end
	hud.placeHandle()

	interface = hud
end

local bar

local function destroyBar()
	if bar then
		bar.wrap:Destroy()
	end
	bar = nil
end

local function buildHealthBar()
	destroyBar()
	local hud = {}
	hud.wrap = make("BillboardGui", {
		Name = "VoltTargetHealthBar",
		AlwaysOnTop = true,
		LightInfluence = 0,
		ResetOnSpawn = false,
		Active = false,
		Size = UDim2.fromScale(0.3, 5),
		StudsOffset = studsBar(0),
		Enabled = false,
		Parent = guiParent(),
	})
	hud.track = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(10, 10, 14),
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = hud.wrap,
	})
	make("UICorner", {
		CornerRadius = UDim.new(0.5, 0),
		Parent = hud.track,
	})
	hud.stroke = make("UIStroke", {
		Color = Line,
		Thickness = 1.2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = hud.track,
	})
	hud.trail = make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(240, 240, 250),
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
		Parent = hud.track,
	})
	make("UICorner", {
		CornerRadius = UDim.new(0.5, 0),
		Parent = hud.trail,
	})
	hud.fill = make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = hud.track,
	})
	make("UICorner", {
		CornerRadius = UDim.new(0.5, 0),
		Parent = hud.fill,
	})
	hud.grad = make("UIGradient", {
		Rotation = 90,
		Parent = hud.fill,
	})
	hud.fillGlow = make("UIStroke", {
		Color = Color3.new(1, 1, 1),
		Thickness = 1,
		Transparency = 0.55,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = hud.fill,
	})
	local sheen = make("Frame", {
		Position = UDim2.fromScale(0.16, 0),
		Size = UDim2.fromScale(0.2, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.78,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = hud.fill,
	})
	make("UICorner", {
		CornerRadius = UDim.new(0.5, 0),
		Parent = sheen,
	})
	for index = 1, 4 do
		make("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, index / 5),
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = Black,
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			ZIndex = 4,
			Parent = hud.track,
		})
	end
	hud.frac, hud.trailFrac, hud.lastFrac, hud.lastHit, hud.nextExt = 1, 1, 1, 0, 0
	bar = hud
end

local function barStep(deltaTime, info)
	if not (config.HealthBar and targets and targets.Enabled) then
		if bar then
			destroyBar()
		end
		return
	end
	if not bar then
		buildHealthBar()
	end
	local hud = bar
	local now = os.clock()
	if not info then
		hud.lostAt = hud.lostAt or now
		if now - hud.lostAt > config.HideDelay then
			hud.wrap.Enabled = false
			hud.player = nil
		end
		return
	end
	hud.lostAt = nil
	if hud.wrap.Adornee ~= info.Root then
		hud.wrap.Adornee = info.Root
	end
	local target = info.HealthPercent
	if hud.player ~= info.Player then
		hud.player = info.Player
		hud.frac, hud.trailFrac, hud.lastFrac = target, target, target
	end
	hud.wrap.Enabled = true
	if now >= hud.nextExt then
		hud.nextExt = now + 0.25
		local height, yOff = characterExtents(info.Root)
		hud.wrap.Size = UDim2.fromScale(0.3, height)
		hud.wrap.StudsOffset = studsBar(yOff)
	end

	local speed = config.Animations and config.Smoothing * 1.6 or 1000
	hud.frac = hud.frac + (target - hud.frac) * (1 - math.exp(-deltaTime * speed))
	if target < hud.lastFrac - 0.001 then
		hud.lastHit = now
	end
	hud.lastFrac = target
	if hud.trailFrac < hud.frac then
		hud.trailFrac = hud.frac
	elseif now - hud.lastHit > 0.45 then
		hud.trailFrac = hud.trailFrac + (hud.frac - hud.trailFrac) * (1 - math.exp(-deltaTime * 2.2))
	end
	hud.fill.Size = UDim2.fromScale(1, math.clamp(hud.frac, 0, 1))
	hud.trail.Size = UDim2.fromScale(1, math.clamp(hud.trailFrac, 0, 1))

	local startColor, endColor
	if config.HealthBarColor == "Health" then
		local barColor = healthColor(hud.frac)
		startColor, endColor = barColor:Lerp(Color3.new(1, 1, 1), 0.22), barColor:Lerp(Color3.new(0, 0, 0), 0.18)
		hud.fillGlow.Color = barColor
	else
		startColor, endColor = colorAt(0), colorAt(1)
		hud.fillGlow.Color = startColor
	end
	if hud.c1 ~= startColor or hud.c2 ~= endColor then
		hud.c1, hud.c2 = startColor, endColor
		hud.grad.Color = ColorSequence.new(startColor, endColor)
	end
	hud.stroke.Color = target < 0.3 and Line:Lerp(Red, (math.sin(now * 8) + 1) / 2) or Line
end

local function build()
	destroyUi()
	if config.Mode == "3D" then
		return build3D()
	end
	return buildNormal()
end

local function setShown(visible)
	if visible == shown or not interface then
		return
	end
	shown = visible
	local hud = interface
	local duration = config.Animations and 0.28 or 0
	if visible then
		hud.root.Visible = true
	end
	tween(hud.root, duration, {GroupTransparency = visible and 0 or 1})
	tween(
		hud.scale,
		duration,
		{Scale = visible and config.Scale or config.Scale * 0.92},
		visible and Enum.EasingStyle.Back or Enum.EasingStyle.Quint
	)
	if not visible then
		task.delay(duration + 0.03, function()
			if not shown and interface == hud then
				hud.root.Visible = false
			end
		end)
	end
end

local function swap(info)
	if interface then
		interface.lastHp = nil
	end
	shownPlayer = info.Player
	shownHealth = info.Health
	shownFrac = info.HealthPercent
	trailFrac = shownFrac
	lastFrac = shownFrac
	if interface.avatar then
		interface.avatar.Image = info.IsNPC and "" or string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", info.UserId)
	end
	setText("name", interface.name, info.DisplayName)
	setText("user", interface.user, config.Username and (info.IsNPC and "NPC" or ("@" .. info.Name)) or "")
	if config.Animations and shown then
		interface.scale.Scale = config.Scale * 0.95
		tween(interface.scale, 0.35, {Scale = config.Scale}, Enum.EasingStyle.Back)
	end
end

local function paint(frac)
	local startColor, endColor = colorAt(0), colorAt(1)
	if lastCol.a ~= startColor or lastCol.b ~= endColor then
		lastCol.a, lastCol.b = startColor, endColor
		local seq = ColorSequence.new(startColor, endColor)
		for _, gradient in ipairs(interface.grads) do
			gradient.Color = seq
		end
	end
	local fromColor, toColor
	if config.BarColor == "Health" then
		fromColor = healthColor(frac)
		toColor = fromColor
	else
		fromColor, toColor = startColor, endColor
	end
	if lastCol.c ~= fromColor or lastCol.d ~= toColor then
		lastCol.c, lastCol.d = fromColor, toColor
		interface.fillGrad.Color = ColorSequence.new(fromColor, toColor)
	end
	return startColor
end


local function step(deltaTime, info)
	barStep(deltaTime, info)
	if not interface then
		return
	end
	if interface.handle then
		interface.handle:SetOpen(Volt.Visible)
	end
	local preview = false
	if not info and Volt.Visible and config.Mode == "Normal" then
		info = Targeting.Info(localPlayer)
		preview = info ~= nil
	end
	local now = os.clock()

	if info then
		lostAt = nil
		if info.Player ~= shownPlayer then
			swap(info)
		end
		if interface.billboard and interface.wrap.Adornee ~= info.Root then
			interface.wrap.Adornee = info.Root
		end
		setShown(true)

		local frac = info.HealthPercent
		local speed = config.Animations and config.Smoothing * 1.6 or 1000
		local alpha = 1 - math.exp(-deltaTime * speed)
		shownFrac = shownFrac + (frac - shownFrac) * alpha
		shownHealth = shownHealth + (info.Health - shownHealth) * alpha
		if frac < lastFrac - 0.001 then
			lastHit = now
		end
		lastFrac = frac
		if trailFrac < shownFrac then
			trailFrac = shownFrac
		elseif now - lastHit > 0.45 then
			trailFrac = trailFrac + (shownFrac - trailFrac) * (1 - math.exp(-deltaTime * 2.2))
		end
		interface.fill.Size = UDim2.fromScale(math.clamp(shownFrac, 0, 1), 1)
		interface.trail.Size = UDim2.fromScale(math.clamp(trailFrac, 0, 1), 1)

		setText("hp", interface.hp, string.format("%d / %d HP", math.floor(shownHealth + 0.5), math.floor(info.MaxHealth + 0.5)))
		setText("pct", interface.pct, string.format("%d%%", math.floor(shownFrac * 100 + 0.5)))
		setText("dist", interface.dist, config.Distance and string.format("%d studs", math.floor(info.Distance + 0.5)) or "")
		paint(frac)
		if interface.fx then
			interface.fx(deltaTime, info, now, frac)
		end
	else
		lostAt = lostAt or now
		if shown and now - lostAt > config.HideDelay then
			setShown(false)
			shownPlayer = nil
		end
		if shown then
			paint(shownFrac)
		end
	end
end

local function start()
	build()
end

local function stop()
	shown = false
	shownPlayer = nil
	lostAt = nil
	destroyUi()
	destroyBar()
end

targets = core.TargetsModule
assert(targets, "handlers/core/settings/Targets.lua did not load")

local function syncHud()
	local want = targets.Enabled and hudOption ~= nil and hudOption.Value == true
	if want then
		if not interface then
			start()
		end
	else
		shown = false
		shownPlayer = nil
		lostAt = nil
		destroyUi()
	end
	if not targets.Enabled then
		destroyBar()
	end
end

core.TargetsStep = step
table.insert(core.TargetsHooks, syncHud)

local function relayout()
	if interface then
		local wasShown = shown
		build()
		shown = wasShown
		if interface then
			interface.root.Visible = shown
			interface.root.GroupTransparency = shown and 0 or 1
		end
		shownPlayer = nil
	end
end

local function place3D()
	if interface and interface.billboard then
		interface.wrap.StudsOffset = interface.studs()
	end
	if bar then
		bar.wrap.StudsOffset = studsBar(select(2, characterExtents(bar.wrap.Adornee)))
	end
end

local optionStyle, optionOutline, optionAvatar, optionUser, optionDistance
local hdr3D, optionSide, optionOffset, optionHeight, optionScaleDistance
local hdrPosition, labelPosition, optionLocked

local optionBar, optionBarOffset, optionBarColor, optionBarLift

local function syncModeUi()
	local normal, card = config.Mode == "Normal", config.Mode == "3D"
	local function vis(option, visible)
		if option then
			option:SetVisible(visible)
		end
	end
	vis(optionStyle, normal)
	vis(optionOutline, normal)
	vis(hdr3D, card or config.HealthBar)
	vis(optionSide, card or config.HealthBar)
	vis(optionOffset, card)
	vis(optionHeight, card)
	vis(optionScaleDistance, card)
	vis(optionBarOffset, config.HealthBar)
	vis(optionBarLift, config.HealthBar)
	vis(optionBarColor, config.HealthBar)
	vis(hdrPosition, normal)
	vis(labelPosition, normal)
	vis(optionLocked, normal)
end

targets:AddHeader({
	Name = "TargetHUD"
})
hudOption = targets:AddToggle({
	Name = "TargetHUD",
	Description = "Shows the player inside your reach. Needs Targets turned on",
	Default = false,
	Callback = function()
		syncHud()
	end,
})
targets:AddDropdown({
	Name = "Mode",
	Description = "Normal is the screen HUD. 3D hangs a card beside the target",
	Options = {"Normal", "3D"},
	Default = "Normal",
	Callback = function(value)
		config.Mode = value == "3D" and "3D" or "Normal"
		syncModeUi()
		relayout()
	end,
})

targets:AddHeader({
	Name = "Health Bar"
})
optionBar = targets:AddToggle({
	Name = "Health Bar",
	Description = "A health-only bar on the other side of the player, as tall as the avatar. No name, no text",
	Default = false,
	Callback = function(value)
		config.HealthBar = value
		if not value then
			destroyBar()
		end
		syncModeUi()
	end,
})
optionBarColor = targets:AddDropdown({
	Name = "Health Bar Color",
	Description = "Health goes green, orange, red as it drops. Theme uses your accent colors",
	Options = {"Health", "Theme"},
	Default = "Health",
	Callback = function(value)
		config.HealthBarColor = value
	end,
})
optionBarOffset = targets:AddSlider({
	Name = "Bar Offset",
	Description = "How far the bar sits from the player, in studs",
	Min = 1,
	Max = 6,
	Default = 2.2,
	Decimals = 1,
	Callback = function(value)
		config.BarOffset = value
		place3D()
	end,
})
optionBarLift = targets:AddSlider({
	Name = "Bar Height",
	Description = "Raise or lower the bar next to the player, in studs",
	Min = -2,
	Max = 4,
	Default = 0.9,
	Decimals = 1,
	Callback = function(value)
		config.BarLift = value
		place3D()
	end,
})

targets:AddHeader({
	Name = "Content"
})
optionAvatar = targets:AddToggle({
	Name = "Avatar",
	Default = true,
	Callback = function(value)
		config.Avatar = value
		relayout()
	end,
})
optionUser = targets:AddToggle({
	Name = "Username",
	Default = true,
	Callback = function(value)
		config.Username = value
		lastText.user = nil
		shownPlayer = nil
	end,
})
optionDistance = targets:AddToggle({
	Name = "Distance",
	Default = true,
	Callback = function(value)
		config.Distance = value
	end,
})

targets:AddHeader({
	Name = "Style"
})
optionStyle = targets:AddDropdown({
	Name = "Style",
	Description = "Full card or slim card",
	Options = {"Full", "Slim"},
	Default = "Full",
	Callback = function(value)
		config.Style = value
		relayout()
	end,
})
optionOutline = targets:AddDropdown({
	Name = "Outline",
	Description = "Accent line style around the HUD, same as the arraylist",
	Options = styleOrder,
	Default = "Top Line",
	Callback = function(value)
		config.Outline = value
		lastCol = {}
		relayout()
	end,
})
targets:AddSlider({
	Name = "Background",
	Min = 0,
	Max = 1,
	Default = 0.15,
	Decimals = 2,
	Callback = function(value)
		config.Background = value
		if interface then
			interface.root.BackgroundTransparency = value
		end
	end,
})
targets:AddSlider({
	Name = "Scale",
	Min = 0.7,
	Max = 1.5,
	Default = 1,
	Decimals = 2,
	Callback = function(value)
		config.Scale = value
		if interface and shown then
			interface.scale.Scale = value
		end
		if interface and interface.placeHandle then
			interface.placeHandle()
		end
	end,
})

targets:AddHeader({
	Name = "Color"
})
local custom, secondary, speed
targets:AddDropdown({
	Name = "Color Mode",
	Options = {"Theme", "Gradient", "Rainbow", "Custom"},
	Default = "Theme",
	Callback = function(value)
		config.ColorMode = value
		if custom then
			custom:SetVisible(value == "Custom")
		end
		if secondary then
			secondary:SetVisible(value == "Gradient")
		end
		if speed then
			speed:SetVisible(value == "Gradient" or value == "Rainbow")
		end
	end,
})
custom = targets:AddColorPicker({
	Name = "Custom Color",
	Default = Color3.fromRGB(255, 255, 255),
	Callback = function(color)
		config.Custom = color
	end,
})
secondary = targets:AddColorPicker({
	Name = "Gradient Color",
	Default = Color3.fromRGB(190, 90, 255),
	Callback = function(color)
		config.Secondary = color
	end,
})
speed = targets:AddSlider({
	Name = "Color Speed",
	Min = 1,
	Max = 10,
	Default = 3,
	Callback = function(value)
		config.Speed = value
	end,
})
custom:SetVisible(false)
secondary:SetVisible(false)
speed:SetVisible(false)
targets:AddDropdown({
	Name = "Bar Color",
	Description = "Health colors the bar from green to red",
	Options = {"Theme", "Health"},
	Default = "Theme",
	Callback = function(value)
		config.BarColor = value
	end,
})

hdr3D = targets:AddHeader({
	Name = "3D"
})
optionSide = targets:AddDropdown({
	Name = "3D Side",
	Description = "Which side of the target the card sits on. The health bar takes the other side",
	Options = {"Right", "Left"},
	Default = "Right",
	Callback = function(value)
		config.Side3D = value
		if config.Mode == "3D" then
			relayout()
		end
		place3D()
	end,
})
optionOffset = targets:AddSlider({
	Name = "3D Offset",
	Description = "How far the card sits from the target, in studs",
	Min = 1,
	Max = 8,
	Default = 3,
	Decimals = 1,
	Callback = function(value)
		config.Offset3D = value
		place3D()
	end,
})
optionHeight = targets:AddSlider({
	Name = "3D Height",
	Description = "Height of the card relative to the target",
	Min = -2,
	Max = 4,
	Default = 0.6,
	Decimals = 1,
	Callback = function(value)
		config.Height3D = value
		place3D()
	end,
})
optionScaleDistance = targets:AddToggle({
	Name = "3D Distance Scale",
	Description = "Shrink the 3D card as the target gets further away",
	Default = true,
	Callback = function(value)
		config.DistScale3D = value
	end,
})

targets:AddHeader({
	Name = "Motion"
})
targets:AddToggle({
	Name = "Animations",
	Default = true,
	Callback = function(value)
		config.Animations = value
	end,
})
targets:AddSlider({
	Name = "Smoothing",
	Min = 1,
	Max = 10,
	Default = 5,
	Callback = function(value)
		config.Smoothing = value
	end,
})

hdrPosition = targets:AddHeader({
	Name = "Position"
})
labelPosition = targets:AddLabel({
	Name = "Drag hint",
	Text = "Drag the Target HUD by its handle while the menu is open",
})
optionLocked = targets:AddToggle({
	Name = "Locked",
	Description = "Stops the HUD from being dragged",
	Default = false,
	Callback = function(value)
		config.Locked = value
		if interface and interface.handle then
			interface.handle:SetLocked(value)
		end
	end,
})

local function place()
	if interface and not interface.billboard then
		interface.wrap.Position = basePosition()
	end
end
targets:AddSlider({
	Name = "Offset X",
	Min = -240,
	Max = 1700,
	Default = 0,
	Callback = function(value)
		config.OffX = value
		place()
	end,
}):SetVisible(false)
targets:AddSlider({
	Name = "Offset Y",
	Min = -600,
	Max = 600,
	Default = 0,
	Callback = function(value)
		config.OffY = value
		place()
	end,
}):SetVisible(false)

syncModeUi()

local sortStartX, sortStartY
Volt:OnSortUI(function(alpha)
	alpha = alpha or 1
	if alpha <= 0 or not sortStartX then
		sortStartX, sortStartY = targets.Options["Offset X"].Value, targets.Options["Offset Y"].Value
	end
	targets.Options["Offset X"]:Set(sortStartX * (1 - alpha))
	targets.Options["Offset Y"]:Set(sortStartY * (1 - alpha))
	if alpha >= 1 then
		sortStartX, sortStartY = nil, nil
	end
end)

Volt:OnUnload(function()
	stop()
	core.TargetsStep = nil
end)
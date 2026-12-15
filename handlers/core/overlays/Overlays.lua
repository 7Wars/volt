local core = ...

local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")

local Volt = core.Volt
local Theme = Volt.Theme
local Hud = Volt.Hud

local Black = Color3.fromRGB(8, 8, 10)
local Line = Color3.fromRGB(38, 38, 48)
local FontNames = {"GothamMedium", "Gotham", "GothamBold", "Ubuntu", "Code", "RobotoMono", "SourceSans"}

function core.CreateOverlay(options)
	local config = {
		Background = 0.15,
		AccentLine = true,
		AccentText = false,
		Font = "GothamMedium",
		OffsetX = 0,
		OffsetY = 0,
		Locked = false,
	}
	local overlay = {
		Config = config,
		Lift = 0,
		Inset = 0,
		MinimumWidth = options.Width or 110,
		Height = options.Height or 32,
	}
	local baseX = options.BaseX or 12
	local baseY = options.BaseY or -(60 + (options.Slot or 0) * 50)

	local function basePosition()
		return UDim2.new(0, baseX + config.OffsetX, 1, baseY + config.OffsetY + overlay.Lift)
	end

	local root = Instance.new("Frame")
	root.Name = "VoltOverlay"
	root.AnchorPoint = Vector2.new(0, 1)
	root.Position = basePosition()
	root.Size = UDim2.fromOffset(overlay.MinimumWidth, overlay.Height)
	root.BackgroundColor3 = Black
	root.BackgroundTransparency = options.Plain and 1 or config.Background
	root.BorderSizePixel = 0
	root.Visible = false
	root.Parent = Hud
	overlay.Root = root

	local accentLine
	if not options.Plain then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = root

		local stroke = Instance.new("UIStroke")
		stroke.Color = Line
		stroke.Thickness = 1
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = root

		accentLine = Instance.new("Frame")
		accentLine.Size = UDim2.new(1, 0, 0, 2)
		accentLine.BorderSizePixel = 0
		accentLine.BackgroundColor3 = Volt.Accent
		accentLine.ZIndex = 3
		accentLine.Parent = root
	end

	local label
	if options.Label ~= false then
		label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Text = options.Text or ""
		label.TextSize = options.TextSize or 14
		label.Font = Enum.Font[config.Font]
		label.TextColor3 = Theme.Text
		label.Parent = root
	end
	overlay.Label = label

	function overlay:Resize(width, height)
		self.Height = height or self.Height
		root.Size = UDim2.fromOffset(width, self.Height)
	end

	function overlay:SetText(text, force)
		if not label then
			return
		end
		if self.Text == text and not force then
			return
		end
		self.Text = text
		label.Text = text
		local ok, size = pcall(function()
			return TextService:GetTextSize(text, label.TextSize, label.Font, Vector2.new(1000, 100))
		end)
		local textWidth = ok and size.X or 60
		self:Resize(math.max(self.MinimumWidth, textWidth + 24 + self.Inset))
	end

	function overlay:SetInset(pixels)
		self.Inset = pixels
		if label then
			label.Position = UDim2.fromOffset(pixels, 0)
			label.Size = UDim2.new(1, -pixels, 1, 0)
		end
		if self.Text then
			self:SetText(self.Text, true)
		end
	end

	local module

	local function beginDrag(input)
		if not Volt.Visible or config.Locked then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local from = input.Position
		local startX = config.OffsetX
		local startY = config.OffsetY
		local move
		move = UserInputService.InputChanged:Connect(function(changed)
			if changed.UserInputType ~= Enum.UserInputType.MouseMovement and changed.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			local delta = changed.Position - from
			config.OffsetX = math.clamp(math.floor(startX + delta.X + 0.5), -400, 3000)
			config.OffsetY = math.clamp(math.floor(startY + delta.Y + 0.5), -2000, 400)
			root.Position = basePosition()
		end)
		local stop
		stop = UserInputService.InputEnded:Connect(function(ended)
			if ended.UserInputType ~= Enum.UserInputType.MouseButton1 and ended.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			move:Disconnect()
			stop:Disconnect()
			if module then
				module.Options["Offset X"]:Set(config.OffsetX, true)
				module.Options["Offset Y"]:Set(config.OffsetY, true)
			end
		end)
	end
	root.InputBegan:Connect(beginDrag)

	local handle = Volt:CreateHandle({
		Title = options.Name,
		Parent = root,
		Lift = true,
		OnLift = function(offset)
			overlay.Lift = offset
			root.Position = basePosition()
		end,
		Locked = config.Locked,
		OnLock = function(locked)
			config.Locked = locked
			if module and module.Options["Locked"] then
				module.Options["Locked"]:Set(locked, true)
			end
		end,
		OnDots = function()
			if module and Volt.Window then
				Volt.Window:Teleport(module)
			end
		end,
	})
	handle.Container.AnchorPoint = Vector2.new(0, 1)
	handle.Container.Position = UDim2.new(0, -1, 0, 0)
	handle.Grab.InputBegan:Connect(beginDrag)
	overlay.Handle = handle

	module = core.Overlays[3]:CreateModule({
		Name = options.Name,
		Description = options.Description,
		Default = false,
		HideFromArraylist = true,
		Callback = function(enabled)
			root.Visible = enabled
			if enabled then
				handle:SetOpen(Volt.Visible, true)
			end
			if options.OnEnabled then
				options.OnEnabled(overlay, enabled)
			end
		end,
	})
	overlay.Module = module

	if options.Setup then
		module:AddHeader({
			Name = "Display"
		})
		options.Setup(overlay)
	end

	module:AddHeader({
		Name = "Style"
	})
	module:AddDropdown({
		Name = "Font",
		Description = "Typeface used by this overlay",
		Options = FontNames,
		Default = config.Font,
		Callback = function(value)
			config.Font = value
			if label then
				label.Font = Enum.Font[value]
				if overlay.Text then
					overlay:SetText(overlay.Text, true)
				end
			end
			if options.OnFont then
				options.OnFont(overlay, Enum.Font[value])
			end
		end,
	})
	if not options.Plain then
		module:AddToggle({
			Name = "Accent Text",
			Description = "Colors the text with the theme accent",
			Default = false,
			Callback = function(value)
				config.AccentText = value
			end,
		})
		module:AddToggle({
			Name = "Accent Line",
			Description = "Colored line on top of the overlay",
			Default = true,
			Callback = function(value)
				config.AccentLine = value
				accentLine.Visible = value
			end,
		})
	end
	module:AddSlider({
		Name = "Background",
		Description = "How see-through the background is",
		Min = 0,
		Max = 1,
		Default = config.Background,
		Decimals = 2,
		Callback = function(value)
			config.Background = value
			if not options.Plain then
				root.BackgroundTransparency = value
			end
			if options.OnBackground then
				options.OnBackground(overlay, value)
			end
		end,
	})

	module:AddHeader({
		Name = "Position"
	})
	module:AddToggle({
		Name = "Locked",
		Description = "Stops the overlay from being dragged",
		Default = false,
		Callback = function(value)
			config.Locked = value
			handle:SetLocked(value)
		end,
	})
	module
		:AddSlider({
			Name = "Offset X",
			Min = -400,
			Max = 3000,
			Default = 0,
			Callback = function(value)
				config.OffsetX = value
				root.Position = basePosition()
			end,
		})
		:SetVisible(false)
	module
		:AddSlider({
			Name = "Offset Y",
			Min = -2000,
			Max = 400,
			Default = 0,
			Callback = function(value)
				config.OffsetY = value
				root.Position = basePosition()
			end,
		})
		:SetVisible(false)

	local connection = RunService.Heartbeat:Connect(function(deltaTime)
		if not root.Visible then
			return
		end
		handle:SetOpen(Volt.Visible)
		if accentLine then
			accentLine.BackgroundColor3 = Volt.Accent
		end
		if label then
			label.TextColor3 = overlay.TextColor or (config.AccentText and Volt.Accent or Theme.Text)
		end
		if options.Update then
			options.Update(overlay, deltaTime)
		end
	end)

	local sortStartX
	local sortStartY
	Volt:OnSortUI(function(alpha)
		alpha = alpha or 1
		if alpha <= 0 or not sortStartX then
			sortStartX = module.Options["Offset X"].Value
			sortStartY = module.Options["Offset Y"].Value
		end
		module.Options["Offset X"]:Set(sortStartX * (1 - alpha))
		module.Options["Offset Y"]:Set(sortStartY * (1 - alpha))
		if alpha >= 1 then
			sortStartX = nil
			sortStartY = nil
		end
	end)

	Volt:OnUnload(function()
		connection:Disconnect()
		if options.OnEnabled then
			pcall(options.OnEnabled, overlay, false)
		end
		root:Destroy()
	end)

	return overlay
end

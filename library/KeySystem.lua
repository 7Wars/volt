local TweenService, UserInputService, HttpService, CoreGui, Players, Lighting =
	game:GetService("TweenService"),
	game:GetService("UserInputService"),
	game:GetService("HttpService"),
	game:GetService("CoreGui"),
	game:GetService("Players"),
	game:GetService("Lighting")

local Accent = Color3.fromRGB(62, 125, 255)
local Green, Red = Color3.fromRGB(80, 220, 130), Color3.fromRGB(255, 92, 100)

local function tween(object, duration, props, style, direction)
	local tween = TweenService:Create(object, TweenInfo.new(duration, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out), props)
	tween:Play()
	return tween
end

local function new(class, props)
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

local function utc(year, month, day, hour, minute, second)
	if month <= 2 then
		year = year - 1
	end
	local era = math.floor(year / 400)
	local yoe = year - era * 400
	local doy = math.floor((153 * (month + (month > 2 and -3 or 9)) + 2) / 5) + day - 1
	local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
	return (era * 146097 + doe - 719468) * 86400 + hour * 3600 + minute * 60 + second
end

local function parseExpiry(text)
	if type(text) == "number" then
		return text > 0 and text or nil
	end
	if type(text) ~= "string" then
		return nil
	end
	local year, month, day, hour, minute = text:match("^(%d+)-(%d+)-(%d+)[T ]?(%d*):?(%d*)")
	if not year then
		return nil
	end
	local hasTime = hour ~= ""
	return utc(
		tonumber(year),
		tonumber(month),
		tonumber(day),
		hasTime and tonumber(hour) or 23,
		(minute ~= "" and tonumber(minute)) or (hasTime and 0 or 59),
		hasTime and 0 or 59
	)
end

local function resolveNames(info)
	local ok, result = pcall(function()
		return Players:GetUserInfosByUserIdsAsync({info.UserId})
	end)
	if ok and type(result) == "table" and result[1] then
		info.Username, info.DisplayName = result[1].Username, result[1].DisplayName
	end
	if not info.Username then
		local ok2, name = pcall(function()
			return Players:GetNameFromUserIdAsync(info.UserId)
		end)
		if ok2 then
			info.Username = name
		end
	end
	info.Username = info.Username or Players.LocalPlayer.Name
	info.DisplayName = info.DisplayName or info.Username
end

local function shine(target, duration, strength)
	if not target or not target.Parent then
		return
	end
	local clone = target:Clone()
	clone.Name = "Shine"
	for _, child in ipairs(clone:GetChildren()) do
		child:Destroy()
	end
	if clone:IsA("ImageLabel") then
		clone.ImageColor3 = Color3.new(1, 1, 1)
		clone.ImageTransparency = 0
	else
		clone.TextColor3 = Color3.new(1, 1, 1)
		clone.TextTransparency = 0
	end
	clone.ZIndex = target.ZIndex + 1
	local gradient = new("UIGradient", {
		Rotation = 22,
		Offset = Vector2.new(-1.2, 0),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.38, 1),
			NumberSequenceKeypoint.new(0.5, strength or 0.05),
			NumberSequenceKeypoint.new(0.62, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = clone,
	})
	clone.Parent = target.Parent
	tween(gradient, duration or 0.9, {Offset = Vector2.new(1.2, 0)}, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut).Completed:Connect(function()
		clone:Destroy()
	end)
end

local function resolveAsset(path)
	local environment = (getgenv and getgenv()) or _G
	local source = environment.VoltSource
	if source and source.Asset then
		local success, asset = pcall(source.Asset, path)
		return success and asset or nil
	end
	local success, asset = pcall(function()
		if isfile(path) then
			return getcustomasset(path)
		end
	end)
	return success and asset or nil
end

local function fetch(url)
	local ok, result = pcall(function()
		return game:HttpGet(url, true)
	end)
	if ok and type(result) == "string" and #result > 0 then
		return result
	end
	local req = (syn and syn.request) or http_request or request
	if req then
		local ok2, response = pcall(req, {
			Url = url,
			Method = "GET",
		})
		if ok2 and type(response) == "table" and (response.StatusCode == 200 or response.Success) and type(response.Body) == "string" then
			return response.Body
		end
	end
	return nil
end

return function(options)
	local Url, File, Base = options.Url, options.File, options.Base

	local function check(key)
		key = (tostring(key or ""):gsub("%s", ""))
		if key == "" then
			return nil, "Enter your key", true
		end
		local body = fetch(Url .. "?t=" .. os.time())
		if not body then
			return nil, "Could not reach the key server", true
		end
		body = body:gsub(",%s*([}%]])", "%1")
		local ok, data = pcall(function()
			return HttpService:JSONDecode(body)
		end)
		if not ok or type(data) ~= "table" then
			return nil, "Key list is invalid", true
		end
		local list = type(data.keys) == "table" and data.keys or data
		local entry = list[key]
		if entry == nil then
			return nil, "Incorrect Key", false
		end
		if type(entry) ~= "table" then
			entry = {userid = entry}
		end
		if entry.disabled == true or entry.active == false then
			return nil, "Key disabled", false
		end
		local exp = parseExpiry(entry.expires)
		if exp and os.time() > exp then
			return nil, "Key expired", false
		end
		local uid = tonumber(entry.userid) or 0
		if uid == 0 then
			uid = Players.LocalPlayer.UserId
		end
		local info = {
			Key = key,
			UserId = uid,
			Username = entry.username,
			Role = tostring(entry.role or "Member"),
			Expires = exp,
		}
		resolveNames(info)
		return info
	end

	local function saveKey(key)
		pcall(function()
			writefile(File, key)
		end)
	end
	local function forgetKey()
		pcall(function()
			if isfile(File) then
				delfile(File)
			end
		end)
	end

	local saved
	pcall(function()
		if isfile(File) then
			saved = readfile(File)
		end
	end)
	local startMessage
	if saved and saved ~= "" then
		local info, message, keep = check(saved)
		if info then
			return info
		end
		startMessage = message
		if keep == false then
			forgetKey()
		end
	end

	local okp, interface = pcall(function()
		return (gethui and gethui()) or CoreGui
	end)
	local parent = okp and interface or Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = new("ScreenGui", {
		Name = "VoltKey",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 10001,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = parent,
	})
	local blur = new("BlurEffect", {
		Size = 0,
		Parent = Lighting,
	})
	local dim = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = gui,
	})

	local Background, Field, Line = Color3.fromRGB(8, 8, 8), Color3.fromRGB(6, 6, 6), Color3.fromRGB(36, 36, 36)
	local Grey, DimText, Text = Color3.fromRGB(135, 135, 135), Color3.fromRGB(160, 160, 160), Color3.fromRGB(240, 240, 240)
	local AccentDeep = Accent:Lerp(Color3.new(0, 0, 0), 0.6)
	local width, height = 340, 244

	local card = new("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, -18),
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = Background,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Parent = gui,
	})
	local cardScale = new("UIScale", {
		Scale = 0.96,
		Parent = card,
	})
	new("UICorner", {
		CornerRadius = UDim.new(0, 8),
		Parent = card,
	})
	local stroke = new("UIStroke", {
		Color = Line,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = card,
	})

	local topLine = new("Frame", {
		Size = UDim2.new(0, 0, 0, 2),
		BackgroundColor3 = Accent,
		BorderSizePixel = 0,
		Parent = card,
	})

	local logoAsset = resolveAsset(Base .. "/assets/logo.png")
	local headLogo
	if logoAsset then
		headLogo = new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = logoAsset,
			ImageColor3 = Accent,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 28),
			Size = UDim2.fromOffset(104, 24),
			Parent = card,
		})
	else
		headLogo = new("TextLabel", {
			BackgroundTransparency = 1,
			Text = "VOLT",
			Font = Enum.Font.GothamBold,
			TextSize = 22,
			TextColor3 = Accent,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 28),
			Size = UDim2.fromOffset(104, 24),
			Parent = card,
		})
	end
	new("TextLabel", {
		BackgroundTransparency = 1,
		Text = "Enter your license key to continue",
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = Grey,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 60),
		Size = UDim2.new(1, -40, 0, 16),
		Parent = card,
	})

	local close = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 8),
		Size = UDim2.fromOffset(24, 24),
		BackgroundTransparency = 1,
		Text = "x",
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = Grey,
		AutoButtonColor = false,
		Parent = card,
	})
	local closeAsset = resolveAsset(Base .. "/assets/icons/x.png")
	local closeIcon
	if closeAsset then
		close.Text = ""
		closeIcon = new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = closeAsset,
			ImageColor3 = Grey,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(10, 10),
			Parent = close,
		})
	end
	close.MouseEnter:Connect(function()
		if closeIcon then
			tween(closeIcon, 0.12, {ImageColor3 = Red})
		else
			tween(close, 0.12, {TextColor3 = Red})
		end
	end)
	close.MouseLeave:Connect(function()
		if closeIcon then
			tween(closeIcon, 0.12, {ImageColor3 = Grey})
		else
			tween(close, 0.12, {TextColor3 = Grey})
		end
	end)

	local field = new("Frame", {
		Position = UDim2.fromOffset(24, 98),
		Size = UDim2.new(1, -48, 0, 40),
		BackgroundColor3 = Field,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = card,
	})
	new("UICorner", {
		CornerRadius = UDim.new(0, 4),
		Parent = field,
	})
	local fStroke = new("UIStroke", {
		Color = Line,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = field,
	})
	local strip = new("Frame", {
		Size = UDim2.new(0, 3, 1, 0),
		BackgroundColor3 = Line,
		BorderSizePixel = 0,
		Parent = field,
	})
	local box = new("TextBox", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(16, 0),
		Size = UDim2.new(1, -28, 1, 0),
		Text = "",
		PlaceholderText = "Key",
		PlaceholderColor3 = Color3.fromRGB(80, 80, 80),
		TextColor3 = Text,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = field,
	})
	box.Focused:Connect(function()
		tween(strip, 0.15, {BackgroundColor3 = Accent})
		tween(fStroke, 0.15, {Color = AccentDeep:Lerp(Accent, 0.5)})
	end)
	box.FocusLost:Connect(function()
		tween(strip, 0.2, {BackgroundColor3 = Line})
		tween(fStroke, 0.2, {Color = Line})
	end)

	local button = new("TextButton", {
		Position = UDim2.fromOffset(24, 150),
		Size = UDim2.new(1, -48, 0, 38),
		BackgroundColor3 = AccentDeep,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "Continue",
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextColor3 = Text,
		ClipsDescendants = true,
		Parent = card,
	})
	new("UICorner", {
		CornerRadius = UDim.new(0, 4),
		Parent = button,
	})
	local buttonStroke = new("UIStroke", {
		Color = Accent,
		Thickness = 1,
		Transparency = 0.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = button,
	})
	button.MouseEnter:Connect(function()
		tween(button, 0.15, {BackgroundColor3 = AccentDeep:Lerp(Accent, 0.3)})
		tween(buttonStroke, 0.15, {Transparency = 0})
	end)
	button.MouseLeave:Connect(function()
		tween(button, 0.15, {BackgroundColor3 = AccentDeep})
		tween(buttonStroke, 0.15, {Transparency = 0.5})
	end)
	local sweep = new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Size = UDim2.fromOffset(90, 2),
		Position = UDim2.new(0, -90, 1, 0),
		BackgroundColor3 = Accent,
		BorderSizePixel = 0,
		Visible = false,
		Parent = button,
	})

	local dot = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 26, 0, 212),
		Size = UDim2.fromOffset(6, 6),
		BackgroundColor3 = Red,
		BorderSizePixel = 0,
		Visible = false,
		Parent = card,
	})
	new("UICorner", {
		CornerRadius = UDim.new(1, 0),
		Parent = dot,
	})
	local status = new("TextLabel", {
		BackgroundTransparency = 1,
		Text = "",
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = Red,
		TextXAlignment = Enum.TextXAlignment.Left,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 40, 0, 212),
		Size = UDim2.new(1, -64, 0, 16),
		Parent = card,
	})

	local function setStatus(message, col)
		status.Text = message
		dot.Visible = message ~= ""
		status.TextColor3 = col
		dot.BackgroundColor3 = col
	end
	if startMessage then
		setStatus(startMessage, Red)
	end

	tween(dim, 0.5, {BackgroundTransparency = 0.45})
	tween(blur, 0.6, {Size = 14})
	tween(card, 0.5, {
		GroupTransparency = 0,
		Position = UDim2.fromScale(0.5, 0.5),
	})
	tween(cardScale, 0.5, {Scale = 1}, Enum.EasingStyle.Back)
	task.delay(0.15, function()
		tween(topLine, 0.8, {Size = UDim2.new(1, 0, 0, 2)})
	end)
	task.spawn(function()
		task.wait(0.7)
		shine(headLogo, 1.0)
		while gui.Parent do
			task.wait(4)
			if gui.Parent then
				shine(headLogo, 1.0)
			end
		end
	end)

	local done = Instance.new("BindableEvent")
	local result, busy, closed = nil, false, false
	local checking = false

	task.spawn(function()
		while gui.Parent do
			if checking then
				sweep.Visible = true
				sweep.Position = UDim2.new(0, -90, 1, 0)
				tween(sweep, 0.7, {Position = UDim2.new(1, 0, 1, 0)}, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
				task.wait(0.75)
			else
				sweep.Visible = false
				task.wait(0.1)
			end
		end
	end)

	local function shake()
		task.spawn(function()
			for _, offset in ipairs({-7, 7, -4, 4, -2, 0}) do
				tween(card, 0.04, {Position = UDim2.new(0.5, offset, 0.5, 0)}, Enum.EasingStyle.Quad)
				task.wait(0.045)
			end
		end)
		stroke.Color = Red
		tween(stroke, 0.8, {Color = Line})
	end

	local function finish(info)
		result = info
		tween(dim, 0.35, {BackgroundTransparency = 1})
		tween(blur, 0.35, {Size = 0})
		tween(card, 0.4, {
			GroupTransparency = 1,
			Position = UDim2.new(0.5, 0, 0.5, 16),
		}, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		tween(cardScale, 0.4, {Scale = 0.96}, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		task.delay(0.45, function()
			blur:Destroy()
			gui:Destroy()
			done:Fire()
		end)
	end

	local function submit()
		if busy or closed then
			return
		end
		busy = true
		setStatus("", Red)
		checking = true
		button.Text = "Checking"
		local info, message, keep = check(box.Text)
		checking = false
		if info then
			saveKey(info.Key)
			if not info.Username then
				local okn, name = pcall(function()
					return Players:GetNameFromUserIdAsync(info.UserId)
				end)
				info.Username = (okn and name) or Players.LocalPlayer.Name
			end
			tween(button, 0.3, {BackgroundColor3 = Color3.fromRGB(26, 74, 48)})
			tween(buttonStroke, 0.3, {
				Color = Green,
				Transparency = 0,
			})
			tween(topLine, 0.4, {BackgroundColor3 = Green})
			tween(strip, 0.3, {BackgroundColor3 = Green})
			button.Text = "Welcome, " .. tostring(info.Username)
			setStatus("Key accepted", Green)
			tween(cardScale, 0.18, {Scale = 1.02}, Enum.EasingStyle.Quad)
			task.delay(0.18, function()
				tween(cardScale, 0.4, {Scale = 1}, Enum.EasingStyle.Back)
			end)
			task.wait(1.1)
			busy = false
			finish(info)
			return
		end
		if keep == false then
			forgetKey()
		end
		button.Text = "Continue"
		setStatus(message, Red)
		shake()
		busy = false
	end
	button.MouseButton1Click:Connect(submit)
	box.FocusLost:Connect(function(enter)
		if enter then
			submit()
		end
	end)
	close.MouseButton1Click:Connect(function()
		if busy then
			return
		end
		closed = true
		finish(nil)
	end)
	task.defer(function()
		box:CaptureFocus()
	end)

	done.Event:Wait()
	return result
end

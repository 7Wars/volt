local TweenService, UserInputService, HttpService, CoreGui, Players =
	game:GetService("TweenService"),
	game:GetService("UserInputService"),
	game:GetService("HttpService"),
	game:GetService("CoreGui"),
	game:GetService("Players")

local Accent = Color3.fromRGB(62, 125, 255)
local Green, Red = Color3.fromRGB(80, 220, 130), Color3.fromRGB(255, 92, 100)

local function tween(object, duration, props, style, direction)
	local t = TweenService:Create(object, TweenInfo.new(duration, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), props)
	t:Play()
	return t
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

local function avatarUrl(userId)
	return "rbxthumb://type=AvatarHeadShot&id=" .. tostring(userId) .. "&w=150&h=150"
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
	info.Avatar = avatarUrl(info.UserId)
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
		return nil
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
			return nil, "Incorrect key", false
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
			Guest = false,
		}
		resolveNames(info)
		return info
	end

	local function guestInfo()
		return {
			Key = "guest",
			UserId = 1,
			Username = "Roblox",
			DisplayName = "Roblox",
			Role = "Guest",
			Expires = nil,
			Guest = true,
			Avatar = avatarUrl(1),
		}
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
	local dim = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = gui,
	})

	local Body, Bar, Field = Color3.fromRGB(22, 22, 22), Color3.fromRGB(17, 17, 17), Color3.fromRGB(13, 13, 13)
	local Line, Button, ButtonHover = Color3.fromRGB(40, 40, 40), Color3.fromRGB(30, 30, 30), Color3.fromRGB(38, 38, 38)
	local Grey, Text = Color3.fromRGB(125, 125, 125), Color3.fromRGB(225, 225, 225)
	local width, height = 320, 188

	local card = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = Body,
		BorderSizePixel = 0,
		Parent = gui,
	})
	new("UICorner", {
		CornerRadius = UDim.new(0, 4),
		Parent = card,
	})
	local stroke = new("UIStroke", {
		Color = Line,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = card,
	})

	local bar = new("Frame", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = Bar,
		BorderSizePixel = 0,
		Parent = card,
	})
	new("UICorner", {
		CornerRadius = UDim.new(0, 4),
		Parent = bar,
	})
	new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 4),
		BackgroundColor3 = Bar,
		BorderSizePixel = 0,
		Parent = bar,
	})
	local accentLine = new("Frame", {
		Position = UDim2.fromOffset(0, 30),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Accent,
		BorderSizePixel = 0,
		Parent = card,
	})

	local logoAsset = resolveAsset(Base .. "/assets/logo.png")
	if logoAsset then
		new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = logoAsset,
			ImageColor3 = Accent,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.fromOffset(50, 14),
			Parent = bar,
		})
	else
		new("TextLabel", {
			BackgroundTransparency = 1,
			Text = "Volt",
			Font = Enum.Font.ArialBold,
			TextSize = 14,
			TextColor3 = Accent,
			TextXAlignment = Enum.TextXAlignment.Left,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.fromOffset(60, 16),
			Parent = bar,
		})
	end
	new("TextLabel", {
		BackgroundTransparency = 1,
		Text = "login",
		Font = Enum.Font.Arial,
		TextSize = 12,
		TextColor3 = Grey,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -34, 0.5, 0),
		Size = UDim2.fromOffset(60, 16),
		Parent = bar,
	})

	local close = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -4, 0.5, 0),
		Size = UDim2.fromOffset(24, 24),
		BackgroundTransparency = 1,
		Text = "x",
		Font = Enum.Font.Arial,
		TextSize = 14,
		TextColor3 = Grey,
		AutoButtonColor = false,
		Parent = bar,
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
			tween(closeIcon, 0.1, {ImageColor3 = Red})
		else
			tween(close, 0.1, {TextColor3 = Red})
		end
	end)
	close.MouseLeave:Connect(function()
		if closeIcon then
			tween(closeIcon, 0.1, {ImageColor3 = Grey})
		else
			tween(close, 0.1, {TextColor3 = Grey})
		end
	end)

	new("TextLabel", {
		BackgroundTransparency = 1,
		Text = "License key",
		Font = Enum.Font.Arial,
		TextSize = 12,
		TextColor3 = Grey,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(12, 42),
		Size = UDim2.new(1, -24, 0, 14),
		Parent = card,
	})

	local field = new("Frame", {
		Position = UDim2.fromOffset(12, 60),
		Size = UDim2.new(1, -24, 0, 30),
		BackgroundColor3 = Field,
		BorderSizePixel = 0,
		Parent = card,
	})
	new("UICorner", {
		CornerRadius = UDim.new(0, 3),
		Parent = field,
	})
	local fStroke = new("UIStroke", {
		Color = Line,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = field,
	})
	local box = new("TextBox", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -20, 1, 0),
		Text = "",
		PlaceholderText = "Paste your key here",
		PlaceholderColor3 = Color3.fromRGB(70, 70, 70),
		TextColor3 = Text,
		Font = Enum.Font.Arial,
		TextSize = 13,
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = field,
	})
	box.Focused:Connect(function()
		tween(fStroke, 0.1, {Color = Accent})
	end)
	box.FocusLost:Connect(function()
		tween(fStroke, 0.1, {Color = Line})
	end)

	local function makeButton(label, x, w, color, hover, textColor)
		local b = new("TextButton", {
			Position = UDim2.fromOffset(x, 100),
			Size = UDim2.fromOffset(w, 30),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = label,
			Font = Enum.Font.Arial,
			TextSize = 13,
			TextColor3 = textColor,
			Parent = card,
		})
		new("UICorner", {
			CornerRadius = UDim.new(0, 3),
			Parent = b,
		})
		b.MouseEnter:Connect(function()
			tween(b, 0.1, {BackgroundColor3 = hover})
		end)
		b.MouseLeave:Connect(function()
			tween(b, 0.1, {BackgroundColor3 = color})
		end)
		return b
	end

	local loginButton = makeButton("Login", 12, 180, Accent, Accent:Lerp(Color3.new(1, 1, 1), 0.12), Color3.new(1, 1, 1))
	local guestButton = makeButton("Guest", 198, 110, Button, ButtonHover, Text)
	new("UIStroke", {
		Color = Line,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = guestButton,
	})

	new("Frame", {
		Position = UDim2.fromOffset(12, 142),
		Size = UDim2.new(1, -24, 0, 1),
		BackgroundColor3 = Line,
		BorderSizePixel = 0,
		Parent = card,
	})

	local avatar = new("ImageLabel", {
		BackgroundColor3 = Field,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, 151),
		Size = UDim2.fromOffset(26, 26),
		Image = "",
		Visible = false,
		Parent = card,
	})
	new("UICorner", {
		CornerRadius = UDim.new(0, 3),
		Parent = avatar,
	})
	local status = new("TextLabel", {
		BackgroundTransparency = 1,
		Text = "",
		Font = Enum.Font.Arial,
		TextSize = 12,
		TextColor3 = Red,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(12, 151),
		Size = UDim2.new(1, -24, 0, 26),
		Parent = card,
	})

	local function setStatus(message, col, withAvatar)
		status.Text = message
		status.TextColor3 = col
		if withAvatar then
			avatar.Image = withAvatar
			avatar.Visible = true
			status.Position = UDim2.fromOffset(46, 151)
			status.Size = UDim2.new(1, -58, 0, 26)
		else
			avatar.Visible = false
			status.Position = UDim2.fromOffset(12, 151)
			status.Size = UDim2.new(1, -24, 0, 26)
		end
	end
	if startMessage then
		setStatus(startMessage, Red)
	end

	tween(dim, 0.2, {BackgroundTransparency = 0.5})

	local dragging, dragStart, startPos
	local dragConnections = {}
	bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, input.Position, card.Position
		end
	end)
	table.insert(dragConnections, UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			card.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end))
	table.insert(dragConnections, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))

	local done = Instance.new("BindableEvent")
	local result, busy, closed = nil, false, false

	local function shake()
		local origin = card.Position
		task.spawn(function()
			for _, offset in ipairs({-5, 5, -3, 3, 0}) do
				tween(card, 0.035, {Position = UDim2.new(origin.X.Scale, origin.X.Offset + offset, origin.Y.Scale, origin.Y.Offset)}, Enum.EasingStyle.Linear)
				task.wait(0.04)
			end
			card.Position = origin
		end)
		stroke.Color = Red
		tween(stroke, 0.6, {Color = Line})
	end

	local function finish(info)
		result = info
		for _, connection in ipairs(dragConnections) do
			connection:Disconnect()
		end
		tween(dim, 0.2, {BackgroundTransparency = 1})
		task.delay(0.2, function()
			gui:Destroy()
			done:Fire()
		end)
		card.Visible = false
	end

	local function success(info, message)
		tween(accentLine, 0.2, {BackgroundColor3 = Green})
		setStatus(message, Green, info.Avatar)
		task.wait(0.9)
		busy = false
		finish(info)
	end

	local function submit()
		if busy or closed then
			return
		end
		busy = true
		setStatus("", Red)
		loginButton.Text = "Checking..."
		local info, message, keep = check(box.Text)
		loginButton.Text = "Login"
		if info then
			saveKey(info.Key)
			success(info, "Logged in as " .. tostring(info.Username) .. " (" .. info.Role .. ")")
			return
		end
		if keep == false then
			forgetKey()
		end
		setStatus(message, Red)
		shake()
		busy = false
	end

	local function guest()
		if busy or closed then
			return
		end
		busy = true
		local info = guestInfo()
		success(info, "Logged in as " .. info.Username .. " (" .. info.Role .. ")")
	end

	loginButton.MouseButton1Click:Connect(submit)
	guestButton.MouseButton1Click:Connect(guest)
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

local core, tab = ...

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Volt = core.Volt
local CrosshairFolder = core.Base .. "/assets/crosshairs"

local connection
local crosshairImage
local crosshairFiles = {}
local crosshairList = {}
local currentAsset = ""
local loadedStyle = ""
local crosshair

local function customAsset(path)
	local source = core.Source
	if source and source.Asset then
		return source.Asset(path)
	end
	if type(getcustomasset) == "function" and type(isfile) == "function" and isfile(path) then
		local success, asset = pcall(getcustomasset, path)
		if success and asset and asset ~= "" then
			return asset
		end
	end
	return nil
end

local function ensureFolder(path)
	if type(isfolder) ~= "function" or type(makefolder) ~= "function" then
		return
	end
	local built = ""
	for segment in path:gmatch("[^/\\]+") do
		built = built == "" and segment or (built .. "/" .. segment)
		if not isfolder(built) then
			makefolder(built)
		end
	end
end

local function isImageFile(name)
	local ext = name:lower():match("%.([^%.]+)$")
	return ext == "png" or ext == "jpg" or ext == "jpeg"
end

local function scanCrosshairs()
	ensureFolder(CrosshairFolder)
	crosshairFiles = {}
	crosshairList = {}
	local files
	if core.Source and core.Source.ListFiles then
		files = core.Source.ListFiles(CrosshairFolder)
	elseif type(listfiles) == "function" then
		local success, result = pcall(listfiles, CrosshairFolder)
		files = success and result or nil
	end
	if type(files) == "table" then
		for _, file in ipairs(files) do
			local raw = tostring(file):match("[^/\\]+$")
			if raw and isImageFile(raw) then
				local name = raw:gsub("%.[^%.]+$", "")
				if name ~= "" and not crosshairFiles[name] then
					crosshairFiles[name] = file
					crosshairList[#crosshairList + 1] = name
				end
			end
		end
	end
	table.sort(crosshairList, function(a, b)
		return a:lower() < b:lower()
	end)
	if #crosshairList == 0 then
		crosshairList[1] = "None"
	end
end

local function resolveAsset(styleName)
	local filePath = crosshairFiles[styleName]
	if not filePath then
		return ""
	end
	return customAsset(filePath) or ""
end

local function destroyCrosshair()
	if crosshairImage then
		crosshairImage:Destroy()
		crosshairImage = nil
	end
	currentAsset = ""
	loadedStyle = ""
	UserInputService.MouseIconEnabled = true
end

local function ensureCrosshair()
	if crosshairImage and crosshairImage.Parent then
		return crosshairImage
	end
	crosshairImage = Instance.new("ImageLabel")
	crosshairImage.Name = "VoltCrosshair"
	crosshairImage.AnchorPoint = Vector2.new(0.5, 0.5)
	crosshairImage.Size = UDim2.fromOffset(32, 32)
	crosshairImage.BackgroundTransparency = 1
	crosshairImage.ZIndex = 50
	crosshairImage.Visible = false
	crosshairImage.Parent = Volt.Hud
	return crosshairImage
end

local function resolveColor()
	local mode = crosshair.Options["Color Mode"]:Get()
	if mode == "Theme" then
		return Volt.Accent
	elseif mode == "Rainbow" then
		return Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1)
	elseif mode == "Custom" then
		return crosshair.Options["Color"]:Get()
	end
	return Color3.new(1, 1, 1)
end

scanCrosshairs()
local defaultStyle = crosshairFiles["classic"] and "classic" or crosshairList[1]

crosshair = tab:CreateModule({
	Name = "Crosshair",
	Description = "Custom 512x512 crosshair while the menu is closed",
	Suffix = defaultStyle,
	Callback = function(enabled)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if not enabled then
			destroyCrosshair()
			return
		end
		ensureCrosshair()
		connection = RunService.RenderStepped:Connect(function()
			local img = ensureCrosshair()
			if Volt.Visible then
				img.Visible = false
				UserInputService.MouseIconEnabled = true
				return
			end
			local style = crosshair.Options["Style"]:Get()
			if style ~= loadedStyle then
				loadedStyle = style
				currentAsset = resolveAsset(style)
				img.Image = currentAsset
			end
			if currentAsset == "" then
				img.Visible = false
				UserInputService.MouseIconEnabled = true
				return
			end
			UserInputService.MouseIconEnabled = false
			img.ImageColor3 = resolveColor()
			local mouse = UserInputService:GetMouseLocation()
			img.Position = UDim2.fromOffset(mouse.X, mouse.Y)
			img.Visible = true
		end)
	end,
})

crosshair:AddDropdown({
	Name = "Style",
	Description = "Pick a 512x512 crosshair from Volt/assets/crosshairs",
	Options = crosshairList,
	Default = defaultStyle,
	Callback = function(value)
		crosshair:SetSuffix(value)
		loadedStyle = ""
	end,
})

local customColorOption
crosshair:AddDropdown({
	Name = "Color Mode",
	Options = {"Theme", "White", "Rainbow", "Custom"},
	Default = "Theme",
	Callback = function(value)
		if customColorOption then
			customColorOption:SetVisible(value == "Custom")
		end
	end,
})

customColorOption = crosshair:AddColorPicker({
	Name = "Color",
	Default = Color3.fromRGB(255, 255, 255),
})
customColorOption:SetVisible(false)

Volt:OnUnload(function()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	destroyCrosshair()
end)

local core, tab = ...

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Volt = core.Volt
local LocalPlayer = Players.LocalPlayer
local CapeFolder = core.Base .. "/assets/capes"
local BaseC0 = CFrame.new(0, 2, 0) * CFrame.Angles(0, math.rad(-90), 0)

local connection
local part
local motor
local frontGui
local backGui
local capeFiles = {}
local capeList = {}
local rebuild = false
local cape
local capeDropdown
local smoothSpeed = 0
local smoothAngle = math.rad(8)
local wavePhase = 0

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

local function isCapeFile(name)
	local ext = name:lower():match("%.([^%.]+)$")
	return ext == "png" or ext == "jpg" or ext == "jpeg" or ext == "webp" or ext == "webm"
end

local function formatCapeName(raw)
	local stem = raw:gsub("%.[^%.]+$", ""):gsub("[_%-]+", " "):match("^%s*(.-)%s*$")
	if stem == "" then
		return nil
	end
	if not stem:lower():find("cape$") then
		return stem .. " cape"
	end
	return stem
end

local function scanCapes()
	ensureFolder(CapeFolder)
	capeFiles = {}
	capeList = {}
	local files
	if core.Source and core.Source.ListFiles then
		files = core.Source.ListFiles(CapeFolder)
	elseif type(listfiles) == "function" then
		local success, result = pcall(listfiles, CapeFolder)
		files = success and result or nil
	end
	if type(files) == "table" then
		for _, file in ipairs(files) do
			local raw = tostring(file):match("[^/\\]+$")
			if raw and isCapeFile(raw) then
				local display = formatCapeName(raw)
				if display and not capeFiles[display] then
					capeFiles[display] = file
					capeList[#capeList + 1] = display
				end
			end
		end
	end
	table.sort(capeList, function(a, b)
		return a:lower() < b:lower()
	end)
	if #capeList == 0 then
		capeList[1] = "None"
	end
end

local function destroyCape()
	if motor then
		motor:Destroy()
		motor = nil
	end
	if part then
		part:Destroy()
		part = nil
	end
	frontGui = nil
	backGui = nil
end

local function attachMedia(surface, filePath, transparency)
	if not filePath or filePath == "" then
		return
	end
	local asset = customAsset(filePath)
	if not asset then
		return
	end
	if filePath:lower():find("%.webm$") then
		local video = Instance.new("VideoFrame")
		video.Video = asset
		video.Size = UDim2.fromScale(1, 1)
		video.BackgroundTransparency = 1
		video.Looped = true
		video.Parent = surface
		video:Play()
	else
		local image = Instance.new("ImageLabel")
		image.Image = asset
		image.ImageTransparency = transparency
		image.Size = UDim2.fromScale(1, 1)
		image.BackgroundTransparency = 1
		image.ScaleType = Enum.ScaleType.Stretch
		image.Parent = surface
	end
end

local function buildSurface(face, filePath, transparency)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0.2
	gui.Adornee = part
	gui.Parent = part
	attachMedia(gui, filePath, transparency)
	return gui
end

local function updateSurfaceTransparency(transparency)
	for _, gui in ipairs({frontGui, backGui}) do
		if gui then
			for _, child in ipairs(gui:GetChildren()) do
				if child:IsA("ImageLabel") then
					child.ImageTransparency = transparency
				end
			end
		end
	end
end

local function buildCape()
	destroyCape()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local choice = cape.Options["Cape"]:Get()
	local filePath = capeFiles[choice] or ""
	local transparency = cape.Options["Transparency"]:Get()

	part = Instance.new("Part")
	part.Name = "VoltCape"
	part.Size = Vector3.new(2, 4, 0.1)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.Transparency = transparency
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Color3.fromRGB(10, 12, 18)
	part.CastShadow = false
	part.Parent = camera

	frontGui = buildSurface(Enum.NormalId.Front, filePath, transparency)
	backGui = buildSurface(Enum.NormalId.Back, filePath, transparency)
end

scanCapes()
local defaultCape = capeFiles["volt cape"] and "volt cape" or capeList[1]

cape = tab:CreateModule({
	Name = "Cape",
	Description = "Renders a custom cape from Volt/assets/capes",
	Suffix = defaultCape,
	Callback = function(enabled)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		smoothSpeed = 0
		smoothAngle = math.rad(8)
		wavePhase = 0
		if not enabled then
			destroyCape()
			return
		end
		rebuild = true
		connection = RunService.RenderStepped:Connect(function(deltaTime)
			local camera = workspace.CurrentCamera
			if not camera then
				return
			end
			if rebuild or not part or part.Parent ~= camera then
				rebuild = false
				buildCape()
			end
			if not part then
				return
			end

			local character = LocalPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local attach = character and (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso") or root)

			if attach and root and humanoid and humanoid.Health > 0 then
				if not motor or not motor.Parent or motor.Part1 ~= attach then
					if motor then
						motor:Destroy()
						motor = nil
					end
					part.CFrame = attach.CFrame
					motor = Instance.new("Motor6D")
					motor.Name = "VoltCapeMotor"
					motor.MaxVelocity = 0.08
					motor.Part0 = part
					motor.Part1 = attach
					motor.C0 = BaseC0
					motor.C1 = CFrame.new(0, attach.Size.Y / 2, 0.45) * CFrame.Angles(0, math.rad(90), 0)
					motor.Parent = part
				end
				local vel = root.AssemblyLinearVelocity
				local rawSpeed = math.min(vel.Magnitude, 90)
				local alpha = 1 - math.exp(-deltaTime * 9)
				smoothSpeed = smoothSpeed + (rawSpeed - smoothSpeed) * alpha
				local waveSpeed = cape.Options["Wave Speed"]:Get()
				wavePhase = (wavePhase + deltaTime * waveSpeed * (1 + smoothSpeed * 0.015)) % (math.pi * 2)
				local sway = waveSpeed > 0 and math.abs(math.cos(wavePhase)) / 3 or 0
				local targetAngle = math.rad(6) + math.rad(smoothSpeed) + (smoothSpeed > 1 and sway or 0)
				smoothAngle = smoothAngle + (targetAngle - smoothAngle) * (1 - math.exp(-deltaTime * 14))
				motor.DesiredAngle = smoothAngle
			elseif motor then
				motor:Destroy()
				motor = nil
			end

			local visible = (camera.CFrame.Position - camera.Focus.Position).Magnitude > 0.6
			local transparency = cape.Options["Transparency"]:Get()
			if frontGui then
				frontGui.Enabled = visible
			end
			if backGui then
				backGui.Enabled = visible
			end
			part.Transparency = visible and transparency or 1
			part.LocalTransparencyModifier = visible and 0 or 1
		end)
	end,
})

capeDropdown = cape:AddDropdown({
	Name = "Cape",
	Description = "Select a cape from Volt/assets/capes",
	Options = capeList,
	Default = defaultCape,
	Callback = function(value)
		cape:SetSuffix(value)
		rebuild = true
	end,
})

cape:AddButton({
	Name = "Refresh Capes",
	Description = "Rescan Volt/assets/capes for new files",
	Callback = function()
		scanCapes()
		capeDropdown:SetOptions(capeList, true)
		if not capeFiles[capeDropdown:Get()] then
			local fallback = capeFiles["volt cape"] and "volt cape" or capeList[1]
			capeDropdown:Set(fallback)
		end
		rebuild = true
	end,
})

cape:AddSlider({
	Name = "Wave Speed",
	Min = 0,
	Max = 12,
	Default = 5,
	Decimals = 1,
})

cape:AddSlider({
	Name = "Transparency",
	Min = 0,
	Max = 0.9,
	Default = 0,
	Decimals = 2,
	Callback = function(value)
		if part then
			part.Transparency = value
		end
		updateSurfaceTransparency(value)
	end,
})

Volt:OnUnload(function()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	destroyCape()
end)

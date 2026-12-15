local core, tab = ...

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Volt = core.Volt
local LocalPlayer = Players.LocalPlayer
local ModelPath = core.Base .. "/assets/models/chinahat.mesh"

local connection
local hat
local mesh
local chinahat
local DefaultYOffset = 0.75
local DefaultWidth = 2.4
local DefaultHeight = 0.8

local materials = {"ForceField", "Neon", "SmoothPlastic", "Glass"}
for _, item in ipairs(Enum.Material:GetEnumItems()) do
	if not table.find(materials, item.Name) then
		materials[#materials + 1] = item.Name
	end
end

local function destroyHat()
	if hat then
		hat:Destroy()
		hat = nil
	end
	mesh = nil
end

local function resolveColor()
	local mode = chinahat.Options["Color Mode"]:Get()
	if mode == "Theme" then
		return Volt.Accent
	elseif mode == "Rainbow" then
		return Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1)
	end
	return chinahat.Options["Hat Color"]:Get()
end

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

local function buildHat()
	destroyHat()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local assetId = customAsset(ModelPath) or ""
	hat = Instance.new("Part")
	hat.Name = "VoltChinaHat"
	hat.Size = Vector3.new(1, 1, 1)
	hat.Anchored = true
	hat.CanCollide = false
	hat.CanQuery = false
	hat.CanTouch = false
	hat.Massless = true
	hat.CastShadow = false
	hat.Material = Enum.Material[chinahat.Options["Material"]:Get()] or Enum.Material.ForceField
	hat.Color = resolveColor()
	hat.Transparency = 1 - chinahat.Options["Opacity"]:Get()
	mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = assetId
	mesh.Scale = Vector3.new(DefaultWidth / 1.348, DefaultHeight / 1.655, DefaultWidth / 1.348)
	mesh.Parent = hat
	hat.Parent = camera
end

chinahat = tab:CreateModule({
	Name = "ChinaHat",
	Description = "Renders a cone hat above your head using Volt/assets/models/chinahat.mesh",
	Callback = function(enabled)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if not enabled then
			destroyHat()
			return
		end
		buildHat()
		connection = RunService.RenderStepped:Connect(function()
			local camera = workspace.CurrentCamera
			if not camera then
				return
			end
			if not hat or hat.Parent ~= camera then
				buildHat()
			end
			if not hat then
				return
			end
			local character = LocalPlayer.Character
			local head = character and character:FindFirstChild("Head")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local firstPerson = (camera.CFrame.Position - camera.Focus.Position).Magnitude <= 0.6
			if head and root and humanoid and humanoid.Health > 0 then
				local _, rotY, _ = root.CFrame:ToOrientation()
				hat.CFrame = CFrame.new(head.Position + Vector3.new(0, DefaultYOffset, 0)) * CFrame.Angles(0, rotY, 0)
				hat.LocalTransparencyModifier = firstPerson and 1 or 0
			else
				hat.LocalTransparencyModifier = 1
			end
			hat.Color = resolveColor()
		end)
	end,
})

chinahat:AddDropdown({
	Name = "Material",
	Options = materials,
	Default = "ForceField",
	Callback = function(value)
		if hat then
			hat.Material = Enum.Material[value] or Enum.Material.ForceField
		end
	end,
})

local hatColorOption
chinahat:AddDropdown({
	Name = "Color Mode",
	Options = {"Theme", "Rainbow", "Custom"},
	Default = "Theme",
	Callback = function(value)
		if hatColorOption then
			hatColorOption:SetVisible(value == "Custom")
		end
	end,
})

hatColorOption = chinahat:AddColorPicker({
	Name = "Hat Color",
	Default = Color3.fromRGB(255, 255, 255),
})
hatColorOption:SetVisible(false)

chinahat:AddSlider({
	Name = "Opacity",
	Min = 0.1,
	Max = 1,
	Default = 0.7,
	Decimals = 2,
	Callback = function(value)
		if hat then
			hat.Transparency = 1 - value
		end
	end,
})

Volt:OnUnload(function()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	destroyHat()
end)

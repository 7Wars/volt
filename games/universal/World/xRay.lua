local core, tab = ...

local modified = {}
local connection
local xray

local function modifyPart(descendant)
	if not descendant:IsA("BasePart") then return end

	if table.find(xray.Options["Ignored Parts"]:Get(), descendant.Name) then return end

	modified[descendant] = true
	descendant.LocalTransparencyModifier = xray.Options["Transparency"]:Get()
end

local function restoreAll()
	for part in modified do
		part.LocalTransparencyModifier = 0
		modified[part] = nil
	end
end

local function applyAll()
	for _, descendant in ipairs(workspace:GetDescendants()) do
		modifyPart(descendant)
	end
end

local function refresh()
	if not xray or not xray.Enabled then return end

	restoreAll()
	applyAll()
end

xray = tab:CreateModule({
	Name = "Xray",
	Description = "Makes the map transparent so you can see through walls",
	Default = false,
	Callback = function(enabled)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		restoreAll()

		if not enabled then return end

		connection = workspace.DescendantAdded:Connect(modifyPart)
		applyAll()
	end,
})

xray:AddSlider({
	Name = "Transparency",
	Description = "How transparent the parts become",
	Min = 0,
	Max = 1,
	Default = 0.5,
	Step = 0.05,
	Callback = function()
		refresh()
	end,
})

xray:AddTextList({
	Name = "Ignored Parts",
	Description = "Parts with these names stay solid, for example the floor",
	Default = {},
	Placeholder = "Add part name...",
	Callback = function()
		refresh()
	end,
})
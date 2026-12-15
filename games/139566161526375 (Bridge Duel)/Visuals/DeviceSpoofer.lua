local core, tab = ...
local BridgeDuel = core.BridgeDuel
local services = BridgeDuel.services

local function apply(devicespoofer)
	local device = devicespoofer.Options["Device"]:Get()
	local gui = services.LocalPlayer.PlayerGui:FindFirstChild("TabList")
	local row = gui and gui.TabList.Middle:FindFirstChild(services.LocalPlayer.Name)
	if row then
		row.DeviceComputer.Visible = device == "Computer"
		row.DeviceGamepad.Visible = device == "Gamepad"
		row.DeviceMobile.Visible = device == "Mobile"
	end
	local fire = BridgeDuel.path(BridgeDuel.Blink, "player_state", "device_type_changed", "fire")
	if fire then
		fire(device)
	end
end

local devicespoofer
devicespoofer = tab:CreateModule({
	Name = "DeviceSpoofer",
	Description = "Shows another device next to your name",
	Suffix = "Computer",
	Callback = function(enabled)
		if enabled then
			apply(devicespoofer)
		end
	end,
})

devicespoofer:AddDropdown({
	Name = "Device",
	Options = {"Computer", "Gamepad", "Mobile"},
	Default = "Computer",
	Callback = function(value)
		devicespoofer:SetSuffix(value)
		if devicespoofer.Enabled then
			apply(devicespoofer)
		end
	end,
})

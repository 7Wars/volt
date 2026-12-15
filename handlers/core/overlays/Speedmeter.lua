local core = ...

local Players = game:GetService("Players")

local Units = {
	["studs/s"] = 1,
	["m/s"] = 0.28,
	["km/h"] = 1.008,
	["mph"] = 0.6264,
}
local UnitNames = {"studs/s", "m/s", "km/h", "mph"}

local unitOption
local horizontalOption
local lastPosition
local lastTime = os.clock()

local function rootPosition()
	local character = Players.LocalPlayer.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if not rootPart then
		return nil
	end
	if horizontalOption.Value then
		return rootPart.Position * Vector3.new(1, 0, 1)
	end
	return rootPart.Position
end

core.CreateOverlay({
	Name = "Speedmeter",
	Description = "Shows how fast you are moving",
	Slot = 4,
	Text = "0 studs/s",
	OnEnabled = function(overlay, enabled)
		lastPosition = nil
		lastTime = os.clock()
	end,
	Setup = function(overlay)
		local module = overlay.Module
		unitOption = module:AddDropdown({
			Name = "Unit",
			Description = "Studs per second, meters per second, kilometers per hour or miles per hour",
			Options = UnitNames,
			Default = "studs/s",
		})
		horizontalOption = module:AddToggle({
			Name = "Horizontal Only",
			Description = "Ignores falling and jumping so only walking speed counts",
			Default = true,
		})
	end,
	Update = function(overlay)
		local now = os.clock()
		local passed = now - lastTime
		if passed < 0.2 then
			return
		end
		local position = rootPosition()
		if position and lastPosition then
			local studsPerSecond = (position - lastPosition).Magnitude / passed
			local unit = unitOption.Value
			local value = studsPerSecond * (Units[unit] or 1)
			overlay:SetText(math.floor(value + 0.5) .. " " .. unit)
		end
		lastPosition = position
		lastTime = now
	end,
})

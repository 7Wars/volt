local core = ...

local elapsed = 1
local styleOption
local colorOption

local function readPing()
	local ok, value = pcall(function()
		return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
	end)
	if ok and type(value) == "number" then
		return math.floor(value + 0.5)
	end
	return 0
end

local function colorFor(ping)
	if ping <= 80 then
		return Color3.fromRGB(90, 220, 120)
	end
	if ping <= 160 then
		return Color3.fromRGB(245, 200, 70)
	end
	return Color3.fromRGB(240, 85, 85)
end

core.CreateOverlay({
	Name = "Ping",
	Description = "Shows your connection delay to the server",
	Slot = 1,
	Text = "0 ms",
	Setup = function(overlay)
		local module = overlay.Module
		styleOption = module:AddDropdown({
			Name = "Style",
			Description = "How the number is written",
			Options = {"0 ms", "Ping: 0 ms"},
			Default = "0 ms",
		})
		colorOption = module:AddToggle({
			Name = "Color By Value",
			Description = "Green when low, yellow when it rises, red when it is high",
			Default = false,
		})
	end,
	Update = function(overlay, deltaTime)
		elapsed = elapsed + deltaTime
		if elapsed < 0.5 then
			return
		end
		elapsed = 0
		local ping = readPing()
		if styleOption.Value == "Ping: 0 ms" then
			overlay:SetText("Ping: " .. ping .. " ms")
		else
			overlay:SetText(ping .. " ms")
		end
		overlay.TextColor = colorOption.Value and colorFor(ping) or nil
	end,
})

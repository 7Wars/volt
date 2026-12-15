local core = ...

local elapsed = 1
local unitOption

local function readMemory()
	local ok, value = pcall(function()
		return game:GetService("Stats").PerformanceStats.Memory:GetValue()
	end)
	if ok and type(value) == "number" then
		return value
	end
	local fallbackOk, fallback = pcall(function()
		return game:GetService("Stats"):GetTotalMemoryUsageMb()
	end)
	if fallbackOk and type(fallback) == "number" then
		return fallback
	end
	return 0
end

core.CreateOverlay({
	Name = "Memory",
	Description = "Shows how much memory Roblox is using",
	Slot = 3,
	Text = "0 MB",
	Setup = function(overlay)
		unitOption = overlay.Module:AddDropdown({
			Name = "Unit",
			Description = "Megabytes or gigabytes",
			Options = {"MB", "GB"},
			Default = "MB",
		})
	end,
	Update = function(overlay, deltaTime)
		elapsed = elapsed + deltaTime
		if elapsed < 1 then
			return
		end
		elapsed = 0
		local megabytes = readMemory()
		if unitOption.Value == "GB" then
			overlay:SetText(string.format("%.2f GB", megabytes / 1024))
		else
			overlay:SetText(math.floor(megabytes) .. " MB")
		end
	end,
})

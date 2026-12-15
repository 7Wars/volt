local core = ...

local frameCount = 0
local elapsed = 0
local styleOption
local colorOption

local function colorFor(framesPerSecond)
	if framesPerSecond >= 50 then
		return Color3.fromRGB(90, 220, 120)
	end
	if framesPerSecond >= 30 then
		return Color3.fromRGB(245, 200, 70)
	end
	return Color3.fromRGB(240, 85, 85)
end

core.CreateOverlay({
	Name = "FPS",
	Description = "Shows your frames per second",
	Slot = 0,
	Text = "0 FPS",
	Setup = function(overlay)
		local module = overlay.Module
		styleOption = module:AddDropdown({
			Name = "Style",
			Description = "How the number is written",
			Options = {"0 FPS", "FPS: 0"},
			Default = "0 FPS",
		})
		colorOption = module:AddToggle({
			Name = "Color By Value",
			Description = "Green when smooth, yellow when it dips, red when it is low",
			Default = false,
		})
	end,
	Update = function(overlay, deltaTime)
		frameCount = frameCount + 1
		elapsed = elapsed + deltaTime
		if elapsed < 0.5 then
			return
		end
		local framesPerSecond = math.floor(frameCount / elapsed + 0.5)
		frameCount = 0
		elapsed = 0
		if styleOption.Value == "FPS: 0" then
			overlay:SetText("FPS: " .. framesPerSecond)
		else
			overlay:SetText(framesPerSecond .. " FPS")
		end
		overlay.TextColor = colorOption.Value and colorFor(framesPerSecond) or nil
	end,
})

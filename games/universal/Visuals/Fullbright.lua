local core, tab = ...
local Lighting = game:GetService("Lighting")
local saved

tab:CreateModule({
	Name = "Fullbright",
	Description = "Remove darkness",
	Callback = function(enabled)
		if enabled then
			saved = {Lighting.Brightness, Lighting.GlobalShadows, Lighting.Ambient}
			Lighting.Brightness = 2
			Lighting.GlobalShadows = false
			Lighting.Ambient = Color3.fromRGB(200, 200, 200)
		elseif saved then
			Lighting.Brightness, Lighting.GlobalShadows, Lighting.Ambient = saved[1], saved[2], saved[3]
		end
	end,
})
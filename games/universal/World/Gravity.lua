local core, tab = ...
local original = workspace.Gravity

local gravity
gravity = tab:CreateModule({
	Name = "Gravity",
	Description = "Changes gravity",
	Callback = function(enabled)
		workspace.Gravity = enabled and gravity.Options["Gravity"]:Get() or original
	end,
})

gravity:AddSlider({
	Name = "Gravity",
	Min = 10,
	Max = 300,
	Default = 80,
	Callback = function(value)
		if gravity.Enabled then
			workspace.Gravity = value
		end
	end,
})

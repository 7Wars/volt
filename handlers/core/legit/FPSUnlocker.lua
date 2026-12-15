local core = ...
local tab = core.Legit[1]

local Uncap = 9999
local cap = 240
local fpsunlocker
local function Apply(enabled)
	if type(setfpscap) ~= "function" then
		return
	end
	pcall(setfpscap, enabled and cap or 60)
end

fpsunlocker = tab:CreateModule({
	Name = "FPS Unlocker",
	Description = "Raise the frame rate cap",
	Default = true,
	Callback = Apply,
})

fpsunlocker:AddSlider({
	Name = "Cap",
	Min = 60,
	Max = 360,
	Step = 1,
	Default = 240,
	Special = {Value = Uncap, Label = "Uncapped"},
	Callback = function(value)
		cap = value
		if fpsunlocker.Enabled then
			Apply(true)
		end
	end,
})
if fpsunlocker.Enabled then
	Apply(true)
end

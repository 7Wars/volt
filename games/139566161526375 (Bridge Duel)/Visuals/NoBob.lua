local core, tab = ...

local loopId = 0

local function mesh()
	local camera = workspace.CurrentCamera
	local viewmodel = camera and camera:FindFirstChild("Viewmodel")
	local sword = viewmodel and viewmodel:FindFirstChild("WoodenSword")
	local part = sword and sword:FindFirstChild("MainPart")
	return part and part:FindFirstChild("Mesh")
end

local nobob
local function apply(zero)
	local meshPart = mesh()
	if not meshPart then
		return
	end
	if zero then
		meshPart.Offset = Vector3.zero
	else
		meshPart.Offset = Vector3.new(nobob.Options["X"]:Get(), nobob.Options["Y"]:Get(), nobob.Options["Z"]:Get())
	end
end

nobob = tab:CreateModule({
	Name = "NoBob",
	Description = "Moves the viewmodel sword out of the way",
	Callback = function(enabled)
		loopId = loopId + 1
		local mine = loopId
		if not enabled then
			return apply(true)
		end
		task.spawn(function()
			while nobob.Enabled and mine == loopId do
				apply(false)
				task.wait()
			end
		end)
	end,
})

nobob:AddSlider({
	Name = "X",
	Min = 0,
	Max = 10,
	Default = 2,
})
nobob:AddSlider({
	Name = "Y",
	Min = 0,
	Max = 5,
	Default = 1,
})
nobob:AddSlider({
	Name = "Z",
	Min = 0,
	Max = 10,
	Default = 1,
})

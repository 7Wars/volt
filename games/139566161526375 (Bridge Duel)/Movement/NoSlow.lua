local core, tab = ...
local BridgeDuel = core.BridgeDuel

local connection

tab:CreateModule({
	Name = "NoSlow",
	Description = "Keeps your walk speed at 16",
	Callback = function(enabled)
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if not enabled then
			return
		end
		local humanoid = BridgeDuel.humanoid()
		if not humanoid then
			return
		end
		humanoid.WalkSpeed = 16
		connection = humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
			if humanoid.WalkSpeed ~= 16 then
				humanoid.WalkSpeed = 16
			end
		end)
	end,
})

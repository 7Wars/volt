local core, tab = ...
local BridgeDuel = core.BridgeDuel

local connection

local velocity
velocity = tab:CreateModule({
	Name = "Velocity",
	Description = "Ignores knockback",
	Suffix = "Legacy",
	Callback = function(enabled)
		local ok, remote = pcall(function()
			return BridgeDuel.Knit.GetService("CombatService").KnockBackApplied._re
		end)
		if not (ok and remote and remote.OnClientEvent) then
			return BridgeDuel.missing(velocity, "KnockBackApplied")
		end
		if enabled then
			connection = getconnections(remote.OnClientEvent)[1]
			if connection and connection.Function then
				connection:Disable()
			end
		elseif connection then
			connection:Enable()
			connection = nil
		end
	end,
})

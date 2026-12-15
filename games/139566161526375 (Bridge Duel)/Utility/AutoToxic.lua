local core, tab = ...
local BridgeDuel = core.BridgeDuel
local services = BridgeDuel.services

local signal

local autotoxic
autotoxic = tab:CreateModule({
	Name = "AutoToxic",
	Description = "Sends a chat message when you kill someone",
	Callback = function(enabled)
		if signal then
			signal:Disconnect()
			signal = nil
		end
		if not enabled then
			return
		end
		local ok, remote = pcall(function()
			return BridgeDuel.Knit.GetService("CombatService").OnKill._re
		end)
		if not (ok and remote and remote.OnClientEvent) then
			return BridgeDuel.missing(autotoxic, "OnKill")
		end
		signal = remote.OnClientEvent:Connect(function(killerData, victimData)
			if type(killerData) ~= "table" or type(victimData) ~= "table" then
				return
			end
			local killer = BridgeDuel.playerByEntityId(killerData.Id)
			local killed = BridgeDuel.playerByEntityId(victimData.Id)
			if killer == services.LocalPlayer and killed and killed ~= services.LocalPlayer then
				local msgs = BridgeDuel.data("killmsg")
				if type(msgs) == "table" and #msgs > 0 then
					BridgeDuel.chat((msgs[math.random(1, #msgs)]:gsub("{plr}", killed.Name)))
				end
			end
		end)
	end,
})

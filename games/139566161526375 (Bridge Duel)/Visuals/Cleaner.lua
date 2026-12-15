local core, tab = ...
local BridgeDuel = core.BridgeDuel

tab:CreateModule({
	Name = "Cleaner",
	Description = "Hides the game's notification popups",
	Callback = function(enabled)
		local gui = BridgeDuel.services.LocalPlayer.PlayerGui:FindFirstChild("Notifications")
		if gui then
			gui.Enabled = not enabled
		end
	end,
})

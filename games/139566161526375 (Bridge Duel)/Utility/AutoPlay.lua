local core, tab = ...
local BridgeDuel = core.BridgeDuel
local services = BridgeDuel.services

local running = false

local autoplay
autoplay = tab:CreateModule({
	Name = "AutoPlay",
	Description = "Queues the next match when one ends",
	Callback = function(enabled)
		running = enabled
		if not enabled then
			return
		end
		local Knit, Data = BridgeDuel.Knit, BridgeDuel.ServerData
		if not (Knit and Data) then
			return BridgeDuel.missing(autoplay, not Knit and "Knit" or "ServerData")
		end
		task.spawn(function()
			while running do
				task.wait(2)
				local gui = services.LocalPlayer.PlayerGui:FindFirstChild("Hotbar")
				local main = gui and gui:FindFirstChild("MainFrame")
				local endFrame = main and main:FindFirstChild("GameEndFrame")
				local matchFrame = main and main:FindFirstChild("MatchmakingFrame")
				if endFrame and endFrame.Visible and matchFrame and not matchFrame.Visible and Data.Submode ~= "Playground" then
					Knit.GetController("MatchController"):EnterQueue(Data.Submode)
				end
			end
		end)
	end,
})

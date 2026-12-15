return function(core)
	local Volt = core.Volt
	local Players = game:GetService("Players")
	local LocalPlayer = Players.LocalPlayer
	local blacklist = Volt.Blacklist

	local Black = Color3.fromRGB(0, 0, 0)
	local AlertColor = Color3.fromRGB(255, 72, 84)
	local seen = {}

	local function active(entry)
		return entry ~= nil and entry.Enabled == true
	end

	local function mark(player, entry)
		if active(entry) and entry.Actions.Highlight then
			Volt:MarkPlayer(player, "blacklist", {
				Color = Black,
				OutlineColor = Color3.fromRGB(38, 38, 38),
				FillTransparency = 0.2,
				Label = "BLACKLISTED",
				TagColor = Black,
				TagText = Color3.new(1, 1, 1),
				IconColor = AlertColor,
				Priority = 1,
			})
		else
			Volt:UnmarkPlayer(player, "blacklist")
		end
	end

	local function act(player, entry)
		if entry.Actions.Notify then
			Volt:Notify({
				Title = player.Name .. " is blacklisted",
				Text = "is in this server",
				Type = "Alert",
				Duration = 7,
			})
		end
		if entry.Actions.Popup then
			Volt:ShowPlayerPopup({
				Title = "Blacklisted player",
				Player = player,
				Color = AlertColor,
				TitleColor = Color3.fromRGB(235, 235, 235),
				Reason = "On your blacklist, in this server",
			})
		end
		if entry.OnJoin and entry.OnJoin ~= "None" then
			task.delay(1.6, function()
				Volt:RunLeaveMode(entry.OnJoin, player.Name .. " is blacklisted")
			end)
		end
	end

	local function check(player)
		if player == LocalPlayer then
			return
		end
		local entry = blacklist:Get(player)
		if not active(entry) then
			seen[player.UserId] = nil
			Volt:UnmarkPlayer(player, "blacklist")
			return
		end
		mark(player, entry)
		if not seen[player.UserId] then
			seen[player.UserId] = true
			act(player, entry)
		end
	end

	blacklist:OnChanged(function()
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer then
				if not active(blacklist:Get(player)) then
					seen[player.UserId] = nil
				end
				check(player)
			end
		end
	end)

	table.insert(
		Volt._connections,
		Players.PlayerAdded:Connect(function(player)
			task.defer(check, player)
		end)
	)
	table.insert(
		Volt._connections,
		Players.PlayerRemoving:Connect(function(player)
			local entry = blacklist:Get(player)
			if active(entry) and seen[player.UserId] and entry.Actions.Notify then
				Volt:Notify({
					Title = player.Name .. " left",
					Text = "Blacklisted player left the server",
					Type = "Info",
					Duration = 4,
				})
			end
			seen[player.UserId] = nil
		end)
	)

	task.spawn(function()
		blacklist:Load()
		local elapsed = 0
		while not Volt._ready and elapsed < 15 do
			task.wait(0.25)
			elapsed = elapsed + 0.25
		end
		task.wait(1.5)
		if Volt._unloaded then
			return
		end
		for _, player in ipairs(Players:GetPlayers()) do
			check(player)
		end
	end)
end

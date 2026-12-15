local core, tab = ...
local BridgeDuel = core.BridgeDuel
local services = BridgeDuel.services
local Volt = core.Volt

local StaffRed = Color3.fromRGB(255, 64, 64)

local running = false
local present = {}

local names = {}
for _, name in ipairs(BridgeDuel.data("staff") or {}) do
	names[string.lower(name)] = true
end

local function staffRole(player)
	local rank = BridgeDuel.Rank
	if rank then
		for _, role in ipairs(rank) do
			if type(role) == "table" and role.Name == "Admin" and type(role.Users) == "table" and table.find(role.Users, player.UserId) then
				return "Admin"
			end
		end
	end
	if names[string.lower(player.Name)] then
		return "Listed staff member"
	end
	return nil
end

local function isStaff(player)
	return staffRole(player) ~= nil
end

core.IsStaff = isStaff
core.Volt:OnUnload(function()
	if core.IsStaff == isStaff then
		core.IsStaff = nil
	end
	Volt:UnmarkAll("staff")
end)

local staffdetector

local function option(name)
	local option = staffdetector and staffdetector.Options[name]
	return option and option:Get()
end

local function markStaff(player)
	Volt:MarkPlayer(player, "staff", {
		Color = StaffRed,
		FillTransparency = 0.4,
		Label = "STAFF",
		Priority = 2,
	})
end

staffdetector = tab:CreateModule({
	Name = "StaffDetector",
	Description = "Warns you when a staff member is in the server: notification, popup, red highlight, and an optional leave / server hop",
	Callback = function(enabled)
		running = enabled
		table.clear(present)
		Volt:UnmarkAll("staff")
		if not enabled then
			return
		end
		task.spawn(function()
			while running do
				task.wait(1)
				for _, player in ipairs(services.Players:GetPlayers()) do
					local role = player ~= services.LocalPlayer and staffRole(player)
					if role and not present[player.Name] then
						present[player.Name] = player
						if option("Notify") then
							core:Notify("Staff detected", player.Name .. " (" .. role .. ")", "Alert")
						end
						if option("Highlight") then
							markStaff(player)
						end
						if option("Popup") then
							Volt:ShowPlayerPopup({
								Title = "Staff detected",
								Player = player,
								Color = StaffRed,
								TitleColor = Color3.fromRGB(235, 235, 235),
								Reason = role .. " in this server",
							})
						end
						local action = option("Action")
						if action and action ~= "None" then
							task.wait(2.5)
							Volt:RunLeaveMode(action, "Staff detected: " .. player.Name)
						end
					end
				end
				for name, player in pairs(present) do
					if not services.Players:FindFirstChild(name) then
						present[name] = nil
						Volt:UnmarkPlayer(player, "staff")
						if option("Notify") then
							core:Notify("Staff left", name, "Info")
						end
					end
				end
			end
			table.clear(present)
			Volt:UnmarkAll("staff")
		end)
	end,
})

staffdetector:AddToggle({
	Name = "Notify",
	Description = "Show a notification when staff joins",
	Default = true,
})
staffdetector:AddToggle({
	Name = "Highlight",
	Description = "Highlight staff in red with a STAFF tag",
	Default = true,
	Callback = function(value)
		for _, player in pairs(present) do
			if value then
				markStaff(player)
			else
				Volt:UnmarkPlayer(player, "staff")
			end
		end
	end,
})
staffdetector:AddToggle({
	Name = "Popup",
	Description = "Show a popup with the staff member's avatar, name and reason",
	Default = true,
})
staffdetector:AddDropdown({
	Name = "Action",
	Description = "What to do when staff is detected",
	Options = {"None", "Leave", "Server Hop"},
	Default = "None",
})

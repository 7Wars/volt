local core = ...
local tab = core.Settings[2]
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local server = tab:CreateModule({
	Name = "Server",
	Description = "Rejoin, switch or hop between servers",
	AlwaysOn = true,
})

server:AddButton({
	Name = "Rejoin Server",
	Description = "Rejoin this exact server",
	Callback = function()
		core:Notify("Server", "Rejoining...", "Info")
		TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
	end,
})
server:AddButton({
	Name = "New Server",
	Description = "Join a fresh server picked by Roblox",
	Callback = function()
		core:Notify("Server", "Joining a new server...", "Info")
		TeleportService:Teleport(game.PlaceId, LocalPlayer)
	end,
})

local mode = server:AddDropdown({
	Name = "Hop Mode",
	Description = "Which public server Server Hop picks",
	Options = {"Smallest", "Random", "Largest"},
	Default = "Smallest",
})

local busy = false
local function hop()
	if busy then
		return
	end
	busy = true
	core:Notify("Server", "Searching for a server...", "Info")
	task.spawn(function()
		local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(game.PlaceId)
		local ok, result = pcall(function()
			return game:HttpGet(url)
		end)
		local data = ok and select(2, pcall(HttpService.JSONDecode, HttpService, result))
		local list = {}
		if type(data) == "table" and type(data.data) == "table" then
			for _, candidate in ipairs(data.data) do
				if candidate.id ~= game.JobId and candidate.playing and candidate.maxPlayers and candidate.playing < candidate.maxPlayers then
					list[#list + 1] = candidate
				end
			end
		end
		if #list == 0 then
			core:Notify("Server", "No other server found", "Warning")
			busy = false
			return
		end
		local pick
		local selectedMode = mode.Value
		if selectedMode == "Random" then
			pick = list[math.random(#list)]
		elseif selectedMode == "Largest" then
			pick = list[#list]
		else
			pick = list[1]
		end
		TeleportService:TeleportToPlaceInstance(game.PlaceId, pick.id, LocalPlayer)
		task.delay(10, function()
			busy = false
		end)
	end)
end

server:AddButton({
	Name = "Server Hop",
	Description = "Join a different public server using the Hop Mode",
	Callback = hop,
})

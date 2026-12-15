local core = ...
local tab = core.Legit[1]

local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local Players = game:GetService("Players")

local connection
local rejoining = false
local autorejon

local function Rejoin()
	if rejoining then
		return
	end
	rejoining = true

	local placeId = game.PlaceId
	local servers = {}
	local ok, response = pcall(function()
		return HttpService:JSONDecode(
			game:HttpGet("https://games.roblox.com/v1/games/" .. placeId .. "/servers/Public?sortOrder=Desc&limit=100")
		)
	end)
	if ok and type(response) == "table" and type(response.data) == "table" then
		for _, server in ipairs(response.data) do
			if server.playing < server.maxPlayers and server.id ~= game.JobId then
				servers[#servers + 1] = server
			end
		end
	end

	local target = #servers > 0 and servers[math.random(1, math.min(#servers, 10))]
	local sent = pcall(function()
		if target then
			TeleportService:TeleportToPlaceInstance(placeId, target.id, Players.LocalPlayer)
		else
			TeleportService:Teleport(placeId, Players.LocalPlayer)
		end
	end)
	if not sent then
		rejoining = false
		return
	end
	task.delay(15, function()
		rejoining = false
	end)
end

local function Apply(enabled)
	if connection then
		connection:Disconnect()
		connection = nil
	end
	rejoining = false
	if not enabled then
		return
	end
	connection = GuiService.ErrorMessageChanged:Connect(function(message)
		local code = GuiService:GetErrorCode()
		if code == Enum.ConnectionError.DisconnectConnectionLost then
			return
		end
		if tostring(message):lower():find("ban") then
			return
		end
		Rejoin()
	end)
end

autorejon = tab:CreateModule({
	Name = "Auto Rejoin",
	Description = "Rejoin if you ever get kicked",
	Default = false,
	Callback = Apply,
})

if autorejon.Enabled then
	Apply(true)
end
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local GlobalEnvironment = (getgenv and getgenv()) or _G

local Targeting = {
	Version = 5,
	Current = nil,
	Priorities = {"Distance", "Health", "Health %", "Highest Health", "Angle", "Cursor", "Balanced"},
	Config = {
		Range = 100,
		Priority = "Distance",
		TeamCheck = true,
		IgnoreDead = true,
		IgnoreFriends = false,
		IgnoreVoltFriends = true,
		IgnoreForceField = false,
		IgnoreInvisible = false,
		Players = true,
		NPCs = false,
		WallCheck = false,
		Fov = 0,
		Limit = 1,
		Sticky = 0,
		HealthWeight = 0.5,
		Interval = 0.05,
		Ignore = {},
	},
}

local watchers = {}
local connections = {}
local cachedList = {}
local lastRefresh = 0
local destroyed = false
local friendCache = {}
local sticky = setmetatable({}, {__mode = "k"})

local npcSet = {}
local npcProxy = setmetatable({}, {__mode = "k"})
local npcConnections

local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Exclude
pcall(function()
	wallParams.RespectCanCollide = true
end)

local function addNpc(model)
	if not model or not model:IsA("Model") then
		return
	end
	if model == LocalPlayer.Character then
		return
	end
	if Players:GetPlayerFromCharacter(model) then
		return
	end
	npcSet[model] = true
end

local function startNpcWatch()
	if npcConnections then
		return
	end
	npcConnections = {}
	task.spawn(function()
		local count = 0
		for _, descendant in ipairs(Workspace:GetDescendants()) do
			if destroyed or not npcConnections then
				return
			end
			if descendant:IsA("Humanoid") then
				addNpc(descendant.Parent)
			end
			count = count + 1
			if count % 4000 == 0 then
				task.wait()
			end
		end
	end)
	table.insert(
		npcConnections,
		Workspace.DescendantAdded:Connect(function(descendant)
			if descendant:IsA("Humanoid") then
				task.defer(addNpc, descendant.Parent)
			end
		end)
	)
	table.insert(
		npcConnections,
		Workspace.DescendantRemoving:Connect(function(descendant)
			if descendant:IsA("Humanoid") then
				npcSet[descendant.Parent] = nil
			end
		end)
	)
end

local function stopNpcWatch()
	if not npcConnections then
		return
	end
	for _, npcConnection in ipairs(npcConnections) do
		pcall(function()
			npcConnection:Disconnect()
		end)
	end
	npcConnections = nil
	table.clear(npcSet)
end

local function npcSubject(model)
	local proxy = npcProxy[model]
	if proxy then
		return proxy
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local display = humanoid and humanoid.DisplayName ~= "" and humanoid.DisplayName or model.Name
	proxy = {
		Name = model.Name,
		DisplayName = display,
		UserId = 0,
		Team = nil,
		Character = model,
		IsNPC = true,
	}
	npcProxy[model] = proxy
	return proxy
end

local function getCharacterParts(subject)
	local character = subject and subject.Character
	if not character or not character:IsA("Model") or not character:IsDescendantOf(Workspace) then
		return nil
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")

	if not humanoid then
		humanoid = character:FindFirstChildWhichIsA("Humanoid", true)
	end
	if not root then
		root = character:FindFirstChild("HumanoidRootPart", true)
	end
	if not root then
		root = character.PrimaryPart
	end

	if not humanoid or not root or not root:IsA("BasePart") then
		return nil
	end

	return character, humanoid, root
end

local function getLocalRoot()
	local _, _, root = getCharacterParts(LocalPlayer)
	return root
end

local function isNpc(subject)
	return type(subject) == "table" and subject.IsNPC == true
end

local function isFriend(player)
	if isNpc(player) then
		return false
	end
	if friendCache[player.UserId] ~= nil then
		return friendCache[player.UserId]
	end

	friendCache[player.UserId] = false
	task.spawn(function()
		local ok, result = pcall(function()
			return LocalPlayer:IsFriendsWith(player.UserId)
		end)
		if ok then
			friendCache[player.UserId] = result == true
		end
	end)
	return false
end

local function isVoltFriend(player)
	if isNpc(player) then
		return false
	end
	local lib = GlobalEnvironment.VoltLib
	if lib and lib.Friends and lib.Friends.IsFriend then
		local ok, result = pcall(lib.Friends.IsFriend, lib.Friends, player)
		return ok and result == true
	end
	return false
end

local function sameTeam(player)
	if not LocalPlayer.Team or not player.Team then
		return false
	end
	return LocalPlayer.Team == player.Team
end

local function isInvisible(character, root)
	local seen = false
	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") and part ~= root and part.Name ~= "HumanoidRootPart" then
			seen = true
			if part.Transparency < 0.9 then
				return false
			end
		end
	end
	return seen
end

local function makeInfo(subject, localRoot, camera)
	local character, humanoid, root = getCharacterParts(subject)
	if not character then
		return nil
	end

	local position = root.Position
	local distance = (position - localRoot.Position).Magnitude
	local health = humanoid.Health
	local maxHealth = humanoid.MaxHealth
	if maxHealth <= 0 then
		maxHealth = 100
	end

	local cursorDistance = math.huge
	local angle = 0

	if camera then
		local viewportPoint, onScreen = camera:WorldToViewportPoint(position)
		if onScreen then
			local mouse = UserInputService:GetMouseLocation()
			cursorDistance = (Vector2.new(viewportPoint.X, viewportPoint.Y) - mouse).Magnitude
		end

		local direction = position - camera.CFrame.Position
		if direction.Magnitude > 0 then
			angle = math.deg(math.acos(math.clamp(camera.CFrame.LookVector:Dot(direction.Unit), -1, 1)))
		end
	end

	return {
		Player = subject,
		IsNPC = isNpc(subject),
		Character = character,
		Humanoid = humanoid,
		Root = root,
		Name = subject.Name,
		DisplayName = subject.DisplayName,
		UserId = subject.UserId,
		Health = health,
		MaxHealth = maxHealth,
		HealthPercent = math.clamp(health / maxHealth, 0, 1),
		Position = position,
		Distance = distance,
		Team = subject.Team,
		Cursor = cursorDistance,
		Angle = angle,
		Status = humanoid.Health <= 0 and "Dead" or "Normal",
		Flags = {
			ForceField = character:FindFirstChildOfClass("ForceField") ~= nil,
			Friend = friendCache[subject.UserId] == true,
			Low = health / maxHealth <= 0.3,
			VoltFriend = false,
		},
	}
end

local function mergeOptions(options)
	local merged = {}
	for key, value in pairs(Targeting.Config) do
		merged[key] = value
	end
	if options then
		for key, value in pairs(options) do
			merged[key] = value
		end
	end
	return merged
end

local function ignored(info, options)
	local ignore = options.Ignore
	return ignore and (ignore[info.Name] or ignore[string.lower(info.Name)] or (info.UserId ~= 0 and ignore[info.UserId])) or false
end

local function rejectReason(info, options)
	if info.IsNPC then
		if not options.NPCs then
			return "NPC (NPCs are off in Targets)"
		end
	elseif options.Players == false then
		return "player (Players are off in Targets)"
	end
	if ignored(info, options) then
		return "in the Ignore list"
	end
	if options.IgnoreDead and info.Health <= 0 then
		return "dead"
	end
	if options.Range and options.Range > 0 and info.Distance > options.Range then
		return string.format("out of range (%.1f > %s studs)", info.Distance, tostring(options.Range))
	end
	if options.TeamCheck and sameTeam(info.Player) then
		return "same team (Team Check)"
	end
	if options.IgnoreFriends and isFriend(info.Player) then
		return "Roblox friend (Ignore Friends)"
	end
	if options.IgnoreVoltFriends and isVoltFriend(info.Player) then
		info.Flags.VoltFriend = true
		return "Volt friend"
	end
	if options.IgnoreForceField and info.Flags.ForceField then
		return "has a forcefield"
	end
	if options.IgnoreInvisible then
		if info.Invisible == nil then
			info.Invisible = isInvisible(info.Character, info.Root)
		end
		if info.Invisible then
			return "invisible (Ignore Invisible)"
		end
	end
	if options.Fov and options.Fov > 0 and info.Angle > options.Fov then
		return "outside the FOV limit"
	end
	return nil
end

local function isValid(info, options)
	if not info then
		return false
	end
	return rejectReason(info, options) == nil
end

local function wallBlocked(info)
	local camera = Workspace.CurrentCamera
	local origin = camera and camera.CFrame.Position
	if not origin then
		local root = getLocalRoot()
		origin = root and root.Position
	end
	if not origin then
		return false
	end
	wallParams.FilterDescendantsInstances = {LocalPlayer.Character, info.Character}
	local target = info.Root.Position
	return Workspace:Raycast(origin, target - origin, wallParams) ~= nil
end

local function scoreOf(info, options)
	local priority = options.Priority or "Distance"
	if priority == "Health" then
		return info.Health
	elseif priority == "Health %" then
		return info.HealthPercent
	elseif priority == "Highest Health" then
		return -info.Health
	elseif priority == "Angle" then
		return info.Angle
	elseif priority == "Cursor" then
		return info.Cursor
	elseif priority == "Balanced" then
		local healthWeight = math.clamp(options.HealthWeight or 0.5, 0, 1)
		local range = (options.Range and options.Range > 0) and options.Range or 100
		return (1 - healthWeight) * math.clamp(info.Distance / range, 0, 1) + healthWeight * info.HealthPercent
	end
	return info.Distance
end

local function refresh(force)
	local now = os.clock()
	local interval = Targeting.Config.Interval or 0.05
	if not force and now - lastRefresh < interval then
		return cachedList
	end
	lastRefresh = now

	local localRoot = getLocalRoot()
	local list = {}

	if not localRoot then
		cachedList = list
		return cachedList
	end

	local camera = Workspace.CurrentCamera
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer then
			local info = makeInfo(player, localRoot, camera)
			if info then
				list[#list + 1] = info
			end
		end
	end

	if npcConnections then
		for model in pairs(npcSet) do
			if model.Parent and not Players:GetPlayerFromCharacter(model) then
				local info = makeInfo(npcSubject(model), localRoot, camera)
				if info then
					list[#list + 1] = info
				end
			else
				npcSet[model] = nil
			end
		end
	end

	cachedList = list
	return cachedList
end

local function ranked(options, limit)
	local scored = {}
	for _, info in ipairs(refresh()) do
		if isValid(info, options) then
			scored[#scored + 1] = {
				info = info,
				score = scoreOf(info, options),
			}
		end
	end

	table.sort(scored, function(first, second)
		if first.score ~= second.score then
			return first.score < second.score
		end
		return first.info.Distance < second.info.Distance
	end)

	local out = {}
	for _, entry in ipairs(scored) do
		if not options.WallCheck or not wallBlocked(entry.info) then
			out[#out + 1] = entry.info
			if limit and #out >= limit then
				break
			end
		end
	end
	return out
end

function Targeting.Get(options)
	if destroyed then
		return nil
	end

	local settings = mergeOptions(options)
	local hold = tonumber(settings.Sticky) or 0
	local list = ranked(settings, hold <= 0 and 1 or nil)
	local chosen = list[1]

	if hold > 0 then
		local key = options or Targeting.Config
		local state = sticky[key]
		if chosen and state and state.player ~= chosen.Player and os.clock() - state.at < hold then
			for _, info in ipairs(list) do
				if info.Player == state.player then
					chosen = info
					break
				end
			end
		end
		if chosen then
			if not state or state.player ~= chosen.Player then
				sticky[key] = {
					player = chosen.Player,
					at = os.clock(),
				}
			end
		else
			sticky[key] = nil
		end
	end

	Targeting.Current = chosen
	return chosen
end

Targeting.Closest = Targeting.Get

function Targeting.List(options)
	if destroyed then
		return {}
	end

	local settings = mergeOptions(options)
	local limit = settings.Limit or 0
	return ranked(settings, limit > 0 and limit or nil)
end

function Targeting.Info(player)
	if not player then
		return nil
	end

	local localRoot = getLocalRoot()
	if not localRoot then
		return nil
	end

	return makeInfo(player, localRoot, Workspace.CurrentCamera)
end

function Targeting.IsValid(player, options)
	if not player or destroyed then
		return false
	end

	local info = Targeting.Info(player)
	local settings = mergeOptions(options)
	if not isValid(info, settings) then
		return false
	end
	return not (settings.WallCheck and wallBlocked(info))
end

function Targeting.Explain(options)
	local settings = mergeOptions(options)
	local output = {}
	local seen = {}

	for _, info in ipairs(refresh(true)) do
		seen[info.Player] = true
		local reason = rejectReason(info, settings)
		if not reason and settings.WallCheck and wallBlocked(info) then
			reason = "behind a wall (Wall Check)"
		end

		output[#output + 1] = {
			Name = info.Name,
			Distance = math.floor(info.Distance),
			Reason = reason or "valid",
		}
	end

	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer and not seen[player] then
			output[#output + 1] = {
				Name = player.Name,
				Distance = -1,
				Reason = "character, Humanoid, or HumanoidRootPart not available",
			}
		end
	end

	return output
end

function Targeting.SetConfig(values)
	for key, value in pairs(values) do
		Targeting.Config[key] = value
		if key == "NPCs" then
			if value then
				startNpcWatch()
			else
				stopNpcWatch()
			end
		end
	end
	lastRefresh = 0
end

function Targeting.Invalidate()
	lastRefresh = 0
end

function Targeting.Watch(callback, options)
	local watcher = {
		callback = callback,
		options = options,
		lastPlayer = nil,
	}
	table.insert(watchers, watcher)

	return {
		Disconnect = function()
			local index = table.find(watchers, watcher)
			if index then
				table.remove(watchers, index)
			end
		end,
	}
end

function Targeting.Destroy()
	if destroyed then
		return
	end
	destroyed = true

	for _, connection in ipairs(connections) do
		pcall(function()
			connection:Disconnect()
		end)
	end

	stopNpcWatch()
	table.clear(connections)
	table.clear(watchers)
	table.clear(cachedList)
	table.clear(friendCache)
	Targeting.Current = nil

	if type(shared) == "table" and shared.TargetHud == Targeting then
		shared.TargetHud = nil
	end

	if GlobalEnvironment.VoltTargeting == Targeting then
		GlobalEnvironment.VoltTargeting = nil
	end
end

table.insert(
	connections,
	Players.PlayerAdded:Connect(function()
		Targeting.Invalidate()
	end)
)

table.insert(
	connections,
	Players.PlayerRemoving:Connect(function(player)
		friendCache[player.UserId] = nil
		Targeting.Invalidate()
	end)
)

table.insert(
	connections,
	LocalPlayer.CharacterAdded:Connect(function()
		Targeting.Invalidate()
	end)
)

table.insert(
	connections,
	LocalPlayer.CharacterRemoving:Connect(function()
		Targeting.Invalidate()
	end)
)

table.insert(
	connections,
	RunService.Heartbeat:Connect(function()
		if destroyed or #watchers == 0 then
			return
		end

		for _, watcher in ipairs(watchers) do
			local target = Targeting.Get(watcher.options)
			local player = target and target.Player or nil

			if player ~= watcher.lastPlayer then
				watcher.lastPlayer = player
				task.spawn(watcher.callback, target)
			end
		end
	end)
)

if type(shared) == "table" then
	shared.TargetHud = Targeting
end
GlobalEnvironment.VoltTargeting = Targeting

return Targeting

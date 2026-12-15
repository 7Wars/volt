local core = ...

core.modules:Remove("Fly")
core.modules:Remove("Infinite Jump")
core.modules:Remove("MouseTP")
core.modules:Remove("Gravity")
core.modules:Remove("Crosshair")
core.modules:Remove("FOV Changer")
core.modules:Remove("Time Changer")
core.modules:Remove("Range")
core.modules:Remove("SpinBot")
core.modules:Remove("HighJump")
core.modules:Remove("Jesus")
core.modules:Remove("Swim")
core.modules:Remove("AnimationPlayer")

core.AutoRange = 22

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local BridgeDuel = {
	State = {},
	Hooks = {},
	Data = (core.GameRoot or (core.Base .. "/games/" .. tostring(core.PlaceId))) .. "/_data",
}
core.BridgeDuel = BridgeDuel

BridgeDuel.services = {
	Players = Players,
	LocalPlayer = LocalPlayer,
	RunService = game:GetService("RunService"),
	UserInputService = game:GetService("UserInputService"),
	Workspace = game:GetService("Workspace"),
	ReplicatedStorage = game:GetService("ReplicatedStorage"),
	TextChatService = game:GetService("TextChatService"),
}

function BridgeDuel.saveSetting(name, value)
	local instance = BridgeDuel.services.ReplicatedStorage
	for _, childName in ipairs({"Modules", "Knit", "Services", "SettingsService", "RF", "SaveSetting"}) do
		instance = instance and instance:WaitForChild(childName, 10)
	end
	if not instance then
		error("Bridge Duel SaveSetting RemoteFunction was not found")
	end
	return instance:InvokeServer(name, value)
end

task.spawn(function()
	local ok, err = pcall(BridgeDuel.saveSetting, "FieldOfView", 120)
	if not ok then
		warn("Could not save Bridge Duel field of view: " .. tostring(err))
	end
end)

function BridgeDuel.char()
	return LocalPlayer.Character
end
function BridgeDuel.root()
	local character = LocalPlayer.Character
	return character and character.PrimaryPart
end
function BridgeDuel.humanoid()
	local character = LocalPlayer.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end
function BridgeDuel.isAlive(character)
	if not character then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return character.PrimaryPart ~= nil and humanoid ~= nil and humanoid.Health > 0
end

function BridgeDuel.path(root, ...)
	local cur = root
	for _, key in ipairs({...}) do
		if type(cur) ~= "table" then
			return nil
		end
		cur = cur[key]
	end
	return cur
end

function BridgeDuel.getTool(name, includeBackpack)
	local character = LocalPlayer.Character
	if character then
		for _, child in ipairs(character:GetChildren()) do
			if child:IsA("Tool") and child.Name:lower():match(name) then
				return child
			end
		end
	end
	if includeBackpack ~= false then
		for _, child in ipairs(LocalPlayer.Backpack:GetChildren()) do
			if child:IsA("Tool") and child.Name:lower():match(name) then
				return child
			end
		end
	end
end

function BridgeDuel.chat(text)
	pcall(function()
		BridgeDuel.services.TextChatService.ChatInputBarConfiguration.TargetTextChannel:SendAsync(text)
	end)
end

local dataCache = {}
function BridgeDuel.data(name)
	if dataCache[name] ~= nil then
		return dataCache[name]
	end
	local ok, result = pcall(function()
		local path = BridgeDuel.Data .. "/" .. name .. ".lua"
		local callback
		if core.Source then
			callback = core.Source.Read(path)
		else
			callback = loadfile(path)
		end
		return callback and callback()
	end)
	dataCache[name] = ok and result or false
	return ok and result or nil
end

function BridgeDuel.hook(key, callback, wrapper)
	local hook = BridgeDuel.Hooks[key]
	if hook and hook.Fn == callback then
		return hook
	end
	hook = {
		Enabled = false,
		Fn = callback,
	}
	local old
	old = hookfunction(callback, function(...)
		return wrapper(hook, old, ...)
	end)
	BridgeDuel.Hooks[key] = hook
	return hook
end

function BridgeDuel.missing(module, what)
	core:Notify(core.GameName, what .. " not found, " .. module.Name .. " turned off", "Warning")
	module:SetEnabled(false, true)
end

local Paths = {
	Knit = {"Modules", "Knit", "Client"},
	Blink = {"Blink", "Client"},
	BDEntity = {"Modules", "Entity"},
	ServerData = {"Modules", "ServerData"},
	Rank = {"Constants", "Ranks"},
	Pickaxe = {"Constants", "Pickaxes"},
	RangedConstants = {"Constants", "Ranged"},
}

setmetatable(BridgeDuel, {
	__index = function(source, key)
		local path = Paths[key]
		if not path then
			return nil
		end
		local instance = BridgeDuel.services.ReplicatedStorage
		for _, name in ipairs(path) do
			instance = instance and instance:WaitForChild(name, 10)
		end
		if not instance then
			return nil
		end
		local ok, result = pcall(require, instance)
		if not ok then
			return nil
		end
		if key == "Knit" then
			local waited = 0
			while not result.IsStarted and waited < 10 do
				task.wait(0.1)
				waited = waited + 0.1
			end
		end
		rawset(source, key, result)
		return result
	end,
})

function BridgeDuel.playerByEntityId(id)
	local Entity = BridgeDuel.BDEntity
	if not (Entity and id) then
		return nil
	end
	for _, player in ipairs(Players:GetPlayers()) do
		local entity = Entity.FindByName(player.Name)
		if entity and entity.Id == id then
			return player
		end
	end
end
local core, tab = ...
local BridgeDuel = core.BridgeDuel
local services = BridgeDuel.services

local removed = {}

local function child(root, ...)
	local cur = root
	for _, name in ipairs({...}) do
		cur = cur and cur:FindFirstChild(name)
	end
	return cur
end

local function restore()
	for instance, parent in pairs(removed) do
		if parent and parent.Parent then
			instance.Parent = parent
		end
	end
	table.clear(removed)
end

tab:CreateModule({
	Name = "Disabler",
	Description = "Removes the ping and report remotes",
	Callback = function(enabled)
		if not enabled then
			return restore()
		end
		local replicatedStorage = services.ReplicatedStorage
		local list = {
			child(replicatedStorage, "Remotes", "GetActivePing"),
			child(replicatedStorage, "Modules", "Knit", "services", "NetworkService", "RF", "SendReport"),
		}
		for _, instance in ipairs(list) do
			removed[instance] = instance.Parent
			instance.Parent = nil
		end
	end,
})

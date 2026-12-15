local core, tab = ...
local BridgeDuel = core.BridgeDuel
local services = BridgeDuel.services

local effects = {}
local assets = services.ReplicatedStorage:FindFirstChild("Assets")
local folder = assets and assets:FindFirstChild("KillEffects")
if folder then
	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("ModuleScript") then
			effects[#effects + 1] = child.Name
		end
	end
end
if #effects == 0 then
	effects = {"LightningKillEffect"}
end

local signal

local killeffects
killeffects = tab:CreateModule({
	Name = "KillEffects",
	Description = "Plays a kill effect on every kill you get",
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
			return BridgeDuel.missing(killeffects, "OnKill")
		end
		signal = remote.OnClientEvent:Connect(function(killerData, victimData)
			if type(killerData) ~= "table" or type(victimData) ~= "table" then
				return
			end
			local killer = BridgeDuel.playerByEntityId(killerData.Id)
			local killed = BridgeDuel.playerByEntityId(victimData.Id)
			if killer ~= services.LocalPlayer or not killed or killed == services.LocalPlayer then
				return
			end
			local effect = folder and folder:FindFirstChild(killeffects.Options["Effect"]:Get())
			local root = killed.Character and killed.Character.PrimaryPart
			if effect and effect:IsA("ModuleScript") and root then
				require(effect)(root.Position)
			end
		end)
	end,
})

killeffects:AddDropdown({
	Name = "Effect",
	Options = effects,
	Default = table.find(effects, "LightningKillEffect") and "LightningKillEffect" or effects[1],
})

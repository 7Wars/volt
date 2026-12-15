local core, tab = ...
local BridgeDuel = core.BridgeDuel
local services = BridgeDuel.services

local running = false

local nofall
nofall = tab:CreateModule({
	Name = "NoFall",
	Description = "Cancels fall damage",
	Suffix = "Hook",
	Callback = function(enabled)
		running = enabled
		local fire = BridgeDuel.path(BridgeDuel.Blink, "player_state", "take_fall_damage", "fire")
		if fire then
			local hook = BridgeDuel.hook("nofall", fire, function(handle, old, args, ...)
				if handle.Enabled and type(args) == "number" and args ~= 0 then
					return old(0, ...)
				end
				return old(args, ...)
			end)
			hook.Enabled = enabled and nofall.Options["Method"]:Get() == "Hook"
		end
		if not enabled or nofall.Options["Method"]:Get() ~= "State" then
			return
		end
		task.spawn(function()
			while running do
				task.wait()
				local humanoid = BridgeDuel.isAlive(services.LocalPlayer.Character) and BridgeDuel.humanoid()
				if humanoid then
					local state = humanoid:GetState()
					if state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.FallingDown then
						humanoid:ChangeState(Enum.HumanoidStateType.Landed)
					end
				end
			end
		end)
	end,
})

nofall:AddDropdown({
	Name = "Method",
	Options = {"State", "Hook"},
	Default = "Hook",
	Callback = function(value)
		nofall:SetSuffix(value)
		if nofall.Enabled then
			nofall:SetEnabled(false)
			nofall:SetEnabled(true)
		end
	end,
})

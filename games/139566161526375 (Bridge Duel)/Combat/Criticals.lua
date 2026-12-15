local core, tab = ...
local BridgeDuel = core.BridgeDuel

local criticals
criticals = tab:CreateModule({
	Name = "Criticals",
	Description = "Every hit counts as a critical",
	Callback = function(enabled)
		local fire = BridgeDuel.path(BridgeDuel.Blink, "item_action", "attack_entity", "fire")
		if not fire then
			return BridgeDuel.missing(criticals, "Blink")
		end
		local hook = BridgeDuel.hook("crit", fire, function(handle, old, args, ...)
			if handle.Enabled and type(args) == "table" then
				args.is_crit = 1
			end
			return old(args, ...)
		end)
		hook.Enabled = enabled
	end,
})

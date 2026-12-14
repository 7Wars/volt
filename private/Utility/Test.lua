local core, tab = ...

local mod
mod = tab:CreateModule({
	Name = "Private Test",
	Description = "Whitelisted",
	Callback = function(enabled)
		core:Notify("Private Test", enabled and "Enabled" or "Disabled", enabled and "Success" or "Info")
	end,
})

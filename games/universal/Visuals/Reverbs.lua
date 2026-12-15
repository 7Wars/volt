local core, tab = ...

local SoundService = game:GetService("SoundService")

local Volt = core.Volt
local reverbs
local reverbConn
local originalReverb = SoundService.AmbientReverb

local reverbTypes = {}
for _, item in ipairs(Enum.ReverbType:GetEnumItems()) do
	if item ~= Enum.ReverbType.NoReverb then
		reverbTypes[#reverbTypes + 1] = item.Name
	end
end
table.sort(reverbTypes)

local function applyReverb()
	local choice = reverbs.Options["Reverb Type"]:Get()
	local enumItem = Enum.ReverbType[choice] or Enum.ReverbType.SewerPipe
	if SoundService.AmbientReverb ~= enumItem then
		SoundService.AmbientReverb = enumItem
	end
end

local function restoreReverb()
	if reverbConn then
		reverbConn:Disconnect()
		reverbConn = nil
	end
	if originalReverb then
		SoundService.AmbientReverb = originalReverb
	end
end

reverbs = tab:CreateModule({
	Name = "Reverbs",
	Description = "Applies an ambient sound reverb effect",
	Suffix = "SewerPipe",
	Callback = function(enabled)
		if reverbConn then
			reverbConn:Disconnect()
			reverbConn = nil
		end
		if not enabled then
			restoreReverb()
			return
		end
		originalReverb = SoundService.AmbientReverb
		applyReverb()
		reverbConn = SoundService:GetPropertyChangedSignal("AmbientReverb"):Connect(function()
			if reverbs.Enabled then
				applyReverb()
			end
		end)
	end,
})

reverbs:AddDropdown({
	Name = "Reverb Type",
	Description = "Ambient reverb preset to apply",
	Options = reverbTypes,
	Default = "SewerPipe",
	Callback = function(value)
		reverbs:SetSuffix(value)
		if reverbs.Enabled then
			applyReverb()
		end
	end,
})

Volt:OnUnload(restoreReverb)

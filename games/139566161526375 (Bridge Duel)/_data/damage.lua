local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local GlobalEnvironment = (getgenv and getgenv()) or _G

local SoundPath = "Volt/assets/audios/damage.ogg"

local damage = {}

local function resolveSound()
	local source = GlobalEnvironment.VoltSource
	if source and source.Asset then
		local success, asset = pcall(source.Asset, SoundPath)
		if success and asset then
			return asset
		end
	end

	if type(getcustomasset) == "function" and type(isfile) == "function" and isfile(SoundPath) then
		local success, asset = pcall(getcustomasset, SoundPath)
		if success and asset and asset ~= "" then
			return asset
		end
	end

	return nil
end

local sound = Instance.new("Sound")
local soundAsset = resolveSound()

if soundAsset then
	sound.SoundId = soundAsset
end

sound.Parent = SoundService

local duration = 0.2
local tilt = math.rad(12)

function damage.new()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end

	local start = os.clock()

	if sound.SoundId ~= "" then
		sound.TimePosition = 0.1
		sound:Play()
	end

	RunService:BindToRenderStep("CameraDamageEffect", Enum.RenderPriority.Last.Value, function()
		local alpha = (os.clock() - start) / duration
		if alpha >= 1 then
			RunService:UnbindFromRenderStep("CameraDamageEffect")
			return
		end

		camera.CFrame *= CFrame.Angles(0, 0, tilt * (1 - alpha))
	end)
end

return damage
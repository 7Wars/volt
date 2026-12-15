local core, tab = ...
local BridgeDuel = core.BridgeDuel
local services = BridgeDuel.services

local running = false
local lastPosition
local plane
local HeightOffset = 5

local function destroyPlane()
	if plane then
		plane:Destroy()
		plane = nil
	end
end

local antivoid
antivoid = tab:CreateModule({
	Name = "AntiVoid",
	Description = "Saves you from falling into the void",
	Callback = function(enabled)
		running = enabled
		if not enabled then
			destroyPlane()
			return
		end
		local root = BridgeDuel.root()
		if not root then
			return
		end
		plane = Instance.new("Part")
		plane.Size = Vector3.new(9e9, 6, 9e9)
		plane.Position = Vector3.new(root.Position.X, 3, root.Position.Z)
		plane.Transparency = 0.75
		plane.Anchored = true
		plane.CanCollide = false
		plane.CanQuery = false
		plane.CanTouch = false
		plane.CastShadow = false
		plane.Parent = services.Workspace
		task.spawn(function()
			while running do
				task.wait()
				local character = services.LocalPlayer.Character
				if plane and BridgeDuel.isAlive(character) then
					local rootPart = character.PrimaryPart
					local humanoid = character:FindFirstChildOfClass("Humanoid")
					if humanoid.FloorMaterial ~= Enum.Material.Air then
						lastPosition = rootPart.Position
					end
					local map = services.Workspace:FindFirstChild("Map")
			local height = (map and map:FindFirstChild("PvpArena") and -152 or 18) + HeightOffset
					plane.Position = Vector3.new(plane.Position.X, height, plane.Position.Z)
					if lastPosition and rootPart.Position.Y <= height then
				rootPart.CFrame = CFrame.new(lastPosition + Vector3.new(0, 6, 0))
					end
				end
			end
			destroyPlane()
		end)
	end,
})
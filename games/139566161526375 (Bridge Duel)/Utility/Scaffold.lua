local core, tab = ...
local BridgeDuel = core.BridgeDuel
local services = BridgeDuel.services

local running = false

local BlockNames = {"Blocks", "WoodPlanksBlock", "StoneBlock", "IronBlock", "BricksBlocks", "DiamondBlock"}
local BlockTypes = {
	Blocks = "Clay",
	WoodPlanksBlock = "WoodPlanks",
	StoneBlock = "Stone",
	IronBlock = "Iron",
	BricksBlocks = "Bricks",
	DiamondBlock = "Diamond",
}
local Priority = {"Clay", "Bricks", "WoodPlanks", "Stone", "Iron", "Diamond"}

local function snap(position)
	return Vector3.new(math.floor(position.X / 3 + 0.5) * 3, math.floor(position.Y / 3 + 0.5) * 3, math.floor(position.Z / 3 + 0.5) * 3)
end

local function blockAt(position)
	local map = services.Workspace:FindFirstChild("Map")
	if not map then
		return false
	end
	for _, descendant in ipairs(map:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant.Name == "Block" and snap(descendant.Position) == position then
			return true
		end
	end
	return false
end

local function getBlock()
	local stored = {}
	local inv = BridgeDuel.BDEntity and BridgeDuel.BDEntity.LocalEntity and BridgeDuel.BDEntity.LocalEntity.Inventory
	for _, storage in ipairs({services.LocalPlayer.Backpack, services.LocalPlayer.Character}) do
		for _, item in ipairs(storage:GetChildren()) do
			local kind = BlockTypes[item.Name]
			if kind and not stored[kind] and inv and inv[item.Name] and inv[item.Name] > 0 then
				stored[kind] = item
			end
		end
	end
	for _, kind in ipairs(Priority) do
		if stored[kind] then
			return stored[kind], kind
		end
	end
end

local scaffold
scaffold = tab:CreateModule({
	Name = "Scaffold",
	Description = "Places blocks under your feet",
	Callback = function(enabled)
		running = enabled
		if not enabled then
			BridgeDuel.State.placeCFrame = nil
			return
		end
		local Knit = BridgeDuel.Knit
		if not (Knit and BridgeDuel.BDEntity) then
			return BridgeDuel.missing(scaffold, "Knit")
		end
		task.spawn(function()
			while running do
				task.wait()
				local character = services.LocalPlayer.Character
				if BridgeDuel.isAlive(character) then
					local root = character.PrimaryPart
					local humanoid = character:FindFirstChildOfClass("Humanoid")
					local typing = services.UserInputService:GetFocusedTextBox()
					local sneak = services.UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) and not typing
					for index = 1, scaffold.Options["Expand"]:Get() do
						if services.UserInputService:IsKeyDown(Enum.KeyCode.Space) and not typing and humanoid.FloorMaterial ~= Enum.Material.Air then
							local velocity = root.AssemblyLinearVelocity
							root.AssemblyLinearVelocity = Vector3.new(velocity.X, 12, velocity.Z)
						end
						local position = snap(
							root.Position
								+ humanoid.MoveDirection * (index * 3.5)
								- Vector3.yAxis * (root.Size.Y / 2 + humanoid.HipHeight + (sneak and 4.5 or 1.5))
						)
						BridgeDuel.State.placeCFrame = CFrame.lookAt(root.Position, Vector3.new(position.X, root.Position.Y, position.Z))
						if not blockAt(position) then
							local block, kind = getBlock()
							if block and kind then
								Knit.GetController("BlockPlacementController"):PlaceBlock(position, kind)
							end
						end
					end
				end
			end
			BridgeDuel.State.placeCFrame = nil
		end)
	end,
})

scaffold:AddSlider({
	Name = "Expand",
	Min = 1,
	Max = 6,
	Default = 1,
})

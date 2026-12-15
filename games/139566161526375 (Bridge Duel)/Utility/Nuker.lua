local core, tab = ...
local BridgeDuel = core.BridgeDuel
local services = BridgeDuel.services

local running = false

local function getBed(maxDistance)
	local root = BridgeDuel.root()
	local team = services.LocalPlayer.Team and services.LocalPlayer.Team.Name
	local bed, best = nil, math.huge
	for _, descendant in ipairs(services.Workspace:GetDescendants()) do
		if
			descendant.Name == "Block"
			and descendant.Parent
			and descendant.Parent:IsA("Model")
			and descendant.Parent.Name == "Bed"
			and descendant.Parent:GetAttribute("Team") ~= team
		then
			local distance = (descendant.Position - root.Position).Magnitude
			if distance < best and distance <= maxDistance then
				best = distance
				bed = descendant
			end
		end
	end
	return bed
end

local nuker
nuker = tab:CreateModule({
	Name = "Nuker",
	Description = "Breaks enemy beds in range",
	Callback = function(enabled)
		running = enabled
		if not enabled then
			return
		end
		local Blink = BridgeDuel.Blink
		if not Blink then
			return BridgeDuel.missing(nuker, "Blink")
		end
		local Pickaxe = BridgeDuel.Pickaxe
		task.spawn(function()
			while running do
				task.wait(1)
				if BridgeDuel.isAlive(services.LocalPlayer.Character) then
					local pickaxe = BridgeDuel.getTool("pickaxe")
					if pickaxe and (not Pickaxe or Pickaxe[pickaxe.Name]) then
						local bed = getBed(nuker.Options["Distance"]:Get())
						if bed then
							Blink.item_action.start_break_block.fire({
								position = bed.Position,
								pickaxe_name = pickaxe.Name,
								timestamp = services.Workspace:GetServerTimeNow(),
							})
							task.wait(0.3)
							Blink.item_action.stop_break_block.fire(true)
							task.wait(0.6)
							if not bed.Parent or not bed:FindFirstChild("Bed") then
								core:Notify("Nuker", (bed:GetAttribute("TeamId") or bed.Name) .. "'s bed has been destroyed!", "Success")
							end
						end
					end
				end
			end
		end)
	end,
})

nuker:AddSlider({
	Name = "Distance",
	Min = 1,
	Max = 15,
	Default = 15,
})

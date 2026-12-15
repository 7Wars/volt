return function(core)
	local Volt = core.Volt
	local Players = game:GetService("Players")
	local HttpService = game:GetService("HttpService")
	local TextChatService = game:GetService("TextChatService")
	local LocalPlayer = Players.LocalPlayer

	local Repo = (core.Source and core.Source.PrivateRepo) or "https://raw.githubusercontent.com/7Wars/private/refs/heads/main/"
	local WhitelistUrl = Repo .. "whitelist.json"
	local PrivateBase = Repo .. "private/"
	local RefreshEvery = 120
	local DefaultColor = "#3E7DFF"

	local list = {}
	local rebuild

	local VerifiedBadge = utf8.char(0xE000)
	local BadgeMarker = 'transparency="0"'

	local function hexOf(value, fallback)
		if type(value) == "string" and value:match("^#%x%x%x%x%x%x$") then
			return value
		end
		return fallback
	end

	local function fetch(url)
		local ok, result = pcall(function()
			return game:HttpGet(url, true)
		end)
		if ok and type(result) == "string" and #result > 0 then
			return result
		end
		local req = (syn and syn.request) or http_request or request
		if req then
			local ok2, response = pcall(req, {Url = url, Method = "GET"})
			if ok2 and type(response) == "table" and (response.StatusCode == 200 or response.Success) and type(response.Body) == "string" then
				return response.Body
			end
		end
		return nil
	end

	local function decode(body)
		if not body then
			return nil
		end
		body = body:gsub(",%s*([}%]])", "%1")
		local ok, data = pcall(function()
			return HttpService:JSONDecode(body)
		end)
		return ok and type(data) == "table" and data or nil
	end

	local function escape(text)
		return (tostring(text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
	end

	local function refresh()
		local data = decode(fetch(WhitelistUrl .. "?t=" .. os.time()))
		if not data then
			return false
		end
		data = type(data.users) == "table" and data.users or data
		local new = {}
		for id, entry in pairs(data) do
			local userId = tonumber(id)
			if userId then
				if type(entry) ~= "table" then
					entry = {tag = entry}
				end
				local tag = type(entry.tag) == "string" and entry.tag ~= "" and entry.tag or "VOLT"
				local color = type(entry.color) == "string" and entry.color or DefaultColor
				local hex = hexOf(color, DefaultColor)
				new[userId] = {
					Tag = tag,
					Color = color,
					Hex = hex,
					Rich = string.format('<font color="%s">[%s]</font>', escape(color), escape(tag)),
				}
			end
		end
		list = new
		if rebuild then
			rebuild()
		end
		return true
	end

	local function get(player)
		return player and list[player.UserId] or nil
	end

	local styleList = {}
	local styleSignature = ""
	local tracked, originals, written = {}, {}, {}
	local conns = {}
	local watching = false

	local function nameMarkup(info, text, withBadge)
		local out = string.format('<font color="%s">%s</font>', info.Hex, escape(text))
		if withBadge then
			out = out .. ' <font ' .. BadgeMarker .. '>' .. VerifiedBadge .. '</font>'
		end
		return out
	end

	local function isWordChar(char)
		return char ~= "" and char:match("[%w_\1\2]") ~= nil
	end

	local function replaceNames(text, entries)
		local tokens
		for _, pair in ipairs(entries) do
			local needle = pair[1]
			local out, pos, hit = {}, 1, false
			while true do
				local first, last = text:find(needle, pos, true)
				if not first then
					break
				end
				local before = first > 1 and text:sub(first - 1, first - 1) or ""
				local after = text:sub(last + 1, last + 1)
				if isWordChar(before) or isWordChar(after) then
					out[#out + 1] = text:sub(pos, last)
				else
					tokens = tokens or {}
					tokens[#tokens + 1] = pair[2]
					out[#out + 1] = text:sub(pos, first - 1)
					out[#out + 1] = "\1" .. #tokens .. "\2"
					hit = true
				end
				pos = last + 1
			end
			if hit then
				out[#out + 1] = text:sub(pos)
				text = table.concat(out)
			end
		end
		if not tokens then
			return text, false
		end
		text = text:gsub("\1(%d+)\2", function(index)
			return tokens[tonumber(index)]
		end)
		return text, true
	end

	local function isVoltObject(obj)
		local parent = obj.Parent
		while parent and parent ~= game do
			if parent.Name:sub(1, 4) == "Volt" then
				return true
			end
			parent = parent.Parent
		end
		local ok, hidden = pcall(function()
			return gethui and gethui()
		end)
		return ok and hidden and obj:IsDescendantOf(hidden) or false
	end

	local function styleLabel(obj)
		if #styleList == 0 then
			return
		end
		local text = obj.Text
		if text == "" or written[obj] == text or text:find(BadgeMarker, 1, true) then
			return
		end
		local source = obj.RichText and text or escape(text)
		local result, changed = replaceNames(source, styleList)
		if not changed then
			return
		end
		local saved = originals[obj]
		if not saved then
			saved = {RichText = obj.RichText}
			originals[obj] = saved
		end
		saved.Text = text
		written[obj] = result
		obj.RichText = true
		obj.Text = result
	end

	local function hookLabel(obj)
		if tracked[obj] or not (obj:IsA("TextLabel") or obj:IsA("TextButton")) or isVoltObject(obj) then
			return
		end
		local conn = obj:GetPropertyChangedSignal("Text"):Connect(function()
			styleLabel(obj)
		end)
		tracked[obj] = conn
		obj.Destroying:Connect(function()
			tracked[obj], originals[obj], written[obj] = nil, nil, nil
			conn:Disconnect()
		end)
		styleLabel(obj)
	end

	local function restyleAll(restoreOnly)
		local restore = {}
		for obj, saved in pairs(originals) do
			restore[#restore + 1] = {obj, saved}
		end
		originals = {}
		for _, entry in ipairs(restore) do
			local obj, saved = entry[1], entry[2]
			if obj.Parent and obj.Text == written[obj] then
				written[obj] = nil
				obj.RichText = saved.RichText
				obj.Text = saved.Text
			end
		end
		written = {}
		if restoreOnly then
			return
		end
		local all = {}
		for obj in pairs(tracked) do
			all[#all + 1] = obj
		end
		for _, obj in ipairs(all) do
			styleLabel(obj)
		end
	end

	local function startWatching()
		if watching then
			return
		end
		watching = true
		local function watch(root)
			conns[#conns + 1] = root.DescendantAdded:Connect(hookLabel)
			task.spawn(function()
				local count = 0
				for _, descendant in ipairs(root:GetDescendants()) do
					hookLabel(descendant)
					count = count + 1
					if count % 1500 == 0 then
						task.wait()
					end
				end
			end)
		end
		task.spawn(function()
			local gui = LocalPlayer:WaitForChild("PlayerGui", 10)
			if gui then
				watch(gui)
			end
		end)
		watch(workspace)
		pcall(function()
			watch(game:GetService("CoreGui"))
		end)
	end

	local function streamerHidesSelf()
		local streamer = Volt.Streamer
		return streamer ~= nil and streamer.Enabled == true
	end

	rebuild = function()
		local owners = {}
		local players = Players:GetPlayers()
		for _, player in ipairs(players) do
			for _, text in ipairs({player.DisplayName, player.Name}) do
				if owners[text] == nil then
					owners[text] = player
				elseif owners[text] ~= player then
					owners[text] = false
				end
			end
		end
		local entries = {}
		for _, player in ipairs(players) do
			local info = get(player)
			if info and not (player == LocalPlayer and streamerHidesSelf()) then
				local display, name = player.DisplayName, player.Name
				if owners[display] == player then
					entries[#entries + 1] = {display, nameMarkup(info, display, true)}
				end
				if name ~= display and owners[name] == player then
					entries[#entries + 1] = {name, nameMarkup(info, name, false)}
				end
			end
		end
		table.sort(entries, function(a, b)
			return #a[1] > #b[1]
		end)
		local parts = {}
		for _, pair in ipairs(entries) do
			parts[#parts + 1] = pair[1] .. "\0" .. pair[2]
		end
		local signature = table.concat(parts, "\0\0")
		if signature == styleSignature then
			return
		end
		styleSignature = signature
		styleList = entries
		if #entries > 0 then
			startWatching()
		end
		restyleAll()
	end

	Players.PlayerAdded:Connect(function()
		rebuild()
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(rebuild)
	end)
	pcall(function()
		Volt.Streamer:Listen(rebuild)
	end)
	pcall(function()
		Volt:OnUnload(function()
			styleList, styleSignature = {}, ""
			for _, conn in ipairs(conns) do
				conn:Disconnect()
			end
			for _, conn in pairs(tracked) do
				conn:Disconnect()
			end
			restyleAll(true)
			tracked = {}
		end)
	end)

	core.Whitelist = {
		Get = get,
		Refresh = refresh,
		Self = nil,
		PrivateCount = 0,
	}

	local function hook()
		pcall(function()
			if TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService then
				return
			end
			TextChatService.OnIncomingMessage = function(message)
				local props = Instance.new("TextChatMessageProperties")
				local source = message.TextSource
				local player = source and Players:GetPlayerByUserId(source.UserId)
				local info = get(player)
				if not info then
					return props
				end
				local prefix = message.PrefixText or ""
				local styled = prefix
				if not (player == LocalPlayer and streamerHidesSelf()) then
					local result, changed = replaceNames(prefix, styleList)
					if changed then
						styled = result
					elseif not prefix:find(BadgeMarker, 1, true) then
						styled = nameMarkup(info, player.DisplayName, true) .. ":"
					end
				end
				props.PrefixText = info.Rich .. " " .. styled
				return props
			end
		end)
	end

	local function safe(name)
		return type(name) == "string" and name:match("^[%w_%- ]+$") ~= nil
	end

	function core.Whitelist.LoadPrivate()
		if not core.Whitelist.Self then
			return 0
		end
		local manifest = decode(fetch(PrivateBase .. "modules.json?t=" .. os.time()))
		if not manifest then
			return 0
		end
		local count = 0
		for tabName, files in pairs(manifest) do
			if safe(tabName) and type(files) == "table" then
				local tab = core.tabs:Get(tabName)
				for _, file in ipairs(files) do
					local stem = type(file) == "string" and file:gsub("%.lua$", "") or nil
					if stem and safe(stem) then
						local path = tabName .. "/" .. stem .. ".lua"
						local body = fetch(PrivateBase .. path:gsub(" ", "%%20") .. "?t=" .. os.time())
						local fn = body and loadstring(body, "@private/" .. path)
						if fn then
							local ok, err = pcall(fn, core, tab)
							if ok then
								count = count + 1
								core.Loaded[#core.Loaded + 1] = "private/" .. tabName .. "/" .. stem
							else
								warn("Error in private/" .. path .. ": " .. tostring(err))
							end
						else
							warn("Eould not load private/" .. path)
						end
					end
				end
			end
		end
		core.Whitelist.PrivateCount = count
		return count
	end

	refresh()
	core.Whitelist.Self = get(LocalPlayer)
	hook()

	task.spawn(function()
		if core.Whitelist.Self then
			local waited = 0
			while not Volt._ready and waited < 30 do
				task.wait(0.25)
				waited = waited + 0.25
			end
			task.wait(1.2)
			if not Volt._unloaded then
				local n = core.Whitelist.PrivateCount
				Volt:Notify({
					Title = "VOLT Private",
					Text = "VOLT Private has been loaded!" .. (n > 0 and (" (" .. n .. " private module" .. (n == 1 and "" or "s") .. ")") or ""),
					Type = "Success",
					Duration = 6,
					Force = true,
				})
			end
		end
		while not Volt._unloaded do
			task.wait(RefreshEvery)
			refresh()
			core.Whitelist.Self = get(LocalPlayer)
		end
	end)
end
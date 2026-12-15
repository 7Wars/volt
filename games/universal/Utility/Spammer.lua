local core, tab = ...
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")

local chatspammer
local generation = 0
local messageIndex = 1
local remainingMessages = {}
local floodConnection
local legacyHookInstalled = false
local originalLegacyHandler

local function usesTextChatService()
	return TextChatService.ChatVersion == Enum.ChatVersion.TextChatService
end

local function disconnectFloodHider()
	if floodConnection then
		floodConnection:Disconnect()
		floodConnection = nil
	end
end

local function installLegacyHook()
	if legacyHookInstalled or not (hookfunction and getconnections) then
		return
	end
	local chatEvents = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
	local systemMessage = chatEvents and chatEvents:FindFirstChild("OnNewSystemMessage")
	if not systemMessage then
		return
	end
	local connections = getconnections(systemMessage.OnClientEvent)
	local handler = connections[1] and connections[1].Function
	if not handler then
		return
	end
	originalLegacyHandler = hookfunction(handler, function(data, ...)
		local hidden = chatspammer.Enabled and chatspammer.Options["Hide Flood"]:Get()
		if hidden and type(data) == "table" and type(data.Message) == "string" and data.Message:find("ChatFloodDetector") then
			return
		end
		return originalLegacyHandler(data, ...)
	end)
	legacyHookInstalled = true
end

local function hideFloodMessages()
	disconnectFloodHider()
	if not usesTextChatService() then
		installLegacyHook()
		return
	end
	local experienceChat = CoreGui:FindFirstChild("ExperienceChat")
	local scrollView = experienceChat and experienceChat:FindFirstChild("scrollView", true)
	if not scrollView then
		return
	end
	floodConnection = scrollView.ChildAdded:Connect(function(message)
		task.delay(0.1, function()
			local textMessage = message:FindFirstChild("TextMessage", true)
			if textMessage and textMessage:IsA("TextLabel") and textMessage.Text:find("wait before sending") then
				message.Visible = false
			end
		end)
	end)
end

local function sendMessage(message)
	pcall(function()
		if usesTextChatService() then
			local channel = TextChatService.ChatInputBarConfiguration.TargetTextChannel
			if not channel then
				local channels = TextChatService:FindFirstChild("TextChannels")
				channel = channels and channels:FindFirstChild("RBXGeneral")
			end
			if channel then
				channel:SendAsync(message)
			end
			return
		end
		local chatEvents = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
		local sayMessage = chatEvents and chatEvents:FindFirstChild("SayMessageRequest")
		if sayMessage then
			sayMessage:FireServer(message, "All")
		end
	end)
end

local function resetOrder()
	messageIndex = 1
	table.clear(remainingMessages)
end

local function getNextMessage()
	local messages = chatspammer.Options["Messages"]:Get()
	if #messages == 0 then
		return nil
	end
	if chatspammer.Options["Mode"]:Get() == "Order" then
		if messageIndex > #messages then
			messageIndex = 1
		end
		local message = messages[messageIndex]
		messageIndex += 1
		return message
	end
	if #remainingMessages == 0 then
		remainingMessages = table.clone(messages)
	end
	return table.remove(remainingMessages, math.random(#remainingMessages))
end

chatspammer = tab:CreateModule({
	Name = "Chat Spammer",
	Description = "Sends the messages from your list in chat over and over",
	Callback = function(enabled)
		generation += 1
		disconnectFloodHider()
		resetOrder()
		if not enabled then
			return
		end
		if chatspammer.Options["Hide Flood"]:Get() then
			hideFloodMessages()
		end
		local currentGeneration = generation
		task.spawn(function()
			while generation == currentGeneration do
				local message = getNextMessage()
				if message then
					sendMessage(message)
				end
				task.wait(chatspammer.Options["Delay"]:Get())
			end
		end)
	end,
})

chatspammer:AddDropdown({
	Name = "Mode",
	Options = {"Order", "Random"},
	Default = "Order",
	Callback = resetOrder,
})
chatspammer:AddSlider({
	Name = "Delay",
	Min = 0.1,
	Max = 10,
	Default = 1.5,
	Step = 0.1,
	Decimals = 1,
	Suffix = "s",
})
chatspammer:AddToggle({
	Name = "Hide Flood",
	Description = "Hides the wait before sending message warning",
	Default = false,
	Callback = function(value)
		if not chatspammer.Enabled then
			return
		end
		if value then
			hideFloodMessages()
		else
			disconnectFloodHider()
		end
	end,
})
chatspammer:AddTextList({
	Name = "Messages",
	Description = "Enter the message/s you want to spam",
	Default = {
		"Volt on top",
	},
	Placeholder = "Add message...",
	Callback = resetOrder,
})
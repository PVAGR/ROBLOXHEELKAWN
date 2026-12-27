-- HeelKawnChatUI: Displays chat bubbles above NPCs when they speak
-- Listens to HeelKawnChat RemoteEvent from server

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HeelKawnChat = ReplicatedStorage:WaitForChild("HeelKawnChat")

local MAX_BUBBLES = 10
local BUBBLE_DURATION = 5
local FADE_TIME = 0.5
local activeBubbles = {}

local function removeBubble(model)
	if activeBubbles[model] then
		local data = activeBubbles[model]
		if data.gui and data.gui.Parent then
			data.gui:Destroy()
		end
		activeBubbles[model] = nil
	end
end

local function createChatBubble(model, message)
	if not model or not model.Parent then return end
	local head = model:FindFirstChild("Head")
	if not head then return end

	removeBubble(model)

	local count = 0
	local oldestModel = nil
	local oldestTime = math.huge
	for m, data in pairs(activeBubbles) do
		count = count + 1
		if data.startTime < oldestTime then
			oldestTime = data.startTime
			oldestModel = m
		end
	end
	if count >= MAX_BUBBLES and oldestModel then
		removeBubble(oldestModel)
	end

	local bubbleWidth = math.clamp(#message * 7 + 20, 80, 260)
	local bubbleHeight = math.clamp(math.ceil(#message / 32) * 20 + 16, 30, 80)

	local gui = Instance.new("BillboardGui")
	gui.Name = "ChatBubble"
	gui.Size = UDim2.new(0, bubbleWidth, 0, bubbleHeight)
	gui.StudsOffset = Vector3.new(0, 3.5, 0)
	gui.MaxDistance = 80
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 1, 0)
	frame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
	frame.BackgroundTransparency = 0.15
	frame.BorderSizePixel = 0
	frame.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(80, 80, 90)
	stroke.Thickness = 1.5
	stroke.Transparency = 0.3
	stroke.Parent = frame

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -8, 1, -4)
	label.Position = UDim2.new(0, 4, 0, 2)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(235, 235, 240)
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 14
	label.Text = message
	label.TextWrapped = true
	label.Parent = frame

	gui.Parent = head
	activeBubbles[model] = {gui = gui, label = label, frame = frame, stroke = stroke, startTime = os.clock()}

	task.spawn(function()
		task.wait(BUBBLE_DURATION)
		if not activeBubbles[model] or activeBubbles[model].gui ~= gui then return end
		local steps = 10
		for i = 1, steps do
			if not activeBubbles[model] or activeBubbles[model].gui ~= gui then return end
			local t = i / steps
			label.TextTransparency = t
			frame.BackgroundTransparency = 0.15 + t * 0.85
			stroke.Transparency = 0.3 + t * 0.7
			task.wait(FADE_TIME / steps)
		end
		removeBubble(model)
	end)
end

HeelKawnChat.OnClientEvent:Connect(function(npcModel, message)
	if typeof(npcModel) == "Instance" and typeof(message) == "string" then
		createChatBubble(npcModel, message)
	end
end)
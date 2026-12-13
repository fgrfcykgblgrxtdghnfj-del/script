-- =====================================================================
-- LOCAL MOCK UI (CHỈ HIỂN THỊ & TƯƠNG TÁC CỤC BỘ TRÊN MÁY BẠN)
-- Không kết nối mạng, không gọi RemoteEvent của game, chỉ là mô phỏng UI
-- =====================================================================

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
if not localPlayer then return end

local function getGuiParent()
	local ok, core = pcall(function() return CoreGui end)
	if ok and core then
		return core
	end
	return localPlayer:WaitForChild("PlayerGui")
end

local guiParent = getGuiParent()
if not guiParent then return end

-- Dọn UI/Tool mô phỏng cũ nếu chạy lại
pcall(function()
	local oldGui = guiParent:FindFirstChild("MockFruitSpinnerSystem")
	if oldGui then oldGui:Destroy() end
end)

local function clearOldMockTools()
	for _, container in ipairs({localPlayer:FindFirstChild("Backpack"), localPlayer.Character}) do
		if container then
			for _, item in ipairs(container:GetChildren()) do
				if item:IsA("Tool") and item:GetAttribute("IsLocalMockFruit") then
					item:Destroy()
				end
			end
		end
	end
end
clearOldMockTools()

-- Chỉ trái bậc MYTHICAL (tông đỏ) cho Predictor
local mythicalFruits = {
	{ name = "Tiger", rarity = "MYTHICAL", color = Color3.fromRGB(235, 64, 78) },
	{ name = "Shadow", rarity = "MYTHICAL", color = Color3.fromRGB(225, 52, 72) },
	{ name = "Yeti", rarity = "MYTHICAL", color = Color3.fromRGB(245, 75, 90) },
}

local spinnerPool = {
	"Rocket", "Flame", "Light", "Dark", "Ice", "Magma", "Buddha", "Tiger", "Shadow", "Yeti"
}

local state = {
	predictorOn = false,
	boostLuck = false,
	bypassTime = false,
	bypassMoney = false,
	isSpinning = false,
	selectedFruit = nil,
	cooldownSeconds = 6000, -- 1h 40m mô phỏng khi chưa bật bypass
}

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MockFruitSpinnerSystem"
screenGui.ResetOnSpawn = false
pcall(function() screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling end)
screenGui.Parent = guiParent

-- Banner thông báo ăn/nhận trái mô phỏng ở góc trên
local bannerFrame = Instance.new("Frame")
bannerFrame.Size = UDim2.new(0, 360, 0, 44)
bannerFrame.Position = UDim2.new(0.5, -180, 0, 18)
bannerFrame.BackgroundColor3 = Color3.fromRGB(20, 26, 42)
bannerFrame.BorderSizePixel = 0
bannerFrame.Visible = false
bannerFrame.Parent = screenGui
Instance.new("UICorner", bannerFrame).CornerRadius = UDim.new(0, 8)

local bannerLabel = Instance.new("TextLabel")
bannerLabel.Size = UDim2.new(1, -16, 1, 0)
bannerLabel.Position = UDim2.new(0, 8, 0, 0)
bannerLabel.BackgroundTransparency = 1
bannerLabel.Text = ""
bannerLabel.TextColor3 = Color3.fromRGB(255, 225, 120)
bannerLabel.Font = Enum.Font.GothamBold
bannerLabel.TextSize = 13
bannerLabel.TextWrapped = true
bannerLabel.Parent = bannerFrame

local function showLocalBanner(msg, color)
	bannerLabel.Text = msg
	bannerLabel.TextColor3 = color or Color3.fromRGB(255, 225, 120)
	bannerFrame.Visible = true
	task.delay(3, function()
		if bannerLabel.Text == msg then
			bannerFrame.Visible = false
		end
	end)
end

-- Khung chính Fruit Spin Predictor
local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 315, 0, 410)
mainFrame.Position = UDim2.new(0.04, 0, 0.18, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(16, 20, 34)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 12)

local mainStroke = Instance.new("UIStroke", mainFrame)
mainStroke.Color = Color3.fromRGB(210, 65, 80)
mainStroke.Thickness = 1.5

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -24, 0, 36)
titleLabel.Position = UDim2.new(0, 12, 0, 8)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Fruit Spin Predictor (Local Mock)"
titleLabel.TextColor3 = Color3.fromRGB(245, 248, 255)
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 15
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = mainFrame

local enableBtn = Instance.new("TextButton")
enableBtn.Size = UDim2.new(1, -24, 0, 36)
enableBtn.Position = UDim2.new(0, 12, 0, 48)
enableBtn.BackgroundColor3 = Color3.fromRGB(32, 38, 58)
enableBtn.Text = "Enable Predictor: OFF"
enableBtn.TextColor3 = Color3.fromRGB(220, 226, 242)
enableBtn.Font = Enum.Font.GothamSemibold
enableBtn.TextSize = 14
enableBtn.Parent = mainFrame
Instance.new("UICorner", enableBtn).CornerRadius = UDim.new(0, 8)

local function makeOptionButton(text, xOffset, getter, setter)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 91, 0, 38)
	btn.Position = UDim2.new(0, xOffset, 0, 92)
	btn.BackgroundColor3 = Color3.fromRGB(26, 32, 48)
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(205, 212, 228)
	btn.Font = Enum.Font.GothamSemibold
	btn.TextSize = 12
	btn.TextWrapped = true
	btn.Parent = mainFrame
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
	local st = Instance.new("UIStroke", btn)
	st.Color = Color3.fromRGB(55, 65, 92)
	st.Thickness = 1

	btn.MouseButton1Click:Connect(function()
		local nextVal = not getter()
		setter(nextVal)
		if nextVal then
			btn.BackgroundColor3 = Color3.fromRGB(22, 85, 52)
			st.Color = Color3.fromRGB(52, 211, 153)
		else
			btn.BackgroundColor3 = Color3.fromRGB(26, 32, 48)
			st.Color = Color3.fromRGB(55, 65, 92)
		end
	end)
end

makeOptionButton("Boost Luck", 12, function() return state.boostLuck end, function(v) state.boostLuck = v end)
makeOptionButton("Bypass Time", 111, function() return state.bypassTime end, function(v) state.bypassTime = v end)
makeOptionButton("Bypass Money", 210, function() return state.bypassMoney end, function(v) state.bypassMoney = v end)

-- Khung hiển thị trái đỏ MYTHICAL
local predBox = Instance.new("Frame")
predBox.Size = UDim2.new(1, -24, 0, 145)
predBox.Position = UDim2.new(0, 12, 0, 138)
predBox.BackgroundColor3 = Color3.fromRGB(24, 22, 34)
predBox.Parent = mainFrame
Instance.new("UICorner", predBox).CornerRadius = UDim.new(0, 10)

local predStatus = Instance.new("TextLabel")
predStatus.Size = UDim2.new(1, -16, 0, 22)
predStatus.Position = UDim2.new(0, 8, 0, 6)
predStatus.BackgroundTransparency = 1
predStatus.Text = "Status: Waiting"
predStatus.TextColor3 = Color3.fromRGB(165, 175, 200)
predStatus.Font = Enum.Font.Gotham
predStatus.TextSize = 12
predStatus.Parent = predBox

local predFruitLabel = Instance.new("TextLabel")
predFruitLabel.Size = UDim2.new(1, -16, 0, 58)
predFruitLabel.Position = UDim2.new(0, 8, 0, 36)
predFruitLabel.BackgroundTransparency = 1
predFruitLabel.Text = "?"
predFruitLabel.TextColor3 = Color3.fromRGB(235, 64, 78)
predFruitLabel.Font = Enum.Font.GothamBold
predFruitLabel.TextSize = 24
predFruitLabel.Parent = predBox

local predRarityLabel = Instance.new("TextLabel")
predRarityLabel.Size = UDim2.new(1, -16, 0, 24)
predRarityLabel.Position = UDim2.new(0, 8, 0, 104)
predRarityLabel.BackgroundTransparency = 1
predRarityLabel.Text = "MYTHICAL ONLY (MOCK)"
predRarityLabel.TextColor3 = Color3.fromRGB(248, 113, 113)
predRarityLabel.Font = Enum.Font.GothamBold
predRarityLabel.TextSize = 12
predRarityLabel.Parent = predBox

-- Nút kích hoạt quay mô phỏng: hiện 1h, 40m khi chưa bật cả Time + Money, hiện FREE xanh lá khi đã bật
local gachaTriggerBtn = Instance.new("TextButton")
gachaTriggerBtn.Size = UDim2.new(1, -24, 0, 44)
gachaTriggerBtn.Position = UDim2.new(0, 12, 0, 292)
gachaTriggerBtn.BackgroundColor3 = Color3.fromRGB(185, 45, 58)
gachaTriggerBtn.Text = "1h, 40m (Locked)"
gachaTriggerBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
gachaTriggerBtn.Font = Enum.Font.GothamBold
gachaTriggerBtn.TextSize = 14
gachaTriggerBtn.Parent = mainFrame
Instance.new("UICorner", gachaTriggerBtn).CornerRadius = UDim.new(0, 8)

local refreshBtn = Instance.new("TextButton")
refreshBtn.Size = UDim2.new(1, -24, 0, 32)
refreshBtn.Position = UDim2.new(0, 12, 0, 344)
refreshBtn.BackgroundColor3 = Color3.fromRGB(42, 52, 80)
refreshBtn.Text = "Refresh Red Fruit"
refreshBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
refreshBtn.Font = Enum.Font.GothamSemibold
refreshBtn.TextSize = 13
refreshBtn.Parent = mainFrame
Instance.new("UICorner", refreshBtn).CornerRadius = UDim.new(0, 8)

local footerHint = Instance.new("TextLabel")
footerHint.Size = UDim2.new(1, -24, 0, 22)
footerHint.Position = UDim2.new(0, 12, 0, 382)
footerHint.BackgroundTransparency = 1
footerHint.Text = "RightControl = Hide/Show | Local Visual Only"
footerHint.TextColor3 = Color3.fromRGB(140, 150, 175)
footerHint.Font = Enum.Font.Gotham
footerHint.TextSize = 11
footerHint.Parent = mainFrame

-- Bảng Fruit Spinner mô phỏng (hiện khi bấm FREE xanh lá)
local spinnerFrame = Instance.new("Frame")
spinnerFrame.Size = UDim2.new(0, 360, 0, 220)
spinnerFrame.Position = UDim2.new(0.5, -180, 0.5, -110)
spinnerFrame.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
spinnerFrame.BorderSizePixel = 0
spinnerFrame.Visible = false
spinnerFrame.Parent = screenGui
Instance.new("UICorner", spinnerFrame).CornerRadius = UDim.new(0, 12)
local spStroke = Instance.new("UIStroke", spinnerFrame)
spStroke.Color = Color3.fromRGB(235, 64, 78)
spStroke.Thickness = 2

local spTitle = Instance.new("TextLabel")
spTitle.Size = UDim2.new(1, -20, 0, 34)
spTitle.Position = UDim2.new(0, 10, 0, 8)
spTitle.BackgroundTransparency = 1
spTitle.Text = "Fruit Spinner (Local Mock)"
spTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
spTitle.Font = Enum.Font.GothamBold
spTitle.TextSize = 16
spTitle.Parent = spinnerFrame

local spCard = Instance.new("Frame")
spCard.Size = UDim2.new(1, -36, 0, 110)
spCard.Position = UDim2.new(0, 18, 0, 50)
spCard.BackgroundColor3 = Color3.fromRGB(28, 34, 52)
spCard.Parent = spinnerFrame
Instance.new("UICorner", spCard).CornerRadius = UDim.new(0, 10)

local spFruitName = Instance.new("TextLabel")
spFruitName.Size = UDim2.new(1, -16, 0, 56)
spFruitName.Position = UDim2.new(0, 8, 0, 14)
spFruitName.BackgroundTransparency = 1
spFruitName.Text = "Rolling..."
spFruitName.TextColor3 = Color3.fromRGB(255, 90, 105)
spFruitName.Font = Enum.Font.GothamBold
spFruitName.TextSize = 26
spFruitName.Parent = spCard

local spSub = Instance.new("TextLabel")
spSub.Size = UDim2.new(1, -16, 0, 26)
spSub.Position = UDim2.new(0, 8, 0, 72)
spSub.BackgroundTransparency = 1
spSub.Text = "MYTHICAL"
spSub.TextColor3 = Color3.fromRGB(248, 113, 113)
spSub.Font = Enum.Font.GothamBold
spSub.TextSize = 13
spSub.Parent = spCard

local spCloseBtn = Instance.new("TextButton")
spCloseBtn.Size = UDim2.new(0, 120, 0, 34)
spCloseBtn.Position = UDim2.new(0.5, -60, 1, -46)
spCloseBtn.BackgroundColor3 = Color3.fromRGB(50, 62, 92)
spCloseBtn.Text = "Close"
spCloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
spCloseBtn.Font = Enum.Font.GothamBold
spCloseBtn.TextSize = 13
spCloseBtn.Parent = spinnerFrame
Instance.new("UICorner", spCloseBtn).CornerRadius = UDim.new(0, 8)

spCloseBtn.MouseButton1Click:Connect(function()
	spinnerFrame.Visible = false
end)

-- Tạo Tool trái mô phỏng trong Backpack (cầm, ăn ảo, drop/xóa local)
local function giveLocalMockFruit(fruitObj)
	local backpack = localPlayer:FindFirstChild("Backpack")
	if not backpack then return end

	local tool = Instance.new("Tool")
	tool.Name = fruitObj.name .. " Fruit [Mock]"
	tool.RequiresHandle = true
	tool:SetAttribute("IsLocalMockFruit", true)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(1.4, 1.4, 1.4)
	handle.Color = fruitObj.color
	handle.Material = Enum.Material.Neon
	handle.Parent = tool

	tool.Activated:Connect(function()
		-- Nhấn chuột trái khi đang cầm Tool: mô phỏng ăn trái (local only)
		showLocalBanner("You ate " .. fruitObj.name .. " Fruit (Local Mock only)", fruitObj.color)
		pcall(function()
			game:GetService("StarterGui"):SetCore("ChatMakeSystemMessage", {
				Text = "[Mock] You consumed " .. fruitObj.name .. " Fruit (visual only).",
				Color = Color3.fromRGB(255, 110, 125),
			})
		end)
		tool:Destroy()
	end)

	-- Nhấn phím G khi đang cầm Tool: mô phỏng drop (xóa Tool cục bộ)
	local dropConn
	tool.Equipped:Connect(function()
		dropConn = UserInputService.InputBegan:Connect(function(input, gp)
			if not gp and input.KeyCode == Enum.KeyCode.G and tool.Parent == localPlayer.Character then
				showLocalBanner("Dropped " .. fruitObj.name .. " Fruit (Local Mock)", Color3.fromRGB(200, 210, 230))
				tool:Destroy()
			end
		end)
	end)

	tool.Unequipped:Connect(function()
		if dropConn then
			dropConn:Disconnect()
			dropConn = nil
		end
	end)

	tool.Parent = backpack
end

local function pickRedMythical()
	return mythicalFruits[math.random(1, #mythicalFruits)]
end

local function refreshRedPredictor()
	if not state.predictorOn then return end
	predStatus.Text = "Status: Scanning Red Mythical..."
	predRarityLabel.Text = "MYTHICAL ONLY (MOCK)"
	predRarityLabel.TextColor3 = Color3.fromRGB(248, 113, 113)

	for i = 1, 10 do
		if not state.predictorOn then return end
		local temp = pickRedMythical()
		predFruitLabel.Text = temp.name
		predFruitLabel.TextColor3 = temp.color
		task.wait(0.06)
	end

	local chosen = pickRedMythical()
	state.selectedFruit = chosen
	predFruitLabel.Text = chosen.name
	predFruitLabel.TextColor3 = chosen.color
	predStatus.Text = "Status: Locked Red (" .. chosen.name .. ")"
end

local function runMockSpinner()
	if state.isSpinning then return end
	state.isSpinning = true
	spinnerFrame.Visible = true
	spSub.Text = "SPINNING..."
	spSub.TextColor3 = Color3.fromRGB(250, 204, 21)

	for i = 1, 16 do
		local name = spinnerPool[math.random(1, #spinnerPool)]
		spFruitName.Text = name
		spFruitName.TextColor3 = Color3.fromRGB(255, 255, 255)
		task.wait(0.06 + i * 0.008)
	end

	local finalFruit = state.selectedFruit or pickRedMythical()
	state.selectedFruit = nil
	spFruitName.Text = finalFruit.name
	spFruitName.TextColor3 = finalFruit.color
	spSub.Text = finalFruit.rarity .. " (ADDED TO BACKPACK - MOCK)"
	spSub.TextColor3 = finalFruit.color

	giveLocalMockFruit(finalFruit)
	showLocalBanner("Congratulations! You unboxed " .. finalFruit.name .. " (Local Mock)", finalFruit.color)

	task.wait(0.9)
	spinnerFrame.Visible = false
	state.isSpinning = false
	if state.predictorOn then
		refreshRedPredictor()
	end
end

-- Vòng lặp cập nhật nút FREE xanh lá vs thời gian chờ mô phỏng
task.spawn(function()
	while screenGui.Parent do
		local unlocked = state.bypassTime and state.bypassMoney
		if unlocked then
			gachaTriggerBtn.Text = "FREE"
			gachaTriggerBtn.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
			gachaTriggerBtn.TextColor3 = Color3.fromRGB(10, 25, 14)
		else
			if state.cooldownSeconds > 0 then
				state.cooldownSeconds -= 1
			else
				state.cooldownSeconds = 6000
			end
			local hrs = math.floor(state.cooldownSeconds / 3600)
			local mins = math.floor((state.cooldownSeconds % 3600) / 60)
			gachaTriggerBtn.Text = string.format("%dh, %02dm", hrs, mins)
			gachaTriggerBtn.BackgroundColor3 = Color3.fromRGB(185, 45, 58)
			gachaTriggerBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		end
		task.wait(1)
	end
end)

enableBtn.MouseButton1Click:Connect(function()
	state.predictorOn = not state.predictorOn
	if state.predictorOn then
		enableBtn.Text = "Enable Predictor: ON"
		enableBtn.BackgroundColor3 = Color3.fromRGB(30, 110, 220)
		task.spawn(refreshRedPredictor)
	else
		enableBtn.Text = "Enable Predictor: OFF"
		enableBtn.BackgroundColor3 = Color3.fromRGB(32, 38, 58)
		predStatus.Text = "Status: Waiting"
		predFruitLabel.Text = "?"
		predFruitLabel.TextColor3 = Color3.fromRGB(235, 64, 78)
	end
end)

refreshBtn.MouseButton1Click:Connect(function()
	if state.predictorOn then
		task.spawn(refreshRedPredictor)
	else
		showLocalBanner("Turn on Enable Predictor first", Color3.fromRGB(248, 113, 113))
	end
end)

gachaTriggerBtn.MouseButton1Click:Connect(function()
	if state.bypassTime and state.bypassMoney then
		task.spawn(runMockSpinner)
	else
		showLocalBanner("Turn on both Bypass Time & Bypass Money to get FREE", Color3.fromRGB(248, 113, 113))
	end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not gameProcessed and input.KeyCode == Enum.KeyCode.RightControl then
		mainFrame.Visible = not mainFrame.Visible
	end
end)

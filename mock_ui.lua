-- ==========================================
-- PHẦN 1: KHỞI TẠO DỊCH VỤ & NƠI GẮN UI
-- ==========================================
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")

-- Tự động chọn CoreGui (cho executor) hoặc PlayerGui (cho Roblox Studio)
local function getTargetGui()
	local ok, gui = pcall(function()
		return CoreGui
	end)
	if ok and gui then
		return gui
	end
	local lp = Players.LocalPlayer
	return lp and lp:WaitForChild("PlayerGui") or nil
end

local targetGui = getTargetGui()
if not targetGui then return end

-- Xóa bản UI cũ nếu bạn bấm chạy lại nhiều lần
pcall(function()
	local old = targetGui:FindFirstChild("CustomMockPredictorUI")
	if old then old:Destroy() end
end)

-- ==========================================
-- PHẦN 2: DỰNG KHUNG GIAO DIỆN (UI LAYOUT)
-- ==========================================
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CustomMockPredictorUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = targetGui

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 310, 0, 390)
mainFrame.Position = UDim2.new(0.05, 0, 0.2, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(16, 20, 34)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 12)
mainCorner.Parent = mainFrame

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(65, 95, 160)
mainStroke.Thickness = 1.5
mainStroke.Parent = mainFrame

-- Tiêu đề + nút thu nhỏ (-)
local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -55, 0, 38)
titleLabel.Position = UDim2.new(0, 12, 0, 6)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Fruit Spin Predictor (Mock)"
titleLabel.TextColor3 = Color3.fromRGB(240, 245, 255)
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 15
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = mainFrame

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 30, 0, 28)
minBtn.Position = UDim2.new(1, -40, 0, 10)
minBtn.BackgroundColor3 = Color3.fromRGB(30, 36, 56)
minBtn.Text = "-"
minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 16
minBtn.Parent = mainFrame

local minCorner = Instance.new("UICorner")
minCorner.CornerRadius = UDim.new(0, 6)
minCorner.Parent = minBtn

-- Vùng chứa nội dung bên trong (để dễ ẩn/hiện khi thu nhỏ)
local contentFrame = Instance.new("Frame")
contentFrame.Size = UDim2.new(1, 0, 1, -46)
contentFrame.Position = UDim2.new(0, 0, 0, 46)
contentFrame.BackgroundTransparency = 1
contentFrame.Parent = mainFrame

-- Nút bật/tắt chính
local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(1, -24, 0, 36)
toggleBtn.Position = UDim2.new(0, 12, 0, 4)
toggleBtn.BackgroundColor3 = Color3.fromRGB(30, 36, 56)
toggleBtn.Text = "Enable Predictor: OFF"
toggleBtn.TextColor3 = Color3.fromRGB(220, 225, 240)
toggleBtn.Font = Enum.Font.GothamSemibold
toggleBtn.TextSize = 14
toggleBtn.Parent = contentFrame

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 8)
toggleCorner.Parent = toggleBtn

-- 3 nút tùy chọn trạng thái hiển thị
local optionNames = {"Boost Luck", "Bypass Time", "Bypass Money"}
local optionStates = {false, false, false}

for i, optName in ipairs(optionNames) do
	local optBtn = Instance.new("TextButton")
	optBtn.Size = UDim2.new(0, 90, 0, 42)
	optBtn.Position = UDim2.new(0, 12 + (i - 1) * 98, 0, 50)
	optBtn.BackgroundColor3 = Color3.fromRGB(26, 32, 48)
	optBtn.Text = optName
	optBtn.TextWrapped = true
	optBtn.TextColor3 = Color3.fromRGB(190, 200, 220)
	optBtn.Font = Enum.Font.Gotham
	optBtn.TextSize = 12
	optBtn.Parent = contentFrame

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = optBtn

	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(50, 60, 85)
	s.Thickness = 1
	s.Parent = optBtn

	optBtn.MouseButton1Click:Connect(function()
		optionStates[i] = not optionStates[i]
		if optionStates[i] then
			optBtn.BackgroundColor3 = Color3.fromRGB(22, 65, 45)
			s.Color = Color3.fromRGB(60, 210, 120)
		else
			optBtn.BackgroundColor3 = Color3.fromRGB(26, 32, 48)
			s.Color = Color3.fromRGB(50, 60, 85)
		end
	end)
end

-- Khung hiển thị kết quả mô phỏng
local displayBox = Instance.new("Frame")
displayBox.Size = UDim2.new(1, -24, 0, 175)
displayBox.Position = UDim2.new(0, 12, 0, 102)
displayBox.BackgroundColor3 = Color3.fromRGB(22, 27, 44)
displayBox.Parent = contentFrame

local boxCorner = Instance.new("UICorner")
boxCorner.CornerRadius = UDim.new(0, 10)
boxCorner.Parent = displayBox

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -16, 0, 24)
statusLabel.Position = UDim2.new(0, 8, 0, 8)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Status: Waiting"
statusLabel.TextColor3 = Color3.fromRGB(145, 170, 215)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 12
statusLabel.Parent = displayBox

local fruitLabel = Instance.new("TextLabel")
fruitLabel.Size = UDim2.new(1, -16, 0, 65)
fruitLabel.Position = UDim2.new(0, 8, 0, 48)
fruitLabel.BackgroundTransparency = 1
fruitLabel.Text = "?"
fruitLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
fruitLabel.Font = Enum.Font.GothamBold
fruitLabel.TextSize = 24
fruitLabel.Parent = displayBox

local rarityLabel = Instance.new("TextLabel")
rarityLabel.Size = UDim2.new(1, -16, 0, 26)
rarityLabel.Position = UDim2.new(0, 8, 0, 125)
rarityLabel.BackgroundTransparency = 1
rarityLabel.Text = "Visual Only"
rarityLabel.TextColor3 = Color3.fromRGB(160, 170, 195)
rarityLabel.Font = Enum.Font.GothamSemibold
rarityLabel.TextSize = 13
rarityLabel.Parent = displayBox

-- Nút Refresh
local refreshBtn = Instance.new("TextButton")
refreshBtn.Size = UDim2.new(1, -24, 0, 38)
refreshBtn.Position = UDim2.new(0, 12, 0, 290)
refreshBtn.BackgroundColor3 = Color3.fromRGB(42, 52, 80)
refreshBtn.Text = "Refresh Fruit"
refreshBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
refreshBtn.Font = Enum.Font.GothamBold
refreshBtn.TextSize = 14
refreshBtn.Parent = contentFrame

local refreshCorner = Instance.new("UICorner")
refreshCorner.CornerRadius = UDim.new(0, 8)
refreshCorner.Parent = refreshBtn

-- ==========================================
-- PHẦN 3: DANH SÁCH & LOGIC HIỂN THỊ CỤC BỘ
-- ==========================================
local sampleFruits = {
	{name = "Rocket", rarity = "COMMON", color = Color3.fromRGB(180, 185, 195)},
	{name = "Flame", rarity = "UNCOMMON", color = Color3.fromRGB(95, 180, 255)},
	{name = "Light", rarity = "RARE", color = Color3.fromRGB(120, 140, 255)},
	{name = "Buddha", rarity = "LEGENDARY", color = Color3.fromRGB(220, 110, 255)},
	{name = "Shadow", rarity = "MYTHICAL", color = Color3.fromRGB(255, 85, 95)},
	{name = "Tiger", rarity = "MYTHICAL", color = Color3.fromRGB(255, 85, 95)},
	{name = "Yeti", rarity = "MYTHICAL", color = Color3.fromRGB(255, 85, 95)},
}

local isEnabled = false
local isSpinning = false
local isMinimized = false

local function runSpin()
	if not isEnabled or isSpinning then return end
	isSpinning = true
	statusLabel.Text = "Status: Scanning..."
	rarityLabel.Text = "SPINNING..."
	rarityLabel.TextColor3 = Color3.fromRGB(130, 190, 255)

	for i = 1, 14 do
		if not isEnabled then break end
		local pick = sampleFruits[math.random(1, #sampleFruits)]
		fruitLabel.Text = pick.name
		fruitLabel.TextColor3 = pick.color
		task.wait(0.07 + i * 0.01)
	end

	if isEnabled then
		local finalPick = sampleFruits[math.random(1, #sampleFruits)]
		statusLabel.Text = "Status: Detected (Local Only)"
		fruitLabel.Text = finalPick.name
		fruitLabel.TextColor3 = finalPick.color
		rarityLabel.Text = finalPick.rarity
		rarityLabel.TextColor3 = finalPick.color
	end

	isSpinning = false
end

-- ==========================================
-- PHẦN 4: SỰ KIỆN NÚT BẤM & PHÍM TẮT
-- ==========================================
toggleBtn.MouseButton1Click:Connect(function()
	isEnabled = not isEnabled
	if isEnabled then
		toggleBtn.Text = "Enable Predictor: ON"
		toggleBtn.BackgroundColor3 = Color3.fromRGB(30, 110, 220)
		task.spawn(runSpin)
	else
		toggleBtn.Text = "Enable Predictor: OFF"
		toggleBtn.BackgroundColor3 = Color3.fromRGB(30, 36, 56)
		statusLabel.Text = "Status: Waiting"
		fruitLabel.Text = "?"
		fruitLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		rarityLabel.Text = "Visual Only"
		rarityLabel.TextColor3 = Color3.fromRGB(160, 170, 195)
	end
end)

refreshBtn.MouseButton1Click:Connect(function()
	if isEnabled then
		task.spawn(runSpin)
	end
end)

minBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	contentFrame.Visible = not isMinimized
	if isMinimized then
		mainFrame.Size = UDim2.new(0, 310, 0, 46)
		minBtn.Text = "+"
	else
		mainFrame.Size = UDim2.new(0, 310, 0, 390)
		minBtn.Text = "-"
	end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not gameProcessed and input.KeyCode == Enum.KeyCode.RightControl then
		mainFrame.Visible = not mainFrame.Visible
	end
end)
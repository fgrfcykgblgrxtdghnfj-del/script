-- =====================================================================
-- LOCAL MOCK UI (CHỈ HIỂN THỊ & TƯƠNG TÁC CỤC BỘ TRÊN MÁY BẠN)
-- Mô phỏng: 1h, 40m -> FREE xanh lá -> Fruit Spinner trượt ngang -> Banner & Tool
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

pcall(function()
	local old = guiParent:FindFirstChild("MockGachaVideoSystem")
	if old then old:Destroy() end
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

local redMythicals = {
	{ name = "Tiger", rarity = "MYTHICAL", color = Color3.fromRGB(235, 64, 78) },
	{ name = "Shadow", rarity = "MYTHICAL", color = Color3.fromRGB(220, 48, 72) },
	{ name = "Yeti", rarity = "MYTHICAL", color = Color3.fromRGB(245, 76, 92) },
}

local reelPool = {
	{ name = "Blade", rarity = "COMMON", color = Color3.fromRGB(168, 85, 247) },
	{ name = "Flame", rarity = "UNCOMMON", color = Color3.fromRGB(251, 146, 60) },
	{ name = "Smoke", rarity = "COMMON", color = Color3.fromRGB(148, 163, 184) },
	{ name = "Dark", rarity = "UNCOMMON", color = Color3.fromRGB(71, 85, 105) },
	{ name = "Rubber", rarity = "RARE", color = Color3.fromRGB(244, 114, 182) },
	{ name = "Tiger", rarity = "MYTHICAL", color = Color3.fromRGB(235, 64, 78) },
	{ name = "Shadow", rarity = "MYTHICAL", color = Color3.fromRGB(220, 48, 72) },
	{ name = "Yeti", rarity = "MYTHICAL", color = Color3.fromRGB(245, 76, 92) },
}

local state = {
	predictorOn = false,
	boostLuck = false,
	bypassTime = false,
	bypassMoney = false,
	isScanning = false,
	isSpinning = false,
	lockedFruit = nil,
	cooldownSec = 6000, -- 1h, 40m
}

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MockGachaVideoSystem"
screenGui.ResetOnSpawn = false
pcall(function() screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling end)
screenGui.Parent = guiParent

-- Banner trên cùng: "Congratulations! You unboxed <Fruit>"
local topBanner = Instance.new("Frame")
topBanner.Size = UDim2.new(0, 380, 0, 46)
topBanner.Position = UDim2.new(0.5, -190, 0, 14)
topBanner.BackgroundColor3 = Color3.fromRGB(18, 22, 34)
topBanner.BorderSizePixel = 0
topBanner.Visible = false
topBanner.Parent = screenGui
Instance.new("UICorner", topBanner).CornerRadius = UDim.new(0, 8)
local bannerStroke = Instance.new("UIStroke", topBanner)
bannerStroke.Color = Color3.fromRGB(235, 64, 78)
bannerStroke.Thickness = 1.5

local topBannerText = Instance.new("TextLabel")
topBannerText.Size = UDim2.new(1, -16, 1, 0)
topBannerText.Position = UDim2.new(0, 8, 0, 0)
topBannerText.BackgroundTransparency = 1
topBannerText.Text = ""
topBannerText.TextColor3 = Color3.fromRGB(255, 255, 255)
topBannerText.Font = Enum.Font.GothamBold
topBannerText.TextSize = 14
topBannerText.TextWrapped = true
topBannerText.Parent = topBanner

local function showBanner(msg, strokeColor)
	topBannerText.Text = msg
	bannerStroke.Color = strokeColor or Color3.fromRGB(235, 64, 78)
	topBanner.Visible = true
	task.delay(3.5, function()
		if topBannerText.Text == msg then
			topBanner.Visible = false
		end
	end)
end

-- Khung Fruit Spin Predictor bên trái
local predFrame = Instance.new("Frame")
predFrame.Size = UDim2.new(0, 315, 0, 425)
predFrame.Position = UDim2.new(0.03, 0, 0.16, 0)
predFrame.BackgroundColor3 = Color3.fromRGB(16, 20, 34)
predFrame.BorderSizePixel = 0
predFrame.Active = true
predFrame.Draggable = true
predFrame.Parent = screenGui
Instance.new("UICorner", predFrame).CornerRadius = UDim.new(0, 12)
local predStroke = Instance.new("UIStroke", predFrame)
predStroke.Color = Color3.fromRGB(70, 95, 165)
predStroke.Thickness = 1.5

local predTitle = Instance.new("TextLabel")
predTitle.Size = UDim2.new(1, -24, 0, 34)
predTitle.Position = UDim2.new(0, 12, 0, 8)
predTitle.BackgroundTransparency = 1
predTitle.Text = "Fruit Spin Predictor (Mock)"
predTitle.TextColor3 = Color3.fromRGB(245, 248, 255)
predTitle.Font = Enum.Font.GothamBold
predTitle.TextSize = 15
predTitle.TextXAlignment = Enum.TextXAlignment.Left
predTitle.Parent = predFrame

local enableToggle = Instance.new("TextButton")
enableToggle.Size = UDim2.new(1, -24, 0, 36)
enableToggle.Position = UDim2.new(0, 12, 0, 46)
enableToggle.BackgroundColor3 = Color3.fromRGB(32, 38, 58)
enableToggle.Text = "Enable Fruit Predictor: OFF"
enableToggle.TextColor3 = Color3.fromRGB(220, 226, 242)
enableToggle.Font = Enum.Font.GothamSemibold
enableToggle.TextSize = 13
enableToggle.Parent = predFrame
Instance.new("UICorner", enableToggle).CornerRadius = UDim.new(0, 8)

local function createOpt(labelText, xPos, getFn, setFn)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, 91, 0, 38)
	b.Position = UDim2.new(0, xPos, 0, 90)
	b.BackgroundColor3 = Color3.fromRGB(26, 32, 48)
	b.Text = labelText
	b.TextColor3 = Color3.fromRGB(205, 212, 228)
	b.Font = Enum.Font.GothamSemibold
	b.TextSize = 12
	b.TextWrapped = true
	b.Parent = predFrame
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
	local st = Instance.new("UIStroke", b)
	st.Color = Color3.fromRGB(55, 65, 92)
	st.Thickness = 1

	b.MouseButton1Click:Connect(function()
		local nv = not getFn()
		setFn(nv)
		if nv then
			b.BackgroundColor3 = Color3.fromRGB(22, 85, 52)
			st.Color = Color3.fromRGB(52, 211, 153)
		else
			b.BackgroundColor3 = Color3.fromRGB(26, 32, 48)
			st.Color = Color3.fromRGB(55, 65, 92)
		end
	end)
end

createOpt("Boost Luck", 12, function() return state.boostLuck end, function(v) state.boostLuck = v end)
createOpt("Bypass Time", 111, function() return state.bypassTime end, function(v) state.bypassTime = v end)
createOpt("Bypass Money", 210, function() return state.bypassMoney end, function(v) state.bypassMoney = v end)

local cardBox = Instance.new("Frame")
cardBox.Size = UDim2.new(1, -24, 0, 165)
cardBox.Position = UDim2.new(0, 12, 0, 136)
cardBox.BackgroundColor3 = Color3.fromRGB(23, 25, 38)
cardBox.Parent = predFrame
Instance.new("UICorner", cardBox).CornerRadius = UDim.new(0, 10)

local statusLbl = Instance.new("TextLabel")
statusLbl.Size = UDim2.new(1, -16, 0, 22)
statusLbl.Position = UDim2.new(0, 8, 0, 6)
statusLbl.BackgroundTransparency = 1
statusLbl.Text = "Waiting"
statusLbl.TextColor3 = Color3.fromRGB(160, 172, 198)
statusLbl.Font = Enum.Font.Gotham
statusLbl.TextSize = 12
statusLbl.TextXAlignment = Enum.TextXAlignment.Left
statusLbl.Parent = cardBox

local fruitLbl = Instance.new("TextLabel")
fruitLbl.Size = UDim2.new(1, -16, 0, 68)
fruitLbl.Position = UDim2.new(0, 8, 0, 42)
fruitLbl.BackgroundTransparency = 1
fruitLbl.Text = "?"
fruitLbl.TextColor3 = Color3.fromRGB(235, 64, 78)
fruitLbl.Font = Enum.Font.GothamBold
fruitLbl.TextSize = 26
fruitLbl.Parent = cardBox

local rarityLbl = Instance.new("TextLabel")
rarityLbl.Size = UDim2.new(1, -16, 0, 24)
rarityLbl.Position = UDim2.new(0, 8, 0, 124)
rarityLbl.BackgroundTransparency = 1
rarityLbl.Text = "MYTHICAL ONLY (MOCK)"
rarityLbl.TextColor3 = Color3.fromRGB(248, 113, 113)
rarityLbl.Font = Enum.Font.GothamBold
rarityLbl.TextSize = 12
rarityLbl.Parent = cardBox

local refreshBtn = Instance.new("TextButton")
refreshBtn.Size = UDim2.new(1, -24, 0, 36)
refreshBtn.Position = UDim2.new(0, 12, 0, 310)
refreshBtn.BackgroundColor3 = Color3.fromRGB(44, 56, 86)
refreshBtn.Text = "Refresh Fruit"
refreshBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
refreshBtn.Font = Enum.Font.GothamBold
refreshBtn.TextSize = 13
refreshBtn.Parent = predFrame
Instance.new("UICorner", refreshBtn).CornerRadius = UDim.new(0, 8)

local openBoxBtn = Instance.new("TextButton")
openBoxBtn.Size = UDim2.new(1, -24, 0, 34)
openBoxBtn.Position = UDim2.new(0, 12, 0, 353)
openBoxBtn.BackgroundColor3 = Color3.fromRGB(30, 40, 62)
openBoxBtn.Text = "Open Gacha Box (Mock)"
openBoxBtn.TextColor3 = Color3.fromRGB(215, 225, 245)
openBoxBtn.Font = Enum.Font.GothamSemibold
openBoxBtn.TextSize = 13
openBoxBtn.Parent = predFrame
Instance.new("UICorner", openBoxBtn).CornerRadius = UDim.new(0, 8)

local hintLbl = Instance.new("TextLabel")
hintLbl.Size = UDim2.new(1, -24, 0, 20)
hintLbl.Position = UDim2.new(0, 12, 0, 394)
hintLbl.BackgroundTransparency = 1
hintLbl.Text = "RightControl = Hide/Show | Local Mock"
hintLbl.TextColor3 = Color3.fromRGB(135, 148, 175)
hintLbl.Font = Enum.Font.Gotham
hintLbl.TextSize = 11
hintLbl.Parent = predFrame

-- Hộp Gacha Box mô phỏng (hiện 1h, 40m khi chưa bật đủ, hiện FREE xanh lá khi đã bật)
local gachaBoxFrame = Instance.new("Frame")
gachaBoxFrame.Size = UDim2.new(0, 380, 0, 235)
gachaBoxFrame.Position = UDim2.new(0.55, -190, 0.25, 0)
gachaBoxFrame.BackgroundColor3 = Color3.fromRGB(242, 168, 38)
gachaBoxFrame.BorderSizePixel = 0
gachaBoxFrame.Visible = false
gachaBoxFrame.Active = true
gachaBoxFrame.Draggable = true
gachaBoxFrame.Parent = screenGui
Instance.new("UICorner", gachaBoxFrame).CornerRadius = UDim.new(0, 12)

local gachaTitle = Instance.new("TextLabel")
gachaTitle.Size = UDim2.new(1, -50, 0, 34)
gachaTitle.Position = UDim2.new(0, 14, 0, 8)
gachaTitle.BackgroundTransparency = 1
gachaTitle.Text = "Gacha Box (Local Mock)"
gachaTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
gachaTitle.Font = Enum.Font.GothamBold
gachaTitle.TextSize = 18
gachaTitle.TextXAlignment = Enum.TextXAlignment.Left
gachaTitle.Parent = gachaBoxFrame

local gachaClose = Instance.new("TextButton")
gachaClose.Size = UDim2.new(0, 32, 0, 32)
gachaClose.Position = UDim2.new(1, -40, 0, 8)
gachaClose.BackgroundColor3 = Color3.fromRGB(220, 48, 58)
gachaClose.Text = "X"
gachaClose.TextColor3 = Color3.fromRGB(255, 255, 255)
gachaClose.Font = Enum.Font.GothamBold
gachaClose.TextSize = 15
gachaClose.Parent = gachaBoxFrame
Instance.new("UICorner", gachaClose).CornerRadius = UDim.new(0, 8)

local gachaPreview = Instance.new("Frame")
gachaPreview.Size = UDim2.new(1, -28, 0, 115)
gachaPreview.Position = UDim2.new(0, 14, 0, 46)
gachaPreview.BackgroundColor3 = Color3.fromRGB(48, 24, 38)
gachaPreview.Parent = gachaBoxFrame
Instance.new("UICorner", gachaPreview).CornerRadius = UDim.new(0, 10)

local gachaPreviewText = Instance.new("TextLabel")
gachaPreviewText.Size = UDim2.new(1, -16, 1, 0)
gachaPreviewText.Position = UDim2.new(0, 8, 0, 0)
gachaPreviewText.BackgroundTransparency = 1
gachaPreviewText.Text = "Rare  |  Legendary  |  Mythical"
gachaPreviewText.TextColor3 = Color3.fromRGB(255, 120, 130)
gachaPreviewText.Font = Enum.Font.GothamBold
gachaPreviewText.TextSize = 15
gachaPreviewText.Parent = gachaPreview

local gachaActionBtn = Instance.new("TextButton")
gachaActionBtn.Size = UDim2.new(1, -28, 0, 46)
gachaActionBtn.Position = UDim2.new(0, 14, 0, 172)
gachaActionBtn.BackgroundColor3 = Color3.fromRGB(220, 48, 58)
gachaActionBtn.Text = "1h, 40m"
gachaActionBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
gachaActionBtn.Font = Enum.Font.GothamBold
gachaActionBtn.TextSize = 18
gachaActionBtn.Parent = gachaBoxFrame
Instance.new("UICorner", gachaActionBtn).CornerRadius = UDim.new(0, 8)

gachaClose.MouseButton1Click:Connect(function()
	gachaBoxFrame.Visible = false
end)

-- Bảng Fruit Spinner trượt ngang (hiện khi bấm FREE xanh lá)
local spinnerWin = Instance.new("Frame")
spinnerWin.Size = UDim2.new(0, 470, 0, 195)
spinnerWin.Position = UDim2.new(0.5, -235, 0.5, -95)
spinnerWin.BackgroundColor3 = Color3.fromRGB(22, 28, 44)
spinnerWin.BorderSizePixel = 0
spinnerWin.Visible = false
spinnerWin.Parent = screenGui
Instance.new("UICorner", spinnerWin).CornerRadius = UDim.new(0, 12)
local spStroke = Instance.new("UIStroke", spinnerWin)
spStroke.Color = Color3.fromRGB(70, 130, 230)
spStroke.Thickness = 2

local spHeader = Instance.new("TextLabel")
spHeader.Size = UDim2.new(1, -20, 0, 32)
spHeader.Position = UDim2.new(0, 10, 0, 6)
spHeader.BackgroundTransparency = 1
spHeader.Text = "Fruit Spinner (Local Mock)"
spHeader.TextColor3 = Color3.fromRGB(255, 255, 255)
spHeader.Font = Enum.Font.GothamBold
spHeader.TextSize = 16
spHeader.Parent = spinnerWin

local reelClip = Instance.new("Frame")
reelClip.Size = UDim2.new(1, -28, 0, 118)
reelClip.Position = UDim2.new(0, 14, 0, 44)
reelClip.BackgroundColor3 = Color3.fromRGB(14, 18, 30)
reelClip.ClipsDescendants = true
reelClip.Parent = spinnerWin
Instance.new("UICorner", reelClip).CornerRadius = UDim.new(0, 10)

local centerPointer = Instance.new("Frame")
centerPointer.Size = UDim2.new(0, 4, 1, 0)
centerPointer.Position = UDim2.new(0.5, -2, 0, 0)
centerPointer.BackgroundColor3 = Color3.fromRGB(250, 204, 21)
centerPointer.BorderSizePixel = 0
centerPointer.ZIndex = 5
centerPointer.Parent = reelClip

local reelStrip = Instance.new("Frame")
reelStrip.Size = UDim2.new(0, 2400, 1, 0)
reelStrip.Position = UDim2.new(0, 0, 0, 0)
reelStrip.BackgroundTransparency = 1
reelStrip.Parent = reelClip

local function createMockFruitTool(fruitObj)
	local backpack = localPlayer:FindFirstChild("Backpack")
	if not backpack then return end

	local tool = Instance.new("Tool")
	tool.Name = fruitObj.name .. " Fruit [Mock]"
	tool.RequiresHandle = true
	tool:SetAttribute("IsLocalMockFruit", true)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(1.5, 1.5, 1.5)
	handle.Color = fruitObj.color
	handle.Material = Enum.Material.Neon
	handle.Parent = tool

	tool.Activated:Connect(function()
		showBanner("You ate " .. fruitObj.name .. " Fruit (Local Mock only)", fruitObj.color)
		pcall(function()
			game:GetService("StarterGui"):SetCore("ChatMakeSystemMessage", {
				Text = "[Mock] You consumed " .. fruitObj.name .. " Fruit (visual only).",
				Color = Color3.fromRGB(255, 105, 120),
			})
		end)
		tool:Destroy()
	end)

	local dropConn
	tool.Equipped:Connect(function()
		dropConn = UserInputService.InputBegan:Connect(function(inp, gp)
			if not gp and inp.KeyCode == Enum.KeyCode.G and tool.Parent == localPlayer.Character then
				showBanner("Dropped " .. fruitObj.name .. " Fruit (Local Mock)", Color3.fromRGB(203, 213, 225))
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

local function randomRedMythical()
	return redMythicals[math.random(1, #redMythicals)]
end

local function scanPredictor()
	if not state.predictorOn or state.isScanning then return end
	state.isScanning = true
	statusLbl.Text = "Scanning..."
	rarityLbl.Text = "MYTHICAL ONLY (MOCK)"

	for _ = 1, 10 do
		if not state.predictorOn then
			state.isScanning = false
			return
		end
		local f = randomRedMythical()
		fruitLbl.Text = f.name
		fruitLbl.TextColor3 = f.color
		task.wait(0.06)
	end

	local chosen = randomRedMythical()
	state.lockedFruit = chosen
	fruitLbl.Text = chosen.name
	fruitLbl.TextColor3 = chosen.color
	statusLbl.Text = "Detected (" .. chosen.name .. ")"
	state.isScanning = false
end

local function buildReelCards(finalFruit)
	for _, ch in ipairs(reelStrip:GetChildren()) do
		ch:Destroy()
	end
	local count = 24
	local stopIndex = 19
	for idx = 1, count do
		local itemData = (idx == stopIndex) and finalFruit or reelPool[math.random(1, #reelPool)]
		local card = Instance.new("Frame")
		card.Size = UDim2.new(0, 112, 0, 96)
		card.Position = UDim2.new(0, (idx - 1) * 120 + 8, 0, 11)
		card.BackgroundColor3 = Color3.fromRGB(30, 36, 56)
		card.Parent = reelStrip
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)
		local st = Instance.new("UIStroke", card)
		st.Color = itemData.color
		st.Thickness = 1.5

		local nLbl = Instance.new("TextLabel")
		nLbl.Size = UDim2.new(1, -8, 0, 44)
		nLbl.Position = UDim2.new(0, 4, 0, 18)
		nLbl.BackgroundTransparency = 1
		nLbl.Text = itemData.name
		nLbl.TextColor3 = itemData.color
		nLbl.Font = Enum.Font.GothamBold
		nLbl.TextSize = 16
		nLbl.Parent = card

		local rLbl = Instance.new("TextLabel")
		rLbl.Size = UDim2.new(1, -8, 0, 20)
		rLbl.Position = UDim2.new(0, 4, 0, 64)
		rLbl.BackgroundTransparency = 1
		rLbl.Text = itemData.rarity
		rLbl.TextColor3 = Color3.fromRGB(210, 218, 235)
		rLbl.Font = Enum.Font.Gotham
		rLbl.TextSize = 10
		rLbl.Parent = card
	end
	return stopIndex
end

local function runHorizontalSpinner()
	if state.isSpinning then return end
	state.isSpinning = true
	gachaBoxFrame.Visible = false
	spinnerWin.Visible = true

	local targetFruit = state.lockedFruit or randomRedMythical()
	state.lockedFruit = nil

	local stopIdx = buildReelCards(targetFruit)
	local clipCenter = reelClip.AbsoluteSize.X * 0.5
	if clipCenter <= 0 then clipCenter = 221 end
	local cardCenter = (stopIdx - 1) * 120 + 8 + 56
	local targetX = math.min(0, clipCenter - cardCenter)

	reelStrip.Position = UDim2.new(0, 0, 0, 0)
	local steps = 36
	for s = 1, steps do
		local t = s / steps
		local eased = 1 - (1 - t) ^ 3
		reelStrip.Position = UDim2.new(0, targetX * eased, 0, 0)
		task.wait(0.03)
	end
	reelStrip.Position = UDim2.new(0, targetX, 0, 0)

	task.wait(0.35)
	spinnerWin.Visible = false
	createMockFruitTool(targetFruit)
	showBanner("Congratulations! You unboxed " .. targetFruit.name .. " (Local Mock)", targetFruit.color)

	state.isSpinning = false
	if state.predictorOn then
		task.spawn(scanPredictor)
	end
end

-- Cập nhật nút 1h, 40m đỏ <-> FREE xanh lá khi bật Bypass Time + Bypass Money
task.spawn(function()
	while screenGui.Parent do
		local isFree = state.bypassTime and state.bypassMoney
		if isFree then
			gachaActionBtn.Text = "FREE"
			gachaActionBtn.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
			gachaActionBtn.TextColor3 = Color3.fromRGB(12, 26, 15)
		else
			if state.cooldownSec > 0 then
				state.cooldownSec -= 1
			else
				state.cooldownSec = 6000
			end
			local h = math.floor(state.cooldownSec / 3600)
			local m = math.floor((state.cooldownSec % 3600) / 60)
			gachaActionBtn.Text = string.format("%dh, %02dm", h, m)
			gachaActionBtn.BackgroundColor3 = Color3.fromRGB(220, 48, 58)
			gachaActionBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		end
		task.wait(1)
	end
end)

enableToggle.MouseButton1Click:Connect(function()
	state.predictorOn = not state.predictorOn
	if state.predictorOn then
		enableToggle.Text = "Enable Fruit Predictor: ON"
		enableToggle.BackgroundColor3 = Color3.fromRGB(30, 110, 220)
		task.spawn(scanPredictor)
	else
		enableToggle.Text = "Enable Fruit Predictor: OFF"
		enableToggle.BackgroundColor3 = Color3.fromRGB(32, 38, 58)
		statusLbl.Text = "Waiting"
		fruitLbl.Text = "?"
		fruitLbl.TextColor3 = Color3.fromRGB(235, 64, 78)
	end
end)

refreshBtn.MouseButton1Click:Connect(function()
	if state.predictorOn then
		task.spawn(scanPredictor)
	else
		showBanner("Turn on Enable Fruit Predictor first", Color3.fromRGB(248, 113, 113))
	end
end)

openBoxBtn.MouseButton1Click:Connect(function()
	gachaBoxFrame.Visible = not gachaBoxFrame.Visible
end)

gachaActionBtn.MouseButton1Click:Connect(function()
	if state.bypassTime and state.bypassMoney then
		task.spawn(runHorizontalSpinner)
	else
		showBanner("Turn on Bypass Time & Bypass Money to unlock FREE", Color3.fromRGB(248, 113, 113))
	end
end)

UserInputService.InputBegan:Connect(function(inp, gp)
	if not gp and inp.KeyCode == Enum.KeyCode.RightControl then
		predFrame.Visible = not predFrame.Visible
	end
end)

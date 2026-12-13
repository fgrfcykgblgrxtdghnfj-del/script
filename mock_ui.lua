-- =====================================================================
-- GACHA CLIENT + SERVER GỘP (LOCAL MOCK - CHẠY ĐƯỢC BẰNG 1 DÒNG LOADSTRING)
-- Bao gồm: Predictor trái đỏ + Gacha Box + Fruit Spinner trượt ngang + Tool
-- =====================================================================

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
if not player then return end

local function getGuiParent()
	local ok, core = pcall(function() return CoreGui end)
	if ok and core then return core end
	return player:WaitForChild("PlayerGui")
end

local guiParent = getGuiParent()
if not guiParent then return end

-- Dọn UI & Tool cũ nếu chạy lại
pcall(function()
	local old = guiParent:FindFirstChild("GachaGui")
	if old then old:Destroy() end
end)

for _, container in ipairs({ player:FindFirstChild("Backpack"), player.Character }) do
	if container then
		for _, item in ipairs(container:GetChildren()) do
			if item:IsA("Tool") and item:GetAttribute("IsMockGachaFruit") then
				item:Destroy()
			end
		end
	end
end

local RARITY_COLORS = {
	Common    = Color3.fromRGB(190, 190, 190),
	Uncommon  = Color3.fromRGB(80, 160, 255),
	Rare      = Color3.fromRGB(170, 90, 255),
	Legendary = Color3.fromRGB(255, 80, 200),
	Mythical  = Color3.fromRGB(255, 50, 50), -- đỏ
}

local FRUITS = {
	{ Name = "Rocket", Rarity = "Common" },
	{ Name = "Spin",   Rarity = "Common" },
	{ Name = "Spike",  Rarity = "Common" },
	{ Name = "Smoke",  Rarity = "Common" },
	{ Name = "Flame",  Rarity = "Uncommon" },
	{ Name = "Ice",    Rarity = "Uncommon" },
	{ Name = "Light",  Rarity = "Rare" },
	{ Name = "Magma",  Rarity = "Rare" },
	{ Name = "Rubber", Rarity = "Rare" },
	{ Name = "Shadow", Rarity = "Mythical" },
	{ Name = "Tiger",  Rarity = "Mythical" },
	{ Name = "Yeti",   Rarity = "Mythical" },
	{ Name = "Dragon", Rarity = "Mythical" },
}

local RED_FRUITS = {
	{ Name = "Tiger",  Rarity = "Mythical" },
	{ Name = "Yeti",   Rarity = "Mythical" },
	{ Name = "Shadow", Rarity = "Mythical" },
	{ Name = "Dragon", Rarity = "Mythical" },
}

local state = {
	predictorOn = false,
	boostLuck = false,
	bypassTime = false,
	bypassMoney = false,
	lockedFruit = nil,
	cooldownEnd = os.time() + 6000, -- 1h 40m (100 phút)
}

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local function corner(obj, r)
	make("UICorner", { CornerRadius = UDim.new(0, r or 8) }, obj)
end

---------------------------------------------------------------------
-- GUI GỐC
---------------------------------------------------------------------
local gui = make("ScreenGui", {
	Name = "GachaGui", ResetOnSpawn = false, IgnoreGuiInset = true,
	DisplayOrder = 50,
}, guiParent)

---------------------------------------------------------------------
-- BẢNG ĐIỀU KHIỂN PREDICTOR & BYPASS (GÓC TRÁI)
---------------------------------------------------------------------
local ctrlPanel = make("Frame", {
	Size = UDim2.fromOffset(300, 355),
	Position = UDim2.new(0.03, 0, 0.2, 0),
	BackgroundColor3 = Color3.fromRGB(16, 20, 34),
	Active = true, Draggable = true,
}, gui)
corner(ctrlPanel, 12)
make("UIStroke", { Color = Color3.fromRGB(255, 50, 50), Thickness = 1.5 }, ctrlPanel)

make("TextLabel", {
	Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(12, 6),
	BackgroundTransparency = 1, Text = "Fruit Spin Predictor (Mock)",
	Font = Enum.Font.GothamBold, TextSize = 15,
	TextColor3 = Color3.fromRGB(245, 248, 255),
	TextXAlignment = Enum.TextXAlignment.Left,
}, ctrlPanel)

local predToggle = make("TextButton", {
	Size = UDim2.new(1, -24, 0, 34), Position = UDim2.fromOffset(12, 44),
	BackgroundColor3 = Color3.fromRGB(32, 38, 58),
	Text = "Enable Predictor: OFF", Font = Enum.Font.GothamSemibold, TextSize = 13,
	TextColor3 = Color3.new(1, 1, 1),
}, ctrlPanel)
corner(predToggle, 8)

local function makeOptBtn(text, x, getter, setter)
	local b = make("TextButton", {
		Size = UDim2.fromOffset(86, 36), Position = UDim2.fromOffset(x, 86),
		BackgroundColor3 = Color3.fromRGB(26, 32, 48),
		Text = text, Font = Enum.Font.GothamSemibold, TextSize = 11,
		TextColor3 = Color3.fromRGB(210, 215, 230), TextWrapped = true,
	}, ctrlPanel)
	corner(b, 8)
	local st = make("UIStroke", { Color = Color3.fromRGB(55, 65, 92), Thickness = 1 }, b)
	b.MouseButton1Click:Connect(function()
		local nv = not getter()
		setter(nv)
		b.BackgroundColor3 = nv and Color3.fromRGB(22, 85, 52) or Color3.fromRGB(26, 32, 48)
		st.Color = nv and Color3.fromRGB(60, 200, 70) or Color3.fromRGB(55, 65, 92)
	end)
end

makeOptBtn("Boost Luck", 12, function() return state.boostLuck end, function(v) state.boostLuck = v end)
makeOptBtn("Bypass Time", 107, function() return state.bypassTime end, function(v) state.bypassTime = v end)
makeOptBtn("Bypass Money", 202, function() return state.bypassMoney end, function(v) state.bypassMoney = v end)

local predBox = make("Frame", {
	Size = UDim2.new(1, -24, 0, 125), Position = UDim2.fromOffset(12, 130),
	BackgroundColor3 = Color3.fromRGB(24, 24, 34),
}, ctrlPanel)
corner(predBox, 10)

local predStatus = make("TextLabel", {
	Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 6),
	BackgroundTransparency = 1, Text = "Waiting",
	Font = Enum.Font.Gotham, TextSize = 12,
	TextColor3 = Color3.fromRGB(165, 175, 200), TextXAlignment = Enum.TextXAlignment.Left,
}, predBox)

local predName = make("TextLabel", {
	Size = UDim2.new(1, -16, 0, 56), Position = UDim2.fromOffset(8, 32),
	BackgroundTransparency = 1, Text = "?",
	Font = Enum.Font.GothamBlack, TextSize = 26,
	TextColor3 = RARITY_COLORS.Mythical,
}, predBox)

make("TextLabel", {
	Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 94),
	BackgroundTransparency = 1, Text = "MYTHICAL ONLY",
	Font = Enum.Font.GothamBold, TextSize = 12,
	TextColor3 = RARITY_COLORS.Mythical,
}, predBox)

local refreshPredBtn = make("TextButton", {
	Size = UDim2.new(1, -24, 0, 34), Position = UDim2.fromOffset(12, 265),
	BackgroundColor3 = Color3.fromRGB(44, 56, 86),
	Text = "Refresh Red Fruit", Font = Enum.Font.GothamBold, TextSize = 13,
	TextColor3 = Color3.new(1, 1, 1),
}, ctrlPanel)
corner(refreshPredBtn, 8)

local openGachaBtn = make("TextButton", {
	Size = UDim2.new(1, -24, 0, 36), Position = UDim2.fromOffset(12, 307),
	BackgroundColor3 = Color3.fromRGB(255, 185, 35),
	Text = "Open Gacha Box", Font = Enum.Font.GothamBlack, TextSize = 14,
	TextColor3 = Color3.fromRGB(25, 25, 25),
}, ctrlPanel)
corner(openGachaBtn, 8)

---------------------------------------------------------------------
-- BẢNG GACHA BOX (TỪ GachaClient)
---------------------------------------------------------------------
local main = make("Frame", {
	Size = UDim2.fromOffset(460, 300),
	Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = Color3.fromRGB(35, 35, 40),
	Visible = false, Active = true, Draggable = true,
}, gui)
corner(main, 10)
make("UIStroke", { Color = Color3.fromRGB(0, 0, 0), Thickness = 3 }, main)

local header = make("Frame", {
	Size = UDim2.new(1, 0, 0, 44),
	BackgroundColor3 = Color3.fromRGB(255, 205, 40),
}, main)
corner(header, 10)
make("TextLabel", {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
	Text = "Gacha Box", Font = Enum.Font.GothamBlack, TextSize = 26,
	TextColor3 = Color3.fromRGB(30, 30, 30),
}, header)

local closeBtn = make("TextButton", {
	Size = UDim2.fromOffset(34, 34), Position = UDim2.new(1, -40, 0, 5),
	BackgroundColor3 = Color3.fromRGB(220, 40, 40),
	Text = "X", Font = Enum.Font.GothamBlack, TextSize = 20,
	TextColor3 = Color3.new(1, 1, 1),
}, header)
corner(closeBtn, 6)

local cards = make("Frame", {
	Size = UDim2.new(1, -30, 0, 140), Position = UDim2.fromOffset(15, 60),
	BackgroundTransparency = 1,
}, main)
make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, 10),
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
}, cards)

for _, r in ipairs({ "Rare", "Legendary", "Mythical" }) do
	local c = make("Frame", {
		Size = UDim2.fromOffset(130, 140),
		BackgroundColor3 = Color3.fromRGB(20, 20, 24),
	}, cards)
	corner(c, 8)
	make("UIStroke", { Color = RARITY_COLORS[r], Thickness = 2 }, c)
	make("TextLabel", {
		Size = UDim2.fromScale(1, 0.6), BackgroundTransparency = 1,
		Text = "?", Font = Enum.Font.GothamBlack, TextSize = 56,
		TextColor3 = RARITY_COLORS[r],
	}, c)
	make("TextLabel", {
		Size = UDim2.fromScale(1, 0.25), Position = UDim2.fromScale(0, 0.7),
		BackgroundTransparency = 1, Text = r, Font = Enum.Font.GothamBold,
		TextSize = 18, TextColor3 = Color3.new(1, 1, 1),
	}, c)
end

local rollBtn = make("TextButton", {
	Size = UDim2.fromOffset(180, 46),
	Position = UDim2.new(0.5, -90, 1, -62),
	BackgroundColor3 = Color3.fromRGB(220, 45, 55),
	Text = "100:00", Font = Enum.Font.GothamBlack, TextSize = 26,
	TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = true,
}, main)
corner(rollBtn, 8)
make("UIStroke", { Color = Color3.fromRGB(0, 0, 0), Thickness = 2 }, rollBtn)

---------------------------------------------------------------------
-- FRUIT SPINNER (DẢI QUAY NGANG TỪ GachaClient)
---------------------------------------------------------------------
local CARD_W, CARD_GAP, VIEW_W = 110, 10, 600
local STEP = CARD_W + CARD_GAP

local spinner = make("Frame", {
	Size = UDim2.fromOffset(VIEW_W, 200),
	Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = Color3.fromRGB(10, 14, 22),
	BackgroundTransparency = 0.15,
	Visible = false,
}, gui)
corner(spinner, 10)

make("TextLabel", {
	Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1,
	Text = "Fruit Spinner", Font = Enum.Font.GothamBold, TextSize = 24,
	TextColor3 = Color3.fromRGB(110, 190, 255),
}, spinner)

local viewport = make("Frame", {
	Size = UDim2.new(1, 0, 0, 120), Position = UDim2.fromOffset(0, 50),
	BackgroundTransparency = 1, ClipsDescendants = true,
}, spinner)

local strip = make("Frame", {
	Size = UDim2.fromOffset(10, 120), BackgroundTransparency = 1,
}, viewport)

make("TextLabel", {
	Size = UDim2.fromOffset(30, 20), Position = UDim2.new(0.5, -15, 0, 30),
	BackgroundTransparency = 1, Text = "▼", TextSize = 20,
	TextColor3 = Color3.fromRGB(255, 220, 60), Font = Enum.Font.GothamBold,
}, spinner)
make("TextLabel", {
	Size = UDim2.fromOffset(30, 20), Position = UDim2.new(0.5, -15, 0, 172),
	BackgroundTransparency = 1, Text = "▲", TextSize = 20,
	TextColor3 = Color3.fromRGB(255, 220, 60), Font = Enum.Font.GothamBold,
}, spinner)

---------------------------------------------------------------------
-- BANNER TÊN TRÁI + THÔNG BÁO TOAST
---------------------------------------------------------------------
local banner = make("TextLabel", {
	Size = UDim2.fromOffset(500, 90), Position = UDim2.fromScale(0.5, 0.18),
	AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
	Text = "", Font = Enum.Font.GothamBlack, TextSize = 64,
	TextStrokeTransparency = 0, Visible = false,
}, gui)

local toast = make("TextLabel", {
	Size = UDim2.fromOffset(520, 40), Position = UDim2.fromScale(0.5, 0.08),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = Color3.fromRGB(20, 20, 24), BackgroundTransparency = 0.2,
	Text = "", Font = Enum.Font.GothamBold, TextSize = 20,
	TextColor3 = Color3.new(1, 1, 1), Visible = false,
}, gui)
corner(toast, 8)

local toastId = 0
local function notify(text, rarity)
	toastId += 1
	local id = toastId
	toast.Text = text
	toast.TextColor3 = RARITY_COLORS[rarity or "Common"] or Color3.new(1, 1, 1)
	toast.Visible = true
	task.delay(3.5, function()
		if id == toastId then toast.Visible = false end
	end)
end

---------------------------------------------------------------------
-- TẠO TOOL TRÁI ÁC QUỶ CỤC BỘ (CẦM, ĂN, VỨT)
---------------------------------------------------------------------
local function giveLocalFruit(fruit)
	local backpack = player:FindFirstChild("Backpack")
	if not backpack then return end

	local tool = Instance.new("Tool")
	tool.Name = fruit.Name .. " Fruit"
	tool.ToolTip = fruit.Rarity
	tool.CanBeDropped = true
	tool:SetAttribute("Rarity", fruit.Rarity)
	tool:SetAttribute("IsMockGachaFruit", true)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Shape = Enum.PartType.Ball
	handle.Size = Vector3.new(1.3, 1.3, 1.3)
	handle.Color = RARITY_COLORS[fruit.Rarity]
	handle.Material = Enum.Material.Neon
	handle.Parent = tool

	local eaten = false
	tool.Activated:Connect(function()
		if eaten then return end
		eaten = true
		tool:Destroy()
		notify("You ate the " .. fruit.Name .. " Fruit!", fruit.Rarity)
	end)

	local dropConn
	tool.Equipped:Connect(function()
		dropConn = UserInputService.InputBegan:Connect(function(inp, gp)
			if not gp and inp.KeyCode == Enum.KeyCode.Backspace and tool.Parent == player.Character then
				tool:Destroy()
				notify("Dropped " .. fruit.Name .. " Fruit!", fruit.Rarity)
			end
		end)
	end)
	tool.Unequipped:Connect(function()
		if dropConn then dropConn:Disconnect() dropConn = nil end
	end)

	tool.Parent = backpack
end

---------------------------------------------------------------------
-- LOGIC QUAY & ĐỒNG BỘ PREDICTOR
---------------------------------------------------------------------
local busy = false

local function scanRedFruit()
	if not state.predictorOn then return end
	predStatus.Text = "Scanning..."
	for _ = 1, 10 do
		if not state.predictorOn then return end
		local r = RED_FRUITS[math.random(#RED_FRUITS)]
		predName.Text = r.Name
		task.wait(0.06)
	end
	local win = RED_FRUITS[math.random(#RED_FRUITS)]
	state.lockedFruit = win
	predName.Text = win.Name
	predStatus.Text = "Detected: " .. win.Name
end

local function isBypassReady()
	return state.bypassTime and state.bypassMoney
end

local function refreshButton()
	if busy then return end
	if isBypassReady() then
		rollBtn.Text = "FREE"
		rollBtn.BackgroundColor3 = Color3.fromRGB(60, 200, 70)
		return
	end
	local waitSec = state.cooldownEnd - os.time()
	if waitSec <= 0 then
		state.cooldownEnd = os.time() + 6000
		waitSec = 6000
	end
	local h = waitSec // 3600
	local m = (waitSec % 3600) // 60
	rollBtn.Text = string.format("%dh, %02dm", h, m)
	rollBtn.BackgroundColor3 = Color3.fromRGB(220, 45, 55)
end

task.spawn(function()
	while gui.Parent do
		refreshButton()
		task.wait(0.5)
	end
end)

predToggle.MouseButton1Click:Connect(function()
	state.predictorOn = not state.predictorOn
	if state.predictorOn then
		predToggle.Text = "Enable Predictor: ON"
		predToggle.BackgroundColor3 = Color3.fromRGB(30, 110, 220)
		task.spawn(scanRedFruit)
	else
		predToggle.Text = "Enable Predictor: OFF"
		predToggle.BackgroundColor3 = Color3.fromRGB(32, 38, 58)
		predStatus.Text = "Waiting"
		predName.Text = "?"
	end
end)

refreshPredBtn.MouseButton1Click:Connect(function()
	if state.predictorOn then
		task.spawn(scanRedFruit)
	else
		notify("Turn on Enable Predictor first!", "Mythical")
	end
end)

openGachaBtn.MouseButton1Click:Connect(function()
	if not busy then
		main.Visible = not main.Visible
		refreshButton()
	end
end)

closeBtn.MouseButton1Click:Connect(function()
	if not busy then main.Visible = false end
end)

rollBtn.MouseButton1Click:Connect(function()
	if busy then return end
	if not isBypassReady() then
		notify("Wait " .. rollBtn.Text .. " or enable Bypass Time & Money!", "Mythical")
		return
	end

	busy = true
	main.Visible = false

	local winner = state.lockedFruit or RED_FRUITS[math.random(#RED_FRUITS)]
	state.lockedFruit = nil

	local WIN_INDEX = 35
	local reel = {}
	for i = 1, 40 do
		reel[i] = (i == WIN_INDEX) and winner or FRUITS[math.random(#FRUITS)]
	end

	strip:ClearAllChildren()
	strip.Size = UDim2.fromOffset(#reel * STEP, 120)
	strip.Position = UDim2.fromOffset(0, 0)

	for i, f in ipairs(reel) do
		local col = RARITY_COLORS[f.Rarity]
		local c = make("Frame", {
			Size = UDim2.fromOffset(CARD_W, 120),
			Position = UDim2.fromOffset((i - 1) * STEP, 0),
			BackgroundColor3 = Color3.fromRGB(235, 235, 240),
		}, strip)
		corner(c, 8)
		local orb = make("Frame", {
			Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0.5, -23, 0, 10),
			BackgroundColor3 = col,
		}, c)
		corner(orb, 23)
		make("TextLabel", {
			Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 62),
			BackgroundTransparency = 1, Text = f.Name,
			Font = Enum.Font.GothamBlack, TextSize = 22,
			TextColor3 = Color3.fromRGB(30, 30, 30),
		}, c)
		make("TextLabel", {
			Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 90),
			BackgroundTransparency = 1, Text = f.Rarity,
			Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = col,
		}, c)
	end

	spinner.Visible = true

	local jitter = math.random(-35, 35)
	local finalX = (VIEW_W / 2) - ((WIN_INDEX - 1) * STEP + CARD_W / 2 + jitter)
	local tween = TweenService:Create(strip,
		TweenInfo.new(5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		{ Position = UDim2.fromOffset(finalX, 0) })
	tween:Play()
	tween.Completed:Wait()

	task.wait(0.8)
	spinner.Visible = false

	giveLocalFruit(winner)
	banner.Text = winner.Name
	banner.TextColor3 = RARITY_COLORS[winner.Rarity]
	banner.Visible = true
	notify("Congratulations! You unboxed " .. winner.Name .. " Fruit", winner.Rarity)

	task.wait(2.2)
	banner.Visible = false
	busy = false
	main.Visible = true
	refreshButton()

	if state.predictorOn then
		task.spawn(scanRedFruit)
	end
end)

UserInputService.InputBegan:Connect(function(inp, gp)
	if not gp and inp.KeyCode == Enum.KeyCode.RightControl then
		ctrlPanel.Visible = not ctrlPanel.Visible
	end
end)

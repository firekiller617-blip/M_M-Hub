-- M_M-HUB UI + Aimbot + Expanded PvP + Macro + Themes (Self-Contained)
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VirtualInputManager = select(2, pcall(function()
	return game:GetService("VirtualInputManager")
end))

local lp = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local parentGui = nil
pcall(function()
	if type(gethui) == "function" then
		parentGui = gethui()
	end
end)
if not parentGui then
	pcall(function()
		parentGui = CoreGui
	end)
end
if not parentGui and lp then
	pcall(function()
		parentGui = lp:WaitForChild("PlayerGui", 5)
	end)
end

pcall(function()
	local target = parentGui or (lp and lp:FindFirstChild("PlayerGui"))
	if target then
		for _, old in ipairs(target:GetChildren()) do
			if old.Name:find("MMHub_") or old.Name:find("DarlingX") then
				pcall(function()
					old:Destroy()
				end)
			end
		end
	end
end)

local IsScriptRunning = true
local ActiveConnections = {}
local function trackConn(conn)
	if conn then
		table.insert(ActiveConnections, conn)
	end
	return conn
end

local function ConnectButton(button, callback)
	if not button then
		return
	end
	pcall(function()
		button.Active = true
		button.Selectable = true
	end)
	local lastActivation = 0
	local function activate()
		local now = os.clock()
		if now - lastActivation < 0.2 then
			return
		end
		lastActivation = now
		if callback then
			task.spawn(function()
				local ok, err = pcall(callback)
				if not ok then
					warn("[M_M-HUB] Button error: " .. tostring(err))
				end
			end)
		end
	end
	pcall(function()
		button.Activated:Connect(activate)
	end)
	pcall(function()
		button.MouseButton1Click:Connect(activate)
	end)
	pcall(function()
		button.TouchTap:Connect(activate)
	end)
end

-- ============================================================
-- THEMES & STATE
-- ============================================================
local THEMES = {
	Purple = Color3.fromRGB(138, 43, 226),
	Blue = Color3.fromRGB(59, 130, 246),
	Pink = Color3.fromRGB(236, 72, 153),
	Green = Color3.fromRGB(16, 185, 129),
	Orange = Color3.fromRGB(249, 115, 22),
	Red = Color3.fromRGB(239, 68, 68),
	Cyan = Color3.fromRGB(6, 182, 212),
	White = Color3.fromRGB(255, 255, 255),
}
local THEME_ORDER = { "Purple", "Blue", "Pink", "Green", "Orange", "Red", "Cyan", "White" }
local CurrentThemeName = "Purple"
local CurrentAccent = THEMES.Purple

local ThemeStrokes = {}
local ThemeTexts = {}
local ThemeFills = {}
local ActiveToggles = {}
local UI_TOGGLES = {}

local function SetActiveToggle(toggle, active)
	if not toggle then
		return
	end
	if active then
		ActiveToggles[toggle] = true
		toggle.BackgroundColor3 = CurrentAccent
	else
		ActiveToggles[toggle] = nil
		toggle.BackgroundColor3 = Color3.fromRGB(32, 28, 44)
	end
end

local function UpdateThemeColors()
	for i = #ThemeStrokes, 1, -1 do
		local s = ThemeStrokes[i]
		if s and s.Parent then
			s.Color = CurrentAccent
		else
			table.remove(ThemeStrokes, i)
		end
	end
	for i = #ThemeTexts, 1, -1 do
		local l = ThemeTexts[i]
		if l and l.Parent then
			l.TextColor3 = CurrentAccent
		else
			table.remove(ThemeTexts, i)
		end
	end
	for i = #ThemeFills, 1, -1 do
		local f = ThemeFills[i]
		if f and f.Parent then
			f.BackgroundColor3 = CurrentAccent
		else
			table.remove(ThemeFills, i)
		end
	end
	for t in pairs(ActiveToggles) do
		if t and t.Parent then
			t.BackgroundColor3 = CurrentAccent
		else
			ActiveToggles[t] = nil
		end
	end
end

local function RegisterThemeStroke(stroke)
	table.insert(ThemeStrokes, stroke)
	stroke.Color = CurrentAccent
end

local function RegisterThemeText(label)
	table.insert(ThemeTexts, label)
	label.TextColor3 = CurrentAccent
end

local function RegisterThemeFill(frame)
	table.insert(ThemeFills, frame)
	frame.BackgroundColor3 = CurrentAccent
end

local Config = {
	Aimbot = {
		Enabled = false,
		Players = true,
		NPCs = true,
		Priority = "Nearest", -- "Nearest" | "Low HP"
		Mode = "360", -- "360" | "FOV"
		Part = "HumanoidRootPart",
		Range = 1200,
		Predict = true,
		PredictFactor = 0.13,
		ShowFOV = false,
		FOVRadius = 150,
	},
	PvP = {
		Camlock = false,
		CamlockWidget = false,
		CamlockRange = 800,
		Smooth = 0.85,
		FastAttack = false,
		AttackRange = 85,
		AttackDelay = 0.08,
		GunAutoFire = false,
		GunWidget = false,
		GunRange = 450,
		AutoBuso = false,
		AutoKen = false,
		AutoV3 = false,
		AutoV4 = false,
		SoruCooldownReset = false,
		AntiStun = false,
		ComboIncludeV = false,
		AutoCombo = false,
		ComboDelay = 0.25,
	},
}

-- ============================================================
-- UI WINDOW & HELPERS (M_M-HUB LIQUID GLASS COMPACT)
-- ============================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MMHub_UI"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 10000
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = parentGui

local FloatingOpen = Instance.new("TextButton")
FloatingOpen.Name = "MMHub_FloatingOpen"
FloatingOpen.Size = UDim2.new(0, 46, 0, 46)
FloatingOpen.Position = UDim2.new(0, 14, 0.22, 0)
FloatingOpen.BackgroundColor3 = Color3.fromRGB(16, 13, 24)
FloatingOpen.Text = "MM"
FloatingOpen.Font = Enum.Font.GothamBlack
FloatingOpen.TextSize = 13
FloatingOpen.TextColor3 = Color3.fromRGB(255, 255, 255)
FloatingOpen.Visible = false
FloatingOpen.ZIndex = 100
FloatingOpen.Parent = ScreenGui
Instance.new("UICorner", FloatingOpen).CornerRadius = UDim.new(0, 10)
local floatStroke = Instance.new("UIStroke", FloatingOpen)
floatStroke.Thickness = 1.2
RegisterThemeStroke(floatStroke)

local Main = Instance.new("Frame")
Main.Name = "MMHub_MainWindow"
Main.Size = UDim2.new(0, 440, 0, 300)
Main.Position = UDim2.new(0.5, -220, 0.5, -150)
Main.BackgroundColor3 = Color3.fromRGB(12, 10, 18)
Main.BackgroundTransparency = 0.22
Main.BorderSizePixel = 0
Main.ClipsDescendants = true
Main.Active = true
Main.ZIndex = 10
Main.Parent = ScreenGui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 18)

local MainStroke = Instance.new("UIStroke", Main)
MainStroke.Thickness = 1.2
MainStroke.Transparency = 0.35
RegisterThemeStroke(MainStroke)

local Header = Instance.new("Frame", Main)
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 40)
Header.BackgroundColor3 = Color3.fromRGB(18, 15, 28)
Header.BackgroundTransparency = 0.35
Header.BorderSizePixel = 0
Header.ZIndex = 15

local Title = Instance.new("TextLabel", Header)
Title.Position = UDim2.new(0, 14, 0, 6)
Title.Size = UDim2.new(1, -90, 0, 16)
Title.BackgroundTransparency = 1
Title.Text = "M_M-HUB  •  PvP Edition"
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.ZIndex = 16

local SubTitle = Instance.new("TextLabel", Header)
SubTitle.Position = UDim2.new(0, 14, 0, 22)
SubTitle.Size = UDim2.new(1, -90, 0, 12)
SubTitle.BackgroundTransparency = 1
SubTitle.Text = "Liquid Glass UI"
SubTitle.Font = Enum.Font.GothamMedium
SubTitle.TextSize = 8.5
SubTitle.TextColor3 = Color3.fromRGB(190, 185, 215)
SubTitle.TextXAlignment = Enum.TextXAlignment.Left
SubTitle.ZIndex = 16

local function createHeaderBtn(symbol, offsetRight, color, callback)
	local btn = Instance.new("TextButton", Header)
	btn.Size = UDim2.new(0, 24, 0, 24)
	btn.Position = UDim2.new(1, offsetRight, 0.5, -12)
	btn.BackgroundColor3 = Color3.fromRGB(22, 18, 34)
	btn.BackgroundTransparency = 0.35
	btn.Text = symbol
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 12
	btn.TextColor3 = color
	btn.ZIndex = 16
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
	local str = Instance.new("UIStroke", btn)
	str.Color = color
	str.Thickness = 1
	ConnectButton(btn, callback)
	return btn
end

createHeaderBtn("-", -60, Color3.fromRGB(255, 255, 255), function()
	Main.Visible = false
	FloatingOpen.Visible = true
end)

createHeaderBtn("X", -30, Color3.fromRGB(255, 75, 75), function()
	IsScriptRunning = false
	Config.PvP.Camlock = false
	for _, c in ipairs(ActiveConnections) do
		pcall(function()
			c:Disconnect()
		end)
	end
	pcall(function()
		ScreenGui:Destroy()
	end)
end)

ConnectButton(FloatingOpen, function()
	FloatingOpen.Visible = false
	Main.Visible = true
end)

local dragging, dragStart, startPos
trackConn(Header.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = Main.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end
end))
trackConn(UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - dragStart
		Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
	end
end))

local BottomDock = Instance.new("ScrollingFrame", Main)
BottomDock.Name = "BottomDock"
BottomDock.Size = UDim2.new(0, 100, 1, -50)
BottomDock.Position = UDim2.new(0, 8, 0, 44)
BottomDock.BackgroundColor3 = Color3.fromRGB(14, 12, 22)
BottomDock.BackgroundTransparency = 0.55
BottomDock.BorderSizePixel = 0
BottomDock.ScrollBarThickness = 0
BottomDock.AutomaticCanvasSize = Enum.AutomaticSize.Y
BottomDock.CanvasSize = UDim2.new(0, 0, 0, 0)
BottomDock.ZIndex = 15
Instance.new("UICorner", BottomDock).CornerRadius = UDim.new(0, 12)
RegisterThemeStroke(Instance.new("UIStroke", BottomDock))

local dockLayout = Instance.new("UIListLayout", BottomDock)
dockLayout.Padding = UDim.new(0, 4)
local dockPad = Instance.new("UIPadding", BottomDock)
dockPad.PaddingTop = UDim.new(0, 6)
dockPad.PaddingLeft = UDim.new(0, 4)
dockPad.PaddingRight = UDim.new(0, 4)

local PageContainer = Instance.new("Frame", Main)
PageContainer.Name = "PageContainer"
PageContainer.Size = UDim2.new(1, -120, 1, -50)
PageContainer.Position = UDim2.new(0, 114, 0, 44)
PageContainer.BackgroundTransparency = 1
PageContainer.ZIndex = 10

local Pages = {}
local DockButtons = {}

local function SelectTab(tabId)
	for id, p in pairs(Pages) do
		p.Visible = (id == tabId)
	end
	for id, btn in pairs(DockButtons) do
		btn.BackgroundColor3 = (id == tabId) and CurrentAccent or Color3.fromRGB(22, 18, 34)
	end
end

local function CreateTab(tabId, labelText)
	local page = Instance.new("ScrollingFrame", PageContainer)
	page.Name = tabId .. "Page"
	page.Size = UDim2.new(1, 0, 1, 0)
	page.BackgroundTransparency = 1
	page.ScrollBarThickness = 4
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.Visible = false
	page.ZIndex = 11

	local layout = Instance.new("UIListLayout", page)
	layout.Padding = UDim.new(0, 6)
	local pad = Instance.new("UIPadding", page)
	pad.PaddingRight = UDim.new(0, 4)

	Pages[tabId] = page

	local btn = Instance.new("TextButton", BottomDock)
	btn.Size = UDim2.new(1, 0, 0, 28)
	btn.BackgroundColor3 = Color3.fromRGB(22, 18, 34)
	btn.Text = labelText
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 9.5
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.ZIndex = 16
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
	DockButtons[tabId] = btn

	ConnectButton(btn, function()
		SelectTab(tabId)
	end)

	return page
end

local function CreateCard(parentPage, cardTitle)
	local card = Instance.new("Frame", parentPage)
	card.Size = UDim2.new(1, 0, 0, 32)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundColor3 = Color3.fromRGB(16, 13, 24)
	card.BackgroundTransparency = 0.55
	card.ZIndex = 12
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
	local st = Instance.new("UIStroke", card)
	st.Thickness = 0.9
	st.Transparency = 0.55
	RegisterThemeStroke(st)

	local pad = Instance.new("UIPadding", card)
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)

	local list = Instance.new("UIListLayout", card)
	list.Padding = UDim.new(0, 5)

	if cardTitle then
		local hdr = Instance.new("TextLabel", card)
		hdr.Size = UDim2.new(1, 0, 0, 14)
		hdr.BackgroundTransparency = 1
		hdr.Text = cardTitle
		hdr.Font = Enum.Font.GothamBold
		hdr.TextSize = 9.5
		hdr.TextXAlignment = Enum.TextXAlignment.Left
		hdr.ZIndex = 13
		RegisterThemeText(hdr)
	end

	return card
end

local function AddToggle(parentCard, titleText, descText, defaultState, callback)
	local state = defaultState == true
	local row = Instance.new("TextButton", parentCard)
	row.Size = UDim2.new(1, 0, 0, descText and 36 or 28)
	row.BackgroundColor3 = Color3.fromRGB(20, 16, 30)
	row.BackgroundTransparency = 0.5
	row.Text = ""
	row.ZIndex = 13
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local tLbl = Instance.new("TextLabel", row)
	tLbl.Size = UDim2.new(1, -52, 0, 14)
	tLbl.Position = UDim2.new(0, 8, 0, descText and 4 or 7)
	tLbl.BackgroundTransparency = 1
	tLbl.Text = titleText
	tLbl.Font = Enum.Font.GothamBold
	tLbl.TextSize = 9.5
	tLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.ZIndex = 14

	if descText then
		local dLbl = Instance.new("TextLabel", row)
		dLbl.Size = UDim2.new(1, -52, 0, 12)
		dLbl.Position = UDim2.new(0, 8, 0, 19)
		dLbl.BackgroundTransparency = 1
		dLbl.Text = descText
		dLbl.Font = Enum.Font.Gotham
		dLbl.TextSize = 8
		dLbl.TextColor3 = Color3.fromRGB(160, 155, 185)
		dLbl.TextXAlignment = Enum.TextXAlignment.Left
		dLbl.ZIndex = 14
	end

	local switch = Instance.new("Frame", row)
	switch.Size = UDim2.new(0, 34, 0, 18)
	switch.Position = UDim2.new(1, -42, 0.5, -9)
	switch.BackgroundColor3 = state and CurrentAccent or Color3.fromRGB(32, 28, 44)
	switch.ZIndex = 14
	Instance.new("UICorner", switch).CornerRadius = UDim.new(1, 0)
	SetActiveToggle(switch, state)

	local knob = Instance.new("Frame", switch)
	knob.Size = UDim2.new(0, 12, 0, 12)
	knob.Position = state and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.ZIndex = 15
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	local function setState(nextState, runCb)
		state = nextState == true
		SetActiveToggle(switch, state)
		TweenService:Create(switch, TweenInfo.new(0.16), {
			BackgroundColor3 = state and CurrentAccent or Color3.fromRGB(32, 28, 44),
		}):Play()
		TweenService:Create(knob, TweenInfo.new(0.16), {
			Position = state and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6),
		}):Play()
		if runCb and callback then
			callback(state)
		end
	end

	UI_TOGGLES[titleText] = { set = setState, get = function() return state end }
	ConnectButton(row, function()
		setState(not state, true)
	end)
	return row
end

local function AddSlider(parentCard, titleText, minVal, maxVal, defaultVal, stepVal, callback)
	local currentVal = defaultVal or minVal
	stepVal = stepVal or 1

	local container = Instance.new("Frame", parentCard)
	container.Size = UDim2.new(1, 0, 0, 42)
	container.BackgroundColor3 = Color3.fromRGB(20, 16, 30)
	container.BackgroundTransparency = 0.5
	container.ZIndex = 13
	Instance.new("UICorner", container).CornerRadius = UDim.new(0, 8)

	local tLbl = Instance.new("TextLabel", container)
	tLbl.Size = UDim2.new(1, -60, 0, 15)
	tLbl.Position = UDim2.new(0, 8, 0, 4)
	tLbl.BackgroundTransparency = 1
	tLbl.Text = titleText
	tLbl.Font = Enum.Font.GothamBold
	tLbl.TextSize = 9.5
	tLbl.TextColor3 = Color3.fromRGB(240, 235, 255)
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.ZIndex = 14

	local vLbl = Instance.new("TextLabel", container)
	vLbl.Size = UDim2.new(0, 46, 0, 15)
	vLbl.Position = UDim2.new(1, -54, 0, 4)
	vLbl.BackgroundTransparency = 1
	vLbl.Text = tostring(currentVal)
	vLbl.Font = Enum.Font.GothamBold
	vLbl.TextSize = 9
	vLbl.TextXAlignment = Enum.TextXAlignment.Right
	vLbl.ZIndex = 14
	RegisterThemeText(vLbl)

	local trk = Instance.new("TextButton", container)
	trk.Size = UDim2.new(1, -16, 0, 8)
	trk.Position = UDim2.new(0, 8, 0, 25)
	trk.BackgroundColor3 = Color3.fromRGB(32, 28, 46)
	trk.Text = ""
	trk.ZIndex = 14
	Instance.new("UICorner", trk).CornerRadius = UDim.new(1, 0)

	local fill = Instance.new("Frame", trk)
	local frac = math.clamp((currentVal - minVal) / (maxVal - minVal), 0, 1)
	fill.Size = UDim2.new(frac, 0, 1, 0)
	fill.ZIndex = 14
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	RegisterThemeFill(fill)

	local sliding = false
	local function updateFromX(xPos)
		if trk.AbsoluteSize.X <= 0 then
			return
		end
		local f = math.clamp((xPos - trk.AbsolutePosition.X) / trk.AbsoluteSize.X, 0, 1)
		local raw = minVal + (maxVal - minVal) * f
		local stepped = math.floor((raw / stepVal) + 0.5) * stepVal
		currentVal = math.clamp(stepped, minVal, maxVal)
		fill.Size = UDim2.new((currentVal - minVal) / (maxVal - minVal), 0, 1, 0)
		vLbl.Text = tostring(currentVal)
		if callback then
			callback(currentVal)
		end
	end

	trackConn(trk.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			sliding = true
			updateFromX(inp.Position.X)
		end
	end))
	trackConn(UserInputService.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			sliding = false
		end
	end))
	trackConn(UserInputService.InputChanged:Connect(function(inp)
		if sliding and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
			updateFromX(inp.Position.X)
		end
	end))
end

local function AddChoice(parentCard, labelText, values, defaultIndex, callback)
	local idx = defaultIndex or 1
	local btn = Instance.new("TextButton", parentCard)
	btn.Size = UDim2.new(1, 0, 0, 28)
	btn.BackgroundColor3 = Color3.fromRGB(22, 18, 34)
	btn.BackgroundTransparency = 0.45
	btn.Text = labelText .. ": " .. tostring(values[idx])
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 9
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.ZIndex = 13
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
	local st = Instance.new("UIStroke", btn)
	st.Thickness = 0.8
	RegisterThemeStroke(st)

	ConnectButton(btn, function()
		idx = (idx % #values) + 1
		btn.Text = labelText .. ": " .. tostring(values[idx])
		if callback then
			callback(values[idx], idx)
		end
	end)
end

local function AddButton(parentCard, btnText, callback)
	local btn = Instance.new("TextButton", parentCard)
	btn.Size = UDim2.new(1, 0, 0, 28)
	btn.BackgroundColor3 = Color3.fromRGB(26, 22, 40)
	btn.BackgroundTransparency = 0.4
	btn.Text = btnText
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 9.5
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.ZIndex = 13
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
	local st = Instance.new("UIStroke", btn)
	st.Thickness = 0.9
	RegisterThemeStroke(st)

	ConnectButton(btn, callback)
	return btn
end

-- ============================================================
-- TARGETING & PVP HELPERS
-- ============================================================
local function getRoot(model)
	if not model then
		return nil
	end
	return model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChild("Head")
end

local function isAlive(model)
	if not model or not model:IsA("Model") then
		return false
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0 and getRoot(model) ~= nil
end

local function isValidEnemyPlayer(plr)
	if not plr or plr == lp then
		return false
	end
	if lp and lp.Team and plr.Team and lp.Team == plr.Team and lp.Team.Name == "Marines" then
		return false
	end
	return plr.Character and isAlive(plr.Character)
end

local function getCandidates()
	local list = {}
	if Config.Aimbot.Players then
		for _, plr in ipairs(Players:GetPlayers()) do
			if isValidEnemyPlayer(plr) then
				table.insert(list, plr.Character)
			end
		end
	end
	if Config.Aimbot.NPCs then
		local enemiesFolder = Workspace:FindFirstChild("Enemies")
		local source = enemiesFolder or Workspace
		for _, obj in ipairs(source:GetChildren()) do
			if obj:IsA("Model") and obj ~= (lp and lp.Character) and not Players:GetPlayerFromCharacter(obj) and isAlive(obj) then
				table.insert(list, obj)
			end
		end
	end
	return list
end

local function selectBestTarget()
	local cam = Workspace.CurrentCamera or camera
	if not cam then
		return nil, nil
	end
	local myRoot = getRoot(lp and lp.Character)
	local originPos = (myRoot and myRoot.Position) or cam.CFrame.Position
	local screenCenter = Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)

	local bestModel, bestScore = nil, math.huge
	for _, model in ipairs(getCandidates()) do
		local root = getRoot(model)
		local hum = model:FindFirstChildOfClass("Humanoid")
		if root and hum then
			local worldDist = (root.Position - originPos).Magnitude
			if worldDist <= Config.Aimbot.Range then
				local okScreen = true
				if Config.Aimbot.Mode == "FOV" then
					local sp, onScreen = cam:WorldToViewportPoint(root.Position)
					if not onScreen or sp.Z <= 0 or (Vector2.new(sp.X, sp.Y) - screenCenter).Magnitude > Config.Aimbot.FOVRadius then
						okScreen = false
					end
				end
				if okScreen then
					local score = (Config.Aimbot.Priority == "Low HP") and hum.Health or worldDist
					if score < bestScore then
						bestScore = score
						bestModel = model
					end
				end
			end
		end
	end

	if not bestModel then
		return nil, nil
	end
	local part = bestModel:FindFirstChild(Config.Aimbot.Part) or getRoot(bestModel)
	if not part then
		return nil, nil
	end
	local aimPos = part.Position
	if Config.Aimbot.Predict then
		aimPos = aimPos + ((part.AssemblyLinearVelocity or Vector3.zero) * Config.Aimbot.PredictFactor)
	end
	return bestModel, aimPos
end

local lockedPlayer = nil

local LockFloat = Instance.new("TextButton", ScreenGui)
LockFloat.Name = "MMHub_LockFloat"
LockFloat.Size = UDim2.new(0, 96, 0, 30)
LockFloat.Position = UDim2.new(1, -112, 0.45, 0)
LockFloat.BackgroundColor3 = Color3.fromRGB(22, 18, 34)
LockFloat.Text = "LOCK: OFF"
LockFloat.Font = Enum.Font.GothamBold
LockFloat.TextSize = 9.5
LockFloat.TextColor3 = Color3.fromRGB(255, 255, 255)
LockFloat.Active = true
LockFloat.Draggable = true
LockFloat.Visible = false
LockFloat.ZIndex = 120
Instance.new("UICorner", LockFloat).CornerRadius = UDim.new(0, 8)
RegisterThemeStroke(Instance.new("UIStroke", LockFloat))

local GunFloat = Instance.new("TextButton", ScreenGui)
GunFloat.Name = "MMHub_GunFloat"
GunFloat.Size = UDim2.new(0, 96, 0, 30)
GunFloat.Position = UDim2.new(1, -112, 0.52, 0)
GunFloat.BackgroundColor3 = Color3.fromRGB(28, 22, 44)
GunFloat.Text = "GUN M1: OFF"
GunFloat.Font = Enum.Font.GothamBold
GunFloat.TextSize = 9.5
GunFloat.TextColor3 = Color3.fromRGB(255, 255, 255)
GunFloat.Active = true
GunFloat.Draggable = true
GunFloat.Visible = false
GunFloat.ZIndex = 120
Instance.new("UICorner", GunFloat).CornerRadius = UDim.new(0, 8)
RegisterThemeStroke(Instance.new("UIStroke", GunFloat))

local function findNearestEnemyPlayer()
	local myRoot = getRoot(lp and lp.Character)
	if not myRoot then
		return nil
	end
	local closest, bestDist = nil, Config.PvP.CamlockRange
	for _, plr in ipairs(Players:GetPlayers()) do
		if isValidEnemyPlayer(plr) and plr.Character then
			local eRoot = getRoot(plr.Character)
			if eRoot then
				local d = (eRoot.Position - myRoot.Position).Magnitude
				if d <= bestDist then
					bestDist = d
					closest = plr
				end
			end
		end
	end
	return closest
end

local function setCamlock(state)
	if state then
		local t = findNearestEnemyPlayer()
		if t then
			Config.PvP.Camlock = true
			lockedPlayer = t
			LockFloat.Text = "LOCK: " .. (t.DisplayName or t.Name)
		else
			Config.PvP.Camlock = false
			lockedPlayer = nil
			LockFloat.Text = "LOCK: NO TARGET"
		end
	else
		Config.PvP.Camlock = false
		lockedPlayer = nil
		LockFloat.Text = "LOCK: OFF"
	end
	if UI_TOGGLES["Camlock"] then
		UI_TOGGLES["Camlock"].set(Config.PvP.Camlock, false)
	end
end

local function setGunAutoFire(state)
	Config.PvP.GunAutoFire = state == true
	GunFloat.Text = Config.PvP.GunAutoFire and "GUN M1: ON" or "GUN M1: OFF"
	if UI_TOGGLES["Gun Auto-Fire (Key G)"] then
		UI_TOGGLES["Gun Auto-Fire (Key G)"].set(Config.PvP.GunAutoFire, false)
	end
end

ConnectButton(LockFloat, function()
	setCamlock(not Config.PvP.Camlock)
end)
ConnectButton(GunFloat, function()
	setGunAutoFire(not Config.PvP.GunAutoFire)
end)

local function getEquippedTool()
	return lp and lp.Character and lp.Character:FindFirstChildOfClass("Tool")
end

local function sendSkillKey(keyCode)
	if not keyCode or not VirtualInputManager then
		return
	end
	pcall(function()
		VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
	end)
	task.delay(0.03, function()
		pcall(function()
			VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
		end)
	end)
end

local function collectNearbyTargets(maxDist)
	local char = lp and lp.Character
	local root = getRoot(char)
	if not root then
		return nil, {}
	end
	local hits, basePart, closest = {}, nil, maxDist
	for _, plr in ipairs(Players:GetPlayers()) do
		if isValidEnemyPlayer(plr) and plr.Character then
			local head = plr.Character:FindFirstChild("Head") or getRoot(plr.Character)
			if head then
				local d = (head.Position - root.Position).Magnitude
				if d <= closest then
					closest = d
					basePart = head
					table.insert(hits, { plr.Character, head })
				end
			end
		end
	end
	local enemiesFolder = Workspace:FindFirstChild("Enemies")
	for _, mob in ipairs(enemiesFolder and enemiesFolder:GetChildren() or {}) do
		if mob:IsA("Model") and mob ~= char and isAlive(mob) then
			local head = mob:FindFirstChild("Head") or getRoot(mob)
			if head and (head.Position - root.Position).Magnitude <= maxDist then
				basePart = basePart or head
				table.insert(hits, { mob, head })
			end
		end
	end
	return basePart, hits
end

local function findNearestGunTargetPart()
	local char = lp and lp.Character
	local root = getRoot(char)
	if not root then
		return nil
	end
	local bestPart, bestDist = nil, Config.PvP.GunRange
	for _, plr in ipairs(Players:GetPlayers()) do
		if isValidEnemyPlayer(plr) and plr.Character then
			local eRoot = getRoot(plr.Character)
			if eRoot then
				local d = (eRoot.Position - root.Position).Magnitude
				if d <= bestDist then
					bestDist = d
					bestPart = eRoot
				end
			end
		end
	end
	local enemiesFolder = Workspace:FindFirstChild("Enemies")
	for _, mob in ipairs(enemiesFolder and enemiesFolder:GetChildren() or {}) do
		if mob:IsA("Model") and mob ~= char and isAlive(mob) then
			local mRoot = getRoot(mob)
			if mRoot then
				local d = (mRoot.Position - root.Position).Magnitude
				if d <= bestDist then
					bestDist = d
					bestPart = mRoot
				end
			end
		end
	end
	return bestPart
end

local function performFastAttack()
	local tool = getEquippedTool()
	if not tool then
		return
	end
	local net = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
	local regAttack = net and (net:FindFirstChild("RE/RegisterAttack") or net:FindFirstChild("RegisterAttack"))
	local regHit = net and (net:FindFirstChild("RE/RegisterHit") or net:FindFirstChild("RegisterHit"))
	if tool.ToolTip ~= "Gun" then
		local basePart, hits = collectNearbyTargets(Config.PvP.AttackRange)
		if basePart and #hits > 0 then
			if regAttack then
				pcall(function()
					regAttack:FireServer(0)
				end)
			end
			if regHit then
				pcall(function()
					regHit:FireServer(basePart, hits)
				end)
			end
		end
	end
	pcall(function()
		tool:Activate()
	end)
end

local function performGunAutoFire()
	local tool = getEquippedTool()
	if not tool or tool.ToolTip ~= "Gun" then
		return
	end
	local targetPart = findNearestGunTargetPart()
	if not targetPart then
		return
	end
	local net = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
	local shootEvent = net and net:FindFirstChild("RE/ShootGunEvent")
	pcall(function()
		tool:SetAttribute("LocalOverheat", 0)
	end)
	if shootEvent then
		pcall(function()
			shootEvent:FireServer(targetPart.Position, { targetPart })
		end)
	else
		pcall(function()
			tool:Activate()
		end)
	end
end

local function runAutoBuffs()
	local char = lp and lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not hum or hum.Health <= 0 then
		return
	end
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local commF = remotes and (remotes:FindFirstChild("CommF_") or remotes:FindFirstChild("CommF"))
	local commE = remotes and remotes:FindFirstChild("CommE")

	if Config.PvP.AutoBuso and commF and not char:FindFirstChild("HasBuso") then
		pcall(function()
			commF:InvokeServer("Buso")
		end)
	end
	if Config.PvP.AutoKen and commE then
		pcall(function()
			commE:FireServer("Ken", true)
		end)
	end
	if Config.PvP.AutoV3 and commE then
		pcall(function()
			commE:FireServer("ActivateAbility")
		end)
	end
	if Config.PvP.AutoV4 then
		local awk = (lp and lp:FindFirstChild("Backpack") and lp.Backpack:FindFirstChild("Awakening")) or char:FindFirstChild("Awakening")
		if awk and awk:FindFirstChild("RemoteFunction") then
			pcall(function()
				awk.RemoteFunction:InvokeServer(true)
			end)
		elseif commE then
			pcall(function()
				commE:FireServer("Awaken", true)
			end)
		end
	end
	if Config.PvP.SoruCooldownReset then
		pcall(function()
			char:SetAttribute("FlashstepCooldown", 1)
		end)
	end
end

-- ============================================================
-- TABS & CONTROLS
-- ============================================================
local homePage = CreateTab("Home", "Home")
local aimPage = CreateTab("Aimbot", "Aimbot")
local pvpPage = CreateTab("PvP", "PvP")
local macroPage = CreateTab("Macro", "Macro")
local themePage = CreateTab("Themes", "Themes")

-- Home
local homeCard = CreateCard(homePage, "Status & Quick Toggles")
local statusLbl = Instance.new("TextLabel", homeCard)
statusLbl.Size = UDim2.new(1, 0, 0, 22)
statusLbl.BackgroundTransparency = 1
statusLbl.Text = "Aimbot: OFF"
statusLbl.Font = Enum.Font.GothamBold
statusLbl.TextSize = 10
statusLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
statusLbl.TextXAlignment = Enum.TextXAlignment.Left
statusLbl.ZIndex = 13

AddToggle(homeCard, "Fast Attack", "Rapid melee & weapon hits", false, function(v)
	Config.PvP.FastAttack = v
end)
AddToggle(homeCard, "Camlock", "Lock camera onto enemy", false, function(v)
	setCamlock(v)
end)

-- Aimbot
local aimCard = CreateCard(aimPage, "Targeting & FOV")
AddToggle(aimCard, "Enable Aimbot", nil, false, function(v)
	Config.Aimbot.Enabled = v
end)
AddToggle(aimCard, "Target Players", nil, true, function(v)
	Config.Aimbot.Players = v
end)
AddToggle(aimCard, "Target NPCs", nil, true, function(v)
	Config.Aimbot.NPCs = v
end)
AddChoice(aimCard, "Priority", { "Nearest", "Low HP" }, 1, function(v)
	Config.Aimbot.Priority = v
end)
AddChoice(aimCard, "Aim Mode", { "360", "FOV" }, 1, function(v)
	Config.Aimbot.Mode = v
end)
AddToggle(aimCard, "Velocity Prediction", nil, true, function(v)
	Config.Aimbot.Predict = v
end)
AddSlider(aimCard, "Max Range", 100, 3000, Config.Aimbot.Range, 50, function(v)
	Config.Aimbot.Range = v
end)
AddToggle(aimCard, "Show FOV Circle", nil, false, function(v)
	Config.Aimbot.ShowFOV = v
end)
AddSlider(aimCard, "FOV Radius", 30, 400, Config.Aimbot.FOVRadius, 5, function(v)
	Config.Aimbot.FOVRadius = v
end)

-- PvP (Expanded)
local pvpLockCard = CreateCard(pvpPage, "Camlock & Gun")
AddToggle(pvpLockCard, "Camlock", "Toggle with Key C", false, function(v)
	setCamlock(v)
end)
AddToggle(pvpLockCard, "Camlock Floating Widget", nil, false, function(v)
	Config.PvP.CamlockWidget = v
	LockFloat.Visible = v
end)
AddSlider(pvpLockCard, "Camlock Range", 100, 1500, Config.PvP.CamlockRange, 25, function(v)
	Config.PvP.CamlockRange = v
end)
AddSlider(pvpLockCard, "Camlock Smooth %", 5, 100, math.floor(Config.PvP.Smooth * 100 + 0.5), 5, function(v)
	Config.PvP.Smooth = v / 100
end)
AddToggle(pvpLockCard, "Gun Auto-Fire (Key G)", "Fires equipped gun at nearest target", false, function(v)
	setGunAutoFire(v)
end)
AddToggle(pvpLockCard, "Gun Floating Widget", nil, false, function(v)
	Config.PvP.GunWidget = v
	GunFloat.Visible = v
end)
AddSlider(pvpLockCard, "Gun Target Range", 50, 1000, Config.PvP.GunRange, 25, function(v)
	Config.PvP.GunRange = v
end)

local pvpCombatCard = CreateCard(pvpPage, "Combat, Buffs & Tech")
AddToggle(pvpCombatCard, "Fast Attack", nil, false, function(v)
	Config.PvP.FastAttack = v
end)
AddSlider(pvpCombatCard, "Fast Attack Range", 20, 200, Config.PvP.AttackRange, 5, function(v)
	Config.PvP.AttackRange = v
end)
AddSlider(pvpCombatCard, "Attack Delay (ms)", 50, 400, math.floor(Config.PvP.AttackDelay * 1000 + 0.5), 10, function(v)
	Config.PvP.AttackDelay = v / 1000
end)
AddToggle(pvpCombatCard, "Auto Buso Haki", nil, false, function(v)
	Config.PvP.AutoBuso = v
end)
AddToggle(pvpCombatCard, "Auto Ken (Observation)", nil, false, function(v)
	Config.PvP.AutoKen = v
end)
AddToggle(pvpCombatCard, "Auto Race V3", nil, false, function(v)
	Config.PvP.AutoV3 = v
end)
AddToggle(pvpCombatCard, "Auto Race V4", nil, false, function(v)
	Config.PvP.AutoV4 = v
end)
AddToggle(pvpCombatCard, "Flashstep Cooldown Reset", nil, false, function(v)
	Config.PvP.SoruCooldownReset = v
end)
AddToggle(pvpCombatCard, "Anti-Stun", nil, false, function(v)
	Config.PvP.AntiStun = v
end)

-- Macro
local macroCard = CreateCard(macroPage, "Skill Combo Sequence")
AddToggle(macroCard, "Include V Skill in Combo", "Cycles Z-X-C-V instead of Z-X-C", false, function(v)
	Config.PvP.ComboIncludeV = v
end)
AddSlider(macroCard, "Step Delay (ms)", 120, 800, math.floor(Config.PvP.ComboDelay * 1000 + 0.5), 20, function(v)
	Config.PvP.ComboDelay = v / 1000
end)
AddToggle(macroCard, "Auto Skill Combo Loop", nil, false, function(v)
	Config.PvP.AutoCombo = v
end)
AddButton(macroCard, "Run Skill Combo Once", function()
	local seq = Config.PvP.ComboIncludeV and { Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V }
		or { Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C }
	for _, kc in ipairs(seq) do
		if not IsScriptRunning then
			break
		end
		sendSkillKey(kc)
		task.wait(math.max(Config.PvP.ComboDelay, 0.12))
	end
end)

-- Themes
local themeCard = CreateCard(themePage, "Accent Color")
for _, name in ipairs(THEME_ORDER) do
	local col = THEMES[name]
	local b = AddButton(themeCard, name .. " Theme", function()
		CurrentThemeName = name
		CurrentAccent = col
		UpdateThemeColors()
	end)
	b.BackgroundColor3 = col
	if name == "White" then
		b.TextColor3 = Color3.fromRGB(0, 0, 0)
	end
end

-- ============================================================
-- FOV OVERLAY, INPUTS & LOOPS
-- ============================================================
local FovFrame = Instance.new("Frame", ScreenGui)
FovFrame.Name = "MMHub_FOVRing"
FovFrame.AnchorPoint = Vector2.new(0.5, 0.5)
FovFrame.BackgroundTransparency = 1
FovFrame.Visible = false
Instance.new("UICorner", FovFrame).CornerRadius = UDim.new(1, 0)
local fovStroke = Instance.new("UIStroke", FovFrame)
fovStroke.Thickness = 1.6
RegisterThemeStroke(fovStroke)

trackConn(UserInputService.InputBegan:Connect(function(inp, gp)
	if gp or not IsScriptRunning then
		return
	end
	if inp.KeyCode == Enum.KeyCode.C then
		setCamlock(not Config.PvP.Camlock)
	elseif inp.KeyCode == Enum.KeyCode.G then
		setGunAutoFire(not Config.PvP.GunAutoFire)
	end
end))

task.spawn(function()
	while IsScriptRunning do
		if Config.PvP.FastAttack then
			performFastAttack()
			task.wait(math.max(Config.PvP.AttackDelay, 0.05))
		else
			task.wait(0.2)
		end
	end
end)

task.spawn(function()
	while IsScriptRunning do
		if Config.PvP.GunAutoFire then
			performGunAutoFire()
			task.wait(0.06)
		else
			task.wait(0.2)
		end
	end
end)

task.spawn(function()
	while IsScriptRunning do
		if Config.PvP.AutoBuso or Config.PvP.AutoKen or Config.PvP.AutoV3 or Config.PvP.AutoV4 or Config.PvP.SoruCooldownReset then
			runAutoBuffs()
			task.wait(1.0)
		else
			task.wait(0.35)
		end
	end
end)

task.spawn(function()
	local idx = 1
	while IsScriptRunning do
		if Config.PvP.AutoCombo and getEquippedTool() then
			local seq = Config.PvP.ComboIncludeV and { Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V }
				or { Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C }
			idx = ((idx - 1) % #seq) + 1
			sendSkillKey(seq[idx])
			idx += 1
			task.wait(math.max(Config.PvP.ComboDelay, 0.15))
		else
			task.wait(0.25)
		end
	end
end)

trackConn(RunService.RenderStepped:Connect(function()
	if not IsScriptRunning then
		return
	end
	local cam = Workspace.CurrentCamera or camera
	if not cam then
		return
	end

	if Config.Aimbot.ShowFOV and Config.Aimbot.Mode == "FOV" then
		FovFrame.Visible = true
		local diam = Config.Aimbot.FOVRadius * 2
		FovFrame.Size = UDim2.new(0, diam, 0, diam)
		FovFrame.Position = UDim2.new(0, cam.ViewportSize.X * 0.5, 0, cam.ViewportSize.Y * 0.5)
	else
		FovFrame.Visible = false
	end

	if Config.Aimbot.Enabled then
		local tModel, tPos = selectBestTarget()
		if tModel and tPos then
			statusLbl.Text = string.format("Target: %s (%.0f, %.0f, %.0f)", tModel.Name, tPos.X, tPos.Y, tPos.Z)
		else
			statusLbl.Text = "Target: None in range"
		end
	else
		statusLbl.Text = "Aimbot: OFF"
	end

	if Config.PvP.Camlock then
		local myRoot = getRoot(lp and lp.Character)
		local eRoot = lockedPlayer and lockedPlayer.Character and isAlive(lockedPlayer.Character) and getRoot(lockedPlayer.Character)
		if not myRoot or not eRoot or (eRoot.Position - myRoot.Position).Magnitude > Config.PvP.CamlockRange then
			setCamlock(false)
		else
			local goal = CFrame.lookAt(cam.CFrame.Position, eRoot.Position + Vector3.new(0, 1.5, 0))
			cam.CFrame = cam.CFrame:Lerp(goal, math.clamp(Config.PvP.Smooth, 0.05, 1))
		end
	end

	if Config.PvP.AntiStun and lp and lp.Character then
		local hum = lp.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			if hum.PlatformStand then
				hum.PlatformStand = false
			end
			if hum.Sit then
				hum.Sit = false
			end
			hum.AutoRotate = true
		end
	end
end))

SelectTab("Home")
UpdateThemeColors()

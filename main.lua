-- INFINITY SCRIPTS - UI Foundation (Luau / Roblox Client)
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Clean up any existing instance on re-execution
local existingGui = playerGui:FindFirstChild("InfinityScripts_UI")
if existingGui then
	existingGui:Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "InfinityScripts_UI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = playerGui

-- Default Theme Palette
local Theme = {
	Background = Color3.fromRGB(16, 18, 26),
	Header = Color3.fromRGB(22, 25, 36),
	Sidebar = Color3.fromRGB(19, 22, 31),
	Card = Color3.fromRGB(28, 32, 46),
	Stroke = Color3.fromRGB(48, 56, 78),
	Accent = Color3.fromRGB(56, 189, 248),
	Text = Color3.fromRGB(240, 244, 250),
	MutedText = Color3.fromRGB(148, 160, 184),
}

-- Main Window
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.fromOffset(560, 360)
MainFrame.Position = UDim2.new(0.5, -280, 0.5, -180)
MainFrame.BackgroundColor3 = Theme.Background
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 10)
MainCorner.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Theme.Stroke
MainStroke.Thickness = 1
MainStroke.Parent = MainFrame

-- Top Header Bar
local Header = Instance.new("Frame")
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 42)
Header.BackgroundColor3 = Theme.Header
Header.BorderSizePixel = 0
Header.Parent = MainFrame

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Name = "TitleLabel"
TitleLabel.Size = UDim2.new(1, -110, 1, 0)
TitleLabel.Position = UDim2.fromOffset(14, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = 'INFINITY SCRIPTS  <font color="#38BDF8">v3.3</font>'
TitleLabel.RichText = true
TitleLabel.TextColor3 = Theme.Text
TitleLabel.TextSize = 16
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Parent = Header

-- Minimize & Close Controls
local CloseBtn = Instance.new("TextButton")
CloseBtn.Name = "CloseBtn"
CloseBtn.Size = UDim2.fromOffset(28, 28)
CloseBtn.Position = UDim2.new(1, -36, 0.5, -14)
CloseBtn.BackgroundColor3 = Theme.Card
CloseBtn.Text = "×"
CloseBtn.TextColor3 = Theme.Text
CloseBtn.TextSize = 18
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.AutoButtonColor = false
CloseBtn.Parent = Header

local CloseCorner = Instance.new("UICorner")
CloseCorner.CornerRadius = UDim.new(0, 6)
CloseCorner.Parent = CloseBtn

CloseBtn.MouseButton1Click:Connect(function()
	ScreenGui.Enabled = not ScreenGui.Enabled
end)

local MinimizeBtn = Instance.new("TextButton")
MinimizeBtn.Name = "MinimizeBtn"
MinimizeBtn.Size = UDim2.fromOffset(28, 28)
MinimizeBtn.Position = UDim2.new(1, -70, 0.5, -14)
MinimizeBtn.BackgroundColor3 = Theme.Card
MinimizeBtn.Text = "–"
MinimizeBtn.TextColor3 = Theme.Text
MinimizeBtn.TextSize = 18
MinimizeBtn.Font = Enum.Font.GothamBold
MinimizeBtn.AutoButtonColor = false
MinimizeBtn.Parent = Header

local MinimizeCorner = Instance.new("UICorner")
MinimizeCorner.CornerRadius = UDim.new(0, 6)
MinimizeCorner.Parent = MinimizeBtn

local minimized = false
MinimizeBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	local targetSize = minimized and UDim2.fromOffset(560, 42) or UDim2.fromOffset(560, 360)
	TweenService:Create(MainFrame, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = targetSize,
	}):Play()
end)

-- Dragging Support (Mouse & Touch)
do
	local dragging = false
	local dragStart: Vector2?
	local startPos: UDim2?

	Header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = MainFrame.Position

			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and dragStart and startPos then
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				local delta = input.Position - dragStart
				MainFrame.Position = UDim2.new(
					startPos.X.Scale,
					startPos.X.Offset + delta.X,
					startPos.Y.Scale,
					startPos.Y.Offset + delta.Y
				)
			end
		end
	end)
end

-- Left Tab Sidebar
local Sidebar = Instance.new("Frame")
Sidebar.Name = "Sidebar"
Sidebar.Size = UDim2.new(0, 140, 1, -42)
Sidebar.Position = UDim2.fromOffset(0, 42)
Sidebar.BackgroundColor3 = Theme.Sidebar
Sidebar.BorderSizePixel = 0
Sidebar.Parent = MainFrame

local SidebarList = Instance.new("UIListLayout")
SidebarList.Padding = UDim.new(0, 6)
SidebarList.SortOrder = Enum.SortOrder.LayoutOrder
SidebarList.Parent = Sidebar

local SidebarPadding = Instance.new("UIPadding")
SidebarPadding.PaddingTop = UDim.new(0, 10)
SidebarPadding.PaddingLeft = UDim.new(0, 8)
SidebarPadding.PaddingRight = UDim.new(0, 8)
SidebarPadding.Parent = Sidebar

-- Right Content Container
local ContentArea = Instance.new("Frame")
ContentArea.Name = "ContentArea"
ContentArea.Size = UDim2.new(1, -140, 1, -42)
ContentArea.Position = UDim2.fromOffset(140, 42)
ContentArea.BackgroundTransparency = 1
ContentArea.Parent = MainFrame

-- Control Builders
local function createToggle(parent: Instance, labelText: string, defaultState: boolean, callback: ((boolean) -> ())?)
	local state = defaultState

	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 38)
	row.BackgroundColor3 = Theme.Card
	row.BorderSizePixel = 0
	row.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = row

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -64, 1, 0)
	label.Position = UDim2.fromOffset(12, 0)
	label.BackgroundTransparency = 1
	label.Text = labelText
	label.TextColor3 = Theme.Text
	label.TextSize = 13
	label.Font = Enum.Font.GothamMedium
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local switch = Instance.new("TextButton")
	switch.Size = UDim2.fromOffset(42, 22)
	switch.Position = UDim2.new(1, -52, 0.5, -11)
	switch.BackgroundColor3 = state and Theme.Accent or Color3.fromRGB(52, 60, 82)
	switch.Text = ""
	switch.AutoButtonColor = false
	switch.Parent = row

	local switchCorner = Instance.new("UICorner")
	switchCorner.CornerRadius = UDim.new(1, 0)
	switchCorner.Parent = switch

	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(16, 16)
	knob.Position = state and UDim2.new(1, -19, 0.5, -8) or UDim2.fromOffset(3, 3)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	knob.BorderSizePixel = 0
	knob.Parent = switch

	local knobCorner = Instance.new("UICorner")
	knobCorner.CornerRadius = UDim.new(1, 0)
	knobCorner.Parent = knob

	switch.MouseButton1Click:Connect(function()
		state = not state
		TweenService:Create(switch, TweenInfo.new(0.14), {
			BackgroundColor3 = state and Theme.Accent or Color3.fromRGB(52, 60, 82),
		}):Play()
		TweenService:Create(knob, TweenInfo.new(0.14), {
			Position = state and UDim2.new(1, -19, 0.5, -8) or UDim2.fromOffset(3, 3),
		}):Play()
		if callback then
			callback(state)
		end
	end)

	return row
end

local function createButton(parent: Instance, labelText: string, actionText: string, callback: (() -> ())?)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 38)
	row.BackgroundColor3 = Theme.Card
	row.BorderSizePixel = 0
	row.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = row

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -110, 1, 0)
	label.Position = UDim2.fromOffset(12, 0)
	label.BackgroundTransparency = 1
	label.Text = labelText
	label.TextColor3 = Theme.Text
	label.TextSize = 13
	label.Font = Enum.Font.GothamMedium
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(88, 26)
	btn.Position = UDim2.new(1, -98, 0.5, -13)
	btn.BackgroundColor3 = Theme.Accent
	btn.Text = actionText
	btn.TextColor3 = Color3.fromRGB(15, 23, 42)
	btn.TextSize = 12
	btn.Font = Enum.Font.GothamBold
	btn.AutoButtonColor = true
	btn.Parent = row

	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 6)
	btnCorner.Parent = btn

	btn.MouseButton1Click:Connect(function()
		if callback then
			callback()
		end
	end)

	return row
end

-- Tab Management
local tabs: { [string]: { button: TextButton, page: ScrollingFrame } } = {}
local activeTabName: string? = nil

local function createTab(name: string, order: number): ScrollingFrame
	local tabBtn = Instance.new("TextButton")
	tabBtn.Name = name .. "TabBtn"
	tabBtn.Size = UDim2.new(1, 0, 0, 34)
	tabBtn.LayoutOrder = order
	tabBtn.BackgroundColor3 = Theme.Card
	tabBtn.BackgroundTransparency = 1
	tabBtn.Text = name
	tabBtn.TextColor3 = Theme.MutedText
	tabBtn.TextSize = 13
	tabBtn.Font = Enum.Font.GothamBold
	tabBtn.AutoButtonColor = false
	tabBtn.Parent = Sidebar

	local tabCorner = Instance.new("UICorner")
	tabCorner.CornerRadius = UDim.new(0, 7)
	tabCorner.Parent = tabBtn

	local page = Instance.new("ScrollingFrame")
	page.Name = name .. "Page"
	page.Size = UDim2.new(1, -20, 1, -20)
	page.Position = UDim2.fromOffset(10, 10)
	page.BackgroundTransparency = 1
	page.ScrollBarThickness = 4
	page.ScrollBarImageColor3 = Theme.Accent
	page.CanvasSize = UDim2.fromOffset(0, 0)
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.Visible = false
	page.Parent = ContentArea

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = page

	tabs[name] = { button = tabBtn, page = page }

	tabBtn.MouseButton1Click:Connect(function()
		if activeTabName == name then
			return
		end
		activeTabName = name

		for tabName, entry in pairs(tabs) do
			local selected = (tabName == name)
			entry.page.Visible = selected
			entry.button.BackgroundTransparency = selected and 0 or 1
			entry.button.TextColor3 = selected and Theme.Text or Theme.MutedText
		end
	end)

	if not activeTabName then
		activeTabName = name
		page.Visible = true
		tabBtn.BackgroundTransparency = 0
		tabBtn.TextColor3 = Theme.Text
	end

	return page
end

-- Build Core Tabs
local pvpPage = createTab("PvP", 1)
local soruPage = createTab("Soru", 2)
local espPage = createTab("Esp", 3)
local miscPage = createTab("Misc", 4)
local themesPage = createTab("Themes", 5)

-- Placeholder Controls Ready for Hookup
createToggle(pvpPage, "Combat Assist", false)
createToggle(pvpPage, "Auto Dash / Strafe", false)

createToggle(soruPage, "Soru Step Assist", false)
createButton(soruPage, "Quick Soru Burst", "Trigger")

createToggle(espPage, "Player ESP", false)
createToggle(espPage, "Target Highlights", false)

createToggle(miscPage, "Anti-AFK", true)
createButton(miscPage, "Toggle UI Keybind (RightShift)", "Bound")

createButton(themesPage, "Infinity Sky Accent", "Apply", function()
	Theme.Accent = Color3.fromRGB(56, 189, 248)
	TitleLabel.Text = 'INFINITY SCRIPTS  <font color="#38BDF8">v3.3</font>'
end)
createButton(themesPage, "Hyper Violet Accent", "Apply", function()
	Theme.Accent = Color3.fromRGB(139, 92, 246)
	TitleLabel.Text = 'INFINITY SCRIPTS  <font color="#8B5CF6">v3.3</font>'
end)

-- Optional Quick Toggle Keybind
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.RightShift then
		ScreenGui.Enabled = not ScreenGui.Enabled
	end
end)

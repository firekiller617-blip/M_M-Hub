--!strict
-- M_M HUB — Modern Blox Fruits PvP UI (Fresh Build)
-- Includes: Dark Glass/Acrylic Window, Draggable/Collapsible, Live Wallpapers (Procedural + Frame Sequence),
-- Custom Controls (Toggle, Slider, Keybind, Dropdown, Button), and Standard PvP Tabs.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

-- ============================================================================
-- SAFE GUI PARENTING
-- ============================================================================
local function getSafeGuiParent(): Instance
	local okProtect, protected = pcall(function()
		if typeof(gethui) == "function" then
			return gethui()
		end
		return nil
	end)
	if okProtect and typeof(protected) == "Instance" then
		return protected
	end

	local okCore = pcall(function()
		return CoreGui:GetChildren()
	end)
	if okCore then
		return CoreGui
	end

	local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
	return playerGui or CoreGui
end

-- ============================================================================
-- THEME & STATE DEFINITIONS
-- ============================================================================
export type ThemeData = {
	Name: string,
	Accent: Color3,
	AccentSoft: Color3,
	BgPrimary: Color3,
	BgSecondary: Color3,
	BgGlass: Color3,
	TextPrimary: Color3,
	TextSecondary: Color3,
	Stroke: Color3,
}

local THEMES: { [string]: ThemeData } = {
	ObsidianCyan = {
		Name = "Obsidian Cyan",
		Accent = Color3.fromRGB(0, 215, 255),
		AccentSoft = Color3.fromRGB(0, 120, 165),
		BgPrimary = Color3.fromRGB(12, 14, 20),
		BgSecondary = Color3.fromRGB(20, 24, 34),
		BgGlass = Color3.fromRGB(26, 31, 44),
		TextPrimary = Color3.fromRGB(242, 246, 255),
		TextSecondary = Color3.fromRGB(150, 162, 188),
		Stroke = Color3.fromRGB(58, 70, 96),
	},
	CrimsonVoid = {
		Name = "Crimson Void",
		Accent = Color3.fromRGB(255, 58, 95),
		AccentSoft = Color3.fromRGB(155, 30, 55),
		BgPrimary = Color3.fromRGB(15, 11, 15),
		BgSecondary = Color3.fromRGB(25, 18, 25),
		BgGlass = Color3.fromRGB(34, 24, 34),
		TextPrimary = Color3.fromRGB(252, 240, 244),
		TextSecondary = Color3.fromRGB(178, 148, 158),
		Stroke = Color3.fromRGB(82, 48, 60),
	},
	EmeraldFlux = {
		Name = "Emerald Flux",
		Accent = Color3.fromRGB(24, 235, 148),
		AccentSoft = Color3.fromRGB(14, 130, 84),
		BgPrimary = Color3.fromRGB(11, 16, 15),
		BgSecondary = Color3.fromRGB(18, 27, 25),
		BgGlass = Color3.fromRGB(24, 36, 33),
		TextPrimary = Color3.fromRGB(238, 252, 246),
		TextSecondary = Color3.fromRGB(144, 178, 164),
		Stroke = Color3.fromRGB(46, 78, 66),
	},
	AmethystNova = {
		Name = "Amethyst Nova",
		Accent = Color3.fromRGB(175, 105, 255),
		AccentSoft = Color3.fromRGB(98, 52, 165),
		BgPrimary = Color3.fromRGB(14, 12, 20),
		BgSecondary = Color3.fromRGB(23, 19, 34),
		BgGlass = Color3.fromRGB(31, 26, 46),
		TextPrimary = Color3.fromRGB(247, 242, 255),
		TextSecondary = Color3.fromRGB(162, 150, 188),
		Stroke = Color3.fromRGB(68, 54, 96),
	},
}

local State = {
	HubName = "M_M HUB",
	ThemeName = "ObsidianCyan",
	WallpaperMode = "Neon Grid", -- "Neon Grid" | "Starfield Drift" | "Pulse Waves" | "Ember Particles" | "Sprite Sequence"
	WallpaperSpeed = 1.0,
	WallpaperOpacity = 0.35,
	ChromaAccent = false,
	MenuToggleKey = Enum.KeyCode.RightShift,
	SpriteFrames = {
		-- Add your own rbxassetid:// strings here for flipbook live wallpaper mode:
		-- "rbxassetid://0",
	} :: { string },
	SpriteFps = 12,
}

local function getActiveTheme(): ThemeData
	return THEMES[State.ThemeName] or THEMES.ObsidianCyan
end

-- ============================================================================
-- HELPER CONSTRUCTORS
-- ============================================================================
local function newCorner(radius: number, parent: Instance): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

local function newStroke(color: Color3, thickness: number, transparency: number, parent: Instance): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Transparency = transparency
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function newPadding(top: number, bottom: number, left: number, right: number, parent: Instance): UIPadding
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, top)
	p.PaddingBottom = UDim.new(0, bottom)
	p.PaddingLeft = UDim.new(0, left)
	p.PaddingRight = UDim.new(0, right)
	p.Parent = parent
	return p
end

local function tween(obj: Instance, info: TweenInfo, props: { [string]: any })
	local ok, tw = pcall(function()
		return TweenService:Create(obj, info, props)
	end)
	if ok and tw then
		tw:Play()
	end
end

-- ============================================================================
-- ROOT SCREEN GUI & FLOATING RE-OPEN PILL
-- ============================================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "M_M_HUB_UI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = getSafeGuiParent()

local ReopenPill = Instance.new("TextButton")
ReopenPill.Name = "ReopenPill"
ReopenPill.Size = UDim2.fromOffset(132, 34)
ReopenPill.Position = UDim2.new(0.5, -66, 0, 14)
ReopenPill.BackgroundColor3 = getActiveTheme().BgGlass
ReopenPill.BackgroundTransparency = 0.15
ReopenPill.Text = "OPEN " .. State.HubName
ReopenPill.TextColor3 = getActiveTheme().TextPrimary
ReopenPill.Font = Enum.Font.GothamBold
ReopenPill.TextSize = 12
ReopenPill.Visible = false
ReopenPill.ZIndex = 50
ReopenPill.Parent = ScreenGui
newCorner(17, ReopenPill)
local ReopenStroke = newStroke(getActiveTheme().Accent, 1.25, 0.25, ReopenPill)

-- ============================================================================
-- MAIN WINDOW (GLASS / ACRYLIC STYLE)
-- ============================================================================
local WINDOW_W, WINDOW_H = 620, 400

local MainWindow = Instance.new("Frame")
MainWindow.Name = "MainWindow"
MainWindow.Size = UDim2.fromOffset(WINDOW_W, WINDOW_H)
MainWindow.Position = UDim2.new(0.5, -WINDOW_W / 2, 0.5, -WINDOW_H / 2)
MainWindow.BackgroundColor3 = getActiveTheme().BgPrimary
MainWindow.BackgroundTransparency = 0.12
MainWindow.ClipsDescendants = true
MainWindow.ZIndex = 10
MainWindow.Parent = ScreenGui
newCorner(14, MainWindow)
local MainStroke = newStroke(getActiveTheme().Stroke, 1.2, 0.2, MainWindow)

-- Subtle acrylic gradient sheen
local AcrylicGrad = Instance.new("UIGradient")
AcrylicGrad.Rotation = 135
AcrylicGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(165, 175, 195)),
})
AcrylicGrad.Transparency = NumberSequence.new({
	ColorSequenceKeypoint.new(0, 0.88),
	ColorSequenceKeypoint.new(1, 0.96),
})
AcrylicGrad.Parent = MainWindow

-- ============================================================================
-- LIVE WALLPAPER LAYER (PROCEDURAL + SPRITE FRAME SEQUENCE)
-- ============================================================================
local WallpaperLayer = Instance.new("Frame")
WallpaperLayer.Name = "WallpaperLayer"
WallpaperLayer.Size = UDim2.fromScale(1, 1)
WallpaperLayer.BackgroundTransparency = 1
WallpaperLayer.ClipsDescendants = true
WallpaperLayer.ZIndex = 11
WallpaperLayer.Parent = MainWindow

local SpriteWallpaper = Instance.new("ImageLabel")
SpriteWallpaper.Name = "SpriteWallpaper"
SpriteWallpaper.Size = UDim2.fromScale(1, 1)
SpriteWallpaper.BackgroundTransparency = 1
SpriteWallpaper.ScaleType = Enum.ScaleType.Crop
SpriteWallpaper.ImageTransparency = 1 - State.WallpaperOpacity
SpriteWallpaper.Visible = false
SpriteWallpaper.ZIndex = 11
SpriteWallpaper.Parent = WallpaperLayer

-- Procedural pool (grid lines, waves, particles)
type ParticleNode = {
	Frame: Frame,
	BaseX: number,
	BaseY: number,
	Speed: number,
	Phase: number,
}

local GridLines: { Frame } = {}
for i = 1, 10 do
	local hLine = Instance.new("Frame")
	hLine.BorderSizePixel = 0
	hLine.Size = UDim2.new(1, 0, 0, 1)
	hLine.Position = UDim2.fromScale(0, i / 11)
	hLine.BackgroundTransparency = 0.78
	hLine.ZIndex = 11
	hLine.Parent = WallpaperLayer
	table.insert(GridLines, hLine)
end

for j = 1, 14 do
	local vLine = Instance.new("Frame")
	vLine.BorderSizePixel = 0
	vLine.Size = UDim2.new(0, 1, 1, 0)
	vLine.Position = UDim2.fromScale(j / 15, 0)
	vLine.BackgroundTransparency = 0.78
	vLine.ZIndex = 11
	vLine.Parent = WallpaperLayer
	table.insert(GridLines, vLine)
end

local Particles: { ParticleNode } = {}
for p = 1, 28 do
	local dot = Instance.new("Frame")
	dot.BorderSizePixel = 0
	local sz = math.random(3, 7)
	dot.Size = UDim2.fromOffset(sz, sz)
	local bx = math.random()
	local by = math.random()
	dot.Position = UDim2.fromScale(bx, by)
	dot.BackgroundTransparency = 0.45
	dot.ZIndex = 11
	dot.Parent = WallpaperLayer
	newCorner(99, dot)

	table.insert(Particles, {
		Frame = dot,
		BaseX = bx,
		BaseY = by,
		Speed = 0.15 + math.random() * 0.45,
		Phase = math.random() * math.pi * 2,
	})
end

-- ============================================================================
-- TOPBAR & DRAG / COLLAPSE CONTROLS
-- ============================================================================
local TopBar = Instance.new("Frame")
TopBar.Name = "TopBar"
TopBar.Size = UDim2.new(1, 0, 0, 44)
TopBar.BackgroundColor3 = getActiveTheme().BgSecondary
TopBar.BackgroundTransparency = 0.25
TopBar.BorderSizePixel = 0
TopBar.ZIndex = 16
TopBar.Parent = MainWindow

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(0.6, 0, 1, 0)
TitleLabel.Position = UDim2.fromOffset(16, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = State.HubName .. "  //  BLOX FRUITS PVP"
TitleLabel.TextColor3 = getActiveTheme().TextPrimary
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 14
TitleLabel.ZIndex = 17
TitleLabel.Parent = TopBar

local SubBadge = Instance.new("TextLabel")
SubBadge.Size = UDim2.fromOffset(74, 20)
SubBadge.Position = UDim2.fromOffset(232, 12)
SubBadge.BackgroundColor3 = getActiveTheme().AccentSoft
SubBadge.BackgroundTransparency = 0.35
SubBadge.Text = "LIVE UI"
SubBadge.TextColor3 = getActiveTheme().Accent
SubBadge.Font = Enum.Font.GothamBold
SubBadge.TextSize = 10
SubBadge.ZIndex = 17
SubBadge.Parent = TopBar
newCorner(6, SubBadge)

local MinimizeBtn = Instance.new("TextButton")
MinimizeBtn.Name = "MinimizeBtn"
MinimizeBtn.Size = UDim2.fromOffset(28, 28)
MinimizeBtn.Position = UDim2.new(1, -40, 0, 8)
MinimizeBtn.BackgroundColor3 = getActiveTheme().BgGlass
MinimizeBtn.BackgroundTransparency = 0.2
MinimizeBtn.Text = "—"
MinimizeBtn.TextColor3 = getActiveTheme().TextPrimary
MinimizeBtn.Font = Enum.Font.GothamBold
MinimizeBtn.TextSize = 14
MinimizeBtn.ZIndex = 17
MinimizeBtn.Parent = TopBar
newCorner(8, MinimizeBtn)

local isMinimized = false
local function setHubVisible(visible: boolean)
	isMinimized = not visible
	MainWindow.Visible = visible
	ReopenPill.Visible = not visible
end

MinimizeBtn.MouseButton1Click:Connect(function()
	setHubVisible(false)
end)

ReopenPill.MouseButton1Click:Connect(function()
	setHubVisible(true)
end)

-- Smooth dragging on TopBar (Mouse & Touch)
do
	local dragging = false
	local dragInput: InputObject? = nil
	local dragStart = Vector3.zero
	local startPos = UDim2.new()

	TopBar.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = MainWindow.Position
			dragInput = input

			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	TopBar.InputChanged:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)

	UserInputService.InputChanged:Connect(function(input: InputObject)
		if dragging and input == dragInput then
			local delta = input.Position - dragStart
			MainWindow.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)
end

-- ============================================================================
-- BODY LAYOUT: SIDEBAR TABS + CONTENT AREA
-- ============================================================================
local BodyFrame = Instance.new("Frame")
BodyFrame.Name = "BodyFrame"
BodyFrame.Size = UDim2.new(1, 0, 1, -44)
BodyFrame.Position = UDim2.fromOffset(0, 44)
BodyFrame.BackgroundTransparency = 1
BodyFrame.ZIndex = 15
BodyFrame.Parent = MainWindow

local Sidebar = Instance.new("Frame")
Sidebar.Name = "Sidebar"
Sidebar.Size = UDim2.new(0, 148, 1, 0)
Sidebar.BackgroundColor3 = getActiveTheme().BgSecondary
Sidebar.BackgroundTransparency = 0.35
Sidebar.BorderSizePixel = 0
Sidebar.ZIndex = 15
Sidebar.Parent = BodyFrame

local SidebarList = Instance.new("UIListLayout")
SidebarList.Padding = UDim.new(0, 6)
SidebarList.SortOrder = Enum.SortOrder.LayoutOrder
SidebarList.Parent = Sidebar
newPadding(10, 10, 10, 10, Sidebar)

local ContentHolder = Instance.new("Frame")
ContentHolder.Name = "ContentHolder"
ContentHolder.Size = UDim2.new(1, -148, 1, 0)
ContentHolder.Position = UDim2.fromOffset(148, 0)
ContentHolder.BackgroundTransparency = 1
ContentHolder.ZIndex = 15
ContentHolder.Parent = BodyFrame

-- ============================================================================
-- UI COMPONENT BUILDERS
-- ============================================================================
type ThemeSyncEntry = { Apply: (t: ThemeData, liveAccent: Color3) -> () }
local ThemeSyncRegistry: { ThemeSyncEntry } = {}

local function registerThemeSync(fn: (t: ThemeData, liveAccent: Color3) -> ())
	table.insert(ThemeSyncRegistry, { Apply = fn })
end

local function createSectionHeader(parent: Instance, titleText: string)
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 0, 22)
	lbl.BackgroundTransparency = 1
	lbl.Text = string.upper(titleText)
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 11
	lbl.ZIndex = 17
	lbl.Parent = parent

	registerThemeSync(function(t, accent)
		lbl.TextColor3 = accent
	end)
end

local function createToggle(parent: Instance, labelText: string, defaultValue: boolean, onChanged: (boolean) -> ())
	local value = defaultValue

	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 36)
	row.BackgroundTransparency = 0.25
	row.ZIndex = 17
	row.Parent = parent
	newCorner(8, row)
	local stroke = newStroke(getActiveTheme().Stroke, 1, 0.45, row)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -64, 1, 0)
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 12
	lbl.ZIndex = 18
	lbl.Parent = row

	local pill = Instance.new("TextButton")
	pill.Size = UDim2.fromOffset(42, 22)
	pill.Position = UDim2.new(1, -52, 0.5, -11)
	pill.Text = ""
	pill.AutoButtonColor = false
	pill.ZIndex = 18
	pill.Parent = row
	newCorner(11, pill)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(16, 16)
	knob.Position = value and UDim2.new(1, -19, 0.5, -8) or UDim2.fromOffset(3, 3)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.BorderSizePixel = 0
	knob.ZIndex = 19
	knob.Parent = pill
	newCorner(8, knob)

	local function refreshVisual()
		local t = getActiveTheme()
		local accent = State.ChromaAccent and Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1) or t.Accent
		tween(knob, TweenInfo.new(0.14), {
			Position = value and UDim2.new(1, -19, 0.5, -8) or UDim2.fromOffset(3, 3),
		})
		pill.BackgroundColor3 = value and accent or t.BgPrimary
	end

	pill.MouseButton1Click:Connect(function()
		value = not value
		refreshVisual()
		onChanged(value)
	end)

	registerThemeSync(function(t, accent)
		row.BackgroundColor3 = t.BgGlass
		lbl.TextColor3 = t.TextPrimary
		stroke.Color = t.Stroke
		pill.BackgroundColor3 = value and accent or t.BgPrimary
	end)
end

local function createSlider(
	parent: Instance,
	labelText: string,
	minVal: number,
	maxVal: number,
	defaultVal: number,
	decimals: number,
	onChanged: (number) -> ()
)
	local value = math.clamp(defaultVal, minVal, maxVal)
	local dragging = false

	local box = Instance.new("Frame")
	box.Size = UDim2.new(1, 0, 0, 48)
	box.BackgroundTransparency = 0.25
	box.ZIndex = 17
	box.Parent = parent
	newCorner(8, box)
	local stroke = newStroke(getActiveTheme().Stroke, 1, 0.45, box)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(0.7, 0, 0, 20)
	title.Position = UDim2.fromOffset(12, 5)
	title.BackgroundTransparency = 1
	title.Text = labelText
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Font = Enum.Font.GothamMedium
	title.TextSize = 12
	title.ZIndex = 18
	title.Parent = box

	local valLbl = Instance.new("TextLabel")
	valLbl.Size = UDim2.new(0.3, -12, 0, 20)
	valLbl.Position = UDim2.new(0.7, 0, 0, 5)
	valLbl.BackgroundTransparency = 1
	valLbl.TextXAlignment = Enum.TextXAlignment.Right
	valLbl.Font = Enum.Font.GothamBold
	valLbl.TextSize = 12
	valLbl.ZIndex = 18
	valLbl.Parent = box

	local track = Instance.new("Frame")
	track.Size = UDim2.new(1, -24, 0, 6)
	track.Position = UDim2.fromOffset(12, 32)
	track.BorderSizePixel = 0
	track.ZIndex = 18
	track.Parent = box
	newCorner(3, track)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale((value - minVal) / math.max(maxVal - minVal, 1e-5), 1)
	fill.BorderSizePixel = 0
	fill.ZIndex = 19
	fill.Parent = track
	newCorner(3, fill)

	local function formatNum(n: number): string
		if decimals <= 0 then
			return tostring(math.floor(n + 0.5))
		end
		local mult = 10 ^ decimals
		return string.format("%." .. tostring(decimals) .. "f", math.floor(n * mult + 0.5) / mult)
	end

	local function setFromX(absX: number)
		local alpha = math.clamp((absX - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local raw = minVal + (maxVal - minVal) * alpha
		if decimals <= 0 then
			value = math.floor(raw + 0.5)
		else
			local mult = 10 ^ decimals
			value = math.floor(raw * mult + 0.5) / mult
		end
		local ratio = (value - minVal) / math.max(maxVal - minVal, 1e-5)
		fill.Size = UDim2.fromScale(ratio, 1)
		valLbl.Text = formatNum(value)
		onChanged(value)
	end

	valLbl.Text = formatNum(value)

	track.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(input.Position.X)
		end
	end)

	UserInputService.InputChanged:Connect(function(input: InputObject)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromX(input.Position.X)
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	registerThemeSync(function(t, accent)
		box.BackgroundColor3 = t.BgGlass
		title.TextColor3 = t.TextPrimary
		valLbl.TextColor3 = accent
		stroke.Color = t.Stroke
		track.BackgroundColor3 = t.BgPrimary
		fill.BackgroundColor3 = accent
	end)
end

local function createDropdown(
	parent: Instance,
	labelText: string,
	options: { string },
	defaultOption: string,
	onSelected: (string) -> ()
)
	local selected = defaultOption
	local open = false

	local container = Instance.new("Frame")
	container.Size = UDim2.new(1, 0, 0, 38)
	container.BackgroundTransparency = 0.25
	container.ClipsDescendants = true
	container.ZIndex = 20
	container.Parent = parent
	newCorner(8, container)
	local stroke = newStroke(getActiveTheme().Stroke, 1, 0.45, container)

	local headerBtn = Instance.new("TextButton")
	headerBtn.Size = UDim2.new(1, 0, 0, 38)
	headerBtn.BackgroundTransparency = 1
	headerBtn.Text = ""
	headerBtn.ZIndex = 21
	headerBtn.Parent = container

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.48, 0, 1, 0)
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 12
	lbl.ZIndex = 22
	lbl.Parent = headerBtn

	local currentLbl = Instance.new("TextLabel")
	currentLbl.Size = UDim2.new(0.52, -24, 1, 0)
	currentLbl.Position = UDim2.new(0.48, 0, 0, 0)
	currentLbl.BackgroundTransparency = 1
	currentLbl.Text = selected .. "  ▾"
	currentLbl.TextXAlignment = Enum.TextXAlignment.Right
	currentLbl.Font = Enum.Font.GothamBold
	currentLbl.TextSize = 12
	currentLbl.ZIndex = 22
	currentLbl.Parent = headerBtn

	local listFrame = Instance.new("Frame")
	listFrame.Size = UDim2.new(1, -16, 0, #options * 28)
	listFrame.Position = UDim2.fromOffset(8, 42)
	listFrame.BackgroundTransparency = 1
	listFrame.ZIndex = 22
	listFrame.Parent = container

	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 3)
	listLayout.Parent = listFrame

	for _, opt in ipairs(options) do
		local optBtn = Instance.new("TextButton")
		optBtn.Size = UDim2.new(1, 0, 0, 25)
		optBtn.Text = opt
		optBtn.Font = Enum.Font.GothamMedium
		optBtn.TextSize = 11
		optBtn.ZIndex = 23
		optBtn.Parent = listFrame
		newCorner(6, optBtn)

		optBtn.MouseButton1Click:Connect(function()
			selected = opt
			currentLbl.Text = selected .. "  ▾"
			open = false
			tween(container, TweenInfo.new(0.16), { Size = UDim2.new(1, 0, 0, 38) })
			onSelected(opt)
		end)

		registerThemeSync(function(t, accent)
			optBtn.BackgroundColor3 = (selected == opt) and t.AccentSoft or t.BgSecondary
			optBtn.TextColor3 = (selected == opt) and accent or t.TextPrimary
		end)
	end

	headerBtn.MouseButton1Click:Connect(function()
		open = not open
		local targetH = open and (48 + #options * 28) or 38
		currentLbl.Text = selected .. (open and "  ▴" or "  ▾")
		tween(container, TweenInfo.new(0.16), { Size = UDim2.new(1, 0, 0, targetH) })
	end)

	registerThemeSync(function(t, accent)
		container.BackgroundColor3 = t.BgGlass
		lbl.TextColor3 = t.TextPrimary
		currentLbl.TextColor3 = accent
		stroke.Color = t.Stroke
	end)
end

local function createKeybind(parent: Instance, labelText: string, defaultKey: Enum.KeyCode, onBind: (Enum.KeyCode) -> ())
	local boundKey = defaultKey
	local listening = false

	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 36)
	row.BackgroundTransparency = 0.25
	row.ZIndex = 17
	row.Parent = parent
	newCorner(8, row)
	local stroke = newStroke(getActiveTheme().Stroke, 1, 0.45, row)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -110, 1, 0)
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 12
	lbl.ZIndex = 18
	lbl.Parent = row

	local bindBtn = Instance.new("TextButton")
	bindBtn.Size = UDim2.fromOffset(88, 24)
	bindBtn.Position = UDim2.new(1, -98, 0.5, -12)
	bindBtn.Text = boundKey.Name
	bindBtn.Font = Enum.Font.GothamBold
	bindBtn.TextSize = 11
	bindBtn.ZIndex = 18
	bindBtn.Parent = row
	newCorner(6, bindBtn)

	bindBtn.MouseButton1Click:Connect(function()
		listening = true
		bindBtn.Text = "..."
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if listening and not processed and input.UserInputType == Enum.UserInputType.Keyboard then
			listening = false
			boundKey = input.KeyCode
			bindBtn.Text = boundKey.Name
			onBind(boundKey)
		end
	end)

	registerThemeSync(function(t, accent)
		row.BackgroundColor3 = t.BgGlass
		lbl.TextColor3 = t.TextPrimary
		stroke.Color = t.Stroke
		bindBtn.BackgroundColor3 = t.BgPrimary
		bindBtn.TextColor3 = accent
	end)
end

local function createButton(parent: Instance, labelText: string, onClick: () -> ())
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 34)
	btn.Text = labelText
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 12
	btn.ZIndex = 18
	btn.Parent = parent
	newCorner(8, btn)
	local stroke = newStroke(getActiveTheme().Stroke, 1, 0.35, btn)

	btn.MouseButton1Click:Connect(onClick)

	registerThemeSync(function(t, accent)
		btn.BackgroundColor3 = t.AccentSoft
		btn.TextColor3 = t.TextPrimary
		stroke.Color = accent
	end)
end

-- ============================================================================
-- TAB SYSTEM (STANDARD BLOX FRUITS PVP TABS)
-- ============================================================================
local TAB_ORDER = { "Aimbot", "PvP", "Visuals", "Movement", "Misc", "Themes" }
local TabPages: { [string]: ScrollingFrame } = {}
local TabButtons: { [string]: TextButton } = {}
local ActiveTab = "Aimbot"

local function selectTab(tabName: string)
	ActiveTab = tabName
	for name, page in pairs(TabPages) do
		page.Visible = (name == tabName)
	end
	local t = getActiveTheme()
	local accent = State.ChromaAccent and Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1) or t.Accent
	for name, btn in pairs(TabButtons) do
		local isSelected = (name == tabName)
		btn.BackgroundColor3 = isSelected and t.AccentSoft or t.BgGlass
		btn.BackgroundTransparency = isSelected and 0.2 or 0.55
		btn.TextColor3 = isSelected and accent or t.TextSecondary
	end
end

for idx, tabName in ipairs(TAB_ORDER) do
	local tabBtn = Instance.new("TextButton")
	tabBtn.Name = "Tab_" .. tabName
	tabBtn.LayoutOrder = idx
	tabBtn.Size = UDim2.new(1, 0, 0, 34)
	tabBtn.Text = tabName
	tabBtn.TextXAlignment = Enum.TextXAlignment.Left
	tabBtn.Font = Enum.Font.GothamBold
	tabBtn.TextSize = 12
	tabBtn.ZIndex = 16
	tabBtn.Parent = Sidebar
	newCorner(8, tabBtn)
	newPadding(0, 0, 12, 8, tabBtn)
	TabButtons[tabName] = tabBtn

	local page = Instance.new("ScrollingFrame")
	page.Name = "Page_" .. tabName
	page.Size = UDim2.new(1, 0, 1, 0)
	page.BackgroundTransparency = 1
	page.ScrollBarThickness = 3
	page.CanvasSize = UDim2.fromScale(0, 0)
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.Visible = (tabName == ActiveTab)
	page.ZIndex = 16
	page.Parent = ContentHolder
	TabPages[tabName] = page

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = page
	newPadding(12, 14, 14, 14, page)

	tabBtn.MouseButton1Click:Connect(function()
		selectTab(tabName)
	end)
end

-- ============================================================================
-- POPULATE STANDARD PVP TABS
-- ============================================================================

-- 1. AIMBOT TAB
do
	local p = TabPages["Aimbot"]
	createSectionHeader(p, "Target Lock & Prediction")
	createToggle(p, "Silent Aim / Skill Lock", false, function(v) end)
	createToggle(p, "Velocity Prediction", true, function(v) end)
	createSlider(p, "FOV Radius", 30, 500, 145, 0, function(v) end)
	createSlider(p, "Smoothness", 1, 20, 4, 1, function(v) end)
	createDropdown(p, "Priority Mode", { "Nearest Cursor", "Lowest HP", "Closest Distance" }, "Nearest Cursor", function(opt) end)
	createDropdown(p, "Target Part", { "HumanoidRootPart", "Head", "UpperTorso" }, "HumanoidRootPart", function(opt) end)
	createKeybind(p, "Aimbot Hold Key", Enum.KeyCode.Q, function(k) end)
end

-- 2. PVP TAB
do
	local p = TabPages["PvP"]
	createSectionHeader(p, "Combat & Combo Assists")
	createToggle(p, "Auto Combo Sequence", false, function(v) end)
	createToggle(p, "Auto Ken / Observation Dodge", false, function(v) end)
	createToggle(p, "Auto Buso / Aura", true, function(v) end)
	createToggle(p, "Smart Skycamp / Air Stall", false, function(v) end)
	createSlider(p, "Combo Step Delay (s)", 0.05, 0.80, 0.16, 2, function(v) end)
	createDropdown(p, "Weapon Slot Cycle", { "Melee -> Fruit -> Sword", "Melee -> Sword -> Gun", "Fruit -> Melee -> Sword" }, "Melee -> Fruit -> Sword", function(opt) end)
end

-- 3. VISUALS TAB
do
	local p = TabPages["Visuals"]
	createSectionHeader(p, "Player & World ESP")
	createToggle(p, "Player Box / Highlight ESP", false, function(v) end)
	createToggle(p, "Name, Health & Bounty Tag", false, function(v) end)
	createToggle(p, "FOV Circle Overlay", true, function(v) end)
	createToggle(p, "Fruit & Chest ESP", false, function(v) end)
	createSlider(p, "Max ESP Distance (studs)", 250, 5000, 2000, 0, function(v) end)
end

-- 4. MOVEMENT TAB
do
	local p = TabPages["Movement"]
	createSectionHeader(p, "Mobility & Chase")
	createToggle(p, "Flash Step / Soru Assist", false, function(v) end)
	createToggle(p, "Air Jump / Geppo Boost", false, function(v) end)
	createToggle(p, "No Fall / Water Walk", false, function(v) end)
	createSlider(p, "Sprint / Dash Multiplier", 1.0, 2.5, 1.35, 2, function(v) end)
	createKeybind(p, "Quick Dash Key", Enum.KeyCode.LeftAlt, function(k) end)
end

-- 5. MISC TAB
do
	local p = TabPages["Misc"]
	createSectionHeader(p, "Utility & Menu")
	createToggle(p, "Anti-AFK", true, function(v) end)
	createToggle(p, "Remove Combat / Effect Clutter", false, function(v) end)
	createKeybind(p, "Toggle UI Keybind", State.MenuToggleKey, function(k)
		State.MenuToggleKey = k
	end)
	createButton(p, "Reset Window Position", function()
		MainWindow.Position = UDim2.new(0.5, -WINDOW_W / 2, 0.5, -WINDOW_H / 2)
	end)
end

-- 6. THEMES & LIVE WALLPAPERS TAB
do
	local p = TabPages["Themes"]
	createSectionHeader(p, "Color Palette")
	createDropdown(
		p,
		"Theme Preset",
		{ "ObsidianCyan", "CrimsonVoid", "EmeraldFlux", "AmethystNova" },
		State.ThemeName,
		function(opt)
			State.ThemeName = opt
		end
	)
	createToggle(p, "Chroma Accent Cycle", State.ChromaAccent, function(v)
		State.ChromaAccent = v
	end)

	createSectionHeader(p, "Live Wallpaper Engine")
	createDropdown(
		p,
		"Live Wallpaper",
		{ "Neon Grid", "Starfield Drift", "Pulse Waves", "Ember Particles", "Sprite Sequence" },
		State.WallpaperMode,
		function(opt)
			State.WallpaperMode = opt
			SpriteWallpaper.Visible = (opt == "Sprite Sequence")
		end
	)
	createSlider(p, "Animation Speed", 0.1, 3.0, State.WallpaperSpeed, 2, function(v)
		State.WallpaperSpeed = v
	end)
	createSlider(p, "Wallpaper Opacity", 0.0, 0.85, State.WallpaperOpacity, 2, function(v)
		State.WallpaperOpacity = v
		SpriteWallpaper.ImageTransparency = 1 - v
	end)
	createSlider(p, "Sprite Sequence FPS", 4, 30, State.SpriteFps, 0, function(v)
		State.SpriteFps = math.floor(v + 0.5)
	end)
end

-- ============================================================================
-- GLOBAL TOGGLE KEYBIND & LIVE WALLPAPER / THEME LOOP
-- ============================================================================
UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if not processed and input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == State.MenuToggleKey then
		setHubVisible(isMinimized)
	end
end)

local elapsed = 0
local lastSpriteIdx = 0

RunService.RenderStepped:Connect(function(dt: number)
	local t = getActiveTheme()
	local accent = State.ChromaAccent and Color3.fromHSV((os.clock() * 0.22) % 1, 0.88, 1) or t.Accent

	-- Sync core window & registered controls
	MainWindow.BackgroundColor3 = t.BgPrimary
	MainStroke.Color = t.Stroke
	TopBar.BackgroundColor3 = t.BgSecondary
	TitleLabel.TextColor3 = t.TextPrimary
	SubBadge.BackgroundColor3 = t.AccentSoft
	SubBadge.TextColor3 = accent
	MinimizeBtn.BackgroundColor3 = t.BgGlass
	MinimizeBtn.TextColor3 = t.TextPrimary
	Sidebar.BackgroundColor3 = t.BgSecondary
	ReopenPill.BackgroundColor3 = t.BgGlass
	ReopenPill.TextColor3 = t.TextPrimary
	ReopenStroke.Color = accent

	for name, btn in pairs(TabButtons) do
		local isSelected = (name == ActiveTab)
		btn.BackgroundColor3 = isSelected and t.AccentSoft or t.BgGlass
		btn.TextColor3 = isSelected and accent or t.TextSecondary
	end

	for _, entry in ipairs(ThemeSyncRegistry) do
		entry.Apply(t, accent)
	end

	-- Advance live wallpaper animations
	if not MainWindow.Visible then
		return
	end

	elapsed += dt * State.WallpaperSpeed
	local mode = State.WallpaperMode
	local showGrid = (mode == "Neon Grid")
	local showParticles = (mode == "Starfield Drift" or mode == "Pulse Waves" or mode == "Ember Particles")

	for _, g in ipairs(GridLines) do
		g.Visible = showGrid
		g.BackgroundColor3 = accent
		g.BackgroundTransparency = math.clamp(1 - (State.WallpaperOpacity * 0.45), 0.35, 0.96)
	end

	for idx, node in ipairs(Particles) do
		node.Frame.Visible = showParticles
		node.Frame.BackgroundColor3 = (idx % 3 == 0) and accent or t.TextPrimary

		if mode == "Starfield Drift" then
			local nx = (node.BaseX + elapsed * 0.04 * node.Speed) % 1
			local ny = (node.BaseY + elapsed * 0.02 * node.Speed) % 1
			node.Frame.Position = UDim2.fromScale(nx, ny)
			node.Frame.BackgroundTransparency = math.clamp(1 - State.WallpaperOpacity * 0.8, 0.15, 0.95)
		elseif mode == "Pulse Waves" then
			local waveY = node.BaseY + math.sin(elapsed * 2.2 + node.BaseX * 8 + node.Phase) * 0.05
			node.Frame.Position = UDim2.fromScale(node.BaseX, math.clamp(waveY, 0.02, 0.98))
			node.Frame.BackgroundTransparency = 0.5 + 0.35 * math.sin(elapsed * 3 + node.Phase)
		elseif mode == "Ember Particles" then
			local riseY = 1 - ((1 - node.BaseY + elapsed * 0.12 * node.Speed) % 1)
			local driftX = node.BaseX + math.sin(elapsed * 2 + node.Phase) * 0.025
			node.Frame.Position = UDim2.fromScale(math.clamp(driftX, 0.02, 0.98), riseY)
			node.Frame.BackgroundTransparency = math.clamp(1 - State.WallpaperOpacity * 0.85, 0.1, 0.95)
		end
	end

	if mode == "Sprite Sequence" and #State.SpriteFrames > 0 then
		local frameIndex = (math.floor(os.clock() * State.SpriteFps) % #State.SpriteFrames) + 1
		if frameIndex ~= lastSpriteIdx then
			lastSpriteIdx = frameIndex
			SpriteWallpaper.Image = State.SpriteFrames[frameIndex]
		end
	end
end)

selectTab(ActiveTab)

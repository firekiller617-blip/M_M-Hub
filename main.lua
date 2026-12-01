--!strict
-- ETHEREAL HUB — ONE-CLICK ROBLOX STUDIO COMMAND BAR / QUICK-RUN INSTALLER
-- Paste this entire script into Roblox Studio's Command Bar (View -> Command Bar) and press Enter,
-- OR run it as a LocalScript in StarterPlayerScripts to mount and launch immediately.
local ReplicatedStorage = game:GetService('ReplicatedStorage')
local Players = game:GetService('Players')
local RunService = game:GetService('RunService')

local existing = ReplicatedStorage:FindFirstChild('EtherealHub_UI')
if existing then existing:Destroy() end

local rootFolder = Instance.new('Folder')
rootFolder.Name = 'EtherealHub_UI'
rootFolder.Parent = ReplicatedStorage

local pagesFolder = Instance.new('Folder')
pagesFolder.Name = 'Pages'
pagesFolder.Parent = rootFolder

local function makeModule(parent: Instance, name: string, src: string)
	local m = Instance.new('ModuleScript')
	m.Name = name
	m.Source = src
	m.Parent = parent
	return m
end

makeModule(rootFolder, 'Config', [===[
--!strict
local Config = {}

Config.AppInfo = {
	Name = "ETHEREAL HUB",
	Subtitle = "Liquid-Glass Interface Shell",
	Version = "v2.4.0-UI",
	Build = "2026.12",
	LogoAssetId = "", -- Optional: paste your uploaded PNG rbxassetid:// here
}

-- Replace placeholder rbxassetid://0 values with your uploaded Roblox decal/image IDs.
-- FallbackColors render a matched atmospheric gradient automatically until IDs are set.
Config.Wallpapers = {
	{
		Id = "cyan_neko",
		Name = "Cyan Neko",
		FileName = "cyan_neko.jpg",
		AssetId = "rbxassetid://0",
		AccentHint = Color3.fromRGB(56, 214, 232),
		FallbackTop = Color3.fromRGB(8, 28, 36),
		FallbackBottom = Color3.fromRGB(4, 10, 16),
	},
	{
		Id = "frieren",
		Name = "Noir Silver",
		FileName = "frieren.jpg",
		AssetId = "rbxassetid://0",
		AccentHint = Color3.fromRGB(196, 206, 224),
		FallbackTop = Color3.fromRGB(26, 28, 34),
		FallbackBottom = Color3.fromRGB(8, 9, 12),
	},
	{
		Id = "skirk_neko",
		Name = "Violet Dream",
		FileName = "skirk_neko.jpg",
		AssetId = "rbxassetid://0",
		AccentHint = Color3.fromRGB(178, 124, 255),
		FallbackTop = Color3.fromRGB(34, 20, 56),
		FallbackBottom = Color3.fromRGB(12, 8, 22),
	},
	{
		Id = "zankou_nte",
		Name = "Crimson Eclipse",
		FileName = "zankou_nte.jpg",
		AssetId = "rbxassetid://0",
		AccentHint = Color3.fromRGB(244, 78, 132),
		FallbackTop = Color3.fromRGB(54, 14, 34),
		FallbackBottom = Color3.fromRGB(14, 6, 16),
	},
}

Config.Themes = {
	ObsidianGlass = {
		Name = "Obsidian Glass",
		BaseBg = Color3.fromRGB(11, 13, 18),
		PanelBg = Color3.fromRGB(18, 21, 30),
		CardBg = Color3.fromRGB(24, 28, 40),
		CardHover = Color3.fromRGB(31, 36, 51),
		Stroke = Color3.fromRGB(255, 255, 255),
		StrokeTransparency = 0.86,
		TextPrimary = Color3.fromRGB(242, 245, 252),
		TextSecondary = Color3.fromRGB(162, 171, 192),
		TextMuted = Color3.fromRGB(110, 118, 138),
		Accent = Color3.fromRGB(72, 204, 232),
		Success = Color3.fromRGB(64, 204, 136),
		Warning = Color3.fromRGB(242, 184, 75),
		Danger = Color3.fromRGB(238, 86, 104),
	},
	MidnightAmethyst = {
		Name = "Midnight Amethyst",
		BaseBg = Color3.fromRGB(13, 11, 22),
		PanelBg = Color3.fromRGB(22, 18, 36),
		CardBg = Color3.fromRGB(30, 25, 48),
		CardHover = Color3.fromRGB(39, 33, 62),
		Stroke = Color3.fromRGB(224, 205, 255),
		StrokeTransparency = 0.85,
		TextPrimary = Color3.fromRGB(245, 242, 255),
		TextSecondary = Color3.fromRGB(174, 164, 204),
		TextMuted = Color3.fromRGB(118, 108, 148),
		Accent = Color3.fromRGB(176, 122, 255),
		Success = Color3.fromRGB(72, 210, 152),
		Warning = Color3.fromRGB(245, 188, 82),
		Danger = Color3.fromRGB(242, 88, 118),
	},
	CrimsonVelvet = {
		Name = "Crimson Velvet",
		BaseBg = Color3.fromRGB(16, 10, 15),
		PanelBg = Color3.fromRGB(27, 17, 25),
		CardBg = Color3.fromRGB(36, 23, 33),
		CardHover = Color3.fromRGB(46, 30, 43),
		Stroke = Color3.fromRGB(255, 210, 224),
		StrokeTransparency = 0.86,
		TextPrimary = Color3.fromRGB(252, 242, 246),
		TextSecondary = Color3.fromRGB(196, 166, 178),
		TextMuted = Color3.fromRGB(136, 108, 120),
		Accent = Color3.fromRGB(244, 82, 134),
		Success = Color3.fromRGB(72, 208, 144),
		Warning = Color3.fromRGB(245, 188, 82),
		Danger = Color3.fromRGB(255, 92, 92),
	},
	MonochromeFrost = {
		Name = "Monochrome Frost",
		BaseBg = Color3.fromRGB(12, 13, 15),
		PanelBg = Color3.fromRGB(20, 22, 25),
		CardBg = Color3.fromRGB(28, 30, 35),
		CardHover = Color3.fromRGB(36, 39, 45),
		Stroke = Color3.fromRGB(255, 255, 255),
		StrokeTransparency = 0.84,
		TextPrimary = Color3.fromRGB(246, 247, 250),
		TextSecondary = Color3.fromRGB(172, 176, 184),
		TextMuted = Color3.fromRGB(116, 120, 128),
		Accent = Color3.fromRGB(206, 216, 234),
		Success = Color3.fromRGB(82, 206, 146),
		Warning = Color3.fromRGB(238, 186, 84),
		Danger = Color3.fromRGB(236, 92, 104),
	},
}

Config.AccentPresets = {
	{ Name = "Cyan Mist", Color = Color3.fromRGB(72, 204, 232) },
	{ Name = "Amethyst", Color = Color3.fromRGB(176, 122, 255) },
	{ Name = "Crimson", Color = Color3.fromRGB(244, 82, 134) },
	{ Name = "Emerald", Color = Color3.fromRGB(64, 208, 148) },
	{ Name = "Amber", Color = Color3.fromRGB(244, 182, 76) },
	{ Name = "Frost Silver", Color = Color3.fromRGB(206, 216, 234) },
}

Config.Defaults = {
	ThemeKey = "ObsidianGlass",
	AccentColor = Color3.fromRGB(72, 204, 232),
	AnimatedAccent = false,
	UIScale = 1.0,
	CornerRadius = 12,
	BackgroundOpacity = 0.82,
	WallpaperId = "cyan_neko",
	OverlayDarkness = 0.58,
	ParallaxEnabled = true,
	ParticlesEnabled = true,
	ReducedMotion = false,
	PerformanceMode = false,
}

return Config

]===])

makeModule(rootFolder, 'Maid', [===[
--!strict
local Maid = {}
Maid.__index = Maid

export type Task = RBXScriptConnection | Instance | () -> () | { Destroy: (any) -> () }

function Maid.new()
	return setmetatable({
		_tasks = {} :: { [any]: Task },
	}, Maid)
end

function Maid:Give(taskItem: Task, key: any?): Task
	if key ~= nil then
		self:CleanTask(key)
		self._tasks[key] = taskItem
	else
		table.insert(self._tasks, taskItem)
	end
	return taskItem
end

function Maid:CleanTask(key: any)
	local item = self._tasks[key]
	if not item then
		return
	end
	self._tasks[key] = nil

	if typeof(item) == "RBXScriptConnection" then
		if item.Connected then
			item:Disconnect()
		end
	elseif typeof(item) == "Instance" then
		item:Destroy()
	elseif type(item) == "function" then
		item()
	elseif type(item) == "table" and type(item.Destroy) == "function" then
		item:Destroy()
	end
end

function Maid:DoCleaning()
	for key in pairs(self._tasks) do
		self:CleanTask(key)
	end
end

function Maid:Destroy()
	self:DoCleaning()
end

return Maid

]===])

makeModule(rootFolder, 'TweenUtil', [===[
--!strict
local TweenService = game:GetService("TweenService")

local TweenUtil = {}

function TweenUtil.Play(
	instance: Instance,
	duration: number,
	goals: { [string]: any },
	reducedMotion: boolean?,
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?
): Tween?
	if not instance or not instance.Parent then
		return nil
	end

	if reducedMotion or duration <= 0 then
		for prop, value in pairs(goals) do
			pcall(function()
				(instance :: any)[prop] = value
			end)
		end
		return nil
	end

	local info = TweenInfo.new(
		duration,
		style or Enum.EasingStyle.Quint,
		direction or Enum.EasingDirection.Out
	)
	local tween = TweenService:Create(instance, info, goals)
	tween:Play()
	return tween
end

return TweenUtil

]===])

makeModule(rootFolder, 'ThemeManager', [===[
--!strict
local RunService = game:GetService("RunService")
local Config = require(script.Parent.Config)
local Maid = require(script.Parent.Maid)

local ThemeManager = {}
ThemeManager.__index = ThemeManager

function ThemeManager.new()
	local self = setmetatable({
		_maid = Maid.new(),
		_listeners = {} :: { (any) -> () },
		State = table.clone(Config.Defaults),
		Palette = table.clone(Config.Themes[Config.Defaults.ThemeKey]),
	}, ThemeManager)

	self.Palette.Accent = self.State.AccentColor
	self:_bindAccentLoop()
	return self
end

function ThemeManager:_bindAccentLoop()
	local elapsed = 0
	self._maid:Give(RunService.Heartbeat:Connect(function(dt: number)
		if not self.State.AnimatedAccent or self.State.ReducedMotion or self.State.PerformanceMode then
			return
		end
		elapsed += dt * 0.14
		local baseH, baseS, baseV = self.State.AccentColor:ToHSV()
		local shiftedH = (baseH + math.sin(elapsed) * 0.06) % 1
		self.Palette.Accent = Color3.fromHSV(shiftedH, math.clamp(baseS, 0.35, 0.85), math.clamp(baseV, 0.75, 1))
		self:_emit()
	end), "AccentLoop")
end

function ThemeManager:Subscribe(callback: (any) -> ()): () -> ()
	table.insert(self._listeners, callback)
	callback(self)
	return function()
		local idx = table.find(self._listeners, callback)
		if idx then
			table.remove(self._listeners, idx)
		end
	end
end

function ThemeManager:_emit()
	for _, fn in ipairs(self._listeners) do
		task.spawn(fn, self)
	end
end

function ThemeManager:SetTheme(themeKey: string)
	local theme = Config.Themes[themeKey]
	if not theme then
		return
	end
	self.State.ThemeKey = themeKey
	self.Palette = table.clone(theme)
	self.State.AccentColor = theme.Accent
	self.Palette.Accent = theme.Accent
	self:_emit()
end

function ThemeManager:SetAccent(color: Color3)
	self.State.AccentColor = color
	self.Palette.Accent = color
	self:_emit()
end

function ThemeManager:SetState(key: string, value: any)
	if self.State[key] == value then
		return
	end
	self.State[key] = value
	if key == "AnimatedAccent" and not value then
		self.Palette.Accent = self.State.AccentColor
	end
	self:_emit()
end

function ThemeManager:GetPanelTransparency(offset: number?): number
	local base = 1 - self.State.BackgroundOpacity
	return math.clamp(base + (offset or 0), 0.04, 0.92)
end

function ThemeManager:GetRadius(scaleFactor: number?): UDim
	local r = math.round(self.State.CornerRadius * (scaleFactor or 1))
	return UDim.new(0, math.max(4, r))
end

function ThemeManager:Destroy()
	self._maid:Destroy()
	table.clear(self._listeners)
end

return ThemeManager

]===])

makeModule(rootFolder, 'Icons', [===[
--!strict
local Icons = {}

local SYMBOL_MAP = {
	home = "⌂",
	components = "❖",
	customize = "◐",
	wallpaper = "▣",
	sparkles = "✦",
	check = "✓",
	close = "✕",
	minimize = "—",
	chevronRight = "›",
	chevronDown = "⌄",
	search = "⌕",
	info = "i",
	warning = "!",
	widget = "◈",
	menu = "☰",
}

function Icons.GetGlyph(name: string): string
	return SYMBOL_MAP[name] or "•"
end

function Icons.CreateEmblem(parent: Instance, sizePx: number, themeManager: any, maid: any): Frame
	local holder = Instance.new("Frame")
	holder.Name = "EtherealEmblem"
	holder.Size = UDim2.fromOffset(sizePx, sizePx)
	holder.BackgroundColor3 = themeManager.Palette.CardBg
	holder.BackgroundTransparency = 0.25
	holder.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.28, 0)
	corner.Parent = holder

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1.2
	stroke.Transparency = 0.35
	stroke.Color = themeManager.Palette.Accent
	stroke.Parent = holder

	local core = Instance.new("Frame")
	core.Name = "DiamondCore"
	core.AnchorPoint = Vector2.new(0.5, 0.5)
	core.Position = UDim2.fromScale(0.5, 0.5)
	core.Size = UDim2.fromScale(0.46, 0.46)
	core.Rotation = 45
	core.BackgroundColor3 = themeManager.Palette.Accent
	core.BackgroundTransparency = 0.15
	core.Parent = holder

	local coreCorner = Instance.new("UICorner")
	coreCorner.CornerRadius = UDim.new(0.22, 0)
	coreCorner.Parent = core

	local centerDot = Instance.new("Frame")
	centerDot.AnchorPoint = Vector2.new(0.5, 0.5)
	centerDot.Position = UDim2.fromScale(0.5, 0.5)
	centerDot.Size = UDim2.fromScale(0.22, 0.22)
	centerDot.BackgroundColor3 = Color3.new(1, 1, 1)
	centerDot.BackgroundTransparency = 0.1
	centerDot.Parent = holder

	local dotCorner = Instance.new("UICorner")
	dotCorner.CornerRadius = UDim.new(1, 0)
	dotCorner.Parent = centerDot

	local unsub = themeManager:Subscribe(function(tm)
		stroke.Color = tm.Palette.Accent
		core.BackgroundColor3 = tm.Palette.Accent
	end)
	maid:Give(unsub)

	return holder
end

return Icons

]===])

makeModule(rootFolder, 'Components', [===[
--!strict
local UserInputService = game:GetService("UserInputService")
local TweenUtil = require(script.Parent.TweenUtil)
local Icons = require(script.Parent.Icons)

local Components = {}

local function applyGlass(frame: GuiObject, tm: any, radiusScale: number?, opacityOffset: number?)
	frame.BackgroundColor3 = tm.Palette.CardBg
	frame.BackgroundTransparency = tm:GetPanelTransparency(opacityOffset or 0)

	local corner = frame:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	corner.CornerRadius = tm:GetRadius(radiusScale or 1)
	corner.Parent = frame

	local stroke = frame:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.Color = tm.Palette.Stroke
	stroke.Transparency = tm.Palette.StrokeTransparency
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = frame
end

function Components.CreateSectionHeader(parent: Instance, title: string, subtitle: string?, tm: any, maid: any): Frame
	local wrap = Instance.new("Frame")
	wrap.Name = "SectionHeader"
	wrap.Size = UDim2.new(1, 0, 0, subtitle and 42 or 26)
	wrap.BackgroundTransparency = 1
	wrap.Parent = parent

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 0, 20)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 15
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Text = title
	lbl.TextColor3 = tm.Palette.TextPrimary
	lbl.Parent = wrap

	local subLbl: TextLabel? = nil
	if subtitle then
		local s = Instance.new("TextLabel")
		s.Position = UDim2.fromOffset(0, 22)
		s.Size = UDim2.new(1, 0, 0, 16)
		s.BackgroundTransparency = 1
		s.Font = Enum.Font.Gotham
		s.TextSize = 12
		s.TextXAlignment = Enum.TextXAlignment.Left
		s.Text = subtitle
		s.TextColor3 = tm.Palette.TextSecondary
		s.Parent = wrap
		subLbl = s
	end

	maid:Give(tm:Subscribe(function(t)
		lbl.TextColor3 = t.Palette.TextPrimary
		if subLbl then
			subLbl.TextColor3 = t.Palette.TextSecondary
		end
	end))

	return wrap
end

function Components.CreateCard(parent: Instance, title: string?, description: string?, tm: any, maid: any): (Frame, Frame)
	local card = Instance.new("Frame")
	card.Name = "GlassCard"
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.Size = UDim2.new(1, 0, 0, 0)
	card.Parent = parent
	applyGlass(card, tm, 1, 0.02)

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 14)
	pad.PaddingBottom = UDim.new(0, 14)
	pad.PaddingLeft = UDim.new(0, 16)
	pad.PaddingRight = UDim.new(0, 16)
	pad.Parent = card

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 10)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = card

	local titleLbl: TextLabel? = nil
	local descLbl: TextLabel? = nil

	if title then
		local t = Instance.new("TextLabel")
		t.LayoutOrder = 1
		t.Size = UDim2.new(1, 0, 0, 18)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.GothamSemiBold
		t.TextSize = 14
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Text = title
		t.Parent = card
		titleLbl = t
	end

	if description then
		local d = Instance.new("TextLabel")
		d.LayoutOrder = 2
		d.AutomaticSize = Enum.AutomaticSize.Y
		d.Size = UDim2.new(1, 0, 0, 0)
		d.BackgroundTransparency = 1
		d.Font = Enum.Font.Gotham
		d.TextSize = 12
		d.TextWrapped = true
		d.TextXAlignment = Enum.TextXAlignment.Left
		d.Text = description
		d.Parent = card
		descLbl = d
	end

	local body = Instance.new("Frame")
	body.Name = "CardBody"
	body.LayoutOrder = 3
	body.AutomaticSize = Enum.AutomaticSize.Y
	body.Size = UDim2.new(1, 0, 0, 0)
	body.BackgroundTransparency = 1
	body.Parent = card

	local bodyList = Instance.new("UIListLayout")
	bodyList.Padding = UDim.new(0, 10)
	bodyList.SortOrder = Enum.SortOrder.LayoutOrder
	bodyList.Parent = body

	maid:Give(tm:Subscribe(function(t)
		applyGlass(card, t, 1, 0.02)
		if titleLbl then
			titleLbl.TextColor3 = t.Palette.TextPrimary
		end
		if descLbl then
			descLbl.TextColor3 = t.Palette.TextSecondary
		end
	end))

	return card, body
end

function Components.CreateButton(
	parent: Instance,
	text: string,
	variant: "primary" | "secondary" | "danger",
	tm: any,
	maid: any,
	onClick: (() -> ())?,
	disabled: boolean?
)
	local isDisabled = disabled == true
	local btn = Instance.new("TextButton")
	btn.Name = "Button_" .. text
	btn.Size = UDim2.new(1, 0, 0, 38)
	btn.AutoButtonColor = false
	btn.Font = Enum.Font.GothamSemiBold
	btn.TextSize = 13
	btn.Text = text
	btn.Active = not isDisabled
	btn.Parent = parent

	local function getColors(t: any)
		if variant == "primary" then
			return t.Palette.Accent, Color3.fromRGB(12, 16, 22), 0.1
		elseif variant == "danger" then
			return t.Palette.Danger, Color3.new(1, 1, 1), 0.15
		else
			return t.Palette.CardHover, t.Palette.TextPrimary, t:GetPanelTransparency(-0.02)
		end
	end

	local function refresh(t: any)
		local bg, fg, trans = getColors(t)
		btn.BackgroundColor3 = bg
		btn.TextColor3 = fg
		btn.BackgroundTransparency = isDisabled and 0.65 or trans
		btn.TextTransparency = isDisabled and 0.45 or 0

		local corner = btn:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
		corner.CornerRadius = t:GetRadius(0.8)
		corner.Parent = btn

		local stroke = btn:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
		stroke.Thickness = 1
		stroke.Color = variant == "primary" and t.Palette.Accent or t.Palette.Stroke
		stroke.Transparency = variant == "primary" and 0.4 or t.Palette.StrokeTransparency
		stroke.Parent = btn
	end

	maid:Give(tm:Subscribe(refresh))

	maid:Give(btn.MouseEnter:Connect(function()
		if isDisabled then return end
		local _, _, baseTrans = getColors(tm)
		TweenUtil.Play(btn, 0.15, { BackgroundTransparency = math.max(0, baseTrans - 0.08) }, tm.State.ReducedMotion)
	end))

	maid:Give(btn.MouseLeave:Connect(function()
		if isDisabled then return end
		local _, _, baseTrans = getColors(tm)
		TweenUtil.Play(btn, 0.15, { BackgroundTransparency = baseTrans }, tm.State.ReducedMotion)
	end))

	maid:Give(btn.MouseButton1Down:Connect(function()
		if isDisabled then return end
		TweenUtil.Play(btn, 0.08, { TextTransparency = 0.25 }, tm.State.ReducedMotion)
	end))

	maid:Give(btn.MouseButton1Up:Connect(function()
		if isDisabled then return end
		TweenUtil.Play(btn, 0.12, { TextTransparency = 0 }, tm.State.ReducedMotion)
	end))

	maid:Give(btn.Activated:Connect(function()
		if isDisabled then return end
		if onClick then
			onClick()
		end
	end))

	return {
		Instance = btn,
		SetDisabled = function(val: boolean)
			isDisabled = val
			btn.Active = not val
			refresh(tm)
		end,
	}
end

function Components.CreateToggle(
	parent: Instance,
	label: string,
	sublabel: string?,
	initial: boolean,
	tm: any,
	maid: any,
	onChanged: ((boolean) -> ())?,
	disabled: boolean?
)
	local state = initial
	local isDisabled = disabled == true

	local row = Instance.new("TextButton")
	row.Name = "Toggle_" .. label
	row.Size = UDim2.new(1, 0, 0, sublabel and 48 or 38)
	row.BackgroundTransparency = 1
	row.Text = ""
	row.AutoButtonColor = false
	row.Active = not isDisabled
	row.Parent = parent

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Size = UDim2.new(1, -60, 0, 20)
	titleLbl.Position = UDim2.fromOffset(0, sublabel and 4 or 9)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.GothamMedium
	titleLbl.TextSize = 13
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.Text = label
	titleLbl.Parent = row

	local subLbl: TextLabel? = nil
	if sublabel then
		local s = Instance.new("TextLabel")
		s.Size = UDim2.new(1, -60, 0, 16)
		s.Position = UDim2.fromOffset(0, 25)
		s.BackgroundTransparency = 1
		s.Font = Enum.Font.Gotham
		s.TextSize = 11
		s.TextXAlignment = Enum.TextXAlignment.Left
		s.Text = sublabel
		s.Parent = row
		subLbl = s
	end

	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(1, 0.5)
	track.Position = UDim2.new(1, 0, 0.5, 0)
	track.Size = UDim2.fromOffset(44, 24)
	track.Parent = row

	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(1, 0)
	trackCorner.Parent = track

	local trackStroke = Instance.new("UIStroke")
	trackStroke.Thickness = 1
	trackStroke.Parent = track

	local knob = Instance.new("Frame")
	knob.AnchorPoint = Vector2.new(0, 0.5)
	knob.Size = UDim2.fromOffset(18, 18)
	knob.Position = state and UDim2.new(0, 23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	knob.Parent = track

	local knobCorner = Instance.new("UICorner")
	knobCorner.CornerRadius = UDim.new(1, 0)
	knobCorner.Parent = knob

	local function render(t: any, animate: boolean)
		titleLbl.TextColor3 = isDisabled and t.Palette.TextMuted or t.Palette.TextPrimary
		if subLbl then
			subLbl.TextColor3 = t.Palette.TextMuted
		end
		local targetBg = state and t.Palette.Accent or t.Palette.CardHover
		local targetPos = state and UDim2.new(0, 23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
		trackStroke.Color = state and t.Palette.Accent or t.Palette.Stroke
		trackStroke.Transparency = state and 0.3 or t.Palette.StrokeTransparency
		track.BackgroundTransparency = isDisabled and 0.65 or 0.15

		if animate then
			TweenUtil.Play(track, 0.18, { BackgroundColor3 = targetBg }, t.State.ReducedMotion)
			TweenUtil.Play(knob, 0.18, { Position = targetPos }, t.State.ReducedMotion)
		else
			track.BackgroundColor3 = targetBg
			knob.Position = targetPos
		end
	end

	maid:Give(tm:Subscribe(function(t)
		render(t, false)
	end))

	maid:Give(row.Activated:Connect(function()
		if isDisabled then return end
		state = not state
		render(tm, true)
		if onChanged then
			onChanged(state)
		end
	end))

	return {
		SetValue = function(val: boolean, silent: boolean?)
			state = val
			render(tm, true)
			if not silent and onChanged then
				onChanged(state)
			end
		end,
		GetValue = function()
			return state
		end,
	}
end

function Components.CreateSlider(
	parent: Instance,
	label: string,
	minVal: number,
	maxVal: number,
	initial: number,
	step: number,
	suffix: string,
	tm: any,
	maid: any,
	onChanged: ((number) -> ())?
)
	local value = math.clamp(initial, minVal, maxVal)
	local dragging = false

	local container = Instance.new("Frame")
	container.Name = "Slider_" .. label
	container.Size = UDim2.new(1, 0, 0, 48)
	container.BackgroundTransparency = 1
	container.Parent = parent

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Size = UDim2.new(0.7, 0, 0, 18)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.GothamMedium
	titleLbl.TextSize = 13
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.Text = label
	titleLbl.Parent = container

	local valLbl = Instance.new("TextLabel")
	valLbl.Size = UDim2.new(0.3, 0, 0, 18)
	valLbl.Position = UDim2.fromScale(0.7, 0)
	valLbl.BackgroundTransparency = 1
	valLbl.Font = Enum.Font.GothamSemiBold
	valLbl.TextSize = 12
	valLbl.TextXAlignment = Enum.TextXAlignment.Right
	valLbl.Parent = container

	local hitArea = Instance.new("TextButton")
	hitArea.Position = UDim2.fromOffset(0, 22)
	hitArea.Size = UDim2.new(1, 0, 0, 24)
	hitArea.BackgroundTransparency = 1
	hitArea.Text = ""
	hitArea.AutoButtonColor = false
	hitArea.Parent = container

	local rail = Instance.new("Frame")
	rail.AnchorPoint = Vector2.new(0, 0.5)
	rail.Position = UDim2.fromScale(0, 0.5)
	rail.Size = UDim2.new(1, 0, 0, 6)
	rail.Parent = hitArea

	local railCorner = Instance.new("UICorner")
	railCorner.CornerRadius = UDim.new(1, 0)
	railCorner.Parent = rail

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = rail

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(1, 0)
	fillCorner.Parent = fill

	local thumb = Instance.new("Frame")
	thumb.AnchorPoint = Vector2.new(0.5, 0.5)
	thumb.Position = UDim2.fromScale(0, 0.5)
	thumb.Size = UDim2.fromOffset(16, 16)
	thumb.BackgroundColor3 = Color3.new(1, 1, 1)
	thumb.Parent = rail

	local thumbCorner = Instance.new("UICorner")
	thumbCorner.CornerRadius = UDim.new(1, 0)
	thumbCorner.Parent = thumb

	local function formatVal(v: number): string
		if step < 1 then
			return string.format("%.2f%s", v, suffix)
		end
		return string.format("%d%s", math.round(v), suffix)
	end

	local function updateVisuals()
		local alpha = (value - minVal) / math.max(0.0001, maxVal - minVal)
		fill.Size = UDim2.fromScale(alpha, 1)
		thumb.Position = UDim2.fromScale(alpha, 0.5)
		valLbl.Text = formatVal(value)
	end

	local function setFromScreenX(screenX: number)
		local absPos = rail.AbsolutePosition.X
		local absSize = math.max(1, rail.AbsoluteSize.X)
		local alpha = math.clamp((screenX - absPos) / absSize, 0, 1)
		local raw = minVal + alpha * (maxVal - minVal)
		local snapped = math.clamp(math.round(raw / step) * step, minVal, maxVal)
		if math.abs(snapped - value) >= step * 0.49 then
			value = snapped
			updateVisuals()
			if onChanged then
				onChanged(value)
			end
		end
	end

	maid:Give(tm:Subscribe(function(t)
		titleLbl.TextColor3 = t.Palette.TextPrimary
		valLbl.TextColor3 = t.Palette.Accent
		rail.BackgroundColor3 = t.Palette.CardHover
		fill.BackgroundColor3 = t.Palette.Accent
	end))

	maid:Give(hitArea.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromScreenX(input.Position.X)
		end
	end))

	maid:Give(UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromScreenX(input.Position.X)
		end
	end))

	maid:Give(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))

	updateVisuals()
	return {
		SetValue = function(v: number)
			value = math.clamp(v, minVal, maxVal)
			updateVisuals()
		end,
	}
end

function Components.CreateDropdown(
	parent: Instance,
	label: string,
	options: { string },
	initialIndex: number,
	tm: any,
	maid: any,
	onSelected: ((string, number) -> ())?
)
	local selectedIdx = math.clamp(initialIndex, 1, math.max(1, #options))
	local open = false

	local wrapper = Instance.new("Frame")
	wrapper.Name = "Dropdown_" .. label
	wrapper.AutomaticSize = Enum.AutomaticSize.Y
	wrapper.Size = UDim2.new(1, 0, 0, 0)
	wrapper.BackgroundTransparency = 1
	wrapper.Parent = parent

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 6)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = wrapper

	local lbl = Instance.new("TextLabel")
	lbl.LayoutOrder = 1
	lbl.Size = UDim2.new(1, 0, 0, 18)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Text = label
	lbl.Parent = wrapper

	local header = Instance.new("TextButton")
	header.LayoutOrder = 2
	header.Size = UDim2.new(1, 0, 0, 38)
	header.AutoButtonColor = false
	header.Text = ""
	header.Parent = wrapper
	applyGlass(header, tm, 0.8, -0.02)

	local selText = Instance.new("TextLabel")
	selText.Position = UDim2.fromOffset(12, 0)
	selText.Size = UDim2.new(1, -38, 1, 0)
	selText.BackgroundTransparency = 1
	selText.Font = Enum.Font.Gotham
	selText.TextSize = 13
	selText.TextXAlignment = Enum.TextXAlignment.Left
	selText.Text = options[selectedIdx] or "Select..."
	selText.Parent = header

	local chevron = Instance.new("TextLabel")
	chevron.AnchorPoint = Vector2.new(1, 0.5)
	chevron.Position = UDim2.new(1, -12, 0.5, 0)
	chevron.Size = UDim2.fromOffset(18, 18)
	chevron.BackgroundTransparency = 1
	chevron.Font = Enum.Font.GothamBold
	chevron.TextSize = 14
	chevron.Text = Icons.GetGlyph("chevronDown")
	chevron.Parent = header

	local menu = Instance.new("Frame")
	menu.LayoutOrder = 3
	menu.Visible = false
	menu.AutomaticSize = Enum.AutomaticSize.Y
	menu.Size = UDim2.new(1, 0, 0, 0)
	menu.Parent = wrapper
	applyGlass(menu, tm, 0.8, -0.04)

	local menuPad = Instance.new("UIPadding")
	menuPad.PaddingTop = UDim.new(0, 4)
	menuPad.PaddingBottom = UDim.new(0, 4)
	menuPad.PaddingLeft = UDim.new(0, 4)
	menuPad.PaddingRight = UDim.new(0, 4)
	menuPad.Parent = menu

	local menuList = Instance.new("UIListLayout")
	menuList.Padding = UDim.new(0, 2)
	menuList.Parent = menu

	local itemButtons: { TextButton } = {}
	for idx, opt in ipairs(options) do
		local item = Instance.new("TextButton")
		item.Size = UDim2.new(1, 0, 0, 34)
		item.AutoButtonColor = false
		item.Font = Enum.Font.Gotham
		item.TextSize = 13
		item.TextXAlignment = Enum.TextXAlignment.Left
		item.Text = "   " .. opt
		item.Parent = menu

		local c = Instance.new("UICorner")
		c.CornerRadius = tm:GetRadius(0.6)
		c.Parent = item

		maid:Give(item.Activated:Connect(function()
			selectedIdx = idx
			selText.Text = opt
			open = false
			menu.Visible = false
			chevron.Rotation = 0
			for i, b in ipairs(itemButtons) do
				b.BackgroundTransparency = (i == selectedIdx) and 0.72 or 1
			end
			if onSelected then
				onSelected(opt, idx)
			end
		end))

		table.insert(itemButtons, item)
	end

	maid:Give(tm:Subscribe(function(t)
		lbl.TextColor3 = t.Palette.TextPrimary
		selText.TextColor3 = t.Palette.TextPrimary
		chevron.TextColor3 = t.Palette.TextSecondary
		applyGlass(header, t, 0.8, -0.02)
		applyGlass(menu, t, 0.8, -0.04)
		for i, b in ipairs(itemButtons) do
			b.BackgroundColor3 = t.Palette.Accent
			b.TextColor3 = (i == selectedIdx) and t.Palette.Accent or t.Palette.TextSecondary
			b.BackgroundTransparency = (i == selectedIdx) and 0.82 or 1
		end
	end))

	maid:Give(header.Activated:Connect(function()
		open = not open
		menu.Visible = open
		chevron.Rotation = open and 180 or 0
	end))

	return wrapper
end

function Components.CreateSearchBox(parent: Instance, placeholder: string, tm: any, maid: any, onQuery: (string) -> ())
	local boxWrap = Instance.new("Frame")
	boxWrap.Name = "SearchBox"
	boxWrap.Size = UDim2.new(1, 0, 0, 38)
	boxWrap.Parent = parent
	applyGlass(boxWrap, tm, 0.8, -0.02)

	local icon = Instance.new("TextLabel")
	icon.Position = UDim2.fromOffset(12, 0)
	icon.Size = UDim2.fromOffset(20, 38)
	icon.BackgroundTransparency = 1
	icon.Font = Enum.Font.GothamBold
	icon.TextSize = 14
	icon.Text = Icons.GetGlyph("search")
	icon.Parent = boxWrap

	local tb = Instance.new("TextBox")
	tb.Position = UDim2.fromOffset(34, 0)
	tb.Size = UDim2.new(1, -44, 1, 0)
	tb.BackgroundTransparency = 1
	tb.ClearTextOnFocus = false
	tb.Font = Enum.Font.Gotham
	tb.TextSize = 13
	tb.TextXAlignment = Enum.TextXAlignment.Left
	tb.PlaceholderText = placeholder
	tb.Text = ""
	tb.Parent = boxWrap

	maid:Give(tm:Subscribe(function(t)
		applyGlass(boxWrap, t, 0.8, -0.02)
		icon.TextColor3 = t.Palette.TextMuted
		tb.TextColor3 = t.Palette.TextPrimary
		tb.PlaceholderColor3 = t.Palette.TextMuted
	end))

	maid:Give(tb:GetPropertyChangedSignal("Text"):Connect(function()
		onQuery(tb.Text)
	end))

	return boxWrap
end

function Components.CreateSegmentedTabs(
	parent: Instance,
	tabs: { string },
	tm: any,
	maid: any,
	onChanged: (string, number) -> ()
)
	local activeIdx = 1
	local bar = Instance.new("Frame")
	bar.Name = "SegmentedTabs"
	bar.Size = UDim2.new(1, 0, 0, 38)
	bar.Parent = parent
	applyGlass(bar, tm, 0.8, 0.04)

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.PaddingLeft = UDim.new(0, 4)
	pad.PaddingRight = UDim.new(0, 4)
	pad.Parent = bar

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 4)
	layout.Parent = bar

	local btns: { TextButton } = {}
	for i, name in ipairs(tabs) do
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1 / #tabs, -3, 1, 0)
		b.AutoButtonColor = false
		b.Font = Enum.Font.GothamSemiBold
		b.TextSize = 12
		b.Text = name
		b.Parent = bar

		local c = Instance.new("UICorner")
		c.CornerRadius = tm:GetRadius(0.65)
		c.Parent = b

		maid:Give(b.Activated:Connect(function()
			activeIdx = i
			for idx, other in ipairs(btns) do
				other.BackgroundTransparency = (idx == activeIdx) and 0.15 or 1
				other.TextColor3 = (idx == activeIdx) and Color3.fromRGB(12, 16, 22) or tm.Palette.TextSecondary
			end
			onChanged(name, i)
		end))
		table.insert(btns, b)
	end

	maid:Give(tm:Subscribe(function(t)
		applyGlass(bar, t, 0.8, 0.04)
		for idx, b in ipairs(btns) do
			b.BackgroundColor3 = t.Palette.Accent
			b.BackgroundTransparency = (idx == activeIdx) and 0.15 or 1
			b.TextColor3 = (idx == activeIdx) and Color3.fromRGB(12, 16, 22) or t.Palette.TextSecondary
		end
	end))

	return bar
end

function Components.CreateToastManager(overlayParent: Instance, tm: any, maid: any)
	local stack = Instance.new("Frame")
	stack.Name = "ToastContainer"
	stack.AnchorPoint = Vector2.new(1, 1)
	stack.Position = UDim2.new(1, -16, 1, -16)
	stack.Size = UDim2.fromOffset(290, 260)
	stack.BackgroundTransparency = 1
	stack.ZIndex = 40
	stack.Parent = overlayParent

	local list = Instance.new("UIListLayout")
	list.VerticalAlignment = Enum.VerticalAlignment.Bottom
	list.HorizontalAlignment = Enum.HorizontalAlignment.Right
	list.Padding = UDim.new(0, 8)
	list.Parent = stack

	local function push(title: string, message: string, kind: "info" | "success" | "warning" | "error"?)
		local toast = Instance.new("Frame")
		toast.Size = UDim2.new(1, 0, 0, 58)
		toast.ZIndex = 41
		toast.Parent = stack
		applyGlass(toast, tm, 0.85, -0.06)

		local accentBar = Instance.new("Frame")
		accentBar.Size = UDim2.new(0, 4, 1, -14)
		accentBar.Position = UDim2.fromOffset(7, 7)
		accentBar.ZIndex = 42
		accentBar.Parent = toast

		local barColor = tm.Palette.Accent
		if kind == "success" then barColor = tm.Palette.Success
		elseif kind == "warning" then barColor = tm.Palette.Warning
		elseif kind == "error" then barColor = tm.Palette.Danger end
		accentBar.BackgroundColor3 = barColor

		local barCorner = Instance.new("UICorner")
		barCorner.CornerRadius = UDim.new(1, 0)
		barCorner.Parent = accentBar

		local tLbl = Instance.new("TextLabel")
		tLbl.Position = UDim2.fromOffset(18, 8)
		tLbl.Size = UDim2.new(1, -26, 0, 18)
		tLbl.BackgroundTransparency = 1
		tLbl.Font = Enum.Font.GothamBold
		tLbl.TextSize = 12
		tLbl.TextXAlignment = Enum.TextXAlignment.Left
		tLbl.TextColor3 = tm.Palette.TextPrimary
		tLbl.Text = title
		tLbl.ZIndex = 42
		tLbl.Parent = toast

		local mLbl = Instance.new("TextLabel")
		mLbl.Position = UDim2.fromOffset(18, 26)
		mLbl.Size = UDim2.new(1, -26, 0, 26)
		mLbl.BackgroundTransparency = 1
		mLbl.Font = Enum.Font.Gotham
		mLbl.TextSize = 11
		mLbl.TextWrapped = true
		mLbl.TextXAlignment = Enum.TextXAlignment.Left
		mLbl.TextColor3 = tm.Palette.TextSecondary
		mLbl.Text = message
		mLbl.ZIndex = 42
		mLbl.Parent = toast

		task.delay(3.2, function()
			if toast and toast.Parent then
				TweenUtil.Play(toast, 0.25, { BackgroundTransparency = 1 }, tm.State.ReducedMotion)
				task.wait(0.26)
				if toast then
					toast:Destroy()
				end
			end
		end)
	end

	maid:Give(stack)
	return { Push = push }
end

function Components.ShowConfirmDialog(
	overlayParent: Instance,
	title: string,
	bodyText: string,
	tm: any,
	onConfirm: () -> ()
)
	local backdrop = Instance.new("TextButton")
	backdrop.Name = "ConfirmBackdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
	backdrop.BackgroundTransparency = 0.45
	backdrop.Text = ""
	backdrop.AutoButtonColor = false
	backdrop.ZIndex = 50
	backdrop.Parent = overlayParent

	local modal = Instance.new("Frame")
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.Position = UDim2.fromScale(0.5, 0.5)
	modal.Size = UDim2.fromOffset(320, 174)
	modal.ZIndex = 51
	modal.Parent = backdrop
	applyGlass(modal, tm, 1.1, -0.08)

	local tLbl = Instance.new("TextLabel")
	tLbl.Position = UDim2.fromOffset(18, 16)
	tLbl.Size = UDim2.new(1, -36, 0, 22)
	tLbl.BackgroundTransparency = 1
	tLbl.Font = Enum.Font.GothamBold
	tLbl.TextSize = 15
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.TextColor3 = tm.Palette.TextPrimary
	tLbl.Text = title
	tLbl.ZIndex = 52
	tLbl.Parent = modal

	local bLbl = Instance.new("TextLabel")
	bLbl.Position = UDim2.fromOffset(18, 44)
	bLbl.Size = UDim2.new(1, -36, 0, 62)
	bLbl.BackgroundTransparency = 1
	bLbl.Font = Enum.Font.Gotham
	bLbl.TextSize = 12
	bLbl.TextWrapped = true
	bLbl.TextXAlignment = Enum.TextXAlignment.Left
	bLbl.TextYAlignment = Enum.TextYAlignment.Top
	bLbl.TextColor3 = tm.Palette.TextSecondary
	bLbl.Text = bodyText
	bLbl.ZIndex = 52
	bLbl.Parent = modal

	local cancelBtn = Instance.new("TextButton")
	cancelBtn.Position = UDim2.new(0, 18, 1, -52)
	cancelBtn.Size = UDim2.new(0.5, -24, 0, 36)
	cancelBtn.Font = Enum.Font.GothamSemiBold
	cancelBtn.TextSize = 12
	cancelBtn.Text = "Cancel"
	cancelBtn.TextColor3 = tm.Palette.TextPrimary
	cancelBtn.ZIndex = 52
	cancelBtn.Parent = modal
	applyGlass(cancelBtn, tm, 0.75, 0)

	local okBtn = Instance.new("TextButton")
	okBtn.Position = UDim2.new(0.5, 6, 1, -52)
	okBtn.Size = UDim2.new(0.5, -24, 0, 36)
	okBtn.BackgroundColor3 = tm.Palette.Accent
	okBtn.Font = Enum.Font.GothamBold
	okBtn.TextSize = 12
	okBtn.Text = "Confirm"
	okBtn.TextColor3 = Color3.fromRGB(12, 16, 22)
	okBtn.ZIndex = 52
	okBtn.Parent = modal

	local okCorner = Instance.new("UICorner")
	okCorner.CornerRadius = tm:GetRadius(0.75)
	okCorner.Parent = okBtn

	local function close()
		if backdrop then
			backdrop:Destroy()
		end
	end

	cancelBtn.Activated:Connect(close)
	backdrop.Activated:Connect(close)
	okBtn.Activated:Connect(function()
		close()
		onConfirm()
	end)
end

return Components

]===])

makeModule(rootFolder, 'WallpaperEngine', [===[
--!strict
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(script.Parent.Config)
local Maid = require(script.Parent.Maid)
local TweenUtil = require(script.Parent.TweenUtil)

local WallpaperEngine = {}
WallpaperEngine.__index = WallpaperEngine

function WallpaperEngine.new(parent: Instance, themeManager: any)
	local self = setmetatable({
		_maid = Maid.new(),
		_tm = themeManager,
		_time = 0,
		_pointerOffset = Vector2.zero,
		_particles = {} :: { Frame },
	}, WallpaperEngine)

	local root = Instance.new("Frame")
	root.Name = "WallpaperStage"
	root.Size = UDim2.fromScale(1, 1)
	root.ClipsDescendants = true
	root.BackgroundColor3 = themeManager.Palette.BaseBg
	root.ZIndex = 1
	root.Parent = parent
	self.Root = root

	local corner = Instance.new("UICorner")
	corner.CornerRadius = themeManager:GetRadius(1.2)
	corner.Parent = root

	self._layerA = self:_createImageLayer(root, "LayerA", 1)
	self._layerB = self:_createImageLayer(root, "LayerB", 2)
	self._activeLayer = self._layerA
	self._inactiveLayer = self._layerB

	local glow = Instance.new("Frame")
	glow.Name = "AmbientLighting"
	glow.Size = UDim2.fromScale(1.3, 1.3)
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.25, 0.2)
	glow.BackgroundColor3 = themeManager.Palette.Accent
	glow.BackgroundTransparency = 0.88
	glow.ZIndex = 3
	glow.Parent = root
	self._glow = glow

	local glowGrad = Instance.new("UIGradient")
	glowGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.6, 0.85),
		NumberSequenceKeypoint.new(1, 1),
	})
	glowGrad.Parent = glow

	local particleLayer = Instance.new("Frame")
	particleLayer.Name = "Particles"
	particleLayer.Size = UDim2.fromScale(1, 1)
	particleLayer.BackgroundTransparency = 1
	particleLayer.ZIndex = 4
	particleLayer.Parent = root
	self._particleLayer = particleLayer
	self:_initParticles(14)

	local scrim = Instance.new("Frame")
	scrim.Name = "ReadabilityOverlay"
	scrim.Size = UDim2.fromScale(1, 1)
	scrim.BackgroundColor3 = themeManager.Palette.BaseBg
	scrim.BackgroundTransparency = 1 - themeManager.State.OverlayDarkness
	scrim.ZIndex = 5
	scrim.Parent = root
	self._scrim = scrim

	local scrimGrad = Instance.new("UIGradient")
	scrimGrad.Rotation = 90
	scrimGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(0.55, 0.1),
		NumberSequenceKeypoint.new(1, 0),
	})
	scrimGrad.Parent = scrim

	self:SetWallpaper(themeManager.State.WallpaperId, true)
	self:_bindEvents()

	return self
end

function WallpaperEngine:_createImageLayer(parent: Instance, name: string, zIndex: number): ImageLabel
	local img = Instance.new("ImageLabel")
	img.Name = name
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.Size = UDim2.fromScale(1.12, 1.12)
	img.ScaleType = Enum.ScaleType.Crop
	img.BackgroundTransparency = 0
	img.ImageTransparency = 1
	img.ZIndex = zIndex
	img.Parent = parent

	local grad = Instance.new("UIGradient")
	grad.Name = "FallbackGradient"
	grad.Rotation = 135
	grad.Parent = img

	return img
end

function WallpaperEngine:_applyWallpaperData(layer: ImageLabel, wp: any)
	local grad = layer:FindFirstChild("FallbackGradient") :: UIGradient?
	if grad then
		grad.Color = ColorSequence.new(wp.FallbackTop, wp.FallbackBottom)
	end
	layer.BackgroundColor3 = wp.FallbackTop
	if wp.AssetId and wp.AssetId ~= "" and wp.AssetId ~= "rbxassetid://0" then
		layer.Image = wp.AssetId
	else
		layer.Image = ""
	end
end

function WallpaperEngine:SetWallpaper(wallpaperId: string, instant: boolean?)
	local chosen = Config.Wallpapers[1]
	for _, wp in ipairs(Config.Wallpapers) do
		if wp.Id == wallpaperId then
			chosen = wp
			break
		end
	end

	local nextLayer = self._inactiveLayer
	local prevLayer = self._activeLayer
	self:_applyWallpaperData(nextLayer, chosen)

	local reduced = self._tm.State.ReducedMotion or self._tm.State.PerformanceMode or instant
	local dur = reduced and 0 or 0.65

	nextLayer.ImageTransparency = 1
	nextLayer.BackgroundTransparency = 1
	TweenUtil.Play(nextLayer, dur, { ImageTransparency = 0, BackgroundTransparency = 0 }, reduced)
	TweenUtil.Play(prevLayer, dur, { ImageTransparency = 1, BackgroundTransparency = 1 }, reduced)

	self._activeLayer = nextLayer
	self._inactiveLayer = prevLayer
end

function WallpaperEngine:_initParticles(count: number)
	for i = 1, count do
		local dot = Instance.new("Frame")
		dot.Name = "Mote_" .. i
		local sz = math.random(2, 4)
		dot.Size = UDim2.fromOffset(sz, sz)
		dot.Position = UDim2.fromScale(math.random(), math.random())
		dot.BackgroundColor3 = self._tm.Palette.Accent
		dot.BackgroundTransparency = math.random(55, 82) / 100
		dot.Parent = self._particleLayer

		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = dot

		dot:SetAttribute("SpeedY", 0.015 + math.random() * 0.025)
		dot:SetAttribute("DriftPhase", math.random() * math.pi * 2)
		table.insert(self._particles, dot)
	end
end

function WallpaperEngine:_bindEvents()
	self._maid:Give(self._tm:Subscribe(function(tm)
		local corner = self.Root:FindFirstChildOfClass("UICorner")
		if corner then
			corner.CornerRadius = tm:GetRadius(1.2)
		end
		self._scrim.BackgroundColor3 = tm.Palette.BaseBg
		self._scrim.BackgroundTransparency = 1 - tm.State.OverlayDarkness
		self._glow.BackgroundColor3 = tm.Palette.Accent
		self._particleLayer.Visible = tm.State.ParticlesEnabled and not tm.State.PerformanceMode and not tm.State.ReducedMotion
		for _, dot in ipairs(self._particles) do
			dot.BackgroundColor3 = tm.Palette.Accent
		end
	end))

	self._maid:Give(UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			local cam = workspace.CurrentCamera
			local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
			if vp.X > 0 and vp.Y > 0 then
				local nx = (input.Position.X / vp.X) - 0.5
				local ny = (input.Position.Y / vp.Y) - 0.5
				self._pointerOffset = Vector2.new(nx, ny)
			end
		end
	end))

	self._maid:Give(RunService.RenderStepped:Connect(function(dt: number)
		local state = self._tm.State
		if state.PerformanceMode or state.ReducedMotion then
			self._activeLayer.Size = UDim2.fromScale(1.04, 1.04)
			self._activeLayer.Position = UDim2.fromScale(0.5, 0.5)
			return
		end

		self._time += dt
		local zoom = 1.10 + math.sin(self._time * 0.22) * 0.035
		local panX = math.cos(self._time * 0.16) * 0.014
		local panY = math.sin(self._time * 0.19) * 0.014

		if state.ParallaxEnabled then
			panX -= self._pointerOffset.X * 0.025
			panY -= self._pointerOffset.Y * 0.025
		end

		self._activeLayer.Size = UDim2.fromScale(zoom, zoom)
		self._activeLayer.Position = UDim2.fromScale(0.5 + panX, 0.5 + panY)

		if state.ParticlesEnabled then
			for _, dot in ipairs(self._particles) do
				local speedY = dot:GetAttribute("SpeedY") :: number
				local phase = dot:GetAttribute("DriftPhase") :: number
				local curY = dot.Position.Y.Scale - speedY * dt
				if curY < -0.05 then
					curY = 1.05
				end
				local curX = (dot.Position.X.Scale + math.sin(self._time * 0.8 + phase) * 0.008 * dt) % 1
				dot.Position = UDim2.fromScale(curX, curY)
			end
		end
	end))
end

function WallpaperEngine:Destroy()
	self._maid:Destroy()
end

return WallpaperEngine

]===])

makeModule(rootFolder, 'FloatingWidget', [===[
--!strict
local UserInputService = game:GetService("UserInputService")
local Maid = require(script.Parent.Maid)
local TweenUtil = require(script.Parent.TweenUtil)
local Icons = require(script.Parent.Icons)

local FloatingWidget = {}
FloatingWidget.__index = FloatingWidget

function FloatingWidget.new(screenGui: ScreenGui, tm: any, onToggleMainWindow: () -> (), toast: any)
	local self = setmetatable({
		_maid = Maid.new(),
		_tm = tm,
		_expanded = false,
		_pulseCount = 0,
	}, FloatingWidget)

	local pill = Instance.new("Frame")
	pill.Name = "EtherealFloatingPill"
	pill.Position = UDim2.new(0, 20, 0.5, -24)
	pill.Size = UDim2.fromOffset(156, 46)
	pill.ClipsDescendants = true
	pill.ZIndex = 30
	pill.Parent = screenGui
	self.Root = pill

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 23)
	corner.Parent = pill

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1.2
	stroke.Transparency = 0.45
	stroke.Parent = pill

	local header = Instance.new("TextButton")
	header.Name = "DragHeader"
	header.Size = UDim2.new(1, 0, 0, 46)
	header.BackgroundTransparency = 1
	header.Text = ""
	header.AutoButtonColor = false
	header.ZIndex = 31
	header.Parent = pill

	local emblem = Icons.CreateEmblem(header, 28, tm, self._maid)
	emblem.Position = UDim2.fromOffset(9, 9)
	emblem.ZIndex = 32

	local title = Instance.new("TextLabel")
	title.Position = UDim2.fromOffset(44, 0)
	title.Size = UDim2.new(1, -78, 1, 0)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextSize = 12
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "ETHEREAL"
	title.ZIndex = 32
	title.Parent = header

	local expandBtn = Instance.new("TextButton")
	expandBtn.AnchorPoint = Vector2.new(1, 0.5)
	expandBtn.Position = UDim2.new(1, -10, 0.5, 0)
	expandBtn.Size = UDim2.fromOffset(26, 26)
	expandBtn.BackgroundTransparency = 0.75
	expandBtn.Font = Enum.Font.GothamBold
	expandBtn.TextSize = 13
	expandBtn.Text = "+"
	expandBtn.ZIndex = 33
	expandBtn.Parent = header

	local expCorner = Instance.new("UICorner")
	expCorner.CornerRadius = UDim.new(1, 0)
	expCorner.Parent = expandBtn

	local body = Instance.new("Frame")
	body.Position = UDim2.fromOffset(10, 48)
	body.Size = UDim2.new(1, -20, 0, 84)
	body.BackgroundTransparency = 1
	body.ZIndex = 32
	body.Parent = pill

	local action1 = Instance.new("TextButton")
	action1.Size = UDim2.new(1, 0, 0, 36)
	action1.Font = Enum.Font.GothamSemiBold
	action1.TextSize = 12
	action1.Text = "Toggle Hub Window"
	action1.ZIndex = 33
	action1.Parent = body

	local a1Corner = Instance.new("UICorner")
	a1Corner.CornerRadius = UDim.new(0, 10)
	a1Corner.Parent = action1

	local action2 = Instance.new("TextButton")
	action2.Position = UDim2.fromOffset(0, 42)
	action2.Size = UDim2.new(1, 0, 0, 36)
	action2.Font = Enum.Font.GothamSemiBold
	action2.TextSize = 12
	action2.Text = "Send Demo Ping (0)"
	action2.ZIndex = 33
	action2.Parent = body

	local a2Corner = Instance.new("UICorner")
	a2Corner.CornerRadius = UDim.new(0, 10)
	a2Corner.Parent = action2

	local dragging = false
	local dragStart = Vector2.zero
	local startPos = pill.Position

	self._maid:Give(header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = Vector2.new(input.Position.X, input.Position.Y)
			startPos = pill.Position
		end
	end))

	self._maid:Give(UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
			pill.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end))

	self._maid:Give(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))

	self._maid:Give(expandBtn.Activated:Connect(function()
		self._expanded = not self._expanded
		expandBtn.Text = self._expanded and "–" or "+"
		local targetSize = self._expanded and UDim2.fromOffset(196, 140) or UDim2.fromOffset(156, 46)
		local targetRadius = self._expanded and UDim.new(0, 16) or UDim.new(0, 23)
		TweenUtil.Play(pill, 0.22, { Size = targetSize }, tm.State.ReducedMotion)
		TweenUtil.Play(corner, 0.22, { CornerRadius = targetRadius }, tm.State.ReducedMotion)
	end))

	self._maid:Give(action1.Activated:Connect(function()
		onToggleMainWindow()
	end))

	self._maid:Give(action2.Activated:Connect(function()
		self._pulseCount += 1
		action2.Text = string.format("Send Demo Ping (%d)", self._pulseCount)
		toast.Push("Floating Widget", "Harmless UI ping #" .. self._pulseCount .. " dispatched.", "info")
	end))

	self._maid:Give(tm:Subscribe(function(t)
		pill.BackgroundColor3 = t.Palette.PanelBg
		pill.BackgroundTransparency = t:GetPanelTransparency(-0.04)
		stroke.Color = t.Palette.Accent
		title.TextColor3 = t.Palette.TextPrimary
		expandBtn.BackgroundColor3 = t.Palette.CardHover
		expandBtn.TextColor3 = t.Palette.TextPrimary
		action1.BackgroundColor3 = t.Palette.Accent
		action1.TextColor3 = Color3.fromRGB(12, 16, 22)
		action2.BackgroundColor3 = t.Palette.CardHover
		action2.TextColor3 = t.Palette.TextPrimary
	end))

	return self
end

function FloatingWidget:Destroy()
	self._maid:Destroy()
end

return FloatingWidget

]===])

makeModule(pagesFolder, 'HomePage', [===[
--!strict
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Config = require(script.Parent.Parent.Config)
local Components = require(script.Parent.Parent.Components)
local Icons = require(script.Parent.Parent.Icons)

local HomePage = {}

function HomePage.Build(parent: Instance, tm: any, maid: any, navigateTo: (string) -> (), toast: any)
	local localPlayer = Players.LocalPlayer
	local displayName = localPlayer and localPlayer.DisplayName or "Creator"

	local _, heroBody = Components.CreateCard(
		parent,
		"Welcome back, " .. displayName,
		"ETHEREAL HUB standalone liquid-glass interface shell. All metrics below use demonstration data for UI evaluation.",
		tm,
		maid
	)

	local quickRow = Instance.new("Frame")
	quickRow.Size = UDim2.new(1, 0, 0, 38)
	quickRow.BackgroundTransparency = 1
	quickRow.Parent = heroBody

	local qLayout = Instance.new("UIListLayout")
	qLayout.FillDirection = Enum.FillDirection.Horizontal
	qLayout.Padding = UDim.new(0, 8)
	qLayout.Parent = quickRow

	local btn1 = Components.CreateButton(quickRow, "Customize Look", "primary", tm, maid, function()
		navigateTo("customize")
	end)
	btn1.Instance.Size = UDim2.new(0.5, -4, 1, 0)

	local btn2 = Components.CreateButton(quickRow, "Explore Controls", "secondary", tm, maid, function()
		navigateTo("components")
	end)
	btn2.Instance.Size = UDim2.new(0.5, -4, 1, 0)

	Components.CreateSectionHeader(parent, "Workspace Overview", "Live mock telemetry & active configuration", tm, maid)

	local statsGrid = Instance.new("Frame")
	statsGrid.AutomaticSize = Enum.AutomaticSize.Y
	statsGrid.Size = UDim2.new(1, 0, 0, 0)
	statsGrid.BackgroundTransparency = 1
	statsGrid.Parent = parent

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.5, -5, 0, 74)
	grid.CellPadding = UDim2.fromOffset(10, 10)
	grid.Parent = statsGrid

	local metricCards = {
		{ Label = "Active Theme", Value = tm.Palette.Name, Tag = "Synced" },
		{ Label = "Wallpaper Scene", Value = "Cyan Neko", Tag = "Animated JPG" },
		{ Label = "Frame Budget", Value = "60.0 FPS", Tag = "Optimal" },
		{ Label = "Shell Version", Value = Config.AppInfo.Version, Tag = "Verified" },
	}

	local valueLabels: { [string]: TextLabel } = {}
	for _, item in ipairs(metricCards) do
		local tile = Instance.new("Frame")
		tile.BackgroundColor3 = tm.Palette.CardBg
		tile.BackgroundTransparency = tm:GetPanelTransparency(0.02)
		tile.Parent = statsGrid

		local c = Instance.new("UICorner")
		c.CornerRadius = tm:GetRadius(0.9)
		c.Parent = tile

		local s = Instance.new("UIStroke")
		s.Thickness = 1
		s.Color = tm.Palette.Stroke
		s.Transparency = tm.Palette.StrokeTransparency
		s.Parent = tile

		local kLbl = Instance.new("TextLabel")
		kLbl.Position = UDim2.fromOffset(12, 10)
		kLbl.Size = UDim2.new(1, -24, 0, 16)
		kLbl.BackgroundTransparency = 1
		kLbl.Font = Enum.Font.Gotham
		kLbl.TextSize = 11
		kLbl.TextXAlignment = Enum.TextXAlignment.Left
		kLbl.Text = item.Label
		kLbl.Parent = tile

		local vLbl = Instance.new("TextLabel")
		vLbl.Position = UDim2.fromOffset(12, 29)
		vLbl.Size = UDim2.new(1, -24, 0, 20)
		vLbl.BackgroundTransparency = 1
		vLbl.Font = Enum.Font.GothamBold
		vLbl.TextSize = 14
		vLbl.TextXAlignment = Enum.TextXAlignment.Left
		vLbl.Text = item.Value
		vLbl.Parent = tile
		valueLabels[item.Label] = vLbl

		local tagLbl = Instance.new("TextLabel")
		tagLbl.Position = UDim2.fromOffset(12, 50)
		tagLbl.Size = UDim2.new(1, -24, 0, 14)
		tagLbl.BackgroundTransparency = 1
		tagLbl.Font = Enum.Font.GothamMedium
		tagLbl.TextSize = 10
		tagLbl.TextXAlignment = Enum.TextXAlignment.Left
		tagLbl.Text = Icons.GetGlyph("sparkles") .. " " .. item.Tag
		tagLbl.Parent = tile

		maid:Give(tm:Subscribe(function(t)
			tile.BackgroundColor3 = t.Palette.CardBg
			tile.BackgroundTransparency = t:GetPanelTransparency(0.02)
			c.CornerRadius = t:GetRadius(0.9)
			s.Color = t.Palette.Stroke
			s.Transparency = t.Palette.StrokeTransparency
			kLbl.TextColor3 = t.Palette.TextSecondary
			vLbl.TextColor3 = t.Palette.TextPrimary
			tagLbl.TextColor3 = t.Palette.Accent
		end))
	end

	maid:Give(tm:Subscribe(function(t)
		if valueLabels["Active Theme"] then
			valueLabels["Active Theme"].Text = t.Palette.Name
		end
		for _, wp in ipairs(Config.Wallpapers) do
			if wp.Id == t.State.WallpaperId and valueLabels["Wallpaper Scene"] then
				valueLabels["Wallpaper Scene"].Text = wp.Name
			end
		end
	end))

	local _, activityBody = Components.CreateCard(parent, "Recent UI Activity", nil, tm, maid)
	local events = {
		"Initialized ThemeManager reactive palette pipeline",
		"Loaded 4 reference wallpaper definitions (JPG animated mode)",
		"Configured touch & safe-area responsive layout listeners",
	}
	for _, ev in ipairs(events) do
		local row = Instance.new("TextLabel")
		row.Size = UDim2.new(1, 0, 0, 18)
		row.BackgroundTransparency = 1
		row.Font = Enum.Font.Gotham
		row.TextSize = 12
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.Text = "•  " .. ev
		row.Parent = activityBody

		maid:Give(tm:Subscribe(function(t)
			row.TextColor3 = t.Palette.TextSecondary
		end))
	end

	local platform = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and "Mobile / Touch" or "Desktop / Hybrid"
	local insetTop = GuiService:GetGuiInset().Y
	local _, sysBody = Components.CreateCard(
		parent,
		"Environment Diagnostics",
		string.format("Input Profile: %s  •  Top Safe-Area Inset: %dpx  •  Build: %s", platform, math.round(insetTop), Config.AppInfo.Build),
		tm,
		maid
	)

	Components.CreateButton(sysBody, "Trigger Sample Toast Notification", "secondary", tm, maid, function()
		toast.Push("System Check", "All UI modules and event listeners are healthy.", "success")
	end)
end

return HomePage

]===])

makeModule(pagesFolder, 'ComponentsPage', [===[
--!strict
local Components = require(script.Parent.Parent.Components)
local Icons = require(script.Parent.Parent.Icons)

local ComponentsPage = {}

function ComponentsPage.Build(parent: Instance, overlayParent: Instance, tm: any, maid: any, toast: any)
	Components.CreateSectionHeader(
		parent,
		"Reusable Component Gallery",
		"Interactive controls with hover, pressed, disabled, loading, and modal states",
		tm,
		maid
	)

	local filterState = { Query = "", Category = "All" }
	local filterableCards: { { Frame: Frame, Keywords: string, Category: string } } = {}

	local function applyFilter()
		local q = string.lower(filterState.Query)
		for _, item in ipairs(filterableCards) do
			local catMatch = (filterState.Category == "All") or (item.Category == filterState.Category)
			local textMatch = (q == "") or (string.find(item.Keywords, q, 1, true) ~= nil)
			item.Frame.Visible = catMatch and textMatch
		end
	end

	Components.CreateSegmentedTabs(parent, { "All", "Inputs", "Feedback" }, tm, maid, function(tabName)
		filterState.Category = tabName
		applyFilter()
	end)

	Components.CreateSearchBox(parent, "Filter components (e.g. slider, modal, toggle)...", tm, maid, function(query)
		filterState.Query = query
		applyFilter()
	end)

	local inputCard, inputBody = Components.CreateCard(
		parent,
		"Interactive Controls",
		"Placeholder controls demonstrating smooth state transitions and touch targets.",
		tm,
		maid
	)
	table.insert(filterableCards, { Frame = inputCard, Keywords = "toggle slider dropdown switch input", Category = "Inputs" })

	Components.CreateToggle(inputBody, "Adaptive Glass Refraction", "Simulates layered specular borders", true, tm, maid, function(val)
		toast.Push("Control Updated", "Adaptive Glass set to " .. tostring(val), "info")
	end)

	Components.CreateToggle(inputBody, "Disabled Feature Example", "Demonstrates locked control styling", false, tm, maid, nil, true)

	Components.CreateSlider(inputBody, "Demo Threshold", 0, 100, 65, 5, "%", tm, maid, function() end)

	Components.CreateDropdown(inputBody, "Render Quality Preset", { "Ultra Glass", "Balanced", "Battery Saver" }, 1, tm, maid, function(opt)
		toast.Push("Preset Selected", "Switched preview preset to " .. opt, "info")
	end)

	local fbCard, fbBody = Components.CreateCard(
		parent,
		"Dialogs, Alerts & Button States",
		"Confirmation modals, error notifications, and disabled button demonstrations.",
		tm,
		maid
	)
	table.insert(filterableCards, { Frame = fbCard, Keywords = "modal dialog toast error button confirm", Category = "Feedback" })

	Components.CreateButton(fbBody, "Open Confirmation Dialog", "primary", tm, maid, function()
		Components.ShowConfirmDialog(
			overlayParent,
			"Confirm Demo Action",
			"This modal confirms a harmless UI demonstration state without modifying any gameplay data.",
			tm,
			function()
				toast.Push("Confirmed", "Confirmation dialog accepted.", "success")
			end
		)
	end)

	Components.CreateButton(fbBody, "Preview Error Notification", "danger", tm, maid, function()
		toast.Push("Simulated Error", "Example error toast for network or asset fallback states.", "error")
	end)

	Components.CreateButton(fbBody, "Disabled Action Button", "secondary", tm, maid, nil, true)

	local stateCard, stateBody = Components.CreateCard(
		parent,
		"Loading & Empty States",
		"Reusable placeholders for asynchronous feeds or empty search results.",
		tm,
		maid
	)
	table.insert(filterableCards, { Frame = stateCard, Keywords = "loading empty placeholder state", Category = "Feedback" })

	local emptyBox = Instance.new("Frame")
	emptyBox.Size = UDim2.new(1, 0, 0, 68)
	emptyBox.BackgroundColor3 = tm.Palette.PanelBg
	emptyBox.BackgroundTransparency = 0.45
	emptyBox.Parent = stateBody

	local ec = Instance.new("UICorner")
	ec.CornerRadius = tm:GetRadius(0.75)
	ec.Parent = emptyBox

	local emptyLbl = Instance.new("TextLabel")
	emptyLbl.Size = UDim2.new(1, -24, 1, 0)
	emptyLbl.Position = UDim2.fromOffset(12, 0)
	emptyLbl.BackgroundTransparency = 1
	emptyLbl.Font = Enum.Font.Gotham
	emptyLbl.TextSize = 12
	emptyLbl.TextWrapped = true
	emptyLbl.Text = Icons.GetGlyph("info") .. "  No external modules connected — standalone UI preview mode active."
	emptyLbl.Parent = emptyBox

	maid:Give(tm:Subscribe(function(t)
		emptyBox.BackgroundColor3 = t.Palette.PanelBg
		emptyLbl.TextColor3 = t.Palette.TextSecondary
	end))
end

return ComponentsPage

]===])

makeModule(pagesFolder, 'CustomizePage', [===[
--!strict
local Config = require(script.Parent.Parent.Config)
local Components = require(script.Parent.Parent.Components)
local Icons = require(script.Parent.Parent.Icons)

local CustomizePage = {}

function CustomizePage.Build(parent: Instance, tm: any, maid: any, wallpaperEngine: any, toast: any)
	Components.CreateSectionHeader(
		parent,
		"Live Wallpaper & Appearance",
		"All changes apply immediately across the interface",
		tm,
		maid
	)

	local _, wpBody = Components.CreateCard(
		parent,
		"Animated Wallpaper Gallery",
		"Select from the 4 supplied JPG scenes. Uses subtle pan/zoom, parallax, and crossfades (no video files required).",
		tm,
		maid
	)

	local galleryGrid = Instance.new("Frame")
	galleryGrid.AutomaticSize = Enum.AutomaticSize.Y
	galleryGrid.Size = UDim2.new(1, 0, 0, 0)
	galleryGrid.BackgroundTransparency = 1
	galleryGrid.Parent = wpBody

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.5, -5, 0, 78)
	grid.CellPadding = UDim2.fromOffset(10, 10)
	grid.Parent = galleryGrid

	local wpCards: { [string]: { Frame: Frame, Stroke: UIStroke, Badge: TextLabel } } = {}

	for _, wp in ipairs(Config.Wallpapers) do
		local tile = Instance.new("TextButton")
		tile.Name = "WP_" .. wp.Id
		tile.AutoButtonColor = false
		tile.Text = ""
		tile.ClipsDescendants = true
		tile.BackgroundColor3 = wp.FallbackTop
		tile.Parent = galleryGrid

		local c = Instance.new("UICorner")
		c.CornerRadius = tm:GetRadius(0.85)
		c.Parent = tile

		local s = Instance.new("UIStroke")
		s.Thickness = 1.5
		s.Parent = tile

		local grad = Instance.new("UIGradient")
		grad.Rotation = 135
		grad.Color = ColorSequence.new(wp.FallbackTop, wp.FallbackBottom)
		grad.Parent = tile

		if wp.AssetId ~= "" and wp.AssetId ~= "rbxassetid://0" then
			local thumb = Instance.new("ImageLabel")
			thumb.Size = UDim2.fromScale(1, 1)
			thumb.ScaleType = Enum.ScaleType.Crop
			thumb.BackgroundTransparency = 1
			thumb.Image = wp.AssetId
			thumb.Parent = tile
		end

		local shade = Instance.new("Frame")
		shade.Size = UDim2.fromScale(1, 1)
		shade.BackgroundColor3 = Color3.new(0, 0, 0)
		shade.BackgroundTransparency = 0.45
		shade.Parent = tile

		local nameLbl = Instance.new("TextLabel")
		nameLbl.AnchorPoint = Vector2.new(0, 1)
		nameLbl.Position = UDim2.new(0, 10, 1, -8)
		nameLbl.Size = UDim2.new(1, -20, 0, 18)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Font = Enum.Font.GothamBold
		nameLbl.TextSize = 12
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.TextColor3 = Color3.new(1, 1, 1)
		nameLbl.Text = wp.Name
		nameLbl.Parent = tile

		local badge = Instance.new("TextLabel")
		badge.AnchorPoint = Vector2.new(1, 0)
		badge.Position = UDim2.new(1, -8, 0, 8)
		badge.Size = UDim2.fromOffset(58, 18)
		badge.Font = Enum.Font.GothamBold
		badge.TextSize = 10
		badge.Text = Icons.GetGlyph("check") .. " Active"
		badge.Parent = tile

		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(1, 0)
		bc.Parent = badge

		wpCards[wp.Id] = { Frame = tile, Stroke = s, Badge = badge }

		maid:Give(tile.Activated:Connect(function()
			tm:SetState("WallpaperId", wp.Id)
			wallpaperEngine:SetWallpaper(wp.Id, false)
			toast.Push("Wallpaper Changed", "Active background: " .. wp.Name, "info")
		end))
	end

	local _, themeBody = Components.CreateCard(parent, "Theme & Accent Palette", nil, tm, maid)

	local themeKeys = { "ObsidianGlass", "MidnightAmethyst", "CrimsonVelvet", "MonochromeFrost" }
	local themeNames = { "Obsidian Glass", "Midnight Amethyst", "Crimson Velvet", "Monochrome Frost" }

	Components.CreateDropdown(themeBody, "Color Theme", themeNames, 1, tm, maid, function(_, idx)
		local key = themeKeys[idx]
		if key then
			tm:SetTheme(key)
		end
	end)

	local swatchRow = Instance.new("Frame")
	swatchRow.Size = UDim2.new(1, 0, 0, 34)
	swatchRow.BackgroundTransparency = 1
	swatchRow.Parent = themeBody

	local sLayout = Instance.new("UIListLayout")
	sLayout.FillDirection = Enum.FillDirection.Horizontal
	sLayout.Padding = UDim.new(0, 8)
	sLayout.Parent = swatchRow

	for _, preset in ipairs(Config.AccentPresets) do
		local sw = Instance.new("TextButton")
		sw.Size = UDim2.fromOffset(32, 32)
		sw.BackgroundColor3 = preset.Color
		sw.Text = ""
		sw.AutoButtonColor = false
		sw.Parent = swatchRow

		local sc = Instance.new("UICorner")
		sc.CornerRadius = UDim.new(1, 0)
		sc.Parent = sw

		maid:Give(sw.Activated:Connect(function()
			tm:SetAccent(preset.Color)
		end))
	end

	Components.CreateToggle(themeBody, "Animated Accent Breathing", "Subtle hue oscillation on primary accents", tm.State.AnimatedAccent, tm, maid, function(v)
		tm:SetState("AnimatedAccent", v)
	end)

	local _, perfBody = Components.CreateCard(parent, "Geometry, Motion & Performance", nil, tm, maid)

	Components.CreateSlider(perfBody, "UI Scale", 0.85, 1.25, tm.State.UIScale, 0.05, "x", tm, maid, function(v)
		tm:SetState("UIScale", v)
	end)

	Components.CreateSlider(perfBody, "Corner Radius", 4, 20, tm.State.CornerRadius, 1, "px", tm, maid, function(v)
		tm:SetState("CornerRadius", v)
	end)

	Components.CreateSlider(perfBody, "Panel Opacity", 0.55, 0.96, tm.State.BackgroundOpacity, 0.02, "", tm, maid, function(v)
		tm:SetState("BackgroundOpacity", v)
	end)

	Components.CreateSlider(perfBody, "Wallpaper Dark Overlay", 0.25, 0.85, tm.State.OverlayDarkness, 0.05, "", tm, maid, function(v)
		tm:SetState("OverlayDarkness", v)
	end)

	Components.CreateToggle(perfBody, "Pointer Parallax", "Subtle depth response to cursor motion", tm.State.ParallaxEnabled, tm, maid, function(v)
		tm:SetState("ParallaxEnabled", v)
	end)

	Components.CreateToggle(perfBody, "Ambient Particles", "Low-density floating light motes", tm.State.ParticlesEnabled, tm, maid, function(v)
		tm:SetState("ParticlesEnabled", v)
	end)

	Components.CreateToggle(perfBody, "Reduced Motion", "Disables non-essential tweens and pan/zoom", tm.State.ReducedMotion, tm, maid, function(v)
		tm:SetState("ReducedMotion", v)
	end)

	Components.CreateToggle(perfBody, "Performance Mode", "Disables wallpaper effects for maximum FPS", tm.State.PerformanceMode, tm, maid, function(v)
		tm:SetState("PerformanceMode", v)
	end)

	maid:Give(tm:Subscribe(function(t)
		for id, entry in pairs(wpCards) do
			local selected = (t.State.WallpaperId == id)
			entry.Stroke.Color = selected and t.Palette.Accent or t.Palette.Stroke
			entry.Stroke.Transparency = selected and 0.1 or 0.75
			entry.Badge.Visible = selected
			entry.Badge.BackgroundColor3 = t.Palette.Accent
			entry.Badge.TextColor3 = Color3.fromRGB(12, 16, 22)
		end
	end))
end

return CustomizePage

]===])

makeModule(rootFolder, 'EtherealHubApp', [===[
--!strict
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Config = require(script.Parent.Config)
local Maid = require(script.Parent.Maid)
local TweenUtil = require(script.Parent.TweenUtil)
local ThemeManager = require(script.Parent.ThemeManager)
local Icons = require(script.Parent.Icons)
local Components = require(script.Parent.Components)
local WallpaperEngine = require(script.Parent.WallpaperEngine)
local FloatingWidget = require(script.Parent.FloatingWidget)

local HomePage = require(script.Parent.Pages.HomePage)
local ComponentsPage = require(script.Parent.Pages.ComponentsPage)
local CustomizePage = require(script.Parent.Pages.CustomizePage)

local EtherealHubApp = {}
EtherealHubApp.__index = EtherealHubApp

function EtherealHubApp.new()
	local localPlayer = Players.LocalPlayer
	local playerGui = localPlayer:WaitForChild("PlayerGui")

	local self = setmetatable({
		_maid = Maid.new(),
		_sidebarCollapsed = false,
		_minimized = false,
		_activeTab = "home",
		_windowSize = Vector2.new(780, 500),
	}, EtherealHubApp)

	local tm = ThemeManager.new()
	self.ThemeManager = tm
	self._maid:Give(tm)

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "EtherealHubUI"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui
	self.ScreenGui = screenGui
	self._maid:Give(screenGui)

	local toast = Components.CreateToastManager(screenGui, tm, self._maid)
	self.Toast = toast

	local window = Instance.new("Frame")
	window.Name = "MainWindow"
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromScale(0.5, 0.5)
	window.Size = UDim2.fromOffset(self._windowSize.X, self._windowSize.Y)
	window.ClipsDescendants = true
	window.ZIndex = 10
	window.Parent = screenGui
	self.Window = window

	local uiScale = Instance.new("UIScale")
	uiScale.Scale = tm.State.UIScale
	uiScale.Parent = window
	self._uiScale = uiScale

	local winCorner = Instance.new("UICorner")
	winCorner.CornerRadius = tm:GetRadius(1.2)
	winCorner.Parent = window

	local winStroke = Instance.new("UIStroke")
	winStroke.Thickness = 1.2
	winStroke.Parent = window

	local wpEngine = WallpaperEngine.new(window, tm)
	self.WallpaperEngine = wpEngine
	self._maid:Give(wpEngine)

	local shell = Instance.new("Frame")
	shell.Name = "ForegroundShell"
	shell.Size = UDim2.fromScale(1, 1)
	shell.BackgroundTransparency = 1
	shell.ZIndex = 12
	shell.Parent = window

	local topBar = Instance.new("TextButton")
	topBar.Name = "TopBar"
	topBar.Size = UDim2.new(1, 0, 0, 52)
	topBar.BackgroundTransparency = 0.35
	topBar.Text = ""
	topBar.AutoButtonColor = false
	topBar.ZIndex = 15
	topBar.Parent = shell

	local emblem = Icons.CreateEmblem(topBar, 30, tm, self._maid)
	emblem.Position = UDim2.fromOffset(14, 11)
	emblem.ZIndex = 16

	local brandTitle = Instance.new("TextLabel")
	brandTitle.Position = UDim2.fromOffset(52, 9)
	brandTitle.Size = UDim2.fromOffset(200, 18)
	brandTitle.BackgroundTransparency = 1
	brandTitle.Font = Enum.Font.GothamBold
	brandTitle.TextSize = 14
	brandTitle.TextXAlignment = Enum.TextXAlignment.Left
	brandTitle.Text = Config.AppInfo.Name
	brandTitle.ZIndex = 16
	brandTitle.Parent = topBar

	local brandSub = Instance.new("TextLabel")
	brandSub.Position = UDim2.fromOffset(52, 27)
	brandSub.Size = UDim2.fromOffset(220, 14)
	brandSub.BackgroundTransparency = 1
	brandSub.Font = Enum.Font.Gotham
	brandSub.TextSize = 11
	brandSub.TextXAlignment = Enum.TextXAlignment.Left
	brandSub.Text = Config.AppInfo.Subtitle
	brandSub.ZIndex = 16
	brandSub.Parent = topBar

	local controls = Instance.new("Frame")
	controls.AnchorPoint = Vector2.new(1, 0.5)
	controls.Position = UDim2.new(1, -12, 0.5, 0)
	controls.Size = UDim2.fromOffset(116, 32)
	controls.BackgroundTransparency = 1
	controls.ZIndex = 16
	controls.Parent = topBar

	local ctrlLayout = Instance.new("UIListLayout")
	ctrlLayout.FillDirection = Enum.FillDirection.Horizontal
	ctrlLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	ctrlLayout.Padding = UDim.new(0, 6)
	ctrlLayout.Parent = controls

	local function makeHeaderBtn(glyph: string, onClick: () -> ()): TextButton
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(32, 32)
		b.AutoButtonColor = false
		b.Font = Enum.Font.GothamBold
		b.TextSize = 13
		b.Text = glyph
		b.ZIndex = 17
		b.Parent = controls

		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 8)
		c.Parent = b

		self._maid:Give(tm:Subscribe(function(t)
			b.BackgroundColor3 = t.Palette.CardHover
			b.BackgroundTransparency = 0.35
			b.TextColor3 = t.Palette.TextPrimary
		end))
		self._maid:Give(b.Activated:Connect(onClick))
		return b
	end

	local bodyArea = Instance.new("Frame")
	bodyArea.Name = "BodyArea"
	bodyArea.Position = UDim2.fromOffset(0, 52)
	bodyArea.Size = UDim2.new(1, 0, 1, -52)
	bodyArea.BackgroundTransparency = 1
	bodyArea.ZIndex = 13
	bodyArea.Parent = shell

	local sidebar = Instance.new("Frame")
	sidebar.Name = "Sidebar"
	sidebar.Size = UDim2.new(0, 176, 1, 0)
	sidebar.BackgroundTransparency = 0.25
	sidebar.ZIndex = 14
	sidebar.Parent = bodyArea

	local sidePad = Instance.new("UIPadding")
	sidePad.PaddingTop = UDim.new(0, 10)
	sidePad.PaddingBottom = UDim.new(0, 10)
	sidePad.PaddingLeft = UDim.new(0, 10)
	sidePad.PaddingRight = UDim.new(0, 10)
	sidePad.Parent = sidebar

	local sideList = Instance.new("UIListLayout")
	sideList.Padding = UDim.new(0, 6)
	sideList.Parent = sidebar

	local contentScroll = Instance.new("ScrollingFrame")
	contentScroll.Name = "ContentScroll"
	contentScroll.Position = UDim2.fromOffset(176, 0)
	contentScroll.Size = UDim2.new(1, -176, 1, 0)
	contentScroll.BackgroundTransparency = 1
	contentScroll.BorderSizePixel = 0
	contentScroll.ScrollBarThickness = 4
	contentScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	contentScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	contentScroll.ZIndex = 14
	contentScroll.Parent = bodyArea

	local pageContainer = Instance.new("Frame")
	pageContainer.Name = "PageContainer"
	pageContainer.AutomaticSize = Enum.AutomaticSize.Y
	pageContainer.Size = UDim2.new(1, 0, 0, 0)
	pageContainer.BackgroundTransparency = 1
	pageContainer.Parent = contentScroll

	local pagePad = Instance.new("UIPadding")
	pagePad.PaddingTop = UDim.new(0, 14)
	pagePad.PaddingBottom = UDim.new(0, 22)
	pagePad.PaddingLeft = UDim.new(0, 16)
	pagePad.PaddingRight = UDim.new(0, 16)
	pagePad.Parent = pageContainer

	local pageList = Instance.new("UIListLayout")
	pageList.Padding = UDim.new(0, 12)
	pageList.SortOrder = Enum.SortOrder.LayoutOrder
	pageList.Parent = pageContainer

	local pages: { [string]: Frame } = {}
	local navItems = {
		{ Key = "home", Label = "Home", Icon = "home" },
		{ Key = "components", Label = "Components", Icon = "components" },
		{ Key = "customize", Label = "Customize", Icon = "customize" },
	}

	local navButtons: { [string]: { Button: TextButton, Label: TextLabel, Icon: TextLabel } } = {}

	local function navigateTo(key: string)
		self._activeTab = key
		contentScroll.CanvasPosition = Vector2.zero
		for k, page in pairs(pages) do
			page.Visible = (k == key)
		end
		for k, entry in pairs(navButtons) do
			local active = (k == key)
			entry.Button.BackgroundColor3 = tm.Palette.Accent
			entry.Button.BackgroundTransparency = active and 0.16 or 1
			entry.Label.TextColor3 = active and Color3.fromRGB(12, 16, 22) or tm.Palette.TextSecondary
			entry.Icon.TextColor3 = active and Color3.fromRGB(12, 16, 22) or tm.Palette.Accent
		end
	end

	for _, nav in ipairs(navItems) do
		local page = Instance.new("Frame")
		page.Name = "Page_" .. nav.Key
		page.AutomaticSize = Enum.AutomaticSize.Y
		page.Size = UDim2.new(1, 0, 0, 0)
		page.BackgroundTransparency = 1
		page.Visible = false
		page.Parent = pageContainer

		local pList = Instance.new("UIListLayout")
		pList.Padding = UDim.new(0, 12)
		pList.SortOrder = Enum.SortOrder.LayoutOrder
		pList.Parent = page
		pages[nav.Key] = page

		local btn = Instance.new("TextButton")
		btn.Name = "Nav_" .. nav.Key
		btn.Size = UDim2.new(1, 0, 0, 40)
		btn.AutoButtonColor = false
		btn.Text = ""
		btn.ZIndex = 15
		btn.Parent = sidebar

		local bc = Instance.new("UICorner")
		bc.CornerRadius = tm:GetRadius(0.75)
		bc.Parent = btn

		local ic = Instance.new("TextLabel")
		ic.Position = UDim2.fromOffset(12, 0)
		ic.Size = UDim2.fromOffset(20, 40)
		ic.BackgroundTransparency = 1
		ic.Font = Enum.Font.GothamBold
		ic.TextSize = 15
		ic.Text = Icons.GetGlyph(nav.Icon)
		ic.ZIndex = 16
		ic.Parent = btn

		local lbl = Instance.new("TextLabel")
		lbl.Position = UDim2.fromOffset(38, 0)
		lbl.Size = UDim2.new(1, -44, 1, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamSemiBold
		lbl.TextSize = 13
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Text = nav.Label
		lbl.ZIndex = 16
		lbl.Parent = btn

		navButtons[nav.Key] = { Button = btn, Label = lbl, Icon = ic }
		self._maid:Give(btn.Activated:Connect(function()
			navigateTo(nav.Key)
		end))
	end

	HomePage.Build(pages.home, tm, self._maid, navigateTo, toast)
	ComponentsPage.Build(pages.components, screenGui, tm, self._maid, toast)
	CustomizePage.Build(pages.customize, tm, self._maid, wpEngine, toast)

	local function updateResponsiveLayout()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local insetTop, insetBottom = GuiService:GetGuiInset()
		local isMobile = vp.X < 720

		if isMobile then
			local w = math.max(300, vp.X - 24)
			local h = math.max(380, vp.Y - insetTop.Y - insetBottom.Y - 96)
			self._windowSize = Vector2.new(w, h)
			if not self._minimized then
				window.Size = UDim2.fromOffset(w, h)
			end
			sidebar.Position = UDim2.new(0, 0, 1, -54)
			sidebar.Size = UDim2.new(1, 0, 0, 54)
			sideList.FillDirection = Enum.FillDirection.Horizontal
			sideList.HorizontalAlignment = Enum.HorizontalAlignment.Center
			for _, entry in pairs(navButtons) do
				entry.Button.Size = UDim2.new(1 / #navItems, -6, 1, 0)
				entry.Label.Visible = true
			end
			contentScroll.Position = UDim2.fromOffset(0, 0)
			contentScroll.Size = UDim2.new(1, 0, 1, -54)
		else
			local w = math.clamp(self._windowSize.X, 620, vp.X - 48)
			local h = math.clamp(self._windowSize.Y, 420, vp.Y - insetTop.Y - 48)
			if not self._minimized then
				window.Size = UDim2.fromOffset(w, h)
			end
			local sideW = self._sidebarCollapsed and 60 or 176
			sidebar.Position = UDim2.fromOffset(0, 0)
			sidebar.Size = UDim2.new(0, sideW, 1, 0)
			sideList.FillDirection = Enum.FillDirection.Vertical
			for _, entry in pairs(navButtons) do
				entry.Button.Size = UDim2.new(1, 0, 0, 40)
				entry.Label.Visible = not self._sidebarCollapsed
			end
			contentScroll.Position = UDim2.fromOffset(sideW, 0)
			contentScroll.Size = UDim2.new(1, -sideW, 1, 0)
		end
	end

	makeHeaderBtn(Icons.GetGlyph("menu"), function()
		self._sidebarCollapsed = not self._sidebarCollapsed
		updateResponsiveLayout()
	end)

	makeHeaderBtn(Icons.GetGlyph("minimize"), function()
		self._minimized = not self._minimized
		bodyArea.Visible = not self._minimized
		local targetH = self._minimized and 52 or self._windowSize.Y
		TweenUtil.Play(window, 0.22, { Size = UDim2.fromOffset(window.Size.X.Offset, targetH) }, tm.State.ReducedMotion)
	end)

	makeHeaderBtn(Icons.GetGlyph("close"), function()
		window.Visible = false
		toast.Push("Hub Hidden", "Use the floating pill to restore the ETHEREAL HUB window.", "info")
	end)

	local widget = FloatingWidget.new(screenGui, tm, function()
		window.Visible = not window.Visible
	end, toast)
	self._maid:Give(widget)

	local dragging = false
	local dragStart = Vector2.zero
	local startPos = window.Position

	self._maid:Give(topBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = Vector2.new(input.Position.X, input.Position.Y)
			startPos = window.Position
		end
	end))

	self._maid:Give(UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = Vector2.new(input.Position.X, input.Position.Y) - dragStart
			window.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))

	self._maid:Give(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))

	self._maid:Give(tm:Subscribe(function(t)
		uiScale.Scale = t.State.UIScale
		winCorner.CornerRadius = t:GetRadius(1.2)
		winStroke.Color = t.Palette.Stroke
		winStroke.Transparency = t.Palette.StrokeTransparency
		topBar.BackgroundColor3 = t.Palette.PanelBg
		topBar.BackgroundTransparency = t:GetPanelTransparency(-0.04)
		sidebar.BackgroundColor3 = t.Palette.PanelBg
		sidebar.BackgroundTransparency = t:GetPanelTransparency(-0.02)
		brandTitle.TextColor3 = t.Palette.TextPrimary
		brandSub.TextColor3 = t.Palette.TextSecondary
		contentScroll.ScrollBarImageColor3 = t.Palette.Accent
		navigateTo(self._activeTab)
	end))

	local cam = workspace.CurrentCamera
	if cam then
		self._maid:Give(cam:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsiveLayout))
	end

	updateResponsiveLayout()
	navigateTo("home")
	toast.Push("ETHEREAL HUB", "UI shell loaded in standalone preview mode.", "success")

	return self
end

function EtherealHubApp:Destroy()
	self._maid:Destroy()
end

return EtherealHubApp

]===])

local StarterPlayer = game:GetService('StarterPlayer')
local sps = StarterPlayer:FindFirstChild('StarterPlayerScripts')
if sps then
	local oldInit = sps:FindFirstChild('EtherealHubInit')
	if oldInit then oldInit:Destroy() end
	local initScript = Instance.new('LocalScript')
	initScript.Name = 'EtherealHubInit'
	initScript.Source = [===[
--!strict
-- Place in StarterPlayer > StarterPlayerScripts (or run directly in Studio Command Bar / executor test)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local hubFolder = ReplicatedStorage:WaitForChild("EtherealHub_UI")
local EtherealHubApp = require(hubFolder:WaitForChild("EtherealHubApp"))

local app = EtherealHubApp.new()

script.Destroying:Connect(function()
	if app then
		app:Destroy()
	end
end)

]===]
	initScript.Parent = sps
end

if RunService:IsClient() and Players.LocalPlayer then
	local appMod = require(rootFolder:WaitForChild('EtherealHubApp'))
	appMod.new()
else
	print('[ETHEREAL HUB] Installed ReplicatedStorage.EtherealHub_UI and StarterPlayerScripts.EtherealHubInit. Press Play to test!')
end

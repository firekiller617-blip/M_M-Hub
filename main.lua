-- M_M Hub v4.1 | Clean Fresh Build for Delta Executor
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")

local VirtualInputManager = nil
pcall(function() VirtualInputManager = game:GetService("VirtualInputManager") end)

local VirtualUser = nil
pcall(function() VirtualUser = game:GetService("VirtualUser") end)

local APP_NAME = "M_M Hub"
local APP_VER = "v4.1"
local SAVE_FILE = "MMHub_v4_1_Save.json"
local SAVE_KEY = "_MMHub_v4_1_Config"
local FALLBACK_IMAGE = "rbxassetid://133155251609559"

local lp = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local function getGuiRoot()
	if lp then
		local ok, pg = pcall(function()
			return lp:FindFirstChildOfClass("PlayerGui") or lp:WaitForChild("PlayerGui", 5)
		end)
		if ok and pg then return pg end
	end
	if type(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and h then return h end
	end
	return game:GetService("CoreGui")
end

local guiRoot = getGuiRoot()

pcall(function()
	for _, obj in ipairs(guiRoot:GetChildren()) do
		if obj.Name == "MMHub_v4_1_Gui" or obj.Name == "MMHub_v4_Gui" then
			obj:Destroy()
		end
	end
end)

local Running = true
local Connections = {}
local function track(conn)
	if conn then table.insert(Connections, conn) end
	return conn
end

track(Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	if Workspace.CurrentCamera then
		camera = Workspace.CurrentCamera
	end
end))

-- ============================================================
-- 1. WALLPAPER & ICON PRESETS (DELTA LOCAL FILE + FALLBACK)
-- ============================================================
local PRESETS = {
	None = {
		title = "None",
		badge = "MM",
		c1 = Color3.fromRGB(16, 14, 24),
		c2 = Color3.fromRGB(24, 20, 36),
		accent = Color3.fromRGB(139, 92, 246),
		files = { "None" },
	},
	["skirk_neko.jpg"] = {
		title = "skirk_neko.jpg",
		badge = "SK",
		c1 = Color3.fromRGB(54, 24, 84),
		c2 = Color3.fromRGB(18, 12, 34),
		accent = Color3.fromRGB(192, 132, 252),
		files = { "skirk_neko.jpg", "MMHub/skirk_neko.jpg", "MMHub/Wallpapers/skirk_neko.jpg" },
	},
	["zankou_nte.jpg"] = {
		title = "zankou_nte.jpg",
		badge = "ZN",
		c1 = Color3.fromRGB(84, 14, 42),
		c2 = Color3.fromRGB(22, 8, 18),
		accent = Color3.fromRGB(251, 113, 133),
		files = { "zankou_nte.jpg", "MMHub/zankou_nte.jpg", "MMHub/Wallpapers/zankou_nte.jpg" },
	},
	["cyan_neko.jpg"] = {
		title = "cyan_neko.jpg",
		badge = "CN",
		c1 = Color3.fromRGB(14, 56, 62),
		c2 = Color3.fromRGB(12, 18, 26),
		accent = Color3.fromRGB(45, 212, 191),
		files = { "cyan_neko.jpg", "MMHub/cyan_neko.jpg", "MMHub/Wallpapers/cyan_neko.jpg" },
	},
	["frieren.jpg"] = {
		title = "frieren.jpg",
		badge = "FR",
		c1 = Color3.fromRGB(38, 38, 44),
		c2 = Color3.fromRGB(12, 12, 14),
		accent = Color3.fromRGB(228, 228, 231),
		files = { "frieren.jpg", "MMHub/frieren.jpg", "MMHub/Wallpapers/frieren.jpg" },
	},
	["deepseek_chan.jpg"] = {
		title = "deepseek_chan.jpg",
		badge = "DS",
		c1 = Color3.fromRGB(20, 38, 92),
		c2 = Color3.fromRGB(14, 12, 34),
		accent = Color3.fromRGB(56, 189, 248),
		files = { "deepseek_chan.jpg", "MMHub/deepseek_chan.jpg", "MMHub/Wallpapers/deepseek_chan.jpg" },
	},
}

local PRESET_ORDER = {
	"None",
	"skirk_neko.jpg",
	"zankou_nte.jpg",
	"cyan_neko.jpg",
	"frieren.jpg",
	"deepseek_chan.jpg",
}

local function resolveLocalAsset(preset)
	if type(preset) ~= "table" or type(preset.files) ~= "table" then return nil end
	if type(getcustomasset) ~= "function" or type(isfile) ~= "function" then return nil end
	for _, path in ipairs(preset.files) do
		if path ~= "None" then
			local ok, exists = pcall(isfile, path)
			if ok and exists then
				local gOk, asset = pcall(getcustomasset, path)
				if gOk and type(asset) == "string" and #asset > 0 then
					return asset
				end
			end
		end
	end
	return nil
end

-- ============================================================
-- 2. SETTINGS & SAVE
-- ============================================================
local DEFAULTS = {
	AutoSave = true,
	General = {
		SpeedOn = false,
		Speed = 28,
		JumpOn = false,
		Jump = 50,
		DashDist = 18,
		AutoV3 = false,
		FastAttack = false,
		AttackDelay = 0.16,
	},
	Combat = {
		AimEnabled = false,
		Players = true,
		NPCs = true,
		Mode = "FOV", -- "360" or "FOV"
		FollowMouse = true,
		Part = "HumanoidRootPart",
		Range = 1400,
		Predict = true,
		PredictFactor = 0.12,
		ShowFOV = true,
		FOVRadius = 140,
		ShowTracer = false,
		SoruAim = true,
		Camlock = false,
		Smooth = 0.25,
	},
	TPBehind = {
		AutoTP = false,
		Distance = 5,
		HeightOffset = 0,
	},
	Blacklist = {
		BlockPlayers = false,
		BL_Z = false,
		BL_X = false,
		BL_C = false,
		BL_V = false,
		BL_F = false,
	},
	Misc = {
		AntiAFK = true,
	},
	Macro = {
		Enabled = false,
		Slot = "Slot 1",
		Move = "Z",
		IncludeSoru = false,
		Loop = true,
		AutoEquip = true,
		Delay = 0.22,
		Steps = {
			{ slot = "Slot 1", move = "Z", soru = false },
			{ slot = "Slot 1", move = "X", soru = false },
		},
	},
	Visual = {
		Icon = "zankou_nte.jpg",
		Wallpaper = "skirk_neko.jpg",
		WallpaperFade = 0.35,
	},
	Keybinds = {
		AimKey = "Off",
		TPKey = "Off",
		MacroKey = "Off",
	},
}

local function deepCopy(t)
	if type(t) ~= "table" then return t end
	local out = {}
	for k, v in pairs(t) do out[k] = deepCopy(v) end
	return out
end

local function mergeDefaults(dst, src)
	for k, v in pairs(src) do
		if type(v) == "table" then
			if type(dst[k]) ~= "table" then dst[k] = deepCopy(v) else mergeDefaults(dst[k], v) end
		elseif dst[k] == nil then
			dst[k] = v
		end
	end
end

local function loadSettings()
	local loaded = nil
	if type(_G[SAVE_KEY]) == "table" then
		loaded = deepCopy(_G[SAVE_KEY])
	elseif type(isfile) == "function" and type(readfile) == "function" then
		local ok, raw = pcall(function()
			if isfile(SAVE_FILE) then return readfile(SAVE_FILE) end
			return nil
		end)
		if ok and type(raw) == "string" and #raw > 2 then
			local dOk, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
			if dOk and type(decoded) == "table" then loaded = decoded end
		end
	end
	local cfg = deepCopy(DEFAULTS)
	if loaded then mergeDefaults(cfg, loaded) end
	return cfg
end

local Config = loadSettings()
Config.Combat.Camlock = false

local function saveSettings()
	local snap = deepCopy(Config)
	_G[SAVE_KEY] = snap
	if type(writefile) == "function" then
		pcall(function() writefile(SAVE_FILE, HttpService:JSONEncode(snap)) end)
	end
end

local function autoSave()
	if Config.AutoSave then saveSettings() end
end

-- ============================================================
-- 3. INPUT, SKILLS, TEAM & COMBAT HELPERS
-- ============================================================
local KEYCODES = {
	Z = Enum.KeyCode.Z,
	X = Enum.KeyCode.X,
	C = Enum.KeyCode.C,
	V = Enum.KeyCode.V,
	F = Enum.KeyCode.F,
	T = Enum.KeyCode.T,
}

local function tapKey(kc)
	if not kc then return end
	if VirtualInputManager then
		pcall(function() VirtualInputManager:SendKeyEvent(true, kc, false, game) end)
	end
	if type(keypress) == "function" then pcall(keypress, kc) end
	task.delay(0.025, function()
		if VirtualInputManager then
			pcall(function() VirtualInputManager:SendKeyEvent(false, kc, false, game) end)
		end
		if type(keyrelease) == "function" then pcall(keyrelease, kc) end
	end)
end

local function attackEquipped()
	local tool = lp and lp.Character and lp.Character:FindFirstChildOfClass("Tool")
	if tool then
		pcall(function() tool:Activate() end)
	end
end

local function triggerV3()
	local commE = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommE")
	if commE then
		pcall(function() commE:FireServer("ActivateAbility") end)
	end
	tapKey(KEYCODES.T)
end

local function switchTeam()
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local commF = remotes and remotes:FindFirstChild("CommF_")
	if commF then
		local nextTeam = (lp and lp.Team and lp.Team.Name == "Pirates") and "Marines" or "Pirates"
		pcall(function() commF:InvokeServer("SetTeam", nextTeam) end)
	end
end

-- ============================================================
-- 4. TARGETING ENGINE (NO METAMETHOD HOOKS)
-- ============================================================
local function getRoot(model)
	if not model or not model:IsA("Model") then return nil end
	return model:FindFirstChild("HumanoidRootPart")
		or model.PrimaryPart
		or model:FindFirstChild("UpperTorso")
		or model:FindFirstChild("Torso")
		or model:FindFirstChild("Head")
end

local function getAliveHumanoid(model)
	if not model or not model:IsA("Model") then return nil end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 and getRoot(model) then
		return hum
	end
	return nil
end

local function isValidEnemyPlayer(plr)
	if not plr or plr == lp then return false end
	if lp and lp.Team and plr.Team and lp.Team == plr.Team then return false end
	return plr.Character and getAliveHumanoid(plr.Character) ~= nil
end

local function isModelBlacklisted(model)
	if not model then return false end
	if Config.Blacklist.BlockPlayers and Players:GetPlayerFromCharacter(model) then
		return true
	end
	local skillMap = {
		Z = Config.Blacklist.BL_Z,
		X = Config.Blacklist.BL_X,
		C = Config.Blacklist.BL_C,
		V = Config.Blacklist.BL_V,
		F = Config.Blacklist.BL_F,
	}
	for k, blocked in pairs(skillMap) do
		if blocked and (model:GetAttribute("Skill" .. k) == true or model:FindFirstChild("Skill" .. k)) then
			return true
		end
	end
	return false
end

local npcList = {}
local lastNpcScan = 0
local enemiesFolder = Workspace:FindFirstChild("Enemies")

local function refreshNPCs()
	local now = os.clock()
	if now - lastNpcScan < 1.0 then return npcList end
	lastNpcScan = now
	table.clear(npcList)
	local container = enemiesFolder or Workspace
	for _, child in ipairs(container:GetChildren()) do
		if child:IsA("Model") and (not lp or child ~= lp.Character) and not Players:GetPlayerFromCharacter(child) then
			if getAliveHumanoid(child) then
				table.insert(npcList, child)
			end
		end
	end
	return npcList
end

local currentTargetModel = nil
local currentTargetPos = nil

local function getFovOrigin()
	if not camera then return Vector2.new(640, 360) end
	if Config.Combat.FollowMouse then
		return UserInputService:GetMouseLocation()
	end
	return Vector2.new(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5)
end

local function findBestTarget()
	if not Config.Combat.AimEnabled or (not Config.Combat.Players and not Config.Combat.NPCs) then
		return nil
	end
	local myRoot = getRoot(lp and lp.Character)
	local origin = (myRoot and myRoot.Position) or (camera and camera.CFrame.Position)
	if not origin then return nil end

	local fovCenter = getFovOrigin()
	local bestModel, bestDist = nil, math.huge

	local function evaluate(model)
		if isModelBlacklisted(model) then return end
		local root = getRoot(model)
		if not root then return end
		local dist = (root.Position - origin).Magnitude
		if dist > Config.Combat.Range then return end

		if Config.Combat.Mode == "FOV" and camera then
			local sp, onScreen = camera:WorldToViewportPoint(root.Position)
			if not onScreen or sp.Z <= 0 then return end
			if (Vector2.new(sp.X, sp.Y) - fovCenter).Magnitude > Config.Combat.FOVRadius then
				return
			end
		end

		if dist < bestDist then
			bestDist = dist
			bestModel = model
		end
	end

	if Config.Combat.Players then
		for _, plr in ipairs(Players:GetPlayers()) do
			if isValidEnemyPlayer(plr) then
				evaluate(plr.Character)
			end
		end
	end

	if Config.Combat.NPCs then
		for _, mob in ipairs(refreshNPCs()) do
			evaluate(mob)
		end
	end

	return bestModel
end

local function computeAimPoint(model)
	if not model then return nil end
	local part = model:FindFirstChild(Config.Combat.Part) or getRoot(model)
	if not part then return nil end
	local pos = part.Position
	if Config.Combat.Predict then
		local vel = part.AssemblyLinearVelocity or Vector3.zero
		pos = pos + (vel * (Config.Combat.PredictFactor or 0.12))
	end
	return pos
end

local function performSoruAim()
	local myRoot = getRoot(lp and lp.Character)
	if not myRoot then return end
	if currentTargetPos then
		local flatGoal = Vector3.new(currentTargetPos.X, myRoot.Position.Y, currentTargetPos.Z)
		if (flatGoal - myRoot.Position).Magnitude > 0.1 then
			myRoot.CFrame = CFrame.lookAt(myRoot.Position, flatGoal)
		end
	end
	local step = math.clamp(Config.General.DashDist or 18, 6, 60)
	myRoot.CFrame = myRoot.CFrame + (myRoot.CFrame.LookVector * step)
end

local function teleportBehindTarget()
	local myRoot = getRoot(lp and lp.Character)
	local targetRoot = getRoot(currentTargetModel)
	if not myRoot or not targetRoot then return end
	local backOffset = -targetRoot.CFrame.LookVector * math.clamp(Config.TPBehind.Distance or 5, 2, 25)
	local yOff = tonumber(Config.TPBehind.HeightOffset) or 0
	local destPos = targetRoot.Position + backOffset + Vector3.new(0, yOff, 0)
	myRoot.CFrame = CFrame.lookAt(destPos, targetRoot.Position)
end

_G.MMHub = {
	Settings = Config,
	GetTarget = function()
		return currentTargetModel, currentTargetPos
	end,
	GetAimPosition = function()
		return currentTargetPos
	end,
	SoruAim = performSoruAim,
	TPBehind = teleportBehindTarget,
}

-- ============================================================
-- 5. UI, WALLPAPER/ICON SWITCHER & SIDEBAR TABS
-- ============================================================
local Gui = Instance.new("ScreenGui")
Gui.Name = "MMHub_v4_1_Gui"
Gui.ResetOnSpawn = false
Gui.DisplayOrder = 60
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.Parent = guiRoot

local FovCircle = Instance.new("Frame")
FovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
FovCircle.BackgroundTransparency = 1
FovCircle.Visible = false
FovCircle.ZIndex = 10
FovCircle.Parent = Gui
Instance.new("UICorner", FovCircle).CornerRadius = UDim.new(1, 0)
local fovStroke = Instance.new("UIStroke", FovCircle)
fovStroke.Thickness = 2
fovStroke.Transparency = 0.25

local Tracer = Instance.new("Frame")
Tracer.AnchorPoint = Vector2.new(0.5, 0.5)
Tracer.Size = UDim2.new(0, 0, 0, 2)
Tracer.BorderSizePixel = 0
Tracer.Visible = false
Tracer.ZIndex = 9
Tracer.Parent = Gui

local ReopenBtn = Instance.new("ImageButton")
ReopenBtn.Size = UDim2.new(0, 44, 0, 44)
ReopenBtn.Position = UDim2.new(0, 16, 0.25, 0)
ReopenBtn.BackgroundColor3 = Color3.fromRGB(16, 14, 24)
ReopenBtn.Image = FALLBACK_IMAGE
ReopenBtn.ScaleType = Enum.ScaleType.Crop
ReopenBtn.Visible = false
ReopenBtn.AutoButtonColor = false
ReopenBtn.ZIndex = 90
ReopenBtn.Parent = Gui
Instance.new("UICorner", ReopenBtn).CornerRadius = UDim.new(0, 10)
local reopenStroke = Instance.new("UIStroke", ReopenBtn)
reopenStroke.Thickness = 1.5

local reopenBadge = Instance.new("TextLabel")
reopenBadge.Size = UDim2.new(1, 0, 1, 0)
reopenBadge.BackgroundTransparency = 1
reopenBadge.Font = Enum.Font.GothamBlack
reopenBadge.TextSize = 15
reopenBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
reopenBadge.Text = ""
reopenBadge.ZIndex = 91
reopenBadge.Parent = ReopenBtn

local Window = Instance.new("Frame")
Window.Size = UDim2.new(0, 440, 0, 296)
Window.Position = UDim2.new(0.5, -220, 0.5, -148)
Window.BackgroundColor3 = Color3.fromRGB(14, 12, 22)
Window.BackgroundTransparency = 0.12
Window.BorderSizePixel = 0
Window.ClipsDescendants = true
Window.Active = true
Window.Parent = Gui
Instance.new("UICorner", Window).CornerRadius = UDim.new(0, 16)
local winStroke = Instance.new("UIStroke", Window)
winStroke.Thickness = 1.2
winStroke.Transparency = 0.35

local Wallpaper = Instance.new("ImageLabel")
Wallpaper.Size = UDim2.new(1, 0, 1, 0)
Wallpaper.Position = UDim2.new(0, 0, 0, 0)
Wallpaper.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Wallpaper.BackgroundTransparency = 1
Wallpaper.Image = ""
Wallpaper.ImageTransparency = 1
Wallpaper.ScaleType = Enum.ScaleType.Crop
Wallpaper.Visible = false
Wallpaper.ZIndex = 1
Wallpaper.Parent = Window

local wallpaperGrad = Instance.new("UIGradient")
wallpaperGrad.Rotation = 32
wallpaperGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(54, 24, 84)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(18, 12, 34)),
})
wallpaperGrad.Parent = Wallpaper

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 40)
TopBar.BackgroundTransparency = 1
TopBar.ZIndex = 20
TopBar.Parent = Window

local IconBox = Instance.new("ImageLabel")
IconBox.Size = UDim2.new(0, 24, 0, 24)
IconBox.Position = UDim2.new(0, 12, 0.5, -12)
IconBox.BackgroundColor3 = Color3.fromRGB(24, 18, 38)
IconBox.Image = FALLBACK_IMAGE
IconBox.ScaleType = Enum.ScaleType.Crop
IconBox.ZIndex = 21
IconBox.Parent = TopBar
Instance.new("UICorner", IconBox).CornerRadius = UDim.new(0, 6)
local iconStroke = Instance.new("UIStroke", IconBox)
iconStroke.Thickness = 1

local iconBadge = Instance.new("TextLabel")
iconBadge.Size = UDim2.new(1, 0, 1, 0)
iconBadge.BackgroundTransparency = 1
iconBadge.Font = Enum.Font.GothamBlack
iconBadge.TextSize = 10
iconBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
iconBadge.Text = ""
iconBadge.ZIndex = 22
iconBadge.Parent = IconBox

local TitleText = Instance.new("TextLabel")
TitleText.Position = UDim2.new(0, 44, 0, 6)
TitleText.Size = UDim2.new(0, 240, 0, 15)
TitleText.BackgroundTransparency = 1
TitleText.Font = Enum.Font.GothamBold
TitleText.TextSize = 12.5
TitleText.TextColor3 = Color3.fromRGB(255, 255, 255)
TitleText.TextXAlignment = Enum.TextXAlignment.Left
TitleText.Text = APP_NAME .. " • " .. APP_VER
TitleText.ZIndex = 21
TitleText.Parent = TopBar

local StatusText = Instance.new("TextLabel")
StatusText.Position = UDim2.new(0, 44, 0, 21)
StatusText.Size = UDim2.new(0, 260, 0, 12)
StatusText.BackgroundTransparency = 1
StatusText.Font = Enum.Font.Gotham
StatusText.TextSize = 8.5
StatusText.TextColor3 = Color3.fromRGB(190, 185, 215)
StatusText.TextXAlignment = Enum.TextXAlignment.Left
StatusText.Text = "Target: None"
StatusText.ZIndex = 21
StatusText.Parent = TopBar

local function makeTopButton(label, xOffset, color, callback)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, 24, 0, 24)
	b.Position = UDim2.new(1, xOffset, 0.5, -12)
	b.BackgroundColor3 = Color3.fromRGB(22, 18, 34)
	b.BackgroundTransparency = 0.35
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.TextColor3 = color
	b.Text = label
	b.AutoButtonColor = false
	b.ZIndex = 22
	b.Parent = TopBar
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
	local s = Instance.new("UIStroke", b)
	s.Color = color
	s.Thickness = 1
	track(b.Activated:Connect(callback))
	return b
end

makeTopButton("-", -56, Color3.fromRGB(255, 255, 255), function()
	Window.Visible = false
	ReopenBtn.Visible = true
end)

makeTopButton("X", -26, Color3.fromRGB(255, 90, 90), function()
	Running = false
	autoSave()
	for _, c in ipairs(Connections) do
		pcall(function() c:Disconnect() end)
	end
	pcall(function() Gui:Destroy() end)
end)

track(ReopenBtn.Activated:Connect(function()
	ReopenBtn.Visible = false
	Window.Visible = true
end))

local function enableDrag(handle, target)
	local dragging = false
	local dragStart = nil
	local startPos = nil

	track(handle.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = inp.Position
			startPos = target.Position
		end
	end))

	track(UserInputService.InputChanged:Connect(function(inp)
		if not dragging then return end
		if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
			local delta = inp.Position - dragStart
			target.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end))

	track(UserInputService.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			if dragging then
				dragging = false
				autoSave()
			end
		end
	end))
end

enableDrag(TopBar, Window)

local NavFrame = Instance.new("ScrollingFrame")
NavFrame.Size = UDim2.new(0, 102, 1, -48)
NavFrame.Position = UDim2.new(0, 8, 0, 42)
NavFrame.BackgroundColor3 = Color3.fromRGB(18, 15, 28)
NavFrame.BackgroundTransparency = 0.45
NavFrame.BorderSizePixel = 0
NavFrame.ScrollBarThickness = 0
NavFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
NavFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
NavFrame.ZIndex = 15
NavFrame.Parent = Window
Instance.new("UICorner", NavFrame).CornerRadius = UDim.new(0, 10)
local navLayout = Instance.new("UIListLayout")
navLayout.Padding = UDim.new(0, 4)
navLayout.Parent = NavFrame
local navPad = Instance.new("UIPadding")
navPad.PaddingTop = UDim.new(0, 5)
navPad.PaddingBottom = UDim.new(0, 5)
navPad.PaddingLeft = UDim.new(0, 5)
navPad.PaddingRight = UDim.new(0, 5)
navPad.Parent = NavFrame

local PageArea = Instance.new("Frame")
PageArea.Size = UDim2.new(1, -122, 1, -48)
PageArea.Position = UDim2.new(0, 116, 0, 42)
PageArea.BackgroundTransparency = 1
PageArea.ZIndex = 15
PageArea.Parent = Window

local Pages = {}
local NavButtons = {}
local activeAccent = PRESETS["zankou_nte.jpg"].accent

local function applyThemeVisuals()
	local iconKey = Config.Visual.Icon or "None"
	local iconPreset = PRESETS[iconKey] or PRESETS.None
	activeAccent = iconPreset.accent or Color3.fromRGB(139, 92, 246)

	for _, stroke in ipairs({ winStroke, reopenStroke, iconStroke, fovStroke }) do
		stroke.Color = activeAccent
	end
	Tracer.BackgroundColor3 = activeAccent

	local customIcon = resolveLocalAsset(iconPreset)
	if customIcon then
		IconBox.Image = customIcon
		ReopenBtn.Image = customIcon
		iconBadge.Text = ""
		reopenBadge.Text = ""
	elseif iconKey == "None" then
		IconBox.Image = FALLBACK_IMAGE
		ReopenBtn.Image = FALLBACK_IMAGE
		iconBadge.Text = ""
		reopenBadge.Text = ""
	else
		IconBox.Image = ""
		ReopenBtn.Image = ""
		IconBox.BackgroundColor3 = iconPreset.c1
		ReopenBtn.BackgroundColor3 = iconPreset.c1
		iconBadge.Text = iconPreset.badge
		reopenBadge.Text = iconPreset.badge
	end

	local wallKey = Config.Visual.Wallpaper or "None"
	local wallPreset = PRESETS[wallKey] or PRESETS.None
	local fade = math.clamp(tonumber(Config.Visual.WallpaperFade) or 0.35, 0.05, 0.9)

	if wallKey == "None" then
		Wallpaper.Visible = false
		Wallpaper.Image = ""
	else
		local customWall = resolveLocalAsset(wallPreset)
		Wallpaper.Visible = true
		if customWall then
			Wallpaper.Image = customWall
			Wallpaper.BackgroundTransparency = 1
			Wallpaper.ImageTransparency = fade
		else
			Wallpaper.Image = ""
			Wallpaper.ImageTransparency = 1
			Wallpaper.BackgroundTransparency = fade
			wallpaperGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, wallPreset.c1),
				ColorSequenceKeypoint.new(1, wallPreset.c2),
			})
		end
	end

	for name, btn in pairs(NavButtons) do
		local selected = Pages[name] and Pages[name].Visible
		btn.BackgroundColor3 = selected and activeAccent or Color3.fromRGB(26, 22, 40)
		btn.BackgroundTransparency = selected and 0.65 or 0.45
	end
end

local function selectPage(name)
	for k, page in pairs(Pages) do
		page.Visible = (k == name)
	end
	applyThemeVisuals()
end

local function createPage(name)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, 0, 1, 0)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness = 3
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.Visible = false
	scroll.ZIndex = 16
	scroll.Parent = PageArea

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 5)
	list.Parent = scroll

	local pad = Instance.new("UIPadding")
	pad.PaddingRight = UDim.new(0, 4)
	pad.Parent = scroll

	local navBtn = Instance.new("TextButton")
	navBtn.Size = UDim2.new(1, 0, 0, 26)
	navBtn.BackgroundColor3 = Color3.fromRGB(26, 22, 40)
	navBtn.BackgroundTransparency = 0.45
	navBtn.Font = Enum.Font.GothamBold
	navBtn.TextSize = 9.5
	navBtn.TextColor3 = Color3.fromRGB(245, 242, 255)
	navBtn.Text = name
	navBtn.AutoButtonColor = false
	navBtn.ZIndex = 16
	navBtn.Parent = NavFrame
	Instance.new("UICorner", navBtn).CornerRadius = UDim.new(0, 7)

	track(navBtn.Activated:Connect(function()
		selectPage(name)
	end))

	Pages[name] = scroll
	NavButtons[name] = navBtn
	return scroll
end

local function addToggle(parent, text, initial, onChanged)
	local state = initial == true
	local row = Instance.new("TextButton")
	row.Size = UDim2.new(1, 0, 0, 28)
	row.BackgroundColor3 = Color3.fromRGB(22, 19, 34)
	row.BackgroundTransparency = 0.4
	row.Font = Enum.Font.GothamBold
	row.TextSize = 9.5
	row.TextColor3 = Color3.fromRGB(255, 255, 255)
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.AutoButtonColor = false
	row.ZIndex = 17
	row.Parent = parent
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = row

	local function render()
		row.Text = text .. "  [" .. (state and "ON" or "OFF") .. "]"
		row.TextColor3 = state and activeAccent or Color3.fromRGB(220, 215, 240)
	end
	render()

	track(row.Activated:Connect(function()
		state = not state
		render()
		if onChanged then onChanged(state) end
		autoSave()
	end))
	return row
end

local function addCycler(parent, text, items, currentVal, onChanged)
	local idx = 1
	for i, v in ipairs(items) do
		if v == currentVal then idx = i break end
	end

	local row = Instance.new("TextButton")
	row.Size = UDim2.new(1, 0, 0, 28)
	row.BackgroundColor3 = Color3.fromRGB(22, 19, 34)
	row.BackgroundTransparency = 0.4
	row.Font = Enum.Font.GothamBold
	row.TextSize = 9.5
	row.TextColor3 = Color3.fromRGB(255, 255, 255)
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.AutoButtonColor = false
	row.ZIndex = 17
	row.Parent = parent
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = row

	local function labelFor(val)
		local p = PRESETS[val]
		return p and p.title or tostring(val)
	end

	local function render()
		row.Text = text .. ": " .. labelFor(items[idx]) .. " ›"
	end
	render()

	track(row.Activated:Connect(function()
		idx = (idx % #items) + 1
		render()
		if onChanged then onChanged(items[idx]) end
		autoSave()
	end))
	return row
end

local function addAction(parent, text, callback)
	local row = Instance.new("TextButton")
	row.Size = UDim2.new(1, 0, 0, 28)
	row.BackgroundColor3 = Color3.fromRGB(30, 24, 46)
	row.BackgroundTransparency = 0.35
	row.Font = Enum.Font.GothamBold
	row.TextSize = 9.5
	row.TextColor3 = Color3.fromRGB(255, 255, 255)
	row.Text = text
	row.AutoButtonColor = false
	row.ZIndex = 17
	row.Parent = parent
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
	track(row.Activated:Connect(function()
		if callback then callback() end
	end))
	return row
end

-- ============================================================
-- 6. PAGES
-- ============================================================
local pGeneral = createPage("General")
addToggle(pGeneral, "Speed Boost", Config.General.SpeedOn, function(v) Config.General.SpeedOn = v end)
addCycler(pGeneral, "Speed Value", { 24, 36, 55, 85, 120 }, Config.General.Speed, function(v) Config.General.Speed = v end)
addToggle(pGeneral, "Jump Power", Config.General.JumpOn, function(v) Config.General.JumpOn = v end)
addCycler(pGeneral, "Jump Value", { 50, 80, 120, 180 }, Config.General.Jump, function(v) Config.General.Jump = v end)
addCycler(pGeneral, "Dash / Soru Dist", { 12, 18, 28, 40 }, Config.General.DashDist, function(v) Config.General.DashDist = v end)
addToggle(pGeneral, "Smart Auto V3", Config.General.AutoV3, function(v)
	Config.General.AutoV3 = v
	if v then triggerV3() end
end)
addToggle(pGeneral, "Fast Attack", Config.General.FastAttack, function(v) Config.General.FastAttack = v end)
addAction(pGeneral, "Switch Team", switchTeam)

local pCombat = createPage("Combat")
addToggle(pCombat, "Aimbot", Config.Combat.AimEnabled, function(v)
	Config.Combat.AimEnabled = v
	if not v then currentTargetModel, currentTargetPos = nil, nil end
end)
addToggle(pCombat, "Target Players", Config.Combat.Players, function(v) Config.Combat.Players = v end)
addToggle(pCombat, "Target NPCs", Config.Combat.NPCs, function(v) Config.Combat.NPCs = v end)
addCycler(pCombat, "Aim Mode", { "FOV", "360" }, Config.Combat.Mode, function(v) Config.Combat.Mode = v end)
addToggle(pCombat, "Dynamic FOV (Mouse)", Config.Combat.FollowMouse, function(v) Config.Combat.FollowMouse = v end)
addCycler(pCombat, "FOV Radius", { 90, 140, 200, 280 }, Config.Combat.FOVRadius, function(v) Config.Combat.FOVRadius = v end)
addCycler(pCombat, "Aim Part", { "HumanoidRootPart", "Head", "UpperTorso" }, Config.Combat.Part, function(v) Config.Combat.Part = v end)
addToggle(pCombat, "Prediction", Config.Combat.Predict, function(v) Config.Combat.Predict = v end)
addToggle(pCombat, "Show FOV Circle", Config.Combat.ShowFOV, function(v) Config.Combat.ShowFOV = v end)
addToggle(pCombat, "Show Tracer", Config.Combat.ShowTracer, function(v) Config.Combat.ShowTracer = v end)
addToggle(pCombat, "Soru Aim", Config.Combat.SoruAim, function(v) Config.Combat.SoruAim = v end)
addAction(pCombat, "Run Soru Aim Now", performSoruAim)
addToggle(pCombat, "Camlock", Config.Combat.Camlock, function(v) Config.Combat.Camlock = v end)

local pTP = createPage("TP behind")
addToggle(pTP, "Auto TP Behind", Config.TPBehind.AutoTP, function(v) Config.TPBehind.AutoTP = v end)
addCycler(pTP, "Behind Distance", { 3, 5, 8, 12 }, Config.TPBehind.Distance, function(v) Config.TPBehind.Distance = v end)
addAction(pTP, "TP Behind Target Now", teleportBehindTarget)

local pBlack = createPage("Blacklist")
addToggle(pBlack, "Blacklist Players", Config.Blacklist.BlockPlayers, function(v) Config.Blacklist.BlockPlayers = v end)
addToggle(pBlack, "Blacklist Z Skill", Config.Blacklist.BL_Z, function(v) Config.Blacklist.BL_Z = v end)
addToggle(pBlack, "Blacklist X Skill", Config.Blacklist.BL_X, function(v) Config.Blacklist.BL_X = v end)
addToggle(pBlack, "Blacklist C Skill", Config.Blacklist.BL_C, function(v) Config.Blacklist.BL_C = v end)
addToggle(pBlack, "Blacklist V Skill", Config.Blacklist.BL_V, function(v) Config.Blacklist.BL_V = v end)
addToggle(pBlack, "Blacklist F Skill", Config.Blacklist.BL_F, function(v) Config.Blacklist.BL_F = v end)

local pMisc = createPage("Misc")
addToggle(pMisc, "Anti-AFK", Config.Misc.AntiAFK, function(v) Config.Misc.AntiAFK = v end)
addAction(pMisc, "Rejoin Server", function()
	saveSettings()
	pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp) end)
end)
addAction(pMisc, "Server Hop", function()
	saveSettings()
	pcall(function() TeleportService:Teleport(game.PlaceId, lp) end)
end)

local pMacro = createPage("Macro")
local macroStepLabel = Instance.new("TextLabel")
macroStepLabel.Size = UDim2.new(1, 0, 0, 24)
macroStepLabel.BackgroundTransparency = 1
macroStepLabel.Font = Enum.Font.Gotham
macroStepLabel.TextSize = 8.5
macroStepLabel.TextColor3 = Color3.fromRGB(215, 210, 235)
macroStepLabel.TextWrapped = true
macroStepLabel.TextXAlignment = Enum.TextXAlignment.Left
macroStepLabel.ZIndex = 17
macroStepLabel.Parent = pMacro

local function refreshMacroSummary()
	if type(Config.Macro.Steps) ~= "table" or #Config.Macro.Steps == 0 then
		macroStepLabel.Text = "Steps (0): Empty"
		return
	end
	local parts = {}
	for _, st in ipairs(Config.Macro.Steps) do
		local tag = tostring(st.slot) .. ":" .. tostring(st.move)
		if st.soru then tag = tag .. "+Soru" end
		table.insert(parts, tag)
	end
	macroStepLabel.Text = "Steps (" .. #Config.Macro.Steps .. "): " .. table.concat(parts, " -> ")
end
refreshMacroSummary()

addToggle(pMacro, "Macro Enabled", Config.Macro.Enabled, function(v) Config.Macro.Enabled = v end)
addCycler(pMacro, "Slot", { "Slot 1", "Slot 2", "Slot 3", "Slot 4", "Equipped" }, Config.Macro.Slot, function(v) Config.Macro.Slot = v end)
addCycler(pMacro, "Move", { "Z", "X", "C", "V", "F", "M1" }, Config.Macro.Move, function(v) Config.Macro.Move = v end)
addToggle(pMacro, "Soru Support", Config.Macro.IncludeSoru, function(v) Config.Macro.IncludeSoru = v end)
addAction(pMacro, "+ Add Step", function()
	if type(Config.Macro.Steps) ~= "table" then Config.Macro.Steps = {} end
	table.insert(Config.Macro.Steps, {
		slot = Config.Macro.Slot,
		move = Config.Macro.Move,
		soru = Config.Macro.IncludeSoru == true,
	})
	refreshMacroSummary()
	autoSave()
end)
addAction(pMacro, "Clear Steps", function()
	Config.Macro.Steps = {}
	refreshMacroSummary()
	autoSave()
end)
addToggle(pMacro, "Loop Macro", Config.Macro.Loop, function(v) Config.Macro.Loop = v end)
addToggle(pMacro, "Auto-Equip", Config.Macro.AutoEquip, function(v) Config.Macro.AutoEquip = v end)

local pSettings = createPage("Settings")
addCycler(pSettings, "Script Icon", PRESET_ORDER, Config.Visual.Icon, function(v)
	Config.Visual.Icon = v
	applyThemeVisuals()
end)
addCycler(pSettings, "GUI Wallpaper", PRESET_ORDER, Config.Visual.Wallpaper, function(v)
	Config.Visual.Wallpaper = v
	applyThemeVisuals()
end)
addCycler(pSettings, "Wallpaper Fade", { 0.15, 0.35, 0.55, 0.75 }, Config.Visual.WallpaperFade, function(v)
	Config.Visual.WallpaperFade = v
	applyThemeVisuals()
end)
addToggle(pSettings, "Auto-Save", Config.AutoSave, function(v)
	Config.AutoSave = v
	if v then saveSettings() end
end)

local pBinds = createPage("Keybinds")
local BIND_CHOICES = { "Off", "F", "G", "H", "J" }
addCycler(pBinds, "Aimbot Bind", BIND_CHOICES, Config.Keybinds.AimKey, function(v) Config.Keybinds.AimKey = v end)
addCycler(pBinds, "TP Behind Bind", BIND_CHOICES, Config.Keybinds.TPKey, function(v) Config.Keybinds.TPKey = v end)
addCycler(pBinds, "Macro Bind", BIND_CHOICES, Config.Keybinds.MacroKey, function(v) Config.Keybinds.MacroKey = v end)

track(UserInputService.InputBegan:Connect(function(inp, gp)
	if gp or not Running then return end
	if inp.UserInputType == Enum.UserInputType.Keyboard then
		local name = inp.KeyCode.Name
		if Config.Keybinds.AimKey ~= "Off" and name == Config.Keybinds.AimKey then
			Config.Combat.AimEnabled = not Config.Combat.AimEnabled
			autoSave()
		elseif Config.Keybinds.TPKey ~= "Off" and name == Config.Keybinds.TPKey then
			teleportBehindTarget()
		elseif Config.Keybinds.MacroKey ~= "Off" and name == Config.Keybinds.MacroKey then
			Config.Macro.Enabled = not Config.Macro.Enabled
			autoSave()
		end
	end
end))

-- ============================================================
-- 7. BACKGROUND LOOPS & RENDER LOOP
-- ============================================================
task.spawn(function()
	while Running do
		if Config.General.FastAttack then
			attackEquipped()
			task.wait(math.max(Config.General.AttackDelay or 0.16, 0.09))
		else
			task.wait(0.25)
		end
	end
end)

task.spawn(function()
	local lastV3 = 0
	while Running do
		local now = os.clock()
		if Config.General.AutoV3 and now - lastV3 >= 3.5 then
			lastV3 = now
			triggerV3()
		end
		task.wait(0.5)
	end
end)

local function equipBackpackSlot(slotName)
	if not lp or not slotName or slotName == "Equipped" then return end
	local idx = tonumber(slotName:match("Slot%s*(%d+)"))
	local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	local bp = lp:FindFirstChildOfClass("Backpack")
	if not idx or not hum or not bp then return end
	local tools = bp:GetChildren()
	if tools[idx] and tools[idx]:IsA("Tool") then
		pcall(function() hum:EquipTool(tools[idx]) end)
	end
end

task.spawn(function()
	while Running do
		if Config.Macro.Enabled and type(Config.Macro.Steps) == "table" and #Config.Macro.Steps > 0 then
			if Config.Macro.AutoEquip and lp and lp.Character and not lp.Character:FindFirstChildOfClass("Tool") then
				equipBackpackSlot("Slot 1")
			end
			for _, step in ipairs(Config.Macro.Steps) do
				if not Running or not Config.Macro.Enabled then break end
				equipBackpackSlot(step.slot)
				if step.soru or Config.Macro.IncludeSoru then
					performSoruAim()
				end
				if step.move == "M1" then
					attackEquipped()
				else
					tapKey(KEYCODES[step.move])
				end
				task.wait(math.max(Config.Macro.Delay or 0.22, 0.1))
			end
			if not Config.Macro.Loop then
				Config.Macro.Enabled = false
				autoSave()
			end
			task.wait(0.2)
		else
			task.wait(0.25)
		end
	end
end)

if lp then
	track(lp.Idled:Connect(function()
		if Config.Misc.AntiAFK and VirtualUser then
			pcall(function()
				VirtualUser:CaptureController()
				VirtualUser:ClickButton2(Vector2.zero)
			end)
		end
	end))
end

local lastScan = 0
local lastTpTick = 0

track(RunService.RenderStepped:Connect(function()
	if not Running then return end
	if not camera and Workspace.CurrentCamera then camera = Workspace.CurrentCamera end

	local now = os.clock()
	if Config.Combat.AimEnabled then
		if now - lastScan >= 0.07 then
			lastScan = now
			currentTargetModel = findBestTarget()
		end
		currentTargetPos = currentTargetModel and computeAimPoint(currentTargetModel) or nil
		StatusText.Text = currentTargetModel and ("Target: " .. currentTargetModel.Name) or "Target: Searching..."
	else
		currentTargetModel, currentTargetPos = nil, nil
		StatusText.Text = "Target: Off"
	end

	if Config.TPBehind.AutoTP and currentTargetModel and now - lastTpTick >= 0.25 then
		lastTpTick = now
		teleportBehindTarget()
	end

	if Config.Combat.ShowFOV and camera then
		FovCircle.Visible = true
		local diam = Config.Combat.FOVRadius * 2
		FovCircle.Size = UDim2.new(0, diam, 0, diam)
		FovCircle.Position = UDim2.new(0, getFovOrigin().X, 0, getFovOrigin().Y)
	else
		FovCircle.Visible = false
	end

	if Config.Combat.ShowTracer and currentTargetPos and camera then
		local myRoot = getRoot(lp and lp.Character)
		local targetSp, targetVis = camera:WorldToViewportPoint(currentTargetPos)
		local mySp, myVis = myRoot and camera:WorldToViewportPoint(myRoot.Position)
		if targetVis and mySp and myVis and targetSp.Z > 0 and mySp.Z > 0 then
			local a = Vector2.new(mySp.X, mySp.Y)
			local b = Vector2.new(targetSp.X, targetSp.Y)
			local diff = b - a
			if diff.Magnitude > 4 then
				Tracer.Visible = true
				Tracer.Size = UDim2.new(0, diff.Magnitude, 0, 2)
				Tracer.Position = UDim2.new(0, (a.X + b.X) * 0.5, 0, (a.Y + b.Y) * 0.5)
				Tracer.Rotation = math.deg(math.atan2(diff.Y, diff.X))
			else
				Tracer.Visible = false
			end
		else
			Tracer.Visible = false
		end
	else
		Tracer.Visible = false
	end

	if Config.Combat.Camlock and currentTargetPos and camera then
		local goal = CFrame.lookAt(camera.CFrame.Position, currentTargetPos)
		camera.CFrame = camera.CFrame:Lerp(goal, math.clamp(Config.Combat.Smooth or 0.25, 0.05, 1))
	end

	local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		if Config.General.SpeedOn then hum.WalkSpeed = Config.General.Speed end
		if Config.General.JumpOn then
			hum.UseJumpPower = true
			hum.JumpPower = Config.General.Jump
		end
	end
end))

selectPage("General")
applyThemeVisuals()
autoSave()

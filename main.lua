-- M_M-HUB (Clean Mobile-Safe Build: SafeZone Check + Modern UI + Simple Loader + Live Wallpapers)
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Stats = game:GetService("Stats")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local parentGui = nil
if LocalPlayer then
	pcall(function()
		parentGui = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
	end)
end
if not parentGui then
	pcall(function()
		parentGui = CoreGui
	end)
end

local function attachGui(gui)
	if not gui then
		return
	end
	if parentGui then
		local ok = pcall(function()
			gui.Parent = parentGui
		end)
		if ok and gui.Parent == parentGui then
			return
		end
	end
	if LocalPlayer then
		pcall(function()
			gui.Parent = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		end)
	end
end

-- Clean up old hub GUIs safely
pcall(function()
	local targets = {}
	if parentGui then
		table.insert(targets, parentGui)
	end
	if LocalPlayer then
		local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if pg and not table.find(targets, pg) then
			table.insert(targets, pg)
		end
	end
	for _, container in ipairs(targets) do
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("ScreenGui") and (child.Name:find("MMHub_") or child.Name:find("Darling")) then
				pcall(function()
					child:Destroy()
				end)
			end
		end
	end
end)

local IsScriptRunning = true
local ActiveConnections = {}
local ActiveThreads = {}

local function trackConn(conn)
	if conn then
		table.insert(ActiveConnections, conn)
	end
	return conn
end

local function trackThread(co)
	if co then
		table.insert(ActiveThreads, co)
	end
	return co
end

local function ConnectButton(button, callback)
	if not button then
		return
	end
	pcall(function()
		button.Active = true
		button.Selectable = true
	end)
	local lastClick = 0
	local function fire()
		local now = os.clock()
		if now - lastClick < 0.16 then
			return
		end
		lastClick = now
		if callback then
			task.spawn(function()
				local ok, err = pcall(callback)
				if not ok then
					warn("[M_M-HUB] " .. tostring(err))
				end
			end)
		end
	end
	pcall(function()
		button.Activated:Connect(fire)
	end)
	pcall(function()
		button.MouseButton1Click:Connect(fire)
	end)
	pcall(function()
		button.TouchTap:Connect(fire)
	end)
end

-- ============================================================
-- HELPERS & SAFE-ZONE CHECK
-- ============================================================
local IgnoredPlayers = {}

local function isAlive(char)
	if not char or not char:IsA("Model") then
		return false
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

local function getHRP(char)
	if not char then
		return nil
	end
	return char:FindFirstChild("HumanoidRootPart")
		or char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("Torso")
		or char:FindFirstChild("Head")
end

local function getEquippedTool()
	return LocalPlayer and LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
end

local function getPingMs()
	local ms = 0
	pcall(function()
		local net = Stats:FindFirstChild("Network")
		local srv = net and net:FindFirstChild("ServerStatsItem")
		local pingItem = srv and srv:FindFirstChild("Data Ping")
		if pingItem then
			ms = math.floor(pingItem:GetValue() + 0.5)
		end
	end)
	return math.max(ms, 0)
end

local function getMemoryMb()
	local mb = 0
	pcall(function()
		mb = math.floor(Stats:GetTotalMemoryUsageMb() + 0.5)
	end)
	return math.max(mb, 0)
end

local function isInSafeZone(player)
	if not player then
		return false
	end
	if player:GetAttribute("PvpDisabled") == true or player:GetAttribute("SafeZone") == true then
		return true
	end
	local char = player.Character
	if not char then
		return false
	end
	if char:GetAttribute("SafeZone") == true or char:FindFirstChildWhichIsA("ForceField") then
		return true
	end
	local hrp = getHRP(char)
	if hrp then
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { char }
		local ok, parts = pcall(function()
			return Workspace:GetPartBoundsInRadius(hrp.Position, 24, params)
		end)
		if ok and type(parts) == "table" then
			for _, part in ipairs(parts) do
				local n = string.lower(part.Name)
				local pn = part.Parent and string.lower(part.Parent.Name) or ""
				if n:find("safe") or n:find("spawn") or pn:find("safezone") or pn:find("safe_zone") then
					return true
				end
			end
		end
	end
	return false
end

local function getPlayerStatsInfo(player)
	local level, fruit, bounty = "--", "None", 0
	if not player then
		return level, fruit, bounty
	end
	pcall(function()
		local data = player:FindFirstChild("Data")
		if data then
			local lvl = data:FindFirstChild("Level")
			if lvl then
				level = tostring(lvl.Value)
			end
			local df = data:FindFirstChild("DevilFruit")
			if df and tostring(df.Value) ~= "" then
				fruit = tostring(df.Value):gsub("-%w+", "")
			end
		end
		local ls = player:FindFirstChild("leaderstats")
		if ls then
			local b = ls:FindFirstChild("Bounty/Honor") or ls:FindFirstChild("Bounty")
			if b then
				bounty = tonumber(b.Value) or 0
			end
		end
	end)
	return level, fruit, bounty
end

local function isPlayerBlacklisted(player)
	if not player then
		return false
	end
	return IgnoredPlayers[player.UserId] == true
end

-- ============================================================
-- THEMES, LIVE WALLPAPERS & SYNCED TOGGLES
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
local WALLPAPER_MODES = { "Rain", "Embers", "Starfield", "None" }

local CurrentThemeName = "Purple"
local CurrentAccent = THEMES.Purple
local CurrentWallpaper = "Rain"

local ThemeStrokes, ThemeTexts, ThemeFills, ActiveToggles, TOGGLE_GROUPS = {}, {}, {}, {}, {}
local ControlSetters = {}
local triggerAutoSave = nil

local function SetActiveToggle(toggle, active)
	if not toggle then
		return
	end
	if active then
		ActiveToggles[toggle] = true
		toggle.BackgroundColor3 = CurrentAccent
	else
		ActiveToggles[toggle] = nil
		toggle.BackgroundColor3 = Color3.fromRGB(30, 27, 44)
	end
end

local function SyncToggleGroup(groupKey, state, runCb, skipAutoSave)
	local group = TOGGLE_GROUPS[groupKey]
	if not group then
		return
	end
	for _, entry in ipairs(group) do
		entry.applyVisual(state)
	end
	if runCb and group.callback then
		group.callback(state)
	end
	if not skipAutoSave and triggerAutoSave then
		triggerAutoSave()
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

local function setThemeByName(name, skipAutoSave)
	local col = THEMES[name]
	if not col then
		return
	end
	CurrentThemeName = name
	CurrentAccent = col
	UpdateThemeColors()
	if not skipAutoSave and triggerAutoSave then
		triggerAutoSave()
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

-- ============================================================
-- AIMBOT & TARGET CORE (SAFE-ZONE PROTECTED)
-- ============================================================
local Core = {
	PlayerAimEnabled = false,
	NPCAimEnabled = false,
	TeamCheck = false,
	SafeZoneCheck = true,
	AimMode = "360",
	TargetPriority = "Nearest",
	TargetPart = "HumanoidRootPart",
	MaxRange = 1000,
	PredictionEnabled = true,
	PredictionAmount = 0.12,
	ShowFOV = false,
	FOVRadius = 120,
	FOVMode = "Center",
	CurrentTargetPart = nil,
	CurrentTargetPosition = nil,
	CurrentTargetCharacter = nil,
	LockPlayer = false,
	LockedTargetPlayer = nil,
	SelectedPlayer = nil,
	CharConnections = {},
}

local function isEnemy(targetPlayer, teamCheck)
	if not targetPlayer or targetPlayer == LocalPlayer then
		return false
	end
	if isPlayerBlacklisted(targetPlayer) then
		return false
	end
	if Core.SafeZoneCheck and isInSafeZone(targetPlayer) then
		return false
	end
	local myTeam = LocalPlayer and LocalPlayer.Team
	local targetTeam = targetPlayer.Team
	if teamCheck and myTeam and targetTeam and myTeam == targetTeam then
		return false
	end
	if myTeam and targetTeam and myTeam.Name == "Marines" and targetTeam.Name == "Marines" then
		return false
	end
	return true
end

local function getEntityPart(char)
	if not char then
		return nil
	end
	return char:FindFirstChild(Core.TargetPart or "HumanoidRootPart")
		or getHRP(char)
		or char:FindFirstChildWhichIsA("BasePart")
end

local function getFOVCenter()
	Camera = Workspace.CurrentCamera or Camera
	if Core.FOVMode == "Mouse" and not UserInputService.TouchEnabled then
		local p = UserInputService:GetMouseLocation()
		if p.X > 0 and p.Y > 0 then
			return p
		end
	end
	return Vector2.new((Camera and Camera.ViewportSize.X or 800) / 2, (Camera and Camera.ViewportSize.Y or 600) / 2)
end

local function predictPos(part)
	if not part then
		return nil
	end
	if not Core.PredictionEnabled then
		return part.Position
	end
	local char = part.Parent
	local hrp = char and char:FindFirstChild("HumanoidRootPart") or part
	local vel = hrp.AssemblyLinearVelocity or hrp.Velocity or Vector3.zero
	if vel.Magnitude < 3 then
		return part.Position
	end
	local factor = (Core.PredictionAmount or 0.12) + math.clamp(getPingMs() / 1000, 0, 0.25)
	return part.Position + (vel * math.min(factor, 0.35))
end

local function inScope(worldPos, dist, lpHRP)
	if dist > Core.MaxRange then
		return false, dist
	end
	if Core.AimMode == "FOV" and Camera then
		local sp, onScreen = Camera:WorldToViewportPoint(worldPos)
		if onScreen and sp.Z > 0 then
			local d2 = (Vector2.new(sp.X, sp.Y) - getFOVCenter()).Magnitude
			if d2 <= Core.FOVRadius then
				return true, d2
			end
		end
		return false, dist
	elseif Core.AimMode == "180" then
		local dir = (worldPos - lpHRP.Position).Unit
		return lpHRP.CFrame.LookVector:Dot(dir) >= 0, dist
	end
	return true, dist
end

local function resolvePlayerTarget(lpHRP)
	if not lpHRP then
		return nil, nil, nil, nil
	end
	local myPos = lpHRP.Position
	if Core.SelectedPlayer and isEnemy(Core.SelectedPlayer, Core.TeamCheck) and isAlive(Core.SelectedPlayer.Character) then
		local part = getEntityPart(Core.SelectedPlayer.Character)
		if part and (part.Position - myPos).Magnitude <= Core.MaxRange then
			return part, predictPos(part), Core.SelectedPlayer.Character, Core.SelectedPlayer
		end
	end
	if Core.LockPlayer and Core.LockedTargetPlayer and isEnemy(Core.LockedTargetPlayer, Core.TeamCheck) and isAlive(Core.LockedTargetPlayer.Character) then
		local part = getEntityPart(Core.LockedTargetPlayer.Character)
		if part and (part.Position - myPos).Magnitude <= Core.MaxRange then
			return part, predictPos(part), Core.LockedTargetPlayer.Character, Core.LockedTargetPlayer
		end
		Core.LockedTargetPlayer = nil
	end

	local bestPart, bestScore, bestChar, bestPl = nil, math.huge, nil, nil
	for _, pl in ipairs(Players:GetPlayers()) do
		if isEnemy(pl, Core.TeamCheck) and isAlive(pl.Character) then
			local part = getEntityPart(pl.Character)
			if part then
				local allowed, score = inScope(part.Position, (part.Position - myPos).Magnitude, lpHRP)
				if allowed then
					if Core.TargetPriority == "Low HP" then
						local hum = pl.Character:FindFirstChildOfClass("Humanoid")
						score = hum and hum.Health or score
					elseif Core.TargetPriority == "Looking At Me" then
						local pHRP = getHRP(pl.Character)
						if pHRP then
							score = 1 - pHRP.CFrame.LookVector:Dot((myPos - pHRP.Position).Unit)
						end
					end
					if score < bestScore then
						bestScore, bestPart, bestChar, bestPl = score, part, pl.Character, pl
					end
				end
			end
		end
	end
	return bestPart, predictPos(bestPart), bestChar, bestPl
end

local function resolveNPCTarget(lpHRP)
	if not lpHRP then
		return nil, nil, nil
	end
	local myPos = lpHRP.Position
	local bestPart, bestDist, bestChar = nil, math.huge, nil
	local folder = Workspace:FindFirstChild("Enemies")
	if folder then
		for _, mob in ipairs(folder:GetChildren()) do
			if mob:IsA("Model") and not Players:GetPlayerFromCharacter(mob) and isAlive(mob) then
				local part = getEntityPart(mob)
				if part then
					local allowed, score = inScope(part.Position, (part.Position - myPos).Magnitude, lpHRP)
					if allowed and score < bestDist then
						bestDist, bestPart, bestChar = score, part, mob
					end
				end
			end
		end
	end
	return bestPart, predictPos(bestPart), bestChar
end

-- ============================================================
-- ESP & CLIENT TWEAKS
-- ============================================================
local ESP = {
	Enabled = false,
	Boxes = true,
	Names = true,
	Health = true,
	Distance = true,
	Cache = {},
}

local ESPOverlay = Instance.new("ScreenGui")
ESPOverlay.Name = "MMHub_ESPOverlay"
ESPOverlay.ResetOnSpawn = false
ESPOverlay.IgnoreGuiInset = true
ESPOverlay.DisplayOrder = 9998
attachGui(ESPOverlay)

local function cleanupESP(entry)
	if not entry then
		return
	end
	if entry.Container then
		pcall(function()
			entry.Container:Destroy()
		end)
	end
end

local function createESP(player)
	local container = Instance.new("Frame", ESPOverlay)
	container.Name = "ESP_" .. player.Name
	container.BackgroundTransparency = 1
	container.BorderSizePixel = 0
	container.Visible = false

	local box = Instance.new("Frame", container)
	box.Size = UDim2.fromScale(1, 1)
	box.BackgroundTransparency = 1
	box.BorderSizePixel = 0
	local stroke = Instance.new("UIStroke", box)
	stroke.Color = Color3.fromRGB(255, 255, 255)
	stroke.Thickness = 1.4

	local nameLbl = Instance.new("TextLabel", container)
	nameLbl.Position = UDim2.new(0, 0, 0, -15)
	nameLbl.Size = UDim2.new(1, 0, 0, 14)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextSize = 11
	nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameLbl.TextStrokeTransparency = 0

	local infoLbl = Instance.new("TextLabel", container)
	infoLbl.Position = UDim2.new(0, 0, 1, 1)
	infoLbl.Size = UDim2.new(1, 0, 0, 13)
	infoLbl.BackgroundTransparency = 1
	infoLbl.Font = Enum.Font.Gotham
	infoLbl.TextSize = 10
	infoLbl.TextColor3 = Color3.fromRGB(220, 220, 225)
	infoLbl.TextStrokeTransparency = 0

	return { Player = player, Container = container, Box = box, NameLbl = nameLbl, InfoLbl = infoLbl }
end

local function stepESP()
	if not ESP.Enabled or not IsScriptRunning then
		ESPOverlay.Enabled = false
		return
	end
	ESPOverlay.Enabled = true
	local cam = Workspace.CurrentCamera
	local lpHRP = getHRP(LocalPlayer and LocalPlayer.Character)

	for p, entry in pairs(ESP.Cache) do
		if not p or not p.Parent then
			cleanupESP(entry)
			ESP.Cache[p] = nil
		end
	end

	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then
			local entry = ESP.Cache[p] or createESP(p)
			ESP.Cache[p] = entry
			local char = p.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not cam or not char or not hrp or not hum or hum.Health <= 0 then
				entry.Container.Visible = false
			else
				local sp, onScreen = cam:WorldToViewportPoint(hrp.Position)
				if not onScreen or sp.Z <= 0 then
					entry.Container.Visible = false
				else
					local top = cam:WorldToViewportPoint(hrp.Position + Vector3.new(0, 2.8, 0))
					local bot = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.2, 0))
					local h = math.clamp(math.abs(top.Y - bot.Y), 14, 1600)
					local w = math.clamp(h * 0.65, 10, 1100)
					entry.Container.Position = UDim2.fromOffset(sp.X - w / 2, sp.Y - h / 2)
					entry.Container.Size = UDim2.fromOffset(w, h)
					entry.Container.Visible = true
					entry.Box.Visible = ESP.Boxes
					entry.NameLbl.Visible = ESP.Names
					entry.NameLbl.Text = p.DisplayName .. (isInSafeZone(p) and " [SAFE]" or "")
					entry.InfoLbl.Visible = ESP.Health or ESP.Distance
					local dist = lpHRP and math.floor((hrp.Position - lpHRP.Position).Magnitude) or 0
					local hp = math.floor((hum.Health / math.max(hum.MaxHealth, 1)) * 100)
					entry.InfoLbl.Text = (ESP.Health and ("HP " .. hp .. "%") or "") .. ((ESP.Health and ESP.Distance) and " | " or "") .. (ESP.Distance and (dist .. "m") or "")
				end
			end
		end
	end
end

local ClientTweaks = {
	BoostEnabled = false,
	NoAnimEnabled = false,
	NoAnimConn = nil,
}

local function setFPSBoost(state)
	ClientTweaks.BoostEnabled = (state == true)
	pcall(function()
		Lighting.GlobalShadows = not ClientTweaks.BoostEnabled
		Lighting.FogEnd = ClientTweaks.BoostEnabled and 1e5 or 1000
	end)
end

local function setNoAnimations(state)
	ClientTweaks.NoAnimEnabled = (state == true)
	if ClientTweaks.NoAnimEnabled and not ClientTweaks.NoAnimConn then
		ClientTweaks.NoAnimConn = RunService.Stepped:Connect(function()
			if not ClientTweaks.NoAnimEnabled or not IsScriptRunning then
				return
			end
			local hum = LocalPlayer and LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
			local animator = hum and hum:FindFirstChildOfClass("Animator")
			if animator then
				for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
					if track.Priority ~= Enum.AnimationPriority.Action then
						pcall(function()
							track:Stop(0)
						end)
					end
				end
			end
		end)
	elseif not ClientTweaks.NoAnimEnabled and ClientTweaks.NoAnimConn then
		pcall(function()
			ClientTweaks.NoAnimConn:Disconnect()
		end)
		ClientTweaks.NoAnimConn = nil
	end
end

-- ============================================================
-- FOV CIRCLE & MODERN UI + SIMPLE LOADER + LIVE WALLPAPERS
-- ============================================================
local FovGui = Instance.new("ScreenGui")
FovGui.Name = "MMHub_FOV"
FovGui.ResetOnSpawn = false
FovGui.IgnoreGuiInset = true
FovGui.DisplayOrder = 9999
attachGui(FovGui)

local FovRing = Instance.new("Frame", FovGui)
FovRing.AnchorPoint = Vector2.new(0.5, 0.5)
FovRing.BackgroundTransparency = 1
FovRing.Visible = false
Instance.new("UICorner", FovRing).CornerRadius = UDim.new(1, 0)
RegisterThemeStroke(Instance.new("UIStroke", FovRing))

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MMHub_MainGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 10000
attachGui(ScreenGui)

local DEFAULT_STATS_POS = UDim2.new(0, 14, 0.72, 0)
local StatsHud = Instance.new("Frame", ScreenGui)
StatsHud.Name = "MMHub_StatsHud"
StatsHud.Size = UDim2.new(0, 184, 0, 52)
StatsHud.Position = DEFAULT_STATS_POS
StatsHud.BackgroundColor3 = Color3.fromRGB(13, 12, 20)
StatsHud.BackgroundTransparency = 0.2
StatsHud.BorderSizePixel = 0
StatsHud.Active = true
StatsHud.Draggable = true
StatsHud.Visible = false
StatsHud.ZIndex = 115
Instance.new("UICorner", StatsHud).CornerRadius = UDim.new(0, 11)
RegisterThemeStroke(Instance.new("UIStroke", StatsHud))

local statsHudTop = Instance.new("TextLabel", StatsHud)
statsHudTop.Size = UDim2.new(1, -12, 0, 18)
statsHudTop.Position = UDim2.new(0, 8, 0, 4)
statsHudTop.BackgroundTransparency = 1
statsHudTop.Text = "FPS: --  |  PING: -- ms"
statsHudTop.Font = Enum.Font.GothamBold
statsHudTop.TextSize = 10.5
statsHudTop.TextColor3 = Color3.fromRGB(255, 255, 255)
statsHudTop.TextXAlignment = Enum.TextXAlignment.Left
statsHudTop.ZIndex = 116

local statsHudSub = Instance.new("TextLabel", StatsHud)
statsHudSub.Size = UDim2.new(1, -12, 0, 18)
statsHudSub.Position = UDim2.new(0, 8, 0, 24)
statsHudSub.BackgroundTransparency = 1
statsHudSub.Text = "MEM: -- MB  |  TEAM: --"
statsHudSub.Font = Enum.Font.GothamMedium
statsHudSub.TextSize = 9.5
statsHudSub.TextColor3 = Color3.fromRGB(185, 182, 210)
statsHudSub.TextXAlignment = Enum.TextXAlignment.Left
statsHudSub.ZIndex = 116

local DEFAULT_LOCK_POS = UDim2.new(1, -198, 0.28, 0)
local PvPLockPanel = Instance.new("Frame", ScreenGui)
PvPLockPanel.Name = "MMHub_LockPanel"
PvPLockPanel.Size = UDim2.new(0, 184, 0, 86)
PvPLockPanel.Position = DEFAULT_LOCK_POS
PvPLockPanel.BackgroundColor3 = Color3.fromRGB(13, 12, 20)
PvPLockPanel.BackgroundTransparency = 0.2
PvPLockPanel.BorderSizePixel = 0
PvPLockPanel.Active = true
PvPLockPanel.Draggable = true
PvPLockPanel.Visible = false
PvPLockPanel.ZIndex = 120
Instance.new("UICorner", PvPLockPanel).CornerRadius = UDim.new(0, 11)
RegisterThemeStroke(Instance.new("UIStroke", PvPLockPanel))

local lockPanelTitle = Instance.new("TextLabel", PvPLockPanel)
lockPanelTitle.Size = UDim2.new(1, -14, 0, 18)
lockPanelTitle.Position = UDim2.new(0, 8, 0, 4)
lockPanelTitle.BackgroundTransparency = 1
lockPanelTitle.Text = "LOCK: NONE"
lockPanelTitle.Font = Enum.Font.GothamBold
lockPanelTitle.TextSize = 10.5
lockPanelTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
lockPanelTitle.TextXAlignment = Enum.TextXAlignment.Left
lockPanelTitle.TextTruncate = Enum.TextTruncate.AtEnd
lockPanelTitle.ZIndex = 121

local lockPanelMeta = Instance.new("TextLabel", PvPLockPanel)
lockPanelMeta.Size = UDim2.new(1, -14, 0, 16)
lockPanelMeta.Position = UDim2.new(0, 8, 0, 22)
lockPanelMeta.BackgroundTransparency = 1
lockPanelMeta.Text = "HP: --  |  DIST: --m"
lockPanelMeta.Font = Enum.Font.GothamMedium
lockPanelMeta.TextSize = 9
lockPanelMeta.TextColor3 = Color3.fromRGB(185, 182, 210)
lockPanelMeta.TextXAlignment = Enum.TextXAlignment.Left
lockPanelMeta.ZIndex = 121

local lockBtnMini = Instance.new("TextButton", PvPLockPanel)
lockBtnMini.Size = UDim2.new(0.48, -6, 0, 20)
lockBtnMini.Position = UDim2.new(0, 6, 0, 42)
lockBtnMini.BackgroundColor3 = Color3.fromRGB(24, 21, 36)
lockBtnMini.Text = "Lock / Unlock"
lockBtnMini.Font = Enum.Font.GothamBold
lockBtnMini.TextSize = 8.5
lockBtnMini.TextColor3 = Color3.fromRGB(255, 255, 255)
lockBtnMini.ZIndex = 121
Instance.new("UICorner", lockBtnMini).CornerRadius = UDim.new(0, 7)

local nextBtnMini = Instance.new("TextButton", PvPLockPanel)
nextBtnMini.Size = UDim2.new(0.48, -6, 0, 20)
nextBtnMini.Position = UDim2.new(0.5, 2, 0, 42)
nextBtnMini.BackgroundColor3 = Color3.fromRGB(24, 21, 36)
nextBtnMini.Text = "Next Target"
nextBtnMini.Font = Enum.Font.GothamBold
nextBtnMini.TextSize = 8.5
nextBtnMini.TextColor3 = Color3.fromRGB(255, 255, 255)
nextBtnMini.ZIndex = 121
Instance.new("UICorner", nextBtnMini).CornerRadius = UDim.new(0, 7)

local ignoreBtnMini = Instance.new("TextButton", PvPLockPanel)
ignoreBtnMini.Size = UDim2.new(0.48, -6, 0, 18)
ignoreBtnMini.Position = UDim2.new(0, 6, 0, 64)
ignoreBtnMini.BackgroundColor3 = Color3.fromRGB(95, 28, 36)
ignoreBtnMini.Text = "Ignore Target"
ignoreBtnMini.Font = Enum.Font.GothamBold
ignoreBtnMini.TextSize = 8.5
ignoreBtnMini.TextColor3 = Color3.fromRGB(255, 255, 255)
ignoreBtnMini.ZIndex = 121
Instance.new("UICorner", ignoreBtnMini).CornerRadius = UDim.new(0, 7)

local clearIgnBtnMini = Instance.new("TextButton", PvPLockPanel)
clearIgnBtnMini.Size = UDim2.new(0.48, -6, 0, 18)
clearIgnBtnMini.Position = UDim2.new(0.5, 2, 0, 64)
clearIgnBtnMini.BackgroundColor3 = Color3.fromRGB(34, 30, 50)
clearIgnBtnMini.Text = "Clear Ignored"
clearIgnBtnMini.Font = Enum.Font.GothamBold
clearIgnBtnMini.TextSize = 8.5
clearIgnBtnMini.TextColor3 = Color3.fromRGB(255, 255, 255)
clearIgnBtnMini.ZIndex = 121
Instance.new("UICorner", clearIgnBtnMini).CornerRadius = UDim.new(0, 7)

local FloatingOpen = Instance.new("TextButton", ScreenGui)
FloatingOpen.Name = "MMHub_FloatingOpen"
FloatingOpen.Size = UDim2.new(0, 48, 0, 48)
FloatingOpen.Position = UDim2.new(0, 14, 0.22, 0)
FloatingOpen.BackgroundColor3 = Color3.fromRGB(15, 13, 22)
FloatingOpen.Text = "M_M"
FloatingOpen.Font = Enum.Font.GothamBlack
FloatingOpen.TextSize = 12
FloatingOpen.TextColor3 = Color3.fromRGB(255, 255, 255)
FloatingOpen.Visible = false
FloatingOpen.ZIndex = 100
Instance.new("UICorner", FloatingOpen).CornerRadius = UDim.new(0, 12)
RegisterThemeStroke(Instance.new("UIStroke", FloatingOpen))

local Main = Instance.new("Frame", ScreenGui)
Main.Name = "MMHub_MainWindow"
Main.Size = UDim2.new(0, 470, 0, 322)
Main.Position = UDim2.new(0.5, -235, 0.5, -161)
Main.BackgroundColor3 = Color3.fromRGB(11, 10, 17)
Main.BackgroundTransparency = 0.16
Main.BorderSizePixel = 0
Main.ClipsDescendants = true
Main.Active = true
Main.Visible = false
Main.ZIndex = 10
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 16)
local MainStroke = Instance.new("UIStroke", Main)
MainStroke.Thickness = 1.25
MainStroke.Transparency = 0.2
RegisterThemeStroke(MainStroke)

local bgGrad = Instance.new("UIGradient", Main)
bgGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 17, 32)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 9, 16)),
})
bgGrad.Rotation = 135

-- Live Wallpaper Layer
local WallpaperLayer = Instance.new("Frame", Main)
WallpaperLayer.Name = "LiveWallpaperLayer"
WallpaperLayer.Size = UDim2.fromScale(1, 1)
WallpaperLayer.BackgroundTransparency = 1
WallpaperLayer.BorderSizePixel = 0
WallpaperLayer.ZIndex = 11

local particles = {}
for _ = 1, 22 do
	local p = Instance.new("Frame", WallpaperLayer)
	p.BorderSizePixel = 0
	p.ZIndex = 11
	Instance.new("UICorner", p).CornerRadius = UDim.new(1, 0)
	table.insert(particles, {
		frame = p,
		x = math.random(),
		y = math.random(),
		speed = 0.25 + (math.random() * 0.45),
		drift = (math.random() - 0.5) * 0.12,
		size = math.random(2, 4),
	})
end

local function stepWallpaper(dt)
	if CurrentWallpaper == "None" then
		WallpaperLayer.Visible = false
		return
	end
	WallpaperLayer.Visible = true
	local w = math.max(WallpaperLayer.AbsoluteSize.X, 470)
	local h = math.max(WallpaperLayer.AbsoluteSize.Y, 322)
	for _, pt in ipairs(particles) do
		if CurrentWallpaper == "Rain" then
			pt.x = (pt.x - (0.08 * dt)) % 1
			pt.y = (pt.y + (pt.speed * 1.45 * dt)) % 1
			pt.frame.Size = UDim2.fromOffset(1.5, pt.size * 3)
			pt.frame.Rotation = 10
			pt.frame.BackgroundColor3 = CurrentAccent
			pt.frame.BackgroundTransparency = 0.68
		elseif CurrentWallpaper == "Embers" then
			pt.x = (pt.x + (pt.drift * dt)) % 1
			pt.y = (pt.y - (pt.speed * 0.55 * dt)) % 1
			if pt.y < 0 then
				pt.y = 1
			end
			pt.frame.Size = UDim2.fromOffset(pt.size, pt.size)
			pt.frame.Rotation = 0
			pt.frame.BackgroundColor3 = CurrentAccent
			pt.frame.BackgroundTransparency = 0.55
		elseif CurrentWallpaper == "Starfield" then
			pt.x = (pt.x + (pt.drift * 0.4 * dt)) % 1
			pt.y = (pt.y + (pt.drift * 0.4 * dt)) % 1
			pt.frame.Size = UDim2.fromOffset(2, 2)
			pt.frame.Rotation = 0
			pt.frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			pt.frame.BackgroundTransparency = 0.65
		end
		pt.frame.Position = UDim2.fromOffset(pt.x * w, pt.y * h)
	end
end

-- Simple Loading Overlay
local LoaderFrame = Instance.new("Frame", ScreenGui)
LoaderFrame.Name = "MMHub_SimpleLoader"
LoaderFrame.Size = UDim2.new(0, 210, 0, 74)
LoaderFrame.Position = UDim2.new(0.5, -105, 0.5, -37)
LoaderFrame.BackgroundColor3 = Color3.fromRGB(14, 12, 22)
LoaderFrame.BorderSizePixel = 0
LoaderFrame.ZIndex = 200
Instance.new("UICorner", LoaderFrame).CornerRadius = UDim.new(0, 12)
RegisterThemeStroke(Instance.new("UIStroke", LoaderFrame))

local loaderTitle = Instance.new("TextLabel", LoaderFrame)
loaderTitle.Size = UDim2.new(1, -16, 0, 22)
loaderTitle.Position = UDim2.new(0, 8, 0, 10)
loaderTitle.BackgroundTransparency = 1
loaderTitle.Text = "M_M-HUB"
loaderTitle.Font = Enum.Font.GothamBlack
loaderTitle.TextSize = 14
loaderTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
loaderTitle.ZIndex = 201

local loaderBarBg = Instance.new("Frame", LoaderFrame)
loaderBarBg.Size = UDim2.new(1, -24, 0, 6)
loaderBarBg.Position = UDim2.new(0, 12, 0, 44)
loaderBarBg.BackgroundColor3 = Color3.fromRGB(28, 25, 42)
loaderBarBg.BorderSizePixel = 0
loaderBarBg.ZIndex = 201
Instance.new("UICorner", loaderBarBg).CornerRadius = UDim.new(1, 0)

local loaderBarFill = Instance.new("Frame", loaderBarBg)
loaderBarFill.Size = UDim2.new(0, 0, 1, 0)
loaderBarFill.BorderSizePixel = 0
loaderBarFill.ZIndex = 202
Instance.new("UICorner", loaderBarFill).CornerRadius = UDim.new(1, 0)
RegisterThemeFill(loaderBarFill)

local topAccentBar = Instance.new("Frame", Main)
topAccentBar.Size = UDim2.new(1, 0, 0, 2)
topAccentBar.BorderSizePixel = 0
topAccentBar.ZIndex = 17
RegisterThemeFill(topAccentBar)

local Header = Instance.new("Frame", Main)
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 42)
Header.Position = UDim2.new(0, 0, 0, 2)
Header.BackgroundColor3 = Color3.fromRGB(16, 14, 24)
Header.BackgroundTransparency = 0.35
Header.BorderSizePixel = 0
Header.ZIndex = 15

local Title = Instance.new("TextLabel", Header)
Title.Position = UDim2.new(0, 14, 0, 7)
Title.Size = UDim2.new(1, -96, 0, 16)
Title.BackgroundTransparency = 1
Title.Text = "M_M-HUB"
Title.Font = Enum.Font.GothamBlack
Title.TextSize = 13.5
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.ZIndex = 16

local SubTitle = Instance.new("TextLabel", Header)
SubTitle.Position = UDim2.new(0, 14, 0, 23)
SubTitle.Size = UDim2.new(1, -96, 0, 13)
SubTitle.BackgroundTransparency = 1
SubTitle.Text = "RightShift / Insert to Toggle  •  SafeZone Protected"
SubTitle.Font = Enum.Font.GothamMedium
SubTitle.TextSize = 8.5
SubTitle.TextColor3 = Color3.fromRGB(185, 182, 210)
SubTitle.TextXAlignment = Enum.TextXAlignment.Left
SubTitle.ZIndex = 16

local PvPConfig = {
	CamlockRange = 800,
	Smooth = 0.85,
	FastAttack = false,
	AttackRange = 85,
	AttackDelay = 0.08,
	AutoBuso = false,
	AutoKen = false,
	AutoV3 = false,
	ComboIncludeV = false,
	AutoCombo = false,
	ComboDelay = 0.25,
	ShowStatsHud = false,
	ShowLockHud = false,
	AutoSaveEnabled = false,
}

local function createHeaderBtn(symbol, offsetRight, color, callback)
	local btn = Instance.new("TextButton", Header)
	btn.Size = UDim2.new(0, 24, 0, 24)
	btn.Position = UDim2.new(1, offsetRight, 0.5, -12)
	btn.BackgroundColor3 = Color3.fromRGB(22, 19, 34)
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
	ESP.Enabled = false
	setFPSBoost(false)
	setNoAnimations(false)
	for _, th in ipairs(ActiveThreads) do
		pcall(task.cancel, th)
	end
	for _, c in ipairs(ActiveConnections) do
		pcall(function()
			c:Disconnect()
		end)
	end
	for _, g in ipairs({ ESPOverlay, FovGui, ScreenGui }) do
		pcall(function()
			g:Destroy()
		end)
	end
end)

ConnectButton(FloatingOpen, function()
	FloatingOpen.Visible = false
	Main.Visible = true
end)

local dragging, dragStart, startPos
trackConn(Header.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging, dragStart, startPos = true, input.Position, Main.Position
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
BottomDock.Size = UDim2.new(0, 108, 1, -54)
BottomDock.Position = UDim2.new(0, 8, 0, 48)
BottomDock.BackgroundColor3 = Color3.fromRGB(14, 12, 22)
BottomDock.BackgroundTransparency = 0.52
BottomDock.BorderSizePixel = 0
BottomDock.ScrollBarThickness = 0
BottomDock.AutomaticCanvasSize = Enum.AutomaticSize.Y
BottomDock.CanvasSize = UDim2.new(0, 0, 0, 0)
BottomDock.ZIndex = 15
Instance.new("UICorner", BottomDock).CornerRadius = UDim.new(0, 12)
RegisterThemeStroke(Instance.new("UIStroke", BottomDock))
Instance.new("UIListLayout", BottomDock).Padding = UDim.new(0, 4)
local dockPad = Instance.new("UIPadding", BottomDock)
dockPad.PaddingTop = UDim.new(0, 6)
dockPad.PaddingLeft = UDim.new(0, 5)
dockPad.PaddingRight = UDim.new(0, 5)

local PageContainer = Instance.new("Frame", Main)
PageContainer.Name = "PageContainer"
PageContainer.Size = UDim2.new(1, -130, 1, -54)
PageContainer.Position = UDim2.new(0, 122, 0, 48)
PageContainer.BackgroundTransparency = 1
PageContainer.ZIndex = 12

local Pages, DockButtons = {}, {}

local function SelectTab(tabId)
	for id, p in pairs(Pages) do
		p.Visible = (id == tabId)
	end
	for id, btn in pairs(DockButtons) do
		btn.BackgroundColor3 = (id == tabId) and CurrentAccent or Color3.fromRGB(21, 18, 32)
	end
end

local function CreateTab(tabId, labelText)
	local page = Instance.new("ScrollingFrame", PageContainer)
	page.Name = tabId .. "Page"
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundTransparency = 1
	page.ScrollBarThickness = 3
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.Visible = false
	page.ZIndex = 13
	Instance.new("UIListLayout", page).Padding = UDim.new(0, 6)
	Instance.new("UIPadding", page).PaddingRight = UDim.new(0, 4)
	Pages[tabId] = page

	local btn = Instance.new("TextButton", BottomDock)
	btn.Size = UDim2.new(1, 0, 0, 27)
	btn.BackgroundColor3 = Color3.fromRGB(21, 18, 32)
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
	card.BackgroundColor3 = Color3.fromRGB(16, 14, 24)
	card.BackgroundTransparency = 0.48
	card.ZIndex = 14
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
	Instance.new("UIListLayout", card).Padding = UDim.new(0, 5)

	if cardTitle then
		local hdr = Instance.new("TextLabel", card)
		hdr.Size = UDim2.new(1, 0, 0, 14)
		hdr.BackgroundTransparency = 1
		hdr.Text = cardTitle
		hdr.Font = Enum.Font.GothamBold
		hdr.TextSize = 9.5
		hdr.TextXAlignment = Enum.TextXAlignment.Left
		hdr.ZIndex = 15
		RegisterThemeText(hdr)
	end
	return card
end

local function AddLabel(parentCard, text, height)
	local lbl = Instance.new("TextLabel", parentCard)
	lbl.Size = UDim2.new(1, 0, 0, height or 20)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 9.5
	lbl.TextColor3 = Color3.fromRGB(235, 230, 255)
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextWrapped = true
	lbl.ZIndex = 15
	return lbl
end

local function AddToggle(parentCard, titleText, descText, defaultState, callback, syncKey)
	local state = (defaultState == true)
	local row = Instance.new("TextButton", parentCard)
	row.Size = UDim2.new(1, 0, 0, descText and 36 or 28)
	row.BackgroundColor3 = Color3.fromRGB(20, 17, 30)
	row.BackgroundTransparency = 0.45
	row.Text = ""
	row.ZIndex = 15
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
	tLbl.ZIndex = 16

	if descText then
		local dLbl = Instance.new("TextLabel", row)
		dLbl.Size = UDim2.new(1, -52, 0, 12)
		dLbl.Position = UDim2.new(0, 8, 0, 19)
		dLbl.BackgroundTransparency = 1
		dLbl.Text = descText
		dLbl.Font = Enum.Font.Gotham
		dLbl.TextSize = 8
		dLbl.TextColor3 = Color3.fromRGB(165, 160, 190)
		dLbl.TextXAlignment = Enum.TextXAlignment.Left
		dLbl.ZIndex = 16
	end

	local switch = Instance.new("Frame", row)
	switch.Size = UDim2.new(0, 34, 0, 18)
	switch.Position = UDim2.new(1, -42, 0.5, -9)
	switch.ZIndex = 16
	Instance.new("UICorner", switch).CornerRadius = UDim.new(1, 0)
	SetActiveToggle(switch, state)

	local knob = Instance.new("Frame", switch)
	knob.Size = UDim2.new(0, 12, 0, 12)
	knob.Position = state and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.ZIndex = 17
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	local function applyVisual(nextState)
		state = (nextState == true)
		SetActiveToggle(switch, state)
		TweenService:Create(switch, TweenInfo.new(0.15), { BackgroundColor3 = state and CurrentAccent or Color3.fromRGB(30, 27, 42) }):Play()
		TweenService:Create(knob, TweenInfo.new(0.15), { Position = state and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6) }):Play()
	end

	local key = syncKey or titleText
	if not TOGGLE_GROUPS[key] then
		TOGGLE_GROUPS[key] = { callback = callback }
	elseif callback and not TOGGLE_GROUPS[key].callback then
		TOGGLE_GROUPS[key].callback = callback
	end
	table.insert(TOGGLE_GROUPS[key], { applyVisual = applyVisual })
	ControlSetters[key] = function(val)
		SyncToggleGroup(key, val == true, true, true)
	end
	ConnectButton(row, function()
		SyncToggleGroup(key, not state, true, false)
	end)
end

local function AddSlider(parentCard, titleText, minVal, maxVal, defaultVal, stepVal, callback, saveKey)
	local currentVal = defaultVal or minVal
	stepVal = stepVal or 1

	local container = Instance.new("Frame", parentCard)
	container.Size = UDim2.new(1, 0, 0, 42)
	container.BackgroundColor3 = Color3.fromRGB(20, 17, 30)
	container.BackgroundTransparency = 0.45
	container.ZIndex = 15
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
	tLbl.ZIndex = 16

	local vLbl = Instance.new("TextLabel", container)
	vLbl.Size = UDim2.new(0, 46, 0, 15)
	vLbl.Position = UDim2.new(1, -54, 0, 4)
	vLbl.BackgroundTransparency = 1
	vLbl.Text = tostring(currentVal)
	vLbl.Font = Enum.Font.GothamBold
	vLbl.TextSize = 9
	vLbl.TextXAlignment = Enum.TextXAlignment.Right
	vLbl.ZIndex = 16
	RegisterThemeText(vLbl)

	local trk = Instance.new("TextButton", container)
	trk.Size = UDim2.new(1, -16, 0, 8)
	trk.Position = UDim2.new(0, 8, 0, 25)
	trk.BackgroundColor3 = Color3.fromRGB(30, 27, 44)
	trk.Text = ""
	trk.ZIndex = 16
	Instance.new("UICorner", trk).CornerRadius = UDim.new(1, 0)

	local fill = Instance.new("Frame", trk)
	fill.Size = UDim2.new(math.clamp((currentVal - minVal) / (maxVal - minVal), 0, 1), 0, 1, 0)
	fill.ZIndex = 16
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	RegisterThemeFill(fill)

	local function applyValue(val, skipAutoSave)
		local num = tonumber(val) or minVal
		local stepped = math.floor((num / stepVal) + 0.5) * stepVal
		currentVal = math.clamp(stepped, minVal, maxVal)
		fill.Size = UDim2.new((currentVal - minVal) / (maxVal - minVal), 0, 1, 0)
		vLbl.Text = tostring(currentVal)
		if callback then
			callback(currentVal)
		end
		if not skipAutoSave and triggerAutoSave then
			triggerAutoSave()
		end
	end

	if saveKey then
		ControlSetters[saveKey] = function(val)
			applyValue(val, true)
		end
	end

	local sliding = false
	local function updateFromX(xPos)
		if trk.AbsoluteSize.X <= 0 then
			return
		end
		local f = math.clamp((xPos - trk.AbsolutePosition.X) / trk.AbsoluteSize.X, 0, 1)
		applyValue(minVal + (maxVal - minVal) * f, false)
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

local function AddChoice(parentCard, labelText, values, defaultIndex, callback, saveKey)
	local idx = defaultIndex or 1
	local btn = Instance.new("TextButton", parentCard)
	btn.Size = UDim2.new(1, 0, 0, 28)
	btn.BackgroundColor3 = Color3.fromRGB(22, 19, 34)
	btn.BackgroundTransparency = 0.42
	btn.Text = labelText .. ": " .. tostring(values[idx])
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 9
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.ZIndex = 15
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
	local st = Instance.new("UIStroke", btn)
	st.Thickness = 0.8
	RegisterThemeStroke(st)

	local function applyChoice(val, skipAutoSave)
		local found = nil
		for i, v in ipairs(values) do
			if tostring(v) == tostring(val) then
				found = i
				break
			end
		end
		idx = found or 1
		btn.Text = labelText .. ": " .. tostring(values[idx])
		if callback then
			callback(values[idx], idx)
		end
		if not skipAutoSave and triggerAutoSave then
			triggerAutoSave()
		end
	end

	if saveKey then
		ControlSetters[saveKey] = function(val)
			applyChoice(val, true)
		end
	end

	ConnectButton(btn, function()
		local nextIdx = (idx % #values) + 1
		applyChoice(values[nextIdx], false)
	end)
end

local function AddButton(parentCard, btnText, callback)
	local btn = Instance.new("TextButton", parentCard)
	btn.Size = UDim2.new(1, 0, 0, 28)
	btn.BackgroundColor3 = Color3.fromRGB(25, 22, 38)
	btn.BackgroundTransparency = 0.38
	btn.Text = btnText
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 9.5
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.ZIndex = 15
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
	local st = Instance.new("UIStroke", btn)
	st.Thickness = 0.9
	RegisterThemeStroke(st)
	ConnectButton(btn, callback)
	return btn
end

-- ============================================================
-- LOCK, DISTRACTION FILTER & COMBAT HELPERS
-- ============================================================
local lockStatusLbl, ignoredCountLbl = nil, nil

local function countIgnored()
	local c = 0
	for _ in pairs(IgnoredPlayers) do
		c += 1
	end
	return c
end

local function refreshLockLabels()
	local active = Core.LockedTargetPlayer or Core.SelectedPlayer
	local nameStr = active and tostring(active.DisplayName or active.Name) or "None"
	local modeTag = Core.LockPlayer and "LOCKED" or (Core.SelectedPlayer and "SELECTED" or "AUTO")
	local ign = countIgnored()

	if lockStatusLbl then
		lockStatusLbl.Text = string.format("[%s] Target: %s", modeTag, nameStr)
	end
	if ignoredCountLbl then
		ignoredCountLbl.Text = string.format("Ignored Distractions: %d", ign)
	end
	lockPanelTitle.Text = (Core.LockPlayer and "LOCK: " or "TARGET: ") .. nameStr

	if active and active.Character then
		local hum = active.Character:FindFirstChildOfClass("Humanoid")
		local tHRP = getHRP(active.Character)
		local myHRP = getHRP(LocalPlayer and LocalPlayer.Character)
		local hpStr = hum and (math.floor(hum.Health) .. "/" .. math.floor(hum.MaxHealth)) or "--"
		local distStr = (tHRP and myHRP) and (math.floor((tHRP.Position - myHRP.Position).Magnitude) .. "m") or "--m"
		lockPanelMeta.Text = string.format("HP: %s  |  DIST: %s", hpStr, distStr)
	else
		lockPanelMeta.Text = string.format("IGNORED: %d  |  READY", ign)
	end
end

local function cycleTarget()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if isEnemy(p, Core.TeamCheck) and isAlive(p.Character) then
			table.insert(list, p)
		end
	end
	if #list == 0 then
		Core.SelectedPlayer = nil
		if not Core.LockPlayer then
			Core.LockedTargetPlayer = nil
		end
		refreshLockLabels()
		return
	end
	local cur = Core.LockedTargetPlayer or Core.SelectedPlayer
	local nextIdx = 1
	if cur then
		for i, p in ipairs(list) do
			if p == cur then
				nextIdx = (i % #list) + 1
				break
			end
		end
	end
	local chosen = list[nextIdx]
	Core.SelectedPlayer = chosen
	if Core.LockPlayer then
		Core.LockedTargetPlayer = chosen
	end
	refreshLockLabels()
end

local function setCamlock(state)
	if state then
		local chosen = Core.SelectedPlayer
		if not chosen or not isEnemy(chosen, Core.TeamCheck) or not isAlive(chosen.Character) then
			local lpHRP = getHRP(LocalPlayer and LocalPlayer.Character)
			local bestDist = PvPConfig.CamlockRange
			if lpHRP then
				for _, p in ipairs(Players:GetPlayers()) do
					if isEnemy(p, Core.TeamCheck) and isAlive(p.Character) then
						local pHRP = getHRP(p.Character)
						if pHRP then
							local d = (pHRP.Position - lpHRP.Position).Magnitude
							if d < bestDist then
								bestDist, chosen = d, p
							end
						end
					end
				end
			end
		end
		if chosen then
			Core.LockPlayer = true
			Core.LockedTargetPlayer = chosen
			Core.SelectedPlayer = chosen
		else
			Core.LockPlayer = false
			Core.LockedTargetPlayer = nil
		end
	else
		Core.LockPlayer = false
		Core.LockedTargetPlayer = nil
	end
	SyncToggleGroup("Camlock", Core.LockPlayer, false, true)
	refreshLockLabels()
end

local function ignoreCurrentTarget()
	local target = Core.LockedTargetPlayer or Core.SelectedPlayer
	if target and target.UserId then
		IgnoredPlayers[target.UserId] = true
		if Core.LockedTargetPlayer == target then
			Core.LockedTargetPlayer = nil
			Core.LockPlayer = false
			SyncToggleGroup("Camlock", false, false, true)
		end
		if Core.SelectedPlayer == target then
			Core.SelectedPlayer = nil
		end
	end
	refreshLockLabels()
end

local function clearIgnored()
	table.clear(IgnoredPlayers)
	refreshLockLabels()
end

ConnectButton(lockBtnMini, function()
	setCamlock(not Core.LockPlayer)
end)
ConnectButton(nextBtnMini, cycleTarget)
ConnectButton(ignoreBtnMini, ignoreCurrentTarget)
ConnectButton(clearIgnBtnMini, clearIgnored)

local function switchTeam(teamName)
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local commF = remotes and (remotes:FindFirstChild("CommF_") or remotes:FindFirstChild("CommF"))
	if commF then
		pcall(function()
			commF:InvokeServer("SetTeam", teamName)
		end)
	end
end

local function performFastAttack()
	local tool = getEquippedTool()
	if not tool or tool.Parent ~= (LocalPlayer and LocalPlayer.Character) then
		return
	end
	pcall(function()
		tool:Activate()
	end)
end

local function runAutoBuffs()
	local char = LocalPlayer and LocalPlayer.Character
	if not isAlive(char) then
		return
	end
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local commF = remotes and (remotes:FindFirstChild("CommF_") or remotes:FindFirstChild("CommF"))
	local commE = remotes and remotes:FindFirstChild("CommE")
	if PvPConfig.AutoBuso and commF and not char:FindFirstChild("HasBuso") then
		pcall(function()
			commF:InvokeServer("Buso")
		end)
	end
	if PvPConfig.AutoKen and commE then
		pcall(function()
			commE:FireServer("Ken", true)
		end)
	end
	if PvPConfig.AutoV3 and commE then
		pcall(function()
			commE:FireServer("ActivateAbility")
		end)
	end
end

-- ============================================================
-- TABS & CONTROLS
-- ============================================================
local homePage = CreateTab("Home", "Home")
local lockPage = CreateTab("LockUI", "Lock UI")
local aimPage = CreateTab("Aimbot", "Aimbot")
local espPage = CreateTab("ESP", "ESP")
local pvpPage = CreateTab("PvP", "PvP")
local teamsPage = CreateTab("Teams", "Teams")
local statsPage = CreateTab("Stats", "Ping & FPS")
local profilePage = CreateTab("Profile", "Profile")
local tweakPage = CreateTab("Tweaks", "Tweaks")
local savePage = CreateTab("AutoSave", "Auto Save")
local themePage = CreateTab("Themes", "Themes")

local homeCard = CreateCard(homePage, "Status & Quick Toggles")
local statusLbl = AddLabel(homeCard, "Aimbot: OFF", 20)
AddToggle(homeCard, "Fast Attack", "Rapid tool activation", false, function(v)
	PvPConfig.FastAttack = v
end, "FastAttack")
AddToggle(homeCard, "Ping & FPS HUD", "Show live performance overlay", false, function(v)
	PvPConfig.ShowStatsHud, StatsHud.Visible = v, v
end, "StatsHud")

local lockCard = CreateCard(lockPage, "Target Lock & Distraction Filter")
lockStatusLbl = AddLabel(lockCard, "[AUTO] Target: None", 20)
ignoredCountLbl = AddLabel(lockCard, "Ignored Distractions: 0", 18)
AddToggle(lockCard, "Show Lock HUD", "Draggable target lock & ignore panel", false, function(v)
	PvPConfig.ShowLockHud, PvPLockPanel.Visible = v, v
	refreshLockLabels()
end, "ShowLockHud")
AddButton(lockCard, "Lock / Unlock Target (Key C)", function()
	setCamlock(not Core.LockPlayer)
end)
AddButton(lockCard, "Cycle Next Opponent", cycleTarget)
AddButton(lockCard, "Ignore Current Target", ignoreCurrentTarget)
AddButton(lockCard, "Clear Ignored Players", clearIgnored)
AddButton(lockCard, "Reset Lock HUD Position", function()
	PvPLockPanel.Position = DEFAULT_LOCK_POS
end)

local aimCard = CreateCard(aimPage, "Targeting & Safe-Zone")
AddToggle(aimCard, "Player Aimbot", "Track enemy players", false, function(v)
	Core.PlayerAimEnabled = v
end, "PlayerAimbot")
AddToggle(aimCard, "NPC Aimbot", "Track NPCs & bosses", false, function(v)
	Core.NPCAimEnabled = v
end, "NPCAimbot")
AddToggle(aimCard, "Safe-Zone Check", "Skip players in safe zones / forcefields", true, function(v)
	Core.SafeZoneCheck = v
end, "SafeZoneCheck")
AddToggle(aimCard, "Team Check", "Skip same team players", false, function(v)
	Core.TeamCheck = v
end, "TeamCheck")
AddChoice(aimCard, "Aim Mode", { "360", "180", "FOV" }, 1, function(v)
	Core.AimMode = v
end, "AimMode")
AddChoice(aimCard, "Priority", { "Nearest", "Low HP", "Looking At Me" }, 1, function(v)
	Core.TargetPriority = v
end, "TargetPriority")
AddChoice(aimCard, "Hitbox Part", { "HumanoidRootPart", "Head" }, 1, function(v)
	Core.TargetPart = v
end, "TargetPart")
AddToggle(aimCard, "Velocity Prediction", "Predict target velocity", true, function(v)
	Core.PredictionEnabled = v
end, "PredictionEnabled")
AddSlider(aimCard, "Max Range", 100, 3000, Core.MaxRange, 50, function(v)
	Core.MaxRange = v
end, "MaxRange")
AddToggle(aimCard, "Show FOV Circle", "Displays in FOV mode", false, function(v)
	Core.ShowFOV = v
end, "ShowFOV")
AddSlider(aimCard, "FOV Radius", 30, 400, Core.FOVRadius, 5, function(v)
	Core.FOVRadius = v
end, "FOVRadius")

local espCard = CreateCard(espPage, "Player ESP")
AddToggle(espCard, "Enable Player ESP", "Show boxes, names & HP", false, function(v)
	ESP.Enabled = v
	stepESP()
end, "PlayerESP")
AddToggle(espCard, "Boxes", nil, true, function(v)
	ESP.Boxes = v
end, "ESPBoxes")
AddToggle(espCard, "Names", nil, true, function(v)
	ESP.Names = v
end, "ESPNames")
AddToggle(espCard, "Health %", nil, true, function(v)
	ESP.Health = v
end, "ESPHealth")
AddToggle(espCard, "Distance", nil, true, function(v)
	ESP.Distance = v
end, "ESPDistance")

local pvpCard = CreateCard(pvpPage, "Camlock & Buffs")
AddToggle(pvpCard, "Camlock", "Toggle with Key C", false, function(v)
	setCamlock(v)
end, "Camlock")
AddSlider(pvpCard, "Camlock Smooth %", 5, 100, math.floor(PvPConfig.Smooth * 100 + 0.5), 5, function(v)
	PvPConfig.Smooth = v / 100
end, "CamlockSmooth")
AddToggle(pvpCard, "Auto Buso Haki", nil, false, function(v)
	PvPConfig.AutoBuso = v
end, "AutoBuso")
AddToggle(pvpCard, "Auto Ken", nil, false, function(v)
	PvPConfig.AutoKen = v
end, "AutoKen")
AddToggle(pvpCard, "Auto Race V3", nil, false, function(v)
	PvPConfig.AutoV3 = v
end, "AutoV3")

local teamsCard = CreateCard(teamsPage, "Team Switcher")
local currentTeamLbl = AddLabel(teamsCard, "Current Team: " .. (LocalPlayer and LocalPlayer.Team and LocalPlayer.Team.Name or "Neutral"), 20)
local pirateBtn = AddButton(teamsCard, "Join Pirates", function()
	switchTeam("Pirates")
end)
pirateBtn.BackgroundColor3 = Color3.fromRGB(145, 32, 38)
local marineBtn = AddButton(teamsCard, "Join Marines", function()
	switchTeam("Marines")
end)
marineBtn.BackgroundColor3 = Color3.fromRGB(32, 78, 165)

local statsCard = CreateCard(statsPage, "Live Performance")
local pingFpsLbl = AddLabel(statsCard, "FPS: --  |  Ping: -- ms", 22)
local memLbl = AddLabel(statsCard, "Memory: -- MB  |  Players: --", 20)
AddToggle(statsCard, "Show Draggable HUD", nil, false, function(v)
	PvPConfig.ShowStatsHud, StatsHud.Visible = v, v
end, "StatsHud")
AddButton(statsCard, "Reset HUD Position", function()
	StatsHud.Position = DEFAULT_STATS_POS
end)

local profileCard = CreateCard(profilePage, "Player Profile")
local profileLbl1 = AddLabel(profileCard, "Player: --", 20)
local profileLbl2 = AddLabel(profileCard, "Team: --  |  Level: --", 20)
local profileLbl3 = AddLabel(profileCard, "Fruit: None  |  Bounty: 0", 20)

local function refreshProfile()
	if not LocalPlayer then
		return
	end
	local lvl, fruit, bounty = getPlayerStatsInfo(LocalPlayer)
	local teamName = (LocalPlayer.Team and LocalPlayer.Team.Name) or "Neutral"
	profileLbl1.Text = string.format("%s (@%s)", LocalPlayer.DisplayName, LocalPlayer.Name)
	profileLbl2.Text = string.format("Team: %s  |  Level: %s", teamName, lvl)
	profileLbl3.Text = string.format("Fruit: %s  |  Bounty: %s", fruit, tostring(bounty))
end
AddButton(profileCard, "Refresh Profile", refreshProfile)

local tweakCard = CreateCard(tweakPage, "Client Tweaks")
AddToggle(tweakCard, "FPS Boost", "Disable shadows & fog", false, function(v)
	setFPSBoost(v)
end, "FPSBoost")
AddToggle(tweakCard, "No Animations", "Stop non-action anims", false, function(v)
	setNoAnimations(v)
end, "NoAnimations")

local saveCard = CreateCard(savePage, "Session & Config")
local saveStatusLbl = AddLabel(saveCard, "Status: Ready", 20)
local MemoryStore = nil

local function saveConfig(isAuto)
	MemoryStore = {
		Theme = CurrentThemeName,
		Wallpaper = CurrentWallpaper,
		SafeZoneCheck = Core.SafeZoneCheck,
		TeamCheck = Core.TeamCheck,
		AimMode = Core.AimMode,
		TargetPriority = Core.TargetPriority,
		MaxRange = Core.MaxRange,
		ShowFOV = Core.ShowFOV,
		FOVRadius = Core.FOVRadius,
		PlayerESP = ESP.Enabled,
		ShowStatsHud = PvPConfig.ShowStatsHud,
		ShowLockHud = PvPConfig.ShowLockHud,
	}
	saveStatusLbl.Text = (isAuto and "Auto-Saved" or "Saved") .. " to memory"
end

triggerAutoSave = function()
	if IsScriptRunning and PvPConfig.AutoSaveEnabled then
		saveConfig(true)
	end
end

AddToggle(saveCard, "Auto-Save on Change", nil, false, function(v)
	PvPConfig.AutoSaveEnabled = v
	if v then
		saveConfig(true)
	end
end, "AutoSaveEnabled")
AddButton(saveCard, "Save Now", function()
	saveConfig(false)
end)
AddButton(saveCard, "Load Saved", function()
	if not MemoryStore then
		saveStatusLbl.Text = "No saved config yet"
		return
	end
	if MemoryStore.Theme then
		setThemeByName(MemoryStore.Theme, true)
	end
	for k, v in pairs(MemoryStore) do
		if k ~= "Theme" and ControlSetters[k] then
			pcall(ControlSetters[k], v)
		end
	end
	saveStatusLbl.Text = "Loaded saved config"
end)

local wallpaperCard = CreateCard(themePage, "Live Wallpaper")
AddChoice(wallpaperCard, "Wallpaper", WALLPAPER_MODES, 1, function(v)
	CurrentWallpaper = v
end, "Wallpaper")

local themeCard = CreateCard(themePage, "Accent Color")
for _, name in ipairs(THEME_ORDER) do
	local col = THEMES[name]
	local b = AddButton(themeCard, name .. " Theme", function()
		setThemeByName(name, false)
	end)
	b.BackgroundColor3 = col
	if name == "White" then
		b.TextColor3 = Color3.fromRGB(0, 0, 0)
	end
end

-- ============================================================
-- INPUT & LOOPS
-- ============================================================
if LocalPlayer then
	trackConn(LocalPlayer:GetPropertyChangedSignal("Team"):Connect(function()
		currentTeamLbl.Text = "Current Team: " .. (LocalPlayer.Team and LocalPlayer.Team.Name or "Neutral")
		refreshProfile()
	end))
end

trackConn(UserInputService.InputBegan:Connect(function(inp, gp)
	if not IsScriptRunning then
		return
	end
	if inp.KeyCode == Enum.KeyCode.RightShift or inp.KeyCode == Enum.KeyCode.Insert then
		if FloatingOpen.Visible then
			FloatingOpen.Visible = false
			Main.Visible = true
		else
			Main.Visible = not Main.Visible
		end
		return
	end
	if not gp and inp.KeyCode == Enum.KeyCode.C then
		setCamlock(not Core.LockPlayer)
	end
end))

trackThread(task.spawn(function()
	while IsScriptRunning do
		if PvPConfig.FastAttack then
			performFastAttack()
			task.wait(math.max(PvPConfig.AttackDelay, 0.05))
		else
			task.wait(0.2)
		end
	end
end))

trackThread(task.spawn(function()
	while IsScriptRunning do
		if PvPConfig.AutoBuso or PvPConfig.AutoKen or PvPConfig.AutoV3 then
			runAutoBuffs()
			task.wait(1.0)
		else
			task.wait(0.35)
		end
	end
end))

local lastStatsTick, fpsFrames, fpsAccum = 0, 0, 0
trackConn(RunService.RenderStepped:Connect(function(dt)
	if not IsScriptRunning then
		return
	end
	stepESP()
	if Main.Visible then
		stepWallpaper(dt)
	end

	fpsFrames += 1
	fpsAccum += dt
	local now = os.clock()
	if (now - lastStatsTick) >= 0.35 and fpsAccum > 0 then
		lastStatsTick = now
		local fps = math.floor((fpsFrames / fpsAccum) + 0.5)
		fpsFrames, fpsAccum = 0, 0
		local ping = getPingMs()
		local mem = getMemoryMb()
		local teamName = (LocalPlayer and LocalPlayer.Team and LocalPlayer.Team.Name) or "Neutral"

		pingFpsLbl.Text = string.format("FPS: %d  |  Ping: %d ms", fps, ping)
		memLbl.Text = string.format("Memory: %d MB  |  Players: %d", mem, #Players:GetPlayers())
		if PvPConfig.ShowStatsHud then
			statsHudTop.Text = string.format("FPS: %d  |  PING: %d ms", fps, ping)
			statsHudSub.Text = string.format("MEM: %d MB  |  TEAM: %s", mem, teamName)
		end
		if PvPConfig.ShowLockHud or lockPage.Visible then
			refreshLockLabels()
		end
		if profilePage.Visible then
			refreshProfile()
		end
	end

	Camera = Workspace.CurrentCamera or Camera
	if Core.ShowFOV and Core.AimMode == "FOV" then
		FovRing.Visible = true
		FovRing.Size = UDim2.fromOffset(Core.FOVRadius * 2, Core.FOVRadius * 2)
		local c = getFOVCenter()
		FovRing.Position = UDim2.fromOffset(c.X, c.Y)
	else
		FovRing.Visible = false
	end

	local lpHRP = getHRP(LocalPlayer and LocalPlayer.Character)
	local anyAim = Core.PlayerAimEnabled or Core.NPCAimEnabled or Core.LockPlayer
	if not lpHRP or not anyAim then
		Core.CurrentTargetPart, Core.CurrentTargetPosition, Core.CurrentTargetCharacter = nil, nil, nil
		statusLbl.Text = "Aimbot: OFF"
		return
	end

	local tPart, predPos, tChar, tPl = nil, nil, nil, nil
	if Core.PlayerAimEnabled or Core.LockPlayer then
		tPart, predPos, tChar, tPl = resolvePlayerTarget(lpHRP)
	end
	if not tPart and Core.NPCAimEnabled then
		tPart, predPos, tChar = resolveNPCTarget(lpHRP)
	end

	Core.CurrentTargetPart = tPart
	Core.CurrentTargetPosition = predPos
	Core.CurrentTargetCharacter = tChar
	if Core.LockPlayer and tPl then
		Core.LockedTargetPlayer = tPl
	end

	if Core.LockPlayer and tPart and Camera then
		local camPos = Camera.CFrame.Position
		local aimPos = (predPos or tPart.Position) + Vector3.new(0, 1.5, 0)
		if (aimPos - camPos).Magnitude > 0.5 then
			Camera.CFrame = Camera.CFrame:Lerp(CFrame.lookAt(camPos, aimPos), math.clamp(PvPConfig.Smooth, 0.05, 1))
		end
	end

	statusLbl.Text = (tPart and tChar) and string.format("Target: %s (%s)", tChar.Name, Core.AimMode) or "Target: None in range"
end))

SelectTab("Home")
UpdateThemeColors()
refreshProfile()
refreshLockLabels()

task.spawn(function()
	TweenService:Create(loaderBarFill, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(1, 0, 1, 0),
	}):Play()
	task.wait(0.55)
	if LoaderFrame and LoaderFrame.Parent then
		pcall(function()
			LoaderFrame:Destroy()
		end)
	end
	if Main and Main.Parent then
		Main.Visible = true
	end
end)

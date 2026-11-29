-- M_M-HUB (Clean Rewrite + Bug Audit + Safe Executor Guards)
local function startMMHub()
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
	local SoundService = game:GetService("SoundService")

	local function safeService(name)
		local ok, svc = pcall(function()
			return game:GetService(name)
		end)
		return ok and svc or nil
	end

	local VirtualUser = safeService("VirtualUser")
	local VirtualInputManager = safeService("VirtualInputManager")

	local LocalPlayer = Players.LocalPlayer
	if not LocalPlayer then
		local t0 = os.clock()
		repeat
			task.wait(0.05)
			LocalPlayer = Players.LocalPlayer
		until LocalPlayer or (os.clock() - t0) > 10
	end

	local Camera = Workspace.CurrentCamera
	task.spawn(function()
		local t0 = os.clock()
		while not Camera and (os.clock() - t0) < 10 do
			task.wait(0.05)
			Camera = Workspace.CurrentCamera
		end
	end)

	local function resolveParentGui()
		local target = nil
		if type(gethui) == "function" then
			pcall(function()
				target = gethui()
			end)
		end
		if not target then
			pcall(function()
				target = CoreGui
			end)
		end
		if not target and LocalPlayer then
			pcall(function()
				target = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
			end)
		end
		return target
	end

	local parentGui = resolveParentGui()

	pcall(function()
		local containers = {}
		if parentGui then
			table.insert(containers, parentGui)
		end
		if LocalPlayer then
			local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
			if pg and not table.find(containers, pg) then
				table.insert(containers, pg)
			end
		end
		for _, container in ipairs(containers) do
			for _, old in ipairs(container:GetChildren()) do
				if old:IsA("ScreenGui") and (
					old.Name:find("MMHub_")
					or old.Name:find("DarlingX")
					or old.Name:find("DarlingHub_")
					or old.Name:find("DarlingPvPESPOverlay")
				) then
					pcall(function()
						old:Destroy()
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
		local lastActivation = 0
		local function activate()
			local now = os.clock()
			if now - lastActivation < 0.18 then
				return
			end
			lastActivation = now
			if type(callback) == "function" then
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
	-- SHARED CONFIG, HELPERS, SAFE-ZONE CHECK & DISTRACTION FILTER
	-- ============================================================
	local PvPConfig = {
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
		ShowStatsHud = false,
		ShowLockHud = false,
		AutoSaveEnabled = false,
	}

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
			local netStats = Stats and Stats:FindFirstChild("Network")
			local item = netStats
				and netStats:FindFirstChild("ServerStatsItem")
				and netStats.ServerStatsItem:FindFirstChild("Data Ping")
			if item and type(item.GetValue) == "function" then
				ms = math.floor(item:GetValue() + 0.5)
			end
		end)
		return math.max(ms, 0)
	end

	local function getMemoryMb()
		local mb = 0
		pcall(function()
			if Stats and type(Stats.GetTotalMemoryUsageMb) == "function" then
				mb = math.floor(Stats:GetTotalMemoryUsageMb() + 0.5)
			end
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
			local overlap = OverlapParams.new()
			overlap.FilterType = Enum.RaycastFilterType.Exclude
			overlap.FilterDescendantsInstances = { char }
			local parts = {}
			pcall(function()
				parts = Workspace:GetPartBoundsInRadius(hrp.Position, 24, overlap)
			end)
			for _, part in ipairs(parts) do
				local lower = string.lower(part.Name)
				local parentLower = part.Parent and string.lower(part.Parent.Name) or ""
				if lower:find("safe") or lower:find("spawn") or parentLower:find("safezone") or parentLower:find("safe_zone") then
					return true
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
				if df and df.Value and #tostring(df.Value) > 0 then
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

	local function isSilentAimAlly(player)
		if not player then
			return false
		end
		local pg = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local main = pg and pg:FindFirstChild("Main")
		local frame = main
			and main:FindFirstChild("Allies")
			and main.Allies:FindFirstChild("Container")
			and main.Allies.Container:FindFirstChild("Allies")
			and main.Allies.Container.Allies:FindFirstChild("ScrollingFrame")
			and main.Allies.Container.Allies.ScrollingFrame:FindFirstChild("Frame")
		return frame and frame:FindFirstChild(player.Name) ~= nil
	end

	local function isPlayerBlacklisted(player)
		if not player then
			return false
		end
		if IgnoredPlayers[player.UserId] == true then
			return true
		end
		local globalBlacklist = _G.MMHubBlacklistedPlayers
		return type(globalBlacklist) == "table"
			and (globalBlacklist[player.UserId] == true or globalBlacklist[player.Name] == true)
	end

	-- ============================================================
	-- THEMES, LIVE WALLPAPERS & SYNCHRONIZED TOGGLES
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
			toggle.BackgroundColor3 = Color3.fromRGB(30, 27, 42)
		end
	end

	local function SyncToggleGroup(groupKey, state, runCb, skipAutoSave)
		local group = TOGGLE_GROUPS[groupKey]
		if not group then
			return
		end
		for _, entry in ipairs(group) do
			if type(entry.applyVisual) == "function" then
				entry.applyVisual(state)
			end
		end
		if runCb and type(group.callback) == "function" then
			group.callback(state)
		end
		if not skipAutoSave and type(triggerAutoSave) == "function" then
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
		if not skipAutoSave and type(triggerAutoSave) == "function" then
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
	-- AIMBOT CORE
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
		FOV = { Visible = false, Radius = 120, Mode = "Center", Thickness = 1.6 },
		Tracers = { Visible = false, Origin = "Player", Type = "Both", Thickness = 1.6 },
		CurrentTargetPart = nil,
		CurrentTargetRawPosition = nil,
		CurrentTargetPosition = nil,
		CurrentTargetCharacter = nil,
		CurrentTargetIsPlayer = false,
		LockPlayer = false,
		LockedTargetPlayer = nil,
		SelectedPlayer = nil,
		CurrentTool = nil,
		CurrentToolCategory = "Melee",
		CurrentSkillKey = nil,
		LastSkillTime = 0,
		BlacklistedKeys = {
			Melee = { Z = false, X = false, C = false },
			Sword = { Z = false, X = false },
			Fruit = { Z = false, X = false, C = false, V = false, F = false, TAP = false },
			Gun = { Z = false, X = false },
		},
		IsHooked = false,
		CharConnections = {},
		LastDirection = nil,
	}

	local function isEnemy(targetPlayer, teamCheck, bypassIgnore)
		if not targetPlayer or targetPlayer == LocalPlayer then
			return false
		end
		if not bypassIgnore and isPlayerBlacklisted(targetPlayer) then
			return false
		end
		if isSilentAimAlly(targetPlayer) then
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

	local SKILL_KEYS = { "Z", "X", "C", "V", "F", "TAP" }

	function Core.getToolCategory(tool)
		if not tool or not tool:IsA("Tool") then
			return "Melee"
		end
		local tip = string.lower(tool.ToolTip or "")
		if tip:find("melee") then
			return "Melee"
		elseif tip:find("sword") then
			return "Sword"
		elseif tip:find("fruit") then
			return "Fruit"
		elseif tip:find("gun") then
			return "Gun"
		end
		local name = string.lower(tool.Name)
		for _, g in ipairs({ "guitar", "rifle", "cannon", "gun", "slingshot", "kabucha", "bow" }) do
			if name:find(g) then
				return "Gun"
			end
		end
		for _, m in ipairs({ "claw", "godhuman", "superhuman", "talon", "step", "karate", "breath", "kung fu", "combat", "fist", "sanguine" }) do
			if name:find(m) then
				return "Melee"
			end
		end
		if tool.ToolTip == "Blox Fruit" or name:find("fruit") or name:find("-") then
			return "Fruit"
		end
		return "Sword"
	end

	function Core.isKeyBlacklisted(category, key)
		if not key then
			return false
		end
		category = category or Core.CurrentToolCategory or "Melee"
		if Core.BlacklistedKeys[category] and Core.BlacklistedKeys[category][key] == true then
			return true
		end
		return (key == "V" or key == "F" or key == "TAP")
			and Core.BlacklistedKeys.Fruit
			and Core.BlacklistedKeys.Fruit[key] == true
	end

	local function isSwordTool()
		return (Core.CurrentToolCategory == "Sword")
			or (Core.CurrentTool and (Core.CurrentTool.Name:find("Sword") or Core.CurrentTool.Name:find("Buddy")))
	end

	local function getEntityPart(char)
		if not char then
			return nil
		end
		return char:FindFirstChild(Core.TargetPart or "HumanoidRootPart")
			or getHRP(char)
			or char:FindFirstChildWhichIsA("BasePart")
	end

	function Core.getFOVCenter()
		Camera = Workspace.CurrentCamera or Camera
		if Core.FOV.Mode == "Mouse" and not UserInputService.TouchEnabled then
			local p = UserInputService:GetMouseLocation()
			if p.X > 0 and p.Y > 0 then
				return p
			end
		end
		return Vector2.new((Camera and Camera.ViewportSize.X or 800) / 2, (Camera and Camera.ViewportSize.Y or 600) / 2)
	end

	function Core.predictPosition(targetPart)
		if not targetPart then
			return nil
		end
		local char = targetPart.Parent
		if not isAlive(char) or isSwordTool() or Core.PredictionEnabled == false then
			return targetPart.Position
		end
		local hrp = char:FindFirstChild("HumanoidRootPart") or targetPart
		local vel = hrp.AssemblyLinearVelocity or hrp.Velocity or Vector3.zero
		if vel.Magnitude < 4 then
			Core.LastDirection = nil
			return targetPart.Position
		end
		local dir = vel.Unit
		if Core.LastDirection and Core.LastDirection:Dot(dir) < 0.65 then
			Core.LastDirection = nil
			return targetPart.Position
		end
		Core.LastDirection = dir

		local factor = (Core.PredictionAmount or 0.12) + math.clamp(getPingMs() / 1000, 0, 0.25)
		if vel.Magnitude > 100 then
			factor = math.min(factor, 0.14)
		end
		return targetPart.Position + (vel * factor)
	end

	local function inAimScope(worldPos, worldDist, lpHRP)
		if worldDist > Core.MaxRange then
			return false, worldDist
		end
		if Core.AimMode == "FOV" and Camera then
			local sp, onScreen = Camera:WorldToViewportPoint(worldPos)
			if onScreen and sp.Z > 0 then
				local d2 = (Vector2.new(sp.X, sp.Y) - Core.getFOVCenter()).Magnitude
				if d2 <= Core.FOV.Radius then
					return true, d2
				end
			end
			return false, worldDist
		elseif Core.AimMode == "180" then
			local dir = (worldPos - lpHRP.Position).Unit
			return lpHRP.CFrame.LookVector:Dot(dir) >= 0, worldDist
		end
		return true, worldDist
	end

	local function resolvePlayerTarget(lpHRP)
		if not lpHRP then
			return nil, nil, nil
		end
		local myPos = lpHRP.Position
		if Core.SelectedPlayer and isEnemy(Core.SelectedPlayer, Core.TeamCheck, false) and isAlive(Core.SelectedPlayer.Character) then
			local part = getEntityPart(Core.SelectedPlayer.Character)
			if part and (part.Position - myPos).Magnitude <= Core.MaxRange then
				return part, Core.predictPosition(part), Core.SelectedPlayer.Character
			end
		end
		if Core.LockPlayer and Core.LockedTargetPlayer and isEnemy(Core.LockedTargetPlayer, Core.TeamCheck, false) and isAlive(Core.LockedTargetPlayer.Character) then
			local part = getEntityPart(Core.LockedTargetPlayer.Character)
			if part and (part.Position - myPos).Magnitude <= Core.MaxRange then
				return part, Core.predictPosition(part), Core.LockedTargetPlayer.Character
			end
			Core.LockedTargetPlayer = nil
		end

		local bestPart, bestScore, bestChar, bestPlayer = nil, math.huge, nil, nil
		for _, pl in ipairs(Players:GetPlayers()) do
			if isEnemy(pl, Core.TeamCheck, false) and isAlive(pl.Character) then
				local part = getEntityPart(pl.Character)
				if part then
					local allowed, distScore = inAimScope(part.Position, (part.Position - myPos).Magnitude, lpHRP)
					if allowed then
						local score = distScore
						if Core.TargetPriority == "Low HP" then
							local hum = pl.Character:FindFirstChildOfClass("Humanoid")
							score = hum and hum.Health or distScore
						elseif Core.TargetPriority == "Looking At Me" then
							local plHRP = getHRP(pl.Character)
							if plHRP then
								score = 1 - plHRP.CFrame.LookVector:Dot((myPos - plHRP.Position).Unit)
							end
						end
						if score < bestScore then
							bestScore, bestPart, bestChar, bestPlayer = score, part, pl.Character, pl
						end
					end
				end
			end
		end
		if bestPart then
			if Core.LockPlayer and not Core.LockedTargetPlayer then
				Core.LockedTargetPlayer = bestPlayer
			end
			return bestPart, Core.predictPosition(bestPart), bestChar
		end
		return nil, nil, nil
	end

	local function resolveNPCTarget(lpHRP)
		if not lpHRP then
			return nil, nil, nil
		end
		local myPos = lpHRP.Position
		local closestPart, shortestDist, targetChar = nil, math.huge, nil
		local nonCombat = { "quest", "dealer", "shop", "spawn", "trainer", "boat", "blacksmith", "recruiter", "hunter", "luxury", "garrick" }

		local function checkEntity(entity)
			if not entity or not entity:IsA("Model") or Players:GetPlayerFromCharacter(entity) or not isAlive(entity) then
				return
			end
			if entity:FindFirstChildWhichIsA("Dialog")
				or entity:FindFirstChildWhichIsA("ClickDetector")
				or entity:FindFirstChild("Quest")
				or entity:FindFirstChild("QuestGiver")
				or entity:FindFirstChild("Dialogue") then
				return
			end
			local lowerName = string.lower(entity.Name)
			for _, kw in ipairs(nonCombat) do
				if lowerName:find(kw) then
					return
				end
			end
			local part = getEntityPart(entity)
			if part then
				local allowed, score = inAimScope(part.Position, (part.Position - myPos).Magnitude, lpHRP)
				if allowed and score < shortestDist then
					shortestDist, closestPart, targetChar = score, part, entity
				end
			end
		end

		for _, f in ipairs({ Workspace:FindFirstChild("Enemies"), Workspace:FindFirstChild("Characters") }) do
			if f then
				for _, child in ipairs(f:GetChildren()) do
					checkEntity(child)
				end
			end
		end
		if closestPart then
			return closestPart, Core.predictPosition(closestPart), targetChar
		end
		return nil, nil, nil
	end

	local lastFaceTargetTick = 0
	function Core.faceTarget(targetPos)
		if not targetPos or (os.clock() - lastFaceTargetTick) < 0.1 then
			return
		end
		lastFaceTargetTick = os.clock()
		pcall(function()
			local hrp = getHRP(LocalPlayer and LocalPlayer.Character)
			if not hrp or not hrp.Parent then
				return
			end
			local diff = Vector3.new(targetPos.X, hrp.Position.Y, targetPos.Z) - hrp.Position
			if diff.Magnitude >= 0.5 then
				local look = diff.Unit
				if look.X == look.X and look.Z == look.Z then
					hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + look, Vector3.new(0, 1, 0))
				end
			end
		end)
	end

	function Core.setCurrentSkillKey(key)
		Core.CurrentSkillKey = key
		Core.LastSkillTime = os.clock()
		if (Core.PlayerAimEnabled or Core.NPCAimEnabled) and Core.CurrentTargetPart and not Core.isKeyBlacklisted(Core.CurrentToolCategory, key) then
			local tPart = Core.CurrentTargetPart
			task.spawn(function()
				Core.faceTarget(tPart.Position)
			end)
		end
		task.delay(1.5, function()
			if Core.CurrentSkillKey == key and (os.clock() - Core.LastSkillTime) >= 1.45 then
				Core.CurrentSkillKey = nil
			end
		end)
	end

	local function getSkillKeyFromArgs(args)
		for _, arg in ipairs(args) do
			if type(arg) == "string" and table.find(SKILL_KEYS, arg) then
				return arg
			end
		end
		return nil
	end

	local function getSilentAimPos()
		local target = Core.CurrentTargetPart or _G.currentSilentAimTarget or _G.MMHubSilentAimTarget
		if not target then
			return nil, nil
		end
		local char = target.Parent
		local pl = char and Players:GetPlayerFromCharacter(char)
		if pl and Core.SafeZoneCheck and isInSafeZone(pl) then
			return nil, nil
		end
		local tp = (isSwordTool() and Core.CurrentTargetRawPosition) or target.Position or Core.CurrentTargetPosition
		return target, tp
	end

	function Core.installHooks()
		if Core.IsHooked then
			return
		end
		Core.IsHooked = true

		local wrapClosure = (type(newcclosure) == "function") and newcclosure or function(fn)
			return fn
		end

		local mouse = nil
		pcall(function()
			mouse = LocalPlayer and LocalPlayer:GetMouse()
		end)
		if mouse and type(hookmetamethod) == "function" then
			pcall(function()
				local oldIndex
				oldIndex = hookmetamethod(game, "__index", wrapClosure(function(self, key)
					if not IsScriptRunning or self ~= mouse or (type(checkcaller) == "function" and checkcaller()) then
						return oldIndex(self, key)
					end
					if key ~= "Hit" and key ~= "Target" and key ~= "UnitRay" and key ~= "Origin" and key ~= "Direction" then
						return oldIndex(self, key)
					end
					if (Core.LockPlayer or Core.PlayerAimEnabled or Core.NPCAimEnabled)
						and not Core.isKeyBlacklisted(Core.CurrentToolCategory, Core.CurrentSkillKey) then
						local target, tp = getSilentAimPos()
						if target and tp and tp.X == tp.X then
							local cam = Camera or Workspace.CurrentCamera
							local cp = cam and cam.CFrame.Position or Vector3.zero
							if key == "Hit" then
								return CFrame.new(tp)
							elseif key == "Target" then
								return target
							elseif key == "UnitRay" then
								local diff = tp - cp
								if diff.Magnitude > 0.01 then
									return Ray.new(cp, diff.Unit)
								end
							elseif key == "Origin" then
								return CFrame.new(cp, tp)
							elseif key == "Direction" then
								local diff = tp - cp
								if diff.Magnitude > 0.01 then
									return diff.Unit
								end
							end
						end
					end
					return oldIndex(self, key)
				end))
			end)
		end

		if type(hookmetamethod) == "function" and type(getnamecallmethod) == "function" then
			pcall(function()
				local oldNamecall
				oldNamecall = hookmetamethod(game, "__namecall", wrapClosure(function(self, ...)
					local method = getnamecallmethod()
					local args = { ... }
					if not IsScriptRunning or args[1] == "TAP" then
						return oldNamecall(self, ...)
					end
					local skillKey = getSkillKeyFromArgs(args)
					if skillKey then
						Core.setCurrentSkillKey(skillKey)
					end
					local activeKey = skillKey or Core.CurrentSkillKey
					if not Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey)
						and (Core.LockPlayer or Core.PlayerAimEnabled or Core.NPCAimEnabled)
						and Core.CurrentTargetPart then
						local _, targetPos = getSilentAimPos()
						if targetPos and (method == "FireServer" or method == "InvokeServer") then
							local sName = tostring(self)
							if sName == "RemoteEvent" or sName == "CommE" or sName == "RemoteFunction" or sName == "CommF_" then
								for i, v in ipairs(args) do
									if typeof(v) == "Vector3" then
										args[i] = targetPos
									end
								end
								if method == "InvokeServer" and type(args[1]) == "string" and table.find(SKILL_KEYS, args[1]) then
									args[2] = targetPos
								end
							end
						end
					end
					return oldNamecall(self, table.unpack(args))
				end))
			end)
		end
	end

	-- ============================================================
	-- PVP ESP, ANTI-AFK, NO CAMERA SHAKE, MUTE BGM & CLIENT TWEAKS
	-- ============================================================
	local ESP = {
		Enabled = false,
		Style = "2D Boxes",
		Boxes = true,
		Names = true,
		Health = true,
		Distance = true,
		Fruit = true,
		Bounty = true,
		Level = true,
		Tool = true,
		PvPStatus = true,
		Chams = false,
		Tracers = false,
		BoxColor = Color3.fromRGB(255, 255, 255),
		NameColor = Color3.fromRGB(255, 255, 255),
		TracerColor = Color3.fromRGB(255, 255, 255),
		ChamsColor = Color3.fromRGB(244, 63, 94),
		TextSize = 13,
		Cache = {},
	}

	local ESPOverlayGui = nil
	local function getESPOverlayGui()
		if ESPOverlayGui and ESPOverlayGui.Parent then
			return ESPOverlayGui
		end
		if not parentGui then
			parentGui = resolveParentGui()
		end
		if not parentGui then
			return nil
		end
		local gui = Instance.new("ScreenGui")
		gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "MMHub_PvPESPOverlay", false, true
		gui.DisplayOrder, gui.ZIndexBehavior = 2147480000, Enum.ZIndexBehavior.Sibling
		if syn and type(syn.protect_gui) == "function" then
			pcall(syn.protect_gui, gui)
		end
		pcall(function()
			gui.Parent = parentGui
		end)
		ESPOverlayGui = gui
		return gui
	end

	local function getTeamInfo(player)
		local team = player.Team and player.Team.Name or "Neutral"
		if team:find("Pirate") then
			return team, Color3.fromRGB(245, 60, 60)
		elseif team:find("Marine") then
			return team, Color3.fromRGB(60, 140, 255)
		end
		return team, Color3.fromRGB(255, 255, 255)
	end

	local function cleanupESPEntry(entry)
		if not entry then
			return
		end
		for _, k in ipairs({ "Highlight", "Container", "Billboard", "TracerLine" }) do
			if entry[k] then
				pcall(function()
					entry[k]:Destroy()
				end)
			end
		end
	end

	local function hideEntryVisuals(entry)
		if entry.Container then
			entry.Container.Visible = false
		end
		if entry.BoxOutline then
			entry.BoxOutline.Visible = false
		end
		if entry.Billboard then
			entry.Billboard.Enabled = false
		end
		if entry.TracerLine then
			entry.TracerLine.Visible = false
		end
	end

	local function createESPEntry(player)
		local overlay = getESPOverlayGui()
		if not overlay then
			return nil
		end

		local container = Instance.new("Frame", overlay)
		container.Name, container.BackgroundTransparency, container.BorderSizePixel, container.Visible = "PlayerESPContainer", 1, 0, false

		local boxOutline = Instance.new("Frame", container)
		boxOutline.Name, boxOutline.BackgroundTransparency, boxOutline.BorderSizePixel, boxOutline.Size, boxOutline.Visible = "BoxOutline", 1, 0, UDim2.fromScale(1, 1), false
		local strokeOut = Instance.new("UIStroke", boxOutline)
		strokeOut.Color, strokeOut.Thickness, strokeOut.ApplyStrokeMode = Color3.fromRGB(0, 0, 0), 2.0, Enum.ApplyStrokeMode.Border

		local box = Instance.new("Frame", boxOutline)
		box.Name, box.BackgroundTransparency, box.BorderSizePixel, box.Size = "Box", 1, 0, UDim2.fromScale(1, 1)
		local strokeIn = Instance.new("UIStroke", box)
		strokeIn.Color, strokeIn.Thickness, strokeIn.ApplyStrokeMode = ESP.BoxColor, 1.0, Enum.ApplyStrokeMode.Border

		local hpBg = Instance.new("Frame", container)
		hpBg.Name, hpBg.BackgroundColor3, hpBg.BorderSizePixel = "HPBg", Color3.fromRGB(20, 20, 20), 0
		hpBg.Size, hpBg.Position = UDim2.new(0, 3, 1, 0), UDim2.new(0, -6, 0, 0)

		local hpFill = Instance.new("Frame", hpBg)
		hpFill.Name, hpFill.BackgroundColor3, hpFill.BorderSizePixel = "HPFill", Color3.fromRGB(16, 215, 135), 0
		hpFill.Size, hpFill.AnchorPoint, hpFill.Position = UDim2.new(1, 0, 1, 0), Vector2.new(0, 1), UDim2.new(0, 0, 1, 0)

		local nameLbl = Instance.new("TextLabel", container)
		nameLbl.Name, nameLbl.BackgroundTransparency, nameLbl.Size, nameLbl.Position = "NameLabel", 1, UDim2.new(1, 0, 0, 14), UDim2.new(0, 0, 0, -16)
		nameLbl.Font, nameLbl.TextSize, nameLbl.TextColor3 = Enum.Font.GothamBold, ESP.TextSize, ESP.NameColor
		nameLbl.TextStrokeTransparency, nameLbl.TextStrokeColor3, nameLbl.Text = 0, Color3.fromRGB(0, 0, 0), player.DisplayName

		local infoLbl = Instance.new("TextLabel", container)
		infoLbl.Name, infoLbl.BackgroundTransparency, infoLbl.Size, infoLbl.Position = "InfoLabel", 1, UDim2.new(1, 0, 0, 13), UDim2.new(0, 0, 1, 2)
		infoLbl.Font, infoLbl.TextSize, infoLbl.TextColor3 = Enum.Font.Gotham, math.max(ESP.TextSize - 2, 9), Color3.fromRGB(220, 220, 220)
		infoLbl.TextStrokeTransparency, infoLbl.TextStrokeColor3 = 0, Color3.fromRGB(0, 0, 0)

		local bbg = Instance.new("BillboardGui")
		bbg.Name, bbg.Size, bbg.StudsOffset = "MMHubOverheadESP", UDim2.new(0, 240, 0, 70), Vector3.new(0, 3.2, 0)
		bbg.AlwaysOnTop, bbg.MaxDistance, bbg.LightInfluence, bbg.Enabled = true, math.huge, 0, false
		bbg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

		local bLbl = Instance.new("TextLabel", bbg)
		bLbl.Size, bLbl.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		bLbl.Font, bLbl.TextSize, bLbl.TextColor3 = Enum.Font.GothamBold, ESP.TextSize, Color3.fromRGB(255, 255, 255)
		bLbl.TextStrokeTransparency, bLbl.TextStrokeColor3, bLbl.RichText, bLbl.TextYAlignment = 0, Color3.fromRGB(0, 0, 0), true, Enum.TextYAlignment.Bottom

		local tracer = Instance.new("Frame", overlay)
		tracer.Name, tracer.BorderSizePixel, tracer.BackgroundColor3, tracer.BackgroundTransparency = "Tracer", 0, ESP.TracerColor, 0.2
		tracer.AnchorPoint, tracer.Visible = Vector2.new(0.5, 0.5), false

		return {
			Player = player,
			Container = container,
			BoxOutline = boxOutline,
			Box = box,
			HealthBarBg = hpBg,
			HealthBar = hpFill,
			NameLabel = nameLbl,
			InfoLabel = infoLbl,
			Billboard = bbg,
			BillLabel = bLbl,
			TracerLine = tracer,
			Highlight = nil,
		}
	end

	local function updateESPEntry(entry)
		local player = entry.Player
		if not player or not player.Parent then
			cleanupESPEntry(entry)
			return false
		end

		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local head = char and char:FindFirstChild("Head")

		if not char or not hrp or not hum or hum.Health <= 0 then
			hideEntryVisuals(entry)
			return true
		end

		local myHRP = getHRP(LocalPlayer and LocalPlayer.Character)
		local dist = myHRP and math.floor((hrp.Position - myHRP.Position).Magnitude) or 0
		local hpPct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
		local level, fruit, bounty = getPlayerStatsInfo(player)
		local team, teamCol = getTeamInfo(player)

		if ESP.Chams then
			if not entry.Highlight or entry.Highlight.Parent ~= char then
				if entry.Highlight then
					pcall(function()
						entry.Highlight:Destroy()
					end)
				end
				pcall(function()
					local hl = Instance.new("Highlight")
					hl.Name, hl.FillColor, hl.FillTransparency = "MMHubChams", ESP.ChamsColor, 0.4
					hl.OutlineColor, hl.OutlineTransparency = Color3.fromRGB(255, 255, 255), 0.1
					hl.DepthMode, hl.Adornee, hl.Parent = Enum.HighlightDepthMode.AlwaysOnTop, char, char
					entry.Highlight = hl
				end)
			else
				pcall(function()
					entry.Highlight.FillColor, entry.Highlight.Enabled = ESP.ChamsColor, true
				end)
			end
		elseif entry.Highlight then
			pcall(function()
				entry.Highlight.Enabled = false
			end)
		end

		local bountyStr = (bounty >= 1000000) and (math.floor(bounty / 1000000) .. "M") or (math.floor(bounty / 1000) .. "K")

		if ESP.Style == "Overhead Billboard" then
			entry.Container.Visible, entry.BoxOutline.Visible = false, false
			local parentTarget = head or hrp
			pcall(function()
				if entry.Billboard.Adornee ~= parentTarget then
					entry.Billboard.Adornee, entry.Billboard.Parent = parentTarget, parentTarget
				end
			end)

			local parts = {}
			if ESP.Names then
				table.insert(parts, string.format("[%s] %s%s", team, player.DisplayName, ESP.Level and string.format(" [Lv.%s]", level) or ""))
			end
			if ESP.PvPStatus then
				table.insert(parts, isInSafeZone(player) and "[SAFE ZONE]" or "[PVP ON]")
			end
			if ESP.Tool then
				local tool = char:FindFirstChildOfClass("Tool")
				if tool then
					table.insert(parts, "Tool: " .. tool.Name)
				end
			end
			if ESP.Fruit and fruit ~= "None" then
				table.insert(parts, "Fruit: " .. fruit)
			end
			if ESP.Bounty and bounty > 0 then
				table.insert(parts, "Bounty: " .. bountyStr)
			end
			if ESP.Distance or ESP.Health then
				local sub = ""
				if ESP.Distance then
					sub = sub .. dist .. "m"
				end
				if ESP.Distance and ESP.Health then
					sub = sub .. " | "
				end
				if ESP.Health then
					sub = sub .. "HP " .. math.floor(hpPct * 100) .. "%"
				end
				table.insert(parts, sub)
			end
			entry.BillLabel.Text, entry.BillLabel.TextColor3, entry.BillLabel.TextSize = table.concat(parts, "\n"), teamCol, ESP.TextSize
			entry.Billboard.Enabled = true
		else
			entry.Billboard.Enabled = false
			local cam = Workspace.CurrentCamera
			if not cam then
				return true
			end
			local hrpPos, onScreen = cam:WorldToViewportPoint(hrp.Position)
			if not onScreen or hrpPos.Z <= 0 then
				hideEntryVisuals(entry)
				return true
			end

			local headPos = cam:WorldToViewportPoint(hrp.Position + Vector3.new(0, 2.8, 0))
			local footPos = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.2, 0))
			local height = math.clamp(math.abs(headPos.Y - footPos.Y), 14, 2000)
			local width = math.clamp(height * 0.65, 10, 1400)

			entry.Container.Position = UDim2.fromOffset(hrpPos.X - width / 2, hrpPos.Y - height / 2)
			entry.Container.Size = UDim2.fromOffset(width, height)
			entry.Container.Visible = (ESP.Boxes or ESP.Health or ESP.Names or ESP.Distance or ESP.Fruit or ESP.Tool or ESP.Bounty)

			entry.BoxOutline.Visible = ESP.Boxes
			local inStroke = entry.Box:FindFirstChildOfClass("UIStroke")
			if inStroke then
				inStroke.Color = ESP.BoxColor
			end

			entry.HealthBarBg.Visible = ESP.Health
			if ESP.Health then
				entry.HealthBar.Size = UDim2.new(1, 0, hpPct, 0)
				entry.HealthBar.BackgroundColor3 = (hpPct > 0.5) and Color3.fromRGB(16, 215, 135)
					or ((hpPct > 0.25) and Color3.fromRGB(245, 180, 20) or Color3.fromRGB(245, 60, 60))
			end

			entry.NameLabel.Visible = ESP.Names
			if ESP.Names then
				entry.NameLabel.Text = player.DisplayName .. (ESP.Level and string.format(" [Lv.%s]", level) or "")
				entry.NameLabel.TextColor3, entry.NameLabel.TextSize = ESP.NameColor, ESP.TextSize
			end

			entry.InfoLabel.Visible = (ESP.Distance or ESP.Fruit or ESP.Tool or ESP.Bounty)
			if entry.InfoLabel.Visible then
				local infoParts = {}
				if ESP.Distance then
					table.insert(infoParts, dist .. " studs")
				end
				if ESP.Tool then
					local tool = char:FindFirstChildOfClass("Tool")
					if tool then
						table.insert(infoParts, tool.Name)
					end
				end
				if ESP.Fruit and fruit ~= "None" then
					table.insert(infoParts, fruit)
				end
				if ESP.Bounty and bounty > 0 then
					table.insert(infoParts, bountyStr)
				end
				entry.InfoLabel.Text = table.concat(infoParts, " | ")
			end
		end

		if ESP.Tracers and entry.TracerLine then
			local cam = Workspace.CurrentCamera
			local hrpPos, onScreen = cam and cam:WorldToViewportPoint(hrp.Position)
			if cam and onScreen and hrpPos.Z > 0 then
				local origin = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y)
				local delta = Vector2.new(hrpPos.X, hrpPos.Y) - origin
				entry.TracerLine.Position = UDim2.fromOffset(origin.X + delta.X / 2, origin.Y + delta.Y / 2)
				entry.TracerLine.Size = UDim2.fromOffset(delta.Magnitude, 1.5)
				entry.TracerLine.Rotation = math.deg(math.atan2(delta.Y, delta.X))
				entry.TracerLine.BackgroundColor3, entry.TracerLine.Visible = ESP.TracerColor, true
			else
				entry.TracerLine.Visible = false
			end
		elseif entry.TracerLine then
			entry.TracerLine.Visible = false
		end
		return true
	end

	local function stepESP()
		if not ESP.Enabled or not IsScriptRunning then
			if ESPOverlayGui then
				ESPOverlayGui.Enabled = false
			end
			return
		end
		local gui = getESPOverlayGui()
		if gui then
			gui.Enabled = true
		end
		for p, entry in pairs(ESP.Cache) do
			if not p or not p.Parent then
				cleanupESPEntry(entry)
				ESP.Cache[p] = nil
			end
		end
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LocalPlayer then
				local entry = ESP.Cache[p] or createESPEntry(p)
				if entry then
					ESP.Cache[p] = entry
					updateESPEntry(entry)
				end
			end
		end
	end

	local function disableESP()
		ESP.Enabled = false
		for _, entry in pairs(ESP.Cache) do
			cleanupESPEntry(entry)
		end
		table.clear(ESP.Cache)
		if ESPOverlayGui then
			pcall(function()
				ESPOverlayGui:Destroy()
			end)
			ESPOverlayGui = nil
		end
	end

	trackConn(Players.PlayerRemoving:Connect(function(p)
		if ESP.Cache[p] then
			cleanupESPEntry(ESP.Cache[p])
			ESP.Cache[p] = nil
		end
		if Core.LockedTargetPlayer == p then
			Core.LockedTargetPlayer = nil
			Core.LockPlayer = false
		end
		if Core.SelectedPlayer == p then
			Core.SelectedPlayer = nil
		end
		if p and p.UserId then
			IgnoredPlayers[p.UserId] = nil
		end
	end))

	local ClientTweaks = {
		FFlags1Enabled = false,
		NoAnimEnabled = false,
		AntiAfkEnabled = false,
		NoCameraShakeEnabled = false,
		MuteBgmEnabled = false,
		FFlagsAddedConn = nil,
		FFlagsThread = nil,
		NoAnimConn = nil,
		AntiAfkIdledConn = nil,
		MutedSounds = {},
		BgmWatcherConn = nil,
	}

	local function isCharacterPart(obj)
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Character and obj:IsDescendantOf(p.Character) then
				return true
			end
		end
		return false
	end

	local function optimizePart(obj)
		pcall(function()
			if isCharacterPart(obj) then
				return
			end
			if obj:IsA("BasePart") then
				obj.Material, obj.Reflectance, obj.CastShadow = Enum.Material.SmoothPlastic, 0, false
			elseif obj:IsA("Decal") or obj:IsA("Texture") then
				obj.Transparency = 1
			elseif obj:IsA("ParticleEmitter") then
				obj.Rate, obj.Speed = math.min(obj.Rate, 1), NumberRange.new(0)
			elseif obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
				obj.Enabled = false
			elseif (obj:IsA("Trail") or obj:IsA("Beam")) and obj.Name ~= "MMHub_TracerBeam" then
				obj.Enabled = false
			end
		end)
	end

	local function clearAtmosphere()
		pcall(function()
			Lighting.FogStart, Lighting.FogEnd, Lighting.Brightness, Lighting.GlobalShadows = 0, 1e5, 1, false
			for _, effect in ipairs(Lighting:GetDescendants()) do
				if effect:IsA("Atmosphere") then
					effect.Density, effect.Haze, effect.Glare, effect.Offset = 0, 0, 0, 0
				elseif effect:IsA("BlurEffect") then
					effect.Size = 0
				elseif effect:IsA("BloomEffect") then
					effect.Intensity, effect.Size, effect.Threshold = 0, 0, 1
				elseif effect:IsA("DepthOfFieldEffect") then
					effect.InFocusRadius = 1e5
				elseif effect:IsA("SunRaysEffect") then
					effect.Intensity = 0
				elseif effect:IsA("ColorCorrectionEffect") then
					effect.Brightness, effect.Contrast, effect.Saturation = 0, 0, 0
				end
			end
		end)
	end

	function ClientTweaks.SetFFlags1(state)
		local target = (state == true)
		if ClientTweaks.FFlags1Enabled == target then
			return
		end
		ClientTweaks.FFlags1Enabled = target

		if target then
			pcall(function()
				if type(setfpscap) == "function" then
					pcall(setfpscap, 120)
				end
				if type(setfflag) == "function" then
					pcall(setfflag, "DFIntTaskSchedulerTargetFps", "120")
					pcall(setfflag, "FIntRenderShadowIntensity", "0")
					pcall(setfflag, "FFlagGlobalWindRendering", "False")
				end
				if type(settings) == "function" then
					local s = settings()
					if s and s.Rendering then
						s.Rendering.QualityLevel = Enum.QualityLevel.Level01
					end
					if s and s.Physics then
						s.Physics.PhysicsEnvironmentalThrottle = Enum.EnviromentalPhysicsThrottle.Disabled
					end
				end
				local terrain = Workspace:FindFirstChildOfClass("Terrain")
				if terrain then
					terrain.WaterWaveSize, terrain.WaterWaveSpeed, terrain.WaterReflectance, terrain.WaterTransparency = 0, 0, 0, 0
				end
			end)
			clearAtmosphere()
			for _, v in ipairs(Workspace:GetDescendants()) do
				optimizePart(v)
			end
			ClientTweaks.FFlagsAddedConn = Workspace.DescendantAdded:Connect(function(v)
				if not ClientTweaks.FFlags1Enabled then
					return
				end
				RunService.Heartbeat:Wait()
				optimizePart(v)
			end)
			ClientTweaks.FFlagsThread = task.spawn(function()
				while ClientTweaks.FFlags1Enabled and IsScriptRunning do
					clearAtmosphere()
					task.wait(2.5)
				end
				ClientTweaks.FFlagsThread = nil
			end)
		else
			if ClientTweaks.FFlagsAddedConn then
				pcall(function()
					ClientTweaks.FFlagsAddedConn:Disconnect()
				end)
				ClientTweaks.FFlagsAddedConn = nil
			end
			if ClientTweaks.FFlagsThread then
				pcall(task.cancel, ClientTweaks.FFlagsThread)
				ClientTweaks.FFlagsThread = nil
			end
			pcall(function()
				Lighting.GlobalShadows, Lighting.Brightness = true, 2
				if type(settings) == "function" then
					local s = settings()
					if s and s.Rendering then
						s.Rendering.QualityLevel = Enum.QualityLevel.Automatic
					end
					if s and s.Physics then
						s.Physics.PhysicsEnvironmentalThrottle = Enum.EnviromentalPhysicsThrottle.Default
					end
				end
				if type(setfpscap) == "function" then
					pcall(setfpscap, 60)
				end
			end)
		end
	end

	function ClientTweaks.SetAntiAFK(state)
		local target = (state == true)
		ClientTweaks.AntiAfkEnabled = target
		if target then
			if not ClientTweaks.AntiAfkIdledConn and LocalPlayer then
				ClientTweaks.AntiAfkIdledConn = LocalPlayer.Idled:Connect(function()
					if not ClientTweaks.AntiAfkEnabled or not IsScriptRunning then
						return
					end
					pcall(function()
						if VirtualUser then
							VirtualUser:CaptureController()
							VirtualUser:ClickButton2(Vector2.new())
						end
					end)
				end)
			end
		elseif ClientTweaks.AntiAfkIdledConn then
			pcall(function()
				ClientTweaks.AntiAfkIdledConn:Disconnect()
			end)
			ClientTweaks.AntiAfkIdledConn = nil
		end
	end

	function ClientTweaks.SetNoCameraShake(state)
		ClientTweaks.NoCameraShakeEnabled = (state == true)
	end

	local function isBackgroundMusicSound(snd)
		if not snd or not snd:IsA("Sound") then
			return false
		end
		local char = LocalPlayer and LocalPlayer.Character
		if char and snd:IsDescendantOf(char) then
			return false
		end
		local name = string.lower(snd.Name)
		local parentName = snd.Parent and string.lower(snd.Parent.Name) or ""
		if name:find("music") or name:find("bgm") or name:find("theme") or name:find("ambience") or name:find("ambient") or name:find("ost") or name:find("track") then
			return true
		end
		if parentName:find("music") or parentName:find("bgm") or parentName:find("ambient") or parentName:find("soundtrack") then
			return true
		end
		if snd.Looped and (parentName == "soundservice" or parentName == "workspace" or parentName == "replicatedstorage") then
			return true
		end
		return false
	end

	local function applyMuteToSound(snd)
		if not isBackgroundMusicSound(snd) then
			return
		end
		if ClientTweaks.MutedSounds[snd] == nil then
			ClientTweaks.MutedSounds[snd] = snd.Volume
		end
		pcall(function()
			snd.Volume = 0
		end)
	end

	function ClientTweaks.SetMuteBGM(state)
		local target = (state == true)
		ClientTweaks.MuteBgmEnabled = target
		if target then
			for _, container in ipairs({ SoundService, Workspace, ReplicatedStorage }) do
				if container then
					for _, desc in ipairs(container:GetDescendants()) do
						if desc:IsA("Sound") then
							applyMuteToSound(desc)
						end
					end
				end
			end
			if not ClientTweaks.BgmWatcherConn then
				ClientTweaks.BgmWatcherConn = game.DescendantAdded:Connect(function(desc)
					if ClientTweaks.MuteBgmEnabled and IsScriptRunning and desc:IsA("Sound") then
						applyMuteToSound(desc)
					end
				end)
			end
		else
			if ClientTweaks.BgmWatcherConn then
				pcall(function()
					ClientTweaks.BgmWatcherConn:Disconnect()
				end)
				ClientTweaks.BgmWatcherConn = nil
			end
			for snd, origVol in pairs(ClientTweaks.MutedSounds) do
				if snd and snd.Parent then
					pcall(function()
						snd.Volume = origVol
					end)
				end
			end
			table.clear(ClientTweaks.MutedSounds)
		end
	end

	local ATTACK_KEYWORDS = { "attack", "slash", "punch", "m1", "combo", "hit", "tool", "ability", "skill", "kamehameha", "bullet", "gun", "sword", "melee", "fruit" }
	local function isAttackAnim(track)
		local name = string.lower(track.Name)
		for _, kw in ipairs(ATTACK_KEYWORDS) do
			if name:find(kw) then
				return true
			end
		end
		return track.Priority == Enum.AnimationPriority.Action
	end

	function ClientTweaks.SetNoAnimations(state)
		local target = (state == true)
		if ClientTweaks.NoAnimEnabled == target then
			return
		end
		ClientTweaks.NoAnimEnabled = target
		if target and not ClientTweaks.NoAnimConn then
			ClientTweaks.NoAnimConn = RunService.Stepped:Connect(function()
				if not ClientTweaks.NoAnimEnabled or not IsScriptRunning then
					return
				end
				local hum = LocalPlayer and LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
				local animator = hum and hum:FindFirstChildOfClass("Animator")
				if hum then
					hum.AutoRotate = true
				end
				if animator then
					for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
						if not isAttackAnim(track) then
							pcall(function()
								track:Stop(0)
							end)
						end
					end
				end
			end)
		elseif not target and ClientTweaks.NoAnimConn then
			pcall(function()
				ClientTweaks.NoAnimConn:Disconnect()
			end)
			ClientTweaks.NoAnimConn = nil
		end
	end

	-- ============================================================
	-- FOV OVERLAY & AIM TRACERS
	-- ============================================================
	local function attachGui(gui)
		if not parentGui then
			parentGui = resolveParentGui()
		end
		if parentGui then
			pcall(function()
				gui.Parent = parentGui
			end)
		end
	end

	local FovGui = Instance.new("ScreenGui")
	FovGui.Name, FovGui.ResetOnSpawn, FovGui.IgnoreGuiInset, FovGui.DisplayOrder = "MMHub_FOV", false, true, 999999
	attachGui(FovGui)

	local FovRing = Instance.new("Frame", FovGui)
	FovRing.AnchorPoint, FovRing.BackgroundTransparency, FovRing.Visible = Vector2.new(0.5, 0.5), 1, false
	Instance.new("UICorner", FovRing).CornerRadius = UDim.new(1, 0)
	local fovStroke = Instance.new("UIStroke", FovRing)
	fovStroke.Thickness = 1.6
	RegisterThemeStroke(fovStroke)

	local TracerGui = Instance.new("ScreenGui")
	TracerGui.Name, TracerGui.ResetOnSpawn, TracerGui.IgnoreGuiInset, TracerGui.DisplayOrder = "MMHub_Tracers", false, true, 1000001
	attachGui(TracerGui)

	local TracerLineFrame = Instance.new("Frame", TracerGui)
	TracerLineFrame.AnchorPoint, TracerLineFrame.BorderSizePixel, TracerLineFrame.Visible = Vector2.new(0.5, 0.5), 0, false
	RegisterThemeFill(TracerLineFrame)

	local tracerHolder = Instance.new("Part")
	tracerHolder.Name = "MMHub_TracerHolder"
	tracerHolder.Transparency, tracerHolder.Anchored, tracerHolder.CanCollide, tracerHolder.CanTouch, tracerHolder.CanQuery = 1, true, false, false, false
	tracerHolder.Size, tracerHolder.Parent = Vector3.new(1, 1, 1), Workspace

	local att0 = Instance.new("Attachment", tracerHolder)
	local att1 = Instance.new("Attachment", tracerHolder)
	local tracerBeam = Instance.new("Beam", tracerHolder)
	tracerBeam.Name, tracerBeam.Attachment0, tracerBeam.Attachment1 = "MMHub_TracerBeam", att0, att1
	tracerBeam.Width0, tracerBeam.Width1 = 0.16, 0.16
	tracerBeam.FaceCamera, tracerBeam.LightEmission, tracerBeam.LightInfluence, tracerBeam.Enabled = true, 1, 0, false

	local function updateAimTracers(targetPart, lpHRP)
		if not Core.Tracers.Visible or not targetPart or not targetPart.Parent or not lpHRP then
			tracerBeam.Enabled, TracerLineFrame.Visible = false, false
			return
		end
		if Core.Tracers.Type == "3D Beam" or Core.Tracers.Type == "Both" then
			att0.WorldPosition, att1.WorldPosition = lpHRP.Position, targetPart.Position
			tracerBeam.Color, tracerBeam.Enabled = ColorSequence.new(CurrentAccent), true
		else
			tracerBeam.Enabled = false
		end
		if (Core.Tracers.Type == "2D Line" or Core.Tracers.Type == "Both") and Camera then
			local sPos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
			if onScreen and sPos.Z > 0 then
				local vp = Camera.ViewportSize
				local fromPos = Vector2.new(vp.X / 2, vp.Y / 2)
				if Core.Tracers.Origin == "Bottom" then
					fromPos = Vector2.new(vp.X / 2, vp.Y - 10)
				elseif Core.Tracers.Origin == "Mouse" and not UserInputService.TouchEnabled then
					fromPos = UserInputService:GetMouseLocation()
				elseif Core.Tracers.Origin == "Player" then
					local pPos, pVis = Camera:WorldToViewportPoint(lpHRP.Position)
					if pVis and pPos.Z > 0 then
						fromPos = Vector2.new(pPos.X, pPos.Y)
					end
				end
				local delta = Vector2.new(sPos.X, sPos.Y) - fromPos
				TracerLineFrame.Size = UDim2.fromOffset(math.max(delta.Magnitude, 1), Core.Tracers.Thickness)
				TracerLineFrame.Position = UDim2.fromOffset((fromPos.X + sPos.X) / 2, (fromPos.Y + sPos.Y) / 2)
				TracerLineFrame.Rotation = math.deg(math.atan2(delta.Y, delta.X))
				TracerLineFrame.Visible = true
			else
				TracerLineFrame.Visible = false
			end
		else
			TracerLineFrame.Visible = false
		end
	end

	-- ============================================================
	-- MODERN UI WINDOW, LIVE WALLPAPER, STATS HUD & LOCK UI
	-- ============================================================
	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name, ScreenGui.ResetOnSpawn, ScreenGui.DisplayOrder, ScreenGui.IgnoreGuiInset = "MMHub_UI", false, 10000, true
	ScreenGui.Enabled = true
	attachGui(ScreenGui)

	local DEFAULT_STATS_POS = UDim2.new(0, 14, 0.72, 0)
	local StatsHud = Instance.new("Frame", ScreenGui)
	StatsHud.Name = "MMHub_StatsHud"
	StatsHud.Size, StatsHud.Position = UDim2.new(0, 182, 0, 52), DEFAULT_STATS_POS
	StatsHud.BackgroundColor3, StatsHud.BackgroundTransparency = Color3.fromRGB(13, 12, 20), 0.2
	StatsHud.BorderSizePixel, StatsHud.Active, StatsHud.Draggable, StatsHud.Visible, StatsHud.ZIndex = 0, true, true, false, 115
	Instance.new("UICorner", StatsHud).CornerRadius = UDim.new(0, 11)
	RegisterThemeStroke(Instance.new("UIStroke", StatsHud))

	local statsHudTop = Instance.new("TextLabel", StatsHud)
	statsHudTop.Size, statsHudTop.Position = UDim2.new(1, -12, 0, 18), UDim2.new(0, 8, 0, 4)
	statsHudTop.BackgroundTransparency, statsHudTop.Text = 1, "FPS: --  |  PING: -- ms"
	statsHudTop.Font, statsHudTop.TextSize, statsHudTop.TextColor3 = Enum.Font.GothamBold, 10.5, Color3.fromRGB(255, 255, 255)
	statsHudTop.TextXAlignment, statsHudTop.ZIndex = Enum.TextXAlignment.Left, 116

	local statsHudSub = Instance.new("TextLabel", StatsHud)
	statsHudSub.Size, statsHudSub.Position = UDim2.new(1, -12, 0, 18), UDim2.new(0, 8, 0, 24)
	statsHudSub.BackgroundTransparency, statsHudSub.Text = 1, "MEM: -- MB  |  TEAM: --"
	statsHudSub.Font, statsHudSub.TextSize, statsHudSub.TextColor3 = Enum.Font.GothamMedium, 9.5, Color3.fromRGB(185, 182, 210)
	statsHudSub.TextXAlignment, statsHudSub.ZIndex = Enum.TextXAlignment.Left, 116

	local DEFAULT_LOCK_HUD_POS = UDim2.new(1, -198, 0.28, 0)
	local PvPLockPanel = Instance.new("Frame", ScreenGui)
	PvPLockPanel.Name = "MMHub_PvPLockPanel"
	PvPLockPanel.Size, PvPLockPanel.Position = UDim2.new(0, 184, 0, 88), DEFAULT_LOCK_HUD_POS
	PvPLockPanel.BackgroundColor3, PvPLockPanel.BackgroundTransparency = Color3.fromRGB(13, 12, 20), 0.2
	PvPLockPanel.BorderSizePixel, PvPLockPanel.Active, PvPLockPanel.Draggable, PvPLockPanel.Visible, PvPLockPanel.ZIndex = 0, true, true, false, 122
	Instance.new("UICorner", PvPLockPanel).CornerRadius = UDim.new(0, 11)
	RegisterThemeStroke(Instance.new("UIStroke", PvPLockPanel))

	local lockPanelTitle = Instance.new("TextLabel", PvPLockPanel)
	lockPanelTitle.Size, lockPanelTitle.Position = UDim2.new(1, -14, 0, 18), UDim2.new(0, 8, 0, 4)
	lockPanelTitle.BackgroundTransparency, lockPanelTitle.Text = 1, "LOCK: NONE"
	lockPanelTitle.Font, lockPanelTitle.TextSize, lockPanelTitle.TextColor3 = Enum.Font.GothamBold, 10.5, Color3.fromRGB(255, 255, 255)
	lockPanelTitle.TextXAlignment, lockPanelTitle.TextTruncate, lockPanelTitle.ZIndex = Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd, 123

	local lockPanelMeta = Instance.new("TextLabel", PvPLockPanel)
	lockPanelMeta.Size, lockPanelMeta.Position = UDim2.new(1, -14, 0, 16), UDim2.new(0, 8, 0, 22)
	lockPanelMeta.BackgroundTransparency, lockPanelMeta.Text = 1, "HP: --  |  DIST: --m"
	lockPanelMeta.Font, lockPanelMeta.TextSize, lockPanelMeta.TextColor3 = Enum.Font.GothamMedium, 9, Color3.fromRGB(185, 182, 210)
	lockPanelMeta.TextXAlignment, lockPanelMeta.ZIndex = Enum.TextXAlignment.Left, 123

	local lockBtnMini = Instance.new("TextButton", PvPLockPanel)
	lockBtnMini.Size, lockBtnMini.Position = UDim2.new(0.48, -6, 0, 20), UDim2.new(0, 6, 0, 42)
	lockBtnMini.BackgroundColor3, lockBtnMini.Text = Color3.fromRGB(24, 21, 36), "Lock / Unlock"
	lockBtnMini.Font, lockBtnMini.TextSize, lockBtnMini.TextColor3, lockBtnMini.ZIndex = Enum.Font.GothamBold, 8.5, Color3.fromRGB(255, 255, 255), 123
	Instance.new("UICorner", lockBtnMini).CornerRadius = UDim.new(0, 7)

	local nextBtnMini = Instance.new("TextButton", PvPLockPanel)
	nextBtnMini.Size, nextBtnMini.Position = UDim2.new(0.48, -6, 0, 20), UDim2.new(0.5, 2, 0, 42)
	nextBtnMini.BackgroundColor3, nextBtnMini.Text = Color3.fromRGB(24, 21, 36), "Next Target"
	nextBtnMini.Font, nextBtnMini.TextSize, nextBtnMini.TextColor3, nextBtnMini.ZIndex = Enum.Font.GothamBold, 8.5, Color3.fromRGB(255, 255, 255), 123
	Instance.new("UICorner", nextBtnMini).CornerRadius = UDim.new(0, 7)

	local ignoreBtnMini = Instance.new("TextButton", PvPLockPanel)
	ignoreBtnMini.Size, ignoreBtnMini.Position = UDim2.new(0.48, -6, 0, 18), UDim2.new(0, 6, 0, 65)
	ignoreBtnMini.BackgroundColor3, ignoreBtnMini.Text = Color3.fromRGB(95, 28, 36), "Ignore Target"
	ignoreBtnMini.Font, ignoreBtnMini.TextSize, ignoreBtnMini.TextColor3, ignoreBtnMini.ZIndex = Enum.Font.GothamBold, 8.5, Color3.fromRGB(255, 255, 255), 123
	Instance.new("UICorner", ignoreBtnMini).CornerRadius = UDim.new(0, 7)

	local clearIgnBtnMini = Instance.new("TextButton", PvPLockPanel)
	clearIgnBtnMini.Size, clearIgnBtnMini.Position = UDim2.new(0.48, -6, 0, 18), UDim2.new(0.5, 2, 0, 65)
	clearIgnBtnMini.BackgroundColor3, clearIgnBtnMini.Text = Color3.fromRGB(34, 30, 50), "Clear Ignored"
	clearIgnBtnMini.Font, clearIgnBtnMini.TextSize, clearIgnBtnMini.TextColor3, clearIgnBtnMini.ZIndex = Enum.Font.GothamBold, 8.5, Color3.fromRGB(255, 255, 255), 123
	Instance.new("UICorner", clearIgnBtnMini).CornerRadius = UDim.new(0, 7)

	local FloatingOpen = Instance.new("TextButton")
	FloatingOpen.Name, FloatingOpen.Size, FloatingOpen.Position = "MMHub_FloatingOpen", UDim2.new(0, 48, 0, 48), UDim2.new(0, 14, 0.22, 0)
	FloatingOpen.BackgroundColor3, FloatingOpen.Text = Color3.fromRGB(15, 13, 22), "M_M"
	FloatingOpen.Font, FloatingOpen.TextSize, FloatingOpen.TextColor3 = Enum.Font.GothamBlack, 12, Color3.fromRGB(255, 255, 255)
	FloatingOpen.Visible, FloatingOpen.ZIndex = false, 100
	FloatingOpen.Parent = ScreenGui
	Instance.new("UICorner", FloatingOpen).CornerRadius = UDim.new(0, 12)
	RegisterThemeStroke(Instance.new("UIStroke", FloatingOpen))

	local Main = Instance.new("Frame")
	Main.Name, Main.Size, Main.Position = "MMHub_MainWindow", UDim2.new(0, 470, 0, 322), UDim2.new(0.5, -235, 0.5, -161)
	Main.BackgroundColor3, Main.BackgroundTransparency, Main.BorderSizePixel = Color3.fromRGB(11, 10, 17), 0.18, 0
	Main.ClipsDescendants, Main.Active, Main.Visible, Main.ZIndex = true, true, true, 10
	Main.Parent = ScreenGui
	Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 16)
	local MainStroke = Instance.new("UIStroke", Main)
	MainStroke.Thickness, MainStroke.Transparency = 1.25, 0.25
	RegisterThemeStroke(MainStroke)

	local bgGrad = Instance.new("UIGradient", Main)
	bgGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 17, 32)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 9, 16)),
	})
	bgGrad.Rotation = 135

	local WallpaperLayer = Instance.new("Frame", Main)
	WallpaperLayer.Name = "LiveWallpaperLayer"
	WallpaperLayer.Size, WallpaperLayer.Position = UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0)
	WallpaperLayer.BackgroundTransparency, WallpaperLayer.BorderSizePixel, WallpaperLayer.ZIndex = 1, 0, 11

	local particles = {}
	local PARTICLE_COUNT = 24
	for i = 1, PARTICLE_COUNT do
		local p = Instance.new("Frame", WallpaperLayer)
		p.BorderSizePixel, p.ZIndex = 0, 11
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

	local topAccentBar = Instance.new("Frame", Main)
	topAccentBar.Size, topAccentBar.Position = UDim2.new(1, 0, 0, 2), UDim2.new(0, 0, 0, 0)
	topAccentBar.BorderSizePixel, topAccentBar.ZIndex = 0, 17
	RegisterThemeFill(topAccentBar)

	local Header = Instance.new("Frame", Main)
	Header.Name, Header.Size, Header.Position = "Header", UDim2.new(1, 0, 0, 42), UDim2.new(0, 0, 0, 2)
	Header.BackgroundColor3, Header.BackgroundTransparency, Header.BorderSizePixel, Header.ZIndex = Color3.fromRGB(16, 14, 24), 0.35, 0, 15

	local Title = Instance.new("TextLabel", Header)
	Title.Position, Title.Size = UDim2.new(0, 14, 0, 7), UDim2.new(1, -96, 0, 16)
	Title.BackgroundTransparency, Title.Text = 1, "M_M-HUB"
	Title.Font, Title.TextSize, Title.TextColor3 = Enum.Font.GothamBlack, 13.5, Color3.fromRGB(255, 255, 255)
	Title.TextXAlignment, Title.ZIndex = Enum.TextXAlignment.Left, 16

	local SubTitle = Instance.new("TextLabel", Header)
	SubTitle.Position, SubTitle.Size = UDim2.new(0, 14, 0, 23), UDim2.new(1, -96, 0, 13)
	SubTitle.BackgroundTransparency, SubTitle.Text = 1, "RightShift / Insert to Hide  •  SafeZone & Lock Ready"
	SubTitle.Font, SubTitle.TextSize, SubTitle.TextColor3 = Enum.Font.GothamMedium, 8.5, Color3.fromRGB(185, 182, 210)
	SubTitle.TextXAlignment, SubTitle.ZIndex = Enum.TextXAlignment.Left, 16

	local function setFastAttack(state)
		PvPConfig.FastAttack = (state == true)
		SyncToggleGroup("FastAttack", PvPConfig.FastAttack, false, true)
	end

	local function createHeaderBtn(symbol, offsetRight, color, callback)
		local btn = Instance.new("TextButton", Header)
		btn.Size, btn.Position = UDim2.new(0, 24, 0, 24), UDim2.new(1, offsetRight, 0.5, -12)
		btn.BackgroundColor3, btn.BackgroundTransparency = Color3.fromRGB(22, 19, 34), 0.35
		btn.Text, btn.Font, btn.TextSize, btn.TextColor3, btn.ZIndex = symbol, Enum.Font.GothamBold, 12, color, 16
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
		local str = Instance.new("UIStroke", btn)
		str.Color, str.Thickness = color, 1
		ConnectButton(btn, callback)
		return btn
	end

	createHeaderBtn("-", -60, Color3.fromRGB(255, 255, 255), function()
		Main.Visible, FloatingOpen.Visible = false, true
	end)

	createHeaderBtn("X", -30, Color3.fromRGB(255, 75, 75), function()
		IsScriptRunning = false
		setFastAttack(false)
		PvPConfig.GunAutoFire, PvPConfig.AutoCombo, PvPConfig.ShowStatsHud, PvPConfig.ShowLockHud = false, false, false, false
		Core.PlayerAimEnabled, Core.NPCAimEnabled, Core.LockPlayer = false, false, false
		disableESP()
		ClientTweaks.SetFFlags1(false)
		ClientTweaks.SetNoAnimations(false)
		ClientTweaks.SetAntiAFK(false)
		ClientTweaks.SetNoCameraShake(false)
		ClientTweaks.SetMuteBGM(false)
		tracerBeam.Enabled, TracerLineFrame.Visible = false, false
		for _, th in ipairs(ActiveThreads) do
			pcall(task.cancel, th)
		end
		for _, c in ipairs(ActiveConnections) do
			pcall(function()
				c:Disconnect()
			end)
		end
		for _, inst in ipairs({ tracerHolder, FovGui, TracerGui, ScreenGui }) do
			pcall(function()
				inst:Destroy()
			end)
		end
	end)

	ConnectButton(FloatingOpen, function()
		FloatingOpen.Visible, Main.Visible = false, true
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
	BottomDock.Size, BottomDock.Position = UDim2.new(0, 108, 1, -54), UDim2.new(0, 8, 0, 48)
	BottomDock.BackgroundColor3, BottomDock.BackgroundTransparency, BottomDock.BorderSizePixel = Color3.fromRGB(14, 12, 22), 0.52, 0
	BottomDock.ScrollBarThickness, BottomDock.AutomaticCanvasSize, BottomDock.CanvasSize, BottomDock.ZIndex = 0, Enum.AutomaticSize.Y, UDim2.new(0, 0, 0, 0), 15
	Instance.new("UICorner", BottomDock).CornerRadius = UDim.new(0, 12)
	RegisterThemeStroke(Instance.new("UIStroke", BottomDock))
	Instance.new("UIListLayout", BottomDock).Padding = UDim.new(0, 4)
	local dockPad = Instance.new("UIPadding", BottomDock)
	dockPad.PaddingTop, dockPad.PaddingLeft, dockPad.PaddingRight = UDim.new(0, 6), UDim.new(0, 5), UDim.new(0, 5)

	local PageContainer = Instance.new("Frame", Main)
	PageContainer.Name = "PageContainer"
	PageContainer.Size, PageContainer.Position = UDim2.new(1, -130, 1, -54), UDim2.new(0, 122, 0, 48)
	PageContainer.BackgroundTransparency, PageContainer.ZIndex = 1, 12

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
		page.Size, page.BackgroundTransparency = UDim2.new(1, 0, 1, 0), 1
		page.ScrollBarThickness, page.AutomaticCanvasSize, page.CanvasSize, page.Visible, page.ZIndex = 3, Enum.AutomaticSize.Y, UDim2.new(0, 0, 0, 0), false, 13
		Instance.new("UIListLayout", page).Padding = UDim.new(0, 6)
		Instance.new("UIPadding", page).PaddingRight = UDim.new(0, 4)
		Pages[tabId] = page

		local btn = Instance.new("TextButton", BottomDock)
		btn.Size, btn.BackgroundColor3 = UDim2.new(1, 0, 0, 27), Color3.fromRGB(21, 18, 32)
		btn.Text, btn.Font, btn.TextSize, btn.TextColor3, btn.ZIndex = labelText, Enum.Font.GothamBold, 9.5, Color3.fromRGB(255, 255, 255), 16
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
		DockButtons[tabId] = btn
		ConnectButton(btn, function()
			SelectTab(tabId)
		end)
		return page
	end

	local function CreateCard(parentPage, cardTitle)
		local card = Instance.new("Frame", parentPage)
		card.Size, card.AutomaticSize = UDim2.new(1, 0, 0, 32), Enum.AutomaticSize.Y
		card.BackgroundColor3, card.BackgroundTransparency, card.ZIndex = Color3.fromRGB(16, 14, 24), 0.48, 14
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
		local st = Instance.new("UIStroke", card)
		st.Thickness, st.Transparency = 0.9, 0.55
		RegisterThemeStroke(st)

		local pad = Instance.new("UIPadding", card)
		pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6), UDim.new(0, 8), UDim.new(0, 8)
		Instance.new("UIListLayout", card).Padding = UDim.new(0, 5)

		if cardTitle then
			local hdr = Instance.new("TextLabel", card)
			hdr.Size, hdr.BackgroundTransparency = UDim2.new(1, 0, 0, 14), 1
			hdr.Text, hdr.Font, hdr.TextSize = cardTitle, Enum.Font.GothamBold, 9.5
			hdr.TextXAlignment, hdr.ZIndex = Enum.TextXAlignment.Left, 15
			RegisterThemeText(hdr)
		end
		return card
	end

	local function AddLabel(parentCard, text, height)
		local lbl = Instance.new("TextLabel", parentCard)
		lbl.Size, lbl.BackgroundTransparency = UDim2.new(1, 0, 0, height or 20), 1
		lbl.Text, lbl.Font, lbl.TextSize, lbl.TextColor3 = text, Enum.Font.GothamBold, 9.5, Color3.fromRGB(235, 230, 255)
		lbl.TextXAlignment, lbl.TextWrapped, lbl.ZIndex = Enum.TextXAlignment.Left, true, 15
		return lbl
	end

	local function AddToggle(parentCard, titleText, descText, defaultState, callback, syncKey)
		local state = (defaultState == true)
		local row = Instance.new("TextButton", parentCard)
		row.Size, row.BackgroundColor3, row.BackgroundTransparency, row.Text, row.ZIndex = UDim2.new(1, 0, 0, descText and 36 or 28), Color3.fromRGB(20, 17, 30), 0.45, "", 15
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

		local tLbl = Instance.new("TextLabel", row)
		tLbl.Size, tLbl.Position = UDim2.new(1, -52, 0, 14), UDim2.new(0, 8, 0, descText and 4 or 7)
		tLbl.BackgroundTransparency, tLbl.Text, tLbl.Font, tLbl.TextSize, tLbl.TextColor3 = 1, titleText, Enum.Font.GothamBold, 9.5, Color3.fromRGB(255, 255, 255)
		tLbl.TextXAlignment, tLbl.ZIndex = Enum.TextXAlignment.Left, 16

		if descText then
			local dLbl = Instance.new("TextLabel", row)
			dLbl.Size, dLbl.Position = UDim2.new(1, -52, 0, 12), UDim2.new(0, 8, 0, 19)
			dLbl.BackgroundTransparency, dLbl.Text, dLbl.Font, dLbl.TextSize, dLbl.TextColor3 = 1, descText, Enum.Font.Gotham, 8, Color3.fromRGB(165, 160, 190)
			dLbl.TextXAlignment, dLbl.ZIndex = Enum.TextXAlignment.Left, 16
		end

		local switch = Instance.new("Frame", row)
		switch.Size, switch.Position = UDim2.new(0, 34, 0, 18), UDim2.new(1, -42, 0.5, -9)
		switch.ZIndex = 16
		Instance.new("UICorner", switch).CornerRadius = UDim.new(1, 0)
		SetActiveToggle(switch, state)

		local knob = Instance.new("Frame", switch)
		knob.Size = UDim2.new(0, 12, 0, 12)
		knob.Position = state and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6)
		knob.BackgroundColor3, knob.ZIndex = Color3.fromRGB(255, 255, 255), 17
		Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

		local function applyVisual(nextState)
			state = (nextState == true)
			SetActiveToggle(switch, state)
			TweenService:Create(switch, TweenInfo.new(0.16), { BackgroundColor3 = state and CurrentAccent or Color3.fromRGB(30, 27, 42) }):Play()
			TweenService:Create(knob, TweenInfo.new(0.16), { Position = state and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6) }):Play()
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
		container.Size, container.BackgroundColor3, container.BackgroundTransparency, container.ZIndex = UDim2.new(1, 0, 0, 42), Color3.fromRGB(20, 17, 30), 0.45, 15
		Instance.new("UICorner", container).CornerRadius = UDim.new(0, 8)

		local tLbl = Instance.new("TextLabel", container)
		tLbl.Size, tLbl.Position = UDim2.new(1, -60, 0, 15), UDim2.new(0, 8, 0, 4)
		tLbl.BackgroundTransparency, tLbl.Text, tLbl.Font, tLbl.TextSize, tLbl.TextColor3 = 1, titleText, Enum.Font.GothamBold, 9.5, Color3.fromRGB(240, 235, 255)
		tLbl.TextXAlignment, tLbl.ZIndex = Enum.TextXAlignment.Left, 16

		local vLbl = Instance.new("TextLabel", container)
		vLbl.Size, vLbl.Position = UDim2.new(0, 46, 0, 15), UDim2.new(1, -54, 0, 4)
		vLbl.BackgroundTransparency, vLbl.Text, vLbl.Font, vLbl.TextSize = 1, tostring(currentVal), Enum.Font.GothamBold, 9
		vLbl.TextXAlignment, vLbl.ZIndex = Enum.TextXAlignment.Right, 16
		RegisterThemeText(vLbl)

		local trk = Instance.new("TextButton", container)
		trk.Size, trk.Position = UDim2.new(1, -16, 0, 8), UDim2.new(0, 8, 0, 25)
		trk.BackgroundColor3, trk.Text, trk.ZIndex = Color3.fromRGB(30, 27, 44), "", 16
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
			if type(callback) == "function" then
				callback(currentVal)
			end
			if not skipAutoSave and type(triggerAutoSave) == "function" then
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
		btn.Size, btn.BackgroundColor3, btn.BackgroundTransparency = UDim2.new(1, 0, 0, 28), Color3.fromRGB(22, 19, 34), 0.42
		btn.Text, btn.Font, btn.TextSize, btn.TextColor3, btn.ZIndex = labelText .. ": " .. tostring(values[idx]), Enum.Font.GothamBold, 9, Color3.fromRGB(255, 255, 255), 15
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
			if type(callback) == "function" then
				callback(values[idx], idx)
			end
			if not skipAutoSave and type(triggerAutoSave) == "function" then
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
		btn.Size, btn.BackgroundColor3, btn.BackgroundTransparency = UDim2.new(1, 0, 0, 28), Color3.fromRGB(25, 22, 38), 0.38
		btn.Text, btn.Font, btn.TextSize, btn.TextColor3, btn.ZIndex = btnText, Enum.Font.GothamBold, 9.5, Color3.fromRGB(255, 255, 255), 15
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
		local st = Instance.new("UIStroke", btn)
		st.Thickness = 0.9
		RegisterThemeStroke(st)
		ConnectButton(btn, callback)
		return btn
	end

	-- ============================================================
	-- PVP ACTIONS, LOCK / DISTRACTION SYSTEM & WIDGETS
	-- ============================================================
	local LockFloat = Instance.new("TextButton", ScreenGui)
	LockFloat.Name, LockFloat.Size, LockFloat.Position = "MMHub_LockFloat", UDim2.new(0, 96, 0, 30), UDim2.new(1, -112, 0.45, 0)
	LockFloat.BackgroundColor3, LockFloat.Text, LockFloat.Font, LockFloat.TextSize, LockFloat.TextColor3 = Color3.fromRGB(22, 18, 34), "LOCK: OFF", Enum.Font.GothamBold, 9.5, Color3.fromRGB(255, 255, 255)
	LockFloat.Active, LockFloat.Draggable, LockFloat.Visible, LockFloat.ZIndex = true, true, false, 120
	Instance.new("UICorner", LockFloat).CornerRadius = UDim.new(0, 8)
	RegisterThemeStroke(Instance.new("UIStroke", LockFloat))

	local GunFloat = Instance.new("TextButton", ScreenGui)
	GunFloat.Name, GunFloat.Size, GunFloat.Position = "MMHub_GunFloat", UDim2.new(0, 96, 0, 30), UDim2.new(1, -112, 0.52, 0)
	GunFloat.BackgroundColor3, GunFloat.Text, GunFloat.Font, GunFloat.TextSize, GunFloat.TextColor3 = Color3.fromRGB(28, 22, 44), "GUN M1: OFF", Enum.Font.GothamBold, 9.5, Color3.fromRGB(255, 255, 255)
	GunFloat.Active, GunFloat.Draggable, GunFloat.Visible, GunFloat.ZIndex = true, true, false, 120
	Instance.new("UICorner", GunFloat).CornerRadius = UDim.new(0, 8)
	RegisterThemeStroke(Instance.new("UIStroke", GunFloat))

	local lockStatusLbl, ignoredCountLbl = nil, nil

	local function countIgnoredPlayers()
		local n = 0
		for _ in pairs(IgnoredPlayers) do
			n += 1
		end
		return n
	end

	local function refreshLockLabels()
		local activeTarget = Core.LockedTargetPlayer or Core.SelectedPlayer
		local targetName = activeTarget and tostring(activeTarget.DisplayName or activeTarget.Name) or "None"
		local modeTag = Core.LockPlayer and "LOCKED" or (Core.SelectedPlayer and "SELECTED" or "AUTO")
		local ignCount = countIgnoredPlayers()

		if lockStatusLbl then
			lockStatusLbl.Text = string.format("[%s] Target: %s", modeTag, targetName)
		end
		if ignoredCountLbl then
			ignoredCountLbl.Text = string.format("Ignored Distractions: %d", ignCount)
		end
		lockPanelTitle.Text = (Core.LockPlayer and "LOCK: " or "TARGET: ") .. targetName

		if activeTarget and activeTarget.Character then
			local hum = activeTarget.Character:FindFirstChildOfClass("Humanoid")
			local tHRP = getHRP(activeTarget.Character)
			local myHRP = getHRP(LocalPlayer and LocalPlayer.Character)
			local hpStr = hum and (math.floor(hum.Health) .. "/" .. math.floor(hum.MaxHealth)) or "--"
			local distStr = (tHRP and myHRP) and (math.floor((tHRP.Position - myHRP.Position).Magnitude) .. "m") or "--m"
			lockPanelMeta.Text = string.format("HP: %s  |  DIST: %s", hpStr, distStr)
		else
			lockPanelMeta.Text = string.format("IGNORED: %d  |  READY", ignCount)
		end
	end

	local function getCandidateEnemies()
		local list = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if isEnemy(p, Core.TeamCheck, false) and isAlive(p.Character) then
				table.insert(list, p)
			end
		end
		return list
	end

	local function cycleTargetPlayer()
		local candidates = getCandidateEnemies()
		if #candidates == 0 then
			Core.SelectedPlayer = nil
			if not Core.LockPlayer then
				Core.LockedTargetPlayer = nil
			end
			refreshLockLabels()
			return
		end
		local current = Core.LockedTargetPlayer or Core.SelectedPlayer
		local nextIdx = 1
		if current then
			for i, p in ipairs(candidates) do
				if p == current then
					nextIdx = (i % #candidates) + 1
					break
				end
			end
		end
		local chosen = candidates[nextIdx]
		Core.SelectedPlayer = chosen
		if Core.LockPlayer then
			Core.LockedTargetPlayer = chosen
			LockFloat.Text = "LOCK: " .. tostring(chosen.DisplayName or chosen.Name)
		end
		refreshLockLabels()
	end

	local function setCamlock(state)
		if state then
			local chosen = Core.SelectedPlayer
			if not chosen or not isEnemy(chosen, Core.TeamCheck, false) or not isAlive(chosen.Character) then
				local lpHRP = getHRP(LocalPlayer and LocalPlayer.Character)
				local closestPlayer, closestDist = nil, PvPConfig.CamlockRange
				if lpHRP then
					for _, p in ipairs(Players:GetPlayers()) do
						if isEnemy(p, Core.TeamCheck, false) and isAlive(p.Character) then
							local pHRP = getHRP(p.Character)
							if pHRP then
								local d = (pHRP.Position - lpHRP.Position).Magnitude
								if d < closestDist then
									closestDist, closestPlayer = d, p
								end
							end
						end
					end
				end
				chosen = closestPlayer
			end
			if chosen then
				Core.LockPlayer, Core.LockedTargetPlayer, Core.SelectedPlayer = true, chosen, chosen
				LockFloat.Text = "LOCK: " .. tostring(chosen.DisplayName or chosen.Name)
			else
				Core.LockPlayer, Core.LockedTargetPlayer = false, nil
				LockFloat.Text = "LOCK: NO TARGET"
			end
		else
			Core.LockPlayer, Core.LockedTargetPlayer = false, nil
			LockFloat.Text = "LOCK: OFF"
		end
		SyncToggleGroup("Camlock", Core.LockPlayer, false, true)
		refreshLockLabels()
	end

	local function ignoreCurrentDistraction()
		local target = Core.LockedTargetPlayer or Core.SelectedPlayer
		if not target then
			local lpHRP = getHRP(LocalPlayer and LocalPlayer.Character)
			local bestDist = math.huge
			if lpHRP then
				for _, p in ipairs(Players:GetPlayers()) do
					if isEnemy(p, Core.TeamCheck, false) and isAlive(p.Character) then
						local pHRP = getHRP(p.Character)
						if pHRP then
							local d = (pHRP.Position - lpHRP.Position).Magnitude
							if d < bestDist then
								bestDist, target = d, p
							end
						end
					end
				end
			end
		end
		if target and target.UserId then
			IgnoredPlayers[target.UserId] = true
			if Core.LockedTargetPlayer == target then
				Core.LockedTargetPlayer = nil
				Core.LockPlayer = false
				LockFloat.Text = "LOCK: OFF"
				SyncToggleGroup("Camlock", false, false, true)
			end
			if Core.SelectedPlayer == target then
				Core.SelectedPlayer = nil
			end
			if Core.CurrentTargetCharacter == target.Character then
				Core.CurrentTargetPart, Core.CurrentTargetPosition, Core.CurrentTargetCharacter = nil, nil, nil
			end
		end
		refreshLockLabels()
	end

	local function clearIgnoredDistractions()
		table.clear(IgnoredPlayers)
		refreshLockLabels()
	end

	local function switchTeam(teamName)
		local remotes = ReplicatedStorage and ReplicatedStorage:FindFirstChild("Remotes")
		local commF = remotes and (remotes:FindFirstChild("CommF_") or remotes:FindFirstChild("CommF"))
		if commF then
			pcall(function()
				commF:InvokeServer("SetTeam", teamName)
			end)
		end
	end

	local function setGunAutoFire(state)
		PvPConfig.GunAutoFire = (state == true)
		GunFloat.Text = PvPConfig.GunAutoFire and "GUN M1: ON" or "GUN M1: OFF"
		SyncToggleGroup("GunAutoFire", PvPConfig.GunAutoFire, false, true)
	end

	ConnectButton(LockFloat, function()
		setCamlock(not Core.LockPlayer)
	end)
	ConnectButton(GunFloat, function()
		setGunAutoFire(not PvPConfig.GunAutoFire)
	end)
	ConnectButton(lockBtnMini, function()
		setCamlock(not Core.LockPlayer)
	end)
	ConnectButton(nextBtnMini, cycleTargetPlayer)
	ConnectButton(ignoreBtnMini, ignoreCurrentDistraction)
	ConnectButton(clearIgnBtnMini, clearIgnoredDistractions)

	local function sendSkillKey(keyCode)
		if not keyCode or not VirtualInputManager then
			return
		end
		local nameMap = { [Enum.KeyCode.Z] = "Z", [Enum.KeyCode.X] = "X", [Enum.KeyCode.C] = "C", [Enum.KeyCode.V] = "V", [Enum.KeyCode.F] = "F" }
		if nameMap[keyCode] then
			Core.setCurrentSkillKey(nameMap[keyCode])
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
		local char = LocalPlayer and LocalPlayer.Character
		local root = getHRP(char)
		if not root then
			return nil, {}
		end
		local hits, basePart, closest = {}, nil, maxDist
		for _, plr in ipairs(Players:GetPlayers()) do
			if isEnemy(plr, Core.TeamCheck, false) and isAlive(plr.Character) then
				local head = plr.Character:FindFirstChild("Head") or getHRP(plr.Character)
				if head then
					local d = (head.Position - root.Position).Magnitude
					if d <= closest then
						closest, basePart = d, head
						table.insert(hits, { plr.Character, head })
					end
				end
			end
		end
		local enemiesFolder = Workspace:FindFirstChild("Enemies")
		for _, mob in ipairs(enemiesFolder and enemiesFolder:GetChildren() or {}) do
			if mob:IsA("Model") and mob ~= char and isAlive(mob) then
				local head = mob:FindFirstChild("Head") or getHRP(mob)
				if head and (head.Position - root.Position).Magnitude <= maxDist then
					basePart = basePart or head
					table.insert(hits, { mob, head })
				end
			end
		end
		return basePart, hits
	end

	local function performFastAttack()
		if not IsScriptRunning or not PvPConfig.FastAttack then
			return
		end
		local tool = getEquippedTool()
		if not tool or tool.Parent ~= (LocalPlayer and LocalPlayer.Character) then
			return
		end
		if tool.ToolTip ~= "Gun" then
			local basePart, hits = collectNearbyTargets(PvPConfig.AttackRange)
			if not PvPConfig.FastAttack or not IsScriptRunning then
				return
			end
			if basePart and #hits > 0 then
				local net = ReplicatedStorage and ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
				local regAttack = net and (net:FindFirstChild("RE/RegisterAttack") or net:FindFirstChild("RegisterAttack"))
				local regHit = net and (net:FindFirstChild("RE/RegisterHit") or net:FindFirstChild("RegisterHit"))
				if regAttack and PvPConfig.FastAttack then
					pcall(function()
						regAttack:FireServer(0)
					end)
				end
				if regHit and PvPConfig.FastAttack then
					pcall(function()
						regHit:FireServer(basePart, hits)
					end)
				end
			end
		end
		if PvPConfig.FastAttack and IsScriptRunning then
			pcall(function()
				tool:Activate()
			end)
		end
	end

	local function performGunAutoFire()
		if not IsScriptRunning or not PvPConfig.GunAutoFire then
			return
		end
		local tool = getEquippedTool()
		if not tool or tool.ToolTip ~= "Gun" then
			return
		end
		local targetPart = Core.CurrentTargetPart
		if not targetPart then
			local root = getHRP(LocalPlayer and LocalPlayer.Character)
			local bestDist = PvPConfig.GunRange
			if root then
				for _, plr in ipairs(Players:GetPlayers()) do
					if isEnemy(plr, Core.TeamCheck, false) and isAlive(plr.Character) then
						local eRoot = getHRP(plr.Character)
						if eRoot and (eRoot.Position - root.Position).Magnitude <= bestDist then
							bestDist, targetPart = (eRoot.Position - root.Position).Magnitude, eRoot
						end
					end
				end
			end
		end
		if not targetPart then
			return
		end
		local aimPos = Core.CurrentTargetPosition or targetPart.Position
		local net = ReplicatedStorage and ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
		local shootEvent = net and net:FindFirstChild("RE/ShootGunEvent")
		pcall(function()
			tool:SetAttribute("LocalOverheat", 0)
		end)
		if shootEvent then
			pcall(function()
				shootEvent:FireServer(aimPos, { targetPart })
			end)
		else
			pcall(function()
				tool:Activate()
			end)
		end
	end

	local function runAutoBuffs()
		local char = LocalPlayer and LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hum or hum.Health <= 0 then
			return
		end
		local remotes = ReplicatedStorage and ReplicatedStorage:FindFirstChild("Remotes")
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
		if PvPConfig.AutoV4 then
			local awk = (LocalPlayer and LocalPlayer:FindFirstChild("Backpack") and LocalPlayer.Backpack:FindFirstChild("Awakening")) or char:FindFirstChild("Awakening")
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
		if PvPConfig.SoruCooldownReset then
			pcall(function()
				char:SetAttribute("FlashstepCooldown", 1)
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
	local macroPage = CreateTab("Macro", "Macro")
	local tweakPage = CreateTab("Tweaks", "Tweaks")
	local savePage = CreateTab("AutoSave", "Auto Save")
	local themePage = CreateTab("Themes", "Themes")

	local homeCard = CreateCard(homePage, "Status & Core Quick Toggles")
	local statusLbl = AddLabel(homeCard, "Aimbot: OFF", 20)

	AddToggle(homeCard, "Fast Attack", "Rapid melee & weapon hits", false, function(v)
		PvPConfig.FastAttack = v
	end, "FastAttack")
	AddToggle(homeCard, "Ping & FPS HUD", "Show live performance overlay", false, function(v)
		PvPConfig.ShowStatsHud, StatsHud.Visible = v, v
	end, "StatsHud")

	local lockCard = CreateCard(lockPage, "PvP Target Lock & Distraction Filter")
	lockStatusLbl = AddLabel(lockCard, "[AUTO] Target: None", 20)
	ignoredCountLbl = AddLabel(lockCard, "Ignored Distractions: 0", 18)

	AddToggle(lockCard, "Show PvP Lock HUD", "Draggable lock & ignore panel on screen", false, function(v)
		PvPConfig.ShowLockHud, PvPLockPanel.Visible = v, v
		refreshLockLabels()
	end, "ShowLockHud")

	AddButton(lockCard, "Lock / Unlock Current Target (Key C)", function()
		setCamlock(not Core.LockPlayer)
	end)

	AddButton(lockCard, "Cycle Next Opponent", cycleTargetPlayer)

	AddButton(lockCard, "Ignore Current / Nearest Distraction", ignoreCurrentDistraction)

	AddButton(lockCard, "Clear Ignored Players", clearIgnoredDistractions)

	AddButton(lockCard, "Reset Lock HUD Position", function()
		PvPLockPanel.Position = DEFAULT_LOCK_HUD_POS
	end)

	local aimCard = CreateCard(aimPage, "Player & NPC Silent Aim")
	AddToggle(aimCard, "Player Aimbot", "Silent aim onto enemy players", false, function(v)
		Core.PlayerAimEnabled = v
	end, "PlayerAimbot")
	AddToggle(aimCard, "NPC Aimbot", "Silent aim onto NPCs & bosses", false, function(v)
		Core.NPCAimEnabled = v
	end, "NPCAimbot")
	AddToggle(aimCard, "Safe-Zone Check", "Skip players inside safe zones / forcefields", true, function(v)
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
	AddToggle(aimCard, "Velocity Prediction", "Predicts movement & ping (skips swords)", true, function(v)
		Core.PredictionEnabled = v
	end, "PredictionEnabled")
	AddSlider(aimCard, "Max Range", 100, 3000, Core.MaxRange, 50, function(v)
		Core.MaxRange = v
	end, "MaxRange")

	local visualCard = CreateCard(aimPage, "FOV & Aim Tracers")
	AddToggle(visualCard, "Show FOV Circle", "Displays in FOV mode", false, function(v)
		Core.FOV.Visible = v
	end, "FOVVisible")
	AddChoice(visualCard, "FOV Origin", { "Center", "Mouse" }, 1, function(v)
		Core.FOV.Mode = v
	end, "FOVMode")
	AddSlider(visualCard, "FOV Radius", 30, 400, Core.FOV.Radius, 5, function(v)
		Core.FOV.Radius = v
	end, "FOVRadius")
	AddToggle(visualCard, "Show Aim Tracers", "Beam & 2D line to active target", false, function(v)
		Core.Tracers.Visible = v
	end, "TracersVisible")
	AddChoice(visualCard, "Tracer Type", { "Both", "3D Beam", "2D Line" }, 1, function(v)
		Core.Tracers.Type = v
	end, "TracerType")
	AddChoice(visualCard, "2D Tracer Origin", { "Player", "Center", "Bottom", "Mouse" }, 1, function(v)
		Core.Tracers.Origin = v
	end, "TracerOrigin")

	local blCard = CreateCard(aimPage, "Skill Blacklist (Skip Aim Redirect)")
	AddToggle(blCard, "Blacklist Fruit V", "Keeps V skill unredirected", false, function(v)
		Core.BlacklistedKeys.Fruit.V = v
	end, "BLFruitV")
	AddToggle(blCard, "Blacklist Fruit F", "Keeps F skill unredirected", false, function(v)
		Core.BlacklistedKeys.Fruit.F = v
	end, "BLFruitF")
	AddToggle(blCard, "Blacklist Melee C", "Keeps Melee C unredirected", false, function(v)
		Core.BlacklistedKeys.Melee.C = v
	end, "BLMeleeC")

	local espMainCard = CreateCard(espPage, "PvP ESP Style & Master")
	AddToggle(espMainCard, "Enable Player ESP", "Strict player-only ESP", false, function(v)
		if v then
			ESP.Enabled = true
			stepESP()
		else
			disableESP()
		end
	end, "PlayerESP")
	AddChoice(espMainCard, "ESP Style", { "2D Boxes", "Overhead Billboard" }, 1, function(v)
		ESP.Style = v
	end, "ESPStyle")
	AddToggle(espMainCard, "Chams (Highlight)", "Always-on-top character highlight", false, function(v)
		ESP.Chams = v
	end, "ESPChams")
	AddToggle(espMainCard, "ESP Tracers", "Bottom screen line to players", false, function(v)
		ESP.Tracers = v
	end, "ESPTracers")

	local espDataCard = CreateCard(espPage, "ESP Info Toggles")
	AddToggle(espDataCard, "Boxes", nil, true, function(v)
		ESP.Boxes = v
	end, "ESPBoxes")
	AddToggle(espDataCard, "Names & Level", nil, true, function(v)
		ESP.Names, ESP.Level = v, v
	end, "ESPNamesLevel")
	AddToggle(espDataCard, "Health Bar / HP%", nil, true, function(v)
		ESP.Health = v
	end, "ESPHealth")
	AddToggle(espDataCard, "Distance", nil, true, function(v)
		ESP.Distance = v
	end, "ESPDistance")
	AddToggle(espDataCard, "Equipped Tool", nil, true, function(v)
		ESP.Tool = v
	end, "ESPTool")
	AddToggle(espDataCard, "Devil Fruit & Bounty", nil, true, function(v)
		ESP.Fruit, ESP.Bounty = v, v
	end, "ESPFruitBounty")
	AddToggle(espDataCard, "PvP / SafeZone Status", nil, true, function(v)
		ESP.PvPStatus = v
	end, "ESPPvPStatus")

	local pvpLockCard = CreateCard(pvpPage, "Camlock & Gun")
	AddToggle(pvpLockCard, "Camlock", "Toggle with Key C", false, function(v)
		setCamlock(v)
	end, "Camlock")
	AddToggle(pvpLockCard, "Camlock Floating Widget", nil, false, function(v)
		PvPConfig.CamlockWidget, LockFloat.Visible = v, v
	end, "CamlockWidget")
	AddSlider(pvpLockCard, "Camlock Range", 100, 1500, PvPConfig.CamlockRange, 25, function(v)
		PvPConfig.CamlockRange = v
	end, "CamlockRange")
	AddSlider(pvpLockCard, "Camlock Smooth %", 5, 100, math.floor(PvPConfig.Smooth * 100 + 0.5), 5, function(v)
		PvPConfig.Smooth = v / 100
	end, "CamlockSmooth")
	AddToggle(pvpLockCard, "Gun Auto-Fire (Key G)", "Fires equipped gun at target", false, function(v)
		setGunAutoFire(v)
	end, "GunAutoFire")
	AddToggle(pvpLockCard, "Gun Floating Widget", nil, false, function(v)
		PvPConfig.GunWidget, GunFloat.Visible = v, v
	end, "GunWidget")
	AddSlider(pvpLockCard, "Gun Target Range", 50, 1000, PvPConfig.GunRange, 25, function(v)
		PvPConfig.GunRange = v
	end, "GunRange")

	local pvpCombatCard = CreateCard(pvpPage, "Combat, Buffs & Tech")
	AddToggle(pvpCombatCard, "Fast Attack", nil, false, function(v)
		PvPConfig.FastAttack = v
	end, "FastAttack")
	AddSlider(pvpCombatCard, "Fast Attack Range", 20, 200, PvPConfig.AttackRange, 5, function(v)
		PvPConfig.AttackRange = v
	end, "AttackRange")
	AddSlider(pvpCombatCard, "Attack Delay (ms)", 50, 400, math.floor(PvPConfig.AttackDelay * 1000 + 0.5), 10, function(v)
		PvPConfig.AttackDelay = v / 1000
	end, "AttackDelay")
	AddToggle(pvpCombatCard, "Auto Buso Haki", nil, false, function(v)
		PvPConfig.AutoBuso = v
	end, "AutoBuso")
	AddToggle(pvpCombatCard, "Auto Ken (Observation)", nil, false, function(v)
		PvPConfig.AutoKen = v
	end, "AutoKen")
	AddToggle(pvpCombatCard, "Auto Race V3", nil, false, function(v)
		PvPConfig.AutoV3 = v
	end, "AutoV3")
	AddToggle(pvpCombatCard, "Auto Race V4", nil, false, function(v)
		PvPConfig.AutoV4 = v
	end, "AutoV4")
	AddToggle(pvpCombatCard, "Flashstep Cooldown Reset", nil, false, function(v)
		PvPConfig.SoruCooldownReset = v
	end, "SoruCooldownReset")
	AddToggle(pvpCombatCard, "Anti-Stun", nil, false, function(v)
		PvPConfig.AntiStun = v
	end, "AntiStun")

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

	local statsCard = CreateCard(statsPage, "Live Performance Monitor")
	local pingFpsLbl = AddLabel(statsCard, "FPS: --  |  Ping: -- ms", 22)
	local memLbl = AddLabel(statsCard, "Memory: -- MB  |  Players: --", 20)

	AddToggle(statsCard, "Show Draggable HUD", "Floats Ping & FPS on screen", false, function(v)
		PvPConfig.ShowStatsHud, StatsHud.Visible = v, v
	end, "StatsHud")

	AddButton(statsCard, "Reset HUD Position", function()
		StatsHud.Position = DEFAULT_STATS_POS
	end)

	local profileCard = CreateCard(profilePage, "Player Profile")
	local profileIdentityLbl = AddLabel(profileCard, "Player: -- (@--)", 22)
	local profileMetaLbl = AddLabel(profileCard, "Team: --  |  Level: --", 20)
	local profileStatsLbl = AddLabel(profileCard, "Fruit: None  |  Bounty: 0", 20)
	local profileVitalLbl = AddLabel(profileCard, "HP: --  |  Speed: --", 20)

	local function refreshProfile()
		if not LocalPlayer then
			return
		end
		local level, fruit, bounty = getPlayerStatsInfo(LocalPlayer)
		local teamName = (LocalPlayer.Team and LocalPlayer.Team.Name) or "Neutral"
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hpStr = hum and string.format("%d/%d", math.floor(hum.Health), math.floor(hum.MaxHealth)) or "--"
		local spdStr = hum and tostring(math.floor(hum.WalkSpeed)) or "--"
		local bStr = (bounty >= 1000000) and (string.format("%.2fM", bounty / 1000000)) or tostring(bounty)

		profileIdentityLbl.Text = string.format("%s (@%s) • ID: %d", LocalPlayer.DisplayName, LocalPlayer.Name, LocalPlayer.UserId)
		profileMetaLbl.Text = string.format("Team: %s  |  Level: %s", teamName, level)
		profileStatsLbl.Text = string.format("Fruit: %s  |  Bounty: %s", fruit, bStr)
		profileVitalLbl.Text = string.format("HP: %s  |  Speed: %s", hpStr, spdStr)
	end

	AddButton(profileCard, "Refresh Profile", refreshProfile)

	local macroCard = CreateCard(macroPage, "Skill Combo Sequence")
	AddToggle(macroCard, "Include V Skill in Combo", "Cycles Z-X-C-V instead of Z-X-C", false, function(v)
		PvPConfig.ComboIncludeV = v
	end, "ComboIncludeV")
	AddSlider(macroCard, "Step Delay (ms)", 120, 800, math.floor(PvPConfig.ComboDelay * 1000 + 0.5), 20, function(v)
		PvPConfig.ComboDelay = v / 1000
	end, "ComboDelay")
	AddToggle(macroCard, "Auto Skill Combo Loop", nil, false, function(v)
		PvPConfig.AutoCombo = v
	end, "AutoCombo")
	AddButton(macroCard, "Run Skill Combo Once", function()
		local seq = PvPConfig.ComboIncludeV and { Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V }
			or { Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C }
		for _, kc in ipairs(seq) do
			if not IsScriptRunning then
				break
			end
			sendSkillKey(kc)
			task.wait(math.max(PvPConfig.ComboDelay, 0.12))
		end
	end)

	local tweakCard = CreateCard(tweakPage, "Performance, Audio, Camera & AFK")
	AddToggle(tweakCard, "Anti-AFK", "Prevents idle kick while standing or farming", false, function(v)
		ClientTweaks.SetAntiAFK(v)
	end, "AntiAFK")
	AddToggle(tweakCard, "No Camera Shake", "Reduces camera shake and wobble", false, function(v)
		ClientTweaks.SetNoCameraShake(v)
	end, "NoCameraShake")
	AddToggle(tweakCard, "Mute Background Music", "Silences BGM & ambient music tracks", false, function(v)
		ClientTweaks.SetMuteBGM(v)
	end, "MuteBGM")
	AddToggle(tweakCard, "FPS / FFlags Boost", "Lowers lighting, fog & effects for FPS", false, function(v)
		ClientTweaks.SetFFlags1(v)
	end, "FFlagsBoost")
	AddToggle(tweakCard, "No Animations", "Stops movement freeze & sideways anim bugs", false, function(v)
		ClientTweaks.SetNoAnimations(v)
	end, "NoAnimations")

	local saveCard = CreateCard(savePage, "Configuration Auto Save")
	local saveStatusLbl = AddLabel(saveCard, "Status: Ready", 20)
	local SAVE_FILE_NAME = "MMHub_Config.json"
	local MemoryConfigStore = nil

	local function buildConfigSnapshot()
		return {
			Theme = CurrentThemeName,
			Wallpaper = CurrentWallpaper,
			AutoSaveEnabled = PvPConfig.AutoSaveEnabled,
			ShowStatsHud = PvPConfig.ShowStatsHud,
			ShowLockHud = PvPConfig.ShowLockHud,
			FastAttack = PvPConfig.FastAttack,
			AttackRange = PvPConfig.AttackRange,
			AttackDelayMs = math.floor(PvPConfig.AttackDelay * 1000 + 0.5),
			PlayerAimbot = Core.PlayerAimEnabled,
			NPCAimbot = Core.NPCAimEnabled,
			SafeZoneCheck = Core.SafeZoneCheck,
			TeamCheck = Core.TeamCheck,
			AimMode = Core.AimMode,
			TargetPriority = Core.TargetPriority,
			TargetPart = Core.TargetPart,
			PredictionEnabled = Core.PredictionEnabled,
			MaxRange = Core.MaxRange,
			FOVVisible = Core.FOV.Visible,
			FOVMode = Core.FOV.Mode,
			FOVRadius = Core.FOV.Radius,
			TracersVisible = Core.Tracers.Visible,
			TracerType = Core.Tracers.Type,
			TracerOrigin = Core.Tracers.Origin,
			BLFruitV = Core.BlacklistedKeys.Fruit.V,
			BLFruitF = Core.BlacklistedKeys.Fruit.F,
			BLMeleeC = Core.BlacklistedKeys.Melee.C,
			PlayerESP = ESP.Enabled,
			ESPStyle = ESP.Style,
			ESPChams = ESP.Chams,
			ESPTracers = ESP.Tracers,
			ESPBoxes = ESP.Boxes,
			ESPNamesLevel = ESP.Names and ESP.Level,
			ESPHealth = ESP.Health,
			ESPDistance = ESP.Distance,
			ESPTool = ESP.Tool,
			ESPFruitBounty = ESP.Fruit and ESP.Bounty,
			ESPPvPStatus = ESP.PvPStatus,
			CamlockWidget = PvPConfig.CamlockWidget,
			CamlockRange = PvPConfig.CamlockRange,
			CamlockSmooth = math.floor(PvPConfig.Smooth * 100 + 0.5),
			GunWidget = PvPConfig.GunWidget,
			GunRange = PvPConfig.GunRange,
			AutoBuso = PvPConfig.AutoBuso,
			AutoKen = PvPConfig.AutoKen,
			AutoV3 = PvPConfig.AutoV3,
			AutoV4 = PvPConfig.AutoV4,
			SoruCooldownReset = PvPConfig.SoruCooldownReset,
			AntiStun = PvPConfig.AntiStun,
			ComboIncludeV = PvPConfig.ComboIncludeV,
			ComboDelayMs = math.floor(PvPConfig.ComboDelay * 1000 + 0.5),
			AutoCombo = PvPConfig.AutoCombo,
			AntiAFK = ClientTweaks.AntiAfkEnabled,
			NoCameraShake = ClientTweaks.NoCameraShakeEnabled,
			MuteBGM = ClientTweaks.MuteBgmEnabled,
			FFlagsBoost = ClientTweaks.FFlags1Enabled,
			NoAnimations = ClientTweaks.NoAnimEnabled,
		}
	end

	local function applyConfigTable(cfg)
		if type(cfg) ~= "table" then
			return false
		end
		if type(cfg.Theme) == "string" and THEMES[cfg.Theme] then
			setThemeByName(cfg.Theme, true)
		end
		for k, v in pairs(cfg) do
			if k ~= "Theme" and ControlSetters[k] then
				pcall(ControlSetters[k], v)
			end
		end
		return true
	end

	local function saveConfigNow(isAuto)
		local snap = buildConfigSnapshot()
		MemoryConfigStore = snap
		local encoded = nil
		pcall(function()
			encoded = HttpService:JSONEncode(snap)
		end)
		if encoded and type(writefile) == "function" then
			local ok = pcall(writefile, SAVE_FILE_NAME, encoded)
			if ok then
				saveStatusLbl.Text = (isAuto and "Auto-Saved" or "Saved") .. " to " .. SAVE_FILE_NAME
				return true
			end
		end
		saveStatusLbl.Text = (isAuto and "Auto-Saved" or "Saved") .. " in session memory"
		return true
	end

	local function loadConfigNow()
		if type(isfile) == "function" and type(readfile) == "function" then
			local exists, raw = false, nil
			pcall(function()
				exists = isfile(SAVE_FILE_NAME)
				if exists then
					raw = readfile(SAVE_FILE_NAME)
				end
			end)
			if exists and type(raw) == "string" and #raw > 0 then
				local ok, decoded = pcall(function()
					return HttpService:JSONDecode(raw)
				end)
				if ok and applyConfigTable(decoded) then
					saveStatusLbl.Text = "Loaded from " .. SAVE_FILE_NAME
					return true
				end
			end
		end
		if MemoryConfigStore and applyConfigTable(MemoryConfigStore) then
			saveStatusLbl.Text = "Loaded from session memory"
			return true
		end
		saveStatusLbl.Text = "No saved config found"
		return false
	end

	triggerAutoSave = function()
		if IsScriptRunning and PvPConfig.AutoSaveEnabled then
			saveConfigNow(true)
		end
	end

	AddToggle(saveCard, "Auto-Save on Change", "Saves settings automatically when adjusted", false, function(v)
		PvPConfig.AutoSaveEnabled = v
		if v then
			saveConfigNow(true)
		end
	end, "AutoSaveEnabled")

	AddButton(saveCard, "Save Config Now", function()
		saveConfigNow(false)
	end)

	AddButton(saveCard, "Load Saved Config", function()
		loadConfigNow()
	end)

	AddButton(saveCard, "Reset Defaults", function()
		clearIgnoredDistractions()
		Core.SelectedPlayer = nil
		setCamlock(false)
		applyConfigTable({
			Theme = "Purple",
			Wallpaper = "Rain",
			ShowStatsHud = false,
			ShowLockHud = false,
			FastAttack = false,
			AttackRange = 85,
			AttackDelayMs = 80,
			PlayerAimbot = false,
			NPCAimbot = false,
			SafeZoneCheck = true,
			TeamCheck = false,
			AimMode = "360",
			TargetPriority = "Nearest",
			TargetPart = "HumanoidRootPart",
			PredictionEnabled = true,
			MaxRange = 1000,
			FOVVisible = false,
			FOVMode = "Center",
			FOVRadius = 120,
			TracersVisible = false,
			TracerType = "Both",
			TracerOrigin = "Player",
			BLFruitV = false,
			BLFruitF = false,
			BLMeleeC = false,
			PlayerESP = false,
			ESPStyle = "2D Boxes",
			ESPChams = false,
			ESPTracers = false,
			ESPBoxes = true,
			ESPNamesLevel = true,
			ESPHealth = true,
			ESPDistance = true,
			ESPTool = true,
			ESPFruitBounty = true,
			ESPPvPStatus = true,
			CamlockWidget = false,
			CamlockRange = 800,
			CamlockSmooth = 85,
			GunWidget = false,
			GunRange = 450,
			AutoBuso = false,
			AutoKen = false,
			AutoV3 = false,
			AutoV4 = false,
			SoruCooldownReset = false,
			AntiStun = false,
			ComboIncludeV = false,
			ComboDelayMs = 250,
			AutoCombo = false,
			AntiAFK = false,
			NoCameraShake = false,
			MuteBGM = false,
			FFlagsBoost = false,
			NoAnimations = false,
		})
		saveStatusLbl.Text = "Defaults restored"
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
	-- CHARACTER, INPUT & LOOPS
	-- ============================================================
	local function setupCharacter(char)
		for _, c in ipairs(Core.CharConnections) do
			pcall(function()
				c:Disconnect()
			end)
		end
		Core.CharConnections = {}
		if not char then
			refreshProfile()
			return
		end
		local function checkTool(child)
			if child:IsA("Tool") then
				Core.CurrentTool, Core.CurrentToolCategory, Core.CurrentSkillKey = child, Core.getToolCategory(child), nil
				table.insert(Core.CharConnections, child.AncestryChanged:Connect(function(_, parent)
					if not parent and Core.CurrentTool == child then
						Core.CurrentTool = nil
					end
				end))
			end
		end
		for _, child in ipairs(char:GetChildren()) do
			checkTool(child)
		end
		table.insert(Core.CharConnections, char.ChildAdded:Connect(checkTool))
		table.insert(Core.CharConnections, char.ChildRemoved:Connect(function(child)
			if child == Core.CurrentTool then
				Core.CurrentTool = nil
			end
		end))
		refreshProfile()
	end

	if LocalPlayer then
		trackConn(LocalPlayer.CharacterAdded:Connect(setupCharacter))
		if LocalPlayer.Character then
			setupCharacter(LocalPlayer.Character)
		end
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
				FloatingOpen.Visible, Main.Visible = false, true
			else
				Main.Visible = not Main.Visible
			end
			return
		end
		if gp then
			return
		end
		local skillMap = { [Enum.KeyCode.Z] = "Z", [Enum.KeyCode.X] = "X", [Enum.KeyCode.C] = "C", [Enum.KeyCode.V] = "V", [Enum.KeyCode.F] = "F" }
		if skillMap[inp.KeyCode] then
			Core.setCurrentSkillKey(skillMap[inp.KeyCode])
		end
		if inp.KeyCode == Enum.KeyCode.C then
			setCamlock(not Core.LockPlayer)
		elseif inp.KeyCode == Enum.KeyCode.G then
			setGunAutoFire(not PvPConfig.GunAutoFire)
		end
	end))

	pcall(function()
		Core.installHooks()
	end)
	_G.MMHubCombatCore = Core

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
			if PvPConfig.GunAutoFire then
				performGunAutoFire()
				task.wait(0.06)
			else
				task.wait(0.2)
			end
		end
	end))

	trackThread(task.spawn(function()
		while IsScriptRunning do
			if PvPConfig.AutoBuso or PvPConfig.AutoKen or PvPConfig.AutoV3 or PvPConfig.AutoV4 or PvPConfig.SoruCooldownReset then
				runAutoBuffs()
				task.wait(1.0)
			else
				task.wait(0.35)
			end
		end
	end))

	trackThread(task.spawn(function()
		local idx = 1
		while IsScriptRunning do
			if PvPConfig.AutoCombo and getEquippedTool() then
				local seq = PvPConfig.ComboIncludeV and { Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V }
					or { Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C }
				idx = ((idx - 1) % #seq) + 1
				sendSkillKey(seq[idx])
				idx += 1
				task.wait(math.max(PvPConfig.ComboDelay, 0.15))
			else
				task.wait(0.25)
			end
		end
	end))

	trackThread(task.spawn(function()
		while IsScriptRunning do
			if ClientTweaks.AntiAfkEnabled then
				pcall(function()
					if VirtualUser then
						VirtualUser:CaptureController()
					end
				end)
				task.wait(60)
			else
				task.wait(2)
			end
		end
	end))

	local lastTargetScanTick, lastStatsTick, fpsFrames, fpsAccum = 0, 0, 0, 0
	trackConn(RunService.RenderStepped:Connect(function(dt)
		if not IsScriptRunning then
			return
		end
		stepESP()
		if Main.Visible then
			stepWallpaper(dt)
		end

		Camera = Workspace.CurrentCamera or Camera
		local char = LocalPlayer and LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if ClientTweaks.NoCameraShakeEnabled and hum then
			pcall(function()
				hum.CameraOffset = Vector3.zero
			end)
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
				statsHudTop.TextColor3 = (fps >= 55) and Color3.fromRGB(110, 240, 165)
					or ((fps >= 30) and Color3.fromRGB(250, 200, 80) or Color3.fromRGB(255, 95, 95))
			end
			if PvPConfig.ShowLockHud or lockPage.Visible then
				refreshLockLabels()
			end
			if profilePage.Visible then
				refreshProfile()
			end
		end

		local lpHRP = getHRP(char)

		if Core.FOV.Visible and Core.AimMode == "FOV" then
			FovRing.Visible = true
			local diam = Core.FOV.Radius * 2
			FovRing.Size = UDim2.fromOffset(diam, diam)
			local center = Core.getFOVCenter()
			FovRing.Position = UDim2.fromOffset(center.X, center.Y)
		else
			FovRing.Visible = false
		end

		local anyActive = Core.PlayerAimEnabled or Core.NPCAimEnabled or Core.LockPlayer
		if not lpHRP or not anyActive then
			Core.CurrentTargetPart, Core.CurrentTargetRawPosition, Core.CurrentTargetPosition, Core.CurrentTargetCharacter = nil, nil, nil, nil
			_G.currentSilentAimTarget, _G.MMHubSilentAimTarget = nil, nil
			updateAimTracers(nil, lpHRP)
			statusLbl.Text = "Aimbot: OFF"
			return
		end

		if Core.LockPlayer then
			local lockedPl = Core.LockedTargetPlayer
			if not lockedPl or not isEnemy(lockedPl, Core.TeamCheck, false) or not isAlive(lockedPl.Character) then
				setCamlock(true)
				lockedPl = Core.LockedTargetPlayer
			end
			if lockedPl and isAlive(lockedPl.Character) then
				local tPart = getEntityPart(lockedPl.Character)
				if tPart then
					Core.CurrentTargetPart = tPart
					Core.CurrentTargetRawPosition = tPart.Position
					Core.CurrentTargetPosition = Core.predictPosition(tPart)
					Core.CurrentTargetCharacter = lockedPl.Character
					Core.CurrentTargetIsPlayer = true
					_G.currentSilentAimTarget, _G.MMHubSilentAimTarget = tPart, tPart
					if Camera then
						local camPos = Camera.CFrame.Position
						local aimPos = tPart.Position + Vector3.new(0, 1.5, 0)
						if (aimPos - camPos).Magnitude > 0.5 then
							Camera.CFrame = Camera.CFrame:Lerp(CFrame.lookAt(camPos, aimPos), math.clamp(PvPConfig.Smooth, 0.05, 1))
						end
					end
				end
			end
		else
			local activePl = Core.CurrentTargetCharacter and Players:GetPlayerFromCharacter(Core.CurrentTargetCharacter)
			local safeBlocked = activePl and Core.SafeZoneCheck and isInSafeZone(activePl)
			local stillValid = (not safeBlocked)
				and Core.CurrentTargetPart
				and Core.CurrentTargetPart.Parent
				and isAlive(Core.CurrentTargetCharacter)
				and ((Core.CurrentTargetPart.Position - lpHRP.Position).Magnitude <= (Core.MaxRange + 50))
			if not stillValid or (now - lastTargetScanTick) >= 0.08 then
				lastTargetScanTick = now
				local tPart, predPos, tChar = nil, nil, nil
				if Core.PlayerAimEnabled then
					tPart, predPos, tChar = resolvePlayerTarget(lpHRP)
					if tPart then
						Core.CurrentTargetIsPlayer = true
					end
				end
				if not tPart and Core.NPCAimEnabled then
					tPart, predPos, tChar = resolveNPCTarget(lpHRP)
					if tPart then
						Core.CurrentTargetIsPlayer = false
					end
				end
				Core.CurrentTargetPart = tPart
				Core.CurrentTargetRawPosition = tPart and tPart.Position or nil
				Core.CurrentTargetPosition = predPos
				Core.CurrentTargetCharacter = tChar
				_G.currentSilentAimTarget, _G.MMHubSilentAimTarget = tPart, tPart
			elseif Core.CurrentTargetPart then
				Core.CurrentTargetRawPosition = Core.CurrentTargetPart.Position
				Core.CurrentTargetPosition = Core.predictPosition(Core.CurrentTargetPart)
			end
		end

		updateAimTracers(Core.CurrentTargetPart, lpHRP)
		statusLbl.Text = (Core.CurrentTargetPart and Core.CurrentTargetCharacter)
			and string.format("Target: %s (%s)", Core.CurrentTargetCharacter.Name, Core.AimMode)
			or "Target: None in range"

		if PvPConfig.AntiStun and char and hum then
			if hum.PlatformStand then
				hum.PlatformStand = false
			end
			if hum.Sit then
				hum.Sit = false
			end
			hum.AutoRotate = true
		end
	end))

	SelectTab("Home")
	UpdateThemeColors()
	refreshProfile()
	refreshLockLabels()
	Main.Visible = true
	print("[M_M-HUB] Ready")
end

local ok, err = xpcall(startMMHub, debug.traceback)
if not ok then
	warn("[M_M-HUB] Startup caught error:\n" .. tostring(err))
end

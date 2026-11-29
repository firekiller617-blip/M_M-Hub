-- M_M-HUB + Aimbot Core + Fixed Fast Attack + Full ESP + Client Tweaks + PvP + Macro + Themes
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Stats = game:GetService("Stats")
local Lighting = game:GetService("Lighting")

local VirtualInputManager = select(2, pcall(function()
	return game:GetService("VirtualInputManager")
end))

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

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
if not parentGui and LocalPlayer then
	pcall(function()
		parentGui = LocalPlayer:WaitForChild("PlayerGui", 5)
	end)
end

pcall(function()
	local target = parentGui or (LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui"))
	if target then
		for _, old in ipairs(target:GetChildren()) do
			if old.Name:find("MMHub_") or old.Name:find("DarlingX") or old.Name:find("DarlingHub_") or old.Name:find("DarlingPvPESPOverlay") then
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
-- THEMES & SHARED TOGGLE SYNC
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
local TOGGLE_GROUPS = {}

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

local function SyncToggleGroup(groupKey, state, runCb)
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

-- ============================================================
-- AIMBOT CORE
-- ============================================================
local Core = {
	PlayerAimEnabled = false,
	NPCAimEnabled = false,
	TeamCheck = false,

	AimMode = "360",
	TargetPriority = "Nearest",
	TargetPart = "HumanoidRootPart",
	TargetHitbox = "HumanoidRootPart",
	MaxRange = 1000,
	PredictionEnabled = true,
	PredictionAmount = 0.12,

	FOV = {
		Visible = false,
		Radius = 120,
		Mode = "Center",
		Thickness = 1.6,
	},

	Tracers = {
		Visible = false,
		Origin = "Player",
		Type = "Both",
		Thickness = 1.6,
	},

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
	LastVelocity = nil,
	LastDirection = nil,
}

local SKILL_KEYS = { "Z", "X", "C", "V", "F", "TAP" }

function Core.getToolCategory(tool)
	if not tool or not tool:IsA("Tool") then
		return "Melee"
	end
	local tipMatch = nil
	pcall(function()
		local tip = string.lower(tool.ToolTip or "")
		if string.find(tip, "melee") then
			tipMatch = "Melee"
		elseif string.find(tip, "sword") then
			tipMatch = "Sword"
		elseif string.find(tip, "fruit") then
			tipMatch = "Fruit"
		elseif string.find(tip, "gun") then
			tipMatch = "Gun"
		end
	end)
	if tipMatch then
		return tipMatch
	end

	local name = string.lower(tool.Name)
	for _, g in ipairs({ "guitar", "rifle", "cannon", "gun", "slingshot", "kabucha", "bow" }) do
		if string.find(name, g) then
			return "Gun"
		end
	end
	for _, m in ipairs({ "claw", "godhuman", "superhuman", "talon", "step", "karate", "breath", "kung fu", "combat", "fist", "sanguine" }) do
		if string.find(name, m) then
			return "Melee"
		end
	end
	if tool.ToolTip == "Blox Fruit" or string.find(name, "fruit") or string.find(name, "-") then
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
	if (key == "V" or key == "F" or key == "TAP") and Core.BlacklistedKeys.Fruit and Core.BlacklistedKeys.Fruit[key] == true then
		return true
	end
	return false
end

function Core.isPlayerBlacklisted(player)
	if not player then
		return false
	end
	if _G.MMHubBlacklistedPlayers and (_G.MMHubBlacklistedPlayers[player.UserId] == true or _G.MMHubBlacklistedPlayers[player.Name] == true) then
		return true
	end
	return false
end

local function isAlive(char)
	if not char then
		return false
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

local function getEntityPart(char)
	if not char then
		return nil
	end
	local prefPart = Core.TargetHitbox or Core.TargetPart or "HumanoidRootPart"
	return char:FindFirstChild(prefPart)
		or char:FindFirstChild("HumanoidRootPart")
		or char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("Torso")
		or char:FindFirstChild("Head")
		or char:FindFirstChildWhichIsA("BasePart")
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

local function isSilentAimAlly(player)
	if not player then
		return false
	end
	local main = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui") and LocalPlayer.PlayerGui:FindFirstChild("Main")
	local frame = main and main:FindFirstChild("Allies")
		and main.Allies:FindFirstChild("Container")
		and main.Allies.Container:FindFirstChild("Allies")
		and main.Allies.Container.Allies:FindFirstChild("ScrollingFrame")
		and main.Allies.Container.Allies.ScrollingFrame:FindFirstChild("Frame")
	return frame and frame:FindFirstChild(player.Name) ~= nil
end

local function isEnemy(targetPlayer)
	if not targetPlayer or targetPlayer == LocalPlayer then
		return false
	end
	if Core.isPlayerBlacklisted(targetPlayer) or isSilentAimAlly(targetPlayer) then
		return false
	end
	local myTeam = LocalPlayer and LocalPlayer.Team
	local targetTeam = targetPlayer.Team
	if Core.TeamCheck and myTeam and targetTeam and myTeam == targetTeam then
		return false
	end
	if myTeam and targetTeam and myTeam.Name == "Marines" and targetTeam.Name == "Marines" then
		return false
	end
	return true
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

function Core.getFOVRadius()
	return Core.FOV.Radius or 120
end

local function isSwordTool()
	return (Core.CurrentToolCategory == "Sword")
		or (Core.CurrentTool and (string.find(Core.CurrentTool.Name, "Sword") or string.find(Core.CurrentTool.Name, "Buddy")))
end

function Core.predictPosition(targetPart)
	if not targetPart then
		return nil
	end
	local char = targetPart.Parent
	if not isAlive(char) then
		return targetPart.Position
	end
	if isSwordTool() then
		return targetPart.Position
	end
	if Core.PredictionEnabled == false then
		return targetPart.Position
	end

	local hrp = char:FindFirstChild("HumanoidRootPart") or targetPart
	local vel = hrp.AssemblyLinearVelocity or hrp.Velocity or Vector3.zero
	local speed = vel.Magnitude

	if speed < 4 then
		Core.LastVelocity = nil
		Core.LastDirection = nil
		return targetPart.Position
	end

	local currentDir = vel.Unit
	if Core.LastDirection and Core.LastDirection:Dot(currentDir) < 0.65 then
		Core.LastVelocity = nil
		Core.LastDirection = nil
		return targetPart.Position
	end

	Core.LastDirection = currentDir
	Core.LastVelocity = vel

	local ping = 0
	pcall(function()
		local serverStats = Stats.Network:FindFirstChild("ServerStatsItem")
		if serverStats and serverStats:FindFirstChild("Data Ping") then
			ping = serverStats["Data Ping"]:GetValue() / 1000
		end
	end)
	ping = math.clamp(ping, 0, 0.25)

	local factor = (Core.PredictionAmount or 0.12) + ping
	if speed > 100 then
		factor = math.min(factor, 0.14)
	end

	return targetPart.Position + (vel * factor)
end

local function resolvePlayerTarget(lpHRP)
	if not lpHRP then
		return nil, nil, nil
	end
	Camera = Workspace.CurrentCamera or Camera
	local maxRange = Core.MaxRange or 1000
	local aimMode = Core.AimMode or "360"
	local fovCenter = Core.getFOVCenter()
	local fovRadius = Core.getFOVRadius()
	local priority = Core.TargetPriority or "Nearest"
	local myPos = lpHRP.Position

	if Core.SelectedPlayer and Core.SelectedPlayer ~= LocalPlayer and Core.SelectedPlayer.Character and isAlive(Core.SelectedPlayer.Character) then
		local part = getEntityPart(Core.SelectedPlayer.Character)
		if part and (part.Position - myPos).Magnitude <= maxRange then
			return part, Core.predictPosition(part), Core.SelectedPlayer.Character
		end
	end

	if Core.LockPlayer and Core.LockedTargetPlayer and Core.LockedTargetPlayer ~= LocalPlayer
		and Core.LockedTargetPlayer.Character and isAlive(Core.LockedTargetPlayer.Character)
		and not Core.isPlayerBlacklisted(Core.LockedTargetPlayer) then
		local part = getEntityPart(Core.LockedTargetPlayer.Character)
		if part and (part.Position - myPos).Magnitude <= maxRange then
			return part, Core.predictPosition(part), Core.LockedTargetPlayer.Character
		else
			Core.LockedTargetPlayer = nil
		end
	end

	local bestPart, bestScore, bestChar, bestPlayer = nil, math.huge, nil, nil
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl ~= LocalPlayer and isEnemy(pl) and pl.Character and isAlive(pl.Character) then
			local part = getEntityPart(pl.Character)
			if part then
				local worldDist = (part.Position - myPos).Magnitude
				if worldDist <= maxRange then
					local allowed = false
					local distScore = worldDist

					if aimMode == "FOV" and Camera then
						local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
						if onScreen and screenPos.Z > 0 then
							local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - fovCenter).Magnitude
							if screenDist <= fovRadius then
								allowed = true
								distScore = screenDist
							end
						end
					elseif aimMode == "180" then
						local dir = (part.Position - myPos).Unit
						if lpHRP.CFrame.LookVector:Dot(dir) >= 0 then
							allowed = true
						end
					else
						allowed = true
					end

					if allowed then
						local score = distScore
						if priority == "Low HP" then
							local hum = pl.Character:FindFirstChildOfClass("Humanoid")
							score = hum and hum.Health or distScore
						elseif priority == "Looking At Me" then
							local plHRP = getHRP(pl.Character)
							if plHRP then
								local toMe = (myPos - plHRP.Position).Unit
								score = 1 - plHRP.CFrame.LookVector:Dot(toMe)
							end
						end

						if score < bestScore then
							bestScore = score
							bestPart = part
							bestChar = pl.Character
							bestPlayer = pl
						end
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
	Camera = Workspace.CurrentCamera or Camera
	local maxRange = Core.MaxRange or 1000
	local aimMode = Core.AimMode or "360"
	local fovCenter = Core.getFOVCenter()
	local fovRadius = Core.getFOVRadius()
	local myPos = lpHRP.Position

	local function isAttackableEnemy(entity)
		if not entity or not entity:IsA("Model") then
			return false
		end
		if Players:GetPlayerFromCharacter(entity) or not isAlive(entity) then
			return false
		end
		if entity:FindFirstChildWhichIsA("Dialog") or entity:FindFirstChildWhichIsA("ClickDetector") then
			return false
		end
		if entity:FindFirstChild("Quest") or entity:FindFirstChild("QuestGiver") or entity:FindFirstChild("Dialogue") then
			return false
		end
		local name = string.lower(entity.Name)
		for _, kw in ipairs({ "quest", "dealer", "shop", "spawn", "trainer", "boat", "blacksmith", "recruiter", "hunter", "luxury", "garrick" }) do
			if string.find(name, kw) then
				return false
			end
		end
		return true
	end

	local closestPart, shortestDist, targetChar = nil, math.huge, nil
	local function checkEntity(entity)
		if isAttackableEnemy(entity) then
			local part = getEntityPart(entity)
			if part then
				local worldDist = (part.Position - myPos).Magnitude
				if worldDist <= maxRange then
					if aimMode == "FOV" and Camera then
						local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
						if onScreen and screenPos.Z > 0 then
							local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - fovCenter).Magnitude
							if screenDist <= fovRadius and screenDist < shortestDist then
								shortestDist = screenDist
								closestPart = part
								targetChar = entity
							end
						end
					elseif aimMode == "180" then
						local dir = (part.Position - myPos).Unit
						if lpHRP.CFrame.LookVector:Dot(dir) >= 0 and worldDist < shortestDist then
							shortestDist = worldDist
							closestPart = part
							targetChar = entity
						end
					else
						if worldDist < shortestDist then
							shortestDist = worldDist
							closestPart = part
							targetChar = entity
						end
					end
				end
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
	if not targetPos then
		return
	end
	local now = os.clock()
	if (now - lastFaceTargetTick) < 0.1 then
		return
	end
	lastFaceTargetTick = now
	pcall(function()
		local char = LocalPlayer and LocalPlayer.Character
		local hrp = char and getHRP(char)
		if not hrp or not hrp.Parent then
			return
		end
		local currentPos = hrp.Position
		local diff = Vector3.new(targetPos.X, currentPos.Y, targetPos.Z) - currentPos
		if diff.Magnitude < 0.5 then
			return
		end
		local look = diff.Unit
		if look.X == look.X and look.Z == look.Z then
			hrp.CFrame = CFrame.lookAt(currentPos, currentPos + look, Vector3.new(0, 1, 0))
		end
	end)
end

function Core.setCurrentSkillKey(key)
	Core.CurrentSkillKey = key
	Core.LastSkillTime = os.clock()

	if (Core.PlayerAimEnabled or Core.NPCAimEnabled) and Core.CurrentTargetPart then
		local targetPart = Core.CurrentTargetPart
		if targetPart and not Core.isKeyBlacklisted(Core.CurrentToolCategory, key) then
			task.spawn(function()
				Core.faceTarget(targetPart.Position)
			end)
		end
	end

	task.spawn(function()
		local capturedTime = Core.LastSkillTime
		task.wait(1.5)
		if Core.LastSkillTime == capturedTime and Core.CurrentSkillKey == key then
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
	local tp = (isSwordTool() and Core.CurrentTargetRawPosition)
		or (target and target.Position)
		or Core.CurrentTargetPosition
		or Core.CurrentTargetRawPosition
	return target, tp
end

function Core.installHooks()
	if Core.IsHooked then
		return
	end
	Core.IsHooked = true

	local mouse = LocalPlayer and LocalPlayer:GetMouse()
	if mouse and type(hookmetamethod) == "function" then
		pcall(function()
			local oldIndex
			oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
				if not IsScriptRunning or self ~= mouse or (checkcaller and checkcaller()) then
					return oldIndex(self, key)
				end
				if key ~= "Hit" and key ~= "Target" and key ~= "UnitRay" and key ~= "Origin" and key ~= "Direction" then
					return oldIndex(self, key)
				end
				if Core.LockPlayer or Core.PlayerAimEnabled or Core.NPCAimEnabled then
					local activeKey = Core.CurrentSkillKey
					if activeKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey) then
						return oldIndex(self, key)
					end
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

	local function hookMouseModule()
		local mouseModInstance = ReplicatedStorage:FindFirstChild("Mouse")
		if not mouseModInstance then
			pcall(function()
				mouseModInstance = ReplicatedStorage:WaitForChild("Mouse", 2)
			end)
		end
		if mouseModInstance and type(getrawmetatable) == "function" then
			local ok, mouseMod = pcall(require, mouseModInstance)
			if ok and typeof(mouseMod) == "table" then
				pcall(function()
					local realStore = { Hit = rawget(mouseMod, "Hit"), Target = rawget(mouseMod, "Target") }
					local mmt = getrawmetatable(mouseMod) or {}
					pcall(setreadonly, mmt, false)
					rawset(mouseMod, "Hit", nil)
					rawset(mouseMod, "Target", nil)
					mmt.__index = function(_, key)
						if IsScriptRunning and (Core.PlayerAimEnabled or Core.NPCAimEnabled or Core.LockPlayer) then
							local activeKey = Core.CurrentSkillKey
							if not (activeKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey)) then
								local target, tp = getSilentAimPos()
								if target and tp then
									if key == "Hit" then
										return CFrame.new(tp)
									end
									if key == "Target" then
										return target
									end
								end
							end
						end
						return realStore[key]
					end
					mmt.__newindex = function(self, key, value)
						if key == "Hit" or key == "Target" then
							realStore[key] = value
						else
							rawset(self, key, value)
						end
					end
					setmetatable(mouseMod, mmt)
					pcall(setreadonly, mmt, true)
				end)
			end
		end
	end
	hookMouseModule()
	task.spawn(function()
		task.wait(1)
		if IsScriptRunning then
			hookMouseModule()
		end
	end)

	if type(hookmetamethod) == "function" and type(getnamecallmethod) == "function" then
		pcall(function()
			local oldNamecall
			oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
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
				local isBlacklisted = activeKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey)

				if not isBlacklisted and (Core.LockPlayer or Core.PlayerAimEnabled or Core.NPCAimEnabled) and Core.CurrentTargetPart then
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

				return oldNamecall(self, unpack(args))
			end))
		end)
	end
end

-- ============================================================
-- PVP ESP MODULE (FROM esp.lua)
-- ============================================================
local ESP = {
	Enabled = false,
	Style = "2D Boxes", -- "2D Boxes" or "Overhead Billboard"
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
	local gui = Instance.new("ScreenGui")
	gui.Name = "MMHub_PvPESPOverlay"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 2147480000
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	if syn and syn.protect_gui then
		pcall(syn.protect_gui, gui)
	end
	gui.Parent = parentGui
	ESPOverlayGui = gui
	return gui
end

local function getTeamInfo(player)
	local team = player.Team and player.Team.Name or "Neutral"
	local color = Color3.fromRGB(255, 255, 255)
	if team:find("Pirate") then
		color = Color3.fromRGB(245, 60, 60)
	elseif team:find("Marine") then
		color = Color3.fromRGB(60, 140, 255)
	end
	return team, color
end

local function getPlayerData(player)
	local level, fruit, bounty = "--", "None", 0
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
				bounty = b.Value
			end
		end
	end)
	return level, fruit, bounty
end

local function cleanupESPEntry(entry)
	if not entry then
		return
	end
	if entry.Highlight then
		pcall(function()
			entry.Highlight:Destroy()
		end)
	end
	if entry.Container then
		pcall(function()
			entry.Container:Destroy()
		end)
	end
	if entry.Billboard then
		pcall(function()
			entry.Billboard:Destroy()
		end)
	end
	if entry.TracerLine then
		pcall(function()
			entry.TracerLine:Destroy()
		end)
	end
end

local function createESPEntry(player)
	local overlay = getESPOverlayGui()
	if not overlay then
		return nil
	end

	local container = Instance.new("Frame", overlay)
	container.Name = "PlayerESPContainer"
	container.BackgroundTransparency = 1
	container.BorderSizePixel = 0
	container.Visible = false

	local boxOutline = Instance.new("Frame", container)
	boxOutline.Name = "BoxOutline"
	boxOutline.BackgroundTransparency = 1
	boxOutline.BorderSizePixel = 0
	boxOutline.Size = UDim2.fromScale(1, 1)
	boxOutline.Visible = false

	local strokeOut = Instance.new("UIStroke", boxOutline)
	strokeOut.Color = Color3.fromRGB(0, 0, 0)
	strokeOut.Thickness = 2.0
	strokeOut.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local box = Instance.new("Frame", boxOutline)
	box.Name = "Box"
	box.BackgroundTransparency = 1
	box.BorderSizePixel = 0
	box.Size = UDim2.fromScale(1, 1)

	local strokeIn = Instance.new("UIStroke", box)
	strokeIn.Color = ESP.BoxColor
	strokeIn.Thickness = 1.0
	strokeIn.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local hpBg = Instance.new("Frame", container)
	hpBg.Name = "HPBg"
	hpBg.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	hpBg.BorderSizePixel = 0
	hpBg.Size = UDim2.new(0, 3, 1, 0)
	hpBg.Position = UDim2.new(0, -6, 0, 0)

	local hpFill = Instance.new("Frame", hpBg)
	hpFill.Name = "HPFill"
	hpFill.BackgroundColor3 = Color3.fromRGB(16, 215, 135)
	hpFill.BorderSizePixel = 0
	hpFill.Size = UDim2.new(1, 0, 1, 0)
	hpFill.AnchorPoint = Vector2.new(0, 1)
	hpFill.Position = UDim2.new(0, 0, 1, 0)

	local nameLbl = Instance.new("TextLabel", container)
	nameLbl.Name = "NameLabel"
	nameLbl.BackgroundTransparency = 1
	nameLbl.Size = UDim2.new(1, 0, 0, 14)
	nameLbl.Position = UDim2.new(0, 0, 0, -16)
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextSize = ESP.TextSize
	nameLbl.TextColor3 = ESP.NameColor
	nameLbl.TextStrokeTransparency = 0
	nameLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	nameLbl.Text = player.DisplayName

	local infoLbl = Instance.new("TextLabel", container)
	infoLbl.Name = "InfoLabel"
	infoLbl.BackgroundTransparency = 1
	infoLbl.Size = UDim2.new(1, 0, 0, 13)
	infoLbl.Position = UDim2.new(0, 0, 1, 2)
	infoLbl.Font = Enum.Font.Gotham
	infoLbl.TextSize = math.max(ESP.TextSize - 2, 9)
	infoLbl.TextColor3 = Color3.fromRGB(220, 220, 220)
	infoLbl.TextStrokeTransparency = 0
	infoLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)

	local bbg = Instance.new("BillboardGui")
	bbg.Name = "MMHubOverheadESP"
	bbg.Size = UDim2.new(0, 240, 0, 70)
	bbg.StudsOffset = Vector3.new(0, 3.2, 0)
	bbg.AlwaysOnTop = true
	bbg.MaxDistance = math.huge
	bbg.LightInfluence = 0
	bbg.Enabled = false
	bbg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local bLbl = Instance.new("TextLabel", bbg)
	bLbl.Size = UDim2.fromScale(1, 1)
	bLbl.BackgroundTransparency = 1
	bLbl.Font = Enum.Font.GothamBold
	bLbl.TextSize = ESP.TextSize
	bLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	bLbl.TextStrokeTransparency = 0
	bLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	bLbl.RichText = true
	bLbl.TextYAlignment = Enum.TextYAlignment.Bottom

	local tracer = Instance.new("Frame", overlay)
	tracer.Name = "Tracer"
	tracer.BorderSizePixel = 0
	tracer.BackgroundColor3 = ESP.TracerColor
	tracer.BackgroundTransparency = 0.2
	tracer.AnchorPoint = Vector2.new(0.5, 0.5)
	tracer.Visible = false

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
		return true
	end

	local myHRP = LocalPlayer and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	local dist = myHRP and math.floor((hrp.Position - myHRP.Position).Magnitude) or 0
	local maxHp = math.max(hum.MaxHealth, 1)
	local hpPct = math.clamp(hum.Health / maxHp, 0, 1)
	local level, fruit, bounty = getPlayerData(player)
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
				hl.Name = "MMHubChams"
				hl.FillColor = ESP.ChamsColor
				hl.FillTransparency = 0.4
				hl.OutlineColor = Color3.fromRGB(255, 255, 255)
				hl.OutlineTransparency = 0.1
				hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				hl.Adornee = char
				hl.Parent = char
				entry.Highlight = hl
			end)
		else
			pcall(function()
				entry.Highlight.FillColor = ESP.ChamsColor
				entry.Highlight.Enabled = true
			end)
		end
	elseif entry.Highlight then
		pcall(function()
			entry.Highlight.Enabled = false
		end)
	end

	local bountyStr = (bounty >= 1000000) and (math.floor(bounty / 1000000) .. "M") or (math.floor(bounty / 1000) .. "K")

	if ESP.Style == "Overhead Billboard" then
		if entry.Container then
			entry.Container.Visible = false
		end
		if entry.BoxOutline then
			entry.BoxOutline.Visible = false
		end

		local parentTarget = head or hrp
		pcall(function()
			if entry.Billboard.Adornee ~= parentTarget then
				entry.Billboard.Adornee = parentTarget
				entry.Billboard.Parent = parentTarget
			end
		end)

		local pvpState = (player:GetAttribute("PvpDisabled") == true) and "[PVP OFF]" or "[PVP ON]"
		local textParts = {}
		if ESP.Names then
			local nStr = string.format("[%s] %s", team, player.DisplayName)
			if ESP.Level then
				nStr = nStr .. string.format(" [Lv.%s]", level)
			end
			table.insert(textParts, nStr)
		end
		if ESP.PvPStatus then
			table.insert(textParts, pvpState)
		end
		if ESP.Tool then
			local heldTool = char:FindFirstChildOfClass("Tool")
			if heldTool then
				table.insert(textParts, "Tool: " .. heldTool.Name)
			end
		end
		if ESP.Fruit and fruit ~= "None" then
			table.insert(textParts, "Fruit: " .. fruit)
		end
		if ESP.Bounty and bounty > 0 then
			table.insert(textParts, "Bounty: " .. bountyStr)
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
			table.insert(textParts, sub)
		end

		entry.BillLabel.Text = table.concat(textParts, "\n")
		entry.BillLabel.TextColor3 = teamCol
		entry.BillLabel.TextSize = ESP.TextSize
		entry.Billboard.Enabled = true
	else
		if entry.Billboard then
			entry.Billboard.Enabled = false
		end
		local cam = Workspace.CurrentCamera
		if not cam then
			return true
		end

		local hrpPos, onScreen = cam:WorldToViewportPoint(hrp.Position)
		if not onScreen or hrpPos.Z <= 0 then
			if entry.Container then
				entry.Container.Visible = false
			end
			if entry.BoxOutline then
				entry.BoxOutline.Visible = false
			end
			if entry.TracerLine then
				entry.TracerLine.Visible = false
			end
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
			if hpPct > 0.5 then
				entry.HealthBar.BackgroundColor3 = Color3.fromRGB(16, 215, 135)
			elseif hpPct > 0.25 then
				entry.HealthBar.BackgroundColor3 = Color3.fromRGB(245, 180, 20)
			else
				entry.HealthBar.BackgroundColor3 = Color3.fromRGB(245, 60, 60)
			end
		end

		entry.NameLabel.Visible = ESP.Names
		if ESP.Names then
			local nStr = player.DisplayName
			if ESP.Level then
				nStr = nStr .. string.format(" [Lv.%s]", level)
			end
			entry.NameLabel.Text = nStr
			entry.NameLabel.TextColor3 = ESP.NameColor
			entry.NameLabel.TextSize = ESP.TextSize
		end

		entry.InfoLabel.Visible = (ESP.Distance or ESP.Fruit or ESP.Tool or ESP.Bounty)
		if entry.InfoLabel.Visible then
			local infoParts = {}
			if ESP.Distance then
				table.insert(infoParts, dist .. " studs")
			end
			if ESP.Tool then
				local heldTool = char:FindFirstChildOfClass("Tool")
				if heldTool then
					table.insert(infoParts, heldTool.Name)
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
			local target = Vector2.new(hrpPos.X, hrpPos.Y)
			local delta = target - origin
			entry.TracerLine.Position = UDim2.fromOffset(origin.X + delta.X / 2, origin.Y + delta.Y / 2)
			entry.TracerLine.Size = UDim2.fromOffset(delta.Magnitude, 1.5)
			entry.TracerLine.Rotation = math.deg(math.atan2(delta.Y, delta.X))
			entry.TracerLine.BackgroundColor3 = ESP.TracerColor
			entry.TracerLine.Visible = true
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
			local entry = ESP.Cache[p]
			if not entry then
				entry = createESPEntry(p)
				if entry then
					ESP.Cache[p] = entry
				end
			end
			if entry then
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
end))

-- ============================================================
-- CLIENT TWEAKS (FROM client_tweaks.lua)
-- ============================================================
local ClientTweaks = {
	FFlags1Enabled = false,
	NoAnimEnabled = false,
	FFlagsAddedConn = nil,
	FFlagsThread = nil,
	NoAnimConn = nil,
}

local function getExecutorFunc(name)
	if typeof(rawget) == "function" and rawget(_G, name) then
		return _G[name]
	end
	if typeof(getgenv) == "function" and getgenv()[name] then
		return getgenv()[name]
	end
	return nil
end

local function isCharacterPart(obj)
	local char = LocalPlayer and LocalPlayer.Character
	if char and obj:IsDescendantOf(char) then
		return true
	end
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		if c and obj:IsDescendantOf(c) then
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
			obj.Material = Enum.Material.SmoothPlastic
			obj.Reflectance = 0
			obj.CastShadow = false
		elseif obj:IsA("Decal") or obj:IsA("Texture") then
			obj.Transparency = 1
		elseif obj:IsA("ParticleEmitter") then
			obj.Rate = math.min(obj.Rate, 1)
			obj.Speed = NumberRange.new(0)
		elseif obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
			obj.Enabled = false
		elseif obj:IsA("Trail") or obj:IsA("Beam") then
			if obj.Name ~= "MMHub_TracerBeam" then
				obj.Enabled = false
			end
		end
	end)
end

local function clearAtmosphere()
	pcall(function()
		Lighting.FogStart = 0
		Lighting.FogEnd = 1e5
		Lighting.Brightness = 1
		Lighting.GlobalShadows = false
		for _, effect in ipairs(Lighting:GetDescendants()) do
			if effect:IsA("Atmosphere") then
				effect.Density = 0
				effect.Haze = 0
				effect.Glare = 0
				effect.Offset = 0
			elseif effect:IsA("BlurEffect") then
				effect.Size = 0
			elseif effect:IsA("BloomEffect") then
				effect.Intensity = 0
				effect.Size = 0
				effect.Threshold = 1
			elseif effect:IsA("DepthOfFieldEffect") then
				effect.InFocusRadius = 1e5
			elseif effect:IsA("SunRaysEffect") then
				effect.Intensity = 0
			elseif effect:IsA("ColorCorrectionEffect") then
				effect.Brightness = 0
				effect.Contrast = 0
				effect.Saturation = 0
			end
		end
	end)
end

local DEBRIS_SIZE = 2
local function handleDebris(obj)
	if not obj:IsA("BasePart") or obj.Anchored or isCharacterPart(obj) then
		return
	end
	local size = obj.Size
	if size.X < DEBRIS_SIZE and size.Y < DEBRIS_SIZE and size.Z < DEBRIS_SIZE then
		pcall(function()
			obj.Transparency = 1
			obj.CanCollide = false
		end)
	end
end

function ClientTweaks.SetFFlags1(state)
	local target = (state == true)
	if ClientTweaks.FFlags1Enabled == target then
		return
	end
	ClientTweaks.FFlags1Enabled = target

	if target then
		pcall(function()
			local setfps = (type(setfpscap) == "function" and setfpscap) or getExecutorFunc("setfpscap")
			if setfps then
				pcall(setfps, 120)
			end
		end)
		pcall(function()
			local sff = (type(setfflag) == "function" and setfflag) or getExecutorFunc("setfflag")
			if sff then
				pcall(sff, "DFIntTaskSchedulerTargetFps", "120")
				pcall(sff, "FIntRenderShadowIntensity", "0")
				pcall(sff, "FFlagGlobalWindRendering", "False")
				pcall(sff, "FIntFRMMinGrassDistance", "0")
				pcall(sff, "FIntFRMMaxGrassDistance", "0")
				pcall(sff, "FFlagDebugGraphicsDisableDirect3D11", "False")
			end
		end)
		pcall(function()
			settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
			settings().Physics.PhysicsEnvironmentalThrottle = Enum.EnviromentalPhysicsThrottle.Disabled
		end)
		pcall(function()
			local userSettings = UserSettings():GetService("UserGameSettings")
			if userSettings then
				userSettings.SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel1
			end
		end)
		local terrain = Workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			pcall(function()
				terrain.WaterWaveSize = 0
				terrain.WaterWaveSpeed = 0
				terrain.WaterReflectance = 0
				terrain.WaterTransparency = 0
			end)
		end
		clearAtmosphere()
		for _, v in ipairs(Workspace:GetDescendants()) do
			optimizePart(v)
			handleDebris(v)
		end
		if not ClientTweaks.FFlagsAddedConn then
			ClientTweaks.FFlagsAddedConn = Workspace.DescendantAdded:Connect(function(v)
				if not ClientTweaks.FFlags1Enabled then
					return
				end
				RunService.Heartbeat:Wait()
				optimizePart(v)
				handleDebris(v)
			end)
		end
		if not ClientTweaks.FFlagsThread then
			ClientTweaks.FFlagsThread = task.spawn(function()
				while ClientTweaks.FFlags1Enabled and IsScriptRunning do
					clearAtmosphere()
					task.wait(2.5)
				end
				ClientTweaks.FFlagsThread = nil
			end)
		end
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
			Lighting.GlobalShadows = true
			Lighting.FogStart = 0
			Lighting.FogEnd = 100000
			Lighting.Brightness = 2
		end)
		local terrain = Workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			pcall(function()
				terrain.WaterWaveSize = 0.15
				terrain.WaterWaveSpeed = 10
				terrain.WaterReflectance = 0.05
				terrain.WaterTransparency = 1
			end)
		end
		pcall(function()
			settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic
			settings().Physics.PhysicsEnvironmentalThrottle = Enum.EnviromentalPhysicsThrottle.Default
		end)
		pcall(function()
			local userSettings = UserSettings():GetService("UserGameSettings")
			if userSettings then
				userSettings.SavedQualityLevel = Enum.SavedQualitySetting.Automatic
			end
		end)
		pcall(function()
			local setfps = (type(setfpscap) == "function" and setfpscap) or getExecutorFunc("setfpscap")
			if setfps then
				pcall(setfps, 60)
			end
		end)
	end
end

local ATTACK_KEYWORDS = { "attack", "slash", "punch", "m1", "combo", "hit", "tool", "ability", "skill", "kamehameha", "bullet", "gun", "sword", "melee", "fruit" }
local function isAttackAnim(track)
	local name = string.lower(track.Name)
	for _, kw in ipairs(ATTACK_KEYWORDS) do
		if string.find(name, kw) then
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
			local char = LocalPlayer and LocalPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not hum then
				return
			end
			hum.AutoRotate = true
			local animator = hum:FindFirstChildOfClass("Animator")
			if not animator then
				return
			end
			for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
				if not isAttackAnim(track) then
					pcall(function()
						track:Stop(0)
					end)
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
local FovGui = Instance.new("ScreenGui")
FovGui.Name = "MMHub_FOV"
FovGui.ResetOnSpawn = false
FovGui.IgnoreGuiInset = true
FovGui.DisplayOrder = 999999
FovGui.Parent = parentGui

local FovRing = Instance.new("Frame", FovGui)
FovRing.AnchorPoint = Vector2.new(0.5, 0.5)
FovRing.BackgroundTransparency = 1
FovRing.Visible = false
Instance.new("UICorner", FovRing).CornerRadius = UDim.new(1, 0)
local fovStroke = Instance.new("UIStroke", FovRing)
fovStroke.Thickness = 1.6
RegisterThemeStroke(fovStroke)

local TracerGui = Instance.new("ScreenGui")
TracerGui.Name = "MMHub_Tracers"
TracerGui.ResetOnSpawn = false
TracerGui.IgnoreGuiInset = true
TracerGui.DisplayOrder = 1000001
TracerGui.Parent = parentGui

local TracerLineFrame = Instance.new("Frame", TracerGui)
TracerLineFrame.AnchorPoint = Vector2.new(0.5, 0.5)
TracerLineFrame.BorderSizePixel = 0
TracerLineFrame.Visible = false
RegisterThemeFill(TracerLineFrame)

local tracerHolder = Instance.new("Part")
tracerHolder.Name = "MMHub_TracerHolder"
tracerHolder.Transparency = 1
tracerHolder.Anchored = true
tracerHolder.CanCollide = false
tracerHolder.CanTouch = false
tracerHolder.CanQuery = false
tracerHolder.Size = Vector3.new(1, 1, 1)
tracerHolder.Parent = Workspace

local att0 = Instance.new("Attachment", tracerHolder)
local att1 = Instance.new("Attachment", tracerHolder)
local tracerBeam = Instance.new("Beam", tracerHolder)
tracerBeam.Name = "MMHub_TracerBeam"
tracerBeam.Attachment0 = att0
tracerBeam.Attachment1 = att1
tracerBeam.Width0 = 0.16
tracerBeam.Width1 = 0.16
tracerBeam.FaceCamera = true
tracerBeam.LightEmission = 1
tracerBeam.LightInfluence = 0
tracerBeam.Enabled = false

local function updateAimTracers(targetPart, lpHRP)
	if not Core.Tracers.Visible or not targetPart or not targetPart.Parent or not lpHRP then
		tracerBeam.Enabled = false
		TracerLineFrame.Visible = false
		return
	end

	local want3D = (Core.Tracers.Type == "3D Beam" or Core.Tracers.Type == "Both")
	local want2D = (Core.Tracers.Type == "2D Line" or Core.Tracers.Type == "Both")

	if want3D then
		att0.WorldPosition = lpHRP.Position
		att1.WorldPosition = targetPart.Position
		tracerBeam.Color = ColorSequence.new(CurrentAccent)
		tracerBeam.Enabled = true
	else
		tracerBeam.Enabled = false
	end

	if want2D and Camera then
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
			local toPos = Vector2.new(sPos.X, sPos.Y)
			local delta = toPos - fromPos
			TracerLineFrame.Size = UDim2.fromOffset(math.max(delta.Magnitude, 1), Core.Tracers.Thickness)
			TracerLineFrame.Position = UDim2.fromOffset((fromPos.X + toPos.X) / 2, (fromPos.Y + toPos.Y) / 2)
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
	Core.PlayerAimEnabled = false
	Core.NPCAimEnabled = false
	Core.LockPlayer = false
	disableESP()
	ClientTweaks.SetFFlags1(false)
	ClientTweaks.SetNoAnimations(false)
	tracerBeam.Enabled = false
	TracerLineFrame.Visible = false
	for _, c in ipairs(ActiveConnections) do
		pcall(function()
			c:Disconnect()
		end)
	end
	pcall(function()
		tracerHolder:Destroy()
	end)
	pcall(function()
		FovGui:Destroy()
	end)
	pcall(function()
		TracerGui:Destroy()
	end)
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
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType.Touch) then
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

local function AddToggle(parentCard, titleText, descText, defaultState, callback, syncKey)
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

	local function applyVisual(nextState)
		state = nextState == true
		SetActiveToggle(switch, state)
		TweenService:Create(switch, TweenInfo.new(0.16), {
			BackgroundColor3 = state and CurrentAccent or Color3.fromRGB(32, 28, 44),
		}):Play()
		TweenService:Create(knob, TweenInfo.new(0.16), {
			Position = state and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6),
		}):Play()
	end

	local key = syncKey or titleText
	if not TOGGLE_GROUPS[key] then
		TOGGLE_GROUPS[key] = { callback = callback }
	elseif callback and not TOGGLE_GROUPS[key].callback then
		TOGGLE_GROUPS[key].callback = callback
	end
	table.insert(TOGGLE_GROUPS[key], {
		applyVisual = applyVisual,
		set = function(nextState, runCb)
			SyncToggleGroup(key, nextState, runCb)
		end,
	})

	ConnectButton(row, function()
		SyncToggleGroup(key, not state, true)
	end)

	return {
		set = function(nextState, runCb)
			SyncToggleGroup(key, nextState, runCb)
		end,
		get = function()
			return state
		end,
	}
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
-- PVP COMBAT, BUFFS & FLOATING WIDGETS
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
}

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

local function setCamlock(state)
	if state then
		local lpHRP = getHRP(LocalPlayer and LocalPlayer.Character)
		local closestPlayer, closestDist = nil, PvPConfig.CamlockRange
		if lpHRP then
			for _, p in ipairs(Players:GetPlayers()) do
				if isEnemy(p) and p.Character and isAlive(p.Character) then
					local pHRP = getHRP(p.Character)
					if pHRP then
						local d = (pHRP.Position - lpHRP.Position).Magnitude
						if d < closestDist then
							closestDist = d
							closestPlayer = p
						end
					end
				end
			end
		end
		if closestPlayer then
			Core.LockPlayer = true
			Core.LockedTargetPlayer = closestPlayer
			LockFloat.Text = "LOCK: " .. tostring(closestPlayer.DisplayName or closestPlayer.Name)
		else
			Core.LockPlayer = false
			Core.LockedTargetPlayer = nil
			LockFloat.Text = "LOCK: NO TARGET"
		end
	else
		Core.LockPlayer = false
		Core.LockedTargetPlayer = nil
		LockFloat.Text = "LOCK: OFF"
	end
	SyncToggleGroup("Camlock", Core.LockPlayer, false)
end

local function setGunAutoFire(state)
	PvPConfig.GunAutoFire = state == true
	GunFloat.Text = PvPConfig.GunAutoFire and "GUN M1: ON" or "GUN M1: OFF"
	SyncToggleGroup("GunAutoFire", PvPConfig.GunAutoFire, false)
end

ConnectButton(LockFloat, function()
	setCamlock(not Core.LockPlayer)
end)
ConnectButton(GunFloat, function()
	setGunAutoFire(not PvPConfig.GunAutoFire)
end)

local function getEquippedTool()
	return LocalPlayer and LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
end

local function sendSkillKey(keyCode)
	if not keyCode or not VirtualInputManager then
		return
	end
	local nameMap = {
		[Enum.KeyCode.Z] = "Z",
		[Enum.KeyCode.X] = "X",
		[Enum.KeyCode.C] = "C",
		[Enum.KeyCode.V] = "V",
		[Enum.KeyCode.F] = "F",
	}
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
		if isEnemy(plr) and plr.Character and isAlive(plr.Character) then
			local head = plr.Character:FindFirstChild("Head") or getHRP(plr.Character)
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
			local head = mob:FindFirstChild("Head") or getHRP(mob)
			if head and (head.Position - root.Position).Magnitude <= maxDist then
				basePart = basePart or head
				table.insert(hits, { mob, head })
			end
		end
	end
	return basePart, hits
end

local function findNearestGunTargetPart()
	if Core.CurrentTargetPart and Core.CurrentTargetPart.Parent then
		return Core.CurrentTargetPart
	end
	local char = LocalPlayer and LocalPlayer.Character
	local root = getHRP(char)
	if not root then
		return nil
	end
	local bestPart, bestDist = nil, PvPConfig.GunRange
	for _, plr in ipairs(Players:GetPlayers()) do
		if isEnemy(plr) and plr.Character and isAlive(plr.Character) then
			local eRoot = getHRP(plr.Character)
			if eRoot then
				local d = (eRoot.Position - root.Position).Magnitude
				if d <= bestDist then
					bestDist = d
					bestPart = eRoot
				end
			end
		end
	end
	return bestPart
end

local function performFastAttack()
	if not IsScriptRunning or not PvPConfig.FastAttack then
		return
	end
	local tool = getEquippedTool()
	if not tool or tool.Parent ~= (LocalPlayer and LocalPlayer.Character) then
		return
	end
	local net = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
	local regAttack = net and (net:FindFirstChild("RE/RegisterAttack") or net:FindFirstChild("RegisterAttack"))
	local regHit = net and (net:FindFirstChild("RE/RegisterHit") or net:FindFirstChild("RegisterHit"))
	if tool.ToolTip ~= "Gun" then
		local basePart, hits = collectNearbyTargets(PvPConfig.AttackRange)
		if basePart and #hits > 0 and PvPConfig.FastAttack then
			if regAttack then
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
	if PvPConfig.FastAttack then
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
	local targetPart = findNearestGunTargetPart()
	if not targetPart then
		return
	end
	local aimPos = Core.CurrentTargetPosition or targetPart.Position
	local net = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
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
local aimPage = CreateTab("Aimbot", "Aimbot")
local espPage = CreateTab("ESP", "ESP")
local pvpPage = CreateTab("PvP", "PvP")
local macroPage = CreateTab("Macro", "Macro")
local tweakPage = CreateTab("Tweaks", "Tweaks")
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
	PvPConfig.FastAttack = v
end, "FastAttack")
AddToggle(homeCard, "Camlock", "Lock camera onto enemy", false, function(v)
	setCamlock(v)
end, "Camlock")
AddToggle(homeCard, "Player ESP", "Show player boxes & info", false, function(v)
	if v then
		ESP.Enabled = true
		stepESP()
	else
		disableESP()
	end
end, "PlayerESP")

-- Aimbot
local aimCard = CreateCard(aimPage, "Player & NPC Silent Aim")
AddToggle(aimCard, "Player Aimbot", "Silent aim onto enemy players", false, function(v)
	Core.PlayerAimEnabled = v
end)
AddToggle(aimCard, "NPC Aimbot", "Silent aim onto NPCs & bosses", false, function(v)
	Core.NPCAimEnabled = v
end)
AddToggle(aimCard, "Team Check", "Skip same team players", false, function(v)
	Core.TeamCheck = v
end)
AddChoice(aimCard, "Aim Mode", { "360", "180", "FOV" }, 1, function(v)
	Core.AimMode = v
end)
AddChoice(aimCard, "Priority", { "Nearest", "Low HP", "Looking At Me" }, 1, function(v)
	Core.TargetPriority = v
end)
AddChoice(aimCard, "Hitbox Part", { "HumanoidRootPart", "Head" }, 1, function(v)
	Core.TargetPart = v
	Core.TargetHitbox = v
end)
AddToggle(aimCard, "Velocity Prediction", "Predicts movement & ping (skips swords)", true, function(v)
	Core.PredictionEnabled = v
end)
AddSlider(aimCard, "Max Range", 100, 3000, Core.MaxRange, 50, function(v)
	Core.MaxRange = v
end)

local visualCard = CreateCard(aimPage, "FOV & Aim Tracers")
AddToggle(visualCard, "Show FOV Circle", "Displays in FOV mode", false, function(v)
	Core.FOV.Visible = v
end)
AddChoice(visualCard, "FOV Origin", { "Center", "Mouse" }, 1, function(v)
	Core.FOV.Mode = v
end)
AddSlider(visualCard, "FOV Radius", 30, 400, Core.FOV.Radius, 5, function(v)
	Core.FOV.Radius = v
end)
AddToggle(visualCard, "Show Aim Tracers", "Beam & 2D line to active target", false, function(v)
	Core.Tracers.Visible = v
end)
AddChoice(visualCard, "Tracer Type", { "Both", "3D Beam", "2D Line" }, 1, function(v)
	Core.Tracers.Type = v
end)
AddChoice(visualCard, "2D Tracer Origin", { "Player", "Center", "Bottom", "Mouse" }, 1, function(v)
	Core.Tracers.Origin = v
end)

local blCard = CreateCard(aimPage, "Skill Blacklist (Skip Aim Redirect)")
AddToggle(blCard, "Blacklist Fruit V", "Keeps V skill unredirected", false, function(v)
	Core.BlacklistedKeys.Fruit.V = v
end)
AddToggle(blCard, "Blacklist Fruit F", "Keeps F skill unredirected", false, function(v)
	Core.BlacklistedKeys.Fruit.F = v
end)
AddToggle(blCard, "Blacklist Melee C", "Keeps Melee C unredirected", false, function(v)
	Core.BlacklistedKeys.Melee.C = v
end)

-- ESP (From esp.lua)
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
end)
AddToggle(espMainCard, "Chams (Highlight)", "Always-on-top character highlight", false, function(v)
	ESP.Chams = v
end)
AddToggle(espMainCard, "ESP Tracers", "Bottom screen line to players", false, function(v)
	ESP.Tracers = v
end)

local espDataCard = CreateCard(espPage, "ESP Info Toggles")
AddToggle(espDataCard, "Boxes", nil, true, function(v)
	ESP.Boxes = v
end)
AddToggle(espDataCard, "Names & Level", nil, true, function(v)
	ESP.Names = v
	ESP.Level = v
end)
AddToggle(espDataCard, "Health Bar / HP%", nil, true, function(v)
	ESP.Health = v
end)
AddToggle(espDataCard, "Distance", nil, true, function(v)
	ESP.Distance = v
end)
AddToggle(espDataCard, "Equipped Tool", nil, true, function(v)
	ESP.Tool = v
end)
AddToggle(espDataCard, "Devil Fruit & Bounty", nil, true, function(v)
	ESP.Fruit = v
	ESP.Bounty = v
end)
AddToggle(espDataCard, "PvP Status (Billboard)", nil, true, function(v)
	ESP.PvPStatus = v
end)

-- PvP
local pvpLockCard = CreateCard(pvpPage, "Camlock & Gun")
AddToggle(pvpLockCard, "Camlock", "Toggle with Key C", false, function(v)
	setCamlock(v)
end, "Camlock")
AddToggle(pvpLockCard, "Camlock Floating Widget", nil, false, function(v)
	PvPConfig.CamlockWidget = v
	LockFloat.Visible = v
end)
AddSlider(pvpLockCard, "Camlock Range", 100, 1500, PvPConfig.CamlockRange, 25, function(v)
	PvPConfig.CamlockRange = v
end)
AddSlider(pvpLockCard, "Camlock Smooth %", 5, 100, math.floor(PvPConfig.Smooth * 100 + 0.5), 5, function(v)
	PvPConfig.Smooth = v / 100
end)
AddToggle(pvpLockCard, "Gun Auto-Fire (Key G)", "Fires equipped gun at target", false, function(v)
	setGunAutoFire(v)
end, "GunAutoFire")
AddToggle(pvpLockCard, "Gun Floating Widget", nil, false, function(v)
	PvPConfig.GunWidget = v
	GunFloat.Visible = v
end)
AddSlider(pvpLockCard, "Gun Target Range", 50, 1000, PvPConfig.GunRange, 25, function(v)
	PvPConfig.GunRange = v
end)

local pvpCombatCard = CreateCard(pvpPage, "Combat, Buffs & Tech")
AddToggle(pvpCombatCard, "Fast Attack", nil, false, function(v)
	PvPConfig.FastAttack = v
end, "FastAttack")
AddSlider(pvpCombatCard, "Fast Attack Range", 20, 200, PvPConfig.AttackRange, 5, function(v)
	PvPConfig.AttackRange = v
end)
AddSlider(pvpCombatCard, "Attack Delay (ms)", 50, 400, math.floor(PvPConfig.AttackDelay * 1000 + 0.5), 10, function(v)
	PvPConfig.AttackDelay = v / 1000
end)
AddToggle(pvpCombatCard, "Auto Buso Haki", nil, false, function(v)
	PvPConfig.AutoBuso = v
end)
AddToggle(pvpCombatCard, "Auto Ken (Observation)", nil, false, function(v)
	PvPConfig.AutoKen = v
end)
AddToggle(pvpCombatCard, "Auto Race V3", nil, false, function(v)
	PvPConfig.AutoV3 = v
end)
AddToggle(pvpCombatCard, "Auto Race V4", nil, false, function(v)
	PvPConfig.AutoV4 = v
end)
AddToggle(pvpCombatCard, "Flashstep Cooldown Reset", nil, false, function(v)
	PvPConfig.SoruCooldownReset = v
end)
AddToggle(pvpCombatCard, "Anti-Stun", nil, false, function(v)
	PvPConfig.AntiStun = v
end)

-- Macro
local macroCard = CreateCard(macroPage, "Skill Combo Sequence")
AddToggle(macroCard, "Include V Skill in Combo", "Cycles Z-X-C-V instead of Z-X-C", false, function(v)
	PvPConfig.ComboIncludeV = v
end)
AddSlider(macroCard, "Step Delay (ms)", 120, 800, math.floor(PvPConfig.ComboDelay * 1000 + 0.5), 20, function(v)
	PvPConfig.ComboDelay = v / 1000
end)
AddToggle(macroCard, "Auto Skill Combo Loop", nil, false, function(v)
	PvPConfig.AutoCombo = v
end)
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

-- Tweaks (From client_tweaks.lua)
local tweakCard = CreateCard(tweakPage, "Performance & Animation Fixes")
AddToggle(tweakCard, "FPS / FFlags Boost", "Lowers lighting, fog & effects for FPS", false, function(v)
	ClientTweaks.SetFFlags1(v)
end)
AddToggle(tweakCard, "No Animations", "Stops movement freeze & sideways anim bugs", false, function(v)
	ClientTweaks.SetNoAnimations(v)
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
-- CHARACTER, INPUT & RENDER LOOPS
-- ============================================================
local function setupCharacter(char)
	for _, c in ipairs(Core.CharConnections) do
		pcall(function()
			c:Disconnect()
		end)
	end
	Core.CharConnections = {}
	if not char then
		return
	end

	local function checkTool(child)
		if child:IsA("Tool") then
			Core.CurrentTool = child
			Core.CurrentToolCategory = Core.getToolCategory(child)
			Core.CurrentSkillKey = nil
			table.insert(Core.CharConnections, child.AncestryChanged:Connect(function(_, parent)
				if not parent then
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
end

if LocalPlayer then
	trackConn(LocalPlayer.CharacterAdded:Connect(setupCharacter))
	if LocalPlayer.Character then
		setupCharacter(LocalPlayer.Character)
	end
end

trackConn(UserInputService.InputBegan:Connect(function(inp, gp)
	if gp or not IsScriptRunning then
		return
	end
	local skillMap = {
		[Enum.KeyCode.Z] = "Z",
		[Enum.KeyCode.X] = "X",
		[Enum.KeyCode.C] = "C",
		[Enum.KeyCode.V] = "V",
		[Enum.KeyCode.F] = "F",
	}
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

task.spawn(function()
	while IsScriptRunning do
		if PvPConfig.FastAttack then
			performFastAttack()
			task.wait(math.max(PvPConfig.AttackDelay, 0.05))
		else
			task.wait(0.2)
		end
	end
end)

task.spawn(function()
	while IsScriptRunning do
		if PvPConfig.GunAutoFire then
			performGunAutoFire()
			task.wait(0.06)
		else
			task.wait(0.2)
		end
	end
end)

task.spawn(function()
	while IsScriptRunning do
		if PvPConfig.AutoBuso or PvPConfig.AutoKen or PvPConfig.AutoV3 or PvPConfig.AutoV4 or PvPConfig.SoruCooldownReset then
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
end)

local lastTargetScanTick = 0
trackConn(RunService.RenderStepped:Connect(function()
	if not IsScriptRunning then
		return
	end
	stepESP()

	Camera = Workspace.CurrentCamera or Camera
	local char = LocalPlayer and LocalPlayer.Character
	local lpHRP = char and getHRP(char)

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
		Core.CurrentTargetPart = nil
		Core.CurrentTargetRawPosition = nil
		Core.CurrentTargetPosition = nil
		Core.CurrentTargetCharacter = nil
		_G.currentSilentAimTarget = nil
		_G.MMHubSilentAimTarget = nil
		updateAimTracers(nil, lpHRP)
		statusLbl.Text = "Aimbot: OFF"
		return
	end

	local now = os.clock()
	if Core.LockPlayer then
		if not Core.LockedTargetPlayer or not isAlive(Core.LockedTargetPlayer.Character) then
			setCamlock(true)
		end
		if Core.LockedTargetPlayer and isAlive(Core.LockedTargetPlayer.Character) then
			local tPart = getEntityPart(Core.LockedTargetPlayer.Character)
			if tPart then
				Core.CurrentTargetPart = tPart
				Core.CurrentTargetRawPosition = tPart.Position
				Core.CurrentTargetPosition = Core.predictPosition(tPart)
				Core.CurrentTargetCharacter = Core.LockedTargetPlayer.Character
				Core.CurrentTargetIsPlayer = true
				_G.currentSilentAimTarget = tPart
				_G.MMHubSilentAimTarget = tPart

				if Camera then
					local camPos = Camera.CFrame.Position
					local aimPos = tPart.Position + Vector3.new(0, 1.5, 0)
					if (aimPos - camPos).Magnitude > 0.5 then
						local goal = CFrame.lookAt(camPos, aimPos)
						Camera.CFrame = Camera.CFrame:Lerp(goal, math.clamp(PvPConfig.Smooth, 0.05, 1))
					end
				end
			end
		end
	else
		local stillValid = Core.CurrentTargetPart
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
			_G.currentSilentAimTarget = tPart
			_G.MMHubSilentAimTarget = tPart
		elseif Core.CurrentTargetPart then
			Core.CurrentTargetRawPosition = Core.CurrentTargetPart.Position
			Core.CurrentTargetPosition = Core.predictPosition(Core.CurrentTargetPart)
		end
	end

	updateAimTracers(Core.CurrentTargetPart, lpHRP)

	if Core.CurrentTargetPart and Core.CurrentTargetCharacter then
		statusLbl.Text = string.format("Target: %s (%s)", Core.CurrentTargetCharacter.Name, Core.AimMode)
	else
		statusLbl.Text = "Target: None in range"
	end

	if PvPConfig.AntiStun and char then
		local hum = char:FindFirstChildOfClass("Humanoid")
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

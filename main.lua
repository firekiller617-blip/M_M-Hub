-- INFINITY SCRIPTS - Integrated Combat & Visuals UI (Luau / Roblox Client)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Stats = game:GetService("Stats")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local playerGui = LocalPlayer:WaitForChild("PlayerGui")

-- Clean up existing UI on re-execution
local existingGui = playerGui:FindFirstChild("InfinityScripts_UI")
if existingGui then
	existingGui:Destroy()
end

-- Shared Hub Namespace (INFINITY SCRIPTS)
local env = (getgenv and getgenv()) or _G
local InfinityHub = env.InfinityHub or _G.InfinityHub or {
	Name = "INFINITY SCRIPTS",
	Version = "v3.3",
	Settings = {
		Aim = {
			Mode = "360",
			Priority = "Nearest",
			Hitbox = "Head",
			MaxRange = 1000,
			Prediction = true,
			PredictionAmount = 0.12,
		},
		FOV = {
			Visible = false,
			Radius = 150,
			Mode = "Mouse",
			Color = Color3.fromRGB(56, 189, 248),
			Thickness = 2,
		},
		Blacklist = {
			Melee = { Z = false, X = false, C = false },
			Sword = { Z = false, X = false },
			Fruit = { Z = false, X = false, C = false, V = false, F = false, TAP = false },
			Gun = { Z = false, X = false },
		},
	},
}
_G.InfinityHub = InfinityHub
if getgenv then
	pcall(function()
		getgenv().InfinityHub = InfinityHub
	end)
end

-- ============================================================================
-- 1. AIMBOT CORE MODULE
-- ============================================================================
local Core = {
	PlayerAimEnabled = false,
	NPCAimEnabled = false,
	TeamCheck = false,

	AimMode = "360", -- "360", "FOV", "180"
	TargetPriority = "Nearest", -- "Nearest", "Low HP", "Looking At Me"
	TargetPart = "Head", -- "Head", "HumanoidRootPart"
	MaxRange = 1000,
	PredictionEnabled = true,
	PredictionAmount = 0.12,

	FOV = {
		Visible = false,
		Radius = 150,
		Mode = "Mouse",
		Color = Color3.fromRGB(56, 189, 248),
		Thickness = 2,
	},

	Tracers = {
		Visible = false,
		Color = Color3.fromRGB(56, 189, 248),
		Thickness = 2,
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
	RenderConnection = nil,
	CharConnections = {},
	LastVelocity = nil,
	LastDirection = nil,
}

local SKILL_KEYS = { "Z", "X", "C", "V", "F", "TAP" }
local Camera = Workspace.CurrentCamera

function Core.getToolCategory(tool)
	if not tool or not tool:IsA("Tool") then
		return "Melee"
	end
	pcall(function()
		local tip = string.lower(tool.ToolTip or "")
		if string.find(tip, "melee") then
			return "Melee"
		end
		if string.find(tip, "sword") then
			return "Sword"
		end
		if string.find(tip, "fruit") then
			return "Fruit"
		end
		if string.find(tip, "gun") then
			return "Gun"
		end
	end)
	local name = string.lower(tool.Name)

	local gunNames = { "guitar", "rifle", "cannon", "gun", "slingshot", "kabucha", "bow" }
	for _, g in ipairs(gunNames) do
		if string.find(name, g) then
			return "Gun"
		end
	end

	local meleeNames = { "claw", "godhuman", "superhuman", "talon", "step", "karate", "breath", "kung fu", "combat", "fist", "sanguine" }
	for _, m in ipairs(meleeNames) do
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
	local hubBlack = InfinityHub.Settings and InfinityHub.Settings.Blacklist
	if hubBlack and hubBlack[category] and hubBlack[category][key] == true then
		return true
	end
	return false
end

function Core.isPlayerBlacklisted(targetPlayer)
	if not targetPlayer then
		return false
	end
	local list = env.InfinityBlacklistedPlayers or _G.InfinityBlacklistedPlayers
	if list and (list[targetPlayer.UserId] == true or list[targetPlayer.Name] == true) then
		return true
	end
	return false
end

local function isAlive(char)
	if not char then
		return false
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health > 0
end

local function getEntityPart(char)
	if not char then
		return nil
	end
	local hubAim = InfinityHub.Settings and InfinityHub.Settings.Aim
	local prefPart = (hubAim and hubAim.Hitbox) or Core.TargetHitbox or Core.TargetPart or "HumanoidRootPart"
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

local function isSilentAimAlly(targetPlayer)
	if not targetPlayer then
		return false
	end
	local main = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui") and LocalPlayer.PlayerGui:FindFirstChild("Main")
	local frame = main
		and main:FindFirstChild("Allies")
		and main.Allies:FindFirstChild("Container")
		and main.Allies.Container:FindFirstChild("Allies")
		and main.Allies.Container.Allies:FindFirstChild("ScrollingFrame")
		and main.Allies.Container.Allies.ScrollingFrame:FindFirstChild("Frame")
	if frame and frame:FindFirstChild(targetPlayer.Name) then
		return true
	end
	return false
end

local function isEnemy(targetPlayer)
	if not targetPlayer or targetPlayer == LocalPlayer then
		return false
	end
	if Core.isPlayerBlacklisted(targetPlayer) then
		return false
	end
	if isSilentAimAlly(targetPlayer) then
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
	local hubFov = (InfinityHub.Settings and InfinityHub.Settings.FOV) or Core.FOV
	if hubFov.Mode == "Mouse" then
		local p = UserInputService:GetMouseLocation()
		if p.X > 0 and p.Y > 0 then
			return p
		end
	end
	return Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
end

function Core.getFOVRadius()
	local hubFov = (InfinityHub.Settings and InfinityHub.Settings.FOV) or Core.FOV
	return hubFov.Radius or Core.FOV.Radius or 150
end

function Core.setFOVRadius(radius)
	local clamped = math.clamp(tonumber(radius) or 150, 10, 1200)
	Core.FOV.Radius = clamped
	if InfinityHub.Settings and InfinityHub.Settings.FOV then
		InfinityHub.Settings.FOV.Radius = clamped
	end
end

function Core.predictPosition(targetPart)
	if not targetPart then
		return nil
	end
	local char = targetPart.Parent
	if not isAlive(char) then
		return targetPart.Position
	end

	local isSword = (Core.CurrentToolCategory == "Sword")
		or (Core.CurrentTool and (string.find(Core.CurrentTool.Name, "Sword") or string.find(Core.CurrentTool.Name, "Buddy")))
	if isSword then
		return targetPart.Position
	end

	local hubAim = (InfinityHub.Settings and InfinityHub.Settings.Aim) or Core
	if hubAim.Prediction == false or Core.PredictionEnabled == false then
		return targetPart.Position
	end

	local hrp = char:FindFirstChild("HumanoidRootPart") or targetPart
	local vel = hrp.Velocity
	local speed = vel.Magnitude

	if speed < 4 then
		Core.LastVelocity = nil
		Core.LastDirection = nil
		return targetPart.Position
	end

	local currentDir = vel.Unit
	if Core.LastDirection then
		local dot = Core.LastDirection:Dot(currentDir)
		if dot < 0.65 then
			Core.LastVelocity = nil
			Core.LastDirection = nil
			return targetPart.Position
		end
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

	local factor = (hubAim.PredictionAmount or Core.PredictionAmount or 0.12) + ping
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

	local hubAim = (InfinityHub.Settings and InfinityHub.Settings.Aim) or Core
	local maxRange = hubAim.MaxRange or Core.MaxRange or 1000
	local aimMode = hubAim.Mode or Core.AimMode or "360"
	local fovCenter = Core.getFOVCenter()
	local fovRadius = Core.getFOVRadius()
	local priority = hubAim.Priority or Core.TargetPriority or "Nearest"
	local myPos = lpHRP.Position

	if Core.SelectedPlayer and Core.SelectedPlayer ~= LocalPlayer and Core.SelectedPlayer.Character and isAlive(Core.SelectedPlayer.Character) then
		local part = getEntityPart(Core.SelectedPlayer.Character)
		if part and (part.Position - myPos).Magnitude <= maxRange then
			return part, Core.predictPosition(part), Core.SelectedPlayer.Character
		end
	end

	if Core.LockPlayer and Core.LockedTargetPlayer and Core.LockedTargetPlayer ~= LocalPlayer and Core.LockedTargetPlayer.Character and isAlive(Core.LockedTargetPlayer.Character) and not Core.isPlayerBlacklisted(Core.LockedTargetPlayer) then
		local part = getEntityPart(Core.LockedTargetPlayer.Character)
		if part and (part.Position - myPos).Magnitude <= maxRange then
			return part, Core.predictPosition(part), Core.LockedTargetPlayer.Character
		else
			Core.LockedTargetPlayer = nil
		end
	end

	local bestPart = nil
	local bestScore = math.huge
	local bestChar = nil
	local bestPlayer = nil

	for _, pl in ipairs(Players:GetPlayers()) do
		if pl ~= LocalPlayer and isEnemy(pl) and not Core.isPlayerBlacklisted(pl) and pl.Character and isAlive(pl.Character) then
			local part = getEntityPart(pl.Character)
			if part then
				local worldDist = (part.Position - myPos).Magnitude
				if worldDist <= maxRange then
					local allowed = false
					local distScore = worldDist

					if aimMode == "FOV" then
						local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
						if onScreen then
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
							distScore = worldDist
						end
					else
						allowed = true
						distScore = worldDist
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

	local hubAim = (InfinityHub.Settings and InfinityHub.Settings.Aim) or Core
	local maxRange = hubAim.MaxRange or Core.MaxRange or 1000
	local aimMode = hubAim.Mode or Core.AimMode or "360"
	local fovCenter = Core.getFOVCenter()
	local fovRadius = Core.getFOVRadius()

	local closestPart = nil
	local shortestDist = math.huge
	local targetChar = nil
	local myPos = lpHRP.Position

	local function isAttackableEnemy(entity)
		if not entity or not entity:IsA("Model") then
			return false
		end
		if Players:GetPlayerFromCharacter(entity) then
			return false
		end
		if not isAlive(entity) then
			return false
		end
		if entity:FindFirstChildWhichIsA("Dialog") or entity:FindFirstChildWhichIsA("ClickDetector") then
			return false
		end
		if entity:FindFirstChild("Quest") or entity:FindFirstChild("QuestGiver") or entity:FindFirstChild("Dialogue") then
			return false
		end
		local name = string.lower(entity.Name)
		local nonCombat = { "quest", "dealer", "shop", "spawn", "trainer", "boat", "blacksmith", "recruiter", "hunter", "luxury", "garrick" }
		for _, kw in ipairs(nonCombat) do
			if string.find(name, kw) then
				return false
			end
		end
		return true
	end

	local function checkEntity(entity)
		if isAttackableEnemy(entity) then
			local part = getEntityPart(entity)
			if part then
				local worldDist = (part.Position - myPos).Magnitude
				if worldDist <= maxRange then
					if aimMode == "FOV" then
						local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
						if onScreen then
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

	local folders = {
		Workspace:FindFirstChild("Enemies"),
		Workspace:FindFirstChild("Characters"),
	}
	for _, f in ipairs(folders) do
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

function Core.resolveAnyTarget()
	Camera = Workspace.CurrentCamera or Camera
	local char = LocalPlayer and LocalPlayer.Character
	local lpHRP = char and getHRP(char)
	if not lpHRP then
		return nil, nil, nil
	end

	if Core.PlayerAimEnabled then
		local pPart, pPos, pChar = resolvePlayerTarget(lpHRP)
		if pPart and pPos then
			return pPart, pPos, pChar
		end
		if not Core.NPCAimEnabled then
			return nil, nil, nil
		end
	end

	if Core.NPCAimEnabled then
		local nPart, nPos, nChar = resolveNPCTarget(lpHRP)
		if nPart and nPos then
			return nPart, nPos, nChar
		end
		return nil, nil, nil
	end

	local pPart, pPos, pChar = resolvePlayerTarget(lpHRP)
	if pPart and pPos then
		return pPart, pPos, pChar
	end
	return resolveNPCTarget(lpHRP)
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
		if (look.X == look.X) and (look.Z == look.Z) then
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

function Core.installHooks()
	if Core.IsHooked then
		return
	end
	Core.IsHooked = true

	local mouse = LocalPlayer and LocalPlayer:GetMouse()
	if mouse and hookmetamethod and newcclosure then
		pcall(function()
			local oldIndex
			oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
				if self ~= mouse or (checkcaller and checkcaller()) then
					return oldIndex(self, key)
				end
				if key ~= "Hit" and key ~= "Target" and key ~= "UnitRay" and key ~= "Origin" and key ~= "Direction" then
					return oldIndex(self, key)
				end
				local target = Core.CurrentTargetPart or _G.currentSilentAimTarget or _G.InfinitySilentAimTarget
				if (Core.LockPlayer or Core.PlayerAimEnabled or Core.NPCAimEnabled or _G.G_SilentAimM1R or _G.G_SilentAimSkill) and target then
					local activeKey = Core.CurrentSkillKey
					if activeKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey) then
						return oldIndex(self, key)
					end
					local isSword = (Core.CurrentToolCategory == "Sword")
						or (Core.CurrentTool and (string.find(Core.CurrentTool.Name, "Sword") or string.find(Core.CurrentTool.Name, "Buddy")))
					local tp = (isSword and Core.CurrentTargetRawPosition)
						or (target and target.Position)
						or Core.CurrentTargetPosition
						or Core.CurrentTargetRawPosition
					if tp and (tp.X == tp.X) then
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

		pcall(function()
			local oldNamecall
			oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
				local method = getnamecallmethod()
				local args = { ... }

				if args[1] == "TAP" then
					return oldNamecall(self, ...)
				end

				local skillKey = getSkillKeyFromArgs(args)
				if skillKey then
					Core.setCurrentSkillKey(skillKey)
				end

				local activeKey = skillKey or Core.CurrentSkillKey
				local isBlacklisted = activeKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey) or false

				if not isBlacklisted and (Core.LockPlayer or Core.PlayerAimEnabled or Core.NPCAimEnabled) and Core.CurrentTargetPart then
					local isSword = (Core.CurrentToolCategory == "Sword")
						or (Core.CurrentTool and (string.find(Core.CurrentTool.Name, "Sword") or string.find(Core.CurrentTool.Name, "Buddy")))
					local targetPos = (isSword and Core.CurrentTargetRawPosition) or Core.CurrentTargetPosition or Core.CurrentTargetRawPosition
					if targetPos and (method == "FireServer" or method == "InvokeServer") then
						local sName = tostring(self)
						if sName == "RemoteEvent" or sName == "CommE" or sName == "RemoteFunction" or sName == "CommF_" then
							for i, v in ipairs(args) do
								if typeof(v) == "Vector3" then
									args[i] = targetPos
								end
							end
							if method == "InvokeServer" and (type(args[1]) == "string" and table.find(SKILL_KEYS, args[1])) then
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

local lastTargetScanTick = 0
local TARGET_SCAN_INTERVAL = 0.08

local function isCurrentTargetValid(targetPart, targetChar, lpHRP, maxRange)
	if not targetPart or not targetPart.Parent or not targetChar or not targetChar.Parent then
		return false
	end
	local hum = targetChar:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return false
	end
	if (targetPart.Position - lpHRP.Position).Magnitude > (maxRange + 50) then
		return false
	end
	return true
end

local function updateTargetCycle()
	pcall(function()
		Camera = Workspace.CurrentCamera or Camera
		local char = LocalPlayer and LocalPlayer.Character
		local lpHRP = char and getHRP(char)

		if not lpHRP or (not Core.LockPlayer and not Core.PlayerAimEnabled and not Core.NPCAimEnabled) then
			Core.CurrentTargetPart = nil
			Core.CurrentTargetRawPosition = nil
			Core.CurrentTargetPosition = nil
			Core.CurrentTargetCharacter = nil
			return
		end

		local hubAim = (InfinityHub.Settings and InfinityHub.Settings.Aim) or Core
		local maxRange = hubAim.MaxRange or Core.MaxRange or 1000
		local now = os.clock()

		if Core.LockPlayer then
			if not Core.LockedTargetPlayer or not isAlive(Core.LockedTargetPlayer.Character) then
				local myPos = lpHRP.Position
				local closestPlayer = nil
				local closestDist = maxRange
				for _, p in ipairs(Players:GetPlayers()) do
					if p ~= LocalPlayer and isEnemy(p) and not Core.isPlayerBlacklisted(p) and p.Character and isAlive(p.Character) then
						local pHRP = getHRP(p.Character)
						if pHRP then
							local d = (pHRP.Position - myPos).Magnitude
							if d < closestDist then
								closestDist = d
								closestPlayer = p
							end
						end
					end
				end
				Core.LockedTargetPlayer = closestPlayer
			end

			if Core.LockedTargetPlayer and isAlive(Core.LockedTargetPlayer.Character) then
				local tPart = getEntityPart(Core.LockedTargetPlayer.Character)
				if tPart then
					Core.CurrentTargetPart = tPart
					Core.CurrentTargetRawPosition = tPart.Position
					Core.CurrentTargetPosition = Core.predictPosition(tPart)
					Core.CurrentTargetCharacter = Core.LockedTargetPlayer.Character
					Core.CurrentTargetIsPlayer = true
					_G.InfinitySilentAimTarget = tPart
					_G.currentSilentAimTarget = tPart

					if Workspace.CurrentCamera and tPart and tPart.Parent then
						local cam = Workspace.CurrentCamera
						local camPos = cam.CFrame.Position
						local aimPos = tPart.Position + Vector3.new(0, 1.5, 0)
						local diff = aimPos - camPos
						if diff.Magnitude > 0.5 and (aimPos.X == aimPos.X) and (camPos.X == camPos.X) then
							pcall(function()
								cam.CFrame = CFrame.lookAt(camPos, aimPos)
							end)
						end
					end
					return
				end
			else
				Core.LockedTargetPlayer = nil
			end
		end

		if Core.CurrentTargetPart and isCurrentTargetValid(Core.CurrentTargetPart, Core.CurrentTargetCharacter, lpHRP, maxRange) then
			if not (Core.PlayerAimEnabled and not Core.CurrentTargetIsPlayer) then
				if (now - lastTargetScanTick) < TARGET_SCAN_INTERVAL then
					Core.CurrentTargetRawPosition = Core.CurrentTargetPart.Position
					Core.CurrentTargetPosition = Core.predictPosition(Core.CurrentTargetPart)
					return
				end
			end
		end

		lastTargetScanTick = now
		local targetPart, predictedPos, targetChar = nil, nil, nil

		if Core.PlayerAimEnabled then
			targetPart, predictedPos, targetChar = resolvePlayerTarget(lpHRP)
			if targetPart then
				Core.CurrentTargetIsPlayer = true
			end
		end

		if not targetPart and Core.NPCAimEnabled then
			targetPart, predictedPos, targetChar = resolveNPCTarget(lpHRP)
			if targetPart then
				Core.CurrentTargetIsPlayer = false
			end
		end

		Core.CurrentTargetPart = targetPart
		Core.CurrentTargetRawPosition = targetPart and targetPart.Position or nil
		Core.CurrentTargetPosition = predictedPos
		Core.CurrentTargetCharacter = targetChar
		_G.InfinitySilentAimTarget = targetPart
		_G.currentSilentAimTarget = targetPart
	end)
end

function Core.startLoop()
	if Core.RenderConnection then
		return
	end
	Core.installHooks()
	lastTargetScanTick = 0
	Core.RenderConnection = RunService.RenderStepped:Connect(updateTargetCycle)
end

function Core.stopLoop()
	if Core.PlayerAimEnabled or Core.NPCAimEnabled or Core.LockPlayer then
		return
	end
	if Core.RenderConnection then
		Core.RenderConnection:Disconnect()
		Core.RenderConnection = nil
	end
	lastTargetScanTick = 0
	Core.CurrentTargetPart = nil
	Core.CurrentTargetRawPosition = nil
	Core.CurrentTargetPosition = nil
	Core.CurrentTargetCharacter = nil
end

function Core.setLockPlayer(state)
	Core.LockPlayer = (state == true)
	if state then
		local char = LocalPlayer and LocalPlayer.Character
		local lpHRP = char and char:FindFirstChild("HumanoidRootPart")
		if lpHRP then
			local myPos = lpHRP.Position
			local closestPlayer = nil
			local closestDist = 2000
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= LocalPlayer and isEnemy(p) and not Core.isPlayerBlacklisted(p) and p.Character and isAlive(p.Character) then
					local pHRP = getHRP(p.Character)
					if pHRP then
						local d = (pHRP.Position - myPos).Magnitude
						if d < closestDist then
							closestDist = d
							closestPlayer = p
						end
					end
				end
			end
			Core.LockedTargetPlayer = closestPlayer
		end
		Core.startLoop()
	else
		Core.LockedTargetPlayer = nil
		if not Core.PlayerAimEnabled and not Core.NPCAimEnabled then
			Core.stopLoop()
		end
	end
end

function Core.toggleLockPlayer()
	return Core.setLockPlayer(not Core.LockPlayer)
end

local function setupCharacter(char)
	for _, c in ipairs(Core.CharConnections) do
		pcall(function()
			c:Disconnect()
		end)
	end
	Core.CharConnections = {}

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
	if LocalPlayer.CharacterAdded then
		LocalPlayer.CharacterAdded:Connect(setupCharacter)
	end
	if LocalPlayer.Character then
		setupCharacter(LocalPlayer.Character)
	end
end

if UserInputService and UserInputService.InputBegan then
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local keyMap = {
			[Enum.KeyCode.Z] = "Z",
			[Enum.KeyCode.X] = "X",
			[Enum.KeyCode.C] = "C",
			[Enum.KeyCode.V] = "V",
			[Enum.KeyCode.F] = "F",
		}
		if input and input.KeyCode and keyMap[input.KeyCode] then
			Core.setCurrentSkillKey(keyMap[input.KeyCode])
		end
	end)
end

_G.InfinityCombatCore = Core
if getgenv then
	pcall(function()
		getgenv().InfinityCombatCore = Core
	end)
end
pcall(function()
	Core.installHooks()
end)

-- ============================================================================
-- 2. BLACKLIST MODULE
-- ============================================================================
local Blacklist = {}

function Blacklist.set(category, key, state)
	local boolState = (state == true)
	if Core.BlacklistedKeys[category] then
		Core.BlacklistedKeys[category][key] = boolState
	end
	if InfinityHub.Settings and InfinityHub.Settings.Blacklist and InfinityHub.Settings.Blacklist[category] then
		InfinityHub.Settings.Blacklist[category][key] = boolState
	end
end

function Blacklist.add(category, key)
	return Blacklist.set(category, key, true)
end

function Blacklist.remove(category, key)
	return Blacklist.set(category, key, false)
end

function Blacklist.get(category, key)
	if Core.BlacklistedKeys[category] and Core.BlacklistedKeys[category][key] ~= nil then
		return Core.BlacklistedKeys[category][key]
	end
	return false
end

function Blacklist.reset()
	for cat, keys in pairs(Core.BlacklistedKeys) do
		for k in pairs(keys) do
			Core.BlacklistedKeys[cat][k] = false
		end
	end
	if InfinityHub.Settings and InfinityHub.Settings.Blacklist then
		for cat, keys in pairs(InfinityHub.Settings.Blacklist) do
			for k in pairs(keys) do
				InfinityHub.Settings.Blacklist[cat][k] = false
			end
		end
	end
end

function Blacklist.getTable()
	return Core.BlacklistedKeys
end

-- ============================================================================
-- 3. PLAYER AIMBOT & NPC AIMBOT MODULES
-- ============================================================================
local PlayerAimbot = {}

function PlayerAimbot.enable()
	Core.PlayerAimEnabled = true
	Core.startLoop()
	return true
end

function PlayerAimbot.disable()
	Core.PlayerAimEnabled = false
	_G.G_PlayerSilentAim = false
	if not Core.NPCAimEnabled and not Core.LockPlayer then
		_G.currentSilentAimTarget = nil
		_G.InfinitySilentAimTarget = nil
	end
	Core.stopLoop()
end

function PlayerAimbot.setHitbox(part)
	if type(part) == "string" then
		Core.TargetHitbox = part
		Core.TargetPart = part
		if InfinityHub.Settings and InfinityHub.Settings.Aim then
			InfinityHub.Settings.Aim.Hitbox = part
		end
	end
end

function PlayerAimbot.setTeamCheck(state)
	Core.TeamCheck = (state == true)
end

function PlayerAimbot.setPriority(prio)
	if type(prio) == "string" then
		Core.TargetPriority = prio
		if InfinityHub.Settings and InfinityHub.Settings.Aim then
			InfinityHub.Settings.Aim.Priority = prio
		end
	end
end

function PlayerAimbot.setAimMode(mode)
	if type(mode) == "string" then
		Core.AimMode = mode
		if InfinityHub.Settings and InfinityHub.Settings.Aim then
			InfinityHub.Settings.Aim.Mode = mode
		end
	end
end

function PlayerAimbot.setSelectedPlayer(name)
	if not name or name == "" or name == "None" then
		Core.SelectedPlayer = nil
	else
		Core.SelectedPlayer = Players:FindFirstChild(name)
	end
end

function PlayerAimbot.setMaxRange(range)
	if type(range) == "number" then
		Core.MaxRange = range
		if InfinityHub.Settings and InfinityHub.Settings.Aim then
			InfinityHub.Settings.Aim.MaxRange = range
		end
	end
end

function PlayerAimbot.setPrediction(enabled, amount)
	if enabled ~= nil then
		Core.PredictionEnabled = (enabled == true)
		if InfinityHub.Settings and InfinityHub.Settings.Aim then
			InfinityHub.Settings.Aim.Prediction = Core.PredictionEnabled
		end
	end
	if type(amount) == "number" then
		Core.PredictionAmount = amount
		if InfinityHub.Settings and InfinityHub.Settings.Aim then
			InfinityHub.Settings.Aim.PredictionAmount = amount
		end
	end
end

function PlayerAimbot.isEnabled()
	return Core.PlayerAimEnabled
end

local NPCAimbot = {}

function NPCAimbot.enable()
	Core.NPCAimEnabled = true
	Core.startLoop()
	return true
end

function NPCAimbot.disable()
	Core.NPCAimEnabled = false
	_G.G_NPCSilentAim = false
	if not Core.PlayerAimEnabled and not Core.LockPlayer then
		_G.currentSilentAimTarget = nil
		_G.InfinitySilentAimTarget = nil
	end
	Core.stopLoop()
end

function NPCAimbot.setMaxRange(range)
	if type(range) == "number" then
		Core.MaxRange = range
		if InfinityHub.Settings and InfinityHub.Settings.Aim then
			InfinityHub.Settings.Aim.MaxRange = range
		end
	end
end

function NPCAimbot.isEnabled()
	return Core.NPCAimEnabled
end

-- ============================================================================
-- 4. FOV CIRCLE MODULE
-- ============================================================================
local FOV = {}
local fovEnabled = false
local fovRenderConn = nil
local currentRadius = 150
local currentThickness = 2
local currentColor = Color3.fromRGB(56, 189, 248)
local currentMode = "Mouse"
local rainbowFovEnabled = false
local currentAimMode = "360"

local overlayGui = nil
local ringFrame = nil
local ringStroke = nil
local ringGradient = nil

local function isAimModeFov()
	local hubAim = InfinityHub.Settings and InfinityHub.Settings.Aim
	if hubAim and hubAim.Mode then
		return tostring(hubAim.Mode):upper() == "FOV"
	end
	return tostring(Core.AimMode or currentAimMode):upper() == "FOV"
end

local function safeParentGui(gui)
	if not gui then
		return false
	end
	if gethui then
		local ok, h = pcall(gethui)
		if ok and h and typeof(h) == "Instance" then
			local okP = pcall(function()
				gui.Parent = h
			end)
			if okP and gui.Parent == h then
				return true
			end
		end
	end
	if playerGui then
		local okP = pcall(function()
			gui.Parent = playerGui
		end)
		if okP and gui.Parent == playerGui then
			return true
		end
	end
	if CoreGui then
		local okP = pcall(function()
			gui.Parent = CoreGui
		end)
		if okP and gui.Parent == CoreGui then
			return true
		end
	end
	return gui.Parent ~= nil
end

local function makeRainbowSequence()
	local kps = {}
	for i = 0, 6 do
		kps[#kps + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 0.85, 1))
	end
	return ColorSequence.new(kps)
end

local function makeSolidSequence(color)
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, color),
		ColorSequenceKeypoint.new(1, color),
	})
end

local function cleanupFovGui()
	if fovRenderConn then
		pcall(function()
			fovRenderConn:Disconnect()
		end)
		fovRenderConn = nil
	end
	if overlayGui then
		pcall(function()
			overlayGui:Destroy()
		end)
		overlayGui = nil
	end
	ringFrame = nil
	ringStroke = nil
	ringGradient = nil
end

local function buildFovGui()
	if overlayGui and overlayGui.Parent and ringFrame and ringFrame.Parent then
		return true
	end
	cleanupFovGui()

	local gui = Instance.new("ScreenGui")
	gui.Name = "InfinityScripts_FOV"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 1000000
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = true

	local frame = Instance.new("Frame")
	frame.Name = "Ring"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Active = false
	frame.Size = UDim2.fromOffset(currentRadius * 2, currentRadius * 2)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Visible = true
	frame.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = currentThickness
	stroke.Color = rainbowFovEnabled and Color3.fromRGB(255, 255, 255) or currentColor
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Transparency = 0
	stroke.Parent = frame

	local gradient = Instance.new("UIGradient")
	gradient.Color = rainbowFovEnabled and makeRainbowSequence() or makeSolidSequence(currentColor)
	gradient.Parent = stroke

	if not safeParentGui(gui) then
		return false
	end

	overlayGui = gui
	ringFrame = frame
	ringStroke = stroke
	ringGradient = gradient
	return true
end

local drawingCircle = nil
local hasDrawing = (typeof(Drawing) == "table" or typeof(Drawing) == "userdata") and (typeof(Drawing.new) == "function")

local function updateDrawingCircle(posX, posY, col)
	if not hasDrawing then
		return
	end
	if not drawingCircle then
		pcall(function()
			drawingCircle = Drawing.new("Circle")
			drawingCircle.Filled = false
			drawingCircle.Transparency = 1
		end)
	end
	if drawingCircle then
		pcall(function()
			drawingCircle.Visible = fovEnabled and isAimModeFov()
			drawingCircle.Radius = currentRadius
			drawingCircle.Thickness = currentThickness
			drawingCircle.Position = Vector2.new(posX, posY)
			drawingCircle.Color = col
		end)
	end
end

local function onFovRender()
	if not fovEnabled then
		return
	end
	if not isAimModeFov() then
		if ringFrame and ringFrame.Visible then
			ringFrame.Visible = false
		end
		if drawingCircle and drawingCircle.Visible then
			pcall(function()
				drawingCircle.Visible = false
			end)
		end
		return
	end

	local activeColor = currentColor
	if rainbowFovEnabled then
		activeColor = Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1)
		if ringGradient then
			ringGradient.Rotation = (os.clock() * 90) % 360
		end
	end
	if ringStroke then
		ringStroke.Color = activeColor
	end

	local screenPos = Vector2.new(0, 0)
	local cam = Workspace.CurrentCamera
	if UserInputService.TouchEnabled or currentMode == "Center" then
		if ringFrame then
			ringFrame.Position = UDim2.fromScale(0.5, 0.5)
		end
		if cam then
			screenPos = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
		end
	else
		local mousePos = UserInputService:GetMouseLocation()
		screenPos = mousePos
		if ringFrame then
			ringFrame.Position = UDim2.fromOffset(mousePos.X, mousePos.Y)
		end
	end

	if ringFrame and not ringFrame.Visible then
		ringFrame.Visible = true
	end
	updateDrawingCircle(screenPos.X, screenPos.Y, activeColor)
end

function FOV.enable()
	if fovEnabled then
		return
	end
	fovEnabled = true
	buildFovGui()
	if ringFrame then
		ringFrame.Size = UDim2.fromOffset(currentRadius * 2, currentRadius * 2)
		ringFrame.Visible = isAimModeFov()
	end
	if not fovRenderConn then
		fovRenderConn = RunService.RenderStepped:Connect(onFovRender)
	end
	Core.setFOVRadius(currentRadius)
end

function FOV.disable()
	fovEnabled = false
	if drawingCircle then
		pcall(function()
			drawingCircle.Visible = false
		end)
	end
	cleanupFovGui()
end

function FOV.setRadius(radius)
	currentRadius = math.clamp(tonumber(radius) or 150, 10, 1200)
	if ringFrame then
		ringFrame.Size = UDim2.fromOffset(currentRadius * 2, currentRadius * 2)
	end
	Core.setFOVRadius(currentRadius)
end

function FOV.setColor(color)
	if color == "Rainbow" or (typeof(color) == "string" and color:lower() == "rainbow") then
		FOV.setRainbow(true)
	elseif typeof(color) == "Color3" then
		rainbowFovEnabled = false
		currentColor = color
		if ringGradient then
			ringGradient.Color = makeSolidSequence(color)
			ringGradient.Rotation = 0
		end
	end
end

function FOV.setThickness(thickness)
	currentThickness = math.clamp(tonumber(thickness) or 2, 1, 10)
	if ringStroke then
		ringStroke.Thickness = currentThickness
	end
end

function FOV.setMode(mode)
	if mode == "Center" or mode == "Mouse" then
		currentMode = mode
	end
end

function FOV.setRainbow(enabled)
	rainbowFovEnabled = (enabled == true)
	if ringGradient then
		if rainbowFovEnabled then
			ringGradient.Color = makeRainbowSequence()
		else
			ringGradient.Color = makeSolidSequence(currentColor)
			ringGradient.Rotation = 0
		end
	end
end

function FOV.isEnabled()
	return fovEnabled
end

-- ============================================================================
-- 5. TRACERS MODULE
-- ============================================================================
local Tracers = {}
local tracersEnabled = false
local tracerRenderConn = nil
local currentTracerThickness = 2
local currentTracerColor = Color3.fromRGB(56, 189, 248)
local currentTracerOrigin = "Player" -- "Player", "Center", "Bottom", "Mouse"
local currentTracerType = "Both" -- "3D Beam", "2D Line", "Both"
local rainbowTracerEnabled = false

local tracerModel = nil
local tracerAttachment0 = nil
local tracerAttachment1 = nil
local tracerBeam = nil

local drawingLine = nil
local tracerOverlayGui = nil
local guiLine = nil

local function makeTracerRainbowSequence(offset)
	offset = offset or 0
	local kps = {}
	for i = 0, 6 do
		local h = ((i / 6) + offset) % 1
		kps[#kps + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(h, 0.85, 1))
	end
	return ColorSequence.new(kps)
end

local function getTracerOverlayGui()
	if tracerOverlayGui and tracerOverlayGui.Parent then
		return tracerOverlayGui
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "InfinityScripts_Tracers_Overlay"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 2147483647
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = true
	safeParentGui(gui)
	tracerOverlayGui = gui
	return tracerOverlayGui
end

local function ensureGuiLine()
	if guiLine and guiLine.Parent then
		return guiLine
	end
	local overlay = getTracerOverlayGui()
	if not overlay then
		return nil
	end
	local line = Instance.new("Frame")
	line.Name = "TracerLine"
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.BorderSizePixel = 0
	line.BackgroundColor3 = currentTracerColor
	line.BackgroundTransparency = 0
	line.ZIndex = 10000
	line.Visible = false
	line.Parent = overlay
	guiLine = line
	return guiLine
end

local function ensureDrawingLine()
	if not hasDrawing then
		return nil
	end
	if drawingLine then
		return drawingLine
	end
	local ok, l = pcall(function()
		local line = Drawing.new("Line")
		line.Thickness = currentTracerThickness
		line.Color = currentTracerColor
		line.Transparency = 1
		line.Visible = false
		return line
	end)
	if ok and l then
		drawingLine = l
		return drawingLine
	end
	return nil
end

local function createBeamTracer()
	if tracerModel and tracerModel.Parent then
		return
	end
	pcall(function()
		local parentFolder = Workspace:FindFirstChild("InfinityVisuals")
		if not parentFolder then
			parentFolder = Instance.new("Folder")
			parentFolder.Name = "InfinityVisuals"
			parentFolder.Parent = Workspace
		end

		local holderPart = Instance.new("Part")
		holderPart.Name = "TracerHolder"
		holderPart.Transparency = 1
		holderPart.Anchored = true
		holderPart.CanCollide = false
		holderPart.CanTouch = false
		holderPart.CanQuery = false
		holderPart.Size = Vector3.new(1, 1, 1)
		holderPart.CFrame = CFrame.new(0, 0, 0)
		holderPart.Parent = parentFolder

		local att0 = Instance.new("Attachment")
		att0.Name = "SourceAttachment"
		att0.Parent = holderPart

		local att1 = Instance.new("Attachment")
		att1.Name = "TargetAttachment"
		att1.Parent = holderPart

		local beam = Instance.new("Beam")
		beam.Name = "TracerBeam"
		beam.Attachment0 = att0
		beam.Attachment1 = att1
		beam.Width0 = math.clamp(currentTracerThickness * 0.08, 0.1, 0.6)
		beam.Width1 = math.clamp(currentTracerThickness * 0.08, 0.1, 0.6)
		beam.FaceCamera = true
		beam.Segments = 1
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Color = ColorSequence.new(currentTracerColor)
		beam.Transparency = NumberSequence.new(0)
		beam.Enabled = false
		beam.Parent = holderPart

		tracerModel = holderPart
		tracerAttachment0 = att0
		tracerAttachment1 = att1
		tracerBeam = beam
	end)
end

local function resolveTracerTargetPart()
	if Core.CurrentTargetPart and Core.CurrentTargetPart.Parent and isAlive(Core.CurrentTargetPart.Parent) then
		return Core.CurrentTargetPart
	end
	if _G.currentSilentAimTarget and _G.currentSilentAimTarget.Parent and isAlive(_G.currentSilentAimTarget.Parent) then
		return _G.currentSilentAimTarget
	end
	local cam = Workspace.CurrentCamera
	if not cam then
		return nil
	end
	local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
	local closestPart = nil
	local shortestDist = math.huge
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer and p.Character and isAlive(p.Character) then
			local hrp = p.Character:FindFirstChild("HumanoidRootPart") or p.Character:FindFirstChild("Head")
			if hrp then
				local sPos, onScreen = cam:WorldToViewportPoint(hrp.Position)
				if onScreen and sPos.Z > 0 then
					local d = (Vector2.new(sPos.X, sPos.Y) - center).Magnitude
					if d < shortestDist then
						shortestDist = d
						closestPart = hrp
					end
				end
			end
		end
	end
	return closestPart
end

local function getTracerOrigin(lpHRP)
	local cam = Workspace.CurrentCamera
	local viewport = cam and cam.ViewportSize or Vector2.new(800, 600)
	if currentTracerOrigin == "Mouse" and not UserInputService.TouchEnabled then
		local m = UserInputService:GetMouseLocation()
		if m.X > 0 and m.Y > 0 then
			return m
		end
	elseif currentTracerOrigin == "Bottom" then
		return Vector2.new(viewport.X / 2, viewport.Y - 10)
	elseif currentTracerOrigin == "Player" and lpHRP and cam then
		local sPos, onScreen = cam:WorldToViewportPoint(lpHRP.Position)
		if onScreen and sPos.Z > 0 then
			return Vector2.new(sPos.X, sPos.Y)
		end
	end
	return Vector2.new(viewport.X / 2, viewport.Y / 2)
end

local function onTracerRender()
	if not tracersEnabled then
		if tracerBeam then
			tracerBeam.Enabled = false
		end
		if drawingLine then
			drawingLine.Visible = false
		end
		if guiLine then
			guiLine.Visible = false
		end
		return
	end

	local lpChar = LocalPlayer and LocalPlayer.Character
	local lpHRP = lpChar and lpChar:FindFirstChild("HumanoidRootPart")
	local targetPart = resolveTracerTargetPart()

	if not targetPart or not lpHRP then
		if tracerBeam then
			tracerBeam.Enabled = false
		end
		if drawingLine then
			drawingLine.Visible = false
		end
		if guiLine then
			guiLine.Visible = false
		end
		return
	end

	local want3D = (currentTracerType == "3D Beam" or currentTracerType == "Both")
	local want2D = (currentTracerType == "2D Line" or currentTracerType == "Both")

	if want3D then
		if not tracerBeam or not tracerBeam.Parent then
			createBeamTracer()
		end
		if tracerBeam and tracerAttachment0 and tracerAttachment1 then
			tracerAttachment0.WorldPosition = lpHRP.Position
			tracerAttachment1.WorldPosition = targetPart.Position
			tracerBeam.Color = rainbowTracerEnabled and makeTracerRainbowSequence((os.clock() * 0.5) % 1) or ColorSequence.new(currentTracerColor)
			tracerBeam.Enabled = true
		end
	elseif tracerBeam then
		tracerBeam.Enabled = false
	end

	if want2D then
		local cam = Workspace.CurrentCamera
		if not cam then
			return
		end
		local sPos, onScreen = cam:WorldToViewportPoint(targetPart.Position)
		if not onScreen or sPos.Z <= 0 then
			if drawingLine then
				drawingLine.Visible = false
			end
			if guiLine then
				guiLine.Visible = false
			end
			return
		end

		local fromPos = getTracerOrigin(lpHRP)
		local toPos = Vector2.new(sPos.X, sPos.Y)
		local dynColor = rainbowTracerEnabled and Color3.fromHSV((os.clock() * 0.5) % 1, 0.85, 1) or currentTracerColor

		local dLine = ensureDrawingLine()
		if dLine then
			local ok = pcall(function()
				dLine.From = fromPos
				dLine.To = toPos
				dLine.Color = dynColor
				dLine.Thickness = currentTracerThickness
				dLine.Visible = true
			end)
			if ok then
				if guiLine then
					guiLine.Visible = false
				end
				return
			end
		end

		local frame = ensureGuiLine()
		if frame then
			local delta = toPos - fromPos
			local dist = delta.Magnitude
			local angle = math.atan2(delta.Y, delta.X)
			frame.Size = UDim2.fromOffset(dist, currentTracerThickness)
			frame.Position = UDim2.fromOffset((fromPos.X + toPos.X) / 2, (fromPos.Y + toPos.Y) / 2)
			frame.Rotation = math.deg(angle)
			frame.BackgroundColor3 = dynColor
			frame.Visible = true
		end
	else
		if drawingLine then
			drawingLine.Visible = false
		end
		if guiLine then
			guiLine.Visible = false
		end
	end
end

function Tracers.enable()
	tracersEnabled = true
	createBeamTracer()
	if currentTracerType == "2D Line" or currentTracerType == "Both" then
		ensureDrawingLine()
		ensureGuiLine()
	end
	if not tracerRenderConn then
		tracerRenderConn = RunService.RenderStepped:Connect(onTracerRender)
	end
	return true
end

function Tracers.disable()
	tracersEnabled = false
	if tracerRenderConn then
		tracerRenderConn:Disconnect()
		tracerRenderConn = nil
	end
	if tracerBeam then
		tracerBeam.Enabled = false
	end
	if drawingLine then
		drawingLine.Visible = false
	end
	if guiLine then
		guiLine.Visible = false
	end
end

function Tracers.setVisible(state)
	if state then
		Tracers.enable()
	else
		Tracers.disable()
	end
end

function Tracers.setColor(c)
	if c == "Rainbow" or (typeof(c) == "string" and c:lower() == "rainbow") then
		Tracers.setRainbow(true)
	elseif typeof(c) == "Color3" then
		rainbowTracerEnabled = false
		currentTracerColor = c
		if tracerBeam then
			tracerBeam.Color = ColorSequence.new(c)
		end
		if drawingLine then
			drawingLine.Color = c
		end
		if guiLine then
			guiLine.BackgroundColor3 = c
		end
	end
end

function Tracers.setRainbow(state)
	rainbowTracerEnabled = (state == true)
	if not rainbowTracerEnabled and tracerBeam then
		tracerBeam.Color = ColorSequence.new(currentTracerColor)
	end
end

function Tracers.setThickness(t)
	local th = tonumber(t) or 2
	currentTracerThickness = th
	if tracerBeam then
		local w = math.clamp(th * 0.08, 0.1, 0.6)
		tracerBeam.Width0 = w
		tracerBeam.Width1 = w
	end
	if drawingLine then
		drawingLine.Thickness = th
	end
	if guiLine then
		guiLine.Size = UDim2.fromOffset(guiLine.Size.X.Offset, th)
	end
end

function Tracers.setType(t)
	if t == "3D Beam" or t == "2D Line" or t == "Both" then
		currentTracerType = t
	end
end

function Tracers.setOrigin(orig)
	if orig == "Player" or orig == "Mouse" or orig == "Bottom" or orig == "Center" then
		currentTracerOrigin = orig
	else
		currentTracerOrigin = "Player"
	end
end

-- ============================================================================
-- 6. INFINITY SCRIPTS UI & TAB BINDINGS
-- ============================================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "InfinityScripts_UI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = playerGui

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

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.fromOffset(600, 410)
MainFrame.Position = UDim2.new(0.5, -300, 0.5, -205)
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
	local targetSize = minimized and UDim2.fromOffset(600, 42) or UDim2.fromOffset(600, 410)
	TweenService:Create(MainFrame, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = targetSize,
	}):Play()
end)

do
	local dragging = false
	local dragStart = nil
	local startPos = nil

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

local Sidebar = Instance.new("Frame")
Sidebar.Name = "Sidebar"
Sidebar.Size = UDim2.new(0, 145, 1, -42)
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

local ContentArea = Instance.new("Frame")
ContentArea.Name = "ContentArea"
ContentArea.Size = UDim2.new(1, -145, 1, -42)
ContentArea.Position = UDim2.fromOffset(145, 42)
ContentArea.BackgroundTransparency = 1
ContentArea.Parent = MainFrame

-- Control Builders
local function createToggle(parent, labelText, defaultState, callback)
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

local function createButton(parent, labelText, actionText, callback)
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

local function createCycleButton(parent, labelText, options, defaultIndex, callback)
	local idx = defaultIndex or 1
	local currentValue = options[idx]

	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 38)
	row.BackgroundColor3 = Theme.Card
	row.BorderSizePixel = 0
	row.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = row

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -145, 1, 0)
	label.Position = UDim2.fromOffset(12, 0)
	label.BackgroundTransparency = 1
	label.Text = labelText
	label.TextColor3 = Theme.Text
	label.TextSize = 13
	label.Font = Enum.Font.GothamMedium
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(124, 26)
	btn.Position = UDim2.new(1, -134, 0.5, -13)
	btn.BackgroundColor3 = Color3.fromRGB(40, 47, 66)
	btn.Text = tostring(currentValue)
	btn.TextColor3 = Theme.Accent
	btn.TextSize = 12
	btn.Font = Enum.Font.GothamBold
	btn.AutoButtonColor = true
	btn.Parent = row

	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 6)
	btnCorner.Parent = btn

	btn.MouseButton1Click:Connect(function()
		idx = (idx % #options) + 1
		currentValue = options[idx]
		btn.Text = tostring(currentValue)
		if callback then
			callback(currentValue)
		end
	end)

	return row
end

local function createSlider(parent, labelText, minVal, maxVal, defaultVal, decimals, callback)
	local mult = 10 ^ (decimals or 0)
	local current = math.clamp(defaultVal, minVal, maxVal)

	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 48)
	row.BackgroundColor3 = Theme.Card
	row.BorderSizePixel = 0
	row.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = row

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.7, -12, 0, 20)
	label.Position = UDim2.fromOffset(12, 4)
	label.BackgroundTransparency = 1
	label.Text = labelText
	label.TextColor3 = Theme.Text
	label.TextSize = 12
	label.Font = Enum.Font.GothamMedium
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local valLabel = Instance.new("TextLabel")
	valLabel.Size = UDim2.new(0.3, -12, 0, 20)
	valLabel.Position = UDim2.new(0.7, 0, 0, 4)
	valLabel.BackgroundTransparency = 1
	valLabel.Text = tostring(current)
	valLabel.TextColor3 = Theme.Accent
	valLabel.TextSize = 12
	valLabel.Font = Enum.Font.GothamBold
	valLabel.TextXAlignment = Enum.TextXAlignment.Right
	valLabel.Parent = row

	local track = Instance.new("Frame")
	track.Size = UDim2.new(1, -24, 0, 6)
	track.Position = UDim2.fromOffset(12, 32)
	track.BackgroundColor3 = Color3.fromRGB(48, 56, 78)
	track.BorderSizePixel = 0
	track.Parent = row

	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(1, 0)
	trackCorner.Parent = track

	local initAlpha = (current - minVal) / math.max(maxVal - minVal, 0.0001)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(initAlpha, 0, 1, 0)
	fill.BackgroundColor3 = Theme.Accent
	fill.BorderSizePixel = 0
	fill.Parent = track

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(1, 0)
	fillCorner.Parent = fill

	local sliding = false
	local function setFromX(xPos)
		local alpha = math.clamp((xPos - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local raw = minVal + (maxVal - minVal) * alpha
		local snapped = math.floor(raw * mult + 0.5) / mult
		current = math.clamp(snapped, minVal, maxVal)
		local finalAlpha = (current - minVal) / math.max(maxVal - minVal, 0.0001)
		fill.Size = UDim2.new(finalAlpha, 0, 1, 0)
		valLabel.Text = tostring(current)
		if callback then
			callback(current)
		end
	end

	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			sliding = true
			setFromX(input.Position.X)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			sliding = false
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromX(input.Position.X)
		end
	end)

	return row
end

-- Tab Management
local tabs = {}
local activeTabName = nil

local function createTab(name, order)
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

-- Build Tabs
local pvpPage = createTab("PvP", 1)
local aimPage = createTab("Aimbot", 2)
local visualsPage = createTab("Visuals", 3)
local blacklistPage = createTab("Blacklist", 4)
local miscPage = createTab("Misc", 5)

-- PvP Tab
createToggle(pvpPage, "Lock Player (CamLock + Aim)", false, function(state)
	Core.setLockPlayer(state)
end)
createToggle(pvpPage, "Team Check", false, function(state)
	PlayerAimbot.setTeamCheck(state)
end)
createCycleButton(pvpPage, "Aim Mode", { "360", "FOV", "180" }, 1, function(mode)
	PlayerAimbot.setAimMode(mode)
end)
createCycleButton(pvpPage, "Target Priority", { "Nearest", "Low HP", "Looking At Me" }, 1, function(prio)
	PlayerAimbot.setPriority(prio)
end)
createCycleButton(pvpPage, "Target Hitbox", { "Head", "HumanoidRootPart", "UpperTorso" }, 1, function(part)
	PlayerAimbot.setHitbox(part)
end)

-- Aimbot Tab
createToggle(aimPage, "Player Silent Aim", false, function(state)
	if state then
		PlayerAimbot.enable()
	else
		PlayerAimbot.disable()
	end
end)
createToggle(aimPage, "NPC Aimbot", false, function(state)
	if state then
		NPCAimbot.enable()
	else
		NPCAimbot.disable()
	end
end)
createToggle(aimPage, "Velocity Prediction", true, function(state)
	PlayerAimbot.setPrediction(state, Core.PredictionAmount)
end)
createSlider(aimPage, "Prediction Factor", 0, 0.35, 0.12, 2, function(val)
	PlayerAimbot.setPrediction(Core.PredictionEnabled, val)
end)
createSlider(aimPage, "Max Range", 100, 3000, 1000, 0, function(val)
	PlayerAimbot.setMaxRange(val)
end)

-- Visuals Tab (FOV + Tracers)
createToggle(visualsPage, "FOV Circle", false, function(state)
	if state then
		FOV.enable()
	else
		FOV.disable()
	end
end)
createToggle(visualsPage, "Rainbow FOV", false, function(state)
	FOV.setRainbow(state)
end)
createCycleButton(visualsPage, "FOV Anchor", { "Mouse", "Center" }, 1, function(mode)
	FOV.setMode(mode)
end)
createSlider(visualsPage, "FOV Radius", 20, 600, 150, 0, function(val)
	FOV.setRadius(val)
end)
createSlider(visualsPage, "FOV Thickness", 1, 8, 2, 0, function(val)
	FOV.setThickness(val)
end)
createToggle(visualsPage, "Target Tracers", false, function(state)
	Tracers.setVisible(state)
end)
createToggle(visualsPage, "Rainbow Tracers", false, function(state)
	Tracers.setRainbow(state)
end)
createCycleButton(visualsPage, "Tracer Type", { "Both", "3D Beam", "2D Line" }, 1, function(t)
	Tracers.setType(t)
end)
createCycleButton(visualsPage, "Tracer Origin", { "Player", "Mouse", "Center", "Bottom" }, 1, function(orig)
	Tracers.setOrigin(orig)
end)
createSlider(visualsPage, "Tracer Thickness", 1, 8, 2, 0, function(val)
	Tracers.setThickness(val)
end)

-- Blacklist Tab
createToggle(blacklistPage, "Blacklist Melee Z", false, function(s)
	Blacklist.set("Melee", "Z", s)
end)
createToggle(blacklistPage, "Blacklist Melee X", false, function(s)
	Blacklist.set("Melee", "X", s)
end)
createToggle(blacklistPage, "Blacklist Sword Z", false, function(s)
	Blacklist.set("Sword", "Z", s)
end)
createToggle(blacklistPage, "Blacklist Sword X", false, function(s)
	Blacklist.set("Sword", "X", s)
end)
createToggle(blacklistPage, "Blacklist Fruit V", false, function(s)
	Blacklist.set("Fruit", "V", s)
end)
createToggle(blacklistPage, "Blacklist Fruit F", false, function(s)
	Blacklist.set("Fruit", "F", s)
end)
createButton(blacklistPage, "Reset All Skill Blacklists", "Reset", function()
	Blacklist.reset()
end)

-- Misc Tab
createButton(miscPage, "Toggle UI Keybind (RightShift)", "Bound")
createButton(miscPage, "Disable All Combat & Visuals", "Stop All", function()
	PlayerAimbot.disable()
	NPCAimbot.disable()
	Core.setLockPlayer(false)
	FOV.disable()
	Tracers.setVisible(false)
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.RightShift then
		ScreenGui.Enabled = not ScreenGui.Enabled
	end
end)

--!strict
-- MONODY v3.7 - Combined Build (Combat + ESP + Mobility + PvP + UI + Soru + Misc + Macro + Backgrounds + Icons)

local env = (typeof(getgenv) == "function" and getgenv()) or (_G :: any)
env.MONODYModules = env.MONODYModules or {}
env.MONODYCombatModules = env.MONODYCombatModules or {}

local registry: { [string]: any } = env.MONODYModules
local combatRegistry: { [string]: any } = env.MONODYCombatModules

local function registerModule(path: string, mod: any): any
	registry[path] = mod
	if string.find(path, "^modules/combat/") then
		combatRegistry[path] = mod
	end
	return mod
end

local function defineModule(path: string, factory: () -> any): any
	if registry[path] then
		return registry[path]
	end
	local mod = factory()
	return registerModule(path, mod)
end

-- ============================================================================
-- COMBAT MODULES
-- ============================================================================
local AimbotCore = defineModule("modules/combat/aimbot_core.lua", function()
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local UserInputService = game:GetService("UserInputService")
	local Workspace = game:GetService("Workspace")
	local Stats = game:GetService("Stats")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	local LocalPlayer = Players.LocalPlayer
	local Camera = Workspace.CurrentCamera
	local SKILL_KEYS = { "Z", "X", "C", "V", "F", "TAP" }

	local Core = {
		PlayerAimEnabled = false,
		NPCAimEnabled = false,
		TeamCheck = false,
		AimMode = "360",
		TargetPriority = "Nearest",
		TargetPart = "Head",
		TargetHitbox = nil :: string?,
		MaxRange = 1000,
		PredictionEnabled = true,
		PredictionAmount = 0.12,
		SelectedPlayer = nil :: Player?,
		FOV = {
			Visible = false,
			Radius = 100,
			Mode = "Center",
			Color = Color3.fromRGB(255, 255, 255),
			Thickness = 1.5,
		},
		Tracers = {
			Visible = false,
			Color = Color3.fromRGB(255, 255, 255),
			Thickness = 1.5,
		},
		CurrentTargetPart = nil :: BasePart?,
		CurrentTargetRawPosition = nil :: Vector3?,
		CurrentTargetPosition = nil :: Vector3?,
		CurrentTargetCharacter = nil :: Model?,
		CurrentTargetIsPlayer = false,
		LockPlayer = false,
		LockedTargetPlayer = nil :: Player?,
		CurrentTool = nil :: Tool?,
		CurrentToolCategory = "Melee",
		CurrentSkillKey = nil :: string?,
		LastSkillTime = 0,
		BlacklistedKeys = {
			Melee = { Z = false, X = false, C = false },
			Sword = { Z = false, X = false },
			Fruit = { Z = false, X = false, C = false, V = false, F = false, TAP = false },
			Gun = { Z = false, X = false },
		} :: { [string]: { [string]: boolean } },
		IsHooked = false,
		RenderConnection = nil :: RBXScriptConnection?,
		CharConnections = {} :: { RBXScriptConnection },
		LastVelocity = nil :: Vector3?,
		LastDirection = nil :: Vector3?,
	}

	local lastFaceTargetTick = 0
	local lastTargetScanTick = 0
	local TARGET_SCAN_INTERVAL = 0.08

	local function getMonodySettings()
		local root = env.MONODY or env.Monody or (_G :: any).MONODY or (_G :: any).Monody
		return root and root.Settings or nil
	end

	local function isAlive(char: Model?): boolean
		if not char then
			return false
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		return hum ~= nil and hum.Health > 0
	end

	local function getHRP(char: Model?): BasePart?
		if not char then
			return nil
		end
		local part = char:FindFirstChild("HumanoidRootPart")
			or char:FindFirstChild("UpperTorso")
			or char:FindFirstChild("Torso")
			or char:FindFirstChild("Head")
		return if part and part:IsA("BasePart") then part else nil
	end

	local function getEntityPart(char: Model?): BasePart?
		if not char then
			return nil
		end
		local settings = getMonodySettings()
		local aimCfg = settings and settings.Aim
		local prefPart = (aimCfg and aimCfg.Hitbox) or Core.TargetHitbox or Core.TargetPart or "HumanoidRootPart"
		local part = char:FindFirstChild(prefPart)
			or char:FindFirstChild("HumanoidRootPart")
			or char:FindFirstChild("UpperTorso")
			or char:FindFirstChild("Torso")
			or char:FindFirstChild("Head")
			or char:FindFirstChildWhichIsA("BasePart")
		return if part and part:IsA("BasePart") then part else nil
	end

	local function isAllyInGui(player: Player?): boolean
		if not player or not LocalPlayer then
			return false
		end
		local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local main = playerGui and playerGui:FindFirstChild("Main")
		local frame = main
			and main:FindFirstChild("Allies")
			and main.Allies:FindFirstChild("Container")
			and main.Allies.Container:FindFirstChild("Allies")
			and main.Allies.Container.Allies:FindFirstChild("ScrollingFrame")
			and main.Allies.Container.Allies.ScrollingFrame:FindFirstChild("Frame")
		return frame ~= nil and frame:FindFirstChild(player.Name) ~= nil
	end

	function Core.isPlayerBlacklisted(player: Player?): boolean
		if not player then
			return false
		end
		local list = env.MONODYBlacklistedPlayers or (_G :: any).MONODYBlacklistedPlayers
		if type(list) == "table" then
			return list[player.UserId] == true or list[player.Name] == true
		end
		return false
	end

	local function isEnemy(targetPlayer: Player?): boolean
		if not targetPlayer or targetPlayer == LocalPlayer then
			return false
		end
		if Core.isPlayerBlacklisted(targetPlayer) or isAllyInGui(targetPlayer) then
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

	function Core.getToolCategory(tool: Instance?): string
		if not tool or not tool:IsA("Tool") then
			return "Melee"
		end
		local tip = string.lower(tool.ToolTip or "")
		if string.find(tip, "melee", 1, true) then return "Melee" end
		if string.find(tip, "sword", 1, true) then return "Sword" end
		if string.find(tip, "fruit", 1, true) then return "Fruit" end
		if string.find(tip, "gun", 1, true) then return "Gun" end

		local name = string.lower(tool.Name)
		local gunNames = { "guitar", "rifle", "cannon", "gun", "slingshot", "kabucha", "bow" }
		for _, g in ipairs(gunNames) do
			if string.find(name, g, 1, true) then return "Gun" end
		end
		local meleeNames = { "claw", "godhuman", "superhuman", "talon", "step", "karate", "breath", "kung fu", "combat", "fist", "sanguine" }
		for _, m in ipairs(meleeNames) do
			if string.find(name, m, 1, true) then return "Melee" end
		end
		if tool.ToolTip == "Blox Fruit" or string.find(name, "fruit", 1, true) or string.find(name, "-", 1, true) then
			return "Fruit"
		end
		return "Sword"
	end

	function Core.isKeyBlacklisted(category: string?, key: string?): boolean
		if not key then
			return false
		end
		local cat = category or Core.CurrentToolCategory or "Melee"
		local catMap = Core.BlacklistedKeys[cat]
		if catMap and catMap[key] == true then
			return true
		end
		if (key == "V" or key == "F" or key == "TAP") and Core.BlacklistedKeys.Fruit and Core.BlacklistedKeys.Fruit[key] == true then
			return true
		end
		local settings = getMonodySettings()
		if settings and type(settings.Blacklist) == "table" then
			local bCat = settings.Blacklist[cat]
			if type(bCat) == "table" and bCat[key] == true then
				return true
			end
		end
		return false
	end

	function Core.getFOVCenter(): Vector2
		Camera = Workspace.CurrentCamera or Camera
		local settings = getMonodySettings()
		local fovCfg = (settings and settings.FOV) or Core.FOV
		if fovCfg.Mode == "Mouse" then
			local p = UserInputService:GetMouseLocation()
			if p.X > 0 and p.Y > 0 then
				return p
			end
		end
		if Camera then
			return Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
		end
		return Vector2.zero
	end

	function Core.getFOVRadius(): number
		local settings = getMonodySettings()
		local fovCfg = (settings and settings.FOV) or Core.FOV
		return tonumber(fovCfg.Radius) or Core.FOV.Radius or 100
	end

	function Core.setFOVRadius(radius: number)
		local clamped = math.clamp(tonumber(radius) or 100, 10, 1200)
		Core.FOV.Radius = clamped
		local settings = getMonodySettings()
		if settings and type(settings.FOV) == "table" then
			settings.FOV.Radius = clamped
		end
	end

	local function isSwordTool(): boolean
		if Core.CurrentToolCategory == "Sword" then
			return true
		end
		local tool = Core.CurrentTool
		if tool then
			return string.find(tool.Name, "Sword", 1, true) ~= nil or string.find(tool.Name, "Buddy", 1, true) ~= nil
		end
		return false
	end

	function Core.predictPosition(targetPart: BasePart?): Vector3?
		if not targetPart then
			return nil
		end
		local char = targetPart.Parent
		if not char or not char:IsA("Model") or not isAlive(char) or isSwordTool() then
			return targetPart.Position
		end
		local settings = getMonodySettings()
		local aimCfg = settings and settings.Aim
		if (aimCfg and aimCfg.Prediction == false) or Core.PredictionEnabled == false then
			return targetPart.Position
		end
		local hrp = getHRP(char) or targetPart
		local vel = hrp.AssemblyLinearVelocity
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
			local net = Stats:FindFirstChild("Network")
			local serverStats = net and net:FindFirstChild("ServerStatsItem")
			local dataPing = serverStats and serverStats:FindFirstChild("Data Ping")
			if dataPing and (dataPing :: any).GetValue then
				ping = ((dataPing :: any):GetValue() :: number) / 1000
			end
		end)
		ping = math.clamp(ping, 0, 0.25)
		local factor = ((aimCfg and aimCfg.PredictionAmount) or Core.PredictionAmount or 0.12) + ping
		if speed > 100 then
			factor = math.min(factor, 0.14)
		end
		return targetPart.Position + (vel * factor)
	end

	local function resolvePlayerTarget(lpHRP: BasePart): (BasePart?, Vector3?, Model?)
		Camera = Workspace.CurrentCamera or Camera
		if not Camera then
			return nil, nil, nil
		end
		local settings = getMonodySettings()
		local aimCfg = settings and settings.Aim
		local maxRange = (aimCfg and aimCfg.MaxRange) or Core.MaxRange or 1000
		local aimMode = (aimCfg and aimCfg.Mode) or Core.AimMode or "360"
		local priority = (aimCfg and aimCfg.Priority) or Core.TargetPriority or "Nearest"
		local fovCenter = Core.getFOVCenter()
		local fovRadius = Core.getFOVRadius()
		local myPos = lpHRP.Position

		if Core.SelectedPlayer and Core.SelectedPlayer ~= LocalPlayer and isAlive(Core.SelectedPlayer.Character) then
			local part = getEntityPart(Core.SelectedPlayer.Character)
			if part and (part.Position - myPos).Magnitude <= maxRange then
				return part, Core.predictPosition(part), Core.SelectedPlayer.Character
			end
		end

		if Core.LockPlayer and Core.LockedTargetPlayer and Core.LockedTargetPlayer ~= LocalPlayer and isAlive(Core.LockedTargetPlayer.Character) and not Core.isPlayerBlacklisted(Core.LockedTargetPlayer) then
			local part = getEntityPart(Core.LockedTargetPlayer.Character)
			if part and (part.Position - myPos).Magnitude <= maxRange then
				return part, Core.predictPosition(part), Core.LockedTargetPlayer.Character
			end
			Core.LockedTargetPlayer = nil
		end

		local bestPart: BasePart? = nil
		local bestScore = math.huge
		local bestChar: Model? = nil
		local bestPlayer: Player? = nil

		for _, pl in ipairs(Players:GetPlayers()) do
			local char = pl.Character
			if pl ~= LocalPlayer and isEnemy(pl) and isAlive(char) and char then
				local part = getEntityPart(char)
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
							end
						else
							allowed = true
						end

						if allowed then
							local score = distScore
							if priority == "Low HP" then
								local hum = char:FindFirstChildOfClass("Humanoid")
								score = if hum then hum.Health else distScore
							elseif priority == "Looking At Me" then
								local plHRP = getHRP(char)
								if plHRP then
									local toMe = (myPos - plHRP.Position).Unit
									score = 1 - plHRP.CFrame.LookVector:Dot(toMe)
								end
							end
							if score < bestScore then
								bestScore = score
								bestPart = part
								bestChar = char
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

	local function isAttackableNPC(entity: Instance): boolean
		if not entity:IsA("Model") then return false end
		if Players:GetPlayerFromCharacter(entity) ~= nil or not isAlive(entity) then return false end
		if entity:FindFirstChildWhichIsA("Dialog") or entity:FindFirstChildWhichIsA("ClickDetector") then return false end
		if entity:FindFirstChild("Quest") or entity:FindFirstChild("QuestGiver") or entity:FindFirstChild("Dialogue") then return false end
		local name = string.lower(entity.Name)
		local nonCombat = { "quest", "dealer", "shop", "spawn", "trainer", "boat", "blacksmith", "recruiter", "hunter", "luxury", "garrick" }
		for _, kw in ipairs(nonCombat) do
			if string.find(name, kw, 1, true) then return false end
		end
		return true
	end

	local function resolveNPCTarget(lpHRP: BasePart): (BasePart?, Vector3?, Model?)
		Camera = Workspace.CurrentCamera or Camera
		if not Camera then return nil, nil, nil end
		local settings = getMonodySettings()
		local aimCfg = settings and settings.Aim
		local maxRange = (aimCfg and aimCfg.MaxRange) or Core.MaxRange or 1000
		local aimMode = (aimCfg and aimCfg.Mode) or Core.AimMode or "360"
		local fovCenter = Core.getFOVCenter()
		local fovRadius = Core.getFOVRadius()
		local myPos = lpHRP.Position
		local closestPart: BasePart? = nil
		local shortestDist = math.huge
		local targetChar: Model? = nil

		local function scanEntity(entity: Instance)
			if not isAttackableNPC(entity) then return end
			local model = entity :: Model
			local part = getEntityPart(model)
			if not part then return end
			local worldDist = (part.Position - myPos).Magnitude
			if worldDist > maxRange then return end
			if aimMode == "FOV" then
				local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
				if onScreen then
					local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - fovCenter).Magnitude
					if screenDist <= fovRadius and screenDist < shortestDist then
						shortestDist = screenDist
						closestPart = part
						targetChar = model
					end
				end
			elseif aimMode == "180" then
				local dir = (part.Position - myPos).Unit
				if lpHRP.CFrame.LookVector:Dot(dir) >= 0 and worldDist < shortestDist then
					shortestDist = worldDist
					closestPart = part
					targetChar = model
				end
			elseif worldDist < shortestDist then
				shortestDist = worldDist
				closestPart = part
				targetChar = model
			end
		end

		for _, folderName in ipairs({ "Enemies", "Characters" }) do
			local folder = Workspace:FindFirstChild(folderName)
			if folder then
				for _, child in ipairs(folder:GetChildren()) do
					scanEntity(child)
				end
			end
		end

		if closestPart then
			return closestPart, Core.predictPosition(closestPart), targetChar
		end
		return nil, nil, nil
	end

	function Core.resolveAnyTarget(): (BasePart?, Vector3?, Model?)
		local char = LocalPlayer and LocalPlayer.Character
		local lpHRP = getHRP(char)
		if not lpHRP then return nil, nil, nil end
		if Core.PlayerAimEnabled then
			local pPart, pPos, pChar = resolvePlayerTarget(lpHRP)
			if pPart and pPos then return pPart, pPos, pChar end
			if not Core.NPCAimEnabled then return nil, nil, nil end
		end
		if Core.NPCAimEnabled then
			local nPart, nPos, nChar = resolveNPCTarget(lpHRP)
			if nPart and nPos then return nPart, nPos, nChar end
			return nil, nil, nil
		end
		local pPart, pPos, pChar = resolvePlayerTarget(lpHRP)
		if pPart and pPos then return pPart, pPos, pChar end
		return resolveNPCTarget(lpHRP)
	end

	function Core.faceTarget(targetPos: Vector3?)
		if not targetPos then return end
		local now = os.clock()
		if (now - lastFaceTargetTick) < 0.1 then return end
		lastFaceTargetTick = now
		pcall(function()
			local char = LocalPlayer and LocalPlayer.Character
			local hrp = getHRP(char)
			if not hrp or not hrp.Parent then return end
			local currentPos = hrp.Position
			local diff = Vector3.new(targetPos.X, currentPos.Y, targetPos.Z) - currentPos
			if diff.Magnitude < 0.5 then return end
			local look = diff.Unit
			if look.X == look.X and look.Z == look.Z then
				hrp.CFrame = CFrame.lookAt(currentPos, currentPos + look, Vector3.new(0, 1, 0))
			end
		end)
	end

	function Core.setCurrentSkillKey(key: string?)
		Core.CurrentSkillKey = key
		Core.LastSkillTime = os.clock()
		if (Core.PlayerAimEnabled or Core.NPCAimEnabled) and Core.CurrentTargetPart and key then
			local targetPart = Core.CurrentTargetPart
			if not Core.isKeyBlacklisted(Core.CurrentToolCategory, key) then
				task.spawn(function() Core.faceTarget(targetPart.Position) end)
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

	local function getSkillKeyFromArgs(args: { any }): string?
		for _, arg in ipairs(args) do
			if type(arg) == "string" and table.find(SKILL_KEYS, arg) then
				return arg
			end
		end
		return nil
	end

	local function getActiveTargetPart(): BasePart?
		local g = _G :: any
		return Core.CurrentTargetPart or g.currentMONODYTarget or g.MONODYSilentAimTarget or g.currentSilentAimTarget
	end

	local function getActiveTargetPosition(): Vector3?
		local part = getActiveTargetPart()
		if isSwordTool() and Core.CurrentTargetRawPosition then
			return Core.CurrentTargetRawPosition
		end
		return (part and part.Position) or Core.CurrentTargetPosition or Core.CurrentTargetRawPosition
	end

	function Core.installHooks()
		if Core.IsHooked then return end
		Core.IsHooked = true
		local g = _G :: any
		local mouse = LocalPlayer and LocalPlayer:GetMouse()
		local hookMeta = (typeof(hookmetamethod) == "function") and hookmetamethod or nil
		local newClosure = (typeof(newcclosure) == "function") and newcclosure or function(fn) return fn end
		local checkCaller = (typeof(checkcaller) == "function") and checkcaller or nil

		if mouse and hookMeta then
			pcall(function()
				local oldIndex: any
				oldIndex = hookMeta(game, "__index", newClosure(function(self: any, key: any)
					if self ~= mouse or (checkCaller and checkCaller()) then
						return oldIndex(self, key)
					end
					if key ~= "Hit" and key ~= "Target" and key ~= "UnitRay" and key ~= "Origin" and key ~= "Direction" then
						return oldIndex(self, key)
					end
					local target = getActiveTargetPart()
					local active = Core.LockPlayer or Core.PlayerAimEnabled or Core.NPCAimEnabled or g.MONODYSilentAimM1R or g.MONODYSilentAimSkill or g.G_SilentAimM1R or g.G_SilentAimSkill
					if active and target then
						local activeKey = Core.CurrentSkillKey
						if activeKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey) then
							return oldIndex(self, key)
						end
						local tp = getActiveTargetPosition()
						if tp and tp.X == tp.X then
							local cam = Camera or Workspace.CurrentCamera
							local cp = cam and cam.CFrame.Position or Vector3.zero
							if key == "Hit" then return CFrame.new(tp) end
							if key == "Target" then return target end
							if key == "UnitRay" then
								local diff = tp - cp
								if diff.Magnitude > 0.01 then return Ray.new(cp, diff.Unit) end
							elseif key == "Origin" then
								return CFrame.new(cp, tp)
							elseif key == "Direction" then
								local diff = tp - cp
								if diff.Magnitude > 0.01 then return diff.Unit end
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
				pcall(function() mouseModInstance = ReplicatedStorage:WaitForChild("Mouse", 2) end)
			end
			if not mouseModInstance or typeof(getrawmetatable) ~= "function" then return end
			local ok, mouseMod = pcall(require, mouseModInstance)
			if not ok or type(mouseMod) ~= "table" then return end
			pcall(function()
				local realStore: { [string]: any } = {
					Hit = rawget(mouseMod, "Hit"),
					Target = rawget(mouseMod, "Target"),
				}
				local mmt = getrawmetatable(mouseMod) or {}
				if typeof(setreadonly) == "function" then pcall(setreadonly, mmt, false) end
				rawset(mouseMod, "Hit", nil)
				rawset(mouseMod, "Target", nil)
				mmt.__index = function(self: any, key: any)
					local target = getActiveTargetPart()
					local active = Core.PlayerAimEnabled or Core.NPCAimEnabled or g.MONODYSilentAimSkill or g.G_SilentAimSkill
					if active and target then
						local activeKey = Core.CurrentSkillKey
						if activeKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey) then
							return realStore[key] or rawget(self, key)
						end
						local tp = getActiveTargetPosition()
						if tp then
							if key == "Hit" then return CFrame.new(tp) end
							if key == "Target" then return target end
						end
					end
					return realStore[key] or rawget(self, key)
				end
				mmt.__newindex = function(self: any, key: any, value: any)
					if key == "Hit" or key == "Target" then realStore[key] = value else rawset(self, key, value) end
				end
				setmetatable(mouseMod, mmt)
				if typeof(setreadonly) == "function" then pcall(setreadonly, mmt, true) end
			end)
		end

		hookMouseModule()
		task.spawn(function() task.wait(1) hookMouseModule() end)

		if hookMeta and typeof(getnamecallmethod) == "function" then
			pcall(function()
				local oldNamecall: any
				oldNamecall = hookMeta(game, "__namecall", newClosure(function(self: any, ...)
					local method = getnamecallmethod()
					local args = { ... }
					if args[1] == "TAP" then return oldNamecall(self, ...) end
					local skillKey = getSkillKeyFromArgs(args)
					if skillKey then Core.setCurrentSkillKey(skillKey) end
					local activeKey = skillKey or Core.CurrentSkillKey
					local blacklisted = activeKey ~= nil and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey)
					if not blacklisted and (Core.LockPlayer or Core.PlayerAimEnabled or Core.NPCAimEnabled) and Core.CurrentTargetPart then
						local targetPos = getActiveTargetPosition()
						if targetPos and (method == "FireServer" or method == "InvokeServer") then
							local sName = tostring(self)
							if sName == "RemoteEvent" or sName == "CommE" or sName == "RemoteFunction" or sName == "CommF_" then
								for i, v in ipairs(args) do
									if typeof(v) == "Vector3" then args[i] = targetPos end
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

	local function isCurrentTargetValid(targetPart: BasePart?, targetChar: Model?, lpHRP: BasePart, maxRange: number): boolean
		if not targetPart or not targetPart.Parent or not targetChar or not targetChar.Parent then return false end
		if not isAlive(targetChar) then return false end
		return (targetPart.Position - lpHRP.Position).Magnitude <= (maxRange + 50)
	end

	local function syncGlobals(part: BasePart?)
		local g = _G :: any
		g.currentMONODYTarget = part
		g.MONODYSilentAimTarget = part
		g.currentSilentAimTarget = part
	end

	local function updateTargetCycle()
		pcall(function()
			Camera = Workspace.CurrentCamera or Camera
			local char = LocalPlayer and LocalPlayer.Character
			local lpHRP = getHRP(char)
			if not lpHRP or (not Core.LockPlayer and not Core.PlayerAimEnabled and not Core.NPCAimEnabled) then
				Core.CurrentTargetPart = nil
				Core.CurrentTargetRawPosition = nil
				Core.CurrentTargetPosition = nil
				Core.CurrentTargetCharacter = nil
				return
			end
			local settings = getMonodySettings()
			local aimCfg = settings and settings.Aim
			local maxRange = (aimCfg and aimCfg.MaxRange) or Core.MaxRange or 1000
			local now = os.clock()

			if Core.LockPlayer then
				if not Core.LockedTargetPlayer or not isAlive(Core.LockedTargetPlayer.Character) then
					local myPos = lpHRP.Position
					local closestPlayer: Player? = nil
					local closestDist = maxRange
					for _, p in ipairs(Players:GetPlayers()) do
						if p ~= LocalPlayer and isEnemy(p) and isAlive(p.Character) then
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
						syncGlobals(tPart)
						local cam = Workspace.CurrentCamera
						if cam and tPart.Parent then
							local camPos = cam.CFrame.Position
							local aimPos = tPart.Position + Vector3.new(0, 1.5, 0)
							local diff = aimPos - camPos
							if diff.Magnitude > 0.5 and aimPos.X == aimPos.X and camPos.X == camPos.X then
								cam.CFrame = CFrame.lookAt(camPos, aimPos)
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
			local targetPart: BasePart? = nil
			local predictedPos: Vector3? = nil
			local targetChar: Model? = nil
			if Core.PlayerAimEnabled then
				targetPart, predictedPos, targetChar = resolvePlayerTarget(lpHRP)
				if targetPart then Core.CurrentTargetIsPlayer = true end
			end
			if not targetPart and Core.NPCAimEnabled then
				targetPart, predictedPos, targetChar = resolveNPCTarget(lpHRP)
				if targetPart then Core.CurrentTargetIsPlayer = false end
			end
			Core.CurrentTargetPart = targetPart
			Core.CurrentTargetRawPosition = targetPart and targetPart.Position or nil
			Core.CurrentTargetPosition = predictedPos
			Core.CurrentTargetCharacter = targetChar
			syncGlobals(targetPart)
		end)
	end

	function Core.startLoop()
		if Core.RenderConnection then return end
		Core.installHooks()
		lastTargetScanTick = 0
		Core.RenderConnection = RunService.RenderStepped:Connect(updateTargetCycle)
	end

	function Core.stopLoop()
		if Core.PlayerAimEnabled or Core.NPCAimEnabled or Core.LockPlayer then return end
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

	local function setupCharacter(char: Model)
		for _, c in ipairs(Core.CharConnections) do pcall(function() c:Disconnect() end) end
		table.clear(Core.CharConnections)
		local function checkTool(child: Instance)
			if child:IsA("Tool") then
				Core.CurrentTool = child
				Core.CurrentToolCategory = Core.getToolCategory(child)
				Core.CurrentSkillKey = nil
				table.insert(Core.CharConnections, child.AncestryChanged:Connect(function(_, parent)
					if not parent and Core.CurrentTool == child then Core.CurrentTool = nil end
				end))
			end
		end
		for _, child in ipairs(char:GetChildren()) do checkTool(child) end
		table.insert(Core.CharConnections, char.ChildAdded:Connect(checkTool))
		table.insert(Core.CharConnections, char.ChildRemoved:Connect(function(child: Instance)
			if child == Core.CurrentTool then Core.CurrentTool = nil end
		end))
	end

	if LocalPlayer then
		LocalPlayer.CharacterAdded:Connect(setupCharacter)
		if LocalPlayer.Character then setupCharacter(LocalPlayer.Character) end
	end

	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed then return end
		local keyMap: { [Enum.KeyCode]: string } = {
			[Enum.KeyCode.Z] = "Z",
			[Enum.KeyCode.X] = "X",
			[Enum.KeyCode.C] = "C",
			[Enum.KeyCode.V] = "V",
			[Enum.KeyCode.F] = "F",
		}
		local mapped = keyMap[input.KeyCode]
		if mapped then Core.setCurrentSkillKey(mapped) end
	end)

	task.spawn(function()
		if not LocalPlayer then return end
		local pGui = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 10)
		if not pGui then return end
		local main = pGui:WaitForChild("Main", 10)
		local skills = main and main:WaitForChild("Skills", 10)
		if not skills then return end
		local function hookBtn(btn: Instance)
			if (btn:IsA("ImageButton") or btn:IsA("TextButton")) and table.find(SKILL_KEYS, btn.Name) then
				btn.Activated:Connect(function() Core.setCurrentSkillKey(btn.Name) end)
			end
		end
		for _, wf in ipairs(skills:GetChildren()) do
			if wf:IsA("GuiObject") then
				for _, b in ipairs(wf:GetChildren()) do hookBtn(b) end
			end
		end
	end)

	function Core.setLockPlayer(state: boolean)
		Core.LockPlayer = (state == true)
		if state then
			local char = LocalPlayer and LocalPlayer.Character
			local lpHRP = getHRP(char)
			if lpHRP then
				local myPos = lpHRP.Position
				local closestPlayer: Player? = nil
				local closestDist = 2000
				for _, p in ipairs(Players:GetPlayers()) do
					if p ~= LocalPlayer and isEnemy(p) and isAlive(p.Character) then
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

	function Core.toggleLockPlayer(): boolean
		Core.setLockPlayer(not Core.LockPlayer)
		return Core.LockPlayer
	end

	env.MONODYCombatCore = Core
	env.DarlingCombatCore = Core
	(_G :: any).MONODYCombatCore = Core
	(_G :: any).DarlingCombatCore = Core
	pcall(function() Core.installHooks() end)
	return Core
end)

local Blacklist = defineModule("modules/combat/blacklist.lua", function()
	local Mod = {}
	local function getSettingsBlacklist(): { [string]: { [string]: boolean } }?
		local root = env.MONODY or env.Monody or (_G :: any).MONODY or env.DarlingHub or (_G :: any).DarlingHub
		if root and type(root.Settings) == "table" and type(root.Settings.Blacklist) == "table" then
			return root.Settings.Blacklist
		end
		return nil
	end

	function Mod.set(category: string, key: string, state: boolean)
		local boolState = (state == true)
		if AimbotCore and type(AimbotCore.BlacklistedKeys) == "table" and type(AimbotCore.BlacklistedKeys[category]) == "table" then
			AimbotCore.BlacklistedKeys[category][key] = boolState
		end
		local settingsBl = getSettingsBlacklist()
		if settingsBl and type(settingsBl[category]) == "table" then
			settingsBl[category][key] = boolState
		end
	end

	function Mod.add(category: string, key: string) Mod.set(category, key, true) end
	function Mod.remove(category: string, key: string) Mod.set(category, key, false) end

	function Mod.get(category: string, key: string): boolean
		if AimbotCore and type(AimbotCore.BlacklistedKeys) == "table" and type(AimbotCore.BlacklistedKeys[category]) == "table" then
			if AimbotCore.BlacklistedKeys[category][key] ~= nil then
				return AimbotCore.BlacklistedKeys[category][key] == true
			end
		end
		local settingsBl = getSettingsBlacklist()
		if settingsBl and type(settingsBl[category]) == "table" and settingsBl[category][key] ~= nil then
			return settingsBl[category][key] == true
		end
		return false
	end

	function Mod.reset()
		if AimbotCore and type(AimbotCore.BlacklistedKeys) == "table" then
			for _, keys in pairs(AimbotCore.BlacklistedKeys) do
				if type(keys) == "table" then
					for k in pairs(keys) do keys[k] = false end
				end
			end
		end
		local settingsBl = getSettingsBlacklist()
		if settingsBl then
			for _, keys in pairs(settingsBl) do
				if type(keys) == "table" then
					for k in pairs(keys) do keys[k] = false end
				end
			end
		end
	end

	function Mod.apply(selection: any)
		Mod.reset()
		if type(selection) ~= "table" then return end
		for k, v in pairs(selection) do
			local item: string? = if type(v) == "string" then v elseif v == true and type(k) == "string" then k else nil
			if item then
				local cat, key = string.match(item, "^(%a+)%s+(%a+)$")
				if cat and key then Mod.set(cat, key, true) end
			end
		end
	end

	function Mod.getTable(): { [string]: { [string]: boolean } }?
		if AimbotCore and type(AimbotCore.BlacklistedKeys) == "table" then
			return AimbotCore.BlacklistedKeys
		end
		return getSettingsBlacklist()
	end

	return Mod
end)

local FOV = defineModule("modules/combat/fov.lua", function()
	local RunService = game:GetService("RunService")
	local UserInputService = game:GetService("UserInputService")
	local Workspace = game:GetService("Workspace")
	local Players = game:GetService("Players")
	local CoreGui = game:GetService("CoreGui")
	local LocalPlayer = Players.LocalPlayer

	local Mod = {}
	local isEnabled = false
	local renderConnection: RBXScriptConnection? = nil
	local currentRadius = 150
	local currentThickness = 2
	local currentColor = Color3.fromRGB(255, 255, 255)
	local currentMode = "Mouse"
	local rainbowEnabled = true
	local currentAimMode = "360"
	local overlayGui: ScreenGui? = nil
	local ringFrame: Frame? = nil
	local ringStroke: UIStroke? = nil
	local ringGradient: UIGradient? = nil
	local drawingCircle: any = nil
	local hasDrawing = (typeof(Drawing) == "table" or typeof(Drawing) == "userdata") and (typeof((Drawing :: any).new) == "function")

	local function isAimModeFov(): boolean
		local root = env.MONODY or env.Monody or (_G :: any).MONODY or env.DarlingX or (_G :: any).DarlingX
		if root and type(root.Settings) == "table" and type(root.Settings.Aim) == "table" and root.Settings.Aim.Mode then
			return string.upper(tostring(root.Settings.Aim.Mode)) == "FOV"
		end
		if AimbotCore and AimbotCore.AimMode then
			return string.upper(tostring(AimbotCore.AimMode)) == "FOV"
		end
		return string.upper(currentAimMode) == "FOV"
	end

	local function safeParentGui(gui: GuiObject): boolean
		if typeof(gethui) == "function" then
			local ok, h = pcall(gethui)
			if ok and h and typeof(h) == "Instance" then
				local okP = pcall(function() gui.Parent = h end)
				if okP and gui.Parent == h then return true end
			end
		end
		local lp = Players.LocalPlayer or LocalPlayer
		if lp then
			local pg = lp:FindFirstChildOfClass("PlayerGui") or lp:FindFirstChild("PlayerGui")
			if pg then
				local okP = pcall(function() gui.Parent = pg end)
				if okP and gui.Parent == pg then return true end
			end
		end
		if CoreGui then
			local okP = pcall(function() gui.Parent = CoreGui end)
			if okP and gui.Parent == CoreGui then return true end
		end
		return gui.Parent ~= nil
	end

	local function makeRainbowSequence(): ColorSequence
		local kps: { ColorSequenceKeypoint } = {}
		for i = 0, 6 do
			table.insert(kps, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 0.85, 1)))
		end
		return ColorSequence.new(kps)
	end

	local function makeSolidSequence(color: Color3): ColorSequence
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, color),
			ColorSequenceKeypoint.new(1, color),
		})
	end

	local function cleanupGui()
		if renderConnection then renderConnection:Disconnect(); renderConnection = nil end
		if overlayGui then overlayGui:Destroy(); overlayGui = nil end
		ringFrame = nil; ringStroke = nil; ringGradient = nil
	end

	local function buildFovGui(): boolean
		if overlayGui and overlayGui.Parent and ringFrame and ringFrame.Parent then return true end
		cleanupGui()
		local gui = Instance.new("ScreenGui")
		gui.Name = "MONODY_FOV"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 1000000
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.Enabled = true
		if typeof(syn) == "table" and typeof((syn :: any).protect_gui) == "function" then
			pcall((syn :: any).protect_gui, gui)
		end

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
		stroke.Color = if rainbowEnabled then Color3.fromRGB(255, 255, 255) else currentColor
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Transparency = 0
		stroke.Parent = frame

		local gradient = Instance.new("UIGradient")
		gradient.Color = if rainbowEnabled then makeRainbowSequence() else makeSolidSequence(currentColor)
		gradient.Parent = stroke

		if not safeParentGui(gui) then gui:Destroy(); return false end
		overlayGui = gui; ringFrame = frame; ringStroke = stroke; ringGradient = gradient
		return true
	end

	local function updateDrawingCircle(posX: number, posY: number, col: Color3)
		if not hasDrawing then return end
		if not drawingCircle then
			pcall(function()
				drawingCircle = (Drawing :: any).new("Circle")
				drawingCircle.Filled = false
				drawingCircle.Transparency = 1
			end)
		end
		if drawingCircle then
			pcall(function()
				drawingCircle.Visible = isEnabled and isAimModeFov()
				drawingCircle.Radius = currentRadius
				drawingCircle.Thickness = currentThickness
				drawingCircle.Position = Vector2.new(posX, posY)
				drawingCircle.Color = col
			end)
		end
	end

	local function onRender()
		if not isEnabled then return end
		if not isAimModeFov() then
			if ringFrame and ringFrame.Visible then ringFrame.Visible = false end
			if drawingCircle then pcall(function() drawingCircle.Visible = false end) end
			return
		end
		local activeColor = currentColor
		if rainbowEnabled then
			activeColor = Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1)
			if ringGradient then ringGradient.Rotation = (os.clock() * 90) % 360 end
			if ringStroke then ringStroke.Color = activeColor end
		elseif ringStroke then
			ringStroke.Color = currentColor
		end

		local screenPos = Vector2.zero
		local cam = Workspace.CurrentCamera
		if UserInputService.TouchEnabled or currentMode == "Center" then
			if ringFrame then ringFrame.Position = UDim2.fromScale(0.5, 0.5) end
			if cam then screenPos = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2) end
		else
			local mousePos = UserInputService:GetMouseLocation()
			screenPos = mousePos
			if ringFrame then ringFrame.Position = UDim2.fromOffset(mousePos.X, mousePos.Y) end
		end
		if ringFrame and not ringFrame.Visible then ringFrame.Visible = true end
		updateDrawingCircle(screenPos.X, screenPos.Y, activeColor)
	end

	function Mod.enable()
		if isEnabled then return end
		isEnabled = true
		buildFovGui()
		if ringFrame then
			ringFrame.Size = UDim2.fromOffset(currentRadius * 2, currentRadius * 2)
			ringFrame.Visible = isAimModeFov()
		end
		if not renderConnection then renderConnection = RunService.RenderStepped:Connect(onRender) end
		if AimbotCore and type(AimbotCore.setFOVRadius) == "function" then AimbotCore.setFOVRadius(currentRadius) end
	end

	function Mod.disable()
		isEnabled = false
		if drawingCircle then pcall(function() drawingCircle.Visible = false end) end
		cleanupGui()
	end

	function Mod.toggle(state: boolean?): boolean
		local targetState = if state == nil then not isEnabled else (state == true)
		if targetState then Mod.enable() else Mod.disable() end
		return isEnabled
	end

	function Mod.setRadius(radius: number)
		currentRadius = math.clamp(tonumber(radius) or 150, 10, 1200)
		if ringFrame then ringFrame.Size = UDim2.fromOffset(currentRadius * 2, currentRadius * 2) end
		if AimbotCore and type(AimbotCore.setFOVRadius) == "function" then AimbotCore.setFOVRadius(currentRadius) end
	end

	function Mod.setColor(color: any)
		if color == "Rainbow" or (typeof(color) == "string" and string.lower(color) == "rainbow") then
			Mod.setRainbow(true)
		elseif typeof(color) == "Color3" then
			rainbowEnabled = false; currentColor = color
			if ringGradient then ringGradient.Color = makeSolidSequence(color); ringGradient.Rotation = 0 end
		end
	end

	function Mod.setThickness(thickness: number)
		currentThickness = math.clamp(tonumber(thickness) or 2, 1, 10)
		if ringStroke then ringStroke.Thickness = currentThickness end
	end

	function Mod.setMode(mode: string)
		if mode == "Center" or mode == "Mouse" then currentMode = mode end
	end

	function Mod.setRainbow(enabled: boolean)
		rainbowEnabled = (enabled == true)
		if ringGradient then
			if rainbowEnabled then ringGradient.Color = makeRainbowSequence()
			else ringGradient.Color = makeSolidSequence(currentColor); ringGradient.Rotation = 0 end
		end
	end

	function Mod.getRadius(): number return currentRadius end
	function Mod.isEnabled(): boolean return isEnabled end
	function Mod.setAimMode(mode: string?)
		currentAimMode = tostring(mode or "")
		local shouldShow = isEnabled and isAimModeFov()
		if ringFrame then ringFrame.Visible = shouldShow end
		if drawingCircle then pcall(function() drawingCircle.Visible = shouldShow end) end
	end
	Mod.isAimModeFov = isAimModeFov
	function Mod.destroy()
		Mod.disable()
		if drawingCircle then pcall(function() drawingCircle:Remove() end); drawingCircle = nil end
	end

	return Mod
end)

local NPCAimbot = defineModule("modules/combat/npc_aimbot.lua", function()
	local Mod = {}
	function Mod.enable(): boolean
		if not AimbotCore then return false end
		AimbotCore.NPCAimEnabled = true
		if type(AimbotCore.startLoop) == "function" then AimbotCore.startLoop() end
		return true
	end
	function Mod.disable()
		if not AimbotCore then return end
		AimbotCore.NPCAimEnabled = false
		local g = _G :: any
		g.MONODYNPCSilentAim = false; g.G_NPCSilentAim = false
		if not AimbotCore.PlayerAimEnabled and not AimbotCore.LockPlayer then
			g.currentMONODYTarget = nil; g.MONODYSilentAimTarget = nil; g.currentSilentAimTarget = nil
		end
		if type(AimbotCore.stopLoop) == "function" then AimbotCore.stopLoop() end
	end
	function Mod.setMaxRange(range: number)
		if AimbotCore and type(range) == "number" then AimbotCore.MaxRange = range end
	end
	function Mod.isEnabled(): boolean
		return if AimbotCore then AimbotCore.NPCAimEnabled == true else false
	end
	return Mod
end)

local PlayerAimbot = defineModule("modules/combat/player_aimbot.lua", function()
	local Players = game:GetService("Players")
	local Mod = {}
	function Mod.enable(): boolean
		if not AimbotCore then return false end
		AimbotCore.PlayerAimEnabled = true
		if type(AimbotCore.startLoop) == "function" then AimbotCore.startLoop() end
		return true
	end
	function Mod.disable()
		if not AimbotCore then return end
		AimbotCore.PlayerAimEnabled = false
		local g = _G :: any
		g.MONODYPlayerSilentAim = false; g.G_PlayerSilentAim = false
		if not AimbotCore.NPCAimEnabled and not AimbotCore.LockPlayer then
			g.currentMONODYTarget = nil; g.MONODYSilentAimTarget = nil; g.currentSilentAimTarget = nil
		end
		if type(AimbotCore.stopLoop) == "function" then AimbotCore.stopLoop() end
	end
	function Mod.setHitbox(part: string)
		if AimbotCore and type(part) == "string" then AimbotCore.TargetHitbox = part; AimbotCore.TargetPart = part end
	end
	function Mod.setTeamCheck(state: boolean)
		if AimbotCore then AimbotCore.TeamCheck = (state == true) end
	end
	function Mod.setPriority(prio: string)
		if AimbotCore and type(prio) == "string" then AimbotCore.TargetPriority = prio end
	end
	function Mod.setAimMode(mode: string)
		if AimbotCore and type(mode) == "string" then AimbotCore.AimMode = mode end
	end
	function Mod.setSelectedPlayer(name: string?)
		if not AimbotCore then return end
		if not name or name == "" or name == "None" then AimbotCore.SelectedPlayer = nil
		else AimbotCore.SelectedPlayer = Players:FindFirstChild(name) end
	end
	function Mod.setMaxRange(range: number)
		if AimbotCore and type(range) == "number" then AimbotCore.MaxRange = range end
	end
	function Mod.setPrediction(enabled: boolean?, amount: number?)
		if not AimbotCore then return end
		if enabled ~= nil then AimbotCore.PredictionEnabled = (enabled == true) end
		if type(amount) == "number" then AimbotCore.PredictionAmount = amount end
	end
	function Mod.isEnabled(): boolean
		return if AimbotCore then AimbotCore.PlayerAimEnabled == true else false
	end
	return Mod
end)

local Tracers = defineModule("modules/combat/tracers.lua", function()
	local RunService = game:GetService("RunService")
	local UserInputService = game:GetService("UserInputService")
	local Workspace = game:GetService("Workspace")
	local Players = game:GetService("Players")
	local CoreGui = game:GetService("CoreGui")
	local LocalPlayer = Players.LocalPlayer

	local Mod = {}
	local isEnabled = false
	local renderConnection: RBXScriptConnection? = nil
	local currentThickness = 2
	local currentColor = Color3.fromRGB(255, 255, 255)
	local currentOrigin = "Player"
	local currentType = "Both"
	local rainbowEnabled = true
	local tracerHolder: Part? = nil
	local tracerAttachment0: Attachment? = nil
	local tracerAttachment1: Attachment? = nil
	local tracerBeam: Beam? = nil
	local drawingLine: any = nil
	local hasDrawing = (typeof(Drawing) == "table" or typeof(Drawing) == "userdata") and (typeof((Drawing :: any).new) == "function")
	local overlayGui: ScreenGui? = nil
	local guiLine: Frame? = nil

	local function makeRainbowSequence(offset: number?): ColorSequence
		local shift = offset or 0
		local kps: { ColorSequenceKeypoint } = {}
		for i = 0, 6 do
			local h = ((i / 6) + shift) % 1
			table.insert(kps, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(h, 0.85, 1)))
		end
		return ColorSequence.new(kps)
	end

	local function safeParentGui(gui: GuiObject): boolean
		if typeof(gethui) == "function" then
			local ok, h = pcall(gethui)
			if ok and h and typeof(h) == "Instance" then
				local okP = pcall(function() gui.Parent = h end)
				if okP and gui.Parent == h then return true end
			end
		end
		local lp = Players.LocalPlayer or LocalPlayer
		if lp then
			local pg = lp:FindFirstChildOfClass("PlayerGui") or lp:FindFirstChild("PlayerGui")
			if pg then
				local okP = pcall(function() gui.Parent = pg end)
				if okP and gui.Parent == pg then return true end
			end
		end
		if CoreGui then
			local okP = pcall(function() gui.Parent = CoreGui end)
			if okP and gui.Parent == CoreGui then return true end
		end
		return gui.Parent ~= nil
	end

	local function getOverlayGui(): ScreenGui?
		if overlayGui and overlayGui.Parent then return overlayGui end
		local gui = Instance.new("ScreenGui")
		gui.Name = "MONODY_Tracers_Overlay"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 2147483647
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.Enabled = true
		pcall(function() gui.ScreenInsets = Enum.ScreenInsets.None end)
		if typeof(syn) == "table" and typeof((syn :: any).protect_gui) == "function" then
			pcall((syn :: any).protect_gui, gui)
		end
		if not safeParentGui(gui) then gui:Destroy(); return nil end
		overlayGui = gui
		return overlayGui
	end

	local function ensureGuiLine(): Frame?
		if guiLine and guiLine.Parent then return guiLine end
		local overlay = getOverlayGui()
		if not overlay then return nil end
		local line = Instance.new("Frame")
		line.Name = "TracerLine"
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.BorderSizePixel = 0
		line.BackgroundColor3 = currentColor
		line.BackgroundTransparency = 0
		line.ZIndex = 10000
		line.Visible = false
		line.Parent = overlay
		guiLine = line
		return guiLine
	end

	local function ensureDrawingLine(): any
		if not hasDrawing then return nil end
		if drawingLine then return drawingLine end
		local ok, line = pcall(function()
			local l = (Drawing :: any).new("Line")
			l.Thickness = currentThickness
			l.Color = currentColor
			l.Transparency = 1
			l.Visible = false
			return l
		end)
		if ok and line then
			drawingLine = line
			(_G :: any).MONODYDrawingTracerLine = line
			return drawingLine
		end
		return nil
	end

	local function createBeamTracer()
		if tracerHolder and tracerHolder.Parent then return end
		pcall(function()
			local visualsFolder = Workspace:FindFirstChild("MONODYVisuals")
			if not visualsFolder then
				visualsFolder = Instance.new("Folder")
				visualsFolder.Name = "MONODYVisuals"
				visualsFolder.Parent = Workspace
			end
			local holder = Instance.new("Part")
			holder.Name = "TracerHolder"
			holder.Transparency = 1
			holder.Anchored = true
			holder.CanCollide = false
			holder.CanTouch = false
			holder.CanQuery = false
			holder.Size = Vector3.one
			holder.CFrame = CFrame.identity
			holder.Parent = visualsFolder

			local att0 = Instance.new("Attachment"); att0.Name = "SourceAttachment"; att0.Parent = holder
			local att1 = Instance.new("Attachment"); att1.Name = "TargetAttachment"; att1.Parent = holder
			local beam = Instance.new("Beam")
			beam.Name = "TracerBeam"
			beam.Attachment0 = att0
			beam.Attachment1 = att1
			local w = math.clamp(currentThickness * 0.08, 0.1, 0.6)
			beam.Width0 = w; beam.Width1 = w
			beam.FaceCamera = true
			beam.Segments = 1
			beam.LightEmission = 1
			beam.LightInfluence = 0
			beam.Color = ColorSequence.new(currentColor)
			beam.Transparency = NumberSequence.new(0)
			beam.Enabled = false
			beam.Parent = holder

			tracerHolder = holder; tracerAttachment0 = att0; tracerAttachment1 = att1; tracerBeam = beam
		end)
	end

	local function destroyBeamTracer()
		if tracerHolder then pcall(function() tracerHolder:Destroy() end); tracerHolder = nil end
		tracerAttachment0 = nil; tracerAttachment1 = nil; tracerBeam = nil
	end

	local function isAlive(char: Instance?): boolean
		if not char or not char:IsA("Model") then return false end
		local hum = char:FindFirstChildOfClass("Humanoid")
		return hum ~= nil and hum.Health > 0
	end

	local function getRootPart(char: Model): BasePart?
		local part = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head") or char:FindFirstChild("Torso") or char:FindFirstChildWhichIsA("BasePart")
		return if part and part:IsA("BasePart") then part else nil
	end

	local function resolveTargetPart(): BasePart?
		if AimbotCore and AimbotCore.CurrentTargetPart and AimbotCore.CurrentTargetPart.Parent and isAlive(AimbotCore.CurrentTargetPart.Parent) then
			return AimbotCore.CurrentTargetPart
		end
		local g = _G :: any
		for _, key in ipairs({ "currentMONODYTarget", "MONODYSilentAimTarget", "currentSilentAimTarget", "DarlingSilentAimTarget" }) do
			local candidate = g[key]
			if typeof(candidate) == "Instance" and candidate:IsA("BasePart") and candidate.Parent and isAlive(candidate.Parent) then
				return candidate
			end
		end
		local abTarget = g.MONODYAutoBountyTarget or g.MONODYTarget or g.DarlingAutoBountyTarget or g.DarlingTarget
		if abTarget then
			local char = if typeof(abTarget) == "Instance" and abTarget:IsA("Player") then abTarget.Character elseif typeof(abTarget) == "Instance" and abTarget:IsA("Model") then abTarget else nil
			if char and isAlive(char) then
				local p = getRootPart(char)
				if p then return p end
			end
		end
		local camera = Workspace.CurrentCamera
		if not camera then return nil end
		local viewport = camera.ViewportSize
		local screenCenter = Vector2.new(viewport.X / 2, viewport.Y / 2)
		local closestPart: BasePart? = nil
		local shortestDist = math.huge
		local lp = Players.LocalPlayer or LocalPlayer
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= lp and p.Character and isAlive(p.Character) then
				local hrp = getRootPart(p.Character)
				if hrp then
					local sPos, onScreen = camera:WorldToViewportPoint(hrp.Position)
					if onScreen and sPos.Z > 0 then
						local d = (Vector2.new(sPos.X, sPos.Y) - screenCenter).Magnitude
						if d < shortestDist then shortestDist = d; closestPart = hrp end
					end
				end
			end
		end
		return closestPart
	end

	local function getOriginPosition(lpHRP: BasePart?): Vector2
		local camera = Workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(800, 600)
		if currentOrigin == "Mouse" and not UserInputService.TouchEnabled then
			local m = UserInputService:GetMouseLocation()
			if m.X > 0 and m.Y > 0 then return m end
		elseif currentOrigin == "Bottom" then
			return Vector2.new(viewport.X / 2, viewport.Y - 10)
		elseif currentOrigin == "Player" and lpHRP and camera then
			local sPos, onScreen = camera:WorldToViewportPoint(lpHRP.Position)
			if onScreen and sPos.Z > 0 then return Vector2.new(sPos.X, sPos.Y) end
		end
		return Vector2.new(viewport.X / 2, viewport.Y / 2)
	end

	local function hideVisuals()
		if tracerBeam then tracerBeam.Enabled = false end
		if drawingLine then pcall(function() drawingLine.Visible = false end) end
		if guiLine then guiLine.Visible = false end
	end

	local function onRender()
		if not isEnabled then hideVisuals(); return end
		local lp = Players.LocalPlayer or LocalPlayer
		local lpChar = lp and lp.Character
		local lpHRP = if lpChar then getRootPart(lpChar) else nil
		local targetPart = resolveTargetPart()
		if not targetPart or not lpHRP then hideVisuals(); return end

		local want3D = (currentType == "3D Beam" or currentType == "Both")
		local want2D = (currentType == "2D Line" or currentType == "Both")

		if want3D then
			if not tracerBeam or not tracerBeam.Parent then createBeamTracer() end
			if tracerBeam and tracerAttachment0 and tracerAttachment1 then
				tracerAttachment0.WorldPosition = lpHRP.Position
				tracerAttachment1.WorldPosition = targetPart.Position
				if rainbowEnabled then tracerBeam.Color = makeRainbowSequence((os.clock() * 0.5) % 1)
				else tracerBeam.Color = ColorSequence.new(currentColor) end
				tracerBeam.Enabled = true
			end
		elseif tracerBeam then
			tracerBeam.Enabled = false
		end

		if want2D then
			local camera = Workspace.CurrentCamera
			if not camera then return end
			local sPos, onScreen = camera:WorldToViewportPoint(targetPart.Position)
			if not onScreen or sPos.Z <= 0 then
				if drawingLine then pcall(function() drawingLine.Visible = false end) end
				if guiLine then guiLine.Visible = false end
				return
			end
			local fromPos = getOriginPosition(lpHRP)
			local toPos = Vector2.new(sPos.X, sPos.Y)
			local dynColor = if rainbowEnabled then Color3.fromHSV((os.clock() * 0.5) % 1, 0.85, 1) else currentColor

			local dLine = ensureDrawingLine()
			if dLine then
				local ok = pcall(function()
					dLine.From = fromPos; dLine.To = toPos; dLine.Color = dynColor; dLine.Thickness = currentThickness; dLine.Visible = true
				end)
				if ok then if guiLine then guiLine.Visible = false end; return end
			end

			local frame = ensureGuiLine()
			if frame then
				local delta = toPos - fromPos
				local dist = delta.Magnitude
				local angle = math.atan2(delta.Y, delta.X)
				local originX = if overlayGui then overlayGui.AbsolutePosition.X else 0
				local originY = if overlayGui then overlayGui.AbsolutePosition.Y else 0
				frame.Size = UDim2.fromOffset(dist, currentThickness)
				frame.Position = UDim2.fromOffset((fromPos.X + toPos.X) / 2 - originX, (fromPos.Y + toPos.Y) / 2 - originY)
				frame.Rotation = math.deg(angle)
				frame.BackgroundColor3 = dynColor
				frame.Visible = true
			end
		else
			if drawingLine then pcall(function() drawingLine.Visible = false end) end
			if guiLine then guiLine.Visible = false end
		end
	end

	function Mod.enable(): boolean
		isEnabled = true
		local g = _G :: any
		g.MONODYSilentAimShowLine = true; g.MONODYTracersVisible = true; g.G_SilentAimShowLine = true
		createBeamTracer()
		if currentType == "2D Line" or currentType == "Both" then ensureDrawingLine(); ensureGuiLine() end
		if not renderConnection then renderConnection = RunService.RenderStepped:Connect(onRender) end
		return true
	end

	function Mod.disable()
		isEnabled = false
		local g = _G :: any
		g.MONODYSilentAimShowLine = false; g.MONODYTracersVisible = false; g.G_SilentAimShowLine = false
		if renderConnection then renderConnection:Disconnect(); renderConnection = nil end
		hideVisuals()
	end

	function Mod.setVisible(state: boolean) if state then Mod.enable() else Mod.disable() end end

	function Mod.setColor(c: any)
		if c == "Rainbow" or (typeof(c) == "string" and string.lower(c) == "rainbow") then
			Mod.setRainbow(true)
		elseif typeof(c) == "Color3" then
			rainbowEnabled = false; currentColor = c
			if tracerBeam then tracerBeam.Color = ColorSequence.new(c) end
			if drawingLine then pcall(function() drawingLine.Color = c end) end
			if guiLine then guiLine.BackgroundColor3 = c end
		end
	end

	function Mod.setRainbow(state: boolean)
		rainbowEnabled = (state == true)
		if not rainbowEnabled and tracerBeam then tracerBeam.Color = ColorSequence.new(currentColor) end
	end

	function Mod.setThickness(t: number)
		local th = math.clamp(tonumber(t) or 2, 1, 20)
		currentThickness = th
		if tracerBeam then
			local w = math.clamp(th * 0.08, 0.1, 0.6)
			tracerBeam.Width0 = w; tracerBeam.Width1 = w
		end
		if drawingLine then pcall(function() drawingLine.Thickness = th end) end
		if guiLine then guiLine.Size = UDim2.fromOffset(guiLine.Size.X.Offset, th) end
	end

	function Mod.setType(t: string)
		if t == "3D Beam" or t == "2D Line" or t == "Both" then currentType = t end
	end

	function Mod.setOrigin(orig: string)
		if orig == "Player" or orig == "Mouse" or orig == "Bottom" or orig == "Center" then currentOrigin = orig else currentOrigin = "Player" end
	end

	function Mod.destroy()
		Mod.disable()
		destroyBeamTracer()
		if drawingLine then pcall(function() drawingLine:Remove() end); drawingLine = nil end
		if guiLine then guiLine:Destroy(); guiLine = nil end
		if overlayGui then overlayGui:Destroy(); overlayGui = nil end
	end

	return Mod
end)

-- ============================================================================
-- ESP MODULE
-- ============================================================================
local ESP = defineModule("modules/esp/esp_pvp.lua", function()
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local Workspace = game:GetService("Workspace")
	local CoreGui = game:GetService("CoreGui")

	local LocalPlayer = Players.LocalPlayer

	export type EspEntry = {
		Player: Player,
		Container: Frame?,
		BoxOutline: Frame?,
		Box: Frame?,
		HealthBarBg: Frame?,
		HealthBar: Frame?,
		NameLabel: TextLabel?,
		InfoLabel: TextLabel?,
		Billboard: BillboardGui?,
		BillLabel: TextLabel?,
		Highlight: Highlight?,
		TracerLine: Frame?,
	}

	local Mod = {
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
		Cache = {} :: { [Player]: EspEntry },
		RenderConnection = nil :: RBXScriptConnection?,
	}

	local OverlayGui: ScreenGui? = nil

	local function getGuiParent(): Instance?
		if typeof(gethui) == "function" then
			local ok, h = pcall(gethui)
			if ok and h and typeof(h) == "Instance" then return h end
		end
		if CoreGui then
			local testOk = pcall(function()
				local folder = Instance.new("Folder")
				folder.Parent = CoreGui
				folder:Destroy()
			end)
			if testOk then return CoreGui end
		end
		local lp = LocalPlayer or Players.LocalPlayer
		return lp and (lp:FindFirstChildOfClass("PlayerGui") or lp:FindFirstChild("PlayerGui"))
	end

	local function getOverlayGui(): ScreenGui?
		if OverlayGui and OverlayGui.Parent then return OverlayGui end
		local parent = getGuiParent()
		if not parent then return nil end
		local existing = parent:FindFirstChild("MONODY_PvP_ESP_Overlay")
		if existing and existing:IsA("ScreenGui") then OverlayGui = existing; return OverlayGui end
		local gui = Instance.new("ScreenGui")
		gui.Name = "MONODY_PvP_ESP_Overlay"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 2147480000
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		if typeof(syn) == "table" and typeof((syn :: any).protect_gui) == "function" then
			pcall((syn :: any).protect_gui, gui)
		end
		gui.Parent = parent
		OverlayGui = gui
		return gui
	end

	local function getTeamInfo(player: Player): (string, Color3)
		local team = if player.Team then player.Team.Name else "Neutral"
		local color = Color3.fromRGB(255, 255, 255)
		if string.find(team, "Pirate", 1, true) then color = Color3.fromRGB(245, 60, 60)
		elseif string.find(team, "Marine", 1, true) then color = Color3.fromRGB(60, 140, 255) end
		return team, color
	end

	local function getPlayerData(player: Player): (string, string, number)
		local level = "--"
		local fruit = "None"
		local bounty = 0
		pcall(function()
			local data = player:FindFirstChild("Data")
			if data then
				local lvl = data:FindFirstChild("Level")
				if lvl and (lvl :: any).Value ~= nil then level = tostring((lvl :: any).Value) end
				local df = data:FindFirstChild("DevilFruit")
				if df and (df :: any).Value and #tostring((df :: any).Value) > 0 then
					fruit = string.gsub(tostring((df :: any).Value), "-%w+", "")
				end
			end
			local ls = player:FindFirstChild("leaderstats")
			if ls then
				local b = ls:FindFirstChild("Bounty/Honor") or ls:FindFirstChild("Bounty")
				if b and type((b :: any).Value) == "number" then bounty = (b :: any).Value end
			end
		end)
		return level, fruit, bounty
	end

	local function formatBounty(bounty: number): string
		if bounty >= 1000000 then return tostring(math.floor(bounty / 1000000)) .. "M" end
		return tostring(math.floor(bounty / 1000)) .. "K"
	end

	local function hideEntryVisuals(entry: EspEntry)
		if entry.Container then entry.Container.Visible = false end
		if entry.BoxOutline then entry.BoxOutline.Visible = false end
		if entry.Billboard then entry.Billboard.Enabled = false end
		if entry.TracerLine then entry.TracerLine.Visible = false end
	end

	local function cleanupEntry(entry: EspEntry?)
		if not entry then return end
		if entry.Highlight then pcall(function() entry.Highlight:Destroy() end); entry.Highlight = nil end
		if entry.Container then pcall(function() entry.Container:Destroy() end); entry.Container = nil end
		if entry.BoxOutline then pcall(function() entry.BoxOutline:Destroy() end); entry.BoxOutline = nil end
		if entry.Billboard then pcall(function() entry.Billboard:Destroy() end); entry.Billboard = nil end
		if entry.TracerLine then pcall(function() entry.TracerLine:Destroy() end); entry.TracerLine = nil end
	end

	local function createPlayerEntry(player: Player): EspEntry?
		local overlay = getOverlayGui()
		if not overlay then return nil end

		local container = Instance.new("Frame")
		container.Name = "PlayerESPContainer"
		container.BackgroundTransparency = 1
		container.BorderSizePixel = 0
		container.Visible = false
		container.Parent = overlay

		local boxOutline = Instance.new("Frame")
		boxOutline.Name = "BoxOutline"
		boxOutline.BackgroundTransparency = 1
		boxOutline.BorderSizePixel = 0
		boxOutline.Size = UDim2.fromScale(1, 1)
		boxOutline.Visible = false
		boxOutline.Parent = container

		local strokeOut = Instance.new("UIStroke")
		strokeOut.Color = Color3.fromRGB(0, 0, 0)
		strokeOut.Thickness = 2.0
		strokeOut.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		strokeOut.Parent = boxOutline

		local box = Instance.new("Frame")
		box.Name = "Box"
		box.BackgroundTransparency = 1
		box.BorderSizePixel = 0
		box.Size = UDim2.fromScale(1, 1)
		box.Parent = boxOutline

		local strokeIn = Instance.new("UIStroke")
		strokeIn.Color = Mod.BoxColor
		strokeIn.Thickness = 1.0
		strokeIn.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		strokeIn.Parent = box

		local hpBg = Instance.new("Frame")
		hpBg.Name = "HPBg"
		hpBg.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
		hpBg.BorderSizePixel = 0
		hpBg.Size = UDim2.new(0, 3, 1, 0)
		hpBg.Position = UDim2.new(0, -6, 0, 0)
		hpBg.Parent = container

		local hpFill = Instance.new("Frame")
		hpFill.Name = "HPFill"
		hpFill.BackgroundColor3 = Color3.fromRGB(16, 215, 135)
		hpFill.BorderSizePixel = 0
		hpFill.Size = UDim2.new(1, 0, 1, 0)
		hpFill.AnchorPoint = Vector2.new(0, 1)
		hpFill.Position = UDim2.new(0, 0, 1, 0)
		hpFill.Parent = hpBg

		local nameLbl = Instance.new("TextLabel")
		nameLbl.Name = "NameLabel"
		nameLbl.BackgroundTransparency = 1
		nameLbl.Size = UDim2.new(1, 0, 0, 14)
		nameLbl.Position = UDim2.new(0, 0, 0, -16)
		nameLbl.Font = Enum.Font.GothamBold
		nameLbl.TextSize = Mod.TextSize
		nameLbl.TextColor3 = Mod.NameColor
		nameLbl.TextStrokeTransparency = 0
		nameLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		nameLbl.Text = player.DisplayName
		nameLbl.Parent = container

		local infoLbl = Instance.new("TextLabel")
		infoLbl.Name = "InfoLabel"
		infoLbl.BackgroundTransparency = 1
		infoLbl.Size = UDim2.new(1, 0, 0, 13)
		infoLbl.Position = UDim2.new(0, 0, 1, 2)
		infoLbl.Font = Enum.Font.Gotham
		infoLbl.TextSize = math.max(Mod.TextSize - 2, 9)
		infoLbl.TextColor3 = Color3.fromRGB(220, 220, 220)
		infoLbl.TextStrokeTransparency = 0
		infoLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		infoLbl.Parent = container

		local bbg = Instance.new("BillboardGui")
		bbg.Name = "MONODYOverheadESP"
		bbg.Size = UDim2.fromOffset(240, 70)
		bbg.StudsOffset = Vector3.new(0, 3.2, 0)
		bbg.AlwaysOnTop = true
		bbg.MaxDistance = math.huge
		bbg.LightInfluence = 0
		bbg.Enabled = false
		bbg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

		local bLbl = Instance.new("TextLabel")
		bLbl.Size = UDim2.fromScale(1, 1)
		bLbl.BackgroundTransparency = 1
		bLbl.Font = Enum.Font.GothamBold
		bLbl.TextSize = Mod.TextSize
		bLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		bLbl.TextStrokeTransparency = 0
		bLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		bLbl.RichText = true
		bLbl.TextYAlignment = Enum.TextYAlignment.Bottom
		bLbl.Parent = bbg

		local tracer = Instance.new("Frame")
		tracer.Name = "Tracer"
		tracer.BorderSizePixel = 0
		tracer.BackgroundColor3 = Mod.TracerColor
		tracer.BackgroundTransparency = 0.2
		tracer.AnchorPoint = Vector2.new(0.5, 0.5)
		tracer.Visible = false
		tracer.Parent = overlay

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
			Highlight = nil,
			TracerLine = tracer,
		}
	end

	local function updateEntry(entry: EspEntry): boolean
		local player = entry.Player
		if not player or not player.Parent then cleanupEntry(entry); return false end
		local char = player.Character
		if not char then hideEntryVisuals(entry); return true end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		local hum = char:FindFirstChildOfClass("Humanoid")
		local head = char:FindFirstChild("Head")
		if not hrp or not hrp:IsA("BasePart") or not hum or hum.Health <= 0 then
			hideEntryVisuals(entry); return true
		end

		local lp = LocalPlayer or Players.LocalPlayer
		local myChar = lp and lp.Character
		local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
		local dist = if myHRP and myHRP:IsA("BasePart") then math.floor((hrp.Position - myHRP.Position).Magnitude) else 0
		local maxHp = math.max(hum.MaxHealth, 1)
		local hpPct = math.clamp(hum.Health / maxHp, 0, 1)
		local level, fruit, bounty = getPlayerData(player)
		local bountyStr = formatBounty(bounty)
		local team, teamCol = getTeamInfo(player)

		if Mod.Chams then
			if not entry.Highlight or entry.Highlight.Parent ~= char then
				if entry.Highlight then pcall(function() entry.Highlight:Destroy() end) end
				pcall(function()
					local hl = Instance.new("Highlight")
					hl.Name = "MONODYChams"
					hl.FillColor = Mod.ChamsColor
					hl.FillTransparency = 0.4
					hl.OutlineColor = Color3.fromRGB(255, 255, 255)
					hl.OutlineTransparency = 0.1
					hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					hl.Adornee = char
					hl.Parent = char
					entry.Highlight = hl
				end)
			else
				entry.Highlight.FillColor = Mod.ChamsColor
				entry.Highlight.Enabled = true
			end
		elseif entry.Highlight then
			entry.Highlight.Enabled = false
		end

		local cam = Workspace.CurrentCamera
		if Mod.Style == "Overhead Billboard" then
			if entry.Container then entry.Container.Visible = false end
			if entry.BoxOutline then entry.BoxOutline.Visible = false end
			local parentTarget = head or hrp
			if entry.Billboard then
				if entry.Billboard.Adornee ~= parentTarget then
					entry.Billboard.Adornee = parentTarget
					entry.Billboard.Parent = parentTarget
				end
				local pvpState = if player:GetAttribute("PvpDisabled") == true then "[PVP OFF]" else "[PVP ON]"
				local textParts: { string } = {}
				if Mod.Names then
					local nStr = string.format("[%s] %s", team, player.DisplayName)
					if Mod.Level then nStr = nStr .. string.format(" [Lv.%s]", level) end
					table.insert(textParts, nStr)
				end
				if Mod.PvPStatus then table.insert(textParts, pvpState) end
				if Mod.Tool then
					local heldTool = char:FindFirstChildOfClass("Tool")
					if heldTool then table.insert(textParts, "Tool: " .. heldTool.Name) end
				end
				if Mod.Fruit and fruit ~= "None" then table.insert(textParts, "Fruit: " .. fruit) end
				if Mod.Bounty and bounty > 0 then table.insert(textParts, "Bounty: " .. bountyStr) end
				if Mod.Distance or Mod.Health then
					local sub = ""
					if Mod.Distance then sub = sub .. tostring(dist) .. "m" end
					if Mod.Distance and Mod.Health then sub = sub .. " | " end
					if Mod.Health then sub = sub .. "HP " .. tostring(math.floor(hpPct * 100)) .. "%" end
					table.insert(textParts, sub)
				end
				if entry.BillLabel then
					entry.BillLabel.Text = table.concat(textParts, "\n")
					entry.BillLabel.TextColor3 = teamCol
					entry.BillLabel.TextSize = Mod.TextSize
				end
				entry.Billboard.Enabled = true
			end
		else
			if entry.Billboard then entry.Billboard.Enabled = false end
			if not cam then return true end
			local hrpPos, onScreen = cam:WorldToViewportPoint(hrp.Position)
			if not onScreen or hrpPos.Z <= 0 then
				if entry.Container then entry.Container.Visible = false end
				if entry.BoxOutline then entry.BoxOutline.Visible = false end
				if entry.TracerLine then entry.TracerLine.Visible = false end
				return true
			end
			local headPos = cam:WorldToViewportPoint(hrp.Position + Vector3.new(0, 2.8, 0))
			local footPos = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.2, 0))
			local height = math.clamp(math.abs(headPos.Y - footPos.Y), 14, 2000)
			local width = math.clamp(height * 0.65, 10, 1400)
			local boxX = hrpPos.X - width / 2
			local boxY = hrpPos.Y - height / 2
			if entry.Container then
				entry.Container.Position = UDim2.fromOffset(boxX, boxY)
				entry.Container.Size = UDim2.fromOffset(width, height)
				entry.Container.Visible = (Mod.Boxes or Mod.Health or Mod.Names or Mod.Distance or Mod.Fruit or Mod.Tool or Mod.Bounty)
			end
			if entry.BoxOutline then entry.BoxOutline.Visible = Mod.Boxes end
			if entry.Box then
				local inStroke = entry.Box:FindFirstChildOfClass("UIStroke")
				if inStroke then inStroke.Color = Mod.BoxColor end
			end
			if entry.HealthBarBg then entry.HealthBarBg.Visible = Mod.Health end
			if Mod.Health and entry.HealthBar then
				entry.HealthBar.Size = UDim2.new(1, 0, hpPct, 0)
				if hpPct > 0.5 then entry.HealthBar.BackgroundColor3 = Color3.fromRGB(16, 215, 135)
				elseif hpPct > 0.25 then entry.HealthBar.BackgroundColor3 = Color3.fromRGB(245, 180, 20)
				else entry.HealthBar.BackgroundColor3 = Color3.fromRGB(245, 60, 60) end
			end
			if entry.NameLabel then
				entry.NameLabel.Visible = Mod.Names
				if Mod.Names then
					local nStr = player.DisplayName
					if Mod.Level then nStr = nStr .. string.format(" [Lv.%s]", level) end
					entry.NameLabel.Text = nStr
					entry.NameLabel.TextColor3 = Mod.NameColor
					entry.NameLabel.TextSize = Mod.TextSize
				end
			end
			if entry.InfoLabel then
				local showInfo = (Mod.Distance or Mod.Fruit or Mod.Tool or Mod.Bounty)
				entry.InfoLabel.Visible = showInfo
				if showInfo then
					local infoParts: { string } = {}
					if Mod.Distance then table.insert(infoParts, tostring(dist) .. " studs") end
					if Mod.Tool then
						local heldTool = char:FindFirstChildOfClass("Tool")
						if heldTool then table.insert(infoParts, heldTool.Name) end
					end
					if Mod.Fruit and fruit ~= "None" then table.insert(infoParts, fruit) end
					if Mod.Bounty and bounty > 0 then table.insert(infoParts, bountyStr) end
					entry.InfoLabel.Text = table.concat(infoParts, " | ")
				end
			end
		end

		if Mod.Tracers and entry.TracerLine and cam then
			local hrpPos, onScreen = cam:WorldToViewportPoint(hrp.Position)
			if onScreen and hrpPos.Z > 0 then
				local origin = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y)
				local target = Vector2.new(hrpPos.X, hrpPos.Y)
				local delta = target - origin
				local len = delta.Magnitude
				local angle = math.atan2(delta.Y, delta.X)
				entry.TracerLine.Position = UDim2.fromOffset(origin.X + delta.X / 2, origin.Y + delta.Y / 2)
				entry.TracerLine.Size = UDim2.fromOffset(len, 1.5)
				entry.TracerLine.Rotation = math.deg(angle)
				entry.TracerLine.BackgroundColor3 = Mod.TracerColor
				entry.TracerLine.Visible = true
			else
				entry.TracerLine.Visible = false
			end
		elseif entry.TracerLine then
			entry.TracerLine.Visible = false
		end
		return true
	end

	local function onRender()
		if not Mod.Enabled then return end
		local lp = LocalPlayer or Players.LocalPlayer
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= lp then
				local entry = Mod.Cache[p]
				if not entry then
					entry = createPlayerEntry(p)
					if entry then Mod.Cache[p] = entry end
				end
				if entry then updateEntry(entry) end
			end
		end
	end

	function Mod.enable()
		if Mod.Enabled then return end
		Mod.Enabled = true
		if not Mod.RenderConnection then Mod.RenderConnection = RunService.RenderStepped:Connect(onRender) end
	end

	function Mod.disable()
		Mod.Enabled = false
		if Mod.RenderConnection then pcall(function() Mod.RenderConnection:Disconnect() end); Mod.RenderConnection = nil end
		for _, entry in pairs(Mod.Cache) do cleanupEntry(entry) end
		table.clear(Mod.Cache)
		if OverlayGui then pcall(function() OverlayGui:Destroy() end); OverlayGui = nil end
	end

	function Mod.toggle(state: boolean?)
		local targetState = if state == nil then not Mod.Enabled else (state == true)
		if targetState then Mod.enable() else Mod.disable() end
	end

	Players.PlayerRemoving:Connect(function(p: Player)
		if Mod.Cache[p] then cleanupEntry(Mod.Cache[p]); Mod.Cache[p] = nil end
	end)

	return Mod
end)

-- ============================================================================
-- MOBILITY MODULE
-- ============================================================================
local MovementEngine = defineModule("modules/mobility/movement_engine.lua", function()
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local UserInputService = game:GetService("UserInputService")
	local Workspace = game:GetService("Workspace")

	local LocalPlayer = Players.LocalPlayer

	local Mod = {
		WalkSpeedEnabled = false,
		WalkSpeedValue = 150,
		DashLengthEnabled = false,
		DashLengthValue = 30,
		SuperJumpEnabled = false,
		SuperJumpPower = 216,
		InfiniteJumpEnabled = false,
		NoclipEnabled = false,
		WalkOnWaterEnabled = false,
		AntiLavaEnabled = false,
		FlyEnabled = false,
		FlySpeed = 70,
		SteppedConn = nil :: RBXScriptConnection?,
		JumpRequestConn = nil :: RBXScriptConnection?,
		WaterConn = nil :: RBXScriptConnection?,
		AntiLavaConn = nil :: RBXScriptConnection?,
		FlyConn = nil :: RBXScriptConnection?,
		FlyInputBeganConn = nil :: RBXScriptConnection?,
		FlyInputEndedConn = nil :: RBXScriptConnection?,
		CharacterAddedConn = nil :: RBXScriptConnection?,
		FlyKeys = { W = false, A = false, S = false, D = false, Space = false, LeftShift = false } :: { [string]: boolean },
		FlyBodyVelocity = nil :: BodyVelocity?,
		FlyBodyGyro = nil :: BodyGyro?,
		DashThread = nil :: thread?,
		WaterPlatform = nil :: Part?,
	}

	local function setSharedFlag(key: string, value: any)
		env[key] = value
		(_G :: any)[key] = value
	end

	local function getCharacter(): (Model?, Humanoid?, BasePart?)
		local lp = LocalPlayer or Players.LocalPlayer
		local char = lp and lp.Character
		if char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			local hrp = char:FindFirstChild("HumanoidRootPart")
			return char, hum, if hrp and hrp:IsA("BasePart") then hrp else nil
		end
		return nil, nil, nil
	end

	local function checkSteppedGating()
		local needStepped = Mod.WalkSpeedEnabled or Mod.NoclipEnabled
		if needStepped and not Mod.SteppedConn then
			Mod.SteppedConn = RunService.Stepped:Connect(function()
				local char, hum, hrp = getCharacter()
				if not char or not hum or not hrp or hum.Health <= 0 then return end
				if Mod.WalkSpeedEnabled and hum.MoveDirection.Magnitude > 0 then
					local spd = Mod.WalkSpeedValue or 150
					hum.WalkSpeed = spd
					local curY = hrp.AssemblyLinearVelocity.Y
					hrp.AssemblyLinearVelocity = Vector3.new(hum.MoveDirection.X * spd, curY, hum.MoveDirection.Z * spd)
				end
				if Mod.NoclipEnabled then
					for _, part in ipairs(char:GetDescendants()) do
						if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
					end
				end
			end)
		elseif not needStepped and Mod.SteppedConn then
			pcall(function() Mod.SteppedConn:Disconnect() end)
			Mod.SteppedConn = nil
		end
	end

	function Mod.SetWalkSpeed(enabled: boolean, value: number?)
		Mod.WalkSpeedEnabled = (enabled == true)
		if value ~= nil then Mod.WalkSpeedValue = tonumber(value) or 150 end
		setSharedFlag("MONODY_CustomWalkSpeed", Mod.WalkSpeedEnabled)
		setSharedFlag("MONODY_WalkSpeedVal", Mod.WalkSpeedValue)
		if not Mod.WalkSpeedEnabled then
			pcall(function() local _, hum = getCharacter(); if hum then hum.WalkSpeed = 16 end end)
		end
		checkSteppedGating()
	end

	function Mod.SetWalkSpeedValue(val: number)
		Mod.WalkSpeedValue = tonumber(val) or 150
		setSharedFlag("MONODY_WalkSpeedVal", Mod.WalkSpeedValue)
	end

	function Mod.SetDashLength(enabled: boolean, value: number?)
		Mod.DashLengthEnabled = (enabled == true)
		if value ~= nil then Mod.DashLengthValue = tonumber(value) or 30 end
		setSharedFlag("MONODY_DashLengthEnabled", Mod.DashLengthEnabled)
		setSharedFlag("MONODY_DashLength", Mod.DashLengthValue)
		if Mod.DashThread then pcall(task.cancel, Mod.DashThread); Mod.DashThread = nil end
		if Mod.DashLengthEnabled then
			Mod.DashThread = task.spawn(function()
				while Mod.DashLengthEnabled do
					local lp = LocalPlayer or Players.LocalPlayer
					local char = lp and lp.Character
					if char then
						local targetLen = Mod.DashLengthValue or 30
						if char:GetAttribute("DashLength") ~= targetLen then
							pcall(function()
								char:SetAttribute("DashLength", targetLen)
								char:SetAttribute("DashLengthAir", targetLen)
							end)
						end
					end
					task.wait(0.2)
				end
				Mod.DashThread = nil
			end)
		else
			pcall(function()
				local lp = LocalPlayer or Players.LocalPlayer
				local char = lp and lp.Character
				if char then
					char:SetAttribute("DashLength", 1)
					char:SetAttribute("DashLengthAir", 1)
				end
			end)
		end
	end

	function Mod.SetDashDistance(val: number)
		Mod.DashLengthValue = tonumber(val) or 30
		setSharedFlag("MONODY_DashLength", Mod.DashLengthValue)
	end

	function Mod.DoSuperJump()
		local char, hum, hrp = getCharacter()
		if not char or not hum or not hrp or hum.Health <= 0 then return end
		pcall(function()
			hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
			hum.Jump = true
			local existing = hrp:FindFirstChild("MONODYSuperJump")
			if existing then existing:Destroy() end
			local power = Mod.SuperJumpPower or 216
			local bv = Instance.new("BodyVelocity")
			bv.Name = "MONODYSuperJump"
			bv.MaxForce = Vector3.new(0, 1e7, 0)
			bv.Velocity = Vector3.new(0, power, 0)
			bv.Parent = hrp
			local vel = hrp.AssemblyLinearVelocity or Vector3.zero
			hrp.AssemblyLinearVelocity = Vector3.new(vel.X, power, vel.Z)
			task.delay(0.18, function()
				if bv and bv.Parent then pcall(function() bv:Destroy() end) end
			end)
		end)
	end

	function Mod.SetSuperJump(enabled: boolean, power: number?)
		Mod.SuperJumpEnabled = (enabled == true)
		if power ~= nil then Mod.SuperJumpPower = tonumber(power) or 216 end
		setSharedFlag("MONODY_SuperJump", Mod.SuperJumpEnabled)
		setSharedFlag("MONODY_SuperJumpPower", Mod.SuperJumpPower)
		local ew = env.MONODY_ExtraWidgets or (_G :: any).MONODY_ExtraWidgets
		if ew and type(ew.SetSuperJumpWidgetVisible) == "function" then
			pcall(ew.SetSuperJumpWidgetVisible, Mod.SuperJumpEnabled)
		end
	end

	function Mod.SetSuperJumpPower(power: number)
		Mod.SuperJumpPower = tonumber(power) or 216
		setSharedFlag("MONODY_SuperJumpPower", Mod.SuperJumpPower)
	end

	function Mod.SetInfiniteJump(enabled: boolean)
		Mod.InfiniteJumpEnabled = (enabled == true)
		setSharedFlag("MONODY_InfJump", Mod.InfiniteJumpEnabled)
		if Mod.InfiniteJumpEnabled and not Mod.JumpRequestConn then
			Mod.JumpRequestConn = UserInputService.JumpRequest:Connect(function()
				if not Mod.InfiniteJumpEnabled then return end
				local _, hum = getCharacter()
				if hum and hum.Health > 0 then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end) end
			end)
		elseif not Mod.InfiniteJumpEnabled and Mod.JumpRequestConn then
			pcall(function() Mod.JumpRequestConn:Disconnect() end)
			Mod.JumpRequestConn = nil
		end
	end

	function Mod.SetNoclip(enabled: boolean)
		Mod.NoclipEnabled = (enabled == true)
		setSharedFlag("MONODY_Noclip", Mod.NoclipEnabled)
		checkSteppedGating()
	end

	local function getWaterPlatform(): Part
		if Mod.WaterPlatform and Mod.WaterPlatform.Parent then return Mod.WaterPlatform end
		local plat = Instance.new("Part")
		plat.Name = "MONODYWaterPlatform"
		plat.Size = Vector3.new(200, 1, 200)
		plat.Transparency = 1
		plat.Anchored = true
		plat.CanCollide = false
		plat.CanTouch = false
		plat.CanQuery = false
		plat.CastShadow = false
		plat.Parent = Workspace
		Mod.WaterPlatform = plat
		return plat
	end

	function Mod.SetWalkOnWater(enabled: boolean)
		Mod.WalkOnWaterEnabled = (enabled == true)
		setSharedFlag("MONODY_WalkOnWater", Mod.WalkOnWaterEnabled)
		if Mod.WalkOnWaterEnabled and not Mod.WaterConn then
			Mod.WaterConn = RunService.Heartbeat:Connect(function()
				if not Mod.WalkOnWaterEnabled then return end
				local _, _, hrp = getCharacter()
				local plat = getWaterPlatform()
				if hrp and plat then
					if hrp.Position.Y >= 8.5 then
						plat.Position = Vector3.new(hrp.Position.X, 8.8, hrp.Position.Z)
						plat.CanCollide = true
					else
						plat.CanCollide = false
					end
				elseif plat then
					plat.CanCollide = false
				end
			end)
		elseif not Mod.WalkOnWaterEnabled and Mod.WaterConn then
			pcall(function() Mod.WaterConn:Disconnect() end)
			Mod.WaterConn = nil
			if Mod.WaterPlatform then pcall(function() Mod.WaterPlatform:Destroy() end); Mod.WaterPlatform = nil end
		end
	end

	function Mod.SetAntiLava(enabled: boolean)
		Mod.AntiLavaEnabled = (enabled == true)
		setSharedFlag("MONODY_AntiLava", Mod.AntiLavaEnabled)
		if Mod.AntiLavaEnabled then
			if not Mod.AntiLavaConn then
				local timer = 0
				Mod.AntiLavaConn = RunService.Stepped:Connect(function(_, dt)
					timer += dt
					if timer < 0.25 then return end
					timer = 0
					if not Mod.AntiLavaEnabled then return end
					pcall(function()
						local lp = LocalPlayer or Players.LocalPlayer
						local char = lp and lp.Character
						if char then
							for _, part in ipairs(char:GetDescendants()) do
								if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.Name ~= "Torso" and part.Name ~= "UpperTorso" and part.Name ~= "LowerTorso" and part.Name ~= "Head" then
									part.CanTouch = false
								end
							end
						end
					end)
				end)
			end
			pcall(function()
				for _, v in ipairs(Workspace:GetDescendants()) do
					if v.Name == "Lava" or v.Name == "LavaParts" then pcall(function() v:Destroy() end) end
				end
			end)
		else
			if Mod.AntiLavaConn then pcall(function() Mod.AntiLavaConn:Disconnect() end); Mod.AntiLavaConn = nil end
			pcall(function()
				local lp = LocalPlayer or Players.LocalPlayer
				local char = lp and lp.Character
				if char then
					for _, part in ipairs(char:GetDescendants()) do if part:IsA("BasePart") then part.CanTouch = true end end
				end
			end)
		end
	end

	local function clearFlyBodyMovers()
		if Mod.FlyBodyVelocity then pcall(function() Mod.FlyBodyVelocity:Destroy() end); Mod.FlyBodyVelocity = nil end
		if Mod.FlyBodyGyro then pcall(function() Mod.FlyBodyGyro:Destroy() end); Mod.FlyBodyGyro = nil end
	end

	local function ensureFlyBodyMovers(hrp: BasePart)
		local cam = Workspace.CurrentCamera
		if not Mod.FlyBodyVelocity or not Mod.FlyBodyVelocity.Parent then
			local bv = Instance.new("BodyVelocity")
			bv.Name = "MONODYFlyVelocity"
			bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
			bv.Velocity = Vector3.zero
			bv.Parent = hrp
			Mod.FlyBodyVelocity = bv
		end
		if not Mod.FlyBodyGyro or not Mod.FlyBodyGyro.Parent then
			local bg = Instance.new("BodyGyro")
			bg.Name = "MONODYFlyGyro"
			bg.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
			bg.P = 10000
			if cam then bg.CFrame = cam.CFrame end
			bg.Parent = hrp
			Mod.FlyBodyGyro = bg
		end
	end

	local function updateFlyMovement()
		if not Mod.FlyEnabled then return end
		local char, hum, hrp = getCharacter()
		if not char or not hum or not hrp or hum.Health <= 0 then return end
		ensureFlyBodyMovers(hrp)
		if not Mod.FlyBodyVelocity or not Mod.FlyBodyGyro then return end
		local cam = Workspace.CurrentCamera
		if not cam then return end
		Mod.FlyBodyGyro.CFrame = cam.CFrame

		local moveDir = Vector3.zero
		local camCF = cam.CFrame
		local m = hum.MoveDirection
		if m.Magnitude > 0 then
			local fwd = m:Dot(camCF.LookVector)
			local rgt = m:Dot(camCF.RightVector)
			moveDir = (camCF.LookVector * fwd + camCF.RightVector * rgt)
		end
		local keys = Mod.FlyKeys
		if keys.W then moveDir += camCF.LookVector end
		if keys.S then moveDir -= camCF.LookVector end
		if keys.A then moveDir -= camCF.RightVector end
		if keys.D then moveDir += camCF.RightVector end
		if keys.Space then moveDir += Vector3.yAxis end
		if keys.LeftShift then moveDir -= Vector3.yAxis end

		local spd = Mod.FlySpeed or 70
		if moveDir.Magnitude > 0 then Mod.FlyBodyVelocity.Velocity = moveDir.Unit * spd
		else Mod.FlyBodyVelocity.Velocity = Vector3.zero end
	end

	local function mapFlyKey(keyCode: Enum.KeyCode): string?
		if keyCode == Enum.KeyCode.W then return "W"
		elseif keyCode == Enum.KeyCode.A then return "A"
		elseif keyCode == Enum.KeyCode.S then return "S"
		elseif keyCode == Enum.KeyCode.D then return "D"
		elseif keyCode == Enum.KeyCode.Space then return "Space"
		elseif keyCode == Enum.KeyCode.LeftShift then return "LeftShift" end
		return nil
	end

	function Mod.SetFly(enabled: boolean, speed: number?)
		Mod.FlyEnabled = (enabled == true)
		if speed ~= nil then Mod.FlySpeed = tonumber(speed) or 70 end
		setSharedFlag("MONODY_Fly", Mod.FlyEnabled)
		setSharedFlag("MONODY_FlySpeed", Mod.FlySpeed)

		if Mod.FlyEnabled then
			local char, hum, hrp = getCharacter()
			if char and hum and hrp then ensureFlyBodyMovers(hrp); hum.PlatformStand = true end
			if not Mod.FlyInputBeganConn then
				Mod.FlyInputBeganConn = UserInputService.InputBegan:Connect(function(inp: InputObject, gpe: boolean)
					if gpe then return end
					local mapped = mapFlyKey(inp.KeyCode)
					if mapped then Mod.FlyKeys[mapped] = true end
				end)
			end
			if not Mod.FlyInputEndedConn then
				Mod.FlyInputEndedConn = UserInputService.InputEnded:Connect(function(inp: InputObject, _gpe: boolean)
					local mapped = mapFlyKey(inp.KeyCode)
					if mapped then Mod.FlyKeys[mapped] = false end
				end)
			end
			if not Mod.FlyConn then
				Mod.FlyConn = RunService.Stepped:Connect(function() updateFlyMovement() end)
			end
		else
			if Mod.FlyConn then pcall(function() Mod.FlyConn:Disconnect() end); Mod.FlyConn = nil end
			if Mod.FlyInputBeganConn then pcall(function() Mod.FlyInputBeganConn:Disconnect() end); Mod.FlyInputBeganConn = nil end
			if Mod.FlyInputEndedConn then pcall(function() Mod.FlyInputEndedConn:Disconnect() end); Mod.FlyInputEndedConn = nil end
			for k in pairs(Mod.FlyKeys) do Mod.FlyKeys[k] = false end
			clearFlyBodyMovers()
			local _, hum = getCharacter()
			if hum then
				hum.PlatformStand = false
				hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
				hum:ChangeState(Enum.HumanoidStateType.Running)
			end
		end
	end

	function Mod.SetFlySpeed(speed: number)
		Mod.FlySpeed = tonumber(speed) or 70
		setSharedFlag("MONODY_FlySpeed", Mod.FlySpeed)
	end

	function Mod.ResetAll()
		Mod.SetWalkSpeed(false, 150)
		Mod.SetDashLength(false, 30)
		Mod.SetSuperJump(false, 216)
		Mod.SetInfiniteJump(false)
		Mod.SetNoclip(false)
		Mod.SetWalkOnWater(false)
		Mod.SetAntiLava(false)
		Mod.SetFly(false, 70)
		pcall(function()
			local _, hum = getCharacter()
			if hum then hum.WalkSpeed = 16; hum.JumpPower = 50 end
		end)
	end

	if LocalPlayer then
		Mod.CharacterAddedConn = LocalPlayer.CharacterAdded:Connect(function()
			if Mod.FlyEnabled then
				clearFlyBodyMovers()
				task.defer(function()
					if Mod.FlyEnabled then
						local _, hum, hrp = getCharacter()
						if hum and hrp then ensureFlyBodyMovers(hrp); hum.PlatformStand = true end
					end
				end)
			end
		end)
	end

	return Mod
end)

-- ============================================================================
-- UI & PVP MODULES
-- ============================================================================
local FloatingWidget = defineModule("modules/ui/floating_widget.lua", function()
	local Players = game:GetService("Players")
	local UserInputService = game:GetService("UserInputService")
	local CoreGui = game:GetService("CoreGui")
	local TweenService = game:GetService("TweenService")

	local LocalPlayer = Players.LocalPlayer

	export type FloatingWidgetConfig = {
		Id: string?,
		Label: string?,
		Title: string?,
		Type: string?,
		Default: boolean?,
		AccentColor: Color3?,
		Position: UDim2?,
		Callback: ((...any) -> ())?,
		UIElementKey: string?,
		Visible: boolean?,
	}

	local Mod = {
		Locked = false,
		AllWidgets = {} :: { [string]: any },
	}
	Mod.__index = Mod

	local SharedScreenGui: ScreenGui? = nil

	local function getGuiContainer(): Instance?
		if typeof(gethui) == "function" then
			local ok, h = pcall(gethui)
			if ok and h and typeof(h) == "Instance" then return h end
		end
		if CoreGui then
			local pOk = pcall(function()
				local t = Instance.new("Folder")
				t.Parent = CoreGui
				t:Destroy()
			end)
			if pOk then return CoreGui end
		end
		local lp = LocalPlayer or Players.LocalPlayer
		return lp and (lp:FindFirstChildOfClass("PlayerGui") or lp:WaitForChild("PlayerGui", 3))
	end

	local function getSharedScreenGui(): ScreenGui?
		if SharedScreenGui and SharedScreenGui.Parent then return SharedScreenGui end
		local parent = getGuiContainer()
		local existing = parent and parent:FindFirstChild("MONODYFloatingWidgets")
		if existing and existing:IsA("ScreenGui") then SharedScreenGui = existing; return SharedScreenGui end
		local gui = Instance.new("ScreenGui")
		gui.Name = "MONODYFloatingWidgets"
		gui.ResetOnSpawn = false
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.DisplayOrder = 2147482000
		if typeof(syn) == "table" and typeof((syn :: any).protect_gui) == "function" then
			pcall((syn :: any).protect_gui, gui)
		end
		if parent then pcall(function() gui.Parent = parent end) end
		SharedScreenGui = gui
		return SharedScreenGui
	end

	function Mod.LockAll(locked: boolean) Mod.Locked = (locked == true) end

	function Mod.create(config: FloatingWidgetConfig?)
		local cfg: FloatingWidgetConfig = config or {}
		local id = cfg.Id or ("Widget_" .. tostring(os.clock()))
		local label = cfg.Label or cfg.Title or "ACT"
		local widgetType = cfg.Type or "Toggle"
		local enabled = cfg.Default == true
		local accentColor = cfg.AccentColor or Color3.fromRGB(255, 255, 255)
		local defaultPos = cfg.Position or UDim2.new(0.85, 0, 0.45, 0)
		local callback = cfg.Callback or function() end
		local uiElementKey = cfg.UIElementKey or id

		local screenGui = getSharedScreenGui()
		local oldPill = screenGui and screenGui:FindFirstChild(id)
		if oldPill then pcall(function() oldPill:Destroy() end) end

		local pill = Instance.new("TextButton")
		pill.Name = id
		pill.Size = UDim2.fromOffset(66, 36)
		pill.AutomaticSize = Enum.AutomaticSize.X
		pill.Position = defaultPos
		pill.BackgroundColor3 = Color3.fromRGB(18, 14, 26)
		pill.BackgroundTransparency = 0.25
		pill.BorderSizePixel = 0
		pill.AutoButtonColor = false
		pill.Text = ""
		pill.Active = true
		pill.Visible = (cfg.Visible == true)
		if screenGui then pcall(function() pill.Parent = screenGui end) end

		local sizeConstraint = Instance.new("UISizeConstraint")
		sizeConstraint.MinSize = Vector2.new(66, 36)
		sizeConstraint.MaxSize = Vector2.new(200, 36)
		sizeConstraint.Parent = pill

		local padding = Instance.new("UIPadding")
		padding.PaddingLeft = UDim.new(0, 10)
		padding.PaddingRight = UDim.new(0, if widgetType == "Toggle" then 18 else 10)
		padding.PaddingTop = UDim.new(0, 2)
		padding.PaddingBottom = UDim.new(0, 2)
		padding.Parent = pill

		local pillCorner = Instance.new("UICorner")
		pillCorner.CornerRadius = UDim.new(0, 10)
		pillCorner.Parent = pill

		local stroke = Instance.new("UIStroke")
		stroke.Name = "Stroke"
		stroke.Color = if enabled then accentColor else Color3.fromRGB(50, 42, 68)
		stroke.Thickness = 1.2
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = pill

		local textLabel = Instance.new("TextLabel")
		textLabel.Name = "Label"
		textLabel.BackgroundTransparency = 1
		textLabel.Size = UDim2.fromScale(1, 1)
		textLabel.Font = Enum.Font.GothamBold
		textLabel.TextSize = 10
		textLabel.TextColor3 = if enabled then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(180, 175, 200)
		textLabel.Text = label
		textLabel.Parent = pill

		local dot: Frame? = nil
		if widgetType == "Toggle" then
			local dotFrame = Instance.new("Frame")
			dotFrame.Name = "StatusDot"
			dotFrame.Size = UDim2.fromOffset(6, 6)
			dotFrame.Position = UDim2.new(1, -6, 0.5, -3)
			dotFrame.BackgroundColor3 = if enabled then accentColor else Color3.fromRGB(80, 75, 95)
			dotFrame.BorderSizePixel = 0
			Instance.new("UICorner", dotFrame).CornerRadius = UDim.new(1, 0)
			dotFrame.Parent = pill
			dot = dotFrame
		end

		local self = setmetatable({
			Id = id,
			UIElementKey = uiElementKey,
			Pill = pill,
			Stroke = stroke,
			TextLabel = textLabel,
			Dot = dot,
			Type = widgetType,
			Enabled = enabled,
			BaseLabel = label,
			AccentColor = accentColor,
			Callback = callback,
			Connections = {} :: { RBXScriptConnection },
		}, Mod)

		Mod.AllWidgets[id] = self

		local function updateVisuals()
			local isAct = self.Enabled
			local col = if isAct then self.AccentColor else Color3.fromRGB(50, 42, 68)
			TweenService:Create(self.Stroke, TweenInfo.new(0.18), { Color = col }):Play()
			if self.Dot then
				local dotCol = if isAct then self.AccentColor else Color3.fromRGB(80, 75, 95)
				TweenService:Create(self.Dot, TweenInfo.new(0.18), { BackgroundColor3 = dotCol }):Play()
			end
			local txtCol = if isAct then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(180, 175, 200)
			TweenService:Create(self.TextLabel, TweenInfo.new(0.18), { TextColor3 = txtCol }):Play()
		end
		self.UpdateVisuals = updateVisuals

		local dragging = false
		local dragStart: Vector3? = nil
		local startPos: UDim2? = nil
		local startTime = 0

		table.insert(self.Connections, pill.InputBegan:Connect(function(input: InputObject)
			if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and not Mod.Locked then
				dragging = true
				dragStart = input.Position
				startPos = pill.Position
				startTime = os.clock()
			end
		end))

		table.insert(self.Connections, UserInputService.InputChanged:Connect(function(input: InputObject)
			if dragging and dragStart and startPos and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local delta = input.Position - dragStart
				pill.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			end
		end))

		table.insert(self.Connections, UserInputService.InputEnded:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				if dragging and dragStart then
					dragging = false
					local movedDist = (input.Position - dragStart).Magnitude
					local elapsed = os.clock() - startTime
					if movedDist < 12 and elapsed < 0.4 then
						if self.Type == "Action" then self:TriggerAction() else self:Toggle() end
					end
					dragStart = nil
					startPos = nil
				end
			end
		end))

		return self
	end

	function Mod:TriggerAction()
		TweenService:Create(self.Pill, TweenInfo.new(0.08), { BackgroundTransparency = 0 }):Play()
		task.delay(0.1, function()
			if self.Pill and self.Pill.Parent then TweenService:Create(self.Pill, TweenInfo.new(0.15), { BackgroundTransparency = 0.25 }):Play() end
		end)
		if self.Callback then pcall(self.Callback) end
	end

	function Mod:Set(state: boolean, suppressCallback: boolean?)
		self.Enabled = (state == true)
		self.UpdateVisuals()
		if not suppressCallback and self.Callback then pcall(self.Callback, self.Enabled) end
	end

	function Mod:SetState(state: boolean) self.Enabled = (state == true); self.UpdateVisuals() end
	function Mod:Toggle() self:Set(not self.Enabled) end
	function Mod:SetVisible(visible: boolean) if self.Pill and self.Pill.Parent then self.Pill.Visible = (visible == true) end end
	function Mod:SetLabel(lbl: string) self.BaseLabel = lbl; if self.TextLabel then self.TextLabel.Text = lbl end end

	function Mod:Destroy()
		for _, conn in ipairs(self.Connections) do pcall(function() conn:Disconnect() end) end
		table.clear(self.Connections)
		if self.Pill and self.Pill.Parent then pcall(function() self.Pill:Destroy() end) end
	end

	function Mod.GetWidget(id: string): any return Mod.AllWidgets[id] end
	function Mod.SetWidgetVisible(id: string, visible: boolean)
		local w = Mod.GetWidget(id)
		if w and type(w.SetVisible) == "function" then w:SetVisible(visible) end
	end

	return Mod
end)

local AutoCombat = defineModule("modules/pvp/auto_combat.lua", function()
	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local LocalPlayer = Players.LocalPlayer

	local Mod = {
		AutoBusoEnabled = false,
		AutoV3Enabled = false,
		AutoV4Enabled = false,
		CombatThread = nil :: thread?,
	}

	local function setFlag(key: string, value: any)
		env[key] = value
		(_G :: any)[key] = value
	end

	local function checkLoopGating()
		local needLoop = Mod.AutoBusoEnabled or Mod.AutoV3Enabled or Mod.AutoV4Enabled
		if needLoop and not Mod.CombatThread then
			Mod.CombatThread = task.spawn(function()
				while Mod.AutoBusoEnabled or Mod.AutoV3Enabled or Mod.AutoV4Enabled do
					local lp = LocalPlayer or Players.LocalPlayer
					if Mod.AutoBusoEnabled then
						pcall(function()
							local char = lp and lp.Character
							if char and not char:FindFirstChild("HasBuso") then
								local remotes = ReplicatedStorage:FindFirstChild("Remotes")
								local commF = remotes and (remotes:FindFirstChild("CommF_") or remotes:FindFirstChild("CommF"))
								if commF and (commF :: any).InvokeServer then (commF :: any):InvokeServer("Buso") end
							end
						end)
					end
					if Mod.AutoV3Enabled then
						pcall(function()
							local remotes = ReplicatedStorage:FindFirstChild("Remotes")
							local commE = remotes and remotes:FindFirstChild("CommE")
							if commE and (commE :: any).FireServer then (commE :: any):FireServer("ActivateAbility") end
						end)
					end
					if Mod.AutoV4Enabled and lp then
						pcall(function()
							local awk = (lp.Backpack and lp.Backpack:FindFirstChild("Awakening")) or (lp.Character and lp.Character:FindFirstChild("Awakening"))
							local rf = awk and awk:FindFirstChild("RemoteFunction")
							if rf and (rf :: any).InvokeServer then (rf :: any):InvokeServer(true) end
						end)
					end
					task.wait(1.2)
				end
				Mod.CombatThread = nil
			end)
		elseif not needLoop and Mod.CombatThread then
			pcall(task.cancel, Mod.CombatThread)
			Mod.CombatThread = nil
		end
	end

	function Mod.SetAutoBuso(state: boolean)
		Mod.AutoBusoEnabled = (state == true)
		setFlag("MONODY_AutoBuso", Mod.AutoBusoEnabled); setFlag("DarlingX_AutoBuso", Mod.AutoBusoEnabled)
		checkLoopGating()
	end

	function Mod.SetAutoV3(state: boolean)
		Mod.AutoV3Enabled = (state == true)
		setFlag("MONODY_AutoV3", Mod.AutoV3Enabled); setFlag("DarlingX_AutoV3", Mod.AutoV3Enabled)
		checkLoopGating()
	end

	function Mod.SetAutoV4(state: boolean)
		Mod.AutoV4Enabled = (state == true)
		setFlag("MONODY_AutoV4", Mod.AutoV4Enabled); setFlag("DarlingX_AutoV4", Mod.AutoV4Enabled)
		checkLoopGating()
	end

	function Mod.ResetAll()
		Mod.SetAutoBuso(false); Mod.SetAutoV3(false); Mod.SetAutoV4(false)
	end

	return Mod
end)

local Camlock = defineModule("modules/pvp/camlock.lua", function()
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local UserInputService = game:GetService("UserInputService")
	local Workspace = game:GetService("Workspace")
	local LocalPlayer = Players.LocalPlayer

	local Mod = {
		Enabled = false,
		Active = false,
		Keybind = "C",
		CameraFOV = 70,
		Smoothness = 1,
		MaxDistance = 800,
		Target = nil :: Player?,
		RenderConn = nil :: RBXScriptConnection?,
		InputConn = nil :: RBXScriptConnection?,
	}

	local function setFlag(key: string, value: any)
		env[key] = value
		(_G :: any)[key] = value
	end

	local function getWidgets(): any
		return env.MONODY_ExtraWidgets or (_G :: any).MONODY_ExtraWidgets or env.DarlingX_ExtraWidgets or (_G :: any).DarlingX_ExtraWidgets
	end

	local function isEnemy(player: Player?): boolean
		local lp = LocalPlayer or Players.LocalPlayer
		if not player or not lp or player == lp or not lp.Character then return false end
		local myTeam = lp.Team
		local theirTeam = player.Team
		if myTeam and theirTeam and myTeam == theirTeam and myTeam.Name == "Marines" then return false end
		return true
	end

	local function isAlive(char: Model?): boolean
		if not char then return false end
		local hum = char:FindFirstChildOfClass("Humanoid")
		return hum ~= nil and hum.Health > 0
	end

	local function findTarget(): (Player?, BasePart?)
		local lp = LocalPlayer or Players.LocalPlayer
		local myChar = lp and lp.Character
		local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if not myHRP or not myHRP:IsA("BasePart") then return nil, nil end

		local cam = Workspace.CurrentCamera
		local maxDist = Mod.MaxDistance or 800
		local bestPlayer: Player? = nil
		local bestPart: BasePart? = nil
		local shortestScreenDist = math.huge
		local vpX = (cam and cam.ViewportSize.X) or 1920
		local vpY = (cam and cam.ViewportSize.Y) or 1080
		local centerX = vpX / 2
		local centerY = vpY / 2

		for _, p in ipairs(Players:GetPlayers()) do
			local char = p.Character
			if p ~= lp and isEnemy(p) and isAlive(char) and char then
				local hrp = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head")
				if hrp and hrp:IsA("BasePart") then
					local worldDist = (hrp.Position - myHRP.Position).Magnitude
					if worldDist <= maxDist then
						local onScreen = true
						local screenDist = worldDist
						if cam then
							local sp, vis = cam:WorldToViewportPoint(hrp.Position)
							onScreen = vis or (sp.Z > 0)
							if onScreen then
								local dx = sp.X - centerX
								local dy = sp.Y - centerY
								screenDist = math.sqrt(dx * dx + dy * dy)
							end
						end
						if onScreen and screenDist < shortestScreenDist then
							shortestScreenDist = screenDist; bestPlayer = p; bestPart = hrp
						end
					end
				end
			end
		end
		return bestPlayer, bestPart
	end

	function Mod.Unlock(): boolean
		if Mod.RenderConn then pcall(function() Mod.RenderConn:Disconnect() end); Mod.RenderConn = nil end
		Mod.Active = false; Mod.Target = nil
		setFlag("MONODY_Camlock", false); setFlag("MONODY_CamlockTargetName", nil)
		setFlag("DarlingX_Camlock", false); setFlag("DarlingX_CamlockTargetName", nil)
		local ew = getWidgets()
		if ew and type(ew.UpdateCamlockVisual) == "function" then pcall(ew.UpdateCamlockVisual, false) end
		pcall(function()
			local lp = LocalPlayer or Players.LocalPlayer
			local cam = Workspace.CurrentCamera
			if cam and lp and lp.Character then
				local hum = lp.Character:FindFirstChildOfClass("Humanoid")
				if hum and cam.CameraSubject ~= hum then cam.CameraSubject = hum end
			end
		end)
		return false
	end

	function Mod.Lock(targetPlayer: Player?, targetPart: BasePart?): boolean
		local resolvedPlayer = targetPlayer
		local resolvedPart = targetPart
		if not resolvedPlayer or not resolvedPart then resolvedPlayer, resolvedPart = findTarget() end
		if not resolvedPlayer or not resolvedPart then Mod.Unlock(); return false end

		Mod.Target = resolvedPlayer; Mod.Active = true
		local labelName = resolvedPlayer.DisplayName or resolvedPlayer.Name
		setFlag("MONODY_Camlock", true); setFlag("MONODY_CamlockTargetName", labelName)
		setFlag("DarlingX_Camlock", true); setFlag("DarlingX_CamlockTargetName", labelName)

		local ew = getWidgets()
		if ew and type(ew.UpdateCamlockVisual) == "function" then pcall(ew.UpdateCamlockVisual, true) end
		if Mod.RenderConn then pcall(function() Mod.RenderConn:Disconnect() end); Mod.RenderConn = nil end

		Mod.RenderConn = RunService.RenderStepped:Connect(function()
			if not Mod.Active then Mod.Unlock(); return end
			local tPlayer = Mod.Target
			local tChar = tPlayer and tPlayer.Character
			if not tPlayer or not tChar or not isAlive(tChar) then Mod.Unlock(); return end
			local lp = LocalPlayer or Players.LocalPlayer
			local myChar = lp and lp.Character
			local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
			local eHRP = tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("Head")
			if not myHRP or not myHRP:IsA("BasePart") or not eHRP or not eHRP:IsA("BasePart") then Mod.Unlock(); return end
			if (eHRP.Position - myHRP.Position).Magnitude > (Mod.MaxDistance or 800) then Mod.Unlock(); return end

			local cam = Workspace.CurrentCamera
			if cam then
				local camPos = cam.CFrame.Position
				local aimPos = eHRP.Position + Vector3.new(0, 1.5, 0)
				if camPos.X == camPos.X and aimPos.X == aimPos.X and (aimPos - camPos).Magnitude > 0.5 then
					pcall(function()
						if Mod.Smoothness and Mod.Smoothness < 1 and Mod.Smoothness > 0 then
							cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(camPos, aimPos), Mod.Smoothness)
						else
							cam.CFrame = CFrame.lookAt(camPos, aimPos)
						end
					end)
				end
			end
		end)
		return true
	end

	function Mod.Toggle(): boolean return if Mod.Active then Mod.Unlock() else Mod.Lock() end
	function Mod.SetEnabled(state: boolean)
		Mod.Enabled = (state == true)
		setFlag("MONODY_CamlockEnabled", Mod.Enabled); setFlag("DarlingX_CamlockEnabled", Mod.Enabled)
		local ew = getWidgets()
		if ew and type(ew.SetCamlockWidgetVisible) == "function" then pcall(ew.SetCamlockWidgetVisible, Mod.Enabled) end
		Mod.Unlock()
		local syncFn = env.MONODY_SyncCamlockUI or (_G :: any).MONODY_SyncCamlockUI or env.DarlingX_SyncCamlockUI or (_G :: any).DarlingX_SyncCamlockUI
		if type(syncFn) == "function" then pcall(syncFn, Mod.Enabled) end
	end
	function Mod.SetActive(state: boolean): boolean return if state then Mod.Lock() else Mod.Unlock() end
	function Mod.ToggleActive(): boolean return Mod.Toggle() end
	function Mod.StartLoop(): boolean return Mod.Lock() end
	function Mod.StopLoop(): boolean return Mod.Unlock() end
	function Mod.SetKeybind(key: string?) Mod.Keybind = tostring(key or "None") end
	function Mod.SetCameraFOV(val: number)
		local num = tonumber(val) or 70; Mod.CameraFOV = num
		local cam = Workspace.CurrentCamera; if cam then cam.FieldOfView = num end
	end
	function Mod.SetSmoothness(val: number) Mod.Smoothness = tonumber(val) or 1 end

	if not Mod.InputConn then
		Mod.InputConn = UserInputService.InputBegan:Connect(function(input: InputObject, gpe: boolean)
			if gpe or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
			if Mod.Keybind ~= "None" and input.KeyCode.Name == Mod.Keybind then Mod.Toggle() end
		end)
	end

	setFlag("MONODY_CamlockMod", Mod); setFlag("MONODY_ToggleCamlock", function() return Mod.Toggle() end); setFlag("MONODY_SetCamlock", function(s: boolean) return Mod.SetActive(s) end)
	setFlag("DarlingX_CamlockMod", Mod); setFlag("DarlingX_ToggleCamlock", function() return Mod.Toggle() end); setFlag("DarlingX_SetCamlock", function(s: boolean) return Mod.SetActive(s) end)
	return Mod
end)

local DragonGunM1 = defineModule("modules/pvp/dragon_gun_m1.lua", function()
	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local UserInputService = game:GetService("UserInputService")
	local RunService = game:GetService("RunService")
	local Workspace = game:GetService("Workspace")
	local LocalPlayer = Players.LocalPlayer

	local function setFlag(key: string, value: any)
		env[key] = value
		(_G :: any)[key] = value
	end

	setFlag("G_DragonGunM1", false); setFlag("G_AttackMobs", true); setFlag("G_AttackPlayers", true)
	setFlag("G_AttackSeaEvents", true); setFlag("G_MaxDistance", 400); setFlag("G_ShotsPerFrame", 3)

	local Modules = ReplicatedStorage:WaitForChild("Modules", 5)
	local DragonNet = Modules and Modules:WaitForChild("Net", 5)
	local ShootGunEvent = DragonNet and DragonNet:WaitForChild("RE/ShootGunEvent", 5)
	local RemotesFolder = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage:WaitForChild("Remotes", 5)
	local Validator2 = RemotesFolder and RemotesFolder:WaitForChild("Validator2", 5)

	local getupval = (debug and debug.getupvalue) or (getupvalue :: any)
	local setupval = (debug and debug.setupvalue) or (setupval :: any)
	local getupvals = (debug and debug.getupvalues) or (getupvalues :: any)

	local ShootFunction: any = nil
	local V_Idx = { v26 = 12, v22 = 13, v25 = 14, v21 = 15, v23 = 16, v24 = 17, v27 = 18 }
	local renderConn: RBXScriptConnection? = nil
	local inputConn: RBXScriptConnection? = nil

	local function InitDragonGun()
		if ShootFunction then return end
		local controllers = ReplicatedStorage:FindFirstChild("Controllers")
		local combatCtrl = controllers and controllers:FindFirstChild("CombatController")
		if not combatCtrl then return end
		local success, result = pcall(require, combatCtrl)
		if success and type(result) == "table" and result.Attack and type(getupval) == "function" then
			ShootFunction = getupval(result.Attack, 9)
		end
	end

	local function GetNextValidator(): (number, number)
		if not ShootFunction then InitDragonGun() end
		if not ShootFunction or type(getupval) ~= "function" or type(setupval) ~= "function" or type(getupvals) ~= "function" then return 0, 0 end
		local upvals = getupvals(ShootFunction)
		if type(upvals) ~= "table" then return 0, 0 end

		if upvals[V_Idx.v21] ~= 727595 then
			for i, v in pairs(upvals) do
				if v == 727595 and type(i) == "number" then
					local offset = i - 15
					V_Idx.v21 = i; V_Idx.v22 = 13 + offset; V_Idx.v23 = 16 + offset
					V_Idx.v24 = 17 + offset; V_Idx.v26 = 12 + offset; V_Idx.v25 = 14 + offset; V_Idx.v27 = 18 + offset
					break
				end
			end
		end

		local v1 = getupval(ShootFunction, V_Idx.v21); local v2 = getupval(ShootFunction, V_Idx.v22)
		local v3 = getupval(ShootFunction, V_Idx.v23); local v4 = getupval(ShootFunction, V_Idx.v24)
		local v5 = getupval(ShootFunction, V_Idx.v25); local v6 = getupval(ShootFunction, V_Idx.v26)
		local v7 = getupval(ShootFunction, V_Idx.v27)
		if not (v1 and v2 and v3 and v4 and v5 and v6 and v7) then return 0, 0 end

		local v8 = v6 * v2
		local v9 = (v5 * v2 + v6 * v1) % v3
		v9 = (v9 * v3 + v8) % v4
		v5 = math.floor(v9 / v3); v6 = v9 - v5 * v3; v7 = v7 + 1

		setupval(ShootFunction, V_Idx.v25, v5); setupval(ShootFunction, V_Idx.v26, v6); setupval(ShootFunction, V_Idx.v27, v7)
		return math.floor(v9 / v4 * 16777215), v7
	end

	local function GetEntityPart(entity: Model): BasePart?
		local part = entity:FindFirstChild("HumanoidRootPart") or entity:FindFirstChild("Engine") or entity:FindFirstChild("Head") or entity:FindFirstChild("Base") or entity.PrimaryPart
		return if part and part:IsA("BasePart") then part else nil
	end

	local function GetClosestTarget(): BasePart?
		local lp = LocalPlayer or Players.LocalPlayer
		local char = lp and lp.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then return nil end

		local closest: BasePart? = nil
		local dist: number = tonumber((_G :: any).G_MaxDistance) or 400
		local myPos = root.Position

		if (_G :: any).G_AttackMobs then
			local enemies = Workspace:FindFirstChild("Enemies")
			if enemies then
				for _, enemy in ipairs(enemies:GetChildren()) do
					if enemy:IsA("Model") then
						local hum = enemy:FindFirstChildOfClass("Humanoid")
						local r = GetEntityPart(enemy)
						if hum and hum.Health > 0 and r then
							local d = (r.Position - myPos).Magnitude
							if d < dist then dist = d; closest = r end
						end
					end
				end
			end
		end

		if (_G :: any).G_AttackSeaEvents then
			local seaFolders = { Workspace:FindFirstChild("SeaBeasts"), Workspace:FindFirstChild("SeaEvents") }
			for _, folder in ipairs(seaFolders) do
				if folder then
					for _, seaMob in ipairs(folder:GetChildren()) do
						if seaMob:IsA("Model") then
							local hum = seaMob:FindFirstChildOfClass("Humanoid")
							local r = GetEntityPart(seaMob)
							if r and (not hum or hum.Health > 0) then
								local d = (r.Position - myPos).Magnitude
								if d < dist then dist = d; closest = r end
							end
						end
					end
				end
			end
			for _, obj in ipairs(Workspace:GetChildren()) do
				if obj:IsA("Model") and obj ~= char then
					local name = string.lower(obj.Name)
					if string.find(name, "ship", 1, true) or string.find(name, "boat", 1, true) or string.find(name, "beast", 1, true) or string.find(name, "terror", 1, true) or string.find(name, "piranha", 1, true) or string.find(name, "leviathan", 1, true) then
						local hum = obj:FindFirstChildOfClass("Humanoid")
						local r = GetEntityPart(obj)
						if r and (not hum or hum.Health > 0) then
							local d = (r.Position - myPos).Magnitude
							if d < dist then dist = d; closest = r end
						end
					end
				end
			end
		end

		if (_G :: any).G_AttackPlayers then
			for _, player in ipairs(Players:GetPlayers()) do
				if player ~= lp and player.Character then
					local hum = player.Character:FindFirstChildOfClass("Humanoid")
					local r = player.Character:FindFirstChild("HumanoidRootPart")
					if hum and hum.Health > 0 and r and r:IsA("BasePart") then
						local d = (r.Position - myPos).Magnitude
						if d < dist then dist = d; closest = r end
					end
				end
			end
		end

		return closest
	end

	local function getWidgets(): any
		return env.MONODY_ExtraWidgets or (_G :: any).MONODY_ExtraWidgets or env.DarlingX_ExtraWidgets or (_G :: any).DarlingX_ExtraWidgets
	end

	local function syncRenderLoop()
		local active = ((_G :: any).G_DragonGunM1 == true)
		if active and not renderConn then
			renderConn = RunService.RenderStepped:Connect(function()
				if not (_G :: any).G_DragonGunM1 then return end
				local lp = LocalPlayer or Players.LocalPlayer
				local char = lp and lp.Character
				local tool = char and char:FindFirstChildOfClass("Tool")
				if tool and tool.ToolTip == "Gun" then
					local target = GetClosestTarget()
					if target then
						local shots = tonumber((_G :: any).G_ShotsPerFrame) or 3
						for _ = 1, shots do
							local code, count = GetNextValidator()
							if code ~= 0 and Validator2 and (Validator2 :: any).FireServer then
								pcall(function() (Validator2 :: any):FireServer(code, count) end)
							end
							pcall(function()
								tool:SetAttribute("LocalOverheat", 0)
								tool:SetAttribute("LocalTotalShots", (tool:GetAttribute("LocalTotalShots") or 0) + 1)
							end)
							if ShootGunEvent and (ShootGunEvent :: any).FireServer then
								pcall(function() (ShootGunEvent :: any):FireServer(target.Position, { target }) end)
							end
						end
					end
				end
			end)
		elseif not active and renderConn then
			pcall(function() renderConn:Disconnect() end)
			renderConn = nil
		end
	end

	if not inputConn then
		inputConn = UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
			if gameProcessed then return end
			local enabledFlag = env.MONODY_DragonM1Enabled or (_G :: any).MONODY_DragonM1Enabled or env.DarlingX_DragonM1Enabled or (_G :: any).DarlingX_DragonM1Enabled
			if input.KeyCode == Enum.KeyCode.G and enabledFlag then
				local nextState = not ((_G :: any).G_DragonGunM1 == true)
				setFlag("G_DragonGunM1", nextState)
				syncRenderLoop()
				local widgets = getWidgets()
				if widgets and type(widgets.UpdateDragonM1Visual) == "function" then pcall(widgets.UpdateDragonM1Visual, nextState) end
			end
		end)
	end

	return {
		SetEnabled = function(state: boolean)
			local boolState = (state == true)
			setFlag("G_DragonGunM1", boolState)
			syncRenderLoop()
			local widgets = getWidgets()
			if widgets and type(widgets.UpdateDragonM1Visual) == "function" then pcall(widgets.UpdateDragonM1Visual, boolState) end
		end,
		SetWidgetVisible = function(state: boolean)
			local widgets = getWidgets()
			if widgets and type(widgets.SetDragonM1WidgetVisible) == "function" then pcall(widgets.SetDragonM1WidgetVisible, state == true) end
		end,
		UpdateVisual = function(state: boolean)
			local widgets = getWidgets()
			if widgets and type(widgets.UpdateDragonM1Visual) == "function" then pcall(widgets.UpdateDragonM1Visual, state) end
		end,
	}
end)

local ExtraWidgets = defineModule("modules/pvp/extra_widgets.lua", function()
	local Players = game:GetService("Players")
	local CoreGui = game:GetService("CoreGui")
	local Workspace = game:GetService("Workspace")
	local LocalPlayer = Players.LocalPlayer

	local function getGuiParent(): Instance?
		if typeof(gethui) == "function" then
			local ok, h = pcall(gethui)
			if ok and h and typeof(h) == "Instance" then return h end
		end
		if CoreGui then
			local pOk = pcall(function() local t = Instance.new("Folder"); t.Parent = CoreGui; t:Destroy() end)
			if pOk then return CoreGui end
		end
		local lp = LocalPlayer or Players.LocalPlayer
		return lp and (lp:FindFirstChildOfClass("PlayerGui") or lp:FindFirstChild("PlayerGui") or lp:WaitForChild("PlayerGui", 2))
	end

	local function ensureParent(gui: GuiObject?)
		if not gui then return end
		local p = getGuiParent()
		if p and gui.Parent ~= p then pcall(function() gui.Parent = p end) end
	end

	local function makeDraggable(targetFrame: Frame, dragHandle: GuiObject, onClick: (() -> ())?)
		local dragging = false
		local dragStart: Vector3? = nil
		local startPos: UDim2? = nil
		local startTime = 0
		local isDrag = false
		local lastClickTick = 0

		local function fireClick()
			local now = os.clock()
			if now - lastClickTick < 0.25 then return end
			lastClickTick = now
			if onClick then pcall(onClick) end
		end

		dragHandle.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true; isDrag = false; dragStart = input.Position; startPos = targetFrame.Position; startTime = os.clock()
			end
		end)

		dragHandle.InputChanged:Connect(function(input: InputObject)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				if dragStart and startPos then
					local delta = input.Position - dragStart
					if delta.Magnitude > 28 then
						isDrag = true
						targetFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
					end
				end
			end
		end)

		dragHandle.InputEnded:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				if dragging then
					dragging = false
					local duration = os.clock() - startTime
					local totalDist = if dragStart then (input.Position - dragStart).Magnitude else 0
					if not isDrag or totalDist < 25 or duration < 0.28 then fireClick() end
				end
			end
		end)

		pcall(function()
			if dragHandle:IsA("GuiButton") then
				dragHandle.Activated:Connect(function() if not isDrag then fireClick() end end)
			end
		end)
	end

	local function createGlassWidget(name: string, size: UDim2, pos: UDim2): (ScreenGui, Frame, TextButton)
		local gui = Instance.new("ScreenGui")
		gui.Name = name; gui.ResetOnSpawn = false; gui.DisplayOrder = 99999; gui.IgnoreGuiInset = true; gui.Enabled = false
		pcall(function()
			if typeof(syn) == "table" and typeof((syn :: any).protect_gui) == "function" then (syn :: any).protect_gui(gui) end
			gui.Parent = getGuiParent()
		end)

		local container = Instance.new("Frame")
		container.Name = name .. "_Container"; container.Size = size; container.Position = pos
		container.BackgroundColor3 = Color3.fromRGB(18, 14, 28); container.BackgroundTransparency = 0.45
		container.Active = true; container.Parent = gui
		Instance.new("UICorner", container).CornerRadius = UDim.new(0, 10)

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(255, 255, 255); stroke.Thickness = 1.0; stroke.Transparency = 0.6
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; stroke.Parent = container

		local btn = Instance.new("TextButton")
		btn.Name = name .. "_Btn"; btn.Size = UDim2.new(1, -6, 1, -6); btn.Position = UDim2.new(0, 3, 0, 3)
		btn.BackgroundColor3 = Color3.fromRGB(48, 38, 72); btn.BackgroundTransparency = 0.5
		btn.Font = Enum.Font.GothamBold; btn.TextSize = 11; btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.AutoButtonColor = false; btn.Parent = container
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

		return gui, container, btn
	end

	local SuperJumpUI: ScreenGui? = nil
	local jumpBtnRef: TextButton? = nil
	local function doSuperJump()
		local enabled = env.MONODY_SuperJump or (_G :: any).MONODY_SuperJump or env.DarlingX_SuperJump or (_G :: any).DarlingX_SuperJump
		if not enabled then return end
		pcall(function()
			local lp = LocalPlayer or Players.LocalPlayer
			local char = lp and lp.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") then
				local force = tonumber(env.MONODY_SuperJumpPower or (_G :: any).MONODY_SuperJumpPower or env.DarlingX_SuperJumpPower or (_G :: any).DarlingX_SuperJumpPower) or 216
				hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, force, hrp.AssemblyLinearVelocity.Z)
			end
		end)
	end
	local function initSuperJumpUI()
		if SuperJumpUI and SuperJumpUI.Parent then return end
		local gui, container, btn = createGlassWidget("SuperJumpWidget", UDim2.fromOffset(92, 38), UDim2.new(0.85, 0, 0.58, 0))
		SuperJumpUI = gui; jumpBtnRef = btn; btn.Text = "JUMP"; btn.TextSize = 12
		makeDraggable(container, btn, doSuperJump)
	end

	local CamlockUI: ScreenGui? = nil
	local lockBtnRef: TextButton? = nil
	local function updateLockVisual(state: boolean?)
		if not lockBtnRef then return end
		local active = if state ~= nil then (state == true) else ((_G :: any).MONODY_Camlock == true or (_G :: any).DarlingX_Camlock == true)
		if active then
			lockBtnRef.BackgroundColor3 = Color3.fromRGB(0, 180, 80); lockBtnRef.BackgroundTransparency = 0.2
			local targetName = env.MONODY_CamlockTargetName or (_G :: any).MONODY_CamlockTargetName or env.DarlingX_CamlockTargetName or (_G :: any).DarlingX_CamlockTargetName
			if targetName and tostring(targetName) ~= "" then
				local cleanName = tostring(targetName)
				if #cleanName > 8 then cleanName = string.sub(cleanName, 1, 7) .. ".." end
				lockBtnRef.Text = "LOCK: " .. cleanName
			else
				lockBtnRef.Text = "LOCK: ON"
			end
		else
			lockBtnRef.BackgroundColor3 = Color3.fromRGB(36, 30, 50); lockBtnRef.BackgroundTransparency = 0.5
			lockBtnRef.Text = "LOCK: OFF"
		end
	end
	local function initCamlockUI()
		if CamlockUI and CamlockUI.Parent then return end
		local gui, container, btn = createGlassWidget("CamlockWidget", UDim2.fromOffset(96, 38), UDim2.new(0.85, 0, 0.50, 0))
		CamlockUI = gui; lockBtnRef = btn; updateLockVisual(false)
		makeDraggable(container, btn, function()
			local mod = env.MONODY_CamlockMod or (_G :: any).MONODY_CamlockMod or env.DarlingX_CamlockMod or (_G :: any).DarlingX_CamlockMod
			if mod and type(mod.Toggle) == "function" then mod.Toggle(); return end
			local toggleFn = env.MONODY_ToggleCamlock or (_G :: any).MONODY_ToggleCamlock or env.DarlingX_ToggleCamlock or (_G :: any).DarlingX_ToggleCamlock
			if type(toggleFn) == "function" then toggleFn() end
		end)
	end

	local DragonM1UI: ScreenGui? = nil
	local m1BtnRef: TextButton? = nil
	local function updateDragonM1Visual(state: boolean?)
		if not m1BtnRef then return end
		local active = if state ~= nil then (state == true) else ((_G :: any).G_DragonGunM1 == true)
		if active then
			m1BtnRef.BackgroundColor3 = Color3.fromRGB(0, 190, 90); m1BtnRef.BackgroundTransparency = 0.3; m1BtnRef.Text = "M1: ON"
		else
			m1BtnRef.BackgroundColor3 = Color3.fromRGB(48, 38, 72); m1BtnRef.BackgroundTransparency = 0.5; m1BtnRef.Text = "M1: OFF"
		end
	end
	local function initDragonM1UI()
		if DragonM1UI and DragonM1UI.Parent then return end
		local gui, container, btn = createGlassWidget("DragonM1Widget", UDim2.fromOffset(96, 38), UDim2.new(0.85, 0, 0.42, 0))
		DragonM1UI = gui; m1BtnRef = btn; updateDragonM1Visual()
		makeDraggable(container, btn, function()
			local m1Enabled = env.MONODY_DragonM1Enabled or (_G :: any).MONODY_DragonM1Enabled or env.DarlingX_DragonM1Enabled or (_G :: any).DarlingX_DragonM1Enabled
			if not m1Enabled then return end
			local nextState = not ((_G :: any).G_DragonGunM1 == true)
			env.G_DragonGunM1 = nextState; (_G :: any).G_DragonGunM1 = nextState
			updateDragonM1Visual(nextState)
		end)
	end

	local SanguineUI: ScreenGui? = nil
	local sanguineBtnRef: TextButton? = nil
	local sanguinePulseActive = false
	local function doSanguineBoost()
		local enabled = env.MONODY_SanguineBoost or (_G :: any).MONODY_SanguineBoost or env.DarlingX_SanguineBoost or (_G :: any).DarlingX_SanguineBoost
		if not enabled then return end
		pcall(function()
			local lp = LocalPlayer or Players.LocalPlayer
			local char = lp and lp.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if not hrp or not hrp:IsA("BasePart") then return end
			local cam = Workspace.CurrentCamera
			local dir = if cam then cam.CFrame.LookVector else hrp.CFrame.LookVector
			local att = Instance.new("Attachment"); att.Parent = hrp
			local lv = Instance.new("LinearVelocity")
			lv.MaxForce = math.huge; lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
			lv.VectorVelocity = dir * 400; lv.Attachment0 = att; lv.Parent = hrp
			task.delay(0.9, function()
				if lv and lv.Parent then pcall(function() lv:Destroy() end) end
				if att and att.Parent then pcall(function() att:Destroy() end) end
			end)
		end)
	end
	local function updateSanguineVisual(isBoosting: boolean)
		if not sanguineBtnRef then return end
		if isBoosting then
			sanguineBtnRef.BackgroundColor3 = Color3.fromRGB(0, 220, 100); sanguineBtnRef.BackgroundTransparency = 0.2; sanguineBtnRef.Text = "BOOST!"
		else
			sanguineBtnRef.BackgroundColor3 = Color3.fromRGB(110, 45, 170); sanguineBtnRef.BackgroundTransparency = 0.4; sanguineBtnRef.Text = "BOOST Z"
		end
	end
	local function triggerSanguineAction()
		local enabled = env.MONODY_SanguineBoost or (_G :: any).MONODY_SanguineBoost or env.DarlingX_SanguineBoost or (_G :: any).DarlingX_SanguineBoost
		if not enabled or sanguinePulseActive then return end
		sanguinePulseActive = true; doSanguineBoost(); updateSanguineVisual(true)
		task.delay(0.35, function() updateSanguineVisual(false); sanguinePulseActive = false end)
	end
	local function initSanguineUI()
		if SanguineUI and SanguineUI.Parent then return end
		local gui, container, btn = createGlassWidget("SanguineWidget", UDim2.fromOffset(92, 38), UDim2.new(0.85, 0, 0.34, 0))
		SanguineUI = gui; sanguineBtnRef = btn; updateSanguineVisual(false)
		makeDraggable(container, btn, triggerSanguineAction)
	end

	initSuperJumpUI(); initCamlockUI(); initDragonM1UI(); initSanguineUI()

	local Widgets = {
		SetSuperJumpWidgetVisible = function(state: boolean)
			if not SuperJumpUI or not SuperJumpUI.Parent then initSuperJumpUI() end
			if SuperJumpUI then ensureParent(SuperJumpUI); SuperJumpUI.Enabled = (state == true) end
		end,
		DoSuperJump = doSuperJump,
		SetCamlockWidgetVisible = function(state: boolean)
			if not CamlockUI or not CamlockUI.Parent then initCamlockUI() end
			if CamlockUI then ensureParent(CamlockUI); CamlockUI.Enabled = (state == true); updateLockVisual(false) end
		end,
		UpdateCamlockVisual = updateLockVisual,
		SetDragonM1WidgetVisible = function(state: boolean)
			if not DragonM1UI or not DragonM1UI.Parent then initDragonM1UI() end
			if DragonM1UI then ensureParent(DragonM1UI); DragonM1UI.Enabled = (state == true); updateDragonM1Visual() end
		end,
		UpdateDragonM1Visual = updateDragonM1Visual,
		SetSanguineWidgetVisible = function(state: boolean)
			if not SanguineUI or not SanguineUI.Parent then initSanguineUI() end
			if SanguineUI then ensureParent(SanguineUI); SanguineUI.Enabled = (state == true); updateSanguineVisual(false) end
		end,
		UpdateSanguineVisual = updateSanguineVisual,
		DoSanguineBoost = triggerSanguineAction,
	}

	env.MONODY_ExtraWidgets = Widgets; env.DarlingX_ExtraWidgets = Widgets
	(_G :: any).MONODY_ExtraWidgets = Widgets; (_G :: any).DarlingX_ExtraWidgets = Widgets
	return Widgets
end)

local FastAttack = defineModule("modules/pvp/fast_attack.lua", function()
	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Workspace = game:GetService("Workspace")
	local LocalPlayer = Players.LocalPlayer

	local Mod = {
		Enabled = false,
		Distance = 85,
		ClickDelay = 0,
		Running = false,
	}

	local RegisterAttack: RemoteEvent? = nil
	local RegisterHit: RemoteEvent? = nil
	local attackThread: thread? = nil

	local function resolveRemotes(): boolean
		if RegisterAttack and RegisterHit then return true end
		pcall(function()
			local net = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
			if net then
				local ra = net:FindFirstChild("RE/RegisterAttack") or net:FindFirstChild("RegisterAttack")
				local rh = net:FindFirstChild("RE/RegisterHit") or net:FindFirstChild("RegisterHit")
				if ra and ra:IsA("RemoteEvent") then RegisterAttack = ra end
				if rh and rh:IsA("RemoteEvent") then RegisterHit = rh end
			end
			if not (RegisterAttack and RegisterHit) then
				for _, v in ipairs(ReplicatedStorage:GetDescendants()) do
					if v:IsA("RemoteEvent") then
						if v.Name == "RE/RegisterHit" or v.Name == "RegisterHit" then RegisterHit = v
						elseif v.Name == "RE/RegisterAttack" or v.Name == "RegisterAttack" then RegisterAttack = v end
					end
					if RegisterHit and RegisterAttack then break end
				end
			end
		end)
		return RegisterAttack ~= nil and RegisterHit ~= nil
	end

	resolveRemotes()

	local function isAlive(char: Instance?): boolean
		if not char or not char:IsA("Model") then return false end
		local hum = char:FindFirstChildOfClass("Humanoid")
		return hum ~= nil and hum.Health > 0
	end

	local function collectEnemies(): (BasePart?, { { Instance } })
		local lp = LocalPlayer or Players.LocalPlayer
		local char = lp and lp.Character
		local root = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
		if not root or not root:IsA("BasePart") then return nil, {} end

		local myPos = root.Position
		local enemiesList: { { Instance } } = {}
		local basePart: BasePart? = nil
		local shortestDist = Mod.Distance

		local function processFolder(folder: Instance?)
			if not folder then return end
			for _, enemy in ipairs(folder:GetChildren()) do
				if enemy ~= char and enemy:IsA("Model") and isAlive(enemy) then
					local head = enemy:FindFirstChild("Head") or enemy:FindFirstChild("HumanoidRootPart")
					if head and head:IsA("BasePart") then
						local d = (head.Position - myPos).Magnitude
						if d <= Mod.Distance then
							table.insert(enemiesList, { enemy, head })
							if d < shortestDist then shortestDist = d; basePart = head end
						end
					end
				end
			end
		end

		processFolder(Workspace:FindFirstChild("Enemies"))
		processFolder(Workspace:FindFirstChild("Characters"))

		for _, p in ipairs(Players:GetPlayers()) do
			local enemyChar = p.Character
			if p ~= lp and enemyChar and isAlive(enemyChar) then
				local head = enemyChar:FindFirstChild("Head") or enemyChar:FindFirstChild("HumanoidRootPart")
				if head and head:IsA("BasePart") then
					local d = (head.Position - myPos).Magnitude
					if d <= Mod.Distance then
						table.insert(enemiesList, { enemyChar, head })
						if d < shortestDist then shortestDist = d; basePart = head end
					end
				end
			end
		end

		return basePart, enemiesList
	end

	local function performAttack(basePart: BasePart?, enemiesList: { { Instance } })
		if not basePart or #enemiesList == 0 then return end
		resolveRemotes()
		if RegisterAttack then pcall(function() (RegisterAttack :: RemoteEvent):FireServer(Mod.ClickDelay) end) end
		if RegisterHit then pcall(function() (RegisterHit :: RemoteEvent):FireServer(basePart, enemiesList) end) end
	end

	function Mod.enable()
		Mod.Enabled = true
		if attackThread then return end
		Mod.Running = true
		attackThread = task.spawn(function()
			while Mod.Enabled do
				task.wait(0.05)
				pcall(function()
					local lp = LocalPlayer or Players.LocalPlayer
					local char = lp and lp.Character
					if not char then return end
					local tool = char:FindFirstChildOfClass("Tool")
					if not tool or tool.ToolTip == "Gun" then return end
					local basePart, enemiesList = collectEnemies()
					if basePart and #enemiesList > 0 then performAttack(basePart, enemiesList) end
				end)
			end
			Mod.Running = false; attackThread = nil
		end)
	end

	function Mod.disable()
		Mod.Enabled = false; Mod.Running = false
		if attackThread then pcall(task.cancel, attackThread); attackThread = nil end
	end

	function Mod.toggle(state: boolean?)
		local targetState = if state == nil then not Mod.Enabled else (state == true)
		if targetState then Mod.enable() else Mod.disable() end
	end

	return Mod
end)

local SanguineBoost = defineModule("modules/pvp/sanguine_boost.lua", function()
	local Players = game:GetService("Players")
	local UserInputService = game:GetService("UserInputService")
	local Workspace = game:GetService("Workspace")
	local player = Players.LocalPlayer

	local velocityPower = 400
	local boostDuration = 0.9
	local isCooldown = false

	local function isBoostEnabled(): boolean
		return (env.MONODY_SanguineBoost == true) or ((_G :: any).MONODY_SanguineBoost == true) or (env.DarlingX_SanguineBoost == true) or ((_G :: any).DarlingX_SanguineBoost == true)
	end

	local function doBoost()
		local lp = player or Players.LocalPlayer
		local character = lp and lp.Character
		if not character then return end
		local hrp = character:FindFirstChild("HumanoidRootPart")
		if not hrp or not hrp:IsA("BasePart") then return end

		local cam = Workspace.CurrentCamera
		local dir = if cam then cam.CFrame.LookVector else hrp.CFrame.LookVector
		local att = Instance.new("Attachment"); att.Parent = hrp
		local lv = Instance.new("LinearVelocity")
		lv.MaxForce = math.huge; lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		lv.VectorVelocity = dir * velocityPower; lv.Attachment0 = att; lv.Parent = hrp

		task.delay(boostDuration, function()
			if lv and lv.Parent then pcall(function() lv:Destroy() end) end
			if att and att.Parent then pcall(function() att:Destroy() end) end
		end)
	end

	local function getWidgets(): any
		return env.MONODY_ExtraWidgets or (_G :: any).MONODY_ExtraWidgets or env.DarlingX_ExtraWidgets or (_G :: any).DarlingX_ExtraWidgets
	end

	local function triggerBoostWithVisual()
		if isCooldown then return end
		isCooldown = true
		doBoost()
		local widgets = getWidgets()
		if widgets and type(widgets.UpdateSanguineVisual) == "function" then pcall(widgets.UpdateSanguineVisual, true) end
		task.delay(0.35, function()
			local w = getWidgets()
			if w and type(w.UpdateSanguineVisual) == "function" then pcall(w.UpdateSanguineVisual, false) end
			isCooldown = false
		end)
	end

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then return end
		if input.KeyCode == Enum.KeyCode.Z and isBoostEnabled() then triggerBoostWithVisual() end
	end)

	return {
		DoBoost = doBoost,
		Trigger = triggerBoostWithVisual,
		SetEnabled = function(state: boolean)
			local boolState = (state == true)
			env.MONODY_SanguineBoost = boolState; env.DarlingX_SanguineBoost = boolState
			(_G :: any).MONODY_SanguineBoost = boolState; (_G :: any).DarlingX_SanguineBoost = boolState
			local widgets = getWidgets()
			if widgets and type(widgets.SetSanguineWidgetVisible) == "function" then pcall(widgets.SetSanguineWidgetVisible, boolState) end
		end,
		SetWidgetVisible = function(state: boolean)
			local widgets = getWidgets()
			if widgets and type(widgets.SetSanguineWidgetVisible) == "function" then pcall(widgets.SetSanguineWidgetVisible, state == true) end
		end,
	}
end)

-- ============================================================================
-- SORU MODULE
-- ============================================================================
local SoruController = defineModule("modules/soru/soru_controller.lua", function()
	local Players = game:GetService("Players")
	local UserInputService = game:GetService("UserInputService")
	local VirtualInputManager = game:GetService("VirtualInputManager")

	local LocalPlayer = Players.LocalPlayer
	local Mouse = LocalPlayer and LocalPlayer:GetMouse()

	local Mod = {
		MasterEnabled = false,
		InfiniteEnabled = false,
		AimbotEnabled = false,
		TargetMode = "Nearest Player",
		SelectedPlayer = nil :: string?,
		MaxDistance = 2000,
		SkillComboEnabled = false,
		SkillWeapon = "Fruit",
		SkillKey = "Z",
		SkillDelay = 0.25,
		Hooked = false,
		InfiniteLoopRunning = false,
	}

	local FLASH_NAMES = { "FlashStepRegular", "FlashStepDraco", "FlashStep", "Flashstep", "Soru" }
	local FLASH_IDS = { "17555632156", "18461649274", "616006778", "616010882", "5403485593", "5403491911" }
	local isComboRunning = false
	local charAttrConn: RBXScriptConnection? = nil
	local animPlayedConn: RBXScriptConnection? = nil

	local function isFlashstepAnim(track: AnimationTrack?): boolean
		if not track then return false end
		local name = string.lower(track.Name or "")
		for _, n in ipairs(FLASH_NAMES) do
			if string.find(name, string.lower(n), 1, true) then
				return true
			end
		end
		local anim = track.Animation
		local animId = if anim then anim.AnimationId else ""
		local id = string.match(animId, "%d+") or ""
		for _, fid in ipairs(FLASH_IDS) do
			if id == fid then
				return true
			end
		end
		return false
	end

	local function getAimbotTarget(): BasePart?
		local lp = LocalPlayer or Players.LocalPlayer
		local myChar = lp and lp.Character
		local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if not myHRP or not myHRP:IsA("BasePart") then return nil end

		if Mod.TargetMode ~= "Nearest Player" and Mod.SelectedPlayer then
			local targetPlayer = Players:FindFirstChild(Mod.SelectedPlayer)
			if targetPlayer and targetPlayer:IsA("Player") and targetPlayer.Character then
				local eHRP = targetPlayer.Character:FindFirstChild("HumanoidRootPart")
				local eHum = targetPlayer.Character:FindFirstChildOfClass("Humanoid")
				if eHRP and eHRP:IsA("BasePart") and eHum and eHum.Health > 0 then
					local dist = (myHRP.Position - eHRP.Position).Magnitude
					if dist <= Mod.MaxDistance then
						return eHRP
					end
				end
			end
		end

		local closestDist = Mod.MaxDistance
		local bestHRP: BasePart? = nil

		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= lp and p.Character then
				local eHRP = p.Character:FindFirstChild("HumanoidRootPart")
				local eHum = p.Character:FindFirstChildOfClass("Humanoid")
				if eHRP and eHRP:IsA("BasePart") and eHum and eHum.Health > 0 then
					local dist = (myHRP.Position - eHRP.Position).Magnitude
					if dist < closestDist then
						closestDist = dist
						bestHRP = eHRP
					end
				end
			end
		end

		return bestHRP
	end

	local function setupMetamethodHook()
		if Mod.Hooked then return end
		local hookMeta = (typeof(hookmetamethod) == "function") and hookmetamethod or nil
		if not hookMeta or not Mouse then return end

		local newClosure = (typeof(newcclosure) == "function") and newcclosure or function(fn) return fn end
		local checkCaller = (typeof(checkcaller) == "function") and checkcaller or nil

		pcall(function()
			local oldIndex: any
			oldIndex = hookMeta(game, "__index", newClosure(function(self: any, key: any)
				if (not checkCaller or not checkCaller()) and self == Mouse and (key == "Hit" or key == "Target") then
					if Mod.AimbotEnabled then
						local targetHRP = getAimbotTarget()
						if targetHRP then
							if key == "Hit" then
								return CFrame.new(targetHRP.Position)
							elseif key == "Target" then
								return targetHRP
							end
						end
					end
				end
				return oldIndex(self, key)
			end))
			Mod.Hooked = true
		end)
	end

	local function isToolMatchingType(tool: Instance, targetType: string?): boolean
		if not tool or not tool:IsA("Tool") then return false end
		local tt = string.lower(tool.ToolTip or "")
		local name = string.lower(tool.Name)
		local tType = string.lower(targetType or "Fruit")

		if string.find(tType, "fruit", 1, true) then
			return string.find(tt, "fruit", 1, true) ~= nil or string.find(name, "fruit", 1, true) ~= nil or string.find(name, "portal", 1, true) ~= nil
		elseif string.find(tType, "melee", 1, true) then
			return string.find(tt, "melee", 1, true) ~= nil or string.find(name, "combat", 1, true) ~= nil or string.find(name, "fist", 1, true) ~= nil or string.find(name, "sanguine", 1, true) ~= nil or string.find(name, "karate", 1, true) ~= nil
		elseif string.find(tType, "sword", 1, true) then
			return string.find(tt, "sword", 1, true) ~= nil or string.find(name, "blade", 1, true) ~= nil or string.find(name, "katana", 1, true) ~= nil or string.find(name, "saber", 1, true) ~= nil
		elseif string.find(tType, "gun", 1, true) then
			return string.find(tt, "gun", 1, true) ~= nil or string.find(name, "rifle", 1, true) ~= nil or string.find(name, "cannon", 1, true) ~= nil or string.find(name, "flintlock", 1, true) ~= nil
		end
		return string.find(name, tType, 1, true) ~= nil
	end

	local function executeSkillCombo()
		if not Mod.SkillComboEnabled then return end
		if isComboRunning then return end
		isComboRunning = true

		task.spawn(function()
			local d = tonumber(Mod.SkillDelay) or 0.25
			task.wait(d)
			if not Mod.SkillComboEnabled then
				isComboRunning = false
				return
			end

			local lp = LocalPlayer or Players.LocalPlayer
			local myChar = lp and lp.Character
			local hum = myChar and myChar:FindFirstChildOfClass("Humanoid")
			if not hum then
				isComboRunning = false
				return
			end

			local targetToolName = Mod.SkillWeapon or "Fruit"
			local foundTool: Tool? = nil

			if myChar then
				for _, item in ipairs(myChar:GetChildren()) do
					if item:IsA("Tool") and isToolMatchingType(item, targetToolName) then
						foundTool = item
						break
					end
				end
			end

			if not foundTool and lp then
				local backpack = lp:FindFirstChild("Backpack")
				if backpack then
					for _, item in ipairs(backpack:GetChildren()) do
						if item:IsA("Tool") and isToolMatchingType(item, targetToolName) then
							foundTool = item
							pcall(function() hum:EquipTool(foundTool :: Tool) end)
							task.wait(0.08)
							break
						end
					end
				end
			end

			local key = Mod.SkillKey or "Z"
			local keyEnum = (Enum.KeyCode :: any)[key]

			pcall(function()
				if keyEnum and VirtualInputManager then
					VirtualInputManager:SendKeyEvent(true, keyEnum, false, game)
					task.wait(0.06)
					VirtualInputManager:SendKeyEvent(false, keyEnum, false, game)
				end
			end)

			task.wait(0.5)
			isComboRunning = false
		end)
	end

	local function setupCharacter(char: Model?)
		if not char then return end
		if charAttrConn then pcall(function() charAttrConn:Disconnect() end); charAttrConn = nil end
		if animPlayedConn then pcall(function() animPlayedConn:Disconnect() end); animPlayedConn = nil end

		if Mod.InfiniteEnabled then
			pcall(function() char:SetAttribute("FlashstepCooldown", 1) end)
			charAttrConn = char:GetAttributeChangedSignal("FlashstepCooldown"):Connect(function()
				if Mod.InfiniteEnabled and char:GetAttribute("FlashstepCooldown") ~= 1 then
					pcall(function() char:SetAttribute("FlashstepCooldown", 1) end)
				end
			end)
		end

		local hum = char:WaitForChild("Humanoid", 4)
		if hum and hum:IsA("Humanoid") then
			animPlayedConn = hum.AnimationPlayed:Connect(function(track: AnimationTrack)
				if isFlashstepAnim(track) then
					executeSkillCombo()
				end
			end)
		end
	end

	UserInputService.InputBegan:Connect(function(input: InputObject, gp: boolean)
		if gp then return end
		if input.KeyCode == Enum.KeyCode.R then
			if Mod.SkillComboEnabled then
				executeSkillCombo()
			end
		end
	end)

	function Mod.setInfinite(state: boolean)
		Mod.InfiniteEnabled = (state == true)
		local lp = LocalPlayer or Players.LocalPlayer
		local char = lp and lp.Character
		if char then setupCharacter(char) end

		if Mod.InfiniteEnabled then
			if not Mod.InfiniteLoopRunning then
				Mod.InfiniteLoopRunning = true
				task.spawn(function()
					while Mod.InfiniteEnabled do
						task.wait(0.5)
						local curLP = LocalPlayer or Players.LocalPlayer
						local c = curLP and curLP.Character
						if c and c:GetAttribute("FlashstepCooldown") ~= 1 then
							pcall(function() c:SetAttribute("FlashstepCooldown", 1) end)
						end
					end
					Mod.InfiniteLoopRunning = false
				end)
			end
		end
	end

	function Mod.setAimbot(state: boolean)
		Mod.AimbotEnabled = (state == true)
		if Mod.AimbotEnabled then
			setupMetamethodHook()
		end
	end

	function Mod.setSkillCombo(state: boolean)
		Mod.SkillComboEnabled = (state == true)
	end

	if LocalPlayer then
		if LocalPlayer.Character then
			setupCharacter(LocalPlayer.Character)
		end
		LocalPlayer.CharacterAdded:Connect(setupCharacter)
	end

	return Mod
end)

-- ============================================================================
-- MISC MODULE
-- ============================================================================
local ClientTweaks = defineModule("modules/misc/client_tweaks.lua", function()
	local Players = game:GetService("Players")
	local Lighting = game:GetService("Lighting")
	local RunService = game:GetService("RunService")
	local Workspace = game:GetService("Workspace")

	local LocalPlayer = Players.LocalPlayer

	local Mod = {
		FFlags1Enabled = false,
		NoAnimEnabled = false,
		FFlagsAddedConn = nil :: RBXScriptConnection?,
		FFlagsThread = nil :: thread?,
		NoAnimConn = nil :: RBXScriptConnection?,
	}

	local function getExecutorFunc(name: string): any
		if typeof(rawget) == "function" then
			local gVal = rawget(_G :: any, name)
			if gVal then return gVal end
		end
		if typeof(getgenv) == "function" then
			local ok, gEnv = pcall(getgenv)
			if ok and type(gEnv) == "table" and gEnv[name] then
				return gEnv[name]
			end
		end
		return nil
	end

	local function isCharacterPart(obj: Instance): boolean
		local lp = LocalPlayer or Players.LocalPlayer
		local char = lp and lp.Character
		if char and obj:IsDescendantOf(char) then return true end
		for _, p in ipairs(Players:GetPlayers()) do
			local c = p.Character
			if c and obj:IsDescendantOf(c) then return true end
		end
		return false
	end

	local function optimizePart(obj: Instance)
		pcall(function()
			if isCharacterPart(obj) then return end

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
				obj.Enabled = false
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
	local function handleDebris(obj: Instance)
		if not obj:IsA("BasePart") or obj.Anchored or isCharacterPart(obj) then return end
		local size = obj.Size
		if size.X < DEBRIS_SIZE and size.Y < DEBRIS_SIZE and size.Z < DEBRIS_SIZE then
			pcall(function()
				obj.Transparency = 1
				obj.CanCollide = false
			end)
		end
	end

	function Mod.SetFFlags1(state: boolean)
		local target = (state == true)
		if Mod.FFlags1Enabled == target then return end
		Mod.FFlags1Enabled = target

		if Mod.FFlags1Enabled then
			pcall(function()
				local setfps = (typeof(setfpscap) == "function" and setfpscap) or getExecutorFunc("setfpscap")
				if setfps then pcall(setfps, 120) end
			end)

			pcall(function()
				local sff = (typeof(setfflag) == "function" and setfflag) or getExecutorFunc("setfflag")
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
				(settings() :: any).Rendering.QualityLevel = Enum.QualityLevel.Level01
				(settings() :: any).Physics.PhysicsEnvironmentalThrottle = Enum.EnviromentalPhysicsThrottle.Disabled
			end)

			pcall(function()
				local userSettings = UserSettings():GetService("UserGameSettings")
				if userSettings then
					(userSettings :: any).SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel1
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

			if not Mod.FFlagsAddedConn then
				Mod.FFlagsAddedConn = Workspace.DescendantAdded:Connect(function(v: Instance)
					if not Mod.FFlags1Enabled then return end
					RunService.Heartbeat:Wait()
					optimizePart(v)
					handleDebris(v)
				end)
			end

			if not Mod.FFlagsThread then
				Mod.FFlagsThread = task.spawn(function()
					while Mod.FFlags1Enabled do
						clearAtmosphere()
						task.wait(2.5)
					end
					Mod.FFlagsThread = nil
				end)
			end
		else
			if Mod.FFlagsAddedConn then
				pcall(function() Mod.FFlagsAddedConn:Disconnect() end)
				Mod.FFlagsAddedConn = nil
			end
			if Mod.FFlagsThread then
				pcall(task.cancel, Mod.FFlagsThread)
				Mod.FFlagsThread = nil
			end

			pcall(function()
				Lighting.GlobalShadows = true
				Lighting.FogStart = 0
				Lighting.FogEnd = 100000
				Lighting.Brightness = 2
			end)

			pcall(function()
				local terrain = Workspace:FindFirstChildOfClass("Terrain")
				if terrain then
					terrain.WaterWaveSize = 0.15
					terrain.WaterWaveSpeed = 10
					terrain.WaterReflectance = 0.05
					terrain.WaterTransparency = 1
				end
			end)

			pcall(function()
				(settings() :: any).Rendering.QualityLevel = Enum.QualityLevel.Automatic
				(settings() :: any).Physics.PhysicsEnvironmentalThrottle = Enum.EnviromentalPhysicsThrottle.Default
			end)

			pcall(function()
				local userSettings = UserSettings():GetService("UserGameSettings")
				if userSettings then
					(userSettings :: any).SavedQualityLevel = Enum.SavedQualitySetting.Automatic
				end
			end)

			pcall(function()
				local setfps = (typeof(setfpscap) == "function" and setfpscap) or getExecutorFunc("setfpscap")
				if setfps then pcall(setfps, 60) end
			end)

			pcall(function()
				local sff = (typeof(setfflag) == "function" and setfflag) or getExecutorFunc("setfflag")
				if sff then
					pcall(sff, "DFIntTaskSchedulerTargetFps", "60")
					pcall(sff, "FIntRenderShadowIntensity", "100")
					pcall(sff, "FFlagGlobalWindRendering", "True")
				end
			end)
		end
	end

	function Mod.ApplyFastFFlags()
		Mod.SetFFlags1(true)
	end

	local ATTACK_KEYWORDS = { "attack", "slash", "punch", "m1", "combo", "hit", "tool", "ability", "skill", "kamehameha", "bullet", "gun", "sword", "melee", "fruit" }

	local function isAttackAnim(track: AnimationTrack): boolean
		local name = string.lower(track.Name or "")
		for _, kw in ipairs(ATTACK_KEYWORDS) do
			if string.find(name, kw, 1, true) then
				return true
			end
		end
		if track.Priority == Enum.AnimationPriority.Action then
			return true
		end
		return false
	end

	function Mod.SetNoAnimations(state: boolean)
		local target = (state == true)
		if Mod.NoAnimEnabled == target then return end
		Mod.NoAnimEnabled = target

		if Mod.NoAnimEnabled and not Mod.NoAnimConn then
			Mod.NoAnimConn = RunService.Stepped:Connect(function()
				if not Mod.NoAnimEnabled then return end
				local lp = LocalPlayer or Players.LocalPlayer
				local char = lp and lp.Character
				if not char then return end
				local hum = char:FindFirstChildOfClass("Humanoid")
				if not hum then return end
				hum.AutoRotate = true

				local animator = hum:FindFirstChildOfClass("Animator")
				if not animator then return end

				for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
					if not isAttackAnim(track) then
						pcall(function() track:Stop(0) end)
					end
				end
			end)
		elseif not Mod.NoAnimEnabled and Mod.NoAnimConn then
			pcall(function() Mod.NoAnimConn:Disconnect() end)
			Mod.NoAnimConn = nil
		end
	end

	function Mod.ResetAll()
		Mod.SetFFlags1(false)
		Mod.SetNoAnimations(false)
	end

	return Mod
end)

-- ============================================================================
-- MACRO MODULES
-- ============================================================================
local MacroEngine = defineModule("modules/macro/macro_engine.lua", function()
	local Players = game:GetService("Players")
	local VirtualInputManager = game:GetService("VirtualInputManager")
	local UserInputService = game:GetService("UserInputService")
	local CoreGui = game:GetService("CoreGui")

	local LocalPlayer = Players.LocalPlayer
	if not LocalPlayer then
		local s = tick()
		while not LocalPlayer and tick() - s < 3 do
			task.wait(0.05)
			LocalPlayer = Players.LocalPlayer
		end
	end

	export type MacroBlock = {
		Enabled: boolean,
		Weapon: string,
		Skill: string,
		Mode: string,
		Hold: number,
		Jumps: number,
	}

	export type MacroSlot = {
		Name: string,
		Blocks: { MacroBlock },
	}

	local Mod = {
		Enabled = false,
		Running = false,
		RunToken = 0,
		ActiveSlot = 1,
		Loop = false,
		LoopMode = false,
		TriggerKey = Enum.KeyCode.F,
		ShowMobileButton = false,
		Status = "Idle",
		Slots = {
			{
				Name = "Combo 1",
				Blocks = {
					{ Enabled = true,  Weapon = "Melee", Skill = "Z", Mode = "Tap", Hold = 0, Jumps = 0 },
					{ Enabled = true,  Weapon = "Sword", Skill = "X", Mode = "Tap", Hold = 0, Jumps = 0 },
					{ Enabled = true,  Weapon = "Melee", Skill = "C", Mode = "Tap", Hold = 0, Jumps = 0 },
					{ Enabled = false, Weapon = "Gun",   Skill = "Z", Mode = "Tap", Hold = 0, Jumps = 0 },
					{ Enabled = false, Weapon = "Fruit", Skill = "V", Mode = "Tap", Hold = 0, Jumps = 0 },
					{ Enabled = false, Weapon = "Melee", Skill = "X", Mode = "Tap", Hold = 0, Jumps = 0 },
				},
			},
			{
				Name = "Combo 2",
				Blocks = {
					{ Enabled = true,  Weapon = "Sword", Skill = "Z", Mode = "Tap", Hold = 0, Jumps = 0 },
					{ Enabled = true,  Weapon = "Melee", Skill = "Z", Mode = "Tap", Hold = 0, Jumps = 0 },
					{ Enabled = false, Weapon = "Fruit", Skill = "C", Mode = "Tap", Hold = 0, Jumps = 0 },
					{ Enabled = false, Weapon = "Gun",   Skill = "X", Mode = "Tap", Hold = 0, Jumps = 0 },
					{ Enabled = false, Weapon = "Melee", Skill = "C", Mode = "Tap", Hold = 0, Jumps = 0 },
					{ Enabled = false, Weapon = "Sword", Skill = "X", Mode = "Tap", Hold = 0, Jumps = 0 },
				},
			},
			{ Name = "Combo 3", Blocks = {} :: { MacroBlock } },
			{ Name = "Combo 4", Blocks = {} :: { MacroBlock } },
			{ Name = "Combo 5", Blocks = {} :: { MacroBlock } },
		} :: { MacroSlot },
		Blocks = {} :: { MacroBlock },
	}

	for s = 1, 5 do
		Mod.Slots[s] = Mod.Slots[s] or { Name = "Combo " .. tostring(s), Blocks = {} }
		for b = 1, 6 do
			if not Mod.Slots[s].Blocks[b] then
				Mod.Slots[s].Blocks[b] = { Enabled = false, Weapon = "Melee", Skill = "Z", Mode = "Tap", Hold = 0, Jumps = 0 }
			end
		end
	end
	Mod.Blocks = Mod.Slots[1].Blocks

	local statusCallbacks: { (string) -> () } = {}
	local macroThread: thread? = nil
	local activeKey: Enum.KeyCode? = nil
	local macroGui: ScreenGui? = nil
	local macroBtn: TextButton? = nil

	local function getActiveSlot(): MacroSlot
		return Mod.Slots[Mod.ActiveSlot] or Mod.Slots[1]
	end

	local function setStatus(t: any)
		Mod.Status = tostring(t or "Idle")
		for _, cb in ipairs(statusCallbacks) do
			pcall(cb, Mod.Status)
		end
	end

	local function isRunning(token: number): boolean
		return Mod.Running and Mod.RunToken == token
	end

	local function waitFor(duration: number?, token: number): boolean
		local deadline = os.clock() + math.max(0, tonumber(duration) or 0)
		while os.clock() < deadline do
			if not isRunning(token) then return false end
			task.wait()
		end
		return isRunning(token)
	end

	local CATEGORY_TIPS: { [string]: { string } } = {
		Melee = { "Melee" },
		Sword = { "Sword" },
		Fruit = { "Blox Fruit", "Fruit" },
		Gun   = { "Gun" },
	}

	local function toolMatches(tool: Instance?, category: string?): boolean
		if not (tool and tool:IsA("Tool")) then return false end
		local tips = if category then CATEGORY_TIPS[category] else nil
		if not tips then return false end

		local tip = tostring(tool.ToolTip or "")
		local wType = tostring(tool:GetAttribute("WeaponType") or tool:GetAttribute("ItemType") or "")
		for _, t in ipairs(tips) do
			if tip == t or wType == t then return true end
		end

		local name = string.lower(tool.Name)
		if category == "Melee" then
			if string.find(name, "godhuman", 1, true) or string.find(name, "superhuman", 1, true) or string.find(name, "karate", 1, true) or string.find(name, "claw", 1, true) or string.find(name, "talon", 1, true) or string.find(name, "step", 1, true) or string.find(name, "sanguine", 1, true) or string.find(name, "combat", 1, true) or string.find(name, "breath", 1, true) or string.find(name, "kung fu", 1, true) then
				return true
			end
		elseif category == "Sword" then
			if string.find(name, "blade", 1, true) or string.find(name, "katana", 1, true) or string.find(name, "saber", 1, true) or string.find(name, "scythe", 1, true) or string.find(name, "anchor", 1, true) or string.find(name, "trident", 1, true) or string.find(name, "dagger", 1, true) or string.find(name, "cutlass", 1, true) or string.find(name, "sword", 1, true) or tool:FindFirstChild("Sword") then
				return true
			end
		elseif category == "Fruit" then
			if string.find(name, "fruit", 1, true) or string.find(name, "-", 1, true) or tool:FindFirstChild("Fruit") then
				return true
			end
		elseif category == "Gun" then
			if string.find(name, "rifle", 1, true) or string.find(name, "cannon", 1, true) or string.find(name, "bow", 1, true) or string.find(name, "gun", 1, true) or string.find(name, "guitar", 1, true) or string.find(name, "kabucha", 1, true) or string.find(name, "slingshot", 1, true) or string.find(name, "bazooka", 1, true) or tool:FindFirstChild("Gun") or tool:FindFirstChild("RemoteFunctionShoot") then
				return true
			end
		end

		return false
	end

	local function equipWeaponCategory(category: string?, token: number): Tool?
		local lp = LocalPlayer or Players.LocalPlayer
		local char = lp and lp.Character
		if not category or category == "None" then
			return if char then char:FindFirstChildOfClass("Tool") else nil
		end
		local backpack = lp and lp:FindFirstChildClass("Backpack")
		if not char then return nil end

		local held = char:FindFirstChildOfClass("Tool")
		if held and toolMatches(held, category) then return held end

		local target: Tool? = nil
		if backpack then
			for _, tool in ipairs(backpack:GetChildren()) do
				if tool:IsA("Tool") and toolMatches(tool, category) then
					target = tool
					break
				end
			end
		end

		if not target then return nil end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum then return nil end

		pcall(function() hum:EquipTool(target :: Tool) end)
		local deadline = os.clock() + 0.6
		while os.clock() < deadline do
			if not isRunning(token) then return nil end
			if target.Parent == char then return target end
			task.wait()
		end
		return if target.Parent == char then target else nil
	end

	local smartCooldownCache: { [string]: GuiObject } = {}
	local smartReadyCache: { [string]: GuiObject } = {}

	local function smartCooldownWidth(cd: GuiObject?): (number, string)
		if not (cd and cd.Parent) then return 0, "none" end
		local x = cd.Size.X
		if math.abs(x.Scale) > 0.002 then return math.abs(x.Scale), "scale" end
		if math.abs(x.Offset) > 1 then return math.abs(x.Offset), "offset" end
		return 0, "none"
	end

	local function smartCooldownActive(cd: GuiObject?): boolean
		local w = smartCooldownWidth(cd)
		return w > 0
	end

	local function findSmartCooldown(toolName: string?, skill: string?, fresh: boolean?): (GuiObject?, string?)
		local key = tostring(toolName or "") .. "\0" .. tostring(skill or "")
		local cached = smartCooldownCache[key]
		if not fresh and cached and cached.Parent then return cached, nil end

		local lp = LocalPlayer or Players.LocalPlayer
		local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
		local main = pg and pg:FindFirstChild("Main")
		local skills = main and main:FindFirstChild("Skills")
		local frame: Instance? = skills and skills:FindFirstChild(toolName or "")
		if not frame and skills then
			local norm = string.lower(tostring(toolName or "")):gsub("[^%w]", "")
			for _, child in ipairs(skills:GetChildren()) do
				local n = string.lower(child.Name):gsub("[^%w]", "")
				if n == norm or n == norm .. norm or norm == n .. n then
					frame = child
					break
				end
			end
		end

		local sk = frame and frame:FindFirstChild(tostring(skill or ""))
		local cd = sk and sk:FindFirstChild("Cooldown")
		if not (cd and cd:IsA("GuiObject")) then
			return nil, "cooldown panel was not found for " .. tostring(toolName) .. " " .. tostring(skill)
		end
		smartCooldownCache[key] = cd
		return cd, nil
	end

	local function waitForSmartCooldownReady(toolName: string?, skill: string?, token: number, timeout: number?): (GuiObject?, string)
		local key = tostring(toolName or "") .. "\0" .. tostring(skill or "")
		local deadline = os.clock() + math.max(0.3, tonumber(timeout) or 1.5)
		local candidate: GuiObject? = nil
		local seenAt = 0
		local reason = "cooldown panel was not found"

		while isRunning(token) and os.clock() < deadline do
			local cd, err = findSmartCooldown(toolName, skill, true)
			if cd then
				local p1 = cd.Parent
				local p2 = p1 and p1.Parent
				if p1 and p2 and (not p1:IsA("GuiObject") or p1.Visible) and (not p2:IsA("GuiObject") or p2.Visible) then
					if smartReadyCache[key] == cd then return cd, "" end
					if candidate ~= cd then
						candidate, seenAt = cd, os.clock()
					elseif os.clock() - seenAt >= 0.03 then
						smartReadyCache[key] = cd
						return cd, ""
					end
				else
					candidate, seenAt, reason = nil, 0, "skill HUD is still opening"
				end
			else
				candidate, seenAt, reason = nil, 0, err or reason
			end
			task.wait(0.015)
		end
		return nil, reason
	end

	local function waitForSmartCooldown(cd: GuiObject?, token: number, timeout: number?, toolName: string?, skill: string?): (boolean, string, boolean)
		local ackDeadline = os.clock() + math.max(0.25, tonumber(timeout) or 1.5)
		local nextLookup = 0
		local started, peak, mode, progressDeadline = false, 0, "none", nil :: number?

		while isRunning(token) do
			if os.clock() >= nextLookup then
				local fresh = findSmartCooldown(toolName, skill, true)
				if fresh and fresh ~= cd then
					if started then peak, mode = 0, "none" end
					cd = fresh
				end
				nextLookup = os.clock() + 0.05
			end

			local w, m = smartCooldownWidth(cd)
			if w > 0 then
				if not started then
					started, peak, mode, progressDeadline = true, w, m, os.clock() + 6
				elseif m ~= mode then
					peak, mode = w, m
				else
					if w > peak then peak = w end
					local threshold = if m == "offset" then 1 else 0.003
					if threshold < peak - w then
						return true, "", true
					end
				end
			elseif started and peak > 0 then
				return true, "", true
			end

			if not started and os.clock() >= ackDeadline then
				if not (cd and cd.Parent) then
					return false, "cooldown HUD was replaced", false
				end
				return false, "cast was not acknowledged by cooldown HUD", false
			end

			if started and progressDeadline and os.clock() >= progressDeadline then
				return false, "cooldown HUD did not begin progressing", true
			end

			task.wait(0.015)
		end
		return false, "playback was stopped", started
	end

	local function releaseActiveKey()
		if activeKey and VirtualInputManager then
			local k = activeKey
			pcall(function() (VirtualInputManager :: any):SendKeyEvent(false, k, false, game) end)
		end
		activeKey = nil
	end

	local function castSmartStep(block: MacroBlock, token: number): (boolean, string)
		if not isRunning(token) then return false, "playback stopped" end
		local keyCode = (Enum.KeyCode :: any)[block.Skill or "Z"]
		if not keyCode or not VirtualInputManager then
			return false, "ability input unavailable [" .. tostring(block.Skill) .. "]"
		end

		local duration = 0.045
		if block.Mode == "Hold" then
			duration = math.clamp(tonumber(block.Hold) or 0, 0, 10)
			if duration == 0 then duration = 0.045 end
		end

		local ok = pcall(function() (VirtualInputManager :: any):SendKeyEvent(true, keyCode, false, game) end)
		if not ok then return false, "key event failed" end

		activeKey = keyCode
		local alive = waitFor(duration, token)
		releaseActiveKey()
		return alive, if alive then "" else "playback was stopped"
	end

	local function runPostSkillJumps(count: number?, token: number): boolean
		local jumpCount = tonumber(count) or 0
		if jumpCount <= 0 then return true end
		for _ = 1, jumpCount do
			if not isRunning(token) then return false end
			local lp = LocalPlayer or Players.LocalPlayer
			local char = lp and lp.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end) end
			if not waitFor(0.12, token) then return false end
		end
		return true
	end

	function Mod.stopMacro()
		Mod.Running = false
		Mod.RunToken = (Mod.RunToken or 0) + 1
		releaseActiveKey()

		if macroThread and macroThread ~= coroutine.running() then
			pcall(task.cancel, macroThread)
		end
		macroThread = nil
		setStatus("Idle")

		if macroBtn then
			macroBtn.Text = "MACRO\nOFF"
			macroBtn.TextColor3 = Color3.fromRGB(220, 220, 220)
		end
	end

	local function runBlock(idx: number, block: MacroBlock, token: number): boolean
		setStatus("Block " .. tostring(idx) .. " (" .. tostring(block.Weapon) .. " " .. tostring(block.Skill) .. ")")
		local tool = equipWeaponCategory(block.Weapon, token)
		if not isRunning(token) then return false end

		local toolName = if tool then tool.Name else ""
		local cd: GuiObject? = nil
		if toolName ~= "" then
			cd = waitForSmartCooldownReady(toolName, block.Skill, token, 1.5)
			if not isRunning(token) then return false end
			if cd and smartCooldownActive(cd) then return true end
		end

		local ok = castSmartStep(block, token)
		if not ok then return isRunning(token) end

		if cd then
			local done, _, started = waitForSmartCooldown(cd, token, 1.5, toolName, block.Skill)
			if not done and not started and isRunning(token) then
				if not waitFor(0.035, token) then return false end
				if not castSmartStep(block, token) then return isRunning(token) end
				waitForSmartCooldown(cd, token, 1.5, toolName, block.Skill)
			end
		else
			task.wait()
		end

		return runPostSkillJumps(block.Jumps, token)
	end

	local function runMacroSequence(token: number)
		local slot = getActiveSlot()
		repeat
			local anyEnabled = false
			for idx, block in ipairs(slot.Blocks) do
				if not isRunning(token) then break end
				if block.Enabled then
					anyEnabled = true
					local ok = pcall(runBlock, idx, block, token)
					if not ok then
						setStatus("Block " .. tostring(idx) .. " error")
					end
				end
			end

			if not anyEnabled then
				setStatus("No blocks enabled")
				break
			end

			if Mod.Loop and isRunning(token) then
				task.wait(0.05)
			end
		until not Mod.Loop or not isRunning(token)

		if Mod.RunToken == token then
			macroThread = nil
			Mod.stopMacro()
		end
	end

	function Mod.startMacro()
		if Mod.Running then
			Mod.stopMacro()
			return
		end

		Mod.RunToken = (Mod.RunToken or 0) + 1
		Mod.Running = true
		local token = Mod.RunToken
		setStatus("Running...")

		if macroBtn then
			macroBtn.Text = "MACRO\nON"
			macroBtn.TextColor3 = Color3.fromRGB(255, 75, 145)
		end

		macroThread = task.spawn(runMacroSequence, token)
	end

	function Mod.toggle(state: boolean?)
		Mod.Enabled = (state == true)
		if not Mod.Enabled and Mod.Running then
			Mod.stopMacro()
		end
	end

	function Mod.executeCombo()
		if Mod.Running then
			Mod.stopMacro()
		else
			Mod.startMacro()
		end
	end

	function Mod.setSlot(blockIndex: number, weapon: string?, skill: string?, enabled: boolean?, mode: string?, hold: number?, jumps: number?)
		local slot = getActiveSlot()
		local b = slot.Blocks[blockIndex]
		if not b then return end

		if weapon ~= nil then b.Weapon = weapon end
		if skill ~= nil then b.Skill = skill end
		if enabled ~= nil then b.Enabled = enabled end
		if mode ~= nil then b.Mode = mode end
		if hold ~= nil then b.Hold = tonumber(hold) or 0 end
		if jumps ~= nil then b.Jumps = tonumber(jumps) or 0 end
	end

	function Mod.setStatusCallback(cb: (string) -> ())
		if type(cb) == "function" then
			table.insert(statusCallbacks, cb)
		end
	end

	function Mod.ensureMobileButton(show: boolean)
		if show then
			if not macroGui then
				local parent: Instance? = nil
				pcall(function()
					local gethuiFn = (typeof(gethui) == "function" and gethui) or (typeof(getgenv) == "function" and (getgenv() :: any).gethui)
					parent = (gethuiFn and gethuiFn()) or CoreGui or (LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui"))
				end)
				local gui = Instance.new("ScreenGui")
				gui.Name = "DarlingMacroWidget"
				gui.ResetOnSpawn = false
				gui.DisplayOrder = 99999
				gui.IgnoreGuiInset = true
				pcall(function()
					local synObj = (typeof(syn) == "table" and syn) or (typeof(getgenv) == "function" and (getgenv() :: any).syn)
					if synObj and synObj.protect_gui then synObj.protect_gui(gui) end
				end)
				if parent then gui.Parent = parent end
				macroGui = gui

				local frame = Instance.new("Frame")
				frame.Size = UDim2.new(0, 60, 0, 60)
				frame.Position = UDim2.new(0.85, 0, 0.45, 0)
				frame.BackgroundColor3 = Color3.fromRGB(15, 12, 22)
				frame.BackgroundTransparency = 0.3
				frame.Active = true
				frame.Parent = gui

				local corner = Instance.new("UICorner")
				corner.CornerRadius = UDim.new(0, 16)
				corner.Parent = frame

				local stroke = Instance.new("UIStroke")
				stroke.Color = Color3.fromRGB(168, 85, 247)
				stroke.Thickness = 1.2
				stroke.Transparency = 0.4
				stroke.Parent = frame

				local btn = Instance.new("TextButton")
				btn.Size = UDim2.new(1, -6, 1, -6)
				btn.Position = UDim2.new(0, 3, 0, 3)
				btn.BackgroundTransparency = 1
				btn.Text = "MACRO\nOFF"
				btn.Font = Enum.Font.GothamBold
				btn.TextSize = 10
				btn.TextColor3 = Color3.fromRGB(220, 220, 220)
				btn.Parent = frame
				macroBtn = btn

				local dragging = false
				local dragStart: Vector3? = nil
				local startPos: UDim2? = nil
				local hasMoved = false

				btn.InputBegan:Connect(function(input: InputObject)
					if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
						dragging = true
						hasMoved = false
						dragStart = input.Position
						startPos = frame.Position

						input.Changed:Connect(function()
							if input.UserInputState == Enum.UserInputState.End then
								if dragging and not hasMoved then
									if Mod.Running then
										Mod.stopMacro()
									else
										Mod.executeCombo()
									end
								end
								dragging = false
							end
						end)
					end
				end)

				UserInputService.InputChanged:Connect(function(input: InputObject)
					if dragging and dragStart and startPos and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
						local delta = input.Position - dragStart
						if delta.Magnitude > 6 then hasMoved = true end
						frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
					end
				end)
			end
			if macroGui then macroGui.Enabled = true end
		elseif macroGui then
			macroGui.Enabled = false
		end
	end

	UserInputService.InputBegan:Connect(function(inp: InputObject, gpe: boolean)
		if gpe or inp.UserInputType ~= Enum.UserInputType.Keyboard then return end
		if UserInputService:GetFocusedTextBox() then return end
		if inp.KeyCode == Mod.TriggerKey and Mod.Enabled then
			if Mod.Running then
				Mod.stopMacro()
			else
				Mod.startMacro()
			end
		end
	end)

	return Mod
end)

local MacroTab = defineModule("modules/macro/macro_tab.lua", function()
	local Mod = {}

	function Mod.Build(MacroPage: any, pageEnv: any)
		local CreateCard = pageEnv.CreateCard
		local AddToggle = pageEnv.AddToggle
		local AddChoice = pageEnv.AddChoice
		local AddButton = pageEnv.AddButton
		local Notify = pageEnv.Notify
		local RequireModule = pageEnv.RequireModule

		local macroMod = (type(RequireModule) == "function" and RequireModule("modules/macro/macro_engine.lua")) or MacroEngine

		local ctrlCard = CreateCard(MacroPage, "Macro Controller")

		AddToggle(ctrlCard, "Macro Enabled", "Enables keyboard trigger and loop execution", false, function(state: boolean)
			if macroMod and type(macroMod.toggle) == "function" then macroMod.toggle(state) end
			if type(Notify) == "function" then Notify("Macro", "Macro: " .. (if state then "Enabled" else "Disabled")) end
		end)

		local slotChoices = { "Slot 1", "Slot 2", "Slot 3", "Slot 4", "Slot 5" }
		AddChoice(ctrlCard, "Macro Slot", slotChoices, 1, function(choice: any)
			local num = tonumber(string.match(tostring(choice), "%d+")) or 1
			if macroMod then macroMod.ActiveSlot = num end
			if type(Notify) == "function" then Notify("Macro", "Active slot changed to " .. tostring(choice)) end
		end)

		AddToggle(ctrlCard, "Loop Sequence", "Repeat sequence continuously until stopped", false, function(state: boolean)
			if macroMod then
				macroMod.Loop = state
				macroMod.LoopMode = state
			end
			if type(Notify) == "function" then Notify("Macro", "Loop: " .. (if state then "Enabled" else "Disabled")) end
		end)

		AddToggle(ctrlCard, "Macro Floating Widget", "Displays on-screen one-touch button to trigger combo", false, function(state: boolean)
			if macroMod and type(macroMod.ensureMobileButton) == "function" then
				macroMod.ensureMobileButton(state)
			end
			if type(Notify) == "function" then Notify("Macro", "Widget: " .. (if state then "Visible" else "Hidden")) end
		end)

		local keyChoices = { "F", "Q", "E", "R", "T", "C", "V", "B", "None" }
		AddChoice(ctrlCard, "Trigger Key (PC)", keyChoices, 1, function(key: any)
			if macroMod then
				if key == "None" then
					macroMod.TriggerKey = Enum.KeyCode.Unknown
				elseif (Enum.KeyCode :: any)[key] then
					macroMod.TriggerKey = (Enum.KeyCode :: any)[key]
				end
			end
		end)

		AddButton(ctrlCard, "Start Combo Sequence", function()
			if macroMod then
				macroMod.Enabled = true
				if type(macroMod.startMacro) == "function" then macroMod.startMacro() end
			end
		end)

		AddButton(ctrlCard, "Stop Combo Sequence", function()
			if macroMod and type(macroMod.stopMacro) == "function" then
				macroMod.stopMacro()
			end
		end)

		local seqCard = CreateCard(MacroPage, "Combo Sequence (6 Blocks)")
		local weaponOpts = { "Melee", "Sword", "Fruit", "Gun" }
		local skillKeyOpts = { "Z", "X", "C", "V", "F" }
		local modeOpts = { "Tap", "Hold" }

		for b = 1, 6 do
			local defEnabled = (b <= 3)
			local defWeaponIdx = (if b <= 2 then 1 else 2)
			local defSkillIdx = ({ 1, 2, 3, 1, 4, 2 })[b]

			AddToggle(seqCard, "Block " .. tostring(b) .. " Enabled", "Enable step " .. tostring(b) .. " in combo", defEnabled, function(state: boolean)
				if macroMod and type(macroMod.setSlot) == "function" then macroMod.setSlot(b, nil, nil, state) end
			end)

			AddChoice(seqCard, "B" .. tostring(b) .. " Weapon", weaponOpts, defWeaponIdx, function(val: any)
				if macroMod and type(macroMod.setSlot) == "function" then macroMod.setSlot(b, val, nil, nil) end
			end)

			AddChoice(seqCard, "B" .. tostring(b) .. " Skill Key", skillKeyOpts, defSkillIdx, function(val: any)
				if macroMod and type(macroMod.setSlot) == "function" then macroMod.setSlot(b, nil, val, nil) end
			end)

			AddChoice(seqCard, "B" .. tostring(b) .. " Mode", modeOpts, 1, function(val: any)
				if macroMod and type(macroMod.setSlot) == "function" then macroMod.setSlot(b, nil, nil, nil, val) end
			end)
		end

		return ctrlCard
	end

	return Mod
end)

-- ============================================================================
-- ICON ASSETS MODULE
-- ============================================================================
local IconAssets = defineModule("modules/icons/icon_assets.lua", function()
	export type IconPreset = {
		Id: string,
		Name: string,
		FileName: string,
		Image: string,
		AssetId: string,
		AccentColor: Color3,
	}

	local PRESETS: { IconPreset } = {
		{
			Id = "darling_logo_v14_anime",
			Name = "Darling Logo v14 (Anime)",
			FileName = "darling_logo_v14_anime.png",
			Image = "rbxassetid://0",
			AssetId = "rbxassetid://0",
			AccentColor = Color3.fromRGB(168, 85, 247),
		},
	}

	local Mod = {
		Enabled = true,
		ActivePresetId = "darling_logo_v14_anime",
		Presets = PRESETS,
		ById = {} :: { [string]: IconPreset },
		ByName = {} :: { [string]: IconPreset },
		Listeners = {} :: { (IconPreset?) -> () },
	}

	for _, preset in ipairs(PRESETS) do
		Mod.ById[preset.Id] = preset
		Mod.ById[preset.FileName] = preset
		Mod.ByName[preset.Name] = preset
	end

	local function notifyListeners(preset: IconPreset?)
		for _, fn in ipairs(Mod.Listeners) do
			pcall(fn, preset)
		end
	end

	function Mod.GetNames(): { string }
		local list: { string } = {}
		for _, preset in ipairs(PRESETS) do
			table.insert(list, preset.Name)
		end
		return list
	end

	function Mod.GetPreset(identifier: string?): IconPreset?
		if not identifier then return nil end
		return Mod.ById[identifier] or Mod.ByName[identifier]
	end

	function Mod.GetActivePreset(): IconPreset?
		if not Mod.Enabled then return nil end
		return Mod.ById[Mod.ActivePresetId] or PRESETS[1]
	end

	function Mod.GetImage(identifier: string?): string
		local preset = if identifier then Mod.GetPreset(identifier) else Mod.GetActivePreset()
		return if preset then preset.Image else ""
	end

	function Mod.SetAssetId(identifier: string, assetId: string)
		local preset = Mod.GetPreset(identifier)
		if not preset then return end
		local formatted = if string.match(assetId, "^rbxassetid://") then assetId else ("rbxassetid://" .. tostring(assetId))
		preset.AssetId = formatted
		preset.Image = formatted
		if Mod.ActivePresetId == preset.Id then
			notifyListeners(Mod.GetActivePreset())
		end
	end

	function Mod.ApplyToTarget(target: Instance?, identifier: string?): boolean
		if not target then return false end
		local preset = if identifier then Mod.GetPreset(identifier) else Mod.GetActivePreset()
		if not preset or not Mod.Enabled then
			if target:IsA("ImageLabel") or target:IsA("ImageButton") then
				target.Image = ""
			end
			return false
		end

		if target:IsA("ImageLabel") or target:IsA("ImageButton") then
			target.Image = preset.Image
			target.ImageTransparency = 0
			return true
		elseif target:IsA("GuiObject") then
			local iconImg = target:FindFirstChild("MONODYIconImage")
			if not iconImg then
				local img = Instance.new("ImageLabel")
				img.Name = "MONODYIconImage"
				img.Size = UDim2.fromScale(1, 1)
				img.Position = UDim2.fromScale(0, 0)
				img.BackgroundTransparency = 1
				img.BorderSizePixel = 0
				img.ScaleType = Enum.ScaleType.Crop
				img.ZIndex = 1
				img.Parent = target
				iconImg = img
			end
			if iconImg and iconImg:IsA("ImageLabel") then
				iconImg.Image = preset.Image
				iconImg.Visible = true
				return true
			end
		end
		return false
	end

	function Mod.Select(identifier: string): IconPreset?
		local preset = Mod.GetPreset(identifier)
		if not preset then return nil end
		Mod.ActivePresetId = preset.Id
		Mod.Enabled = true
		env.MONODY_IconPreset = preset.Id
		(_G :: any).MONODY_IconPreset = preset.Id
		notifyListeners(preset)
		return preset
	end

	function Mod.SetEnabled(state: boolean)
		Mod.Enabled = (state == true)
		env.MONODY_IconEnabled = Mod.Enabled
		(_G :: any).MONODY_IconEnabled = Mod.Enabled
		notifyListeners(Mod.GetActivePreset())
	end

	function Mod.OnChanged(callback: (IconPreset?) -> ())
		if type(callback) == "function" then
			table.insert(Mod.Listeners, callback)
		end
	end

	return Mod
end)

-- ============================================================================
-- BACKGROUND PRESETS MODULE
-- ============================================================================
local BackgroundPresets = defineModule("modules/backgrounds/background_presets.lua", function()
	export type BackgroundPreset = {
		Id: string,
		Name: string,
		FileName: string,
		Image: string,
		AssetId: string,
		AccentColor: Color3,
		OverlayColor: Color3,
		OverlayTransparency: number,
	}

	local PRESETS: { BackgroundPreset } = {
		{
			Id = "frieren",
			Name = "Frieren (Monochrome)",
			FileName = "frieren.jpg",
			Image = "rbxassetid://0",
			AssetId = "rbxassetid://0",
			AccentColor = Color3.fromRGB(220, 220, 228),
			OverlayColor = Color3.fromRGB(10, 10, 12),
			OverlayTransparency = 0.45,
		},
		{
			Id = "deepseek_chan",
			Name = "DeepSeek Chan (Neon Blue)",
			FileName = "deepseek_chan.jpg",
			Image = "rbxassetid://0",
			AssetId = "rbxassetid://0",
			AccentColor = Color3.fromRGB(56, 189, 248),
			OverlayColor = Color3.fromRGB(8, 14, 32),
			OverlayTransparency = 0.42,
		},
		{
			Id = "cyan_neko",
			Name = "Cyan Neko",
			FileName = "cyan_neko.jpg",
			Image = "rbxassetid://0",
			AssetId = "rbxassetid://0",
			AccentColor = Color3.fromRGB(45, 212, 191),
			OverlayColor = Color3.fromRGB(6, 12, 14),
			OverlayTransparency = 0.35,
		},
		{
			Id = "skirk_neko",
			Name = "Skirk Neko",
			FileName = "skirk_neko.jpg",
			Image = "rbxassetid://0",
			AssetId = "rbxassetid://0",
			AccentColor = Color3.fromRGB(192, 132, 252),
			OverlayColor = Color3.fromRGB(20, 10, 28),
			OverlayTransparency = 0.42,
		},
		{
			Id = "zankou_nte",
			Name = "Zankou NTE",
			FileName = "zankou_nte.jpg",
			Image = "rbxassetid://0",
			AssetId = "rbxassetid://0",
			AccentColor = Color3.fromRGB(244, 63, 94),
			OverlayColor = Color3.fromRGB(24, 6, 16),
			OverlayTransparency = 0.40,
		},
	}

	local Mod = {
		Enabled = true,
		ActivePresetId = "frieren",
		Presets = PRESETS,
		Icon = IconAssets.GetActivePreset(),
		ById = {} :: { [string]: BackgroundPreset },
		ByName = {} :: { [string]: BackgroundPreset },
		Listeners = {} :: { (BackgroundPreset?) -> () },
	}

	for _, preset in ipairs(PRESETS) do
		Mod.ById[preset.Id] = preset
		Mod.ById[preset.FileName] = preset
		Mod.ByName[preset.Name] = preset
	end

	local function notifyListeners(preset: BackgroundPreset?)
		for _, fn in ipairs(Mod.Listeners) do
			pcall(fn, preset)
		end
	end

	function Mod.GetNames(): { string }
		local list: { string } = {}
		for _, preset in ipairs(PRESETS) do
			table.insert(list, preset.Name)
		end
		return list
	end

	function Mod.GetPreset(identifier: string?): BackgroundPreset?
		if not identifier then return nil end
		return Mod.ById[identifier] or Mod.ByName[identifier]
	end

	function Mod.GetActivePreset(): BackgroundPreset?
		if not Mod.Enabled then return nil end
		return Mod.ById[Mod.ActivePresetId] or PRESETS[1]
	end

	function Mod.SetAssetId(identifier: string, assetId: string)
		local preset = Mod.GetPreset(identifier)
		if not preset then return end
		local formatted = if string.match(assetId, "^rbxassetid://") then assetId else ("rbxassetid://" .. tostring(assetId))
		preset.AssetId = formatted
		preset.Image = formatted
		if Mod.ActivePresetId == preset.Id then
			notifyListeners(Mod.GetActivePreset())
		end
	end

	function Mod.ApplyToTarget(target: Instance?, identifier: string?): boolean
		if not target then return false end
		local preset = if identifier then Mod.GetPreset(identifier) else Mod.GetActivePreset()
		if not preset or not Mod.Enabled then
			if target:IsA("ImageLabel") or target:IsA("ImageButton") then
				target.Image = ""
			end
			return false
		end

		if target:IsA("ImageLabel") or target:IsA("ImageButton") then
			target.Image = preset.Image
			target.ImageTransparency = 0
			return true
		elseif target:IsA("GuiObject") then
			local bgImg = target:FindFirstChild("MONODYBackgroundImage")
			if not bgImg then
				local img = Instance.new("ImageLabel")
				img.Name = "MONODYBackgroundImage"
				img.Size = UDim2.fromScale(1, 1)
				img.Position = UDim2.fromScale(0, 0)
				img.BackgroundTransparency = 1
				img.BorderSizePixel = 0
				img.ScaleType = Enum.ScaleType.Crop
				img.ZIndex = 0
				img.Parent = target
				bgImg = img
			end
			if bgImg and bgImg:IsA("ImageLabel") then
				bgImg.Image = preset.Image
				bgImg.Visible = true
				return true
			end
		end
		return false
	end

	function Mod.Select(identifier: string): BackgroundPreset?
		local preset = Mod.GetPreset(identifier)
		if not preset then return nil end
		Mod.ActivePresetId = preset.Id
		Mod.Enabled = true
		env.MONODY_BackgroundPreset = preset.Id
		(_G :: any).MONODY_BackgroundPreset = preset.Id
		notifyListeners(preset)
		return preset
	end

	function Mod.SetEnabled(state: boolean)
		Mod.Enabled = (state == true)
		env.MONODY_BackgroundEnabled = Mod.Enabled
		(_G :: any).MONODY_BackgroundEnabled = Mod.Enabled
		notifyListeners(Mod.GetActivePreset())
	end

	function Mod.OnChanged(callback: (BackgroundPreset?) -> ())
		if type(callback) == "function" then
			table.insert(Mod.Listeners, callback)
		end
	end

	return Mod
end)

-- ============================================================================
-- STARTER UI MODULE (MONODY UI)
-- ============================================================================
local MonodyUI = defineModule("modules/ui/monody_ui.lua", function()
	local Players = game:GetService("Players")
	local CoreGui = game:GetService("CoreGui")
	local UserInputService = game:GetService("UserInputService")
	local TweenService = game:GetService("TweenService")

	local LocalPlayer = Players.LocalPlayer
	local ACCENT = Color3.fromRGB(168, 85, 247)
	local BG_DARK = Color3.fromRGB(14, 11, 22)
	local CARD_BG = Color3.fromRGB(24, 19, 38)
	local TEXT_MAIN = Color3.fromRGB(244, 240, 255)
	local TEXT_DIM = Color3.fromRGB(165, 155, 190)

	local Mod = {
		ScreenGui = nil :: ScreenGui?,
		MainFrame = nil :: Frame?,
		IconBadge = nil :: ImageLabel?,
		BackgroundLayer = nil :: ImageLabel?,
		TintOverlay = nil :: Frame?,
		StatusLabel = nil :: TextLabel?,
		Visible = true,
	}

	local function getGuiParent(): Instance?
		if typeof(gethui) == "function" then
			local ok, h = pcall(gethui)
			if ok and h and typeof(h) == "Instance" then
				return h
			end
		end
		if CoreGui then
			local ok = pcall(function()
				local f = Instance.new("Folder")
				f.Parent = CoreGui
				f:Destroy()
			end)
			if ok then
				return CoreGui
			end
		end
		local lp = LocalPlayer or Players.LocalPlayer
		return lp and (lp:FindFirstChildOfClass("PlayerGui") or lp:WaitForChild("PlayerGui", 3))
	end

	local function setStatus(msg: string)
		if Mod.StatusLabel then
			Mod.StatusLabel.Text = msg
		end
	end

	local function makeDraggable(frame: GuiObject, handle: GuiObject)
		local dragging = false
		local dragStart: Vector3? = nil
		local startPos: UDim2? = nil

		handle.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = input.Position
				startPos = frame.Position
			end
		end)

		UserInputService.InputChanged:Connect(function(input: InputObject)
			if dragging and dragStart and startPos and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local delta = input.Position - dragStart
				frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			end
		end)

		UserInputService.InputEnded:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)
	end

	local function createCard(parent: ScrollingFrame, titleText: string): Frame
		local card = Instance.new("Frame")
		card.Name = titleText:gsub("%W+", "_") .. "_Card"
		card.Size = UDim2.new(1, -8, 0, 44)
		card.AutomaticSize = Enum.AutomaticSize.Y
		card.BackgroundColor3 = CARD_BG
		card.BackgroundTransparency = 0.25
		card.BorderSizePixel = 0
		card.Parent = parent

		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(70, 52, 105)
		stroke.Thickness = 1
		stroke.Transparency = 0.4
		stroke.Parent = card

		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 8)
		pad.PaddingBottom = UDim.new(0, 8)
		pad.PaddingLeft = UDim.new(0, 10)
		pad.PaddingRight = UDim.new(0, 10)
		pad.Parent = card

		local layout = Instance.new("UIListLayout")
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Padding = UDim.new(0, 6)
		layout.Parent = card

		local header = Instance.new("TextLabel")
		header.Size = UDim2.new(1, 0, 0, 18)
		header.BackgroundTransparency = 1
		header.Font = Enum.Font.GothamBold
		header.TextSize = 12
		header.TextXAlignment = Enum.TextXAlignment.Left
		header.TextColor3 = ACCENT
		header.Text = string.upper(titleText)
		header.LayoutOrder = 0
		header.Parent = card

		return card
	end

	local nextOrder = 1
	local function addToggle(card: Frame, labelText: string, defaultState: boolean, onChanged: (boolean) -> ())
		local state = defaultState
		nextOrder += 1

		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 28)
		row.BackgroundColor3 = Color3.fromRGB(16, 13, 26)
		row.BackgroundTransparency = 0.45
		row.BorderSizePixel = 0
		row.LayoutOrder = nextOrder
		row.Parent = card
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -56, 1, 0)
		lbl.Position = UDim2.fromOffset(8, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Gotham
		lbl.TextSize = 11
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextColor3 = TEXT_MAIN
		lbl.Text = labelText
		lbl.Parent = row

		local pill = Instance.new("TextButton")
		pill.Size = UDim2.fromOffset(40, 20)
		pill.Position = UDim2.new(1, -46, 0.5, -10)
		pill.BackgroundColor3 = if state then ACCENT else Color3.fromRGB(45, 38, 62)
		pill.Text = if state then "ON" else "OFF"
		pill.Font = Enum.Font.GothamBold
		pill.TextSize = 9
		pill.TextColor3 = TEXT_MAIN
		pill.AutoButtonColor = false
		pill.Parent = row
		Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

		local function refresh()
			pill.BackgroundColor3 = if state then ACCENT else Color3.fromRGB(45, 38, 62)
			pill.Text = if state then "ON" else "OFF"
		end

		pill.MouseButton1Click:Connect(function()
			state = not state
			refresh()
			pcall(onChanged, state)
		end)
	end

	local function addButton(card: Frame, labelText: string, onClick: () -> ())
		nextOrder += 1
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, 0, 0, 28)
		btn.BackgroundColor3 = Color3.fromRGB(68, 36, 112)
		btn.BackgroundTransparency = 0.25
		btn.Text = labelText
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 11
		btn.TextColor3 = TEXT_MAIN
		btn.AutoButtonColor = true
		btn.LayoutOrder = nextOrder
		btn.Parent = card
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

		btn.MouseButton1Click:Connect(function()
			pcall(onClick)
		end)
	end

	local function addCycle(card: Frame, labelText: string, options: { string }, startIdx: number, onSelect: (string) -> ())
		local idx = math.clamp(startIdx, 1, math.max(1, #options))
		nextOrder += 1

		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 28)
		row.BackgroundColor3 = Color3.fromRGB(16, 13, 26)
		row.BackgroundTransparency = 0.45
		row.BorderSizePixel = 0
		row.LayoutOrder = nextOrder
		row.Parent = card
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(0.45, -8, 1, 0)
		lbl.Position = UDim2.fromOffset(8, 0)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Gotham
		lbl.TextSize = 11
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextColor3 = TEXT_MAIN
		lbl.Text = labelText
		lbl.Parent = row

		local cycleBtn = Instance.new("TextButton")
		cycleBtn.Size = UDim2.new(0.53, -4, 0, 20)
		cycleBtn.Position = UDim2.new(0.46, 0, 0.5, -10)
		cycleBtn.BackgroundColor3 = Color3.fromRGB(42, 34, 64)
		cycleBtn.Font = Enum.Font.GothamBold
		cycleBtn.TextSize = 10
		cycleBtn.TextColor3 = TEXT_MAIN
		cycleBtn.Text = options[idx] or "None"
		cycleBtn.Parent = row
		Instance.new("UICorner", cycleBtn).CornerRadius = UDim.new(0, 6)

		cycleBtn.MouseButton1Click:Connect(function()
			if #options == 0 then return end
			idx = (idx % #options) + 1
			local chosen = options[idx]
			cycleBtn.Text = chosen
			pcall(onSelect, chosen)
		end)
	end

	local function addAssetBox(card: Frame, labelText: string, placeholder: string, onApply: (string) -> ())
		nextOrder += 1
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 30)
		row.BackgroundColor3 = Color3.fromRGB(16, 13, 26)
		row.BackgroundTransparency = 0.45
		row.BorderSizePixel = 0
		row.LayoutOrder = nextOrder
		row.Parent = card
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

		local box = Instance.new("TextBox")
		box.Size = UDim2.new(0.68, -10, 0, 22)
		box.Position = UDim2.new(0, 6, 0.5, -11)
		box.BackgroundColor3 = Color3.fromRGB(28, 22, 44)
		box.Text = ""
		box.PlaceholderText = labelText .. " (" .. placeholder .. ")"
		box.Font = Enum.Font.Gotham
		box.TextSize = 10
		box.TextColor3 = TEXT_MAIN
		box.PlaceholderColor3 = TEXT_DIM
		box.ClearTextOnFocus = false
		box.Parent = row
		Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)

		local applyBtn = Instance.new("TextButton")
		applyBtn.Size = UDim2.new(0.29, -4, 0, 22)
		applyBtn.Position = UDim2.new(0.70, 0, 0.5, -11)
		applyBtn.BackgroundColor3 = ACCENT
		applyBtn.Text = "APPLY"
		applyBtn.Font = Enum.Font.GothamBold
		applyBtn.TextSize = 10
		applyBtn.TextColor3 = TEXT_MAIN
		applyBtn.Parent = row
		Instance.new("UICorner", applyBtn).CornerRadius = UDim.new(0, 6)

		applyBtn.MouseButton1Click:Connect(function()
			if box.Text ~= "" then
				pcall(onApply, box.Text)
			end
		end)
	end

	function Mod.SetVisible(state: boolean)
		Mod.Visible = (state == true)
		if Mod.MainFrame then
			Mod.MainFrame.Visible = Mod.Visible
		end
	end

	function Mod.Init(): ScreenGui?
		if Mod.ScreenGui and Mod.ScreenGui.Parent then
			return Mod.ScreenGui
		end

		local gui = Instance.new("ScreenGui")
		gui.Name = "MONODY_UI"
		gui.ResetOnSpawn = false
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.DisplayOrder = 2147483000
		if typeof(syn) == "table" and typeof((syn :: any).protect_gui) == "function" then
			pcall((syn :: any).protect_gui, gui)
		end

		local parent = getGuiParent()
		if parent then
			pcall(function() gui.Parent = parent end)
		end
		Mod.ScreenGui = gui

		local main = Instance.new("Frame")
		main.Name = "MainWindow"
		main.Size = UDim2.fromOffset(480, 320)
		main.Position = UDim2.new(0.5, -240, 0.5, -160)
		main.BackgroundColor3 = BG_DARK
		main.BackgroundTransparency = 0.08
		main.BorderSizePixel = 0
		main.ClipsDescendants = true
		main.Parent = gui
		Mod.MainFrame = main

		Instance.new("UICorner", main).CornerRadius = UDim.new(0, 14)
		local mainStroke = Instance.new("UIStroke")
		mainStroke.Color = ACCENT
		mainStroke.Thickness = 1.2
		mainStroke.Transparency = 0.35
		mainStroke.Parent = main

		-- Background preset image layer + overlay tint
		local bgImg = Instance.new("ImageLabel")
		bgImg.Name = "BackgroundLayer"
		bgImg.Size = UDim2.fromScale(1, 1)
		bgImg.Position = UDim2.fromScale(0, 0)
		bgImg.BackgroundTransparency = 1
		bgImg.BorderSizePixel = 0
		bgImg.ScaleType = Enum.ScaleType.Crop
		bgImg.ZIndex = 1
		bgImg.Parent = main
		Mod.BackgroundLayer = bgImg

		local tint = Instance.new("Frame")
		tint.Name = "TintOverlay"
		tint.Size = UDim2.fromScale(1, 1)
		tint.Position = UDim2.fromScale(0, 0)
		tint.BackgroundColor3 = Color3.fromRGB(12, 9, 20)
		tint.BackgroundTransparency = 0.45
		tint.BorderSizePixel = 0
		tint.ZIndex = 2
		tint.Parent = main
		Mod.TintOverlay = tint

		local contentRoot = Instance.new("Frame")
		contentRoot.Name = "ContentRoot"
		contentRoot.Size = UDim2.fromScale(1, 1)
		contentRoot.BackgroundTransparency = 1
		contentRoot.ZIndex = 3
		contentRoot.Parent = main

		-- Top bar with darling_logo_v14_anime icon badge
		local topBar = Instance.new("Frame")
		topBar.Name = "TopBar"
		topBar.Size = UDim2.new(1, 0, 0, 42)
		topBar.BackgroundColor3 = Color3.fromRGB(20, 15, 34)
		topBar.BackgroundTransparency = 0.25
		topBar.BorderSizePixel = 0
		topBar.Parent = contentRoot
		makeDraggable(main, topBar)

		local iconFrame = Instance.new("Frame")
		iconFrame.Name = "IconBadgeFrame"
		iconFrame.Size = UDim2.fromOffset(28, 28)
		iconFrame.Position = UDim2.fromOffset(10, 7)
		iconFrame.BackgroundColor3 = Color3.fromRGB(36, 24, 58)
		iconFrame.BorderSizePixel = 0
		iconFrame.Parent = topBar
		Instance.new("UICorner", iconFrame).CornerRadius = UDim.new(0, 8)
		local iconStroke = Instance.new("UIStroke")
		iconStroke.Color = ACCENT
		iconStroke.Thickness = 1
		iconStroke.Parent = iconFrame

		local iconLabel = Instance.new("ImageLabel")
		iconLabel.Name = "DarlingLogoIcon"
		iconLabel.Size = UDim2.fromScale(1, 1)
		iconLabel.BackgroundTransparency = 1
		iconLabel.ScaleType = Enum.ScaleType.Crop
		iconLabel.Parent = iconFrame
		Instance.new("UICorner", iconLabel).CornerRadius = UDim.new(0, 8)
		Mod.IconBadge = iconLabel

		local titleLbl = Instance.new("TextLabel")
		titleLbl.Size = UDim2.new(0.55, -46, 1, 0)
		titleLbl.Position = UDim2.fromOffset(44, 0)
		titleLbl.BackgroundTransparency = 1
		titleLbl.Font = Enum.Font.GothamBold
		titleLbl.TextSize = 13
		titleLbl.TextXAlignment = Enum.TextXAlignment.Left
		titleLbl.TextColor3 = TEXT_MAIN
		titleLbl.Text = "MONODY  ·  v3.7"
		titleLbl.Parent = topBar

		local statusLbl = Instance.new("TextLabel")
		statusLbl.Size = UDim2.new(0.32, 0, 1, 0)
		statusLbl.Position = UDim2.new(0.60, 0, 0, 0)
		statusLbl.BackgroundTransparency = 1
		statusLbl.Font = Enum.Font.Gotham
		statusLbl.TextSize = 10
		statusLbl.TextXAlignment = Enum.TextXAlignment.Right
		statusLbl.TextColor3 = TEXT_DIM
		statusLbl.Text = "Ready"
		statusLbl.Parent = topBar
		Mod.StatusLabel = statusLbl

		local closeBtn = Instance.new("TextButton")
		closeBtn.Size = UDim2.fromOffset(26, 26)
		closeBtn.Position = UDim2.new(1, -34, 0.5, -13)
		closeBtn.BackgroundColor3 = Color3.fromRGB(48, 28, 66)
		closeBtn.Text = "×"
		closeBtn.Font = Enum.Font.GothamBold
		closeBtn.TextSize = 14
		closeBtn.TextColor3 = TEXT_MAIN
		closeBtn.Parent = topBar
		Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 7)

		-- Reopen pill when hidden
		local reopenBtn = Instance.new("TextButton")
		reopenBtn.Name = "ReopenPill"
		reopenBtn.Size = UDim2.fromOffset(92, 32)
		reopenBtn.Position = UDim2.new(0, 16, 0.5, -16)
		reopenBtn.BackgroundColor3 = BG_DARK
		reopenBtn.Text = "MONODY UI"
		reopenBtn.Font = Enum.Font.GothamBold
		reopenBtn.TextSize = 11
		reopenBtn.TextColor3 = TEXT_MAIN
		reopenBtn.Visible = false
		reopenBtn.Parent = gui
		Instance.new("UICorner", reopenBtn).CornerRadius = UDim.new(0, 9)
		local reopenStroke = Instance.new("UIStroke")
		reopenStroke.Color = ACCENT
		reopenStroke.Thickness = 1.2
		reopenStroke.Parent = reopenBtn
		makeDraggable(reopenBtn, reopenBtn)

		closeBtn.MouseButton1Click:Connect(function()
			Mod.SetVisible(false)
			reopenBtn.Visible = true
		end)
		reopenBtn.MouseButton1Click:Connect(function()
			Mod.SetVisible(true)
			reopenBtn.Visible = false
		end)

		-- Sidebar & Pages
		local sidebar = Instance.new("Frame")
		sidebar.Name = "Sidebar"
		sidebar.Size = UDim2.new(0, 118, 1, -42)
		sidebar.Position = UDim2.fromOffset(0, 42)
		sidebar.BackgroundColor3 = Color3.fromRGB(16, 12, 28)
		sidebar.BackgroundTransparency = 0.3
		sidebar.BorderSizePixel = 0
		sidebar.Parent = contentRoot

		local sideLayout = Instance.new("UIListLayout")
		sideLayout.Padding = UDim.new(0, 6)
		sideLayout.Parent = sidebar
		local sidePad = Instance.new("UIPadding")
		sidePad.PaddingTop = UDim.new(0, 8)
		sidePad.PaddingLeft = UDim.new(0, 8)
		sidePad.PaddingRight = UDim.new(0, 8)
		sidePad.Parent = sidebar

		local pageHost = Instance.new("Frame")
		pageHost.Name = "PageHost"
		pageHost.Size = UDim2.new(1, -118, 1, -42)
		pageHost.Position = UDim2.fromOffset(118, 42)
		pageHost.BackgroundTransparency = 1
		pageHost.Parent = contentRoot

		local pages: { [string]: ScrollingFrame } = {}
		local tabButtons: { [string]: TextButton } = {}

		local function makePage(name: string): ScrollingFrame
			local sf = Instance.new("ScrollingFrame")
			sf.Name = name .. "_Page"
			sf.Size = UDim2.fromScale(1, 1)
			sf.BackgroundTransparency = 1
			sf.BorderSizePixel = 0
			sf.ScrollBarThickness = 3
			sf.ScrollBarImageColor3 = ACCENT
			sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
			sf.CanvasSize = UDim2.fromOffset(0, 0)
			sf.Visible = false
			sf.Parent = pageHost

			local l = Instance.new("UIListLayout")
			l.SortOrder = Enum.SortOrder.LayoutOrder
			l.Padding = UDim.new(0, 8)
			l.Parent = sf

			local p = Instance.new("UIPadding")
			p.PaddingTop = UDim.new(0, 8)
			p.PaddingBottom = UDim.new(0, 12)
			p.PaddingLeft = UDim.new(0, 8)
			p.PaddingRight = UDim.new(0, 6)
			p.Parent = sf

			pages[name] = sf
			return sf
		end

		local function selectTab(name: string)
			for pName, page in pairs(pages) do
				page.Visible = (pName == name)
			end
			for tName, btn in pairs(tabButtons) do
				local active = (tName == name)
				TweenService:Create(btn, TweenInfo.new(0.15), {
					BackgroundColor3 = if active then ACCENT else Color3.fromRGB(28, 22, 44),
					TextColor3 = if active then TEXT_MAIN else TEXT_DIM,
				}):Play()
			end
		end

		local tabNames = { "Combat", "Visuals", "Mobility", "Macro & Misc" }
		for _, tName in ipairs(tabNames) do
			makePage(tName)
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(1, 0, 0, 30)
			btn.BackgroundColor3 = Color3.fromRGB(28, 22, 44)
			btn.BackgroundTransparency = 0.2
			btn.Text = tName
			btn.Font = Enum.Font.GothamBold
			btn.TextSize = 11
			btn.TextColor3 = TEXT_DIM
			btn.Parent = sidebar
			Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
			tabButtons[tName] = btn
			btn.MouseButton1Click:Connect(function()
				selectTab(tName)
			end)
		end

		-- Apply initial Icon & Background Preset and subscribe to updates
		local function applyIconState()
			IconAssets.Select("darling_logo_v14_anime")
			IconAssets.ApplyToTarget(Mod.IconBadge, "darling_logo_v14_anime")
		end

		local function applyBgState(preset: any)
			local active = preset or BackgroundPresets.GetActivePreset()
			if active and BackgroundPresets.Enabled then
				BackgroundPresets.ApplyToTarget(Mod.BackgroundLayer, active.Id)
				if Mod.TintOverlay then
					Mod.TintOverlay.BackgroundColor3 = active.OverlayColor or Color3.fromRGB(12, 9, 20)
					Mod.TintOverlay.BackgroundTransparency = active.OverlayTransparency or 0.45
				end
				if active.AccentColor then
					mainStroke.Color = active.AccentColor
				end
			else
				if Mod.BackgroundLayer then
					Mod.BackgroundLayer.Image = ""
				end
				if Mod.TintOverlay then
					Mod.TintOverlay.BackgroundTransparency = 0.2
				end
			end
		end

		applyIconState()
		applyBgState(nil)
		IconAssets.OnChanged(function()
			IconAssets.ApplyToTarget(Mod.IconBadge, "darling_logo_v14_anime")
		end)
		BackgroundPresets.OnChanged(function(preset)
			applyBgState(preset)
		end)

		-- ====================================================================
		-- POPULATE COMBAT TAB
		-- ====================================================================
		local combatCard = createCard(pages["Combat"], "Aimbot & Targeting")
		addToggle(combatCard, "Player Aimbot", false, function(s)
			if s then PlayerAimbot.enable() else PlayerAimbot.disable() end
			setStatus("Player Aim: " .. (if s then "ON" else "OFF"))
		end)
		addToggle(combatCard, "NPC Aimbot", false, function(s)
			if s then NPCAimbot.enable() else NPCAimbot.disable() end
			setStatus("NPC Aim: " .. (if s then "ON" else "OFF"))
		end)
		addCycle(combatCard, "Aim Mode", { "360", "FOV", "180" }, 1, function(mode)
			PlayerAimbot.setAimMode(mode)
			FOV.setAimMode(mode)
		end)
		addCycle(combatCard, "Target Priority", { "Nearest", "Low HP", "Looking At Me" }, 1, function(prio)
			PlayerAimbot.setPriority(prio)
		end)
		addToggle(combatCard, "Lock Target", false, function(s)
			AimbotCore.setLockPlayer(s)
		end)

		local visualsCombatCard = createCard(pages["Combat"], "FOV, Tracers & Attack")
		addToggle(visualsCombatCard, "Show FOV Circle", false, function(s)
			FOV.toggle(s)
		end)
		addCycle(visualsCombatCard, "FOV Radius", { "100", "150", "220", "300" }, 2, function(val)
			FOV.setRadius(tonumber(val) or 150)
		end)
		addToggle(visualsCombatCard, "Show Tracers", false, function(s)
			Tracers.setVisible(s)
		end)
		addToggle(visualsCombatCard, "Fast Attack", false, function(s)
			FastAttack.toggle(s)
		end)

		-- ====================================================================
		-- POPULATE VISUALS TAB (ESP + BACKGROUND + ICON ASSET)
		-- ====================================================================
		local espCard = createCard(pages["Visuals"], "PvP ESP")
		addToggle(espCard, "Enable PvP ESP", false, function(s)
			ESP.toggle(s)
		end)
		addCycle(espCard, "ESP Style", { "2D Boxes", "Overhead Billboard" }, 1, function(style)
			ESP.Style = style
		end)
		addToggle(espCard, "ESP Chams", false, function(s)
			ESP.Chams = s
		end)

		local themeCard = createCard(pages["Visuals"], "Background & Icon Assets")
		addToggle(themeCard, "Background Image", true, function(s)
			BackgroundPresets.SetEnabled(s)
			applyBgState(nil)
		end)
		addCycle(themeCard, "Background Preset", BackgroundPresets.GetNames(), 1, function(presetName)
			local preset = BackgroundPresets.GetPreset(presetName)
			if preset then
				BackgroundPresets.Select(preset.Id)
				setStatus("BG: " .. preset.Id)
			end
		end)
		addAssetBox(themeCard, "Icon Asset ID (darling_logo_v14_anime)", "rbxassetid://...", function(rawId)
			IconAssets.SetAssetId("darling_logo_v14_anime", rawId)
			IconAssets.ApplyToTarget(Mod.IconBadge, "darling_logo_v14_anime")
			setStatus("Icon Updated")
		end)

		-- ====================================================================
		-- POPULATE MOBILITY & PVP TAB
		-- ====================================================================
		local moveCard = createCard(pages["Mobility"], "Movement Engine")
		addToggle(moveCard, "Custom WalkSpeed (150)", false, function(s)
			MovementEngine.SetWalkSpeed(s, 150)
		end)
		addToggle(moveCard, "Fly (70 Speed)", false, function(s)
			MovementEngine.SetFly(s, 70)
		end)
		addToggle(moveCard, "Noclip", false, function(s)
			MovementEngine.SetNoclip(s)
		end)
		addToggle(moveCard, "Infinite Jump", false, function(s)
			MovementEngine.SetInfiniteJump(s)
		end)
		addToggle(moveCard, "Walk on Water", false, function(s)
			MovementEngine.SetWalkOnWater(s)
		end)
		addToggle(moveCard, "Anti-Lava", false, function(s)
			MovementEngine.SetAntiLava(s)
		end)
		addButton(moveCard, "Reset All Movement", function()
			MovementEngine.ResetAll()
			setStatus("Movement Reset")
		end)

		local pvpCard = createCard(pages["Mobility"], "PvP & Abilities")
		addToggle(pvpCard, "Auto Buso", false, function(s)
			AutoCombat.SetAutoBuso(s)
		end)
		addToggle(pvpCard, "Auto V3", false, function(s)
			AutoCombat.SetAutoV3(s)
		end)
		addToggle(pvpCard, "Auto V4", false, function(s)
			AutoCombat.SetAutoV4(s)
		end)
		addToggle(pvpCard, "Camlock", false, function(s)
			Camlock.SetEnabled(s)
		end)
		addToggle(pvpCard, "Sanguine Boost (Z)", false, function(s)
			SanguineBoost.SetEnabled(s)
		end)
		addToggle(pvpCard, "Infinite Soru", false, function(s)
			SoruController.setInfinite(s)
		end)

		-- ====================================================================
		-- POPULATE MACRO & MISC TAB
		-- ====================================================================
		local macroCard = createCard(pages["Macro & Misc"], "Combo Macro")
		addToggle(macroCard, "Enable Macro Trigger", false, function(s)
			MacroEngine.toggle(s)
		end)
		addToggle(macroCard, "Loop Macro", false, function(s)
			MacroEngine.Loop = s
			MacroEngine.LoopMode = s
		end)
		addButton(macroCard, "Start / Stop Macro", function()
			MacroEngine.Enabled = true
			MacroEngine.executeCombo()
		end)

		local miscCard = createCard(pages["Macro & Misc"], "Client Tweaks")
		addToggle(miscCard, "Low-GFX / Fast FFlags", false, function(s)
			ClientTweaks.SetFFlags1(s)
		end)
		addToggle(miscCard, "Disable Idle/Move Anims", false, function(s)
			ClientTweaks.SetNoAnimations(s)
		end)

		selectTab("Combat")
		return gui
	end

	return Mod
end)

-- ============================================================================
-- INITIALIZE MONODY UI & EXPOSE NAMESPACE
-- ============================================================================
local MonodyNamespace = {
	Version = "3.7",
	Modules = registry,
	CombatModules = combatRegistry,
	AimbotCore = AimbotCore,
	Blacklist = Blacklist,
	FOV = FOV,
	NPCAimbot = NPCAimbot,
	PlayerAimbot = PlayerAimbot,
	Tracers = Tracers,
	ESP = ESP,
	MovementEngine = MovementEngine,
	FloatingWidget = FloatingWidget,
	AutoCombat = AutoCombat,
	Camlock = Camlock,
	DragonGunM1 = DragonGunM1,
	ExtraWidgets = ExtraWidgets,
	FastAttack = FastAttack,
	SanguineBoost = SanguineBoost,
	SoruController = SoruController,
	ClientTweaks = ClientTweaks,
	MacroEngine = MacroEngine,
	MacroTab = MacroTab,
	IconAssets = IconAssets,
	BackgroundPresets = BackgroundPresets,
	UI = MonodyUI,
}

env.MONODY = MonodyNamespace
env.Monody = MonodyNamespace
(_G :: any).MONODY = MonodyNamespace
(_G :: any).Monody = MonodyNamespace

task.defer(function()
	pcall(function()
		MonodyUI.Init()
	end)
end)

return MonodyNamespace

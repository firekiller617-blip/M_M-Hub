-- M_M HUB | Standalone UI + Combat Aimbot Integration (Godhuman Z & Buddy Sword X Fixed)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Stats = game:GetService("Stats")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer

-- ============================================================================
-- M_M HUB NAMESPACE & SETTINGS
-- ============================================================================
local env = (getgenv and getgenv()) or _G
local MMHub = rawget(_G, "MMHub") or (env and rawget(env, "MMHub")) or {}

MMHub.Name = "M_M HUB"
MMHub.Settings = MMHub.Settings or {
	Aim = {
		EnabledPlayer = false,
		EnabledNPC = false,
		TeamCheck = false,
		Mode = "360", -- "360", "FOV", "180"
		Priority = "Nearest", -- "Nearest", "Low HP", "Looking At Me"
		Hitbox = "Head", -- "Head", "HumanoidRootPart"
		MaxRange = 1000,
		Prediction = true,
		PredictionAmount = 0.12,
	},
	FOV = {
		Visible = false,
		Radius = 150,
		Mode = "Mouse", -- "Mouse", "Center"
		Color = Color3.fromRGB(130, 170, 255),
		Thickness = 2,
		Rainbow = true,
	},
	Tracers = {
		Visible = false,
		Color = Color3.fromRGB(130, 170, 255),
		Thickness = 2,
		Origin = "Player", -- "Player", "Mouse", "Bottom", "Center"
		Type = "Both", -- "Both", "3D Beam", "2D Line"
		Rainbow = true,
	},
	Blacklist = {
		Melee = { Z = false, X = false, C = false },
		Sword = { Z = false, X = false },
		Fruit = { Z = false, X = false, C = false, V = false, F = false, TAP = false },
		Gun   = { Z = false, X = false },
	},
}

_G.MMHub = MMHub
_G.DarlingX = MMHub
_G.DarlingHub = MMHub
if getgenv then
	pcall(function()
		getgenv().MMHub = MMHub
		getgenv().DarlingX = MMHub
		getgenv().DarlingHub = MMHub
	end)
end

-- ============================================================================
-- SAFE GUI PARENTING
-- ============================================================================
local function parentGuiSafely(gui)
	if not gui then return false end
	if gethui then
		local ok, h = pcall(gethui)
		if ok and h and typeof(h) == "Instance" then
			local okP = pcall(function() gui.Parent = h end)
			if okP and gui.Parent == h then return true end
		end
	end
	local lp = Players.LocalPlayer or LocalPlayer
	if lp then
		local pg = lp:FindFirstChildOfClass("PlayerGui") or lp:WaitForChild("PlayerGui", 5)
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

pcall(function()
	local existing = (gethui and gethui()) or (LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")) or CoreGui
	if existing then
		local old = existing:FindFirstChild("MMHub_UI")
		if old then old:Destroy() end
	end
end)

-- ============================================================================
-- COMBAT CORE (FIXED & UNIFIED)
-- ============================================================================
local Core = {
	PlayerAimEnabled = false,
	NPCAimEnabled = false,
	TeamCheck = false,

	AimMode = "360",
	TargetPriority = "Nearest",
	TargetPart = "Head",
	TargetHitbox = "Head",
	MaxRange = 1000,
	PredictionEnabled = true,
	PredictionAmount = 0.12,

	FOV = {
		Visible = false,
		Radius = 150,
		Mode = "Mouse",
		Color = Color3.fromRGB(255, 255, 255),
		Thickness = 2,
	},

	Tracers = {
		Visible = false,
		Color = Color3.fromRGB(255, 255, 255),
		Thickness = 2,
	},

	CurrentTargetPart = nil,
	CurrentTargetRawPosition = nil,
	CurrentTargetPosition = nil,
	CurrentTargetCharacter = nil,
	CurrentTargetIsPlayer = false,
	SelectedPlayer = nil,
	LockPlayer = false,
	LockedTargetPlayer = nil,

	CurrentTool = nil,
	CurrentToolCategory = "Melee",
	CurrentSkillKey = nil,
	LastSkillTime = 0,

	BlacklistedKeys = {
		Melee = { Z = false, X = false, C = false },
		Sword = { Z = false, X = false },
		Fruit = { Z = false, X = false, C = false, V = false, F = false, TAP = false },
		Gun   = { Z = false, X = false },
	},

	IsHooked = false,
	RenderConnection = nil,
	CharConnections = {},
	LastVelocity = nil,
	LastDirection = nil,
}

local SKILL_KEYS = { "Z", "X", "C", "V", "F", "TAP" }

local function normalizeSkillKey(val)
	if type(val) ~= "string" then return nil end
	local upper = string.upper(string.match(val, "^%s*(.-)%s*$") or val)
	if table.find(SKILL_KEYS, upper) then
		return upper
	end
	return nil
end

local function extractSkillKeyFromArgs(args)
	for _, arg in ipairs(args) do
		local k = normalizeSkillKey(arg)
		if k then return k end
		if type(arg) == "table" then
			for _, v in pairs(arg) do
				local inner = normalizeSkillKey(v)
				if inner then return inner end
			end
		end
	end
	return nil
end

function Core.getAimSettings()
	return (MMHub.Settings and MMHub.Settings.Aim) or Core
end

function Core.getFOVSettings()
	return (MMHub.Settings and MMHub.Settings.FOV) or Core.FOV
end

function Core.getBlacklistSettings()
	return MMHub.Settings and MMHub.Settings.Blacklist
end

function Core.setFOVRadius(radius)
	local r = math.clamp(tonumber(radius) or 150, 10, 1200)
	Core.FOV.Radius = r
	local f = Core.getFOVSettings()
	if f and f ~= Core.FOV then f.Radius = r end
end

function Core.setFOVMode(mode)
	if mode == "Center" or mode == "Mouse" then
		Core.FOV.Mode = mode
		local f = Core.getFOVSettings()
		if f and f ~= Core.FOV then f.Mode = mode end
	end
end

function Core.setFOVVisible(state)
	local vis = (state == true)
	Core.FOV.Visible = vis
	local f = Core.getFOVSettings()
	if f and f ~= Core.FOV then f.Visible = vis end
end

function Core.setTracersVisible(state)
	Core.Tracers.Visible = (state == true)
end

function Core.isBuddySword()
	local tool = Core.CurrentTool
	if not tool then return false end
	local lower = string.lower(tostring(tool.Name or ""))
	return string.find(lower, "buddy") ~= nil
end

function Core.isGodhuman()
	local tool = Core.CurrentTool
	if not tool then return false end
	local lower = string.lower(tostring(tool.Name or ""))
	return string.find(lower, "godhuman") ~= nil or string.find(lower, "god human") ~= nil
end

function Core.getToolCategory(tool)
	if not tool or not tool:IsA("Tool") then return "Melee" end
	local name = string.lower(tostring(tool.Name or ""))

	if string.find(name, "buddy") then
		return "Sword"
	end
	if string.find(name, "godhuman") or string.find(name, "god human") then
		return "Melee"
	end

	local tipCat = nil
	pcall(function()
		local tip = string.lower(tool.ToolTip or "")
		if string.find(tip, "melee") then tipCat = "Melee"
		elseif string.find(tip, "sword") then tipCat = "Sword"
		elseif string.find(tip, "fruit") then tipCat = "Fruit"
		elseif string.find(tip, "gun") then tipCat = "Gun" end
	end)
	if tipCat then return tipCat end

	for _, g in ipairs({ "guitar", "rifle", "cannon", "gun", "slingshot", "kabucha", "bow" }) do
		if string.find(name, g) then return "Gun" end
	end
	for _, m in ipairs({ "claw", "godhuman", "superhuman", "talon", "step", "karate", "breath", "kung fu", "combat", "fist", "sanguine" }) do
		if string.find(name, m) then return "Melee" end
	end
	if tool.ToolTip == "Blox Fruit" or string.find(name, "fruit") or string.find(name, "-") then
		return "Fruit"
	end
	return "Sword"
end

function Core.isKeyBlacklisted(category, key)
	local normKey = normalizeSkillKey(key) or key
	if not normKey then return false end
	category = category or Core.CurrentToolCategory or "Melee"
	if Core.BlacklistedKeys[category] and Core.BlacklistedKeys[category][normKey] == true then
		return true
	end
	if (normKey == "V" or normKey == "F" or normKey == "TAP") and Core.BlacklistedKeys.Fruit and Core.BlacklistedKeys.Fruit[normKey] == true then
		return true
	end
	local b = Core.getBlacklistSettings()
	return (b and b[category] and b[category][normKey] == true) or false
end

function Core.isPlayerBlacklisted(player)
	if not player then return false end
	local list = _G.DarlingBlacklistedPlayers or (env and env.DarlingBlacklistedPlayers)
	return (list and (list[player.UserId] == true or list[player.Name] == true)) or false
end

local function isAlive(char)
	if not char then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

local function getEntityPart(char)
	if not char then return nil end
	local aimCfg = Core.getAimSettings()
	local pref = aimCfg.Hitbox or aimCfg.TargetPart or Core.TargetHitbox or Core.TargetPart or "Head"
	return char:FindFirstChild(pref)
		or char:FindFirstChild("HumanoidRootPart")
		or char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("Torso")
		or char:FindFirstChild("Head")
		or char:FindFirstChildWhichIsA("BasePart")
end

local function getHRP(char)
	if not char then return nil end
	return char:FindFirstChild("HumanoidRootPart")
		or char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("Torso")
		or char:FindFirstChild("Head")
end

local function isSilentAimAlly(player)
	if not player then return false end
	local lp = Players.LocalPlayer or LocalPlayer
	local main = lp and lp:FindFirstChild("PlayerGui") and lp.PlayerGui:FindFirstChild("Main")
	local frame = main and main:FindFirstChild("Allies")
		and main.Allies:FindFirstChild("Container")
		and main.Allies.Container:FindFirstChild("Allies")
		and main.Allies.Container.Allies:FindFirstChild("ScrollingFrame")
		and main.Allies.Container.Allies.ScrollingFrame:FindFirstChild("Frame")
	return (frame and frame:FindFirstChild(player.Name) ~= nil) or false
end

local function isEnemy(targetPlayer)
	local lp = Players.LocalPlayer or LocalPlayer
	if not targetPlayer or targetPlayer == lp then return false end
	if Core.isPlayerBlacklisted(targetPlayer) or isSilentAimAlly(targetPlayer) then return false end
	local myTeam = lp and lp.Team
	local targetTeam = targetPlayer.Team
	if Core.TeamCheck and myTeam and targetTeam and myTeam == targetTeam then return false end
	if myTeam and targetTeam and myTeam.Name == "Marines" and targetTeam.Name == "Marines" then return false end
	return true
end

function Core.getFOVCenter()
	local cam = Workspace.CurrentCamera
	local fovCfg = Core.getFOVSettings()
	if fovCfg and fovCfg.Mode == "Mouse" and not UserInputService.TouchEnabled then
		local p = UserInputService:GetMouseLocation()
		if p.X > 0 and p.Y > 0 then return p end
	end
	if cam then
		return Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
	end
	return Vector2.new(0, 0)
end

function Core.getFOVRadius()
	local fovCfg = Core.getFOVSettings()
	return (fovCfg and fovCfg.Radius) or Core.FOV.Radius or 150
end

function Core.predictPosition(targetPart)
	if not targetPart then return nil end
	local char = targetPart.Parent
	if not isAlive(char) then return targetPart.Position end

	-- Buddy Sword and swords use direct target positioning without velocity lead
	local isSword = (Core.CurrentToolCategory == "Sword") or Core.isBuddySword()
		or (Core.CurrentTool and (string.find(Core.CurrentTool.Name, "Sword") or string.find(Core.CurrentTool.Name, "Buddy")))
	if isSword then return targetPart.Position end

	local aimCfg = Core.getAimSettings()
	if aimCfg.Prediction == false or Core.PredictionEnabled == false then
		return targetPart.Position
	end

	local hrp = char:FindFirstChild("HumanoidRootPart") or targetPart
	local vel = hrp.AssemblyLinearVelocity or hrp.Velocity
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
		local s = Stats.Network:FindFirstChild("ServerStatsItem")
		if s and s:FindFirstChild("Data Ping") then
			ping = s["Data Ping"]:GetValue() / 1000
		end
	end)
	ping = math.clamp(ping, 0, 0.25)

	local factor = (aimCfg.PredictionAmount or Core.PredictionAmount or 0.12) + ping
	if speed > 100 then factor = math.min(factor, 0.14) end
	return targetPart.Position + (vel * factor)
end

local function resolvePlayerTarget(lpHRP)
	if not lpHRP then return nil, nil, nil end
	local cam = Workspace.CurrentCamera
	local lp = Players.LocalPlayer or LocalPlayer
	local aimCfg = Core.getAimSettings()
	local maxRange = aimCfg.MaxRange or Core.MaxRange or 1000
	local aimMode = aimCfg.Mode or Core.AimMode or "360"
	local fovCenter = Core.getFOVCenter()
	local fovRadius = Core.getFOVRadius()
	local priority = aimCfg.Priority or Core.TargetPriority or "Nearest"
	local myPos = lpHRP.Position

	local bestPart, bestChar, bestPlayer = nil, nil, nil
	local bestScore = math.huge

	for _, pl in ipairs(Players:GetPlayers()) do
		if pl ~= lp and isEnemy(pl) and pl.Character and isAlive(pl.Character) then
			local part = getEntityPart(pl.Character)
			if part then
				local worldDist = (part.Position - myPos).Magnitude
				if worldDist <= maxRange then
					local allowed, distScore = false, worldDist
					if aimMode == "FOV" and cam then
						local sPos, onScreen = cam:WorldToViewportPoint(part.Position)
						if onScreen and sPos.Z > 0 then
							local sDist = (Vector2.new(sPos.X, sPos.Y) - fovCenter).Magnitude
							if sDist <= fovRadius then
								allowed = true
								distScore = sDist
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
								score = 1 - plHRP.CFrame.LookVector:Dot((myPos - plHRP.Position).Unit)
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
		return bestPart, Core.predictPosition(bestPart), bestChar, bestPlayer
	end
	return nil, nil, nil, nil
end

local function resolveNPCTarget(lpHRP)
	if not lpHRP then return nil, nil, nil end
	local cam = Workspace.CurrentCamera
	local aimCfg = Core.getAimSettings()
	local maxRange = aimCfg.MaxRange or Core.MaxRange or 1000
	local aimMode = aimCfg.Mode or Core.AimMode or "360"
	local fovCenter = Core.getFOVCenter()
	local fovRadius = Core.getFOVRadius()
	local myPos = lpHRP.Position

	local closestPart, targetChar = nil, nil
	local shortestDist = math.huge
	local nonCombat = { "quest", "dealer", "shop", "spawn", "trainer", "boat", "blacksmith", "recruiter", "hunter", "luxury", "garrick" }

	local function checkEntity(entity)
		if not entity or not entity:IsA("Model") or Players:GetPlayerFromCharacter(entity) or not isAlive(entity) then return end
		if entity:FindFirstChildWhichIsA("Dialog") or entity:FindFirstChildWhichIsA("ClickDetector") then return end
		local lower = string.lower(entity.Name)
		for _, kw in ipairs(nonCombat) do
			if string.find(lower, kw) then return end
		end
		local part = getEntityPart(entity)
		if not part then return end
		local worldDist = (part.Position - myPos).Magnitude
		if worldDist > maxRange then return end

		if aimMode == "FOV" and cam then
			local sPos, onScreen = cam:WorldToViewportPoint(part.Position)
			if onScreen and sPos.Z > 0 then
				local sDist = (Vector2.new(sPos.X, sPos.Y) - fovCenter).Magnitude
				if sDist <= fovRadius and sDist < shortestDist then
					shortestDist = sDist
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
		elseif worldDist < shortestDist then
			shortestDist = worldDist
			closestPart = part
			targetChar = entity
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

local lastFaceTick = 0
function Core.faceTarget(targetPos, force)
	if not targetPos then return end
	local now = os.clock()
	if not force and (now - lastFaceTick) < 0.08 then return end
	lastFaceTick = now
	pcall(function()
		local lp = Players.LocalPlayer or LocalPlayer
		local char = lp and lp.Character
		local hrp = char and getHRP(char)
		if not hrp or not hrp.Parent then return end
		local diff = Vector3.new(targetPos.X, hrp.Position.Y, targetPos.Z) - hrp.Position
		if diff.Magnitude < 0.5 then return end
		local look = diff.Unit
		if look.X == look.X and look.Z == look.Z then
			hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + look, Vector3.new(0, 1, 0))
		end
	end)
end

local function ensureTargetResolved()
	if Core.CurrentTargetPart and Core.CurrentTargetPart.Parent and isAlive(Core.CurrentTargetCharacter) then
		return Core.CurrentTargetPart
	end
	local lp = Players.LocalPlayer or LocalPlayer
	local lpHRP = lp and lp.Character and getHRP(lp.Character)
	if not lpHRP then return nil end

	local part, pred, tChar = nil, nil, nil
	if Core.PlayerAimEnabled then
		part, pred, tChar = resolvePlayerTarget(lpHRP)
	end
	if not part and Core.NPCAimEnabled then
		part, pred, tChar = resolveNPCTarget(lpHRP)
	end
	if part then
		Core.CurrentTargetPart = part
		Core.CurrentTargetRawPosition = part.Position
		Core.CurrentTargetPosition = pred
		Core.CurrentTargetCharacter = tChar
		_G.currentSilentAimTarget = part
	end
	return part
end

function Core.setCurrentSkillKey(key)
	local norm = normalizeSkillKey(key) or key
	Core.CurrentSkillKey = norm
	Core.LastSkillTime = os.clock()

	-- Ensure Godhuman Z and Buddy Sword X aim immediately even if a skill fires before RenderStepped
	if (Core.PlayerAimEnabled or Core.NPCAimEnabled) and not Core.isKeyBlacklisted(Core.CurrentToolCategory, norm) then
		local tPart = ensureTargetResolved()
		if tPart then
			local aimPos = (Core.isBuddySword() and norm == "X") and tPart.Position or (Core.CurrentTargetPosition or tPart.Position)
			if (Core.isGodhuman() and norm == "Z") or (Core.isBuddySword() and norm == "X") then
				Core.faceTarget(aimPos, true)
			end
		end
	end

	task.spawn(function()
		local stamp = Core.LastSkillTime
		task.wait(2.0)
		if Core.LastSkillTime == stamp and Core.CurrentSkillKey == norm then
			Core.CurrentSkillKey = nil
		end
	end)
end

local function getAimPositionForTarget(target)
	local key = Core.CurrentSkillKey
	local isBuddyX = Core.isBuddySword() and (key == "X" or key == nil)
	local isSword = (Core.CurrentToolCategory == "Sword") or Core.isBuddySword()
		or (Core.CurrentTool and (string.find(Core.CurrentTool.Name, "Sword") or string.find(Core.CurrentTool.Name, "Buddy")))
	local tp = ((isSword or isBuddyX) and Core.CurrentTargetRawPosition)
		or (target and target.Position)
		or Core.CurrentTargetPosition
		or Core.CurrentTargetRawPosition
	return (tp and tp.X == tp.X) and tp or nil
end

local function handleNamecall(oldFn, self, ...)
	local method = getnamecallmethod()
	local args = { ... }
	if args[1] == "TAP" then return oldFn(self, ...) end

	local detectedKey = extractSkillKeyFromArgs(args)
	if detectedKey then
		Core.setCurrentSkillKey(detectedKey)
	end

	local activeKey = detectedKey or Core.CurrentSkillKey
	local blacklisted = activeKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey)
	local target = (Core.PlayerAimEnabled or Core.NPCAimEnabled) and ensureTargetResolved() or nil

	if not blacklisted and target then
		local targetPos = getAimPositionForTarget(target)
		if targetPos and (method == "FireServer" or method == "InvokeServer") then
			for i, v in ipairs(args) do
				if typeof(v) == "Vector3" then
					args[i] = targetPos
				elseif typeof(v) == "CFrame" then
					args[i] = CFrame.new(targetPos)
				end
			end
			if method == "InvokeServer" and type(args[1]) == "string" and normalizeSkillKey(args[1]) then
				args[2] = targetPos
			end
		end
	end
	return oldFn(self, unpack(args))
end

function Core.installHooks()
	if Core.IsHooked then return end
	Core.IsHooked = true

	local lp = Players.LocalPlayer or LocalPlayer
	local mouse = lp and lp:GetMouse()
	if mouse then
		local function handleMouseIndex(oldFn, self, key)
			if self ~= mouse or (checkcaller and checkcaller()) then return oldFn(self, key) end
			if key ~= "Hit" and key ~= "Target" and key ~= "UnitRay" and key ~= "Origin" and key ~= "Direction" then
				return oldFn(self, key)
			end
			local target = Core.CurrentTargetPart or _G.currentSilentAimTarget
			if (Core.PlayerAimEnabled or Core.NPCAimEnabled) and target then
				if Core.CurrentSkillKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, Core.CurrentSkillKey) then
					return oldFn(self, key)
				end
				local tp = getAimPositionForTarget(target)
				if tp then
					local cam = Workspace.CurrentCamera
					local cp = cam and cam.CFrame.Position or Vector3.zero
					if key == "Hit" then return CFrame.new(tp)
					elseif key == "Target" then return target
					elseif key == "UnitRay" and (tp - cp).Magnitude > 0.01 then return Ray.new(cp, (tp - cp).Unit)
					elseif key == "Origin" then return CFrame.new(cp, tp)
					elseif key == "Direction" and (tp - cp).Magnitude > 0.01 then return (tp - cp).Unit end
				end
			end
			return oldFn(self, key)
		end

		local okIndex = false
		if hookmetamethod and newcclosure then
			okIndex = pcall(function()
				local oldIndex
				oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
					return handleMouseIndex(oldIndex, self, key)
				end))
			end)
		end
		if not okIndex and getrawmetatable then
			local mt = getrawmetatable(game)
			if mt then
				local oldIndex = mt.__index
				pcall(setreadonly, mt, false)
				mt.__index = newcclosure and newcclosure(function(t, k) return handleMouseIndex(oldIndex, t, k) end) or function(t, k) return handleMouseIndex(oldIndex, t, k) end
				pcall(setreadonly, mt, true)
			end
		end
	end

	-- ReplicatedStorage.Mouse hook (used by skills like Godhuman Z and Buddy Sword X)
	task.spawn(function()
		local mouseModInstance = ReplicatedStorage:FindFirstChild("Mouse") or ReplicatedStorage:WaitForChild("Mouse", 4)
		if mouseModInstance then
			local ok, mouseMod = pcall(require, mouseModInstance)
			if ok and typeof(mouseMod) == "table" then
				local realStore = { Hit = rawget(mouseMod, "Hit"), Target = rawget(mouseMod, "Target") }
				local mmt = (getrawmetatable and getrawmetatable(mouseMod)) or {}
				pcall(setreadonly, mmt, false)
				rawset(mouseMod, "Hit", nil)
				rawset(mouseMod, "Target", nil)
				mmt.__index = function(self, key)
					local target = Core.CurrentTargetPart or _G.currentSilentAimTarget
					if (Core.PlayerAimEnabled or Core.NPCAimEnabled) and target then
						if Core.CurrentSkillKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, Core.CurrentSkillKey) then
							return realStore[key] or rawget(self, key)
						end
						local tp = getAimPositionForTarget(target)
						if tp then
							if key == "Hit" then return CFrame.new(tp) end
							if key == "Target" then return target end
						end
					end
					return realStore[key] or rawget(self, key)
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
			end
		end
	end)

	local okNc = false
	if hookmetamethod and newcclosure then
		okNc = pcall(function()
			local oldNc
			oldNc = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
				return handleNamecall(oldNc, self, ...)
			end))
		end)
	end
	if not okNc and getrawmetatable then
		local mt = getrawmetatable(game)
		if mt then
			local oldNc = mt.__namecall
			pcall(setreadonly, mt, false)
			mt.__namecall = newcclosure and newcclosure(function(self, ...) return handleNamecall(oldNc, self, ...) end) or function(self, ...) return handleNamecall(oldNc, self, ...) end
			pcall(setreadonly, mt, true)
		end
	end
end

local lastScan = 0
local function updateCycle()
	pcall(function()
		local lp = Players.LocalPlayer or LocalPlayer
		local char = lp and lp.Character
		local lpHRP = char and getHRP(char)
		if not lpHRP or (not Core.PlayerAimEnabled and not Core.NPCAimEnabled) then
			Core.CurrentTargetPart = nil
			Core.CurrentTargetRawPosition = nil
			Core.CurrentTargetPosition = nil
			Core.CurrentTargetCharacter = nil
			_G.currentSilentAimTarget = nil
			return
		end

		local now = os.clock()
		if (now - lastScan) < 0.08 and Core.CurrentTargetPart and Core.CurrentTargetPart.Parent and isAlive(Core.CurrentTargetCharacter) then
			Core.CurrentTargetRawPosition = Core.CurrentTargetPart.Position
			Core.CurrentTargetPosition = Core.predictPosition(Core.CurrentTargetPart)
			return
		end
		lastScan = now

		local part, pred, tChar = nil, nil, nil
		if Core.PlayerAimEnabled then
			part, pred, tChar = resolvePlayerTarget(lpHRP)
			if part then Core.CurrentTargetIsPlayer = true end
		end
		if not part and Core.NPCAimEnabled then
			part, pred, tChar = resolveNPCTarget(lpHRP)
			if part then Core.CurrentTargetIsPlayer = false end
		end

		Core.CurrentTargetPart = part
		Core.CurrentTargetRawPosition = part and part.Position or nil
		Core.CurrentTargetPosition = pred
		Core.CurrentTargetCharacter = tChar
		_G.currentSilentAimTarget = part
	end)
end

function Core.startLoop()
	if Core.RenderConnection then return end
	Core.installHooks()
	Core.RenderConnection = RunService.RenderStepped:Connect(updateCycle)
end

function Core.stopLoop()
	if Core.PlayerAimEnabled or Core.NPCAimEnabled then return end
	if Core.RenderConnection then
		Core.RenderConnection:Disconnect()
		Core.RenderConnection = nil
	end
	Core.CurrentTargetPart = nil
	Core.CurrentTargetRawPosition = nil
	Core.CurrentTargetPosition = nil
	Core.CurrentTargetCharacter = nil
	_G.currentSilentAimTarget = nil
end

local function bindChar(char)
	for _, c in ipairs(Core.CharConnections) do pcall(function() c:Disconnect() end) end
	Core.CharConnections = {}
	local function onChild(child)
		if child:IsA("Tool") then
			Core.CurrentTool = child
			Core.CurrentToolCategory = Core.getToolCategory(child)
			Core.CurrentSkillKey = nil
		end
	end
	for _, c in ipairs(char:GetChildren()) do onChild(c) end
	table.insert(Core.CharConnections, char.ChildAdded:Connect(onChild))
	table.insert(Core.CharConnections, char.ChildRemoved:Connect(function(c)
		if c == Core.CurrentTool then Core.CurrentTool = nil end
	end))
end
if LocalPlayer then
	LocalPlayer.CharacterAdded:Connect(bindChar)
	if LocalPlayer.Character then bindChar(LocalPlayer.Character) end
end
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	local map = { [Enum.KeyCode.Z] = "Z", [Enum.KeyCode.X] = "X", [Enum.KeyCode.C] = "C", [Enum.KeyCode.V] = "V", [Enum.KeyCode.F] = "F" }
	if map[input.KeyCode] then Core.setCurrentSkillKey(map[input.KeyCode]) end
end)

_G.DarlingCombatCore = Core
if getgenv then pcall(function() getgenv().DarlingCombatCore = Core end) end

-- ============================================================================
-- FOV OVERLAY & TRACERS (FIXED)
-- ============================================================================
local fovGui, fovRing, fovStroke, fovGrad, fovConn
local function setFOVVisible(state)
	local vis = (state == true)
	MMHub.Settings.FOV.Visible = vis
	Core.setFOVVisible(vis)
	if not vis then
		if fovConn then fovConn:Disconnect(); fovConn = nil end
		if fovGui then fovGui:Destroy(); fovGui = nil end
		return
	end
	if not fovGui then
		fovGui = Instance.new("ScreenGui")
		fovGui.Name = "MMHub_FOV"
		fovGui.ResetOnSpawn = false
		fovGui.IgnoreGuiInset = true
		fovGui.DisplayOrder = 999999
		parentGuiSafely(fovGui)

		fovRing = Instance.new("Frame")
		fovRing.AnchorPoint = Vector2.new(0.5, 0.5)
		fovRing.BackgroundTransparency = 1
		fovRing.Parent = fovGui

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = fovRing

		fovStroke = Instance.new("UIStroke")
		fovStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		fovStroke.Parent = fovRing

		fovGrad = Instance.new("UIGradient")
		fovGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 0.85, 1)),
			ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5, 0.85, 1)),
			ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 0.85, 1)),
		})
		fovGrad.Parent = fovStroke
	end
	if not fovConn then
		fovConn = RunService.RenderStepped:Connect(function()
			local cfg = MMHub.Settings.FOV
			local show = MMHub.Settings.FOV.Visible and tostring(MMHub.Settings.Aim.Mode):upper() == "FOV"
			if fovRing then
				fovRing.Visible = show
				local r = cfg.Radius or 150
				fovRing.Size = UDim2.fromOffset(r * 2, r * 2)
				if UserInputService.TouchEnabled or cfg.Mode == "Center" then
					fovRing.Position = UDim2.fromScale(0.5, 0.5)
				else
					local m = UserInputService:GetMouseLocation()
					fovRing.Position = UDim2.fromOffset(m.X, m.Y)
				end
			end
			if fovStroke then
				fovStroke.Thickness = cfg.Thickness or 2
				fovStroke.Color = cfg.Rainbow and Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1) or cfg.Color
			end
			if fovGrad then
				fovGrad.Rotation = (os.clock() * 90) % 360
			end
		end)
	end
end

local tracerGui, tracerFrame, tracerBeam, tracerAtt0, tracerAtt1, tracerHolder, tracerConn
local function setTracersVisible(state)
	local vis = (state == true)
	MMHub.Settings.Tracers.Visible = vis
	Core.setTracersVisible(vis)
	if not vis then
		if tracerConn then tracerConn:Disconnect(); tracerConn = nil end
		if tracerFrame then tracerFrame.Visible = false end
		if tracerBeam then tracerBeam.Enabled = false end
		return
	end
	if not tracerGui then
		tracerGui = Instance.new("ScreenGui")
		tracerGui.Name = "MMHub_Tracers"
		tracerGui.ResetOnSpawn = false
		tracerGui.IgnoreGuiInset = true
		tracerGui.DisplayOrder = 1000000
		parentGuiSafely(tracerGui)

		tracerFrame = Instance.new("Frame")
		tracerFrame.AnchorPoint = Vector2.new(0.5, 0.5)
		tracerFrame.BorderSizePixel = 0
		tracerFrame.Visible = false
		tracerFrame.Parent = tracerGui
	end
	if not tracerHolder then
		local folder = Workspace:FindFirstChild("MMHubVisuals") or Instance.new("Folder")
		folder.Name = "MMHubVisuals"
		folder.Parent = Workspace

		tracerHolder = Instance.new("Part")
		tracerHolder.Anchored = true
		tracerHolder.CanCollide = false
		tracerHolder.Transparency = 1
		tracerHolder.Size = Vector3.new(0.2, 0.2, 0.2)
		tracerHolder.Parent = folder

		tracerAtt0 = Instance.new("Attachment", tracerHolder)
		tracerAtt1 = Instance.new("Attachment", tracerHolder)
		tracerBeam = Instance.new("Beam")
		tracerBeam.Attachment0 = tracerAtt0
		tracerBeam.Attachment1 = tracerAtt1
		tracerBeam.FaceCamera = true
		tracerBeam.LightEmission = 1
		tracerBeam.Enabled = false
		tracerBeam.Parent = tracerHolder
	end
	if not tracerConn then
		tracerConn = RunService.RenderStepped:Connect(function()
			local cfg = MMHub.Settings.Tracers
			local lp = Players.LocalPlayer or LocalPlayer
			local lpHRP = lp and lp.Character and getHRP(lp.Character)
			local targetPart = Core.CurrentTargetPart
			if not cfg.Visible or not lpHRP or not targetPart or not targetPart.Parent then
				if tracerFrame then tracerFrame.Visible = false end
				if tracerBeam then tracerBeam.Enabled = false end
				return
			end

			local dynCol = cfg.Rainbow and Color3.fromHSV((os.clock() * 0.5) % 1, 0.85, 1) or cfg.Color
			local want3D = (cfg.Type == "3D Beam" or cfg.Type == "Both")
			local want2D = (cfg.Type == "2D Line" or cfg.Type == "Both")

			if want3D and tracerBeam then
				tracerAtt0.WorldPosition = lpHRP.Position
				tracerAtt1.WorldPosition = targetPart.Position
				tracerBeam.Color = ColorSequence.new(dynCol)
				tracerBeam.Width0 = math.clamp((cfg.Thickness or 2) * 0.08, 0.1, 0.6)
				tracerBeam.Width1 = tracerBeam.Width0
				tracerBeam.Enabled = true
			elseif tracerBeam then
				tracerBeam.Enabled = false
			end

			local cam = Workspace.CurrentCamera
			if want2D and cam and tracerFrame then
				local sPos, onScreen = cam:WorldToViewportPoint(targetPart.Position)
				if onScreen and sPos.Z > 0 then
					local vp = cam.ViewportSize
					local fromPos = Vector2.new(vp.X / 2, vp.Y / 2)
					if cfg.Origin == "Bottom" then
						fromPos = Vector2.new(vp.X / 2, vp.Y - 10)
					elseif cfg.Origin == "Mouse" and not UserInputService.TouchEnabled then
						fromPos = UserInputService:GetMouseLocation()
					elseif cfg.Origin == "Player" then
						local pPos, pVis = cam:WorldToViewportPoint(lpHRP.Position)
						if pVis and pPos.Z > 0 then fromPos = Vector2.new(pPos.X, pPos.Y) end
					end
					local toPos = Vector2.new(sPos.X, sPos.Y)
					local delta = toPos - fromPos
					local angle = math.atan2(delta.Y, delta.X)
					tracerFrame.Size = UDim2.fromOffset(delta.Magnitude, cfg.Thickness or 2)
					tracerFrame.Position = UDim2.fromOffset((fromPos.X + toPos.X) / 2, (fromPos.Y + toPos.Y) / 2)
					tracerFrame.Rotation = math.deg(angle)
					tracerFrame.BackgroundColor3 = dynCol
					tracerFrame.Visible = true
				else
					tracerFrame.Visible = false
				end
			elseif tracerFrame then
				tracerFrame.Visible = false
			end
		end)
	end
end

-- ============================================================================
-- M_M HUB LIQUID GLASS UI (440x300)
-- ============================================================================
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MMHub_UI"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 500
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
parentGuiSafely(screenGui)

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainWindow"
mainFrame.Size = UDim2.fromOffset(440, 300)
mainFrame.Position = UDim2.new(0.5, -220, 0.5, -150)
mainFrame.BackgroundColor3 = Color3.fromRGB(16, 19, 28)
mainFrame.BackgroundTransparency = 0.14
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 14)
mainCorner.Parent = mainFrame

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(130, 175, 255)
mainStroke.Transparency = 0.45
mainStroke.Thickness = 1.2
mainStroke.Parent = mainFrame

local glassGrad = Instance.new("UIGradient")
glassGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(28, 34, 52)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 15, 22)),
})
glassGrad.Rotation = 135
glassGrad.Parent = mainFrame

local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, 38)
header.BackgroundColor3 = Color3.fromRGB(22, 27, 40)
header.BackgroundTransparency = 0.25
header.BorderSizePixel = 0
header.Parent = mainFrame
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 14)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -90, 1, 0)
titleLabel.Position = UDim2.fromOffset(14, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "M_M HUB"
titleLabel.TextColor3 = Color3.fromRGB(240, 245, 255)
titleLabel.TextSize = 15
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = header

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.fromOffset(26, 24)
minBtn.Position = UDim2.new(1, -64, 0.5, -12)
minBtn.BackgroundColor3 = Color3.fromRGB(36, 44, 66)
minBtn.Text = "-"
minBtn.TextColor3 = Color3.fromRGB(230, 235, 250)
minBtn.TextSize = 14
minBtn.Font = Enum.Font.GothamBold
minBtn.Parent = header
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 6)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(26, 24)
closeBtn.Position = UDim2.new(1, -33, 0.5, -12)
closeBtn.BackgroundColor3 = Color3.fromRGB(170, 55, 75)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.TextSize = 12
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Parent = header
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

do
	local dragging, dragStart, startPos = false, nil, nil
	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = mainFrame.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

local minimized = false
minBtn.Activated:Connect(function()
	minimized = not minimized
	local body = mainFrame:FindFirstChild("Body")
	if body then body.Visible = not minimized end
	TweenService:Create(mainFrame, TweenInfo.new(0.16), {
		Size = minimized and UDim2.fromOffset(440, 38) or UDim2.fromOffset(440, 300)
	}):Play()
end)

closeBtn.Activated:Connect(function()
	Core.PlayerAimEnabled = false
	Core.NPCAimEnabled = false
	Core.stopLoop()
	setFOVVisible(false)
	setTracersVisible(false)
	screenGui:Destroy()
end)

local body = Instance.new("Frame")
body.Name = "Body"
body.Size = UDim2.new(1, 0, 1, -42)
body.Position = UDim2.fromOffset(0, 42)
body.BackgroundTransparency = 1
body.Parent = mainFrame

local dock = Instance.new("Frame")
dock.Size = UDim2.fromOffset(112, 250)
dock.Position = UDim2.fromOffset(8, 2)
dock.BackgroundColor3 = Color3.fromRGB(20, 24, 36)
dock.BackgroundTransparency = 0.35
dock.BorderSizePixel = 0
dock.Parent = body
Instance.new("UICorner", dock).CornerRadius = UDim.new(0, 10)

local dockLayout = Instance.new("UIListLayout")
dockLayout.Padding = UDim.new(0, 6)
dockLayout.Parent = dock

local dockPad = Instance.new("UIPadding")
dockPad.PaddingTop = UDim.new(0, 8)
dockPad.PaddingLeft = UDim.new(0, 6)
dockPad.PaddingRight = UDim.new(0, 6)
dockPad.Parent = dock

local contentHolder = Instance.new("Frame")
contentHolder.Size = UDim2.new(1, -132, 1, -6)
contentHolder.Position = UDim2.fromOffset(126, 2)
contentHolder.BackgroundTransparency = 1
contentHolder.Parent = body

local pages = {}
local tabButtons = {}

local function createPage(name)
	local sf = Instance.new("ScrollingFrame")
	sf.Name = name .. "_Page"
	sf.Size = UDim2.fromScale(1, 1)
	sf.BackgroundTransparency = 1
	sf.ScrollBarThickness = 3
	sf.CanvasSize = UDim2.fromOffset(0, 0)
	sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sf.Visible = false
	sf.Parent = contentHolder

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.Parent = sf

	local pad = Instance.new("UIPadding")
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = sf

	pages[name] = sf
	return sf
end

local function createCard(parent, titleText)
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, -4, 0, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundColor3 = Color3.fromRGB(24, 29, 44)
	card.BackgroundTransparency = 0.25
	card.BorderSizePixel = 0
	card.Parent = parent
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(115, 155, 235)
	s.Transparency = 0.65
	s.Thickness = 1
	s.Parent = card

	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 6)
	l.Parent = card

	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, 8)
	p.PaddingBottom = UDim.new(0, 8)
	p.PaddingLeft = UDim.new(0, 8)
	p.PaddingRight = UDim.new(0, 8)
	p.Parent = card

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 0, 18)
	lbl.BackgroundTransparency = 1
	lbl.Text = titleText
	lbl.TextColor3 = Color3.fromRGB(165, 195, 255)
	lbl.TextSize = 12
	lbl.Font = Enum.Font.GothamBold
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = card

	return card
end

local function addToggle(card, text, default, callback)
	local state = (default == true)
	local row = Instance.new("TextButton")
	row.Size = UDim2.new(1, 0, 0, 28)
	row.BackgroundColor3 = Color3.fromRGB(32, 39, 58)
	row.BackgroundTransparency = 0.2
	row.Text = ""
	row.AutoButtonColor = false
	row.Parent = card
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -50, 1, 0)
	lbl.Position = UDim2.fromOffset(10, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = Color3.fromRGB(235, 240, 255)
	lbl.TextSize = 12
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	local pill = Instance.new("Frame")
	pill.Size = UDim2.fromOffset(34, 18)
	pill.Position = UDim2.new(1, -42, 0.5, -9)
	pill.BackgroundColor3 = state and Color3.fromRGB(85, 145, 255) or Color3.fromRGB(55, 62, 82)
	pill.Parent = row
	Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(14, 14)
	knob.Position = state and UDim2.fromOffset(18, 2) or UDim2.fromOffset(2, 2)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.Parent = pill
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	local function refresh()
		pill.BackgroundColor3 = state and Color3.fromRGB(85, 145, 255) or Color3.fromRGB(55, 62, 82)
		knob.Position = state and UDim2.fromOffset(18, 2) or UDim2.fromOffset(2, 2)
		if callback then callback(state) end
	end

	row.Activated:Connect(function()
		state = not state
		refresh()
	end)
end

local function addChoice(card, labelText, options, default, callback)
	local idx = 1
	for i, opt in ipairs(options) do
		if opt == default then idx = i; break end
	end
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 28)
	btn.BackgroundColor3 = Color3.fromRGB(32, 39, 58)
	btn.BackgroundTransparency = 0.2
	btn.Text = string.format("%s: %s", labelText, tostring(options[idx]))
	btn.TextColor3 = Color3.fromRGB(235, 240, 255)
	btn.TextSize = 12
	btn.Font = Enum.Font.GothamMedium
	btn.Parent = card
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

	btn.Activated:Connect(function()
		idx = (idx % #options) + 1
		local val = options[idx]
		btn.Text = string.format("%s: %s", labelText, tostring(val))
		if callback then callback(val) end
	end)
end

local function addSlider(card, labelText, minVal, maxVal, defaultVal, callback)
	local val = math.clamp(tonumber(defaultVal) or minVal, minVal, maxVal)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, 38)
	frame.BackgroundColor3 = Color3.fromRGB(32, 39, 58)
	frame.BackgroundTransparency = 0.2
	frame.Parent = card
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 7)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -16, 0, 16)
	lbl.Position = UDim2.fromOffset(8, 3)
	lbl.BackgroundTransparency = 1
	lbl.Text = string.format("%s: %s", labelText, tostring(math.floor(val * 100) / 100))
	lbl.TextColor3 = Color3.fromRGB(235, 240, 255)
	lbl.TextSize = 11
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = frame

	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(1, -16, 0, 6)
	bar.Position = UDim2.fromOffset(8, 24)
	bar.BackgroundColor3 = Color3.fromRGB(52, 60, 82)
	bar.Parent = frame
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

	local fill = Instance.new("Frame")
	local pct = (maxVal > minVal) and ((val - minVal) / (maxVal - minVal)) or 0
	fill.Size = UDim2.new(pct, 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(85, 145, 255)
	fill.Parent = bar
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

	local dragging = false
	local function updateFromX(x)
		local rel = math.clamp((x - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1)
		val = minVal + (maxVal - minVal) * rel
		fill.Size = UDim2.new(rel, 0, 1, 0)
		lbl.Text = string.format("%s: %s", labelText, tostring(math.floor(val * 100) / 100))
		if callback then callback(val) end
	end

	bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			updateFromX(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			updateFromX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

local function selectTab(name)
	for n, p in pairs(pages) do p.Visible = (n == name) end
	for n, b in pairs(tabButtons) do
		b.BackgroundColor3 = (n == name) and Color3.fromRGB(65, 115, 215) or Color3.fromRGB(30, 36, 54)
	end
end

local function addTab(name)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 30)
	b.BackgroundColor3 = Color3.fromRGB(30, 36, 54)
	b.Text = name
	b.TextColor3 = Color3.fromRGB(235, 240, 255)
	b.TextSize = 12
	b.Font = Enum.Font.GothamBold
	b.Parent = dock
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
	tabButtons[name] = b
	local page = createPage(name)
	b.Activated:Connect(function() selectTab(name) end)
	return page
end

local aimPage = addTab("Aimbot")
local visPage = addTab("Visuals")

local cAim = createCard(aimPage, "M_M HUB Aimbot")
addToggle(cAim, "Player Aimbot", false, function(v)
	MMHub.Settings.Aim.EnabledPlayer = v
	Core.PlayerAimEnabled = v
	if v then Core.startLoop() else Core.stopLoop() end
end)
addToggle(cAim, "NPC Aimbot", false, function(v)
	MMHub.Settings.Aim.EnabledNPC = v
	Core.NPCAimEnabled = v
	if v then Core.startLoop() else Core.stopLoop() end
end)
addToggle(cAim, "Team Check", false, function(v)
	MMHub.Settings.Aim.TeamCheck = v
	Core.TeamCheck = v
end)
addChoice(cAim, "Aim Mode", { "360", "FOV", "180" }, "360", function(v)
	MMHub.Settings.Aim.Mode = v
	Core.AimMode = v
end)
addChoice(cAim, "Priority", { "Nearest", "Low HP", "Looking At Me" }, "Nearest", function(v)
	MMHub.Settings.Aim.Priority = v
	Core.TargetPriority = v
end)
addChoice(cAim, "Hitbox", { "Head", "HumanoidRootPart" }, "Head", function(v)
	MMHub.Settings.Aim.Hitbox = v
	Core.TargetHitbox = v
	Core.TargetPart = v
end)
addSlider(cAim, "Max Range", 50, 2500, 1000, function(v)
	MMHub.Settings.Aim.MaxRange = v
	Core.MaxRange = v
end)

local cVis = createCard(visPage, "FOV & Tracers")
addToggle(cVis, "FOV Circle", false, function(v)
	setFOVVisible(v)
end)
addSlider(cVis, "FOV Radius", 25, 500, 150, function(v)
	Core.setFOVRadius(v)
end)
addChoice(cVis, "FOV Origin", { "Mouse", "Center" }, "Mouse", function(v)
	Core.setFOVMode(v)
end)
addToggle(cVis, "Tracers", false, function(v)
	setTracersVisible(v)
end)
addChoice(cVis, "Tracer Type", { "Both", "3D Beam", "2D Line" }, "Both", function(v)
	MMHub.Settings.Tracers.Type = v
end)
addChoice(cVis, "Tracer Origin", { "Player", "Mouse", "Bottom", "Center" }, "Player", function(v)
	MMHub.Settings.Tracers.Origin = v
end)

selectTab("Aimbot")

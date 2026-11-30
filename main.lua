-- M_M HUB | Mobile-Tailored UI + Safe Aimbot (Godhuman Z + Gun M1s Fixed)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer

-- ============================================================================
-- M_M HUB NAMESPACE & MOBILE DEFAULTS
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
		Priority = "Nearest", -- "Nearest", "Low HP"
		Hitbox = "Head", -- "Head", "HumanoidRootPart"
		MaxRange = 1000,
		Prediction = true,
		PredictionAmount = 0.12,
	},
	FOV = {
		Visible = false,
		Radius = 170,
		Mode = "Center",
		Color = Color3.fromRGB(130, 175, 255),
		Thickness = 2,
		Rainbow = true,
	},
	Tracers = {
		Visible = false,
		Color = Color3.fromRGB(130, 175, 255),
		Thickness = 2,
		Origin = "Center",
		Type = "2D Line",
		Rainbow = true,
	},
	Blacklist = {
		Melee = { Z = false, X = false, C = false },
		Sword = { Z = false, X = false },
		Fruit = { Z = false, X = false, C = false, V = false, F = false, TAP = false },
		Gun   = { Z = false, X = false, TAP = false },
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

pcall(function()
	local existing = (gethui and gethui()) or (LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")) or CoreGui
	if existing then
		local old = existing:FindFirstChild("MMHub_UI")
		if old then old:Destroy() end
	end
end)

-- ============================================================================
-- COMBAT CORE (MOBILE-SAFE + GODHUMAN Z + GUN M1s)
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

	CurrentTargetPart = nil,
	CurrentTargetRawPosition = nil,
	CurrentTargetPosition = nil,
	CurrentTargetCharacter = nil,
	CurrentTargetIsPlayer = false,

	CurrentTool = nil,
	CurrentToolCategory = "Melee",
	CurrentSkillKey = nil,
	LastSkillTime = 0,

	BlacklistedKeys = MMHub.Settings.Blacklist,
	IsHooked = false,
	RenderConnection = nil,
	CharConnections = {},
}

local SKILL_KEYS = { "Z", "X", "C", "V", "F", "TAP" }

local function normalizeKey(val)
	if type(val) ~= "string" then return nil end
	local u = string.upper(string.match(val, "^%s*(.-)%s*$") or val)
	return table.find(SKILL_KEYS, u) and u or nil
end

local function isAlive(model)
	if not model or not model:IsA("Model") then return false end
	local hum = model:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

local function getHRP(model)
	if not model then return nil end
	return model:FindFirstChild("HumanoidRootPart")
		or model:FindFirstChild("UpperTorso")
		or model:FindFirstChild("Torso")
		or model:FindFirstChild("Head")
end

local function getAimPart(model)
	if not model then return nil end
	local pref = (MMHub.Settings.Aim and MMHub.Settings.Aim.Hitbox) or Core.TargetHitbox or "Head"
	return model:FindFirstChild(pref)
		or model:FindFirstChild("HumanoidRootPart")
		or model:FindFirstChild("UpperTorso")
		or model:FindFirstChild("Torso")
		or model:FindFirstChild("Head")
		or model:FindFirstChildWhichIsA("BasePart")
end

local function refreshEquippedTool()
	local lp = Players.LocalPlayer or LocalPlayer
	local char = lp and lp.Character
	if not char then return end
	for _, child in ipairs(char:GetChildren()) do
		if child:IsA("Tool") then
			Core.CurrentTool = child
			Core.CurrentToolCategory = Core.getToolCategory(child)
			return
		end
	end
end

function Core.getToolCategory(tool)
	if not tool or not tool:IsA("Tool") then return "Melee" end
	local name = string.lower(tostring(tool.Name or ""))

	if string.find(name, "buddy") then return "Sword" end
	if string.find(name, "godhuman") or string.find(name, "god human") then return "Melee" end

	local gunKeywords = {
		"guitar", "rifle", "cannon", "gun", "slingshot", "kabucha",
		"bow", "pistol", "musket", "blaster", "shotgun", "sniper", "revolver"
	}
	for _, kw in ipairs(gunKeywords) do
		if string.find(name, kw) then return "Gun" end
	end

	local tipLower = ""
	pcall(function() tipLower = string.lower(tostring(tool.ToolTip or "")) end)
	if string.find(tipLower, "gun") or string.find(tipLower, "ranged") then return "Gun" end
	if string.find(tipLower, "melee") then return "Melee" end
	if string.find(tipLower, "sword") then return "Sword" end
	if string.find(tipLower, "fruit") then return "Fruit" end

	for _, m in ipairs({ "claw", "combat", "step", "karate", "sanguine", "superhuman", "talon", "breath", "kung fu" }) do
		if string.find(name, m) then return "Melee" end
	end
	if tool.ToolTip == "Blox Fruit" or string.find(name, "fruit") then return "Fruit" end
	return "Sword"
end

function Core.isBuddySword()
	refreshEquippedTool()
	local t = Core.CurrentTool
	return t and string.find(string.lower(tostring(t.Name or "")), "buddy") ~= nil or false
end

function Core.isGodhuman()
	refreshEquippedTool()
	local t = Core.CurrentTool
	local n = t and string.lower(tostring(t.Name or "")) or ""
	return string.find(n, "godhuman") ~= nil or string.find(n, "god human") ~= nil
end

function Core.isGun()
	refreshEquippedTool()
	if Core.CurrentToolCategory == "Gun" then return true end
	local t = Core.CurrentTool
	if not t then return false end
	local name = string.lower(tostring(t.Name or ""))
	for _, kw in ipairs({ "guitar", "rifle", "cannon", "gun", "slingshot", "kabucha", "bow", "pistol", "musket", "blaster" }) do
		if string.find(name, kw) then return true end
	end
	return false
end

function Core.isKeyBlacklisted(category, key)
	local k = normalizeKey(key) or key
	if not k then return false end
	local cat = category or Core.CurrentToolCategory or "Melee"
	local b = Core.BlacklistedKeys
	if b and b[cat] and b[cat][k] == true then return true end
	if (k == "V" or k == "F" or k == "TAP") and b and b.Fruit and b.Fruit[k] == true then return true end
	return false
end

function Core.predictPosition(part)
	if not part or not part.Parent then return nil end
	local char = part.Parent
	if not isAlive(char) then return part.Position end

	if Core.CurrentToolCategory == "Sword" or Core.isBuddySword() then
		return part.Position
	end

	local aimCfg = MMHub.Settings.Aim
	if not aimCfg or aimCfg.Prediction == false then return part.Position end

	local hrp = char:FindFirstChild("HumanoidRootPart") or part
	local vel = hrp.AssemblyLinearVelocity or hrp.Velocity
	if not vel or vel.Magnitude < 4 then return part.Position end

	local amt = math.clamp(tonumber(aimCfg.PredictionAmount) or 0.12, 0, 0.25)
	if Core.isGun() then
		amt = math.min(amt, 0.06)
	elseif Core.isGodhuman() then
		amt = math.min(amt, 0.08)
	end
	return part.Position + (vel * amt)
end

local function isEnemyPlayer(pl)
	local lp = Players.LocalPlayer or LocalPlayer
	if not pl or pl == lp then return false end
	if Core.TeamCheck and lp and lp.Team and pl.Team and lp.Team == pl.Team then return false end
	if lp and lp.Team and pl.Team and lp.Team.Name == "Marines" and pl.Team.Name == "Marines" then return false end
	return true
end

local function getScreenCenter()
	local cam = Workspace.CurrentCamera
	if cam then
		return Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
	end
	return Vector2.new(0, 0)
end

local function resolvePlayer(lpHRP)
	local lp = Players.LocalPlayer or LocalPlayer
	local cam = Workspace.CurrentCamera
	local cfg = MMHub.Settings.Aim
	local maxRange = tonumber(cfg.MaxRange) or 1000
	local mode = cfg.Mode or "360"
	local prio = cfg.Priority or "Nearest"
	local fovRad = tonumber(MMHub.Settings.FOV and MMHub.Settings.FOV.Radius) or 170
	local center = getScreenCenter()
	local myPos = lpHRP.Position

	local bestPart, bestChar = nil, nil
	local bestScore = math.huge

	for _, pl in ipairs(Players:GetPlayers()) do
		if isEnemyPlayer(pl) and pl.Character and isAlive(pl.Character) then
			local part = getAimPart(pl.Character)
			if part then
				local dist = (part.Position - myPos).Magnitude
				if dist <= maxRange then
					local ok = true
					local score = dist
					if mode == "FOV" and cam then
						local sPos, onScreen = cam:WorldToViewportPoint(part.Position)
						if not onScreen or sPos.Z <= 0 then
							ok = false
						else
							local sDist = (Vector2.new(sPos.X, sPos.Y) - center).Magnitude
							ok = (sDist <= fovRad)
							score = sDist
						end
					elseif mode == "180" then
						local dir = (part.Position - myPos).Unit
						ok = (lpHRP.CFrame.LookVector:Dot(dir) >= 0)
					end

					if ok then
						if prio == "Low HP" then
							local hum = pl.Character:FindFirstChildOfClass("Humanoid")
							score = hum and hum.Health or score
						end
						if score < bestScore then
							bestScore = score
							bestPart = part
							bestChar = pl.Character
						end
					end
				end
			end
		end
	end

	if bestPart then
		return bestPart, Core.predictPosition(bestPart), bestChar
	end
	return nil, nil, nil
end

local function resolveNPC(lpHRP)
	local cam = Workspace.CurrentCamera
	local cfg = MMHub.Settings.Aim
	local maxRange = tonumber(cfg.MaxRange) or 1000
	local mode = cfg.Mode or "360"
	local fovRad = tonumber(MMHub.Settings.FOV and MMHub.Settings.FOV.Radius) or 170
	local center = getScreenCenter()
	local myPos = lpHRP.Position

	local enemiesFolder = Workspace:FindFirstChild("Enemies")
	if not enemiesFolder then return nil, nil, nil end

	local bestPart, bestChar = nil, nil
	local bestScore = math.huge

	for _, npc in ipairs(enemiesFolder:GetChildren()) do
		if npc:IsA("Model") and not Players:GetPlayerFromCharacter(npc) and isAlive(npc) then
			local part = getAimPart(npc)
			if part then
				local dist = (part.Position - myPos).Magnitude
				if dist <= maxRange then
					local ok = true
					local score = dist
					if mode == "FOV" and cam then
						local sPos, onScreen = cam:WorldToViewportPoint(part.Position)
						if not onScreen or sPos.Z <= 0 then
							ok = false
						else
							local sDist = (Vector2.new(sPos.X, sPos.Y) - center).Magnitude
							ok = (sDist <= fovRad)
							score = sDist
						end
					elseif mode == "180" then
						local dir = (part.Position - myPos).Unit
						ok = (lpHRP.CFrame.LookVector:Dot(dir) >= 0)
					end

					if ok and score < bestScore then
						bestScore = score
						bestPart = part
						bestChar = npc
					end
				end
			end
		end
	end

	if bestPart then
		return bestPart, Core.predictPosition(bestPart), bestChar
	end
	return nil, nil, nil
end

local function getActiveKeyForAim()
	if Core.CurrentSkillKey and Core.CurrentSkillKey ~= "TAP" then
		if (os.clock() - Core.LastSkillTime) > 0.9 then
			Core.CurrentSkillKey = nil
		else
			return Core.CurrentSkillKey
		end
	end
	if Core.isGun() then
		return "TAP"
	end
	return Core.CurrentSkillKey
end

local function getSkillAimPos(target)
	if not target or not target.Parent then return nil end

	-- Keep Buddy Sword X working as-is
	if Core.isBuddySword() then
		return target.Position
	end

	-- Godhuman Z aims cleanly toward the target's position
	if Core.isGodhuman() and Core.CurrentSkillKey == "Z" then
		return target.Position
	end

	-- Guns on M1 (TAP) aim directly at target position for consistent hits across all guns
	if Core.isGun() then
		return target.Position
	end

	if Core.CurrentToolCategory == "Sword" then
		return target.Position
	end

	return Core.CurrentTargetPosition or target.Position
end

function Core.setCurrentSkillKey(key)
	local k = normalizeKey(key) or key
	Core.CurrentSkillKey = k
	Core.LastSkillTime = os.clock()
end

function Core.installHooks()
	if Core.IsHooked then return end
	Core.IsHooked = true

	local lp = Players.LocalPlayer or LocalPlayer
	local mouse = lp and lp:GetMouse()

	local function handleIndex(oldFn, self, key)
		if mouse and self == mouse and not (checkcaller and checkcaller()) then
			if key == "Hit" or key == "Target" or key == "UnitRay" or key == "Origin" or key == "Direction" then
				local target = Core.CurrentTargetPart
				if (Core.PlayerAimEnabled or Core.NPCAimEnabled) and target and target.Parent then
					local activeKey = getActiveKeyForAim()
					if activeKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey) then
						return oldFn(self, key)
					end
					local tp = getSkillAimPos(target)
					if tp then
						local cam = Workspace.CurrentCamera
						local cp = cam and cam.CFrame.Position or Vector3.zero
						if key == "Hit" then
							return CFrame.new(tp)
						elseif key == "Target" then
							return target
						elseif key == "UnitRay" and (tp - cp).Magnitude > 0.01 then
							return Ray.new(cp, (tp - cp).Unit)
						elseif key == "Origin" then
							return CFrame.new(cp, tp)
						elseif key == "Direction" and (tp - cp).Magnitude > 0.01 then
							return (tp - cp).Unit
						end
					end
				end
			end
		end
		return oldFn(self, key)
	end

	local function handleNamecall(oldFn, self, ...)
		local method = getnamecallmethod()
		if method == "FireServer" or method == "InvokeServer" then
			local args = { ... }
			local foundKey = nil
			for _, a in ipairs(args) do
				local k = normalizeKey(a)
				if k then
					foundKey = k
					Core.setCurrentSkillKey(k)
					break
				end
			end

			local target = Core.CurrentTargetPart
			if (Core.PlayerAimEnabled or Core.NPCAimEnabled) and target and target.Parent then
				local activeKey = foundKey or getActiveKeyForAim()
				if not (activeKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey)) then
					local tp = getSkillAimPos(target)
					if tp then
						local modified = false
						for i, v in ipairs(args) do
							if typeof(v) == "Vector3" then
								args[i] = tp
								modified = true
							elseif typeof(v) == "CFrame" then
								args[i] = CFrame.new(tp)
								modified = true
							end
						end
						if modified then
							return oldFn(self, unpack(args))
						end
					end
				end
			end
		end
		return oldFn(self, ...)
	end

	local hookedIndex = false
	if hookmetamethod and newcclosure then
		hookedIndex = pcall(function()
			local oldIndex
			oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
				return handleIndex(oldIndex, self, key)
			end))
		end)
	end
	if not hookedIndex and getrawmetatable then
		local mt = getrawmetatable(game)
		if mt then
			local oldIndex = mt.__index
			pcall(setreadonly, mt, false)
			mt.__index = newcclosure and newcclosure(function(t, k) return handleIndex(oldIndex, t, k) end) or function(t, k) return handleIndex(oldIndex, t, k) end
			pcall(setreadonly, mt, true)
		end
	end

	local hookedNc = false
	if hookmetamethod and newcclosure then
		hookedNc = pcall(function()
			local oldNc
			oldNc = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
				return handleNamecall(oldNc, self, ...)
			end))
		end)
	end
	if not hookedNc and getrawmetatable then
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
local function stepTargets()
	local now = os.clock()
	if (now - lastScan) < 0.08 then return end
	lastScan = now

	local lp = Players.LocalPlayer or LocalPlayer
	local lpHRP = lp and lp.Character and getHRP(lp.Character)
	if not lpHRP or (not Core.PlayerAimEnabled and not Core.NPCAimEnabled) then
		Core.CurrentTargetPart = nil
		Core.CurrentTargetRawPosition = nil
		Core.CurrentTargetPosition = nil
		Core.CurrentTargetCharacter = nil
		_G.currentSilentAimTarget = nil
		return
	end

	refreshEquippedTool()

	local part, pred, tChar = nil, nil, nil
	if Core.PlayerAimEnabled then
		part, pred, tChar = resolvePlayer(lpHRP)
		if part then Core.CurrentTargetIsPlayer = true end
	end
	if not part and Core.NPCAimEnabled then
		part, pred, tChar = resolveNPC(lpHRP)
		if part then Core.CurrentTargetIsPlayer = false end
	end

	Core.CurrentTargetPart = part
	Core.CurrentTargetRawPosition = part and part.Position or nil
	Core.CurrentTargetPosition = pred
	Core.CurrentTargetCharacter = tChar
	_G.currentSilentAimTarget = part
end

function Core.startLoop()
	if Core.RenderConnection then return end
	pcall(Core.installHooks)
	Core.RenderConnection = RunService.RenderStepped:Connect(stepTargets)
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

local function bindCharacter(char)
	for _, c in ipairs(Core.CharConnections) do pcall(function() c:Disconnect() end) end
	Core.CharConnections = {}
	local function onAdded(child)
		if child:IsA("Tool") then
			Core.CurrentTool = child
			Core.CurrentToolCategory = Core.getToolCategory(child)
			Core.CurrentSkillKey = nil
		end
	end
	for _, c in ipairs(char:GetChildren()) do onAdded(c) end
	table.insert(Core.CharConnections, char.ChildAdded:Connect(onAdded))
	table.insert(Core.CharConnections, char.ChildRemoved:Connect(function(c)
		if c == Core.CurrentTool then Core.CurrentTool = nil end
	end))
end

if LocalPlayer then
	LocalPlayer.CharacterAdded:Connect(bindCharacter)
	if LocalPlayer.Character then bindCharacter(LocalPlayer.Character) end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	local kMap = {
		[Enum.KeyCode.Z] = "Z",
		[Enum.KeyCode.X] = "X",
		[Enum.KeyCode.C] = "C",
		[Enum.KeyCode.V] = "V",
		[Enum.KeyCode.F] = "F",
	}
	if kMap[input.KeyCode] then
		Core.setCurrentSkillKey(kMap[input.KeyCode])
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if Core.isGun() then
			Core.setCurrentSkillKey("TAP")
		end
	end
end)

_G.DarlingCombatCore = Core

-- ============================================================================
-- MOBILE FOV & TRACERS
-- ============================================================================
local fovGui, fovRing, fovStroke, fovGrad, fovConn
local function setFOVVisible(state)
	local vis = (state == true)
	MMHub.Settings.FOV.Visible = vis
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

		Instance.new("UICorner", fovRing).CornerRadius = UDim.new(1, 0)
		fovStroke = Instance.new("UIStroke", fovRing)
		fovStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

		fovGrad = Instance.new("UIGradient", fovStroke)
		fovGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 0.85, 1)),
			ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5, 0.85, 1)),
			ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 0.85, 1)),
		})
	end
	if not fovConn then
		fovConn = RunService.RenderStepped:Connect(function()
			local cfg = MMHub.Settings.FOV
			local show = cfg.Visible and tostring(MMHub.Settings.Aim.Mode):upper() == "FOV"
			if fovRing then
				fovRing.Visible = show
				local r = tonumber(cfg.Radius) or 170
				fovRing.Size = UDim2.fromOffset(r * 2, r * 2)
				if UserInputService.TouchEnabled or cfg.Mode == "Center" then
					fovRing.Position = UDim2.fromScale(0.5, 0.5)
				else
					local m = UserInputService:GetMouseLocation()
					fovRing.Position = UDim2.fromOffset(m.X, m.Y)
				end
			end
			if fovStroke then
				fovStroke.Thickness = tonumber(cfg.Thickness) or 2
				fovStroke.Color = cfg.Rainbow and Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1) or cfg.Color
			end
			if fovGrad then
				fovGrad.Rotation = (os.clock() * 90) % 360
			end
		end)
	end
end

local tracerGui, tracerFrame, tracerConn
local function setTracersVisible(state)
	local vis = (state == true)
	MMHub.Settings.Tracers.Visible = vis
	if not vis then
		if tracerConn then tracerConn:Disconnect(); tracerConn = nil end
		if tracerFrame then tracerFrame.Visible = false end
		if tracerGui then tracerGui:Destroy(); tracerGui = nil; tracerFrame = nil end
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
	if not tracerConn then
		tracerConn = RunService.RenderStepped:Connect(function()
			local cfg = MMHub.Settings.Tracers
			local cam = Workspace.CurrentCamera
			local targetPart = Core.CurrentTargetPart
			if not cfg.Visible or not cam or not targetPart or not targetPart.Parent then
				if tracerFrame then tracerFrame.Visible = false end
				return
			end
			local sPos, onScreen = cam:WorldToViewportPoint(targetPart.Position)
			if not onScreen or sPos.Z <= 0 then
				tracerFrame.Visible = false
				return
			end
			local vp = cam.ViewportSize
			local fromPos = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
			if cfg.Origin == "Bottom" then
				fromPos = Vector2.new(vp.X * 0.5, vp.Y - 12)
			elseif cfg.Origin == "Mouse" and not UserInputService.TouchEnabled then
				fromPos = UserInputService:GetMouseLocation()
			elseif cfg.Origin == "Player" then
				local lpHRP = LocalPlayer and LocalPlayer.Character and getHRP(LocalPlayer.Character)
				if lpHRP then
					local pPos, pVis = cam:WorldToViewportPoint(lpHRP.Position)
					if pVis and pPos.Z > 0 then fromPos = Vector2.new(pPos.X, pPos.Y) end
				end
			end
			local toPos = Vector2.new(sPos.X, sPos.Y)
			local delta = toPos - fromPos
			local angle = math.atan2(delta.Y, delta.X)
			tracerFrame.Size = UDim2.fromOffset(delta.Magnitude, tonumber(cfg.Thickness) or 2)
			tracerFrame.Position = UDim2.fromOffset((fromPos.X + toPos.X) * 0.5, (fromPos.Y + toPos.Y) * 0.5)
			tracerFrame.Rotation = math.deg(angle)
			tracerFrame.BackgroundColor3 = cfg.Rainbow and Color3.fromHSV((os.clock() * 0.5) % 1, 0.85, 1) or cfg.Color
			tracerFrame.Visible = true
		end)
	end
end

-- ============================================================================
-- M_M HUB MOBILE UI (TOUCH-FRIENDLY + FLOATING REOPEN PILL)
-- ============================================================================
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MMHub_UI"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 500
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
parentGuiSafely(screenGui)

local reopenPill = Instance.new("TextButton")
reopenPill.Name = "ReopenPill"
reopenPill.Size = UDim2.fromOffset(92, 34)
reopenPill.Position = UDim2.new(0, 12, 0.5, -17)
reopenPill.BackgroundColor3 = Color3.fromRGB(24, 30, 48)
reopenPill.Text = "M_M HUB"
reopenPill.TextColor3 = Color3.fromRGB(240, 246, 255)
reopenPill.TextSize = 12
reopenPill.Font = Enum.Font.GothamBold
reopenPill.Visible = false
reopenPill.Parent = screenGui
Instance.new("UICorner", reopenPill).CornerRadius = UDim.new(1, 0)
Instance.new("UIStroke", reopenPill).Color = Color3.fromRGB(130, 175, 255)

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainWindow"
mainFrame.Size = UDim2.fromOffset(420, 286)
mainFrame.Position = UDim2.new(0.5, -210, 0.5, -143)
mainFrame.BackgroundColor3 = Color3.fromRGB(16, 19, 28)
mainFrame.BackgroundTransparency = 0.12
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 14)

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(130, 175, 255)
mainStroke.Transparency = 0.45
mainStroke.Thickness = 1.2
mainStroke.Parent = mainFrame

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 40)
header.BackgroundColor3 = Color3.fromRGB(22, 27, 40)
header.BackgroundTransparency = 0.2
header.BorderSizePixel = 0
header.Parent = mainFrame
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 14)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -96, 1, 0)
titleLabel.Position = UDim2.fromOffset(14, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "M_M HUB • MOBILE"
titleLabel.TextColor3 = Color3.fromRGB(240, 245, 255)
titleLabel.TextSize = 14
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = header

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.fromOffset(30, 28)
minBtn.Position = UDim2.new(1, -70, 0.5, -14)
minBtn.BackgroundColor3 = Color3.fromRGB(36, 44, 66)
minBtn.Text = "-"
minBtn.TextColor3 = Color3.fromRGB(235, 240, 255)
minBtn.TextSize = 15
minBtn.Font = Enum.Font.GothamBold
minBtn.Parent = header
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 7)

local hideBtn = Instance.new("TextButton")
hideBtn.Size = UDim2.fromOffset(30, 28)
hideBtn.Position = UDim2.new(1, -36, 0.5, -14)
hideBtn.BackgroundColor3 = Color3.fromRGB(165, 55, 75)
hideBtn.Text = "X"
hideBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
hideBtn.TextSize = 13
hideBtn.Font = Enum.Font.GothamBold
hideBtn.Parent = header
Instance.new("UICorner", hideBtn).CornerRadius = UDim.new(0, 7)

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
	TweenService:Create(mainFrame, TweenInfo.new(0.15), {
		Size = minimized and UDim2.fromOffset(420, 40) or UDim2.fromOffset(420, 286)
	}):Play()
end)

hideBtn.Activated:Connect(function()
	mainFrame.Visible = false
	reopenPill.Visible = true
end)

reopenPill.Activated:Connect(function()
	mainFrame.Visible = true
	reopenPill.Visible = false
end)

local body = Instance.new("Frame")
body.Name = "Body"
body.Size = UDim2.new(1, 0, 1, -44)
body.Position = UDim2.fromOffset(0, 44)
body.BackgroundTransparency = 1
body.Parent = mainFrame

local dock = Instance.new("Frame")
dock.Size = UDim2.fromOffset(104, 236)
dock.Position = UDim2.fromOffset(8, 2)
dock.BackgroundColor3 = Color3.fromRGB(20, 24, 36)
dock.BackgroundTransparency = 0.35
dock.BorderSizePixel = 0
dock.Parent = body
Instance.new("UICorner", dock).CornerRadius = UDim.new(0, 10)
Instance.new("UIListLayout", dock).Padding = UDim.new(0, 6)
local dPad = Instance.new("UIPadding", dock)
dPad.PaddingTop = UDim.new(0, 8)
dPad.PaddingLeft = UDim.new(0, 6)
dPad.PaddingRight = UDim.new(0, 6)

local contentHolder = Instance.new("Frame")
contentHolder.Size = UDim2.new(1, -124, 1, -6)
contentHolder.Position = UDim2.fromOffset(118, 2)
contentHolder.BackgroundTransparency = 1
contentHolder.Parent = body

local pages, tabButtons = {}, {}

local function createPage(name)
	local sf = Instance.new("ScrollingFrame")
	sf.Name = name .. "_Page"
	sf.Size = UDim2.fromScale(1, 1)
	sf.BackgroundTransparency = 1
	sf.ScrollBarThickness = 4
	sf.CanvasSize = UDim2.fromOffset(0, 0)
	sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sf.Visible = false
	sf.Parent = contentHolder
	Instance.new("UIListLayout", sf).Padding = UDim.new(0, 8)
	local p = Instance.new("UIPadding", sf)
	p.PaddingBottom = UDim.new(0, 8)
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
	Instance.new("UIListLayout", card).Padding = UDim.new(0, 6)
	local p = Instance.new("UIPadding", card)
	p.PaddingTop = UDim.new(0, 8)
	p.PaddingBottom = UDim.new(0, 8)
	p.PaddingLeft = UDim.new(0, 8)
	p.PaddingRight = UDim.new(0, 8)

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
	row.Size = UDim2.new(1, 0, 0, 32)
	row.BackgroundColor3 = Color3.fromRGB(32, 39, 58)
	row.BackgroundTransparency = 0.2
	row.Text = ""
	row.AutoButtonColor = false
	row.Parent = card
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -54, 1, 0)
	lbl.Position = UDim2.fromOffset(10, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = Color3.fromRGB(235, 240, 255)
	lbl.TextSize = 12
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	local pill = Instance.new("Frame")
	pill.Size = UDim2.fromOffset(38, 20)
	pill.Position = UDim2.new(1, -46, 0.5, -10)
	pill.BackgroundColor3 = state and Color3.fromRGB(85, 145, 255) or Color3.fromRGB(55, 62, 82)
	pill.Parent = row
	Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(16, 16)
	knob.Position = state and UDim2.fromOffset(20, 2) or UDim2.fromOffset(2, 2)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.Parent = pill
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	row.Activated:Connect(function()
		state = not state
		pill.BackgroundColor3 = state and Color3.fromRGB(85, 145, 255) or Color3.fromRGB(55, 62, 82)
		knob.Position = state and UDim2.fromOffset(20, 2) or UDim2.fromOffset(2, 2)
		if callback then callback(state) end
	end)
end

local function addChoice(card, labelText, options, default, callback)
	local idx = 1
	for i, opt in ipairs(options) do
		if opt == default then idx = i; break end
	end
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 32)
	btn.BackgroundColor3 = Color3.fromRGB(32, 39, 58)
	btn.BackgroundTransparency = 0.2
	btn.Text = string.format("%s: %s", labelText, tostring(options[idx]))
	btn.TextColor3 = Color3.fromRGB(235, 240, 255)
	btn.TextSize = 12
	btn.Font = Enum.Font.GothamMedium
	btn.Parent = card
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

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
	frame.Size = UDim2.new(1, 0, 0, 42)
	frame.BackgroundColor3 = Color3.fromRGB(32, 39, 58)
	frame.BackgroundTransparency = 0.2
	frame.Parent = card
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -16, 0, 16)
	lbl.Position = UDim2.fromOffset(8, 3)
	lbl.BackgroundTransparency = 1
	lbl.Text = string.format("%s: %s", labelText, tostring(math.floor(val)))
	lbl.TextColor3 = Color3.fromRGB(235, 240, 255)
	lbl.TextSize = 11
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = frame

	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(1, -16, 0, 8)
	bar.Position = UDim2.fromOffset(8, 25)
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
		lbl.Text = string.format("%s: %s", labelText, tostring(math.floor(val)))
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
	b.Size = UDim2.new(1, 0, 0, 34)
	b.BackgroundColor3 = Color3.fromRGB(30, 36, 54)
	b.Text = name
	b.TextColor3 = Color3.fromRGB(235, 240, 255)
	b.TextSize = 12
	b.Font = Enum.Font.GothamBold
	b.Parent = dock
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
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
end)
addChoice(cAim, "Hitbox", { "Head", "HumanoidRootPart" }, "Head", function(v)
	MMHub.Settings.Aim.Hitbox = v
	Core.TargetHitbox = v
end)
addSlider(cAim, "Max Range", 50, 2500, 1000, function(v)
	MMHub.Settings.Aim.MaxRange = v
	Core.MaxRange = v
end)

local cVis = createCard(visPage, "Mobile FOV & Tracers")
addToggle(cVis, "FOV Circle", false, function(v)
	setFOVVisible(v)
end)
addSlider(cVis, "FOV Radius", 40, 450, 170, function(v)
	MMHub.Settings.FOV.Radius = v
end)
addToggle(cVis, "2D Tracers", false, function(v)
	setTracersVisible(v)
end)
addChoice(cVis, "Tracer Origin", { "Center", "Bottom", "Player" }, "Center", function(v)
	MMHub.Settings.Tracers.Origin = v
end)

selectTab("Aimbot")

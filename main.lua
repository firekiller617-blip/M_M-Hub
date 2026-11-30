-- M_M HUB | Mobile-Tailored UI + Aimbot + ESP + Tweaks + Mobility (No Fly) + Combat
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer

-- ============================================================================
-- M_M HUB NAMESPACE & DEFAULTS
-- ============================================================================
local env = (getgenv and getgenv()) or _G
local MMHub = rawget(_G, "MMHub") or (env and rawget(env, "MMHub")) or {}

MMHub.Name = "M_M HUB"
MMHub.Settings = MMHub.Settings or {
	Aim = {
		EnabledPlayer = false,
		EnabledNPC = false,
		TeamCheck = false,
		Mode = "360",
		Priority = "Nearest",
		Hitbox = "Head",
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
	ESP = {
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
	},
	Tweaks = {
		FFlags1 = false,
		NoAnim = false,
	},
	Mobility = {
		WalkSpeedEnabled = false,
		WalkSpeedValue = 150,
		DashLengthEnabled = false,
		DashLengthValue = 30,
		SuperJumpEnabled = false,
		SuperJumpPower = 120,
		InfiniteJumpEnabled = false,
		NoclipEnabled = false,
		WalkOnWaterEnabled = false,
		AntiLavaEnabled = false,
	},
	Combat = {
		AutoBuso = false,
		AutoV3 = false,
		AutoV4 = false,
		FastAttack = false,
		DragonGunM1 = false,
		SanguineBoost = false,
		Camlock = false,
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
local function getEnvFn(name)
	local okG, g = pcall(function() return _G[name] end)
	if okG and type(g) == "function" then return g end
	if getgenv then
		local okE, e = pcall(function() return getgenv()[name] end)
		if okE and type(e) == "function" then return e end
	end
	return nil
end

local function parentGuiSafely(gui)
	if not gui then return false end
	local fnGetHui = (type(gethui) == "function" and gethui) or getEnvFn("gethui")
	if fnGetHui then
		local ok, h = pcall(fnGetHui)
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
		for _, name in ipairs({ "MMHub_UI", "DarlingPvPESPOverlay", "DarlingFloatingWidgets" }) do
			local old = existing:FindFirstChild(name)
			if old then old:Destroy() end
		end
	end
end)

-- ============================================================================
-- UNIFIED FLOATING WIDGET FRAMEWORK
-- ============================================================================
local FloatingWidget = {
	Locked = false,
	AllWidgets = {},
}
FloatingWidget.__index = FloatingWidget

local SharedWidgetGui = nil
local function getSharedWidgetGui()
	if SharedWidgetGui and SharedWidgetGui.Parent then
		return SharedWidgetGui
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "DarlingFloatingWidgets"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 2147482000
	if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
	parentGuiSafely(gui)
	SharedWidgetGui = gui
	return SharedWidgetGui
end

function FloatingWidget.create(config)
	config = config or {}
	local id = config.Id or ("Widget_" .. tostring(os.clock()))
	local label = config.Label or "ACT"
	local widgetType = config.Type or "Toggle"
	local enabled = config.Default == true
	local accentColor = config.AccentColor or Color3.fromRGB(130, 175, 255)
	local defaultPos = config.Position or UDim2.new(0.84, 0, 0.45, 0)
	local callback = config.Callback or function() end

	local screenGui = getSharedWidgetGui()
	if screenGui then
		local old = screenGui:FindFirstChild(id)
		if old then pcall(function() old:Destroy() end) end
	end

	local pill = Instance.new("TextButton")
	pill.Name = id
	pill.Size = UDim2.fromOffset(92, 36)
	pill.Position = defaultPos
	pill.BackgroundColor3 = Color3.fromRGB(18, 16, 28)
	pill.BackgroundTransparency = 0.22
	pill.BorderSizePixel = 0
	pill.AutoButtonColor = false
	pill.Text = ""
	pill.Active = true
	pill.Visible = (config.Visible == true)
	if screenGui then pcall(function() pill.Parent = screenGui end) end

	Instance.new("UICorner", pill).CornerRadius = UDim.new(0, 10)

	local stroke = Instance.new("UIStroke")
	stroke.Name = "Stroke"
	stroke.Color = enabled and accentColor or Color3.fromRGB(60, 55, 80)
	stroke.Thickness = 1.2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = pill

	local textLabel = Instance.new("TextLabel")
	textLabel.Name = "Label"
	textLabel.BackgroundTransparency = 1
	textLabel.Size = UDim2.new(1, (widgetType == "Toggle" and -18 or -8), 1, 0)
	textLabel.Position = UDim2.fromOffset(4, 0)
	textLabel.Font = Enum.Font.GothamBold
	textLabel.TextSize = 11
	textLabel.TextColor3 = enabled and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(190, 188, 210)
	textLabel.Text = label
	textLabel.Parent = pill

	local dot = nil
	if widgetType == "Toggle" then
		dot = Instance.new("Frame")
		dot.Name = "StatusDot"
		dot.Size = UDim2.fromOffset(7, 7)
		dot.Position = UDim2.new(1, -12, 0.5, -3.5)
		dot.BackgroundColor3 = enabled and accentColor or Color3.fromRGB(85, 80, 100)
		dot.BorderSizePixel = 0
		Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
		dot.Parent = pill
	end

	local self = setmetatable({
		Id = id,
		Pill = pill,
		Stroke = stroke,
		TextLabel = textLabel,
		Dot = dot,
		Type = widgetType,
		Enabled = enabled,
		AccentColor = accentColor,
		Callback = callback,
		Connections = {},
	}, FloatingWidget)

	FloatingWidget.AllWidgets[id] = self

	local function updateVisuals()
		local isAct = self.Enabled
		local col = isAct and self.AccentColor or Color3.fromRGB(60, 55, 80)
		TweenService:Create(self.Stroke, TweenInfo.new(0.15), { Color = col }):Play()
		if self.Dot then
			local dotCol = isAct and self.AccentColor or Color3.fromRGB(85, 80, 100)
			TweenService:Create(self.Dot, TweenInfo.new(0.15), { BackgroundColor3 = dotCol }):Play()
		end
		local txtCol = isAct and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(190, 188, 210)
		TweenService:Create(self.TextLabel, TweenInfo.new(0.15), { TextColor3 = txtCol }):Play()
	end
	self.UpdateVisuals = updateVisuals

	local dragging = false
	local moved = false
	local dragStart = nil
	local startPos = nil

	table.insert(self.Connections, pill.InputBegan:Connect(function(input)
		if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and not FloatingWidget.Locked then
			dragging = true
			moved = false
			dragStart = input.Position
			startPos = pill.Position
		end
	end))

	table.insert(self.Connections, UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			if delta.Magnitude > 10 then
				moved = true
				pill.Position = UDim2.new(
					startPos.X.Scale,
					startPos.X.Offset + delta.X,
					startPos.Y.Scale,
					startPos.Y.Offset + delta.Y
				)
			end
		end
	end))

	table.insert(self.Connections, UserInputService.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			if not moved then
				if self.Type == "Action" then
					if self.Callback then pcall(self.Callback) end
				else
					self:Toggle()
				end
			end
		end
	end))

	return self
end

function FloatingWidget:Set(state, suppressCallback)
	self.Enabled = (state == true)
	self.UpdateVisuals()
	if not suppressCallback and self.Callback then
		pcall(self.Callback, self.Enabled)
	end
end

function FloatingWidget:SetState(state)
	self.Enabled = (state == true)
	self.UpdateVisuals()
end

function FloatingWidget:Toggle()
	self:Set(not self.Enabled)
end

function FloatingWidget:SetVisible(visible)
	if self.Pill and self.Pill.Parent then
		self.Pill.Visible = (visible == true)
	end
end

function FloatingWidget:SetLabel(lbl)
	if self.TextLabel then self.TextLabel.Text = lbl end
end

function FloatingWidget.GetWidget(id)
	return FloatingWidget.AllWidgets[id]
end

function FloatingWidget.SetWidgetVisible(id, visible)
	local w = FloatingWidget.GetWidget(id)
	if w then w:SetVisible(visible) end
end

-- ============================================================================
-- COMBAT CORE (MOBILE-SAFE + GODHUMAN Z & BUDDY SWORD X)
-- ============================================================================
local Core = {
	PlayerAimEnabled = false,
	NPCAimEnabled = false,
	TeamCheck = false,
	AimMode = "360",
	TargetPriority = "Nearest",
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

function Core.getToolCategory(tool)
	if not tool or not tool:IsA("Tool") then return "Melee" end
	local name = string.lower(tostring(tool.Name or ""))
	if string.find(name, "buddy") then return "Sword" end
	if string.find(name, "godhuman") or string.find(name, "god human") then return "Melee" end
	if string.find(name, "guitar") or string.find(name, "rifle") or string.find(name, "gun") or string.find(name, "bow") then return "Gun" end
	if string.find(name, "claw") or string.find(name, "combat") or string.find(name, "step") or string.find(name, "karate") or string.find(name, "sanguine") then return "Melee" end
	if tool.ToolTip == "Blox Fruit" or string.find(name, "fruit") then return "Fruit" end
	return "Sword"
end

function Core.isBuddySword()
	local t = Core.CurrentTool
	return t and string.find(string.lower(tostring(t.Name or "")), "buddy") ~= nil or false
end

function Core.isGodhuman()
	local t = Core.CurrentTool
	local n = t and string.lower(tostring(t.Name or "")) or ""
	return string.find(n, "godhuman") ~= nil or string.find(n, "god human") ~= nil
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
	if (Core.CurrentToolCategory == "Sword") or Core.isBuddySword() then return part.Position end
	local aimCfg = MMHub.Settings.Aim
	if not aimCfg or aimCfg.Prediction == false then return part.Position end
	local hrp = char:FindFirstChild("HumanoidRootPart") or part
	local vel = hrp.AssemblyLinearVelocity or hrp.Velocity
	if not vel or vel.Magnitude < 4 then return part.Position end
	local amt = math.clamp(tonumber(aimCfg.PredictionAmount) or 0.12, 0, 0.3)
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

	if bestPart then return bestPart, Core.predictPosition(bestPart), bestChar end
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

	if bestPart then return bestPart, Core.predictPosition(bestPart), bestChar end
	return nil, nil, nil
end

local function getSkillAimPos(target)
	if not target then return nil end
	local k = Core.CurrentSkillKey
	if Core.isBuddySword() and k == "X" then return target.Position end
	if Core.isGodhuman() and k == "Z" then return Core.CurrentTargetPosition or target.Position end
	if Core.CurrentToolCategory == "Sword" then return target.Position end
	return Core.CurrentTargetPosition or target.Position
end

function Core.setCurrentSkillKey(key)
	Core.CurrentSkillKey = normalizeKey(key) or key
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
					if Core.CurrentSkillKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, Core.CurrentSkillKey) then
						return oldFn(self, key)
					end
					if (os.clock() - Core.LastSkillTime) > 2.0 then Core.CurrentSkillKey = nil end
					local tp = getSkillAimPos(target)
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
			end
		end
		return oldFn(self, key)
	end

	local function handleNamecall(oldFn, self, ...)
		local method = getnamecallmethod()
		if method == "FireServer" or method == "InvokeServer" then
			local args = { ... }
			for _, a in ipairs(args) do
				local k = normalizeKey(a)
				if k then Core.setCurrentSkillKey(k); break end
			end
			local target = Core.CurrentTargetPart
			if (Core.PlayerAimEnabled or Core.NPCAimEnabled) and target and target.Parent then
				if not (Core.CurrentSkillKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, Core.CurrentSkillKey)) then
					local tp = getSkillAimPos(target)
					if tp then
						for i, v in ipairs(args) do
							if typeof(v) == "Vector3" then args[i] = tp
							elseif typeof(v) == "CFrame" then args[i] = CFrame.new(tp) end
						end
						return oldFn(self, unpack(args))
					end
				end
			end
		end
		return oldFn(self, ...)
	end

	if hookmetamethod and newcclosure then
		pcall(function()
			local oldIndex
			oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
				return handleIndex(oldIndex, self, key)
			end))
		end)
		pcall(function()
			local oldNc
			oldNc = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
				return handleNamecall(oldNc, self, ...)
			end))
		end)
	end
end

local lastScan = 0
local function stepTargets()
	local now = os.clock()
	if (now - lastScan) < 0.1 then return end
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
	if kMap[input.KeyCode] then Core.setCurrentSkillKey(kMap[input.KeyCode]) end
end)

-- ============================================================================
-- PVP ESP MODULE
-- ============================================================================
local ESP = {
	Enabled = false,
	Style = MMHub.Settings.ESP.Style or "2D Boxes",
	Boxes = MMHub.Settings.ESP.Boxes ~= false,
	Names = MMHub.Settings.ESP.Names ~= false,
	Health = MMHub.Settings.ESP.Health ~= false,
	Distance = MMHub.Settings.ESP.Distance ~= false,
	Fruit = MMHub.Settings.ESP.Fruit ~= false,
	Bounty = MMHub.Settings.ESP.Bounty ~= false,
	Level = MMHub.Settings.ESP.Level ~= false,
	Tool = MMHub.Settings.ESP.Tool ~= false,
	PvPStatus = MMHub.Settings.ESP.PvPStatus ~= false,
	Chams = MMHub.Settings.ESP.Chams == true,
	Tracers = MMHub.Settings.ESP.Tracers == true,
	BoxColor = MMHub.Settings.ESP.BoxColor,
	NameColor = MMHub.Settings.ESP.NameColor,
	TracerColor = MMHub.Settings.ESP.TracerColor,
	ChamsColor = MMHub.Settings.ESP.ChamsColor,
	TextSize = MMHub.Settings.ESP.TextSize or 13,
	Cache = {},
	RenderConnection = nil,
}

local OverlayGui = nil
local function getOverlayGui()
	if OverlayGui and OverlayGui.Parent then return OverlayGui end
	local gui = Instance.new("ScreenGui")
	gui.Name = "DarlingPvPESPOverlay"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 2147480000
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	parentGuiSafely(gui)
	OverlayGui = gui
	return gui
end

local function getTeamInfo(player)
	local team = player.Team and player.Team.Name or "Neutral"
	local color = Color3.fromRGB(255, 255, 255)
	if string.find(team, "Pirate") then color = Color3.fromRGB(245, 60, 60)
	elseif string.find(team, "Marine") then color = Color3.fromRGB(60, 140, 255) end
	return team, color
end

local function getPlayerData(player)
	local level, fruit, bounty = "--", "None", 0
	pcall(function()
		local data = player:FindFirstChild("Data")
		if data then
			local lvl = data:FindFirstChild("Level")
			if lvl then level = tostring(lvl.Value) end
			local df = data:FindFirstChild("DevilFruit")
			if df and df.Value and #tostring(df.Value) > 0 then
				fruit = string.gsub(tostring(df.Value), "-%w+", "")
			end
		end
		local ls = player:FindFirstChild("leaderstats")
		if ls then
			local b = ls:FindFirstChild("Bounty/Honor") or ls:FindFirstChild("Bounty")
			if b then bounty = b.Value end
		end
	end)
	return level, fruit, bounty
end

local function hideEntryVisuals(entry)
	if not entry then return end
	if entry.Container then entry.Container.Visible = false end
	if entry.BoxOutline then entry.BoxOutline.Visible = false end
	if entry.Billboard then entry.Billboard.Enabled = false end
	if entry.TracerLine then entry.TracerLine.Visible = false end
end

local function cleanupEntry(entry)
	if not entry then return end
	for _, k in ipairs({ "Highlight", "Container", "BoxOutline", "Billboard", "TracerLine" }) do
		if entry[k] then pcall(function() entry[k]:Destroy() end) end
	end
end

local function createPlayerEntry(player)
	local overlay = getOverlayGui()
	if not overlay then return nil end
	local entry = { Player = player }

	local container = Instance.new("Frame", overlay)
	container.BackgroundTransparency = 1
	container.BorderSizePixel = 0
	container.Visible = false

	local boxOutline = Instance.new("Frame", container)
	boxOutline.BackgroundTransparency = 1
	boxOutline.BorderSizePixel = 0
	boxOutline.Size = UDim2.fromScale(1, 1)
	boxOutline.Visible = false

	local strokeOut = Instance.new("UIStroke", boxOutline)
	strokeOut.Color = Color3.fromRGB(0, 0, 0)
	strokeOut.Thickness = 2.0
	strokeOut.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local box = Instance.new("Frame", boxOutline)
	box.BackgroundTransparency = 1
	box.BorderSizePixel = 0
	box.Size = UDim2.fromScale(1, 1)

	local strokeIn = Instance.new("UIStroke", box)
	strokeIn.Color = ESP.BoxColor
	strokeIn.Thickness = 1.0
	strokeIn.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local hpBg = Instance.new("Frame", container)
	hpBg.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	hpBg.BorderSizePixel = 0
	hpBg.Size = UDim2.new(0, 3, 1, 0)
	hpBg.Position = UDim2.new(0, -6, 0, 0)

	local hpFill = Instance.new("Frame", hpBg)
	hpFill.BackgroundColor3 = Color3.fromRGB(16, 215, 135)
	hpFill.BorderSizePixel = 0
	hpFill.Size = UDim2.new(1, 0, 1, 0)
	hpFill.AnchorPoint = Vector2.new(0, 1)
	hpFill.Position = UDim2.new(0, 0, 1, 0)

	local nameLbl = Instance.new("TextLabel", container)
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
	infoLbl.BackgroundTransparency = 1
	infoLbl.Size = UDim2.new(1, 0, 0, 13)
	infoLbl.Position = UDim2.new(0, 0, 1, 2)
	infoLbl.Font = Enum.Font.Gotham
	infoLbl.TextSize = math.max(ESP.TextSize - 2, 9)
	infoLbl.TextColor3 = Color3.fromRGB(220, 220, 220)
	infoLbl.TextStrokeTransparency = 0
	infoLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)

	local bbg = Instance.new("BillboardGui")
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
	tracer.BorderSizePixel = 0
	tracer.BackgroundColor3 = ESP.TracerColor
	tracer.BackgroundTransparency = 0.2
	tracer.AnchorPoint = Vector2.new(0.5, 0.5)
	tracer.Visible = false

	entry.Container = container
	entry.BoxOutline = boxOutline
	entry.Box = box
	entry.HealthBarBg = hpBg
	entry.HealthBar = hpFill
	entry.NameLabel = nameLbl
	entry.InfoLabel = infoLbl
	entry.Billboard = bbg
	entry.BillLabel = bLbl
	entry.TracerLine = tracer
	return entry
end

local function updateEntry(entry)
	local player = entry.Player
	if not player or not player.Parent then
		cleanupEntry(entry)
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

	local myChar = LocalPlayer and LocalPlayer.Character
	local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local dist = myHRP and math.floor((hrp.Position - myHRP.Position).Magnitude) or 0
	local maxHp = math.max(hum.MaxHealth, 1)
	local hpPct = math.clamp(hum.Health / maxHp, 0, 1)
	local level, fruit, bounty = getPlayerData(player)
	local team, teamCol = getTeamInfo(player)

	if ESP.Chams then
		if not entry.Highlight or entry.Highlight.Parent ~= char then
			if entry.Highlight then pcall(function() entry.Highlight:Destroy() end) end
			pcall(function()
				local hl = Instance.new("Highlight")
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
		pcall(function() entry.Highlight.Enabled = false end)
	end

	local bountyStr = (bounty >= 1000000) and (math.floor(bounty / 1000000) .. "M") or (math.floor(bounty / 1000) .. "K")

	if ESP.Style == "Overhead Billboard" then
		if entry.Container then entry.Container.Visible = false end
		if entry.BoxOutline then entry.BoxOutline.Visible = false end
		local parentTarget = head or hrp
		pcall(function()
			if entry.Billboard.Adornee ~= parentTarget or entry.Billboard.Parent ~= parentTarget then
				entry.Billboard.Adornee = parentTarget
				entry.Billboard.Parent = parentTarget
			end
		end)
		local pvpState = (player:GetAttribute("PvpDisabled") == true) and "[PVP OFF]" or "[PVP ON]"
		local textParts = {}
		if ESP.Names then
			local nStr = string.format("[%s] %s", team, player.DisplayName)
			if ESP.Level then nStr = nStr .. string.format(" [Lv.%s]", level) end
			table.insert(textParts, nStr)
		end
		if ESP.PvPStatus then table.insert(textParts, pvpState) end
		if ESP.Tool then
			local heldTool = char:FindFirstChildOfClass("Tool")
			if heldTool then table.insert(textParts, "Tool: " .. heldTool.Name) end
		end
		if ESP.Fruit and fruit ~= "None" then table.insert(textParts, "Fruit: " .. fruit) end
		if ESP.Bounty and bounty > 0 then table.insert(textParts, "Bounty: " .. bountyStr) end
		if ESP.Distance or ESP.Health then
			local sub = ""
			if ESP.Distance then sub = sub .. dist .. "m" end
			if ESP.Distance and ESP.Health then sub = sub .. " | " end
			if ESP.Health then sub = sub .. "HP " .. math.floor(hpPct * 100) .. "%" end
			table.insert(textParts, sub)
		end
		entry.BillLabel.Text = table.concat(textParts, "\n")
		entry.BillLabel.TextColor3 = teamCol
		entry.BillLabel.TextSize = ESP.TextSize
		entry.Billboard.Enabled = true
	else
		if entry.Billboard then entry.Billboard.Enabled = false end
		local cam = Workspace.CurrentCamera
		if not cam then return true end
		local hrpPos, onScreen = cam:WorldToViewportPoint(hrp.Position)
		if not onScreen or hrpPos.Z <= 0 then
			hideEntryVisuals(entry)
			return true
		end
		local headPos = cam:WorldToViewportPoint(hrp.Position + Vector3.new(0, 2.8, 0))
		local footPos = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.2, 0))
		local height = math.clamp(math.abs(headPos.Y - footPos.Y), 14, 2000)
		local width = math.clamp(height * 0.65, 10, 1400)
		if entry.Container then
			entry.Container.Position = UDim2.fromOffset(hrpPos.X - width / 2, hrpPos.Y - height / 2)
			entry.Container.Size = UDim2.fromOffset(width, height)
			entry.Container.Visible = (ESP.Boxes or ESP.Health or ESP.Names or ESP.Distance or ESP.Fruit or ESP.Tool or ESP.Bounty)
		end
		entry.BoxOutline.Visible = ESP.Boxes
		local inStroke = entry.Box:FindFirstChildOfClass("UIStroke")
		if inStroke then inStroke.Color = ESP.BoxColor end
		entry.HealthBarBg.Visible = ESP.Health
		if ESP.Health then
			entry.HealthBar.Size = UDim2.new(1, 0, hpPct, 0)
			entry.HealthBar.BackgroundColor3 = (hpPct > 0.5) and Color3.fromRGB(16, 215, 135)
				or (hpPct > 0.25) and Color3.fromRGB(245, 180, 20)
				or Color3.fromRGB(245, 60, 60)
		end
		entry.NameLabel.Visible = ESP.Names
		if ESP.Names then
			local nStr = player.DisplayName
			if ESP.Level then nStr = nStr .. string.format(" [Lv.%s]", level) end
			entry.NameLabel.Text = nStr
			entry.NameLabel.TextColor3 = ESP.NameColor
			entry.NameLabel.TextSize = ESP.TextSize
		end
		entry.InfoLabel.Visible = (ESP.Distance or ESP.Fruit or ESP.Tool or ESP.Bounty)
		if entry.InfoLabel.Visible then
			local infoParts = {}
			if ESP.Distance then table.insert(infoParts, dist .. " studs") end
			if ESP.Tool then
				local heldTool = char:FindFirstChildOfClass("Tool")
				if heldTool then table.insert(infoParts, heldTool.Name) end
			end
			if ESP.Fruit and fruit ~= "None" then table.insert(infoParts, fruit) end
			if ESP.Bounty and bounty > 0 then table.insert(infoParts, bountyStr) end
			entry.InfoLabel.Text = table.concat(infoParts, " | ")
		end
	end

	if ESP.Tracers and entry.TracerLine then
		local cam = Workspace.CurrentCamera
		local hrpPos, onScreen = cam and cam:WorldToViewportPoint(hrp.Position)
		if onScreen and hrpPos.Z > 0 then
			local origin = Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y)
			local target = Vector2.new(hrpPos.X, hrpPos.Y)
			local delta = target - origin
			entry.TracerLine.Position = UDim2.fromOffset(origin.X + delta.X * 0.5, origin.Y + delta.Y * 0.5)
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

local lastEspStep = 0
local function onEspRender()
	if not ESP.Enabled then return end
	local now = os.clock()
	if (now - lastEspStep) < 0.08 then return end
	lastEspStep = now
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then
			local entry = ESP.Cache[p]
			if not entry then
				entry = createPlayerEntry(p)
				if entry then ESP.Cache[p] = entry end
			end
			if entry and not updateEntry(entry) then
				ESP.Cache[p] = nil
			end
		end
	end
end

function ESP.enable()
	if ESP.Enabled then return end
	ESP.Enabled = true
	MMHub.Settings.ESP.Enabled = true
	if not ESP.RenderConnection then
		ESP.RenderConnection = RunService.RenderStepped:Connect(onEspRender)
	end
end

function ESP.disable()
	ESP.Enabled = false
	MMHub.Settings.ESP.Enabled = false
	if ESP.RenderConnection then
		pcall(function() ESP.RenderConnection:Disconnect() end)
		ESP.RenderConnection = nil
	end
	for _, entry in pairs(ESP.Cache) do cleanupEntry(entry) end
	table.clear(ESP.Cache)
	if OverlayGui then pcall(function() OverlayGui:Destroy() end); OverlayGui = nil end
end

function ESP.toggle(state)
	if state == nil then state = not ESP.Enabled end
	if state then ESP.enable() else ESP.disable() end
end

Players.PlayerRemoving:Connect(function(p)
	if ESP.Cache[p] then cleanupEntry(ESP.Cache[p]); ESP.Cache[p] = nil end
end)

-- ============================================================================
-- CLIENT TWEAKS & FFLAGS SUITE
-- ============================================================================
local ClientTweaks = {
	FFlags1Enabled = false,
	NoAnimEnabled = false,
	FFlagsAddedConn = nil,
	FFlagsAtmoConn = nil,
	NoAnimConn = nil,
	OnStateChanged = nil,
}

local function notifyTweaksChanged()
	if type(ClientTweaks.OnStateChanged) == "function" then
		pcall(ClientTweaks.OnStateChanged, ClientTweaks.FFlags1Enabled, ClientTweaks.NoAnimEnabled)
	end
end

local function callFpsCap(fps)
	local fn = (type(setfpscap) == "function" and setfpscap) or getEnvFn("setfpscap")
	if fn then pcall(fn, fps) end
end

local function callSetFFlag(name, val)
	local fn = (type(setfflag) == "function" and setfflag) or getEnvFn("setfflag")
	if fn then pcall(fn, tostring(name), tostring(val)) end
end

local function isCharacterPart(obj)
	local lp = Players.LocalPlayer or LocalPlayer
	local char = lp and lp.Character
	if char and obj:IsDescendantOf(char) then return true end
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character and obj:IsDescendantOf(p.Character) then return true end
	end
	return false
end

local function optimizePart(obj)
	if isCharacterPart(obj) then return end
	if obj:IsA("BasePart") then
		pcall(function() obj.Material = Enum.Material.SmoothPlastic; obj.Reflectance = 0; obj.CastShadow = false end)
	elseif obj:IsA("Decal") or obj:IsA("Texture") then
		pcall(function() obj.Transparency = 1 end)
	elseif obj:IsA("ParticleEmitter") then
		pcall(function() obj.Rate = math.min(obj.Rate, 1); obj.Speed = NumberRange.new(0) end)
	elseif obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") or obj:IsA("Trail") or obj:IsA("Beam") then
		pcall(function() obj.Enabled = false end)
	end
end

local function clearAtmosphere()
	pcall(function()
		Lighting.FogStart = 0; Lighting.FogEnd = 1e5; Lighting.Brightness = 1; Lighting.GlobalShadows = false
	end)
	for _, effect in ipairs(Lighting:GetDescendants()) do
		if effect:IsA("Atmosphere") then
			pcall(function() effect.Density = 0; effect.Haze = 0; effect.Glare = 0; effect.Offset = 0 end)
		elseif effect:IsA("BlurEffect") or effect:IsA("SunRaysEffect") then
			pcall(function() effect.Size = 0; effect.Intensity = 0 end)
		elseif effect:IsA("BloomEffect") then
			pcall(function() effect.Intensity = 0; effect.Size = 0; effect.Threshold = 1 end)
		elseif effect:IsA("DepthOfFieldEffect") then
			pcall(function() effect.InFocusRadius = 1e5 end)
		elseif effect:IsA("ColorCorrectionEffect") then
			pcall(function() effect.Brightness = 0; effect.Contrast = 0; effect.Saturation = 0 end)
		end
	end
end

local function handleDebris(obj)
	if not obj:IsA("BasePart") or obj.Anchored or isCharacterPart(obj) then return end
	local s = obj.Size
	if s.X < 2 and s.Y < 2 and s.Z < 2 then
		pcall(function() obj.Transparency = 1; obj.CanCollide = false end)
	end
end

function ClientTweaks.SetFFlags1(state)
	local target = (state == true)
	ClientTweaks.FFlags1Enabled = target
	MMHub.Settings.Tweaks.FFlags1 = target
	if target then
		callFpsCap(120)
		callSetFFlag("DFIntTaskSchedulerTargetFps", "120")
		callSetFFlag("FIntRenderShadowIntensity", "0")
		callSetFFlag("FFlagGlobalWindRendering", "False")
		pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
		clearAtmosphere()
		for _, v in ipairs(Workspace:GetDescendants()) do optimizePart(v); handleDebris(v) end
		if not ClientTweaks.FFlagsAddedConn then
			ClientTweaks.FFlagsAddedConn = Workspace.DescendantAdded:Connect(function(v)
				if ClientTweaks.FFlags1Enabled then optimizePart(v); handleDebris(v) end
			end)
		end
		local lastAtmo = 0
		if not ClientTweaks.FFlagsAtmoConn then
			ClientTweaks.FFlagsAtmoConn = RunService.Stepped:Connect(function()
				if ClientTweaks.FFlags1Enabled and (os.clock() - lastAtmo) >= 2.5 then
					lastAtmo = os.clock()
					clearAtmosphere()
				end
			end)
		end
	else
		for _, conn in ipairs({ ClientTweaks.FFlagsAddedConn, ClientTweaks.FFlagsAtmoConn }) do
			if conn then pcall(function() conn:Disconnect() end) end
		end
		ClientTweaks.FFlagsAddedConn, ClientTweaks.FFlagsAtmoConn = nil, nil
		pcall(function() Lighting.GlobalShadows = true; Lighting.Brightness = 2 end)
		pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic end)
		callFpsCap(60)
		callSetFFlag("DFIntTaskSchedulerTargetFps", "60")
	end
	notifyTweaksChanged()
end

local ATTACK_KEYWORDS = { "attack", "slash", "punch", "m1", "combo", "hit", "tool", "ability", "skill", "bullet", "gun", "sword", "melee", "fruit" }
local function isAttackAnim(track)
	local name = string.lower(tostring(track.Name or ""))
	for _, kw in ipairs(ATTACK_KEYWORDS) do
		if string.find(name, kw) then return true end
	end
	return track.Priority == Enum.AnimationPriority.Action or track.Priority == Enum.AnimationPriority.Action2 or track.Priority == Enum.AnimationPriority.Action3 or track.Priority == Enum.AnimationPriority.Action4
end

function ClientTweaks.SetNoAnimations(state)
	local target = (state == true)
	ClientTweaks.NoAnimEnabled = target
	MMHub.Settings.Tweaks.NoAnim = target
	if target and not ClientTweaks.NoAnimConn then
		ClientTweaks.NoAnimConn = RunService.Stepped:Connect(function()
			if not ClientTweaks.NoAnimEnabled then return end
			local lp = Players.LocalPlayer or LocalPlayer
			local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
			if not hum then return end
			hum.AutoRotate = true
			local animator = hum:FindFirstChildOfClass("Animator")
			if animator then
				for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
					if not isAttackAnim(track) then pcall(function() track:Stop(0) end) end
				end
			end
		end)
	elseif not target and ClientTweaks.NoAnimConn then
		pcall(function() ClientTweaks.NoAnimConn:Disconnect() end)
		ClientTweaks.NoAnimConn = nil
	end
	notifyTweaksChanged()
end

function ClientTweaks.ResetAll()
	ClientTweaks.SetFFlags1(false)
	ClientTweaks.SetNoAnimations(false)
end

-- ============================================================================
-- MOVEMENT ENGINE (NO FLY • WALKSPEED, DASH DISTANCE, JUMP POWER, INF JUMP)
-- ============================================================================
local MovementEngine = {
	WalkSpeedEnabled = false,
	WalkSpeedValue = 150,
	DashLengthEnabled = false,
	DashLengthValue = 30,
	SuperJumpEnabled = false,
	SuperJumpPower = 120,
	InfiniteJumpEnabled = false,
	NoclipEnabled = false,
	WalkOnWaterEnabled = false,
	AntiLavaEnabled = false,
	SteppedConn = nil,
	HeartbeatConn = nil,
	JumpRequestConn = nil,
	WaterConn = nil,
	AntiLavaConn = nil,
	WaterPlatform = nil,
	SuperJumpCleanupConn = nil,
	LastDashBoostTime = 0,
	OnStateChanged = nil,
}

local function notifyMobilityChanged()
	if type(MovementEngine.OnStateChanged) == "function" then
		pcall(MovementEngine.OnStateChanged, MovementEngine)
	end
end

local function getMobilityCharacter()
	local lp = Players.LocalPlayer or LocalPlayer
	local char = lp and lp.Character
	if char then
		return char, char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart")
	end
	return nil, nil, nil
end

local function applyMobilityFrame(char, hum, hrp)
	if not char or not hum or not hrp or hum.Health <= 0 then return end
	if MovementEngine.WalkSpeedEnabled then
		local spd = tonumber(MovementEngine.WalkSpeedValue) or 150
		pcall(function() hum.WalkSpeed = spd end)
		local dir = hum.MoveDirection
		if dir and dir.Magnitude > 0.01 then
			local flat = Vector3.new(dir.X, 0, dir.Z).Unit * spd
			local curVel = hrp.AssemblyLinearVelocity or Vector3.zero
			pcall(function() hrp.AssemblyLinearVelocity = Vector3.new(flat.X, curVel.Y, flat.Z) end)
		end
	end
	if MovementEngine.DashLengthEnabled then
		local dashDist = tonumber(MovementEngine.DashLengthValue) or 30
		pcall(function() char:SetAttribute("DashLength", dashDist); char:SetAttribute("DashLengthAir", dashDist) end)
		local dir = hum.MoveDirection
		local now = os.clock()
		if dir and dir.Magnitude > 0.05 and (now - MovementEngine.LastDashBoostTime) >= 0.35 then
			local curVel = hrp.AssemblyLinearVelocity or Vector3.zero
			if Vector3.new(curVel.X, 0, curVel.Z).Magnitude > 18 then
				MovementEngine.LastDashBoostTime = now
				local boost = Vector3.new(dir.X, 0, dir.Z).Unit * math.clamp(dashDist * 1.4, 24, 180)
				pcall(function() hrp.AssemblyLinearVelocity = Vector3.new(boost.X, curVel.Y, boost.Z) end)
			end
		end
	end
	if MovementEngine.SuperJumpEnabled then
		local jp = tonumber(MovementEngine.SuperJumpPower) or 120
		pcall(function() hum.UseJumpPower = true; hum.JumpPower = jp end)
	end
	if MovementEngine.NoclipEnabled then
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") and part.CanCollide then
				pcall(function() part.CanCollide = false end)
			end
		end
	end
end

local function checkPhysicsGating()
	local needStepped = MovementEngine.NoclipEnabled or MovementEngine.WalkSpeedEnabled
	local needHeartbeat = MovementEngine.WalkSpeedEnabled or MovementEngine.DashLengthEnabled or MovementEngine.SuperJumpEnabled or MovementEngine.NoclipEnabled

	if needStepped and not MovementEngine.SteppedConn then
		MovementEngine.SteppedConn = RunService.Stepped:Connect(function()
			local char, hum, hrp = getMobilityCharacter()
			if not char or not hum or not hrp or hum.Health <= 0 then return end
			if MovementEngine.WalkSpeedEnabled then pcall(function() hum.WalkSpeed = tonumber(MovementEngine.WalkSpeedValue) or 150 end) end
			if MovementEngine.NoclipEnabled then
				for _, part in ipairs(char:GetDescendants()) do
					if part:IsA("BasePart") and part.CanCollide then pcall(function() part.CanCollide = false end) end
				end
			end
		end)
	elseif not needStepped and MovementEngine.SteppedConn then
		pcall(function() MovementEngine.SteppedConn:Disconnect() end)
		MovementEngine.SteppedConn = nil
	end

	if needHeartbeat and not MovementEngine.HeartbeatConn then
		MovementEngine.HeartbeatConn = RunService.Heartbeat:Connect(function()
			local char, hum, hrp = getMobilityCharacter()
			if not char or not hum or not hrp or hum.Health <= 0 then return end
			applyMobilityFrame(char, hum, hrp)
		end)
	elseif not needHeartbeat and MovementEngine.HeartbeatConn then
		pcall(function() MovementEngine.HeartbeatConn:Disconnect() end)
		MovementEngine.HeartbeatConn = nil
	end
end

function MovementEngine.SetWalkSpeed(enabled, value)
	MovementEngine.WalkSpeedEnabled = (enabled == true)
	if value ~= nil then MovementEngine.WalkSpeedValue = tonumber(value) or 150 end
	MMHub.Settings.Mobility.WalkSpeedEnabled = MovementEngine.WalkSpeedEnabled
	MMHub.Settings.Mobility.WalkSpeedValue = MovementEngine.WalkSpeedValue
	local char, hum, hrp = getMobilityCharacter()
	if MovementEngine.WalkSpeedEnabled then applyMobilityFrame(char, hum, hrp)
	elseif hum then pcall(function() hum.WalkSpeed = 16 end) end
	checkPhysicsGating()
	notifyMobilityChanged()
end

function MovementEngine.SetWalkSpeedValue(val)
	MovementEngine.WalkSpeedValue = tonumber(val) or 150
	MMHub.Settings.Mobility.WalkSpeedValue = MovementEngine.WalkSpeedValue
	if MovementEngine.WalkSpeedEnabled then
		local char, hum, hrp = getMobilityCharacter()
		applyMobilityFrame(char, hum, hrp)
	end
end

function MovementEngine.SetDashLength(enabled, value)
	MovementEngine.DashLengthEnabled = (enabled == true)
	if value ~= nil then MovementEngine.DashLengthValue = tonumber(value) or 30 end
	MMHub.Settings.Mobility.DashLengthEnabled = MovementEngine.DashLengthEnabled
	MMHub.Settings.Mobility.DashLengthValue = MovementEngine.DashLengthValue
	local char, hum, hrp = getMobilityCharacter()
	if MovementEngine.DashLengthEnabled then applyMobilityFrame(char, hum, hrp)
	elseif char then pcall(function() char:SetAttribute("DashLength", 1); char:SetAttribute("DashLengthAir", 1) end) end
	checkPhysicsGating()
	notifyMobilityChanged()
end

function MovementEngine.SetDashDistance(val)
	MovementEngine.DashLengthValue = tonumber(val) or 30
	MMHub.Settings.Mobility.DashLengthValue = MovementEngine.DashLengthValue
	if MovementEngine.DashLengthEnabled then
		local char, hum, hrp = getMobilityCharacter()
		applyMobilityFrame(char, hum, hrp)
	end
end

function MovementEngine.DoSuperJump()
	local char, hum, hrp = getMobilityCharacter()
	if not char or not hum or not hrp or hum.Health <= 0 then return end
	pcall(function()
		hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
		hum.Jump = true
		local existing = hrp:FindFirstChild("DarlingSuperJump")
		if existing then existing:Destroy() end
		local power = tonumber(MovementEngine.SuperJumpPower) or 120
		local bv = Instance.new("BodyVelocity")
		bv.Name = "DarlingSuperJump"
		bv.MaxForce = Vector3.new(0, 1e7, 0)
		bv.Velocity = Vector3.new(0, power, 0)
		bv.Parent = hrp
		local vel = hrp.AssemblyLinearVelocity or Vector3.zero
		hrp.AssemblyLinearVelocity = Vector3.new(vel.X, power, vel.Z)
		if MovementEngine.SuperJumpCleanupConn then MovementEngine.SuperJumpCleanupConn:Disconnect() end
		local startedAt = os.clock()
		MovementEngine.SuperJumpCleanupConn = RunService.Heartbeat:Connect(function()
			if (os.clock() - startedAt) >= 0.18 then
				if MovementEngine.SuperJumpCleanupConn then MovementEngine.SuperJumpCleanupConn:Disconnect(); MovementEngine.SuperJumpCleanupConn = nil end
				if bv and bv.Parent then pcall(function() bv:Destroy() end) end
			end
		end)
	end)
end

function MovementEngine.SetSuperJump(enabled, power)
	MovementEngine.SuperJumpEnabled = (enabled == true)
	if power ~= nil then MovementEngine.SuperJumpPower = tonumber(power) or 120 end
	MMHub.Settings.Mobility.SuperJumpEnabled = MovementEngine.SuperJumpEnabled
	MMHub.Settings.Mobility.SuperJumpPower = MovementEngine.SuperJumpPower
	local char, hum, hrp = getMobilityCharacter()
	if MovementEngine.SuperJumpEnabled and hum then
		pcall(function() hum.UseJumpPower = true; hum.JumpPower = MovementEngine.SuperJumpPower end)
		applyMobilityFrame(char, hum, hrp)
	elseif hum then
		pcall(function() hum.JumpPower = 50 end)
	end
	checkPhysicsGating()
	notifyMobilityChanged()
end

function MovementEngine.SetSuperJumpPower(power)
	MovementEngine.SuperJumpPower = tonumber(power) or 120
	MMHub.Settings.Mobility.SuperJumpPower = MovementEngine.SuperJumpPower
	if MovementEngine.SuperJumpEnabled then
		local _, hum = getMobilityCharacter()
		if hum then pcall(function() hum.UseJumpPower = true; hum.JumpPower = MovementEngine.SuperJumpPower end) end
	end
end

function MovementEngine.SetInfiniteJump(enabled)
	MovementEngine.InfiniteJumpEnabled = (enabled == true)
	MMHub.Settings.Mobility.InfiniteJumpEnabled = MovementEngine.InfiniteJumpEnabled
	if MovementEngine.InfiniteJumpEnabled and not MovementEngine.JumpRequestConn then
		MovementEngine.JumpRequestConn = UserInputService.JumpRequest:Connect(function()
			if not MovementEngine.InfiniteJumpEnabled then return end
			local _, hum, hrp = getMobilityCharacter()
			if hum and hum.Health > 0 then
				pcall(function()
					hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
					hum:ChangeState(Enum.HumanoidStateType.Jumping)
					hum.Jump = true
					if hrp then
						local cur = hrp.AssemblyLinearVelocity or Vector3.zero
						local jumpVel = (hum.UseJumpPower and hum.JumpPower and hum.JumpPower > 0) and math.min(hum.JumpPower, 140) or 50
						hrp.AssemblyLinearVelocity = Vector3.new(cur.X, math.max(cur.Y, jumpVel), cur.Z)
					end
				end)
			end
		end)
	elseif not MovementEngine.InfiniteJumpEnabled and MovementEngine.JumpRequestConn then
		pcall(function() MovementEngine.JumpRequestConn:Disconnect() end)
		MovementEngine.JumpRequestConn = nil
	end
	notifyMobilityChanged()
end

function MovementEngine.SetNoclip(enabled)
	MovementEngine.NoclipEnabled = (enabled == true)
	MMHub.Settings.Mobility.NoclipEnabled = MovementEngine.NoclipEnabled
	local char, hum, hrp = getMobilityCharacter()
	if MovementEngine.NoclipEnabled then applyMobilityFrame(char, hum, hrp) end
	checkPhysicsGating()
	notifyMobilityChanged()
end

local function getWaterPlatform()
	if MovementEngine.WaterPlatform and MovementEngine.WaterPlatform.Parent then return MovementEngine.WaterPlatform end
	local plat = Instance.new("Part")
	plat.Name = "DarlingWaterPlatform"
	plat.Size = Vector3.new(220, 1, 220)
	plat.Transparency = 1
	plat.Anchored = true
	plat.CanCollide = false
	plat.CanTouch = false
	plat.CanQuery = false
	plat.CastShadow = false
	plat.Parent = Workspace
	MovementEngine.WaterPlatform = plat
	return plat
end

function MovementEngine.SetWalkOnWater(enabled)
	MovementEngine.WalkOnWaterEnabled = (enabled == true)
	MMHub.Settings.Mobility.WalkOnWaterEnabled = MovementEngine.WalkOnWaterEnabled
	if MovementEngine.WalkOnWaterEnabled and not MovementEngine.WaterConn then
		MovementEngine.WaterConn = RunService.Heartbeat:Connect(function()
			if not MovementEngine.WalkOnWaterEnabled then return end
			local _, _, hrp = getMobilityCharacter()
			local plat = getWaterPlatform()
			if hrp and plat then
				if hrp.Position.Y >= 6.5 then
					plat.Position = Vector3.new(hrp.Position.X, 8.8, hrp.Position.Z)
					plat.CanCollide = true
				else
					plat.CanCollide = false
				end
			elseif plat then
				plat.CanCollide = false
			end
		end)
	elseif not MovementEngine.WalkOnWaterEnabled and MovementEngine.WaterConn then
		pcall(function() MovementEngine.WaterConn:Disconnect() end)
		MovementEngine.WaterConn = nil
		if MovementEngine.WaterPlatform then pcall(function() MovementEngine.WaterPlatform:Destroy() end); MovementEngine.WaterPlatform = nil end
	end
	notifyMobilityChanged()
end

function MovementEngine.SetAntiLava(enabled)
	MovementEngine.AntiLavaEnabled = (enabled == true)
	MMHub.Settings.Mobility.AntiLavaEnabled = MovementEngine.AntiLavaEnabled
	if MovementEngine.AntiLavaEnabled then
		if not MovementEngine.AntiLavaConn then
			local timer = 0
			MovementEngine.AntiLavaConn = RunService.Stepped:Connect(function(_, dt)
				timer = timer + dt
				if timer < 0.25 then return end
				timer = 0
				if not MovementEngine.AntiLavaEnabled then return end
				pcall(function()
					local char = getMobilityCharacter()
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
		if MovementEngine.AntiLavaConn then pcall(function() MovementEngine.AntiLavaConn:Disconnect() end); MovementEngine.AntiLavaConn = nil end
		pcall(function()
			local char = getMobilityCharacter()
			if char then
				for _, part in ipairs(char:GetDescendants()) do
					if part:IsA("BasePart") then part.CanTouch = true end
				end
			end
		end)
	end
	notifyMobilityChanged()
end

function MovementEngine.ResetAll()
	MovementEngine.SetWalkSpeed(false, 150)
	MovementEngine.SetDashLength(false, 30)
	MovementEngine.SetSuperJump(false, 120)
	MovementEngine.SetInfiniteJump(false)
	MovementEngine.SetNoclip(false)
	MovementEngine.SetWalkOnWater(false)
	MovementEngine.SetAntiLava(false)
	pcall(function()
		local _, hum = getMobilityCharacter()
		if hum then hum.WalkSpeed = 16; hum.JumpPower = 50 end
	end)
	notifyMobilityChanged()
end

-- ============================================================================
-- COMBAT SUITE (SILENT FAST ATTACK + AUTO COMBAT + DRAGON M1 + SANGUINE + CAMLOCK)
-- ============================================================================
local AutoCombat = {
	AutoBusoEnabled = false,
	AutoV3Enabled = false,
	AutoV4Enabled = false,
	CombatThread = nil,
}

local function findRemoteByNames(names, classFilter)
	for _, name in ipairs(names) do
		local direct = ReplicatedStorage:FindFirstChild(name, true)
		if direct and (not classFilter or direct:IsA(classFilter)) then
			return direct
		end
	end
	for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
		if (not classFilter or obj:IsA(classFilter)) then
			for _, name in ipairs(names) do
				if string.lower(obj.Name) == string.lower(name) then
					return obj
				end
			end
		end
	end
	return nil
end

local function checkAutoCombatLoop()
	local needLoop = AutoCombat.AutoBusoEnabled or AutoCombat.AutoV3Enabled or AutoCombat.AutoV4Enabled
	if needLoop and not AutoCombat.CombatThread then
		AutoCombat.CombatThread = task.spawn(function()
			while AutoCombat.AutoBusoEnabled or AutoCombat.AutoV3Enabled or AutoCombat.AutoV4Enabled do
				local lp = Players.LocalPlayer or LocalPlayer
				local char = lp and lp.Character

				if AutoCombat.AutoBusoEnabled and char then
					pcall(function()
						local hasBuso = char:FindFirstChild("HasBuso")
							or char:FindFirstChild("Buso")
							or (char:GetAttribute("BusoActive") == true)
							or (char:GetAttribute("HasBuso") == true)
						if not hasBuso then
							local commF = findRemoteByNames({ "CommF_", "CommF", "Buso" })
							if commF then
								if commF:IsA("RemoteFunction") then
									pcall(function() commF:InvokeServer("Buso") end)
									pcall(function() commF:InvokeServer("Buso", true) end)
								elseif commF:IsA("RemoteEvent") then
									pcall(function() commF:FireServer("Buso") end)
									pcall(function() commF:FireServer("Buso", true) end)
								end
							end
						end
					end)
				end

				if AutoCombat.AutoV3Enabled then
					pcall(function()
						local commE = findRemoteByNames({ "CommE", "RaceV3", "V3", "ActivateAbility" })
						if commE then
							if commE:IsA("RemoteEvent") then
								pcall(function() commE:FireServer("ActivateAbility") end)
								pcall(function() commE:FireServer() end)
							elseif commE:IsA("RemoteFunction") then
								pcall(function() commE:InvokeServer("ActivateAbility") end)
								pcall(function() commE:InvokeServer() end)
							end
						end
					end)
				end

				if AutoCombat.AutoV4Enabled and lp then
					pcall(function()
						local awk = (lp.Backpack and lp.Backpack:FindFirstChild("Awakening"))
							or (char and char:FindFirstChild("Awakening"))
						local rf = (awk and (awk:FindFirstChild("RemoteFunction") or awk:FindFirstChildOfClass("RemoteFunction")))
							or findRemoteByNames({ "Awakening", "RaceV4", "V4" })
						if rf then
							if rf:IsA("RemoteFunction") then
								pcall(function() rf:InvokeServer(true) end)
								pcall(function() rf:InvokeServer() end)
							elseif rf:IsA("RemoteEvent") then
								pcall(function() rf:FireServer(true) end)
								pcall(function() rf:FireServer() end)
							end
						end
					end)
				end

				task.wait(1.0)
			end
			AutoCombat.CombatThread = nil
		end)
	elseif not needLoop and AutoCombat.CombatThread then
		pcall(task.cancel, AutoCombat.CombatThread)
		AutoCombat.CombatThread = nil
	end
end

function AutoCombat.SetAutoBuso(state)
	AutoCombat.AutoBusoEnabled = (state == true)
	MMHub.Settings.Combat.AutoBuso = AutoCombat.AutoBusoEnabled
	checkAutoCombatLoop()
end

function AutoCombat.SetAutoV3(state)
	AutoCombat.AutoV3Enabled = (state == true)
	MMHub.Settings.Combat.AutoV3 = AutoCombat.AutoV3Enabled
	checkAutoCombatLoop()
end

function AutoCombat.SetAutoV4(state)
	AutoCombat.AutoV4Enabled = (state == true)
	MMHub.Settings.Combat.AutoV4 = AutoCombat.AutoV4Enabled
	checkAutoCombatLoop()
end

-- Silent Fast Attack Engine (No Animations • Sword, Fruit, Melee • Players & NPCs)
local FastAttack = {
	Enabled = false,
	Distance = 95,
	ClickDelay = 0,
	Interval = 0.03,
	SteppedConn = nil,
	LastFire = 0,
}

local RegisterAttack, RegisterHit = nil, nil
local function resolveAttackRemotes()
	if RegisterAttack and RegisterHit then
		return true
	end
	pcall(function()
		local net = ReplicatedStorage:FindFirstChild("Modules")
			and ReplicatedStorage.Modules:FindFirstChild("Net")
		if net then
			RegisterAttack = RegisterAttack or net:FindFirstChild("RE/RegisterAttack") or net:FindFirstChild("RegisterAttack")
			RegisterHit = RegisterHit or net:FindFirstChild("RE/RegisterHit") or net:FindFirstChild("RegisterHit")
		end
		if not (RegisterAttack and RegisterHit) then
			for _, v in ipairs(ReplicatedStorage:GetDescendants()) do
				if v:IsA("RemoteEvent") then
					local lower = string.lower(v.Name)
					if not RegisterHit and (lower == "re/registerhit" or lower == "registerhit") then
						RegisterHit = v
					elseif not RegisterAttack and (lower == "re/registerattack" or lower == "registerattack") then
						RegisterAttack = v
					end
				end
				if RegisterAttack and RegisterHit then
					break
				end
			end
		end
	end)
	return (RegisterAttack ~= nil and RegisterHit ~= nil)
end

resolveAttackRemotes()

local function isSupportedFastTool(tool)
	if not tool or not tool:IsA("Tool") then
		return false
	end
	if tool.ToolTip == "Gun" then
		return false
	end
	return true
end

local function getFastHitPart(char)
	if not char then
		return nil
	end
	return char:FindFirstChild("HumanoidRootPart")
		or char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("Torso")
		or char:FindFirstChild("Head")
end

local function collectFastAttackTargets()
	local lp = Players.LocalPlayer or LocalPlayer
	local char = lp and lp.Character
	local root = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
	if not root then
		return nil, {}
	end

	local myPos = root.Position
	local maxDist = tonumber(FastAttack.Distance) or 95
	local enemiesList = {}
	local seen = {}
	local basePart = nil
	local shortestDist = math.huge

	local function addTarget(model)
		if not model or model == char or seen[model] or not isAlive(model) then
			return
		end
		local part = getFastHitPart(model)
		if not part then
			return
		end
		local dist = (part.Position - myPos).Magnitude
		if dist <= maxDist then
			seen[model] = true
			table.insert(enemiesList, { model, part })
			if dist < shortestDist then
				shortestDist = dist
				basePart = part
			end
		end
	end

	local enemiesFolder = Workspace:FindFirstChild("Enemies")
	if enemiesFolder then
		for _, enemy in ipairs(enemiesFolder:GetChildren()) do
			addTarget(enemy)
		end
	end

	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= lp and p.Character then
			addTarget(p.Character)
		end
	end

	return basePart, enemiesList
end

local function performSilentFastAttack(basePart, enemiesList)
	if not basePart or #enemiesList == 0 then
		return
	end
	resolveAttackRemotes()
	if RegisterAttack then
		pcall(function()
			RegisterAttack:FireServer(FastAttack.ClickDelay)
		end)
	end
	if RegisterHit then
		pcall(function()
			RegisterHit:FireServer(basePart, enemiesList)
		end)
	end
end

local function onFastAttackStepped()
	if not FastAttack.Enabled then
		return
	end
	local now = os.clock()
	if (now - FastAttack.LastFire) < (FastAttack.Interval or 0.03) then
		return
	end

	local lp = Players.LocalPlayer or LocalPlayer
	local char = lp and lp.Character
	if not char or not isAlive(char) then
		return
	end

	local tool = char:FindFirstChildOfClass("Tool")
	if not isSupportedFastTool(tool) then
		return
	end

	local basePart, enemiesList = collectFastAttackTargets()
	if basePart and #enemiesList > 0 then
		FastAttack.LastFire = now
		performSilentFastAttack(basePart, enemiesList)
	end
end

function FastAttack.SetEnabled(state)
	local active = (state == true)
	FastAttack.Enabled = active
	MMHub.Settings.Combat.FastAttack = active
	if active then
		resolveAttackRemotes()
		if not FastAttack.SteppedConn then
			FastAttack.SteppedConn = RunService.Stepped:Connect(onFastAttackStepped)
		end
	elseif FastAttack.SteppedConn then
		pcall(function()
			FastAttack.SteppedConn:Disconnect()
		end)
		FastAttack.SteppedConn = nil
	end
end

_G.DarlingX_DragonM1Enabled = false
_G.G_DragonGunM1 = false
_G.G_AttackMobs = true
_G.G_AttackPlayers = true
_G.G_AttackSeaEvents = true
_G.G_MaxDistance = 400
_G.G_ShotsPerFrame = 2

local getupval = debug.getupvalue or getupvalue
local setupval = debug.setupvalue or setupvalue
local getupvals = debug.getupvalues or getupvalues
local ShootFunction = nil
local V_Idx = { v26 = 12, v22 = 13, v25 = 14, v21 = 15, v23 = 16, v24 = 17, v27 = 18 }

local function InitDragonGun()
	if not getupval then return end
	pcall(function()
		local ctrlMod = ReplicatedStorage:FindFirstChild("Controllers") and ReplicatedStorage.Controllers:FindFirstChild("CombatController")
		if ctrlMod then
			local ok, result = pcall(require, ctrlMod)
			if ok and type(result) == "table" and result.Attack then
				ShootFunction = getupval(result.Attack, 9)
			end
		end
	end)
end

local function GetNextValidator()
	if not ShootFunction then InitDragonGun() end
	if not ShootFunction or not getupvals or not setupval then return 0, 0 end
	local upvals = getupvals(ShootFunction)
	if not upvals then return 0, 0 end
	if upvals[V_Idx.v21] ~= 727595 then
		for i, v in pairs(upvals) do
			if v == 727595 then
				local offset = i - 15
				V_Idx.v21 = i; V_Idx.v22 = 13 + offset; V_Idx.v23 = 16 + offset
				V_Idx.v24 = 17 + offset; V_Idx.v26 = 12 + offset; V_Idx.v25 = 14 + offset; V_Idx.v27 = 18 + offset
				break
			end
		end
	end
	local v1, v2, v3, v4, v5, v6, v7 =
		getupval(ShootFunction, V_Idx.v21), getupval(ShootFunction, V_Idx.v22), getupval(ShootFunction, V_Idx.v23),
		getupval(ShootFunction, V_Idx.v24), getupval(ShootFunction, V_Idx.v25), getupval(ShootFunction, V_Idx.v26),
		getupval(ShootFunction, V_Idx.v27)
	if not (type(v1) == "number" and type(v2) == "number" and type(v3) == "number" and type(v4) == "number" and type(v5) == "number" and type(v6) == "number" and type(v7) == "number") or v3 == 0 or v4 == 0 then
		return 0, 0
	end
	local v8 = v6 * v2
	local v9 = (v5 * v2 + v6 * v1) % v3
	v9 = (v9 * v3 + v8) % v4
	v5 = math.floor(v9 / v3)
	v6 = v9 - v5 * v3
	v7 = v7 + 1
	setupval(ShootFunction, V_Idx.v25, v5)
	setupval(ShootFunction, V_Idx.v26, v6)
	setupval(ShootFunction, V_Idx.v27, v7)
	return math.floor(v9 / v4 * 16777215), v7
end

local function GetEntityPart(entity)
	if not entity then return nil end
	return entity:FindFirstChild("HumanoidRootPart") or entity:FindFirstChild("Engine") or entity:FindFirstChild("Head") or entity:FindFirstChild("Base") or entity.PrimaryPart
end

local function GetClosestGunTarget()
	local lp = Players.LocalPlayer or LocalPlayer
	local root = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	local closest, dist = nil, tonumber(_G.G_MaxDistance) or 400
	local myPos = root.Position

	if _G.G_AttackMobs then
		local enemies = Workspace:FindFirstChild("Enemies")
		if enemies then
			for _, enemy in ipairs(enemies:GetChildren()) do
				local hum = enemy:FindFirstChildOfClass("Humanoid")
				local r = GetEntityPart(enemy)
				if hum and hum.Health > 0 and r then
					local d = (r.Position - myPos).Magnitude
					if d < dist then dist = d; closest = r end
				end
			end
		end
	end

	if _G.G_AttackSeaEvents then
		for _, name in ipairs({ "SeaBeasts", "SeaEvents" }) do
			local folder = Workspace:FindFirstChild(name)
			if folder then
				for _, seaMob in ipairs(folder:GetChildren()) do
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

	if _G.G_AttackPlayers then
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= lp and player.Character then
				local hum = player.Character:FindFirstChildOfClass("Humanoid")
				local r = player.Character:FindFirstChild("HumanoidRootPart")
				if hum and hum.Health > 0 and r then
					local d = (r.Position - myPos).Magnitude
					if d < dist then dist = d; closest = r end
				end
			end
		end
	end

	return closest
end

local lastGunShot = 0
RunService.Heartbeat:Connect(function()
	if not _G.G_DragonGunM1 or not _G.DarlingX_DragonM1Enabled then return end
	if (os.clock() - lastGunShot) < 0.08 then return end
	lastGunShot = os.clock()
	local lp = Players.LocalPlayer or LocalPlayer
	local tool = lp and lp.Character and lp.Character:FindFirstChildOfClass("Tool")
	if not tool or tool.ToolTip ~= "Gun" then return end
	local target = GetClosestGunTarget()
	if not target then return end
	local net = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
	local shootEvent = net and (net:FindFirstChild("RE/ShootGunEvent") or net:FindFirstChild("ShootGunEvent"))
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local validator2 = remotes and remotes:FindFirstChild("Validator2")
	local shots = math.clamp(tonumber(_G.G_ShotsPerFrame) or 2, 1, 5)
	for _ = 1, shots do
		pcall(function()
			local code, count = GetNextValidator()
			if code ~= 0 and validator2 then validator2:FireServer(code, count) end
			tool:SetAttribute("LocalOverheat", 0)
			if shootEvent then shootEvent:FireServer(target.Position, { target }) end
		end)
	end
end)

local DragonGunModule = {}
function DragonGunModule.UpdateVisual(state)
	local active = (state == true)
	local w = FloatingWidget.GetWidget("DragonM1Widget")
	if w then w:SetState(active); w:SetLabel(active and "M1: ON" or "M1: OFF") end
end
function DragonGunModule.SetEnabled(state)
	local active = (state == true)
	_G.DarlingX_DragonM1Enabled = active
	_G.G_DragonGunM1 = active
	MMHub.Settings.Combat.DragonGunM1 = active
	DragonGunModule.UpdateVisual(active)
end
function DragonGunModule.SetWidgetVisible(state)
	FloatingWidget.SetWidgetVisible("DragonM1Widget", state == true)
end

_G.DarlingX_SanguineBoost = false
local SanguineCooldown = false
local function doSanguineImpulse()
	local lp = Players.LocalPlayer or LocalPlayer
	local hrp = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local cam = Workspace.CurrentCamera
	local dir = (cam and cam.CFrame.LookVector) or hrp.CFrame.LookVector
	local boostVec = Vector3.new(dir.X * 180, math.max(dir.Y * 120, 28), dir.Z * 180)
	pcall(function()
		local curVel = hrp.AssemblyLinearVelocity or Vector3.zero
		hrp.AssemblyLinearVelocity = Vector3.new(boostVec.X, math.max(curVel.Y, boostVec.Y), boostVec.Z)

		local att = Instance.new("Attachment")
		att.Parent = hrp
		local lv = Instance.new("LinearVelocity")
		lv.MaxForce = 5e6
		lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		lv.VectorVelocity = boostVec
		lv.Attachment0 = att
		lv.Parent = hrp
		task.delay(0.28, function()
			if lv and lv.Parent then lv:Destroy() end
			if att and att.Parent then att:Destroy() end
		end)
	end)
end

local SanguineModule = {}
function SanguineModule.Trigger()
	if not _G.DarlingX_SanguineBoost or SanguineCooldown then return end
	SanguineCooldown = true
	doSanguineImpulse()
	local w = FloatingWidget.GetWidget("SanguineWidget")
	if w then w:SetLabel("BOOST!") end
	task.delay(0.35, function()
		if w then w:SetLabel("BOOST Z") end
		SanguineCooldown = false
	end)
end
function SanguineModule.SetEnabled(state)
	_G.DarlingX_SanguineBoost = (state == true)
	MMHub.Settings.Combat.SanguineBoost = _G.DarlingX_SanguineBoost
	FloatingWidget.SetWidgetVisible("SanguineWidget", _G.DarlingX_SanguineBoost)
end

local Camlock = {
	Enabled = false,
	Active = false,
	Keybind = "C",
	Smoothness = 0.75,
	MaxDistance = 1200,
	Target = nil,
	RenderConn = nil,
}

local function findCamlockTarget()
	local lp = Players.LocalPlayer or LocalPlayer
	local myHRP = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not myHRP then return nil, nil end
	local cam = Workspace.CurrentCamera
	local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
	local cx, cy = vp.X * 0.5, vp.Y * 0.5
	local bestP, bestPart = nil, nil
	local bestDist = math.huge

	for _, p in ipairs(Players:GetPlayers()) do
		if isEnemyPlayer(p) and isAlive(p.Character) then
			local part = p.Character:FindFirstChild("HumanoidRootPart") or p.Character:FindFirstChild("Head")
			if part then
				local wDist = (part.Position - myHRP.Position).Magnitude
				if wDist <= (Camlock.MaxDistance or 1200) then
					local sDist = wDist
					if cam then
						local sp, onScreen = cam:WorldToViewportPoint(part.Position)
						if onScreen and sp.Z > 0 then
							local dx, dy = sp.X - cx, sp.Y - cy
							sDist = math.sqrt(dx * dx + dy * dy)
						else
							sDist = wDist + 2000
						end
					end
					if sDist < bestDist then
						bestDist = sDist; bestP = p; bestPart = part
					end
				end
			end
		end
	end
	return bestP, bestPart
end

function Camlock.Unlock()
	if Camlock.RenderConn then pcall(function() Camlock.RenderConn:Disconnect() end); Camlock.RenderConn = nil end
	Camlock.Active = false
	Camlock.Target = nil
	_G.DarlingX_Camlock = false
	local w = FloatingWidget.GetWidget("CamlockWidget")
	if w then w:SetState(false); w:SetLabel("LOCK: OFF") end
	return false
end

function Camlock.Lock(tPlayer, tPart)
	if not tPlayer or not tPart then tPlayer, tPart = findCamlockTarget() end
	if not tPlayer or not tPart then return Camlock.Unlock() end
	Camlock.Target = tPlayer
	Camlock.Active = true
	_G.DarlingX_Camlock = true
	local w = FloatingWidget.GetWidget("CamlockWidget")
	if w then
		w:SetState(true)
		local n = tostring(tPlayer.DisplayName or tPlayer.Name)
		if #n > 7 then n = string.sub(n, 1, 6) .. ".." end
		w:SetLabel("LOCK: " .. n)
	end
	if Camlock.RenderConn then pcall(function() Camlock.RenderConn:Disconnect() end); Camlock.RenderConn = nil end
	Camlock.RenderConn = RunService.RenderStepped:Connect(function()
		if not Camlock.Active or not _G.DarlingX_Camlock then Camlock.Unlock(); return end
		local curP = Camlock.Target
		if not curP or not curP.Character or not isAlive(curP.Character) then Camlock.Unlock(); return end
		local lp = Players.LocalPlayer or LocalPlayer
		local myHRP = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		local ePart = curP.Character:FindFirstChild("HumanoidRootPart") or curP.Character:FindFirstChild("Head")
		if not myHRP or not ePart or (ePart.Position - myHRP.Position).Magnitude > (Camlock.MaxDistance or 1200) then
			Camlock.Unlock(); return
		end
		local cam = Workspace.CurrentCamera
		if cam then
			pcall(function()
				if cam.CameraType ~= Enum.CameraType.Custom then
					cam.CameraType = Enum.CameraType.Custom
				end
				local camPos = cam.CFrame.Position
				local aimPos = ePart.Position + Vector3.new(0, 1.5, 0)
				if (aimPos - camPos).Magnitude > 0.5 then
					local targetCF = CFrame.new(camPos, aimPos)
					local sm = tonumber(Camlock.Smoothness) or 0.75
					cam.CFrame = (sm > 0 and sm < 1) and cam.CFrame:Lerp(targetCF, sm) or targetCF
				end
			end)
		end
	end)
	return true
end

function Camlock.Toggle()
	return (Camlock.Active or _G.DarlingX_Camlock) and Camlock.Unlock() or Camlock.Lock()
end

function Camlock.SetEnabled(state)
	Camlock.Enabled = (state == true)
	MMHub.Settings.Combat.Camlock = Camlock.Enabled
	FloatingWidget.SetWidgetVisible("CamlockWidget", Camlock.Enabled)
	Camlock.Unlock()
end

UserInputService.InputBegan:Connect(function(input, gpe)
	if gpe then return end
	if input.KeyCode == Enum.KeyCode.G and _G.DarlingX_DragonM1Enabled then
		DragonGunModule.SetEnabled(not _G.G_DragonGunM1)
	elseif input.KeyCode == Enum.KeyCode.Z and _G.DarlingX_SanguineBoost then
		SanguineModule.Trigger()
	elseif input.KeyCode == Enum.KeyCode.C and Camlock.Enabled then
		Camlock.Toggle()
	end
end)

FloatingWidget.create({
	Id = "CamlockWidget",
	Label = "LOCK: OFF",
	Type = "Toggle",
	Default = false,
	Visible = false,
	Position = UDim2.new(0.84, 0, 0.44, 0),
	AccentColor = Color3.fromRGB(45, 210, 115),
	Callback = function(state)
		if state then Camlock.Lock() else Camlock.Unlock() end
	end,
})

FloatingWidget.create({
	Id = "DragonM1Widget",
	Label = "M1: OFF",
	Type = "Toggle",
	Default = false,
	Visible = false,
	Position = UDim2.new(0.84, 0, 0.52, 0),
	AccentColor = Color3.fromRGB(130, 175, 255),
	Callback = function(state)
		DragonGunModule.SetEnabled(state)
	end,
})

FloatingWidget.create({
	Id = "SanguineWidget",
	Label = "BOOST Z",
	Type = "Action",
	Default = false,
	Visible = false,
	Position = UDim2.new(0.84, 0, 0.60, 0),
	AccentColor = Color3.fromRGB(165, 95, 255),
	Callback = function()
		SanguineModule.Trigger()
	end,
})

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
			if fovGrad then fovGrad.Rotation = (os.clock() * 90) % 360 end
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
			if not onScreen or sPos.Z <= 0 then tracerFrame.Visible = false; return end
			local vp = cam.ViewportSize
			local fromPos = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
			if cfg.Origin == "Bottom" then fromPos = Vector2.new(vp.X * 0.5, vp.Y - 12)
			elseif cfg.Origin == "Mouse" and not UserInputService.TouchEnabled then fromPos = UserInputService:GetMouseLocation()
			elseif cfg.Origin == "Player" then
				local lpHRP = LocalPlayer and LocalPlayer.Character and getHRP(LocalPlayer.Character)
				if lpHRP then
					local pPos, pVis = cam:WorldToViewportPoint(lpHRP.Position)
					if pVis and pPos.Z > 0 then fromPos = Vector2.new(pPos.X, pPos.Y) end
				end
			end
			local toPos = Vector2.new(sPos.X, sPos.Y)
			local delta = toPos - fromPos
			tracerFrame.Size = UDim2.fromOffset(delta.Magnitude, tonumber(cfg.Thickness) or 2)
			tracerFrame.Position = UDim2.fromOffset((fromPos.X + toPos.X) * 0.5, (fromPos.Y + toPos.Y) * 0.5)
			tracerFrame.Rotation = math.deg(math.atan2(delta.Y, delta.X))
			tracerFrame.BackgroundColor3 = cfg.Rainbow and Color3.fromHSV((os.clock() * 0.5) % 1, 0.85, 1) or cfg.Color
			tracerFrame.Visible = true
		end)
	end
end

-- ============================================================================
-- M_M HUB UI (TOUCH-FRIENDLY + FLOATING REOPEN PILL)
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
			dragging = true; dragStart = input.Position; startPos = mainFrame.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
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

hideBtn.Activated:Connect(function() mainFrame.Visible = false; reopenPill.Visible = true end)
reopenPill.Activated:Connect(function() mainFrame.Visible = true; reopenPill.Visible = false end)

local body = Instance.new("Frame")
body.Name = "Body"
body.Size = UDim2.new(1, 0, 1, -44)
body.Position = UDim2.fromOffset(0, 44)
body.BackgroundTransparency = 1
body.Parent = mainFrame

local dock = Instance.new("ScrollingFrame")
dock.Size = UDim2.fromOffset(104, 236)
dock.Position = UDim2.fromOffset(8, 2)
dock.BackgroundColor3 = Color3.fromRGB(20, 24, 36)
dock.BackgroundTransparency = 0.35
dock.BorderSizePixel = 0
dock.ScrollBarThickness = 2
dock.CanvasSize = UDim2.fromOffset(0, 0)
dock.AutomaticCanvasSize = Enum.AutomaticSize.Y
dock.Parent = body
Instance.new("UICorner", dock).CornerRadius = UDim.new(0, 10)
Instance.new("UIListLayout", dock).Padding = UDim.new(0, 6)
local dPad = Instance.new("UIPadding", dock)
dPad.PaddingTop = UDim.new(0, 8); dPad.PaddingBottom = UDim.new(0, 8); dPad.PaddingLeft = UDim.new(0, 6); dPad.PaddingRight = UDim.new(0, 6)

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
	p.PaddingTop = UDim.new(0, 8); p.PaddingBottom = UDim.new(0, 8); p.PaddingLeft = UDim.new(0, 8); p.PaddingRight = UDim.new(0, 8)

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

	local function setVisual(newState)
		state = (newState == true)
		pill.BackgroundColor3 = state and Color3.fromRGB(85, 145, 255) or Color3.fromRGB(55, 62, 82)
		knob.Position = state and UDim2.fromOffset(20, 2) or UDim2.fromOffset(2, 2)
	end

	row.Activated:Connect(function()
		setVisual(not state)
		if callback then callback(state) end
	end)
	return { setState = setVisual }
end

local function addButton(card, text, callback)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 32)
	btn.BackgroundColor3 = Color3.fromRGB(45, 56, 82)
	btn.BackgroundTransparency = 0.15
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(240, 245, 255)
	btn.TextSize = 12
	btn.Font = Enum.Font.GothamBold
	btn.Parent = card
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
	btn.Activated:Connect(function() if callback then callback() end end)
end

local function addChoice(card, labelText, options, default, callback)
	local idx = 1
	for i, opt in ipairs(options) do if opt == default then idx = i; break end end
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

	local function setValue(newVal)
		val = math.clamp(tonumber(newVal) or minVal, minVal, maxVal)
		local rel = (maxVal > minVal) and ((val - minVal) / (maxVal - minVal)) or 0
		fill.Size = UDim2.new(rel, 0, 1, 0)
		lbl.Text = string.format("%s: %s", labelText, tostring(math.floor(val)))
	end

	bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true; updateFromX(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			updateFromX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
	end)
	return { setValue = setValue }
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
local espPage = addTab("ESP")
local combatPage = addTab("Combat")
local tweaksPage = addTab("Tweaks")
local mobPage = addTab("Mobility")

local cAim = createCard(aimPage, "M_M HUB Aimbot")
addToggle(cAim, "Player Aimbot", false, function(v)
	MMHub.Settings.Aim.EnabledPlayer = v; Core.PlayerAimEnabled = v
	if v then Core.startLoop() else Core.stopLoop() end
end)
addToggle(cAim, "NPC Aimbot", false, function(v)
	MMHub.Settings.Aim.EnabledNPC = v; Core.NPCAimEnabled = v
	if v then Core.startLoop() else Core.stopLoop() end
end)
addToggle(cAim, "Team Check", false, function(v)
	MMHub.Settings.Aim.TeamCheck = v; Core.TeamCheck = v
end)
addChoice(cAim, "Aim Mode", { "360", "FOV", "180" }, "360", function(v) MMHub.Settings.Aim.Mode = v end)
addChoice(cAim, "Hitbox", { "Head", "HumanoidRootPart" }, "Head", function(v) MMHub.Settings.Aim.Hitbox = v; Core.TargetHitbox = v end)
addSlider(cAim, "Max Range", 50, 2500, 1000, function(v) MMHub.Settings.Aim.MaxRange = v; Core.MaxRange = v end)

local cVis = createCard(visPage, "Mobile FOV & Tracers")
addToggle(cVis, "FOV Circle", false, function(v) setFOVVisible(v) end)
addSlider(cVis, "FOV Radius", 40, 450, 170, function(v) MMHub.Settings.FOV.Radius = v end)
addToggle(cVis, "2D Tracers", false, function(v) setTracersVisible(v) end)
addChoice(cVis, "Tracer Origin", { "Center", "Bottom", "Player" }, "Center", function(v) MMHub.Settings.Tracers.Origin = v end)

local cEspMain = createCard(espPage, "PvP ESP")
addToggle(cEspMain, "Enable ESP", false, function(v) ESP.toggle(v) end)
addChoice(cEspMain, "ESP Style", { "2D Boxes", "Overhead Billboard" }, ESP.Style, function(v) ESP.Style = v; MMHub.Settings.ESP.Style = v end)
addToggle(cEspMain, "Chams Highlight", ESP.Chams, function(v) ESP.Chams = v; MMHub.Settings.ESP.Chams = v end)
addToggle(cEspMain, "ESP Tracers", ESP.Tracers, function(v) ESP.Tracers = v; MMHub.Settings.ESP.Tracers = v end)

local cEspInfo = createCard(espPage, "ESP Details")
addToggle(cEspInfo, "Boxes", ESP.Boxes, function(v) ESP.Boxes = v; MMHub.Settings.ESP.Boxes = v end)
addToggle(cEspInfo, "Names & Level", ESP.Names, function(v) ESP.Names = v; MMHub.Settings.ESP.Names = v end)
addToggle(cEspInfo, "Health", ESP.Health, function(v) ESP.Health = v; MMHub.Settings.ESP.Health = v end)
addToggle(cEspInfo, "Distance", ESP.Distance, function(v) ESP.Distance = v; MMHub.Settings.ESP.Distance = v end)
addToggle(cEspInfo, "Fruit & Bounty", ESP.Fruit, function(v) ESP.Fruit = v; ESP.Bounty = v; MMHub.Settings.ESP.Fruit = v; MMHub.Settings.ESP.Bounty = v end)
addToggle(cEspInfo, "Held Tool", ESP.Tool, function(v) ESP.Tool = v; MMHub.Settings.ESP.Tool = v end)
addToggle(cEspInfo, "PvP Status", ESP.PvPStatus, function(v) ESP.PvPStatus = v; MMHub.Settings.ESP.PvPStatus = v end)

local cCombatPassives = createCard(combatPage, "Auto Combat Passives")
addToggle(cCombatPassives, "Auto Buso Haki", false, function(v) AutoCombat.SetAutoBuso(v) end)
addToggle(cCombatPassives, "Auto Race V3", false, function(v) AutoCombat.SetAutoV3(v) end)
addToggle(cCombatPassives, "Auto Race V4", false, function(v) AutoCombat.SetAutoV4(v) end)

local cCombatActions = createCard(combatPage, "Combat Actions & Widgets")
addToggle(cCombatActions, "Fast Attack", false, function(v) FastAttack.SetEnabled(v) end)
addToggle(cCombatActions, "Dragon Gun M1 [G]", false, function(v)
	DragonGunModule.SetWidgetVisible(v)
	DragonGunModule.SetEnabled(v)
end)
addToggle(cCombatActions, "Sanguine Boost [Z]", false, function(v)
	SanguineModule.SetEnabled(v)
end)
addToggle(cCombatActions, "Camlock Widget [C]", false, function(v)
	Camlock.SetEnabled(v)
end)
addSlider(cCombatActions, "Camlock Smoothness", 1, 100, 75, function(v)
	Camlock.Smoothness = math.clamp(v / 100, 0.05, 1)
end)

local cTweaks = createCard(tweaksPage, "Client Tweaks & FFlags")
local fflagsToggleUi = addToggle(cTweaks, "FFlags FPS Boost", false, function(v) ClientTweaks.SetFFlags1(v) end)
local noAnimToggleUi = addToggle(cTweaks, "No Animations", false, function(v) ClientTweaks.SetNoAnimations(v) end)
ClientTweaks.OnStateChanged = function(ffState, animState)
	if fflagsToggleUi and fflagsToggleUi.setState then fflagsToggleUi.setState(ffState) end
	if noAnimToggleUi and noAnimToggleUi.setState then noAnimToggleUi.setState(animState) end
end
addButton(cTweaks, "Reset All Tweaks", function() ClientTweaks.ResetAll() end)

local cMobSpeed = createCard(mobPage, "WalkSpeed & Dash Distance")
local wsToggleUi = addToggle(cMobSpeed, "WalkSpeed", false, function(v) MovementEngine.SetWalkSpeed(v, MovementEngine.WalkSpeedValue) end)
local wsSliderUi = addSlider(cMobSpeed, "WalkSpeed Value", 16, 400, MovementEngine.WalkSpeedValue, function(v) MovementEngine.SetWalkSpeedValue(v) end)
local dashToggleUi = addToggle(cMobSpeed, "Dash Distance", false, function(v) MovementEngine.SetDashLength(v, MovementEngine.DashLengthValue) end)
local dashSliderUi = addSlider(cMobSpeed, "Dash Distance Value", 1, 150, MovementEngine.DashLengthValue, function(v) MovementEngine.SetDashDistance(v) end)

local cMobJump = createCard(mobPage, "Jump Power & Infinite Jump")
local sjToggleUi = addToggle(cMobJump, "Jump Power", false, function(v) MovementEngine.SetSuperJump(v, MovementEngine.SuperJumpPower) end)
local sjSliderUi = addSlider(cMobJump, "Jump Power Value", 50, 350, MovementEngine.SuperJumpPower, function(v) MovementEngine.SetSuperJumpPower(v) end)
addButton(cMobJump, "Do Super Jump", function() MovementEngine.DoSuperJump() end)
local infJumpToggleUi = addToggle(cMobJump, "Infinite Jump", false, function(v) MovementEngine.SetInfiniteJump(v) end)
local noclipToggleUi = addToggle(cMobJump, "Noclip", false, function(v) MovementEngine.SetNoclip(v) end)
local waterToggleUi = addToggle(cMobJump, "Walk On Water", false, function(v) MovementEngine.SetWalkOnWater(v) end)
local lavaToggleUi = addToggle(cMobJump, "Anti-Lava", false, function(v) MovementEngine.SetAntiLava(v) end)
addButton(cMobJump, "Reset All Mobility", function() MovementEngine.ResetAll() end)

MovementEngine.OnStateChanged = function(m)
	if wsToggleUi and wsToggleUi.setState then wsToggleUi.setState(m.WalkSpeedEnabled) end
	if wsSliderUi and wsSliderUi.setValue then wsSliderUi.setValue(m.WalkSpeedValue) end
	if dashToggleUi and dashToggleUi.setState then dashToggleUi.setState(m.DashLengthEnabled) end
	if dashSliderUi and dashSliderUi.setValue then dashSliderUi.setValue(m.DashLengthValue) end
	if sjToggleUi and sjToggleUi.setState then sjToggleUi.setState(m.SuperJumpEnabled) end
	if sjSliderUi and sjSliderUi.setValue then sjSliderUi.setValue(m.SuperJumpPower) end
	if infJumpToggleUi and infJumpToggleUi.setState then infJumpToggleUi.setState(m.InfiniteJumpEnabled) end
	if noclipToggleUi and noclipToggleUi.setState then noclipToggleUi.setState(m.NoclipEnabled) end
	if waterToggleUi and waterToggleUi.setState then waterToggleUi.setState(m.WalkOnWaterEnabled) end
	if lavaToggleUi and lavaToggleUi.setState then lavaToggleUi.setState(m.AntiLavaEnabled) end
end

selectTab("Aimbot")

--!nocheck
--[[ ETHEREAL HUB | Mobile-Optimised Glass UI + Live Wallpapers + Aimbot + Buddy Sword X + ESP + Client Tweaks + Soru + Movement + Widgets + Auto Save + Smart Macro + Auto Buso + Auto Ken + Auto V3 + Auto V4 ]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local Stats = game:GetService("Stats")
local VirtualInputManager = nil
pcall(function() VirtualInputManager = game:GetService("VirtualInputManager") end)

local APP_TITLE = "ETHEREAL HUB"
local APP_VERSION = "v4.8"
local APP_AUTHOR = "ETHEREAL HUB"
local DEFAULT_WALLPAPER_ID = "rbxassetid://103674761222554"
local DEFAULT_LOGO_ID = "rbxassetid://133155251609559"
local FONT_ORDER = { "Gotham", "GothamBold", "GothamBlack", "SourceSans", "Code" }
local CONFIG_FOLDER = "EtherealHub_Configs"
local CONFIG_FILE = CONFIG_FOLDER .. "/autosave_config.json"

local lp = Players.LocalPlayer
local camera = Workspace.CurrentCamera
local parentGui = nil
pcall(function() if gethui then parentGui = gethui() end end)
if not parentGui then pcall(function() parentGui = CoreGui end) end
if not parentGui and lp then pcall(function() parentGui = lp:WaitForChild("PlayerGui", 5) end) end

-- Clean up previous instances safely
pcall(function()
	local target = parentGui or (lp and lp:FindFirstChild("PlayerGui"))
	if target then
		for _, old in ipairs(target:GetChildren()) do
			if old.Name:find("EtherealHub") or old.Name:find("ETHEREAL_HUB") or old.Name:find("MMHub") or old.Name:find("M_M_HUB") or old.Name:find("DarlingX") or old.Name == "DarlingHub_FOV" or old.Name == "DarlingHub_Tracers_Overlay" or old.Name == "DarlingPvPESPOverlay" or old.Name == "DarlingFloatingWidgets" or old.Name == "DarlingMacroWidget" or old.Name == "SuperJumpWidget" or old.Name == "CamlockWidget" or old.Name == "DragonM1Widget" or old.Name == "SanguineWidget" then
				pcall(function() old:Destroy() end)
			end
		end
	end
end)

local State = {
	Running = true,
	FontName = "Gotham",
	Font = Enum.Font.Gotham,
	ThemeName = "Cyan",
	Accent = Color3.fromRGB(6, 182, 212),
	Rainbow = false,
	RainbowSpeed = 0.4,
	BgIdx = 1,
	LiveWallpaperMode = "Drift",
	LiveWallpaperSpeed = 1.0,
	RainEnabled = false,
	MaxRainDrops = 8,
	RainPoolCapacity = 16,
	IntroCompleted = false,
	UiReady = false,
	UiOpened = false,
	SuspendSave = false,
	AutoSaveEnabled = true,
	ShowFPS = false,
}

local ActiveConnections = {}
local Controls = {}

local function trackConn(conn)
	if conn then table.insert(ActiveConnections, conn) end
	return conn
end

local function ConnectButton(button, callback)
	if not button then return end
	pcall(function() button.Active = true; button.Selectable = true end)
	local lastActivation = 0
	local touchStartPos = nil
	local function activate()
		if not State.Running then return end
		local now = os.clock()
		if now - lastActivation < 0.18 then return end
		lastActivation = now
		if callback then
			task.spawn(function()
				local ok, err = pcall(callback)
				if not ok then warn("[ETHEREAL HUB] Callback error: " .. tostring(err)) end
			end)
		end
	end
	pcall(function() button.Activated:Connect(activate) end)
	pcall(function() button.MouseButton1Click:Connect(activate) end)
	pcall(function() button.TouchTap:Connect(activate) end)
	pcall(function()
		button.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				touchStartPos = input.Position
			end
		end)
		button.InputEnded:Connect(function(input)
			if (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) and touchStartPos then
				local dist = (input.Position - touchStartPos).Magnitude
				touchStartPos = nil
				if dist < 20 then activate() end
			end
		end)
	end)
end

-- ============================================================
-- DYNAMIC THEME SYSTEM
-- ============================================================
local THEMES = {
	Purple = Color3.fromRGB(138, 43, 226),
	Blue = Color3.fromRGB(59, 130, 246),
	Pink = Color3.fromRGB(236, 72, 153),
	Green = Color3.fromRGB(16, 185, 129),
	Yellow = Color3.fromRGB(234, 179, 8),
	Orange = Color3.fromRGB(249, 115, 22),
	Red = Color3.fromRGB(239, 68, 68),
	Cyan = Color3.fromRGB(6, 182, 212),
	White = Color3.fromRGB(255, 255, 255),
	Rainbow = Color3.fromRGB(138, 43, 226),
}
local THEME_ORDER = { "Purple", "Blue", "Pink", "Green", "Yellow", "Orange", "Red", "Cyan", "White", "Rainbow" }

local ThemeRegistry = {
	Strokes = {},
	Texts = {},
	Fills = {},
	Toggles = {},
	TriggerSave = nil,
}

local function SetActiveToggle(toggle, active)
	if not toggle then return end
	if active then
		ThemeRegistry.Toggles[toggle] = true
		toggle.BackgroundColor3 = State.Accent
	else
		ThemeRegistry.Toggles[toggle] = nil
		toggle.BackgroundColor3 = Color3.fromRGB(30, 32, 46)
	end
end

local function UpdateThemeColors()
	for i = #ThemeRegistry.Strokes, 1, -1 do
		local s = ThemeRegistry.Strokes[i]
		if s and s.Parent then s.Color = State.Accent else table.remove(ThemeRegistry.Strokes, i) end
	end
	for i = #ThemeRegistry.Texts, 1, -1 do
		local l = ThemeRegistry.Texts[i]
		if l and l.Parent then l.TextColor3 = State.Accent else table.remove(ThemeRegistry.Texts, i) end
	end
	for i = #ThemeRegistry.Fills, 1, -1 do
		local f = ThemeRegistry.Fills[i]
		if f and f.Parent then f.BackgroundColor3 = State.Accent else table.remove(ThemeRegistry.Fills, i) end
	end
	for t in pairs(ThemeRegistry.Toggles) do
		if t and t.Parent then t.BackgroundColor3 = State.Accent else ThemeRegistry.Toggles[t] = nil end
	end
end

local function RegisterThemeStroke(stroke)
	table.insert(ThemeRegistry.Strokes, stroke)
	stroke.Color = State.Accent
end

local function RegisterThemeText(label)
	table.insert(ThemeRegistry.Texts, label)
	label.TextColor3 = State.Accent
	label.Font = State.Font
end

local function RegisterThemeFill(frame)
	table.insert(ThemeRegistry.Fills, frame)
	frame.BackgroundColor3 = State.Accent
end

local function ApplyFont(name)
	State.FontName = name
	State.Font = Enum.Font[name] or Enum.Font.Gotham
	for i = #ThemeRegistry.Texts, 1, -1 do
		local l = ThemeRegistry.Texts[i]
		if l and l.Parent then l.Font = State.Font else table.remove(ThemeRegistry.Texts, i) end
	end
end

local function ApplyTheme(name)
	if not THEMES[name] then return end
	State.ThemeName = name
	State.Rainbow = (name == "Rainbow")
	if not State.Rainbow then
		State.Accent = THEMES[name]
		UpdateThemeColors()
	end
	if ThemeRegistry.TriggerSave then ThemeRegistry.TriggerSave() end
end

local function ResetTheme()
	ApplyTheme("Cyan")
end

-- ============================================================
-- MOVEMENT ENGINE MODULE
-- ============================================================
local MovementEngine = (function()
	local Engine = {
		WalkSpeedEnabled = false, WalkSpeedValue = 150,
		DashLengthEnabled = false, DashLengthValue = 30,
		SuperJumpEnabled = false, SuperJumpPower = 216,
		InfiniteJumpEnabled = false, NoclipEnabled = false,
		WalkOnWaterEnabled = false, AntiLavaEnabled = false,
		FlyEnabled = false, FlySpeed = 70,
		SteppedConn = nil, JumpRequestConn = nil, WaterConn = nil, AntiLavaConn = nil,
		FlyConn = nil, FlyInputBeganConn = nil, FlyInputEndedConn = nil,
		FlyKeys = { W = false, A = false, S = false, D = false, Space = false, LeftShift = false },
		FlyBodyVelocity = nil, FlyBodyGyro = nil, DashThread = nil, WaterPlatform = nil,
	}

	local function getChar()
		local char = lp and lp.Character
		if not char then return nil, nil, nil end
		return char, char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart")
	end

	local function syncStepped()
		local need = State.Running and (Engine.WalkSpeedEnabled or Engine.NoclipEnabled)
		if need and not Engine.SteppedConn then
			Engine.SteppedConn = RunService.Stepped:Connect(function()
				if not State.Running then return end
				local char, hum, hrp = getChar()
				if not char or not hum or not hrp or hum.Health <= 0 then return end
				if Engine.WalkSpeedEnabled and hum.MoveDirection.Magnitude > 0 then
					local spd = Engine.WalkSpeedValue or 150
					hum.WalkSpeed = spd
					hrp.AssemblyLinearVelocity = Vector3.new(hum.MoveDirection.X * spd, hrp.AssemblyLinearVelocity.Y, hum.MoveDirection.Z * spd)
				end
				if Engine.NoclipEnabled then
					for _, part in ipairs(char:GetDescendants()) do
						if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
					end
				end
			end)
		elseif not need and Engine.SteppedConn then
			pcall(function() Engine.SteppedConn:Disconnect() end)
			Engine.SteppedConn = nil
		end
	end

	function Engine.SetWalkSpeed(enabled, value)
		Engine.WalkSpeedEnabled = (enabled == true)
		if value then Engine.WalkSpeedValue = tonumber(value) or 150 end
		_G.DarlingX_CustomWalkSpeed = Engine.WalkSpeedEnabled
		_G.DarlingX_WalkSpeedVal = Engine.WalkSpeedValue
		if not Engine.WalkSpeedEnabled then
			pcall(function() local _, hum = getChar(); if hum then hum.WalkSpeed = 16 end end)
		end
		syncStepped()
	end

	function Engine.SetWalkSpeedValue(val)
		Engine.WalkSpeedValue = tonumber(val) or 150
		_G.DarlingX_WalkSpeedVal = Engine.WalkSpeedValue
	end

	function Engine.SetDashLength(enabled, value)
		Engine.DashLengthEnabled = (enabled == true)
		if value then Engine.DashLengthValue = tonumber(value) or 30 end
		_G.DarlingX_DashLengthEnabled = Engine.DashLengthEnabled
		_G.DarlingX_DashLength = Engine.DashLengthValue
		if Engine.DashThread then pcall(task.cancel, Engine.DashThread); Engine.DashThread = nil end
		if Engine.DashLengthEnabled and State.Running then
			Engine.DashThread = task.spawn(function()
				while State.Running and Engine.DashLengthEnabled do
					local char = lp and lp.Character
					if char then
						local tLen = Engine.DashLengthValue or 30
						if char:GetAttribute("DashLength") ~= tLen then
							pcall(function() char:SetAttribute("DashLength", tLen); char:SetAttribute("DashLengthAir", tLen) end)
						end
					end
					task.wait(0.25)
				end
				Engine.DashThread = nil
			end)
		else
			pcall(function()
				local char = lp and lp.Character
				if char then char:SetAttribute("DashLength", 1); char:SetAttribute("DashLengthAir", 1) end
			end)
		end
	end

	function Engine.DoSuperJump()
		if not State.Running then return end
		local char, hum, hrp = getChar()
		if not char or not hum or not hrp or hum.Health <= 0 then return end
		pcall(function()
			hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
			hum.Jump = true
			local existing = hrp:FindFirstChild("DarlingSuperJump")
			if existing then existing:Destroy() end
			local power = Engine.SuperJumpPower or 216
			local bv = Instance.new("BodyVelocity")
			bv.Name = "DarlingSuperJump"
			bv.MaxForce = Vector3.new(0, 1e7, 0)
			bv.Velocity = Vector3.new(0, power, 0)
			bv.Parent = hrp
			hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, power, hrp.AssemblyLinearVelocity.Z)
			task.delay(0.18, function() if bv and bv.Parent then pcall(function() bv:Destroy() end) end end)
		end)
	end

	function Engine.SetSuperJump(enabled, power)
		Engine.SuperJumpEnabled = (enabled == true)
		if power then Engine.SuperJumpPower = tonumber(power) or 216 end
		_G.DarlingX_SuperJump = Engine.SuperJumpEnabled
		_G.DarlingX_SuperJumpPower = Engine.SuperJumpPower
		local ew = _G.DarlingX_ExtraWidgets
		if ew and ew.SetSuperJumpWidgetVisible then pcall(ew.SetSuperJumpWidgetVisible, Engine.SuperJumpEnabled) end
	end

	function Engine.SetSuperJumpPower(power)
		Engine.SuperJumpPower = tonumber(power) or 216
		_G.DarlingX_SuperJumpPower = Engine.SuperJumpPower
	end

	function Engine.SetInfiniteJump(enabled)
		Engine.InfiniteJumpEnabled = (enabled == true)
		_G.DarlingX_InfJump = Engine.InfiniteJumpEnabled
		if Engine.InfiniteJumpEnabled and State.Running and not Engine.JumpRequestConn then
			Engine.JumpRequestConn = UserInputService.JumpRequest:Connect(function()
				if not State.Running or not Engine.InfiniteJumpEnabled then return end
				local _, hum = getChar()
				if hum and hum.Health > 0 then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end) end
			end)
		elseif (not Engine.InfiniteJumpEnabled or not State.Running) and Engine.JumpRequestConn then
			pcall(function() Engine.JumpRequestConn:Disconnect() end)
			Engine.JumpRequestConn = nil
		end
	end

	function Engine.SetNoclip(enabled)
		Engine.NoclipEnabled = (enabled == true)
		_G.DarlingX_Noclip = Engine.NoclipEnabled
		syncStepped()
	end

	local function getWaterPlatform()
		if Engine.WaterPlatform and Engine.WaterPlatform.Parent then return Engine.WaterPlatform end
		local plat = Instance.new("Part")
		plat.Name = "DarlingWaterPlatform"
		plat.Size = Vector3.new(200, 1, 200)
		plat.Transparency = 1; plat.Anchored = true; plat.CanCollide = false; plat.CanTouch = false; plat.CanQuery = false; plat.CastShadow = false
		plat.Parent = Workspace
		Engine.WaterPlatform = plat
		return plat
	end

	function Engine.SetWalkOnWater(enabled)
		Engine.WalkOnWaterEnabled = (enabled == true)
		_G.DarlingX_WalkOnWater = Engine.WalkOnWaterEnabled
		if Engine.WalkOnWaterEnabled and State.Running and not Engine.WaterConn then
			Engine.WaterConn = RunService.Heartbeat:Connect(function()
				if not State.Running or not Engine.WalkOnWaterEnabled then return end
				local _, _, hrp = getChar()
				local plat = getWaterPlatform()
				if hrp and plat then
					plat.Position = Vector3.new(hrp.Position.X, 8.8, hrp.Position.Z)
					plat.CanCollide = (hrp.Position.Y >= 8.5)
				elseif plat then
					plat.CanCollide = false
				end
			end)
		elseif (not Engine.WalkOnWaterEnabled or not State.Running) and Engine.WaterConn then
			pcall(function() Engine.WaterConn:Disconnect() end); Engine.WaterConn = nil
			if Engine.WaterPlatform then pcall(function() Engine.WaterPlatform:Destroy() end); Engine.WaterPlatform = nil end
		end
	end

	function Engine.SetAntiLava(enabled)
		Engine.AntiLavaEnabled = (enabled == true)
		_G.DarlingX_AntiLava = Engine.AntiLavaEnabled
		if Engine.AntiLavaEnabled and State.Running then
			if not Engine.AntiLavaConn then
				local timer = 0
				Engine.AntiLavaConn = RunService.Stepped:Connect(function(_, dt)
					timer += dt
					if timer < 0.25 then return end
					timer = 0
					if not State.Running or not Engine.AntiLavaEnabled then return end
					pcall(function()
						local char = lp and lp.Character
						if char then
							for _, part in ipairs(char:GetDescendants()) do
								if part:IsA("BasePart") and not ({ HumanoidRootPart = true, Torso = true, UpperTorso = true, LowerTorso = true, Head = true })[part.Name] then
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
			if Engine.AntiLavaConn then pcall(function() Engine.AntiLavaConn:Disconnect() end); Engine.AntiLavaConn = nil end
			pcall(function()
				local char = lp and lp.Character
				if char then for _, part in ipairs(char:GetDescendants()) do if part:IsA("BasePart") then part.CanTouch = true end end end
			end)
		end
	end

	local function updateFly()
		if not State.Running or not Engine.FlyEnabled then return end
		local char, hum, hrp = getChar()
		if not char or not hum or not hrp or hum.Health <= 0 or not Engine.FlyBodyVelocity or not Engine.FlyBodyGyro then return end
		local cam = Workspace.CurrentCamera
		if not cam then return end
		Engine.FlyBodyGyro.CFrame = cam.CFrame
		local moveDir = Vector3.zero
		local camCF = cam.CFrame
		local m = hum.MoveDirection
		if m.Magnitude > 0 then
			moveDir += (camCF.LookVector * m:Dot(camCF.LookVector) + camCF.RightVector * m:Dot(camCF.RightVector))
		end
		local k = Engine.FlyKeys
		if k.W then moveDir += camCF.LookVector end
		if k.S then moveDir -= camCF.LookVector end
		if k.A then moveDir -= camCF.RightVector end
		if k.D then moveDir += camCF.RightVector end
		if k.Space then moveDir += Vector3.yAxis end
		if k.LeftShift then moveDir -= Vector3.yAxis end
		Engine.FlyBodyVelocity.Velocity = (moveDir.Magnitude > 0) and (moveDir.Unit * (Engine.FlySpeed or 70)) or Vector3.zero
	end

	function Engine.SetFly(enabled, speed)
		Engine.FlyEnabled = (enabled == true)
		if speed then Engine.FlySpeed = tonumber(speed) or 70 end
		_G.DarlingX_Fly = Engine.FlyEnabled
		_G.DarlingX_FlySpeed = Engine.FlySpeed
		if Engine.FlyEnabled and State.Running then
			local char, hum, hrp = getChar()
			if not char or not hum or not hrp then return end
			if not Engine.FlyBodyVelocity or not Engine.FlyBodyVelocity.Parent then
				local bv = Instance.new("BodyVelocity")
				bv.Name = "DarlingFlyVelocity"; bv.MaxForce = Vector3.one * 1e6; bv.Velocity = Vector3.zero; bv.Parent = hrp
				Engine.FlyBodyVelocity = bv
			end
			if not Engine.FlyBodyGyro or not Engine.FlyBodyGyro.Parent then
				local bg = Instance.new("BodyGyro")
				bg.Name = "DarlingFlyGyro"; bg.MaxTorque = Vector3.one * 1e6; bg.P = 10000; bg.Parent = hrp
				Engine.FlyBodyGyro = bg
			end
			hum.PlatformStand = true
			if not Engine.FlyInputBeganConn then
				Engine.FlyInputBeganConn = UserInputService.InputBegan:Connect(function(inp)
					if Engine.FlyKeys[inp.KeyCode.Name] ~= nil then Engine.FlyKeys[inp.KeyCode.Name] = true end
				end)
			end
			if not Engine.FlyInputEndedConn then
				Engine.FlyInputEndedConn = UserInputService.InputEnded:Connect(function(inp)
					if Engine.FlyKeys[inp.KeyCode.Name] ~= nil then Engine.FlyKeys[inp.KeyCode.Name] = false end
				end)
			end
			if not Engine.FlyConn then Engine.FlyConn = RunService.Stepped:Connect(updateFly) end
		else
			for _, conn in ipairs({ Engine.FlyConn, Engine.FlyInputBeganConn, Engine.FlyInputEndedConn }) do
				if conn then pcall(function() conn:Disconnect() end) end
			end
			Engine.FlyConn, Engine.FlyInputBeganConn, Engine.FlyInputEndedConn = nil, nil, nil
			for k in pairs(Engine.FlyKeys) do Engine.FlyKeys[k] = false end
			if Engine.FlyBodyVelocity then pcall(function() Engine.FlyBodyVelocity:Destroy() end); Engine.FlyBodyVelocity = nil end
			if Engine.FlyBodyGyro then pcall(function() Engine.FlyBodyGyro:Destroy() end); Engine.FlyBodyGyro = nil end
			local _, hum = getChar()
			if hum then hum.PlatformStand = false; hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true); hum:ChangeState(Enum.HumanoidStateType.Running) end
		end
	end

	function Engine.SetFlySpeed(speed)
		Engine.FlySpeed = tonumber(speed) or 70
		_G.DarlingX_FlySpeed = Engine.FlySpeed
	end

	function Engine.ResetAll()
		Engine.SetWalkSpeed(false, 150); Engine.SetDashLength(false, 30); Engine.SetSuperJump(false, 216)
		Engine.SetInfiniteJump(false); Engine.SetNoclip(false); Engine.SetWalkOnWater(false)
		Engine.SetAntiLava(false); Engine.SetFly(false, 70)
		pcall(function() local _, hum = getChar(); if hum then hum.WalkSpeed = 16; hum.JumpPower = 50 end end)
	end

	return Engine
end)()

-- ============================================================
-- CLIENT TWEAKS MODULE (MOBILE SAFE)
-- ============================================================
local ClientTweaks = (function()
	local Tweaks = {
		FFlags1Enabled = false, NoAnimEnabled = false, NoCameraShakeEnabled = false, MuteBackgroundMusicEnabled = false,
		FFlagsAddedConn = nil, FFlagsThread = nil, NoAnimConn = nil, NoCameraShakeConn = nil, MusicAddedConn = nil,
		SavedSoundVolumes = {},
	}

	local function getExecFn(name)
		if typeof(rawget) == "function" and rawget(_G, name) then return _G[name] end
		if typeof(getgenv) == "function" and getgenv()[name] then return getgenv()[name] end
		return nil
	end

	local function isCharPart(obj)
		local char = lp and lp.Character
		if char and obj:IsDescendantOf(char) then return true end
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Character and obj:IsDescendantOf(p.Character) then return true end
		end
		return false
	end

	local function optimizePart(obj)
		pcall(function()
			if isCharPart(obj) then return end
			if obj:IsA("BasePart") then
				obj.Material = Enum.Material.SmoothPlastic; obj.Reflectance = 0; obj.CastShadow = false
			elseif obj:IsA("Decal") or obj:IsA("Texture") then
				obj.Transparency = 1
			elseif obj:IsA("ParticleEmitter") then
				obj.Rate = math.min(obj.Rate, 1); obj.Speed = NumberRange.new(0)
			elseif obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") or obj:IsA("Trail") or obj:IsA("Beam") then
				obj.Enabled = false
			end
		end)
	end

	local function clearAtmosphere()
		pcall(function()
			Lighting.FogStart = 0; Lighting.FogEnd = 1e5; Lighting.GlobalShadows = false
			for _, eff in ipairs(Lighting:GetDescendants()) do
				if eff:IsA("Atmosphere") then eff.Density = 0; eff.Haze = 0; eff.Glare = 0; eff.Offset = 0
				elseif eff:IsA("BlurEffect") then eff.Size = 0
				elseif eff:IsA("BloomEffect") then eff.Intensity = 0; eff.Size = 0; eff.Threshold = 1
				elseif eff:IsA("DepthOfFieldEffect") then eff.InFocusRadius = 1e5
				elseif eff:IsA("SunRaysEffect") then eff.Intensity = 0 end
			end
		end)
	end

	local function handleDebris(obj)
		if not obj:IsA("BasePart") or obj.Anchored or isCharPart(obj) then return end
		local s = obj.Size
		if s.X < 2 and s.Y < 2 and s.Z < 2 then
			pcall(function() obj.Transparency = 1; obj.CanCollide = false end)
		end
	end

	function Tweaks.SetFFlags1(state)
		local target = (state == true)
		if Tweaks.FFlags1Enabled == target then return end
		Tweaks.FFlags1Enabled = target
		if target then
			pcall(function()
				local setfps = (type(setfpscap) == "function" and setfpscap) or getExecFn("setfpscap")
				if setfps then pcall(setfps, 120) end
				local terrain = Workspace:FindFirstChildOfClass("Terrain")
				if terrain then terrain.WaterWaveSize = 0; terrain.WaterWaveSpeed = 0; terrain.WaterReflectance = 0 end
			end)
			clearAtmosphere()
			task.spawn(function()
				for i, v in ipairs(Workspace:GetDescendants()) do
					if not Tweaks.FFlags1Enabled or not State.Running then break end
					optimizePart(v); handleDebris(v)
					if i % 300 == 0 then RunService.Heartbeat:Wait() end
				end
			end)
			if not Tweaks.FFlagsAddedConn then
				Tweaks.FFlagsAddedConn = Workspace.DescendantAdded:Connect(function(v)
					if not Tweaks.FFlags1Enabled or not State.Running then return end
					task.delay(0.05, function()
						if Tweaks.FFlags1Enabled and State.Running and v and v.Parent then optimizePart(v); handleDebris(v) end
					end)
				end)
			end
			if not Tweaks.FFlagsThread then
				Tweaks.FFlagsThread = task.spawn(function()
					while Tweaks.FFlags1Enabled and State.Running do clearAtmosphere(); task.wait(3) end
					Tweaks.FFlagsThread = nil
				end)
			end
		else
			if Tweaks.FFlagsAddedConn then pcall(function() Tweaks.FFlagsAddedConn:Disconnect() end); Tweaks.FFlagsAddedConn = nil end
			if Tweaks.FFlagsThread then pcall(task.cancel, Tweaks.FFlagsThread); Tweaks.FFlagsThread = nil end
		end
	end

	local ATTACK_KW = { "attack", "slash", "punch", "m1", "combo", "hit", "tool", "ability", "skill", "bullet", "gun", "sword", "melee", "fruit" }
	local function isAttackAnim(track)
		local name = string.lower(track.Name or "")
		for _, kw in ipairs(ATTACK_KW) do if string.find(name, kw, 1, true) then return true end end
		return track.Priority == Enum.AnimationPriority.Action or track.Priority == Enum.AnimationPriority.Action2
	end

	function Tweaks.SetNoAnimations(state)
		local target = (state == true)
		if Tweaks.NoAnimEnabled == target then return end
		Tweaks.NoAnimEnabled = target
		if target and not Tweaks.NoAnimConn then
			local lastTick = 0
			Tweaks.NoAnimConn = RunService.Heartbeat:Connect(function()
				if not Tweaks.NoAnimEnabled or not State.Running then return end
				local now = os.clock()
				if now - lastTick < 0.08 then return end
				lastTick = now
				local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
				if not hum then return end
				hum.AutoRotate = true
				local animator = hum:FindFirstChildOfClass("Animator")
				if animator then
					for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do
						if not isAttackAnim(tr) then pcall(function() tr:Stop(0) end) end
					end
				end
			end)
		elseif not target and Tweaks.NoAnimConn then
			pcall(function() Tweaks.NoAnimConn:Disconnect() end); Tweaks.NoAnimConn = nil
		end
	end

	function Tweaks.SetNoCameraShake(state)
		local target = (state == true)
		if Tweaks.NoCameraShakeEnabled == target then return end
		Tweaks.NoCameraShakeEnabled = target
		_G.MMHub_NoCameraShake = target
		if target and not Tweaks.NoCameraShakeConn then
			Tweaks.NoCameraShakeConn = RunService.RenderStepped:Connect(function()
				if not Tweaks.NoCameraShakeEnabled or not State.Running then return end
				pcall(function()
					local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
					if hum and hum.CameraOffset.Magnitude > 0.01 then hum.CameraOffset = Vector3.zero end
				end)
			end)
		elseif not target and Tweaks.NoCameraShakeConn then
			pcall(function() Tweaks.NoCameraShakeConn:Disconnect() end); Tweaks.NoCameraShakeConn = nil
		end
	end

	local function muteSound(snd)
		if not snd or not snd:IsA("Sound") or isCharPart(snd) then return end
		pcall(function()
			if Tweaks.SavedSoundVolumes[snd] == nil then Tweaks.SavedSoundVolumes[snd] = snd.Volume end
			snd.Volume = 0
		end)
	end

	function Tweaks.SetMuteBackgroundMusic(state)
		local target = (state == true)
		if Tweaks.MuteBackgroundMusicEnabled == target then return end
		Tweaks.MuteBackgroundMusicEnabled = target
		_G.MMHub_MuteBackgroundMusic = target
		if target then
			for _, obj in ipairs(SoundService:GetDescendants()) do if obj:IsA("Sound") then muteSound(obj) end end
			if not Tweaks.MusicAddedConn then
				Tweaks.MusicAddedConn = game.DescendantAdded:Connect(function(obj)
					if Tweaks.MuteBackgroundMusicEnabled and State.Running and obj:IsA("Sound") then
						task.defer(function() muteSound(obj) end)
					end
				end)
			end
		else
			if Tweaks.MusicAddedConn then pcall(function() Tweaks.MusicAddedConn:Disconnect() end); Tweaks.MusicAddedConn = nil end
			for snd, prevVol in pairs(Tweaks.SavedSoundVolumes) do
				pcall(function() if snd and snd.Parent and snd:IsA("Sound") then snd.Volume = tonumber(prevVol) or 0.5 end end)
				Tweaks.SavedSoundVolumes[snd] = nil
			end
		end
	end

	function Tweaks.ResetAll()
		Tweaks.SetFFlags1(false); Tweaks.SetNoAnimations(false); Tweaks.SetNoCameraShake(false); Tweaks.SetMuteBackgroundMusic(false)
	end

	return Tweaks
end)()

-- ============================================================
-- HAKI, SORU, MACRO & FAST ATTACK CONTROLLERS
-- ============================================================
local HakiController = (function()
	local Ctrl = { AutoBusoEnabled = false, AutoKenEnabled = false, AutoV3Enabled = false, AutoV4Enabled = false, _thread = nil }
	local function pressKey(kc)
		if VirtualInputManager and kc then
			pcall(function() VirtualInputManager:SendKeyEvent(true, kc, false, game); task.wait(0.05); VirtualInputManager:SendKeyEvent(false, kc, false, game) end)
		end
	end
	local function fireRemote(rem, args)
		if not rem then return false end
		if rem:IsA("RemoteFunction") then return pcall(function() rem:InvokeServer(unpack(args)) end) end
		if rem:IsA("RemoteEvent") then return pcall(function() rem:FireServer(unpack(args)) end) end
		return false
	end
	local function syncLoop()
		local need = State.Running and (Ctrl.AutoBusoEnabled or Ctrl.AutoKenEnabled or Ctrl.AutoV3Enabled or Ctrl.AutoV4Enabled)
		if need and not Ctrl._thread then
			Ctrl._thread = task.spawn(function()
				while State.Running and (Ctrl.AutoBusoEnabled or Ctrl.AutoKenEnabled or Ctrl.AutoV3Enabled or Ctrl.AutoV4Enabled) do
					pcall(function()
						local char = lp and lp.Character
						local hum = char and char:FindFirstChildOfClass("Humanoid")
						if not char or not hum or hum.Health <= 0 then return end
						local rem = ReplicatedStorage:FindFirstChild("Remotes")
						local commE = rem and rem:FindFirstChild("CommE")
						local commF = rem and (rem:FindFirstChild("CommF_") or rem:FindFirstChild("CommF"))
						if Ctrl.AutoBusoEnabled and not (char:FindFirstChild("HasBuso") or char:GetAttribute("BusoActive")) then
							if not ((commF and fireRemote(commF, { "Buso" })) or (commE and fireRemote(commE, { "Buso" }))) then pressKey(Enum.KeyCode.J) end
						end
						if Ctrl.AutoKenEnabled and not (char:FindFirstChild("HasKen") or char:GetAttribute("KenActive")) then
							if not (commE and fireRemote(commE, { "Ken", true })) then pressKey(Enum.KeyCode.E) end
						end
						if Ctrl.AutoV3Enabled and not (char:FindFirstChild("RaceV3Active") or char:GetAttribute("RaceV3Active")) then
							if not (commE and fireRemote(commE, { "ActivateAbility" })) then pressKey(Enum.KeyCode.T) end
						end
						if Ctrl.AutoV4Enabled and not (char:FindFirstChild("RaceV4Active") or char:GetAttribute("RaceV4Active")) then
							local awk = (lp and lp:FindFirstChild("Backpack") and lp.Backpack:FindFirstChild("Awakening")) or char:FindFirstChild("Awakening")
							local awkRem = awk and awk:FindFirstChild("RemoteFunction")
							if not ((awkRem and fireRemote(awkRem, { true })) or (commE and fireRemote(commE, { "V4" }))) then pressKey(Enum.KeyCode.Y) end
						end
					end)
					task.wait(1.2)
				end
				Ctrl._thread = nil
			end)
		elseif not need and Ctrl._thread then
			if Ctrl._thread ~= coroutine.running() then pcall(task.cancel, Ctrl._thread) end
			Ctrl._thread = nil
		end
	end
	function Ctrl.SetAutoBuso(s) Ctrl.AutoBusoEnabled = (s == true); syncLoop() end
	function Ctrl.SetAutoKen(s) Ctrl.AutoKenEnabled = (s == true); syncLoop() end
	function Ctrl.SetAutoV3(s) Ctrl.AutoV3Enabled = (s == true); syncLoop() end
	function Ctrl.SetAutoV4(s) Ctrl.AutoV4Enabled = (s == true); syncLoop() end
	function Ctrl.DisableAll() Ctrl.AutoBusoEnabled, Ctrl.AutoKenEnabled, Ctrl.AutoV3Enabled, Ctrl.AutoV4Enabled = false, false, false, false; syncLoop() end
	return Ctrl
end)()

local SoruController = (function()
	local Mouse = nil
	pcall(function() Mouse = lp and lp:GetMouse() end)
	local Ctrl = {
		MasterEnabled = false, InfiniteEnabled = false, AimbotEnabled = false,
		TargetMode = "Nearest Player", SelectedPlayer = nil, MaxDistance = 2000,
		SkillComboEnabled = false, SkillWeapon = "Fruit", SkillKey = "Z", SkillDelay = 0.25,
		Hooked = false, InfiniteLoopRunning = false, CharConns = {},
	}
	local FLASH_NAMES = { "FlashStepRegular", "FlashStepDraco", "FlashStep", "Flashstep", "Soru" }
	local FLASH_IDS = { "17555632156", "18461649274", "616006778", "616010882", "5403485593", "5403491911" }

	local function isFlashstepAnim(track)
		if not track then return false end
		local name = track.Name and track.Name:lower() or ""
		for _, n in ipairs(FLASH_NAMES) do if name:find(n:lower(), 1, true) then return true end end
		local id = track.Animation and track.Animation.AnimationId and track.Animation.AnimationId:match("%d+") or ""
		for _, fid in ipairs(FLASH_IDS) do if id == fid then return true end end
		return false
	end

	local function getTargetHRP()
		local myHRP = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		if not myHRP then return nil end
		local bestDist = Ctrl.MaxDistance
		local bestHRP = nil
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= lp and p.Character then
				local eHRP = p.Character:FindFirstChild("HumanoidRootPart")
				local eHum = p.Character:FindFirstChildOfClass("Humanoid")
				if eHRP and eHum and eHum.Health > 0 then
					local d = (myHRP.Position - eHRP.Position).Magnitude
					if d < bestDist then bestDist = d; bestHRP = eHRP end
				end
			end
		end
		return bestHRP
	end

	local function setupHook()
		if Ctrl.Hooked or _G.MMHub_MouseIndexHooked or type(hookmetamethod) ~= "function" or type(newcclosure) ~= "function" then return end
		local ok = pcall(function()
			local oldIndex
			oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
				if State.Running and not (checkcaller and checkcaller()) and Mouse and self == Mouse and (key == "Hit" or key == "Target") and Ctrl.AimbotEnabled then
					local tHRP = getTargetHRP()
					if tHRP then return (key == "Hit") and CFrame.new(tHRP.Position) or tHRP end
				end
				return oldIndex(self, key)
			end))
			_G.MMHub_MouseIndexHooked = true
			Ctrl.Hooked = true
		end)
		if not ok then Ctrl.Hooked = false end
	end

	local function equipMatching(tType)
		local char = lp and lp.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local bp = lp and lp:FindFirstChild("Backpack")
		if not char or not hum or not bp then return end
		local low = (tType or "Fruit"):lower()
		for _, item in ipairs(bp:GetChildren()) do
			if item:IsA("Tool") then
				local n = item.Name:lower()
				local tt = (item.ToolTip or ""):lower()
				if tt:find(low, 1, true) or n:find(low, 1, true) then
					pcall(function() hum:EquipTool(item) end)
					task.wait(0.08)
					break
				end
			end
		end
	end

	local comboRunning = false
	local function runSkill()
		if not State.Running or not Ctrl.SkillComboEnabled or comboRunning then return end
		comboRunning = true
		task.spawn(function()
			task.wait(tonumber(Ctrl.SkillDelay) or 0.25)
			if State.Running and Ctrl.SkillComboEnabled then
				equipMatching(Ctrl.SkillWeapon)
				local kc = Enum.KeyCode[Ctrl.SkillKey or "Z"]
				if kc and VirtualInputManager then
					pcall(function() VirtualInputManager:SendKeyEvent(true, kc, false, game); task.wait(0.05); VirtualInputManager:SendKeyEvent(false, kc, false, game) end)
				end
			end
			task.wait(0.35)
			comboRunning = false
		end)
	end

	local function setupChar(char)
		if not char then return end
		for _, c in ipairs(Ctrl.CharConns) do pcall(function() c:Disconnect() end) end
		table.clear(Ctrl.CharConns)
		if Ctrl.InfiniteEnabled then
			pcall(function() char:SetAttribute("FlashstepCooldown", 1) end)
			table.insert(Ctrl.CharConns, char:GetAttributeChangedSignal("FlashstepCooldown"):Connect(function()
				if State.Running and Ctrl.InfiniteEnabled and char:GetAttribute("FlashstepCooldown") ~= 1 then
					pcall(function() char:SetAttribute("FlashstepCooldown", 1) end)
				end
			end))
		end
		local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 4)
		if hum then
			table.insert(Ctrl.CharConns, hum.AnimationPlayed:Connect(function(tr)
				if State.Running and Ctrl.SkillComboEnabled and isFlashstepAnim(tr) then runSkill() end
			end))
		end
	end

	trackConn(UserInputService.InputBegan:Connect(function(inp, gp)
		if not gp and State.Running and inp.KeyCode == Enum.KeyCode.R and Ctrl.SkillComboEnabled then runSkill() end
	end))

	function Ctrl.setInfinite(s)
		Ctrl.InfiniteEnabled = (s == true)
		if lp and lp.Character then setupChar(lp.Character) end
		if Ctrl.InfiniteEnabled and not Ctrl.InfiniteLoopRunning then
			Ctrl.InfiniteLoopRunning = true
			task.spawn(function()
				while State.Running and Ctrl.InfiniteEnabled do
					task.wait(0.5)
					local c = lp and lp.Character
					if c and c:GetAttribute("FlashstepCooldown") ~= 1 then pcall(function() c:SetAttribute("FlashstepCooldown", 1) end) end
				end
				Ctrl.InfiniteLoopRunning = false
			end)
		end
	end

	function Ctrl.setAimbot(s) Ctrl.AimbotEnabled = (s == true); if Ctrl.AimbotEnabled then setupHook() end end
	function Ctrl.setSkillCombo(s) Ctrl.SkillComboEnabled = (s == true) end
	function Ctrl.disableAll()
		Ctrl.MasterEnabled, Ctrl.InfiniteEnabled, Ctrl.AimbotEnabled, Ctrl.SkillComboEnabled = false, false, false, false
		for _, c in ipairs(Ctrl.CharConns) do pcall(function() c:Disconnect() end) end
		table.clear(Ctrl.CharConns)
	end

	if lp then
		if lp.Character then setupChar(lp.Character) end
		trackConn(lp.CharacterAdded:Connect(setupChar))
	end
	return Ctrl
end)()

local MacroEngine = (function()
	local MAX_BLOCKS = 10
	local function makeBlocks()
		local presets = {
			{ Enabled = true, Weapon = "Melee", Skill = "Z", Mode = "Tap", Hold = 0.05, Delay = 0.20, Jumps = 0 },
			{ Enabled = true, Weapon = "Sword", Skill = "X", Mode = "Tap", Hold = 0.05, Delay = 0.20, Jumps = 1 },
			{ Enabled = true, Weapon = "Melee", Skill = "C", Mode = "Hold", Hold = 0.35, Delay = 0.25, Jumps = 0 },
		}
		local out = {}
		for i = 1, MAX_BLOCKS do
			local p = presets[i] or {}
			out[i] = {
				Enabled = p.Enabled == true,
				Weapon = p.Weapon or "Melee",
				Skill = p.Skill or "Z",
				Mode = p.Mode or "Tap",
				Hold = p.Hold or 0.05,
				Delay = p.Delay or 0.20,
				Jumps = p.Jumps or 0,
			}
		end
		return out
	end

	local Eng = {
		Enabled = false, Running = false, RunToken = 0, ActiveSlot = 1, MaxBlocks = MAX_BLOCKS,
		Loop = false, LoopMode = false, TriggerKey = Enum.KeyCode.F, ShowMobileButton = false,
		Status = "Idle", Slots = {},
	}
	for s = 1, 5 do Eng.Slots[s] = { Name = "Combo " .. s, Blocks = makeBlocks() } end
	Eng.Blocks = Eng.Slots[1].Blocks

	local statusCbs = {}
	local threadRef = nil
	local activeKey = nil
	local macroGui, macroBtn = nil, nil

	local function getSlot()
		local idx = math.clamp(tonumber(Eng.ActiveSlot) or 1, 1, 5)
		Eng.ActiveSlot = idx
		Eng.Blocks = Eng.Slots[idx].Blocks
		return Eng.Slots[idx]
	end

	local function setStatus(t)
		Eng.Status = tostring(t or "Idle")
		for i = #statusCbs, 1, -1 do
			local ok = pcall(statusCbs[i], Eng.Status)
			if not ok then table.remove(statusCbs, i) end
		end
	end

	local function running(tok) return State.Running and Eng.Running and Eng.RunToken == tok end
	local function releaseKey()
		if activeKey and VirtualInputManager then
			local k = activeKey
			pcall(function() VirtualInputManager:SendKeyEvent(false, k, false, game) end)
		end
		activeKey = nil
	end

	local function waitTok(sec, tok)
		local d = math.max(0, tonumber(sec) or 0)
		local deadline = os.clock() + d
		while os.clock() < deadline do
			if not running(tok) then return false end
			task.wait(0.015)
		end
		return running(tok)
	end

	local function equipCat(cat, tok)
		if not cat or cat == "None" then return end
		local char = lp and lp.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local bp = lp and lp:FindFirstChild("Backpack")
		if not char or not hum or not bp then return end
		local low = cat:lower()
		for _, tool in ipairs(bp:GetChildren()) do
			if tool:IsA("Tool") and ((tool.ToolTip or ""):lower():find(low, 1, true) or tool.Name:lower():find(low, 1, true)) then
				pcall(function() hum:EquipTool(tool) end)
				waitTok(0.08, tok)
				break
			end
		end
	end

	function Eng.stopMacro()
		Eng.Running = false
		Eng.RunToken += 1
		releaseKey()
		if threadRef and threadRef ~= coroutine.running() then pcall(task.cancel, threadRef) end
		threadRef = nil
		setStatus("Idle")
		if macroBtn then macroBtn.Text = "MACRO\nOFF"; macroBtn.TextColor3 = Color3.fromRGB(220, 220, 220) end
	end

	function Eng.startMacro()
		if Eng.Running then Eng.stopMacro(); return end
		Eng.RunToken += 1
		Eng.Running = true
		local tok = Eng.RunToken
		setStatus("Running...")
		if macroBtn then macroBtn.Text = "MACRO\nON"; macroBtn.TextColor3 = Color3.fromRGB(255, 75, 145) end
		threadRef = task.spawn(function()
			local slot = getSlot()
			pcall(function()
				repeat
					local any = false
					for idx = 1, MAX_BLOCKS do
						if not running(tok) then break end
						local blk = slot.Blocks[idx]
						if blk and blk.Enabled then
							any = true
							setStatus(string.format("B%d: %s [%s]", idx, blk.Weapon, blk.Skill))
							if blk.Skill ~= "Jump" and blk.Skill ~= "None" then equipCat(blk.Weapon, tok) end
							local kc = Enum.KeyCode[blk.Skill]
							if kc and VirtualInputManager and running(tok) then
								pcall(function() VirtualInputManager:SendKeyEvent(true, kc, false, game) end)
								activeKey = kc
								waitTok((blk.Mode == "Hold") and (blk.Hold or 0.25) or 0.045, tok)
								releaseKey()
							end
							for _ = 1, math.clamp(tonumber(blk.Jumps) or 0, 0, 10) do
								if not running(tok) then break end
								local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
								if hum and hum.Health > 0 then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end) end
								if not waitTok(0.14, tok) then break end
							end
							if not waitTok(blk.Delay or 0.2, tok) then break end
						end
					end
					if not any then setStatus("No blocks enabled"); break end
				until not Eng.Loop or not running(tok)
			end)
			releaseKey()
			if Eng.RunToken == tok then threadRef = nil; Eng.stopMacro() end
		end)
	end

	function Eng.toggle(s) Eng.Enabled = (s == true); if not Eng.Enabled and Eng.Running then Eng.stopMacro() end end
	function Eng.executeCombo() if Eng.Running then Eng.stopMacro() else Eng.startMacro() end end
	function Eng.setSlot(idx, wpn, skl, enb)
		local b = getSlot().Blocks[tonumber(idx) or 0]
		if not b then return end
		if wpn ~= nil then b.Weapon = tostring(wpn) end
		if skl ~= nil then b.Skill = tostring(skl) end
		if enb ~= nil then b.Enabled = (enb == true) end
	end
	function Eng.setStatusCallback(cb) if type(cb) == "function" then table.insert(statusCbs, cb) end end

	function Eng.ensureMobileButton(show)
		Eng.ShowMobileButton = (show == true) and State.Running
		if Eng.ShowMobileButton then
			if not macroGui then
				macroGui = Instance.new("ScreenGui")
				macroGui.Name = "EtherealMacroWidget"; macroGui.ResetOnSpawn = false; macroGui.DisplayOrder = 99999; macroGui.IgnoreGuiInset = true
				pcall(function() macroGui.Parent = parentGui end)
				local frame = Instance.new("Frame", macroGui)
				frame.Size = UDim2.fromOffset(64, 64); frame.Position = UDim2.new(0.84, 0, 0.45, 0)
				frame.BackgroundColor3 = Color3.fromRGB(15, 12, 22); frame.BackgroundTransparency = 0.25
				Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 16)
				RegisterThemeStroke(Instance.new("UIStroke", frame))
				local btn = Instance.new("TextButton", frame)
				btn.Size = UDim2.fromScale(1, 1); btn.BackgroundTransparency = 1
				btn.Text = Eng.Running and "MACRO\nON" or "MACRO\nOFF"; btn.Font = Enum.Font.GothamBold; btn.TextSize = 10; btn.TextColor3 = Color3.fromRGB(220, 220, 220)
				macroBtn = btn
				ConnectButton(btn, function() Eng.executeCombo() end)
			end
			macroGui.Enabled = true
		elseif macroGui then
			macroGui.Enabled = false
		end
	end

	function Eng.destroyMobileButton()
		Eng.stopMacro()
		if macroGui then macroGui.Enabled = false end
	end

	trackConn(UserInputService.InputBegan:Connect(function(inp, gpe)
		if not gpe and State.Running and inp.KeyCode == Eng.TriggerKey and Eng.Enabled and not UserInputService:GetFocusedTextBox() then
			Eng.executeCombo()
		end
	end))

	return Eng
end)()

local FastAttackEngine = (function()
	local Eng = { Enabled = false, Cooldown = 0.045, Distance = 65, ClickDelay = 0, _thread = nil, _regAtk = nil, _regHit = nil }
	local function resolveRemotes()
		if Eng._regAtk and Eng._regHit then return true end
		pcall(function()
			local net = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
			if net then
				Eng._regAtk = Eng._regAtk or net:FindFirstChild("RE/RegisterAttack") or net:FindFirstChild("RegisterAttack")
				Eng._regHit = Eng._regHit or net:FindFirstChild("RE/RegisterHit") or net:FindFirstChild("RegisterHit")
			end
		end)
		return Eng._regAtk ~= nil and Eng._regHit ~= nil
	end
	local function collectTargets(originPos, maxRange)
		local list = {}
		local myChar = lp and lp.Character
		local function scan(folder)
			if not folder then return end
			for _, m in ipairs(folder:GetChildren()) do
				if m:IsA("Model") and m ~= myChar then
					local hum = m:FindFirstChildOfClass("Humanoid")
					local part = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("Head")
					if hum and hum.Health > 0 and part then
						local d = (part.Position - originPos).Magnitude
						if d <= maxRange then table.insert(list, { model = m, part = part, dist = d }) end
					end
				end
			end
		end
		scan(Workspace:FindFirstChild("Enemies"))
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= lp and p.Character then
				local hum = p.Character:FindFirstChildOfClass("Humanoid")
				local part = p.Character:FindFirstChild("HumanoidRootPart") or p.Character:FindFirstChild("Head")
				if hum and hum.Health > 0 and part then
					local d = (part.Position - originPos).Magnitude
					if d <= maxRange then table.insert(list, { model = p.Character, part = part, dist = d }) end
				end
			end
		end
		table.sort(list, function(a, b) return a.dist < b.dist end)
		return list
	end
	local function burst()
		local char = lp and lp.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local tool = char and char:FindFirstChildOfClass("Tool")
		if not hum or hum.Health <= 0 or not root or not tool or tool.ToolTip == "Gun" then return end
		local targets = collectTargets(root.Position, Eng.Distance)
		if #targets == 0 then return end
		resolveRemotes()
		if Eng._regAtk then pcall(function() Eng._regAtk:FireServer(Eng.ClickDelay) end) end
		if Eng._regHit then
			local hitList = {}
			for i = 1, math.min(#targets, 5) do table.insert(hitList, { targets[i].model, targets[i].part }) end
			pcall(function() Eng._regHit:FireServer(targets[1].part, hitList) end)
		end
		pcall(function() tool:Activate() end)
	end
	function Eng.enable()
		Eng.Enabled = true
		if Eng._thread then return end
		Eng._thread = task.spawn(function()
			while State.Running and Eng.Enabled do
				pcall(burst)
				task.wait(math.max(tonumber(Eng.Cooldown) or 0.045, 0.02))
			end
			Eng._thread = nil
		end)
	end
	function Eng.disable()
		Eng.Enabled = false
		if Eng._thread then pcall(task.cancel, Eng._thread); Eng._thread = nil end
	end
	return Eng
end)()

-- ============================================================
-- AIMBOT, BUDDY SWORD X, FOV, TRACERS & ESP MODULES
-- ============================================================
local AimbotCore = (function()
	local Core = {
		PlayerAimEnabled = false, NPCAimEnabled = false, TeamCheck = false,
		AimMode = "360", TargetPriority = "Nearest", TargetPart = "Head", TargetHitbox = "Head",
		MaxRange = 2500, PredictionEnabled = true, PredictionAmount = 0.12,
		BuddySwordXEnabled = false,
		FOV = { Visible = false, Radius = 100, Mode = "Center", Color = Color3.fromRGB(255, 255, 255), Thickness = 1.5 },
		Tracers = { Visible = false, Color = Color3.fromRGB(255, 255, 255), Thickness = 1.5 },
		CurrentTargetPart = nil, CurrentTargetPosition = nil, CurrentTargetCharacter = nil,
		BlacklistedKeys = { Melee = { Z = false, X = false, C = false } },
		Hooked = false, Conn = nil,
	}

	local function alive(char)
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		return hum and hum.Health > 0
	end

	local function getPart(char)
		if not char then return nil end
		return char:FindFirstChild(Core.TargetHitbox) or char:FindFirstChild(Core.TargetPart) or char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head")
	end

	local function predict(part)
		if not part then return nil end
		if not Core.PredictionEnabled then return part.Position end
		local hrp = part.Parent and (part.Parent:FindFirstChild("HumanoidRootPart") or part)
		local vel = hrp and hrp.AssemblyLinearVelocity or Vector3.zero
		if vel.Magnitude < 2 then return part.Position end
		local ping = 0
		pcall(function()
			local item = Stats.Network:FindFirstChild("ServerStatsItem") and Stats.Network.ServerStatsItem:FindFirstChild("Data Ping")
			if item then ping = math.clamp(item:GetValue() / 1000, 0, 0.25) end
		end)
		return part.Position + vel * math.min(Core.PredictionAmount + ping, 0.25)
	end

	local function findPlayerTarget(lpHRP)
		local cam = Workspace.CurrentCamera
		local bestPart, bestScore, bestChar = nil, math.huge, nil
		local fovCenter = (Core.FOV.Mode == "Mouse" and not UserInputService.TouchEnabled) and UserInputService:GetMouseLocation() or ((cam and Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)) or Vector2.new(640, 360))
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= lp and p.Character and alive(p.Character) then
				if Core.TeamCheck and lp and lp.Team and p.Team and lp.Team == p.Team then continue end
				local part = getPart(p.Character)
				if part then
					local dist = (part.Position - lpHRP.Position).Magnitude
					if dist <= Core.MaxRange then
						local ok = true
						local score = dist
						if Core.AimMode == "FOV" and cam then
							local sp, onScr = cam:WorldToViewportPoint(part.Position)
							local sd = (Vector2.new(sp.X, sp.Y) - fovCenter).Magnitude
							ok = onScr and sd <= Core.FOV.Radius
							score = sd
						elseif Core.AimMode == "180" then
							ok = lpHRP.CFrame.LookVector:Dot((part.Position - lpHRP.Position).Unit) >= 0
						end
						if ok then
							if Core.TargetPriority == "Low HP" then
								score = p.Character:FindFirstChildOfClass("Humanoid").Health
							elseif Core.TargetPriority == "Looking At Me" then
								local eHRP = p.Character:FindFirstChild("HumanoidRootPart")
								if eHRP then score = 1 - eHRP.CFrame.LookVector:Dot((lpHRP.Position - eHRP.Position).Unit) end
							end
							if score < bestScore then bestScore = score; bestPart = part; bestChar = p.Character end
						end
					end
				end
			end
		end
		return bestPart, bestChar
	end

	local function findNPCTarget(lpHRP)
		local bestPart, bestDist, bestChar = nil, Core.MaxRange, nil
		local folder = Workspace:FindFirstChild("Enemies")
		if folder then
			for _, m in ipairs(folder:GetChildren()) do
				if m:IsA("Model") and alive(m) then
					local part = getPart(m)
					if part then
						local d = (part.Position - lpHRP.Position).Magnitude
						if d < bestDist then bestDist = d; bestPart = part; bestChar = m end
					end
				end
			end
		end
		return bestPart, bestChar
	end

	function Core.RefreshTargetNow()
		if not State.Running then return nil, nil, nil end
		local lpHRP = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		if not lpHRP then
			Core.CurrentTargetPart, Core.CurrentTargetPosition, Core.CurrentTargetCharacter = nil, nil, nil
			return nil, nil, nil
		end
		local part, char = nil, nil
		if Core.PlayerAimEnabled or Core.BuddySwordXEnabled then part, char = findPlayerTarget(lpHRP) end
		if not part and Core.NPCAimEnabled then part, char = findNPCTarget(lpHRP) end
		Core.CurrentTargetPart = part
		Core.CurrentTargetCharacter = char
		Core.CurrentTargetPosition = part and predict(part) or nil
		return Core.CurrentTargetPart, Core.CurrentTargetPosition, Core.CurrentTargetCharacter
	end

	local function isBuddySwordEquipped()
		local char = lp and lp.Character
		local tool = char and char:FindFirstChildOfClass("Tool")
		return tool and string.find(string.lower(tool.Name), "buddy", 1, true) ~= nil
	end

	local function shouldRedirectAim()
		if not State.Running then return false end
		if Core.PlayerAimEnabled or Core.NPCAimEnabled then return true end
		if Core.BuddySwordXEnabled and isBuddySwordEquipped() then return true end
		return false
	end

	local function installHooks()
		if Core.Hooked or _G.EtherealHub_AimHooked or type(hookmetamethod) ~= "function" or type(newcclosure) ~= "function" then return end
		local mouse = nil
		pcall(function() mouse = lp and lp:GetMouse() end)
		local ok = pcall(function()
			local oldIndex
			oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
				if State.Running and not (checkcaller and checkcaller()) and shouldRedirectAim() then
					local part, pos = Core.CurrentTargetPart, Core.CurrentTargetPosition
					if part and pos and mouse and self == mouse then
						if key == "Hit" then return CFrame.new(pos)
						elseif key == "Target" then return part
						elseif key == "UnitRay" and Workspace.CurrentCamera then
							local origin = Workspace.CurrentCamera.CFrame.Position
							return Ray.new(origin, (pos - origin).Unit)
						end
					end
				end
				return oldIndex(self, key)
			end))

			local oldNamecall
			oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
				if State.Running and not (checkcaller and checkcaller()) and shouldRedirectAim() then
					local method = (type(getnamecallmethod) == "function" and getnamecallmethod()) or ""
					local part, pos = Core.CurrentTargetPart, Core.CurrentTargetPosition
					if part and pos and (method == "FireServer" or method == "InvokeServer") then
						local args = { ... }
						local changed = false
						for i = 1, #args do
							local v = args[i]
							if typeof(v) == "Vector3" and v.Magnitude > 5 then
								local lpHRP = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
								if lpHRP and (v - lpHRP.Position).Magnitude > 6 then
									args[i] = pos
									changed = true
								end
							elseif typeof(v) == "CFrame" then
								local lpHRP = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
								if lpHRP and (v.Position - lpHRP.Position).Magnitude > 6 then
									args[i] = CFrame.new(pos, pos + v.LookVector)
									changed = true
								end
							end
						end
						if changed then return oldNamecall(self, unpack(args)) end
					end
				end
				return oldNamecall(self, ...)
			end))

			_G.EtherealHub_AimHooked = true
			Core.Hooked = true
		end)
		if not ok then Core.Hooked = false end
	end

	function Core.startLoop()
		if Core.Conn or not State.Running then return end
		pcall(installHooks)
		Core.Conn = RunService.RenderStepped:Connect(function()
			if not State.Running then return end
			if not (Core.PlayerAimEnabled or Core.NPCAimEnabled or Core.BuddySwordXEnabled) then
				Core.CurrentTargetPart, Core.CurrentTargetPosition, Core.CurrentTargetCharacter = nil, nil, nil
				return
			end
			pcall(Core.RefreshTargetNow)
		end)
	end

	function Core.stopLoop()
		if Core.PlayerAimEnabled or Core.NPCAimEnabled or Core.BuddySwordXEnabled then return end
		if Core.Conn then pcall(function() Core.Conn:Disconnect() end); Core.Conn = nil end
		Core.CurrentTargetPart, Core.CurrentTargetPosition, Core.CurrentTargetCharacter = nil, nil, nil
	end

	function Core.forceStopAll()
		Core.PlayerAimEnabled = false; Core.NPCAimEnabled = false; Core.BuddySwordXEnabled = false
		if Core.Conn then pcall(function() Core.Conn:Disconnect() end); Core.Conn = nil end
		Core.CurrentTargetPart, Core.CurrentTargetPosition, Core.CurrentTargetCharacter = nil, nil, nil
	end

	return Core
end)()

local BuddySwordXModule = (function()
	local Mod = { Enabled = false, _conn = nil, _addedConn = nil, _activeBurst = false }

	local function snapToTarget()
		if not State.Running or not Mod.Enabled or Mod._activeBurst then return end
		Mod._activeBurst = true
		task.spawn(function()
			local char = lp and lp.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local tool = char and char:FindFirstChildOfClass("Tool")
			if char and hum and hrp and hum.Health > 0 and tool and string.find(string.lower(tool.Name), "buddy", 1, true) then
				AimbotCore.BuddySwordXEnabled = true
				AimbotCore.startLoop()
				local part, pos = AimbotCore.RefreshTargetNow()
				if part and pos then
					for _ = 1, 8 do
						if not State.Running or not Mod.Enabled then break end
						local p2, pos2 = AimbotCore.RefreshTargetNow()
						local finalPos = pos2 or pos
						local finalPart = p2 or part
						if finalPos then
							pcall(function()
								hrp.CFrame = CFrame.lookAt(hrp.Position, Vector3.new(finalPos.X, hrp.Position.Y, finalPos.Z))
							end)
							pcall(function()
								for _, d in ipairs(Workspace:GetDescendants()) do
									if (d:IsA("BasePart") or d:IsA("Model")) and (string.find(string.lower(d.Name), "buddy", 1, true) or string.find(string.lower(d.Name), "slash", 1, true) or string.find(string.lower(d.Name), "crescent", 1, true)) then
										local rootPart = d:IsA("BasePart") and d or d:FindFirstChildWhichIsA("BasePart")
										if rootPart and not rootPart.Anchored and (rootPart.Position - hrp.Position).Magnitude < 300 then
											rootPart.CFrame = CFrame.new(finalPos)
											if finalPart then rootPart.Position = finalPart.Position end
										end
									end
								end
							end)
						end
						RunService.Heartbeat:Wait()
					end
				end
			end
			Mod._activeBurst = false
		end)
	end

	local function bindChar(char)
		if Mod._conn then pcall(function() Mod._conn:Disconnect() end); Mod._conn = nil end
		if not char then return end
		local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 4)
		if hum then
			Mod._conn = hum.AnimationPlayed:Connect(function(tr)
				if not State.Running or not Mod.Enabled then return end
				local tool = char:FindFirstChildOfClass("Tool")
				if tool and string.find(string.lower(tool.Name), "buddy", 1, true) then
					local animName = string.lower(tr.Name or "")
					if animName:find("x", 1, true) or animName:find("skill", 1, true) or animName:find("slash", 1, true) then
						snapToTarget()
					end
				end
			end)
		end
	end

	trackConn(UserInputService.InputBegan:Connect(function(inp, gp)
		if not gp and State.Running and Mod.Enabled and inp.KeyCode == Enum.KeyCode.X then
			snapToTarget()
		end
	end))

	function Mod.setEnabled(v)
		Mod.Enabled = (v == true) and State.Running
		AimbotCore.BuddySwordXEnabled = Mod.Enabled
		if Mod.Enabled then
			AimbotCore.startLoop()
			if lp and lp.Character then bindChar(lp.Character) end
			if not Mod._addedConn and lp then
				Mod._addedConn = lp.CharacterAdded:Connect(function(c) if Mod.Enabled and State.Running then bindChar(c) end end)
			end
		else
			if Mod._conn then pcall(function() Mod._conn:Disconnect() end); Mod._conn = nil end
			if Mod._addedConn then pcall(function() Mod._addedConn:Disconnect() end); Mod._addedConn = nil end
			AimbotCore.stopLoop()
		end
	end

	function Mod.triggerNow()
		snapToTarget()
	end

	return Mod
end)()

local FOVModule = (function()
	local Mod = { Enabled = false, Radius = 100, Mode = "Center" }
	local gui, ring, conn = nil, nil, nil
	local function cleanup()
		if conn then pcall(function() conn:Disconnect() end); conn = nil end
		if ring then ring.Visible = false end
	end
	function Mod.enable()
		if not State.Running then return end
		Mod.Enabled = true; AimbotCore.FOV.Visible = true
		cleanup()
		if not gui then
			gui = Instance.new("ScreenGui"); gui.Name = "EtherealHub_FOV"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 50000
			pcall(function() gui.Parent = parentGui end)
			ring = Instance.new("Frame", gui)
			ring.AnchorPoint = Vector2.new(0.5, 0.5); ring.BackgroundTransparency = 1
			Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
			local st = Instance.new("UIStroke", ring); st.Thickness = 2; RegisterThemeStroke(st)
		end
		gui.Enabled = true; ring.Visible = true
		conn = RunService.RenderStepped:Connect(function()
			if not Mod.Enabled or not State.Running or not ring then return end
			local vp = (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
			local pos = (Mod.Mode == "Mouse" and not UserInputService.TouchEnabled) and UserInputService:GetMouseLocation() or Vector2.new(vp.X / 2, vp.Y / 2)
			ring.Size = UDim2.fromOffset(Mod.Radius * 2, Mod.Radius * 2)
			ring.Position = UDim2.fromOffset(pos.X, pos.Y)
		end)
	end
	function Mod.disable() Mod.Enabled = false; AimbotCore.FOV.Visible = false; cleanup(); if gui then gui.Enabled = false end end
	function Mod.setRadius(r) Mod.Radius = math.clamp(tonumber(r) or 100, 20, 600); AimbotCore.FOV.Radius = Mod.Radius end
	function Mod.setMode(m) Mod.Mode = tostring(m or "Center"); AimbotCore.FOV.Mode = Mod.Mode end
	return Mod
end)()

local TracersModule = (function()
	local Mod = { Enabled = false }
	local gui, line, conn = nil, nil, nil
	function Mod.enable()
		if not State.Running then return end
		Mod.Enabled = true; AimbotCore.Tracers.Visible = true
		if not gui then
			gui = Instance.new("ScreenGui"); gui.Name = "EtherealHub_Tracers"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 50000
			pcall(function() gui.Parent = parentGui end)
			line = Instance.new("Frame", gui); line.AnchorPoint = Vector2.new(0.5, 0.5); line.BorderSizePixel = 0; line.Visible = false
			RegisterThemeFill(line)
		end
		gui.Enabled = true
		if not conn then
			conn = RunService.RenderStepped:Connect(function()
				if not Mod.Enabled or not State.Running or not line then return end
				local cam = Workspace.CurrentCamera
				local tPart = AimbotCore.CurrentTargetPart
				if not cam or not tPart then line.Visible = false; return end
				local sp, onScr = cam:WorldToViewportPoint(tPart.Position)
				if not onScr or sp.Z <= 0 then line.Visible = false; return end
				local fromPos = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y)
				local toPos = Vector2.new(sp.X, sp.Y)
				local delta = toPos - fromPos
				line.Size = UDim2.fromOffset(delta.Magnitude, 1.5)
				line.Position = UDim2.fromOffset((fromPos.X + toPos.X) / 2, (fromPos.Y + toPos.Y) / 2)
				line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
				line.Visible = true
			end)
		end
	end
	function Mod.disable()
		Mod.Enabled = false; AimbotCore.Tracers.Visible = false
		if conn then pcall(function() conn:Disconnect() end); conn = nil end
		if line then line.Visible = false end
		if gui then gui.Enabled = false end
	end
	return Mod
end)()

local ESPModule = (function()
	local ESP = {
		Enabled = false, Style = "2D Boxes", Boxes = true, Names = true, Health = true,
		Distance = true, Fruit = true, Bounty = true, Level = true, Tool = true, Chams = false, Tracers = false,
		Cache = {}, Conn = nil,
	}
	local gui = nil

	local function hideEntry(e)
		if not e then return end
		if e.Container then e.Container.Visible = false end
		if e.Billboard then e.Billboard.Enabled = false end
		if e.Highlight then e.Highlight.Enabled = false end
	end

	local function makeEntry(p)
		if not gui then
			gui = Instance.new("ScreenGui"); gui.Name = "EtherealHub_ESP"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 40000
			pcall(function() gui.Parent = parentGui end)
		end
		local c = Instance.new("Frame", gui); c.BackgroundTransparency = 1; c.Visible = false
		local box = Instance.new("Frame", c); box.Size = UDim2.fromScale(1, 1); box.BackgroundTransparency = 1
		Instance.new("UIStroke", box).Color = Color3.fromRGB(255, 255, 255)
		local nameLbl = Instance.new("TextLabel", c); nameLbl.Size = UDim2.new(1, 0, 0, 14); nameLbl.Position = UDim2.new(0, 0, 0, -16)
		nameLbl.BackgroundTransparency = 1; nameLbl.Font = Enum.Font.GothamBold; nameLbl.TextSize = 12; nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		local infoLbl = Instance.new("TextLabel", c); infoLbl.Size = UDim2.new(1, 0, 0, 13); infoLbl.Position = UDim2.new(0, 0, 1, 2)
		infoLbl.BackgroundTransparency = 1; infoLbl.Font = Enum.Font.Gotham; infoLbl.TextSize = 10; infoLbl.TextColor3 = Color3.fromRGB(220, 220, 240)
		local bb = Instance.new("BillboardGui"); bb.Size = UDim2.fromOffset(220, 60); bb.StudsOffset = Vector3.new(0, 3, 0); bb.AlwaysOnTop = true; bb.Enabled = false
		local bLbl = Instance.new("TextLabel", bb); bLbl.Size = UDim2.fromScale(1, 1); bLbl.BackgroundTransparency = 1; bLbl.Font = Enum.Font.GothamBold; bLbl.TextSize = 12; bLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		return { Player = p, Container = c, Box = box, NameLbl = nameLbl, InfoLbl = infoLbl, Billboard = bb, BillLbl = bLbl }
	end

	local function stepEntry(e)
		local p = e.Player
		local char = p and p.Parent and p.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hrp or not hum or hum.Health <= 0 then hideEntry(e); return end
		if ESP.Chams then
			if not e.Highlight then
				local hl = Instance.new("Highlight", char); hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop; hl.FillTransparency = 0.45
				e.Highlight = hl
			end
			e.Highlight.FillColor = State.Accent; e.Highlight.Enabled = true
		elseif e.Highlight then
			e.Highlight.Enabled = false
		end

		local myHRP = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		local dist = myHRP and math.floor((hrp.Position - myHRP.Position).Magnitude) or 0
		local hpPct = math.floor(math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1) * 100)
		local text = p.DisplayName .. (ESP.Distance and (" [" .. dist .. "m]") or "") .. (ESP.Health and (" | HP " .. hpPct .. "%") or "")

		if ESP.Style == "Overhead Billboard" then
			e.Container.Visible = false
			e.Billboard.Adornee = char:FindFirstChild("Head") or hrp
			e.Billboard.Parent = e.Billboard.Adornee
			e.BillLbl.Text = text
			e.Billboard.Enabled = ESP.Names or ESP.Distance or ESP.Health
		else
			e.Billboard.Enabled = false
			local cam = Workspace.CurrentCamera
			local sp, onScr = cam and cam:WorldToViewportPoint(hrp.Position)
			if not cam or not onScr or sp.Z <= 0 then e.Container.Visible = false; return end
			local top = cam:WorldToViewportPoint(hrp.Position + Vector3.new(0, 2.8, 0))
			local bot = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.2, 0))
			local h = math.clamp(math.abs(top.Y - bot.Y), 14, 2000)
			local w = math.clamp(h * 0.65, 10, 1400)
			e.Container.Position = UDim2.fromOffset(sp.X - w / 2, sp.Y - h / 2)
			e.Container.Size = UDim2.fromOffset(w, h)
			e.Container.Visible = true
			e.Box.Visible = ESP.Boxes
			e.NameLbl.Visible = ESP.Names; e.NameLbl.Text = p.DisplayName
			e.InfoLbl.Visible = ESP.Distance or ESP.Health; e.InfoLbl.Text = (ESP.Distance and (dist .. "m ") or "") .. (ESP.Health and ("HP:" .. hpPct .. "%") or "")
		end
	end

	function ESP.enable()
		if ESP.Enabled or not State.Running then return end
		ESP.Enabled = true
		if gui then gui.Enabled = true end
		ESP.Conn = RunService.RenderStepped:Connect(function()
			if not ESP.Enabled or not State.Running then return end
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= lp then
					local e = ESP.Cache[p] or makeEntry(p)
					ESP.Cache[p] = e
					stepEntry(e)
				end
			end
		end)
	end

	function ESP.disable()
		ESP.Enabled = false
		if ESP.Conn then pcall(function() ESP.Conn:Disconnect() end); ESP.Conn = nil end
		for _, e in pairs(ESP.Cache) do hideEntry(e) end
		if gui then gui.Enabled = false end
	end

	function ESP.toggle(s) if s == nil then s = not ESP.Enabled end; if s then ESP.enable() else ESP.disable() end end
	trackConn(Players.PlayerRemoving:Connect(function(p) if ESP.Cache[p] then hideEntry(ESP.Cache[p]); ESP.Cache[p] = nil end end))
	return ESP
end)()

local WidgetsModule = (function()
	local Mod = { Locked = false }
	local guis = {}
	local function makePill(name, label, pos, onTap)
		local g = Instance.new("ScreenGui"); g.Name = name; g.ResetOnSpawn = false; g.DisplayOrder = 30000; g.IgnoreGuiInset = true; g.Enabled = false
		pcall(function() g.Parent = parentGui end)
		local f = Instance.new("Frame", g); f.Size = UDim2.fromOffset(102, 42); f.Position = pos; f.BackgroundColor3 = Color3.fromRGB(16, 18, 28); f.BackgroundTransparency = 0.22
		Instance.new("UICorner", f).CornerRadius = UDim.new(0, 12)
		RegisterThemeStroke(Instance.new("UIStroke", f))
		local b = Instance.new("TextButton", f); b.Size = UDim2.fromScale(1, 1); b.BackgroundTransparency = 1; b.Text = label; b.Font = Enum.Font.GothamBold; b.TextSize = 11; b.TextColor3 = Color3.fromRGB(255, 255, 255)
		local dragging, dragStart, startPos, moved = false, nil, nil, false
		b.InputBegan:Connect(function(inp)
			if (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) and not Mod.Locked then
				dragging = true; moved = false; dragStart = inp.Position; startPos = f.Position
			end
		end)
		trackConn(UserInputService.InputChanged:Connect(function(inp)
			if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
				local d = inp.Position - dragStart
				if d.Magnitude > 8 then moved = true end
				f.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end))
		b.InputEnded:Connect(function(inp)
			if (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) and dragging then
				dragging = false
				if not moved and onTap then pcall(onTap, b) end
			end
		end)
		guis[name] = g
		return g, b
	end

	makePill("SuperJumpWidget", "SUPER JUMP", UDim2.new(0.84, 0, 0.58, 0), function() MovementEngine.DoSuperJump() end)
	makePill("CamlockWidget", "AIM: OFF", UDim2.new(0.84, 0, 0.50, 0), function(btn)
		AimbotCore.PlayerAimEnabled = not AimbotCore.PlayerAimEnabled
		if AimbotCore.PlayerAimEnabled then AimbotCore.startLoop() else AimbotCore.stopLoop() end
		btn.Text = AimbotCore.PlayerAimEnabled and "AIM: ON" or "AIM: OFF"
	end)
	makePill("DragonM1Widget", "ATK: OFF", UDim2.new(0.84, 0, 0.42, 0), function(btn)
		if FastAttackEngine.Enabled then FastAttackEngine.disable() else FastAttackEngine.enable() end
		btn.Text = FastAttackEngine.Enabled and "ATK: ON" or "ATK: OFF"
	end)
	makePill("SanguineWidget", "MACRO", UDim2.new(0.84, 0, 0.34, 0), function() MacroEngine.executeCombo() end)

	function Mod.SetLocked(v) Mod.Locked = (v == true) end
	function Mod.SetVisible(name, v) if guis[name] then guis[name].Enabled = (v == true) and State.Running end end
	function Mod.HideAll()
		for _, g in pairs(guis) do if g then g.Enabled = false end end
	end
	return Mod
end)()

-- ============================================================
-- WALLPAPERS & RAIN PARTICLES
-- ============================================================
local WALLPAPERS = {
	{ name = "Clean Dark Glass (Default)", id = "" },
	{ name = "Ashen One", id = DEFAULT_WALLPAPER_ID },
	{ name = "Lycoris Monochrome", id = "rbxassetid://129497751007547" },
	{ name = "Cyan Neko", id = "rbxassetid://122087867919987" },
	{ name = "Green Night Driving", id = "rbxassetid://127123211876541" },
}

-- ============================================================
-- MOBILE-OPTIMISED GLASS UI & TABS
-- ============================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "EtherealHub_UI"; ScreenGui.ResetOnSpawn = false; ScreenGui.DisplayOrder = 10000; ScreenGui.IgnoreGuiInset = true; ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() ScreenGui.Parent = parentGui end)

local function addGlassGradient(parent, topCol, botCol, transTop, transBot)
	local grad = Instance.new("UIGradient", parent)
	grad.Rotation = 90
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, topCol or Color3.fromRGB(32, 36, 54)),
		ColorSequenceKeypoint.new(1, botCol or Color3.fromRGB(14, 16, 26)),
	})
	grad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, transTop or 0.15),
		NumberSequenceKeypoint.new(1, transBot or 0.35),
	})
	return grad
end

local Notify
do
	local ToastContainer = Instance.new("Frame", ScreenGui)
	ToastContainer.Name = "ToastContainer"; ToastContainer.Size = UDim2.new(0, 224, 1, -36); ToastContainer.Position = UDim2.new(1, -240, 0, 18)
	ToastContainer.BackgroundTransparency = 1; ToastContainer.ZIndex = 500
	Instance.new("UIListLayout", ToastContainer).VerticalAlignment = Enum.VerticalAlignment.Bottom
	local activeToast, activeTimer = nil, nil
	Notify = function(titleText, msgText, duration, force)
		if not State.Running then return end
		if State.SuspendSave and not force then return end
		duration = duration or 2.2
		if activeTimer then pcall(task.cancel, activeTimer); activeTimer = nil end
		if activeToast and activeToast.Parent then pcall(function() activeToast:Destroy() end); activeToast = nil end
		local toast = Instance.new("Frame", ToastContainer)
		toast.Size = UDim2.new(1, 0, 0, 48); toast.BackgroundColor3 = Color3.fromRGB(16, 18, 30); toast.BackgroundTransparency = 0.14
		Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 14)
		addGlassGradient(toast, Color3.fromRGB(36, 40, 60), Color3.fromRGB(14, 16, 26), 0.12, 0.28)
		RegisterThemeStroke(Instance.new("UIStroke", toast))
		local tLbl = Instance.new("TextLabel", toast)
		tLbl.Size = UDim2.new(1, -24, 0, 16); tLbl.Position = UDim2.new(0, 12, 0, 7); tLbl.BackgroundTransparency = 1
		tLbl.Text = titleText; tLbl.Font = Enum.Font.GothamBold; tLbl.TextSize = 11.5; tLbl.TextColor3 = Color3.fromRGB(255, 255, 255); tLbl.TextXAlignment = Enum.TextXAlignment.Left; tLbl.ZIndex = 502
		local mLbl = Instance.new("TextLabel", toast)
		mLbl.Size = UDim2.new(1, -24, 0, 14); mLbl.Position = UDim2.new(0, 12, 0, 24); mLbl.BackgroundTransparency = 1
		mLbl.Text = msgText; mLbl.Font = Enum.Font.Gotham; mLbl.TextSize = 10; mLbl.TextColor3 = Color3.fromRGB(195, 200, 224); mLbl.TextXAlignment = Enum.TextXAlignment.Left; mLbl.ZIndex = 502
		activeToast = toast
		activeTimer = task.delay(duration, function()
			if toast and toast.Parent then pcall(function() toast:Destroy() end) end
			if activeToast == toast then activeToast = nil end
		end)
	end
end

local FPSPingOverlay = Instance.new("Frame", ScreenGui)
FPSPingOverlay.Name = "EtherealHub_FPSPingOverlay"; FPSPingOverlay.Size = UDim2.fromOffset(164, 28); FPSPingOverlay.Position = UDim2.fromOffset(16, 62)
FPSPingOverlay.BackgroundColor3 = Color3.fromRGB(16, 18, 30); FPSPingOverlay.BackgroundTransparency = 0.2; FPSPingOverlay.Visible = false; FPSPingOverlay.ZIndex = 50
Instance.new("UICorner", FPSPingOverlay).CornerRadius = UDim.new(0, 11)
addGlassGradient(FPSPingOverlay, Color3.fromRGB(34, 38, 56), Color3.fromRGB(14, 16, 24), 0.15, 0.35)
RegisterThemeStroke(Instance.new("UIStroke", FPSPingOverlay))
local fpsLabel = Instance.new("TextLabel", FPSPingOverlay)
fpsLabel.Size = UDim2.fromScale(1, 1); fpsLabel.BackgroundTransparency = 1; fpsLabel.Font = Enum.Font.GothamBold; fpsLabel.TextSize = 10; fpsLabel.TextColor3 = Color3.fromRGB(255, 255, 255); fpsLabel.Text = "FPS: -- | PING: --ms"; fpsLabel.ZIndex = 51
local fpsConn = nil
local function SetFPSPingVisible(show)
	State.ShowFPS = (show == true) and State.Running
	FPSPingOverlay.Visible = State.ShowFPS
	if State.ShowFPS and not fpsConn then
		local last = 0
		fpsConn = RunService.RenderStepped:Connect(function(dt)
			if not State.Running or not State.ShowFPS then return end
			local now = os.clock()
			if now - last < 0.5 then return end
			last = now
			local fps = (dt > 0) and math.floor(1 / dt) or 60
			local ping = 0
			pcall(function()
				local item = Stats:FindFirstChild("Network") and Stats.Network:FindFirstChild("ServerStatsItem") and Stats.Network.ServerStatsItem:FindFirstChild("Data Ping")
				if item then ping = math.floor(item:GetValue()) end
			end)
			fpsLabel.Text = string.format("FPS: %d | PING: %dms", fps, ping)
		end)
	elseif not State.ShowFPS and fpsConn then
		pcall(function() fpsConn:Disconnect() end); fpsConn = nil
	end
end

local FloatingOpen = Instance.new("ImageButton", ScreenGui)
FloatingOpen.Name = "FloatingOpen"; FloatingOpen.Size = UDim2.fromOffset(52, 52); FloatingOpen.Position = UDim2.new(0, 14, 0.22, 0)
FloatingOpen.BackgroundColor3 = Color3.fromRGB(16, 18, 30); FloatingOpen.BackgroundTransparency = 0.15; FloatingOpen.Image = DEFAULT_LOGO_ID; FloatingOpen.ScaleType = Enum.ScaleType.Crop; FloatingOpen.Visible = false; FloatingOpen.ZIndex = 100
Instance.new("UICorner", FloatingOpen).CornerRadius = UDim.new(0, 14)
RegisterThemeStroke(Instance.new("UIStroke", FloatingOpen))

local Main = Instance.new("Frame", ScreenGui)
Main.Name = "EtherealHub_MainWindow"; Main.Visible = false; Main.Size = UDim2.fromOffset(0, 0); Main.Position = UDim2.fromScale(0.5, 0.5)
Main.BackgroundColor3 = Color3.fromRGB(12, 14, 24); Main.BackgroundTransparency = 0.12; Main.ClipsDescendants = true; Main.Active = true
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 22)
addGlassGradient(Main, Color3.fromRGB(26, 30, 46), Color3.fromRGB(10, 12, 20), 0.1, 0.22)
local mainStroke = Instance.new("UIStroke", Main)
mainStroke.Thickness = 1.5
RegisterThemeStroke(mainStroke)

local MainScale = Instance.new("UIScale", Main)
if camera then
	local function updateScale()
		local vp = camera.ViewportSize
		MainScale.Scale = math.clamp(math.min((vp.X - 20) / 468, (vp.Y - 20) / 326), 0.55, 0.95)
	end
	updateScale()
	trackConn(camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale))
end

local WallpaperImage = Instance.new("ImageLabel", Main)
WallpaperImage.Name = "WallpaperImage"; WallpaperImage.AnchorPoint = Vector2.new(0.5, 0.5); WallpaperImage.Size = UDim2.new(1.16, 0, 1.16, 0); WallpaperImage.Position = UDim2.fromScale(0.5, 0.5)
WallpaperImage.BackgroundTransparency = 1; WallpaperImage.ImageTransparency = 1; WallpaperImage.ScaleType = Enum.ScaleType.Crop; WallpaperImage.ZIndex = 0

local rainContainer = Instance.new("Frame", Main)
rainContainer.Name = "RainLayer"; rainContainer.Size = UDim2.fromScale(1, 1); rainContainer.BackgroundTransparency = 1; rainContainer.ClipsDescendants = true; rainContainer.ZIndex = 3
local rainDrops = {}
for i = 1, State.RainPoolCapacity do
	local d = Instance.new("Frame", rainContainer)
	d.Size = UDim2.fromOffset(2, 18); d.Position = UDim2.new(0, 0, -0.2, 0); d.BackgroundTransparency = 0.5; d.BorderSizePixel = 0; d.Visible = false
	Instance.new("UICorner", d).CornerRadius = UDim.new(1, 0)
	RegisterThemeFill(d)
	rainDrops[i] = d
end

local function stepRainDrop(idx)
	local d = rainDrops[idx]
	if not d or not State.Running or not Main.Visible or not State.RainEnabled or idx > State.MaxRainDrops then
		if d then d.Visible = false end
		return
	end
	local sx = math.random(2, 98) / 100
	d.Position = UDim2.new(sx, 0, -0.15, 0); d.BackgroundTransparency = math.random(3, 6) / 10; d.Visible = true
	local tw = TweenService:Create(d, TweenInfo.new(math.random(5, 9) / 10, Enum.EasingStyle.Linear), { Position = UDim2.new(sx - 0.05, 0, 1.15, 0), BackgroundTransparency = 1 })
	tw.Completed:Connect(function()
		if State.Running and Main.Visible and State.RainEnabled and idx <= State.MaxRainDrops then
			task.delay(0.08, function() stepRainDrop(idx) end)
		else
			d.Visible = false
		end
	end)
	tw:Play()
end

local function refreshRain()
	for i, d in ipairs(rainDrops) do
		if State.Running and Main.Visible and State.RainEnabled and i <= State.MaxRainDrops then
			task.delay((i - 1) * 0.08, function() stepRainDrop(i) end)
		else
			d.Visible = false
		end
	end
end
trackConn(Main:GetPropertyChangedSignal("Visible"):Connect(refreshRain))

local Header = Instance.new("Frame", Main)
Header.Name = "Header"; Header.Size = UDim2.new(1, 0, 0, 48); Header.BackgroundColor3 = Color3.fromRGB(22, 26, 42); Header.BackgroundTransparency = 0.45; Header.ZIndex = 15
addGlassGradient(Header, Color3.fromRGB(38, 44, 68), Color3.fromRGB(16, 18, 30), 0.3, 0.65)

local headerDivider = Instance.new("Frame", Header)
headerDivider.Size = UDim2.new(1, -24, 0, 1); headerDivider.Position = UDim2.new(0, 12, 1, -1); headerDivider.BackgroundColor3 = Color3.fromRGB(255, 255, 255); headerDivider.BackgroundTransparency = 0.88; headerDivider.BorderSizePixel = 0; headerDivider.ZIndex = 16

local Title = Instance.new("TextLabel", Header)
Title.Position = UDim2.new(0, 16, 0, 8); Title.Size = UDim2.new(0, 240, 0, 17); Title.BackgroundTransparency = 1
Title.Text = APP_TITLE .. " • " .. APP_VERSION; Title.Font = Enum.Font.GothamBlack; Title.TextSize = 13.5; Title.TextColor3 = Color3.fromRGB(255, 255, 255); Title.TextXAlignment = Enum.TextXAlignment.Left; Title.ZIndex = 17

local SubTitle = Instance.new("TextLabel", Header)
SubTitle.Position = UDim2.new(0, 16, 0, 25); SubTitle.Size = UDim2.new(0, 230, 0, 13); SubTitle.BackgroundTransparency = 1
SubTitle.Text = "by " .. APP_AUTHOR .. " • Mobile Glass UI"; SubTitle.Font = Enum.Font.GothamBold; SubTitle.TextSize = 9; SubTitle.TextXAlignment = Enum.TextXAlignment.Left; SubTitle.ZIndex = 17
RegisterThemeText(SubTitle)

local function minimizeUI()
	TweenService:Create(Main, TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.In), { Size = UDim2.fromOffset(0, 0), Position = UDim2.fromScale(0.5, 0.5) }):Play()
	task.wait(0.18)
	Main.Visible = false; FloatingOpen.Visible = true
end

local function maximizeUI()
	if not State.Running then return end
	ScreenGui.Enabled = true
	FloatingOpen.Visible = false; Main.Visible = true; Main.Size = UDim2.fromOffset(0, 0); Main.Position = UDim2.fromScale(0.5, 0.5)
	TweenService:Create(Main, TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(468, 326), Position = UDim2.new(0.5, -234, 0.5, -163) }):Play()
	if State.RainEnabled then refreshRain() end
end

-- Safe exit: stops all loops & hides UI without crashing Roblox
local function safeCloseUI()
	State.Running = false
	SetFPSPingVisible(false)
	AimbotCore.forceStopAll()
	BuddySwordXModule.setEnabled(false)
	MovementEngine.ResetAll()
	HakiController.DisableAll()
	SoruController.disableAll()
	ClientTweaks.ResetAll()
	FastAttackEngine.disable()
	MacroEngine.destroyMobileButton()
	WidgetsModule.HideAll()
	FOVModule.disable()
	TracersModule.disable()
	ESPModule.disable()
	for _, d in ipairs(rainDrops) do d.Visible = false end
	for _, c in ipairs(ActiveConnections) do pcall(function() c:Disconnect() end) end
	table.clear(ActiveConnections)
	Main.Visible = false
	FloatingOpen.Visible = false
	ScreenGui.Enabled = false
end

local function makeHeaderBtn(sym, offX, col, cb)
	local b = Instance.new("TextButton", Header)
	b.Size = UDim2.fromOffset(30, 30); b.Position = UDim2.new(1, offX, 0.5, -15)
	b.BackgroundColor3 = Color3.fromRGB(24, 28, 44); b.BackgroundTransparency = 0.25
	b.Text = sym; b.Font = Enum.Font.GothamBold; b.TextSize = 13; b.TextColor3 = col; b.ZIndex = 17
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 9)
	local st = Instance.new("UIStroke", b); st.Color = col; st.Transparency = 0.35
	ConnectButton(b, cb)
end
makeHeaderBtn("-", -70, Color3.fromRGB(255, 255, 255), minimizeUI)
makeHeaderBtn("X", -35, Color3.fromRGB(255, 95, 95), safeCloseUI)
ConnectButton(FloatingOpen, maximizeUI)

do
	local dragging, dragStart, startPos = false, nil, nil
	trackConn(Header.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dragging = true; dragStart = inp.Position; startPos = Main.Position
		end
	end))
	trackConn(UserInputService.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then dragging = false end
	end))
	trackConn(UserInputService.InputChanged:Connect(function(inp)
		if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
			local d = inp.Position - dragStart
			Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))
end

local Dock = Instance.new("ScrollingFrame", Main)
Dock.Name = "BottomDock"; Dock.Size = UDim2.new(0, 112, 1, -60); Dock.Position = UDim2.fromOffset(10, 52)
Dock.BackgroundColor3 = Color3.fromRGB(16, 18, 30); Dock.BackgroundTransparency = 0.35; Dock.ScrollBarThickness = 2; Dock.ZIndex = 15
Instance.new("UICorner", Dock).CornerRadius = UDim.new(0, 15)
addGlassGradient(Dock, Color3.fromRGB(28, 32, 50), Color3.fromRGB(12, 14, 24), 0.25, 0.45)
RegisterThemeStroke(Instance.new("UIStroke", Dock))
local dockPad = Instance.new("UIPadding", Dock)
dockPad.PaddingTop = UDim.new(0, 6); dockPad.PaddingBottom = UDim.new(0, 6)
local dockList = Instance.new("UIListLayout", Dock)
dockList.Padding = UDim.new(0, 4); dockList.HorizontalAlignment = Enum.HorizontalAlignment.Center
dockList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	Dock.CanvasSize = UDim2.new(0, 0, 0, dockList.AbsoluteContentSize.Y + 14)
end)

local PageContainer = Instance.new("Frame", Main)
PageContainer.Name = "PageContainer"; PageContainer.Size = UDim2.new(1, -138, 1, -60); PageContainer.Position = UDim2.fromOffset(128, 52)
PageContainer.BackgroundTransparency = 1; PageContainer.ZIndex = 10

local Pages, DockButtons, DockBars = {}, {}, {}
local function SelectTab(id)
	for k, p in pairs(Pages) do p.Visible = (k == id) end
	for k, b in pairs(DockButtons) do
		local active = (k == id)
		b.BackgroundColor3 = active and Color3.fromRGB(28, 34, 52) or Color3.fromRGB(20, 23, 36)
		b.BackgroundTransparency = active and 0.12 or 0.42
		b.TextColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(195, 200, 224)
		if DockBars[k] then DockBars[k].Visible = active end
	end
end

local function CreateTabPage(id, labelText, order)
	local page = Instance.new("ScrollingFrame", PageContainer)
	page.Name = id .. "Page"; page.Size = UDim2.fromScale(1, 1); page.BackgroundTransparency = 1
	page.ScrollBarThickness = 4; page.ScrollBarImageColor3 = State.Accent; page.Visible = false; page.ZIndex = 10
	local pList = Instance.new("UIListLayout", page)
	pList.Padding = UDim.new(0, 7); pList.SortOrder = Enum.SortOrder.LayoutOrder
	pList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		page.CanvasSize = UDim2.new(0, 0, 0, pList.AbsoluteContentSize.Y + 40)
	end)
	local btn = Instance.new("TextButton", Dock)
	btn.Name = "Dock_" .. id; btn.LayoutOrder = order; btn.Size = UDim2.new(1, -10, 0, 30)
	btn.BackgroundColor3 = Color3.fromRGB(20, 23, 36); btn.BackgroundTransparency = 0.42; btn.Text = labelText; btn.Font = Enum.Font.GothamBold
	btn.TextSize = 10.5; btn.TextColor3 = Color3.fromRGB(195, 200, 224); btn.ZIndex = 16
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 9)
	local bar = Instance.new("Frame", btn)
	bar.Size = UDim2.new(0, 3, 0.58, 0); bar.Position = UDim2.new(0, 4, 0.21, 0); bar.BorderSizePixel = 0; bar.Visible = false; bar.ZIndex = 17
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
	RegisterThemeFill(bar)
	ConnectButton(btn, function() SelectTab(id) end)
	Pages[id] = page
	DockButtons[id] = btn
	DockBars[id] = bar
	return page
end

local function CreateSection(parent, title)
	local card = Instance.new("Frame", parent)
	card.Size = UDim2.new(1, 0, 0, 38); card.BackgroundColor3 = Color3.fromRGB(18, 21, 34); card.BackgroundTransparency = 0.25; card.ZIndex = 11
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 14)
	addGlassGradient(card, Color3.fromRGB(32, 36, 56), Color3.fromRGB(14, 16, 26), 0.2, 0.45)
	local st = Instance.new("UIStroke", card); st.Color = Color3.fromRGB(255, 255, 255); st.Transparency = 0.9
	local pad = Instance.new("UIPadding", card)
	pad.PaddingTop = UDim.new(0, 8); pad.PaddingBottom = UDim.new(0, 8); pad.PaddingLeft = UDim.new(0, 10); pad.PaddingRight = UDim.new(0, 10)
	local list = Instance.new("UIListLayout", card)
	list.Padding = UDim.new(0, 6); list.SortOrder = Enum.SortOrder.LayoutOrder
	list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		card.Size = UDim2.new(1, 0, 0, list.AbsoluteContentSize.Y + 18)
	end)
	local lbl = Instance.new("TextLabel", card)
	lbl.LayoutOrder = -100; lbl.Size = UDim2.new(1, 0, 0, 15); lbl.BackgroundTransparency = 1
	lbl.Text = string.upper(title); lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 9.5; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 12
	RegisterThemeText(lbl)
	return card
end

local function CreateLabel(parent, text)
	local lbl = Instance.new("TextLabel", parent)
	lbl.Size = UDim2.new(1, 0, 0, 18); lbl.BackgroundTransparency = 1
	lbl.Text = text; lbl.Font = State.Font; lbl.TextSize = 10.5; lbl.TextColor3 = Color3.fromRGB(205, 210, 232); lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 12
	return lbl
end

local function CreateToggle(parent, key, text, default, cb)
	local s = (default == true)
	local row = Instance.new("Frame", parent)
	row.Size = UDim2.new(1, 0, 0, 32); row.BackgroundColor3 = Color3.fromRGB(24, 28, 44); row.BackgroundTransparency = 0.32; row.ZIndex = 12
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 10)
	local lbl = Instance.new("TextLabel", row)
	lbl.Size = UDim2.new(1, -62, 1, 0); lbl.Position = UDim2.fromOffset(10, 0); lbl.BackgroundTransparency = 1
	lbl.Text = text; lbl.Font = State.Font; lbl.TextSize = 10.5; lbl.TextColor3 = Color3.fromRGB(238, 240, 252); lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 13
	local pill = Instance.new("TextButton", row)
	pill.Size = UDim2.fromOffset(44, 22); pill.Position = UDim2.new(1, -52, 0.5, -11)
	pill.BackgroundColor3 = s and State.Accent or Color3.fromRGB(42, 46, 66); pill.Text = ""; pill.ZIndex = 13
	Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)
	if s then SetActiveToggle(pill, true) end
	local function apply(ns, silent)
		s = (ns == true)
		SetActiveToggle(pill, s)
		if not s then pill.BackgroundColor3 = Color3.fromRGB(42, 46, 66) end
		if not silent then
			if cb then cb(s) end
			if ThemeRegistry.TriggerSave then ThemeRegistry.TriggerSave() end
		end
	end
	ConnectButton(pill, function() apply(not s, false) end)
	local api = { Set = apply, Get = function() return s end }
	if key then Controls[key] = api end
	return api
end

local function CreateSlider(parent, key, text, minV, maxV, defV, cb)
	local val = math.clamp(defV or minV, minV, maxV)
	local box = Instance.new("Frame", parent)
	box.Size = UDim2.new(1, 0, 0, 42); box.BackgroundColor3 = Color3.fromRGB(24, 28, 44); box.BackgroundTransparency = 0.32; box.ZIndex = 12
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 10)
	local lbl = Instance.new("TextLabel", box)
	lbl.Size = UDim2.new(1, -20, 0, 16); lbl.Position = UDim2.fromOffset(10, 3); lbl.BackgroundTransparency = 1
	lbl.Text = text .. ": " .. tostring(val); lbl.Font = State.Font; lbl.TextSize = 10.5; lbl.TextColor3 = Color3.fromRGB(224, 228, 246); lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 13
	local track = Instance.new("TextButton", box)
	track.Size = UDim2.new(1, -20, 0, 10); track.Position = UDim2.fromOffset(10, 24); track.BackgroundColor3 = Color3.fromRGB(42, 46, 66); track.Text = ""; track.ZIndex = 13
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
	local fill = Instance.new("Frame", track)
	fill.Size = UDim2.fromScale((val - minV) / math.max(maxV - minV, 0.001), 1); fill.ZIndex = 14
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	RegisterThemeFill(fill)
	local function setV(nv, silent)
		val = math.clamp(math.floor((nv + 0.5) * 100) / 100, minV, maxV)
		if maxV - minV >= 5 then val = math.floor(val + 0.5) end
		fill.Size = UDim2.fromScale((val - minV) / math.max(maxV - minV, 0.001), 1)
		lbl.Text = text .. ": " .. tostring(val)
		if not silent then
			if cb then cb(val) end
			if ThemeRegistry.TriggerSave then ThemeRegistry.TriggerSave() end
		end
	end
	local sliding = false
	track.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			sliding = true
			setV(minV + (maxV - minV) * math.clamp((inp.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1), false)
		end
	end)
	trackConn(UserInputService.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then sliding = false end
	end))
	trackConn(UserInputService.InputChanged:Connect(function(inp)
		if sliding and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
			setV(minV + (maxV - minV) * math.clamp((inp.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1), false)
		end
	end))
	local api = { Set = setV, Get = function() return val end }
	if key then Controls[key] = api end
	return api
end

local function CreateDropdown(parent, key, text, opts, defV, cb)
	local idx = 1
	for i, o in ipairs(opts) do if o == defV then idx = i; break end end
	local cur = opts[idx] or opts[1]
	local b = Instance.new("TextButton", parent)
	b.Size = UDim2.new(1, 0, 0, 32); b.BackgroundColor3 = Color3.fromRGB(26, 30, 48); b.BackgroundTransparency = 0.25
	b.Text = text .. ": " .. tostring(cur); b.Font = State.Font; b.TextSize = 10.5; b.TextColor3 = Color3.fromRGB(255, 255, 255); b.ZIndex = 12
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
	local st = Instance.new("UIStroke", b); st.Color = Color3.fromRGB(255, 255, 255); st.Transparency = 0.9
	local function pick(choice, silent)
		cur = choice
		for i, o in ipairs(opts) do if o == choice then idx = i; break end end
		b.Text = text .. ": " .. tostring(cur)
		if not silent then
			if cb then cb(cur) end
			if ThemeRegistry.TriggerSave then ThemeRegistry.TriggerSave() end
		end
	end
	ConnectButton(b, function()
		if #opts == 0 then return end
		idx = (idx % #opts) + 1
		pick(opts[idx], false)
	end)
	local api = { Set = pick, Get = function() return cur end }
	if key then Controls[key] = api end
	return api
end

local function CreateButton(parent, text, cb)
	local b = Instance.new("TextButton", parent)
	b.Size = UDim2.new(1, 0, 0, 32); b.BackgroundColor3 = Color3.fromRGB(28, 32, 52); b.BackgroundTransparency = 0.22
	b.Text = text; b.Font = Enum.Font.GothamBold; b.TextSize = 10.5; b.TextColor3 = Color3.fromRGB(255, 255, 255); b.ZIndex = 12
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
	local st = Instance.new("UIStroke", b); RegisterThemeStroke(st); st.Transparency = 0.55
	ConnectButton(b, cb)
	return b
end

local function ApplyWallpaperByIndex(idx, silent)
	local clamped = math.clamp(tonumber(idx) or 1, 1, #WALLPAPERS)
	State.BgIdx = clamped
	local wp = WALLPAPERS[clamped]
	if wp and wp.id ~= "" then
		WallpaperImage.Image = wp.id; WallpaperImage.ImageTransparency = 0.25
	else
		WallpaperImage.Image = ""; WallpaperImage.ImageTransparency = 1
	end
	if not silent then Notify("Wallpaper", "Applied: " .. (wp and wp.name or "Default"), 2, false) end
end

local loadSaved = nil

-- Build all 10 tabs in isolated blocks
do
	local homeSec = CreateSection(CreateTabPage("Home", "Home", 1), APP_TITLE .. " (" .. APP_VERSION .. ")")
	CreateLabel(homeSec, "Mobile Glass UI + Aimbot + Buddy Sword X + ESP + Macro")
	CreateLabel(homeSec, "Player: " .. (lp and lp.DisplayName or "Guest"))
	CreateButton(homeSec, "Rejoin Server", function()
		local ts = game:GetService("TeleportService")
		pcall(function() ts:Teleport(game.PlaceId, lp) end)
	end)

	local aimPage = CreateTabPage("Aimbot", "Aimbot", 2)
	local aimSec = CreateSection(aimPage, "Silent Aim, Buddy Sword X & FOV")
	CreateToggle(aimSec, "PlayerAim", "Player Silent Aim", false, function(v)
		AimbotCore.PlayerAimEnabled = v; if v then AimbotCore.startLoop() else AimbotCore.stopLoop() end
	end)
	CreateToggle(aimSec, "NPCAim", "NPC / Enemy Silent Aim", false, function(v)
		AimbotCore.NPCAimEnabled = v; if v then AimbotCore.startLoop() else AimbotCore.stopLoop() end
	end)
	CreateToggle(aimSec, "BuddyX", "Buddy Sword X Always Hit", false, function(v)
		BuddySwordXModule.setEnabled(v)
	end)
	CreateButton(aimSec, "Snap Buddy Sword X to Target Now", function()
		BuddySwordXModule.triggerNow()
	end)
	CreateToggle(aimSec, "TeamCheck", "Team Check", false, function(v) AimbotCore.TeamCheck = v end)
	CreateDropdown(aimSec, "Hitbox", "Hitbox Part", { "Head", "HumanoidRootPart" }, "Head", function(v) AimbotCore.TargetHitbox = v; AimbotCore.TargetPart = v end)
	CreateDropdown(aimSec, "AimMode", "Aim Mode", { "360", "FOV", "180" }, "360", function(v) AimbotCore.AimMode = v end)
	CreateDropdown(aimSec, "Priority", "Priority", { "Nearest", "Low HP", "Looking At Me" }, "Nearest", function(v) AimbotCore.TargetPriority = v end)
	CreateSlider(aimSec, "MaxRange", "Max Range", 100, 3000, 2500, function(v) AimbotCore.MaxRange = v end)
	CreateToggle(aimSec, "Prediction", "Velocity Prediction", true, function(v) AimbotCore.PredictionEnabled = v end)
	CreateSlider(aimSec, "PredAmt", "Prediction Amount", 0, 0.35, 0.12, function(v) AimbotCore.PredictionAmount = v end)
	CreateToggle(aimSec, "FOVVis", "Show FOV Circle", false, function(v) if v then FOVModule.enable() else FOVModule.disable() end end)
	CreateSlider(aimSec, "FOVRad", "FOV Radius", 20, 600, 100, function(v) FOVModule.setRadius(v) end)
	CreateDropdown(aimSec, "FOVMode", "FOV Origin", { "Center", "Mouse" }, "Center", function(v) FOVModule.setMode(v) end)
	CreateToggle(aimSec, "TracersVis", "Show Target Tracers", false, function(v) if v then TracersModule.enable() else TracersModule.disable() end end)

	local pvpPage = CreateTabPage("PvP", "PvP", 3)
	local pvpSec = CreateSection(pvpPage, "Fast Attack & Haki")
	CreateToggle(pvpSec, "FastAtk", "Fast Attack Burst", false, function(v) if v then FastAttackEngine.enable() else FastAttackEngine.disable() end end)
	CreateSlider(pvpSec, "AtkDelay", "Attack Delay (s)", 0.02, 0.25, 0.045, function(v) FastAttackEngine.Cooldown = v; FastAttackEngine.ClickDelay = v end)
	CreateSlider(pvpSec, "AtkRange", "Attack Range", 20, 150, 65, function(v) FastAttackEngine.Distance = v end)
	CreateToggle(pvpSec, "AutoBuso", "Auto Buso", false, function(v) HakiController.SetAutoBuso(v) end)
	CreateToggle(pvpSec, "AutoKen", "Auto Ken", false, function(v) HakiController.SetAutoKen(v) end)
	CreateToggle(pvpSec, "AutoV3", "Auto Race V3", false, function(v) HakiController.SetAutoV3(v) end)
	CreateToggle(pvpSec, "AutoV4", "Auto Race V4", false, function(v) HakiController.SetAutoV4(v) end)

	local macroPage = CreateTabPage("Macro", "Macro", 4)
	local macroSec = CreateSection(macroPage, "Smart Combo Macro")
	local stLbl = CreateLabel(macroSec, "Status: " .. MacroEngine.Status)
	MacroEngine.setStatusCallback(function(t) if stLbl and stLbl.Parent then stLbl.Text = "Status: " .. tostring(t) end end)
	CreateToggle(macroSec, "MacroTrig", "Enable Macro Trigger ([F])", false, function(v) MacroEngine.toggle(v) end)
	CreateToggle(macroSec, "MacroLoop", "Loop Sequence", false, function(v) MacroEngine.Loop = v; MacroEngine.LoopMode = v end)
	CreateDropdown(macroSec, "MacroSlot", "Combo Slot", { "1", "2", "3", "4", "5" }, "1", function(v) MacroEngine.ActiveSlot = tonumber(v) or 1; MacroEngine.Blocks = MacroEngine.Slots[MacroEngine.ActiveSlot].Blocks end)
	CreateToggle(macroSec, "MacroBtn", "Floating Macro Button", false, function(v) MacroEngine.ensureMobileButton(v) end)
	CreateButton(macroSec, "Start / Stop Macro Now", function() MacroEngine.executeCombo() end)
	for bIdx = 1, 5 do
		local blk = MacroEngine.Blocks[bIdx]
		CreateToggle(macroSec, "BlkEn" .. bIdx, "Block " .. bIdx .. " Enabled", blk.Enabled, function(v) MacroEngine.setSlot(bIdx, nil, nil, v) end)
		CreateDropdown(macroSec, "BlkWpn" .. bIdx, "B" .. bIdx .. " Weapon", { "Melee", "Sword", "Fruit", "Gun", "None" }, blk.Weapon, function(v) MacroEngine.setSlot(bIdx, v, nil, nil) end)
		CreateDropdown(macroSec, "BlkSkl" .. bIdx, "B" .. bIdx .. " Skill", { "Z", "X", "C", "V", "F", "Jump", "None" }, blk.Skill, function(v) MacroEngine.setSlot(bIdx, nil, v, nil) end)
	end

	local soruPage = CreateTabPage("Soru", "Soru", 5)
	local soruSec = CreateSection(soruPage, "Flashstep / Soru Controller")
	CreateToggle(soruSec, "SoruInf", "Infinite Soru / Flashstep", false, function(v) SoruController.setInfinite(v) end)
	CreateToggle(soruSec, "SoruAim", "Soru Mouse Aimbot", false, function(v) SoruController.setAimbot(v) end)
	CreateToggle(soruSec, "SoruCombo", "Auto Skill After Soru ([R])", false, function(v) SoruController.setSkillCombo(v) end)
	CreateDropdown(soruSec, "SoruWpn", "Soru Weapon", { "Fruit", "Melee", "Sword", "Gun" }, "Fruit", function(v) SoruController.SkillWeapon = v end)
	CreateDropdown(soruSec, "SoruKey", "Soru Key", { "Z", "X", "C", "V", "F" }, "Z", function(v) SoruController.SkillKey = v end)
	CreateSlider(soruSec, "SoruDelay", "Skill Delay (s)", 0.05, 1.0, 0.25, function(v) SoruController.SkillDelay = v end)

	local espPage = CreateTabPage("Visuals", "Visuals", 6)
	local espSec = CreateSection(espPage, "PvP Player ESP")
	CreateToggle(espSec, "ESPEn", "Enable Player ESP", false, function(v) ESPModule.toggle(v) end)
	CreateDropdown(espSec, "ESPStyle", "ESP Style", { "2D Boxes", "Overhead Billboard" }, "2D Boxes", function(v) ESPModule.Style = v end)
	CreateToggle(espSec, "ESPBoxes", "Boxes", true, function(v) ESPModule.Boxes = v end)
	CreateToggle(espSec, "ESPHealth", "Health Info", true, function(v) ESPModule.Health = v end)
	CreateToggle(espSec, "ESPDist", "Distance", true, function(v) ESPModule.Distance = v end)
	CreateToggle(espSec, "ESPChams", "Highlight Chams", false, function(v) ESPModule.Chams = v end)

	local widPage = CreateTabPage("Widgets", "Widgets", 7)
	local widSec = CreateSection(widPage, "Floating Widgets")
	CreateToggle(widSec, "LockWid", "Lock Widget Positions", false, function(v) WidgetsModule.SetLocked(v) end)
	CreateToggle(widSec, "WidJump", "Super Jump Widget", false, function(v) WidgetsModule.SetVisible("SuperJumpWidget", v) end)
	CreateToggle(widSec, "WidAim", "Aimlock Widget", false, function(v) WidgetsModule.SetVisible("CamlockWidget", v) end)
	CreateToggle(widSec, "WidAtk", "Fast Attack Widget", false, function(v) WidgetsModule.SetVisible("DragonM1Widget", v) end)
	CreateToggle(widSec, "WidMacro", "Macro Widget", false, function(v) WidgetsModule.SetVisible("SanguineWidget", v) end)

	local tweakPage = CreateTabPage("Tweaks", "Tweaks", 8)
	local tweakSec = CreateSection(tweakPage, "Movement & Performance")
	CreateToggle(tweakSec, "WalkEn", "Custom WalkSpeed", false, function(v) MovementEngine.SetWalkSpeed(v) end)
	CreateSlider(tweakSec, "WalkVal", "WalkSpeed", 16, 350, 150, function(v) MovementEngine.SetWalkSpeedValue(v) end)
	CreateToggle(tweakSec, "SJumpEn", "Super Jump Mode", false, function(v) MovementEngine.SetSuperJump(v) end)
	CreateSlider(tweakSec, "SJumpPow", "Super Jump Power", 60, 450, 216, function(v) MovementEngine.SetSuperJumpPower(v) end)
	CreateButton(tweakSec, "Execute Super Jump Now", function() MovementEngine.DoSuperJump() end)
	CreateToggle(tweakSec, "InfJump", "Infinite Jump", false, function(v) MovementEngine.SetInfiniteJump(v) end)
	CreateToggle(tweakSec, "Noclip", "Noclip", false, function(v) MovementEngine.SetNoclip(v) end)
	CreateToggle(tweakSec, "WaterWalk", "Walk on Water", false, function(v) MovementEngine.SetWalkOnWater(v) end)
	CreateToggle(tweakSec, "AntiLava", "Anti Lava", false, function(v) MovementEngine.SetAntiLava(v) end)
	CreateToggle(tweakSec, "FlyEn", "Flight Mode", false, function(v) MovementEngine.SetFly(v) end)
	CreateSlider(tweakSec, "FlySpd", "Fly Speed", 20, 250, 70, function(v) MovementEngine.SetFlySpeed(v) end)
	CreateToggle(tweakSec, "FFlags", "FPS Boost & FFlags", false, function(v) ClientTweaks.SetFFlags1(v) end)
	CreateToggle(tweakSec, "NoAnim", "Disable Non-Attack Anims", false, function(v) ClientTweaks.SetNoAnimations(v) end)
	CreateToggle(tweakSec, "NoShake", "Disable Camera Shake", false, function(v) ClientTweaks.SetNoCameraShake(v) end)
	CreateToggle(tweakSec, "MuteMusic", "Mute Background Music", false, function(v) ClientTweaks.SetMuteBackgroundMusic(v) end)
	CreateToggle(tweakSec, "ShowFPS", "Show FPS & Ping Counter", false, function(v) SetFPSPingVisible(v) end)

	local savePage = CreateTabPage("AutoSave", "Auto Save", 9)
	local saveSec = CreateSection(savePage, "Disk Config Persistence")

	local exWrite = writefile or write_file or (syn and syn.writefile)
	local exRead = readfile or read_file or (syn and syn.readfile)
	local exIsFile = isfile or is_file or (syn and syn.isfile)
	local exMakeDir = makefolder or make_folder or (syn and syn.makefolder)
	local exIsDir = isfolder or is_folder or (syn and syn.isfolder)

	local function saveNow(manual)
		if (State.SuspendSave and not manual) or (not State.AutoSaveEnabled and not manual) or not exWrite then return end
		pcall(function()
			if exMakeDir and exIsDir and not exIsDir(CONFIG_FOLDER) then exMakeDir(CONFIG_FOLDER) end
			local data = {
				theme = State.ThemeName, font = State.FontName, bgIdx = State.BgIdx, rain = State.RainEnabled, rainCount = State.MaxRainDrops,
				playerAim = AimbotCore.PlayerAimEnabled, npcAim = AimbotCore.NPCAimEnabled, buddyX = BuddySwordXModule.Enabled, teamCheck = AimbotCore.TeamCheck,
				hitbox = AimbotCore.TargetHitbox, aimMode = AimbotCore.AimMode, priority = AimbotCore.TargetPriority,
				maxRange = AimbotCore.MaxRange, pred = AimbotCore.PredictionEnabled, predAmt = AimbotCore.PredictionAmount,
				fovVis = FOVModule.Enabled, fovRad = FOVModule.Radius, fovMode = FOVModule.Mode, tracers = TracersModule.Enabled,
				fastAtk = FastAttackEngine.Enabled, atkDelay = FastAttackEngine.Cooldown, atkRange = FastAttackEngine.Distance,
				buso = HakiController.AutoBusoEnabled, ken = HakiController.AutoKenEnabled, v3 = HakiController.AutoV3Enabled, v4 = HakiController.AutoV4Enabled,
				macroTrig = MacroEngine.Enabled, macroLoop = MacroEngine.Loop, macroSlot = MacroEngine.ActiveSlot, macroBtn = MacroEngine.ShowMobileButton,
				soruInf = SoruController.InfiniteEnabled, soruAim = SoruController.AimbotEnabled, soruCombo = SoruController.SkillComboEnabled,
				soruWpn = SoruController.SkillWeapon, soruKey = SoruController.SkillKey, soruDelay = SoruController.SkillDelay,
				espEn = ESPModule.Enabled, espStyle = ESPModule.Style, espBoxes = ESPModule.Boxes, espHealth = ESPModule.Health, espDist = ESPModule.Distance, espChams = ESPModule.Chams,
				lockWid = WidgetsModule.Locked,
				walkEn = MovementEngine.WalkSpeedEnabled, walkVal = MovementEngine.WalkSpeedValue,
				sJumpEn = MovementEngine.SuperJumpEnabled, sJumpPow = MovementEngine.SuperJumpPower,
				infJump = MovementEngine.InfiniteJumpEnabled, noclip = MovementEngine.NoclipEnabled,
				waterWalk = MovementEngine.WalkOnWaterEnabled, antiLava = MovementEngine.AntiLavaEnabled,
				flyEn = MovementEngine.FlyEnabled, flySpd = MovementEngine.FlySpeed,
				fflags = ClientTweaks.FFlags1Enabled, noAnim = ClientTweaks.NoAnimEnabled, noShake = ClientTweaks.NoCameraShakeEnabled,
				muteMusic = ClientTweaks.MuteBackgroundMusicEnabled, showFPS = State.ShowFPS,
			}
			exWrite(CONFIG_FILE, HttpService:JSONEncode(data))
			if manual then Notify("Auto Save", "Configuration saved.", 2, true) end
		end)
	end

	loadSaved = function()
		if not (exIsFile and exRead) then return false end
		local ok, raw = pcall(function() return exIsFile(CONFIG_FILE) and exRead(CONFIG_FILE) or nil end)
		if not ok or type(raw) ~= "string" or #raw < 3 then return false end
		local okDec, d = pcall(function() return HttpService:JSONDecode(raw) end)
		if not okDec or type(d) ~= "table" then return false end
		State.SuspendSave = true
		pcall(function()
			if d.theme and Controls.ThemePick then Controls.ThemePick.Set(d.theme, false) end
			if d.font and Controls.FontPick then Controls.FontPick.Set(d.font, false) end
			if type(d.bgIdx) == "number" then ApplyWallpaperByIndex(d.bgIdx, true) end
			if type(d.rain) == "boolean" then State.RainEnabled = d.rain; if Controls.RainEn then Controls.RainEn.Set(d.rain, true) end end
			if type(d.rainCount) == "number" then State.MaxRainDrops = d.rainCount; if Controls.RainCnt then Controls.RainCnt.Set(d.rainCount, true) end end
			local function setTog(k, v, fn) if type(v) == "boolean" then if Controls[k] then Controls[k].Set(v, true) end; if fn then fn(v) end end end
			local function setSld(k, v, fn) if type(v) == "number" then if Controls[k] then Controls[k].Set(v, true) end; if fn then fn(v) end end end
			local function setDrp(k, v, fn) if v ~= nil then if Controls[k] then Controls[k].Set(v, true) end; if fn then fn(v) end end end

			setTog("PlayerAim", d.playerAim, function(v) AimbotCore.PlayerAimEnabled = v; if v then AimbotCore.startLoop() else AimbotCore.stopLoop() end end)
			setTog("NPCAim", d.npcAim, function(v) AimbotCore.NPCAimEnabled = v; if v then AimbotCore.startLoop() else AimbotCore.stopLoop() end end)
			setTog("BuddyX", d.buddyX, function(v) BuddySwordXModule.setEnabled(v) end)
			setTog("TeamCheck", d.teamCheck, function(v) AimbotCore.TeamCheck = v end)
			setDrp("Hitbox", d.hitbox, function(v) AimbotCore.TargetHitbox = v; AimbotCore.TargetPart = v end)
			setDrp("AimMode", d.aimMode, function(v) AimbotCore.AimMode = v end)
			setDrp("Priority", d.priority, function(v) AimbotCore.TargetPriority = v end)
			setSld("MaxRange", d.maxRange, function(v) AimbotCore.MaxRange = v end)
			setTog("Prediction", d.pred, function(v) AimbotCore.PredictionEnabled = v end)
			setSld("PredAmt", d.predAmt, function(v) AimbotCore.PredictionAmount = v end)
			setTog("FOVVis", d.fovVis, function(v) if v then FOVModule.enable() else FOVModule.disable() end end)
			setSld("FOVRad", d.fovRad, function(v) FOVModule.setRadius(v) end)
			setDrp("FOVMode", d.fovMode, function(v) FOVModule.setMode(v) end)
			setTog("TracersVis", d.tracers, function(v) if v then TracersModule.enable() else TracersModule.disable() end end)

			setTog("FastAtk", d.fastAtk, function(v) if v then FastAttackEngine.enable() else FastAttackEngine.disable() end end)
			setSld("AtkDelay", d.atkDelay, function(v) FastAttackEngine.Cooldown = v; FastAttackEngine.ClickDelay = v end)
			setSld("AtkRange", d.atkRange, function(v) FastAttackEngine.Distance = v end)
			setTog("AutoBuso", d.buso, HakiController.SetAutoBuso)
			setTog("AutoKen", d.ken, HakiController.SetAutoKen)
			setTog("AutoV3", d.v3, HakiController.SetAutoV3)
			setTog("AutoV4", d.v4, HakiController.SetAutoV4)

			setTog("MacroTrig", d.macroTrig, MacroEngine.toggle)
			setTog("MacroLoop", d.macroLoop, function(v) MacroEngine.Loop = v; MacroEngine.LoopMode = v end)
			if type(d.macroSlot) == "number" then MacroEngine.ActiveSlot = d.macroSlot; MacroEngine.Blocks = MacroEngine.Slots[d.macroSlot].Blocks; if Controls.MacroSlot then Controls.MacroSlot.Set(tostring(d.macroSlot), true) end end
			setTog("MacroBtn", d.macroBtn, MacroEngine.ensureMobileButton)

			setTog("SoruInf", d.soruInf, SoruController.setInfinite)
			setTog("SoruAim", d.soruAim, SoruController.setAimbot)
			setTog("SoruCombo", d.soruCombo, SoruController.setSkillCombo)
			setDrp("SoruWpn", d.soruWpn, function(v) SoruController.SkillWeapon = v end)
			setDrp("SoruKey", d.soruKey, function(v) SoruController.SkillKey = v end)
			setSld("SoruDelay", d.soruDelay, function(v) SoruController.SkillDelay = v end)

			setTog("ESPEn", d.espEn, ESPModule.toggle)
			setDrp("ESPStyle", d.espStyle, function(v) ESPModule.Style = v end)
			setTog("ESPBoxes", d.espBoxes, function(v) ESPModule.Boxes = v end)
			setTog("ESPHealth", d.espHealth, function(v) ESPModule.Health = v end)
			setTog("ESPDist", d.espDist, function(v) ESPModule.Distance = v end)
			setTog("ESPChams", d.espChams, function(v) ESPModule.Chams = v end)

			setTog("LockWid", d.lockWid, WidgetsModule.SetLocked)
			setTog("WalkEn", d.walkEn, function(v) MovementEngine.SetWalkSpeed(v) end)
			setSld("WalkVal", d.walkVal, MovementEngine.SetWalkSpeedValue)
			setTog("SJumpEn", d.sJumpEn, function(v) MovementEngine.SetSuperJump(v) end)
			setSld("SJumpPow", d.sJumpPow, MovementEngine.SetSuperJumpPower)
			setTog("InfJump", d.infJump, MovementEngine.SetInfiniteJump)
			setTog("Noclip", d.noclip, MovementEngine.SetNoclip)
			setTog("WaterWalk", d.waterWalk, MovementEngine.SetWalkOnWater)
			setTog("AntiLava", d.antiLava, MovementEngine.SetAntiLava)
			setTog("FlyEn", d.flyEn, function(v) MovementEngine.SetFly(v) end)
			setSld("FlySpd", d.flySpd, MovementEngine.SetFlySpeed)

			setTog("FFlags", d.fflags, ClientTweaks.SetFFlags1)
			setTog("NoAnim", d.noAnim, ClientTweaks.SetNoAnimations)
			setTog("NoShake", d.noShake, ClientTweaks.SetNoCameraShake)
			setTog("MuteMusic", d.muteMusic, ClientTweaks.SetMuteBackgroundMusic)
			setTog("ShowFPS", d.showFPS, SetFPSPingVisible)
		end)
		State.SuspendSave = false
		return true
	end

	ThemeRegistry.TriggerSave = function() saveNow(false) end

	CreateToggle(saveSec, "AutoSaveEn", "Auto Save Settings", true, function(v) State.AutoSaveEnabled = v; if v then saveNow(false) end end)
	CreateButton(saveSec, "Save Config Now", function() saveNow(true) end)
	CreateButton(saveSec, "Load Saved Config", function()
		if loadSaved() then Notify("Auto Save", "Loaded saved configuration.", 2, true)
		else Notify("Auto Save", "No saved config file found.", 2, true) end
	end)

	local themePage = CreateTabPage("Themes", "Themes", 10)
	local themeSec = CreateSection(themePage, "Themes, Wallpapers & Rain")
	CreateDropdown(themeSec, "ThemePick", "Accent Color", THEME_ORDER, State.ThemeName, function(v) ApplyTheme(v) end)
	CreateDropdown(themeSec, "FontPick", "UI Font", FONT_ORDER, State.FontName, function(v) ApplyFont(v) end)
	CreateButton(themeSec, "Reset Theme to Cyan", function() ResetTheme(); if Controls.ThemePick then Controls.ThemePick.Set("Cyan", true) end end)
	local wpNames = {}
	for _, w in ipairs(WALLPAPERS) do table.insert(wpNames, w.name) end
	CreateDropdown(themeSec, "WallPick", "Wallpaper", wpNames, WALLPAPERS[1].name, function(choice)
		for i, w in ipairs(WALLPAPERS) do if w.name == choice then ApplyWallpaperByIndex(i, false); break end end
	end)
	CreateToggle(themeSec, "RainEn", "Rain Particles", State.RainEnabled, function(v) State.RainEnabled = v; refreshRain() end)
	CreateSlider(themeSec, "RainCnt", "Rain Drops", 1, State.RainPoolCapacity, State.MaxRainDrops, function(v) State.MaxRainDrops = v; refreshRain() end)
end

-- Rainbow theme loop
do
	local last = 0
	trackConn(RunService.RenderStepped:Connect(function()
		if not State.Running or not State.Rainbow then return end
		local now = os.clock()
		if now - last < 0.05 then return end
		last = now
		State.Accent = Color3.fromHSV((now * State.RainbowSpeed) % 1, 0.85, 1)
		UpdateThemeColors()
	end))
end

_G.EtherealHub = {
	Version = APP_VERSION,
	AimbotCore = AimbotCore,
	BuddySwordXModule = BuddySwordXModule,
	FOVModule = FOVModule,
	TracersModule = TracersModule,
	ESPModule = ESPModule,
	FastAttack = FastAttackEngine,
	HakiController = HakiController,
	SoruController = SoruController,
	MacroEngine = MacroEngine,
	MovementEngine = MovementEngine,
	ClientTweaks = ClientTweaks,
	WidgetsModule = WidgetsModule,
}

task.defer(function()
	if not State.Running then return end
	pcall(function() SelectTab("Home") end)
	pcall(maximizeUI)
	task.delay(0.15, function()
		if State.Running and loadSaved then pcall(loadSaved) end
		if State.Running then Notify(APP_TITLE, "Version " .. APP_VERSION .. " ready.") end
	end)
end)

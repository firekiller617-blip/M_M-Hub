--!nocheck
--[[ ETHEREAL HUB | Modern Glass UI + Live Wallpapers + Aimbot + ESP + Client Tweaks + Soru + Movement + Widgets + Auto Save + Smart Macro + Auto Buso + Auto Ken + Auto V3 + Auto V4 ]]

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
local APP_VERSION = "v4.5"
local APP_AUTHOR = "ETHEREAL HUB"
local DEFAULT_WALLPAPER_ID = "rbxassetid://103674761222554"
local DEFAULT_LOGO_ID = "rbxassetid://133155251609559"
local GITHUB_REPO_RAW = "https://raw.githubusercontent.com/instagramusa/D/main"
local FONT_ORDER = { "Gotham", "GothamBold", "GothamBlack", "SourceSans", "Code" }

local lp = Players.LocalPlayer
local camera = Workspace.CurrentCamera
local parentGui = nil
pcall(function() if gethui then parentGui = gethui() end end)
if not parentGui then pcall(function() parentGui = CoreGui end) end
if not parentGui and lp then pcall(function() parentGui = lp:WaitForChild("PlayerGui", 5) end) end

-- Clean up previous instances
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
	RainEnabled = true,
	MaxRainDrops = 14,
	IntroCompleted = false,
	UiReady = false,
	UiOpened = false,
	SuspendSave = false,
	AutoSaveEnabled = true,
	ShowFPS = false,
}

local ActiveConnections = {}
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
		local now = os.clock()
		if now - lastActivation < 0.2 then return end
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
				if dist < 16 then activate() end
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
		toggle.BackgroundColor3 = Color3.fromRGB(30, 28, 42)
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
		_G.EtherealHub_CustomWalkSpeed = Engine.WalkSpeedEnabled
		_G.EtherealHub_WalkSpeedVal = Engine.WalkSpeedValue
		if not Engine.WalkSpeedEnabled then
			pcall(function() local _, hum = getChar(); if hum then hum.WalkSpeed = 16 end end)
		end
		syncStepped()
	end

	function Engine.SetWalkSpeedValue(val)
		Engine.WalkSpeedValue = tonumber(val) or 150
		_G.EtherealHub_WalkSpeedVal = Engine.WalkSpeedValue
	end

	function Engine.SetDashLength(enabled, value)
		Engine.DashLengthEnabled = (enabled == true)
		if value then Engine.DashLengthValue = tonumber(value) or 30 end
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
					task.wait(0.2)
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
			local existing = hrp:FindFirstChild("EtherealSuperJump")
			if existing then existing:Destroy() end
			local power = Engine.SuperJumpPower or 216
			local bv = Instance.new("BodyVelocity")
			bv.Name = "EtherealSuperJump"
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
		_G.EtherealHub_SuperJump = Engine.SuperJumpEnabled
		_G.EtherealHub_SuperJumpPower = Engine.SuperJumpPower
		local ew = _G.EtherealHub_ExtraWidgets
		if ew and ew.SetSuperJumpWidgetVisible then pcall(ew.SetSuperJumpWidgetVisible, Engine.SuperJumpEnabled) end
	end

	function Engine.SetSuperJumpPower(power)
		Engine.SuperJumpPower = tonumber(power) or 216
		_G.EtherealHub_SuperJumpPower = Engine.SuperJumpPower
	end

	function Engine.SetInfiniteJump(enabled)
		Engine.InfiniteJumpEnabled = (enabled == true)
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
		syncStepped()
	end

	local function getWaterPlatform()
		if Engine.WaterPlatform and Engine.WaterPlatform.Parent then return Engine.WaterPlatform end
		local plat = Instance.new("Part")
		plat.Name = "EtherealWaterPlatform"
		plat.Size = Vector3.new(200, 1, 200)
		plat.Transparency = 1; plat.Anchored = true; plat.CanCollide = false; plat.CanTouch = false; plat.CanQuery = false; plat.CastShadow = false
		plat.Parent = Workspace
		Engine.WaterPlatform = plat
		return plat
	end

	function Engine.SetWalkOnWater(enabled)
		Engine.WalkOnWaterEnabled = (enabled == true)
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
		if Engine.FlyEnabled and State.Running then
			local char, hum, hrp = getChar()
			if not char or not hum or not hrp then return end
			if not Engine.FlyBodyVelocity or not Engine.FlyBodyVelocity.Parent then
				local bv = Instance.new("BodyVelocity")
				bv.Name = "EtherealFlyVelocity"; bv.MaxForce = Vector3.one * 1e6; bv.Velocity = Vector3.zero; bv.Parent = hrp
				Engine.FlyBodyVelocity = bv
			end
			if not Engine.FlyBodyGyro or not Engine.FlyBodyGyro.Parent then
				local bg = Instance.new("BodyGyro")
				bg.Name = "EtherealFlyGyro"; bg.MaxTorque = Vector3.one * 1e6; bg.P = 10000; bg.Parent = hrp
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

	function Engine.SetFlySpeed(speed) Engine.FlySpeed = tonumber(speed) or 70 end

	function Engine.ResetAll()
		Engine.SetWalkSpeed(false, 150); Engine.SetDashLength(false, 30); Engine.SetSuperJump(false, 216)
		Engine.SetInfiniteJump(false); Engine.SetNoclip(false); Engine.SetWalkOnWater(false)
		Engine.SetAntiLava(false); Engine.SetFly(false, 70)
		pcall(function() local _, hum = getChar(); if hum then hum.WalkSpeed = 16; hum.JumpPower = 50 end end)
	end

	return Engine
end)()

-- ============================================================
-- CLIENT TWEAKS MODULE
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
			Lighting.FogStart = 0; Lighting.FogEnd = 1e5; Lighting.Brightness = 1; Lighting.GlobalShadows = false
			for _, eff in ipairs(Lighting:GetDescendants()) do
				if eff:IsA("Atmosphere") then eff.Density = 0; eff.Haze = 0; eff.Glare = 0; eff.Offset = 0
				elseif eff:IsA("BlurEffect") then eff.Size = 0
				elseif eff:IsA("BloomEffect") then eff.Intensity = 0; eff.Size = 0; eff.Threshold = 1
				elseif eff:IsA("DepthOfFieldEffect") then eff.InFocusRadius = 1e5
				elseif eff:IsA("SunRaysEffect") then eff.Intensity = 0
				elseif eff:IsA("ColorCorrectionEffect") then eff.Brightness = 0; eff.Contrast = 0; eff.Saturation = 0 end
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
				local sff = (type(setfflag) == "function" and setfflag) or getExecFn("setfflag")
				if sff then
					pcall(sff, "DFIntTaskSchedulerTargetFps", "120")
					pcall(sff, "FIntRenderShadowIntensity", "0")
					pcall(sff, "FFlagGlobalWindRendering", "False")
					pcall(sff, "FIntFRMMinGrassDistance", "0")
					pcall(sff, "FIntFRMMaxGrassDistance", "0")
				end
				settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
				local terrain = Workspace:FindFirstChildOfClass("Terrain")
				if terrain then terrain.WaterWaveSize = 0; terrain.WaterWaveSpeed = 0; terrain.WaterReflectance = 0 end
			end)
			clearAtmosphere()
			task.spawn(function()
				for i, v in ipairs(Workspace:GetDescendants()) do
					if not Tweaks.FFlags1Enabled or not State.Running then break end
					optimizePart(v); handleDebris(v)
					if i % 250 == 0 then RunService.Heartbeat:Wait() end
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
			pcall(function()
				Lighting.GlobalShadows = true; Lighting.Brightness = 2
				settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic
			end)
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
-- HAKI & FAST ATTACK CONTROLLERS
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
-- UI FRAMEWORK & TABS (SCOPED TO PREVENT REGISTER OVERFLOW)
-- ============================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "EtherealHub_UI"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 10000
ScreenGui.IgnoreGuiInset = true
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() ScreenGui.Parent = parentGui end)

local Notify
do
	local ToastContainer = Instance.new("Frame", ScreenGui)
	ToastContainer.Name = "ToastContainer"
	ToastContainer.Size = UDim2.new(0, 224, 1, -36)
	ToastContainer.Position = UDim2.new(1, -240, 0, 18)
	ToastContainer.BackgroundTransparency = 1
	ToastContainer.ZIndex = 500
	Instance.new("UIListLayout", ToastContainer).VerticalAlignment = Enum.VerticalAlignment.Bottom

	local activeToast, activeTimer = nil, nil
	Notify = function(titleText, msgText, duration, force)
		if State.SuspendSave and not force then return end
		duration = duration or 2.5
		if activeTimer then pcall(task.cancel, activeTimer); activeTimer = nil end
		if activeToast and activeToast.Parent then pcall(function() activeToast:Destroy() end); activeToast = nil end
		local toast = Instance.new("Frame", ToastContainer)
		toast.Size = UDim2.new(1, 0, 0, 48)
		toast.BackgroundColor3 = Color3.fromRGB(14, 14, 24)
		toast.BackgroundTransparency = 0.2
		Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 12)
		RegisterThemeStroke(Instance.new("UIStroke", toast))
		local tLbl = Instance.new("TextLabel", toast)
		tLbl.Size = UDim2.new(1, -24, 0, 16); tLbl.Position = UDim2.new(0, 12, 0, 7)
		tLbl.BackgroundTransparency = 1; tLbl.Text = titleText; tLbl.Font = Enum.Font.GothamBold; tLbl.TextSize = 11
		tLbl.TextColor3 = Color3.fromRGB(255, 255, 255); tLbl.TextXAlignment = Enum.TextXAlignment.Left
		local mLbl = Instance.new("TextLabel", toast)
		mLbl.Size = UDim2.new(1, -24, 0, 14); mLbl.Position = UDim2.new(0, 12, 0, 24)
		mLbl.BackgroundTransparency = 1; mLbl.Text = msgText; mLbl.Font = Enum.Font.Gotham; mLbl.TextSize = 9.5
		mLbl.TextColor3 = Color3.fromRGB(185, 185, 210); mLbl.TextXAlignment = Enum.TextXAlignment.Left
		activeToast = toast
		activeTimer = task.delay(duration, function()
			if toast and toast.Parent then pcall(function() toast:Destroy() end) end
			if activeToast == toast then activeToast = nil end
		end)
	end
end

local FPSPingOverlay = Instance.new("Frame", ScreenGui)
FPSPingOverlay.Name = "EtherealHub_FPSPingOverlay"
FPSPingOverlay.Size = UDim2.fromOffset(156, 26); FPSPingOverlay.Position = UDim2.fromOffset(16, 56)
FPSPingOverlay.BackgroundColor3 = Color3.fromRGB(14, 14, 24); FPSPingOverlay.BackgroundTransparency = 0.3
FPSPingOverlay.Visible = false; FPSPingOverlay.ZIndex = 50
Instance.new("UICorner", FPSPingOverlay).CornerRadius = UDim.new(0, 9)
RegisterThemeStroke(Instance.new("UIStroke", FPSPingOverlay))
local fpsLabel = Instance.new("TextLabel", FPSPingOverlay)
fpsLabel.Size = UDim2.fromScale(1, 1); fpsLabel.BackgroundTransparency = 1
fpsLabel.Font = Enum.Font.GothamBold; fpsLabel.TextSize = 10; fpsLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
fpsLabel.Text = "FPS: -- | PING: --ms"
local fpsConn = nil
local function SetFPSPingVisible(show)
	State.ShowFPS = (show == true)
	FPSPingOverlay.Visible = State.ShowFPS
	if State.ShowFPS and not fpsConn then
		local last = 0
		fpsConn = RunService.RenderStepped:Connect(function(dt)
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
FloatingOpen.Name = "FloatingOpen"
FloatingOpen.Size = UDim2.fromOffset(46, 46); FloatingOpen.Position = UDim2.new(0, 16, 0.22, 0)
FloatingOpen.BackgroundColor3 = Color3.fromRGB(14, 14, 24); FloatingOpen.BackgroundTransparency = 0.2
FloatingOpen.Image = DEFAULT_LOGO_ID; FloatingOpen.ScaleType = Enum.ScaleType.Crop; FloatingOpen.Visible = false; FloatingOpen.ZIndex = 100
Instance.new("UICorner", FloatingOpen).CornerRadius = UDim.new(0, 12)
RegisterThemeStroke(Instance.new("UIStroke", FloatingOpen))

local Main = Instance.new("Frame", ScreenGui)
Main.Name = "EtherealHub_MainWindow"
Main.Visible = false; Main.Size = UDim2.fromOffset(0, 0); Main.Position = UDim2.fromScale(0.5, 0.5)
Main.BackgroundColor3 = Color3.fromRGB(10, 10, 18); Main.BackgroundTransparency = 0.18
Main.ClipsDescendants = true; Main.Active = true
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 20)
RegisterThemeStroke(Instance.new("UIStroke", Main))

local MainScale = Instance.new("UIScale", Main)
if camera then
	local function updateScale()
		local vp = camera.ViewportSize
		MainScale.Scale = math.clamp(math.min((vp.X - 24) / 456, (vp.Y - 24) / 316), 0.65, 1)
	end
	updateScale()
	trackConn(camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale))
end

local WallpaperImage = Instance.new("ImageLabel", Main)
WallpaperImage.Name = "WallpaperImage"
WallpaperImage.AnchorPoint = Vector2.new(0.5, 0.5); WallpaperImage.Size = UDim2.new(1.16, 0, 1.16, 0); WallpaperImage.Position = UDim2.fromScale(0.5, 0.5)
WallpaperImage.BackgroundTransparency = 1; WallpaperImage.ImageTransparency = 1; WallpaperImage.ScaleType = Enum.ScaleType.Crop; WallpaperImage.ZIndex = 0

local Header = Instance.new("Frame", Main)
Header.Name = "Header"; Header.Size = UDim2.new(1, 0, 0, 44); Header.BackgroundTransparency = 1; Header.ZIndex = 15

local Title = Instance.new("TextLabel", Header)
Title.Position = UDim2.new(0, 16, 0, 7); Title.Size = UDim2.new(0, 220, 0, 16); Title.BackgroundTransparency = 1
Title.Text = APP_TITLE .. " • " .. APP_VERSION; Title.Font = Enum.Font.GothamBlack; Title.TextSize = 13
Title.TextColor3 = Color3.fromRGB(255, 255, 255); Title.TextXAlignment = Enum.TextXAlignment.Left; Title.ZIndex = 16

local SubTitle = Instance.new("TextLabel", Header)
SubTitle.Position = UDim2.new(0, 16, 0, 23); SubTitle.Size = UDim2.new(0, 200, 0, 12); SubTitle.BackgroundTransparency = 1
SubTitle.Text = "by " .. APP_AUTHOR .. " • Glass & Live UI"; SubTitle.Font = Enum.Font.GothamBold; SubTitle.TextSize = 8.5
SubTitle.TextXAlignment = Enum.TextXAlignment.Left; SubTitle.ZIndex = 16
RegisterThemeText(SubTitle)

local function minimizeUI()
	TweenService:Create(Main, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.In), { Size = UDim2.fromOffset(0, 0), Position = UDim2.fromScale(0.5, 0.5) }):Play()
	task.wait(0.22)
	Main.Visible = false; FloatingOpen.Visible = true
	Notify(APP_TITLE, "Minimized to dock button.")
end

local function maximizeUI()
	FloatingOpen.Visible = false; Main.Visible = true; Main.Size = UDim2.fromOffset(0, 0); Main.Position = UDim2.fromScale(0.5, 0.5)
	TweenService:Create(Main, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(456, 316), Position = UDim2.new(0.5, -228, 0.5, -158) }):Play()
end

local function fullCloseUI()
	State.Running = false
	SetFPSPingVisible(false)
	MovementEngine.ResetAll()
	HakiController.DisableAll()
	ClientTweaks.ResetAll()
	FastAttackEngine.disable()
	for _, c in ipairs(ActiveConnections) do pcall(function() c:Disconnect() end) end
	table.clear(ActiveConnections)
	pcall(function() ScreenGui:Destroy() end)
end

local function makeHeaderBtn(sym, offX, col, cb)
	local b = Instance.new("TextButton", Header)
	b.Size = UDim2.fromOffset(25, 25); b.Position = UDim2.new(1, offX, 0.5, -12.5)
	b.BackgroundColor3 = Color3.fromRGB(18, 18, 30); b.BackgroundTransparency = 0.35
	b.Text = sym; b.Font = Enum.Font.GothamBold; b.TextSize = 12; b.TextColor3 = col; b.ZIndex = 16
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
	Instance.new("UIStroke", b).Color = col
	ConnectButton(b, cb)
end
makeHeaderBtn("-", -62, Color3.fromRGB(255, 255, 255), minimizeUI)
makeHeaderBtn("X", -32, Color3.fromRGB(255, 85, 85), fullCloseUI)
ConnectButton(FloatingOpen, maximizeUI)

-- Dragging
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
Dock.Name = "BottomDock"; Dock.Size = UDim2.new(0, 102, 1, -54); Dock.Position = UDim2.fromOffset(8, 46)
Dock.BackgroundColor3 = Color3.fromRGB(14, 14, 24); Dock.BackgroundTransparency = 0.45; Dock.ScrollBarThickness = 0; Dock.ZIndex = 15
Instance.new("UICorner", Dock).CornerRadius = UDim.new(0, 14)
RegisterThemeStroke(Instance.new("UIStroke", Dock))
local dockList = Instance.new("UIListLayout", Dock)
dockList.Padding = UDim.new(0, 4); dockList.HorizontalAlignment = Enum.HorizontalAlignment.Center
dockList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	Dock.CanvasSize = UDim2.new(0, 0, 0, dockList.AbsoluteContentSize.Y + 12)
end)

local PageContainer = Instance.new("Frame", Main)
PageContainer.Name = "PageContainer"; PageContainer.Size = UDim2.new(1, -124, 1, -54); PageContainer.Position = UDim2.fromOffset(116, 46)
PageContainer.BackgroundTransparency = 1; PageContainer.ZIndex = 10

local Pages, DockButtons = {}, {}
local function SelectTab(id)
	for k, p in pairs(Pages) do p.Visible = (k == id) end
	for k, b in pairs(DockButtons) do
		b.BackgroundColor3 = (k == id) and State.Accent or Color3.fromRGB(22, 22, 36)
	end
end

local function CreateTabPage(id, labelText, order)
	local page = Instance.new("ScrollingFrame", PageContainer)
	page.Name = id .. "Page"; page.Size = UDim2.fromScale(1, 1); page.BackgroundTransparency = 1
	page.ScrollBarThickness = 4; page.Visible = false; page.ZIndex = 10
	local pList = Instance.new("UIListLayout", page)
	pList.Padding = UDim.new(0, 6); pList.SortOrder = Enum.SortOrder.LayoutOrder
	pList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		page.CanvasSize = UDim2.new(0, 0, 0, pList.AbsoluteContentSize.Y + 40)
	end)

	local btn = Instance.new("TextButton", Dock)
	btn.Name = "Dock_" .. id; btn.LayoutOrder = order; btn.Size = UDim2.new(1, -10, 0, 27)
	btn.BackgroundColor3 = Color3.fromRGB(22, 22, 36); btn.Text = labelText; btn.Font = Enum.Font.GothamBold
	btn.TextSize = 10; btn.TextColor3 = Color3.fromRGB(235, 234, 250); btn.ZIndex = 16
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
	ConnectButton(btn, function() SelectTab(id) end)

	Pages[id] = page
	DockButtons[id] = btn
	return page
end

local function CreateSection(parent, title)
	local card = Instance.new("Frame", parent)
	card.Size = UDim2.new(1, 0, 0, 34); card.BackgroundColor3 = Color3.fromRGB(16, 16, 28); card.BackgroundTransparency = 0.42; card.ZIndex = 11
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)
	local pad = Instance.new("UIPadding", card)
	pad.PaddingTop = UDim.new(0, 8); pad.PaddingBottom = UDim.new(0, 8); pad.PaddingLeft = UDim.new(0, 10); pad.PaddingRight = UDim.new(0, 10)
	local list = Instance.new("UIListLayout", card)
	list.Padding = UDim.new(0, 5); list.SortOrder = Enum.SortOrder.LayoutOrder
	list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		card.Size = UDim2.new(1, 0, 0, list.AbsoluteContentSize.Y + 18)
	end)
	local lbl = Instance.new("TextLabel", card)
	lbl.LayoutOrder = -100; lbl.Size = UDim2.new(1, 0, 0, 15); lbl.BackgroundTransparency = 1
	lbl.Text = string.upper(title); lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 9.5; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 12
	RegisterThemeText(lbl)
	return card
end

local function CreateToggle(parent, text, default, cb)
	local s = (default == true)
	local row = Instance.new("Frame", parent)
	row.Size = UDim2.new(1, 0, 0, 27); row.BackgroundColor3 = Color3.fromRGB(22, 22, 36); row.BackgroundTransparency = 0.45; row.ZIndex = 12
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
	local lbl = Instance.new("TextLabel", row)
	lbl.Size = UDim2.new(1, -56, 1, 0); lbl.Position = UDim2.fromOffset(10, 0); lbl.BackgroundTransparency = 1
	lbl.Text = text; lbl.Font = State.Font; lbl.TextSize = 10.5; lbl.TextColor3 = Color3.fromRGB(235, 235, 250); lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 13
	local pill = Instance.new("TextButton", row)
	pill.Size = UDim2.fromOffset(38, 19); pill.Position = UDim2.new(1, -46, 0.5, -9.5)
	pill.BackgroundColor3 = s and State.Accent or Color3.fromRGB(45, 45, 65); pill.Text = ""; pill.ZIndex = 13
	Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)
	if s then SetActiveToggle(pill, true) end
	local function apply(ns, silent)
		s = (ns == true)
		SetActiveToggle(pill, s)
		if not s then pill.BackgroundColor3 = Color3.fromRGB(45, 45, 65) end
		if not silent and cb then cb(s) end
	end
	ConnectButton(pill, function() apply(not s, false) end)
	return { Set = apply, Get = function() return s end }
end

local function CreateSlider(parent, text, minV, maxV, defV, cb)
	local val = math.clamp(defV or minV, minV, maxV)
	local box = Instance.new("Frame", parent)
	box.Size = UDim2.new(1, 0, 0, 36); box.BackgroundColor3 = Color3.fromRGB(22, 22, 36); box.BackgroundTransparency = 0.45; box.ZIndex = 12
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)
	local lbl = Instance.new("TextLabel", box)
	lbl.Size = UDim2.new(1, -20, 0, 15); lbl.Position = UDim2.fromOffset(10, 3); lbl.BackgroundTransparency = 1
	lbl.Text = text .. ": " .. tostring(val); lbl.Font = State.Font; lbl.TextSize = 10; lbl.TextColor3 = Color3.fromRGB(220, 220, 240); lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 13
	local track = Instance.new("TextButton", box)
	track.Size = UDim2.new(1, -20, 0, 7); track.Position = UDim2.fromOffset(10, 22); track.BackgroundColor3 = Color3.fromRGB(42, 42, 62); track.Text = ""; track.ZIndex = 13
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
		if not silent and cb then cb(val) end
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
	return { Set = setV, Get = function() return val end }
end

local function CreateDropdown(parent, text, opts, defV, cb)
	local idx = 1
	for i, o in ipairs(opts) do if o == defV then idx = i; break end end
	local cur = opts[idx] or opts[1]
	local b = Instance.new("TextButton", parent)
	b.Size = UDim2.new(1, 0, 0, 27); b.BackgroundColor3 = Color3.fromRGB(24, 24, 38); b.BackgroundTransparency = 0.35
	b.Text = text .. ": " .. tostring(cur); b.Font = State.Font; b.TextSize = 10.5; b.TextColor3 = Color3.fromRGB(255, 255, 255); b.ZIndex = 12
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
	local function pick(choice, silent)
		cur = choice
		for i, o in ipairs(opts) do if o == choice then idx = i; break end end
		b.Text = text .. ": " .. tostring(cur)
		if not silent and cb then cb(cur) end
	end
	ConnectButton(b, function()
		if #opts == 0 then return end
		idx = (idx % #opts) + 1
		pick(opts[idx], false)
	end)
	return { Set = pick, Get = function() return cur end }
end

local function CreateButton(parent, text, cb)
	local b = Instance.new("TextButton", parent)
	b.Size = UDim2.new(1, 0, 0, 27); b.BackgroundColor3 = Color3.fromRGB(24, 24, 38); b.BackgroundTransparency = 0.35
	b.Text = text; b.Font = Enum.Font.GothamBold; b.TextSize = 10.5; b.TextColor3 = Color3.fromRGB(255, 255, 255); b.ZIndex = 12
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
	ConnectButton(b, cb)
	return b
end

-- Populate tabs inside isolated closures so each chunk stays tiny on locals
do
	local homeSec = CreateSection(CreateTabPage("Home", "Home", 1), APP_TITLE .. " (" .. APP_VERSION .. ")")
	CreateButton(homeSec, "Rejoin Server", function()
		local ts = game:GetService("TeleportService")
		pcall(function() ts:Teleport(game.PlaceId, lp) end)
	end)

	local pvpSec = CreateSection(CreateTabPage("PvP", "PvP", 2), "Fast Attack & Haki")
	CreateToggle(pvpSec, "Fast Attack Burst", false, function(v)
		if v then FastAttackEngine.enable() else FastAttackEngine.disable() end
	end)
	CreateSlider(pvpSec, "Attack Delay (s)", 0.02, 0.25, 0.045, function(v) FastAttackEngine.Cooldown = v; FastAttackEngine.ClickDelay = v end)
	CreateSlider(pvpSec, "Attack Range", 20, 150, 65, function(v) FastAttackEngine.Distance = v end)
	CreateToggle(pvpSec, "Auto Buso", false, function(v) HakiController.SetAutoBuso(v) end)
	CreateToggle(pvpSec, "Auto Ken", false, function(v) HakiController.SetAutoKen(v) end)
	CreateToggle(pvpSec, "Auto Race V3", false, function(v) HakiController.SetAutoV3(v) end)
	CreateToggle(pvpSec, "Auto Race V4", false, function(v) HakiController.SetAutoV4(v) end)

	local moveSec = CreateSection(CreateTabPage("Tweaks", "Tweaks", 3), "Movement & Client")
	CreateToggle(moveSec, "Custom WalkSpeed", false, function(v) MovementEngine.SetWalkSpeed(v) end)
	CreateSlider(moveSec, "WalkSpeed", 16, 350, 150, function(v) MovementEngine.SetWalkSpeedValue(v) end)
	CreateToggle(moveSec, "Super Jump", false, function(v) MovementEngine.SetSuperJump(v) end)
	CreateButton(moveSec, "Do Super Jump", function() MovementEngine.DoSuperJump() end)
	CreateToggle(moveSec, "Infinite Jump", false, function(v) MovementEngine.SetInfiniteJump(v) end)
	CreateToggle(moveSec, "Noclip", false, function(v) MovementEngine.SetNoclip(v) end)
	CreateToggle(moveSec, "Walk on Water", false, function(v) MovementEngine.SetWalkOnWater(v) end)
	CreateToggle(moveSec, "Anti Lava", false, function(v) MovementEngine.SetAntiLava(v) end)
	CreateToggle(moveSec, "Fly", false, function(v) MovementEngine.SetFly(v) end)
	CreateSlider(moveSec, "Fly Speed", 20, 250, 70, function(v) MovementEngine.SetFlySpeed(v) end)
	CreateToggle(moveSec, "FPS Boost / FFlags", false, function(v) ClientTweaks.SetFFlags1(v) end)
	CreateToggle(moveSec, "Disable Non-Attack Anims", false, function(v) ClientTweaks.SetNoAnimations(v) end)
	CreateToggle(moveSec, "No Camera Shake", false, function(v) ClientTweaks.SetNoCameraShake(v) end)
	CreateToggle(moveSec, "Mute Music", false, function(v) ClientTweaks.SetMuteBackgroundMusic(v) end)
	CreateToggle(moveSec, "FPS & Ping Counter", false, function(v) SetFPSPingVisible(v) end)

	local themeSec = CreateSection(CreateTabPage("Themes", "Themes", 4), "Appearance")
	CreateDropdown(themeSec, "Accent", THEME_ORDER, State.ThemeName, function(v) ApplyTheme(v) end)
	CreateDropdown(themeSec, "Font", FONT_ORDER, State.FontName, function(v) ApplyFont(v) end)
end

-- Rainbow loop
do
	local last = 0
	trackConn(RunService.RenderStepped:Connect(function()
		if not State.Running or not State.Rainbow then return end
		local now = os.clock()
		if now - last < 0.03 then return end
		last = now
		State.Accent = Color3.fromHSV((now * State.RainbowSpeed) % 1, 0.85, 1)
		UpdateThemeColors()
	end))
end

_G.EtherealHub = {
	Version = APP_VERSION,
	MovementEngine = MovementEngine,
	ClientTweaks = ClientTweaks,
	HakiController = HakiController,
	FastAttack = FastAttackEngine,
}

SelectTab("Home")
maximizeUI()
Notify(APP_TITLE, "Version " .. APP_VERSION .. " loaded.")

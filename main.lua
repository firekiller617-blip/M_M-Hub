--!nocheck
--[[ ETHEREAL HUB | Full AimbotCore + Buddy Sword X Fix + 3D/2D Tracers Module ]]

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
local APP_VERSION = "v5.2.0"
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

local function unstickCharacter(char)
	char = char or (lp and lp.Character)
	if not char then return end
	pcall(function()
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp then
			for _, child in ipairs(hrp:GetChildren()) do
				if child:IsA("BodyMover") or child:IsA("LinearVelocity") or child:IsA("AlignPosition") or child:IsA("AlignOrientation") then
					child:Destroy()
				end
			end
			hrp.Anchored = false
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
		end
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				part.Anchored = false
			end
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.PlatformStand = false
			hum.Sit = false
			hum.AutoRotate = true
			if hum.WalkSpeed <= 0 then hum.WalkSpeed = 16 end
			hum:SetStateEnabled(Enum.HumanoidStateType.Running, true)
			hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
			hum:ChangeState(Enum.HumanoidStateType.Running)
		end
	end)
end

pcall(function()
	local target = parentGui or (lp and lp:FindFirstChild("PlayerGui"))
	if target then
		for _, old in ipairs(target:GetChildren()) do
			if old.Name:find("EtherealHub") or old.Name:find("ETHEREAL_HUB") or old.Name:find("MMHub") or old.Name:find("M_M_HUB") or old.Name:find("DarlingX") or old.Name == "DarlingHub_FOV" or old.Name == "DarlingHub_Tracers_Overlay" or old.Name == "DarlingPvPESPOverlay" or old.Name == "DarlingFloatingWidgets" or old.Name == "DarlingMacroWidget" or old.Name == "SuperJumpWidget" or old.Name == "CamlockWidget" or old.Name == "DragonM1Widget" or old.Name == "SanguineWidget" then
				pcall(function() old:Destroy() end)
			end
		end
	end
	if Workspace:FindFirstChild("DarlingVisuals") then
		pcall(function() Workspace.DarlingVisuals:Destroy() end)
	end
	unstickCharacter()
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
	RainEnabled = false,
	MaxRainDrops = 6,
	RainPoolCapacity = 10,
	SuspendSave = false,
	AutoSaveEnabled = false,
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
				if not char or not hum or not hrp or hum.Health <= 0 or hum.PlatformStand then return end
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
		if not Engine.WalkSpeedEnabled then
			pcall(function() local _, hum = getChar(); if hum then hum.WalkSpeed = 16 end end)
		end
		syncStepped()
	end

	function Engine.SetWalkSpeedValue(val) Engine.WalkSpeedValue = tonumber(val) or 150 end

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
					task.wait(0.25)
				end
				Engine.DashThread = nil
			end)
		end
	end

	function Engine.DoSuperJump()
		if not State.Running then return end
		local char, hum, hrp = getChar()
		if not char or not hum or not hrp or hum.Health <= 0 then return end
		pcall(function()
			hum.PlatformStand = false
			hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
			hum.Jump = true
			local existing = hrp:FindFirstChild("EtherealSuperJump")
			if existing then existing:Destroy() end
			local power = Engine.SuperJumpPower or 216
			local bv = Instance.new("BodyVelocity")
			bv.Name = "EtherealSuperJump"; bv.MaxForce = Vector3.new(0, 1e7, 0); bv.Velocity = Vector3.new(0, power, 0); bv.Parent = hrp
			hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, power, hrp.AssemblyLinearVelocity.Z)
			task.delay(0.18, function() if bv and bv.Parent then pcall(function() bv:Destroy() end) end end)
		end)
	end

	function Engine.SetSuperJump(enabled, power) Engine.SuperJumpEnabled = (enabled == true); if power then Engine.SuperJumpPower = tonumber(power) or 216 end end
	function Engine.SetSuperJumpPower(power) Engine.SuperJumpPower = tonumber(power) or 216 end

	function Engine.SetInfiniteJump(enabled)
		Engine.InfiniteJumpEnabled = (enabled == true)
		if Engine.InfiniteJumpEnabled and State.Running and not Engine.JumpRequestConn then
			Engine.JumpRequestConn = UserInputService.JumpRequest:Connect(function()
				if not State.Running or not Engine.InfiniteJumpEnabled then return end
				local _, hum = getChar()
				if hum and hum.Health > 0 then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end) end
			end)
		elseif (not Engine.InfiniteJumpEnabled or not State.Running) and Engine.JumpRequestConn then
			pcall(function() Engine.JumpRequestConn:Disconnect() end); Engine.JumpRequestConn = nil
		end
	end

	function Engine.SetNoclip(enabled)
		Engine.NoclipEnabled = (enabled == true)
		if not Engine.NoclipEnabled then
			pcall(function()
				local char = lp and lp.Character
				if char then
					for _, part in ipairs(char:GetDescendants()) do
						if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
							part.CanCollide = true
						end
					end
				end
			end)
		end
		syncStepped()
	end

	local function getWaterPlatform()
		if Engine.WaterPlatform and Engine.WaterPlatform.Parent then return Engine.WaterPlatform end
		local plat = Instance.new("Part")
		plat.Name = "EtherealWaterPlatform"; plat.Size = Vector3.new(200, 1, 200); plat.Transparency = 1; plat.Anchored = true; plat.CanCollide = false; plat.CanTouch = false; plat.CanQuery = false; plat.CastShadow = false; plat.Parent = Workspace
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
				if hrp and plat then plat.Position = Vector3.new(hrp.Position.X, 8.8, hrp.Position.Z); plat.CanCollide = (hrp.Position.Y >= 8.5)
				elseif plat then plat.CanCollide = false end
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
					if timer < 0.35 then return end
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
		if m.Magnitude > 0 then moveDir += (camCF.LookVector * m:Dot(camCF.LookVector) + camCF.RightVector * m:Dot(camCF.RightVector)) end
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
				local bv = Instance.new("BodyVelocity"); bv.Name = "EtherealFlyVelocity"; bv.MaxForce = Vector3.one * 1e6; bv.Velocity = Vector3.zero; bv.Parent = hrp
				Engine.FlyBodyVelocity = bv
			end
			if not Engine.FlyBodyGyro or not Engine.FlyBodyGyro.Parent then
				local bg = Instance.new("BodyGyro"); bg.Name = "EtherealFlyGyro"; bg.MaxTorque = Vector3.one * 1e6; bg.P = 10000; bg.Parent = hrp
				Engine.FlyBodyGyro = bg
			end
			hum.PlatformStand = true
			if not Engine.FlyInputBeganConn then Engine.FlyInputBeganConn = UserInputService.InputBegan:Connect(function(inp) if Engine.FlyKeys[inp.KeyCode.Name] ~= nil then Engine.FlyKeys[inp.KeyCode.Name] = true end end) end
			if not Engine.FlyInputEndedConn then Engine.FlyInputEndedConn = UserInputService.InputEnded:Connect(function(inp) if Engine.FlyKeys[inp.KeyCode.Name] ~= nil then Engine.FlyKeys[inp.KeyCode.Name] = false end end) end
			if not Engine.FlyConn then Engine.FlyConn = RunService.Stepped:Connect(updateFly) end
		else
			for _, conn in ipairs({ Engine.FlyConn, Engine.FlyInputBeganConn, Engine.FlyInputEndedConn }) do if conn then pcall(function() conn:Disconnect() end) end end
			Engine.FlyConn, Engine.FlyInputBeganConn, Engine.FlyInputEndedConn = nil, nil, nil
			for k in pairs(Engine.FlyKeys) do Engine.FlyKeys[k] = false end
			if Engine.FlyBodyVelocity then pcall(function() Engine.FlyBodyVelocity:Destroy() end); Engine.FlyBodyVelocity = nil end
			if Engine.FlyBodyGyro then pcall(function() Engine.FlyBodyGyro:Destroy() end); Engine.FlyBodyGyro = nil end
			unstickCharacter()
		end
	end

	function Engine.SetFlySpeed(speed) Engine.FlySpeed = tonumber(speed) or 70 end
	function Engine.ResetAll()
		Engine.SetWalkSpeed(false, 150); Engine.SetDashLength(false, 30); Engine.SetSuperJump(false, 216); Engine.SetInfiniteJump(false); Engine.SetNoclip(false); Engine.SetWalkOnWater(false); Engine.SetAntiLava(false); Engine.SetFly(false, 70)
		unstickCharacter()
		pcall(function() local _, hum = getChar(); if hum then hum.WalkSpeed = 16; hum.JumpPower = 50 end end)
	end
	return Engine
end)()

-- ============================================================
-- CLIENT TWEAKS MODULE
-- ============================================================
local ClientTweaks = (function()
	local Tweaks = { FFlags1Enabled = false, NoAnimEnabled = false, NoCameraShakeEnabled = false, MuteBackgroundMusicEnabled = false, FFlagsAddedConn = nil, FFlagsThread = nil, NoAnimConn = nil, NoCameraShakeConn = nil, MusicAddedConn = nil, SavedSoundVolumes = {} }
	local function getExecFn(name)
		if typeof(rawget) == "function" and rawget(_G, name) then return _G[name] end
		if typeof(getgenv) == "function" and getgenv()[name] then return getgenv()[name] end
		return nil
	end
	local function isCharPart(obj)
		local char = lp and lp.Character
		if char and obj:IsDescendantOf(char) then return true end
		for _, p in ipairs(Players:GetPlayers()) do if p.Character and obj:IsDescendantOf(p.Character) then return true end end
		return false
	end
	local function optimizePart(obj)
		pcall(function()
			if isCharPart(obj) then return end
			if obj:IsA("BasePart") then obj.Material = Enum.Material.SmoothPlastic; obj.Reflectance = 0; obj.CastShadow = false
			elseif obj:IsA("Decal") or obj:IsA("Texture") then obj.Transparency = 1
			elseif obj:IsA("ParticleEmitter") then obj.Rate = math.min(obj.Rate, 1); obj.Speed = NumberRange.new(0)
			elseif obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") or obj:IsA("Trail") or obj:IsA("Beam") then obj.Enabled = false end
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
		if s.X < 2 and s.Y < 2 and s.Z < 2 then pcall(function() obj.Transparency = 1; obj.CanCollide = false end) end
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
					task.delay(0.08, function() if Tweaks.FFlags1Enabled and State.Running and v and v.Parent then optimizePart(v); handleDebris(v) end end)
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
	function Tweaks.SetNoAnimations(state) Tweaks.NoAnimEnabled = (state == true) end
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
		elseif not target and Tweaks.NoCameraShakeConn then pcall(function() Tweaks.NoCameraShakeConn:Disconnect() end); Tweaks.NoCameraShakeConn = nil end
	end
	local function muteSound(snd)
		if not snd or not snd:IsA("Sound") or isCharPart(snd) then return end
		pcall(function() if Tweaks.SavedSoundVolumes[snd] == nil then Tweaks.SavedSoundVolumes[snd] = snd.Volume end; snd.Volume = 0 end)
	end
	function Tweaks.SetMuteBackgroundMusic(state)
		local target = (state == true)
		if Tweaks.MuteBackgroundMusicEnabled == target then return end
		Tweaks.MuteBackgroundMusicEnabled = target
		if target then
			for _, obj in ipairs(SoundService:GetDescendants()) do if obj:IsA("Sound") then muteSound(obj) end end
			if not Tweaks.MusicAddedConn then
				Tweaks.MusicAddedConn = game.DescendantAdded:Connect(function(obj)
					if Tweaks.MuteBackgroundMusicEnabled and State.Running and obj:IsA("Sound") then task.defer(function() muteSound(obj) end) end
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
	function Tweaks.ResetAll() Tweaks.SetFFlags1(false); Tweaks.SetNoAnimations(false); Tweaks.SetNoCameraShake(false); Tweaks.SetMuteBackgroundMusic(false) end
	return Tweaks
end)()

-- ============================================================
-- HAKI, SORU, MACRO & OPT-IN FAST ATTACK CONTROLLERS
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
	local Ctrl = { MasterEnabled = false, InfiniteEnabled = false, AimbotEnabled = false, TargetMode = "Nearest Player", SelectedPlayer = nil, MaxDistance = 2000, SkillComboEnabled = false, SkillWeapon = "Fruit", SkillKey = "Z", SkillDelay = 0.25, InfiniteLoopRunning = false, CharConns = {} }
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
				if tt:find(low, 1, true) or n:find(low, 1, true) then pcall(function() hum:EquipTool(item) end); task.wait(0.08); break end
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
				if kc and VirtualInputManager then pcall(function() VirtualInputManager:SendKeyEvent(true, kc, false, game); task.wait(0.05); VirtualInputManager:SendKeyEvent(false, kc, false, game) end) end
			end
			task.wait(0.35); comboRunning = false
		end)
	end
	local function setupChar(char)
		if not char then return end
		for _, c in ipairs(Ctrl.CharConns) do pcall(function() c:Disconnect() end) end
		table.clear(Ctrl.CharConns)
		if Ctrl.InfiniteEnabled then
			pcall(function() char:SetAttribute("FlashstepCooldown", 1) end)
			table.insert(Ctrl.CharConns, char:GetAttributeChangedSignal("FlashstepCooldown"):Connect(function()
				if State.Running and Ctrl.InfiniteEnabled and char:GetAttribute("FlashstepCooldown") ~= 1 then pcall(function() char:SetAttribute("FlashstepCooldown", 1) end) end
			end))
		end
		local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 4)
		if hum then table.insert(Ctrl.CharConns, hum.AnimationPlayed:Connect(function(tr) if State.Running and Ctrl.SkillComboEnabled and isFlashstepAnim(tr) then runSkill() end end)) end
	end
	trackConn(UserInputService.InputBegan:Connect(function(inp, gp) if not gp and State.Running and inp.KeyCode == Enum.KeyCode.R and Ctrl.SkillComboEnabled then runSkill() end end))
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
	function Ctrl.setAimbot(s) Ctrl.AimbotEnabled = (s == true) end
	function Ctrl.setSkillCombo(s) Ctrl.SkillComboEnabled = (s == true) end
	function Ctrl.disableAll() Ctrl.MasterEnabled, Ctrl.InfiniteEnabled, Ctrl.AimbotEnabled, Ctrl.SkillComboEnabled = false, false, false, false; for _, c in ipairs(Ctrl.CharConns) do pcall(function() c:Disconnect() end) end; table.clear(Ctrl.CharConns) end
	if lp then if lp.Character then setupChar(lp.Character) end; trackConn(lp.CharacterAdded:Connect(setupChar)) end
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
			out[i] = { Enabled = p.Enabled == true, Weapon = p.Weapon or "Melee", Skill = p.Skill or "Z", Mode = p.Mode or "Tap", Hold = p.Hold or 0.05, Delay = p.Delay or 0.20, Jumps = p.Jumps or 0 }
		end
		return out
	end
	local Eng = { Enabled = false, Running = false, RunToken = 0, ActiveSlot = 1, MaxBlocks = MAX_BLOCKS, Loop = false, LoopMode = false, TriggerKey = Enum.KeyCode.F, ShowMobileButton = false, Status = "Idle", Slots = {} }
	for s = 1, 5 do Eng.Slots[s] = { Name = "Combo " .. s, Blocks = makeBlocks() } end
	Eng.Blocks = Eng.Slots[1].Blocks
	local statusCbs, threadRef, activeKey, macroGui, macroBtn = {}, nil, nil, nil, nil
	local function getSlot() local idx = math.clamp(tonumber(Eng.ActiveSlot) or 1, 1, 5); Eng.ActiveSlot = idx; Eng.Blocks = Eng.Slots[idx].Blocks; return Eng.Slots[idx] end
	local function setStatus(t) Eng.Status = tostring(t or "Idle"); for i = #statusCbs, 1, -1 do if not pcall(statusCbs[i], Eng.Status) then table.remove(statusCbs, i) end end end
	local function running(tok) return State.Running and Eng.Running and Eng.RunToken == tok end
	local function releaseKey() if activeKey and VirtualInputManager then local k = activeKey; pcall(function() VirtualInputManager:SendKeyEvent(false, k, false, game) end) end; activeKey = nil end
	local function waitTok(sec, tok) local d = math.max(0, tonumber(sec) or 0); local deadline = os.clock() + d; while os.clock() < deadline do if not running(tok) then return false end; task.wait(0.015) end; return running(tok) end
	local function equipCat(cat, tok)
		if not cat or cat == "None" then return end
		local char = lp and lp.Character; local hum = char and char:FindFirstChildOfClass("Humanoid"); local bp = lp and lp:FindFirstChild("Backpack")
		if not char or not hum or not bp then return end
		local low = cat:lower()
		for _, tool in ipairs(bp:GetChildren()) do
			if tool:IsA("Tool") and ((tool.ToolTip or ""):lower():find(low, 1, true) or tool.Name:lower():find(low, 1, true)) then pcall(function() hum:EquipTool(tool) end); waitTok(0.08, tok); break end
		end
	end
	function Eng.stopMacro()
		Eng.Running = false; Eng.RunToken += 1; releaseKey()
		if threadRef and threadRef ~= coroutine.running() then pcall(task.cancel, threadRef) end; threadRef = nil
		setStatus("Idle")
		if macroBtn then macroBtn.Text = "MACRO\nOFF"; macroBtn.TextColor3 = Color3.fromRGB(220, 220, 220) end
	end
	function Eng.startMacro()
		if Eng.Running then Eng.stopMacro(); return end
		Eng.RunToken += 1; Eng.Running = true; local tok = Eng.RunToken; setStatus("Running...")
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
							any = true; setStatus(string.format("B%d: %s [%s]", idx, blk.Weapon, blk.Skill))
							if blk.Skill ~= "Jump" and blk.Skill ~= "None" then equipCat(blk.Weapon, tok) end
							local kc = Enum.KeyCode[blk.Skill]
							if kc and VirtualInputManager and running(tok) then
								pcall(function() VirtualInputManager:SendKeyEvent(true, kc, false, game) end); activeKey = kc
								waitTok((blk.Mode == "Hold") and (blk.Hold or 0.25) or 0.045, tok); releaseKey()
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
			releaseKey(); if Eng.RunToken == tok then threadRef = nil; Eng.stopMacro() end
		end)
	end
	function Eng.toggle(s) Eng.Enabled = (s == true); if not Eng.Enabled and Eng.Running then Eng.stopMacro() end end
	function Eng.executeCombo() if Eng.Running then Eng.stopMacro() else Eng.startMacro() end end
	function Eng.setSlot(idx, wpn, skl, enb) local b = getSlot().Blocks[tonumber(idx) or 0]; if not b then return end; if wpn ~= nil then b.Weapon = tostring(wpn) end; if skl ~= nil then b.Skill = tostring(skl) end; if enb ~= nil then b.Enabled = (enb == true) end end
	function Eng.setStatusCallback(cb) if type(cb) == "function" then table.insert(statusCbs, cb) end end
	function Eng.ensureMobileButton(show)
		Eng.ShowMobileButton = (show == true) and State.Running
		if Eng.ShowMobileButton then
			if not macroGui then
				macroGui = Instance.new("ScreenGui"); macroGui.Name = "EtherealMacroWidget"; macroGui.ResetOnSpawn = false; macroGui.DisplayOrder = 35000; macroGui.IgnoreGuiInset = true
				pcall(function() macroGui.Parent = parentGui end)
				local frame = Instance.new("Frame", macroGui); frame.Size = UDim2.fromOffset(64, 64); frame.Position = UDim2.new(0.84, 0, 0.45, 0); frame.BackgroundColor3 = Color3.fromRGB(15, 12, 22); frame.BackgroundTransparency = 0.25
				Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 16); RegisterThemeStroke(Instance.new("UIStroke", frame))
				local btn = Instance.new("TextButton", frame); btn.Size = UDim2.fromScale(1, 1); btn.BackgroundTransparency = 1; btn.Text = Eng.Running and "MACRO\nON" or "MACRO\nOFF"; btn.Font = Enum.Font.GothamBold; btn.TextSize = 10; btn.TextColor3 = Color3.fromRGB(220, 220, 220)
				macroBtn = btn; ConnectButton(btn, function() Eng.executeCombo() end)
			end
			macroGui.Enabled = true
		elseif macroGui then macroGui.Enabled = false end
	end
	function Eng.destroyMobileButton() Eng.stopMacro(); if macroGui then macroGui.Enabled = false end end
	trackConn(UserInputService.InputBegan:Connect(function(inp, gpe) if not gpe and State.Running and inp.KeyCode == Eng.TriggerKey and Eng.Enabled and not UserInputService:GetFocusedTextBox() then Eng.executeCombo() end end))
	return Eng
end)()

local FastAttackEngine = (function()
	local Eng = { Enabled = false, Cooldown = 0.08, Distance = 65, ClickDelay = 0.05, _thread = nil }
	local function burst()
		local char = lp and lp.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local tool = char and char:FindFirstChildOfClass("Tool")
		if not hum or hum.Health <= 0 or not tool or tool.ToolTip == "Gun" then return end
		pcall(function() tool:Activate() end)
	end
	function Eng.enable()
		Eng.Enabled = true; if Eng._thread then return end
		Eng._thread = task.spawn(function()
			while State.Running and Eng.Enabled do
				pcall(burst)
				task.wait(math.max(tonumber(Eng.Cooldown) or 0.08, 0.08))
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
-- AIMBOT CORE (IMPLEMENTED FROM USER AIMBOT FILES + BUDDY X FIX)
-- ============================================================
local AimbotCore = (function()
	local Mouse = lp and lp:GetMouse()
	local SKILL_KEYS = { "Z", "X", "C", "V", "F", "TAP" }

	local Core = {
		PlayerAimEnabled = false,
		NPCAimEnabled = false,
		TeamCheck = false,

		AimMode = "360", -- "360", "FOV", "180"
		TargetPriority = "Nearest", -- "Nearest", "Low HP", "Looking At Me"
		TargetPart = "Head", -- "Head", "HumanoidRootPart"
		TargetHitbox = "Head",
		MaxRange = 1000,
		PredictionEnabled = true,
		PredictionAmount = 0.12,

		FOV = { Visible = false, Radius = 100, Mode = "Center" },
		Tracers = { Visible = false },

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
			Gun   = { Z = false, X = false },
		},

		IsHooked = false,
		RenderConnection = nil,
		CharConnections = {},
		LastVelocity = nil,
		LastDirection = nil,
	}

	function Core.getToolCategory(tool)
		if not tool or not tool:IsA("Tool") then return "Melee" end
		local tipCat = nil
		pcall(function()
			local tip = string.lower(tool.ToolTip or "")
			if string.find(tip, "melee") then tipCat = "Melee"
			elseif string.find(tip, "sword") then tipCat = "Sword"
			elseif string.find(tip, "fruit") then tipCat = "Fruit"
			elseif string.find(tip, "gun") then tipCat = "Gun" end
		end)
		if tipCat then return tipCat end

		local name = string.lower(tool.Name)
		local gunNames = { "guitar", "rifle", "cannon", "gun", "slingshot", "kabucha", "bow" }
		for _, g in ipairs(gunNames) do
			if string.find(name, g) then return "Gun" end
		end

		local meleeNames = { "claw", "godhuman", "superhuman", "talon", "step", "karate", "breath", "kung fu", "combat", "fist", "sanguine" }
		for _, m in ipairs(meleeNames) do
			if string.find(name, m) then return "Melee" end
		end

		if tool.ToolTip == "Blox Fruit" or string.find(name, "fruit") or string.find(name, "-") then
			return "Fruit"
		end

		return "Sword"
	end

	local function getEquippedTool()
		if Core.CurrentTool and Core.CurrentTool.Parent then
			return Core.CurrentTool
		end
		local char = lp and lp.Character
		if char then
			local t = char:FindFirstChildOfClass("Tool")
			if t then
				Core.CurrentTool = t
				Core.CurrentToolCategory = Core.getToolCategory(t)
				return t
			end
		end
		return nil
	end

	local function isBuddySword()
		local t = getEquippedTool()
		if not t then return false end
		return string.find(string.lower(t.Name), "buddy") ~= nil
	end

	local function isSwordLikeTool()
		local t = getEquippedTool()
		return (Core.CurrentToolCategory == "Sword")
			or (t and (string.find(t.Name, "Sword") or string.find(t.Name, "Buddy")))
	end

	function Core.isKeyBlacklisted(category, key)
		if not key then return false end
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
		if not player then return false end
		if _G.DarlingBlacklistedPlayers then
			if _G.DarlingBlacklistedPlayers[player.UserId] == true or _G.DarlingBlacklistedPlayers[player.Name] == true then
				return true
			end
		end
		return false
	end

	local function isAlive(char)
		if not char then return false end
		local hum = char:FindFirstChildOfClass("Humanoid")
		return hum and hum.Health > 0
	end

	local function getEntityPart(char)
		if not char then return nil end
		-- Buddy Sword X lands best when aimed directly at HumanoidRootPart / torso center
		if isBuddySword() and Core.CurrentSkillKey == "X" then
			return char:FindFirstChild("HumanoidRootPart")
				or char:FindFirstChild("UpperTorso")
				or char:FindFirstChild("Torso")
				or char:FindFirstChild("Head")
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
		if not char then return nil end
		return char:FindFirstChild("HumanoidRootPart")
			or char:FindFirstChild("UpperTorso")
			or char:FindFirstChild("Torso")
			or char:FindFirstChild("Head")
	end

	local function isSilentAimAlly(player)
		if not player then return false end
		local main = lp and lp:FindFirstChild("PlayerGui") and lp.PlayerGui:FindFirstChild("Main")
		local frame = main and main:FindFirstChild("Allies")
			and main.Allies:FindFirstChild("Container")
			and main.Allies.Container:FindFirstChild("Allies")
			and main.Allies.Container.Allies:FindFirstChild("ScrollingFrame")
			and main.Allies.Container.Allies.ScrollingFrame:FindFirstChild("Frame")
		if frame and frame:FindFirstChild(player.Name) then return true end
		return false
	end

	local function isEnemy(targetPlayer)
		if not targetPlayer or targetPlayer == lp then return false end
		if Core.isPlayerBlacklisted(targetPlayer) then return false end
		if isSilentAimAlly(targetPlayer) then return false end

		local myTeam = lp and lp.Team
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
		camera = Workspace.CurrentCamera or camera
		if Core.FOV.Mode == "Mouse" then
			local p = UserInputService:GetMouseLocation()
			if p.X > 0 and p.Y > 0 then return p end
		end
		return camera and Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2) or Vector2.new(640, 360)
	end

	function Core.getFOVRadius()
		return Core.FOV.Radius or 100
	end

	function Core.predictPosition(targetPart)
		if not targetPart then return nil end
		local char = targetPart.Parent
		if not isAlive(char) then return targetPart.Position end

		if isSwordLikeTool() then
			return targetPart.Position
		end

		if Core.PredictionEnabled == false then
			return targetPart.Position
		end

		local hrp = char:FindFirstChild("HumanoidRootPart") or targetPart
		local vel = hrp.AssemblyLinearVelocity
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

		local factor = (Core.PredictionAmount or 0.12) + ping
		if speed > 100 then factor = math.min(factor, 0.14) end

		return targetPart.Position + (vel * factor)
	end

	local function resolvePlayerTarget(lpHRP)
		if not lpHRP then return nil, nil, nil end
		camera = Workspace.CurrentCamera or camera

		local maxRange = Core.MaxRange or 1000
		local aimMode = Core.AimMode or "360"
		local fovCenter = Core.getFOVCenter()
		local fovRadius = Core.getFOVRadius()
		local priority = Core.TargetPriority or "Nearest"
		local myPos = lpHRP.Position

		if Core.SelectedPlayer and Core.SelectedPlayer ~= lp and Core.SelectedPlayer.Character and isAlive(Core.SelectedPlayer.Character) then
			local part = getEntityPart(Core.SelectedPlayer.Character)
			if part and (part.Position - myPos).Magnitude <= maxRange then
				return part, Core.predictPosition(part), Core.SelectedPlayer.Character
			end
		end

		if Core.LockPlayer and Core.LockedTargetPlayer and Core.LockedTargetPlayer ~= lp and Core.LockedTargetPlayer.Character and isAlive(Core.LockedTargetPlayer.Character) and not Core.isPlayerBlacklisted(Core.LockedTargetPlayer) then
			local part = getEntityPart(Core.LockedTargetPlayer.Character)
			if part and (part.Position - myPos).Magnitude <= maxRange then
				return part, Core.predictPosition(part), Core.LockedTargetPlayer.Character
			else
				Core.LockedTargetPlayer = nil
			end
		end

		local bestPart, bestScore, bestChar, bestPlayer = nil, math.huge, nil, nil

		for _, pl in ipairs(Players:GetPlayers()) do
			if pl ~= lp and isEnemy(pl) and not Core.isPlayerBlacklisted(pl) and pl.Character and isAlive(pl.Character) then
				local part = getEntityPart(pl.Character)
				if part then
					local worldDist = (part.Position - myPos).Magnitude
					if worldDist <= maxRange then
						local allowed = false
						local distScore = worldDist

						if aimMode == "FOV" and camera then
							local screenPos, onScreen = camera:WorldToViewportPoint(part.Position)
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
		if not lpHRP then return nil, nil, nil end
		camera = Workspace.CurrentCamera or camera

		local maxRange = Core.MaxRange or 1000
		local aimMode = Core.AimMode or "360"
		local fovCenter = Core.getFOVCenter()
		local fovRadius = Core.getFOVRadius()

		local closestPart = nil
		local shortestDist = math.huge
		local targetChar = nil
		local myPos = lpHRP.Position

		local function isAttackableEnemy(entity)
			if not entity or not entity:IsA("Model") then return false end
			if Players:GetPlayerFromCharacter(entity) then return false end
			if not isAlive(entity) then return false end
			if entity:FindFirstChildWhichIsA("Dialog") or entity:FindFirstChildWhichIsA("ClickDetector") then return false end
			if entity:FindFirstChild("Quest") or entity:FindFirstChild("QuestGiver") or entity:FindFirstChild("Dialogue") then return false end
			local name = string.lower(entity.Name)
			local nonCombat = { "quest", "dealer", "shop", "spawn", "trainer", "boat", "blacksmith", "recruiter", "hunter", "luxury", "garrick" }
			for _, kw in ipairs(nonCombat) do
				if string.find(name, kw) then return false end
			end
			return true
		end

		local function checkEntity(entity)
			if isAttackableEnemy(entity) then
				local part = getEntityPart(entity)
				if part then
					local worldDist = (part.Position - myPos).Magnitude
					if worldDist <= maxRange then
						if aimMode == "FOV" and camera then
							local screenPos, onScreen = camera:WorldToViewportPoint(part.Position)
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
		camera = Workspace.CurrentCamera or camera
		local char = lp and lp.Character
		local lpHRP = char and getHRP(char)
		if not lpHRP then return nil, nil, nil end

		if Core.PlayerAimEnabled then
			local pPart, pPos, pChar = resolvePlayerTarget(lpHRP)
			if pPart and pPos then return pPart, pPos, pChar end
			if not Core.NPCAimEnabled then
				return nil, nil, nil
			end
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

	local lastFaceTargetTick = 0
	function Core.faceTarget(targetPos)
		if not targetPos then return end
		local now = os.clock()
		if (now - lastFaceTargetTick) < 0.05 then return end
		lastFaceTargetTick = now
		pcall(function()
			local char = lp and lp.Character
			local hrp = char and getHRP(char)
			if not hrp or not hrp.Parent then return end

			local currentPos = hrp.Position
			local diff = Vector3.new(targetPos.X, currentPos.Y, targetPos.Z) - currentPos
			if diff.Magnitude < 0.5 then return end

			local look = diff.Unit
			if (look.X == look.X) and (look.Z == look.Z) then
				hrp.CFrame = CFrame.lookAt(currentPos, currentPos + look, Vector3.new(0, 1, 0))
			end
		end)
	end

	local function alignBuddySwordX(targetPart)
		if not targetPart or not targetPart.Parent then return end
		if not isBuddySword() or Core.CurrentSkillKey ~= "X" then return end
		local rawPos = targetPart.Position
		Core.CurrentTargetRawPosition = rawPos
		Core.CurrentTargetPosition = rawPos
		Core.faceTarget(rawPos)
		-- Buddy Sword X teleports/dashes right as the X skill activates; re-align briefly during the dash window
		task.spawn(function()
			for _ = 1, 8 do
				if not State.Running or Core.CurrentSkillKey ~= "X" or not targetPart or not targetPart.Parent then break end
				local curRaw = targetPart.Position
				Core.CurrentTargetPart = targetPart
				Core.CurrentTargetRawPosition = curRaw
				Core.CurrentTargetPosition = curRaw
				_G.DarlingSilentAimTarget = targetPart
				_G.currentSilentAimTarget = targetPart
				Core.faceTarget(curRaw)
				task.wait(0.03)
			end
		end)
	end

	function Core.setCurrentSkillKey(key)
		Core.CurrentSkillKey = key
		Core.LastSkillTime = os.clock()

		local targetPart = Core.CurrentTargetPart or _G.currentSilentAimTarget or _G.DarlingSilentAimTarget
		if not targetPart or not targetPart.Parent then
			targetPart = Core.resolveAnyTarget()
		end

		if (Core.PlayerAimEnabled or Core.NPCAimEnabled or Core.LockPlayer) and targetPart and targetPart.Parent then
			if not Core.isKeyBlacklisted(Core.CurrentToolCategory, key) then
				if key == "X" and isBuddySword() then
					alignBuddySwordX(targetPart)
				else
					local aimPos = isSwordLikeTool() and targetPart.Position or (Core.CurrentTargetPosition or targetPart.Position)
					task.spawn(function() Core.faceTarget(aimPos) end)
				end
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

	local function getRedirectPoint(target)
		local isSword = isSwordLikeTool()
		if isSword then
			return (target and target.Parent and target.Position) or Core.CurrentTargetRawPosition or Core.CurrentTargetPosition
		end
		return (target and target.Position) or Core.CurrentTargetPosition or Core.CurrentTargetRawPosition
	end

	function Core.installHooks()
		if Core.IsHooked then return end
		Core.IsHooked = true

		local mouse = Mouse or (lp and lp:GetMouse())
		if mouse and type(hookmetamethod) == "function" and type(newcclosure) == "function" then
			local okHook = pcall(function()
				local oldIndex
				oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
					if not State.Running or self ~= mouse or (checkcaller and checkcaller()) then
						return oldIndex(self, key)
					end
					if key ~= "Hit" and key ~= "Target" and key ~= "UnitRay" and key ~= "Origin" and key ~= "Direction" then
						return oldIndex(self, key)
					end
					local target = Core.CurrentTargetPart or _G.currentSilentAimTarget or _G.DarlingSilentAimTarget
					if (Core.LockPlayer or Core.PlayerAimEnabled or Core.NPCAimEnabled or _G.G_SilentAimM1R or _G.G_SilentAimSkill) and target then
						local activeKey = Core.CurrentSkillKey
						if activeKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey) then
							return oldIndex(self, key)
						end
						local tp = getRedirectPoint(target)
						if tp and (tp.X == tp.X) then
							local cam = camera or Workspace.CurrentCamera
							local cp = cam and cam.CFrame.Position or Vector3.zero
							if key == "Hit" then
								return CFrame.new(tp)
							elseif key == "Target" then
								return target
							elseif key == "UnitRay" then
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

			if not okHook and type(getrawmetatable) == "function" then
				local rawMt = getrawmetatable(game)
				if rawMt then
					local oldIndex = rawMt.__index
					pcall(setreadonly, rawMt, false)
					rawMt.__index = newcclosure(function(t, k)
						if not State.Running or t ~= mouse or (checkcaller and checkcaller()) then
							return oldIndex(t, k)
						end
						if k ~= "Hit" and k ~= "Target" and k ~= "UnitRay" and k ~= "Origin" and k ~= "Direction" then
							return oldIndex(t, k)
						end
						local target = Core.CurrentTargetPart or _G.currentSilentAimTarget or _G.DarlingSilentAimTarget
						if (Core.PlayerAimEnabled or Core.NPCAimEnabled or Core.LockPlayer or _G.G_SilentAimM1R or _G.G_SilentAimSkill) and target then
							local activeKey = Core.CurrentSkillKey
							if activeKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey) then
								return oldIndex(t, k)
							end
							local tp = getRedirectPoint(target)
							if tp and (tp.X == tp.X) then
								local cam = camera or Workspace.CurrentCamera
								local cp = cam and cam.CFrame.Position or Vector3.zero
								if k == "Hit" then return CFrame.new(tp)
								elseif k == "Target" then return target
								elseif k == "UnitRay" then
									local diff = tp - cp
									if diff.Magnitude > 0.01 then return Ray.new(cp, diff.Unit) end
								elseif k == "Origin" then return CFrame.new(cp, tp)
								elseif k == "Direction" then
									local diff = tp - cp
									if diff.Magnitude > 0.01 then return diff.Unit end
								end
							end
						end
						return oldIndex(t, k)
					end)
					pcall(setreadonly, rawMt, true)
				end
			end
		end

		local function hookMouseModule()
			local mouseModInstance = ReplicatedStorage:FindFirstChild("Mouse")
			if not mouseModInstance then
				pcall(function() mouseModInstance = ReplicatedStorage:WaitForChild("Mouse", 2) end)
			end
			if mouseModInstance and type(getrawmetatable) == "function" then
				local ok, mouseMod = pcall(require, mouseModInstance)
				if ok and typeof(mouseMod) == "table" then
					local realStore = { Hit = rawget(mouseMod, "Hit"), Target = rawget(mouseMod, "Target") }
					local mmt = getrawmetatable(mouseMod) or {}
					pcall(setreadonly, mmt, false)
					rawset(mouseMod, "Hit", nil)
					rawset(mouseMod, "Target", nil)
					mmt.__index = function(self, key)
						local target = Core.CurrentTargetPart or _G.currentSilentAimTarget or _G.DarlingSilentAimTarget
						if State.Running and (Core.PlayerAimEnabled or Core.NPCAimEnabled or _G.G_SilentAimSkill) and target then
							local activeKey = Core.CurrentSkillKey
							if activeKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey) then
								return realStore[key] or rawget(self, key)
							end
							local tp = getRedirectPoint(target)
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
		end
		hookMouseModule()
		task.spawn(function() task.wait(1); hookMouseModule() end)

		local okNamecall = false
		if type(hookmetamethod) == "function" and type(newcclosure) == "function" and type(getnamecallmethod) == "function" then
			local ok = pcall(function()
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

					if State.Running and not isBlacklisted and (Core.LockPlayer or Core.PlayerAimEnabled or Core.NPCAimEnabled) and Core.CurrentTargetPart then
						local targetPos = getRedirectPoint(Core.CurrentTargetPart)
						if targetPos and (method == "FireServer" or method == "InvokeServer") then
							local sName = tostring(self)
							if sName == "RemoteEvent" or sName == "CommE" or sName == "RemoteFunction" or sName == "CommF_" then
								for i, v in ipairs(args) do
									if typeof(v) == "Vector3" then
										args[i] = targetPos
									elseif typeof(v) == "CFrame" and isSwordLikeTool() then
										args[i] = CFrame.new(targetPos)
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
				okNamecall = true
			end)
		end

		if not okNamecall and type(getrawmetatable) == "function" and type(getnamecallmethod) == "function" then
			local rawMt = getrawmetatable(game)
			if rawMt then
				local oldNamecall = rawMt.__namecall
				pcall(setreadonly, rawMt, false)
				rawMt.__namecall = newcclosure(function(self, ...)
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

					if State.Running and not isBlacklisted and (Core.LockPlayer or Core.PlayerAimEnabled or Core.NPCAimEnabled) and Core.CurrentTargetPart then
						local targetPos = getRedirectPoint(Core.CurrentTargetPart)
						if targetPos and (method == "FireServer" or method == "InvokeServer") then
							local sName = tostring(self)
							if sName == "RemoteEvent" or sName == "CommE" or sName == "RemoteFunction" or sName == "CommF_" then
								for i, v in ipairs(args) do
									if typeof(v) == "Vector3" then
										args[i] = targetPos
									elseif typeof(v) == "CFrame" and isSwordLikeTool() then
										args[i] = CFrame.new(targetPos)
									end
								end
								if method == "InvokeServer" and (type(args[1]) == "string" and table.find(SKILL_KEYS, args[1])) then
									args[2] = targetPos
								end
							end
						end
					end

					return oldNamecall(self, unpack(args))
				end)
				pcall(setreadonly, rawMt, true)
			end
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
			if not State.Running then return end
			camera = Workspace.CurrentCamera or camera
			local char = lp and lp.Character
			local lpHRP = char and getHRP(char)

			if not lpHRP or (not Core.LockPlayer and not Core.PlayerAimEnabled and not Core.NPCAimEnabled) then
				Core.CurrentTargetPart = nil
				Core.CurrentTargetRawPosition = nil
				Core.CurrentTargetPosition = nil
				Core.CurrentTargetCharacter = nil
				return
			end

			local maxRange = Core.MaxRange or 1000
			local now = os.clock()

			if Core.LockPlayer then
				if not Core.LockedTargetPlayer or not isAlive(Core.LockedTargetPlayer.Character) then
					local myPos = lpHRP.Position
					local closestPlayer = nil
					local closestDist = maxRange
					for _, p in ipairs(Players:GetPlayers()) do
						if p ~= lp and isEnemy(p) and not Core.isPlayerBlacklisted(p) and p.Character and isAlive(p.Character) then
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
					if closestPlayer then
						Core.LockedTargetPlayer = closestPlayer
					end
				end

				if Core.LockedTargetPlayer and isAlive(Core.LockedTargetPlayer.Character) then
					local tPart = getEntityPart(Core.LockedTargetPlayer.Character)
					if tPart then
						Core.CurrentTargetPart = tPart
						Core.CurrentTargetRawPosition = tPart.Position
						Core.CurrentTargetPosition = Core.predictPosition(tPart)
						Core.CurrentTargetCharacter = Core.LockedTargetPlayer.Character
						Core.CurrentTargetIsPlayer = true
						_G.DarlingSilentAimTarget = tPart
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
			_G.DarlingSilentAimTarget = targetPart
			_G.currentSilentAimTarget = targetPart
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

	function Core.forceStopAll()
		Core.PlayerAimEnabled = false
		Core.NPCAimEnabled = false
		Core.LockPlayer = false
		Core.LockedTargetPlayer = nil
		if Core.RenderConnection then
			pcall(function() Core.RenderConnection:Disconnect() end)
			Core.RenderConnection = nil
		end
		for _, c in ipairs(Core.CharConnections) do pcall(function() c:Disconnect() end) end
		table.clear(Core.CharConnections)
		Core.CurrentTargetPart = nil
		Core.CurrentTargetRawPosition = nil
		Core.CurrentTargetPosition = nil
		Core.CurrentTargetCharacter = nil
		_G.DarlingSilentAimTarget = nil
		_G.currentSilentAimTarget = nil
	end

	local function setupCharacter(char)
		for _, c in ipairs(Core.CharConnections) do pcall(function() c:Disconnect() end) end
		table.clear(Core.CharConnections)

		local function checkTool(child)
			if child:IsA("Tool") then
				Core.CurrentTool = child
				Core.CurrentToolCategory = Core.getToolCategory(child)
				Core.CurrentSkillKey = nil
				table.insert(Core.CharConnections, child.AncestryChanged:Connect(function(_, parent)
					if not parent then Core.CurrentTool = nil end
				end))
			end
		end

		for _, child in ipairs(char:GetChildren()) do checkTool(child) end
		table.insert(Core.CharConnections, char.ChildAdded:Connect(checkTool))
		table.insert(Core.CharConnections, char.ChildRemoved:Connect(function(child)
			if child == Core.CurrentTool then Core.CurrentTool = nil end
		end))
	end

	if lp then
		trackConn(lp.CharacterAdded:Connect(setupCharacter))
		if lp.Character then setupCharacter(lp.Character) end
	end

	trackConn(UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not State.Running then return end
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
	end))

	task.spawn(function()
		while State.Running and (not lp or not lp:FindFirstChild("PlayerGui")) do task.wait(0.5) end
		if not State.Running then return end
		local pGui = lp.PlayerGui
		local main = pGui:WaitForChild("Main", 10)
		if main then
			local skills = main:WaitForChild("Skills", 10)
			if skills then
				local function hookBtn(b)
					if (b:IsA("ImageButton") or b:IsA("TextButton")) and table.find(SKILL_KEYS, b.Name) then
						trackConn(b.Activated:Connect(function()
							if State.Running then Core.setCurrentSkillKey(b.Name) end
						end))
					end
				end
				for _, wf in ipairs(skills:GetChildren()) do
					if wf:IsA("GuiObject") then
						for _, b in ipairs(wf:GetChildren()) do hookBtn(b) end
					end
				end
			end
		end
	end)

	pcall(function() Core.installHooks() end)
	_G.DarlingCombatCore = Core
	if getgenv then pcall(function() getgenv().DarlingCombatCore = Core end) end

	return Core
end)()

local FOVModule = (function()
	local Mod = { Enabled = false, Radius = 100, Mode = "Center" }
	local gui, ring, conn = nil, nil, nil
	local function cleanup() if conn then pcall(function() conn:Disconnect() end); conn = nil end; if ring then ring.Visible = false end end
	function Mod.enable()
		if not State.Running then return end
		Mod.Enabled = true; AimbotCore.FOV.Visible = true; AimbotCore.startLoop(); cleanup()
		if not gui then
			gui = Instance.new("ScreenGui"); gui.Name = "EtherealHub_FOV"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 50000
			pcall(function() gui.Parent = parentGui end)
			ring = Instance.new("Frame", gui); ring.AnchorPoint = Vector2.new(0.5, 0.5); ring.BackgroundTransparency = 1
			Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
			local st = Instance.new("UIStroke", ring); st.Thickness = 2; RegisterThemeStroke(st)
		end
		gui.Enabled = true; ring.Visible = true
		conn = RunService.RenderStepped:Connect(function()
			if not Mod.Enabled or not State.Running or not ring then return end
			local vp = (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
			local pos = (Mod.Mode == "Mouse" and not UserInputService.TouchEnabled) and UserInputService:GetMouseLocation() or Vector2.new(vp.X / 2, vp.Y / 2)
			ring.Size = UDim2.fromOffset(Mod.Radius * 2, Mod.Radius * 2); ring.Position = UDim2.fromOffset(pos.X, pos.Y)
		end)
	end
	function Mod.disable() Mod.Enabled = false; AimbotCore.FOV.Visible = false; cleanup(); if gui then gui.Enabled = false end; AimbotCore.stopLoop() end
	function Mod.setRadius(r) Mod.Radius = math.clamp(tonumber(r) or 100, 20, 600); AimbotCore.FOV.Radius = Mod.Radius end
	function Mod.setMode(m) Mod.Mode = tostring(m or "Center"); AimbotCore.FOV.Mode = Mod.Mode end
	return Mod
end)()

-- ============================================================
-- TRACERS MODULE (3D BEAM + 2D DRAWING/GUI LINE)
-- ============================================================
local TracersModule = (function()
	local Mod = {
		Enabled = false,
		Thickness = 2,
		Color = Color3.fromRGB(255, 255, 255),
		Origin = "Player", -- "Player", "Center", "Bottom", "Mouse"
		Type = "Both",     -- "3D Beam", "2D Line", "Both"
		Rainbow = false,
	}

	local renderConnection = nil
	local tracerModel, tracerAttachment0, tracerAttachment1, tracerBeam = nil, nil, nil, nil
	local drawingLine = nil
	local hasDrawing = (typeof(Drawing) == "table" or typeof(Drawing) == "userdata") and (typeof(Drawing.new) == "function")
	local overlayGui, guiLine = nil, nil

	local function makeRainbowSequence(offset)
		offset = offset or 0
		local kps = {}
		for i = 0, 6 do
			local h = ((i / 6) + offset) % 1
			kps[#kps + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(h, 0.85, 1))
		end
		return ColorSequence.new(kps)
	end

	local function safeParentGui(gui)
		if not gui then return false end
		if gethui then
			local ok, h = pcall(gethui)
			if ok and h and typeof(h) == "Instance" then
				if pcall(function() gui.Parent = h end) and gui.Parent == h then return true end
			end
		end
		if lp then
			local pg = lp:FindFirstChildOfClass("PlayerGui") or lp:FindFirstChild("PlayerGui")
			if pg and pcall(function() gui.Parent = pg end) and gui.Parent == pg then return true end
		end
		if CoreGui and pcall(function() gui.Parent = CoreGui end) and gui.Parent == CoreGui then return true end
		return gui.Parent ~= nil
	end

	local function getOverlayGui()
		if overlayGui and overlayGui.Parent then return overlayGui end
		local gui = Instance.new("ScreenGui")
		gui.Name = "DarlingHub_Tracers_Overlay"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 2147483647
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.Enabled = true
		pcall(function() gui.ScreenInsets = Enum.ScreenInsets.None end)
		if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
		safeParentGui(gui)
		overlayGui = gui
		return overlayGui
	end

	local function ensureGuiLine()
		if guiLine and guiLine.Parent then return guiLine end
		local overlay = getOverlayGui()
		if not overlay then return nil end
		local line = Instance.new("Frame")
		line.Name = "TracerLine"
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.BorderSizePixel = 0
		line.BackgroundColor3 = Mod.Color
		line.BackgroundTransparency = 0
		line.ZIndex = 10000
		line.Visible = false
		line.Parent = overlay
		guiLine = line
		return guiLine
	end

	local function ensureDrawingLine()
		if not hasDrawing then return nil end
		if drawingLine then return drawingLine end
		local ok, l = pcall(function()
			local line = Drawing.new("Line")
			line.Thickness = Mod.Thickness
			line.Color = Mod.Color
			line.Transparency = 1
			line.Visible = false
			return line
		end)
		if ok and l then
			drawingLine = l
			_G.DarlingDrawingTracerLine = l
			return drawingLine
		end
		return nil
	end

	local function createBeamTracer()
		if tracerModel and tracerModel.Parent then return end
		pcall(function()
			local parentFolder = Workspace:FindFirstChild("DarlingVisuals")
			if not parentFolder then
				parentFolder = Instance.new("Folder")
				parentFolder.Name = "DarlingVisuals"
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
			beam.Width0 = math.clamp(Mod.Thickness * 0.08, 0.1, 0.6)
			beam.Width1 = math.clamp(Mod.Thickness * 0.08, 0.1, 0.6)
			beam.FaceCamera = true
			beam.Segments = 1
			beam.LightEmission = 1
			beam.LightInfluence = 0
			beam.Color = ColorSequence.new(Mod.Color)
			beam.Transparency = NumberSequence.new(0)
			beam.Enabled = false
			beam.Parent = holderPart

			tracerModel = holderPart
			tracerAttachment0 = att0
			tracerAttachment1 = att1
			tracerBeam = beam
		end)
	end

	local function destroyBeamTracer()
		if tracerModel then
			pcall(function() tracerModel:Destroy() end)
			tracerModel = nil
		end
		tracerAttachment0, tracerAttachment1, tracerBeam = nil, nil, nil
	end

	local function isAlive(char)
		if not char then return false end
		local hum = char:FindFirstChildOfClass("Humanoid")
		return hum ~= nil and hum.Health > 0
	end

	local function hideVisuals()
		if tracerBeam then tracerBeam.Enabled = false end
		if drawingLine then pcall(function() drawingLine.Visible = false end) end
		if guiLine then guiLine.Visible = false end
	end

	local function resolveTargetPart()
		if AimbotCore.CurrentTargetPart and AimbotCore.CurrentTargetPart.Parent then
			if isAlive(AimbotCore.CurrentTargetPart.Parent) then
				return AimbotCore.CurrentTargetPart
			end
		end

		if _G.currentSilentAimTarget and _G.currentSilentAimTarget.Parent and isAlive(_G.currentSilentAimTarget.Parent) then
			return _G.currentSilentAimTarget
		end

		if _G.DarlingSilentAimTarget and _G.DarlingSilentAimTarget.Parent and isAlive(_G.DarlingSilentAimTarget.Parent) then
			return _G.DarlingSilentAimTarget
		end

		local cam = Workspace.CurrentCamera
		if not cam then return nil end
		local vp = cam.ViewportSize
		local screenCenter = Vector2.new(vp.X / 2, vp.Y / 2)
		local closestPart = nil
		local shortestDist = math.huge

		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= lp and p.Character and isAlive(p.Character) then
				local hrp = p.Character:FindFirstChild("HumanoidRootPart") or p.Character:FindFirstChild("Head")
				if hrp then
					local sPos, onScreen = cam:WorldToViewportPoint(hrp.Position)
					if onScreen and sPos.Z > 0 then
						local d = (Vector2.new(sPos.X, sPos.Y) - screenCenter).Magnitude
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

	local function getOriginPosition(lpHRP)
		local cam = Workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(800, 600)

		if Mod.Origin == "Mouse" and not UserInputService.TouchEnabled then
			local m = UserInputService:GetMouseLocation()
			if m.X > 0 and m.Y > 0 then return m end
		elseif Mod.Origin == "Bottom" then
			return Vector2.new(vp.X / 2, vp.Y - 10)
		elseif Mod.Origin == "Player" and lpHRP and cam then
			local sPos, onScreen = cam:WorldToViewportPoint(lpHRP.Position)
			if onScreen and sPos.Z > 0 then
				return Vector2.new(sPos.X, sPos.Y)
			end
		end
		return Vector2.new(vp.X / 2, vp.Y / 2)
	end

	local function onRender()
		if not Mod.Enabled or not State.Running then
			hideVisuals()
			return
		end

		local char = lp and lp.Character
		local lpHRP = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("Head"))
		local targetPart = resolveTargetPart()
		if not targetPart or not lpHRP then
			hideVisuals()
			return
		end

		local activeColor = (Mod.Rainbow or State.Rainbow) and Color3.fromHSV((os.clock() * 0.5) % 1, 0.85, 1) or State.Accent
		local want3D = (Mod.Type == "3D Beam" or Mod.Type == "Both")
		local want2D = (Mod.Type == "2D Line" or Mod.Type == "Both")

		if want3D then
			if not tracerBeam or not tracerBeam.Parent then
				createBeamTracer()
			end
			if tracerBeam and tracerAttachment0 and tracerAttachment1 then
				tracerAttachment0.WorldPosition = lpHRP.Position
				tracerAttachment1.WorldPosition = targetPart.Position
				if Mod.Rainbow or State.Rainbow then
					tracerBeam.Color = makeRainbowSequence((os.clock() * 0.5) % 1)
				else
					tracerBeam.Color = ColorSequence.new(activeColor)
				end
				tracerBeam.Enabled = true
			end
		elseif tracerBeam then
			tracerBeam.Enabled = false
		end

		if want2D then
			local cam = Workspace.CurrentCamera
			if not cam then hideVisuals(); return end

			local sPos, onScreen = cam:WorldToViewportPoint(targetPart.Position)
			if not onScreen or sPos.Z <= 0 then
				if drawingLine then pcall(function() drawingLine.Visible = false end) end
				if guiLine then guiLine.Visible = false end
				return
			end

			local fromPos = getOriginPosition(lpHRP)
			local toPos = Vector2.new(sPos.X, sPos.Y)

			local dLine = ensureDrawingLine()
			if dLine then
				local ok = pcall(function()
					dLine.From = fromPos
					dLine.To = toPos
					dLine.Color = activeColor
					dLine.Thickness = Mod.Thickness
					dLine.Visible = true
				end)
				if ok then
					if guiLine then guiLine.Visible = false end
					return
				end
			end

			local frame = ensureGuiLine()
			if frame then
				local delta = toPos - fromPos
				local dist = delta.Magnitude
				if dist < 2 then
					frame.Visible = false
					return
				end
				local angle = math.atan2(delta.Y, delta.X)
				local originX, originY = 0, 0
				pcall(function()
					if overlayGui and overlayGui:IsA("GuiObject") then
						originX = overlayGui.AbsolutePosition.X
						originY = overlayGui.AbsolutePosition.Y
					end
				end)
				frame.Size = UDim2.fromOffset(dist, Mod.Thickness)
				frame.Position = UDim2.fromOffset((fromPos.X + toPos.X) / 2 - originX, (fromPos.Y + toPos.Y) / 2 - originY)
				frame.Rotation = math.deg(angle)
				frame.BackgroundColor3 = activeColor
				frame.Visible = true
			end
		else
			if drawingLine then pcall(function() drawingLine.Visible = false end) end
			if guiLine then guiLine.Visible = false end
		end
	end

	function Mod.enable()
		if not State.Running then return end
		Mod.Enabled = true
		AimbotCore.Tracers.Visible = true
		_G.G_SilentAimShowLine = true
		_G.DarlingTracersVisible = true
		AimbotCore.startLoop()
		createBeamTracer()
		if Mod.Type == "2D Line" or Mod.Type == "Both" then
			ensureDrawingLine()
			ensureGuiLine()
		end
		if not renderConnection then
			renderConnection = RunService.RenderStepped:Connect(onRender)
		end
		return true
	end

	function Mod.disable()
		Mod.Enabled = false
		AimbotCore.Tracers.Visible = false
		_G.G_SilentAimShowLine = false
		_G.DarlingTracersVisible = false
		if renderConnection then
			pcall(function() renderConnection:Disconnect() end)
			renderConnection = nil
		end
		hideVisuals()
		AimbotCore.stopLoop()
	end

	function Mod.setType(t)
		if t == "3D Beam" or t == "2D Line" or t == "Both" then
			Mod.Type = t
		end
	end

	function Mod.setOrigin(o)
		if o == "Player" or o == "Center" or o == "Bottom" or o == "Mouse" then
			Mod.Origin = o
		end
	end

	function Mod.setThickness(t)
		local th = tonumber(t) or 2
		Mod.Thickness = th
		if tracerBeam then
			local w = math.clamp(th * 0.08, 0.1, 0.6)
			tracerBeam.Width0 = w
			tracerBeam.Width1 = w
		end
		if drawingLine then pcall(function() drawingLine.Thickness = th end) end
		if guiLine then guiLine.Size = UDim2.fromOffset(guiLine.Size.X.Offset, th) end
	end

	function Mod.destroy()
		Mod.disable()
		destroyBeamTracer()
		if drawingLine then pcall(function() drawingLine:Remove() end); drawingLine = nil end
		if guiLine then pcall(function() guiLine:Destroy() end); guiLine = nil end
		if overlayGui then pcall(function() overlayGui:Destroy() end); overlayGui = nil end
	end

	return Mod
end)()

local ESPModule = (function()
	local ESP = { Enabled = false, Style = "2D Boxes", Boxes = true, Names = true, Health = true, Distance = true, Chams = false, Cache = {}, Conn = nil, _lastUpdate = 0 }
	local gui = nil
	local function hideEntry(e) if not e then return end; if e.Container then e.Container.Visible = false end; if e.Billboard then e.Billboard.Enabled = false end; if e.Highlight then e.Highlight.Enabled = false end end
	local function makeEntry(p)
		if not gui then gui = Instance.new("ScreenGui"); gui.Name = "EtherealHub_ESP"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 40000; pcall(function() gui.Parent = parentGui end) end
		local c = Instance.new("Frame", gui); c.BackgroundTransparency = 1; c.Visible = false
		local box = Instance.new("Frame", c); box.Size = UDim2.fromScale(1, 1); box.BackgroundTransparency = 1; Instance.new("UIStroke", box).Color = Color3.fromRGB(255, 255, 255)
		local nameLbl = Instance.new("TextLabel", c); nameLbl.Size = UDim2.new(1, 0, 0, 14); nameLbl.Position = UDim2.new(0, 0, 0, -16); nameLbl.BackgroundTransparency = 1; nameLbl.Font = Enum.Font.GothamBold; nameLbl.TextSize = 12; nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		local infoLbl = Instance.new("TextLabel", c); infoLbl.Size = UDim2.new(1, 0, 0, 13); infoLbl.Position = UDim2.new(0, 0, 1, 2); infoLbl.BackgroundTransparency = 1; infoLbl.Font = Enum.Font.Gotham; infoLbl.TextSize = 10; infoLbl.TextColor3 = Color3.fromRGB(220, 220, 240)
		local bb = Instance.new("BillboardGui"); bb.Size = UDim2.fromOffset(220, 60); bb.StudsOffset = Vector3.new(0, 3, 0); bb.AlwaysOnTop = true; bb.Enabled = false
		local bLbl = Instance.new("TextLabel", bb); bLbl.Size = UDim2.fromScale(1, 1); bLbl.BackgroundTransparency = 1; bLbl.Font = Enum.Font.GothamBold; bLbl.TextSize = 12; bLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		return { Player = p, Container = c, Box = box, NameLbl = nameLbl, InfoLbl = infoLbl, Billboard = bb, BillLbl = bLbl }
	end
	local function stepEntry(e)
		local p = e.Player; local char = p and p.Parent and p.Character; local hrp = char and char:FindFirstChild("HumanoidRootPart"); local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hrp or not hum or hum.Health <= 0 then hideEntry(e); return end
		if ESP.Chams then
			if not e.Highlight then local hl = Instance.new("Highlight", char); hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop; hl.FillTransparency = 0.45; e.Highlight = hl end
			e.Highlight.FillColor = State.Accent; e.Highlight.Enabled = true
		elseif e.Highlight then e.Highlight.Enabled = false end
		local myHRP = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		local dist = myHRP and math.floor((hrp.Position - myHRP.Position).Magnitude) or 0
		local hpPct = math.floor(math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1) * 100)
		local text = p.DisplayName .. (ESP.Distance and (" [" .. dist .. "m]") or "") .. (ESP.Health and (" | HP " .. hpPct .. "%") or "")
		if ESP.Style == "Overhead Billboard" then
			e.Container.Visible = false; e.Billboard.Adornee = char:FindFirstChild("Head") or hrp; e.Billboard.Parent = e.Billboard.Adornee; e.BillLbl.Text = text; e.Billboard.Enabled = ESP.Names or ESP.Distance or ESP.Health
		else
			e.Billboard.Enabled = false; local cam = Workspace.CurrentCamera; local sp, onScr = cam and cam:WorldToViewportPoint(hrp.Position)
			if not cam or not onScr or sp.Z <= 0 then e.Container.Visible = false; return end
			local top = cam:WorldToViewportPoint(hrp.Position + Vector3.new(0, 2.8, 0)); local bot = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.2, 0))
			local h = math.clamp(math.abs(top.Y - bot.Y), 14, 2000); local w = math.clamp(h * 0.65, 10, 1400)
			e.Container.Position = UDim2.fromOffset(sp.X - w / 2, sp.Y - h / 2); e.Container.Size = UDim2.fromOffset(w, h); e.Container.Visible = true
			e.Box.Visible = ESP.Boxes; e.NameLbl.Visible = ESP.Names; e.NameLbl.Text = p.DisplayName; e.InfoLbl.Visible = ESP.Distance or ESP.Health; e.InfoLbl.Text = (ESP.Distance and (dist .. "m ") or "") .. (ESP.Health and ("HP:" .. hpPct .. "%") or "")
		end
	end
	function ESP.enable()
		if ESP.Enabled or not State.Running then return end; ESP.Enabled = true; if gui then gui.Enabled = true end
		ESP.Conn = RunService.RenderStepped:Connect(function()
			if not ESP.Enabled or not State.Running then return end; local now = os.clock(); if now - ESP._lastUpdate < 0.05 then return end; ESP._lastUpdate = now
			for _, p in ipairs(Players:GetPlayers()) do if p ~= lp then local e = ESP.Cache[p] or makeEntry(p); ESP.Cache[p] = e; stepEntry(e) end end
		end)
	end
	function ESP.disable() ESP.Enabled = false; if ESP.Conn then pcall(function() ESP.Conn:Disconnect() end); ESP.Conn = nil end; for _, e in pairs(ESP.Cache) do hideEntry(e) end; if gui then gui.Enabled = false end end
	function ESP.toggle(s) if s == nil then s = not ESP.Enabled end; if s then ESP.enable() else ESP.disable() end end
	trackConn(Players.PlayerRemoving:Connect(function(p) if ESP.Cache[p] then hideEntry(ESP.Cache[p]); ESP.Cache[p] = nil end end))
	return ESP
end)()

local WidgetsModule = (function()
	local Mod = { Locked = false }
	local guis = {}
	local function makePill(name, label, pos, onTap)
		local g = Instance.new("ScreenGui"); g.Name = name; g.ResetOnSpawn = false; g.DisplayOrder = 30000; g.IgnoreGuiInset = true; g.Enabled = false; pcall(function() g.Parent = parentGui end)
		local f = Instance.new("Frame", g); f.Size = UDim2.fromOffset(102, 42); f.Position = pos; f.BackgroundColor3 = Color3.fromRGB(16, 18, 28); f.BackgroundTransparency = 0.22
		Instance.new("UICorner", f).CornerRadius = UDim.new(0, 12); RegisterThemeStroke(Instance.new("UIStroke", f))
		local b = Instance.new("TextButton", f); b.Size = UDim2.fromScale(1, 1); b.BackgroundTransparency = 1; b.Text = label; b.Font = Enum.Font.GothamBold; b.TextSize = 11; b.TextColor3 = Color3.fromRGB(255, 255, 255)
		local dragging, dragStart, startPos, moved = false, nil, nil, false
		b.InputBegan:Connect(function(inp) if (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) and not Mod.Locked then dragging = true; moved = false; dragStart = inp.Position; startPos = f.Position end end)
		trackConn(UserInputService.InputChanged:Connect(function(inp) if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then local d = inp.Position - dragStart; if d.Magnitude > 8 then moved = true end; f.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y) end end))
		b.InputEnded:Connect(function(inp) if (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) and dragging then dragging = false; if not moved and onTap then pcall(onTap, b) end end end)
		guis[name] = g; return g, b
	end
	makePill("SuperJumpWidget", "SUPER JUMP", UDim2.new(0.84, 0, 0.58, 0), function() MovementEngine.DoSuperJump() end)
	makePill("CamlockWidget", "LOCK: OFF", UDim2.new(0.84, 0, 0.50, 0), function(btn)
		AimbotCore.LockPlayer = not AimbotCore.LockPlayer
		if AimbotCore.LockPlayer then AimbotCore.startLoop() else AimbotCore.LockedTargetPlayer = nil; AimbotCore.stopLoop() end
		btn.Text = AimbotCore.LockPlayer and "LOCK: ON" or "LOCK: OFF"
	end)
	makePill("DragonM1Widget", "ATK: OFF", UDim2.new(0.84, 0, 0.42, 0), function(btn) if FastAttackEngine.Enabled then FastAttackEngine.disable() else FastAttackEngine.enable() end; btn.Text = FastAttackEngine.Enabled and "ATK: ON" or "ATK: OFF" end)
	makePill("SanguineWidget", "MACRO", UDim2.new(0.84, 0, 0.34, 0), function() MacroEngine.executeCombo() end)
	function Mod.SetLocked(v) Mod.Locked = (v == true) end
	function Mod.SetVisible(name, v) if guis[name] then guis[name].Enabled = (v == true) and State.Running end end
	function Mod.HideAll() for _, g in pairs(guis) do if g then g.Enabled = false end end end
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
	grad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, topCol or Color3.fromRGB(32, 36, 54)), ColorSequenceKeypoint.new(1, botCol or Color3.fromRGB(14, 16, 26)) })
	grad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, transTop or 0.15), NumberSequenceKeypoint.new(1, transBot or 0.35) })
	return grad
end

local Notify
do
	local ToastContainer = Instance.new("Frame", ScreenGui)
	ToastContainer.Name = "ToastContainer"; ToastContainer.Size = UDim2.new(0, 224, 1, -36); ToastContainer.Position = UDim2.new(1, -240, 0, 18); ToastContainer.BackgroundTransparency = 1; ToastContainer.ZIndex = 500
	Instance.new("UIListLayout", ToastContainer).VerticalAlignment = Enum.VerticalAlignment.Bottom
	local activeToast, activeTimer = nil, nil
	Notify = function(titleText, msgText, duration, force)
		if not State.Running or (State.SuspendSave and not force) then return end
		duration = duration or 2.2
		if activeTimer then pcall(task.cancel, activeTimer); activeTimer = nil end
		if activeToast and activeToast.Parent then pcall(function() activeToast:Destroy() end); activeToast = nil end
		local toast = Instance.new("Frame", ToastContainer); toast.Size = UDim2.new(1, 0, 0, 48); toast.BackgroundColor3 = Color3.fromRGB(16, 18, 30); toast.BackgroundTransparency = 0.14
		Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 14); addGlassGradient(toast, Color3.fromRGB(36, 40, 60), Color3.fromRGB(14, 16, 26), 0.12, 0.28); RegisterThemeStroke(Instance.new("UIStroke", toast))
		local tLbl = Instance.new("TextLabel", toast); tLbl.Size = UDim2.new(1, -24, 0, 16); tLbl.Position = UDim2.new(0, 12, 0, 7); tLbl.BackgroundTransparency = 1; tLbl.Text = titleText; tLbl.Font = Enum.Font.GothamBold; tLbl.TextSize = 11.5; tLbl.TextColor3 = Color3.fromRGB(255, 255, 255); tLbl.TextXAlignment = Enum.TextXAlignment.Left; tLbl.ZIndex = 502
		local mLbl = Instance.new("TextLabel", toast); mLbl.Size = UDim2.new(1, -24, 0, 14); mLbl.Position = UDim2.new(0, 12, 0, 24); mLbl.BackgroundTransparency = 1; mLbl.Text = msgText; mLbl.Font = Enum.Font.Gotham; mLbl.TextSize = 10; mLbl.TextColor3 = Color3.fromRGB(195, 200, 224); mLbl.TextXAlignment = Enum.TextXAlignment.Left; mLbl.ZIndex = 502
		activeToast = toast
		activeTimer = task.delay(duration, function() if toast and toast.Parent then pcall(function() toast:Destroy() end) end; if activeToast == toast then activeToast = nil end end)
	end
end

local FPSPingOverlay = Instance.new("Frame", ScreenGui)
FPSPingOverlay.Name = "EtherealHub_FPSPingOverlay"; FPSPingOverlay.Size = UDim2.fromOffset(164, 28); FPSPingOverlay.Position = UDim2.fromOffset(16, 62); FPSPingOverlay.BackgroundColor3 = Color3.fromRGB(16, 18, 30); FPSPingOverlay.BackgroundTransparency = 0.2; FPSPingOverlay.Visible = false; FPSPingOverlay.ZIndex = 50
Instance.new("UICorner", FPSPingOverlay).CornerRadius = UDim.new(0, 11); addGlassGradient(FPSPingOverlay, Color3.fromRGB(34, 38, 56), Color3.fromRGB(14, 16, 24), 0.15, 0.35); RegisterThemeStroke(Instance.new("UIStroke", FPSPingOverlay))
local fpsLabel = Instance.new("TextLabel", FPSPingOverlay); fpsLabel.Size = UDim2.fromScale(1, 1); fpsLabel.BackgroundTransparency = 1; fpsLabel.Font = Enum.Font.GothamBold; fpsLabel.TextSize = 10; fpsLabel.TextColor3 = Color3.fromRGB(255, 255, 255); fpsLabel.Text = "FPS: -- | PING: --ms"; fpsLabel.ZIndex = 51
local fpsConn = nil
local function SetFPSPingVisible(show)
	State.ShowFPS = (show == true) and State.Running; FPSPingOverlay.Visible = State.ShowFPS
	if State.ShowFPS and not fpsConn then
		local last = 0
		fpsConn = RunService.RenderStepped:Connect(function(dt)
			if not State.Running or not State.ShowFPS then return end; local now = os.clock(); if now - last < 0.5 then return end; last = now
			local fps = (dt > 0) and math.floor(1 / dt) or 60; local ping = 0
			pcall(function() local item = Stats:FindFirstChild("Network") and Stats.Network:FindFirstChild("ServerStatsItem") and Stats.Network.ServerStatsItem:FindFirstChild("Data Ping"); if item then ping = math.floor(item:GetValue()) end end)
			fpsLabel.Text = string.format("FPS: %d | PING: %dms", fps, ping)
		end)
	elseif not State.ShowFPS and fpsConn then pcall(function() fpsConn:Disconnect() end); fpsConn = nil end
end

local FloatingOpen = Instance.new("ImageButton", ScreenGui)
FloatingOpen.Name = "FloatingOpen"; FloatingOpen.Size = UDim2.fromOffset(52, 52); FloatingOpen.Position = UDim2.new(0, 14, 0.22, 0); FloatingOpen.BackgroundColor3 = Color3.fromRGB(16, 18, 30); FloatingOpen.BackgroundTransparency = 0.15; FloatingOpen.Image = DEFAULT_LOGO_ID; FloatingOpen.ScaleType = Enum.ScaleType.Crop; FloatingOpen.Visible = false; FloatingOpen.ZIndex = 100
Instance.new("UICorner", FloatingOpen).CornerRadius = UDim.new(0, 14); RegisterThemeStroke(Instance.new("UIStroke", FloatingOpen))

local Main = Instance.new("Frame", ScreenGui)
Main.Name = "EtherealHub_MainWindow"; Main.Visible = false; Main.Size = UDim2.fromOffset(468, 326); Main.Position = UDim2.new(0.5, -234, 0.5, -163); Main.BackgroundColor3 = Color3.fromRGB(12, 14, 24); Main.BackgroundTransparency = 0.12; Main.ClipsDescendants = true; Main.Active = true
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 22); addGlassGradient(Main, Color3.fromRGB(26, 30, 46), Color3.fromRGB(10, 12, 20), 0.1, 0.22)
local mainStroke = Instance.new("UIStroke", Main); mainStroke.Thickness = 1.5; RegisterThemeStroke(mainStroke)

local MainScale = Instance.new("UIScale", Main)
if camera then
	local function updateScale() local vp = camera.ViewportSize; MainScale.Scale = math.clamp(math.min((vp.X - 20) / 468, (vp.Y - 20) / 326), 0.55, 0.95) end
	updateScale(); trackConn(camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale))
end

local WallpaperImage = Instance.new("ImageLabel", Main)
WallpaperImage.Name = "WallpaperImage"; WallpaperImage.AnchorPoint = Vector2.new(0.5, 0.5); WallpaperImage.Size = UDim2.new(1.16, 0, 1.16, 0); WallpaperImage.Position = UDim2.fromScale(0.5, 0.5); WallpaperImage.BackgroundTransparency = 1; WallpaperImage.ImageTransparency = 1; WallpaperImage.ScaleType = Enum.ScaleType.Crop; WallpaperImage.ZIndex = 0

local rainContainer = Instance.new("Frame", Main)
rainContainer.Name = "RainLayer"; rainContainer.Size = UDim2.fromScale(1, 1); rainContainer.BackgroundTransparency = 1; rainContainer.ClipsDescendants = true; rainContainer.ZIndex = 3
local rainDrops = {}
for i = 1, State.RainPoolCapacity do
	local d = Instance.new("Frame", rainContainer); d.Size = UDim2.fromOffset(2, 18); d.Position = UDim2.new(0, 0, -0.2, 0); d.BackgroundTransparency = 0.5; d.BorderSizePixel = 0; d.Visible = false
	Instance.new("UICorner", d).CornerRadius = UDim.new(1, 0); RegisterThemeFill(d); rainDrops[i] = d
end

local function stepRainDrop(idx)
	local d = rainDrops[idx]
	if not d or not State.Running or not Main.Visible or not State.RainEnabled or idx > State.MaxRainDrops then if d then d.Visible = false end; return end
	local sx = math.random(2, 98) / 100
	d.Position = UDim2.new(sx, 0, -0.15, 0); d.BackgroundTransparency = math.random(3, 6) / 10; d.Visible = true
	local tw = TweenService:Create(d, TweenInfo.new(math.random(5, 9) / 10, Enum.EasingStyle.Linear), { Position = UDim2.new(sx - 0.05, 0, 1.15, 0), BackgroundTransparency = 1 })
	tw.Completed:Connect(function() if State.Running and Main.Visible and State.RainEnabled and idx <= State.MaxRainDrops then task.delay(0.08, function() stepRainDrop(idx) end) else d.Visible = false end end)
	tw:Play()
end

local function refreshRain()
	for i, d in ipairs(rainDrops) do
		if State.Running and Main.Visible and State.RainEnabled and i <= State.MaxRainDrops then task.delay((i - 1) * 0.08, function() stepRainDrop(i) end) else d.Visible = false end
	end
end
trackConn(Main:GetPropertyChangedSignal("Visible"):Connect(refreshRain))

local Header = Instance.new("Frame", Main)
Header.Name = "Header"; Header.Size = UDim2.new(1, 0, 0, 48); Header.BackgroundColor3 = Color3.fromRGB(22, 26, 42); Header.BackgroundTransparency = 0.45; Header.ZIndex = 15
addGlassGradient(Header, Color3.fromRGB(38, 44, 68), Color3.fromRGB(16, 18, 30), 0.3, 0.65)
local headerDivider = Instance.new("Frame", Header); headerDivider.Size = UDim2.new(1, -24, 0, 1); headerDivider.Position = UDim2.new(0, 12, 1, -1); headerDivider.BackgroundColor3 = Color3.fromRGB(255, 255, 255); headerDivider.BackgroundTransparency = 0.88; headerDivider.BorderSizePixel = 0; headerDivider.ZIndex = 16
local Title = Instance.new("TextLabel", Header); Title.Position = UDim2.new(0, 16, 0, 8); Title.Size = UDim2.new(0, 240, 0, 17); Title.BackgroundTransparency = 1; Title.Text = APP_TITLE .. " • " .. APP_VERSION; Title.Font = Enum.Font.GothamBlack; Title.TextSize = 13.5; Title.TextColor3 = Color3.fromRGB(255, 255, 255); Title.TextXAlignment = Enum.TextXAlignment.Left; Title.ZIndex = 17
local SubTitle = Instance.new("TextLabel", Header); SubTitle.Position = UDim2.new(0, 16, 0, 25); SubTitle.Size = UDim2.new(0, 230, 0, 13); SubTitle.BackgroundTransparency = 1; SubTitle.Text = "by " .. APP_AUTHOR .. " • Mobile Glass UI"; SubTitle.Font = Enum.Font.GothamBold; SubTitle.TextSize = 9; SubTitle.TextXAlignment = Enum.TextXAlignment.Left; SubTitle.ZIndex = 17
RegisterThemeText(SubTitle)

local function minimizeUI() Main.Visible = false; FloatingOpen.Visible = true end
local function maximizeUI()
	if not State.Running then return end
	ScreenGui.Enabled = true; FloatingOpen.Visible = false; Main.Size = UDim2.fromOffset(468, 326); Main.Position = UDim2.new(0.5, -234, 0.5, -163); Main.Visible = true
	if State.RainEnabled then refreshRain() end
end
local function safeCloseUI()
	State.Running = false; SetFPSPingVisible(false); AimbotCore.forceStopAll(); MovementEngine.ResetAll(); HakiController.DisableAll(); SoruController.disableAll(); ClientTweaks.ResetAll(); FastAttackEngine.disable(); MacroEngine.destroyMobileButton(); WidgetsModule.HideAll(); FOVModule.disable(); TracersModule.destroy(); ESPModule.disable()
	for _, d in ipairs(rainDrops) do d.Visible = false end
	for _, c in ipairs(ActiveConnections) do pcall(function() c:Disconnect() end) end; table.clear(ActiveConnections)
	Main.Visible = false; FloatingOpen.Visible = false; ScreenGui.Enabled = false
end

local function makeHeaderBtn(sym, offX, col, cb)
	local b = Instance.new("TextButton", Header); b.Size = UDim2.fromOffset(30, 30); b.Position = UDim2.new(1, offX, 0.5, -15); b.BackgroundColor3 = Color3.fromRGB(24, 28, 44); b.BackgroundTransparency = 0.25; b.Text = sym; b.Font = Enum.Font.GothamBold; b.TextSize = 13; b.TextColor3 = col; b.ZIndex = 17
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 9); local st = Instance.new("UIStroke", b); st.Color = col; st.Transparency = 0.35; ConnectButton(b, cb)
end
makeHeaderBtn("-", -70, Color3.fromRGB(255, 255, 255), minimizeUI)
makeHeaderBtn("X", -35, Color3.fromRGB(255, 95, 95), safeCloseUI)
ConnectButton(FloatingOpen, maximizeUI)

do
	local dragging, dragStart, startPos = false, nil, nil
	trackConn(Header.InputBegan:Connect(function(inp) if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then dragging = true; dragStart = inp.Position; startPos = Main.Position end end))
	trackConn(UserInputService.InputEnded:Connect(function(inp) if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then dragging = false end end))
	trackConn(UserInputService.InputChanged:Connect(function(inp) if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then local d = inp.Position - dragStart; Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y) end end))
end

local Dock = Instance.new("ScrollingFrame", Main); Dock.Name = "BottomDock"; Dock.Size = UDim2.new(0, 112, 1, -60); Dock.Position = UDim2.fromOffset(10, 52); Dock.BackgroundColor3 = Color3.fromRGB(16, 18, 30); Dock.BackgroundTransparency = 0.35; Dock.ScrollBarThickness = 2; Dock.ZIndex = 15
Instance.new("UICorner", Dock).CornerRadius = UDim.new(0, 15); addGlassGradient(Dock, Color3.fromRGB(28, 32, 50), Color3.fromRGB(12, 14, 24), 0.25, 0.45); RegisterThemeStroke(Instance.new("UIStroke", Dock))
local dockPad = Instance.new("UIPadding", Dock); dockPad.PaddingTop = UDim.new(0, 6); dockPad.PaddingBottom = UDim.new(0, 6)
local dockList = Instance.new("UIListLayout", Dock); dockList.Padding = UDim.new(0, 4); dockList.HorizontalAlignment = Enum.HorizontalAlignment.Center
dockList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() Dock.CanvasSize = UDim2.new(0, 0, 0, dockList.AbsoluteContentSize.Y + 14) end)

local PageContainer = Instance.new("Frame", Main); PageContainer.Name = "PageContainer"; PageContainer.Size = UDim2.new(1, -138, 1, -60); PageContainer.Position = UDim2.fromOffset(128, 52); PageContainer.BackgroundTransparency = 1; PageContainer.ZIndex = 10

local Pages, DockButtons, DockBars = {}, {}, {}
local function SelectTab(id)
	for k, p in pairs(Pages) do p.Visible = (k == id) end
	for k, b in pairs(DockButtons) do
		local active = (k == id)
		b.BackgroundColor3 = active and Color3.fromRGB(28, 34, 52) or Color3.fromRGB(20, 23, 36); b.BackgroundTransparency = active and 0.12 or 0.42
		b.TextColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(195, 200, 224)
		if DockBars[k] then DockBars[k].Visible = active end
	end
end

local function CreateTabPage(id, labelText, order)
	local page = Instance.new("ScrollingFrame", PageContainer); page.Name = id .. "Page"; page.Size = UDim2.fromScale(1, 1); page.BackgroundTransparency = 1; page.ScrollBarThickness = 4; page.ScrollBarImageColor3 = State.Accent; page.Visible = false; page.ZIndex = 10
	local pList = Instance.new("UIListLayout", page); pList.Padding = UDim.new(0, 7); pList.SortOrder = Enum.SortOrder.LayoutOrder
	pList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() page.CanvasSize = UDim2.new(0, 0, 0, pList.AbsoluteContentSize.Y + 40) end)
	local btn = Instance.new("TextButton", Dock); btn.Name = "Dock_" .. id; btn.LayoutOrder = order; btn.Size = UDim2.new(1, -10, 0, 30); btn.BackgroundColor3 = Color3.fromRGB(20, 23, 36); btn.BackgroundTransparency = 0.42; btn.Text = labelText; btn.Font = Enum.Font.GothamBold; btn.TextSize = 10.5; btn.TextColor3 = Color3.fromRGB(195, 200, 224); btn.ZIndex = 16
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 9)
	local bar = Instance.new("Frame", btn); bar.Size = UDim2.new(0, 3, 0.58, 0); bar.Position = UDim2.new(0, 4, 0.21, 0); bar.BorderSizePixel = 0; bar.Visible = false; bar.ZIndex = 17
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0); RegisterThemeFill(bar)
	ConnectButton(btn, function() SelectTab(id) end)
	Pages[id] = page; DockButtons[id] = btn; DockBars[id] = bar
	return page
end

local function CreateSection(parent, title)
	local card = Instance.new("Frame", parent); card.Size = UDim2.new(1, 0, 0, 38); card.BackgroundColor3 = Color3.fromRGB(18, 21, 34); card.BackgroundTransparency = 0.25; card.ZIndex = 11
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 14); addGlassGradient(card, Color3.fromRGB(32, 36, 56), Color3.fromRGB(14, 16, 26), 0.2, 0.45)
	local st = Instance.new("UIStroke", card); st.Color = Color3.fromRGB(255, 255, 255); st.Transparency = 0.9
	local pad = Instance.new("UIPadding", card); pad.PaddingTop = UDim.new(0, 8); pad.PaddingBottom = UDim.new(0, 8); pad.PaddingLeft = UDim.new(0, 10); pad.PaddingRight = UDim.new(0, 10)
	local list = Instance.new("UIListLayout", card); list.Padding = UDim.new(0, 6); list.SortOrder = Enum.SortOrder.LayoutOrder
	list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() card.Size = UDim2.new(1, 0, 0, list.AbsoluteContentSize.Y + 18) end)
	local lbl = Instance.new("TextLabel", card); lbl.LayoutOrder = -100; lbl.Size = UDim2.new(1, 0, 0, 15); lbl.BackgroundTransparency = 1; lbl.Text = string.upper(title); lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 9.5; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 12
	RegisterThemeText(lbl)
	return card
end

local function CreateLabel(parent, text)
	local lbl = Instance.new("TextLabel", parent); lbl.Size = UDim2.new(1, 0, 0, 18); lbl.BackgroundTransparency = 1; lbl.Text = text; lbl.Font = State.Font; lbl.TextSize = 10.5; lbl.TextColor3 = Color3.fromRGB(205, 210, 232); lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 12
	return lbl
end

local function CreateToggle(parent, key, text, default, cb)
	local s = (default == true)
	local row = Instance.new("Frame", parent); row.Size = UDim2.new(1, 0, 0, 32); row.BackgroundColor3 = Color3.fromRGB(24, 28, 44); row.BackgroundTransparency = 0.32; row.ZIndex = 12
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 10)
	local lbl = Instance.new("TextLabel", row); lbl.Size = UDim2.new(1, -62, 1, 0); lbl.Position = UDim2.fromOffset(10, 0); lbl.BackgroundTransparency = 1; lbl.Text = text; lbl.Font = State.Font; lbl.TextSize = 10.5; lbl.TextColor3 = Color3.fromRGB(238, 240, 252); lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 13
	local pill = Instance.new("TextButton", row); pill.Size = UDim2.fromOffset(44, 22); pill.Position = UDim2.new(1, -52, 0.5, -11); pill.BackgroundColor3 = s and State.Accent or Color3.fromRGB(42, 46, 66); pill.Text = ""; pill.ZIndex = 13
	Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)
	if s then SetActiveToggle(pill, true) end
	local function apply(ns, silent)
		s = (ns == true); SetActiveToggle(pill, s); if not s then pill.BackgroundColor3 = Color3.fromRGB(42, 46, 66) end
		if not silent then if cb then cb(s) end; if ThemeRegistry.TriggerSave then ThemeRegistry.TriggerSave() end end
	end
	ConnectButton(pill, function() apply(not s, false) end)
	local api = { Set = apply, Get = function() return s end }
	if key then Controls[key] = api end
	return api
end

local function CreateSlider(parent, key, text, minV, maxV, defV, cb)
	local val = math.clamp(defV or minV, minV, maxV)
	local box = Instance.new("Frame", parent); box.Size = UDim2.new(1, 0, 0, 42); box.BackgroundColor3 = Color3.fromRGB(24, 28, 44); box.BackgroundTransparency = 0.32; box.ZIndex = 12
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 10)
	local lbl = Instance.new("TextLabel", box); lbl.Size = UDim2.new(1, -20, 0, 16); lbl.Position = UDim2.fromOffset(10, 3); lbl.BackgroundTransparency = 1; lbl.Text = text .. ": " .. tostring(val); lbl.Font = State.Font; lbl.TextSize = 10.5; lbl.TextColor3 = Color3.fromRGB(224, 228, 246); lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 13
	local track = Instance.new("TextButton", box); track.Size = UDim2.new(1, -20, 0, 10); track.Position = UDim2.fromOffset(10, 24); track.BackgroundColor3 = Color3.fromRGB(42, 46, 66); track.Text = ""; track.ZIndex = 13
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
	local fill = Instance.new("Frame", track); fill.Size = UDim2.fromScale((val - minV) / math.max(maxV - minV, 0.001), 1); fill.ZIndex = 14
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0); RegisterThemeFill(fill)
	local function setV(nv, silent)
		val = math.clamp(math.floor((nv + 0.5) * 100) / 100, minV, maxV)
		if maxV - minV >= 5 then val = math.floor(val + 0.5) end
		fill.Size = UDim2.fromScale((val - minV) / math.max(maxV - minV, 0.001), 1); lbl.Text = text .. ": " .. tostring(val)
		if not silent then if cb then cb(val) end; if ThemeRegistry.TriggerSave then ThemeRegistry.TriggerSave() end end
	end
	local sliding = false
	track.InputBegan:Connect(function(inp) if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then sliding = true; setV(minV + (maxV - minV) * math.clamp((inp.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1), false) end end)
	trackConn(UserInputService.InputEnded:Connect(function(inp) if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then sliding = false end end))
	trackConn(UserInputService.InputChanged:Connect(function(inp) if sliding and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then setV(minV + (maxV - minV) * math.clamp((inp.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1), false) end end))
	local api = { Set = setV, Get = function() return val end }
	if key then Controls[key] = api end
	return api
end

local function CreateDropdown(parent, key, text, opts, defV, cb)
	local idx = 1
	for i, o in ipairs(opts) do if o == defV then idx = i; break end end
	local cur = opts[idx] or opts[1]
	local b = Instance.new("TextButton", parent); b.Size = UDim2.new(1, 0, 0, 32); b.BackgroundColor3 = Color3.fromRGB(26, 30, 48); b.BackgroundTransparency = 0.25; b.Text = text .. ": " .. tostring(cur); b.Font = State.Font; b.TextSize = 10.5; b.TextColor3 = Color3.fromRGB(255, 255, 255); b.ZIndex = 12
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10); local st = Instance.new("UIStroke", b); st.Color = Color3.fromRGB(255, 255, 255); st.Transparency = 0.9
	local function pick(choice, silent)
		cur = choice; for i, o in ipairs(opts) do if o == choice then idx = i; break end end; b.Text = text .. ": " .. tostring(cur)
		if not silent then if cb then cb(cur) end; if ThemeRegistry.TriggerSave then ThemeRegistry.TriggerSave() end end
	end
	ConnectButton(b, function() if #opts == 0 then return end; idx = (idx % #opts) + 1; pick(opts[idx], false) end)
	local api = { Set = pick, Get = function() return cur end }
	if key then Controls[key] = api end
	return api
end

local function CreateButton(parent, text, cb)
	local b = Instance.new("TextButton", parent); b.Size = UDim2.new(1, 0, 0, 32); b.BackgroundColor3 = Color3.fromRGB(28, 32, 52); b.BackgroundTransparency = 0.22; b.Text = text; b.Font = Enum.Font.GothamBold; b.TextSize = 10.5; b.TextColor3 = Color3.fromRGB(255, 255, 255); b.ZIndex = 12
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10); local st = Instance.new("UIStroke", b); RegisterThemeStroke(st); st.Transparency = 0.55; ConnectButton(b, cb)
	return b
end

local function ApplyWallpaperByIndex(idx, silent)
	local clamped = math.clamp(tonumber(idx) or 1, 1, #WALLPAPERS); State.BgIdx = clamped; local wp = WALLPAPERS[clamped]
	if wp and wp.id ~= "" then WallpaperImage.Image = wp.id; WallpaperImage.ImageTransparency = 0.25 else WallpaperImage.Image = ""; WallpaperImage.ImageTransparency = 1 end
	if not silent then Notify("Wallpaper", "Applied: " .. (wp and wp.name or "Default"), 2, false) end
end

local loadSaved = nil

do
	local homeSec = CreateSection(CreateTabPage("Home", "Home", 1), APP_TITLE .. " (" .. APP_VERSION .. ")")
	CreateLabel(homeSec, "Player: " .. (lp and lp.DisplayName or "Guest"))
	CreateButton(homeSec, "Unstick Character Now", function()
		MovementEngine.ResetAll()
		unstickCharacter()
		Notify("Movement", "Character movement restored.", 2, true)
	end)
	CreateButton(homeSec, "Rejoin Server", function() local ts = game:GetService("TeleportService"); pcall(function() ts:Teleport(game.PlaceId, lp) end) end)

	local aimPage = CreateTabPage("Aimbot", "Aimbot", 2)
	local aimSec = CreateSection(aimPage, "Player & NPC Silent Aim")
	CreateToggle(aimSec, "PlayerAim", "Player Aimbot", false, function(v)
		AimbotCore.PlayerAimEnabled = v
		if not v then _G.G_PlayerSilentAim = false end
		if v or AimbotCore.NPCAimEnabled or AimbotCore.LockPlayer then AimbotCore.startLoop() else AimbotCore.stopLoop() end
	end)
	CreateToggle(aimSec, "NPCAim", "NPC Aimbot", false, function(v)
		AimbotCore.NPCAimEnabled = v
		if not v then _G.G_NPCSilentAim = false end
		if v or AimbotCore.PlayerAimEnabled or AimbotCore.LockPlayer then AimbotCore.startLoop() else AimbotCore.stopLoop() end
	end)
	CreateToggle(aimSec, "TeamCheck", "Team Check", false, function(v) AimbotCore.TeamCheck = v end)
	CreateDropdown(aimSec, "Hitbox", "Hitbox Part", { "Head", "HumanoidRootPart" }, "Head", function(v)
		AimbotCore.TargetHitbox = v
		AimbotCore.TargetPart = v
	end)
	CreateDropdown(aimSec, "AimMode", "Aim Mode", { "360", "FOV", "180" }, "360", function(v) AimbotCore.AimMode = v end)
	CreateDropdown(aimSec, "Priority", "Priority", { "Nearest", "Low HP", "Looking At Me" }, "Nearest", function(v) AimbotCore.TargetPriority = v end)
	CreateSlider(aimSec, "MaxRange", "Max Range", 100, 2500, 1000, function(v) AimbotCore.MaxRange = v end)
	CreateToggle(aimSec, "Prediction", "Velocity Prediction", true, function(v) AimbotCore.PredictionEnabled = v end)
	CreateSlider(aimSec, "PredAmt", "Prediction Amount", 0, 0.35, 0.12, function(v) AimbotCore.PredictionAmount = v end)
	CreateToggle(aimSec, "FOVVis", "Show FOV Circle", false, function(v) if v then FOVModule.enable() else FOVModule.disable() end end)
	CreateSlider(aimSec, "FOVRad", "FOV Radius", 20, 600, 100, function(v) FOVModule.setRadius(v) end)
	CreateDropdown(aimSec, "FOVMode", "FOV Origin", { "Center", "Mouse" }, "Center", function(v) FOVModule.setMode(v) end)

	local tracerSec = CreateSection(aimPage, "Tracers (3D Beam & 2D Line)")
	CreateToggle(tracerSec, "TracersVis", "Tracers", false, function(v) if v then TracersModule.enable() else TracersModule.disable() end end)
	CreateDropdown(tracerSec, "TracerType", "Tracer Type", { "Both", "3D Beam", "2D Line" }, "Both", function(v) TracersModule.setType(v) end)
	CreateDropdown(tracerSec, "TracerOrig", "2D Origin", { "Player", "Center", "Bottom", "Mouse" }, "Player", function(v) TracersModule.setOrigin(v) end)
	CreateSlider(tracerSec, "TracerThick", "Thickness", 1, 8, 2, function(v) TracersModule.setThickness(v) end)
	CreateToggle(tracerSec, "TracerRain", "Rainbow Tracer", false, function(v) TracersModule.Rainbow = v end)

	local pvpPage = CreateTabPage("PvP", "PvP", 3)
	local pvpSec = CreateSection(pvpPage, "Fast Attack & Haki")
	CreateToggle(pvpSec, "FastAtk", "Fast Attack Burst (Opt-In)", false, function(v) if v then FastAttackEngine.enable() else FastAttackEngine.disable() end end)
	CreateSlider(pvpSec, "AtkDelay", "Attack Delay (s)", 0.08, 0.30, 0.08, function(v) FastAttackEngine.Cooldown = v; FastAttackEngine.ClickDelay = v end)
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
	CreateToggle(soruSec, "SoruAim", "Soru Target Tracker", false, function(v) SoruController.setAimbot(v) end)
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
	CreateToggle(widSec, "WidAim", "Lock Player Widget", false, function(v) WidgetsModule.SetVisible("CamlockWidget", v) end)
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
	CreateButton(tweakSec, "Unstick Character", function() MovementEngine.ResetAll(); unstickCharacter() end)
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
				playerAim = AimbotCore.PlayerAimEnabled, npcAim = AimbotCore.NPCAimEnabled, teamCheck = AimbotCore.TeamCheck,
				hitbox = AimbotCore.TargetHitbox, aimMode = AimbotCore.AimMode, priority = AimbotCore.TargetPriority, maxRange = AimbotCore.MaxRange,
				pred = AimbotCore.PredictionEnabled, predAmt = AimbotCore.PredictionAmount, fovRad = FOVModule.Radius, fovMode = FOVModule.Mode,
				tracerType = TracersModule.Type, tracerOrig = TracersModule.Origin, tracerThick = TracersModule.Thickness, tracerRain = TracersModule.Rainbow,
				atkDelay = FastAttackEngine.Cooldown, atkRange = FastAttackEngine.Distance, macroLoop = MacroEngine.Loop, macroSlot = MacroEngine.ActiveSlot,
				macroBtn = MacroEngine.ShowMobileButton, soruWpn = SoruController.SkillWeapon, soruKey = SoruController.SkillKey, soruDelay = SoruController.SkillDelay,
				espStyle = ESPModule.Style, espBoxes = ESPModule.Boxes, espHealth = ESPModule.Health, espDist = ESPModule.Distance, espChams = ESPModule.Chams,
				lockWid = WidgetsModule.Locked, walkVal = MovementEngine.WalkSpeedValue, sJumpPow = MovementEngine.SuperJumpPower, flySpd = MovementEngine.FlySpeed,
				showFPS = State.ShowFPS,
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
			if type(d.maxRange) == "number" then AimbotCore.MaxRange = d.maxRange; if Controls.MaxRange then Controls.MaxRange.Set(d.maxRange, true) end end
			if type(d.showFPS) == "boolean" then SetFPSPingVisible(d.showFPS); if Controls.ShowFPS then Controls.ShowFPS.Set(d.showFPS, true) end end
		end)
		State.SuspendSave = false
		return true
	end

	ThemeRegistry.TriggerSave = function() saveNow(false) end

	CreateToggle(saveSec, "AutoSaveEn", "Auto Save Settings", false, function(v) State.AutoSaveEnabled = v; if v then saveNow(false) end end)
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

task.delay(0.35, function()
	if not State.Running then return end
	unstickCharacter()
	AimbotCore.startLoop()
	pcall(function() SelectTab("Home") end)
	pcall(maximizeUI)
	if State.Running then Notify(APP_TITLE, "Version " .. APP_VERSION .. " ready.", 2, true) end
end)

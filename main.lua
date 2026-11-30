--[[
    M_M HUB | Modern Glass UI + Live Wallpapers + Aimbot + ESP + Client Tweaks + Soru + Movement + Widgets + Full Auto Save + Smart Macro
]]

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

local APP_TITLE = "M_M HUB"
local APP_VERSION = "v4.6"
local APP_AUTHOR = "M_M HUB"
local DEFAULT_WALLPAPER_ID = "rbxassetid://103674761222554"
local DEFAULT_LOGO_ID = "rbxassetid://133155251609559"
local GITHUB_REPO_RAW = "https://raw.githubusercontent.com/instagramusa/D/main"

local FONT_ORDER = { "Gotham", "GothamBold", "GothamBlack", "SourceSans", "Code" }
local CurrentFontName = "Gotham"
local CurrentFont = Enum.Font.Gotham

local function ConnectButton(button, callback)
    if not button then return end
    pcall(function()
        button.Active = true
        button.Selectable = true
    end)

    local lastActivation = 0
    local touchStartPos = nil

    local function activate()
        local now = os.clock()
        if now - lastActivation < 0.2 then return end
        lastActivation = now
        if callback then
            task.spawn(function()
                local ok, err = pcall(callback)
                if not ok then
                    warn("[M_M HUB] Callback error: " .. tostring(err))
                end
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
    end)

    pcall(function()
        button.InputEnded:Connect(function(input)
            if (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) and touchStartPos then
                local dist = (input.Position - touchStartPos).Magnitude
                touchStartPos = nil
                if dist < 16 then
                    activate()
                end
            end
        end)
    end)
end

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
            if old.Name:find("MMHub") or old.Name:find("M_M_HUB") or old.Name:find("DarlingX")
                or old.Name == "DarlingHub_FOV" or old.Name == "DarlingHub_Tracers_Overlay"
                or old.Name == "DarlingPvPESPOverlay" or old.Name == "DarlingFloatingWidgets"
                or old.Name == "DarlingMacroWidget"
                or old.Name == "SuperJumpWidget" or old.Name == "CamlockWidget"
                or old.Name == "DragonM1Widget" or old.Name == "SanguineWidget" then
                pcall(function() old:Destroy() end)
            end
        end
    end
end)

local IsScriptRunning = true
local ActiveConnections = {}
local function trackConn(conn)
    if conn then table.insert(ActiveConnections, conn) end
    return conn
end

-- ============================================================
-- DYNAMIC THEME SYSTEM
-- ============================================================
local THEMES = {
    ["Purple"]  = Color3.fromRGB(138, 43, 226),
    ["Blue"]    = Color3.fromRGB(59, 130, 246),
    ["Pink"]    = Color3.fromRGB(236, 72, 153),
    ["Green"]   = Color3.fromRGB(16, 185, 129),
    ["Yellow"]  = Color3.fromRGB(234, 179, 8),
    ["Orange"]  = Color3.fromRGB(249, 115, 22),
    ["Red"]     = Color3.fromRGB(239, 68, 68),
    ["Cyan"]    = Color3.fromRGB(6, 182, 212),
    ["White"]   = Color3.fromRGB(255, 255, 255),
    ["Rainbow"] = Color3.fromRGB(138, 43, 226),
}
local THEME_ORDER = { "Purple", "Blue", "Pink", "Green", "Yellow", "Orange", "Red", "Cyan", "White", "Rainbow" }
local CurrentThemeName = "Cyan"
local CurrentAccent = THEMES.Cyan
local IsRainbowTheme = false
local RainbowSpeed = 0.4

local ThemeStrokes = {}
local ThemeTexts = {}
local ThemeButtons = {}
local ThemeFills = {}
local ActiveToggles = {}

local function SetActiveToggle(toggle, active)
    if not toggle then return end
    if active then
        ActiveToggles[toggle] = true
        toggle.BackgroundColor3 = CurrentAccent
    else
        ActiveToggles[toggle] = nil
        toggle.BackgroundColor3 = Color3.fromRGB(30, 28, 42)
    end
end

local function UpdateThemeColors()
    for i = #ThemeStrokes, 1, -1 do
        local stroke = ThemeStrokes[i]
        if stroke and stroke.Parent then
            stroke.Color = CurrentAccent
        else
            table.remove(ThemeStrokes, i)
        end
    end
    for i = #ThemeTexts, 1, -1 do
        local label = ThemeTexts[i]
        if label and label.Parent then
            label.TextColor3 = CurrentAccent
        else
            table.remove(ThemeTexts, i)
        end
    end
    for i = #ThemeFills, 1, -1 do
        local frame = ThemeFills[i]
        if frame and frame.Parent then
            frame.BackgroundColor3 = CurrentAccent
        else
            table.remove(ThemeFills, i)
        end
    end
    for toggle in pairs(ActiveToggles) do
        if toggle and toggle.Parent then
            toggle.BackgroundColor3 = CurrentAccent
        else
            ActiveToggles[toggle] = nil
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
    label.Font = CurrentFont
end

local function RegisterThemeFill(frame)
    table.insert(ThemeFills, frame)
    frame.BackgroundColor3 = CurrentAccent
end

local function ApplyFont(name)
    CurrentFontName = name
    CurrentFont = Enum.Font[name] or Enum.Font.Gotham
    for i = #ThemeTexts, 1, -1 do
        local label = ThemeTexts[i]
        if label and label.Parent then
            label.Font = CurrentFont
        else
            table.remove(ThemeTexts, i)
        end
    end
end

local TriggerAutoSave = nil

local function ApplyTheme(name)
    if not THEMES[name] then return end
    CurrentThemeName = name
    IsRainbowTheme = (name == "Rainbow")
    if not IsRainbowTheme then
        CurrentAccent = THEMES[name]
        UpdateThemeColors()
    end
    if TriggerAutoSave then TriggerAutoSave() end
end

local function ResetTheme()
    ApplyTheme("Cyan")
end

-- ============================================================
-- MOVEMENT ENGINE MODULE
-- ============================================================
local MovementEngine = (function()
    local LocalPlayer = Players.LocalPlayer

    local Engine = {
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

        SteppedConn = nil,
        JumpRequestConn = nil,
        WaterConn = nil,
        AntiLavaConn = nil,
        FlyConn = nil,
        FlyInputBeganConn = nil,
        FlyInputEndedConn = nil,
        FlyKeys = { W = false, A = false, S = false, D = false, Space = false, LeftShift = false },
        FlyBodyVelocity = nil,
        FlyBodyGyro = nil,
        DashThread = nil,
        WaterPlatform = nil,
    }

    local function getCharacter()
        local char = LocalPlayer and LocalPlayer.Character
        if char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            local hrp = char:FindFirstChild("HumanoidRootPart")
            return char, hum, hrp
        end
        return nil, nil, nil
    end

    local function checkSteppedGating()
        local needStepped = IsScriptRunning and (Engine.WalkSpeedEnabled or Engine.NoclipEnabled)

        if needStepped and not Engine.SteppedConn then
            Engine.SteppedConn = RunService.Stepped:Connect(function()
                if not IsScriptRunning then return end
                local char, hum, hrp = getCharacter()
                if not char or not hum or not hrp or hum.Health <= 0 then return end

                if Engine.WalkSpeedEnabled and hum.MoveDirection.Magnitude > 0 then
                    local spd = Engine.WalkSpeedValue or 150
                    hum.WalkSpeed = spd
                    local curY = hrp.AssemblyLinearVelocity.Y
                    hrp.AssemblyLinearVelocity = Vector3.new(hum.MoveDirection.X * spd, curY, hum.MoveDirection.Z * spd)
                end

                if Engine.NoclipEnabled then
                    for _, part in ipairs(char:GetDescendants()) do
                        if part:IsA("BasePart") and part.CanCollide then
                            part.CanCollide = false
                        end
                    end
                end
            end)
        elseif not needStepped and Engine.SteppedConn then
            pcall(function() Engine.SteppedConn:Disconnect() end)
            Engine.SteppedConn = nil
        end
    end

    function Engine.SetWalkSpeed(enabled, value)
        Engine.WalkSpeedEnabled = (enabled == true)
        if value then
            Engine.WalkSpeedValue = tonumber(value) or 150
        end
        _G.DarlingX_CustomWalkSpeed = Engine.WalkSpeedEnabled
        _G.DarlingX_WalkSpeedVal = Engine.WalkSpeedValue

        if not Engine.WalkSpeedEnabled then
            pcall(function()
                local _, hum = getCharacter()
                if hum then hum.WalkSpeed = 16 end
            end)
        end

        checkSteppedGating()
    end

    function Engine.SetWalkSpeedValue(val)
        Engine.WalkSpeedValue = tonumber(val) or 150
        _G.DarlingX_WalkSpeedVal = Engine.WalkSpeedValue
    end

    function Engine.SetDashLength(enabled, value)
        Engine.DashLengthEnabled = (enabled == true)
        if value then
            Engine.DashLengthValue = tonumber(value) or 30
        end
        _G.DarlingX_DashLengthEnabled = Engine.DashLengthEnabled
        _G.DarlingX_DashLength = Engine.DashLengthValue

        if Engine.DashThread then
            pcall(task.cancel, Engine.DashThread)
            Engine.DashThread = nil
        end

        if Engine.DashLengthEnabled and IsScriptRunning then
            Engine.DashThread = task.spawn(function()
                while IsScriptRunning and Engine.DashLengthEnabled do
                    local char = LocalPlayer and LocalPlayer.Character
                    if char then
                        local targetLen = Engine.DashLengthValue or 30
                        if char:GetAttribute("DashLength") ~= targetLen then
                            pcall(function()
                                char:SetAttribute("DashLength", targetLen)
                                char:SetAttribute("DashLengthAir", targetLen)
                            end)
                        end
                    end
                    task.wait(0.2)
                end
                Engine.DashThread = nil
            end)
        else
            pcall(function()
                local char = LocalPlayer and LocalPlayer.Character
                if char then
                    char:SetAttribute("DashLength", 1)
                    char:SetAttribute("DashLengthAir", 1)
                end
            end)
        end
    end

    function Engine.SetDashDistance(val)
        Engine.DashLengthValue = tonumber(val) or 30
        _G.DarlingX_DashLength = Engine.DashLengthValue
    end

    function Engine.DoSuperJump()
        if not IsScriptRunning then return end
        local char, hum, hrp = getCharacter()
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

            local vel = hrp.AssemblyLinearVelocity or Vector3.zero
            hrp.AssemblyLinearVelocity = Vector3.new(vel.X, power, vel.Z)

            task.delay(0.18, function()
                if bv and bv.Parent then pcall(function() bv:Destroy() end) end
            end)
        end)
    end

    function Engine.SetSuperJump(enabled, power)
        Engine.SuperJumpEnabled = (enabled == true)
        if power then
            Engine.SuperJumpPower = tonumber(power) or 216
        end
        _G.DarlingX_SuperJump = Engine.SuperJumpEnabled
        _G.DarlingX_SuperJumpPower = Engine.SuperJumpPower

        local ew = _G.DarlingX_ExtraWidgets
        if ew and ew.SetSuperJumpWidgetVisible then
            pcall(ew.SetSuperJumpWidgetVisible, Engine.SuperJumpEnabled)
        end
    end

    function Engine.SetSuperJumpPower(power)
        Engine.SuperJumpPower = tonumber(power) or 216
        _G.DarlingX_SuperJumpPower = Engine.SuperJumpPower
    end

    function Engine.SetInfiniteJump(enabled)
        Engine.InfiniteJumpEnabled = (enabled == true)
        _G.DarlingX_InfJump = Engine.InfiniteJumpEnabled

        if Engine.InfiniteJumpEnabled and IsScriptRunning and not Engine.JumpRequestConn then
            Engine.JumpRequestConn = UserInputService.JumpRequest:Connect(function()
                if not IsScriptRunning or not Engine.InfiniteJumpEnabled then return end
                local _, hum = getCharacter()
                if hum and hum.Health > 0 then
                    pcall(function()
                        hum:ChangeState(Enum.HumanoidStateType.Jumping)
                    end)
                end
            end)
        elseif (not Engine.InfiniteJumpEnabled or not IsScriptRunning) and Engine.JumpRequestConn then
            pcall(function() Engine.JumpRequestConn:Disconnect() end)
            Engine.JumpRequestConn = nil
        end
    end

    function Engine.SetNoclip(enabled)
        Engine.NoclipEnabled = (enabled == true)
        _G.DarlingX_Noclip = Engine.NoclipEnabled
        checkSteppedGating()
    end

    local function getWaterPlatform()
        if Engine.WaterPlatform and Engine.WaterPlatform.Parent then
            return Engine.WaterPlatform
        end
        local plat = Instance.new("Part")
        plat.Name = "DarlingWaterPlatform"
        plat.Size = Vector3.new(200, 1, 200)
        plat.Transparency = 1
        plat.Anchored = true
        plat.CanCollide = false
        plat.CanTouch = false
        plat.CanQuery = false
        plat.CastShadow = false
        plat.Parent = Workspace
        Engine.WaterPlatform = plat
        return plat
    end

    function Engine.SetWalkOnWater(enabled)
        Engine.WalkOnWaterEnabled = (enabled == true)
        _G.DarlingX_WalkOnWater = Engine.WalkOnWaterEnabled

        if Engine.WalkOnWaterEnabled and IsScriptRunning and not Engine.WaterConn then
            Engine.WaterConn = RunService.Heartbeat:Connect(function()
                if not IsScriptRunning or not Engine.WalkOnWaterEnabled then return end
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
        elseif (not Engine.WalkOnWaterEnabled or not IsScriptRunning) and Engine.WaterConn then
            pcall(function() Engine.WaterConn:Disconnect() end)
            Engine.WaterConn = nil
            if Engine.WaterPlatform then
                pcall(function() Engine.WaterPlatform:Destroy() end)
                Engine.WaterPlatform = nil
            end
        end
    end

    function Engine.SetAntiLava(enabled)
        Engine.AntiLavaEnabled = (enabled == true)
        _G.DarlingX_AntiLava = Engine.AntiLavaEnabled

        if Engine.AntiLavaEnabled and IsScriptRunning then
            if not Engine.AntiLavaConn then
                local timer = 0
                Engine.AntiLavaConn = RunService.Stepped:Connect(function(_, dt)
                    timer = timer + dt
                    if timer < 0.25 then return end
                    timer = 0
                    if not IsScriptRunning or not Engine.AntiLavaEnabled then return end
                    pcall(function()
                        local char = LocalPlayer and LocalPlayer.Character
                        if char then
                            for _, part in ipairs(char:GetDescendants()) do
                                if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart"
                                and part.Name ~= "Torso" and part.Name ~= "UpperTorso"
                                and part.Name ~= "LowerTorso" and part.Name ~= "Head" then
                                    part.CanTouch = false
                                end
                            end
                        end
                    end)
                end)
            end
            pcall(function()
                for _, v in ipairs(Workspace:GetDescendants()) do
                    if v.Name == "Lava" or v.Name == "LavaParts" then
                        pcall(function() v:Destroy() end)
                    end
                end
            end)
        else
            if Engine.AntiLavaConn then
                pcall(function() Engine.AntiLavaConn:Disconnect() end)
                Engine.AntiLavaConn = nil
            end
            pcall(function()
                local char = LocalPlayer and LocalPlayer.Character
                if char then
                    for _, part in ipairs(char:GetDescendants()) do
                        if part:IsA("BasePart") then
                            part.CanTouch = true
                        end
                    end
                end
            end)
        end
    end

    local function updateFlyMovement()
        if not IsScriptRunning or not Engine.FlyEnabled then return end
        local char, hum, hrp = getCharacter()
        if not char or not hum or not hrp or hum.Health <= 0 then return end
        if not Engine.FlyBodyVelocity or not Engine.FlyBodyGyro then return end

        local cam = Workspace.CurrentCamera
        if not cam then return end
        Engine.FlyBodyGyro.CFrame = cam.CFrame

        local moveDir = Vector3.new(0, 0, 0)
        local camCF = cam.CFrame

        local m = hum.MoveDirection
        if m.Magnitude > 0 then
            local fwd = m:Dot(camCF.LookVector)
            local rgt = m:Dot(camCF.RightVector)
            moveDir = (camCF.LookVector * fwd + camCF.RightVector * rgt)
        end

        local keys = Engine.FlyKeys
        if keys.W then moveDir = moveDir + camCF.LookVector end
        if keys.S then moveDir = moveDir - camCF.LookVector end
        if keys.A then moveDir = moveDir - camCF.RightVector end
        if keys.D then moveDir = moveDir + camCF.RightVector end
        if keys.Space then moveDir = moveDir + Vector3.new(0, 1, 0) end
        if keys.LeftShift then moveDir = moveDir - Vector3.new(0, 1, 0) end

        local spd = Engine.FlySpeed or 70
        if moveDir.Magnitude > 0 then
            Engine.FlyBodyVelocity.Velocity = moveDir.Unit * spd
        else
            Engine.FlyBodyVelocity.Velocity = Vector3.new(0, 0, 0)
        end
    end

    function Engine.SetFly(enabled, speed)
        Engine.FlyEnabled = (enabled == true)
        if speed then
            Engine.FlySpeed = tonumber(speed) or 70
        end
        _G.DarlingX_Fly = Engine.FlyEnabled
        _G.DarlingX_FlySpeed = Engine.FlySpeed

        if Engine.FlyEnabled and IsScriptRunning then
            local char, hum, hrp = getCharacter()
            if not char or not hum or not hrp then return end

            local cam = Workspace.CurrentCamera

            if not Engine.FlyBodyVelocity or not Engine.FlyBodyVelocity.Parent then
                local bv = Instance.new("BodyVelocity")
                bv.Name = "DarlingFlyVelocity"
                bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
                bv.Velocity = Vector3.new(0, 0, 0)
                bv.Parent = hrp
                Engine.FlyBodyVelocity = bv
            end

            if not Engine.FlyBodyGyro or not Engine.FlyBodyGyro.Parent then
                local bg = Instance.new("BodyGyro")
                bg.Name = "DarlingFlyGyro"
                bg.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
                bg.P = 10000
                if cam then bg.CFrame = cam.CFrame end
                bg.Parent = hrp
                Engine.FlyBodyGyro = bg
            end

            hum.PlatformStand = true

            if not Engine.FlyInputBeganConn then
                Engine.FlyInputBeganConn = UserInputService.InputBegan:Connect(function(inp)
                    if inp.KeyCode == Enum.KeyCode.W then Engine.FlyKeys.W = true end
                    if inp.KeyCode == Enum.KeyCode.A then Engine.FlyKeys.A = true end
                    if inp.KeyCode == Enum.KeyCode.S then Engine.FlyKeys.S = true end
                    if inp.KeyCode == Enum.KeyCode.D then Engine.FlyKeys.D = true end
                    if inp.KeyCode == Enum.KeyCode.Space then Engine.FlyKeys.Space = true end
                    if inp.KeyCode == Enum.KeyCode.LeftShift then Engine.FlyKeys.LeftShift = true end
                end)
            end
            if not Engine.FlyInputEndedConn then
                Engine.FlyInputEndedConn = UserInputService.InputEnded:Connect(function(inp)
                    if inp.KeyCode == Enum.KeyCode.W then Engine.FlyKeys.W = false end
                    if inp.KeyCode == Enum.KeyCode.A then Engine.FlyKeys.A = false end
                    if inp.KeyCode == Enum.KeyCode.S then Engine.FlyKeys.S = false end
                    if inp.KeyCode == Enum.KeyCode.D then Engine.FlyKeys.D = false end
                    if inp.KeyCode == Enum.KeyCode.Space then Engine.FlyKeys.Space = false end
                    if inp.KeyCode == Enum.KeyCode.LeftShift then Engine.FlyKeys.LeftShift = false end
                end)
            end

            if not Engine.FlyConn then
                Engine.FlyConn = RunService.Stepped:Connect(function()
                    updateFlyMovement()
                end)
            end
        else
            if Engine.FlyConn then
                pcall(function() Engine.FlyConn:Disconnect() end)
                Engine.FlyConn = nil
            end
            if Engine.FlyInputBeganConn then
                pcall(function() Engine.FlyInputBeganConn:Disconnect() end)
                Engine.FlyInputBeganConn = nil
            end
            if Engine.FlyInputEndedConn then
                pcall(function() Engine.FlyInputEndedConn:Disconnect() end)
                Engine.FlyInputEndedConn = nil
            end
            for k in pairs(Engine.FlyKeys) do
                Engine.FlyKeys[k] = false
            end
            if Engine.FlyBodyVelocity then
                pcall(function() Engine.FlyBodyVelocity:Destroy() end)
                Engine.FlyBodyVelocity = nil
            end
            if Engine.FlyBodyGyro then
                pcall(function() Engine.FlyBodyGyro:Destroy() end)
                Engine.FlyBodyGyro = nil
            end

            local _, hum = getCharacter()
            if hum then
                hum.PlatformStand = false
                hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
                hum:ChangeState(Enum.HumanoidStateType.Running)
            end
        end
    end

    function Engine.SetFlySpeed(speed)
        Engine.FlySpeed = tonumber(speed) or 70
        _G.DarlingX_FlySpeed = Engine.FlySpeed
    end

    function Engine.ResetAll()
        Engine.SetWalkSpeed(false, 150)
        Engine.SetDashLength(false, 30)
        Engine.SetSuperJump(false, 216)
        Engine.SetInfiniteJump(false)
        Engine.SetNoclip(false)
        Engine.SetWalkOnWater(false)
        Engine.SetAntiLava(false)
        Engine.SetFly(false, 70)

        pcall(function()
            local _, hum = getCharacter()
            if hum then
                hum.WalkSpeed = 16
                hum.JumpPower = 50
            end
        end)
    end

    return Engine
end)()

-- ============================================================
-- CLIENT TWEAKS, CAMERA SHAKE, MUSIC & FFLAGS SUITE
-- ============================================================
local ClientTweaks = {
    FFlags1Enabled = false,
    NoAnimEnabled = false,
    NoCameraShakeEnabled = false,
    MuteBackgroundMusicEnabled = false,

    FFlagsAddedConn = nil,
    FFlagsThread = nil,
    NoAnimConn = nil,
    NoCameraShakeConn = nil,
    MusicAddedConn = nil,
    SavedSoundVolumes = {},
}

local function getExecutorFunc(name)
    if typeof(rawget) == "function" and rawget(_G, name) then return _G[name] end
    if typeof(getgenv) == "function" and getgenv()[name] then return getgenv()[name] end
    return nil
end

local function isCharacterPart(obj)
    local char = lp and lp.Character
    if char and obj:IsDescendantOf(char) then return true end
    for _, p in ipairs(Players:GetPlayers()) do
        local c = p.Character
        if c and obj:IsDescendantOf(c) then return true end
    end
    return false
end

local function optimizePart(obj)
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
local function handleDebris(obj)
    if not obj:IsA("BasePart") or obj.Anchored or isCharacterPart(obj) then return end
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
    if ClientTweaks.FFlags1Enabled == target then return end
    ClientTweaks.FFlags1Enabled = target

    if ClientTweaks.FFlags1Enabled then
        pcall(function()
            local setfps = (type(setfpscap) == "function" and setfpscap) or getExecutorFunc("setfpscap")
            if setfps then pcall(setfps, 120) end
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

        task.spawn(function()
            local all = Workspace:GetDescendants()
            for i, v in ipairs(all) do
                if not ClientTweaks.FFlags1Enabled or not IsScriptRunning then break end
                optimizePart(v)
                handleDebris(v)
                if i % 250 == 0 then
                    RunService.Heartbeat:Wait()
                end
            end
        end)

        if not ClientTweaks.FFlagsAddedConn then
            ClientTweaks.FFlagsAddedConn = Workspace.DescendantAdded:Connect(function(v)
                if not ClientTweaks.FFlags1Enabled or not IsScriptRunning then return end
                task.delay(0.05, function()
                    if ClientTweaks.FFlags1Enabled and IsScriptRunning and v and v.Parent then
                        optimizePart(v)
                        handleDebris(v)
                    end
                end)
            end)
        end

        if not ClientTweaks.FFlagsThread then
            ClientTweaks.FFlagsThread = task.spawn(function()
                while ClientTweaks.FFlags1Enabled and IsScriptRunning do
                    clearAtmosphere()
                    task.wait(3.0)
                end
                ClientTweaks.FFlagsThread = nil
            end)
        end
    else
        if ClientTweaks.FFlagsAddedConn then
            pcall(function() ClientTweaks.FFlagsAddedConn:Disconnect() end)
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
            if setfps then pcall(setfps, 60) end
        end)

        pcall(function()
            local sff = (type(setfflag) == "function" and setfflag) or getExecutorFunc("setfflag")
            if sff then
                pcall(sff, "DFIntTaskSchedulerTargetFps", "60")
                pcall(sff, "FIntRenderShadowIntensity", "100")
                pcall(sff, "FFlagGlobalWindRendering", "True")
            end
        end)
    end
end

local ATTACK_KEYWORDS = { "attack", "slash", "punch", "m1", "combo", "hit", "tool", "ability", "skill", "kamehameha", "bullet", "gun", "sword", "melee", "fruit" }

local function isAttackAnim(track)
    local name = string.lower(track.Name or "")
    for _, kw in ipairs(ATTACK_KEYWORDS) do
        if string.find(name, kw, 1, true) then return true end
    end
    if track.Priority == Enum.AnimationPriority.Action or track.Priority == Enum.AnimationPriority.Action2 then
        return true
    end
    return false
end

function ClientTweaks.SetNoAnimations(state)
    local target = (state == true)
    if ClientTweaks.NoAnimEnabled == target then return end
    ClientTweaks.NoAnimEnabled = target

    if ClientTweaks.NoAnimEnabled and not ClientTweaks.NoAnimConn then
        local lastAnimTick = 0
        ClientTweaks.NoAnimConn = RunService.Heartbeat:Connect(function()
            if not ClientTweaks.NoAnimEnabled or not IsScriptRunning then return end
            local now = os.clock()
            if now - lastAnimTick < 0.08 then return end
            lastAnimTick = now

            local char = lp and lp.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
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
    elseif not ClientTweaks.NoAnimEnabled and ClientTweaks.NoAnimConn then
        pcall(function() ClientTweaks.NoAnimConn:Disconnect() end)
        ClientTweaks.NoAnimConn = nil
    end
end

function ClientTweaks.SetNoCameraShake(state)
    local target = (state == true)
    if ClientTweaks.NoCameraShakeEnabled == target then return end
    ClientTweaks.NoCameraShakeEnabled = target
    _G.MMHub_NoCameraShake = target

    if target and not ClientTweaks.NoCameraShakeConn then
        ClientTweaks.NoCameraShakeConn = RunService.RenderStepped:Connect(function()
            if not ClientTweaks.NoCameraShakeEnabled or not IsScriptRunning then return end
            pcall(function()
                local char = lp and lp.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if hum and hum.CameraOffset.Magnitude > 0.01 then
                    hum.CameraOffset = Vector3.zero
                end
            end)
        end)
    elseif not target and ClientTweaks.NoCameraShakeConn then
        pcall(function() ClientTweaks.NoCameraShakeConn:Disconnect() end)
        ClientTweaks.NoCameraShakeConn = nil
        pcall(function()
            local char = lp and lp.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then hum.CameraOffset = Vector3.zero end
        end)
    end
end

local function isAmbientOrMusicSound(snd)
    if not snd or not snd:IsA("Sound") then return false end
    if isCharacterPart(snd) then return false end
    local name = string.lower(snd.Name or "")
    local parentName = snd.Parent and string.lower(snd.Parent.Name or "") or ""
    if name:find("music", 1, true) or name:find("bgm", 1, true) or name:find("ambient", 1, true)
        or name:find("soundtrack", 1, true) or name:find("theme", 1, true) or name:find("song", 1, true)
        or parentName:find("music", 1, true) or parentName:find("bgm", 1, true) or parentName:find("ambient", 1, true) then
        return true
    end
    if snd.Parent == SoundService or snd.Parent == Workspace or snd:IsDescendantOf(SoundService) then
        return true
    end
    return false
end

local function muteSoundInstance(snd)
    if not isAmbientOrMusicSound(snd) then return end
    pcall(function()
        if ClientTweaks.SavedSoundVolumes[snd] == nil then
            ClientTweaks.SavedSoundVolumes[snd] = snd.Volume
        end
        snd.Volume = 0
    end)
end

local function restoreAllSounds()
    for snd, prevVol in pairs(ClientTweaks.SavedSoundVolumes) do
        pcall(function()
            if snd and snd.Parent and snd:IsA("Sound") then
                snd.Volume = tonumber(prevVol) or 0.5
            end
        end)
        ClientTweaks.SavedSoundVolumes[snd] = nil
    end
end

function ClientTweaks.SetMuteBackgroundMusic(state)
    local target = (state == true)
    if ClientTweaks.MuteBackgroundMusicEnabled == target then return end
    ClientTweaks.MuteBackgroundMusicEnabled = target
    _G.MMHub_MuteBackgroundMusic = target

    if target then
        for _, obj in ipairs(SoundService:GetDescendants()) do
            if obj:IsA("Sound") then muteSoundInstance(obj) end
        end
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("Sound") then muteSoundInstance(obj) end
        end

        if not ClientTweaks.MusicAddedConn then
            ClientTweaks.MusicAddedConn = game.DescendantAdded:Connect(function(obj)
                if not ClientTweaks.MuteBackgroundMusicEnabled or not IsScriptRunning then return end
                if obj:IsA("Sound") then
                    task.defer(function()
                        if ClientTweaks.MuteBackgroundMusicEnabled and IsScriptRunning then
                            muteSoundInstance(obj)
                        end
                    end)
                end
            end)
        end
    else
        if ClientTweaks.MusicAddedConn then
            pcall(function() ClientTweaks.MusicAddedConn:Disconnect() end)
            ClientTweaks.MusicAddedConn = nil
        end
        restoreAllSounds()
    end
end

function ClientTweaks.ResetAll()
    ClientTweaks.SetFFlags1(false)
    ClientTweaks.SetNoAnimations(false)
    ClientTweaks.SetNoCameraShake(false)
    ClientTweaks.SetMuteBackgroundMusic(false)
end

-- ============================================================
-- SORU CONTROLLER MODULE
-- ============================================================
local SoruController = (function()
    local Mouse = lp and lp:GetMouse()

    local Controller = {
        MasterEnabled = false,
        InfiniteEnabled = false,
        AimbotEnabled = false,
        TargetMode = "Nearest Player",
        SelectedPlayer = nil,
        MaxDistance = 2000,
        SkillComboEnabled = false,
        SkillWeapon = "Fruit",
        SkillKey = "Z",
        SkillDelay = 0.25,

        Hooked = false,
        InfiniteLoopRunning = false,
        CharConns = {},
    }

    local FLASH_NAMES = { "FlashStepRegular", "FlashStepDraco", "FlashStep", "Flashstep", "Soru" }
    local FLASH_IDS = { "17555632156", "18461649274", "616006778", "616010882", "5403485593", "5403491911" }

    local function isFlashstepAnim(track)
        if not track then return false end
        local name = track.Name and track.Name:lower() or ""
        for _, n in ipairs(FLASH_NAMES) do
            if name:find(n:lower(), 1, true) then return true end
        end
        local anim = track.Animation
        local id = anim and anim.AnimationId and anim.AnimationId:match("%d+") or ""
        for _, fid in ipairs(FLASH_IDS) do
            if id == fid then return true end
        end
        return false
    end

    local function getAimbotTarget()
        local myChar = lp and lp.Character
        local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if not myHRP then return nil end

        if Controller.TargetMode ~= "Nearest Player" and Controller.SelectedPlayer then
            local targetPlayer = Players:FindFirstChild(Controller.SelectedPlayer)
            if targetPlayer and targetPlayer.Character then
                local eHRP = targetPlayer.Character:FindFirstChild("HumanoidRootPart")
                local eHum = targetPlayer.Character:FindFirstChildOfClass("Humanoid")
                if eHRP and eHum and eHum.Health > 0 then
                    local dist = (myHRP.Position - eHRP.Position).Magnitude
                    if dist <= Controller.MaxDistance then
                        return eHRP
                    end
                end
            end
        end

        local closestDist = Controller.MaxDistance
        local bestHRP = nil

        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= lp and p.Character then
                local eHRP = p.Character:FindFirstChild("HumanoidRootPart")
                local eHum = p.Character:FindFirstChildOfClass("Humanoid")
                if eHRP and eHum and eHum.Health > 0 then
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
        if Controller.Hooked then return end
        if not hookmetamethod or not newcclosure then return end

        local ok = pcall(function()
            local oldIndex
            oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
                if IsScriptRunning and not (checkcaller and checkcaller()) and Mouse and self == Mouse and (key == "Hit" or key == "Target") then
                    if Controller.AimbotEnabled then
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
            Controller.Hooked = true
        end)
        if not ok then
            Controller.Hooked = false
        end
    end

    local function isToolMatchingType(tool, targetType)
        if not tool or not tool:IsA("Tool") then return false end
        local tt = (tool.ToolTip or ""):lower()
        local name = tool.Name:lower()
        local tType = (targetType or "Fruit"):lower()

        if tType:find("fruit", 1, true) then
            return tt:find("fruit", 1, true) ~= nil or name:find("fruit", 1, true) ~= nil or name:find("portal", 1, true) ~= nil
        elseif tType:find("melee", 1, true) then
            return tt:find("melee", 1, true) ~= nil or name:find("combat", 1, true) ~= nil or name:find("fist", 1, true) ~= nil or name:find("sanguine", 1, true) ~= nil or name:find("karate", 1, true) ~= nil
        elseif tType:find("sword", 1, true) then
            return tt:find("sword", 1, true) ~= nil or name:find("blade", 1, true) ~= nil or name:find("katana", 1, true) ~= nil or name:find("saber", 1, true) ~= nil
        elseif tType:find("gun", 1, true) then
            return tt:find("gun", 1, true) ~= nil or name:find("rifle", 1, true) ~= nil or name:find("cannon", 1, true) ~= nil or name:find("flintlock", 1, true) ~= nil
        end
        return name:find(tType, 1, true) ~= nil
    end

    local isComboRunning = false

    local function executeSkillCombo()
        if not IsScriptRunning or not Controller.SkillComboEnabled then return end
        if isComboRunning then return end
        isComboRunning = true

        task.spawn(function()
            local d = tonumber(Controller.SkillDelay) or 0.25
            task.wait(d)
            if not IsScriptRunning or not Controller.SkillComboEnabled then
                isComboRunning = false
                return
            end

            local myChar = lp and lp.Character
            local hum = myChar and myChar:FindFirstChildOfClass("Humanoid")
            if not hum then
                isComboRunning = false
                return
            end

            local targetToolName = Controller.SkillWeapon or "Fruit"
            local foundTool = nil

            for _, item in ipairs(myChar:GetChildren()) do
                if isToolMatchingType(item, targetToolName) then
                    foundTool = item
                    break
                end
            end

            if not foundTool and lp and lp:FindFirstChild("Backpack") then
                for _, item in ipairs(lp.Backpack:GetChildren()) do
                    if isToolMatchingType(item, targetToolName) then
                        foundTool = item
                        pcall(function() hum:EquipTool(foundTool) end)
                        task.wait(0.08)
                        break
                    end
                end
            end

            local key = Controller.SkillKey or "Z"
            local keyEnum = Enum.KeyCode[key]

            pcall(function()
                if keyEnum and VirtualInputManager then
                    VirtualInputManager:SendKeyEvent(true, keyEnum, false, game)
                    task.wait(0.05)
                    VirtualInputManager:SendKeyEvent(false, keyEnum, false, game)
                end
            end)

            task.wait(0.35)
            isComboRunning = false
        end)
    end

    local function setupCharacter(char)
        if not char then return end
        for _, c in ipairs(Controller.CharConns) do pcall(function() c:Disconnect() end) end
        table.clear(Controller.CharConns)

        if Controller.InfiniteEnabled then
            pcall(function() char:SetAttribute("FlashstepCooldown", 1) end)
            table.insert(Controller.CharConns, char:GetAttributeChangedSignal("FlashstepCooldown"):Connect(function()
                if IsScriptRunning and Controller.InfiniteEnabled and char:GetAttribute("FlashstepCooldown") ~= 1 then
                    pcall(function() char:SetAttribute("FlashstepCooldown", 1) end)
                end
            end))
        end

        local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 4)
        if hum then
            table.insert(Controller.CharConns, hum.AnimationPlayed:Connect(function(track)
                if IsScriptRunning and Controller.SkillComboEnabled and isFlashstepAnim(track) then
                    executeSkillCombo()
                end
            end))
        end
    end

    trackConn(UserInputService.InputBegan:Connect(function(input, gp)
        if gp or not IsScriptRunning then return end
        if input.KeyCode == Enum.KeyCode.R and Controller.SkillComboEnabled then
            executeSkillCombo()
        end
    end))

    function Controller.setInfinite(state)
        Controller.InfiniteEnabled = (state == true)
        local char = lp and lp.Character
        if char then setupCharacter(char) end

        if Controller.InfiniteEnabled and not Controller.InfiniteLoopRunning then
            Controller.InfiniteLoopRunning = true
            task.spawn(function()
                while IsScriptRunning and Controller.InfiniteEnabled do
                    task.wait(0.5)
                    local c = lp and lp.Character
                    if c and c:GetAttribute("FlashstepCooldown") ~= 1 then
                        pcall(function() c:SetAttribute("FlashstepCooldown", 1) end)
                    end
                end
                Controller.InfiniteLoopRunning = false
            end)
        end
    end

    function Controller.setAimbot(state)
        Controller.AimbotEnabled = (state == true)
        if Controller.AimbotEnabled then setupMetamethodHook() end
    end

    function Controller.setSkillCombo(state)
        Controller.SkillComboEnabled = (state == true)
    end

    function Controller.disableAll()
        Controller.MasterEnabled = false
        Controller.InfiniteEnabled = false
        Controller.AimbotEnabled = false
        Controller.SkillComboEnabled = false
        for _, c in ipairs(Controller.CharConns) do pcall(function() c:Disconnect() end) end
        table.clear(Controller.CharConns)
    end

    if lp then
        if lp.Character then
            setupCharacter(lp.Character)
        end
        trackConn(lp.CharacterAdded:Connect(setupCharacter))
    end

    return Controller
end)()

-- ============================================================
-- SMART MACRO ENGINE (10 BLOCKS + HOLD + DELAY + JUMP)
-- ============================================================
local MacroEngine = (function()
    local LocalPlayer = Players.LocalPlayer
    if not LocalPlayer then
        local s = tick()
        while not LocalPlayer and tick() - s < 3 do
            task.wait(0.05)
            LocalPlayer = Players.LocalPlayer
        end
    end

    local VIM = VirtualInputManager
    if not VIM then
        pcall(function() VIM = game:GetService("VirtualInputManager") end)
    end

    local MAX_BLOCKS = 10

    local function makeDefaultBlocks()
        local presets = {
            { Enabled = true,  Weapon = "Melee", Skill = "Z", Mode = "Tap",  Hold = 0.05, Delay = 0.20, Jumps = 0 },
            { Enabled = true,  Weapon = "Sword", Skill = "X", Mode = "Tap",  Hold = 0.05, Delay = 0.20, Jumps = 1 },
            { Enabled = true,  Weapon = "Melee", Skill = "C", Mode = "Hold", Hold = 0.35, Delay = 0.25, Jumps = 0 },
            { Enabled = false, Weapon = "Gun",   Skill = "Z", Mode = "Tap",  Hold = 0.05, Delay = 0.20, Jumps = 0 },
            { Enabled = false, Weapon = "Fruit", Skill = "V", Mode = "Hold", Hold = 0.40, Delay = 0.25, Jumps = 1 },
            { Enabled = false, Weapon = "Melee", Skill = "X", Mode = "Tap",  Hold = 0.05, Delay = 0.20, Jumps = 0 },
            { Enabled = false, Weapon = "Sword", Skill = "Z", Mode = "Tap",  Hold = 0.05, Delay = 0.20, Jumps = 0 },
            { Enabled = false, Weapon = "Fruit", Skill = "Z", Mode = "Tap",  Hold = 0.05, Delay = 0.20, Jumps = 0 },
            { Enabled = false, Weapon = "Gun",   Skill = "X", Mode = "Tap",  Hold = 0.05, Delay = 0.20, Jumps = 0 },
            { Enabled = false, Weapon = "Fruit", Skill = "C", Mode = "Tap",  Hold = 0.05, Delay = 0.20, Jumps = 0 },
        }
        local list = {}
        for i = 1, MAX_BLOCKS do
            local p = presets[i] or {}
            list[i] = {
                Enabled = (p.Enabled == true),
                Weapon  = p.Weapon or "Melee",
                Skill   = p.Skill or "Z",
                Mode    = p.Mode or "Tap",
                Hold    = tonumber(p.Hold) or 0.05,
                Delay   = tonumber(p.Delay) or 0.20,
                Jumps   = tonumber(p.Jumps) or 0,
            }
        end
        return list
    end

    local Engine = {
        Enabled = false,
        Running = false,
        RunToken = 0,
        ActiveSlot = 1,
        MaxBlocks = MAX_BLOCKS,
        Loop = false,
        TriggerKey = Enum.KeyCode.F,
        ShowMobileButton = false,
        Status = "Idle",
        Slots = {},
    }

    for s = 1, 5 do
        Engine.Slots[s] = {
            Name = "Combo " .. s,
            Blocks = makeDefaultBlocks(),
        }
    end

    Engine.Blocks = Engine.Slots[1].Blocks
    Engine.LoopMode = Engine.Loop

    local statusCallbacks = {}
    local macroThread = nil
    local activeKey = nil
    local macroGui = nil
    local macroBtn = nil

    local function getActiveSlot()
        local sIdx = math.clamp(tonumber(Engine.ActiveSlot) or 1, 1, 5)
        Engine.ActiveSlot = sIdx
        Engine.Slots[sIdx] = Engine.Slots[sIdx] or { Name = "Combo " .. sIdx, Blocks = makeDefaultBlocks() }
        for b = 1, MAX_BLOCKS do
            if not Engine.Slots[sIdx].Blocks[b] then
                Engine.Slots[sIdx].Blocks[b] = { Enabled = false, Weapon = "Melee", Skill = "Z", Mode = "Tap", Hold = 0.05, Delay = 0.20, Jumps = 0 }
            else
                local blk = Engine.Slots[sIdx].Blocks[b]
                blk.Hold = tonumber(blk.Hold) or 0.05
                blk.Delay = tonumber(blk.Delay) or 0.20
                blk.Jumps = tonumber(blk.Jumps) or 0
                blk.Mode = (blk.Mode == "Hold") and "Hold" or "Tap"
            end
        end
        Engine.Blocks = Engine.Slots[sIdx].Blocks
        return Engine.Slots[sIdx]
    end

    local function setStatus(t)
        Engine.Status = tostring(t or "Idle")
        for i = #statusCallbacks, 1, -1 do
            local cb = statusCallbacks[i]
            if type(cb) == "function" then
                local ok = pcall(cb, Engine.Status)
                if not ok then table.remove(statusCallbacks, i) end
            end
        end
    end

    local function isRunning(token)
        return IsScriptRunning and Engine.Running and Engine.RunToken == token
    end

    local function releaseActiveKey()
        if activeKey and VIM then
            local k = activeKey
            pcall(function() VIM:SendKeyEvent(false, k, false, game) end)
        end
        activeKey = nil
    end

    local function waitFor(duration, token)
        local secs = math.max(0, tonumber(duration) or 0)
        if secs <= 0 then return isRunning(token) end
        local deadline = os.clock() + secs
        while os.clock() < deadline do
            if not isRunning(token) then return false end
            task.wait(0.015)
        end
        return isRunning(token)
    end

    local CATEGORY_TIPS = {
        Melee = { "Melee" },
        Sword = { "Sword" },
        Fruit = { "Blox Fruit", "Fruit" },
        Gun   = { "Gun" },
    }

    local function toolMatches(tool, category)
        if not (tool and tool:IsA("Tool")) then return false end
        local tips = CATEGORY_TIPS[category]
        if not tips then return false end

        local tip = tostring(tool.ToolTip or "")
        local wType = tostring(tool:GetAttribute("WeaponType") or tool:GetAttribute("ItemType") or "")
        for _, t in ipairs(tips) do
            if tip == t or wType == t then return true end
        end

        local name = string.lower(tool.Name)
        if category == "Melee" then
            if name:find("godhuman") or name:find("superhuman") or name:find("karate") or name:find("claw") or name:find("talon") or name:find("step") or name:find("sanguine") or name:find("combat") or name:find("breath") or name:find("kung fu") then
                return true
            end
        elseif category == "Sword" then
            if name:find("blade") or name:find("katana") or name:find("saber") or name:find("scythe") or name:find("anchor") or name:find("trident") or name:find("dagger") or name:find("cutlass") or name:find("sword") or tool:FindFirstChild("Sword") then
                return true
            end
        elseif category == "Fruit" then
            if name:find("fruit") or name:find("-") or tool:FindFirstChild("Fruit") then
                return true
            end
        elseif category == "Gun" then
            if name:find("rifle") or name:find("cannon") or name:find("bow") or name:find("gun") or name:find("guitar") or name:find("kabucha") or name:find("slingshot") or name:find("bazooka") or tool:FindFirstChild("Gun") or tool:FindFirstChild("RemoteFunctionShoot") then
                return true
            end
        end

        return false
    end

    local function equipWeaponCategory(category, token)
        local curLp = LocalPlayer or Players.LocalPlayer
        if not curLp then return nil end
        if not category or category == "None" then
            local char = curLp.Character
            return char and char:FindFirstChildOfClass("Tool")
        end
        local char = curLp.Character
        local backpack = curLp:FindFirstChildOfClass("Backpack")
        if not char then return nil end

        local held = char:FindFirstChildOfClass("Tool")
        if held and toolMatches(held, category) then return held end

        local target = nil
        if backpack then
            for _, tool in ipairs(backpack:GetChildren()) do
                if toolMatches(tool, category) then
                    target = tool
                    break
                end
            end
        end

        if not target then return nil end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hum then return nil end

        pcall(function() hum:EquipTool(target) end)
        local deadline = os.clock() + 0.5
        while os.clock() < deadline do
            if not isRunning(token) then return nil end
            if target.Parent == char then return target end
            task.wait(0.015)
        end
        return target.Parent == char and target or nil
    end

    local function castBlockSkill(block, token)
        if not isRunning(token) then return false end
        local skillName = tostring(block.Skill or "Z")
        if skillName == "Jump" or skillName == "None" then
            return true
        end

        local keyCode = Enum.KeyCode[skillName]
        if not keyCode or not VIM then
            return isRunning(token)
        end

        local holdDuration = 0.045
        if block.Mode == "Hold" then
            holdDuration = math.clamp(tonumber(block.Hold) or 0.25, 0.045, 30)
        end

        local ok = pcall(function() VIM:SendKeyEvent(true, keyCode, false, game) end)
        if not ok then
            releaseActiveKey()
            return false
        end

        activeKey = keyCode
        local alive = waitFor(holdDuration, token)
        releaseActiveKey()
        return alive
    end

    local function runPostSkillJumps(count, token)
        local jumps = math.clamp(math.floor(tonumber(count) or 0), 0, 50)
        if jumps <= 0 then return true end
        local curLp = LocalPlayer or Players.LocalPlayer
        for _ = 1, jumps do
            if not isRunning(token) then return false end
            local char = curLp and curLp.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                pcall(function()
                    hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
                    hum:ChangeState(Enum.HumanoidStateType.Jumping)
                    hum.Jump = true
                end)
            end
            if not waitFor(0.14, token) then return false end
        end
        return true
    end

    function Engine.stopMacro()
        Engine.Running = false
        Engine.RunToken = (Engine.RunToken or 0) + 1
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

    local function runBlock(idx, block, token)
        if not isRunning(token) then return false end
        local wpn = tostring(block.Weapon or "Melee")
        local skl = tostring(block.Skill or "Z")
        local mode = tostring(block.Mode or "Tap")
        local holdVal = math.max(0, tonumber(block.Hold) or 0.05)
        local delayVal = math.max(0, tonumber(block.Delay) or 0.20)
        local jumpsVal = math.max(0, math.floor(tonumber(block.Jumps) or 0))

        setStatus(string.format("B%d: %s [%s] (%s %.2fs) +%.2fs", idx, wpn, skl, mode, holdVal, delayVal))

        if skl ~= "Jump" and skl ~= "None" then
            equipWeaponCategory(wpn, token)
            if not isRunning(token) then return false end
        end

        local castOk = castBlockSkill(block, token)
        releaseActiveKey()
        if not castOk or not isRunning(token) then return false end

        if jumpsVal > 0 then
            if not runPostSkillJumps(jumpsVal, token) then return false end
        end

        if delayVal > 0 then
            if not waitFor(delayVal, token) then return false end
        end

        return isRunning(token)
    end

    local function runMacroSequence(token)
        local slot = getActiveSlot()
        local okSeq = pcall(function()
            repeat
                local anyEnabled = false
                for idx = 1, MAX_BLOCKS do
                    if not isRunning(token) then break end
                    local block = slot.Blocks[idx]
                    if block and block.Enabled then
                        anyEnabled = true
                        local stepOk = runBlock(idx, block, token)
                        if not stepOk or not isRunning(token) then
                            break
                        end
                    end
                end

                if not anyEnabled then
                    setStatus("No blocks enabled")
                    break
                end

                if Engine.Loop and isRunning(token) then
                    if not waitFor(0.05, token) then break end
                end
            until not Engine.Loop or not isRunning(token)
        end)

        releaseActiveKey()
        if not okSeq and Engine.RunToken == token then
            setStatus("Macro error")
        end

        if Engine.RunToken == token then
            macroThread = nil
            Engine.stopMacro()
        end
    end

    function Engine.startMacro()
        if Engine.Running then
            Engine.stopMacro()
            return
        end

        Engine.RunToken = (Engine.RunToken or 0) + 1
        Engine.Running = true
        local token = Engine.RunToken
        setStatus("Running...")

        if macroBtn then
            macroBtn.Text = "MACRO\nON"
            macroBtn.TextColor3 = Color3.fromRGB(255, 75, 145)
        end

        macroThread = task.spawn(runMacroSequence, token)
    end

    function Engine.toggle(state)
        Engine.Enabled = (state == true)
        if not Engine.Enabled and Engine.Running then
            Engine.stopMacro()
        end
    end

    function Engine.executeCombo()
        if Engine.Running then
            Engine.stopMacro()
        else
            Engine.startMacro()
        end
    end

    function Engine.setSlot(blockIndex, weapon, skill, enabled, mode, hold, jumps, delay)
        local idx = math.floor(tonumber(blockIndex) or 0)
        if idx < 1 or idx > MAX_BLOCKS then return end
        local slot = getActiveSlot()
        local b = slot.Blocks[idx]
        if not b then return end

        if weapon ~= nil then b.Weapon = tostring(weapon) end
        if skill ~= nil then b.Skill = tostring(skill) end
        if enabled ~= nil then b.Enabled = (enabled == true) end
        if mode ~= nil then b.Mode = (tostring(mode) == "Hold") and "Hold" or "Tap" end
        if hold ~= nil then b.Hold = math.max(0, tonumber(hold) or 0) end
        if jumps ~= nil then b.Jumps = math.max(0, math.floor(tonumber(jumps) or 0)) end
        if delay ~= nil then b.Delay = math.max(0, tonumber(delay) or 0) end
    end

    function Engine.setStatusCallback(cb)
        if type(cb) == "function" then
            table.insert(statusCallbacks, cb)
        end
    end

    function Engine.ensureMobileButton(show)
        Engine.ShowMobileButton = (show == true)
        if show then
            if not macroGui then
                local container = parentGui
                pcall(function()
                    local gethuiFn = (type(gethui) == "function" and gethui) or (getgenv and getgenv().gethui)
                    container = (gethuiFn and gethuiFn()) or CoreGui or (LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")) or parentGui
                end)
                macroGui = Instance.new("ScreenGui")
                macroGui.Name = "DarlingMacroWidget"
                macroGui.ResetOnSpawn = false
                macroGui.DisplayOrder = 99999
                macroGui.IgnoreGuiInset = true
                pcall(function()
                    local synObj = (type(syn) == "table" and syn) or (getgenv and getgenv().syn)
                    if synObj and synObj.protect_gui then synObj.protect_gui(macroGui) end
                end)
                macroGui.Parent = container

                local frame = Instance.new("Frame", macroGui)
                frame.Size = UDim2.new(0, 60, 0, 60)
                frame.Position = UDim2.new(0.85, 0, 0.45, 0)
                frame.BackgroundColor3 = Color3.fromRGB(15, 12, 22)
                frame.BackgroundTransparency = 0.3
                frame.Active = true

                local corner = Instance.new("UICorner", frame)
                corner.CornerRadius = UDim.new(0, 16)

                local stroke = Instance.new("UIStroke", frame)
                stroke.Color = Color3.fromRGB(168, 85, 247)
                stroke.Thickness = 1.2
                stroke.Transparency = 0.4

                local btn = Instance.new("TextButton", frame)
                btn.Size = UDim2.new(1, -6, 1, -6)
                btn.Position = UDim2.new(0, 3, 0, 3)
                btn.BackgroundTransparency = 1
                btn.Text = Engine.Running and "MACRO\nON" or "MACRO\nOFF"
                btn.Font = Enum.Font.GothamBold
                btn.TextSize = 10
                btn.TextColor3 = Engine.Running and Color3.fromRGB(255, 75, 145) or Color3.fromRGB(220, 220, 220)
                macroBtn = btn

                local dragging = false
                local dragStart = nil
                local startPos = nil
                local hasMoved = false

                btn.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        dragging = true
                        hasMoved = false
                        dragStart = input.Position
                        startPos = frame.Position

                        input.Changed:Connect(function()
                            if input.UserInputState == Enum.UserInputState.End then
                                if dragging and not hasMoved then
                                    if Engine.Running then
                                        Engine.stopMacro()
                                    else
                                        Engine.executeCombo()
                                    end
                                end
                                dragging = false
                            end
                        end)
                    end
                end)

                trackConn(UserInputService.InputChanged:Connect(function(input)
                    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                        local delta = input.Position - dragStart
                        if delta.Magnitude > 6 then hasMoved = true end
                        frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
                    end
                end))
            end
            macroGui.Enabled = true
        else
            if macroGui then
                macroGui.Enabled = false
            end
        end
    end

    function Engine.destroyMobileButton()
        Engine.stopMacro()
        if macroGui then
            pcall(function() macroGui:Destroy() end)
            macroGui = nil
            macroBtn = nil
        end
    end

    trackConn(UserInputService.InputBegan:Connect(function(inp, gpe)
        if gpe or not IsScriptRunning or inp.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if UserInputService:GetFocusedTextBox() then return end
        if inp.KeyCode == Engine.TriggerKey and Engine.Enabled then
            if Engine.Running then
                Engine.stopMacro()
            else
                Engine.startMacro()
            end
        end
    end))

    return Engine
end)()

-- ============================================================
-- FAST ATTACK ENGINE & DRAGON GUN M1 ENGINE
-- ============================================================
local FastAttackEngine = {
    Enabled = false,
    Cooldown = 0.045,
    Range = 65,
    _loopThread = nil,
    _registerAttack = nil,
    _registerHit = nil,
    _shootGun = nil,
    _remotesResolved = false,
}

local function resolveNetRemotes()
    if FastAttackEngine._remotesResolved then
        return FastAttackEngine._registerAttack, FastAttackEngine._registerHit, FastAttackEngine._shootGun
    end

    pcall(function()
        local mods = ReplicatedStorage:FindFirstChild("Modules")
        local net = mods and mods:FindFirstChild("Net")
        if net then
            for _, obj in ipairs(net:GetDescendants()) do
                if obj:IsA("RemoteEvent") then
                    local lower = obj.Name:lower()
                    if lower:find("shootgun", 1, true) then
                        FastAttackEngine._shootGun = FastAttackEngine._shootGun or obj
                    elseif lower:find("registerattack", 1, true) or (lower:find("attack", 1, true) and not lower:find("hit", 1, true)) then
                        FastAttackEngine._registerAttack = FastAttackEngine._registerAttack or obj
                    elseif lower:find("registerhit", 1, true) or lower:find("hit", 1, true) then
                        FastAttackEngine._registerHit = FastAttackEngine._registerHit or obj
                    end
                end
            end
        end
    end)

    FastAttackEngine._remotesResolved = true
    return FastAttackEngine._registerAttack, FastAttackEngine._registerHit, FastAttackEngine._shootGun
end

local function collectAttackTargets(originPos, maxRange)
    local targets = {}
    local myChar = lp and lp.Character

    local enemiesFolder = Workspace:FindFirstChild("Enemies")
    if enemiesFolder then
        for _, mob in ipairs(enemiesFolder:GetChildren()) do
            if mob:IsA("Model") and mob ~= myChar then
                local hum = mob:FindFirstChildOfClass("Humanoid")
                local hrp = mob:FindFirstChild("HumanoidRootPart") or mob:FindFirstChild("UpperTorso") or mob:FindFirstChild("Head")
                if hum and hum.Health > 0 and hrp and hrp:IsA("BasePart") then
                    local dist = (hrp.Position - originPos).Magnitude
                    if dist <= maxRange then
                        table.insert(targets, { model = mob, part = hrp, dist = dist })
                    end
                end
            end
        end
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= lp and plr.Character then
            local mob = plr.Character
            local hum = mob:FindFirstChildOfClass("Humanoid")
            local hrp = mob:FindFirstChild("HumanoidRootPart") or mob:FindFirstChild("UpperTorso") or mob:FindFirstChild("Head")
            if hum and hum.Health > 0 and hrp and hrp:IsA("BasePart") then
                local dist = (hrp.Position - originPos).Magnitude
                if dist <= maxRange then
                    table.insert(targets, { model = mob, part = hrp, dist = dist })
                end
            end
        end
    end

    table.sort(targets, function(a, b) return a.dist < b.dist end)
    return targets
end

local function fireFastAttackBurst()
    local char = lp and lp.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not hum or hum.Health <= 0 or not root then return end

    local tool = char:FindFirstChildOfClass("Tool")
    if not tool then return end

    local toolTip = tostring(tool.ToolTip or "")
    local targets = collectAttackTargets(root.Position, FastAttackEngine.Range)
    if #targets == 0 then return end

    pcall(function()
        if tool:GetAttribute("Cooldown") then tool:SetAttribute("Cooldown", 0) end
        if tool:GetAttribute("AttackCooldown") then tool:SetAttribute("AttackCooldown", 0) end
    end)

    local regAttack, regHit, shootEvent = resolveNetRemotes()

    if toolTip == "Gun" then
        pcall(function()
            tool:SetAttribute("LocalOverheat", 0)
            tool:SetAttribute("LocalTotalShots", (tool:GetAttribute("LocalTotalShots") or 0) + 1)
            if shootEvent then
                shootEvent:FireServer(targets[1].part.Position, { targets[1].part })
            else
                tool:Activate()
            end
        end)
        return
    end

    local primaryPart = targets[1].part
    if regAttack then
        pcall(function() regAttack:FireServer(0) end)
    end
    if regHit then
        pcall(function()
            local hitList = {}
            for i = 1, math.min(#targets, 5) do
                table.insert(hitList, { targets[i].model, targets[i].part })
            end
            regHit:FireServer(primaryPart, hitList)
        end)
    end
    pcall(function() tool:Activate() end)
end

function FastAttackEngine.enable()
    FastAttackEngine.Enabled = true
    _G.MMHub_FastAttack = true
    _G.DarlingX_FastAttack = true

    if FastAttackEngine._loopThread then return end
    FastAttackEngine._loopThread = task.spawn(function()
        while IsScriptRunning and FastAttackEngine.Enabled do
            pcall(fireFastAttackBurst)
            task.wait(math.max(tonumber(FastAttackEngine.Cooldown) or 0.045, 0.02))
        end
        FastAttackEngine._loopThread = nil
    end)
end

function FastAttackEngine.disable()
    FastAttackEngine.Enabled = false
    _G.MMHub_FastAttack = false
    _G.DarlingX_FastAttack = false
    if FastAttackEngine._loopThread then
        pcall(task.cancel, FastAttackEngine._loopThread)
        FastAttackEngine._loopThread = nil
    end
end

local FastAttackModule = (function()
    local FastAttack = {
        Enabled = false,
        Distance = 85,
        ClickDelay = 0,
        Running = false,
    }

    local RegisterAttack = nil
    local RegisterHit = nil

    local function resolveRemotes()
        if RegisterAttack and RegisterHit then return true end
        pcall(function()
            local net = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
            if net then
                RegisterAttack = net:FindFirstChild("RE/RegisterAttack") or net:FindFirstChild("RegisterAttack")
                RegisterHit = net:FindFirstChild("RE/RegisterHit") or net:FindFirstChild("RegisterHit")
            end
        end)
        return (RegisterAttack ~= nil and RegisterHit ~= nil)
    end

    resolveRemotes()

    local function isAlive(char)
        if not char then return false end
        local hum = char:FindFirstChildOfClass("Humanoid")
        return hum and hum.Health > 0
    end

    local function collectEnemies()
        local char = lp and lp.Character
        local root = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
        if not root then return nil, {} end

        local myPos = root.Position
        local enemiesList = {}
        local basePart = nil
        local shortestDist = FastAttack.Distance

        local function processFolder(folder)
            if not folder then return end
            for _, enemy in ipairs(folder:GetChildren()) do
                if enemy ~= char and isAlive(enemy) then
                    local head = enemy:FindFirstChild("Head") or enemy:FindFirstChild("HumanoidRootPart")
                    if head then
                        local d = (head.Position - myPos).Magnitude
                        if d <= FastAttack.Distance then
                            table.insert(enemiesList, { enemy, head })
                            if d < shortestDist then
                                shortestDist = d
                                basePart = head
                            end
                        end
                    end
                end
            end
        end

        processFolder(Workspace:FindFirstChild("Enemies"))
        processFolder(Workspace:FindFirstChild("Characters"))

        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= lp and p.Character then
                local enemyChar = p.Character
                if isAlive(enemyChar) then
                    local head = enemyChar:FindFirstChild("Head") or enemyChar:FindFirstChild("HumanoidRootPart")
                    if head then
                        local d = (head.Position - myPos).Magnitude
                        if d <= FastAttack.Distance then
                            table.insert(enemiesList, { enemyChar, head })
                            if d < shortestDist then
                                shortestDist = d
                                basePart = head
                            end
                        end
                    end
                end
            end
        end

        return basePart, enemiesList
    end

    local function performAttack(basePart, enemiesList)
        if not basePart or #enemiesList == 0 then return end
        resolveRemotes()
        if RegisterAttack then
            pcall(function() RegisterAttack:FireServer(FastAttack.ClickDelay) end)
        end
        if RegisterHit then
            pcall(function() RegisterHit:FireServer(basePart, enemiesList) end)
        end
    end

    local attackThread = nil

    function FastAttack.enable()
        FastAttack.Enabled = true
        FastAttack.Running = true
        if attackThread then return end
        attackThread = task.spawn(function()
            while IsScriptRunning and FastAttack.Enabled do
                task.wait(0.05)
                pcall(function()
                    local char = lp and lp.Character
                    if not char then return end

                    local tool = char:FindFirstChildOfClass("Tool")
                    if not tool or tool.ToolTip == "Gun" then return end

                    local basePart, enemiesList = collectEnemies()
                    if basePart and #enemiesList > 0 then
                        performAttack(basePart, enemiesList)
                    end
                end)
            end
            FastAttack.Running = false
            attackThread = nil
        end)
    end

    function FastAttack.disable()
        FastAttack.Enabled = false
        FastAttack.Running = false
        if attackThread then
            pcall(task.cancel, attackThread)
            attackThread = nil
        end
    end

    return FastAttack
end)()

-- ============================================================
-- FLOATING WIDGETS & EXTRA FLOATING WIDGETS
-- ============================================================
local FloatingWidgetModule = (function()
    local LocalPlayer = Players.LocalPlayer

    local FloatingWidget = {
        Locked = false,
        AllWidgets = {},
    }
    FloatingWidget.__index = FloatingWidget

    local function getGuiContainer()
        local ok, h = pcall(function() return gethui and gethui() end)
        if ok and h and typeof(h) == "Instance" then return h end
        local ok2, c = pcall(function() return CoreGui end)
        if ok2 and c and typeof(c) == "Instance" then
            local pOk = pcall(function()
                local t = Instance.new("Folder")
                t.Parent = c
                t:Destroy()
            end)
            if pOk then return c end
        end
        local currentLp = LocalPlayer or Players.LocalPlayer
        return currentLp and (currentLp:FindFirstChildOfClass("PlayerGui") or currentLp:WaitForChild("PlayerGui", 3))
    end

    local SharedScreenGui = nil

    local function getSharedScreenGui()
        if SharedScreenGui and SharedScreenGui.Parent then
            return SharedScreenGui
        end

        local container = getGuiContainer()
        local existing = container and container:FindFirstChild("DarlingFloatingWidgets")
        if existing then
            SharedScreenGui = existing
            return SharedScreenGui
        end

        local gui = Instance.new("ScreenGui")
        gui.Name = "DarlingFloatingWidgets"
        gui.ResetOnSpawn = false
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.DisplayOrder = 2147482000
        if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
        pcall(function() gui.Parent = container end)
        SharedScreenGui = gui
        return SharedScreenGui
    end

    function FloatingWidget.DestroyAll()
        for id, w in pairs(FloatingWidget.AllWidgets) do
            pcall(function() w:Destroy() end)
            FloatingWidget.AllWidgets[id] = nil
        end
        if SharedScreenGui then
            pcall(function() SharedScreenGui:Destroy() end)
            SharedScreenGui = nil
        end
    end

    return FloatingWidget
end)()

local ExtraWidgetsModule = (function()
    local LocalPlayer = Players.LocalPlayer

    local function getGuiParent()
        local ok, h = pcall(function() return gethui and gethui() end)
        if ok and h and ((typeof and typeof(h) == "Instance") or type(h) == "userdata" or type(h) == "table") then return h end
        local ok2, c = pcall(function() return CoreGui end)
        if ok2 and c and ((typeof and typeof(c) == "Instance") or type(c) == "userdata" or type(c) == "table") then
            local pOk = pcall(function()
                local t = Instance.new("Folder")
                t.Parent = c
                t:Destroy()
            end)
            if pOk then return c end
        end
        local currentLp = LocalPlayer or Players.LocalPlayer
        if currentLp then
            local pg = nil
            pcall(function()
                pg = currentLp:FindFirstChildOfClass("PlayerGui") or currentLp:FindFirstChild("PlayerGui")
            end)
            if pg then return pg end
            pcall(function()
                pg = currentLp:WaitForChild("PlayerGui", 2)
            end)
            if pg then return pg end
        end
        return nil
    end

    local function ensureParent(gui)
        if not gui then return end
        local p = getGuiParent()
        if p and gui.Parent ~= p then
            pcall(function() gui.Parent = p end)
        end
    end

    local function makeDraggable(targetFrame, dragHandle, onClick)
        dragHandle = dragHandle or targetFrame
        local dragging = false
        local dragStart = nil
        local startPos = nil
        local startTime = 0
        local isDrag = false
        local lastClickTick = 0

        local function fireClick()
            local now = os.clock()
            if now - lastClickTick < 0.25 then return end
            lastClickTick = now
            if onClick then
                pcall(onClick)
            end
        end

        dragHandle.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                isDrag = false
                dragStart = input.Position
                startPos = targetFrame.Position
                startTime = os.clock()
            end
        end)

        dragHandle.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                if dragStart and startPos then
                    local delta = input.Position - dragStart
                    if delta.Magnitude > 28 then
                        isDrag = true
                        targetFrame.Position = UDim2.new(
                            startPos.X.Scale,
                            startPos.X.Offset + delta.X,
                            startPos.Y.Scale,
                            startPos.Y.Offset + delta.Y
                        )
                    end
                end
            end
        end)

        dragHandle.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                if dragging then
                    dragging = false
                    local duration = os.clock() - startTime
                    local totalDist = dragStart and (input.Position - dragStart).Magnitude or 0
                    if not isDrag or totalDist < 25 or duration < 0.28 then
                        fireClick()
                    end
                end
            end
        end)
    end

    local function createGlassWidget(name, size, pos)
        local gui = Instance.new("ScreenGui")
        gui.Name = name
        gui.ResetOnSpawn = false
        gui.DisplayOrder = 99999
        gui.IgnoreGuiInset = true
        gui.Enabled = false
        pcall(function()
            if syn and syn.protect_gui then syn.protect_gui(gui) end
            gui.Parent = getGuiParent()
        end)

        local container = Instance.new("Frame", gui)
        container.Name = name .. "_Container"
        container.Size = size
        container.Position = pos
        container.BackgroundColor3 = Color3.fromRGB(18, 14, 28)
        container.BackgroundTransparency = 0.45
        container.Active = true

        local corner = Instance.new("UICorner", container)
        corner.CornerRadius = UDim.new(0, 10)

        local stroke = Instance.new("UIStroke", container)
        stroke.Color = Color3.fromRGB(255, 255, 255)
        stroke.Thickness = 1.0
        stroke.Transparency = 0.6
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

        local btn = Instance.new("TextButton", container)
        btn.Name = name .. "_Btn"
        btn.Size = UDim2.new(1, -6, 1, -6)
        btn.Position = UDim2.new(0, 3, 0, 3)
        btn.BackgroundColor3 = Color3.fromRGB(48, 38, 72)
        btn.BackgroundTransparency = 0.5
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.AutoButtonColor = false

        local btnCorner = Instance.new("UICorner", btn)
        btnCorner.CornerRadius = UDim.new(0, 8)

        return gui, container, btn
    end

    local SuperJumpUI, jumpBtnRef = nil, nil
    local function doSuperJump()
        if not IsScriptRunning or not _G.DarlingX_SuperJump then return end
        pcall(function()
            local char = LocalPlayer and LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp then
                local force = _G.DarlingX_SuperJumpPower or 216
                hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, force, hrp.AssemblyLinearVelocity.Z)
            end
        end)
    end
    local function initSuperJumpUI()
        if SuperJumpUI and SuperJumpUI.Parent then return end
        local gui, container, btn = createGlassWidget("SuperJumpWidget", UDim2.new(0, 92, 0, 38), UDim2.new(0.85, 0, 0.58, 0))
        SuperJumpUI = gui
        jumpBtnRef = btn
        btn.Text = "JUMP"
        btn.TextSize = 12
        makeDraggable(container, btn, doSuperJump)
    end

    local CamlockUI, lockBtnRef = nil, nil
    local function updateLockVisual(state)
        if not lockBtnRef then return end
        local active = (state ~= nil) and state or (_G.DarlingX_Camlock == true)
        if active then
            lockBtnRef.BackgroundColor3 = Color3.fromRGB(0, 180, 80)
            lockBtnRef.BackgroundTransparency = 0.2
            lockBtnRef.Text = "LOCK: ON"
        else
            lockBtnRef.BackgroundColor3 = Color3.fromRGB(36, 30, 50)
            lockBtnRef.BackgroundTransparency = 0.5
            lockBtnRef.Text = "LOCK: OFF"
        end
    end
    local function initCamlockUI()
        if CamlockUI and CamlockUI.Parent then return end
        local gui, container, btn = createGlassWidget("CamlockWidget", UDim2.new(0, 96, 0, 38), UDim2.new(0.85, 0, 0.50, 0))
        CamlockUI = gui
        lockBtnRef = btn
        updateLockVisual(false)
        makeDraggable(container, btn, function()
            if not IsScriptRunning then return end
            _G.DarlingX_Camlock = not (_G.DarlingX_Camlock == true)
            updateLockVisual(_G.DarlingX_Camlock)
        end)
    end

    local DragonM1UI, m1BtnRef = nil, nil
    local function updateDragonM1Visual(state)
        if not m1BtnRef then return end
        local active = (state ~= nil) and state or (_G.G_DragonGunM1 == true)
        if active then
            m1BtnRef.BackgroundColor3 = Color3.fromRGB(0, 190, 90)
            m1BtnRef.BackgroundTransparency = 0.3
            m1BtnRef.Text = "M1: ON"
        else
            m1BtnRef.BackgroundColor3 = Color3.fromRGB(48, 38, 72)
            m1BtnRef.BackgroundTransparency = 0.5
            m1BtnRef.Text = "M1: OFF"
        end
    end
    local function initDragonM1UI()
        if DragonM1UI and DragonM1UI.Parent then return end
        local gui, container, btn = createGlassWidget("DragonM1Widget", UDim2.new(0, 96, 0, 38), UDim2.new(0.85, 0, 0.42, 0))
        DragonM1UI = gui
        m1BtnRef = btn
        updateDragonM1Visual()
        makeDraggable(container, btn, function()
            if not IsScriptRunning or not _G.DarlingX_DragonM1Enabled then return end
            _G.G_DragonGunM1 = not _G.G_DragonGunM1
            updateDragonM1Visual(_G.G_DragonGunM1)
        end)
    end

    local SanguineUI, sanguineBtnRef = nil, nil
    local sanguinePulseActive = false
    local function doSanguineBoost()
        if not IsScriptRunning or not _G.DarlingX_SanguineBoost then return end
        pcall(function()
            local char = LocalPlayer and LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            local cam = Workspace.CurrentCamera
            local dir = cam and cam.CFrame.LookVector or hrp.CFrame.LookVector
            local att = Instance.new("Attachment", hrp)
            local lv = Instance.new("LinearVelocity", hrp)
            lv.MaxForce = math.huge
            lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
            lv.VectorVelocity = dir * 400
            lv.Attachment0 = att
            task.delay(0.9, function()
                if lv and lv.Parent then lv:Destroy() end
                if att and att.Parent then att:Destroy() end
            end)
        end)
    end
    local function updateSanguineVisual(isBoosting)
        if not sanguineBtnRef then return end
        if isBoosting then
            sanguineBtnRef.BackgroundColor3 = Color3.fromRGB(0, 220, 100)
            sanguineBtnRef.BackgroundTransparency = 0.2
            sanguineBtnRef.Text = "BOOST!"
        else
            sanguineBtnRef.BackgroundColor3 = Color3.fromRGB(110, 45, 170)
            sanguineBtnRef.BackgroundTransparency = 0.4
            sanguineBtnRef.Text = "BOOST Z"
        end
    end
    local function triggerSanguineAction()
        if not IsScriptRunning or not _G.DarlingX_SanguineBoost or sanguinePulseActive then return end
        sanguinePulseActive = true
        doSanguineBoost()
        updateSanguineVisual(true)
        task.delay(0.35, function()
            updateSanguineVisual(false)
            sanguinePulseActive = false
        end)
    end
    local function initSanguineUI()
        if SanguineUI and SanguineUI.Parent then return end
        local gui, container, btn = createGlassWidget("SanguineWidget", UDim2.new(0, 92, 0, 38), UDim2.new(0.85, 0, 0.34, 0))
        SanguineUI = gui
        sanguineBtnRef = btn
        updateSanguineVisual(false)
        makeDraggable(container, btn, triggerSanguineAction)
    end

    initSuperJumpUI()
    initCamlockUI()
    initDragonM1UI()
    initSanguineUI()

    local Widgets = {
        SetSuperJumpWidgetVisible = function(state)
            if not SuperJumpUI or not SuperJumpUI.Parent then initSuperJumpUI() end
            if SuperJumpUI then ensureParent(SuperJumpUI); SuperJumpUI.Enabled = (state == true) end
        end,
        SetCamlockWidgetVisible = function(state)
            if not CamlockUI or not CamlockUI.Parent then initCamlockUI() end
            if CamlockUI then ensureParent(CamlockUI); CamlockUI.Enabled = (state == true); updateLockVisual(false) end
        end,
        SetDragonM1WidgetVisible = function(state)
            if not DragonM1UI or not DragonM1UI.Parent then initDragonM1UI() end
            if DragonM1UI then ensureParent(DragonM1UI); DragonM1UI.Enabled = (state == true); updateDragonM1Visual() end
        end,
        UpdateDragonM1Visual = updateDragonM1Visual,
        SetSanguineWidgetVisible = function(state)
            if not SanguineUI or not SanguineUI.Parent then initSanguineUI() end
            if SanguineUI then ensureParent(SanguineUI); SanguineUI.Enabled = (state == true); updateSanguineVisual(false) end
        end,
        DestroyAll = function()
            for _, g in ipairs({ SuperJumpUI, CamlockUI, DragonM1UI, SanguineUI }) do
                if g then pcall(function() g:Destroy() end) end
            end
            SuperJumpUI, jumpBtnRef = nil, nil
            CamlockUI, lockBtnRef = nil, nil
            DragonM1UI, m1BtnRef = nil, nil
            SanguineUI, sanguineBtnRef = nil, nil
        end,
    }

    _G.DarlingX_ExtraWidgets = Widgets
    return Widgets
end)()

local DragonGunModule = (function()
    local LocalPlayer = Players.LocalPlayer
    _G.G_DragonGunM1 = false
    _G.DarlingX_DragonM1Enabled = false
    _G.G_AttackMobs = true
    _G.G_AttackPlayers = true
    _G.G_AttackSeaEvents = true
    _G.G_MaxDistance = 400
    _G.G_ShotsPerFrame = 3

    local ModulesFolder = ReplicatedStorage:FindFirstChild("Modules")
    local DragonNet = ModulesFolder and ModulesFolder:FindFirstChild("Net")
    local ShootGunEvent = DragonNet and DragonNet:FindFirstChild("RE/ShootGunEvent")
    local RemotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
    local Validator2 = RemotesFolder and RemotesFolder:FindFirstChild("Validator2")

    local function resolveRemotesLazy()
        if not ShootGunEvent or not Validator2 then
            pcall(function()
                local mods = ReplicatedStorage:FindFirstChild("Modules")
                local net = mods and mods:FindFirstChild("Net")
                if net then ShootGunEvent = ShootGunEvent or net:FindFirstChild("RE/ShootGunEvent") end
                local rem = ReplicatedStorage:FindFirstChild("Remotes")
                if rem then Validator2 = Validator2 or rem:FindFirstChild("Validator2") end
            end)
        end
    end

    local function GetClosestTarget()
        local char = LocalPlayer and LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then return nil end
        local closest, dist = nil, tonumber(_G.G_MaxDistance) or 400
        local myPos = root.Position

        local enemies = Workspace:FindFirstChild("Enemies")
        if enemies then
            for _, enemy in ipairs(enemies:GetChildren()) do
                local hum = enemy:FindFirstChildOfClass("Humanoid")
                local r = enemy:FindFirstChild("HumanoidRootPart") or enemy:FindFirstChild("Head") or enemy.PrimaryPart
                if hum and hum.Health > 0 and r then
                    local d = (r.Position - myPos).Magnitude
                    if d < dist then dist = d; closest = r end
                end
            end
        end

        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Character then
                local hum = player.Character:FindFirstChildOfClass("Humanoid")
                local r = player.Character:FindFirstChild("HumanoidRootPart")
                if hum and hum.Health > 0 and r then
                    local d = (r.Position - myPos).Magnitude
                    if d < dist then dist = d; closest = r end
                end
            end
        end
        return closest
    end

    trackConn(RunService.RenderStepped:Connect(function()
        if not IsScriptRunning or not _G.G_DragonGunM1 then return end
        local char = LocalPlayer and LocalPlayer.Character
        local tool = char and char:FindFirstChildOfClass("Tool")
        if tool and tool.ToolTip == "Gun" then
            local target = GetClosestTarget()
            if target then
                resolveRemotesLazy()
                local shots = math.clamp(tonumber(_G.G_ShotsPerFrame) or 3, 1, 20)
                for _ = 1, shots do
                    pcall(function()
                        tool:SetAttribute("LocalOverheat", 0)
                        tool:SetAttribute("LocalTotalShots", (tool:GetAttribute("LocalTotalShots") or 0) + 1)
                    end)
                    if ShootGunEvent then
                        pcall(function() ShootGunEvent:FireServer(target.Position, { target }) end)
                    end
                end
            end
        end
    end))

    trackConn(UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed or not IsScriptRunning then return end
        if input.KeyCode == Enum.KeyCode.G and _G.DarlingX_DragonM1Enabled then
            _G.G_DragonGunM1 = not _G.G_DragonGunM1
            if ExtraWidgetsModule and ExtraWidgetsModule.UpdateDragonM1Visual then
                ExtraWidgetsModule.UpdateDragonM1Visual(_G.G_DragonGunM1)
            end
        end
    end))

    return {
        SetEnabled = function(state)
            _G.G_DragonGunM1 = (state == true)
            if ExtraWidgetsModule and ExtraWidgetsModule.UpdateDragonM1Visual then
                ExtraWidgetsModule.UpdateDragonM1Visual(_G.G_DragonGunM1)
            end
        end,
        SetKeybindEnabled = function(state)
            _G.DarlingX_DragonM1Enabled = (state == true)
        end,
        SetWidgetVisible = function(state)
            if ExtraWidgetsModule and ExtraWidgetsModule.SetDragonM1WidgetVisible then
                ExtraWidgetsModule.SetDragonM1WidgetVisible(state == true)
            end
        end,
        DisableAll = function()
            _G.G_DragonGunM1 = false
            _G.DarlingX_DragonM1Enabled = false
        end,
    }
end)()

-- ============================================================
-- AIMBOT CORE, FOV, TRACERS & ESP
-- ============================================================
local AimbotCore = (function()
    local LocalPlayer = Players.LocalPlayer
    local Camera = Workspace.CurrentCamera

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
        FOV = { Visible = false, Radius = 100, Mode = "Center", Color = Color3.fromRGB(255, 255, 255), Thickness = 1.5 },
        Tracers = { Visible = false, Color = Color3.fromRGB(255, 255, 255), Thickness = 1.5 },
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
    }

    local function isAlive(char)
        if not char then return false end
        local hum = char:FindFirstChildOfClass("Humanoid")
        return hum and hum.Health > 0
    end

    local function getEntityPart(char)
        if not char then return nil end
        local prefPart = Core.TargetHitbox or Core.TargetPart or "Head"
        return char:FindFirstChild(prefPart)
            or char:FindFirstChild("HumanoidRootPart")
            or char:FindFirstChild("UpperTorso")
            or char:FindFirstChild("Head")
    end

    function Core.getFOVCenter()
        Camera = Workspace.CurrentCamera or Camera
        if Core.FOV.Mode == "Mouse" and not UserInputService.TouchEnabled then
            local p = UserInputService:GetMouseLocation()
            if p.X > 0 and p.Y > 0 then return p end
        end
        local vp = (Camera and Camera.ViewportSize) or Vector2.new(1280, 720)
        return Vector2.new(vp.X / 2, vp.Y / 2)
    end

    function Core.getFOVRadius()
        return Core.FOV.Radius or 100
    end

    function Core.setFOVRadius(radius)
        Core.FOV.Radius = math.clamp(tonumber(radius) or 100, 10, 1200)
    end

    function Core.predictPosition(targetPart)
        if not targetPart then return nil end
        local char = targetPart.Parent
        if not isAlive(char) or not Core.PredictionEnabled then
            return targetPart.Position
        end
        local hrp = char:FindFirstChild("HumanoidRootPart") or targetPart
        local vel = hrp.AssemblyLinearVelocity
        if vel.Magnitude < 4 then return targetPart.Position end
        return targetPart.Position + (vel * (Core.PredictionAmount or 0.12))
    end

    local function resolvePlayerTarget(lpHRP)
        if not lpHRP then return nil, nil, nil end
        Camera = Workspace.CurrentCamera or Camera
        local myPos = lpHRP.Position
        local bestPart, bestScore, bestChar = nil, math.huge, nil

        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= LocalPlayer and pl.Character and isAlive(pl.Character) then
                if Core.TeamCheck and LocalPlayer.Team and pl.Team and LocalPlayer.Team == pl.Team then
                    continue
                end
                local part = getEntityPart(pl.Character)
                if part then
                    local worldDist = (part.Position - myPos).Magnitude
                    if worldDist <= Core.MaxRange then
                        local allowed = true
                        local score = worldDist
                        if Core.AimMode == "FOV" then
                            local sp, onScreen = Camera:WorldToViewportPoint(part.Position)
                            if not onScreen then
                                allowed = false
                            else
                                local sDist = (Vector2.new(sp.X, sp.Y) - Core.getFOVCenter()).Magnitude
                                allowed = (sDist <= Core.getFOVRadius())
                                score = sDist
                            end
                        elseif Core.AimMode == "180" then
                            local dir = (part.Position - myPos).Unit
                            allowed = (lpHRP.CFrame.LookVector:Dot(dir) >= 0)
                        end

                        if allowed then
                            if Core.TargetPriority == "Low HP" then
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

    local function resolveNPCTarget(lpHRP)
        if not lpHRP then return nil, nil, nil end
        Camera = Workspace.CurrentCamera or Camera
        local myPos = lpHRP.Position
        local closestPart, shortestDist, targetChar = nil, math.huge, nil
        local enemies = Workspace:FindFirstChild("Enemies")
        if enemies then
            for _, entity in ipairs(enemies:GetChildren()) do
                if entity:IsA("Model") and not Players:GetPlayerFromCharacter(entity) and isAlive(entity) then
                    local part = getEntityPart(entity)
                    if part then
                        local d = (part.Position - myPos).Magnitude
                        if d <= Core.MaxRange and d < shortestDist then
                            shortestDist = d
                            closestPart = part
                            targetChar = entity
                        end
                    end
                end
            end
        end
        if closestPart then
            return closestPart, Core.predictPosition(closestPart), targetChar
        end
        return nil, nil, nil
    end

    function Core.installHooks()
        if Core.IsHooked then return end
        Core.IsHooked = true
        local mouse = LocalPlayer and LocalPlayer:GetMouse()
        if mouse and hookmetamethod and newcclosure then
            pcall(function()
                local oldIndex
                oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
                    if IsScriptRunning and self == mouse and not (checkcaller and checkcaller()) then
                        if (Core.PlayerAimEnabled or Core.NPCAimEnabled) and Core.CurrentTargetPosition then
                            if key == "Hit" then
                                return CFrame.new(Core.CurrentTargetPosition)
                            elseif key == "Target" and Core.CurrentTargetPart then
                                return Core.CurrentTargetPart
                            end
                        end
                    end
                    return oldIndex(self, key)
                end))
            end)
        end
    end

    function Core.startLoop()
        if Core.RenderConnection then return end
        Core.installHooks()
        Core.RenderConnection = RunService.RenderStepped:Connect(function()
            if not IsScriptRunning then return end
            local char = LocalPlayer and LocalPlayer.Character
            local lpHRP = char and char:FindFirstChild("HumanoidRootPart")
            if not lpHRP or (not Core.PlayerAimEnabled and not Core.NPCAimEnabled) then
                Core.CurrentTargetPart = nil
                Core.CurrentTargetPosition = nil
                Core.CurrentTargetCharacter = nil
                return
            end

            local part, pos, tChar = nil, nil, nil
            if Core.PlayerAimEnabled then
                part, pos, tChar = resolvePlayerTarget(lpHRP)
            end
            if not part and Core.NPCAimEnabled then
                part, pos, tChar = resolveNPCTarget(lpHRP)
            end

            Core.CurrentTargetPart = part
            Core.CurrentTargetRawPosition = part and part.Position or nil
            Core.CurrentTargetPosition = pos
            Core.CurrentTargetCharacter = tChar
        end)
    end

    function Core.stopLoop()
        if Core.PlayerAimEnabled or Core.NPCAimEnabled then return end
        if Core.RenderConnection then
            Core.RenderConnection:Disconnect()
            Core.RenderConnection = nil
        end
        Core.CurrentTargetPart = nil
        Core.CurrentTargetPosition = nil
        Core.CurrentTargetCharacter = nil
    end

    return Core
end)()

local PlayerAimbotModule = {
    enable = function() AimbotCore.PlayerAimEnabled = true; AimbotCore.startLoop(); return true end,
    disable = function() AimbotCore.PlayerAimEnabled = false; AimbotCore.stopLoop() end,
    setHitbox = function(v) AimbotCore.TargetHitbox = v; AimbotCore.TargetPart = v end,
    setTeamCheck = function(s) AimbotCore.TeamCheck = (s == true) end,
    setPriority = function(v) AimbotCore.TargetPriority = v end,
    setAimMode = function(v) AimbotCore.AimMode = v end,
    setMaxRange = function(v) AimbotCore.MaxRange = tonumber(v) or 1000 end,
    setPrediction = function(en, amt)
        if en ~= nil then AimbotCore.PredictionEnabled = (en == true) end
        if type(amt) == "number" then AimbotCore.PredictionAmount = amt end
    end,
}

local NPCAimbotModule = {
    enable = function() AimbotCore.NPCAimEnabled = true; AimbotCore.startLoop(); return true end,
    disable = function() AimbotCore.NPCAimEnabled = false; AimbotCore.stopLoop() end,
    setMaxRange = function(v) AimbotCore.MaxRange = tonumber(v) or 1000 end,
}

local FOVModule = (function()
    local FOV = {}
    local isEnabled = false
    local renderConnection = nil
    local currentRadius = 100
    local currentMode = "Center"
    local overlayGui, ringFrame, ringStroke = nil, nil, nil

    local function cleanupGui()
        if renderConnection then pcall(function() renderConnection:Disconnect() end); renderConnection = nil end
        if overlayGui then pcall(function() overlayGui:Destroy() end); overlayGui = nil end
        ringFrame, ringStroke = nil, nil
    end

    local function buildFovGui()
        if overlayGui and overlayGui.Parent and ringFrame then return true end
        cleanupGui()
        local gui = Instance.new("ScreenGui")
        gui.Name = "MMHub_FOV"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 1000000
        pcall(function() gui.Parent = parentGui end)

        local frame = Instance.new("Frame", gui)
        frame.AnchorPoint = Vector2.new(0.5, 0.5)
        frame.BackgroundTransparency = 1
        frame.Size = UDim2.fromOffset(currentRadius * 2, currentRadius * 2)
        Instance.new("UICorner", frame).CornerRadius = UDim.new(1, 0)

        local stroke = Instance.new("UIStroke", frame)
        stroke.Thickness = 2
        stroke.Color = Color3.fromRGB(255, 255, 255)

        overlayGui, ringFrame, ringStroke = gui, frame, stroke
        return true
    end

    local function onRender()
        if not isEnabled or not IsScriptRunning then return end
        if not overlayGui or not overlayGui.Parent then buildFovGui() end
        if not ringFrame then return end
        if ringStroke then ringStroke.Color = Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1) end
        local cam = Workspace.CurrentCamera or camera
        local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
        local pos = Vector2.new(vp.X / 2, vp.Y / 2)
        if currentMode == "Mouse" and not UserInputService.TouchEnabled then
            local m = UserInputService:GetMouseLocation()
            if m.X > 0 and m.Y > 0 then pos = m end
        end
        ringFrame.Size = UDim2.fromOffset(currentRadius * 2, currentRadius * 2)
        ringFrame.Position = UDim2.fromOffset(pos.X, pos.Y)
    end

    function FOV.enable()
        isEnabled = true
        buildFovGui()
        if not renderConnection then renderConnection = RunService.RenderStepped:Connect(onRender) end
    end
    function FOV.disable() isEnabled = false; cleanupGui() end
    function FOV.setRadius(r) currentRadius = math.clamp(tonumber(r) or 100, 10, 1200); AimbotCore.setFOVRadius(currentRadius) end
    function FOV.setMode(m) currentMode = tostring(m or "Center"); AimbotCore.FOV.Mode = currentMode end
    return FOV
end)()

local TracersModule = (function()
    local Tracers = {}
    local isEnabled = false
    local renderConnection = nil
    local overlayGui, guiLine = nil, nil

    local function onRender()
        if not isEnabled or not IsScriptRunning then
            if guiLine then guiLine.Visible = false end
            return
        end
        if not overlayGui or not overlayGui.Parent then
            overlayGui = Instance.new("ScreenGui")
            overlayGui.Name = "MMHub_Tracers_Overlay"
            overlayGui.ResetOnSpawn = false
            overlayGui.IgnoreGuiInset = true
            overlayGui.DisplayOrder = 2147483647
            pcall(function() overlayGui.Parent = parentGui end)
            guiLine = Instance.new("Frame", overlayGui)
            guiLine.AnchorPoint = Vector2.new(0.5, 0.5)
            guiLine.BorderSizePixel = 0
            guiLine.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        end
        local targetPart = AimbotCore.CurrentTargetPart
        local cam = Workspace.CurrentCamera
        if not targetPart or not cam then guiLine.Visible = false; return end
        local sPos, onScreen = cam:WorldToViewportPoint(targetPart.Position)
        if not onScreen or sPos.Z <= 0 then guiLine.Visible = false; return end
        local fromPos = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y)
        local toPos = Vector2.new(sPos.X, sPos.Y)
        local delta = toPos - fromPos
        guiLine.Size = UDim2.fromOffset(delta.Magnitude, 2)
        guiLine.Position = UDim2.fromOffset((fromPos.X + toPos.X) / 2, (fromPos.Y + toPos.Y) / 2)
        guiLine.Rotation = math.deg(math.atan2(delta.Y, delta.X))
        guiLine.BackgroundColor3 = Color3.fromHSV((os.clock() * 0.5) % 1, 0.85, 1)
        guiLine.Visible = true
    end

    function Tracers.enable()
        isEnabled = true
        if not renderConnection then renderConnection = RunService.RenderStepped:Connect(onRender) end
    end
    function Tracers.disable()
        isEnabled = false
        if renderConnection then pcall(function() renderConnection:Disconnect() end); renderConnection = nil end
        if overlayGui then pcall(function() overlayGui:Destroy() end); overlayGui = nil; guiLine = nil end
    end
    return Tracers
end)()

local ESPModule = (function()
    local ESP = {
        Enabled = false,
        Style = "2D Boxes",
        Boxes = true,
        Names = true,
        Health = true,
        Distance = true,
        Level = true,
        Tool = true,
        Chams = false,
        Tracers = false,
        BoxColor = Color3.fromRGB(255, 255, 255),
        NameColor = Color3.fromRGB(255, 255, 255),
        TracerColor = Color3.fromRGB(255, 255, 255),
        ChamsColor = Color3.fromRGB(244, 63, 94),
        TextSize = 13,
        Cache = {},
        RenderConnection = nil,
    }
    local OverlayGui = nil

    local function getOverlayGui()
        if OverlayGui and OverlayGui.Parent then return OverlayGui end
        local gui = Instance.new("ScreenGui")
        gui.Name = "MMHub_PvPESPOverlay"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 2147480000
        pcall(function() gui.Parent = parentGui end)
        OverlayGui = gui
        return gui
    end

    local function cleanupEntry(entry)
        if not entry then return end
        if entry.Highlight then pcall(function() entry.Highlight:Destroy() end) end
        if entry.Container then pcall(function() entry.Container:Destroy() end) end
    end

    local function createEntry(player)
        local overlay = getOverlayGui()
        if not overlay then return nil end
        local container = Instance.new("Frame", overlay)
        container.BackgroundTransparency = 1
        container.Visible = false

        local box = Instance.new("Frame", container)
        box.BackgroundTransparency = 1
        box.Size = UDim2.fromScale(1, 1)
        local stroke = Instance.new("UIStroke", box)
        stroke.Color = ESP.BoxColor
        stroke.Thickness = 1.2

        local lbl = Instance.new("TextLabel", container)
        lbl.BackgroundTransparency = 1
        lbl.Size = UDim2.new(1, 40, 0, 14)
        lbl.Position = UDim2.new(0, -20, 0, -16)
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 11
        lbl.TextColor3 = ESP.NameColor
        lbl.TextStrokeTransparency = 0

        return { Player = player, Container = container, Box = box, Stroke = stroke, Label = lbl }
    end

    local function onRender()
        if not ESP.Enabled or not IsScriptRunning then return end
        local cam = Workspace.CurrentCamera
        if not cam then return end
        local myHRP = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")

        for p, entry in pairs(ESP.Cache) do
            if not p or not p.Parent then
                cleanupEntry(entry)
                ESP.Cache[p] = nil
            end
        end

        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= lp then
                local entry = ESP.Cache[p]
                if not entry then
                    entry = createEntry(p)
                    if entry then ESP.Cache[p] = entry end
                end
                local char = p.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if entry and char and hrp and hum and hum.Health > 0 then
                    if ESP.Chams then
                        if not entry.Highlight or entry.Highlight.Parent ~= char then
                            if entry.Highlight then pcall(function() entry.Highlight:Destroy() end) end
                            local hl = Instance.new("Highlight")
                            hl.FillColor = ESP.ChamsColor
                            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                            hl.Adornee = char
                            hl.Parent = char
                            entry.Highlight = hl
                        end
                    elseif entry.Highlight then
                        pcall(function() entry.Highlight:Destroy() end)
                        entry.Highlight = nil
                    end

                    local pos, onScreen = cam:WorldToViewportPoint(hrp.Position)
                    if onScreen and pos.Z > 0 then
                        local top = cam:WorldToViewportPoint(hrp.Position + Vector3.new(0, 2.8, 0))
                        local bot = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.2, 0))
                        local h = math.clamp(math.abs(top.Y - bot.Y), 14, 1500)
                        local w = math.clamp(h * 0.65, 10, 1200)
                        entry.Container.Position = UDim2.fromOffset(pos.X - w / 2, pos.Y - h / 2)
                        entry.Container.Size = UDim2.fromOffset(w, h)
                        entry.Container.Visible = true
                        entry.Box.Visible = ESP.Boxes
                        local dist = myHRP and math.floor((hrp.Position - myHRP.Position).Magnitude) or 0
                        entry.Label.Visible = ESP.Names or ESP.Distance or ESP.Health
                        entry.Label.Text = string.format("%s [%d%%] %dm", p.DisplayName, math.floor((hum.Health / math.max(hum.MaxHealth, 1)) * 100), dist)
                    else
                        entry.Container.Visible = false
                    end
                elseif entry then
                    entry.Container.Visible = false
                end
            end
        end
    end

    function ESP.enable()
        if ESP.Enabled then return end
        ESP.Enabled = true
        if not ESP.RenderConnection then ESP.RenderConnection = RunService.RenderStepped:Connect(onRender) end
    end
    function ESP.disable()
        ESP.Enabled = false
        if ESP.RenderConnection then pcall(function() ESP.RenderConnection:Disconnect() end); ESP.RenderConnection = nil end
        for _, entry in pairs(ESP.Cache) do cleanupEntry(entry) end
        table.clear(ESP.Cache)
        if OverlayGui then pcall(function() OverlayGui:Destroy() end); OverlayGui = nil end
    end
    function ESP.toggle(state)
        if state == nil then state = not ESP.Enabled end
        if state then ESP.enable() else ESP.disable() end
    end
    return ESP
end)()

-- ============================================================
-- FILE / SAVE HELPERS & GLOBALS
-- ============================================================
local exGetCustomAsset = getcustomasset or getsynasset or (syn and syn.get_custom_asset)
local exIsFile = isfile or is_file or (syn and syn.isfile)
local exReadFile = readfile or read_file or (syn and syn.readfile)
local exWriteFile = writefile or write_file or (syn and syn.writefile)

local function ResolveCustomAsset(relativePath, fallbackAssetId)
    if not exGetCustomAsset or not exIsFile then return fallbackAssetId end
    local candidatePaths = {
        relativePath,
        "MMHub/" .. relativePath,
        "DarlingX/" .. relativePath,
        "MMHub/assets/" .. relativePath:gsub("^assets/", ""),
        "assets/" .. relativePath:gsub("^assets/", ""),
        relativePath:gsub(".+/", "")
    }
    for _, path in ipairs(candidatePaths) do
        local okCheck, exists = pcall(exIsFile, path)
        if okCheck and exists then
            local okAsset, asset = pcall(exGetCustomAsset, path)
            if okAsset and type(asset) == "string" and #asset > 0 then return asset end
        end
    end
    return fallbackAssetId
end

local function GetLogoAsset()
    return DEFAULT_LOGO_ID
end

_G.MMHub = {
    Core = AimbotCore,
    PlayerAimbot = PlayerAimbotModule,
    NPCAimbot = NPCAimbotModule,
    FOV = FOVModule,
    Tracers = TracersModule,
    ESP = ESPModule,
    FastAttack = FastAttackEngine,
    DragonGunM1 = DragonGunModule,
    ExtraWidgets = ExtraWidgetsModule,
    FloatingWidget = FloatingWidgetModule,
    ClientTweaks = ClientTweaks,
    SoruController = SoruController,
    MovementEngine = MovementEngine,
    MacroEngine = MacroEngine,
}

-- ============================================================
-- WALLPAPERS & LIVE MOTION ENGINE
-- ============================================================
local WALLPAPERS = {
    { name = "Clean Dark Glass (Default)", file = nil, id = "" },
    { name = "Ashen One", file = nil, id = DEFAULT_WALLPAPER_ID },
    { name = "2000s Hacker Room", file = "hacker_room.jpg", id = DEFAULT_WALLPAPER_ID },
    { name = "Lycoris Monochrome", file = "lycoris_monochrome.jpg", id = "rbxassetid://129497751007547" },
    { name = "Cyan Neko", file = "cyan_neko.jpg", id = "rbxassetid://122087867919987" },
    { name = "Frieren Beyond Journey", file = "frieren.jpg", id = "rbxassetid://129497751007547" },
    { name = "Cyberpunk Megalopolis", file = "cyberpunk_megalopolis.jpg", id = "rbxassetid://122087867919987" },
    { name = "Green Night Driving", file = "green_night_driving.jpg", id = "rbxassetid://127123211876541" },
    { name = "Neon Purple Midnight", file = "purple_midnight.jpg", id = "rbxassetid://129497751007547" },
    { name = "Persona 5 Rainy Tokyo", file = "persona_5_rainy.jpg", id = "rbxassetid://122087867919987" },
    { name = "Rainy Tokyo", file = "rainy_tokyo.jpg", id = "rbxassetid://127123211876541" },
    { name = "Shorekeeper Blue Sea", file = "shorekeeper.jpg", id = "rbxassetid://129497751007547" },
    { name = "Skirk Neko Genshin", file = "skirk_neko.jpg", id = "rbxassetid://122087867919987" },
    { name = "Snowy Forest", file = "snowy_forest.jpg", id = "rbxassetid://129497751007547" },
    { name = "Dark River Forest", file = "dark_river_forest.jpg", id = "rbxassetid://122087867919987" },
    { name = "Yuta Cursed Blade", file = "yuta_blade.jpg", id = "rbxassetid://122087867919987" },
}
local currentBgIdx = 1
local ResolvedWallpaperCache = {}
local LiveWallpaperMode = "Drift"
local LiveWallpaperSpeed = 1.0

local function ResolveWallpaperAsset(wp)
    if not wp then return DEFAULT_WALLPAPER_ID end
    if wp.id == "" then return "" end
    if ResolvedWallpaperCache[wp.name] then return ResolvedWallpaperCache[wp.name] end
    if wp.file then
        local localAsset = ResolveCustomAsset("assets/backgrounds/" .. wp.file, nil)
        if localAsset then
            ResolvedWallpaperCache[wp.name] = localAsset
            return localAsset
        end
    end
    local fallback = wp.id or DEFAULT_WALLPAPER_ID
    ResolvedWallpaperCache[wp.name] = fallback
    return fallback
end

local uiReadyToOpen = false
local Main = nil
local maximizeUI = nil
local Notify = nil
local introCompleted = false
local uiOpened = false
local suspendSave = false

local function triggerUIOpen()
    if introCompleted and uiReadyToOpen and not uiOpened then
        uiOpened = true
        if maximizeUI then
            maximizeUI()
        elseif Main then
            Main.Visible = true
        end
        if Notify then
            Notify(APP_TITLE, "Version " .. APP_VERSION .. " loaded and ready.")
        end
    end
end

-- ============================================================
-- CINEMATIC INTRO
-- ============================================================
local function playCinematicIntro(onFinish)
    local introGui = Instance.new("ScreenGui")
    introGui.Name = "MMHub_IntroGui"
    introGui.DisplayOrder = 999999
    introGui.IgnoreGuiInset = true
    introGui.ResetOnSpawn = false
    pcall(function() introGui.Parent = parentGui end)

    local bg = Instance.new("Frame", introGui)
    bg.Size = UDim2.fromScale(1, 1)
    bg.BackgroundColor3 = Color3.fromRGB(6, 6, 12)
    bg.BackgroundTransparency = 0.15
    bg.BorderSizePixel = 0

    local center = Instance.new("Frame", bg)
    center.AnchorPoint = Vector2.new(0.5, 0.5)
    center.Position = UDim2.fromScale(0.5, 0.5)
    center.Size = UDim2.fromOffset(340, 120)
    center.BackgroundTransparency = 1

    local scale = Instance.new("UIScale", center)
    scale.Scale = 0.7

    local logoImg = Instance.new("ImageLabel", center)
    logoImg.Size = UDim2.fromOffset(40, 40)
    logoImg.Position = UDim2.new(0.5, -20, 0, 0)
    logoImg.BackgroundTransparency = 1
    logoImg.Image = GetLogoAsset()
    logoImg.ScaleType = Enum.ScaleType.Crop
    Instance.new("UICorner", logoImg).CornerRadius = UDim.new(0, 10)

    local title = Instance.new("TextLabel", center)
    title.Size = UDim2.new(1, 0, 0, 32)
    title.Position = UDim2.new(0, 0, 0, 46)
    title.BackgroundTransparency = 1
    title.Text = APP_TITLE
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 25
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextTransparency = 1

    local sub = Instance.new("TextLabel", center)
    sub.Size = UDim2.new(1, 0, 0, 18)
    sub.Position = UDim2.new(0, 0, 0, 78)
    sub.BackgroundTransparency = 1
    sub.Text = "MODERN GLASS • " .. APP_VERSION
    sub.Font = Enum.Font.GothamBold
    sub.TextSize = 10
    sub.TextColor3 = CurrentAccent
    sub.TextTransparency = 1

    task.spawn(function()
        TweenService:Create(scale, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.0 }):Play()
        TweenService:Create(title, TweenInfo.new(0.4), { TextTransparency = 0 }):Play()
        TweenService:Create(sub, TweenInfo.new(0.4), { TextTransparency = 0 }):Play()

        local elapsed = 0
        while elapsed < 6.0 do
            if elapsed >= 1.2 and uiReadyToOpen then break end
            task.wait(0.05)
            elapsed = elapsed + 0.05
        end

        TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.In), { Scale = 1.2 }):Play()
        TweenService:Create(title, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
        TweenService:Create(sub, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
        TweenService:Create(logoImg, TweenInfo.new(0.3), { ImageTransparency = 1 }):Play()
        TweenService:Create(bg, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()

        task.wait(0.35)
        pcall(function() introGui:Destroy() end)
        if onFinish then onFinish() end
    end)
end

task.spawn(function()
    playCinematicIntro(function()
        introCompleted = true
        triggerUIOpen()
    end)
end)

task.delay(7.0, function()
    if not introCompleted then
        introCompleted = true
        triggerUIOpen()
    end
end)

-- ============================================================
-- MODERN GLASS UI FRAMEWORK & SCROLLABLE PICKER POPUP
-- ============================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MMHub_UI"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 10000
ScreenGui.IgnoreGuiInset = true
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() ScreenGui.Parent = parentGui end)

-- Scrollable Picker Modal Popup (for Weapons, Skills, Modes, Options)
local PickerBackdrop = Instance.new("TextButton", ScreenGui)
PickerBackdrop.Name = "PickerBackdrop"
PickerBackdrop.Size = UDim2.fromScale(1, 1)
PickerBackdrop.BackgroundColor3 = Color3.fromRGB(4, 4, 10)
PickerBackdrop.BackgroundTransparency = 0.55
PickerBackdrop.BorderSizePixel = 0
PickerBackdrop.Text = ""
PickerBackdrop.AutoButtonColor = false
PickerBackdrop.Visible = false
PickerBackdrop.ZIndex = 900

local PickerModal = Instance.new("Frame", PickerBackdrop)
PickerModal.Name = "PickerModal"
PickerModal.AnchorPoint = Vector2.new(0.5, 0.5)
PickerModal.Position = UDim2.fromScale(0.5, 0.5)
PickerModal.Size = UDim2.fromOffset(230, 235)
PickerModal.BackgroundColor3 = Color3.fromRGB(15, 15, 26)
PickerModal.BackgroundTransparency = 0.08
PickerModal.BorderSizePixel = 0
PickerModal.Active = true
PickerModal.ZIndex = 910
Instance.new("UICorner", PickerModal).CornerRadius = UDim.new(0, 14)

local pickerStroke = Instance.new("UIStroke", PickerModal)
pickerStroke.Thickness = 1.3
pickerStroke.Transparency = 0.25
RegisterThemeStroke(pickerStroke)

local PickerTitle = Instance.new("TextLabel", PickerModal)
PickerTitle.Size = UDim2.new(1, -42, 0, 26)
PickerTitle.Position = UDim2.fromOffset(10, 4)
PickerTitle.BackgroundTransparency = 1
PickerTitle.Text = "Select Option"
PickerTitle.Font = Enum.Font.GothamBlack
PickerTitle.TextSize = 10.5
PickerTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
PickerTitle.TextXAlignment = Enum.TextXAlignment.Left
PickerTitle.TextTruncate = Enum.TextTruncate.AtEnd
PickerTitle.ZIndex = 915

local PickerClose = Instance.new("TextButton", PickerModal)
PickerClose.Size = UDim2.fromOffset(24, 24)
PickerClose.Position = UDim2.new(1, -30, 0, 5)
PickerClose.BackgroundColor3 = Color3.fromRGB(36, 20, 32)
PickerClose.Text = "X"
PickerClose.Font = Enum.Font.GothamBold
PickerClose.TextSize = 11
PickerClose.TextColor3 = Color3.fromRGB(255, 95, 95)
PickerClose.AutoButtonColor = false
PickerClose.ZIndex = 915
Instance.new("UICorner", PickerClose).CornerRadius = UDim.new(0, 7)

local PickerCustomBox = Instance.new("TextBox", PickerModal)
PickerCustomBox.Size = UDim2.new(1, -18, 0, 24)
PickerCustomBox.Position = UDim2.fromOffset(9, 32)
PickerCustomBox.BackgroundColor3 = Color3.fromRGB(24, 24, 40)
PickerCustomBox.Text = ""
PickerCustomBox.PlaceholderText = "Type custom & press Enter..."
PickerCustomBox.Font = Enum.Font.GothamBold
PickerCustomBox.TextSize = 9.5
PickerCustomBox.TextColor3 = Color3.fromRGB(255, 255, 255)
PickerCustomBox.PlaceholderColor3 = Color3.fromRGB(145, 145, 175)
PickerCustomBox.ClearTextOnFocus = false
PickerCustomBox.ZIndex = 915
Instance.new("UICorner", PickerCustomBox).CornerRadius = UDim.new(0, 7)

local PickerScroll = Instance.new("ScrollingFrame", PickerModal)
PickerScroll.Size = UDim2.new(1, -18, 1, -66)
PickerScroll.Position = UDim2.fromOffset(9, 60)
PickerScroll.BackgroundColor3 = Color3.fromRGB(11, 11, 20)
PickerScroll.BackgroundTransparency = 0.35
PickerScroll.BorderSizePixel = 0
PickerScroll.ScrollBarThickness = 4
PickerScroll.ScrollBarImageColor3 = CurrentAccent
PickerScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
PickerScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
PickerScroll.ZIndex = 915
Instance.new("UICorner", PickerScroll).CornerRadius = UDim.new(0, 8)

local PickerList = Instance.new("UIListLayout", PickerScroll)
PickerList.SortOrder = Enum.SortOrder.LayoutOrder
PickerList.Padding = UDim.new(0, 4)

local pickerPad = Instance.new("UIPadding", PickerScroll)
pickerPad.PaddingTop = UDim.new(0, 4)
pickerPad.PaddingBottom = UDim.new(0, 4)
pickerPad.PaddingLeft = UDim.new(0, 4)
pickerPad.PaddingRight = UDim.new(0, 4)

local activePickerCallback = nil
local activePickerCurrent = nil

local function closePickerPopup()
    PickerBackdrop.Visible = false
    activePickerCallback = nil
    activePickerCurrent = nil
end

ConnectButton(PickerClose, closePickerPopup)
ConnectButton(PickerBackdrop, function()
    closePickerPopup()
end)

trackConn(PickerCustomBox.FocusLost:Connect(function(enterPressed)
    if not PickerBackdrop.Visible then return end
    local typed = tostring(PickerCustomBox.Text or ""):match("^%s*(.-)%s*$")
    if enterPressed and typed ~= "" and activePickerCallback then
        local cb = activePickerCallback
        closePickerPopup()
        cb(typed)
        if TriggerAutoSave then TriggerAutoSave() end
    end
end))

local function openScrollablePicker(titleText, optionsList, currentValue, onSelect)
    for _, child in ipairs(PickerScroll:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end

    PickerTitle.Text = titleText or "Pick Option"
    PickerCustomBox.Text = ""
    activePickerCallback = onSelect
    activePickerCurrent = currentValue

    for i, opt in ipairs(optionsList or {}) do
        local optStr = tostring(opt)
        local isSelected = (optStr == tostring(currentValue))

        local itemBtn = Instance.new("TextButton", PickerScroll)
        itemBtn.LayoutOrder = i
        itemBtn.Size = UDim2.new(1, -4, 0, 26)
        itemBtn.BackgroundColor3 = isSelected and CurrentAccent or Color3.fromRGB(26, 26, 44)
        itemBtn.BackgroundTransparency = isSelected and 0.15 or 0.35
        itemBtn.Text = (isSelected and "✓  " or "") .. optStr
        itemBtn.Font = Enum.Font.GothamBold
        itemBtn.TextSize = 9.5
        itemBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        itemBtn.AutoButtonColor = false
        itemBtn.ZIndex = 920
        Instance.new("UICorner", itemBtn).CornerRadius = UDim.new(0, 7)

        ConnectButton(itemBtn, function()
            local cb = activePickerCallback
            closePickerPopup()
            if cb then cb(optStr) end
            if TriggerAutoSave then TriggerAutoSave() end
        end)
    end

    PickerScroll.CanvasPosition = Vector2.zero
    PickerBackdrop.Visible = true
end

local ToastContainer = Instance.new("Frame", ScreenGui)
ToastContainer.Name = "ToastContainer"
ToastContainer.Size = UDim2.new(0, 224, 1, -36)
ToastContainer.Position = UDim2.new(1, -240, 0, 18)
ToastContainer.BackgroundTransparency = 1
ToastContainer.ZIndex = 500

local ToastList = Instance.new("UIListLayout", ToastContainer)
ToastList.SortOrder = Enum.SortOrder.LayoutOrder
ToastList.VerticalAlignment = Enum.VerticalAlignment.Bottom
ToastList.Padding = UDim.new(0, 8)

local activeToast = nil
local activeToastTimer = nil

Notify = function(titleText, msgText, duration, force)
    if suspendSave and not force then return end
    duration = duration or 2.5

    if activeToastTimer then
        pcall(task.cancel, activeToastTimer)
        activeToastTimer = nil
    end
    if activeToast and activeToast.Parent then
        pcall(function() activeToast:Destroy() end)
        activeToast = nil
    end

    local toast = Instance.new("Frame", ToastContainer)
    toast.Size = UDim2.new(1, 0, 0, 48)
    toast.BackgroundColor3 = Color3.fromRGB(14, 14, 24)
    toast.BackgroundTransparency = 0.2
    Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 12)

    local stroke = Instance.new("UIStroke", toast)
    stroke.Color = CurrentAccent
    stroke.Thickness = 1.1
    stroke.Transparency = 0.35
    RegisterThemeStroke(stroke)

    local tLbl = Instance.new("TextLabel", toast)
    tLbl.Size = UDim2.new(1, -24, 0, 16)
    tLbl.Position = UDim2.new(0, 12, 0, 7)
    tLbl.BackgroundTransparency = 1
    tLbl.Text = titleText
    tLbl.Font = Enum.Font.GothamBold
    tLbl.TextSize = 11
    tLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    tLbl.TextXAlignment = Enum.TextXAlignment.Left

    local mLbl = Instance.new("TextLabel", toast)
    mLbl.Size = UDim2.new(1, -24, 0, 14)
    mLbl.Position = UDim2.new(0, 12, 0, 24)
    mLbl.BackgroundTransparency = 1
    mLbl.Text = msgText
    mLbl.Font = Enum.Font.Gotham
    mLbl.TextSize = 9.5
    mLbl.TextColor3 = Color3.fromRGB(185, 185, 210)
    mLbl.TextXAlignment = Enum.TextXAlignment.Left

    activeToast = toast
    activeToastTimer = task.delay(duration, function()
        if toast and toast.Parent then
            TweenService:Create(toast, TweenInfo.new(0.22, Enum.EasingStyle.Quart), { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0) }):Play()
            task.wait(0.22)
            if toast and toast.Parent then toast:Destroy() end
            if activeToast == toast then activeToast = nil end
        end
    end)
end

-- FPS & Ping Overlay
local FPSPingOverlay = Instance.new("Frame", ScreenGui)
FPSPingOverlay.Name = "MMHub_FPSPingOverlay"
FPSPingOverlay.Size = UDim2.fromOffset(156, 26)
FPSPingOverlay.Position = UDim2.fromOffset(16, 56)
FPSPingOverlay.BackgroundColor3 = Color3.fromRGB(14, 14, 24)
FPSPingOverlay.BackgroundTransparency = 0.3
FPSPingOverlay.BorderSizePixel = 0
FPSPingOverlay.Visible = false
FPSPingOverlay.ZIndex = 50
Instance.new("UICorner", FPSPingOverlay).CornerRadius = UDim.new(0, 9)

local fpsStroke = Instance.new("UIStroke", FPSPingOverlay)
fpsStroke.Color = CurrentAccent
fpsStroke.Thickness = 1
fpsStroke.Transparency = 0.35
RegisterThemeStroke(fpsStroke)

local fpsLabel = Instance.new("TextLabel", FPSPingOverlay)
fpsLabel.Size = UDim2.new(1, -8, 1, 0)
fpsLabel.Position = UDim2.fromOffset(4, 0)
fpsLabel.BackgroundTransparency = 1
fpsLabel.Font = Enum.Font.GothamBold
fpsLabel.TextSize = 10
fpsLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
fpsLabel.Text = "FPS: -- | PING: --ms"

local fpsPingConn = nil
local function SetFPSPingVisible(state)
    _G.MMHub_ShowFPS = (state == true)
    FPSPingOverlay.Visible = _G.MMHub_ShowFPS

    if _G.MMHub_ShowFPS and not fpsPingConn then
        local lastUpdate = 0
        fpsPingConn = RunService.RenderStepped:Connect(function(dt)
            local now = os.clock()
            if now - lastUpdate < 0.5 then return end
            lastUpdate = now
            local fps = (dt > 0) and math.floor(1 / dt) or 60
            local ping = 0
            pcall(function()
                local s = Stats:FindFirstChild("Network") and Stats.Network:FindFirstChild("ServerStatsItem")
                local item = s and s:FindFirstChild("Data Ping")
                if item then ping = math.floor(item:GetValue()) end
            end)
            if ping == 0 and lp then
                pcall(function() ping = math.floor(lp:GetNetworkPing() * 1000) end)
            end
            fpsLabel.Text = string.format("FPS: %d | PING: %dms", fps, ping)
        end)
    elseif not _G.MMHub_ShowFPS and fpsPingConn then
        pcall(function() fpsPingConn:Disconnect() end)
        fpsPingConn = nil
    end
end

local function RejoinServer()
    if TriggerAutoSave then TriggerAutoSave() end
    Notify("Server", "Saving & reconnecting to server...", 3, true)
    task.wait(0.15)
    local ts = game:GetService("TeleportService")
    local pList = Players:GetPlayers()
    local myJobId = tostring(game.JobId or "")
    if #pList <= 1 or myJobId == "" then
        pcall(function() ts:Teleport(game.PlaceId, lp) end)
    else
        local ok = pcall(function() ts:TeleportToPlaceInstance(game.PlaceId, myJobId, lp) end)
        if not ok then pcall(function() ts:Teleport(game.PlaceId, lp) end) end
    end
end

local FloatingOpen = Instance.new("ImageButton", ScreenGui)
FloatingOpen.Name = "FloatingOpen"
FloatingOpen.Size = UDim2.fromOffset(46, 46)
FloatingOpen.Position = UDim2.new(0, 16, 0.22, 0)
FloatingOpen.BackgroundColor3 = Color3.fromRGB(14, 14, 24)
FloatingOpen.BackgroundTransparency = 0.2
FloatingOpen.BorderSizePixel = 0
FloatingOpen.Image = GetLogoAsset()
FloatingOpen.ScaleType = Enum.ScaleType.Crop
FloatingOpen.AutoButtonColor = false
FloatingOpen.Active = true
FloatingOpen.Selectable = true
FloatingOpen.ZIndex = 100
FloatingOpen.Visible = false
Instance.new("UICorner", FloatingOpen).CornerRadius = UDim.new(0, 12)
local floatStroke = Instance.new("UIStroke", FloatingOpen)
floatStroke.Thickness = 1.2
RegisterThemeStroke(floatStroke)

Main = Instance.new("Frame", ScreenGui)
Main.Name = "MMHub_MainWindow"
Main.Visible = false
Main.Size = UDim2.fromOffset(0, 0)
Main.Position = UDim2.fromScale(0.5, 0.5)
Main.BackgroundColor3 = Color3.fromRGB(10, 10, 18)
Main.BackgroundTransparency = 0.18
Main.BorderSizePixel = 0
Main.ClipsDescendants = true
Main.Active = true
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 20)

local MainGradient = Instance.new("UIGradient", Main)
MainGradient.Rotation = 135
MainGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(26, 26, 42)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(14, 14, 24)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 10, 18)),
})

local MainScale = Instance.new("UIScale", Main)
MainScale.Scale = 1
local GlassFrames = {}

local function UpdateMobileScale()
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local widthScale = (viewport.X - 24) / 456
    local heightScale = (viewport.Y - 24) / 316
    MainScale.Scale = math.clamp(math.min(widthScale, heightScale), 0.65, 1)
end
UpdateMobileScale()
if camera then
    trackConn(camera:GetPropertyChangedSignal("ViewportSize"):Connect(UpdateMobileScale))
end

local MainStroke = Instance.new("UIStroke", Main)
MainStroke.Color = CurrentAccent
MainStroke.Thickness = 1.3
MainStroke.Transparency = 0.28
MainStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
RegisterThemeStroke(MainStroke)

-- Wallpaper & Live Wallpaper Layers
local WallpaperImage = Instance.new("ImageLabel", Main)
WallpaperImage.Name = "WallpaperImage"
WallpaperImage.AnchorPoint = Vector2.new(0.5, 0.5)
WallpaperImage.Size = UDim2.new(1.16, 0, 1.16, 0)
WallpaperImage.Position = UDim2.fromScale(0.5, 0.5)
WallpaperImage.BackgroundTransparency = 1
WallpaperImage.ImageTransparency = 1
WallpaperImage.Image = ""
WallpaperImage.ScaleType = Enum.ScaleType.Crop
WallpaperImage.Active = false
WallpaperImage.ZIndex = 0

local LiveGridOverlay = Instance.new("Frame", Main)
LiveGridOverlay.Name = "LiveGridOverlay"
LiveGridOverlay.Size = UDim2.fromScale(1, 1)
LiveGridOverlay.BackgroundTransparency = 1
LiveGridOverlay.ClipsDescendants = true
LiveGridOverlay.Active = false
LiveGridOverlay.Visible = false
LiveGridOverlay.ZIndex = 1

local gridLines = {}
for i = 1, 8 do
    local hLine = Instance.new("Frame", LiveGridOverlay)
    hLine.Size = UDim2.new(1, 0, 0, 1)
    hLine.Position = UDim2.fromScale(0, i / 9)
    hLine.BackgroundColor3 = CurrentAccent
    hLine.BackgroundTransparency = 0.85
    hLine.BorderSizePixel = 0
    RegisterThemeFill(hLine)
    table.insert(gridLines, hLine)
end

local WallpaperDimOverlay = Instance.new("Frame", Main)
WallpaperDimOverlay.Name = "WallpaperDimOverlay"
WallpaperDimOverlay.Size = UDim2.fromScale(1, 1)
WallpaperDimOverlay.BackgroundColor3 = Color3.fromRGB(8, 8, 14)
WallpaperDimOverlay.BackgroundTransparency = 0.42
WallpaperDimOverlay.BorderSizePixel = 0
WallpaperDimOverlay.Active = false
WallpaperDimOverlay.ZIndex = 2

-- Rain Pool
local rainContainer = Instance.new("Frame", Main)
rainContainer.Name = "RainAnimationLayer"
rainContainer.Size = UDim2.fromScale(1, 1)
rainContainer.BackgroundTransparency = 1
rainContainer.ClipsDescendants = true
rainContainer.Active = false
rainContainer.ZIndex = 3

local RainEnabled = true
local MaxRainDrops = 14
local RainPoolCapacity = 30
local rainPool = {}
local dropTweens = {}
local rainActive = false

for i = 1, RainPoolCapacity do
    local drop = Instance.new("Frame", rainContainer)
    drop.Name = "RainDrop_" .. i
    drop.Size = UDim2.fromOffset(2, 20)
    drop.Position = UDim2.new(0, 0, -0.2, 0)
    drop.BackgroundColor3 = CurrentAccent
    drop.BackgroundTransparency = 1
    drop.BorderSizePixel = 0
    drop.Active = false
    drop.Visible = false
    Instance.new("UICorner", drop).CornerRadius = UDim.new(1, 0)
    table.insert(rainPool, drop)
end

local function animateDrop(dropIndex)
    if not IsScriptRunning or not Main.Visible or not RainEnabled or dropIndex > MaxRainDrops then
        local drop = rainPool[dropIndex]
        if drop then drop.Visible = false end
        return
    end

    local drop = rainPool[dropIndex]
    if not drop then return end

    local startX = math.random(1, 99) / 100
    local targetX = startX - (math.random(3, 8) / 100)
    local dropLen = math.random(14, 26)
    local startTrans = math.random(3, 6) / 10
    local duration = math.random(4, 9) / 10

    drop.Size = UDim2.fromOffset(2, dropLen)
    drop.Position = UDim2.new(startX, 0, -0.15, 0)
    drop.BackgroundColor3 = CurrentAccent
    drop.BackgroundTransparency = startTrans
    drop.Visible = true

    if dropTweens[dropIndex] then
        pcall(function() dropTweens[dropIndex]:Cancel() end)
    end

    local tw = TweenService:Create(drop, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
        Position = UDim2.new(targetX, 0, 1.15, 0),
        BackgroundTransparency = 1
    })
    dropTweens[dropIndex] = tw

    tw.Completed:Connect(function(playbackState)
        if playbackState == Enum.PlaybackState.Completed or playbackState == nil then
            if IsScriptRunning and Main.Visible and RainEnabled and dropIndex <= MaxRainDrops then
                task.delay(math.random(1, 5) / 50, function()
                    if IsScriptRunning and Main.Visible and RainEnabled and dropIndex <= MaxRainDrops then
                        animateDrop(dropIndex)
                    else
                        drop.Visible = false
                    end
                end)
            else
                drop.Visible = false
            end
        else
            drop.Visible = false
        end
    end)
    tw:Play()
end

local function StartRainAnimation()
    if rainActive or not IsScriptRunning or not Main.Visible or not RainEnabled then return end
    rainActive = true
    local count = math.clamp(MaxRainDrops, 1, RainPoolCapacity)
    for i = 1, count do
        task.delay((i - 1) * 0.06, function()
            if rainActive and Main.Visible and RainEnabled and i <= MaxRainDrops then
                animateDrop(i)
            end
        end)
    end
end

local function StopRainAnimation()
    rainActive = false
    for i, drop in ipairs(rainPool) do
        if dropTweens[i] then
            pcall(function() dropTweens[i]:Cancel() end)
            dropTweens[i] = nil
        end
        drop.Visible = false
    end
end

local lastVisualTick = 0
trackConn(RunService.RenderStepped:Connect(function()
    if not IsScriptRunning then return end
    local now = os.clock()
    if now - lastVisualTick < 0.03 then return end
    lastVisualTick = now

    if IsRainbowTheme then
        CurrentAccent = Color3.fromHSV((now * RainbowSpeed) % 1, 0.85, 1)
        UpdateThemeColors()
    end

    if Main and Main.Visible then
        local t = now * LiveWallpaperSpeed
        if LiveWallpaperMode == "Drift" then
            LiveGridOverlay.Visible = false
            WallpaperImage.Position = UDim2.new(0.5 + math.sin(t * 0.5) * 0.025, 0, 0.5 + math.cos(t * 0.4) * 0.02, 0)
            WallpaperImage.Rotation = math.sin(t * 0.35) * 1.2
        elseif LiveWallpaperMode == "Pulse" then
            LiveGridOverlay.Visible = false
            local pulse = 1.14 + math.sin(t * 1.4) * 0.04
            WallpaperImage.Position = UDim2.fromScale(0.5, 0.5)
            WallpaperImage.Size = UDim2.new(pulse, 0, pulse, 0)
            WallpaperImage.Rotation = 0
            WallpaperDimOverlay.BackgroundTransparency = 0.38 + math.sin(t * 1.4) * 0.08
        elseif LiveWallpaperMode == "Cyber Grid" then
            LiveGridOverlay.Visible = true
            WallpaperImage.Position = UDim2.new(0.5 + math.cos(t * 0.3) * 0.015, 0, 0.5, 0)
            WallpaperImage.Rotation = 0
            for idx, line in ipairs(gridLines) do
                local offsetY = ((idx / 9) + (t * 0.06)) % 1
                line.Position = UDim2.fromScale(0, offsetY)
            end
        else
            LiveGridOverlay.Visible = false
            WallpaperImage.Position = UDim2.fromScale(0.5, 0.5)
            WallpaperImage.Size = UDim2.new(1.16, 0, 1.16, 0)
            WallpaperImage.Rotation = 0
        end
    end
end))

trackConn(Main:GetPropertyChangedSignal("Visible"):Connect(function()
    if Main.Visible and RainEnabled then
        StartRainAnimation()
    else
        StopRainAnimation()
    end
end))

-- Header Bar
local Header = Instance.new("Frame", Main)
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 44)
Header.BackgroundTransparency = 1
Header.ZIndex = 15

local LogoBadge = Instance.new("ImageLabel", Header)
LogoBadge.Name = "HeaderLogo"
LogoBadge.Size = UDim2.fromOffset(26, 26)
LogoBadge.Position = UDim2.new(0, 14, 0.5, -13)
LogoBadge.BackgroundColor3 = Color3.fromRGB(16, 16, 26)
LogoBadge.Image = GetLogoAsset()
LogoBadge.ScaleType = Enum.ScaleType.Crop
LogoBadge.ZIndex = 16
Instance.new("UICorner", LogoBadge).CornerRadius = UDim.new(0, 8)
local lStroke = Instance.new("UIStroke", LogoBadge)
lStroke.Thickness = 1.1
RegisterThemeStroke(lStroke)

local Title = Instance.new("TextLabel", Header)
Title.Position = UDim2.new(0, 48, 0, 7)
Title.Size = UDim2.new(0, 210, 0, 16)
Title.BackgroundTransparency = 1
Title.Text = APP_TITLE .. "  •  " .. APP_VERSION
Title.Font = Enum.Font.GothamBlack
Title.TextSize = 13
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.ZIndex = 16

local SubTitle = Instance.new("TextLabel", Header)
SubTitle.Position = UDim2.new(0, 48, 0, 23)
SubTitle.Size = UDim2.new(0, 180, 0, 12)
SubTitle.BackgroundTransparency = 1
SubTitle.Text = "by " .. APP_AUTHOR .. "  •  Glass & Live UI"
SubTitle.Font = Enum.Font.GothamBold
SubTitle.TextSize = 8.5
SubTitle.TextColor3 = CurrentAccent
SubTitle.TextXAlignment = Enum.TextXAlignment.Left
SubTitle.ZIndex = 16
RegisterThemeText(SubTitle)

local function createHeaderBtn(symbol, offsetRight, color, callback)
    local btn = Instance.new("TextButton", Header)
    btn.Size = UDim2.fromOffset(25, 25)
    btn.Position = UDim2.new(1, offsetRight, 0.5, -12.5)
    btn.BackgroundColor3 = Color3.fromRGB(18, 18, 30)
    btn.BackgroundTransparency = 0.35
    btn.Text = symbol
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.TextColor3 = color
    btn.AutoButtonColor = false
    btn.Active = true
    btn.ZIndex = 16
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    local str = Instance.new("UIStroke", btn)
    str.Color = color
    str.Thickness = 1
    ConnectButton(btn, callback)
    return btn
end

local minimizing = false
local function minimizeUI()
    if minimizing then return end
    minimizing = true
    TweenService:Create(Main, TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
        Size = UDim2.fromOffset(0, 0), Position = UDim2.fromScale(0.5, 0.5)
    }):Play()
    task.wait(0.24)
    Main.Visible = false
    FloatingOpen.Visible = true
    minimizing = false
    Notify(APP_TITLE, "Minimized to dock button.")
end

local opening = false
maximizeUI = function()
    if opening then return end
    opening = true
    FloatingOpen.Visible = false
    Main.Visible = true
    Main.Size = UDim2.fromOffset(0, 0)
    Main.Position = UDim2.fromScale(0.5, 0.5)
    local openTween = TweenService:Create(Main, TweenInfo.new(0.32, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        Size = UDim2.fromOffset(456, 316), Position = UDim2.new(0.5, -228, 0.5, -158)
    })
    openTween.Completed:Connect(function() opening = false end)
    openTween:Play()
end

local function fullCloseUI()
    if TriggerAutoSave then TriggerAutoSave() end
    IsScriptRunning = false
    StopRainAnimation()
    SetFPSPingVisible(false)
    MovementEngine.ResetAll()
    SoruController.disableAll()
    ClientTweaks.ResetAll()
    FastAttackEngine.disable()
    FastAttackModule.disable()
    DragonGunModule.DisableAll()
    pcall(function() MacroEngine.destroyMobileButton() end)
    pcall(function() ExtraWidgetsModule.DestroyAll() end)
    pcall(function() FloatingWidgetModule.DestroyAll() end)
    PlayerAimbotModule.disable()
    NPCAimbotModule.disable()
    FOVModule.disable()
    TracersModule.disable()
    ESPModule.disable()
    for _, c in ipairs(ActiveConnections) do pcall(function() c:Disconnect() end) end
    table.clear(ActiveConnections)
    pcall(function() ScreenGui:Destroy() end)
end

createHeaderBtn("-", -62, Color3.fromRGB(255, 255, 255), minimizeUI)
createHeaderBtn("X", -32, Color3.fromRGB(255, 85, 85), fullCloseUI)
ConnectButton(FloatingOpen, maximizeUI)

local dragging, dragStart, startPos
trackConn(Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = Main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end))
trackConn(UserInputService.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        if dragging then
            local delta = input.Position - dragStart
            Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end
end))

local PageContainer = Instance.new("Frame", Main)
PageContainer.Name = "PageContainer"
PageContainer.Size = UDim2.new(1, -124, 1, -54)
PageContainer.Position = UDim2.fromOffset(116, 46)
PageContainer.BackgroundTransparency = 1
PageContainer.ZIndex = 10
PageContainer.Active = false

local BottomDock = Instance.new("ScrollingFrame", Main)
BottomDock.Name = "BottomDock"
BottomDock.Size = UDim2.new(0, 102, 1, -54)
BottomDock.Position = UDim2.fromOffset(8, 46)
BottomDock.BackgroundColor3 = Color3.fromRGB(14, 14, 24)
BottomDock.BackgroundTransparency = 0.45
BottomDock.ZIndex = 15
BottomDock.BorderSizePixel = 0
BottomDock.ScrollBarThickness = 0
BottomDock.AutomaticCanvasSize = Enum.AutomaticSize.Y
BottomDock.CanvasSize = UDim2.new(0, 0, 0, 290)
BottomDock.Active = true
Instance.new("UICorner", BottomDock).CornerRadius = UDim.new(0, 14)
table.insert(GlassFrames, BottomDock)

local dockStroke = Instance.new("UIStroke", BottomDock)
dockStroke.Thickness = 1.1
dockStroke.Transparency = 0.4
RegisterThemeStroke(dockStroke)

local dockPadding = Instance.new("UIPadding", BottomDock)
dockPadding.PaddingTop = UDim.new(0, 6)
dockPadding.PaddingBottom = UDim.new(0, 6)
dockPadding.PaddingLeft = UDim.new(0, 5)
dockPadding.PaddingRight = UDim.new(0, 5)

local DockLayout = Instance.new("UIListLayout", BottomDock)
DockLayout.SortOrder = Enum.SortOrder.LayoutOrder
DockLayout.FillDirection = Enum.FillDirection.Vertical
DockLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
DockLayout.Padding = UDim.new(0, 4)
DockLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    BottomDock.CanvasSize = UDim2.new(0, 0, 0, DockLayout.AbsoluteContentSize.Y + 12)
end)

local Pages = {}
local DockButtons = {}
local TabOrderCounter = 0

local TABS_MANIFEST = {
    { id = "Home",     name = "Home" },
    { id = "Aimbot",   name = "Aimbot" },
    { id = "PvP",      name = "PvP" },
    { id = "Macro",    name = "Macro" },
    { id = "Soru",     name = "Soru" },
    { id = "Esp",      name = "Visuals" },
    { id = "Widgets",  name = "Widgets" },
    { id = "Config",   name = "Tweaks" },
    { id = "AutoSave", name = "Auto Save" },
    { id = "Themes",   name = "Themes" },
}

local TAB_MIN_CANVAS = {
    Home = 1050,
    Aimbot = 1450,
    PvP = 1200,
    Macro = 2400,
    Soru = 1100,
    Esp = 1150,
    Widgets = 1650,
    Config = 1650,
    AutoSave = 1050,
    Themes = 1550,
}

local TAB_ICONS = {
    Home     = "rbxassetid://98755624629571",
    Aimbot   = "rbxassetid://134242818164054",
    PvP      = "rbxassetid://81872698913435",
    Macro    = "rbxassetid://80451686744860",
    Soru     = "rbxassetid://130551565616516",
    Esp      = "rbxassetid://100033680381365",
    Widgets  = "rbxassetid://80451686744860",
    Config   = "rbxassetid://85538382643347",
    AutoSave = "rbxassetid://85538382643347",
    Themes   = "rbxassetid://86350350950064",
}

local function UpdatePageCanvas(page)
    if not page or not page:IsA("ScrollingFrame") then return end
    local tabKey = page.Name:gsub("Page$", "")
    local minH = TAB_MIN_CANVAS[tabKey] or 600
    local pList = page:FindFirstChildOfClass("UIListLayout")
    local spacing = pList and pList.Padding.Offset or 6

    local computedTotal = 0
    local count = 0
    for _, child in ipairs(page:GetChildren()) do
        if child:IsA("GuiObject") and not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
            local h = child.Size.Y.Offset
            if h <= 0 then h = child.AbsoluteSize.Y end
            if h > 0 then
                computedTotal = computedTotal + h
                count = count + 1
            end
        end
    end
    if count > 1 then computedTotal = computedTotal + (count - 1) * spacing end
    local listContent = (pList and pList.AbsoluteContentSize.Y > 0) and pList.AbsoluteContentSize.Y or 0
    page.CanvasSize = UDim2.new(0, 0, 0, math.max(math.max(computedTotal, listContent) + 60, minH))
end

local function UpdateCardGeometry(card)
    if not card or not card.Parent then return end
    local list = card:FindFirstChildOfClass("UIListLayout")
    local pad = card:FindFirstChildOfClass("UIPadding")
    local padTotal = (pad and pad.PaddingTop.Offset or 8) + (pad and pad.PaddingBottom.Offset or 8)
    local spacing = list and list.Padding.Offset or 5

    local computedHeight = 0
    local count = 0
    for _, ch in ipairs(card:GetChildren()) do
        if ch:IsA("GuiObject") and not ch:IsA("UIListLayout") and not ch:IsA("UIPadding") and not ch:IsA("UIStroke") and not ch:IsA("UICorner") then
            local h = ch.Size.Y.Offset
            if h <= 0 then h = ch.AbsoluteSize.Y end
            if h > 0 then
                computedHeight = computedHeight + h
                count = count + 1
            end
        end
    end
    if count > 1 then computedHeight = computedHeight + (count - 1) * spacing end
    local layoutH = (list and list.AbsoluteContentSize.Y > 0) and list.AbsoluteContentSize.Y or 0
    card.Size = UDim2.new(1, 0, 0, math.max(math.max(computedHeight, layoutH) + padTotal, 34))

    if card.Parent and card.Parent:IsA("ScrollingFrame") then
        UpdatePageCanvas(card.Parent)
    end
end

local function SelectTabById(targetId)
    for _, tabMeta in ipairs(TABS_MANIFEST) do
        local id = tabMeta.id
        local p = Pages[id]
        if p then
            local isTarget = (id == targetId)
            p.Visible = isTarget
            if isTarget then
                p.CanvasPosition = Vector2.zero
                for _, card in ipairs(p:GetChildren()) do
                    if card:IsA("GuiObject") and not card:IsA("UIListLayout") and not card:IsA("UIPadding") then
                        UpdateCardGeometry(card)
                    end
                end
                UpdatePageCanvas(p)
            end
        end
        local dbtn = DockButtons[id]
        if dbtn then
            local isTarget = (id == targetId)
            if isTarget then
                TweenService:Create(dbtn.btn, TweenInfo.new(0.16), { BackgroundColor3 = CurrentAccent, BackgroundTransparency = 0.72 }):Play()
                TweenService:Create(dbtn.stroke, TweenInfo.new(0.16), { Color = CurrentAccent, Thickness = 1.2 }):Play()
                TweenService:Create(dbtn.pill, TweenInfo.new(0.16), { BackgroundTransparency = 0 }):Play()
                TweenService:Create(dbtn.icon, TweenInfo.new(0.16), { ImageColor3 = CurrentAccent }):Play()
                TweenService:Create(dbtn.label, TweenInfo.new(0.16), { TextColor3 = Color3.fromRGB(255, 255, 255) }):Play()
            else
                TweenService:Create(dbtn.btn, TweenInfo.new(0.16), { BackgroundColor3 = Color3.fromRGB(22, 22, 36), BackgroundTransparency = 0.55 }):Play()
                TweenService:Create(dbtn.stroke, TweenInfo.new(0.16), { Color = Color3.fromRGB(52, 50, 76), Thickness = 0.8 }):Play()
                TweenService:Create(dbtn.pill, TweenInfo.new(0.16), { BackgroundTransparency = 1 }):Play()
                TweenService:Create(dbtn.icon, TweenInfo.new(0.16), { ImageColor3 = Color3.fromRGB(200, 198, 226) }):Play()
                TweenService:Create(dbtn.label, TweenInfo.new(0.16), { TextColor3 = Color3.fromRGB(235, 234, 250) }):Play()
            end
        end
    end
end

local function BuildTabEntity(tabId, tabName, orderIndex)
    local page = Instance.new("ScrollingFrame", PageContainer)
    page.Name = tabId .. "Page"
    page.Size = UDim2.fromScale(1, 1)
    page.BackgroundTransparency = 1
    page.ScrollBarThickness = 4
    page.ScrollBarImageColor3 = CurrentAccent
    page.ScrollBarImageTransparency = 0.25
    page.AutomaticCanvasSize = Enum.AutomaticSize.None
    page.CanvasSize = UDim2.new(0, 0, 0, TAB_MIN_CANVAS[tabId] or 600)
    page.ClipsDescendants = true
    page.Active = true
    page.Visible = false
    page.ZIndex = 10

    local pList = Instance.new("UIListLayout", page)
    pList.SortOrder = Enum.SortOrder.LayoutOrder
    pList.Padding = UDim.new(0, 6)
    Instance.new("UIPadding", page).PaddingRight = UDim.new(0, 4)
    pList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() UpdatePageCanvas(page) end)

    local dockBtn = Instance.new("TextButton", BottomDock)
    dockBtn.Name = "DockBtn_" .. tabId
    dockBtn.LayoutOrder = orderIndex
    dockBtn.Size = UDim2.new(1, 0, 0, 29)
    dockBtn.BackgroundColor3 = Color3.fromRGB(22, 22, 36)
    dockBtn.BackgroundTransparency = 0.55
    dockBtn.AutoButtonColor = false
    dockBtn.Text = ""
    dockBtn.ZIndex = 16
    Instance.new("UICorner", dockBtn).CornerRadius = UDim.new(0, 9)

    local btnStroke = Instance.new("UIStroke", dockBtn)
    btnStroke.Color = Color3.fromRGB(52, 50, 76)
    btnStroke.Thickness = 0.8
    btnStroke.Transparency = 0.35

    local activePill = Instance.new("Frame", dockBtn)
    activePill.Size = UDim2.fromOffset(3, 15)
    activePill.Position = UDim2.new(0, 3, 0.5, -7.5)
    activePill.BackgroundColor3 = CurrentAccent
    activePill.BackgroundTransparency = 1
    activePill.ZIndex = 17
    Instance.new("UICorner", activePill).CornerRadius = UDim.new(1, 0)
    RegisterThemeFill(activePill)

    local iconImg = Instance.new("ImageLabel", dockBtn)
    iconImg.Size = UDim2.fromOffset(15, 15)
    iconImg.Position = UDim2.new(0, 9, 0.5, -7.5)
    iconImg.BackgroundTransparency = 1
    iconImg.Image = TAB_ICONS[tabId] or "rbxassetid://98755624629571"
    iconImg.ImageColor3 = Color3.fromRGB(200, 198, 226)
    iconImg.ZIndex = 17

    local tabLabel = Instance.new("TextLabel", dockBtn)
    tabLabel.Size = UDim2.new(1, -28, 1, 0)
    tabLabel.Position = UDim2.fromOffset(27, 0)
    tabLabel.BackgroundTransparency = 1
    tabLabel.Text = tabName
    tabLabel.Font = Enum.Font.GothamBold
    tabLabel.TextSize = 9.5
    tabLabel.TextColor3 = Color3.fromRGB(235, 234, 250)
    tabLabel.TextXAlignment = Enum.TextXAlignment.Left
    tabLabel.TextTruncate = Enum.TextTruncate.AtEnd
    tabLabel.ZIndex = 17

    ConnectButton(dockBtn, function() SelectTabById(tabId) end)

    Pages[tabId] = page
    DockButtons[tabId] = { btn = dockBtn, stroke = btnStroke, pill = activePill, icon = iconImg, label = tabLabel }
    return page
end

for _, tabMeta in ipairs(TABS_MANIFEST) do
    TabOrderCounter = TabOrderCounter + 1
    BuildTabEntity(tabMeta.id, tabMeta.name, TabOrderCounter)
end

-- ============================================================
-- UI CONTROLS (TOGGLES, TYPED NUMBER INPUTS, SCROLL PICKERS, INPUTS)
-- ============================================================
local PageCardCounters = {}
local CardElementCounters = {}
local SyncedToggleRefs = {}
local SyncedValueSetters = {}

local function registerSyncedToggle(key, setterFn)
    if not key or not setterFn then return end
    SyncedToggleRefs[key] = SyncedToggleRefs[key] or {}
    table.insert(SyncedToggleRefs[key], setterFn)
end

local function SetSyncedToggleState(key, nextState, runCallback)
    local list = SyncedToggleRefs[key]
    if not list then return end
    for _, fn in ipairs(list) do
        pcall(fn, nextState == true, runCallback == true)
    end
end

local function registerValueSetter(key, setterFn)
    if not key or not setterFn then return end
    SyncedValueSetters[key] = SyncedValueSetters[key] or {}
    table.insert(SyncedValueSetters[key], setterFn)
end

local function SetSyncedValue(key, val, runCallback)
    local list = SyncedValueSetters[key]
    if not list then return end
    for _, fn in ipairs(list) do
        pcall(fn, val, runCallback == true)
    end
end

local function CreateCard(parentPage, cardTitle)
    local cCount = (PageCardCounters[parentPage] or 0) + 1
    PageCardCounters[parentPage] = cCount
    local card = Instance.new("Frame", parentPage)
    card.Name = "Card_" .. tostring(cCount)
    card.LayoutOrder = cCount
    card.Size = UDim2.new(1, 0, 0, 36)
    card.BackgroundColor3 = Color3.fromRGB(16, 16, 28)
    card.BackgroundTransparency = 0.55
    card.ZIndex = 10
    CardElementCounters[card] = 0
    table.insert(GlassFrames, card)
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)

    local stroke = Instance.new("UIStroke", card)
    stroke.Thickness = 0.95
    stroke.Transparency = 0.58
    RegisterThemeStroke(stroke)

    local pad = Instance.new("UIPadding", card)
    pad.PaddingTop = UDim.new(0, 8)
    pad.PaddingBottom = UDim.new(0, 8)
    pad.PaddingLeft = UDim.new(0, 9)
    pad.PaddingRight = UDim.new(0, 9)

    local list = Instance.new("UIListLayout", card)
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Padding = UDim.new(0, 5)

    if cardTitle then
        local eCount = (CardElementCounters[card] or 0) + 1
        CardElementCounters[card] = eCount
        local header = Instance.new("TextLabel", card)
        header.LayoutOrder = eCount
        header.Size = UDim2.new(1, 0, 0, 14)
        header.BackgroundTransparency = 1
        header.Text = string.upper(cardTitle)
        header.Font = Enum.Font.GothamBlack
        header.TextSize = 8.5
        header.TextColor3 = CurrentAccent
        header.TextXAlignment = Enum.TextXAlignment.Left
        header.ZIndex = 11
        RegisterThemeText(header)
    end

    list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() UpdateCardGeometry(card) end)
    UpdateCardGeometry(card)
    return card
end

local function AddLabel(card, text)
    local eCount = (CardElementCounters[card] or 0) + 1
    CardElementCounters[card] = eCount
    local lbl = Instance.new("TextLabel", card)
    lbl.LayoutOrder = eCount
    lbl.Size = UDim2.new(1, 0, 0, 15)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.Font = CurrentFont
    lbl.TextSize = 9.5
    lbl.TextColor3 = Color3.fromRGB(220, 220, 240)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextWrapped = true
    lbl.ZIndex = 11
    UpdateCardGeometry(card)
    return lbl
end

local function AddButton(card, text, callback)
    local eCount = (CardElementCounters[card] or 0) + 1
    CardElementCounters[card] = eCount
    local btn = Instance.new("TextButton", card)
    btn.LayoutOrder = eCount
    btn.Size = UDim2.new(1, 0, 0, 25)
    btn.BackgroundColor3 = Color3.fromRGB(26, 26, 42)
    btn.BackgroundTransparency = 0.45
    btn.Text = text
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 10
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.AutoButtonColor = false
    btn.ZIndex = 11
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    local bStroke = Instance.new("UIStroke", btn)
    bStroke.Color = CurrentAccent
    bStroke.Thickness = 0.8
    bStroke.Transparency = 0.55
    RegisterThemeStroke(bStroke)
    table.insert(ThemeButtons, btn)

    ConnectButton(btn, function()
        if callback then callback() end
        if TriggerAutoSave then TriggerAutoSave() end
    end)
    UpdateCardGeometry(card)
    return btn
end

local function AddToggle(card, text, desc, defaultState, callback, syncKey)
    local eCount = (CardElementCounters[card] or 0) + 1
    CardElementCounters[card] = eCount
    local row = Instance.new("Frame", card)
    row.LayoutOrder = eCount
    row.Size = UDim2.new(1, 0, 0, desc and 33 or 25)
    row.BackgroundColor3 = Color3.fromRGB(22, 22, 36)
    row.BackgroundTransparency = 0.55
    row.ZIndex = 11
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel", row)
    lbl.Size = UDim2.new(1, -50, 0, 15)
    lbl.Position = UDim2.new(0, 8, 0, desc and 3 or 5)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 10
    lbl.TextColor3 = Color3.fromRGB(240, 240, 255)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 12

    if desc then
        local dLbl = Instance.new("TextLabel", row)
        dLbl.Size = UDim2.new(1, -50, 0, 12)
        dLbl.Position = UDim2.new(0, 8, 0, 18)
        dLbl.BackgroundTransparency = 1
        dLbl.Text = desc
        dLbl.Font = Enum.Font.Gotham
        dLbl.TextSize = 8
        dLbl.TextColor3 = Color3.fromRGB(165, 165, 195)
        dLbl.TextXAlignment = Enum.TextXAlignment.Left
        dLbl.ZIndex = 12
    end

    local toggle = Instance.new("TextButton", row)
    toggle.Size = UDim2.fromOffset(36, 18)
    toggle.Position = UDim2.new(1, -44, 0.5, -9)
    toggle.BackgroundColor3 = defaultState and CurrentAccent or Color3.fromRGB(30, 28, 42)
    toggle.BackgroundTransparency = 0.25
    toggle.Text = ""
    toggle.AutoButtonColor = false
    toggle.ZIndex = 12
    Instance.new("UICorner", toggle).CornerRadius = UDim.new(1, 0)
    SetActiveToggle(toggle, defaultState == true)

    local knob = Instance.new("Frame", toggle)
    knob.Size = UDim2.fromOffset(14, 14)
    knob.Position = defaultState and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.ZIndex = 13
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local state = (defaultState == true)
    local function applyState(nextVal, shouldInvokeCallback)
        state = (nextVal == true)
        SetActiveToggle(toggle, state)
        TweenService:Create(knob, TweenInfo.new(0.14), {
            Position = state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
        }):Play()
        if shouldInvokeCallback and callback then
            callback(state)
        end
    end

    ConnectButton(toggle, function()
        local nextState = not state
        if syncKey then
            SetSyncedToggleState(syncKey, nextState, true)
        else
            applyState(nextState, true)
        end
        if TriggerAutoSave then TriggerAutoSave() end
    end)

    if syncKey then
        registerSyncedToggle(syncKey, applyState)
    end

    UpdateCardGeometry(card)
    return row, function(v) applyState(v, false) end, function() return state end
end

-- Typed Numeric Box (replaces drag sliders when typeMode=true or for Macro numbers)
local function AddNumberBox(card, text, minVal, maxVal, defaultVal, decimals, callback, syncKey)
    local eCount = (CardElementCounters[card] or 0) + 1
    CardElementCounters[card] = eCount
    local row = Instance.new("Frame", card)
    row.LayoutOrder = eCount
    row.Size = UDim2.new(1, 0, 0, 26)
    row.BackgroundColor3 = Color3.fromRGB(22, 22, 36)
    row.BackgroundTransparency = 0.55
    row.ZIndex = 11
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel", row)
    lbl.Size = UDim2.new(0.62, -8, 1, 0)
    lbl.Position = UDim2.new(0, 8, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 9.5
    lbl.TextColor3 = Color3.fromRGB(240, 240, 255)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    lbl.ZIndex = 12

    local box = Instance.new("TextBox", row)
    box.Size = UDim2.new(0.36, -6, 0, 20)
    box.Position = UDim2.new(0.64, 0, 0.5, -10)
    box.BackgroundColor3 = Color3.fromRGB(30, 30, 48)
    box.BackgroundTransparency = 0.25
    box.Text = tostring(defaultVal)
    box.PlaceholderText = tostring(defaultVal)
    box.Font = Enum.Font.GothamBlack
    box.TextSize = 9.5
    box.TextColor3 = CurrentAccent
    box.PlaceholderColor3 = Color3.fromRGB(140, 140, 170)
    box.ClearTextOnFocus = false
    box.ZIndex = 12
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)
    local bStroke = Instance.new("UIStroke", box)
    bStroke.Color = CurrentAccent
    bStroke.Thickness = 0.8
    bStroke.Transparency = 0.45
    RegisterThemeStroke(bStroke)
    RegisterThemeText(box)

    local currentNum = tonumber(defaultVal) or minVal or 0

    local function applyNumber(rawVal, fire)
        local parsed = tonumber(rawVal)
        if not parsed then
            box.Text = tostring(currentNum)
            return
        end
        if minVal ~= nil and parsed < minVal then parsed = minVal end
        if maxVal ~= nil and parsed > maxVal then parsed = maxVal end
        if decimals and decimals > 0 then
            local mult = 10 ^ decimals
            parsed = math.floor(parsed * mult + 0.5) / mult
        elseif decimals == 0 then
            parsed = math.floor(parsed + 0.5)
        end
        currentNum = parsed
        box.Text = tostring(parsed)
        if fire and callback then callback(parsed) end
    end

    trackConn(box.FocusLost:Connect(function()
        applyNumber(box.Text, true)
        if TriggerAutoSave then TriggerAutoSave() end
    end))

    if syncKey then
        registerValueSetter(syncKey, function(v, fire)
            applyNumber(v, fire == true)
        end)
    end

    UpdateCardGeometry(card)
    return row, function(v) applyNumber(v, false) end
end

local function AddSlider(card, text, minVal, maxVal, defaultVal, decimals, callback, syncKey)
    local eCount = (CardElementCounters[card] or 0) + 1
    CardElementCounters[card] = eCount
    local row = Instance.new("Frame", card)
    row.LayoutOrder = eCount
    row.Size = UDim2.new(1, 0, 0, 34)
    row.BackgroundColor3 = Color3.fromRGB(22, 22, 36)
    row.BackgroundTransparency = 0.55
    row.ZIndex = 11
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel", row)
    lbl.Size = UDim2.new(0.65, 0, 0, 14)
    lbl.Position = UDim2.new(0, 8, 0, 3)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 9.5
    lbl.TextColor3 = Color3.fromRGB(240, 240, 255)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 12

    local valLbl = Instance.new("TextLabel", row)
    valLbl.Size = UDim2.new(0.32, 0, 0, 14)
    valLbl.Position = UDim2.new(0.66, 0, 0, 3)
    valLbl.BackgroundTransparency = 1
    valLbl.Text = tostring(defaultVal)
    valLbl.Font = Enum.Font.GothamBlack
    valLbl.TextSize = 9.5
    valLbl.TextColor3 = CurrentAccent
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    valLbl.ZIndex = 12
    RegisterThemeText(valLbl)

    local barBg = Instance.new("Frame", row)
    barBg.Size = UDim2.new(1, -16, 0, 7)
    barBg.Position = UDim2.new(0, 8, 0, 21)
    barBg.BackgroundColor3 = Color3.fromRGB(32, 32, 48)
    barBg.ZIndex = 12
    Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

    local initPct = math.clamp((defaultVal - minVal) / math.max(maxVal - minVal, 0.0001), 0, 1)
    local fill = Instance.new("Frame", barBg)
    fill.Size = UDim2.new(initPct, 0, 1, 0)
    fill.BackgroundColor3 = CurrentAccent
    fill.ZIndex = 13
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
    RegisterThemeFill(fill)

    local function setVal(v, fire)
        local clamped = math.clamp(tonumber(v) or defaultVal, minVal, maxVal)
        if decimals and decimals > 0 then
            local mult = 10 ^ decimals
            clamped = math.floor(clamped * mult + 0.5) / mult
        else
            clamped = math.floor(clamped + 0.5)
        end
        local pct = (clamped - minVal) / math.max(maxVal - minVal, 0.0001)
        fill.Size = UDim2.new(math.clamp(pct, 0, 1), 0, 1, 0)
        valLbl.Text = tostring(clamped)
        if fire and callback then callback(clamped) end
    end

    local sliding = false
    local function updateFromInput(input)
        local xPos = input.Position.X
        local absX = barBg.AbsolutePosition.X
        local width = math.max(barBg.AbsoluteSize.X, 1)
        local pct = math.clamp((xPos - absX) / width, 0, 1)
        setVal(minVal + pct * (maxVal - minVal), true)
    end

    trackConn(barBg.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliding = true
            updateFromInput(input)
        end
    end))
    trackConn(UserInputService.InputChanged:Connect(function(input)
        if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateFromInput(input)
        end
    end))
    trackConn(UserInputService.InputEnded:Connect(function(input)
        if sliding and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            sliding = false
            if TriggerAutoSave then TriggerAutoSave() end
        end
    end))

    if syncKey then
        registerValueSetter(syncKey, function(v, fire)
            setVal(v, fire == true)
        end)
    end

    UpdateCardGeometry(card)
    return row, function(v) setVal(v, false) end
end

-- Scrollable Picker Button (opens the scrollable selection GUI)
local function AddDropdown(card, text, options, defaultOption, callback, syncKey)
    local eCount = (CardElementCounters[card] or 0) + 1
    CardElementCounters[card] = eCount
    local currentOpt = tostring(defaultOption or (options and options[1]) or "")

    local btn = Instance.new("TextButton", card)
    btn.LayoutOrder = eCount
    btn.Size = UDim2.new(1, 0, 0, 25)
    btn.BackgroundColor3 = Color3.fromRGB(26, 26, 42)
    btn.BackgroundTransparency = 0.45
    btn.Text = text .. ": " .. currentOpt .. "  ▾"
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 9.5
    btn.TextColor3 = Color3.fromRGB(240, 240, 255)
    btn.AutoButtonColor = false
    btn.ZIndex = 11
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    local bStroke = Instance.new("UIStroke", btn)
    bStroke.Color = CurrentAccent
    bStroke.Thickness = 0.8
    bStroke.Transparency = 0.55
    RegisterThemeStroke(bStroke)

    local function setOption(optVal, fire)
        if optVal == nil then return end
        currentOpt = tostring(optVal)
        btn.Text = text .. ": " .. currentOpt .. "  ▾"
        if fire and callback then callback(currentOpt) end
    end

    ConnectButton(btn, function()
        openScrollablePicker(text, options, currentOpt, function(picked)
            setOption(picked, true)
        end)
    end)

    if syncKey then
        registerValueSetter(syncKey, function(v, fire)
            setOption(v, fire == true)
        end)
    end

    UpdateCardGeometry(card)
    return btn, function(v) setOption(v, false) end
end

local function AddInput(card, placeholderText, defaultText, callback, syncKey)
    local eCount = (CardElementCounters[card] or 0) + 1
    CardElementCounters[card] = eCount
    local box = Instance.new("TextBox", card)
    box.LayoutOrder = eCount
    box.Size = UDim2.new(1, 0, 0, 25)
    box.BackgroundColor3 = Color3.fromRGB(22, 22, 36)
    box.BackgroundTransparency = 0.45
    box.PlaceholderText = placeholderText
    box.Text = defaultText or ""
    box.Font = Enum.Font.GothamBold
    box.TextSize = 9.5
    box.TextColor3 = Color3.fromRGB(255, 255, 255)
    box.PlaceholderColor3 = Color3.fromRGB(145, 145, 175)
    box.ClearTextOnFocus = false
    box.ZIndex = 11
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)
    local bStroke = Instance.new("UIStroke", box)
    bStroke.Color = CurrentAccent
    bStroke.Thickness = 0.8
    bStroke.Transparency = 0.5
    RegisterThemeStroke(bStroke)

    trackConn(box.FocusLost:Connect(function()
        if callback then callback(box.Text) end
        if TriggerAutoSave then TriggerAutoSave() end
    end))

    if syncKey then
        registerValueSetter(syncKey, function(v, fire)
            box.Text = tostring(v or "")
            if fire and callback then callback(box.Text) end
        end)
    end

    UpdateCardGeometry(card)
    return box
end

-- ============================================================
-- POPULATE TABS
-- ============================================================

-- 1. HOME TAB
do
    local page = Pages.Home
    local welcomeCard = CreateCard(page, "Welcome & Quick Overview")
    AddLabel(welcomeCard, "M_M HUB " .. APP_VERSION .. "  •  Modern Glass & Live UI")
    AddLabel(welcomeCard, "Player: " .. (lp and lp.DisplayName or "Player") .. "  |  Full Auto Save Active")

    local statusCard = CreateCard(page, "Quick Actions")
    AddButton(statusCard, "Reset All Movement & Tweaks", function()
        MovementEngine.ResetAll()
        ClientTweaks.ResetAll()
        Notify("Reset", "Movement and client tweaks reset to defaults.")
    end)
    AddButton(statusCard, "Open Themes & Live Wallpapers", function()
        SelectTabById("Themes")
    end)
end

-- 2. AIMBOT TAB
do
    local page = Pages.Aimbot
    local aimCard = CreateCard(page, "Silent Aimbot")
    AddToggle(aimCard, "Player Aimbot", "Targets enemy players", false, function(s)
        if s then PlayerAimbotModule.enable() else PlayerAimbotModule.disable() end
    end, "PlayerAimbot")
    AddToggle(aimCard, "NPC Aimbot", "Targets NPCs and enemies", false, function(s)
        if s then NPCAimbotModule.enable() else NPCAimbotModule.disable() end
    end, "NPCAimbot")
    AddToggle(aimCard, "Team Check", "Ignore same team", false, function(s)
        PlayerAimbotModule.setTeamCheck(s)
    end, "TeamCheck")

    local cfgCard = CreateCard(page, "Targeting & Prediction")
    AddDropdown(cfgCard, "Hitbox", { "Head", "HumanoidRootPart", "UpperTorso" }, "Head", function(v)
        PlayerAimbotModule.setHitbox(v)
    end, "AimHitbox")
    AddDropdown(cfgCard, "Aim Mode", { "360", "FOV", "180" }, "360", function(v)
        PlayerAimbotModule.setAimMode(v)
    end, "AimMode")
    AddDropdown(cfgCard, "Priority", { "Nearest", "Low HP" }, "Nearest", function(v)
        PlayerAimbotModule.setPriority(v)
    end, "AimPriority")
    AddSlider(cfgCard, "Max Range", 100, 3000, 1000, 0, function(v)
        PlayerAimbotModule.setMaxRange(v)
        NPCAimbotModule.setMaxRange(v)
    end, "AimMaxRange")
    AddToggle(cfgCard, "Prediction", "Lead moving targets", true, function(s)
        PlayerAimbotModule.setPrediction(s, AimbotCore.PredictionAmount)
    end, "AimPrediction")
    AddSlider(cfgCard, "Prediction Factor", 0, 0.5, 0.12, 2, function(v)
        PlayerAimbotModule.setPrediction(AimbotCore.PredictionEnabled, v)
    end, "AimPredAmount")

    local fovCard = CreateCard(page, "FOV & Tracers")
    AddToggle(fovCard, "FOV Ring", "Show FOV circle", false, function(s)
        if s then FOVModule.enable() else FOVModule.disable() end
    end, "FOVRing")
    AddSlider(fovCard, "FOV Radius", 20, 600, 100, 0, function(v)
        FOVModule.setRadius(v)
    end, "FOVRadius")
    AddDropdown(fovCard, "FOV Mode", { "Center", "Mouse" }, "Center", function(v)
        FOVModule.setMode(v)
    end, "FOVMode")
    AddToggle(fovCard, "Target Tracers", "Draw line to locked target", false, function(s)
        if s then TracersModule.enable() else TracersModule.disable() end
    end, "TargetTracers")
end

-- 3. PVP TAB
do
    local page = Pages.PvP
    local fastCard = CreateCard(page, "Fast Attack")
    AddToggle(fastCard, "Fast Attack Loop", "Rapid weapon/hit loop", false, function(s)
        if s then
            FastAttackEngine.enable()
            FastAttackModule.enable()
        else
            FastAttackEngine.disable()
            FastAttackModule.disable()
        end
    end, "FastAttack")
    AddSlider(fastCard, "Attack Cooldown", 0.02, 0.25, 0.045, 3, function(v)
        FastAttackEngine.Cooldown = v
    end, "FastAttackCooldown")
    AddSlider(fastCard, "Attack Range", 20, 200, 85, 0, function(v)
        FastAttackEngine.Range = v
        FastAttackModule.Distance = v
    end, "FastAttackRange")

    local dragonCard = CreateCard(page, "Dragon Gun M1")
    AddToggle(dragonCard, "Dragon Gun M1", "Rapid gun shots on targets", false, function(s)
        DragonGunModule.SetEnabled(s)
    end, "DragonGunM1")
    AddToggle(dragonCard, "Keybind [G] Toggle", "Toggle Dragon M1 with G", false, function(s)
        DragonGunModule.SetKeybindEnabled(s)
    end, "DragonGunKeybind")
    AddSlider(dragonCard, "Shots Per Frame", 1, 15, 3, 0, function(v)
        _G.G_ShotsPerFrame = v
    end, "DragonShots")
    AddSlider(dragonCard, "Gun Max Range", 50, 1000, 400, 0, function(v)
        _G.G_MaxDistance = v
    end, "DragonRange")
end

-- 4. MACRO TAB (10 BLOCKS + TYPED NUMBERS + SCROLLABLE PICKERS + HOLD + DELAY + JUMP)
local RefreshMacroUI = nil
do
    local page = Pages.Macro
    local ctrlCard = CreateCard(page, "Macro Controls")

    local statusLbl = AddLabel(ctrlCard, "Status: " .. MacroEngine.Status)
    MacroEngine.setStatusCallback(function(st)
        pcall(function() statusLbl.Text = "Status: " .. tostring(st) end)
    end)

    local setMacroEnabledUI = nil
    _, setMacroEnabledUI = AddToggle(ctrlCard, "Enable Macro [F]", "Allow F keybind / run trigger", false, function(s)
        MacroEngine.toggle(s)
    end, "MacroEnabled")

    AddToggle(ctrlCard, "Loop Combo", "Repeat sequence continuously", false, function(s)
        MacroEngine.Loop = s
        MacroEngine.LoopMode = s
    end, "MacroLoop")

    AddToggle(ctrlCard, "Floating Macro Button", "Draggable on-screen macro button", false, function(s)
        MacroEngine.ensureMobileButton(s)
    end, "MacroMobileBtn")

    local _, setSlotDropUI = AddDropdown(ctrlCard, "Combo Slot", { "Combo 1", "Combo 2", "Combo 3", "Combo 4", "Combo 5" }, "Combo 1", function(v)
        local num = tonumber(tostring(v):match("%d+")) or 1
        MacroEngine.ActiveSlot = math.clamp(num, 1, 5)
        MacroEngine.Blocks = MacroEngine.Slots[MacroEngine.ActiveSlot].Blocks
        if RefreshMacroUI then RefreshMacroUI() end
    end, "MacroActiveSlotName")

    AddButton(ctrlCard, "Run / Stop Combo Now", function()
        if not MacroEngine.Enabled then
            MacroEngine.toggle(true)
            if setMacroEnabledUI then setMacroEnabledUI(true) end
        end
        MacroEngine.executeCombo()
    end)

    local WEAPON_CHOICES = { "Melee", "Sword", "Fruit", "Gun", "None" }
    local SKILL_CHOICES = { "Z", "X", "C", "V", "F", "Q", "E", "R", "T", "Jump", "None" }
    local MODE_CHOICES = { "Tap", "Hold" }

    local blockSetters = {}

    for bIdx = 1, 10 do
        local bCard = CreateCard(page, "Block " .. bIdx .. " (1-10)")
        local blk = MacroEngine.Slots[1].Blocks[bIdx]

        local _, setBEn = AddToggle(bCard, "Active", "Execute Block " .. bIdx, blk.Enabled, function(s)
            local slot = MacroEngine.Slots[MacroEngine.ActiveSlot]
            if slot and slot.Blocks[bIdx] then
                slot.Blocks[bIdx].Enabled = s
            end
        end)

        local _, setBWpn = AddDropdown(bCard, "Weapon", WEAPON_CHOICES, blk.Weapon, function(v)
            local slot = MacroEngine.Slots[MacroEngine.ActiveSlot]
            if slot and slot.Blocks[bIdx] then
                slot.Blocks[bIdx].Weapon = v
            end
        end)

        local _, setBSkl = AddDropdown(bCard, "Skill", SKILL_CHOICES, blk.Skill, function(v)
            local slot = MacroEngine.Slots[MacroEngine.ActiveSlot]
            if slot and slot.Blocks[bIdx] then
                slot.Blocks[bIdx].Skill = v
            end
        end)

        local _, setBMode = AddDropdown(bCard, "Mode", MODE_CHOICES, blk.Mode, function(v)
            local slot = MacroEngine.Slots[MacroEngine.ActiveSlot]
            if slot and slot.Blocks[bIdx] then
                slot.Blocks[bIdx].Mode = v
            end
        end)

        local _, setBHold = AddNumberBox(bCard, "Hold Time (s)", 0, 30, blk.Hold or 0.05, 2, function(v)
            local slot = MacroEngine.Slots[MacroEngine.ActiveSlot]
            if slot and slot.Blocks[bIdx] then
                slot.Blocks[bIdx].Hold = v
            end
        end)

        local _, setBDelay = AddNumberBox(bCard, "Delay After (s)", 0, 30, blk.Delay or 0.20, 2, function(v)
            local slot = MacroEngine.Slots[MacroEngine.ActiveSlot]
            if slot and slot.Blocks[bIdx] then
                slot.Blocks[bIdx].Delay = v
            end
        end)

        local _, setBJumps = AddNumberBox(bCard, "Jumps After", 0, 50, blk.Jumps or 0, 0, function(v)
            local slot = MacroEngine.Slots[MacroEngine.ActiveSlot]
            if slot and slot.Blocks[bIdx] then
                slot.Blocks[bIdx].Jumps = v
            end
        end)

        blockSetters[bIdx] = {
            setEn = setBEn,
            setWpn = setBWpn,
            setSkl = setBSkl,
            setMode = setBMode,
            setHold = setBHold,
            setDelay = setBDelay,
            setJumps = setBJumps,
        }
    end

    RefreshMacroUI = function()
        local sIdx = math.clamp(tonumber(MacroEngine.ActiveSlot) or 1, 1, 5)
        local slot = MacroEngine.Slots[sIdx]
        if not slot then return end
        if setSlotDropUI then setSlotDropUI("Combo " .. sIdx) end
        for i = 1, 10 do
            local blk = slot.Blocks[i]
            local st = blockSetters[i]
            if blk and st then
                if st.setEn then st.setEn(blk.Enabled == true) end
                if st.setWpn then st.setWpn(blk.Weapon or "Melee") end
                if st.setSkl then st.setSkl(blk.Skill or "Z") end
                if st.setMode then st.setMode(blk.Mode or "Tap") end
                if st.setHold then st.setHold(tonumber(blk.Hold) or 0.05) end
                if st.setDelay then st.setDelay(tonumber(blk.Delay) or 0.20) end
                if st.setJumps then st.setJumps(tonumber(blk.Jumps) or 0) end
            end
        end
    end
end

-- 5. SORU TAB
do
    local page = Pages.Soru
    local soruCard = CreateCard(page, "Soru / Flashstep")
    AddToggle(soruCard, "Infinite Soru", "Zero flashstep cooldown", false, function(s)
        SoruController.setInfinite(s)
    end, "SoruInfinite")
    AddToggle(soruCard, "Soru Aimbot", "Aim mouse at target during Soru", false, function(s)
        SoruController.setAimbot(s)
    end, "SoruAimbot")
    AddToggle(soruCard, "Post-Soru Skill [R]", "Trigger skill after flashstep or R", false, function(s)
        SoruController.setSkillCombo(s)
    end, "SoruCombo")
    AddDropdown(soruCard, "Combo Weapon", { "Fruit", "Melee", "Sword", "Gun" }, "Fruit", function(v)
        SoruController.SkillWeapon = v
    end, "SoruWeapon")
    AddDropdown(soruCard, "Combo Key", { "Z", "X", "C", "V", "F", "Q", "E", "R" }, "Z", function(v)
        SoruController.SkillKey = v
    end, "SoruKey")
    AddNumberBox(soruCard, "Combo Delay (s)", 0, 10, 0.25, 2, function(v)
        SoruController.SkillDelay = v
    end, "SoruDelay")
end

-- 6. VISUALS / ESP TAB
do
    local page = Pages.Esp
    local espCard = CreateCard(page, "PvP ESP")
    AddToggle(espCard, "Enable PvP ESP", "Show player ESP overlay", false, function(s)
        ESPModule.toggle(s)
    end, "PvPESP")
    AddDropdown(espCard, "ESP Style", { "2D Boxes", "Overhead Billboard" }, "2D Boxes", function(v)
        ESPModule.Style = v
    end, "ESPStyle")
    AddToggle(espCard, "Boxes", "2D bounding box", true, function(s) ESPModule.Boxes = s end, "ESPBoxes")
    AddToggle(espCard, "Names & Level", "Display name and level", true, function(s) ESPModule.Names = s; ESPModule.Level = s end, "ESPNames")
    AddToggle(espCard, "Health Bar", "Show health percentage", true, function(s) ESPModule.Health = s end, "ESPHealth")
    AddToggle(espCard, "Distance & Tool", "Show studs and held tool", true, function(s) ESPModule.Distance = s; ESPModule.Tool = s end, "ESPDistance")
    AddToggle(espCard, "Chams", "Highlight player characters", false, function(s) ESPModule.Chams = s end, "ESPChams")
    AddToggle(espCard, "ESP Tracers", "Lines from bottom of screen", false, function(s) ESPModule.Tracers = s end, "ESPTracers")
end

-- 7. WIDGETS & MOVEMENT TAB
do
    local page = Pages.Widgets
    local moveCard = CreateCard(page, "Movement")
    AddToggle(moveCard, "Custom WalkSpeed", "Override movement speed", false, function(s)
        MovementEngine.SetWalkSpeed(s, MovementEngine.WalkSpeedValue)
    end, "WalkSpeed")
    AddSlider(moveCard, "WalkSpeed Value", 16, 400, 150, 0, function(v)
        MovementEngine.SetWalkSpeedValue(v)
    end, "WalkSpeedVal")
    AddToggle(moveCard, "Dash Length", "Extend dash distance", false, function(s)
        MovementEngine.SetDashLength(s, MovementEngine.DashLengthValue)
    end, "DashLength")
    AddSlider(moveCard, "Dash Distance", 1, 120, 30, 0, function(v)
        MovementEngine.SetDashDistance(v)
    end, "DashDistVal")
    AddToggle(moveCard, "Super Jump Widget", "Show floating Super Jump button", false, function(s)
        MovementEngine.SetSuperJump(s, MovementEngine.SuperJumpPower)
    end, "SuperJumpWidget")
    AddSlider(moveCard, "Super Jump Power", 50, 500, 216, 0, function(v)
        MovementEngine.SetSuperJumpPower(v)
    end, "SuperJumpPowerVal")
    AddToggle(moveCard, "Infinite Jump", "Jump mid-air freely", false, function(s)
        MovementEngine.SetInfiniteJump(s)
    end, "InfiniteJump")
    AddToggle(moveCard, "Noclip", "Walk through solid parts", false, function(s)
        MovementEngine.SetNoclip(s)
    end, "Noclip")
    AddToggle(moveCard, "Walk On Water", "Platform support on water", false, function(s)
        MovementEngine.SetWalkOnWater(s)
    end, "WalkOnWater")
    AddToggle(moveCard, "Anti Lava", "Disable lava/hazard touch", false, function(s)
        MovementEngine.SetAntiLava(s)
    end, "AntiLava")
    AddToggle(moveCard, "Fly", "Camera-relative flight", false, function(s)
        MovementEngine.SetFly(s, MovementEngine.FlySpeed)
    end, "Fly")
    AddSlider(moveCard, "Fly Speed", 20, 250, 70, 0, function(v)
        MovementEngine.SetFlySpeed(v)
    end, "FlySpeedVal")

    local wCard = CreateCard(page, "Floating Widgets")
    AddToggle(wCard, "Camlock Widget", "Floating Camlock button", false, function(s)
        ExtraWidgetsModule.SetCamlockWidgetVisible(s)
    end, "CamlockWidget")
    AddToggle(wCard, "Dragon M1 Widget", "Floating Dragon M1 toggle", false, function(s)
        ExtraWidgetsModule.SetDragonM1WidgetVisible(s)
    end, "DragonM1Widget")
    AddToggle(wCard, "Sanguine Boost Widget", "Floating Boost button", false, function(s)
        _G.DarlingX_SanguineBoost = s
        ExtraWidgetsModule.SetSanguineWidgetVisible(s)
    end, "SanguineWidget")
end

-- 8. CLIENT TWEAKS TAB
do
    local page = Pages.Config
    local perfCard = CreateCard(page, "Performance & Client Tweaks")
    AddToggle(perfCard, "FPS Boost / FFlags", "Lower shadows & particles for FPS", false, function(s)
        ClientTweaks.SetFFlags1(s)
    end, "FFlagsBoost")
    AddToggle(perfCard, "Disable Idle/Walk Anims", "Keep combat animations active", false, function(s)
        ClientTweaks.SetNoAnimations(s)
    end, "NoAnimations")
    AddToggle(perfCard, "No Camera Shake", "Zero humanoid camera offset", false, function(s)
        ClientTweaks.SetNoCameraShake(s)
    end, "NoCameraShake")
    AddToggle(perfCard, "Mute Background Music", "Silence ambient/music sounds", false, function(s)
        ClientTweaks.SetMuteBackgroundMusic(s)
    end, "MuteMusic")
    AddToggle(perfCard, "FPS & Ping Counter", "Top-left performance overlay", false, function(s)
        SetFPSPingVisible(s)
    end, "FPSCounter")
    AddButton(perfCard, "Rejoin Server", function()
        RejoinServer()
    end)
end

-- 9. AUTO SAVE TAB (SAVES & RESTORES FULL SCRIPT SETTINGS + ALL MACRO SLOTS)
local SaveSettingsToFile, LoadSettingsFromFile = nil, nil
local CustomWallpaperIdValue = ""
do
    local page = Pages.AutoSave
    local saveCard = CreateCard(page, "Config Persistence")
    local autoSaveEnabled = true

    local function getSaveFileName()
        local uid = (lp and lp.UserId) and tostring(lp.UserId) or "default"
        return "MMHub_FullConfig_" .. uid .. ".json"
    end

    local function collectState()
        local slotsCopy = {}
        for s = 1, 5 do
            local slot = MacroEngine.Slots[s]
            local blocksCopy = {}
            for b = 1, 10 do
                local blk = slot and slot.Blocks and slot.Blocks[b]
                blocksCopy[b] = {
                    Enabled = blk and (blk.Enabled == true) or false,
                    Weapon  = blk and blk.Weapon or "Melee",
                    Skill   = blk and blk.Skill or "Z",
                    Mode    = blk and blk.Mode or "Tap",
                    Hold    = blk and tonumber(blk.Hold) or 0.05,
                    Delay   = blk and tonumber(blk.Delay) or 0.20,
                    Jumps   = blk and tonumber(blk.Jumps) or 0,
                }
            end
            slotsCopy[s] = {
                Name = slot and slot.Name or ("Combo " .. s),
                Blocks = blocksCopy,
            }
        end

        return {
            Theme = CurrentThemeName,
            Font = CurrentFontName,
            RainbowSpeed = RainbowSpeed,
            WallpaperIdx = currentBgIdx,
            CustomWallpaperId = CustomWallpaperIdValue,
            LiveWallpaperMode = LiveWallpaperMode,
            LiveWallpaperSpeed = LiveWallpaperSpeed,
            RainEnabled = RainEnabled,
            MaxRainDrops = MaxRainDrops,

            -- Aimbot
            PlayerAimbot = AimbotCore.PlayerAimEnabled == true,
            NPCAimbot = AimbotCore.NPCAimEnabled == true,
            TeamCheck = AimbotCore.TeamCheck == true,
            AimHitbox = AimbotCore.TargetHitbox,
            AimMode = AimbotCore.AimMode,
            AimPriority = AimbotCore.TargetPriority,
            AimMaxRange = AimbotCore.MaxRange,
            AimPrediction = AimbotCore.PredictionEnabled == true,
            AimPredAmount = AimbotCore.PredictionAmount,
            FOVRing = AimbotCore.FOV.Visible == true,
            FOVRadius = AimbotCore.FOV.Radius,
            FOVMode = AimbotCore.FOV.Mode,
            TargetTracers = AimbotCore.Tracers.Visible == true,

            -- PvP
            FastAttack = FastAttackEngine.Enabled == true,
            FastAttackCooldown = FastAttackEngine.Cooldown,
            FastAttackRange = FastAttackEngine.Range,
            DragonGunM1 = _G.G_DragonGunM1 == true,
            DragonGunKeybind = _G.DarlingX_DragonM1Enabled == true,
            DragonShots = _G.G_ShotsPerFrame,
            DragonRange = _G.G_MaxDistance,

            -- Soru
            SoruInfinite = SoruController.InfiniteEnabled == true,
            SoruAimbot = SoruController.AimbotEnabled == true,
            SoruCombo = SoruController.SkillComboEnabled == true,
            SoruWeapon = SoruController.SkillWeapon,
            SoruKey = SoruController.SkillKey,
            SoruDelay = SoruController.SkillDelay,

            -- ESP
            PvPESP = ESPModule.Enabled == true,
            ESPStyle = ESPModule.Style,
            ESPBoxes = ESPModule.Boxes == true,
            ESPNames = ESPModule.Names == true,
            ESPHealth = ESPModule.Health == true,
            ESPDistance = ESPModule.Distance == true,
            ESPChams = ESPModule.Chams == true,
            ESPTracers = ESPModule.Tracers == true,

            -- Movement & Widgets
            WalkSpeed = MovementEngine.WalkSpeedEnabled == true,
            WalkSpeedVal = MovementEngine.WalkSpeedValue,
            DashLength = MovementEngine.DashLengthEnabled == true,
            DashDistVal = MovementEngine.DashLengthValue,
            SuperJumpWidget = MovementEngine.SuperJumpEnabled == true,
            SuperJumpPowerVal = MovementEngine.SuperJumpPower,
            InfiniteJump = MovementEngine.InfiniteJumpEnabled == true,
            Noclip = MovementEngine.NoclipEnabled == true,
            WalkOnWater = MovementEngine.WalkOnWaterEnabled == true,
            AntiLava = MovementEngine.AntiLavaEnabled == true,
            Fly = MovementEngine.FlyEnabled == true,
            FlySpeedVal = MovementEngine.FlySpeed,
            CamlockWidget = _G.DarlingX_CamlockWidgetVisible == true,
            DragonM1Widget = _G.DarlingX_DragonM1WidgetVisible == true,
            SanguineWidget = _G.DarlingX_SanguineBoost == true,

            -- Client Tweaks
            FFlagsBoost = ClientTweaks.FFlags1Enabled == true,
            NoAnimations = ClientTweaks.NoAnimEnabled == true,
            NoCameraShake = ClientTweaks.NoCameraShakeEnabled == true,
            MuteMusic = ClientTweaks.MuteBackgroundMusicEnabled == true,
            FPSCounter = _G.MMHub_ShowFPS == true,

            -- Macro
            MacroEnabled = MacroEngine.Enabled == true,
            MacroActiveSlot = MacroEngine.ActiveSlot,
            MacroLoop = MacroEngine.Loop == true,
            MacroMobileBtn = MacroEngine.ShowMobileButton == true,
            MacroSlots = slotsCopy,
        }
    end

    local function applyState(data)
        if type(data) ~= "table" then return end
        suspendSave = true
        pcall(function()
            if type(data.RainbowSpeed) == "number" then
                RainbowSpeed = data.RainbowSpeed
                SetSyncedValue("RainbowSpeed", RainbowSpeed, false)
            end
            if data.Font then
                ApplyFont(data.Font)
                SetSyncedValue("FontFamily", data.Font, false)
            end
            if data.Theme then
                ApplyTheme(data.Theme)
                SetSyncedValue("AccentTheme", data.Theme, false)
            end

            if type(data.CustomWallpaperId) == "string" and data.CustomWallpaperId ~= "" then
                CustomWallpaperIdValue = data.CustomWallpaperId
                SetSyncedValue("CustomWallpaperInput", CustomWallpaperIdValue, false)
                WallpaperImage.Image = "rbxassetid://" .. CustomWallpaperIdValue
                WallpaperImage.ImageTransparency = 0
            elseif type(data.WallpaperIdx) == "number" then
                currentBgIdx = math.clamp(data.WallpaperIdx, 1, #WALLPAPERS)
                local wp = WALLPAPERS[currentBgIdx]
                if wp then
                    SetSyncedValue("WallpaperDropdown", wp.name, false)
                    local asset = ResolveWallpaperAsset(wp)
                    if asset and asset ~= "" then
                        WallpaperImage.Image = asset
                        WallpaperImage.ImageTransparency = 0
                    else
                        WallpaperImage.Image = ""
                        WallpaperImage.ImageTransparency = 1
                    end
                end
            end

            if type(data.LiveWallpaperMode) == "string" then
                LiveWallpaperMode = data.LiveWallpaperMode
                SetSyncedValue("LiveWallpaperMode", LiveWallpaperMode, false)
            end
            if type(data.LiveWallpaperSpeed) == "number" then
                LiveWallpaperSpeed = data.LiveWallpaperSpeed
                SetSyncedValue("LiveWallpaperSpeed", LiveWallpaperSpeed, false)
            end
            if type(data.MaxRainDrops) == "number" then
                MaxRainDrops = math.clamp(data.MaxRainDrops, 1, RainPoolCapacity)
                SetSyncedValue("RainDrops", MaxRainDrops, false)
            end
            if type(data.RainEnabled) == "boolean" then
                RainEnabled = data.RainEnabled
                SetSyncedToggleState("RainEnabled", RainEnabled, false)
            end

            -- Restore Aimbot
            if type(data.AimHitbox) == "string" then PlayerAimbotModule.setHitbox(data.AimHitbox); SetSyncedValue("AimHitbox", data.AimHitbox, false) end
            if type(data.AimMode) == "string" then PlayerAimbotModule.setAimMode(data.AimMode); SetSyncedValue("AimMode", data.AimMode, false) end
            if type(data.AimPriority) == "string" then PlayerAimbotModule.setPriority(data.AimPriority); SetSyncedValue("AimPriority", data.AimPriority, false) end
            if type(data.AimMaxRange) == "number" then PlayerAimbotModule.setMaxRange(data.AimMaxRange); NPCAimbotModule.setMaxRange(data.AimMaxRange); SetSyncedValue("AimMaxRange", data.AimMaxRange, false) end
            if type(data.AimPredAmount) == "number" then AimbotCore.PredictionAmount = data.AimPredAmount; SetSyncedValue("AimPredAmount", data.AimPredAmount, false) end
            if type(data.AimPrediction) == "boolean" then AimbotCore.PredictionEnabled = data.AimPrediction; SetSyncedToggleState("AimPrediction", data.AimPrediction, false) end
            if type(data.TeamCheck) == "boolean" then PlayerAimbotModule.setTeamCheck(data.TeamCheck); SetSyncedToggleState("TeamCheck", data.TeamCheck, false) end
            if type(data.PlayerAimbot) == "boolean" then SetSyncedToggleState("PlayerAimbot", data.PlayerAimbot, true) end
            if type(data.NPCAimbot) == "boolean" then SetSyncedToggleState("NPCAimbot", data.NPCAimbot, true) end
            if type(data.FOVRadius) == "number" then FOVModule.setRadius(data.FOVRadius); SetSyncedValue("FOVRadius", data.FOVRadius, false) end
            if type(data.FOVMode) == "string" then FOVModule.setMode(data.FOVMode); SetSyncedValue("FOVMode", data.FOVMode, false) end
            if type(data.FOVRing) == "boolean" then SetSyncedToggleState("FOVRing", data.FOVRing, true) end
            if type(data.TargetTracers) == "boolean" then SetSyncedToggleState("TargetTracers", data.TargetTracers, true) end

            -- Restore PvP
            if type(data.FastAttackCooldown) == "number" then FastAttackEngine.Cooldown = data.FastAttackCooldown; SetSyncedValue("FastAttackCooldown", data.FastAttackCooldown, false) end
            if type(data.FastAttackRange) == "number" then FastAttackEngine.Range = data.FastAttackRange; FastAttackModule.Distance = data.FastAttackRange; SetSyncedValue("FastAttackRange", data.FastAttackRange, false) end
            if type(data.FastAttack) == "boolean" then SetSyncedToggleState("FastAttack", data.FastAttack, true) end
            if type(data.DragonShots) == "number" then _G.G_ShotsPerFrame = data.DragonShots; SetSyncedValue("DragonShots", data.DragonShots, false) end
            if type(data.DragonRange) == "number" then _G.G_MaxDistance = data.DragonRange; SetSyncedValue("DragonRange", data.DragonRange, false) end
            if type(data.DragonGunKeybind) == "boolean" then SetSyncedToggleState("DragonGunKeybind", data.DragonGunKeybind, true) end
            if type(data.DragonGunM1) == "boolean" then SetSyncedToggleState("DragonGunM1", data.DragonGunM1, true) end

            -- Restore Soru
            if type(data.SoruWeapon) == "string" then SoruController.SkillWeapon = data.SoruWeapon; SetSyncedValue("SoruWeapon", data.SoruWeapon, false) end
            if type(data.SoruKey) == "string" then SoruController.SkillKey = data.SoruKey; SetSyncedValue("SoruKey", data.SoruKey, false) end
            if type(data.SoruDelay) == "number" then SoruController.SkillDelay = data.SoruDelay; SetSyncedValue("SoruDelay", data.SoruDelay, false) end
            if type(data.SoruInfinite) == "boolean" then SetSyncedToggleState("SoruInfinite", data.SoruInfinite, true) end
            if type(data.SoruAimbot) == "boolean" then SetSyncedToggleState("SoruAimbot", data.SoruAimbot, true) end
            if type(data.SoruCombo) == "boolean" then SetSyncedToggleState("SoruCombo", data.SoruCombo, true) end

            -- Restore ESP
            if type(data.ESPStyle) == "string" then ESPModule.Style = data.ESPStyle; SetSyncedValue("ESPStyle", data.ESPStyle, false) end
            if type(data.ESPBoxes) == "boolean" then ESPModule.Boxes = data.ESPBoxes; SetSyncedToggleState("ESPBoxes", data.ESPBoxes, false) end
            if type(data.ESPNames) == "boolean" then ESPModule.Names = data.ESPNames; ESPModule.Level = data.ESPNames; SetSyncedToggleState("ESPNames", data.ESPNames, false) end
            if type(data.ESPHealth) == "boolean" then ESPModule.Health = data.ESPHealth; SetSyncedToggleState("ESPHealth", data.ESPHealth, false) end
            if type(data.ESPDistance) == "boolean" then ESPModule.Distance = data.ESPDistance; ESPModule.Tool = data.ESPDistance; SetSyncedToggleState("ESPDistance", data.ESPDistance, false) end
            if type(data.ESPChams) == "boolean" then ESPModule.Chams = data.ESPChams; SetSyncedToggleState("ESPChams", data.ESPChams, false) end
            if type(data.ESPTracers) == "boolean" then ESPModule.Tracers = data.ESPTracers; SetSyncedToggleState("ESPTracers", data.ESPTracers, false) end
            if type(data.PvPESP) == "boolean" then SetSyncedToggleState("PvPESP", data.PvPESP, true) end

            -- Restore Movement & Widgets
            if type(data.WalkSpeedVal) == "number" then MovementEngine.SetWalkSpeedValue(data.WalkSpeedVal); SetSyncedValue("WalkSpeedVal", data.WalkSpeedVal, false) end
            if type(data.WalkSpeed) == "boolean" then SetSyncedToggleState("WalkSpeed", data.WalkSpeed, true) end
            if type(data.DashDistVal) == "number" then MovementEngine.SetDashDistance(data.DashDistVal); SetSyncedValue("DashDistVal", data.DashDistVal, false) end
            if type(data.DashLength) == "boolean" then SetSyncedToggleState("DashLength", data.DashLength, true) end
            if type(data.SuperJumpPowerVal) == "number" then MovementEngine.SetSuperJumpPower(data.SuperJumpPowerVal); SetSyncedValue("SuperJumpPowerVal", data.SuperJumpPowerVal, false) end
            if type(data.SuperJumpWidget) == "boolean" then SetSyncedToggleState("SuperJumpWidget", data.SuperJumpWidget, true) end
            if type(data.InfiniteJump) == "boolean" then SetSyncedToggleState("InfiniteJump", data.InfiniteJump, true) end
            if type(data.Noclip) == "boolean" then SetSyncedToggleState("Noclip", data.Noclip, true) end
            if type(data.WalkOnWater) == "boolean" then SetSyncedToggleState("WalkOnWater", data.WalkOnWater, true) end
            if type(data.AntiLava) == "boolean" then SetSyncedToggleState("AntiLava", data.AntiLava, true) end
            if type(data.FlySpeedVal) == "number" then MovementEngine.SetFlySpeed(data.FlySpeedVal); SetSyncedValue("FlySpeedVal", data.FlySpeedVal, false) end
            if type(data.Fly) == "boolean" then SetSyncedToggleState("Fly", data.Fly, true) end
            if type(data.CamlockWidget) == "boolean" then SetSyncedToggleState("CamlockWidget", data.CamlockWidget, true) end
            if type(data.DragonM1Widget) == "boolean" then SetSyncedToggleState("DragonM1Widget", data.DragonM1Widget, true) end
            if type(data.SanguineWidget) == "boolean" then SetSyncedToggleState("SanguineWidget", data.SanguineWidget, true) end

            -- Restore Client Tweaks
            if type(data.FFlagsBoost) == "boolean" then SetSyncedToggleState("FFlagsBoost", data.FFlagsBoost, true) end
            if type(data.NoAnimations) == "boolean" then SetSyncedToggleState("NoAnimations", data.NoAnimations, true) end
            if type(data.NoCameraShake) == "boolean" then SetSyncedToggleState("NoCameraShake", data.NoCameraShake, true) end
            if type(data.MuteMusic) == "boolean" then SetSyncedToggleState("MuteMusic", data.MuteMusic, true) end
            if type(data.FPSCounter) == "boolean" then SetSyncedToggleState("FPSCounter", data.FPSCounter, true) end

            -- Restore Macro Slots & Controls
            if type(data.MacroSlots) == "table" then
                for s = 1, 5 do
                    local savedSlot = data.MacroSlots[s]
                    if type(savedSlot) == "table" and type(savedSlot.Blocks) == "table" then
                        MacroEngine.Slots[s] = MacroEngine.Slots[s] or { Name = "Combo " .. s, Blocks = {} }
                        for b = 1, 10 do
                            local sb = savedSlot.Blocks[b]
                            if type(sb) == "table" then
                                MacroEngine.Slots[s].Blocks[b] = {
                                    Enabled = (sb.Enabled == true),
                                    Weapon  = tostring(sb.Weapon or "Melee"),
                                    Skill   = tostring(sb.Skill or "Z"),
                                    Mode    = (tostring(sb.Mode) == "Hold") and "Hold" or "Tap",
                                    Hold    = math.max(0, tonumber(sb.Hold) or 0.05),
                                    Delay   = math.max(0, tonumber(sb.Delay) or 0.20),
                                    Jumps   = math.max(0, math.floor(tonumber(sb.Jumps) or 0)),
                                }
                            end
                        end
                    end
                end
            end
            if type(data.MacroActiveSlot) == "number" then
                MacroEngine.ActiveSlot = math.clamp(math.floor(data.MacroActiveSlot), 1, 5)
                MacroEngine.Blocks = MacroEngine.Slots[MacroEngine.ActiveSlot].Blocks
            end
            if type(data.MacroLoop) == "boolean" then
                MacroEngine.Loop = data.MacroLoop
                MacroEngine.LoopMode = data.MacroLoop
                SetSyncedToggleState("MacroLoop", data.MacroLoop, false)
            end
            if type(data.MacroEnabled) == "boolean" then
                MacroEngine.toggle(data.MacroEnabled)
                SetSyncedToggleState("MacroEnabled", data.MacroEnabled, false)
            end
            if type(data.MacroMobileBtn) == "boolean" then
                MacroEngine.ensureMobileButton(data.MacroMobileBtn)
                SetSyncedToggleState("MacroMobileBtn", data.MacroMobileBtn, false)
            end
            if RefreshMacroUI then RefreshMacroUI() end
        end)
        suspendSave = false
    end

    SaveSettingsToFile = function()
        if not autoSaveEnabled or suspendSave or not exWriteFile then return end
        pcall(function()
            exWriteFile(getSaveFileName(), HttpService:JSONEncode(collectState()))
        end)
    end

    LoadSettingsFromFile = function()
        if not exIsFile or not exReadFile then return false end
        local fileName = getSaveFileName()
        local okEx, exists = pcall(exIsFile, fileName)
        if not okEx or not exists then return false end
        local okRead, raw = pcall(exReadFile, fileName)
        if not okRead or type(raw) ~= "string" or #raw < 2 then return false end
        local okDec, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
        if okDec and type(decoded) == "table" then
            applyState(decoded)
            return true
        end
        return false
    end

    TriggerAutoSave = function()
        if autoSaveEnabled and not suspendSave then
            task.defer(SaveSettingsToFile)
        end
    end

    AddToggle(saveCard, "Auto Save All Settings", "Automatically save changes on edit", true, function(s)
        autoSaveEnabled = s
        if s and SaveSettingsToFile then SaveSettingsToFile() end
    end, "AutoSaveEnabled")

    AddButton(saveCard, "Save Now", function()
        if SaveSettingsToFile then
            SaveSettingsToFile()
            Notify("Auto Save", "All script settings & macros saved.")
        end
    end)

    AddButton(saveCard, "Load Saved Config", function()
        if LoadSettingsFromFile and LoadSettingsFromFile() then
            Notify("Auto Save", "Saved settings & macros loaded.")
        else
            Notify("Auto Save", "No saved config found.")
        end
    end)
end

-- 10. THEMES & WALLPAPERS TAB
do
    local page = Pages.Themes
    local themeCard = CreateCard(page, "Accent & Typography")
    AddDropdown(themeCard, "Accent Theme", THEME_ORDER, CurrentThemeName, function(v)
        ApplyTheme(v)
    end, "AccentTheme")
    AddSlider(themeCard, "Rainbow Speed", 0.1, 2.0, RainbowSpeed, 1, function(v)
        RainbowSpeed = v
    end, "RainbowSpeed")
    AddDropdown(themeCard, "Font Family", FONT_ORDER, CurrentFontName, function(v)
        ApplyFont(v)
    end, "FontFamily")
    AddButton(themeCard, "Reset Theme to Cyan", function()
        ResetTheme()
    end)

    local wpCard = CreateCard(page, "Wallpapers & Motion")
    local wpNames = {}
    for _, wp in ipairs(WALLPAPERS) do table.insert(wpNames, wp.name) end

    local function applyWallpaperByIndex(idx)
        currentBgIdx = math.clamp(idx or 1, 1, #WALLPAPERS)
        CustomWallpaperIdValue = ""
        local wp = WALLPAPERS[currentBgIdx]
        local asset = ResolveWallpaperAsset(wp)
        if asset and asset ~= "" then
            WallpaperImage.Image = asset
            WallpaperImage.ImageTransparency = 0
        else
            WallpaperImage.Image = ""
            WallpaperImage.ImageTransparency = 1
        end
        if TriggerAutoSave then TriggerAutoSave() end
    end

    AddDropdown(wpCard, "Wallpaper", wpNames, WALLPAPERS[currentBgIdx].name, function(v)
        for i, wp in ipairs(WALLPAPERS) do
            if wp.name == v then
                applyWallpaperByIndex(i)
                break
            end
        end
    end, "WallpaperDropdown")
    AddInput(wpCard, "Custom rbxassetid:// or number", "", function(txt)
        local digits = tostring(txt or ""):match("%d+")
        if digits and #digits > 0 then
            CustomWallpaperIdValue = digits
            WallpaperImage.Image = "rbxassetid://" .. digits
            WallpaperImage.ImageTransparency = 0
        end
    end, "CustomWallpaperInput")
    AddDropdown(wpCard, "Live Motion", { "Drift", "Pulse", "Cyber Grid", "Static" }, LiveWallpaperMode, function(v)
        LiveWallpaperMode = v
    end, "LiveWallpaperMode")
    AddSlider(wpCard, "Motion Speed", 0.2, 3.0, LiveWallpaperSpeed, 1, function(v)
        LiveWallpaperSpeed = v
    end, "LiveWallpaperSpeed")
    AddToggle(wpCard, "Rain Effect", "Animated glass rain drops", RainEnabled, function(s)
        RainEnabled = s
        if s and Main.Visible then StartRainAnimation() else StopRainAnimation() end
    end, "RainEnabled")
    AddSlider(wpCard, "Rain Drops", 1, RainPoolCapacity, MaxRainDrops, 0, function(v)
        MaxRainDrops = v
    end, "RainDrops")
end

-- ============================================================
-- INITIALIZE & AUTO-LOAD SAVED CONFIG ON REJOIN
-- ============================================================
pcall(function()
    if LoadSettingsFromFile then LoadSettingsFromFile() end
end)

if RefreshMacroUI then
    pcall(RefreshMacroUI)
end

SelectTabById("Home")
uiReadyToOpen = true
triggerUIOpen()

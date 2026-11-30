--!nocheck
--[[
    ETHEREAL HUB | Modern Glass UI + Live Wallpapers + Aimbot + ESP + Client Tweaks + Soru + Movement + Widgets + Auto Save + Smart Macro + Auto Buso + Auto Ken + Auto V3 + Auto V4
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
local ContentProvider = game:GetService("ContentProvider")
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
                    warn("[ETHEREAL HUB] Callback error: " .. tostring(err))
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
            if old.Name:find("EtherealHub") or old.Name:find("ETHEREAL_HUB") or old.Name:find("MMHub") or old.Name:find("M_M_HUB") or old.Name:find("DarlingX")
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

local function FormatNumber(n)
    if not n or type(n) ~= "number" then return tostring(n or "--") end
    if n >= 1000000000 then
        return string.format("%.2fB", n / 1000000000)
    elseif n >= 1000000 then
        return string.format("%.1fM", n / 1000000)
    elseif n >= 1000 then
        return string.format("%.1fK", n / 1000)
    else
        return tostring(math.floor(n))
    end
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

function ClientTweaks.ApplyFastFFlags()
    ClientTweaks.SetFFlags1(true)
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
-- HAKI CONTROLLER MODULE (AUTO BUSO | AUTO KEN | AUTO V3 | AUTO V4)
-- ============================================================
local HakiController = (function()
    local Controller = {
        AutoBusoEnabled = false,
        AutoKenEnabled = false,
        AutoV3Enabled = false,
        AutoV4Enabled = false,

        _combatThread = nil,
        _lastBusoAttempt = 0,
        _lastKenAttempt = 0,
        _lastV3Attempt = 0,
        _lastV4Attempt = 0,
        _commE = nil,
        _commF = nil,
    }

    local function getRemotesFolder()
        local rem = ReplicatedStorage:FindFirstChild("Remotes")
        if not rem and ReplicatedStorage.Parent then
            pcall(function()
                rem = ReplicatedStorage:WaitForChild("Remotes", 2)
            end)
        end
        return rem
    end

    local function getCommE()
        if Controller._commE and Controller._commE.Parent then
            return Controller._commE
        end
        local rem = getRemotesFolder()
        if rem then
            Controller._commE = rem:FindFirstChild("CommE")
        end
        return Controller._commE
    end

    local function getCommF()
        if Controller._commF and Controller._commF.Parent then
            return Controller._commF
        end
        local rem = getRemotesFolder()
        if rem then
            Controller._commF = rem:FindFirstChild("CommF_") or rem:FindFirstChild("CommF")
        end
        return Controller._commF
    end

    local function pressKeyFallback(keyCode)
        if VirtualInputManager and keyCode then
            pcall(function()
                VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
                task.wait(0.05)
                VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
            end)
        end
    end

    local function fireOrInvokeRemote(remote, args)
        if not remote then return false end
        if remote:IsA("RemoteFunction") then
            return pcall(function()
                remote:InvokeServer(unpack(args))
            end)
        elseif remote:IsA("RemoteEvent") then
            return pcall(function()
                remote:FireServer(unpack(args))
            end)
        end
        return false
    end

    local function isBusoActive(char)
        if not char then return false end
        if char:FindFirstChild("HasBuso")
            or char:GetAttribute("BusoActive") == true
            or char:GetAttribute("HasBuso") == true then
            return true
        end
        return false
    end

    local function triggerBuso(char)
        if isBusoActive(char) then return end
        local now = os.clock()
        if (now - Controller._lastBusoAttempt) < 1.2 then return end
        Controller._lastBusoAttempt = now

        local commF = getCommF()
        if commF and fireOrInvokeRemote(commF, { "Buso" }) then
            return
        end

        local commE = getCommE()
        if commE and fireOrInvokeRemote(commE, { "Buso" }) then
            return
        end

        pressKeyFallback(Enum.KeyCode.J)
    end

    local function isKenActive(char)
        local active = false
        pcall(function()
            if char then
                if char:GetAttribute("KenActive") == true
                    or char:GetAttribute("ObservationActive") == true
                    or char:GetAttribute("HasKen") == true
                    or char:FindFirstChild("HasKen")
                    or char:FindFirstChild("Ken") then
                    active = true
                    return
                end
            end
            local pg = lp and lp:FindFirstChild("PlayerGui")
            local main = pg and pg:FindFirstChild("Main")
            if main then
                local kenGui = main:FindFirstChild("Ken") or main:FindFirstChild("Observation")
                if kenGui and kenGui:IsA("GuiObject") and kenGui.Visible then
                    active = true
                    return
                end
            end
        end)
        return active
    end

    local function triggerKen(char)
        if isKenActive(char) then return end
        local now = os.clock()
        if (now - Controller._lastKenAttempt) < 1.35 then return end
        Controller._lastKenAttempt = now

        local commE = getCommE()
        if commE and fireOrInvokeRemote(commE, { "Ken", true }) then
            return
        end

        pressKeyFallback(Enum.KeyCode.E)
    end

    local function isV3Active(char)
        local active = false
        pcall(function()
            if char then
                if char:GetAttribute("RaceV3Active") == true
                    or char:GetAttribute("V3Active") == true
                    or char:FindFirstChild("RaceV3Active")
                    or char:FindFirstChild("V3Active") then
                    active = true
                end
            end
        end)
        return active
    end

    local function triggerV3(char)
        if isV3Active(char) then return end
        local now = os.clock()
        if (now - Controller._lastV3Attempt) < 2.0 then return end
        Controller._lastV3Attempt = now

        local commE = getCommE()
        if commE then
            if fireOrInvokeRemote(commE, { "ActivateAbility" }) then
                return
            end
            if fireOrInvokeRemote(commE, { "V3" }) then
                return
            end
        end

        pressKeyFallback(Enum.KeyCode.T)
    end

    local function isV4Active(char)
        local active = false
        pcall(function()
            if char then
                if char:GetAttribute("RaceV4Active") == true
                    or char:GetAttribute("V4Active") == true
                    or char:GetAttribute("AwakeningActive") == true
                    or char:FindFirstChild("RaceV4Active")
                    or char:FindFirstChild("V4Active")
                    or char:FindFirstChild("Awakening") then
                    active = true
                end
            end
        end)
        return active
    end

    local function triggerV4(char)
        if isV4Active(char) then return end
        local now = os.clock()
        if (now - Controller._lastV4Attempt) < 2.5 then return end
        Controller._lastV4Attempt = now

        local awk = (lp and lp:FindFirstChild("Backpack") and lp.Backpack:FindFirstChild("Awakening"))
            or (char and char:FindFirstChild("Awakening"))
        local awkRemote = awk and awk:FindFirstChild("RemoteFunction")
        if awkRemote and fireOrInvokeRemote(awkRemote, { true }) then
            return
        end

        local commE = getCommE()
        if commE and fireOrInvokeRemote(commE, { "V4" }) then
            return
        end

        pressKeyFallback(Enum.KeyCode.Y)
    end

    local function checkLoopGating()
        local needLoop = IsScriptRunning and (
            Controller.AutoBusoEnabled
            or Controller.AutoKenEnabled
            or Controller.AutoV3Enabled
            or Controller.AutoV4Enabled
        )

        if needLoop and not Controller._combatThread then
            Controller._combatThread = task.spawn(function()
                while IsScriptRunning and (
                    Controller.AutoBusoEnabled
                    or Controller.AutoKenEnabled
                    or Controller.AutoV3Enabled
                    or Controller.AutoV4Enabled
                ) do
                    pcall(function()
                        local char = lp and lp.Character
                        local hum = char and char:FindFirstChildOfClass("Humanoid")
                        if char and hum and hum.Health > 0 then
                            if Controller.AutoBusoEnabled then
                                triggerBuso(char)
                            end
                            if Controller.AutoKenEnabled then
                                triggerKen(char)
                            end
                            if Controller.AutoV3Enabled then
                                triggerV3(char)
                            end
                            if Controller.AutoV4Enabled then
                                triggerV4(char)
                            end
                        end
                    end)
                    task.wait(1.2)
                end
                Controller._combatThread = nil
            end)
        elseif not needLoop and Controller._combatThread then
            if Controller._combatThread ~= coroutine.running() then
                pcall(task.cancel, Controller._combatThread)
            end
            Controller._combatThread = nil
        end
    end

    function Controller.DebugState()
        local char = lp and lp.Character
        if not char then
            warn("[HakiController] No character")
            return
        end
        print("[HakiController] Attributes:", HttpService:JSONEncode(char:GetAttributes()))
        for _, ch in ipairs(char:GetChildren()) do
            if ch:IsA("ValueBase") or ch:IsA("Folder") or ch:IsA("Configuration") then
                print("[HakiController] Child:", ch.Name, ch.ClassName, ch:IsA("ValueBase") and tostring(ch.Value) or "")
            end
        end
        local bp = lp and lp:FindFirstChild("Backpack")
        local awk = (bp and bp:FindFirstChild("Awakening")) or char:FindFirstChild("Awakening")
        print("[HakiController] Awakening found:", tostring(awk ~= nil), "RemoteFunction:", tostring(awk and awk:FindFirstChild("RemoteFunction") ~= nil))
    end

    function Controller.SetAutoBuso(state)
        Controller.AutoBusoEnabled = (state == true)
        _G.MMHub_AutoBuso = Controller.AutoBusoEnabled
        _G.DarlingX_AutoBuso = Controller.AutoBusoEnabled
        checkLoopGating()
    end

    function Controller.SetAutoKen(state)
        Controller.AutoKenEnabled = (state == true)
        _G.MMHub_AutoKen = Controller.AutoKenEnabled
        checkLoopGating()
    end

    function Controller.SetAutoV3(state)
        Controller.AutoV3Enabled = (state == true)
        _G.MMHub_AutoV3 = Controller.AutoV3Enabled
        _G.DarlingX_AutoV3 = Controller.AutoV3Enabled
        checkLoopGating()
    end

    function Controller.SetAutoV4(state)
        Controller.AutoV4Enabled = (state == true)
        _G.MMHub_AutoV4 = Controller.AutoV4Enabled
        _G.DarlingX_AutoV4 = Controller.AutoV4Enabled
        checkLoopGating()
    end

    function Controller.DisableAll()
        Controller.AutoBusoEnabled = false
        Controller.AutoKenEnabled = false
        Controller.AutoV3Enabled = false
        Controller.AutoV4Enabled = false
        _G.MMHub_AutoBuso = false
        _G.MMHub_AutoKen = false
        _G.MMHub_AutoV3 = false
        _G.MMHub_AutoV4 = false
        _G.DarlingX_AutoBuso = false
        _G.DarlingX_AutoV3 = false
        _G.DarlingX_AutoV4 = false
        checkLoopGating()
    end

    return Controller
end)()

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
        if _G.MMHub_MouseIndexHooked then
            Controller.Hooked = true
            return
        end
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
            _G.MMHub_MouseIndexHooked = true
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
            holdDuration = math.clamp(tonumber(block.Hold) or 0.25, 0.045, 5)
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
        local jumps = math.clamp(math.floor(tonumber(count) or 0), 0, 10)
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
        local holdVal = math.clamp(tonumber(block.Hold) or 0.05, 0, 5)
        local delayVal = math.clamp(tonumber(block.Delay) or 0.20, 0, 5)
        local jumpsVal = math.clamp(math.floor(tonumber(block.Jumps) or 0), 0, 10)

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
        if hold ~= nil then b.Hold = math.clamp(tonumber(hold) or 0, 0, 5) end
        if jumps ~= nil then b.Jumps = math.clamp(math.floor(tonumber(jumps) or 0), 0, 10) end
        if delay ~= nil then b.Delay = math.clamp(tonumber(delay) or 0, 0, 5) end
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
-- FAST ATTACK ENGINE (UI LOOP + MODULES/PVP/FAST_ATTACK.LUA)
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

-- Module variant matching fast_attack.lua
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
            if not (RegisterAttack and RegisterHit) then
                for _, v in ipairs(ReplicatedStorage:GetDescendants()) do
                    if v:IsA("RemoteEvent") then
                        if v.Name == "RE/RegisterHit" or v.Name == "RegisterHit" then
                            RegisterHit = v
                        elseif v.Name == "RE/RegisterAttack" or v.Name == "RegisterAttack" then
                            RegisterAttack = v
                        end
                    end
                    if RegisterHit and RegisterAttack then break end
                end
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

    function FastAttack.toggle(state)
        if state == nil then state = not FastAttack.Enabled end
        if state then FastAttack.enable() else FastAttack.disable() end
    end

    return FastAttack
end)()

-- ============================================================
-- FLOATING WIDGET FRAMEWORK & EXTRA FLOATING WIDGETS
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

    function FloatingWidget.LockAll(locked)
        FloatingWidget.Locked = (locked == true)
    end

    function FloatingWidget.create(config)
        config = config or {}
        local id = config.Id or ("Widget_" .. tostring(os.clock()))
        local label = config.Label or config.Title or "ACT"
        local widgetType = config.Type or "Toggle"
        local enabled = config.Default == true
        local accentColor = config.AccentColor or Color3.fromRGB(255, 255, 255)
        local defaultPos = config.Position or UDim2.new(0.85, 0, 0.45, 0)
        local callback = config.Callback or function() end
        local uiElementKey = config.UIElementKey or id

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
        pill.Visible = (config.Visible == true)
        if screenGui then pcall(function() pill.Parent = screenGui end) end

        local sizeConstraint = Instance.new("UISizeConstraint")
        sizeConstraint.MinSize = Vector2.new(66, 36)
        sizeConstraint.MaxSize = Vector2.new(200, 36)
        sizeConstraint.Parent = pill

        local padding = Instance.new("UIPadding")
        padding.PaddingLeft = UDim.new(0, 10)
        padding.PaddingRight = UDim.new(0, (widgetType == "Toggle" and 18 or 10))
        padding.PaddingTop = UDim.new(0, 2)
        padding.PaddingBottom = UDim.new(0, 2)
        padding.Parent = pill

        local pillCorner = Instance.new("UICorner")
        pillCorner.CornerRadius = UDim.new(0, 10)
        pillCorner.Parent = pill

        local stroke = Instance.new("UIStroke")
        stroke.Name = "Stroke"
        stroke.Color = enabled and accentColor or Color3.fromRGB(50, 42, 68)
        stroke.Thickness = 1.2
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        stroke.Parent = pill

        local textLabel = Instance.new("TextLabel")
        textLabel.Name = "Label"
        textLabel.BackgroundTransparency = 1
        textLabel.Size = UDim2.fromScale(1, 1)
        textLabel.Font = Enum.Font.GothamBold
        textLabel.TextSize = 10
        textLabel.TextColor3 = enabled and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(180, 175, 200)
        textLabel.Text = label
        textLabel.Parent = pill

        local dot = nil
        if widgetType == "Toggle" then
            dot = Instance.new("Frame")
            dot.Name = "StatusDot"
            dot.Size = UDim2.fromOffset(6, 6)
            dot.Position = UDim2.new(1, -6, 0.5, -3)
            dot.BackgroundColor3 = enabled and accentColor or Color3.fromRGB(80, 75, 95)
            dot.BorderSizePixel = 0
            Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
            dot.Parent = pill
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
            Connections = {},
        }, FloatingWidget)

        FloatingWidget.AllWidgets[id] = self

        local function updateVisuals()
            local isAct = self.Enabled
            local col = isAct and self.AccentColor or Color3.fromRGB(50, 42, 68)
            TweenService:Create(self.Stroke, TweenInfo.new(0.18), { Color = col }):Play()
            if self.Dot then
                local dotCol = isAct and self.AccentColor or Color3.fromRGB(80, 75, 95)
                TweenService:Create(self.Dot, TweenInfo.new(0.18), { BackgroundColor3 = dotCol }):Play()
            end
            local txtCol = isAct and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(180, 175, 200)
            TweenService:Create(self.TextLabel, TweenInfo.new(0.18), { TextColor3 = txtCol }):Play()
        end
        self.UpdateVisuals = updateVisuals

        local dragging = false
        local dragStart = nil
        local startPos = nil
        local startTime = 0

        table.insert(self.Connections, pill.InputBegan:Connect(function(input)
            if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and not FloatingWidget.Locked then
                dragging = true
                dragStart = input.Position
                startPos = pill.Position
                startTime = os.clock()
            end
        end))

        table.insert(self.Connections, UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                local delta = input.Position - dragStart
                pill.Position = UDim2.new(
                    startPos.X.Scale,
                    startPos.X.Offset + delta.X,
                    startPos.Y.Scale,
                    startPos.Y.Offset + delta.Y
                )
            end
        end))

        table.insert(self.Connections, UserInputService.InputEnded:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
                dragging = false
                local movedDist = dragStart and (input.Position - dragStart).Magnitude or 0
                local elapsed = os.clock() - startTime
                if movedDist < 12 and elapsed < 0.4 then
                    if self.Type == "Action" then
                        self:TriggerAction()
                    else
                        self:Toggle()
                    end
                end
            end
        end))

        return self
    end

    function FloatingWidget:TriggerAction()
        TweenService:Create(self.Pill, TweenInfo.new(0.08), { BackgroundTransparency = 0 }):Play()
        task.delay(0.1, function()
            if self.Pill and self.Pill.Parent then
                TweenService:Create(self.Pill, TweenInfo.new(0.15), { BackgroundTransparency = 0.25 }):Play()
            end
        end)
        if self.Callback then pcall(self.Callback) end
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
        self.BaseLabel = lbl
        if self.TextLabel then self.TextLabel.Text = lbl end
    end

    function FloatingWidget:Destroy()
        for _, conn in ipairs(self.Connections) do pcall(function() conn:Disconnect() end) end
        table.clear(self.Connections)
        if self.Pill and self.Pill.Parent then pcall(function() self.Pill:Destroy() end) end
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

    function FloatingWidget.GetWidget(id)
        return FloatingWidget.AllWidgets[id]
    end

    function FloatingWidget.SetWidgetVisible(id, visible)
        local w = FloatingWidget.GetWidget(id)
        if w then
            w:SetVisible(visible)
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

        pcall(function()
            if dragHandle:IsA("GuiButton") or dragHandle.Activated then
                dragHandle.Activated:Connect(function()
                    if not isDrag then
                        fireClick()
                    end
                end)
            end
        end)

        pcall(function()
            if dragHandle:IsA("GuiButton") then
                dragHandle.MouseButton1Click:Connect(function()
                    if not isDrag then
                        fireClick()
                    end
                end)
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

    -- 1. Super Jump Widget
    local SuperJumpUI = nil
    local jumpBtnRef = nil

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

        makeDraggable(container, btn, function()
            doSuperJump()
        end)
    end

    -- 2. Camlock Widget
    local CamlockUI = nil
    local lockBtnRef = nil

    local function updateLockVisual(state)
        if not lockBtnRef then return end
        local active = (state ~= nil) and state or (_G.DarlingX_Camlock == true)
        if active then
            lockBtnRef.BackgroundColor3 = Color3.fromRGB(0, 180, 80)
            lockBtnRef.BackgroundTransparency = 0.2
            local targetName = rawget(_G, "DarlingX_CamlockTargetName")
            if targetName and tostring(targetName) ~= "" then
                local cleanName = tostring(targetName)
                if #cleanName > 8 then
                    cleanName = cleanName:sub(1, 7) .. ".."
                end
                lockBtnRef.Text = "LOCK: " .. cleanName
            else
                lockBtnRef.Text = "LOCK: ON"
            end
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
            if _G.DarlingX_CamlockMod and _G.DarlingX_CamlockMod.Toggle then
                _G.DarlingX_CamlockMod.Toggle()
            elseif _G.DarlingX_ToggleCamlock then
                _G.DarlingX_ToggleCamlock()
            else
                local cl = rawget(_G, "DarlingX_GetModule") and _G.DarlingX_GetModule("modules/pvp/camlock.lua")
                if cl and cl.Toggle then
                    cl.Toggle()
                else
                    _G.DarlingX_Camlock = not (_G.DarlingX_Camlock == true)
                    updateLockVisual(_G.DarlingX_Camlock)
                end
            end
        end)
    end

    -- 3. Dragon Gun M1 Widget
    local DragonM1UI = nil
    local m1BtnRef = nil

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

    -- 4. Sanguine Boost Widget
    local SanguineUI = nil
    local sanguineBtnRef = nil
    local sanguinePulseActive = false

    local function doSanguineBoost()
        if not IsScriptRunning or not _G.DarlingX_SanguineBoost then return end
        pcall(function()
            local char = LocalPlayer and LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then return end

            local cam = Workspace.CurrentCamera
            local dir = cam and cam.CFrame.LookVector or hrp.CFrame.LookVector
            local power = 400
            local duration = 0.9

            local att = Instance.new("Attachment", hrp)
            local lv = Instance.new("LinearVelocity", hrp)
            lv.MaxForce = math.huge
            lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
            lv.VectorVelocity = dir * power
            lv.Attachment0 = att

            task.delay(duration, function()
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

        makeDraggable(container, btn, function()
            triggerSanguineAction()
        end)
    end

    initSuperJumpUI()
    initCamlockUI()
    initDragonM1UI()
    initSanguineUI()

    local Widgets = {
        SetSuperJumpWidgetVisible = function(state)
            if not SuperJumpUI or not SuperJumpUI.Parent then initSuperJumpUI() end
            if SuperJumpUI then
                ensureParent(SuperJumpUI)
                SuperJumpUI.Enabled = (state == true)
            end
        end,
        DoSuperJump = doSuperJump,

        SetCamlockWidgetVisible = function(state)
            if not CamlockUI or not CamlockUI.Parent then initCamlockUI() end
            if CamlockUI then
                ensureParent(CamlockUI)
                CamlockUI.Enabled = (state == true)
                updateLockVisual(false)
            end
        end,
        UpdateCamlockVisual = updateLockVisual,

        SetDragonM1WidgetVisible = function(state)
            if not DragonM1UI or not DragonM1UI.Parent then initDragonM1UI() end
            if DragonM1UI then
                ensureParent(DragonM1UI)
                DragonM1UI.Enabled = (state == true)
                updateDragonM1Visual()
            end
        end,
        UpdateDragonM1Visual = updateDragonM1Visual,

        SetSanguineWidgetVisible = function(state)
            if not SanguineUI or not SanguineUI.Parent then initSanguineUI() end
            if SanguineUI then
                ensureParent(SanguineUI)
                SanguineUI.Enabled = (state == true)
                updateSanguineVisual(false)
            end
        end,
        UpdateSanguineVisual = updateSanguineVisual,
        DoSanguineBoost = triggerSanguineAction,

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

-- ============================================================
-- DRAGON GUN M1 ENGINE MODULE
-- ============================================================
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

    local getupval = debug.getupvalue or getupvalue
    local setupval = debug.setupvalue or setupvalue
    local getupvals = debug.getupvalues or getupvalues

    local ShootFunction
    local V_Idx = { v26 = 12, v22 = 13, v25 = 14, v21 = 15, v23 = 16, v24 = 17, v27 = 18 }

    local function resolveRemotesLazy()
        if not ShootGunEvent or not Validator2 then
            pcall(function()
                local mods = ReplicatedStorage:FindFirstChild("Modules")
                local net = mods and mods:FindFirstChild("Net")
                if net then
                    ShootGunEvent = ShootGunEvent or net:FindFirstChild("RE/ShootGunEvent")
                end
                local rem = ReplicatedStorage:FindFirstChild("Remotes")
                if rem then
                    Validator2 = Validator2 or rem:FindFirstChild("Validator2")
                end
            end)
        end
    end

    local function InitDragonGun()
        if not getupval then return end
        local controllers = ReplicatedStorage:FindFirstChild("Controllers")
        local combatCtrl = controllers and controllers:FindFirstChild("CombatController")
        if not combatCtrl then return end
        local success, result = pcall(require, combatCtrl)
        if success and type(result) == "table" and result.Attack then
            local okUp, fn = pcall(getupval, result.Attack, 9)
            if okUp then
                ShootFunction = fn
            end
        end
    end

    local function GetNextValidator()
        if not getupval or not setupval or not getupvals then return 0, 0 end
        if not ShootFunction then InitDragonGun() end
        if not ShootFunction then return 0, 0 end
        local okList, upvals = pcall(getupvals, ShootFunction)
        if not okList or not upvals then return 0, 0 end

        if upvals[V_Idx.v21] ~= 727595 then
            for i, v in pairs(upvals) do
                if v == 727595 then
                    local offset = i - 15
                    V_Idx.v21 = i; V_Idx.v22 = 13 + offset; V_Idx.v23 = 16 + offset
                    V_Idx.v24 = 17 + offset; V_Idx.v26 = 12 + offset; V_Idx.v25 = 14 + offset
                    V_Idx.v27 = 18 + offset
                    break
                end
            end
        end

        local v1 = getupval(ShootFunction, V_Idx.v21)
        local v2 = getupval(ShootFunction, V_Idx.v22)
        local v3 = getupval(ShootFunction, V_Idx.v23)
        local v4 = getupval(ShootFunction, V_Idx.v24)
        local v5 = getupval(ShootFunction, V_Idx.v25)
        local v6 = getupval(ShootFunction, V_Idx.v26)
        local v7 = getupval(ShootFunction, V_Idx.v27)

        if not (v1 and v2 and v3 and v4 and v5 and v6 and v7) then return 0, 0 end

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
        return entity:FindFirstChild("HumanoidRootPart")
            or entity:FindFirstChild("Engine")
            or entity:FindFirstChild("Head")
            or entity:FindFirstChild("Base")
            or entity.PrimaryPart
    end

    local function GetClosestTarget()
        local char = LocalPlayer and LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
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
            local seaFolders = { Workspace:FindFirstChild("SeaBeasts"), Workspace:FindFirstChild("SeaEvents") }
            for _, folder in ipairs(seaFolders) do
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

            for _, obj in ipairs(Workspace:GetChildren()) do
                if obj:IsA("Model") and obj ~= char then
                    local name = obj.Name:lower()
                    if name:find("ship") or name:find("boat") or name:find("beast") or name:find("terror") or name:find("piranha") or name:find("leviathan") then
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

        if _G.G_AttackPlayers then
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
        end

        return closest
    end

    local renderConn = RunService.RenderStepped:Connect(function()
        if not IsScriptRunning or not _G.G_DragonGunM1 then return end

        local char = LocalPlayer and LocalPlayer.Character
        local tool = char and char:FindFirstChildOfClass("Tool")

        if tool and tool.ToolTip == "Gun" then
            local target = GetClosestTarget()
            if target then
                resolveRemotesLazy()
                local shots = math.clamp(tonumber(_G.G_ShotsPerFrame) or 3, 1, 20)
                for _ = 1, shots do
                    local code, count = GetNextValidator()
                    if code ~= 0 and Validator2 then
                        pcall(function() Validator2:FireServer(code, count) end)
                    end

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
    end)
    trackConn(renderConn)

    local function getWidgets()
        if rawget(_G, "DarlingX_ExtraWidgets") then
            return _G.DarlingX_ExtraWidgets
        end
        return ExtraWidgetsModule
    end

    local keyConn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed or not IsScriptRunning then return end
        if input.KeyCode == Enum.KeyCode.G and _G.DarlingX_DragonM1Enabled then
            _G.G_DragonGunM1 = not _G.G_DragonGunM1
            local widgets = getWidgets()
            if widgets and widgets.UpdateDragonM1Visual then
                widgets.UpdateDragonM1Visual(_G.G_DragonGunM1)
            end
        end
    end)
    trackConn(keyConn)

    local Module = {
        SetEnabled = function(state)
            _G.G_DragonGunM1 = (state == true)
            local widgets = getWidgets()
            if widgets and widgets.UpdateDragonM1Visual then
                widgets.UpdateDragonM1Visual(_G.G_DragonGunM1)
            end
        end,
        SetKeybindEnabled = function(state)
            _G.DarlingX_DragonM1Enabled = (state == true)
        end,
        SetWidgetVisible = function(state)
            local widgets = getWidgets()
            if widgets and widgets.SetDragonM1WidgetVisible then
                widgets.SetDragonM1WidgetVisible(state == true)
            end
        end,
        UpdateVisual = function(state)
            local widgets = getWidgets()
            if widgets and widgets.UpdateDragonM1Visual then
                widgets.UpdateDragonM1Visual(state)
            end
        end,
        DisableAll = function()
            _G.G_DragonGunM1 = false
            _G.DarlingX_DragonM1Enabled = false
            local widgets = getWidgets()
            if widgets and widgets.UpdateDragonM1Visual then
                widgets.UpdateDragonM1Visual(false)
            end
        end,
    }

    return Module
end)()

-- ============================================================
-- AIMBOT CORE, BLACKLIST, FOV, PLAYER AIMBOT, NPC AIMBOT & TRACERS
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

    local SKILL_KEYS = { "Z", "X", "C", "V", "F", "TAP" }

    local function getSettingsAim()
        return (_G.EtherealHub and _G.EtherealHub.Settings and _G.EtherealHub.Settings.Aim)
            or (_G.MMHub and _G.MMHub.Settings and _G.MMHub.Settings.Aim)
            or (_G.DarlingHub and _G.DarlingHub.Settings and _G.DarlingHub.Settings.Aim)
            or Core
    end

    local function syncAimSetting(key, value)
        Core[key] = value
        local cfg = getSettingsAim()
        if cfg and cfg ~= Core then
            cfg[key] = value
        end
    end

    local function getSettingsFOV()
        return (_G.EtherealHub and _G.EtherealHub.Settings and _G.EtherealHub.Settings.FOV)
            or (_G.MMHub and _G.MMHub.Settings and _G.MMHub.Settings.FOV)
            or (_G.DarlingHub and _G.DarlingHub.Settings and _G.DarlingHub.Settings.FOV)
            or Core.FOV
    end

    local function getSettingsBlacklist()
        return (_G.EtherealHub and _G.EtherealHub.Settings and _G.EtherealHub.Settings.Blacklist)
            or (_G.MMHub and _G.MMHub.Settings and _G.MMHub.Settings.Blacklist)
            or (_G.DarlingHub and _G.DarlingHub.Settings and _G.DarlingHub.Settings.Blacklist)
    end

    Core.syncAimSetting = syncAimSetting

    function Core.getToolCategory(tool)
        if not tool or not tool:IsA("Tool") then return "Melee" end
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

    function Core.isKeyBlacklisted(category, key)
        if not key then return false end
        category = category or Core.CurrentToolCategory or "Melee"
        if Core.BlacklistedKeys[category] and Core.BlacklistedKeys[category][key] == true then
            return true
        end
        if (key == "V" or key == "F" or key == "TAP") and Core.BlacklistedKeys.Fruit and Core.BlacklistedKeys.Fruit[key] == true then
            return true
        end
        local b = getSettingsBlacklist()
        if b and b[category] and b[category][key] == true then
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
        local aimCfg = getSettingsAim()
        local prefPart = aimCfg.Hitbox or aimCfg.TargetPart or Core.TargetHitbox or Core.TargetPart or "HumanoidRootPart"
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
        local main = LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui") and LocalPlayer.PlayerGui:FindFirstChild("Main")
        local frame = main and main:FindFirstChild("Allies")
            and main.Allies:FindFirstChild("Container")
            and main.Allies.Container:FindFirstChild("Allies")
            and main.Allies.Container.Allies:FindFirstChild("ScrollingFrame")
            and main.Allies.Container.Allies.ScrollingFrame:FindFirstChild("Frame")
        if frame and frame:FindFirstChild(player.Name) then return true end
        return false
    end

    local function isEnemy(targetPlayer)
        if not targetPlayer or targetPlayer == LocalPlayer then return false end
        if Core.isPlayerBlacklisted(targetPlayer) then return false end
        if isSilentAimAlly(targetPlayer) then return false end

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
        local fovCfg = getSettingsFOV()
        if fovCfg.Mode == "Mouse" and not UserInputService.TouchEnabled then
            local p = UserInputService:GetMouseLocation()
            if p.X > 0 and p.Y > 0 then return p end
        end
        local vp = (Camera and Camera.ViewportSize) or Vector2.new(1280, 720)
        return Vector2.new(vp.X / 2, vp.Y / 2)
    end

    function Core.getFOVRadius()
        local fovCfg = getSettingsFOV()
        return fovCfg.Radius or Core.FOV.Radius or 100
    end

    function Core.setFOVRadius(radius)
        local r = math.clamp(tonumber(radius) or 100, 10, 1200)
        Core.FOV.Radius = r
        local fovCfg = getSettingsFOV()
        if fovCfg then fovCfg.Radius = r end
    end

    function Core.predictPosition(targetPart)
        if not targetPart then return nil end
        local char = targetPart.Parent
        if not isAlive(char) then return targetPart.Position end

        local aimCfg = getSettingsAim()
        if aimCfg.Prediction == false or Core.PredictionEnabled == false then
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

        local isBuddyX = (Core.CurrentToolCategory == "Sword" and Core.CurrentSkillKey == "X")
        local baseFactor = aimCfg.PredictionAmount or Core.PredictionAmount or 0.12
        local factor = (isBuddyX and (baseFactor * 0.65 + ping) or (baseFactor + ping))
        if speed > 100 then factor = math.min(factor, 0.14) end

        return targetPart.Position + (vel * factor)
    end

    local function resolvePlayerTarget(lpHRP)
        if not lpHRP then return nil, nil, nil end
        Camera = Workspace.CurrentCamera or Camera

        local aimCfg = getSettingsAim()
        local maxRange = aimCfg.MaxRange or Core.MaxRange or 1000
        local aimMode = aimCfg.Mode or Core.AimMode or "360"
        local fovCenter = Core.getFOVCenter()
        local fovRadius = Core.getFOVRadius()
        local priority = aimCfg.Priority or Core.TargetPriority or "Nearest"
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
        if not lpHRP then return nil, nil, nil end
        Camera = Workspace.CurrentCamera or Camera

        local aimCfg = getSettingsAim()
        local maxRange = aimCfg.MaxRange or Core.MaxRange or 1000
        local aimMode = aimCfg.Mode or Core.AimMode or "360"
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
                if string.find(name, kw, 1, true) then return false end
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

    local lastFaceTargetTick = 0
    function Core.faceTarget(targetPos)
        if not targetPos then return end
        local now = os.clock()
        if (now - lastFaceTargetTick) < 0.1 then return end
        lastFaceTargetTick = now
        pcall(function()
            local char = LocalPlayer and LocalPlayer.Character
            local hrp = char and getHRP(char)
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

    function Core.setCurrentSkillKey(key)
        Core.CurrentSkillKey = key
        Core.LastSkillTime = os.clock()

        if (Core.PlayerAimEnabled or Core.NPCAimEnabled) and Core.CurrentTargetPart then
            local targetPart = Core.CurrentTargetPart
            if targetPart and not Core.isKeyBlacklisted(Core.CurrentToolCategory, key) then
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

    local function getSkillKeyFromArgs(args)
        for _, arg in ipairs(args) do
            if type(arg) == "string" and table.find(SKILL_KEYS, arg) then
                return arg
            end
        end
        return nil
    end

    local function getAimPoint(target)
        local tp = Core.CurrentTargetPosition or Core.CurrentTargetRawPosition or (target and target.Position)
        if tp and (tp.X == tp.X) then
            return tp
        end
        return nil
    end

    local function applyNamecallTarget(method, self, args)
        if method ~= "FireServer" and method ~= "InvokeServer" then
            return false
        end
        local sName = tostring(self)
        if sName ~= "RemoteEvent" and sName ~= "CommE" and sName ~= "RemoteFunction" and sName ~= "CommF_" then
            return false
        end
        local targetPos = getAimPoint(Core.CurrentTargetPart)
        if not targetPos then
            return false
        end
        if method == "InvokeServer" and (type(args[1]) == "string" and table.find(SKILL_KEYS, args[1])) then
            args[2] = targetPos
            return true
        end
        for i = #args, 1, -1 do
            if typeof(args[i]) == "Vector3" then
                args[i] = targetPos
                return true
            end
        end
        return false
    end

    function Core.installHooks()
        if Core.IsHooked then return end
        Core.IsHooked = true

        local mouse = LocalPlayer and LocalPlayer:GetMouse()
        if mouse and not _G.MMHub_MouseIndexHooked then
            local okHook, _ = pcall(function()
                local oldIndex
                oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
                    if not IsScriptRunning or self ~= mouse or (checkcaller and checkcaller()) then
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
                        local tp = getAimPoint(target)
                        if tp then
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
                _G.MMHub_MouseIndexHooked = true
            end)

            if not okHook then
                local rawMt = getrawmetatable(game)
                if rawMt then
                    local oldIndex = rawMt.__index
                    pcall(setreadonly, rawMt, false)
                    rawMt.__index = newcclosure(function(t, k)
                        if not IsScriptRunning or t ~= mouse or (checkcaller and checkcaller()) then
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
                            local tp = getAimPoint(target)
                            if tp then
                                local cam = Camera or Workspace.CurrentCamera
                                local cp = cam and cam.CFrame.Position or Vector3.zero
                                if k == "Hit" then
                                    return CFrame.new(tp)
                                elseif k == "Target" then
                                    return target
                                elseif k == "UnitRay" then
                                    local diff = tp - cp
                                    if diff.Magnitude > 0.01 then
                                        return Ray.new(cp, diff.Unit)
                                    end
                                elseif k == "Origin" then
                                    return CFrame.new(cp, tp)
                                elseif k == "Direction" then
                                    local diff = tp - cp
                                    if diff.Magnitude > 0.01 then
                                        return diff.Unit
                                    end
                                end
                            end
                        end
                        return oldIndex(t, k)
                    end)
                    pcall(setreadonly, rawMt, true)
                    _G.MMHub_MouseIndexHooked = true
                end
            end
        end

        local function hookMouseModule()
            local mouseModInstance = ReplicatedStorage:FindFirstChild("Mouse")
            if not mouseModInstance then
                pcall(function() mouseModInstance = ReplicatedStorage:WaitForChild("Mouse", 2) end)
            end
            if mouseModInstance then
                local ok, mouseMod = pcall(require, mouseModInstance)
                if ok and typeof(mouseMod) == "table" then
                    local realStore = { Hit = rawget(mouseMod, "Hit"), Target = rawget(mouseMod, "Target") }
                    local mmt = getrawmetatable(mouseMod) or {}
                    pcall(setreadonly, mmt, false)
                    rawset(mouseMod, "Hit", nil)
                    rawset(mouseMod, "Target", nil)
                    mmt.__index = function(self, key)
                        local target = Core.CurrentTargetPart or _G.currentSilentAimTarget or _G.DarlingSilentAimTarget
                        if IsScriptRunning and (Core.PlayerAimEnabled or Core.NPCAimEnabled or _G.G_SilentAimSkill) and target then
                            local activeKey = Core.CurrentSkillKey
                            if activeKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey) then
                                return realStore[key] or rawget(self, key)
                            end
                            local tp = getAimPoint(target)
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
        task.spawn(function()
            task.wait(1)
            hookMouseModule()
        end)

        if _G.MMHub_NamecallHooked then return end

        local okNamecall = false
        if hookmetamethod then
            local ok, _ = pcall(function()
                local oldNamecall
                oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
                    if not IsScriptRunning then return oldNamecall(self, ...) end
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
                        applyNamecallTarget(method, self, args)
                    end

                    return oldNamecall(self, unpack(args))
                end))
                okNamecall = true
                _G.MMHub_NamecallHooked = true
            end)
        end

        if not okNamecall then
            local rawMt = getrawmetatable(game)
            if rawMt then
                local oldNamecall = rawMt.__namecall
                pcall(setreadonly, rawMt, false)

                rawMt.__namecall = newcclosure(function(self, ...)
                    if not IsScriptRunning then return oldNamecall(self, ...) end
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
                        applyNamecallTarget(method, self, args)
                    end

                    return oldNamecall(self, unpack(args))
                end)

                pcall(setreadonly, rawMt, true)
                _G.MMHub_NamecallHooked = true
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
        if not IsScriptRunning then return end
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

            local aimCfg = getSettingsAim()
            local maxRange = aimCfg.MaxRange or Core.MaxRange or 1000
            local now = os.clock()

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

    local function setupCharacter(char)
        for _, c in ipairs(Core.CharConnections) do pcall(function() c:Disconnect() end) end
        Core.CharConnections = {}

        local function checkTool(child)
            if child:IsA("Tool") then
                Core.CurrentTool = child
                Core.CurrentToolCategory = Core.getToolCategory(child)
                Core.CurrentSkillKey = nil
                table.insert(Core.CharConnections, child.AncestryChanged:Connect(function(_, parent)
                    if not parent and Core.CurrentTool == child then
                        Core.CurrentTool = nil
                    end
                end))
            end
        end

        for _, child in ipairs(char:GetChildren()) do checkTool(child) end
        table.insert(Core.CharConnections, char.ChildAdded:Connect(checkTool))
        table.insert(Core.CharConnections, char.ChildRemoved:Connect(function(child)
            if child == Core.CurrentTool then Core.CurrentTool = nil end
        end))
    end

    if LocalPlayer then
        if LocalPlayer.CharacterAdded then
            trackConn(LocalPlayer.CharacterAdded:Connect(setupCharacter))
        end
        if LocalPlayer.Character then setupCharacter(LocalPlayer.Character) end
    end

    if UserInputService and UserInputService.InputBegan then
        trackConn(UserInputService.InputBegan:Connect(function(input, processed)
            if processed then return end
            local keyMap = {
                [Enum.KeyCode.Z] = "Z",
                [Enum.KeyCode.X] = "X",
                [Enum.KeyCode.C] = "C",
                [Enum.KeyCode.V] = "V",
                [Enum.KeyCode.F] = "F",
            }
            if input and input.KeyCode then
                local mapped = keyMap[input.KeyCode]
                if mapped then Core.setCurrentSkillKey(mapped) end
            end
        end))
    end

    pcall(function() Core.installHooks() end)
    return Core
end)()

local BlacklistModule = (function()
    local Blacklist = {}
    function Blacklist.set(category, key, state)
        local boolState = (state == true)
        if AimbotCore.BlacklistedKeys[category] then
            AimbotCore.BlacklistedKeys[category][key] = boolState
        end
        if _G.EtherealHub and _G.EtherealHub.Settings and _G.EtherealHub.Settings.Blacklist then
            _G.EtherealHub.Settings.Blacklist[category] = _G.EtherealHub.Settings.Blacklist[category] or {}
            _G.EtherealHub.Settings.Blacklist[category][key] = boolState
        end
    end
    function Blacklist.get(category, key)
        return (AimbotCore.BlacklistedKeys[category] and AimbotCore.BlacklistedKeys[category][key]) == true
    end
    function Blacklist.reset()
        for _, keys in pairs(AimbotCore.BlacklistedKeys) do
            for k in pairs(keys) do keys[k] = false end
        end
        if _G.EtherealHub and _G.EtherealHub.Settings then
            _G.EtherealHub.Settings.Blacklist = { Melee = {}, Sword = {}, Fruit = {}, Gun = {} }
        end
    end
    return Blacklist
end)()

local PlayerAimbotModule = (function()
    local PlayerAimbot = {}
    function PlayerAimbot.enable()
        AimbotCore.PlayerAimEnabled = true
        AimbotCore.startLoop()
        return true
    end
    function PlayerAimbot.disable()
        AimbotCore.PlayerAimEnabled = false
        if not AimbotCore.NPCAimEnabled and not AimbotCore.LockPlayer then
            _G.currentSilentAimTarget = nil
            _G.DarlingSilentAimTarget = nil
        end
        AimbotCore.stopLoop()
    end
    function PlayerAimbot.setHitbox(part)
        if type(part) == "string" then
            AimbotCore.syncAimSetting("TargetHitbox", part)
            AimbotCore.syncAimSetting("TargetPart", part)
        end
    end
    function PlayerAimbot.setTeamCheck(state) AimbotCore.TeamCheck = (state == true) end
    function PlayerAimbot.setPriority(prio)
        if type(prio) == "string" then
            AimbotCore.syncAimSetting("TargetPriority", prio)
            AimbotCore.syncAimSetting("Priority", prio)
        end
    end
    function PlayerAimbot.setAimMode(mode)
        if type(mode) == "string" then
            AimbotCore.syncAimSetting("AimMode", mode)
            AimbotCore.syncAimSetting("Mode", mode)
        end
    end
    function PlayerAimbot.setMaxRange(range)
        if type(range) == "number" then
            AimbotCore.syncAimSetting("MaxRange", range)
        end
    end
    function PlayerAimbot.setPrediction(enabled, amount)
        if enabled ~= nil then
            AimbotCore.syncAimSetting("PredictionEnabled", enabled == true)
            AimbotCore.syncAimSetting("Prediction", enabled == true)
        end
        if type(amount) == "number" then
            AimbotCore.syncAimSetting("PredictionAmount", amount)
        end
    end
    return PlayerAimbot
end)()

local NPCAimbotModule = (function()
    local NPCAimbot = {}
    function NPCAimbot.enable()
        AimbotCore.NPCAimEnabled = true
        AimbotCore.startLoop()
        return true
    end
    function NPCAimbot.disable()
        AimbotCore.NPCAimEnabled = false
        if not AimbotCore.PlayerAimEnabled and not AimbotCore.LockPlayer then
            _G.currentSilentAimTarget = nil
            _G.DarlingSilentAimTarget = nil
        end
        AimbotCore.stopLoop()
    end
    function NPCAimbot.setMaxRange(range)
        if type(range) == "number" then
            AimbotCore.syncAimSetting("MaxRange", range)
        end
    end
    return NPCAimbot
end)()

local FOVModule = (function()
    local FOV = {}
    local isEnabled = false
    local renderConnection = nil
    local currentRadius = 100
    local currentThickness = 2
    local currentColor = Color3.fromRGB(255, 255, 255)
    local currentMode = "Center"
    local rainbowEnabled = true

    local overlayGui, ringFrame, ringStroke, ringGradient = nil, nil, nil, nil

    local function makeRainbowSequence()
        local kps = {}
        for i = 0, 6 do
            kps[#kps + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 0.85, 1))
        end
        return ColorSequence.new(kps)
    end

    local function cleanupGui()
        if renderConnection then
            pcall(function() renderConnection:Disconnect() end)
            renderConnection = nil
        end
        if overlayGui then
            pcall(function() overlayGui:Destroy() end)
            overlayGui = nil
        end
        ringFrame, ringStroke, ringGradient = nil, nil, nil
    end

    local function resolveOverlayParent()
        local p = parentGui
        pcall(function()
            if gethui then
                local h = gethui()
                if h then p = h end
            end
        end)
        if not p then p = CoreGui end
        if not p and lp then p = lp:FindFirstChildOfClass("PlayerGui") or lp:FindFirstChild("PlayerGui") end
        return p
    end

    local function buildFovGui()
        if overlayGui and overlayGui.Parent and ringFrame and ringFrame.Parent then return true end
        cleanupGui()

        local targetParent = resolveOverlayParent()
        if not targetParent then return false end

        local gui = Instance.new("ScreenGui")
        gui.Name = "EtherealHub_FOV"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 1000000
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        pcall(function()
            if syn and syn.protect_gui then syn.protect_gui(gui) end
            gui.Parent = targetParent
        end)

        local frame = Instance.new("Frame")
        frame.Name = "Ring"
        frame.AnchorPoint = Vector2.new(0.5, 0.5)
        frame.BackgroundTransparency = 1
        frame.BorderSizePixel = 0
        frame.Active = false
        frame.Size = UDim2.fromOffset(currentRadius * 2, currentRadius * 2)
        frame.Position = UDim2.fromOffset(640, 360)
        frame.Visible = true
        frame.Parent = gui

        local corner = Instance.new("UICorner", frame)
        corner.CornerRadius = UDim.new(1, 0)

        local stroke = Instance.new("UIStroke", frame)
        stroke.Thickness = currentThickness
        stroke.Color = rainbowEnabled and Color3.fromRGB(255, 255, 255) or currentColor
        stroke.Transparency = 0
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

        local gradient = Instance.new("UIGradient", stroke)
        gradient.Color = rainbowEnabled and makeRainbowSequence() or ColorSequence.new(currentColor)

        overlayGui, ringFrame, ringStroke, ringGradient = gui, frame, stroke, gradient
        return true
    end

    local function getRingScreenPos()
        local cam = Workspace.CurrentCamera or camera
        local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
        if not UserInputService.TouchEnabled and currentMode == "Mouse" then
            local m = UserInputService:GetMouseLocation()
            if m.X > 0 and m.Y > 0 then
                return Vector2.new(m.X, m.Y)
            end
        end
        return Vector2.new(vp.X / 2, vp.Y / 2)
    end

    local function onRender()
        if not isEnabled or not IsScriptRunning then return end
        if not overlayGui or not overlayGui.Parent or not ringFrame or not ringFrame.Parent then
            buildFovGui()
        end
        if not ringFrame then return end

        if rainbowEnabled then
            local activeColor = Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1)
            if ringGradient then ringGradient.Rotation = (os.clock() * 90) % 360 end
            if ringStroke then ringStroke.Color = activeColor end
        elseif ringStroke then
            ringStroke.Color = currentColor
        end

        local pos = getRingScreenPos()
        ringFrame.Size = UDim2.fromOffset(currentRadius * 2, currentRadius * 2)
        ringFrame.Position = UDim2.fromOffset(pos.X, pos.Y)
        ringFrame.Visible = true
    end

    function FOV.enable()
        isEnabled = true
        AimbotCore.FOV.Visible = true
        if _G.EtherealHub and _G.EtherealHub.Settings and _G.EtherealHub.Settings.FOV then
            _G.EtherealHub.Settings.FOV.Visible = true
        end
        buildFovGui()
        onRender()
        if not renderConnection then
            renderConnection = RunService.RenderStepped:Connect(onRender)
        end
        AimbotCore.setFOVRadius(currentRadius)
    end

    function FOV.disable()
        isEnabled = false
        AimbotCore.FOV.Visible = false
        if _G.EtherealHub and _G.EtherealHub.Settings and _G.EtherealHub.Settings.FOV then
            _G.EtherealHub.Settings.FOV.Visible = false
        end
        cleanupGui()
    end

    function FOV.setRadius(radius)
        currentRadius = math.clamp(tonumber(radius) or 100, 10, 1200)
        if ringFrame then
            ringFrame.Size = UDim2.fromOffset(currentRadius * 2, currentRadius * 2)
        end
        AimbotCore.setFOVRadius(currentRadius)
    end

    function FOV.setMode(mode)
        currentMode = tostring(mode or "Center")
        if _G.EtherealHub and _G.EtherealHub.Settings and _G.EtherealHub.Settings.FOV then
            _G.EtherealHub.Settings.FOV.Mode = currentMode
        end
    end

    return FOV
end)()

local TracersModule = (function()
    local Tracers = {}
    local isEnabled = false
    local renderConnection = nil
    local currentThickness = 2
    local currentColor = Color3.fromRGB(255, 255, 255)
    local currentOrigin = "Player"
    local currentType = "Both"
    local rainbowEnabled = true

    local tracerModel, tracerAttachment0, tracerAttachment1, tracerBeam = nil, nil, nil, nil
    local drawingLine = nil
    local hasDrawing = (typeof(Drawing) == "table" or typeof(Drawing) == "userdata") and (typeof(Drawing.new) == "function")
    local overlayGui, guiLine = nil, nil

    local function makeRainbowSequence(offset)
        offset = offset or 0
        local kps = {}
        for i = 0, 6 do
            kps[#kps + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(((i / 6) + offset) % 1, 0.85, 1))
        end
        return ColorSequence.new(kps)
    end

    local function getOverlayGui()
        if overlayGui and overlayGui.Parent then return overlayGui end
        local gui = Instance.new("ScreenGui")
        gui.Name = "EtherealHub_Tracers_Overlay"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 2147483647
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        pcall(function() gui.Parent = parentGui end)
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
        line.BackgroundColor3 = currentColor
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
            line.Thickness = currentThickness
            line.Color = currentColor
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
        if tracerBeam and tracerBeam.Parent then return end
        pcall(function()
            local parentFolder = Workspace:FindFirstChild("EtherealHubVisuals")
            if not parentFolder then
                parentFolder = Instance.new("Folder")
                parentFolder.Name = "EtherealHubVisuals"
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
            holderPart.Parent = parentFolder

            local att0 = Instance.new("Attachment", holderPart)
            local att1 = Instance.new("Attachment", holderPart)

            local beam = Instance.new("Beam", holderPart)
            beam.Attachment0 = att0
            beam.Attachment1 = att1
            beam.Width0 = math.clamp(currentThickness * 0.08, 0.1, 0.6)
            beam.Width1 = math.clamp(currentThickness * 0.08, 0.1, 0.6)
            beam.FaceCamera = true
            beam.LightEmission = 1
            beam.LightInfluence = 0
            beam.Enabled = false

            tracerModel, tracerAttachment0, tracerAttachment1, tracerBeam = holderPart, att0, att1, beam
        end)
    end

    local function resolveTargetPart()
        if AimbotCore.CurrentTargetPart and AimbotCore.CurrentTargetPart.Parent then
            local hum = AimbotCore.CurrentTargetPart.Parent:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                return AimbotCore.CurrentTargetPart
            end
        end
        return nil
    end

    local function getOriginPosition(lpHRP)
        local cam = Workspace.CurrentCamera
        local viewport = cam and cam.ViewportSize or Vector2.new(800, 600)

        if currentOrigin == "Mouse" and not UserInputService.TouchEnabled then
            local m = UserInputService:GetMouseLocation()
            if m.X > 0 and m.Y > 0 then return m end
        elseif currentOrigin == "Bottom" then
            return Vector2.new(viewport.X / 2, viewport.Y - 10)
        elseif currentOrigin == "Player" and lpHRP and cam then
            local sPos, onScreen = cam:WorldToViewportPoint(lpHRP.Position)
            if onScreen and sPos.Z > 0 then
                return Vector2.new(sPos.X, sPos.Y)
            end
        end
        return Vector2.new(viewport.X / 2, viewport.Y / 2)
    end

    local function onRender()
        if not isEnabled or not IsScriptRunning then
            if tracerBeam then tracerBeam.Enabled = false end
            if drawingLine then drawingLine.Visible = false end
            if guiLine then guiLine.Visible = false end
            return
        end

        local lpChar = lp and lp.Character
        local lpHRP = lpChar and lpChar:FindFirstChild("HumanoidRootPart")
        local targetPart = resolveTargetPart()

        if not targetPart or not lpHRP then
            if tracerBeam then tracerBeam.Enabled = false end
            if drawingLine then drawingLine.Visible = false end
            if guiLine then guiLine.Visible = false end
            return
        end

        local want3D = (currentType == "3D Beam" or currentType == "Both")
        local want2D = (currentType == "2D Line" or currentType == "Both")

        if want3D then
            if not tracerBeam or not tracerBeam.Parent then createBeamTracer() end
            if tracerBeam and tracerAttachment0 and tracerAttachment1 then
                tracerAttachment0.WorldPosition = lpHRP.Position
                tracerAttachment1.WorldPosition = targetPart.Position
                tracerBeam.Color = rainbowEnabled and makeRainbowSequence((os.clock() * 0.5) % 1) or ColorSequence.new(currentColor)
                tracerBeam.Enabled = true
            end
        elseif tracerBeam then
            tracerBeam.Enabled = false
        end

        if want2D then
            local cam = Workspace.CurrentCamera
            if not cam then return end
            local sPos, onScreen = cam:WorldToViewportPoint(targetPart.Position)
            if not onScreen or sPos.Z <= 0 then
                if drawingLine then drawingLine.Visible = false end
                if guiLine then guiLine.Visible = false end
                return
            end

            local fromPos = getOriginPosition(lpHRP)
            local toPos = Vector2.new(sPos.X, sPos.Y)
            local dynColor = rainbowEnabled and Color3.fromHSV((os.clock() * 0.5) % 1, 0.85, 1) or currentColor

            local dLine = ensureDrawingLine()
            if dLine then
                local ok = pcall(function()
                    dLine.From = fromPos
                    dLine.To = toPos
                    dLine.Color = dynColor
                    dLine.Thickness = currentThickness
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
                local angle = math.atan2(delta.Y, delta.X)
                frame.Size = UDim2.fromOffset(dist, currentThickness)
                frame.Position = UDim2.fromOffset((fromPos.X + toPos.X) / 2, (fromPos.Y + toPos.Y) / 2)
                frame.Rotation = math.deg(angle)
                frame.BackgroundColor3 = dynColor
                frame.Visible = true
            end
        else
            if drawingLine then drawingLine.Visible = false end
            if guiLine then guiLine.Visible = false end
        end
    end

    function Tracers.enable()
        isEnabled = true
        createBeamTracer()
        if currentType == "2D Line" or currentType == "Both" then
            ensureDrawingLine()
            ensureGuiLine()
        end
        if not renderConnection then
            renderConnection = RunService.RenderStepped:Connect(onRender)
        end
        return true
    end

    function Tracers.disable()
        isEnabled = false
        if renderConnection then
            renderConnection:Disconnect()
            renderConnection = nil
        end
        if tracerBeam then tracerBeam.Enabled = false end
        if drawingLine then drawingLine.Visible = false end
        if guiLine then guiLine.Visible = false end
        if tracerModel then
            pcall(function() tracerModel:Destroy() end)
            tracerModel, tracerAttachment0, tracerAttachment1, tracerBeam = nil, nil, nil, nil
        end
    end

    return Tracers
end)()

-- ============================================================
-- PVP ESP MODULE
-- ============================================================
local ESPModule = (function()
    local ESP = {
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

        Cache = {},
        RenderConnection = nil,
    }

    local OverlayGui = nil

    local function getOverlayGui()
        if OverlayGui and OverlayGui.Parent then return OverlayGui end
        local existing = parentGui and parentGui:FindFirstChild("EtherealHub_PvPESPOverlay")
        if existing then
            OverlayGui = existing
            return OverlayGui
        end

        local gui = Instance.new("ScreenGui")
        gui.Name = "EtherealHub_PvPESPOverlay"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 2147480000
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        pcall(function() gui.Parent = parentGui end)
        OverlayGui = gui
        return gui
    end

    local function getTeamInfo(player)
        local team = player.Team and player.Team.Name or "Neutral"
        local color = Color3.fromRGB(255, 255, 255)
        if team:find("Pirate", 1, true) then
            color = Color3.fromRGB(245, 60, 60)
        elseif team:find("Marine", 1, true) then
            color = Color3.fromRGB(60, 140, 255)
        end
        return team, color
    end

    local function getPlayerData(player)
        local level = "--"
        local fruit = "None"
        local bounty = 0
        pcall(function()
            local data = player:FindFirstChild("Data")
            if data then
                local lvl = data:FindFirstChild("Level")
                if lvl then level = tostring(lvl.Value) end
                local df = data:FindFirstChild("DevilFruit")
                if df and df.Value and #tostring(df.Value) > 0 then
                    fruit = tostring(df.Value):gsub("-%w+", "")
                end
            end
            local ls = player:FindFirstChild("leaderstats")
            if ls then
                local b = ls:FindFirstChild("Bounty/Honor") or ls:FindFirstChild("Bounty")
                if b then bounty = tonumber(b.Value) or 0 end
            end
        end)
        local bountyStr = (bounty >= 1000000)
            and (string.format("%.1fM", bounty / 1000000))
            or (math.floor(bounty / 1000) .. "K")
        return level, fruit, bounty, bountyStr
    end

    local function cleanupEntry(entry)
        if not entry then return end
        if entry.Highlight then pcall(function() entry.Highlight:Destroy() end) end
        if entry.Container then pcall(function() entry.Container:Destroy() end) end
        if entry.BoxOutline then pcall(function() entry.BoxOutline:Destroy() end) end
        if entry.Billboard then pcall(function() entry.Billboard:Destroy() end) end
        if entry.TracerLine then pcall(function() entry.TracerLine:Destroy() end) end
    end

    local function createPlayerEntry(player)
        local overlay = getOverlayGui()
        if not overlay then return nil end

        local entry = { Player = player, lastDataTick = 0, cachedData = nil }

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
        bbg.Name = "EtherealHubOverheadESP"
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

    local function hideEntryVisuals(entry)
        if entry.Container then entry.Container.Visible = false end
        if entry.BoxOutline then entry.BoxOutline.Visible = false end
        if entry.Billboard then entry.Billboard.Enabled = false end
        if entry.TracerLine then entry.TracerLine.Visible = false end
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
            if entry.Highlight then pcall(function() entry.Highlight.Enabled = false end) end
            return true
        end

        local now = os.clock()
        if not entry.cachedData or (now - entry.lastDataTick) > 1.0 then
            entry.lastDataTick = now
            local lvl, fr, bnty, bStr = getPlayerData(player)
            local tm, tmCol = getTeamInfo(player)
            entry.cachedData = { level = lvl, fruit = fr, bounty = bnty, bountyStr = bStr, team = tm, teamCol = tmCol }
        end

        local myChar = lp and lp.Character
        local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local dist = myHRP and math.floor((hrp.Position - myHRP.Position).Magnitude) or 0
        local maxHp = math.max(hum.MaxHealth, 1)
        local hpPct = math.clamp(hum.Health / maxHp, 0, 1)
        local level = entry.cachedData.level
        local fruit = entry.cachedData.fruit
        local bounty = entry.cachedData.bounty
        local bountyStr = entry.cachedData.bountyStr
        local team = entry.cachedData.team
        local teamCol = entry.cachedData.teamCol

        if ESP.Chams then
            if not entry.Highlight or entry.Highlight.Parent ~= char then
                if entry.Highlight then pcall(function() entry.Highlight:Destroy() end) end
                pcall(function()
                    local hl = Instance.new("Highlight")
                    hl.Name = "EtherealHubChams"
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

            local textParts = {}
            if ESP.Names then
                local nStr = string.format("[%s] %s", team, player.DisplayName)
                if ESP.Level then nStr = nStr .. string.format(" [Lv.%s]", level) end
                table.insert(textParts, nStr)
            end
            if ESP.PvPStatus then
                table.insert(textParts, (player:GetAttribute("PvpDisabled") == true) and "[PVP OFF]" or "[PVP ON]")
            end
            if ESP.Tool then
                local heldTool = char:FindFirstChildOfClass("Tool")
                if heldTool then table.insert(textParts, "Tool: " .. heldTool.Name) end
            end
            if ESP.Fruit and fruit ~= "None" then
                table.insert(textParts, "Fruit: " .. fruit)
            end
            if ESP.Bounty and bounty > 0 then
                table.insert(textParts, "Bounty: " .. bountyStr)
            end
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
            entry.Billboard.Enabled = (#textParts > 0)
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

            local hasAnyInfo = ESP.Distance or ESP.Fruit or ESP.Tool or ESP.Bounty
            if entry.Container then
                entry.Container.Position = UDim2.fromOffset(hrpPos.X - width / 2, hrpPos.Y - height / 2)
                entry.Container.Size = UDim2.fromOffset(width, height)
                entry.Container.Visible = (ESP.Boxes or ESP.Health or ESP.Names or hasAnyInfo)
            end

            entry.BoxOutline.Visible = ESP.Boxes
            local inStroke = entry.Box:FindFirstChildOfClass("UIStroke")
            if inStroke then inStroke.Color = ESP.BoxColor end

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
                if ESP.Level then nStr = nStr .. string.format(" [Lv.%s]", level) end
                entry.NameLabel.Text = nStr
                entry.NameLabel.TextColor3 = ESP.NameColor
                entry.NameLabel.TextSize = ESP.TextSize
            end

            entry.InfoLabel.Visible = hasAnyInfo
            if hasAnyInfo then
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
                local origin = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y)
                local target = Vector2.new(hrpPos.X, hrpPos.Y)
                local delta = target - origin
                local angle = math.atan2(delta.Y, delta.X)

                entry.TracerLine.Position = UDim2.fromOffset(origin.X + delta.X / 2, origin.Y + delta.Y / 2)
                entry.TracerLine.Size = UDim2.fromOffset(delta.Magnitude, 1.5)
                entry.TracerLine.Rotation = math.deg(angle)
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

    local function onRender()
        if not ESP.Enabled or not IsScriptRunning then return end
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
                    entry = createPlayerEntry(p)
                    if entry then ESP.Cache[p] = entry end
                end
                if entry then updateEntry(entry) end
            end
        end
    end

    function ESP.enable()
        if ESP.Enabled then return end
        ESP.Enabled = true
        if not ESP.RenderConnection then
            ESP.RenderConnection = RunService.RenderStepped:Connect(onRender)
        end
    end

    function ESP.disable()
        ESP.Enabled = false
        if ESP.RenderConnection then
            pcall(function() ESP.RenderConnection:Disconnect() end)
            ESP.RenderConnection = nil
        end
        for _, entry in pairs(ESP.Cache) do cleanupEntry(entry) end
        table.clear(ESP.Cache)
        if OverlayGui then
            pcall(function() OverlayGui:Destroy() end)
            OverlayGui = nil
        end
    end

    function ESP.toggle(state)
        if state == nil then state = not ESP.Enabled end
        if state then ESP.enable() else ESP.disable() end
    end

    trackConn(Players.PlayerRemoving:Connect(function(p)
        if ESP.Cache[p] then
            cleanupEntry(ESP.Cache[p])
            ESP.Cache[p] = nil
        end
    end))

    return ESP
end)()

-- ============================================================
-- ASSET RESOLVER & GLOBALS
-- ============================================================
local exGetCustomAsset = getcustomasset or getsynasset or (syn and syn.get_custom_asset)
local exIsFile = isfile or is_file or (syn and syn.isfile)
local exReadFile = readfile or read_file or (syn and syn.readfile)
local exWriteFile = writefile or write_file or (syn and syn.writefile)
local exMakeFolder = makefolder or make_folder or (syn and syn.makefolder)
local exIsFolder = isfolder or is_folder or (syn and syn.isfolder)
local exRequest = request or http_request or (syn and syn.request) or (http and http.request)

local function SafeHttpGet(url)
    local okHttp, body = pcall(function() return game:HttpGet(url, true) end)
    if okHttp and type(body) == "string" and #body > 50 then return body end
    if exRequest then
        local okReq, res = pcall(exRequest, { Url = url, Method = "GET" })
        if okReq and type(res) == "table" then
            local b = res.Body or res.body
            if type(b) == "string" and #b > 50 then return b end
        end
    end
    return nil
end

local function ResolveCustomAsset(relativePath, fallbackAssetId)
    if not exGetCustomAsset or not exIsFile then return fallbackAssetId end
    local candidatePaths = {
        relativePath,
        "EtherealHub/" .. relativePath,
        "MMHub/" .. relativePath,
        "DarlingX/" .. relativePath,
        "EtherealHub/assets/" .. relativePath:gsub("^assets/", ""),
        "MMHub/assets/" .. relativePath:gsub("^assets/", ""),
        "DarlingX/assets/" .. relativePath:gsub("^assets/", ""),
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

local LoadedModules = {
    ["modules/pvp/fast_attack.lua"] = FastAttackModule,
    ["modules/pvp/dragon_gun_m1.lua"] = DragonGunModule,
    ["modules/pvp/extra_widgets.lua"] = ExtraWidgetsModule,
    ["modules/ui/floating_widget.lua"] = FloatingWidgetModule,
    ["modules/combat/aimbot_core.lua"] = AimbotCore,
    ["modules/combat/blacklist.lua"] = BlacklistModule,
    ["modules/combat/player_aimbot.lua"] = PlayerAimbotModule,
    ["modules/combat/npc_aimbot.lua"] = NPCAimbotModule,
    ["modules/combat/fov.lua"] = FOVModule,
    ["modules/combat/tracers.lua"] = TracersModule,
    ["modules/esp/pvp_esp.lua"] = ESPModule,
    ["modules/misc/client_tweaks.lua"] = ClientTweaks,
    ["modules/misc/haki_controller.lua"] = HakiController,
    ["modules/soru/soru_controller.lua"] = SoruController,
    ["modules/mobility/movement_engine.lua"] = MovementEngine,
    ["modules/macro/macro_engine.lua"] = MacroEngine,
}

local function RequireModule(relPath)
    if LoadedModules[relPath] then return LoadedModules[relPath] end
    local remoteUrl = GITHUB_REPO_RAW .. "/" .. relPath .. "?t=" .. tostring(os.time()) .. "_" .. tostring(math.random(1000, 9999))
    local body = SafeHttpGet(remoteUrl)
    if body and #body > 50 then
        local okCompile, fn = pcall(loadstring, body)
        if okCompile and fn then
            local okRun, result = pcall(fn)
            if okRun and result then
                LoadedModules[relPath] = result
                return result
            end
        end
    end
    return nil
end

_G.EtherealHub = {
    Settings = {
        Aim = {
            Priority = "Nearest",
            Mode = "360",
            MaxRange = 1000,
            TargetPart = "Head",
            Hitbox = "Head",
            Prediction = true,
            PredictionAmount = 0.12,
        },
        FOV = { Radius = 100, Mode = "Center", Color = Color3.fromRGB(255, 255, 255), Visible = false },
        Tracers = { Type = "Both", Origin = "Player", Color = Color3.fromRGB(255, 255, 255) },
        Blacklist = { Melee = {}, Sword = {}, Fruit = {}, Gun = {} },
    },
    Core = AimbotCore,
    Blacklist = BlacklistModule,
    PlayerAimbot = PlayerAimbotModule,
    NPCAimbot = NPCAimbotModule,
    FOV = FOVModule,
    Tracers = TracersModule,
    ESP = ESPModule,
    FastAttack = FastAttackEngine,
    FastAttackModule = FastAttackModule,
    DragonGunM1 = DragonGunModule,
    ExtraWidgets = ExtraWidgetsModule,
    FloatingWidget = FloatingWidgetModule,
    ClientTweaks = ClientTweaks,
    HakiController = HakiController,
    SoruController = SoruController,
    MovementEngine = MovementEngine,
    MacroEngine = MacroEngine,
    Require = function(_, path) return RequireModule(path) end,
    GetModule = function(path) return RequireModule(path) end,
}
_G.MMHub = _G.EtherealHub
_G.EtherealHubCombatCore = AimbotCore
_G.MMHubCombatCore = AimbotCore
_G.DarlingCombatCore = AimbotCore
_G.DarlingMovementEngine = MovementEngine
_G.DarlingMacroEngine = MacroEngine
_G.DarlingX_GetModule = RequireModule
_G.DarlingX = _G.EtherealHub
_G.DarlingHub = _G.EtherealHub

if getgenv then
    pcall(function()
        getgenv().EtherealHub = _G.EtherealHub
        getgenv().MMHub = _G.EtherealHub
        getgenv().EtherealHubCombatCore = AimbotCore
        getgenv().MMHubCombatCore = AimbotCore
        getgenv().DarlingCombatCore = AimbotCore
        getgenv().DarlingMovementEngine = MovementEngine
        getgenv().DarlingMacroEngine = MacroEngine
        getgenv().DarlingX_GetModule = RequireModule
        getgenv().DarlingX = _G.EtherealHub
        getgenv().DarlingHub = _G.EtherealHub
    end)
end

-- ============================================================
-- LUCIDE / TAB ICONS
-- ============================================================
local WINDUI_LUCIDE_FALLBACK = {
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

local function ApplyTabIcon(imageLabel, tabKey)
    pcall(function()
        imageLabel.Image = WINDUI_LUCIDE_FALLBACK[tabKey] or "rbxassetid://98755624629571"
    end)
end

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
local ApplyWallpaperByIndex = nil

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
    introGui.Name = "EtherealHub_IntroGui"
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
-- MODERN GLASS UI FRAMEWORK
-- ============================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "EtherealHub_UI"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 10000
ScreenGui.IgnoreGuiInset = true
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() ScreenGui.Parent = parentGui end)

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
FPSPingOverlay.Name = "EtherealHub_FPSPingOverlay"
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
    Notify("Server", "Reconnecting to server...", 3, true)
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
Main.Name = "EtherealHub_MainWindow"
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

-- Single unified frame loop for Rainbow theme + Live Wallpaper motion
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
    IsScriptRunning = false
    StopRainAnimation()
    SetFPSPingVisible(false)
    MovementEngine.ResetAll()
    HakiController.DisableAll()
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
    Macro = 3200,
    Soru = 1100,
    Esp = 1150,
    Widgets = 1650,
    Config = 1650,
    AutoSave = 1050,
    Themes = 1550,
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
    pList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        UpdatePageCanvas(page)
    end)

    local dbtn = Instance.new("TextButton", BottomDock)
    dbtn.Name = "Dock_" .. tabId
    dbtn.LayoutOrder = orderIndex
    dbtn.Size = UDim2.new(1, 0, 0, 27)
    dbtn.BackgroundColor3 = Color3.fromRGB(22, 22, 36)
    dbtn.BackgroundTransparency = 0.55
    dbtn.Text = ""
    dbtn.AutoButtonColor = false
    dbtn.Active = true
    dbtn.ZIndex = 16
    Instance.new("UICorner", dbtn).CornerRadius = UDim.new(0, 8)

    local dStroke = Instance.new("UIStroke", dbtn)
    dStroke.Color = Color3.fromRGB(52, 50, 76)
    dStroke.Thickness = 0.8
    dStroke.Transparency = 0.25

    local activePill = Instance.new("Frame", dbtn)
    activePill.Name = "ActivePill"
    activePill.Size = UDim2.new(0, 3, 0, 15)
    activePill.Position = UDim2.new(0, 3, 0.5, -7.5)
    activePill.BackgroundColor3 = CurrentAccent
    activePill.BackgroundTransparency = 1
    activePill.BorderSizePixel = 0
    activePill.ZIndex = 18
    Instance.new("UICorner", activePill).CornerRadius = UDim.new(1, 0)
    RegisterThemeFill(activePill)

    local iconImg = Instance.new("ImageLabel", dbtn)
    iconImg.Name = "TabIcon"
    iconImg.Size = UDim2.fromOffset(14, 14)
    iconImg.Position = UDim2.new(0, 10, 0.5, -7)
    iconImg.BackgroundTransparency = 1
    iconImg.ImageColor3 = Color3.fromRGB(200, 198, 226)
    iconImg.ScaleType = Enum.ScaleType.Fit
    iconImg.ZIndex = 17
    ApplyTabIcon(iconImg, tabId)

    local lbl = Instance.new("TextLabel", dbtn)
    lbl.Name = "TabLabel"
    lbl.Size = UDim2.new(1, -28, 1, 0)
    lbl.Position = UDim2.new(0, 26, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = tabName
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 10
    lbl.TextColor3 = Color3.fromRGB(235, 234, 250)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    lbl.ZIndex = 17

    Pages[tabId] = page
    DockButtons[tabId] = { btn = dbtn, stroke = dStroke, pill = activePill, icon = iconImg, label = lbl, id = tabId }

    ConnectButton(dbtn, function()
        SelectTabById(tabId)
    end)

    return page
end

local function CreateTab(name, iconId)
    TabOrderCounter = TabOrderCounter + 1
    local tabId = iconId or name
    return BuildTabEntity(tabId, name, TabOrderCounter)
end

for idx, tabMeta in ipairs(TABS_MANIFEST) do
    TabOrderCounter = idx
    BuildTabEntity(tabMeta.id, tabMeta.name, idx)
end

local function CreateSection(parent, titleText)
    local card = Instance.new("Frame", parent)
    card.Name = "Section_" .. tostring(titleText):gsub("%W", "")
    card.Size = UDim2.new(1, 0, 0, 34)
    card.BackgroundColor3 = Color3.fromRGB(16, 16, 28)
    card.BackgroundTransparency = 0.42
    card.BorderSizePixel = 0
    card.ClipsDescendants = true
    card.ZIndex = 11
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)
    table.insert(GlassFrames, card)

    local stroke = Instance.new("UIStroke", card)
    stroke.Color = Color3.fromRGB(60, 60, 88)
    stroke.Thickness = 0.8
    stroke.Transparency = 0.45

    local pad = Instance.new("UIPadding", card)
    pad.PaddingTop = UDim.new(0, 8)
    pad.PaddingBottom = UDim.new(0, 8)
    pad.PaddingLeft = UDim.new(0, 10)
    pad.PaddingRight = UDim.new(0, 10)

    local list = Instance.new("UIListLayout", card)
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Padding = UDim.new(0, 5)
    list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        UpdateCardGeometry(card)
    end)

    local lbl = Instance.new("TextLabel", card)
    lbl.LayoutOrder = -100
    lbl.Size = UDim2.new(1, 0, 0, 15)
    lbl.BackgroundTransparency = 1
    lbl.Text = string.upper(titleText)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 9.5
    lbl.TextColor3 = CurrentAccent
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 12
    RegisterThemeText(lbl)

    UpdateCardGeometry(card)
    return card
end

local function CreateLabel(parent, text)
    local lbl = Instance.new("TextLabel", parent)
    lbl.Size = UDim2.new(1, 0, 0, 17)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.Font = CurrentFont
    lbl.TextSize = 10.5
    lbl.TextColor3 = Color3.fromRGB(205, 205, 225)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextWrapped = true
    lbl.ZIndex = 12
    if parent and parent:IsA("Frame") then UpdateCardGeometry(parent) end
    return lbl
end

local function CreateButton(parent, text, callback)
    local btn = Instance.new("TextButton", parent)
    btn.Size = UDim2.new(1, 0, 0, 27)
    btn.BackgroundColor3 = Color3.fromRGB(24, 24, 38)
    btn.BackgroundTransparency = 0.35
    btn.Text = text
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 10.5
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.AutoButtonColor = false
    btn.Active = true
    btn.ZIndex = 12
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    local str = Instance.new("UIStroke", btn)
    str.Color = Color3.fromRGB(70, 70, 100)
    str.Thickness = 0.8

    ConnectButton(btn, function()
        TweenService:Create(btn, TweenInfo.new(0.08), { BackgroundColor3 = CurrentAccent, BackgroundTransparency = 0.25 }):Play()
        task.delay(0.12, function()
            if btn and btn.Parent then
                TweenService:Create(btn, TweenInfo.new(0.14), { BackgroundColor3 = Color3.fromRGB(24, 24, 38), BackgroundTransparency = 0.35 }):Play()
            end
        end)
        if callback then callback() end
    end)

    if parent and parent:IsA("Frame") then UpdateCardGeometry(parent) end
    return btn
end

local function CreateToggle(parent, text, default, callback)
    local state = (default == true)
    local row = Instance.new("Frame", parent)
    row.Size = UDim2.new(1, 0, 0, 27)
    row.BackgroundColor3 = Color3.fromRGB(22, 22, 36)
    row.BackgroundTransparency = 0.45
    row.ZIndex = 12
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel", row)
    lbl.Size = UDim2.new(1, -56, 1, 0)
    lbl.Position = UDim2.fromOffset(10, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.Font = CurrentFont
    lbl.TextSize = 10.5
    lbl.TextColor3 = Color3.fromRGB(235, 235, 250)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    lbl.ZIndex = 13

    local pill = Instance.new("TextButton", row)
    pill.Size = UDim2.fromOffset(38, 19)
    pill.Position = UDim2.new(1, -46, 0.5, -9.5)
    pill.BackgroundColor3 = state and CurrentAccent or Color3.fromRGB(45, 45, 65)
    pill.BackgroundTransparency = 0.15
    pill.Text = ""
    pill.AutoButtonColor = false
    pill.Active = true
    pill.ZIndex = 13
    Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)
    if state then ActiveToggles[pill] = true end

    local knob = Instance.new("Frame", pill)
    knob.Size = UDim2.fromOffset(15, 15)
    knob.Position = state and UDim2.new(1, -17, 0.5, -7.5) or UDim2.fromOffset(2, 2)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.ZIndex = 14
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local function applyState(newState, silent)
        state = (newState == true)
        SetActiveToggle(pill, state)
        if not state then pill.BackgroundColor3 = Color3.fromRGB(45, 45, 65) end
        TweenService:Create(knob, TweenInfo.new(0.16, Enum.EasingStyle.Quart), {
            Position = state and UDim2.new(1, -17, 0.5, -7.5) or UDim2.fromOffset(2, 2)
        }):Play()
        if not silent and callback then callback(state) end
    end

    ConnectButton(pill, function()
        applyState(not state, false)
    end)

    if parent and parent:IsA("Frame") then UpdateCardGeometry(parent) end

    return {
        SetState = function(v) applyState(v, true) end,
        Set = function(v, silent) applyState(v, silent) end,
        Get = function() return state end
    }
end

local function CreateSlider(parent, text, minVal, maxVal, defaultVal, callback)
    local val = math.clamp(defaultVal or minVal, minVal, maxVal)
    local container = Instance.new("Frame", parent)
    container.Size = UDim2.new(1, 0, 0, 36)
    container.BackgroundColor3 = Color3.fromRGB(22, 22, 36)
    container.BackgroundTransparency = 0.45
    container.ZIndex = 12
    Instance.new("UICorner", container).CornerRadius = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel", container)
    lbl.Size = UDim2.new(1, -20, 0, 15)
    lbl.Position = UDim2.fromOffset(10, 3)
    lbl.BackgroundTransparency = 1
    lbl.Text = text .. ": " .. tostring(val)
    lbl.Font = CurrentFont
    lbl.TextSize = 10
    lbl.TextColor3 = Color3.fromRGB(220, 220, 240)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 13

    local track = Instance.new("TextButton", container)
    track.Size = UDim2.new(1, -20, 0, 7)
    track.Position = UDim2.fromOffset(10, 22)
    track.BackgroundColor3 = Color3.fromRGB(42, 42, 62)
    track.Text = ""
    track.AutoButtonColor = false
    track.Active = true
    track.ZIndex = 13
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame", track)
    fill.Size = UDim2.fromScale((val - minVal) / math.max(maxVal - minVal, 0.001), 1)
    fill.BackgroundColor3 = CurrentAccent
    fill.ZIndex = 14
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
    RegisterThemeFill(fill)

    local function setVal(newVal, silent)
        val = math.clamp(math.floor((newVal + 0.5) * 100) / 100, minVal, maxVal)
        if maxVal - minVal >= 5 then val = math.floor(val + 0.5) end
        local pct = math.clamp((val - minVal) / math.max(maxVal - minVal, 0.001), 0, 1)
        fill.Size = UDim2.fromScale(pct, 1)
        lbl.Text = text .. ": " .. tostring(val)
        if not silent and callback then callback(val) end
    end

    local sliding = false
    local function updateFromInput(input)
        local relX = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        setVal(minVal + (maxVal - minVal) * relX, false)
    end

    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliding = true
            updateFromInput(input)
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then sliding = false end
            end)
        end
    end)
    trackConn(UserInputService.InputChanged:Connect(function(input)
        if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateFromInput(input)
        end
    end))

    if parent and parent:IsA("Frame") then UpdateCardGeometry(parent) end

    return {
        Set = function(v, silent) setVal(v, silent) end,
        Get = function() return val end
    }
end

local function CreateDropdown(parent, text, options, defaultVal, callback)
    local idx = 1
    for i, opt in ipairs(options) do
        if opt == defaultVal then idx = i break end
    end
    local current = options[idx] or options[1]

    local btn = Instance.new("TextButton", parent)
    btn.Size = UDim2.new(1, 0, 0, 27)
    btn.BackgroundColor3 = Color3.fromRGB(24, 24, 38)
    btn.BackgroundTransparency = 0.35
    btn.Text = text .. ": " .. tostring(current)
    btn.Font = CurrentFont
    btn.TextSize = 10.5
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.AutoButtonColor = false
    btn.Active = true
    btn.ZIndex = 12
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    local str = Instance.new("UIStroke", btn)
    str.Color = CurrentAccent
    str.Thickness = 0.8
    str.Transparency = 0.45
    RegisterThemeStroke(str)

    local function applyChoice(choice, silent)
        current = choice
        for i, o in ipairs(options) do
            if o == choice then idx = i break end
        end
        btn.Text = text .. ": " .. tostring(current)
        if not silent and callback then callback(current) end
    end

    ConnectButton(btn, function()
        if #options == 0 then return end
        idx = (idx % #options) + 1
        applyChoice(options[idx], false)
    end)

    if parent and parent:IsA("Frame") then UpdateCardGeometry(parent) end

    return {
        Set = function(v, silent) applyChoice(v, silent) end,
        Get = function() return current end
    }
end

-- ============================================================
-- BUILD TABS (HOME, AIMBOT, PVP, MACRO, SORU, ESP, WIDGETS, CONFIG, AUTOSAVE, THEMES)
-- ============================================================
local HomeTab     = Pages.Home     or CreateTab("Home", "Home")
local AimbotTab   = Pages.Aimbot   or CreateTab("Aimbot", "Aimbot")
local PvPTab      = Pages.PvP      or CreateTab("PvP", "PvP")
local MacroTab    = Pages.Macro    or CreateTab("Macro", "Macro")
local SoruTab     = Pages.Soru     or CreateTab("Soru", "Soru")
local EspTab      = Pages.Esp      or CreateTab("Visuals", "Esp")
local WidgetsTab  = Pages.Widgets  or CreateTab("Widgets", "Widgets")
local ConfigTab   = Pages.Config   or CreateTab("Tweaks", "Config")
local AutoSaveTab = Pages.AutoSave or CreateTab("Auto Save", "AutoSave")
local ThemesTab   = Pages.Themes   or CreateTab("Themes", "Themes")

-- 1. HOME TAB
local HomeSec = CreateSection(HomeTab, APP_TITLE .. " (" .. APP_VERSION .. ")")
CreateLabel(HomeSec, "Glass UI + Live Wallpapers + Aimbot + ESP + Soru + Macro")
CreateLabel(HomeSec, "Player: " .. (lp and lp.DisplayName or "Guest"))
CreateButton(HomeSec, "Rejoin Current Server", function()
    RejoinServer()
end)

-- 2. AIMBOT TAB
local AimMainSec = CreateSection(AimbotTab, "Silent Aim & Target")
local PlayerAimToggle = CreateToggle(AimMainSec, "Player Silent Aim", false, function(v)
    if v then PlayerAimbotModule.enable() else PlayerAimbotModule.disable() end
    if TriggerAutoSave then TriggerAutoSave() end
end)
local NPCAimToggle = CreateToggle(AimMainSec, "NPC / Enemy Silent Aim", false, function(v)
    if v then NPCAimbotModule.enable() else NPCAimbotModule.disable() end
    if TriggerAutoSave then TriggerAutoSave() end
end)
local TeamCheckToggle = CreateToggle(AimMainSec, "Team Check", false, function(v)
    PlayerAimbotModule.setTeamCheck(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local HitboxDrop = CreateDropdown(AimMainSec, "Hitbox Part", { "Head", "HumanoidRootPart", "UpperTorso" }, "Head", function(v)
    PlayerAimbotModule.setHitbox(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local AimModeDrop = CreateDropdown(AimMainSec, "Aim Mode", { "360", "FOV", "180" }, "360", function(v)
    PlayerAimbotModule.setAimMode(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local PrioDrop = CreateDropdown(AimMainSec, "Priority", { "Nearest", "Low HP", "Looking At Me" }, "Nearest", function(v)
    PlayerAimbotModule.setPriority(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local RangeSlider = CreateSlider(AimMainSec, "Max Range", 100, 3000, 1000, function(v)
    PlayerAimbotModule.setMaxRange(v)
    NPCAimbotModule.setMaxRange(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local PredToggle = CreateToggle(AimMainSec, "Velocity Prediction", true, function(v)
    PlayerAimbotModule.setPrediction(v, nil)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local PredSlider = CreateSlider(AimMainSec, "Prediction Amount", 0, 0.35, 0.12, function(v)
    PlayerAimbotModule.setPrediction(nil, v)
    if TriggerAutoSave then TriggerAutoSave() end
end)

local AimVisualSec = CreateSection(AimbotTab, "FOV Circle & Tracers")
local FOVToggle = CreateToggle(AimVisualSec, "Show FOV Circle", false, function(v)
    if v then FOVModule.enable() else FOVModule.disable() end
    if TriggerAutoSave then TriggerAutoSave() end
end)
local FOVRadiusSlider = CreateSlider(AimVisualSec, "FOV Radius", 20, 600, 100, function(v)
    FOVModule.setRadius(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local FOVModeDrop = CreateDropdown(AimVisualSec, "FOV Origin", { "Center", "Mouse" }, "Center", function(v)
    FOVModule.setMode(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local TracerToggle = CreateToggle(AimVisualSec, "Show Target Tracers", false, function(v)
    if v then TracersModule.enable() else TracersModule.disable() end
    if TriggerAutoSave then TriggerAutoSave() end
end)

local AimBlacklistSec = CreateSection(AimbotTab, "Skill Key Blacklist (Melee)")
local BlkMeleeZ = CreateToggle(AimBlacklistSec, "Blacklist Melee [Z]", false, function(v)
    BlacklistModule.set("Melee", "Z", v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local BlkMeleeX = CreateToggle(AimBlacklistSec, "Blacklist Melee [X]", false, function(v)
    BlacklistModule.set("Melee", "X", v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local BlkMeleeC = CreateToggle(AimBlacklistSec, "Blacklist Melee [C]", false, function(v)
    BlacklistModule.set("Melee", "C", v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
CreateButton(AimBlacklistSec, "Reset All Blacklists", function()
    BlacklistModule.reset()
    BlkMeleeZ.Set(false, true)
    BlkMeleeX.Set(false, true)
    BlkMeleeC.Set(false, true)
    Notify("Blacklist", "Cleared all blacklisted skill keys.")
    if TriggerAutoSave then TriggerAutoSave() end
end)

-- 3. PVP TAB
local PvPAttackSec = CreateSection(PvPTab, "Fast Attack & Gun M1")
local FastAtkToggle = CreateToggle(PvPAttackSec, "Fast Attack Burst", false, function(v)
    if v then
        FastAttackEngine.enable()
        FastAttackModule.enable()
    else
        FastAttackEngine.disable()
        FastAttackModule.disable()
    end
    if TriggerAutoSave then TriggerAutoSave() end
end)
local FastAtkCdSlider = CreateSlider(PvPAttackSec, "Fast Attack Delay (s)", 0.02, 0.25, 0.045, function(v)
    FastAttackEngine.Cooldown = v
    FastAttackModule.ClickDelay = v
    if TriggerAutoSave then TriggerAutoSave() end
end)
local FastAtkRangeSlider = CreateSlider(PvPAttackSec, "Fast Attack Range", 20, 150, 65, function(v)
    FastAttackEngine.Range = v
    FastAttackModule.Distance = v
    if TriggerAutoSave then TriggerAutoSave() end
end)
local DragonM1Toggle = CreateToggle(PvPAttackSec, "Dragon Gun M1 Auto-Fire", false, function(v)
    DragonGunModule.SetEnabled(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local DragonKeyToggle = CreateToggle(PvPAttackSec, "Dragon Gun M1 [G] Keybind", false, function(v)
    DragonGunModule.SetKeybindEnabled(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local DragonShotsSlider = CreateSlider(PvPAttackSec, "Dragon Shots / Frame", 1, 10, 3, function(v)
    _G.G_ShotsPerFrame = v
    if TriggerAutoSave then TriggerAutoSave() end
end)

local HakiSec = CreateSection(PvPTab, "Auto Buso, Ken, V3 & V4")
local AutoBusoToggle = CreateToggle(HakiSec, "Auto Buso (Aura)", false, function(v)
    HakiController.SetAutoBuso(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local AutoKenToggle = CreateToggle(HakiSec, "Auto Ken (Observation)", false, function(v)
    HakiController.SetAutoKen(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local AutoV3Toggle = CreateToggle(HakiSec, "Auto Race V3", false, function(v)
    HakiController.SetAutoV3(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local AutoV4Toggle = CreateToggle(HakiSec, "Auto Race V4 / Awakening", false, function(v)
    HakiController.SetAutoV4(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)

-- 4. MACRO TAB
local MacroMainSec = CreateSection(MacroTab, "Smart Combo Macro")
local MacroStatusLbl = CreateLabel(MacroMainSec, "Status: " .. MacroEngine.Status)
MacroEngine.setStatusCallback(function(st)
    if MacroStatusLbl and MacroStatusLbl.Parent then
        MacroStatusLbl.Text = "Status: " .. tostring(st)
    end
end)

local MacroEnableToggle = CreateToggle(MacroMainSec, "Enable Macro Trigger ([F] / Widget)", false, function(v)
    MacroEngine.toggle(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local MacroLoopToggle = CreateToggle(MacroMainSec, "Loop Combo Sequence", false, function(v)
    MacroEngine.Loop = v
    MacroEngine.LoopMode = v
    if TriggerAutoSave then TriggerAutoSave() end
end)
local MacroSlotDrop = CreateDropdown(MacroMainSec, "Combo Slot", { "1", "2", "3", "4", "5" }, "1", function(v)
    MacroEngine.ActiveSlot = tonumber(v) or 1
    MacroEngine.Blocks = MacroEngine.Slots[MacroEngine.ActiveSlot].Blocks
    if TriggerAutoSave then TriggerAutoSave() end
end)
local MacroMobileBtnToggle = CreateToggle(MacroMainSec, "Floating Macro Button", false, function(v)
    MacroEngine.ensureMobileButton(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
CreateButton(MacroMainSec, "Start / Stop Macro Now", function()
    MacroEngine.executeCombo()
end)

local MacroBlocksSec = CreateSection(MacroTab, "Blocks 1 - 5 Quick Config")
for bIdx = 1, 5 do
    local blk = MacroEngine.Blocks[bIdx]
    CreateToggle(MacroBlocksSec, "Block " .. bIdx .. " (" .. blk.Weapon .. " [" .. blk.Skill .. "])", blk.Enabled, function(v)
        MacroEngine.setSlot(bIdx, nil, nil, v)
        if TriggerAutoSave then TriggerAutoSave() end
    end)
    CreateDropdown(MacroBlocksSec, "B" .. bIdx .. " Weapon", { "Melee", "Sword", "Fruit", "Gun", "None" }, blk.Weapon, function(v)
        MacroEngine.setSlot(bIdx, v, nil, nil)
        if TriggerAutoSave then TriggerAutoSave() end
    end)
    CreateDropdown(MacroBlocksSec, "B" .. bIdx .. " Skill", { "Z", "X", "C", "V", "F", "Jump", "None" }, blk.Skill, function(v)
        MacroEngine.setSlot(bIdx, nil, v, nil)
        if TriggerAutoSave then TriggerAutoSave() end
    end)
end

-- 5. SORU TAB
local SoruSec = CreateSection(SoruTab, "Flashstep / Soru Controller")
local SoruInfToggle = CreateToggle(SoruSec, "Infinite Soru / Flashstep", false, function(v)
    SoruController.setInfinite(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local SoruAimToggle = CreateToggle(SoruSec, "Soru Mouse Aimbot", false, function(v)
    SoruController.setAimbot(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local SoruComboToggle = CreateToggle(SoruSec, "Auto Skill After Soru ([R])", false, function(v)
    SoruController.setSkillCombo(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local SoruWeaponDrop = CreateDropdown(SoruSec, "Soru Skill Weapon", { "Fruit", "Melee", "Sword", "Gun" }, "Fruit", function(v)
    SoruController.SkillWeapon = v
    if TriggerAutoSave then TriggerAutoSave() end
end)
local SoruKeyDrop = CreateDropdown(SoruSec, "Soru Skill Key", { "Z", "X", "C", "V", "F" }, "Z", function(v)
    SoruController.SkillKey = v
    if TriggerAutoSave then TriggerAutoSave() end
end)
local SoruDelaySlider = CreateSlider(SoruSec, "Soru Skill Delay (s)", 0.05, 1.0, 0.25, function(v)
    SoruController.SkillDelay = v
    if TriggerAutoSave then TriggerAutoSave() end
end)

-- 6. VISUALS / ESP TAB
local ESPSec = CreateSection(EspTab, "PvP Player ESP")
local ESPEnabledToggle = CreateToggle(ESPSec, "Enable Player ESP", false, function(v)
    ESPModule.toggle(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local ESPStyleDrop = CreateDropdown(ESPSec, "ESP Style", { "2D Boxes", "Overhead Billboard" }, "2D Boxes", function(v)
    ESPModule.Style = v
    if TriggerAutoSave then TriggerAutoSave() end
end)
local ESPBoxesToggle = CreateToggle(ESPSec, "Boxes & Health Bar", true, function(v)
    ESPModule.Boxes = v
    ESPModule.Health = v
    if TriggerAutoSave then TriggerAutoSave() end
end)
local ESPNamesToggle = CreateToggle(ESPSec, "Names, Level & Distance", true, function(v)
    ESPModule.Names = v
    ESPModule.Level = v
    ESPModule.Distance = v
    if TriggerAutoSave then TriggerAutoSave() end
end)
local ESPInfoToggle = CreateToggle(ESPSec, "Fruit, Bounty & Tool", true, function(v)
    ESPModule.Fruit = v
    ESPModule.Bounty = v
    ESPModule.Tool = v
    if TriggerAutoSave then TriggerAutoSave() end
end)
local ESPChamsToggle = CreateToggle(ESPSec, "Highlight Chams", false, function(v)
    ESPModule.Chams = v
    if TriggerAutoSave then TriggerAutoSave() end
end)
local ESPTracersToggle = CreateToggle(ESPSec, "ESP Tracers", false, function(v)
    ESPModule.Tracers = v
    if TriggerAutoSave then TriggerAutoSave() end
end)

-- 7. WIDGETS TAB
local WidgetSec = CreateSection(WidgetsTab, "Floating Action Widgets")
local LockWidgetsToggle = CreateToggle(WidgetSec, "Lock Widget Positions", false, function(v)
    FloatingWidgetModule.LockAll(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local ShowSuperJumpWidgetToggle = CreateToggle(WidgetSec, "Show Super Jump Widget", false, function(v)
    ExtraWidgetsModule.SetSuperJumpWidgetVisible(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local ShowCamlockWidgetToggle = CreateToggle(WidgetSec, "Show Camlock Widget", false, function(v)
    ExtraWidgetsModule.SetCamlockWidgetVisible(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local ShowDragonWidgetToggle = CreateToggle(WidgetSec, "Show Dragon Gun M1 Widget", false, function(v)
    DragonGunModule.SetWidgetVisible(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local ShowSanguineWidgetToggle = CreateToggle(WidgetSec, "Show Sanguine Boost Widget", false, function(v)
    ExtraWidgetsModule.SetSanguineWidgetVisible(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)

-- 8. TWEAKS / CONFIG TAB
local MoveSec = CreateSection(ConfigTab, "Movement & Mobility")
local WalkSpeedToggle = CreateToggle(MoveSec, "Custom WalkSpeed", false, function(v)
    MovementEngine.SetWalkSpeed(v, nil)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local WalkSpeedSlider = CreateSlider(MoveSec, "WalkSpeed Value", 16, 350, 150, function(v)
    MovementEngine.SetWalkSpeedValue(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local SuperJumpToggle = CreateToggle(MoveSec, "Super Jump Mode", false, function(v)
    MovementEngine.SetSuperJump(v, nil)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local SuperJumpPowerSlider = CreateSlider(MoveSec, "Super Jump Power", 60, 450, 216, function(v)
    MovementEngine.SetSuperJumpPower(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
CreateButton(MoveSec, "Execute Super Jump Now", function()
    MovementEngine.DoSuperJump()
end)
local InfJumpToggle = CreateToggle(MoveSec, "Infinite Jump", false, function(v)
    MovementEngine.SetInfiniteJump(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local NoclipToggle = CreateToggle(MoveSec, "Noclip", false, function(v)
    MovementEngine.SetNoclip(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local WaterWalkToggle = CreateToggle(MoveSec, "Walk on Water", false, function(v)
    MovementEngine.SetWalkOnWater(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local AntiLavaToggle = CreateToggle(MoveSec, "Anti Lava", false, function(v)
    MovementEngine.SetAntiLava(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local FlyToggle = CreateToggle(MoveSec, "Flight Mode", false, function(v)
    MovementEngine.SetFly(v, nil)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local FlySpeedSlider = CreateSlider(MoveSec, "Fly Speed", 20, 250, 70, function(v)
    MovementEngine.SetFlySpeed(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)

local PerfSec = CreateSection(ConfigTab, "Performance & Client Tweaks")
local FFlagsToggle = CreateToggle(PerfSec, "FPS Boost & FFlags", false, function(v)
    ClientTweaks.SetFFlags1(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local NoAnimToggle = CreateToggle(PerfSec, "Disable Idle/Move Anims", false, function(v)
    ClientTweaks.SetNoAnimations(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local NoShakeToggle = CreateToggle(PerfSec, "Disable Camera Shake", false, function(v)
    ClientTweaks.SetNoCameraShake(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local MuteMusicToggle = CreateToggle(PerfSec, "Mute Background Music", false, function(v)
    ClientTweaks.SetMuteBackgroundMusic(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
local FPSOverlayToggle = CreateToggle(PerfSec, "Show FPS & Ping Counter", false, function(v)
    SetFPSPingVisible(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)

-- 9. AUTO SAVE TAB
local CONFIG_FOLDER = "EtherealHub_Configs"
local CONFIG_FILE = CONFIG_FOLDER .. "/autosave_config.json"
local AutoSaveEnabled = true

local function collectConfigTable()
    return {
        theme = CurrentThemeName,
        font = CurrentFontName,
        wallpaperIdx = currentBgIdx,
        liveWallpaperMode = LiveWallpaperMode,
        liveWallpaperSpeed = LiveWallpaperSpeed,
        rainEnabled = RainEnabled,
        maxRainDrops = MaxRainDrops,
        playerAim = AimbotCore.PlayerAimEnabled,
        npcAim = AimbotCore.NPCAimEnabled,
        teamCheck = AimbotCore.TeamCheck,
        hitbox = AimbotCore.TargetHitbox,
        aimMode = AimbotCore.AimMode,
        priority = AimbotCore.TargetPriority,
        maxRange = AimbotCore.MaxRange,
        prediction = AimbotCore.PredictionEnabled,
        predictionAmount = AimbotCore.PredictionAmount,
        fovVisible = AimbotCore.FOV.Visible,
        fovRadius = AimbotCore.getFOVRadius(),
        fovMode = AimbotCore.FOV.Mode,
        tracersVisible = AimbotCore.Tracers.Visible,
        fastAttack = FastAttackEngine.Enabled,
        fastAttackDelay = FastAttackEngine.Cooldown,
        fastAttackRange = FastAttackEngine.Range,
        dragonGunM1 = _G.G_DragonGunM1 == true,
        dragonKeybind = _G.DarlingX_DragonM1Enabled == true,
        dragonShots = _G.G_ShotsPerFrame or 3,
        autoBuso = HakiController.AutoBusoEnabled,
        autoKen = HakiController.AutoKenEnabled,
        autoV3 = HakiController.AutoV3Enabled,
        autoV4 = HakiController.AutoV4Enabled,
        macroEnabled = MacroEngine.Enabled,
        macroLoop = MacroEngine.Loop,
        macroSlot = MacroEngine.ActiveSlot,
        macroMobileBtn = MacroEngine.ShowMobileButton,
        soruInf = SoruController.InfiniteEnabled,
        soruAim = SoruController.AimbotEnabled,
        soruCombo = SoruController.SkillComboEnabled,
        soruWeapon = SoruController.SkillWeapon,
        soruKey = SoruController.SkillKey,
        soruDelay = SoruController.SkillDelay,
        espEnabled = ESPModule.Enabled,
        espStyle = ESPModule.Style,
        espBoxes = ESPModule.Boxes,
        espNames = ESPModule.Names,
        espInfo = ESPModule.Fruit,
        espChams = ESPModule.Chams,
        espTracers = ESPModule.Tracers,
        lockWidgets = FloatingWidgetModule.Locked,
        walkSpeedEnabled = MovementEngine.WalkSpeedEnabled,
        walkSpeedVal = MovementEngine.WalkSpeedValue,
        superJumpEnabled = MovementEngine.SuperJumpEnabled,
        superJumpPower = MovementEngine.SuperJumpPower,
        infJump = MovementEngine.InfiniteJumpEnabled,
        noclip = MovementEngine.NoclipEnabled,
        walkOnWater = MovementEngine.WalkOnWaterEnabled,
        antiLava = MovementEngine.AntiLavaEnabled,
        flyEnabled = MovementEngine.FlyEnabled,
        flySpeed = MovementEngine.FlySpeed,
        fflags = ClientTweaks.FFlags1Enabled,
        noAnim = ClientTweaks.NoAnimEnabled,
        noShake = ClientTweaks.NoCameraShakeEnabled,
        muteMusic = ClientTweaks.MuteBackgroundMusicEnabled,
        showFPS = _G.MMHub_ShowFPS == true,
    }
end

local function SaveConfigToDisk(manual)
    if suspendSave and not manual then return end
    if not AutoSaveEnabled and not manual then return end
    if not exWriteFile then return end
    pcall(function()
        if exMakeFolder and exIsFolder then
            if not exIsFolder(CONFIG_FOLDER) then
                exMakeFolder(CONFIG_FOLDER)
            end
        end
        local encoded = HttpService:JSONEncode(collectConfigTable())
        exWriteFile(CONFIG_FILE, encoded)
        if manual then
            Notify("Auto Save", "Configuration saved.", 2, true)
        end
    end)
end

local function applyConfigTable(cfg)
    if type(cfg) ~= "table" then return end
    suspendSave = true
    pcall(function()
        if cfg.theme and THEMES[cfg.theme] then ApplyTheme(cfg.theme) end
        if cfg.font then ApplyFont(cfg.font) end
        if type(cfg.wallpaperIdx) == "number" and ApplyWallpaperByIndex then
            ApplyWallpaperByIndex(cfg.wallpaperIdx, true)
        end
        if cfg.liveWallpaperMode then LiveWallpaperMode = tostring(cfg.liveWallpaperMode) end
        if type(cfg.liveWallpaperSpeed) == "number" then LiveWallpaperSpeed = cfg.liveWallpaperSpeed end
        if type(cfg.rainEnabled) == "boolean" then
            RainEnabled = cfg.rainEnabled
            if RainEnabled and Main.Visible then StartRainAnimation() else StopRainAnimation() end
        end
        if type(cfg.maxRainDrops) == "number" then MaxRainDrops = cfg.maxRainDrops end

        if type(cfg.playerAim) == "boolean" then
            PlayerAimToggle.Set(cfg.playerAim, true)
            if cfg.playerAim then PlayerAimbotModule.enable() else PlayerAimbotModule.disable() end
        end
        if type(cfg.npcAim) == "boolean" then
            NPCAimToggle.Set(cfg.npcAim, true)
            if cfg.npcAim then NPCAimbotModule.enable() else NPCAimbotModule.disable() end
        end
        if type(cfg.teamCheck) == "boolean" then
            TeamCheckToggle.Set(cfg.teamCheck, true)
            PlayerAimbotModule.setTeamCheck(cfg.teamCheck)
        end
        if cfg.hitbox then
            HitboxDrop.Set(cfg.hitbox, true)
            PlayerAimbotModule.setHitbox(cfg.hitbox)
        end
        if cfg.aimMode then
            AimModeDrop.Set(cfg.aimMode, true)
            PlayerAimbotModule.setAimMode(cfg.aimMode)
        end
        if cfg.priority then
            PrioDrop.Set(cfg.priority, true)
            PlayerAimbotModule.setPriority(cfg.priority)
        end
        if type(cfg.maxRange) == "number" then
            RangeSlider.Set(cfg.maxRange, true)
            PlayerAimbotModule.setMaxRange(cfg.maxRange)
            NPCAimbotModule.setMaxRange(cfg.maxRange)
        end
        if type(cfg.prediction) == "boolean" then
            PredToggle.Set(cfg.prediction, true)
            PlayerAimbotModule.setPrediction(cfg.prediction, nil)
        end
        if type(cfg.predictionAmount) == "number" then
            PredSlider.Set(cfg.predictionAmount, true)
            PlayerAimbotModule.setPrediction(nil, cfg.predictionAmount)
        end
        if type(cfg.fovVisible) == "boolean" then
            FOVToggle.Set(cfg.fovVisible, true)
            if cfg.fovVisible then FOVModule.enable() else FOVModule.disable() end
        end
        if type(cfg.fovRadius) == "number" then
            FOVRadiusSlider.Set(cfg.fovRadius, true)
            FOVModule.setRadius(cfg.fovRadius)
        end
        if cfg.fovMode then
            FOVModeDrop.Set(cfg.fovMode, true)
            FOVModule.setMode(cfg.fovMode)
        end
        if type(cfg.tracersVisible) == "boolean" then
            TracerToggle.Set(cfg.tracersVisible, true)
            if cfg.tracersVisible then TracersModule.enable() else TracersModule.disable() end
        end

        if type(cfg.fastAttack) == "boolean" then
            FastAtkToggle.Set(cfg.fastAttack, true)
            if cfg.fastAttack then FastAttackEngine.enable(); FastAttackModule.enable() else FastAttackEngine.disable(); FastAttackModule.disable() end
        end
        if type(cfg.fastAttackDelay) == "number" then
            FastAtkCdSlider.Set(cfg.fastAttackDelay, true)
            FastAttackEngine.Cooldown = cfg.fastAttackDelay
            FastAttackModule.ClickDelay = cfg.fastAttackDelay
        end
        if type(cfg.fastAttackRange) == "number" then
            FastAtkRangeSlider.Set(cfg.fastAttackRange, true)
            FastAttackEngine.Range = cfg.fastAttackRange
            FastAttackModule.Distance = cfg.fastAttackRange
        end
        if type(cfg.dragonGunM1) == "boolean" then
            DragonM1Toggle.Set(cfg.dragonGunM1, true)
            DragonGunModule.SetEnabled(cfg.dragonGunM1)
        end
        if type(cfg.dragonKeybind) == "boolean" then
            DragonKeyToggle.Set(cfg.dragonKeybind, true)
            DragonGunModule.SetKeybindEnabled(cfg.dragonKeybind)
        end
        if type(cfg.dragonShots) == "number" then
            DragonShotsSlider.Set(cfg.dragonShots, true)
            _G.G_ShotsPerFrame = cfg.dragonShots
        end

        if type(cfg.autoBuso) == "boolean" then AutoBusoToggle.Set(cfg.autoBuso, true); HakiController.SetAutoBuso(cfg.autoBuso) end
        if type(cfg.autoKen) == "boolean" then AutoKenToggle.Set(cfg.autoKen, true); HakiController.SetAutoKen(cfg.autoKen) end
        if type(cfg.autoV3) == "boolean" then AutoV3Toggle.Set(cfg.autoV3, true); HakiController.SetAutoV3(cfg.autoV3) end
        if type(cfg.autoV4) == "boolean" then AutoV4Toggle.Set(cfg.autoV4, true); HakiController.SetAutoV4(cfg.autoV4) end

        if type(cfg.macroEnabled) == "boolean" then MacroEnableToggle.Set(cfg.macroEnabled, true); MacroEngine.toggle(cfg.macroEnabled) end
        if type(cfg.macroLoop) == "boolean" then MacroLoopToggle.Set(cfg.macroLoop, true); MacroEngine.Loop = cfg.macroLoop; MacroEngine.LoopMode = cfg.macroLoop end
        if type(cfg.macroSlot) == "number" then MacroSlotDrop.Set(tostring(cfg.macroSlot), true); MacroEngine.ActiveSlot = cfg.macroSlot end
        if type(cfg.macroMobileBtn) == "boolean" then MacroMobileBtnToggle.Set(cfg.macroMobileBtn, true); MacroEngine.ensureMobileButton(cfg.macroMobileBtn) end

        if type(cfg.soruInf) == "boolean" then SoruInfToggle.Set(cfg.soruInf, true); SoruController.setInfinite(cfg.soruInf) end
        if type(cfg.soruAim) == "boolean" then SoruAimToggle.Set(cfg.soruAim, true); SoruController.setAimbot(cfg.soruAim) end
        if type(cfg.soruCombo) == "boolean" then SoruComboToggle.Set(cfg.soruCombo, true); SoruController.setSkillCombo(cfg.soruCombo) end
        if cfg.soruWeapon then SoruWeaponDrop.Set(cfg.soruWeapon, true); SoruController.SkillWeapon = cfg.soruWeapon end
        if cfg.soruKey then SoruKeyDrop.Set(cfg.soruKey, true); SoruController.SkillKey = cfg.soruKey end
        if type(cfg.soruDelay) == "number" then SoruDelaySlider.Set(cfg.soruDelay, true); SoruController.SkillDelay = cfg.soruDelay end

        if type(cfg.espEnabled) == "boolean" then ESPEnabledToggle.Set(cfg.espEnabled, true); ESPModule.toggle(cfg.espEnabled) end
        if cfg.espStyle then ESPStyleDrop.Set(cfg.espStyle, true); ESPModule.Style = cfg.espStyle end
        if type(cfg.espBoxes) == "boolean" then ESPBoxesToggle.Set(cfg.espBoxes, true); ESPModule.Boxes = cfg.espBoxes; ESPModule.Health = cfg.espBoxes end
        if type(cfg.espNames) == "boolean" then ESPNamesToggle.Set(cfg.espNames, true); ESPModule.Names = cfg.espNames; ESPModule.Level = cfg.espNames; ESPModule.Distance = cfg.espNames end
        if type(cfg.espInfo) == "boolean" then ESPInfoToggle.Set(cfg.espInfo, true); ESPModule.Fruit = cfg.espInfo; ESPModule.Bounty = cfg.espInfo; ESPModule.Tool = cfg.espInfo end
        if type(cfg.espChams) == "boolean" then ESPChamsToggle.Set(cfg.espChams, true); ESPModule.Chams = cfg.espChams end
        if type(cfg.espTracers) == "boolean" then ESPTracersToggle.Set(cfg.espTracers, true); ESPModule.Tracers = cfg.espTracers end

        if type(cfg.lockWidgets) == "boolean" then LockWidgetsToggle.Set(cfg.lockWidgets, true); FloatingWidgetModule.LockAll(cfg.lockWidgets) end

        if type(cfg.walkSpeedEnabled) == "boolean" then WalkSpeedToggle.Set(cfg.walkSpeedEnabled, true); MovementEngine.SetWalkSpeed(cfg.walkSpeedEnabled, nil) end
        if type(cfg.walkSpeedVal) == "number" then WalkSpeedSlider.Set(cfg.walkSpeedVal, true); MovementEngine.SetWalkSpeedValue(cfg.walkSpeedVal) end
        if type(cfg.superJumpEnabled) == "boolean" then SuperJumpToggle.Set(cfg.superJumpEnabled, true); MovementEngine.SetSuperJump(cfg.superJumpEnabled, nil) end
        if type(cfg.superJumpPower) == "number" then SuperJumpPowerSlider.Set(cfg.superJumpPower, true); MovementEngine.SetSuperJumpPower(cfg.superJumpPower) end
        if type(cfg.infJump) == "boolean" then InfJumpToggle.Set(cfg.infJump, true); MovementEngine.SetInfiniteJump(cfg.infJump) end
        if type(cfg.noclip) == "boolean" then NoclipToggle.Set(cfg.noclip, true); MovementEngine.SetNoclip(cfg.noclip) end
        if type(cfg.walkOnWater) == "boolean" then WaterWalkToggle.Set(cfg.walkOnWater, true); MovementEngine.SetWalkOnWater(cfg.walkOnWater) end
        if type(cfg.antiLava) == "boolean" then AntiLavaToggle.Set(cfg.antiLava, true); MovementEngine.SetAntiLava(cfg.antiLava) end
        if type(cfg.flyEnabled) == "boolean" then FlyToggle.Set(cfg.flyEnabled, true); MovementEngine.SetFly(cfg.flyEnabled, nil) end
        if type(cfg.flySpeed) == "number" then FlySpeedSlider.Set(cfg.flySpeed, true); MovementEngine.SetFlySpeed(cfg.flySpeed) end

        if type(cfg.fflags) == "boolean" then FFlagsToggle.Set(cfg.fflags, true); ClientTweaks.SetFFlags1(cfg.fflags) end
        if type(cfg.noAnim) == "boolean" then NoAnimToggle.Set(cfg.noAnim, true); ClientTweaks.SetNoAnimations(cfg.noAnim) end
        if type(cfg.noShake) == "boolean" then NoShakeToggle.Set(cfg.noShake, true); ClientTweaks.SetNoCameraShake(cfg.noShake) end
        if type(cfg.muteMusic) == "boolean" then MuteMusicToggle.Set(cfg.muteMusic, true); ClientTweaks.SetMuteBackgroundMusic(cfg.muteMusic) end
        if type(cfg.showFPS) == "boolean" then FPSOverlayToggle.Set(cfg.showFPS, true); SetFPSPingVisible(cfg.showFPS) end
    end)
    suspendSave = false
end

local function LoadConfigFromDisk()
    if not (exIsFile and exReadFile) then return false end
    local ok, raw = pcall(function()
        if exIsFile(CONFIG_FILE) then
            return exReadFile(CONFIG_FILE)
        end
        return nil
    end)
    if ok and type(raw) == "string" and #raw > 2 then
        local okDecode, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
        if okDecode and type(decoded) == "table" then
            applyConfigTable(decoded)
            return true
        end
    end
    return false
end

TriggerAutoSave = function()
    if suspendSave or not AutoSaveEnabled then return end
    SaveConfigToDisk(false)
end

local AutoSaveSec = CreateSection(AutoSaveTab, "Auto Save & Config")
CreateToggle(AutoSaveSec, "Auto Save Settings", true, function(v)
    AutoSaveEnabled = v
    if v then SaveConfigToDisk(false) end
end)
CreateButton(AutoSaveSec, "Save Config Now", function()
    SaveConfigToDisk(true)
end)
CreateButton(AutoSaveSec, "Load Saved Config", function()
    if LoadConfigFromDisk() then
        Notify("Auto Save", "Loaded saved configuration.", 2, true)
    else
        Notify("Auto Save", "No saved config file found.", 2, true)
    end
end)

-- 10. THEMES, FONTS & WALLPAPERS TAB
local ThemeSec = CreateSection(ThemesTab, "Accent Theme & Font")
local ThemeDrop = CreateDropdown(ThemeSec, "Accent Color", THEME_ORDER, CurrentThemeName, function(v)
    ApplyTheme(v)
end)
local FontDrop = CreateDropdown(ThemeSec, "UI Font", FONT_ORDER, CurrentFontName, function(v)
    ApplyFont(v)
    if TriggerAutoSave then TriggerAutoSave() end
end)
CreateButton(ThemeSec, "Reset Theme to Cyan", function()
    ResetTheme()
    ThemeDrop.Set("Cyan", true)
end)

local wpNames = {}
for _, wp in ipairs(WALLPAPERS) do
    table.insert(wpNames, wp.name)
end

ApplyWallpaperByIndex = function(idx, silent)
    local clamped = math.clamp(tonumber(idx) or 1, 1, #WALLPAPERS)
    currentBgIdx = clamped
    local wp = WALLPAPERS[clamped]
    local assetId = ResolveWallpaperAsset(wp)
    if assetId and assetId ~= "" then
        WallpaperImage.Image = assetId
        WallpaperImage.ImageTransparency = 0.25
        WallpaperDimOverlay.BackgroundTransparency = 0.42
    else
        WallpaperImage.Image = ""
        WallpaperImage.ImageTransparency = 1
        WallpaperDimOverlay.BackgroundTransparency = 0.55
    end
    if not silent then
        Notify("Wallpaper", "Applied: " .. (wp and wp.name or "Default"), 2, false)
    end
end

local WallSec = CreateSection(ThemesTab, "Wallpaper & Motion")
local WallDrop = CreateDropdown(WallSec, "Wallpaper", wpNames, WALLPAPERS[1].name, function(choice)
    for i, wp in ipairs(WALLPAPERS) do
        if wp.name == choice then
            ApplyWallpaperByIndex(i, false)
            break
        end
    end
    if TriggerAutoSave then TriggerAutoSave() end
end)
CreateDropdown(WallSec, "Live Motion", { "Drift", "Pulse", "Cyber Grid", "Static" }, LiveWallpaperMode, function(v)
    LiveWallpaperMode = v
    if TriggerAutoSave then TriggerAutoSave() end
end)
CreateSlider(WallSec, "Motion Speed", 0.2, 3.0, LiveWallpaperSpeed, function(v)
    LiveWallpaperSpeed = v
    if TriggerAutoSave then TriggerAutoSave() end
end)
CreateToggle(WallSec, "Rain Particles", RainEnabled, function(v)
    RainEnabled = v
    if RainEnabled and Main.Visible then
        StartRainAnimation()
    else
        StopRainAnimation()
    end
    if TriggerAutoSave then TriggerAutoSave() end
end)
CreateSlider(WallSec, "Rain Drop Count", 2, RainPoolCapacity, MaxRainDrops, function(v)
    MaxRainDrops = math.clamp(math.floor(v), 1, RainPoolCapacity)
    if RainEnabled and Main.Visible then
        StopRainAnimation()
        StartRainAnimation()
    end
    if TriggerAutoSave then TriggerAutoSave() end
end)

-- Load saved config if available, then select Home tab and open UI
pcall(LoadConfigFromDisk)
SelectTabById("Home")
uiReadyToOpen = true
triggerUIOpen()

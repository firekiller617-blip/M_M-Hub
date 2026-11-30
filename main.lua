--[[
    M_M HUB | Modern Glass UI + Live Wallpapers + Aimbot + ESP + Client Tweaks + Soru + Movement + Widgets + Auto Save + Smart Macro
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

local APP_TITLE = "M_M HUB"
local APP_VERSION = "v4.5"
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

local TriggerAutoSave = nil
local SetDropdownUIByKey = {}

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
    if SetDropdownUIByKey["FontFamily"] then
        SetDropdownUIByKey["FontFamily"](CurrentFontName)
    end
    if TriggerAutoSave then TriggerAutoSave() end
end

local function ApplyTheme(name)
    if not THEMES[name] then return end
    CurrentThemeName = name
    IsRainbowTheme = (name == "Rainbow")
    if not IsRainbowTheme then
        CurrentAccent = THEMES[name]
        UpdateThemeColors()
    end
    if SetDropdownUIByKey["AccentTheme"] then
        SetDropdownUIByKey["AccentTheme"](CurrentThemeName)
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
        return (_G.MMHub and _G.MMHub.Settings and _G.MMHub.Settings.Aim)
            or (_G.DarlingHub and _G.DarlingHub.Settings and _G.DarlingHub.Settings.Aim)
            or Core
    end

    local function getSettingsFOV()
        return (_G.MMHub and _G.MMHub.Settings and _G.MMHub.Settings.FOV)
            or (_G.DarlingHub and _G.DarlingHub.Settings and _G.DarlingHub.Settings.FOV)
            or Core.FOV
    end

    local function getSettingsBlacklist()
        return (_G.MMHub and _G.MMHub.Settings and _G.MMHub.Settings.Blacklist)
            or (_G.DarlingHub and _G.DarlingHub.Settings and _G.DarlingHub.Settings.Blacklist)
    end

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
        if mouse then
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
        if _G.MMHub and _G.MMHub.Settings and _G.MMHub.Settings.Blacklist and _G.MMHub.Settings.Blacklist[category] then
            _G.MMHub.Settings.Blacklist[category][key] = boolState
        end
    end
    function Blacklist.get(category, key)
        return (AimbotCore.BlacklistedKeys[category] and AimbotCore.BlacklistedKeys[category][key]) == true
    end
    function Blacklist.reset()
        for _, keys in pairs(AimbotCore.BlacklistedKeys) do
            for k in pairs(keys) do keys[k] = false end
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
            AimbotCore.TargetHitbox = part
            AimbotCore.TargetPart = part
            if _G.MMHub and _G.MMHub.Settings and _G.MMHub.Settings.Aim then
                _G.MMHub.Settings.Aim.TargetPart = part
            end
        end
    end
    function PlayerAimbot.setTeamCheck(state) AimbotCore.TeamCheck = (state == true) end
    function PlayerAimbot.setPriority(prio)
        if type(prio) == "string" then
            AimbotCore.TargetPriority = prio
            if _G.MMHub and _G.MMHub.Settings and _G.MMHub.Settings.Aim then
                _G.MMHub.Settings.Aim.Priority = prio
            end
        end
    end
    function PlayerAimbot.setAimMode(mode)
        if type(mode) == "string" then
            AimbotCore.AimMode = mode
            if _G.MMHub and _G.MMHub.Settings and _G.MMHub.Settings.Aim then
                _G.MMHub.Settings.Aim.Mode = mode
            end
        end
    end
    function PlayerAimbot.setMaxRange(range)
        if type(range) == "number" then
            AimbotCore.MaxRange = range
            if _G.MMHub and _G.MMHub.Settings and _G.MMHub.Settings.Aim then
                _G.MMHub.Settings.Aim.MaxRange = range
            end
        end
    end
    function PlayerAimbot.setPrediction(enabled, amount)
        if enabled ~= nil then AimbotCore.PredictionEnabled = enabled end
        if type(amount) == "number" then AimbotCore.PredictionAmount = amount end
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
            AimbotCore.MaxRange = range
            if _G.MMHub and _G.MMHub.Settings and _G.MMHub.Settings.Aim then
                _G.MMHub.Settings.Aim.MaxRange = range
            end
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
        gui.Name = "MMHub_FOV"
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
        if _G.MMHub and _G.MMHub.Settings and _G.MMHub.Settings.FOV then
            _G.MMHub.Settings.FOV.Visible = true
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
        if _G.MMHub and _G.MMHub.Settings and _G.MMHub.Settings.FOV then
            _G.MMHub.Settings.FOV.Visible = false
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
        if _G.MMHub and _G.MMHub.Settings and _G.MMHub.Settings.FOV then
            _G.MMHub.Settings.FOV.Mode = currentMode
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
        gui.Name = "MMHub_Tracers_Overlay"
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
            local parentFolder = Workspace:FindFirstChild("MMHubVisuals")
            if not parentFolder then
                parentFolder = Instance.new("Folder")
                parentFolder.Name = "MMHubVisuals"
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
        local existing = parentGui and parentGui:FindFirstChild("MMHub_PvPESPOverlay")
        if existing then
            OverlayGui = existing
            return OverlayGui
        end

        local gui = Instance.new("ScreenGui")
        gui.Name = "MMHub_PvPESPOverlay"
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
        bbg.Name = "MMHubOverheadESP"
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
                    hl.Name = "MMHubChams"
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
        "MMHub/" .. relativePath,
        "DarlingX/" .. relativePath,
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

_G.MMHub = {
    Settings = {
        Aim = {
            Priority = "Nearest",
            Mode = "360",
            MaxRange = 1000,
            TargetPart = "Head",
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
    SoruController = SoruController,
    MovementEngine = MovementEngine,
    MacroEngine = MacroEngine,
    Require = function(_, path) return RequireModule(path) end,
    GetModule = function(path) return RequireModule(path) end,
}
_G.MMHubCombatCore = AimbotCore
_G.DarlingCombatCore = AimbotCore
_G.DarlingMovementEngine = MovementEngine
_G.DarlingMacroEngine = MacroEngine
_G.DarlingX_GetModule = RequireModule
_G.DarlingX = _G.MMHub
_G.DarlingHub = _G.MMHub

if getgenv then
    pcall(function()
        getgenv().MMHub = _G.MMHub
        getgenv().MMHubCombatCore = AimbotCore
        getgenv().DarlingCombatCore = AimbotCore
        getgenv().DarlingMovementEngine = MovementEngine
        getgenv().DarlingMacroEngine = MacroEngine
        getgenv().DarlingX_GetModule = RequireModule
        getgenv().DarlingX = _G.MMHub
        getgenv().DarlingHub = _G.MMHub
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
local CustomWallpaperId = ""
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
-- MODERN GLASS UI FRAMEWORK
-- ============================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MMHub_UI"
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
    iconImg.ImageColor3 = Color3.fromRGB(200, 198, 226)
    iconImg.ZIndex = 17
    ApplyTabIcon(iconImg, tabId)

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

_G.MMHub.Pages = Pages
_G.MMHub.SelectTab = SelectTabById

-- ============================================================
-- UI CONTROLS
-- ============================================================
local PageCardCounters = {}
local CardElementCounters = {}
local SyncedToggleRefs = {}
local SetSliderUIByKey = {}
local SetInputUIByKey = {}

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

    local state = defaultState == true

    local function applyVisual(s, invokeCb)
        state = (s == true)
        SetActiveToggle(toggle, state)
        TweenService:Create(knob, TweenInfo.new(0.14), {
            Position = state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
        }):Play()
        if invokeCb and callback then callback(state) end
    end

    ConnectButton(toggle, function()
        applyVisual(not state, true)
        if syncKey then SetSyncedToggleState(syncKey, state, false) end
        if TriggerAutoSave then TriggerAutoSave() end
    end)

    if syncKey then
        registerSyncedToggle(syncKey, function(nextState, runCb)
            applyVisual(nextState, runCb)
        end)
    end

    UpdateCardGeometry(card)
    return {
        SetState = function(s, skipCb)
            applyVisual(s, not skipCb)
            if syncKey then SetSyncedToggleState(syncKey, s == true, false) end
        end,
        GetState = function() return state end
    }
end

local function AddDropdown(card, labelText, options, defaultOption, callback, uiKey)
    local eCount = (CardElementCounters[card] or 0) + 1
    CardElementCounters[card] = eCount
    local container = Instance.new("Frame", card)
    container.LayoutOrder = eCount
    container.Size = UDim2.new(1, 0, 0, 25)
    container.BackgroundTransparency = 1
    container.ClipsDescendants = false
    container.ZIndex = 12

    local selected = defaultOption or (options and options[1]) or ""

    local btn = Instance.new("TextButton", container)
    btn.Size = UDim2.new(1, 0, 0, 25)
    btn.BackgroundColor3 = Color3.fromRGB(24, 24, 40)
    btn.BackgroundTransparency = 0.45
    btn.Text = labelText .. ":  " .. tostring(selected)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 9.5
    btn.TextColor3 = Color3.fromRGB(235, 235, 255)
    btn.AutoButtonColor = false
    btn.ZIndex = 13
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    local dStroke = Instance.new("UIStroke", btn)
    dStroke.Color = CurrentAccent
    dStroke.Thickness = 0.8
    dStroke.Transparency = 0.55
    RegisterThemeStroke(dStroke)

    local listFrame = Instance.new("ScrollingFrame", container)
    listFrame.Visible = false
    listFrame.Size = UDim2.new(1, 0, 0, 0)
    listFrame.Position = UDim2.new(0, 0, 0, 27)
    listFrame.BackgroundColor3 = Color3.fromRGB(16, 16, 28)
    listFrame.BackgroundTransparency = 0.1
    listFrame.BorderSizePixel = 0
    listFrame.ScrollBarThickness = 3
    listFrame.CanvasSize = UDim2.new(0, 0, 0, #(options or {}) * 22 + 4)
    listFrame.ZIndex = 80
    Instance.new("UICorner", listFrame).CornerRadius = UDim.new(0, 8)
    local lStroke = Instance.new("UIStroke", listFrame)
    lStroke.Color = CurrentAccent
    lStroke.Thickness = 1
    RegisterThemeStroke(lStroke)

    local lLayout = Instance.new("UIListLayout", listFrame)
    lLayout.SortOrder = Enum.SortOrder.LayoutOrder
    lLayout.Padding = UDim.new(0, 2)
    Instance.new("UIPadding", listFrame).PaddingTop = UDim.new(0, 2)
    Instance.new("UIPadding", listFrame).PaddingLeft = UDim.new(0, 3)
    Instance.new("UIPadding", listFrame).PaddingRight = UDim.new(0, 3)

    local open = false
    local function setOpen(v)
        open = v
        listFrame.Visible = open
        local targetH = open and math.min(#(options or {}) * 22 + 6, 110) or 0
        listFrame.Size = UDim2.new(1, 0, 0, targetH)
        container.Size = UDim2.new(1, 0, 0, open and (27 + targetH) or 25)
        container.ZIndex = open and 60 or 12
        UpdateCardGeometry(card)
    end

    local function setSelected(opt, invokeCb)
        selected = opt
        btn.Text = labelText .. ":  " .. tostring(selected)
        if invokeCb and callback then callback(selected) end
    end

    for idx, opt in ipairs(options or {}) do
        local item = Instance.new("TextButton", listFrame)
        item.LayoutOrder = idx
        item.Size = UDim2.new(1, 0, 0, 20)
        item.BackgroundColor3 = Color3.fromRGB(28, 28, 46)
        item.BackgroundTransparency = 0.45
        item.Text = tostring(opt)
        item.Font = Enum.Font.GothamBold
        item.TextSize = 9
        item.TextColor3 = Color3.fromRGB(225, 225, 245)
        item.ZIndex = 81
        Instance.new("UICorner", item).CornerRadius = UDim.new(0, 6)
        ConnectButton(item, function()
            setSelected(opt, true)
            setOpen(false)
            if TriggerAutoSave then TriggerAutoSave() end
        end)
    end

    ConnectButton(btn, function() setOpen(not open) end)
    if uiKey then
        SetDropdownUIByKey[uiKey] = function(val, skipCb)
            setSelected(val, not skipCb)
        end
    end
    UpdateCardGeometry(card)
    return {
        SetValue = function(v, skipCb) setSelected(v, not skipCb) end,
        GetValue = function() return selected end
    }
end

local function AddSlider(card, text, minVal, maxVal, defaultVal, callback, uiKey)
    local eCount = (CardElementCounters[card] or 0) + 1
    CardElementCounters[card] = eCount
    local frame = Instance.new("Frame", card)
    frame.LayoutOrder = eCount
    frame.Size = UDim2.new(1, 0, 0, 32)
    frame.BackgroundColor3 = Color3.fromRGB(22, 22, 36)
    frame.BackgroundTransparency = 0.55
    frame.ZIndex = 11
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel", frame)
    lbl.Size = UDim2.new(1, -16, 0, 14)
    lbl.Position = UDim2.new(0, 8, 0, 2)
    lbl.BackgroundTransparency = 1
    lbl.Text = text .. ":  " .. tostring(defaultVal)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 9.5
    lbl.TextColor3 = Color3.fromRGB(235, 235, 255)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 12

    local track = Instance.new("Frame", frame)
    track.Size = UDim2.new(1, -16, 0, 6)
    track.Position = UDim2.new(0, 8, 0, 20)
    track.BackgroundColor3 = Color3.fromRGB(36, 36, 56)
    track.ZIndex = 12
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local val = tonumber(defaultVal) or minVal
    local pct = math.clamp((val - minVal) / math.max(maxVal - minVal, 0.0001), 0, 1)

    local fill = Instance.new("Frame", track)
    fill.Size = UDim2.new(pct, 0, 1, 0)
    fill.BackgroundColor3 = CurrentAccent
    fill.ZIndex = 13
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
    RegisterThemeFill(fill)

    local function applyValue(newVal, invokeCb)
        if maxVal <= 5 and minVal >= 0 then
            val = math.clamp(math.floor(newVal * 100 + 0.5) / 100, minVal, maxVal)
        else
            val = math.clamp(math.floor(newVal + 0.5), minVal, maxVal)
        end
        local p = (val - minVal) / math.max(maxVal - minVal, 0.0001)
        fill.Size = UDim2.new(p, 0, 1, 0)
        lbl.Text = text .. ":  " .. tostring(val)
        if invokeCb and callback then callback(val) end
    end

    local sliding = false
    local function updateFromX(inputX)
        local relX = math.clamp((inputX - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        applyValue(minVal + (maxVal - minVal) * relX, true)
    end

    trackConn(track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliding = true
            updateFromX(input.Position.X)
        end
    end))
    trackConn(UserInputService.InputChanged:Connect(function(input)
        if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateFromX(input.Position.X)
        end
    end))
    trackConn(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if sliding then
                sliding = false
                if TriggerAutoSave then TriggerAutoSave() end
            end
        end
    end))

    if uiKey then
        SetSliderUIByKey[uiKey] = function(v, skipCb)
            applyValue(tonumber(v) or defaultVal, not skipCb)
        end
    end

    UpdateCardGeometry(card)
    return {
        SetValue = function(v, skipCb) applyValue(tonumber(v) or defaultVal, not skipCb) end,
        GetValue = function() return val end
    }
end

local function AddTextInput(card, placeholder, defaultVal, callback, uiKey)
    local eCount = (CardElementCounters[card] or 0) + 1
    CardElementCounters[card] = eCount
    local box = Instance.new("TextBox", card)
    box.LayoutOrder = eCount
    box.Size = UDim2.new(1, 0, 0, 24)
    box.BackgroundColor3 = Color3.fromRGB(22, 22, 36)
    box.BackgroundTransparency = 0.45
    box.PlaceholderText = placeholder
    box.Text = defaultVal or ""
    box.Font = CurrentFont
    box.TextSize = 9.5
    box.TextColor3 = Color3.fromRGB(255, 255, 255)
    box.PlaceholderColor3 = Color3.fromRGB(145, 145, 175)
    box.ClearTextOnFocus = false
    box.ZIndex = 11
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)
    local iStroke = Instance.new("UIStroke", box)
    iStroke.Color = CurrentAccent
    iStroke.Thickness = 0.8
    iStroke.Transparency = 0.55
    RegisterThemeStroke(iStroke)

    trackConn(box.FocusLost:Connect(function()
        if callback then callback(box.Text) end
        if TriggerAutoSave then TriggerAutoSave() end
    end))
    if uiKey then
        SetInputUIByKey[uiKey] = function(txt, skipCb)
            box.Text = tostring(txt or "")
            if not skipCb and callback then callback(box.Text) end
        end
    end
    UpdateCardGeometry(card)
    return box
end

-- ============================================================
-- 1. HOME TAB
-- ============================================================
local homePage = Pages.Home
local homeWelcomeCard = CreateCard(homePage, "Welcome & Session")
AddLabel(homeWelcomeCard, APP_TITLE .. " (" .. APP_VERSION .. ")  •  Glass & Live Motion UI")
local homePlayerLbl = AddLabel(homeWelcomeCard, "Player: " .. (lp and lp.DisplayName or "Guest"))
local homeServerLbl = AddLabel(homeWelcomeCard, "Place ID: " .. tostring(game.PlaceId))

local homeQuickCard = CreateCard(homePage, "Quick Actions")
AddButton(homeQuickCard, "Rejoin Current Server", function() RejoinServer() end)
AddButton(homeQuickCard, "Reset All Movement & Tweaks", function()
    MovementEngine.ResetAll()
    ClientTweaks.ResetAll()
    Notify("Reset", "All movement and client tweaks reset.")
end)

local homeStatusCard = CreateCard(homePage, "System Status")
local homeStatusLbl = AddLabel(homeStatusCard, "Status: Online  •  Theme: " .. CurrentThemeName)
trackConn(RunService.Heartbeat:Connect(function()
    if homeStatusLbl and homeStatusLbl.Parent then
        homeStatusLbl.Text = "Status: Online  •  Theme: " .. CurrentThemeName .. "  •  Font: " .. CurrentFontName
    end
end))

-- ============================================================
-- 2. AIMBOT TAB
-- ============================================================
local aimPage = Pages.Aimbot
local aimMainCard = CreateCard(aimPage, "Aimbot Targets")
AddToggle(aimMainCard, "Player Aimbot", "Lock onto enemy players", false, function(v)
    if v then PlayerAimbotModule.enable() else PlayerAimbotModule.disable() end
end, "PlayerAimbot")
AddToggle(aimMainCard, "NPC Aimbot", "Lock onto nearby NPCs & mobs", false, function(v)
    if v then NPCAimbotModule.enable() else NPCAimbotModule.disable() end
end, "NPCAimbot")
AddToggle(aimMainCard, "Team Check", "Ignore same team players", false, function(v)
    PlayerAimbotModule.setTeamCheck(v)
end, "TeamCheck")

local aimConfigCard = CreateCard(aimPage, "Targeting & Prediction")
AddDropdown(aimConfigCard, "Hitbox", { "Head", "HumanoidRootPart", "UpperTorso" }, "Head", function(opt)
    PlayerAimbotModule.setHitbox(opt)
end, "AimHitbox")
AddDropdown(aimConfigCard, "Aim Mode", { "360", "FOV", "180" }, "360", function(opt)
    PlayerAimbotModule.setAimMode(opt)
end, "AimMode")
AddDropdown(aimConfigCard, "Priority", { "Nearest", "Low HP", "Looking At Me" }, "Nearest", function(opt)
    PlayerAimbotModule.setPriority(opt)
end, "AimPriority")
AddSlider(aimConfigCard, "Max Range", 50, 2500, 1000, function(v)
    PlayerAimbotModule.setMaxRange(v)
end, "AimMaxRange")
AddToggle(aimConfigCard, "Velocity Prediction", "Lead moving targets", true, function(v)
    PlayerAimbotModule.setPrediction(v)
end, "AimPrediction")
AddSlider(aimConfigCard, "Prediction Factor", 0, 0.5, 0.12, function(v)
    PlayerAimbotModule.setPrediction(nil, v)
end, "AimPredictionAmount")

local fovCard = CreateCard(aimPage, "FOV Ring & Tracers")
AddToggle(fovCard, "FOV Circle", "Show target FOV ring", false, function(v)
    if v then FOVModule.enable() else FOVModule.disable() end
end, "FOVVisible")
AddSlider(fovCard, "FOV Radius", 20, 600, 100, function(v)
    FOVModule.setRadius(v)
end, "FOVRadius")
AddDropdown(fovCard, "FOV Origin", { "Center", "Mouse" }, "Center", function(opt)
    FOVModule.setMode(opt)
end, "FOVMode")
AddToggle(fovCard, "Target Tracers", "Draw tracer line to locked target", false, function(v)
    if v then TracersModule.enable() else TracersModule.disable() end
end, "TracersVisible")

-- ============================================================
-- 3. PVP TAB
-- ============================================================
local pvpPage = Pages.PvP
local faCard = CreateCard(pvpPage, "Fast Attack")
AddToggle(faCard, "Fast Attack Loop", "Rapidly attack nearby mobs & players", false, function(v)
    if v then FastAttackEngine.enable() else FastAttackEngine.disable() end
end, "FastAttack")
AddSlider(faCard, "Attack Cooldown", 0.02, 0.5, 0.045, function(v)
    FastAttackEngine.Cooldown = v
end, "FastAttackCooldown")
AddSlider(faCard, "Attack Range", 15, 250, 65, function(v)
    FastAttackEngine.Range = v
end, "FastAttackRange")

local dgCard = CreateCard(pvpPage, "Dragon Gun M1")
AddToggle(dgCard, "Dragon Gun M1", "Auto-fire gun at nearest target", false, function(v)
    DragonGunModule.SetEnabled(v)
end, "DragonGunM1")
AddToggle(dgCard, "Keybind [G] Toggle", "Press G to toggle Dragon Gun M1", false, function(v)
    DragonGunModule.SetKeybindEnabled(v)
end, "DragonGunKeybind")
AddSlider(dgCard, "Shots Per Frame", 1, 15, 3, function(v)
    _G.G_ShotsPerFrame = v
end, "DragonGunShots")
AddSlider(dgCard, "Target Range", 50, 1200, 400, function(v)
    _G.G_MaxDistance = v
end, "DragonGunRange")

-- ============================================================
-- 4. SMART MACRO TAB (5 SLOTS x 10 BLOCKS + HOLD + DELAY + JUMP)
-- ============================================================
local macroPage = Pages.Macro
local macroTopCard = CreateCard(macroPage, "Macro Controls")
local macroStatusLbl = AddLabel(macroTopCard, "Status: " .. tostring(MacroEngine.Status))
MacroEngine.setStatusCallback(function(st)
    if macroStatusLbl and macroStatusLbl.Parent then
        macroStatusLbl.Text = "Status: " .. tostring(st)
    end
end)

AddToggle(macroTopCard, "Enable Macro Trigger [F]", "Allow F key / mobile button to run combo", false, function(v)
    MacroEngine.toggle(v)
end, "MacroEnabled")
AddToggle(macroTopCard, "Loop Sequence", "Repeat enabled macro blocks continuously", false, function(v)
    MacroEngine.Loop = v
    MacroEngine.LoopMode = v
end, "MacroLoop")
AddToggle(macroTopCard, "Floating Macro Button", "Show draggable mobile/screen macro button", false, function(v)
    MacroEngine.ensureMobileButton(v)
end, "MacroMobileBtn")
AddButton(macroTopCard, "Run / Stop Now", function()
    MacroEngine.executeCombo()
end)

local slotCard = CreateCard(macroPage, "Combo Slot Selector")
local rebuildMacroBlocksUI = nil
AddDropdown(slotCard, "Active Slot", { "1", "2", "3", "4", "5" }, "1", function(opt)
    MacroEngine.ActiveSlot = math.clamp(tonumber(opt) or 1, 1, 5)
    MacroEngine.Blocks = MacroEngine.Slots[MacroEngine.ActiveSlot].Blocks
    if rebuildMacroBlocksUI then rebuildMacroBlocksUI() end
end, "MacroActiveSlot")

local blocksContainerCard = CreateCard(macroPage, "Sequence Blocks (1 - 10)")
local blockRows = {}

rebuildMacroBlocksUI = function()
    for _, r in ipairs(blockRows) do
        if r and r.Parent then pcall(function() r:Destroy() end) end
    end
    table.clear(blockRows)

    local slot = MacroEngine.Slots[MacroEngine.ActiveSlot]
    for idx = 1, MacroEngine.MaxBlocks do
        local blk = slot.Blocks[idx]
        local eCount = (CardElementCounters[blocksContainerCard] or 0) + 1
        CardElementCounters[blocksContainerCard] = eCount

        local bFrame = Instance.new("Frame", blocksContainerCard)
        bFrame.LayoutOrder = eCount
        bFrame.Size = UDim2.new(1, 0, 0, 52)
        bFrame.BackgroundColor3 = Color3.fromRGB(22, 22, 36)
        bFrame.BackgroundTransparency = 0.5
        bFrame.ZIndex = 11
        Instance.new("UICorner", bFrame).CornerRadius = UDim.new(0, 8)
        table.insert(blockRows, bFrame)

        local titleLbl = Instance.new("TextLabel", bFrame)
        titleLbl.Size = UDim2.new(0, 72, 0, 16)
        titleLbl.Position = UDim2.new(0, 6, 0, 3)
        titleLbl.BackgroundTransparency = 1
        titleLbl.Text = "Block " .. idx
        titleLbl.Font = Enum.Font.GothamBold
        titleLbl.TextSize = 9.5
        titleLbl.TextColor3 = CurrentAccent
        titleLbl.TextXAlignment = Enum.TextXAlignment.Left
        titleLbl.ZIndex = 12
        RegisterThemeText(titleLbl)

        local enBtn = Instance.new("TextButton", bFrame)
        enBtn.Size = UDim2.fromOffset(42, 16)
        enBtn.Position = UDim2.new(0, 62, 0, 3)
        enBtn.BackgroundColor3 = blk.Enabled and CurrentAccent or Color3.fromRGB(36, 36, 54)
        enBtn.Text = blk.Enabled and "ON" or "OFF"
        enBtn.Font = Enum.Font.GothamBold
        enBtn.TextSize = 8.5
        enBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        enBtn.ZIndex = 12
        Instance.new("UICorner", enBtn).CornerRadius = UDim.new(0, 5)
        ConnectButton(enBtn, function()
            blk.Enabled = not blk.Enabled
            enBtn.Text = blk.Enabled and "ON" or "OFF"
            enBtn.BackgroundColor3 = blk.Enabled and CurrentAccent or Color3.fromRGB(36, 36, 54)
            if TriggerAutoSave then TriggerAutoSave() end
        end)

        local weapons = { "Melee", "Sword", "Fruit", "Gun", "None" }
        local wBtn = Instance.new("TextButton", bFrame)
        wBtn.Size = UDim2.fromOffset(58, 16)
        wBtn.Position = UDim2.new(0, 110, 0, 3)
        wBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 48)
        wBtn.Text = blk.Weapon
        wBtn.Font = Enum.Font.GothamBold
        wBtn.TextSize = 8.5
        wBtn.TextColor3 = Color3.fromRGB(235, 235, 255)
        wBtn.ZIndex = 12
        Instance.new("UICorner", wBtn).CornerRadius = UDim.new(0, 5)
        ConnectButton(wBtn, function()
            local cur = table.find(weapons, blk.Weapon) or 1
            blk.Weapon = weapons[(cur % #weapons) + 1]
            wBtn.Text = blk.Weapon
            if TriggerAutoSave then TriggerAutoSave() end
        end)

        local skills = { "Z", "X", "C", "V", "F", "Jump", "None" }
        local sBtn = Instance.new("TextButton", bFrame)
        sBtn.Size = UDim2.fromOffset(44, 16)
        sBtn.Position = UDim2.new(0, 174, 0, 3)
        sBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 48)
        sBtn.Text = "[" .. blk.Skill .. "]"
        sBtn.Font = Enum.Font.GothamBold
        sBtn.TextSize = 8.5
        sBtn.TextColor3 = Color3.fromRGB(235, 235, 255)
        sBtn.ZIndex = 12
        Instance.new("UICorner", sBtn).CornerRadius = UDim.new(0, 5)
        ConnectButton(sBtn, function()
            local cur = table.find(skills, blk.Skill) or 1
            blk.Skill = skills[(cur % #skills) + 1]
            sBtn.Text = "[" .. blk.Skill .. "]"
            if TriggerAutoSave then TriggerAutoSave() end
        end)

        local mBtn = Instance.new("TextButton", bFrame)
        mBtn.Size = UDim2.fromOffset(44, 16)
        mBtn.Position = UDim2.new(0, 224, 0, 3)
        mBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 48)
        mBtn.Text = blk.Mode
        mBtn.Font = Enum.Font.GothamBold
        mBtn.TextSize = 8.5
        mBtn.TextColor3 = Color3.fromRGB(235, 235, 255)
        mBtn.ZIndex = 12
        Instance.new("UICorner", mBtn).CornerRadius = UDim.new(0, 5)
        ConnectButton(mBtn, function()
            blk.Mode = (blk.Mode == "Hold") and "Tap" or "Hold"
            mBtn.Text = blk.Mode
            if TriggerAutoSave then TriggerAutoSave() end
        end)

        local function makeSmallBox(posX, labelPrefix, getVal, setVal)
            local box = Instance.new("TextBox", bFrame)
            box.Size = UDim2.fromOffset(90, 18)
            box.Position = UDim2.new(0, posX, 0, 26)
            box.BackgroundColor3 = Color3.fromRGB(16, 16, 28)
            box.Text = labelPrefix .. tostring(getVal())
            box.Font = Enum.Font.Gotham
            box.TextSize = 8.5
            box.TextColor3 = Color3.fromRGB(220, 220, 245)
            box.ZIndex = 12
            Instance.new("UICorner", box).CornerRadius = UDim.new(0, 5)
            trackConn(box.FocusLost:Connect(function()
                local num = tonumber(box.Text:match("[%d%.]+"))
                if num then setVal(num) end
                box.Text = labelPrefix .. tostring(getVal())
                if TriggerAutoSave then TriggerAutoSave() end
            end))
        end

        makeSmallBox(6, "Hold:", function() return blk.Hold end, function(n) blk.Hold = math.clamp(n, 0, 5) end)
        makeSmallBox(102, "Wait:", function() return blk.Delay end, function(n) blk.Delay = math.clamp(n, 0, 5) end)
        makeSmallBox(198, "Jump:", function() return blk.Jumps end, function(n) blk.Jumps = math.clamp(math.floor(n), 0, 10) end)
    end
    UpdateCardGeometry(blocksContainerCard)
end
rebuildMacroBlocksUI()

-- ============================================================
-- 5. SORU & MOVEMENT TAB
-- ============================================================
local soruPage = Pages.Soru
local soruCard = CreateCard(soruPage, "Soru / Flashstep")
AddToggle(soruCard, "Infinite Flashstep", "Remove flashstep cooldown", false, function(v)
    SoruController.setInfinite(v)
end, "SoruInfinite")
AddToggle(soruCard, "Soru Aimbot", "Aim mouse at target during Soru", false, function(v)
    SoruController.setAimbot(v)
end, "SoruAimbot")
AddToggle(soruCard, "Soru Skill Combo [R]", "Trigger skill on flashstep or R key", false, function(v)
    SoruController.setSkillCombo(v)
end, "SoruSkillCombo")
AddDropdown(soruCard, "Skill Weapon", { "Fruit", "Melee", "Sword", "Gun" }, "Fruit", function(opt)
    SoruController.SkillWeapon = opt
end, "SoruWeapon")
AddDropdown(soruCard, "Skill Key", { "Z", "X", "C", "V", "F" }, "Z", function(opt)
    SoruController.SkillKey = opt
end, "SoruKey")
AddSlider(soruCard, "Combo Delay", 0, 1.5, 0.25, function(v)
    SoruController.SkillDelay = v
end, "SoruDelay")

local moveCard = CreateCard(soruPage, "Character Mobility")
AddToggle(moveCard, "Custom WalkSpeed", "Override movement speed", false, function(v)
    MovementEngine.SetWalkSpeed(v, MovementEngine.WalkSpeedValue)
end, "MoveWalkSpeed")
AddSlider(moveCard, "WalkSpeed", 16, 400, 150, function(v)
    MovementEngine.SetWalkSpeedValue(v)
end, "MoveWalkSpeedVal")
AddToggle(moveCard, "Dash Length Boost", "Increase dash distance attribute", false, function(v)
    MovementEngine.SetDashLength(v, MovementEngine.DashLengthValue)
end, "MoveDash")
AddSlider(moveCard, "Dash Length", 1, 100, 30, function(v)
    MovementEngine.SetDashDistance(v)
end, "MoveDashVal")
AddToggle(moveCard, "Super Jump Widget", "Show high-jump floating widget", false, function(v)
    MovementEngine.SetSuperJump(v, MovementEngine.SuperJumpPower)
end, "MoveSuperJump")
AddSlider(moveCard, "Jump Power", 50, 500, 216, function(v)
    MovementEngine.SetSuperJumpPower(v)
end, "MoveSuperJumpPower")
AddToggle(moveCard, "Infinite Jump", "Jump mid-air without ground check", false, function(v)
    MovementEngine.SetInfiniteJump(v)
end, "MoveInfJump")
AddToggle(moveCard, "Noclip", "Walk through solid parts", false, function(v)
    MovementEngine.SetNoclip(v)
end, "MoveNoclip")
AddToggle(moveCard, "Walk On Water", "Create platform on water surface", false, function(v)
    MovementEngine.SetWalkOnWater(v)
end, "MoveWaterWalk")
AddToggle(moveCard, "Anti Lava", "Disable lava hazard parts/touch", false, function(v)
    MovementEngine.SetAntiLava(v)
end, "MoveAntiLava")
AddToggle(moveCard, "Fly", "Fly in camera direction (WASD/Space/Shift)", false, function(v)
    MovementEngine.SetFly(v, MovementEngine.FlySpeed)
end, "MoveFly")
AddSlider(moveCard, "Fly Speed", 10, 250, 70, function(v)
    MovementEngine.SetFlySpeed(v)
end, "MoveFlySpeed")

-- ============================================================
-- 6. VISUALS / ESP TAB
-- ============================================================
local espPage = Pages.Esp
local espMainCard = CreateCard(espPage, "PvP ESP")
AddToggle(espMainCard, "Enable PvP ESP", "Show player overlays & stats", false, function(v)
    ESPModule.toggle(v)
end, "ESPEnabled")
AddDropdown(espMainCard, "ESP Style", { "2D Boxes", "Overhead Billboard" }, "2D Boxes", function(opt)
    ESPModule.Style = opt
end, "ESPStyle")
AddSlider(espMainCard, "Text Size", 9, 20, 13, function(v)
    ESPModule.TextSize = v
end, "ESPTextSize")

local espFlagsCard = CreateCard(espPage, "ESP Elements")
AddToggle(espFlagsCard, "Boxes", "Show 2D bounding boxes", true, function(v) ESPModule.Boxes = v end, "ESPBoxes")
AddToggle(espFlagsCard, "Names", "Show player display names", true, function(v) ESPModule.Names = v end, "ESPNames")
AddToggle(espFlagsCard, "Health Bar", "Show player health bar/HP", true, function(v) ESPModule.Health = v end, "ESPHealth")
AddToggle(espFlagsCard, "Distance", "Show distance in studs/meters", true, function(v) ESPModule.Distance = v end, "ESPDistance")
AddToggle(espFlagsCard, "Devil Fruit", "Show equipped/owned fruit", true, function(v) ESPModule.Fruit = v end, "ESPFruit")
AddToggle(espFlagsCard, "Bounty", "Show player bounty/honor", true, function(v) ESPModule.Bounty = v end, "ESPBounty")
AddToggle(espFlagsCard, "Level", "Show player level", true, function(v) ESPModule.Level = v end, "ESPLevel")
AddToggle(espFlagsCard, "Held Tool", "Show currently held weapon/tool", true, function(v) ESPModule.Tool = v end, "ESPTool")
AddToggle(espFlagsCard, "PvP Status", "Show [PVP ON/OFF] tag", true, function(v) ESPModule.PvPStatus = v end, "ESPPvPStatus")
AddToggle(espFlagsCard, "Chams Highlight", "Highlight player characters through walls", false, function(v) ESPModule.Chams = v end, "ESPChams")
AddToggle(espFlagsCard, "ESP Tracers", "Draw lines from bottom screen to players", false, function(v) ESPModule.Tracers = v end, "ESPTracers")

-- ============================================================
-- 7. FLOATING WIDGETS TAB
-- ============================================================
local widgetsPage = Pages.Widgets
local extraWidgetsCard = CreateCard(widgetsPage, "Quick Floating Widgets")
AddToggle(extraWidgetsCard, "Super Jump Widget", "Floating JUMP button", false, function(v)
    ExtraWidgetsModule.SetSuperJumpWidgetVisible(v)
end, "WidgetSuperJump")
AddToggle(extraWidgetsCard, "Camlock Widget", "Floating LOCK toggle button", false, function(v)
    ExtraWidgetsModule.SetCamlockWidgetVisible(v)
end, "WidgetCamlock")
AddToggle(extraWidgetsCard, "Dragon Gun M1 Widget", "Floating M1 toggle button", false, function(v)
    ExtraWidgetsModule.SetDragonM1WidgetVisible(v)
end, "WidgetDragonM1")
AddToggle(extraWidgetsCard, "Sanguine Boost Widget", "Floating BOOST Z button", false, function(v)
    _G.DarlingX_SanguineBoost = v
    ExtraWidgetsModule.SetSanguineWidgetVisible(v)
end, "WidgetSanguine")
AddToggle(extraWidgetsCard, "Lock All Widget Positions", "Prevent dragging floating widgets", false, function(v)
    FloatingWidgetModule.LockAll(v)
end, "LockAllWidgets")

-- ============================================================
-- 8. CLIENT TWEAKS TAB
-- ============================================================
local tweaksPage = Pages.Config
local perfCard = CreateCard(tweaksPage, "Performance & Client Tweaks")
AddToggle(perfCard, "FPS Boost / FFlags", "Lower graphics quality, shadows & debris for higher FPS", false, function(v)
    ClientTweaks.SetFFlags1(v)
end, "TweakFFlags")
AddToggle(perfCard, "No Movement Animations", "Stop non-attack movement animations", false, function(v)
    ClientTweaks.SetNoAnimations(v)
end, "TweakNoAnim")
AddToggle(perfCard, "No Camera Shake", "Keep Humanoid CameraOffset zeroed", false, function(v)
    ClientTweaks.SetNoCameraShake(v)
end, "TweakNoShake")
AddToggle(perfCard, "Mute Background Music", "Mute ambient/music sounds while keeping combat audio", false, function(v)
    ClientTweaks.SetMuteBackgroundMusic(v)
end, "TweakMuteMusic")
AddToggle(perfCard, "FPS & Ping Counter", "Show live FPS & Ping pill overlay", false, function(v)
    SetFPSPingVisible(v)
end, "TweakFPSCounter")

-- ============================================================
-- 9. AUTO SAVE & CONFIG TAB
-- ============================================================
local SAVE_FILE_NAME = "MMHub_AutoSave_v45.json"
local AutoSaveEnabled = true

local function serializeMacroSlots()
    local out = {}
    for s = 1, 5 do
        local slot = MacroEngine.Slots[s]
        local blocksCopy = {}
        if slot and slot.Blocks then
            for b = 1, MacroEngine.MaxBlocks do
                local blk = slot.Blocks[b]
                if blk then
                    blocksCopy[b] = {
                        Enabled = (blk.Enabled == true),
                        Weapon  = tostring(blk.Weapon or "Melee"),
                        Skill   = tostring(blk.Skill or "Z"),
                        Mode    = (blk.Mode == "Hold") and "Hold" or "Tap",
                        Hold    = tonumber(blk.Hold) or 0.05,
                        Delay   = tonumber(blk.Delay) or 0.20,
                        Jumps   = tonumber(blk.Jumps) or 0,
                    }
                end
            end
        end
        out[s] = {
            Name = (slot and slot.Name) or ("Combo " .. s),
            Blocks = blocksCopy,
        }
    end
    return out
end

local function collectState()
    return {
        version = APP_VERSION,
        autoSave = AutoSaveEnabled,
        theme = CurrentThemeName,
        rainbowSpeed = RainbowSpeed,
        font = CurrentFontName,
        wallpaperIdx = currentBgIdx,
        customWallpaperId = CustomWallpaperId,
        liveWallpaperMode = LiveWallpaperMode,
        liveWallpaperSpeed = LiveWallpaperSpeed,
        rainEnabled = RainEnabled,
        maxRainDrops = MaxRainDrops,

        aimbot = {
            playerAim = AimbotCore.PlayerAimEnabled == true,
            npcAim = AimbotCore.NPCAimEnabled == true,
            teamCheck = AimbotCore.TeamCheck == true,
            hitbox = AimbotCore.TargetHitbox or AimbotCore.TargetPart or "Head",
            mode = AimbotCore.AimMode or "360",
            priority = AimbotCore.TargetPriority or "Nearest",
            maxRange = AimbotCore.MaxRange or 1000,
            prediction = AimbotCore.PredictionEnabled == true,
            predictionAmount = AimbotCore.PredictionAmount or 0.12,
            fovVisible = AimbotCore.FOV.Visible == true,
            fovRadius = AimbotCore.getFOVRadius(),
            fovMode = AimbotCore.FOV.Mode or "Center",
            tracersVisible = AimbotCore.Tracers.Visible == true,
        },

        pvp = {
            fastAttack = FastAttackEngine.Enabled == true,
            fastAttackCooldown = FastAttackEngine.Cooldown or 0.045,
            fastAttackRange = FastAttackEngine.Range or 65,
            dragonGunM1 = (_G.G_DragonGunM1 == true),
            dragonGunKeybind = (_G.DarlingX_DragonM1Enabled == true),
            dragonGunShots = tonumber(_G.G_ShotsPerFrame) or 3,
            dragonGunRange = tonumber(_G.G_MaxDistance) or 400,
        },

        macro = {
            enabled = MacroEngine.Enabled == true,
            loop = MacroEngine.Loop == true,
            mobileBtn = MacroEngine.ShowMobileButton == true,
            activeSlot = MacroEngine.ActiveSlot or 1,
            slots = serializeMacroSlots(),
        },

        soru = {
            infinite = SoruController.InfiniteEnabled == true,
            aimbot = SoruController.AimbotEnabled == true,
            skillCombo = SoruController.SkillComboEnabled == true,
            weapon = SoruController.SkillWeapon or "Fruit",
            key = SoruController.SkillKey or "Z",
            delay = SoruController.SkillDelay or 0.25,
        },

        movement = {
            walkSpeedEnabled = MovementEngine.WalkSpeedEnabled == true,
            walkSpeedValue = MovementEngine.WalkSpeedValue or 150,
            dashEnabled = MovementEngine.DashLengthEnabled == true,
            dashValue = MovementEngine.DashLengthValue or 30,
            superJumpEnabled = MovementEngine.SuperJumpEnabled == true,
            superJumpPower = MovementEngine.SuperJumpPower or 216,
            infJump = MovementEngine.InfiniteJumpEnabled == true,
            noclip = MovementEngine.NoclipEnabled == true,
            waterWalk = MovementEngine.WalkOnWaterEnabled == true,
            antiLava = MovementEngine.AntiLavaEnabled == true,
            flyEnabled = MovementEngine.FlyEnabled == true,
            flySpeed = MovementEngine.FlySpeed or 70,
        },

        esp = {
            enabled = ESPModule.Enabled == true,
            style = ESPModule.Style or "2D Boxes",
            textSize = ESPModule.TextSize or 13,
            boxes = ESPModule.Boxes == true,
            names = ESPModule.Names == true,
            health = ESPModule.Health == true,
            distance = ESPModule.Distance == true,
            fruit = ESPModule.Fruit == true,
            bounty = ESPModule.Bounty == true,
            level = ESPModule.Level == true,
            tool = ESPModule.Tool == true,
            pvpStatus = ESPModule.PvPStatus == true,
            chams = ESPModule.Chams == true,
            tracers = ESPModule.Tracers == true,
        },

        widgets = {
            superJump = (_G.DarlingX_SuperJump == true),
            camlock = (_G.DarlingX_Camlock == true),
            dragonM1 = (_G.DarlingX_DragonM1Enabled == true),
            sanguine = (_G.DarlingX_SanguineBoost == true),
            lockAll = FloatingWidgetModule.Locked == true,
        },

        tweaks = {
            fflags = ClientTweaks.FFlags1Enabled == true,
            noAnim = ClientTweaks.NoAnimEnabled == true,
            noShake = ClientTweaks.NoCameraShakeEnabled == true,
            muteMusic = ClientTweaks.MuteBackgroundMusicEnabled == true,
            fpsCounter = (_G.MMHub_ShowFPS == true),
        },
    }
end

local function SaveConfigToDisk(silent)
    if not exWriteFile then return false end
    local ok, encoded = pcall(function() return HttpService:JSONEncode(collectState()) end)
    if ok and type(encoded) == "string" then
        local wOk = pcall(exWriteFile, SAVE_FILE_NAME, encoded)
        if wOk and not silent then
            Notify("Auto Save", "Configuration saved to " .. SAVE_FILE_NAME, 2, true)
        end
        return wOk
    end
    return false
end

TriggerAutoSave = function()
    if suspendSave or not AutoSaveEnabled or not IsScriptRunning then return end
    SaveConfigToDisk(true)
end

local function ApplyWallpaperByIndex(idx)
    currentBgIdx = math.clamp(tonumber(idx) or 1, 1, #WALLPAPERS)
    local wp = WALLPAPERS[currentBgIdx]
    local assetId = ResolveWallpaperAsset(wp)
    if assetId and assetId ~= "" then
        WallpaperImage.Image = assetId
        WallpaperImage.ImageTransparency = 0.08
    else
        WallpaperImage.Image = ""
        WallpaperImage.ImageTransparency = 1
    end
    if SetDropdownUIByKey["WallpaperPreset"] and wp then
        SetDropdownUIByKey["WallpaperPreset"](wp.name, true)
    end
end

local function ApplyCustomWallpaper(idStr)
    CustomWallpaperId = tostring(idStr or "")
    local clean = CustomWallpaperId:gsub("%s+", "")
    if clean == "" then
        ApplyWallpaperByIndex(currentBgIdx)
        return
    end
    if clean:match("^%d+$") then
        clean = "rbxassetid://" .. clean
    end
    WallpaperImage.Image = clean
    WallpaperImage.ImageTransparency = 0.08
    if SetInputUIByKey["CustomWallpaperId"] then
        SetInputUIByKey["CustomWallpaperId"](CustomWallpaperId, true)
    end
end

local function applyState(data)
    if type(data) ~= "table" then return end
    suspendSave = true

    local prevAutoSave = (data.autoSave ~= false)
    AutoSaveEnabled = prevAutoSave
    if SyncedToggleRefs["AutoSaveEnabled"] then
        SetSyncedToggleState("AutoSaveEnabled", AutoSaveEnabled, false)
    end

    if type(data.rainbowSpeed) == "number" then
        RainbowSpeed = data.rainbowSpeed
        if SetSliderUIByKey["RainbowSpeed"] then SetSliderUIByKey["RainbowSpeed"](RainbowSpeed, true) end
    end
    if type(data.font) == "string" and Enum.Font[data.font] then
        CurrentFontName = data.font
        CurrentFont = Enum.Font[data.font]
        for i = #ThemeTexts, 1, -1 do
            local label = ThemeTexts[i]
            if label and label.Parent then label.Font = CurrentFont end
        end
        if SetDropdownUIByKey["FontFamily"] then SetDropdownUIByKey["FontFamily"](CurrentFontName, true) end
    end
    if type(data.theme) == "string" and THEMES[data.theme] then
        CurrentThemeName = data.theme
        IsRainbowTheme = (data.theme == "Rainbow")
        if not IsRainbowTheme then
            CurrentAccent = THEMES[data.theme]
            UpdateThemeColors()
        end
        if SetDropdownUIByKey["AccentTheme"] then SetDropdownUIByKey["AccentTheme"](CurrentThemeName, true) end
    end

    if type(data.liveWallpaperMode) == "string" then
        LiveWallpaperMode = data.liveWallpaperMode
        if SetDropdownUIByKey["LiveWallpaperMode"] then SetDropdownUIByKey["LiveWallpaperMode"](LiveWallpaperMode, true) end
    end
    if type(data.liveWallpaperSpeed) == "number" then
        LiveWallpaperSpeed = data.liveWallpaperSpeed
        if SetSliderUIByKey["LiveWallpaperSpeed"] then SetSliderUIByKey["LiveWallpaperSpeed"](LiveWallpaperSpeed, true) end
    end
    if type(data.maxRainDrops) == "number" then
        MaxRainDrops = math.clamp(data.maxRainDrops, 1, RainPoolCapacity)
        if SetSliderUIByKey["RainCount"] then SetSliderUIByKey["RainCount"](MaxRainDrops, true) end
    end
    if type(data.rainEnabled) == "boolean" then
        RainEnabled = data.rainEnabled
        if SyncedToggleRefs["RainEnabled"] then SetSyncedToggleState("RainEnabled", RainEnabled, false) end
        if RainEnabled and Main.Visible then StartRainAnimation() else StopRainAnimation() end
    end

    if type(data.wallpaperIdx) == "number" then
        ApplyWallpaperByIndex(data.wallpaperIdx)
    end
    if type(data.customWallpaperId) == "string" and data.customWallpaperId ~= "" then
        ApplyCustomWallpaper(data.customWallpaperId)
    elseif SetInputUIByKey["CustomWallpaperId"] then
        CustomWallpaperId = ""
        SetInputUIByKey["CustomWallpaperId"]("", true)
    end

    if type(data.aimbot) == "table" then
        local a = data.aimbot
        if type(a.hitbox) == "string" then
            PlayerAimbotModule.setHitbox(a.hitbox)
            if SetDropdownUIByKey["AimHitbox"] then SetDropdownUIByKey["AimHitbox"](a.hitbox, true) end
        end
        if type(a.mode) == "string" then
            PlayerAimbotModule.setAimMode(a.mode)
            if SetDropdownUIByKey["AimMode"] then SetDropdownUIByKey["AimMode"](a.mode, true) end
        end
        if type(a.priority) == "string" then
            PlayerAimbotModule.setPriority(a.priority)
            if SetDropdownUIByKey["AimPriority"] then SetDropdownUIByKey["AimPriority"](a.priority, true) end
        end
        if type(a.maxRange) == "number" then
            PlayerAimbotModule.setMaxRange(a.maxRange)
            if SetSliderUIByKey["AimMaxRange"] then SetSliderUIByKey["AimMaxRange"](a.maxRange, true) end
        end
        if type(a.prediction) == "boolean" then
            PlayerAimbotModule.setPrediction(a.prediction)
            SetSyncedToggleState("AimPrediction", a.prediction, false)
        end
        if type(a.predictionAmount) == "number" then
            PlayerAimbotModule.setPrediction(nil, a.predictionAmount)
            if SetSliderUIByKey["AimPredictionAmount"] then SetSliderUIByKey["AimPredictionAmount"](a.predictionAmount, true) end
        end
        if type(a.teamCheck) == "boolean" then
            PlayerAimbotModule.setTeamCheck(a.teamCheck)
            SetSyncedToggleState("TeamCheck", a.teamCheck, false)
        end
        if type(a.fovRadius) == "number" then
            FOVModule.setRadius(a.fovRadius)
            if SetSliderUIByKey["FOVRadius"] then SetSliderUIByKey["FOVRadius"](a.fovRadius, true) end
        end
        if type(a.fovMode) == "string" then
            FOVModule.setMode(a.fovMode)
            if SetDropdownUIByKey["FOVMode"] then SetDropdownUIByKey["FOVMode"](a.fovMode, true) end
        end
        if type(a.fovVisible) == "boolean" then
            if a.fovVisible then FOVModule.enable() else FOVModule.disable() end
            SetSyncedToggleState("FOVVisible", a.fovVisible, false)
        end
        if type(a.tracersVisible) == "boolean" then
            if a.tracersVisible then TracersModule.enable() else TracersModule.disable() end
            SetSyncedToggleState("TracersVisible", a.tracersVisible, false)
        end
        if type(a.playerAim) == "boolean" then
            if a.playerAim then PlayerAimbotModule.enable() else PlayerAimbotModule.disable() end
            SetSyncedToggleState("PlayerAimbot", a.playerAim, false)
        end
        if type(a.npcAim) == "boolean" then
            if a.npcAim then NPCAimbotModule.enable() else NPCAimbotModule.disable() end
            SetSyncedToggleState("NPCAimbot", a.npcAim, false)
        end
    end

    if type(data.pvp) == "table" then
        local p = data.pvp
        if type(p.fastAttackCooldown) == "number" then
            FastAttackEngine.Cooldown = p.fastAttackCooldown
            if SetSliderUIByKey["FastAttackCooldown"] then SetSliderUIByKey["FastAttackCooldown"](p.fastAttackCooldown, true) end
        end
        if type(p.fastAttackRange) == "number" then
            FastAttackEngine.Range = p.fastAttackRange
            if SetSliderUIByKey["FastAttackRange"] then SetSliderUIByKey["FastAttackRange"](p.fastAttackRange, true) end
        end
        if type(p.fastAttack) == "boolean" then
            if p.fastAttack then FastAttackEngine.enable() else FastAttackEngine.disable() end
            SetSyncedToggleState("FastAttack", p.fastAttack, false)
        end
        if type(p.dragonGunShots) == "number" then
            _G.G_ShotsPerFrame = p.dragonGunShots
            if SetSliderUIByKey["DragonGunShots"] then SetSliderUIByKey["DragonGunShots"](p.dragonGunShots, true) end
        end
        if type(p.dragonGunRange) == "number" then
            _G.G_MaxDistance = p.dragonGunRange
            if SetSliderUIByKey["DragonGunRange"] then SetSliderUIByKey["DragonGunRange"](p.dragonGunRange, true) end
        end
        if type(p.dragonGunKeybind) == "boolean" then
            DragonGunModule.SetKeybindEnabled(p.dragonGunKeybind)
            SetSyncedToggleState("DragonGunKeybind", p.dragonGunKeybind, false)
        end
        if type(p.dragonGunM1) == "boolean" then
            DragonGunModule.SetEnabled(p.dragonGunM1)
            SetSyncedToggleState("DragonGunM1", p.dragonGunM1, false)
        end
    end

    if type(data.macro) == "table" then
        local m = data.macro
        if type(m.slots) == "table" then
            for s = 1, 5 do
                local savedSlot = m.slots[s]
                if type(savedSlot) == "table" and type(savedSlot.Blocks) == "table" then
                    MacroEngine.Slots[s] = MacroEngine.Slots[s] or { Name = "Combo " .. s, Blocks = {} }
                    if type(savedSlot.Name) == "string" then
                        MacroEngine.Slots[s].Name = savedSlot.Name
                    end
                    for b = 1, MacroEngine.MaxBlocks do
                        local sb = savedSlot.Blocks[b]
                        if type(sb) == "table" then
                            MacroEngine.Slots[s].Blocks[b] = {
                                Enabled = (sb.Enabled == true),
                                Weapon  = tostring(sb.Weapon or "Melee"),
                                Skill   = tostring(sb.Skill or "Z"),
                                Mode    = (sb.Mode == "Hold") and "Hold" or "Tap",
                                Hold    = tonumber(sb.Hold) or 0.05,
                                Delay   = tonumber(sb.Delay) or 0.20,
                                Jumps   = tonumber(sb.Jumps) or 0,
                            }
                        end
                    end
                end
            end
        end
        MacroEngine.ActiveSlot = math.clamp(tonumber(m.activeSlot) or 1, 1, 5)
        MacroEngine.Blocks = MacroEngine.Slots[MacroEngine.ActiveSlot].Blocks
        if SetDropdownUIByKey["MacroActiveSlot"] then
            SetDropdownUIByKey["MacroActiveSlot"](tostring(MacroEngine.ActiveSlot), true)
        end
        if rebuildMacroBlocksUI then rebuildMacroBlocksUI() end

        if type(m.loop) == "boolean" then
            MacroEngine.Loop = m.loop
            MacroEngine.LoopMode = m.loop
            SetSyncedToggleState("MacroLoop", m.loop, false)
        end
        if type(m.mobileBtn) == "boolean" then
            MacroEngine.ensureMobileButton(m.mobileBtn)
            SetSyncedToggleState("MacroMobileBtn", m.mobileBtn, false)
        end
        if type(m.enabled) == "boolean" then
            MacroEngine.toggle(m.enabled)
            SetSyncedToggleState("MacroEnabled", m.enabled, false)
        end
    end

    if type(data.soru) == "table" then
        local s = data.soru
        if type(s.weapon) == "string" then
            SoruController.SkillWeapon = s.weapon
            if SetDropdownUIByKey["SoruWeapon"] then SetDropdownUIByKey["SoruWeapon"](s.weapon, true) end
        end
        if type(s.key) == "string" then
            SoruController.SkillKey = s.key
            if SetDropdownUIByKey["SoruKey"] then SetDropdownUIByKey["SoruKey"](s.key, true) end
        end
        if type(s.delay) == "number" then
            SoruController.SkillDelay = s.delay
            if SetSliderUIByKey["SoruDelay"] then SetSliderUIByKey["SoruDelay"](s.delay, true) end
        end
        if type(s.infinite) == "boolean" then
            SoruController.setInfinite(s.infinite)
            SetSyncedToggleState("SoruInfinite", s.infinite, false)
        end
        if type(s.aimbot) == "boolean" then
            SoruController.setAimbot(s.aimbot)
            SetSyncedToggleState("SoruAimbot", s.aimbot, false)
        end
        if type(s.skillCombo) == "boolean" then
            SoruController.setSkillCombo(s.skillCombo)
            SetSyncedToggleState("SoruSkillCombo", s.skillCombo, false)
        end
    end

    if type(data.movement) == "table" then
        local mv = data.movement
        if type(mv.walkSpeedValue) == "number" then
            MovementEngine.SetWalkSpeedValue(mv.walkSpeedValue)
            if SetSliderUIByKey["MoveWalkSpeedVal"] then SetSliderUIByKey["MoveWalkSpeedVal"](mv.walkSpeedValue, true) end
        end
        if type(mv.walkSpeedEnabled) == "boolean" then
            MovementEngine.SetWalkSpeed(mv.walkSpeedEnabled, MovementEngine.WalkSpeedValue)
            SetSyncedToggleState("MoveWalkSpeed", mv.walkSpeedEnabled, false)
        end
        if type(mv.dashValue) == "number" then
            MovementEngine.SetDashDistance(mv.dashValue)
            if SetSliderUIByKey["MoveDashVal"] then SetSliderUIByKey["MoveDashVal"](mv.dashValue, true) end
        end
        if type(mv.dashEnabled) == "boolean" then
            MovementEngine.SetDashLength(mv.dashEnabled, MovementEngine.DashLengthValue)
            SetSyncedToggleState("MoveDash", mv.dashEnabled, false)
        end
        if type(mv.superJumpPower) == "number" then
            MovementEngine.SetSuperJumpPower(mv.superJumpPower)
            if SetSliderUIByKey["MoveSuperJumpPower"] then SetSliderUIByKey["MoveSuperJumpPower"](mv.superJumpPower, true) end
        end
        if type(mv.superJumpEnabled) == "boolean" then
            MovementEngine.SetSuperJump(mv.superJumpEnabled, MovementEngine.SuperJumpPower)
            SetSyncedToggleState("MoveSuperJump", mv.superJumpEnabled, false)
        end
        if type(mv.infJump) == "boolean" then
            MovementEngine.SetInfiniteJump(mv.infJump)
            SetSyncedToggleState("MoveInfJump", mv.infJump, false)
        end
        if type(mv.noclip) == "boolean" then
            MovementEngine.SetNoclip(mv.noclip)
            SetSyncedToggleState("MoveNoclip", mv.noclip, false)
        end
        if type(mv.waterWalk) == "boolean" then
            MovementEngine.SetWalkOnWater(mv.waterWalk)
            SetSyncedToggleState("MoveWaterWalk", mv.waterWalk, false)
        end
        if type(mv.antiLava) == "boolean" then
            MovementEngine.SetAntiLava(mv.antiLava)
            SetSyncedToggleState("MoveAntiLava", mv.antiLava, false)
        end
        if type(mv.flySpeed) == "number" then
            MovementEngine.SetFlySpeed(mv.flySpeed)
            if SetSliderUIByKey["MoveFlySpeed"] then SetSliderUIByKey["MoveFlySpeed"](mv.flySpeed, true) end
        end
        if type(mv.flyEnabled) == "boolean" then
            MovementEngine.SetFly(mv.flyEnabled, MovementEngine.FlySpeed)
            SetSyncedToggleState("MoveFly", mv.flyEnabled, false)
        end
    end

    if type(data.esp) == "table" then
        local e = data.esp
        if type(e.style) == "string" then
            ESPModule.Style = e.style
            if SetDropdownUIByKey["ESPStyle"] then SetDropdownUIByKey["ESPStyle"](e.style, true) end
        end
        if type(e.textSize) == "number" then
            ESPModule.TextSize = e.textSize
            if SetSliderUIByKey["ESPTextSize"] then SetSliderUIByKey["ESPTextSize"](e.textSize, true) end
        end
        local flagMap = {
            boxes = { "ESPBoxes", "Boxes" },
            names = { "ESPNames", "Names" },
            health = { "ESPHealth", "Health" },
            distance = { "ESPDistance", "Distance" },
            fruit = { "ESPFruit", "Fruit" },
            bounty = { "ESPBounty", "Bounty" },
            level = { "ESPLevel", "Level" },
            tool = { "ESPTool", "Tool" },
            pvpStatus = { "ESPPvPStatus", "PvPStatus" },
            chams = { "ESPChams", "Chams" },
            tracers = { "ESPTracers", "Tracers" },
        }
        for k, pair in pairs(flagMap) do
            if type(e[k]) == "boolean" then
                ESPModule[pair[2]] = e[k]
                SetSyncedToggleState(pair[1], e[k], false)
            end
        end
        if type(e.enabled) == "boolean" then
            ESPModule.toggle(e.enabled)
            SetSyncedToggleState("ESPEnabled", e.enabled, false)
        end
    end

    if type(data.widgets) == "table" then
        local w = data.widgets
        if type(w.superJump) == "boolean" then
            ExtraWidgetsModule.SetSuperJumpWidgetVisible(w.superJump)
            SetSyncedToggleState("WidgetSuperJump", w.superJump, false)
        end
        if type(w.camlock) == "boolean" then
            ExtraWidgetsModule.SetCamlockWidgetVisible(w.camlock)
            SetSyncedToggleState("WidgetCamlock", w.camlock, false)
        end
        if type(w.dragonM1) == "boolean" then
            _G.DarlingX_DragonM1Enabled = w.dragonM1
            ExtraWidgetsModule.SetDragonM1WidgetVisible(w.dragonM1)
            SetSyncedToggleState("WidgetDragonM1", w.dragonM1, false)
        end
        if type(w.sanguine) == "boolean" then
            _G.DarlingX_SanguineBoost = w.sanguine
            ExtraWidgetsModule.SetSanguineWidgetVisible(w.sanguine)
            SetSyncedToggleState("WidgetSanguine", w.sanguine, false)
        end
        if type(w.lockAll) == "boolean" then
            FloatingWidgetModule.LockAll(w.lockAll)
            SetSyncedToggleState("LockAllWidgets", w.lockAll, false)
        end
    end

    if type(data.tweaks) == "table" then
        local tw = data.tweaks
        if type(tw.fflags) == "boolean" then
            ClientTweaks.SetFFlags1(tw.fflags)
            SetSyncedToggleState("TweakFFlags", tw.fflags, false)
        end
        if type(tw.noAnim) == "boolean" then
            ClientTweaks.SetNoAnimations(tw.noAnim)
            SetSyncedToggleState("TweakNoAnim", tw.noAnim, false)
        end
        if type(tw.noShake) == "boolean" then
            ClientTweaks.SetNoCameraShake(tw.noShake)
            SetSyncedToggleState("TweakNoShake", tw.noShake, false)
        end
        if type(tw.muteMusic) == "boolean" then
            ClientTweaks.SetMuteBackgroundMusic(tw.muteMusic)
            SetSyncedToggleState("TweakMuteMusic", tw.muteMusic, false)
        end
        if type(tw.fpsCounter) == "boolean" then
            SetFPSPingVisible(tw.fpsCounter)
            SetSyncedToggleState("TweakFPSCounter", tw.fpsCounter, false)
        end
    end

    suspendSave = false
end

local function LoadConfigFromDisk(silent)
    if not exIsFile or not exReadFile then return false end
    local okExists, exists = pcall(exIsFile, SAVE_FILE_NAME)
    if not okExists or not exists then return false end

    local okRead, raw = pcall(exReadFile, SAVE_FILE_NAME)
    if not okRead or type(raw) ~= "string" or #raw < 2 then return false end

    local okDecode, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
    if okDecode and type(decoded) == "table" then
        applyState(decoded)
        if not silent then
            Notify("Auto Save", "Loaded saved configuration.", 2, true)
        end
        return true
    end
    return false
end

local autoSavePage = Pages.AutoSave
local autoSaveCard = CreateCard(autoSavePage, "Auto Save & Config")
AddToggle(autoSaveCard, "Auto Save Settings", "Automatically save changes to disk", true, function(v)
    AutoSaveEnabled = v
    if v then SaveConfigToDisk(true) end
end, "AutoSaveEnabled")
AddButton(autoSaveCard, "Save Now", function()
    SaveConfigToDisk(false)
end)
AddButton(autoSaveCard, "Load Saved Config", function()
    if not LoadConfigFromDisk(false) then
        Notify("Auto Save", "No saved config file found.", 2, true)
    end
end)

-- ============================================================
-- 10. THEMES & WALLPAPERS TAB
-- ============================================================
local themesPage = Pages.Themes
local themeCard = CreateCard(themesPage, "Accent & Typography")
AddDropdown(themeCard, "Accent Theme", THEME_ORDER, CurrentThemeName, function(opt)
    ApplyTheme(opt)
end, "AccentTheme")
AddSlider(themeCard, "Rainbow Speed", 0.1, 2.0, RainbowSpeed, function(v)
    RainbowSpeed = v
end, "RainbowSpeed")
AddDropdown(themeCard, "Font Family", FONT_ORDER, CurrentFontName, function(opt)
    ApplyFont(opt)
end, "FontFamily")
AddButton(themeCard, "Reset Theme to Cyan", function()
    ResetTheme()
end)

local wpCard = CreateCard(themesPage, "Wallpapers & Live Motion")
local wpNames = {}
for _, w in ipairs(WALLPAPERS) do table.insert(wpNames, w.name) end

AddDropdown(wpCard, "Wallpaper Preset", wpNames, WALLPAPERS[currentBgIdx].name, function(opt)
    for i, w in ipairs(WALLPAPERS) do
        if w.name == opt then
            CustomWallpaperId = ""
            ApplyWallpaperByIndex(i)
            break
        end
    end
end, "WallpaperPreset")

AddTextInput(wpCard, "Custom Asset ID (e.g. rbxassetid://...)", CustomWallpaperId, function(txt)
    ApplyCustomWallpaper(txt)
end, "CustomWallpaperId")

AddDropdown(wpCard, "Live Motion Mode", { "Drift", "Pulse", "Cyber Grid", "Static" }, LiveWallpaperMode, function(opt)
    LiveWallpaperMode = opt
end, "LiveWallpaperMode")

AddSlider(wpCard, "Motion Speed", 0.2, 3.0, LiveWallpaperSpeed, function(v)
    LiveWallpaperSpeed = v
end, "LiveWallpaperSpeed")

AddToggle(wpCard, "Ambient Rain", "Show subtle falling rain particles", RainEnabled, function(v)
    RainEnabled = v
    if RainEnabled and Main.Visible then StartRainAnimation() else StopRainAnimation() end
end, "RainEnabled")

AddSlider(wpCard, "Rain Drops", 1, RainPoolCapacity, MaxRainDrops, function(v)
    MaxRainDrops = math.clamp(math.floor(v), 1, RainPoolCapacity)
    if RainEnabled and Main.Visible then
        StopRainAnimation()
        StartRainAnimation()
    end
end, "RainCount")

-- ============================================================
-- STARTUP SYNC & AUTO-LOAD
-- ============================================================
LoadConfigFromDisk(true)
SelectTabById("Home")
if RainEnabled then
    task.delay(0.3, function()
        if Main and Main.Visible and RainEnabled then
            StartRainAnimation()
        end
    end)
end

uiReadyToOpen = true
triggerUIOpen()

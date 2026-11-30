--[[
    M_M HUB | Modern Glass UI + Live Wallpapers + Aimbot + ESP + Client Tweaks + Soru + Movement + Widgets + Auto Save + Smart Macro + Auto Buso + Auto Ken + Auto V3 + Auto V4
    Optimized & Hardened Build (v4.5)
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
local TeleportService = game:GetService("TeleportService")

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

local IsScriptRunning = true
local ActiveConnections = {}
local function trackConn(conn)
    if conn then
        ActiveConnections[#ActiveConnections + 1] = conn
    end
    return conn
end

-- ============================================================
-- SHARED INPUT / DRAG DISPATCHER (SINGLE GLOBAL LISTENER)
-- ============================================================
local ActiveDragHandlers = {}

trackConn(UserInputService.InputChanged:Connect(function(input)
    if not IsScriptRunning then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        for id, handler in pairs(ActiveDragHandlers) do
            if handler.onMove then
                local ok = pcall(handler.onMove, input)
                if not ok then ActiveDragHandlers[id] = nil end
            end
        end
    end
end))

trackConn(UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        for id, handler in pairs(ActiveDragHandlers) do
            if handler.onEnd then
                pcall(handler.onEnd, input)
            end
            if handler.autoClearOnEnd then
                ActiveDragHandlers[id] = nil
            end
        end
    end
end))

local function RegisterDragHandler(id, onMove, onEnd, autoClearOnEnd)
    ActiveDragHandlers[id] = {
        onMove = onMove,
        onEnd = onEnd,
        autoClearOnEnd = (autoClearOnEnd ~= false),
    }
end

local function UnregisterDragHandler(id)
    ActiveDragHandlers[id] = nil
end

local function ConnectButton(button, callback)
    if not button then return end
    button.Active = true
    button.Selectable = true

    local lastActivation = 0
    local touchStartPos = nil

    local function activate()
        local now = os.clock()
        if now - lastActivation < 0.18 then return end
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

    button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            touchStartPos = input.Position
        end
    end)

    button.InputEnded:Connect(function(input)
        if (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) and touchStartPos then
            local dist = (input.Position - touchStartPos).Magnitude
            touchStartPos = nil
            if dist < 16 then
                activate()
            end
        end
    end)
end

local lp = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local function ResolveGuiParent()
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
    local curLp = lp or Players.LocalPlayer
    if curLp then
        return curLp:FindFirstChildOfClass("PlayerGui") or curLp:FindFirstChild("PlayerGui") or curLp:WaitForChild("PlayerGui", 5)
    end
    return nil
end

local parentGui = ResolveGuiParent()

-- Clean up previous instances
pcall(function()
    local target = parentGui or (lp and lp:FindFirstChild("PlayerGui"))
    if target then
        local exactNames = {
            DarlingHub_FOV = true,
            DarlingHub_Tracers_Overlay = true,
            DarlingPvPESPOverlay = true,
            DarlingFloatingWidgets = true,
            DarlingMacroWidget = true,
            SuperJumpWidget = true,
            CamlockWidget = true,
            DragonM1Widget = true,
            SanguineWidget = true,
            MMHub_FOV = true,
            MMHub_Tracers_Overlay = true,
            MMHub_PvPESPOverlay = true,
            MMHub_UI = true,
            MMHub_IntroGui = true,
        }
        for _, old in ipairs(target:GetChildren()) do
            if exactNames[old.Name] or old.Name:find("MMHub", 1, true) or old.Name:find("M_M_HUB", 1, true) or old.Name:find("DarlingX", 1, true) then
                pcall(function() old:Destroy() end)
            end
        end
    end
end)

local function FormatNumber(n)
    if type(n) ~= "number" then return tostring(n or "--") end
    if n >= 1000000000 then
        return string.format("%.2fB", n / 1000000000)
    elseif n >= 1000000 then
        return string.format("%.1fM", n / 1000000)
    elseif n >= 1000 then
        return string.format("%.1fK", n / 1000)
    end
    return tostring(math.floor(n))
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
local ThemeFills = {}
local ActiveToggles = {}
local InactiveToggleColor = Color3.fromRGB(30, 28, 42)

local function SetActiveToggle(toggle, active)
    if not toggle then return end
    if active then
        ActiveToggles[toggle] = true
        toggle.BackgroundColor3 = CurrentAccent
    else
        ActiveToggles[toggle] = nil
        toggle.BackgroundColor3 = InactiveToggleColor
    end
end

local function UpdateThemeColors()
    for i = #ThemeStrokes, 1, -1 do
        local stroke = ThemeStrokes[i]
        if stroke and stroke.Parent then
            stroke.Color = CurrentAccent
        else
            ThemeStrokes[i] = ThemeStrokes[#ThemeStrokes]
            ThemeStrokes[#ThemeStrokes] = nil
        end
    end
    for i = #ThemeTexts, 1, -1 do
        local label = ThemeTexts[i]
        if label and label.Parent then
            label.TextColor3 = CurrentAccent
        else
            ThemeTexts[i] = ThemeTexts[#ThemeTexts]
            ThemeTexts[#ThemeTexts] = nil
        end
    end
    for i = #ThemeFills, 1, -1 do
        local frame = ThemeFills[i]
        if frame and frame.Parent then
            frame.BackgroundColor3 = CurrentAccent
        else
            ThemeFills[i] = ThemeFills[#ThemeFills]
            ThemeFills[#ThemeFills] = nil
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
    ThemeStrokes[#ThemeStrokes + 1] = stroke
    stroke.Color = CurrentAccent
end

local function RegisterThemeText(label)
    ThemeTexts[#ThemeTexts + 1] = label
    label.TextColor3 = CurrentAccent
    label.Font = CurrentFont
end

local function RegisterThemeFill(frame)
    ThemeFills[#ThemeFills + 1] = frame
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
            ThemeTexts[i] = ThemeTexts[#ThemeTexts]
            ThemeTexts[#ThemeTexts] = nil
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
        CachedChar = nil,
        CachedNoclipParts = {},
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

    local function rebuildCharPartCache(char)
        Engine.CachedChar = char
        table.clear(Engine.CachedNoclipParts)
        if not char then return end
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                Engine.CachedNoclipParts[#Engine.CachedNoclipParts + 1] = part
            end
        end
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
                    if Engine.CachedChar ~= char then
                        rebuildCharPartCache(char)
                    end
                    for i = 1, #Engine.CachedNoclipParts do
                        local part = Engine.CachedNoclipParts[i]
                        if part and part.Parent and part.CanCollide then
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
        if value then Engine.WalkSpeedValue = tonumber(value) or 150 end
        _G.DarlingX_CustomWalkSpeed = Engine.WalkSpeedEnabled
        _G.DarlingX_WalkSpeedVal = Engine.WalkSpeedValue

        if not Engine.WalkSpeedEnabled then
            local _, hum = getCharacter()
            if hum then hum.WalkSpeed = 16 end
        end
        checkSteppedGating()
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
                            char:SetAttribute("DashLength", targetLen)
                            char:SetAttribute("DashLengthAir", targetLen)
                        end
                    end
                    task.wait(0.25)
                end
                Engine.DashThread = nil
            end)
        else
            local char = LocalPlayer and LocalPlayer.Character
            if char then
                char:SetAttribute("DashLength", 1)
                char:SetAttribute("DashLengthAir", 1)
            end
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
            if bv and bv.Parent then bv:Destroy() end
        end)
    end

    function Engine.SetSuperJump(enabled, power)
        Engine.SuperJumpEnabled = (enabled == true)
        if power then Engine.SuperJumpPower = tonumber(power) or 216 end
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
                    hum:ChangeState(Enum.HumanoidStateType.Jumping)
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
        if Engine.NoclipEnabled then
            local char = getCharacter()
            rebuildCharPartCache(char)
        end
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

    local PROTECTED_LIMBS = {
        HumanoidRootPart = true,
        Torso = true,
        UpperTorso = true,
        LowerTorso = true,
        Head = true,
    }

    function Engine.SetAntiLava(enabled)
        Engine.AntiLavaEnabled = (enabled == true)
        _G.DarlingX_AntiLava = Engine.AntiLavaEnabled

        if Engine.AntiLavaEnabled and IsScriptRunning then
            if not Engine.AntiLavaConn then
                local timer = 0
                Engine.AntiLavaConn = RunService.Heartbeat:Connect(function(dt)
                    timer = timer + dt
                    if timer < 0.35 then return end
                    timer = 0
                    if not IsScriptRunning or not Engine.AntiLavaEnabled then return end
                    local char = LocalPlayer and LocalPlayer.Character
                    if char then
                        for _, part in ipairs(char:GetChildren()) do
                            if part:IsA("BasePart") and not PROTECTED_LIMBS[part.Name] and part.CanTouch then
                                part.CanTouch = false
                            end
                        end
                    end
                end)
            end
            for _, v in ipairs(Workspace:GetChildren()) do
                if v.Name == "Lava" or v.Name == "LavaParts" then
                    pcall(function() v:Destroy() end)
                end
            end
        else
            if Engine.AntiLavaConn then
                pcall(function() Engine.AntiLavaConn:Disconnect() end)
                Engine.AntiLavaConn = nil
            end
            local char = LocalPlayer and LocalPlayer.Character
            if char then
                for _, part in ipairs(char:GetChildren()) do
                    if part:IsA("BasePart") then
                        part.CanTouch = true
                    end
                end
            end
        end
    end

    local function updateFlyMovement()
        if not IsScriptRunning or not Engine.FlyEnabled then return end
        local char, hum, hrp = getCharacter()
        if not char or not hum or not hrp or hum.Health <= 0 then return end
        if not Engine.FlyBodyVelocity or not Engine.FlyBodyGyro then return end

        local cam = Workspace.CurrentCamera
        if not cam then return end
        local camCF = cam.CFrame
        Engine.FlyBodyGyro.CFrame = camCF

        local moveDir = Vector3.zero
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
        Engine.FlyBodyVelocity.Velocity = (moveDir.Magnitude > 0) and (moveDir.Unit * spd) or Vector3.zero
    end

    function Engine.SetFly(enabled, speed)
        Engine.FlyEnabled = (enabled == true)
        if speed then Engine.FlySpeed = tonumber(speed) or 70 end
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
                bv.Velocity = Vector3.zero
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
                    local kc = inp.KeyCode
                    if kc == Enum.KeyCode.W then Engine.FlyKeys.W = true
                    elseif kc == Enum.KeyCode.A then Engine.FlyKeys.A = true
                    elseif kc == Enum.KeyCode.S then Engine.FlyKeys.S = true
                    elseif kc == Enum.KeyCode.D then Engine.FlyKeys.D = true
                    elseif kc == Enum.KeyCode.Space then Engine.FlyKeys.Space = true
                    elseif kc == Enum.KeyCode.LeftShift then Engine.FlyKeys.LeftShift = true end
                end)
            end
            if not Engine.FlyInputEndedConn then
                Engine.FlyInputEndedConn = UserInputService.InputEnded:Connect(function(inp)
                    local kc = inp.KeyCode
                    if kc == Enum.KeyCode.W then Engine.FlyKeys.W = false
                    elseif kc == Enum.KeyCode.A then Engine.FlyKeys.A = false
                    elseif kc == Enum.KeyCode.S then Engine.FlyKeys.S = false
                    elseif kc == Enum.KeyCode.D then Engine.FlyKeys.D = false
                    elseif kc == Enum.KeyCode.Space then Engine.FlyKeys.Space = false
                    elseif kc == Enum.KeyCode.LeftShift then Engine.FlyKeys.LeftShift = false end
                end)
            end

            if not Engine.FlyConn then
                Engine.FlyConn = RunService.Stepped:Connect(updateFlyMovement)
            end
        else
            if Engine.FlyConn then pcall(function() Engine.FlyConn:Disconnect() end); Engine.FlyConn = nil end
            if Engine.FlyInputBeganConn then pcall(function() Engine.FlyInputBeganConn:Disconnect() end); Engine.FlyInputBeganConn = nil end
            if Engine.FlyInputEndedConn then pcall(function() Engine.FlyInputEndedConn:Disconnect() end); Engine.FlyInputEndedConn = nil end
            for k in pairs(Engine.FlyKeys) do Engine.FlyKeys[k] = false end
            if Engine.FlyBodyVelocity then pcall(function() Engine.FlyBodyVelocity:Destroy() end); Engine.FlyBodyVelocity = nil end
            if Engine.FlyBodyGyro then pcall(function() Engine.FlyBodyGyro:Destroy() end); Engine.FlyBodyGyro = nil end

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

        local _, hum = getCharacter()
        if hum then
            hum.WalkSpeed = 16
            hum.JumpPower = 50
        end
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
    if isCharacterPart(obj) then return end
    if obj:IsA("BasePart") then
        obj.Material = Enum.Material.SmoothPlastic
        obj.Reflectance = 0
        obj.CastShadow = false
        if not obj.Anchored then
            local s = obj.Size
            if s.X < 2 and s.Y < 2 and s.Z < 2 then
                obj.Transparency = 1
                obj.CanCollide = false
            end
        end
    elseif obj:IsA("Decal") or obj:IsA("Texture") then
        obj.Transparency = 1
    elseif obj:IsA("ParticleEmitter") then
        obj.Rate = math.min(obj.Rate, 1)
        obj.Speed = NumberRange.new(0)
    elseif obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") or obj:IsA("Trail") or obj:IsA("Beam") then
        obj.Enabled = false
    end
end

local function clearAtmosphere()
    pcall(function()
        Lighting.FogStart = 0
        Lighting.FogEnd = 1e5
        Lighting.Brightness = 1
        Lighting.GlobalShadows = false
        for _, effect in ipairs(Lighting:GetChildren()) do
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

function ClientTweaks.SetFFlags1(state)
    local target = (state == true)
    if ClientTweaks.FFlags1Enabled == target then return end
    ClientTweaks.FFlags1Enabled = target

    if ClientTweaks.FFlags1Enabled then
        local setfps = (type(setfpscap) == "function" and setfpscap) or getExecutorFunc("setfpscap")
        if setfps then pcall(setfps, 120) end

        local sff = (type(setfflag) == "function" and setfflag) or getExecutorFunc("setfflag")
        if sff then
            pcall(sff, "DFIntTaskSchedulerTargetFps", "120")
            pcall(sff, "FIntRenderShadowIntensity", "0")
            pcall(sff, "FFlagGlobalWindRendering", "False")
            pcall(sff, "FIntFRMMinGrassDistance", "0")
            pcall(sff, "FIntFRMMaxGrassDistance", "0")
        end

        pcall(function()
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
            settings().Physics.PhysicsEnvironmentalThrottle = Enum.EnviromentalPhysicsThrottle.Disabled
        end)

        local terrain = Workspace:FindFirstChildOfClass("Terrain")
        if terrain then
            terrain.WaterWaveSize = 0
            terrain.WaterWaveSpeed = 0
            terrain.WaterReflectance = 0
            terrain.WaterTransparency = 0
        end

        clearAtmosphere()

        task.spawn(function()
            local all = Workspace:GetDescendants()
            for i = 1, #all do
                if not ClientTweaks.FFlags1Enabled or not IsScriptRunning then break end
                optimizePart(all[i])
                if i % 350 == 0 then
                    RunService.Heartbeat:Wait()
                end
            end
        end)

        if not ClientTweaks.FFlagsAddedConn then
            ClientTweaks.FFlagsAddedConn = Workspace.DescendantAdded:Connect(function(v)
                if not ClientTweaks.FFlags1Enabled or not IsScriptRunning then return end
                if v:IsA("BasePart") or v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam") or v:IsA("Decal") then
                    optimizePart(v)
                end
            end)
        end

        if not ClientTweaks.FFlagsThread then
            ClientTweaks.FFlagsThread = task.spawn(function()
                while ClientTweaks.FFlags1Enabled and IsScriptRunning do
                    clearAtmosphere()
                    task.wait(4.0)
                end
                ClientTweaks.FFlagsThread = nil
            end)
        end
    else
        if ClientTweaks.FFlagsAddedConn then pcall(function() ClientTweaks.FFlagsAddedConn:Disconnect() end); ClientTweaks.FFlagsAddedConn = nil end
        if ClientTweaks.FFlagsThread then pcall(task.cancel, ClientTweaks.FFlagsThread); ClientTweaks.FFlagsThread = nil end

        Lighting.GlobalShadows = true
        Lighting.FogStart = 0
        Lighting.FogEnd = 100000
        Lighting.Brightness = 2

        local terrain = Workspace:FindFirstChildOfClass("Terrain")
        if terrain then
            terrain.WaterWaveSize = 0.15
            terrain.WaterWaveSpeed = 10
            terrain.WaterReflectance = 0.05
            terrain.WaterTransparency = 1
        end

        pcall(function()
            settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic
            settings().Physics.PhysicsEnvironmentalThrottle = Enum.EnviromentalPhysicsThrottle.Default
        end)

        local setfps = (type(setfpscap) == "function" and setfpscap) or getExecutorFunc("setfpscap")
        if setfps then pcall(setfps, 60) end
    end
end

local ATTACK_KEYWORDS = { "attack", "slash", "punch", "m1", "combo", "hit", "tool", "ability", "skill", "kamehameha", "bullet", "gun", "sword", "melee", "fruit" }

local function isAttackAnim(track)
    if track.Priority == Enum.AnimationPriority.Action or track.Priority == Enum.AnimationPriority.Action2 then
        return true
    end
    local name = string.lower(track.Name or "")
    for i = 1, #ATTACK_KEYWORDS do
        if string.find(name, ATTACK_KEYWORDS[i], 1, true) then return true end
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
            if now - lastAnimTick < 0.1 then return end
            lastAnimTick = now

            local char = lp and lp.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if not hum then return end
            hum.AutoRotate = true

            local animator = hum:FindFirstChildOfClass("Animator")
            if not animator then return end

            for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                if not isAttackAnim(track) then
                    track:Stop(0)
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
            local char = lp and lp.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum and hum.CameraOffset.Magnitude > 0.01 then
                hum.CameraOffset = Vector3.zero
            end
        end)
    elseif not target and ClientTweaks.NoCameraShakeConn then
        pcall(function() ClientTweaks.NoCameraShakeConn:Disconnect() end)
        ClientTweaks.NoCameraShakeConn = nil
        local char = lp and lp.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then hum.CameraOffset = Vector3.zero end
    end
end

local function isAmbientOrMusicSound(snd)
    if not snd or not snd:IsA("Sound") or isCharacterPart(snd) then return false end
    if snd.Parent == SoundService or snd:IsDescendantOf(SoundService) or snd.Parent == Workspace then
        return true
    end
    local name = string.lower(snd.Name or "")
    return name:find("music", 1, true) ~= nil
        or name:find("bgm", 1, true) ~= nil
        or name:find("ambient", 1, true) ~= nil
        or name:find("soundtrack", 1, true) ~= nil
        or name:find("theme", 1, true) ~= nil
end

local function muteSoundInstance(snd)
    if not isAmbientOrMusicSound(snd) then return end
    if ClientTweaks.SavedSoundVolumes[snd] == nil then
        ClientTweaks.SavedSoundVolumes[snd] = snd.Volume
    end
    snd.Volume = 0
end

local function restoreAllSounds()
    for snd, prevVol in pairs(ClientTweaks.SavedSoundVolumes) do
        if snd and snd.Parent and snd:IsA("Sound") then
            snd.Volume = tonumber(prevVol) or 0.5
        end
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
        for _, obj in ipairs(Workspace:GetChildren()) do
            if obj:IsA("Sound") then muteSoundInstance(obj) end
        end

        if not ClientTweaks.MusicAddedConn then
            ClientTweaks.MusicAddedConn = SoundService.DescendantAdded:Connect(function(obj)
                if ClientTweaks.MuteBackgroundMusicEnabled and IsScriptRunning and obj:IsA("Sound") then
                    muteSoundInstance(obj)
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
        return ReplicatedStorage:FindFirstChild("Remotes")
    end

    local function getCommE()
        if Controller._commE and Controller._commE.Parent then return Controller._commE end
        local rem = getRemotesFolder()
        if rem then Controller._commE = rem:FindFirstChild("CommE") end
        return Controller._commE
    end

    local function getCommF()
        if Controller._commF and Controller._commF.Parent then return Controller._commF end
        local rem = getRemotesFolder()
        if rem then Controller._commF = rem:FindFirstChild("CommF_") or rem:FindFirstChild("CommF") end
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

    local function fireOrInvokeRemote(remote, a1, a2)
        if not remote then return false end
        if remote:IsA("RemoteFunction") then
            return pcall(function() remote:InvokeServer(a1, a2) end)
        elseif remote:IsA("RemoteEvent") then
            return pcall(function() remote:FireServer(a1, a2) end)
        end
        return false
    end

    local function triggerBuso(char)
        if char:FindFirstChild("HasBuso") or char:GetAttribute("BusoActive") == true or char:GetAttribute("HasBuso") == true then
            return
        end
        local now = os.clock()
        if (now - Controller._lastBusoAttempt) < 1.25 then return end
        Controller._lastBusoAttempt = now

        if fireOrInvokeRemote(getCommF(), "Buso") then return end
        if fireOrInvokeRemote(getCommE(), "Buso") then return end
        pressKeyFallback(Enum.KeyCode.J)
    end

    local function triggerKen(char)
        if char:GetAttribute("KenActive") == true or char:GetAttribute("ObservationActive") == true
            or char:GetAttribute("HasKen") == true or char:FindFirstChild("HasKen") or char:FindFirstChild("Ken") then
            return
        end
        local now = os.clock()
        if (now - Controller._lastKenAttempt) < 1.35 then return end
        Controller._lastKenAttempt = now

        if fireOrInvokeRemote(getCommE(), "Ken", true) then return end
        pressKeyFallback(Enum.KeyCode.E)
    end

    local function triggerV3(char)
        if char:GetAttribute("RaceV3Active") == true or char:GetAttribute("V3Active") == true
            or char:FindFirstChild("RaceV3Active") or char:FindFirstChild("V3Active") then
            return
        end
        local now = os.clock()
        if (now - Controller._lastV3Attempt) < 2.0 then return end
        Controller._lastV3Attempt = now

        local commE = getCommE()
        if commE then
            if fireOrInvokeRemote(commE, "ActivateAbility") then return end
            if fireOrInvokeRemote(commE, "V3") then return end
        end
        pressKeyFallback(Enum.KeyCode.T)
    end

    local function triggerV4(char)
        if char:GetAttribute("RaceV4Active") == true or char:GetAttribute("V4Active") == true
            or char:GetAttribute("AwakeningActive") == true or char:FindFirstChild("RaceV4Active")
            or char:FindFirstChild("V4Active") or char:FindFirstChild("Awakening") then
            return
        end
        local now = os.clock()
        if (now - Controller._lastV4Attempt) < 2.5 then return end
        Controller._lastV4Attempt = now

        local bp = lp and lp:FindFirstChild("Backpack")
        local awk = (bp and bp:FindFirstChild("Awakening")) or char:FindFirstChild("Awakening")
        local awkRemote = awk and awk:FindFirstChild("RemoteFunction")
        if awkRemote and fireOrInvokeRemote(awkRemote, true) then return end
        if fireOrInvokeRemote(getCommE(), "V4") then return end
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
                    local char = lp and lp.Character
                    local hum = char and char:FindFirstChildOfClass("Humanoid")
                    if char and hum and hum.Health > 0 then
                        if Controller.AutoBusoEnabled then triggerBuso(char) end
                        if Controller.AutoKenEnabled then triggerKen(char) end
                        if Controller.AutoV3Enabled then triggerV3(char) end
                        if Controller.AutoV4Enabled then triggerV4(char) end
                    end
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
        if not char then warn("[HakiController] No character") return end
        print("[HakiController] Attributes:", HttpService:JSONEncode(char:GetAttributes()))
    end

    function Controller.SetAutoBuso(state)
        Controller.AutoBusoEnabled = (state == true)
        _G.MMHub_AutoBuso = Controller.AutoBusoEnabled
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
        checkLoopGating()
    end

    function Controller.SetAutoV4(state)
        Controller.AutoV4Enabled = (state == true)
        _G.MMHub_AutoV4 = Controller.AutoV4Enabled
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

    local FLASH_NAMES = { "flashstepregular", "flashstepdraco", "flashstep", "soru" }
    local FLASH_IDS = { ["17555632156"] = true, ["18461649274"] = true, ["616006778"] = true, ["616010882"] = true, ["5403485593"] = true, ["5403491911"] = true }

    local function isFlashstepAnim(track)
        if not track then return false end
        local name = string.lower(track.Name or "")
        for i = 1, #FLASH_NAMES do
            if string.find(name, FLASH_NAMES[i], 1, true) then return true end
        end
        local anim = track.Animation
        local id = anim and anim.AnimationId and anim.AnimationId:match("%d+")
        return id ~= nil and FLASH_IDS[id] == true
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
                if eHRP and eHum and eHum.Health > 0 and (myHRP.Position - eHRP.Position).Magnitude <= Controller.MaxDistance then
                    return eHRP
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
        if Controller.Hooked or not hookmetamethod or not newcclosure then return end
        local ok = pcall(function()
            local oldIndex
            oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
                if IsScriptRunning and Controller.AimbotEnabled and Mouse and self == Mouse and (key == "Hit" or key == "Target") and not (checkcaller and checkcaller()) then
                    local targetHRP = getAimbotTarget()
                    if targetHRP then
                        return (key == "Hit") and CFrame.new(targetHRP.Position) or targetHRP
                    end
                end
                return oldIndex(self, key)
            end))
            Controller.Hooked = true
        end)
        if not ok then Controller.Hooked = false end
    end

    local function isToolMatchingType(tool, targetType)
        if not tool or not tool:IsA("Tool") then return false end
        local tt = string.lower(tool.ToolTip or "")
        local name = string.lower(tool.Name)
        local tType = string.lower(targetType or "Fruit")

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
        if not IsScriptRunning or not Controller.SkillComboEnabled or isComboRunning then return end
        isComboRunning = true

        task.spawn(function()
            task.wait(tonumber(Controller.SkillDelay) or 0.25)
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

            local bp = not foundTool and lp and lp:FindFirstChildOfClass("Backpack")
            if bp then
                for _, item in ipairs(bp:GetChildren()) do
                    if isToolMatchingType(item, targetToolName) then
                        foundTool = item
                        hum:EquipTool(foundTool)
                        task.wait(0.08)
                        break
                    end
                end
            end

            local keyEnum = Enum.KeyCode[Controller.SkillKey or "Z"]
            if keyEnum and VirtualInputManager then
                pcall(function()
                    VirtualInputManager:SendKeyEvent(true, keyEnum, false, game)
                    task.wait(0.05)
                    VirtualInputManager:SendKeyEvent(false, keyEnum, false, game)
                end)
            end

            task.wait(0.35)
            isComboRunning = false
        end)
    end

    local function setupCharacter(char)
        if not char then return end
        for _, c in ipairs(Controller.CharConns) do pcall(function() c:Disconnect() end) end
        table.clear(Controller.CharConns)

        if Controller.InfiniteEnabled then
            char:SetAttribute("FlashstepCooldown", 1)
            Controller.CharConns[#Controller.CharConns + 1] = char:GetAttributeChangedSignal("FlashstepCooldown"):Connect(function()
                if IsScriptRunning and Controller.InfiniteEnabled and char:GetAttribute("FlashstepCooldown") ~= 1 then
                    char:SetAttribute("FlashstepCooldown", 1)
                end
            end)
        end

        local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 4)
        if hum then
            Controller.CharConns[#Controller.CharConns + 1] = hum.AnimationPlayed:Connect(function(track)
                if IsScriptRunning and Controller.SkillComboEnabled and isFlashstepAnim(track) then
                    executeSkillCombo()
                end
            end)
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
                        c:SetAttribute("FlashstepCooldown", 1)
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
        if lp.Character then setupCharacter(lp.Character) end
        trackConn(lp.CharacterAdded:Connect(setupCharacter))
    end

    return Controller
end)()

-- ============================================================
-- SMART MACRO ENGINE (10 BLOCKS + HOLD + DELAY + JUMP)
-- ============================================================
local MacroEngine = (function()
    local LocalPlayer = Players.LocalPlayer
    local VIM = VirtualInputManager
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
        Engine.Slots[s] = { Name = "Combo " .. s, Blocks = makeDefaultBlocks() }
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
            local blk = Engine.Slots[sIdx].Blocks[b]
            if not blk then
                Engine.Slots[sIdx].Blocks[b] = { Enabled = false, Weapon = "Melee", Skill = "Z", Mode = "Tap", Hold = 0.05, Delay = 0.20, Jumps = 0 }
            else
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
                if not pcall(cb, Engine.Status) then
                    table.remove(statusCallbacks, i)
                end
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
        Melee = { Melee = true },
        Sword = { Sword = true },
        Fruit = { ["Blox Fruit"] = true, Fruit = true },
        Gun   = { Gun = true },
    }

    local CATEGORY_KEYWORDS = {
        Melee = { "godhuman", "superhuman", "karate", "claw", "talon", "step", "sanguine", "combat", "breath", "kung fu" },
        Sword = { "blade", "katana", "saber", "scythe", "anchor", "trident", "dagger", "cutlass", "sword" },
        Fruit = { "fruit", "-" },
        Gun   = { "rifle", "cannon", "bow", "gun", "guitar", "kabucha", "slingshot", "bazooka" },
    }

    local function toolMatches(tool, category)
        if not (tool and tool:IsA("Tool")) then return false end
        local tips = CATEGORY_TIPS[category]
        if not tips then return false end

        local tip = tostring(tool.ToolTip or "")
        local wType = tostring(tool:GetAttribute("WeaponType") or tool:GetAttribute("ItemType") or "")
        if tips[tip] or tips[wType] then return true end

        if category == "Gun" and tool:FindFirstChild("RemoteFunctionShoot") then return true end
        if tool:FindFirstChild(category) then return true end

        local name = string.lower(tool.Name)
        local kws = CATEGORY_KEYWORDS[category]
        if kws then
            for i = 1, #kws do
                if string.find(name, kws[i], 1, true) then return true end
            end
        end
        return false
    end

    local function equipWeaponCategory(category, token)
        local curLp = LocalPlayer or Players.LocalPlayer
        if not curLp then return nil end
        local char = curLp.Character
        if not char then return nil end
        if not category or category == "None" then
            return char:FindFirstChildOfClass("Tool")
        end

        local held = char:FindFirstChildOfClass("Tool")
        if held and toolMatches(held, category) then return held end

        local backpack = curLp:FindFirstChildOfClass("Backpack")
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

        hum:EquipTool(target)
        local deadline = os.clock() + 0.5
        while os.clock() < deadline do
            if not isRunning(token) then return nil end
            if target.Parent == char then return target end
            task.wait(0.015)
        end
        return (target.Parent == char) and target or nil
    end

    local function castBlockSkill(block, token)
        if not isRunning(token) then return false end
        local skillName = tostring(block.Skill or "Z")
        if skillName == "Jump" or skillName == "None" then return true end

        local keyCode = Enum.KeyCode[skillName]
        if not keyCode or not VIM then return isRunning(token) end

        local holdDuration = (block.Mode == "Hold") and math.clamp(tonumber(block.Hold) or 0.25, 0.045, 5) or 0.045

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
                hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
                hum:ChangeState(Enum.HumanoidStateType.Jumping)
                hum.Jump = true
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

        if not castBlockSkill(block, token) or not isRunning(token) then
            releaseActiveKey()
            return false
        end

        if jumpsVal > 0 and not runPostSkillJumps(jumpsVal, token) then return false end
        if delayVal > 0 and not waitFor(delayVal, token) then return false end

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
                        if not runBlock(idx, block, token) or not isRunning(token) then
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
        if Engine.Running then Engine.stopMacro() else Engine.startMacro() end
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
            statusCallbacks[#statusCallbacks + 1] = cb
        end
    end

    function Engine.ensureMobileButton(show)
        Engine.ShowMobileButton = (show == true)
        if show then
            if not macroGui then
                macroGui = Instance.new("ScreenGui")
                macroGui.Name = "DarlingMacroWidget"
                macroGui.ResetOnSpawn = false
                macroGui.DisplayOrder = 99999
                macroGui.IgnoreGuiInset = true
                macroGui.Parent = parentGui

                local frame = Instance.new("Frame", macroGui)
                frame.Size = UDim2.new(0, 60, 0, 60)
                frame.Position = UDim2.new(0.85, 0, 0.45, 0)
                frame.BackgroundColor3 = Color3.fromRGB(15, 12, 22)
                frame.BackgroundTransparency = 0.3
                frame.Active = true

                Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 16)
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

                local dragStart, startPos, hasMoved = nil, nil, false
                btn.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        hasMoved = false
                        dragStart = input.Position
                        startPos = frame.Position
                        RegisterDragHandler("MacroMobileBtn", function(inp)
                            local delta = inp.Position - dragStart
                            if delta.Magnitude > 6 then hasMoved = true end
                            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
                        end, function()
                            if not hasMoved then
                                Engine.executeCombo()
                            end
                        end, true)
                    end
                end)
            end
            macroGui.Enabled = true
        elseif macroGui then
            macroGui.Enabled = false
        end
    end

    function Engine.destroyMobileButton()
        Engine.stopMacro()
        UnregisterDragHandler("MacroMobileBtn")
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
            Engine.executeCombo()
        end
    end))

    return Engine
end)()

-- ============================================================
-- FAST ATTACK ENGINE (UNIFIED SINGLE ENGINE + MODULE API)
-- ============================================================
local FastAttackEngine = {
    Enabled = false,
    Cooldown = 0.045,
    Range = 85,
    _loopThread = nil,
    _registerAttack = nil,
    _registerHit = nil,
    _shootGun = nil,
    _remotesResolved = false,
}

local function resolveNetRemotes()
    if FastAttackEngine._remotesResolved and FastAttackEngine._registerAttack and FastAttackEngine._registerHit then
        return FastAttackEngine._registerAttack, FastAttackEngine._registerHit, FastAttackEngine._shootGun
    end

    local mods = ReplicatedStorage:FindFirstChild("Modules")
    local net = mods and mods:FindFirstChild("Net")
    if net then
        FastAttackEngine._registerAttack = net:FindFirstChild("RE/RegisterAttack") or net:FindFirstChild("RegisterAttack")
        FastAttackEngine._registerHit = net:FindFirstChild("RE/RegisterHit") or net:FindFirstChild("RegisterHit")
        FastAttackEngine._shootGun = net:FindFirstChild("RE/ShootGunEvent") or net:FindFirstChild("ShootGunEvent")
    end

    FastAttackEngine._remotesResolved = true
    return FastAttackEngine._registerAttack, FastAttackEngine._registerHit, FastAttackEngine._shootGun
end

local CachedEnemiesFolder = nil
local CachedCharactersFolder = nil

local function getWorldEntityFolders()
    if not CachedEnemiesFolder or not CachedEnemiesFolder.Parent then
        CachedEnemiesFolder = Workspace:FindFirstChild("Enemies")
    end
    if not CachedCharactersFolder or not CachedCharactersFolder.Parent then
        CachedCharactersFolder = Workspace:FindFirstChild("Characters")
    end
    return CachedEnemiesFolder, CachedCharactersFolder
end

local function collectAttackTargets(originPos, maxRange, myChar)
    local targets = {}
    local enemiesFolder, charsFolder = getWorldEntityFolders()

    local function scanFolder(folder)
        if not folder then return end
        for _, mob in ipairs(folder:GetChildren()) do
            if mob ~= myChar then
                local hum = mob:FindFirstChildOfClass("Humanoid")
                local hrp = mob:FindFirstChild("HumanoidRootPart") or mob:FindFirstChild("Head")
                if hum and hum.Health > 0 and hrp then
                    local dist = (hrp.Position - originPos).Magnitude
                    if dist <= maxRange then
                        targets[#targets + 1] = { model = mob, part = hrp, dist = dist }
                    end
                end
            end
        end
    end

    scanFolder(enemiesFolder)
    scanFolder(charsFolder)

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= lp and plr.Character and plr.Character ~= myChar then
            local mob = plr.Character
            local hum = mob:FindFirstChildOfClass("Humanoid")
            local hrp = mob:FindFirstChild("HumanoidRootPart") or mob:FindFirstChild("Head")
            if hum and hum.Health > 0 and hrp then
                local dist = (hrp.Position - originPos).Magnitude
                if dist <= maxRange then
                    targets[#targets + 1] = { model = mob, part = hrp, dist = dist }
                end
            end
        end
    end

    if #targets > 1 then
        table.sort(targets, function(a, b) return a.dist < b.dist end)
    end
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

    local targets = collectAttackTargets(root.Position, FastAttackEngine.Range, char)
    if #targets == 0 then return end

    if tool:GetAttribute("Cooldown") then tool:SetAttribute("Cooldown", 0) end
    if tool:GetAttribute("AttackCooldown") then tool:SetAttribute("AttackCooldown", 0) end

    local regAttack, regHit, shootEvent = resolveNetRemotes()

    if tool.ToolTip == "Gun" then
        tool:SetAttribute("LocalOverheat", 0)
        tool:SetAttribute("LocalTotalShots", (tool:GetAttribute("LocalTotalShots") or 0) + 1)
        if shootEvent then
            shootEvent:FireServer(targets[1].part.Position, { targets[1].part })
        else
            tool:Activate()
        end
        return
    end

    local primaryPart = targets[1].part
    if regAttack then regAttack:FireServer(0) end
    if regHit then
        local hitList = {}
        for i = 1, math.min(#targets, 5) do
            hitList[i] = { targets[i].model, targets[i].part }
        end
        regHit:FireServer(primaryPart, hitList)
    end
    tool:Activate()
end

function FastAttackEngine.enable()
    FastAttackEngine.Enabled = true
    _G.MMHub_FastAttack = true
    if FastAttackEngine._loopThread then return end

    FastAttackEngine._loopThread = task.spawn(function()
        while IsScriptRunning and FastAttackEngine.Enabled do
            pcall(fireFastAttackBurst)
            task.wait(math.max(tonumber(FastAttackEngine.Cooldown) or 0.045, 0.025))
        end
        FastAttackEngine._loopThread = nil
    end)
end

function FastAttackEngine.disable()
    FastAttackEngine.Enabled = false
    _G.MMHub_FastAttack = false
    if FastAttackEngine._loopThread then
        pcall(task.cancel, FastAttackEngine._loopThread)
        FastAttackEngine._loopThread = nil
    end
end

local FastAttackModule = {
    Distance = 85,
    enable = function() FastAttackEngine.enable() end,
    disable = function() FastAttackEngine.disable() end,
    toggle = function(state)
        if state == nil then state = not FastAttackEngine.Enabled end
        if state then FastAttackEngine.enable() else FastAttackEngine.disable() end
    end,
}

-- ============================================================
-- FLOATING WIDGET FRAMEWORK & EXTRA FLOATING WIDGETS
-- ============================================================
local FloatingWidgetModule = (function()
    local FloatingWidget = {
        Locked = false,
        AllWidgets = {},
    }
    FloatingWidget.__index = FloatingWidget

    local SharedScreenGui = nil

    local function getSharedScreenGui()
        if SharedScreenGui and SharedScreenGui.Parent then return SharedScreenGui end
        local gui = Instance.new("ScreenGui")
        gui.Name = "DarlingFloatingWidgets"
        gui.ResetOnSpawn = false
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.DisplayOrder = 2147482000
        gui.Parent = parentGui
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

        local screenGui = getSharedScreenGui()
        local oldPill = screenGui and screenGui:FindFirstChild(id)
        if oldPill then oldPill:Destroy() end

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
        pill.Parent = screenGui

        local sizeConstraint = Instance.new("UISizeConstraint", pill)
        sizeConstraint.MinSize = Vector2.new(66, 36)
        sizeConstraint.MaxSize = Vector2.new(200, 36)

        local padding = Instance.new("UIPadding", pill)
        padding.PaddingLeft = UDim.new(0, 10)
        padding.PaddingRight = UDim.new(0, (widgetType == "Toggle" and 18 or 10))

        Instance.new("UICorner", pill).CornerRadius = UDim.new(0, 10)

        local stroke = Instance.new("UIStroke", pill)
        stroke.Color = enabled and accentColor or Color3.fromRGB(50, 42, 68)
        stroke.Thickness = 1.2
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

        local textLabel = Instance.new("TextLabel", pill)
        textLabel.BackgroundTransparency = 1
        textLabel.Size = UDim2.fromScale(1, 1)
        textLabel.Font = Enum.Font.GothamBold
        textLabel.TextSize = 10
        textLabel.TextColor3 = enabled and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(180, 175, 200)
        textLabel.Text = label

        local dot = nil
        if widgetType == "Toggle" then
            dot = Instance.new("Frame", pill)
            dot.Size = UDim2.fromOffset(6, 6)
            dot.Position = UDim2.new(1, -6, 0.5, -3)
            dot.BackgroundColor3 = enabled and accentColor or Color3.fromRGB(80, 75, 95)
            dot.BorderSizePixel = 0
            Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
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
        }, FloatingWidget)

        FloatingWidget.AllWidgets[id] = self

        local function updateVisuals()
            local isAct = self.Enabled
            self.Stroke.Color = isAct and self.AccentColor or Color3.fromRGB(50, 42, 68)
            if self.Dot then
                self.Dot.BackgroundColor3 = isAct and self.AccentColor or Color3.fromRGB(80, 75, 95)
            end
            self.TextLabel.TextColor3 = isAct and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(180, 175, 200)
        end
        self.UpdateVisuals = updateVisuals

        pill.InputBegan:Connect(function(input)
            if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and not FloatingWidget.Locked then
                local dragStart = input.Position
                local startPos = pill.Position
                local startTime = os.clock()
                RegisterDragHandler("FW_" .. id, function(inp)
                    local delta = inp.Position - dragStart
                    pill.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
                end, function(inp)
                    local movedDist = (inp.Position - dragStart).Magnitude
                    if movedDist < 12 and (os.clock() - startTime) < 0.4 then
                        if self.Type == "Action" then self:TriggerAction() else self:Toggle() end
                    end
                end, true)
            end
        end)

        return self
    end

    function FloatingWidget:TriggerAction()
        self.Pill.BackgroundTransparency = 0
        task.delay(0.12, function()
            if self.Pill and self.Pill.Parent then self.Pill.BackgroundTransparency = 0.25 end
        end)
        if self.Callback then pcall(self.Callback) end
    end

    function FloatingWidget:Set(state, suppressCallback)
        self.Enabled = (state == true)
        self.UpdateVisuals()
        if not suppressCallback and self.Callback then pcall(self.Callback, self.Enabled) end
    end

    function FloatingWidget:Toggle()
        self:Set(not self.Enabled)
    end

    function FloatingWidget:SetVisible(visible)
        if self.Pill and self.Pill.Parent then self.Pill.Visible = (visible == true) end
    end

    function FloatingWidget:Destroy()
        UnregisterDragHandler("FW_" .. self.Id)
        if self.Pill and self.Pill.Parent then self.Pill:Destroy() end
    end

    function FloatingWidget.DestroyAll()
        for id, w in pairs(FloatingWidget.AllWidgets) do
            w:Destroy()
            FloatingWidget.AllWidgets[id] = nil
        end
        if SharedScreenGui then
            SharedScreenGui:Destroy()
            SharedScreenGui = nil
        end
    end

    return FloatingWidget
end)()

local ExtraWidgetsModule = (function()
    local LocalPlayer = Players.LocalPlayer

    local function makeDraggable(dragId, targetFrame, dragHandle, onClick)
        dragHandle = dragHandle or targetFrame
        local lastClickTick = 0

        local function fireClick()
            local now = os.clock()
            if now - lastClickTick < 0.22 then return end
            lastClickTick = now
            if onClick then pcall(onClick) end
        end

        dragHandle.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                local dragStart = input.Position
                local startPos = targetFrame.Position
                local startTime = os.clock()
                local isDrag = false

                RegisterDragHandler(dragId, function(inp)
                    local delta = inp.Position - dragStart
                    if delta.Magnitude > 14 then
                        isDrag = true
                        targetFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
                    end
                end, function(inp)
                    local totalDist = (inp.Position - dragStart).Magnitude
                    if not isDrag or totalDist < 14 or (os.clock() - startTime) < 0.28 then
                        fireClick()
                    end
                end, true)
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
        gui.Parent = parentGui

        local container = Instance.new("Frame", gui)
        container.Size = size
        container.Position = pos
        container.BackgroundColor3 = Color3.fromRGB(18, 14, 28)
        container.BackgroundTransparency = 0.45
        container.Active = true

        Instance.new("UICorner", container).CornerRadius = UDim.new(0, 10)
        local stroke = Instance.new("UIStroke", container)
        stroke.Color = Color3.fromRGB(255, 255, 255)
        stroke.Thickness = 1.0
        stroke.Transparency = 0.6

        local btn = Instance.new("TextButton", container)
        btn.Size = UDim2.new(1, -6, 1, -6)
        btn.Position = UDim2.new(0, 3, 0, 3)
        btn.BackgroundColor3 = Color3.fromRGB(48, 38, 72)
        btn.BackgroundTransparency = 0.5
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.AutoButtonColor = false
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

        return gui, container, btn
    end

    local SuperJumpUI, jumpBtnRef = createGlassWidget("SuperJumpWidget", UDim2.new(0, 92, 0, 38), UDim2.new(0.85, 0, 0.58, 0))
    jumpBtnRef.Text = "JUMP"
    jumpBtnRef.TextSize = 12
    makeDraggable("EW_SJ", SuperJumpUI:FindFirstChildOfClass("Frame"), jumpBtnRef, function()
        if IsScriptRunning and _G.DarlingX_SuperJump then
            MovementEngine.DoSuperJump()
        end
    end)

    local CamlockUI, lockContainer, lockBtnRef = createGlassWidget("CamlockWidget", UDim2.new(0, 96, 0, 38), UDim2.new(0.85, 0, 0.50, 0))
    local function updateLockVisual(state)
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
    updateLockVisual(false)
    makeDraggable("EW_CL", lockContainer, lockBtnRef, function()
        if not IsScriptRunning then return end
        _G.DarlingX_Camlock = not (_G.DarlingX_Camlock == true)
        updateLockVisual(_G.DarlingX_Camlock)
    end)

    local DragonM1UI, m1Container, m1BtnRef = createGlassWidget("DragonM1Widget", UDim2.new(0, 96, 0, 38), UDim2.new(0.85, 0, 0.42, 0))
    local function updateDragonM1Visual(state)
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
    updateDragonM1Visual(false)
    makeDraggable("EW_DM1", m1Container, m1BtnRef, function()
        if not IsScriptRunning or not _G.DarlingX_DragonM1Enabled then return end
        _G.G_DragonGunM1 = not _G.G_DragonGunM1
        updateDragonM1Visual(_G.G_DragonGunM1)
    end)

    local SanguineUI, sangContainer, sanguineBtnRef = createGlassWidget("SanguineWidget", UDim2.new(0, 92, 0, 38), UDim2.new(0.85, 0, 0.34, 0))
    local sanguinePulseActive = false
    local function updateSanguineVisual(isBoosting)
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
    updateSanguineVisual(false)
    local function triggerSanguineAction()
        if not IsScriptRunning or not _G.DarlingX_SanguineBoost or sanguinePulseActive then return end
        sanguinePulseActive = true
        local char = LocalPlayer and LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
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
        end
        updateSanguineVisual(true)
        task.delay(0.35, function()
            updateSanguineVisual(false)
            sanguinePulseActive = false
        end)
    end
    makeDraggable("EW_SANG", sangContainer, sanguineBtnRef, triggerSanguineAction)

    local Widgets = {
        SetSuperJumpWidgetVisible = function(state) if SuperJumpUI then SuperJumpUI.Enabled = (state == true) end end,
        SetCamlockWidgetVisible = function(state) if CamlockUI then CamlockUI.Enabled = (state == true); updateLockVisual(false) end end,
        UpdateCamlockVisual = updateLockVisual,
        SetDragonM1WidgetVisible = function(state) if DragonM1UI then DragonM1UI.Enabled = (state == true); updateDragonM1Visual() end end,
        UpdateDragonM1Visual = updateDragonM1Visual,
        SetSanguineWidgetVisible = function(state) if SanguineUI then SanguineUI.Enabled = (state == true); updateSanguineVisual(false) end end,
        UpdateSanguineVisual = updateSanguineVisual,
        DoSanguineBoost = triggerSanguineAction,
        DestroyAll = function()
            UnregisterDragHandler("EW_SJ")
            UnregisterDragHandler("EW_CL")
            UnregisterDragHandler("EW_DM1")
            UnregisterDragHandler("EW_SANG")
            for _, g in ipairs({ SuperJumpUI, CamlockUI, DragonM1UI, SanguineUI }) do
                if g then pcall(function() g:Destroy() end) end
            end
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

    local ShootGunEvent = nil
    local Validator2 = nil

    local getupval = (debug and debug.getupvalue) or getupvalue
    local setupval = (debug and debug.setupvalue) or setupvalue
    local getupvals = (debug and debug.getupvalues) or getupvalues

    local ShootFunction
    local V_Idx = { v26 = 12, v22 = 13, v25 = 14, v21 = 15, v23 = 16, v24 = 17, v27 = 18 }

    local function resolveRemotesLazy()
        if not ShootGunEvent or not ShootGunEvent.Parent then
            local mods = ReplicatedStorage:FindFirstChild("Modules")
            local net = mods and mods:FindFirstChild("Net")
            if net then ShootGunEvent = net:FindFirstChild("RE/ShootGunEvent") end
        end
        if not Validator2 or not Validator2.Parent then
            local rem = ReplicatedStorage:FindFirstChild("Remotes")
            if rem then Validator2 = rem:FindFirstChild("Validator2") end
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
            if okUp then ShootFunction = fn end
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

    local cachedSeaModels = {}
    local lastSeaScanTick = 0
    local SEA_KEYWORDS = { "ship", "boat", "beast", "terror", "piranha", "leviathan" }

    local function getSeaTargets(char)
        local now = os.clock()
        if (now - lastSeaScanTick) >= 0.4 then
            lastSeaScanTick = now
            table.clear(cachedSeaModels)

            local seaFolders = { Workspace:FindFirstChild("SeaBeasts"), Workspace:FindFirstChild("SeaEvents") }
            for i = 1, 2 do
                local folder = seaFolders[i]
                if folder then
                    for _, seaMob in ipairs(folder:GetChildren()) do
                        cachedSeaModels[#cachedSeaModels + 1] = seaMob
                    end
                end
            end

            for _, obj in ipairs(Workspace:GetChildren()) do
                if obj:IsA("Model") and obj ~= char then
                    local lower = string.lower(obj.Name)
                    for k = 1, #SEA_KEYWORDS do
                        if string.find(lower, SEA_KEYWORDS[k], 1, true) then
                            cachedSeaModels[#cachedSeaModels + 1] = obj
                            break
                        end
                    end
                end
            end
        end
        return cachedSeaModels
    end

    local function GetClosestTarget()
        local char = LocalPlayer and LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then return nil end

        local closest, dist = nil, tonumber(_G.G_MaxDistance) or 400
        local myPos = root.Position

        if _G.G_AttackMobs then
            local enemies = getWorldEntityFolders()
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
            local seaList = getSeaTargets(char)
            for i = 1, #seaList do
                local seaMob = seaList[i]
                if seaMob and seaMob.Parent then
                    local hum = seaMob:FindFirstChildOfClass("Humanoid")
                    local r = GetEntityPart(seaMob)
                    if r and (not hum or hum.Health > 0) then
                        local d = (r.Position - myPos).Magnitude
                        if d < dist then dist = d; closest = r end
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
                    local code, count = GetNextValidator()
                    if code ~= 0 and Validator2 then
                        Validator2:FireServer(code, count)
                    end

                    tool:SetAttribute("LocalOverheat", 0)
                    tool:SetAttribute("LocalTotalShots", (tool:GetAttribute("LocalTotalShots") or 0) + 1)

                    if ShootGunEvent then
                        ShootGunEvent:FireServer(target.Position, { target })
                    end
                end
            end
        end
    end))

    trackConn(UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed or not IsScriptRunning then return end
        if input.KeyCode == Enum.KeyCode.G and _G.DarlingX_DragonM1Enabled then
            _G.G_DragonGunM1 = not _G.G_DragonGunM1
            ExtraWidgetsModule.UpdateDragonM1Visual(_G.G_DragonGunM1)
        end
    end))

    return {
        SetEnabled = function(state)
            _G.G_DragonGunM1 = (state == true)
            ExtraWidgetsModule.UpdateDragonM1Visual(_G.G_DragonGunM1)
        end,
        SetKeybindEnabled = function(state)
            _G.DarlingX_DragonM1Enabled = (state == true)
        end,
        SetWidgetVisible = function(state)
            ExtraWidgetsModule.SetDragonM1WidgetVisible(state == true)
        end,
        UpdateVisual = function(state)
            ExtraWidgetsModule.UpdateDragonM1Visual(state)
        end,
        DisableAll = function()
            _G.G_DragonGunM1 = false
            _G.DarlingX_DragonM1Enabled = false
            ExtraWidgetsModule.UpdateDragonM1Visual(false)
        end,
    }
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

    local SKILL_KEYS = { Z = true, X = true, C = true, V = true, F = true, TAP = true }
    local NON_COMBAT_NPC = { "quest", "dealer", "shop", "spawn", "trainer", "boat", "blacksmith", "recruiter", "hunter", "luxury", "garrick" }

    function Core.getToolCategory(tool)
        if not tool or not tool:IsA("Tool") then return "Melee" end
        local tip = string.lower(tool.ToolTip or "")
        if string.find(tip, "melee", 1, true) then return "Melee" end
        if string.find(tip, "sword", 1, true) then return "Sword" end
        if string.find(tip, "fruit", 1, true) then return "Fruit" end
        if string.find(tip, "gun", 1, true) then return "Gun" end

        local name = string.lower(tool.Name)
        if name:find("guitar", 1, true) or name:find("rifle", 1, true) or name:find("cannon", 1, true) or name:find("gun", 1, true) or name:find("bow", 1, true) then
            return "Gun"
        end
        if name:find("claw", 1, true) or name:find("godhuman", 1, true) or name:find("superhuman", 1, true) or name:find("talon", 1, true) or name:find("step", 1, true) or name:find("karate", 1, true) or name:find("sanguine", 1, true) then
            return "Melee"
        end
        if tool.ToolTip == "Blox Fruit" or name:find("fruit", 1, true) or name:find("-", 1, true) then
            return "Fruit"
        end
        return "Sword"
    end

    function Core.isKeyBlacklisted(category, key)
        if not key then return false end
        category = category or Core.CurrentToolCategory or "Melee"
        if Core.BlacklistedKeys[category] and Core.BlacklistedKeys[category][key] == true then return true end
        if (key == "V" or key == "F" or key == "TAP") and Core.BlacklistedKeys.Fruit and Core.BlacklistedKeys.Fruit[key] == true then return true end
        return false
    end

    function Core.isPlayerBlacklisted(player)
        if not player then return false end
        local bl = _G.DarlingBlacklistedPlayers
        return bl ~= nil and (bl[player.UserId] == true or bl[player.Name] == true)
    end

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
            or char:FindFirstChild("Torso")
            or char:FindFirstChild("Head")
    end

    local function getHRP(char)
        if not char then return nil end
        return char:FindFirstChild("HumanoidRootPart")
            or char:FindFirstChild("UpperTorso")
            or char:FindFirstChild("Torso")
            or char:FindFirstChild("Head")
    end

    local function isEnemy(targetPlayer)
        if not targetPlayer or targetPlayer == LocalPlayer then return false end
        if Core.isPlayerBlacklisted(targetPlayer) then return false end
        local myTeam = LocalPlayer and LocalPlayer.Team
        local targetTeam = targetPlayer.Team
        if Core.TeamCheck and myTeam and targetTeam and myTeam == targetTeam then return false end
        if myTeam and targetTeam and myTeam.Name == "Marines" and targetTeam.Name == "Marines" then return false end
        return true
    end

    function Core.getFOVCenter()
        Camera = Workspace.CurrentCamera or Camera
        if Core.FOV.Mode == "Mouse" and not UserInputService.TouchEnabled then
            local p = UserInputService:GetMouseLocation()
            if p.X > 0 and p.Y > 0 then return p end
        end
        local vp = (Camera and Camera.ViewportSize) or Vector2.new(1280, 720)
        return Vector2.new(vp.X * 0.5, vp.Y * 0.5)
    end

    function Core.getFOVRadius()
        return Core.FOV.Radius or 100
    end

    function Core.setFOVRadius(radius)
        Core.FOV.Radius = math.clamp(tonumber(radius) or 100, 10, 1200)
    end

    local cachedPing = 0
    local lastPingTick = 0

    function Core.predictPosition(targetPart)
        if not targetPart then return nil end
        local char = targetPart.Parent
        if not isAlive(char) or not Core.PredictionEnabled then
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

        local now = os.clock()
        if (now - lastPingTick) > 1.0 then
            lastPingTick = now
            pcall(function()
                local serverStats = Stats.Network:FindFirstChild("ServerStatsItem")
                if serverStats and serverStats:FindFirstChild("Data Ping") then
                    cachedPing = math.clamp(serverStats["Data Ping"]:GetValue() / 1000, 0, 0.25)
                end
            end)
        end

        local isBuddyX = (Core.CurrentToolCategory == "Sword" and Core.CurrentSkillKey == "X")
        local baseFactor = Core.PredictionAmount or 0.12
        local factor = isBuddyX and (baseFactor * 0.65 + cachedPing) or (baseFactor + cachedPing)
        if speed > 100 then factor = math.min(factor, 0.14) end

        return targetPart.Position + (vel * factor)
    end

    local function resolvePlayerTarget(lpHRP)
        if not lpHRP then return nil, nil, nil end
        Camera = Workspace.CurrentCamera or Camera

        local maxRange = Core.MaxRange or 1000
        local aimMode = Core.AimMode or "360"
        local fovCenter = Core.getFOVCenter()
        local fovRadius = Core.getFOVRadius()
        local priority = Core.TargetPriority or "Nearest"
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

        local bestPart, bestScore, bestChar, bestPlayer = nil, math.huge, nil, nil

        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= LocalPlayer and isEnemy(pl) and pl.Character and isAlive(pl.Character) then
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

        local maxRange = Core.MaxRange or 1000
        local aimMode = Core.AimMode or "360"
        local fovCenter = Core.getFOVCenter()
        local fovRadius = Core.getFOVRadius()

        local closestPart, shortestDist, targetChar = nil, math.huge, nil
        local myPos = lpHRP.Position

        local function isAttackableEnemy(entity)
            if not entity or not entity:IsA("Model") or Players:GetPlayerFromCharacter(entity) or not isAlive(entity) then
                return false
            end
            if entity:FindFirstChildWhichIsA("Dialog") or entity:FindFirstChildWhichIsA("ClickDetector")
                or entity:FindFirstChild("Quest") or entity:FindFirstChild("QuestGiver") then
                return false
            end
            local name = string.lower(entity.Name)
            for i = 1, #NON_COMBAT_NPC do
                if string.find(name, NON_COMBAT_NPC[i], 1, true) then return false end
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
                                    shortestDist = screenDist; closestPart = part; targetChar = entity
                                end
                            end
                        elseif aimMode == "180" then
                            if lpHRP.CFrame.LookVector:Dot((part.Position - myPos).Unit) >= 0 and worldDist < shortestDist then
                                shortestDist = worldDist; closestPart = part; targetChar = entity
                            end
                        elseif worldDist < shortestDist then
                            shortestDist = worldDist; closestPart = part; targetChar = entity
                        end
                    end
                end
            end
        end

        local enemiesF, charsF = getWorldEntityFolders()
        if enemiesF then
            for _, child in ipairs(enemiesF:GetChildren()) do checkEntity(child) end
        end
        if charsF then
            for _, child in ipairs(charsF:GetChildren()) do checkEntity(child) end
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
    end

    function Core.setCurrentSkillKey(key)
        Core.CurrentSkillKey = key
        Core.LastSkillTime = os.clock()

        if (Core.PlayerAimEnabled or Core.NPCAimEnabled) and Core.CurrentTargetPart then
            if not Core.isKeyBlacklisted(Core.CurrentToolCategory, key) then
                Core.faceTarget(Core.CurrentTargetPart.Position)
            end
        end

        local capturedTime = Core.LastSkillTime
        task.delay(1.5, function()
            if Core.LastSkillTime == capturedTime and Core.CurrentSkillKey == key then
                Core.CurrentSkillKey = nil
            end
        end)
    end

    local function getSkillKeyFromArgs(args, n)
        for i = 1, n do
            local arg = args[i]
            if type(arg) == "string" and SKILL_KEYS[arg] then
                return arg
            end
        end
        return nil
    end

    local function getAimPoint(target)
        local tp = Core.CurrentTargetPosition or Core.CurrentTargetRawPosition or (target and target.Position)
        return (tp and tp.X == tp.X) and tp or nil
    end

    local function applyNamecallTarget(method, self, args, n)
        if method ~= "FireServer" and method ~= "InvokeServer" then return false end
        local sName = self.Name
        if sName ~= "RemoteEvent" and sName ~= "CommE" and sName ~= "RemoteFunction" and sName ~= "CommF_" then
            return false
        end
        local targetPos = getAimPoint(Core.CurrentTargetPart)
        if not targetPos then return false end
        if method == "InvokeServer" and type(args[1]) == "string" and SKILL_KEYS[args[1]] then
            args[2] = targetPos
            if n < 2 then args.n = 2 end
            return true
        end
        for i = n, 1, -1 do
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
        if mouse and hookmetamethod and newcclosure then
            pcall(function()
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
                            if key == "Hit" then return CFrame.new(tp)
                            elseif key == "Target" then return target
                            elseif key == "UnitRay" then
                                local diff = tp - cp
                                if diff.Magnitude > 0.01 then return Ray.new(cp, diff.Unit) end
                            elseif key == "Origin" then return CFrame.new(cp, tp)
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

        if hookmetamethod and newcclosure and getnamecallmethod then
            pcall(function()
                local oldNamecall
                oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
                    if not IsScriptRunning then return oldNamecall(self, ...) end
                    local method = getnamecallmethod()
                    if method ~= "FireServer" and method ~= "InvokeServer" then
                        return oldNamecall(self, ...)
                    end

                    local args = table.pack(...)
                    if args[1] == "TAP" then
                        return oldNamecall(self, table.unpack(args, 1, args.n))
                    end

                    local skillKey = getSkillKeyFromArgs(args, args.n)
                    if skillKey then
                        Core.setCurrentSkillKey(skillKey)
                    end

                    local activeKey = skillKey or Core.CurrentSkillKey
                    local isBlacklisted = activeKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey) or false

                    if not isBlacklisted and (Core.LockPlayer or Core.PlayerAimEnabled or Core.NPCAimEnabled) and Core.CurrentTargetPart then
                        applyNamecallTarget(method, self, args, args.n)
                    end

                    return oldNamecall(self, table.unpack(args, 1, args.n))
                end))
            end)
        end
    end

    local lastTargetScanTick = 0
    local TARGET_SCAN_INTERVAL = 0.08

    local function isCurrentTargetValid(targetPart, targetChar, lpHRP, maxRange)
        if not targetPart or not targetPart.Parent or not targetChar or not targetChar.Parent then return false end
        local hum = targetChar:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return false end
        return (targetPart.Position - lpHRP.Position).Magnitude <= (maxRange + 50)
    end

    local function updateTargetCycle()
        if not IsScriptRunning then return end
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

        local maxRange = Core.MaxRange or 1000
        local now = os.clock()

        if Core.CurrentTargetPart and isCurrentTargetValid(Core.CurrentTargetPart, Core.CurrentTargetCharacter, lpHRP, maxRange) then
            if not (Core.PlayerAimEnabled and not Core.CurrentTargetIsPlayer) and (now - lastTargetScanTick) < TARGET_SCAN_INTERVAL then
                Core.CurrentTargetRawPosition = Core.CurrentTargetPart.Position
                Core.CurrentTargetPosition = Core.predictPosition(Core.CurrentTargetPart)
                return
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
        table.clear(Core.CharConnections)

        local function checkTool(child)
            if child:IsA("Tool") then
                Core.CurrentTool = child
                Core.CurrentToolCategory = Core.getToolCategory(child)
                Core.CurrentSkillKey = nil
            end
        end

        for _, child in ipairs(char:GetChildren()) do checkTool(child) end
        Core.CharConnections[#Core.CharConnections + 1] = char.ChildAdded:Connect(checkTool)
        Core.CharConnections[#Core.CharConnections + 1] = char.ChildRemoved:Connect(function(child)
            if child == Core.CurrentTool then Core.CurrentTool = nil end
        end)
    end

    if LocalPlayer then
        trackConn(LocalPlayer.CharacterAdded:Connect(setupCharacter))
        if LocalPlayer.Character then setupCharacter(LocalPlayer.Character) end
    end

    local KEY_MAP = {
        [Enum.KeyCode.Z] = "Z",
        [Enum.KeyCode.X] = "X",
        [Enum.KeyCode.C] = "C",
        [Enum.KeyCode.V] = "V",
        [Enum.KeyCode.F] = "F",
    }

    trackConn(UserInputService.InputBegan:Connect(function(input, processed)
        if processed or not IsScriptRunning then return end
        local mapped = KEY_MAP[input.KeyCode]
        if mapped then Core.setCurrentSkillKey(mapped) end
    end))

    pcall(function() Core.installHooks() end)
    return Core
end)()

local BlacklistModule = {
    set = function(category, key, state)
        if AimbotCore.BlacklistedKeys[category] then
            AimbotCore.BlacklistedKeys[category][key] = (state == true)
        end
    end,
    get = function(category, key)
        return (AimbotCore.BlacklistedKeys[category] and AimbotCore.BlacklistedKeys[category][key]) == true
    end,
    reset = function()
        for _, keys in pairs(AimbotCore.BlacklistedKeys) do
            for k in pairs(keys) do keys[k] = false end
        end
    end,
}

local PlayerAimbotModule = {
    enable = function() AimbotCore.PlayerAimEnabled = true; AimbotCore.startLoop(); return true end,
    disable = function()
        AimbotCore.PlayerAimEnabled = false
        if not AimbotCore.NPCAimEnabled and not AimbotCore.LockPlayer then
            _G.currentSilentAimTarget = nil
            _G.DarlingSilentAimTarget = nil
        end
        AimbotCore.stopLoop()
    end,
    setHitbox = function(part)
        if type(part) == "string" then
            AimbotCore.TargetHitbox = part
            AimbotCore.TargetPart = part
        end
    end,
    setTeamCheck = function(state) AimbotCore.TeamCheck = (state == true) end,
    setPriority = function(prio) if type(prio) == "string" then AimbotCore.TargetPriority = prio end end,
    setAimMode = function(mode) if type(mode) == "string" then AimbotCore.AimMode = mode end end,
    setMaxRange = function(range) if type(range) == "number" then AimbotCore.MaxRange = range end end,
    setPrediction = function(enabled, amount)
        if enabled ~= nil then AimbotCore.PredictionEnabled = enabled end
        if type(amount) == "number" then AimbotCore.PredictionAmount = amount end
    end,
}

local NPCAimbotModule = {
    enable = function() AimbotCore.NPCAimEnabled = true; AimbotCore.startLoop(); return true end,
    disable = function()
        AimbotCore.NPCAimEnabled = false
        if not AimbotCore.PlayerAimEnabled and not AimbotCore.LockPlayer then
            _G.currentSilentAimTarget = nil
            _G.DarlingSilentAimTarget = nil
        end
        AimbotCore.stopLoop()
    end,
    setMaxRange = function(range) if type(range) == "number" then AimbotCore.MaxRange = range end end,
}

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
            kps[i + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 0.85, 1))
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

    local function buildFovGui()
        if overlayGui and overlayGui.Parent and ringFrame and ringFrame.Parent then return true end
        cleanupGui()
        if not parentGui then return false end

        local gui = Instance.new("ScreenGui")
        gui.Name = "MMHub_FOV"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 1000000
        gui.Parent = parentGui

        local frame = Instance.new("Frame", gui)
        frame.Name = "Ring"
        frame.AnchorPoint = Vector2.new(0.5, 0.5)
        frame.BackgroundTransparency = 1
        frame.Size = UDim2.fromOffset(currentRadius * 2, currentRadius * 2)
        frame.Position = UDim2.fromOffset(640, 360)

        Instance.new("UICorner", frame).CornerRadius = UDim.new(1, 0)

        local stroke = Instance.new("UIStroke", frame)
        stroke.Thickness = currentThickness
        stroke.Color = currentColor
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

        local gradient = Instance.new("UIGradient", stroke)
        gradient.Color = rainbowEnabled and makeRainbowSequence() or ColorSequence.new(currentColor)

        overlayGui, ringFrame, ringStroke, ringGradient = gui, frame, stroke, gradient
        return true
    end

    local function onRender()
        if not isEnabled or not IsScriptRunning then return end
        if not ringFrame or not ringFrame.Parent then buildFovGui() end
        if not ringFrame then return end

        local now = os.clock()
        if rainbowEnabled then
            if ringGradient then ringGradient.Rotation = (now * 90) % 360 end
            if ringStroke then ringStroke.Color = Color3.fromHSV((now * 0.25) % 1, 0.85, 1) end
        end

        local cam = Workspace.CurrentCamera or camera
        local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
        local pos = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
        if not UserInputService.TouchEnabled and currentMode == "Mouse" then
            local m = UserInputService:GetMouseLocation()
            if m.X > 0 and m.Y > 0 then pos = m end
        end

        ringFrame.Position = UDim2.fromOffset(pos.X, pos.Y)
    end

    function FOV.enable()
        isEnabled = true
        AimbotCore.FOV.Visible = true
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
        AimbotCore.FOV.Mode = currentMode
    end

    return FOV
end)()

local TracersModule = (function()
    local Tracers = {}
    local isEnabled = false
    local renderConnection = nil
    local currentThickness = 2
    local currentColor = Color3.fromRGB(255, 255, 255)
    local rainbowEnabled = true

    local tracerModel, tracerAttachment0, tracerAttachment1, tracerBeam = nil, nil, nil, nil
    local drawingLine = nil
    local hasDrawing = (typeof(Drawing) == "table" or typeof(Drawing) == "userdata") and (typeof(Drawing.new) == "function")
    local overlayGui, guiLine = nil, nil

    local function ensureGuiLine()
        if guiLine and guiLine.Parent then return guiLine end
        if not overlayGui or not overlayGui.Parent then
            local gui = Instance.new("ScreenGui")
            gui.Name = "MMHub_Tracers_Overlay"
            gui.ResetOnSpawn = false
            gui.IgnoreGuiInset = true
            gui.DisplayOrder = 2147483647
            gui.Parent = parentGui
            overlayGui = gui
        end
        local line = Instance.new("Frame", overlayGui)
        line.AnchorPoint = Vector2.new(0.5, 0.5)
        line.BorderSizePixel = 0
        line.BackgroundColor3 = currentColor
        line.Visible = false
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
        if ok and l then drawingLine = l end
        return drawingLine
    end

    local function createBeamTracer()
        if tracerBeam and tracerBeam.Parent then return end
        local holderPart = Instance.new("Part")
        holderPart.Name = "MMHubTracerHolder"
        holderPart.Transparency = 1
        holderPart.Anchored = true
        holderPart.CanCollide = false
        holderPart.CanTouch = false
        holderPart.CanQuery = false
        holderPart.Size = Vector3.new(1, 1, 1)
        holderPart.Parent = Workspace

        local att0 = Instance.new("Attachment", holderPart)
        local att1 = Instance.new("Attachment", holderPart)

        local beam = Instance.new("Beam", holderPart)
        beam.Attachment0 = att0
        beam.Attachment1 = att1
        beam.Width0 = 0.16
        beam.Width1 = 0.16
        beam.FaceCamera = true
        beam.LightEmission = 1
        beam.Enabled = false

        tracerModel, tracerAttachment0, tracerAttachment1, tracerBeam = holderPart, att0, att1, beam
    end

    local function onRender()
        if not isEnabled or not IsScriptRunning then return end

        local lpChar = lp and lp.Character
        local lpHRP = lpChar and lpChar:FindFirstChild("HumanoidRootPart")
        local targetPart = AimbotCore.CurrentTargetPart

        if not targetPart or not targetPart.Parent or not lpHRP then
            if tracerBeam then tracerBeam.Enabled = false end
            if drawingLine then drawingLine.Visible = false end
            if guiLine then guiLine.Visible = false end
            return
        end

        local dynColor = rainbowEnabled and Color3.fromHSV((os.clock() * 0.5) % 1, 0.85, 1) or currentColor

        if not tracerBeam or not tracerBeam.Parent then createBeamTracer() end
        if tracerBeam and tracerAttachment0 and tracerAttachment1 then
            tracerAttachment0.WorldPosition = lpHRP.Position
            tracerAttachment1.WorldPosition = targetPart.Position
            tracerBeam.Color = ColorSequence.new(dynColor)
            tracerBeam.Enabled = true
        end

        local cam = Workspace.CurrentCamera
        if not cam then return end
        local sPos, onScreen = cam:WorldToViewportPoint(targetPart.Position)
        if not onScreen or sPos.Z <= 0 then
            if drawingLine then drawingLine.Visible = false end
            if guiLine then guiLine.Visible = false end
            return
        end

        local pPos, pOnScreen = cam:WorldToViewportPoint(lpHRP.Position)
        local fromPos = pOnScreen and Vector2.new(pPos.X, pPos.Y) or Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
        local toPos = Vector2.new(sPos.X, sPos.Y)

        local dLine = ensureDrawingLine()
        if dLine then
            dLine.From = fromPos
            dLine.To = toPos
            dLine.Color = dynColor
            dLine.Visible = true
            return
        end

        local frame = ensureGuiLine()
        if frame then
            local delta = toPos - fromPos
            frame.Size = UDim2.fromOffset(delta.Magnitude, currentThickness)
            frame.Position = UDim2.fromOffset((fromPos.X + toPos.X) * 0.5, (fromPos.Y + toPos.Y) * 0.5)
            frame.Rotation = math.deg(math.atan2(delta.Y, delta.X))
            frame.BackgroundColor3 = dynColor
            frame.Visible = true
        end
    end

    function Tracers.enable()
        isEnabled = true
        createBeamTracer()
        ensureDrawingLine()
        if not renderConnection then
            renderConnection = RunService.RenderStepped:Connect(onRender)
        end
        return true
    end

    function Tracers.disable()
        isEnabled = false
        if renderConnection then renderConnection:Disconnect(); renderConnection = nil end
        if drawingLine then pcall(function() drawingLine:Remove() end); drawingLine = nil end
        if overlayGui then pcall(function() overlayGui:Destroy() end); overlayGui = nil; guiLine = nil end
        if tracerModel then pcall(function() tracerModel:Destroy() end); tracerModel, tracerAttachment0, tracerAttachment1, tracerBeam = nil, nil, nil, nil end
    end

    return Tracers
end)()

-- ============================================================
-- PVP ESP MODULE (CACHED METADATA + REUSED INSTANCES)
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
        local gui = Instance.new("ScreenGui")
        gui.Name = "MMHub_PvPESPOverlay"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 2147480000
        gui.Parent = parentGui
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
        local level, fruit, bounty = "--", "None", 0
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
        local bountyStr = (bounty >= 1000000) and string.format("%.1fM", bounty / 1000000) or (math.floor(bounty / 1000) .. "K")
        return level, fruit, bounty, bountyStr
    end

    local function cleanupEntry(entry)
        if not entry then return end
        if entry.Highlight then pcall(function() entry.Highlight:Destroy() end) end
        if entry.Container then pcall(function() entry.Container:Destroy() end) end
        if entry.Billboard then pcall(function() entry.Billboard:Destroy() end) end
        if entry.TracerLine then pcall(function() entry.TracerLine:Destroy() end) end
    end

    local function createPlayerEntry(player)
        local overlay = getOverlayGui()
        if not overlay then return nil end

        local entry = { Player = player, lastDataTick = 0, cachedData = nil }

        local container = Instance.new("Frame", overlay)
        container.BackgroundTransparency = 1
        container.Visible = false

        local boxOutline = Instance.new("Frame", container)
        boxOutline.BackgroundTransparency = 1
        boxOutline.Size = UDim2.fromScale(1, 1)
        boxOutline.Visible = false
        local strokeOut = Instance.new("UIStroke", boxOutline)
        strokeOut.Color = Color3.fromRGB(0, 0, 0)
        strokeOut.Thickness = 2.0

        local box = Instance.new("Frame", boxOutline)
        box.BackgroundTransparency = 1
        box.Size = UDim2.fromScale(1, 1)
        local strokeIn = Instance.new("UIStroke", box)
        strokeIn.Color = ESP.BoxColor
        strokeIn.Thickness = 1.0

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

        local infoLbl = Instance.new("TextLabel", container)
        infoLbl.BackgroundTransparency = 1
        infoLbl.Size = UDim2.new(1, 0, 0, 13)
        infoLbl.Position = UDim2.new(0, 0, 1, 2)
        infoLbl.Font = Enum.Font.Gotham
        infoLbl.TextSize = math.max(ESP.TextSize - 2, 9)
        infoLbl.TextColor3 = Color3.fromRGB(220, 220, 220)
        infoLbl.TextStrokeTransparency = 0

        local bbg = Instance.new("BillboardGui")
        bbg.Size = UDim2.new(0, 240, 0, 70)
        bbg.StudsOffset = Vector3.new(0, 3.2, 0)
        bbg.AlwaysOnTop = true
        bbg.Enabled = false

        local bLbl = Instance.new("TextLabel", bbg)
        bLbl.Size = UDim2.fromScale(1, 1)
        bLbl.BackgroundTransparency = 1
        bLbl.Font = Enum.Font.GothamBold
        bLbl.TextSize = ESP.TextSize
        bLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
        bLbl.TextStrokeTransparency = 0
        bLbl.TextYAlignment = Enum.TextYAlignment.Bottom

        local tracer = Instance.new("Frame", overlay)
        tracer.BorderSizePixel = 0
        tracer.BackgroundColor3 = ESP.TracerColor
        tracer.BackgroundTransparency = 0.2
        tracer.AnchorPoint = Vector2.new(0.5, 0.5)
        tracer.Visible = false

        entry.Container = container
        entry.BoxOutline = boxOutline
        entry.BoxStrokeIn = strokeIn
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

    local function updateEntry(entry, myHRP, cam)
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
            if entry.Highlight then entry.Highlight.Enabled = false end
            return true
        end

        local now = os.clock()
        if not entry.cachedData or (now - entry.lastDataTick) > 2.5 then
            entry.lastDataTick = now
            local lvl, fr, bnty, bStr = getPlayerData(player)
            local tm, tmCol = getTeamInfo(player)
            entry.cachedData = { level = lvl, fruit = fr, bounty = bnty, bountyStr = bStr, team = tm, teamCol = tmCol }
        end

        local dist = myHRP and math.floor((hrp.Position - myHRP.Position).Magnitude) or 0
        local hpPct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
        local cd = entry.cachedData

        if ESP.Chams then
            if not entry.Highlight or entry.Highlight.Parent ~= char then
                if entry.Highlight then entry.Highlight:Destroy() end
                local hl = Instance.new("Highlight")
                hl.FillColor = ESP.ChamsColor
                hl.FillTransparency = 0.4
                hl.OutlineColor = Color3.fromRGB(255, 255, 255)
                hl.OutlineTransparency = 0.1
                hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                hl.Adornee = char
                hl.Parent = char
                entry.Highlight = hl
            else
                entry.Highlight.FillColor = ESP.ChamsColor
                entry.Highlight.Enabled = true
            end
        elseif entry.Highlight then
            entry.Highlight.Enabled = false
        end

        if ESP.Style == "Overhead Billboard" then
            entry.Container.Visible = false
            entry.BoxOutline.Visible = false

            local parentTarget = head or hrp
            if entry.Billboard.Adornee ~= parentTarget or entry.Billboard.Parent ~= parentTarget then
                entry.Billboard.Adornee = parentTarget
                entry.Billboard.Parent = parentTarget
            end

            local textParts = {}
            if ESP.Names then
                local nStr = string.format("[%s] %s", cd.team, player.DisplayName)
                if ESP.Level then nStr = nStr .. string.format(" [Lv.%s]", cd.level) end
                textParts[#textParts + 1] = nStr
            end
            if ESP.PvPStatus then
                textParts[#textParts + 1] = (player:GetAttribute("PvpDisabled") == true) and "[PVP OFF]" or "[PVP ON]"
            end
            if ESP.Tool then
                local heldTool = char:FindFirstChildOfClass("Tool")
                if heldTool then textParts[#textParts + 1] = "Tool: " .. heldTool.Name end
            end
            if ESP.Fruit and cd.fruit ~= "None" then
                textParts[#textParts + 1] = "Fruit: " .. cd.fruit
            end
            if ESP.Bounty and cd.bounty > 0 then
                textParts[#textParts + 1] = "Bounty: " .. cd.bountyStr
            end
            if ESP.Distance or ESP.Health then
                local sub = ""
                if ESP.Distance then sub = sub .. dist .. "m" end
                if ESP.Distance and ESP.Health then sub = sub .. " | " end
                if ESP.Health then sub = sub .. "HP " .. math.floor(hpPct * 100) .. "%" end
                textParts[#textParts + 1] = sub
            end

            entry.BillLabel.Text = table.concat(textParts, "\n")
            entry.BillLabel.TextColor3 = cd.teamCol
            entry.Billboard.Enabled = (#textParts > 0)
        else
            entry.Billboard.Enabled = false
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
            entry.Container.Position = UDim2.fromOffset(hrpPos.X - width * 0.5, hrpPos.Y - height * 0.5)
            entry.Container.Size = UDim2.fromOffset(width, height)
            entry.Container.Visible = (ESP.Boxes or ESP.Health or ESP.Names or hasAnyInfo)

            entry.BoxOutline.Visible = ESP.Boxes
            if entry.BoxStrokeIn then entry.BoxStrokeIn.Color = ESP.BoxColor end

            entry.HealthBarBg.Visible = ESP.Health
            if ESP.Health then
                entry.HealthBar.Size = UDim2.new(1, 0, hpPct, 0)
                entry.HealthBar.BackgroundColor3 = (hpPct > 0.5 and Color3.fromRGB(16, 215, 135))
                    or (hpPct > 0.25 and Color3.fromRGB(245, 180, 20))
                    or Color3.fromRGB(245, 60, 60)
            end

            entry.NameLabel.Visible = ESP.Names
            if ESP.Names then
                entry.NameLabel.Text = ESP.Level and string.format("%s [Lv.%s]", player.DisplayName, cd.level) or player.DisplayName
                entry.NameLabel.TextColor3 = ESP.NameColor
            end

            entry.InfoLabel.Visible = hasAnyInfo
            if hasAnyInfo then
                local infoParts = {}
                if ESP.Distance then infoParts[#infoParts + 1] = dist .. " studs" end
                if ESP.Tool then
                    local heldTool = char:FindFirstChildOfClass("Tool")
                    if heldTool then infoParts[#infoParts + 1] = heldTool.Name end
                end
                if ESP.Fruit and cd.fruit ~= "None" then infoParts[#infoParts + 1] = cd.fruit end
                if ESP.Bounty and cd.bounty > 0 then infoParts[#infoParts + 1] = cd.bountyStr end
                entry.InfoLabel.Text = table.concat(infoParts, " | ")
            end
        end

        if ESP.Tracers and cam then
            local hrpPos, onScreen = cam:WorldToViewportPoint(hrp.Position)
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
        else
            entry.TracerLine.Visible = false
        end

        return true
    end

    local function onRender()
        if not ESP.Enabled or not IsScriptRunning then return end
        local myChar = lp and lp.Character
        local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local cam = Workspace.CurrentCamera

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
                if entry then updateEntry(entry, myHRP, cam) end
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
    local baseName = relativePath:gsub("^assets/", "")
    local candidatePaths = {
        relativePath,
        "MMHub/" .. relativePath,
        "MMHub/assets/" .. baseName,
        "assets/" .. baseName,
    }
    for i = 1, #candidatePaths do
        local path = candidatePaths[i]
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
    local remoteUrl = GITHUB_REPO_RAW .. "/" .. relPath .. "?t=" .. tostring(os.time())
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
    Core = AimbotCore,
    Blacklist = BlacklistModule,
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
    HakiController = HakiController,
    SoruController = SoruController,
    MovementEngine = MovementEngine,
    MacroEngine = MacroEngine,
    Require = function(_, path) return RequireModule(path) end,
}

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
    imageLabel.Image = WINDUI_LUCIDE_FALLBACK[tabKey] or "rbxassetid://98755624629571"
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
    introGui.Name = "MMHub_IntroGui"
    introGui.DisplayOrder = 999999
    introGui.IgnoreGuiInset = true
    introGui.ResetOnSpawn = false
    introGui.Parent = parentGui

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
        TweenService:Create(scale, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.0 }):Play()
        TweenService:Create(title, TweenInfo.new(0.35), { TextTransparency = 0 }):Play()
        TweenService:Create(sub, TweenInfo.new(0.35), { TextTransparency = 0 }):Play()

        local elapsed = 0
        while elapsed < 3.0 do
            if elapsed >= 0.9 and uiReadyToOpen then break end
            task.wait(0.05)
            elapsed = elapsed + 0.05
        end

        TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In), { Scale = 1.15 }):Play()
        TweenService:Create(title, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
        TweenService:Create(sub, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
        TweenService:Create(logoImg, TweenInfo.new(0.25), { ImageTransparency = 1 }):Play()
        TweenService:Create(bg, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()

        task.wait(0.3)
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

task.delay(4.5, function()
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
ScreenGui.Parent = parentGui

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

    if activeToastTimer then pcall(task.cancel, activeToastTimer); activeToastTimer = nil end
    if activeToast and activeToast.Parent then activeToast:Destroy(); activeToast = nil end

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
            TweenService:Create(toast, TweenInfo.new(0.2, Enum.EasingStyle.Quart), { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0) }):Play()
            task.wait(0.2)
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
        local accumTime, frameCount = 0, 0
        fpsPingConn = RunService.RenderStepped:Connect(function(dt)
            if not IsScriptRunning or not _G.MMHub_ShowFPS then return end
            accumTime = accumTime + dt
            frameCount = frameCount + 1
            if accumTime < 0.5 then return end

            local fps = math.floor((frameCount / accumTime) + 0.5)
            accumTime, frameCount = 0, 0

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
    local pList = Players:GetPlayers()
    local myJobId = tostring(game.JobId or "")
    if #pList <= 1 or myJobId == "" then
        pcall(function() TeleportService:Teleport(game.PlaceId, lp) end)
    else
        local ok = pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, myJobId, lp) end)
        if not ok then pcall(function() TeleportService:Teleport(game.PlaceId, lp) end) end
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

local function UpdateMobileScale()
    local cam = Workspace.CurrentCamera or camera
    local viewport = cam and cam.ViewportSize or Vector2.new(1280, 720)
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
WallpaperImage.AnchorPoint = Vector2.new(0.5, 0.5)
WallpaperImage.Size = UDim2.new(1.16, 0, 1.16, 0)
WallpaperImage.Position = UDim2.fromScale(0.5, 0.5)
WallpaperImage.BackgroundTransparency = 1
WallpaperImage.ImageTransparency = 1
WallpaperImage.Image = ""
WallpaperImage.ScaleType = Enum.ScaleType.Crop
WallpaperImage.ZIndex = 0

local LiveGridOverlay = Instance.new("Frame", Main)
LiveGridOverlay.Size = UDim2.fromScale(1, 1)
LiveGridOverlay.BackgroundTransparency = 1
LiveGridOverlay.ClipsDescendants = true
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
    gridLines[i] = hLine
end

local WallpaperDimOverlay = Instance.new("Frame", Main)
WallpaperDimOverlay.Size = UDim2.fromScale(1, 1)
WallpaperDimOverlay.BackgroundColor3 = Color3.fromRGB(8, 8, 14)
WallpaperDimOverlay.BackgroundTransparency = 0.42
WallpaperDimOverlay.BorderSizePixel = 0
WallpaperDimOverlay.ZIndex = 2

-- Rain Pool
local rainContainer = Instance.new("Frame", Main)
rainContainer.Size = UDim2.fromScale(1, 1)
rainContainer.BackgroundTransparency = 1
rainContainer.ClipsDescendants = true
rainContainer.ZIndex = 3

local RainEnabled = true
local MaxRainDrops = 14
local RainPoolCapacity = 30
local rainPool = {}
local dropTweens = {}
local rainActive = false

for i = 1, RainPoolCapacity do
    local drop = Instance.new("Frame", rainContainer)
    drop.Size = UDim2.fromOffset(2, 20)
    drop.Position = UDim2.new(0, 0, -0.2, 0)
    drop.BackgroundColor3 = CurrentAccent
    drop.BackgroundTransparency = 1
    drop.BorderSizePixel = 0
    drop.Visible = false
    Instance.new("UICorner", drop).CornerRadius = UDim.new(1, 0)
    rainPool[i] = drop
end

local function animateDrop(dropIndex)
    local drop = rainPool[dropIndex]
    if not drop then return end
    if not IsScriptRunning or not Main.Visible or not RainEnabled or dropIndex > MaxRainDrops then
        drop.Visible = false
        return
    end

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
        if (playbackState == Enum.PlaybackState.Completed or playbackState == nil)
            and IsScriptRunning and Main.Visible and RainEnabled and dropIndex <= MaxRainDrops then
            task.delay(math.random(1, 5) / 50, function()
                animateDrop(dropIndex)
            end)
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
    for i = 1, RainPoolCapacity do
        if dropTweens[i] then
            pcall(function() dropTweens[i]:Cancel() end)
            dropTweens[i] = nil
        end
        rainPool[i].Visible = false
    end
end

-- Unified visual loop for Rainbow theme + Live Wallpaper motion (~30 FPS cap)
local lastVisualTick = 0
trackConn(RunService.RenderStepped:Connect(function()
    if not IsScriptRunning then return end
    local now = os.clock()
    if now - lastVisualTick < 0.033 then return end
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
            for idx = 1, 8 do
                gridLines[idx].Position = UDim2.fromScale(0, ((idx / 9) + (t * 0.06)) % 1)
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
    TweenService:Create(Main, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
        Size = UDim2.fromOffset(0, 0), Position = UDim2.fromScale(0.5, 0.5)
    }):Play()
    task.wait(0.22)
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
    local openTween = TweenService:Create(Main, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        Size = UDim2.fromOffset(456, 316), Position = UDim2.new(0.5, -228, 0.5, -158)
    })
    openTween.Completed:Connect(function() opening = false end)
    openTween:Play()
end

local function fullCloseUI()
    IsScriptRunning = false
    table.clear(ActiveDragHandlers)
    StopRainAnimation()
    SetFPSPingVisible(false)
    MovementEngine.ResetAll()
    HakiController.DisableAll()
    SoruController.disableAll()
    ClientTweaks.ResetAll()
    FastAttackEngine.disable()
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

Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        local dragStart = input.Position
        local startPos = Main.Position
        RegisterDragHandler("MainHeaderDrag", function(inp)
            local delta = inp.Position - dragStart
            Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end, nil, true)
    end
end)

local PageContainer = Instance.new("Frame", Main)
PageContainer.Name = "PageContainer"
PageContainer.Size = UDim2.new(1, -124, 1, -54)
PageContainer.Position = UDim2.fromOffset(116, 46)
PageContainer.BackgroundTransparency = 1
PageContainer.ZIndex = 10

local BottomDock = Instance.new("ScrollingFrame", Main)
BottomDock.Name = "BottomDock"
BottomDock.Size = UDim2.new(0, 102, 1, -54)
BottomDock.Position = UDim2.fromOffset(8, 46)
BottomDock.BackgroundColor3 = Color3.fromRGB(14, 14, 24)
BottomDock.BackgroundTransparency = 0.45
BottomDock.ZIndex = 15
BottomDock.BorderSizePixel = 0
BottomDock.ScrollBarThickness = 0
BottomDock.CanvasSize = UDim2.new(0, 0, 0, 340)
Instance.new("UICorner", BottomDock).CornerRadius = UDim.new(0, 14)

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

-- ============================================================
-- DEFERRED / BATCHED LAYOUT GEOMETRY UPDATERS
-- ============================================================
local PendingPageUpdates = {}
local PendingCardUpdates = {}

local function UpdatePageCanvas(page)
    if not page or not page:IsA("ScrollingFrame") or PendingPageUpdates[page] then return end
    PendingPageUpdates[page] = true
    task.defer(function()
        PendingPageUpdates[page] = nil
        if not page or not page.Parent then return end
        local pList = page:FindFirstChildOfClass("UIListLayout")
        local spacing = pList and pList.Padding.Offset or 6
        local computedTotal, count = 0, 0
        for _, child in ipairs(page:GetChildren()) do
            if child:IsA("GuiObject") then
                local h = child.Size.Y.Offset
                if h > 0 then
                    computedTotal = computedTotal + h
                    count = count + 1
                end
            end
        end
        if count > 1 then computedTotal = computedTotal + (count - 1) * spacing end
        local listContent = pList and pList.AbsoluteContentSize.Y or 0
        page.CanvasSize = UDim2.new(0, 0, 0, math.max(computedTotal, listContent) + 28)
    end)
end

local function UpdateCardGeometry(card)
    if not card or not card.Parent or PendingCardUpdates[card] then return end
    PendingCardUpdates[card] = true
    task.defer(function()
        PendingCardUpdates[card] = nil
        if not card or not card.Parent then return end
        local list = card:FindFirstChildOfClass("UIListLayout")
        local pad = card:FindFirstChildOfClass("UIPadding")
        local padTotal = (pad and pad.PaddingTop.Offset or 8) + (pad and pad.PaddingBottom.Offset or 8)
        local spacing = list and list.Padding.Offset or 5

        local computedHeight, count = 0, 0
        for _, ch in ipairs(card:GetChildren()) do
            if ch:IsA("GuiObject") then
                local h = ch.Size.Y.Offset
                if h > 0 then
                    computedHeight = computedHeight + h
                    count = count + 1
                end
            end
        end
        if count > 1 then computedHeight = computedHeight + (count - 1) * spacing end
        local layoutH = list and list.AbsoluteContentSize.Y or 0
        card.Size = UDim2.new(1, 0, 0, math.max(math.max(computedHeight, layoutH) + padTotal, 34))

        if card.Parent and card.Parent:IsA("ScrollingFrame") then
            UpdatePageCanvas(card.Parent)
        end
    end)
end

local function SelectTabById(targetId)
    for i = 1, #TABS_MANIFEST do
        local id = TABS_MANIFEST[i].id
        local isTarget = (id == targetId)
        local p = Pages[id]
        if p then
            p.Visible = isTarget
            if isTarget then
                p.CanvasPosition = Vector2.zero
                UpdatePageCanvas(p)
            end
        end
        local dbtn = DockButtons[id]
        if dbtn then
            if isTarget then
                dbtn.btn.BackgroundColor3 = CurrentAccent
                dbtn.btn.BackgroundTransparency = 0.72
                dbtn.stroke.Color = CurrentAccent
                dbtn.stroke.Thickness = 1.2
                dbtn.pill.BackgroundTransparency = 0
                dbtn.icon.ImageColor3 = CurrentAccent
                dbtn.label.TextColor3 = Color3.fromRGB(255, 255, 255)
            else
                dbtn.btn.BackgroundColor3 = Color3.fromRGB(22, 22, 36)
                dbtn.btn.BackgroundTransparency = 0.55
                dbtn.stroke.Color = Color3.fromRGB(52, 50, 76)
                dbtn.stroke.Thickness = 0.8
                dbtn.pill.BackgroundTransparency = 1
                dbtn.icon.ImageColor3 = Color3.fromRGB(200, 198, 226)
                dbtn.label.TextColor3 = Color3.fromRGB(235, 234, 250)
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
    page.CanvasSize = UDim2.new(0, 0, 0, 600)
    page.ClipsDescendants = true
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
    btnStroke.Transparency = 0.25

    local activePill = Instance.new("Frame", dockBtn)
    activePill.Size = UDim2.new(0, 3, 0, 14)
    activePill.Position = UDim2.new(0, 3, 0.5, -7)
    activePill.BackgroundColor3 = CurrentAccent
    activePill.BackgroundTransparency = 1
    activePill.BorderSizePixel = 0
    activePill.ZIndex = 17
    Instance.new("UICorner", activePill).CornerRadius = UDim.new(1, 0)
    RegisterThemeFill(activePill)

    local tabIcon = Instance.new("ImageLabel", dockBtn)
    tabIcon.Size = UDim2.fromOffset(14, 14)
    tabIcon.Position = UDim2.new(0, 10, 0.5, -7)
    tabIcon.BackgroundTransparency = 1
    tabIcon.ImageColor3 = Color3.fromRGB(200, 198, 226)
    tabIcon.ScaleType = Enum.ScaleType.Fit
    tabIcon.ZIndex = 17
    ApplyTabIcon(tabIcon, tabId)

    local tabLabel = Instance.new("TextLabel", dockBtn)
    tabLabel.Size = UDim2.new(1, -28, 1, 0)
    tabLabel.Position = UDim2.new(0, 28, 0, 0)
    tabLabel.BackgroundTransparency = 1
    tabLabel.Text = tabName
    tabLabel.Font = Enum.Font.GothamBold
    tabLabel.TextSize = 10
    tabLabel.TextColor3 = Color3.fromRGB(235, 234, 250)
    tabLabel.TextXAlignment = Enum.TextXAlignment.Left
    tabLabel.TextTruncate = Enum.TextTruncate.AtEnd
    tabLabel.ZIndex = 17

    ConnectButton(dockBtn, function() SelectTabById(tabId) end)
    Pages[tabId] = page
    DockButtons[tabId] = { btn = dockBtn, stroke = btnStroke, pill = activePill, icon = tabIcon, label = tabLabel }
    return page
end

local function createTab(name)
    TabOrderCounter = TabOrderCounter + 1
    return BuildTabEntity(name, name, TabOrderCounter)
end

-- ============================================================
-- CARD & WIDGET BUILDERS
-- ============================================================
local function createCard(parent, titleText, initialHeight)
    local card = Instance.new("Frame", parent)
    card.Size = UDim2.new(1, 0, 0, initialHeight or 36)
    card.BackgroundColor3 = Color3.fromRGB(16, 16, 28)
    card.BackgroundTransparency = 0.42
    card.ZIndex = 12
    card.ClipsDescendants = true
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 14)

    local cStroke = Instance.new("UIStroke", card)
    cStroke.Thickness = 1
    cStroke.Transparency = 0.45
    RegisterThemeStroke(cStroke)

    local list = Instance.new("UIListLayout", card)
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Padding = UDim.new(0, 5)

    local pad = Instance.new("UIPadding", card)
    pad.PaddingTop = UDim.new(0, 8)
    pad.PaddingBottom = UDim.new(0, 8)
    pad.PaddingLeft = UDim.new(0, 10)
    pad.PaddingRight = UDim.new(0, 10)

    local header = Instance.new("TextLabel", card)
    header.LayoutOrder = 0
    header.Size = UDim2.new(1, 0, 0, 16)
    header.BackgroundTransparency = 1
    header.Text = titleText
    header.TextColor3 = CurrentAccent
    header.Font = Enum.Font.GothamBold
    header.TextSize = 11
    header.TextXAlignment = Enum.TextXAlignment.Left
    header.ZIndex = 13
    RegisterThemeText(header)

    list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        UpdateCardGeometry(card)
    end)

    UpdateCardGeometry(card)
    return card
end

local ConfigRegistry = {}

local function createToggle(card, text, default, callback, saveKey)
    local row = Instance.new("Frame", card)
    row.Size = UDim2.new(1, 0, 0, 26)
    row.BackgroundTransparency = 1
    row.ZIndex = 13

    local lbl = Instance.new("TextLabel", row)
    lbl.Size = UDim2.new(1, -46, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(220, 220, 240)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 10.5
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 14

    local toggle = Instance.new("TextButton", row)
    toggle.Size = UDim2.fromOffset(36, 18)
    toggle.Position = UDim2.new(1, -36, 0.5, -9)
    toggle.BackgroundColor3 = default and CurrentAccent or InactiveToggleColor
    toggle.Text = ""
    toggle.AutoButtonColor = false
    toggle.ZIndex = 14
    Instance.new("UICorner", toggle).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame", toggle)
    knob.Size = UDim2.fromOffset(14, 14)
    knob.Position = default and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.ZIndex = 15
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local state = (default == true)
    SetActiveToggle(toggle, state)

    local function setToggleState(newState, skipCallback)
        state = (newState == true)
        SetActiveToggle(toggle, state)
        TweenService:Create(knob, TweenInfo.new(0.15, Enum.EasingStyle.Quart), {
            Position = state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
        }):Play()
        if not skipCallback and callback then callback(state) end
        if TriggerAutoSave and not skipCallback then TriggerAutoSave() end
    end

    ConnectButton(toggle, function() setToggleState(not state, false) end)

    if saveKey then
        ConfigRegistry[saveKey] = {
            get = function() return state end,
            set = function(v) setToggleState(v == true, false) end
        }
    end

    UpdateCardGeometry(card)
    return setToggleState
end

local function createButton(card, text, callback)
    local btn = Instance.new("TextButton", card)
    btn.Size = UDim2.new(1, 0, 0, 26)
    btn.BackgroundColor3 = Color3.fromRGB(24, 24, 38)
    btn.BackgroundTransparency = 0.35
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(240, 240, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 10.5
    btn.AutoButtonColor = false
    btn.ZIndex = 14
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)

    local bStroke = Instance.new("UIStroke", btn)
    bStroke.Thickness = 0.9
    bStroke.Transparency = 0.45
    RegisterThemeStroke(bStroke)

    ConnectButton(btn, callback)
    UpdateCardGeometry(card)
    return btn
end

local SliderCounter = 0
local function createSlider(card, labelText, minVal, maxVal, defaultVal, callback, saveKey)
    SliderCounter = SliderCounter + 1
    local sliderId = "Slider_" .. SliderCounter

    local container = Instance.new("Frame", card)
    container.Size = UDim2.new(1, 0, 0, 36)
    container.BackgroundTransparency = 1
    container.ZIndex = 13

    local topRow = Instance.new("Frame", container)
    topRow.Size = UDim2.new(1, 0, 0, 15)
    topRow.BackgroundTransparency = 1
    topRow.ZIndex = 14

    local lbl = Instance.new("TextLabel", topRow)
    lbl.Size = UDim2.new(0.72, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = Color3.fromRGB(215, 215, 235)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 10
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 14

    local valBox = Instance.new("TextBox", topRow)
    valBox.Size = UDim2.new(0.28, 0, 1, 0)
    valBox.Position = UDim2.new(0.72, 0, 0, 0)
    valBox.BackgroundColor3 = Color3.fromRGB(24, 24, 38)
    valBox.BackgroundTransparency = 0.25
    valBox.TextColor3 = CurrentAccent
    valBox.Font = Enum.Font.GothamBold
    valBox.TextSize = 10
    valBox.ClearTextOnFocus = false
    valBox.ZIndex = 15
    Instance.new("UICorner", valBox).CornerRadius = UDim.new(0, 5)
    RegisterThemeText(valBox)

    local track = Instance.new("TextButton", container)
    track.Size = UDim2.new(1, 0, 0, 12)
    track.Position = UDim2.new(0, 0, 0, 20)
    track.BackgroundColor3 = Color3.fromRGB(26, 26, 40)
    track.BackgroundTransparency = 0.2
    track.Text = ""
    track.AutoButtonColor = false
    track.ZIndex = 14
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local barBg = Instance.new("Frame", track)
    barBg.Size = UDim2.new(1, 0, 0, 5)
    barBg.Position = UDim2.new(0, 0, 0.5, -2.5)
    barBg.BackgroundColor3 = Color3.fromRGB(26, 26, 40)
    barBg.BorderSizePixel = 0
    barBg.ZIndex = 14
    Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame", barBg)
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.BackgroundColor3 = CurrentAccent
    fill.BorderSizePixel = 0
    fill.ZIndex = 15
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
    RegisterThemeFill(fill)

    local knob = Instance.new("Frame", track)
    knob.Size = UDim2.fromOffset(10, 10)
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.Position = UDim2.new(0, 0, 0.5, 0)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.ZIndex = 16
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local currentVal = tonumber(defaultVal) or minVal

    local function setSliderValue(v, skipCallback)
        local num = tonumber(v) or currentVal
        currentVal = math.clamp(num, minVal, maxVal)
        local pct = math.clamp((currentVal - minVal) / math.max(maxVal - minVal, 0.0001), 0, 1)
        fill.Size = UDim2.new(pct, 0, 1, 0)
        knob.Position = UDim2.new(pct, 0, 0.5, 0)
        valBox.Text = (maxVal <= 2) and string.format("%.2f", currentVal) or tostring(math.floor(currentVal + 0.5))
        if not skipCallback and callback then callback(currentVal) end
        if TriggerAutoSave and not skipCallback then TriggerAutoSave() end
    end

    local function updateFromInput(inputPos)
        local absPos = track.AbsolutePosition.X
        local absSize = math.max(track.AbsoluteSize.X, 1)
        local pct = math.clamp((inputPos.X - absPos) / absSize, 0, 1)
        local rawVal = minVal + (maxVal - minVal) * pct
        rawVal = (maxVal > 2) and math.floor(rawVal + 0.5) or (math.floor(rawVal * 100 + 0.5) / 100)
        setSliderValue(rawVal, false)
    end

    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            updateFromInput(input.Position)
            RegisterDragHandler(sliderId, function(inp)
                updateFromInput(inp.Position)
            end, nil, true)
        end
    end)

    valBox.FocusLost:Connect(function()
        local parsed = tonumber(valBox.Text)
        setSliderValue(parsed or currentVal, parsed == nil)
    end)

    setSliderValue(currentVal, true)

    if saveKey then
        ConfigRegistry[saveKey] = {
            get = function() return currentVal end,
            set = function(v) setSliderValue(v, false) end
        }
    end

    UpdateCardGeometry(card)
    return setSliderValue
end

local function createDropdown(card, labelText, options, defaultOption, callback, saveKey)
    local container = Instance.new("Frame", card)
    container.Size = UDim2.new(1, 0, 0, 28)
    container.BackgroundTransparency = 1
    container.ZIndex = 13

    local lbl = Instance.new("TextLabel", container)
    lbl.Size = UDim2.new(0.45, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = Color3.fromRGB(215, 215, 235)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 10
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 14

    local cycleBtn = Instance.new("TextButton", container)
    cycleBtn.Size = UDim2.new(0.55, 0, 1, 0)
    cycleBtn.Position = UDim2.new(0.45, 0, 0, 0)
    cycleBtn.BackgroundColor3 = Color3.fromRGB(24, 24, 38)
    cycleBtn.BackgroundTransparency = 0.25
    cycleBtn.TextColor3 = CurrentAccent
    cycleBtn.Font = Enum.Font.GothamBold
    cycleBtn.TextSize = 10
    cycleBtn.TextTruncate = Enum.TextTruncate.AtEnd
    cycleBtn.AutoButtonColor = false
    cycleBtn.ZIndex = 14
    Instance.new("UICorner", cycleBtn).CornerRadius = UDim.new(0, 8)
    RegisterThemeText(cycleBtn)

    local dStroke = Instance.new("UIStroke", cycleBtn)
    dStroke.Thickness = 0.9
    dStroke.Transparency = 0.45
    RegisterThemeStroke(dStroke)

    local currentOpts = {}
    for i, v in ipairs(options or {}) do currentOpts[i] = tostring(v) end
    if #currentOpts == 0 then currentOpts = { "Default" } end

    local idx = 1
    for i, v in ipairs(currentOpts) do
        if v == tostring(defaultOption) then idx = i break end
    end

    local function selectIndex(newIdx, skipCallback)
        idx = ((newIdx - 1) % #currentOpts) + 1
        local val = currentOpts[idx]
        cycleBtn.Text = val
        if not skipCallback and callback then callback(val) end
        if TriggerAutoSave and not skipCallback then TriggerAutoSave() end
    end

    ConnectButton(cycleBtn, function() selectIndex(idx + 1, false) end)
    selectIndex(idx, true)

    if saveKey then
        ConfigRegistry[saveKey] = {
            get = function() return currentOpts[idx] end,
            set = function(v)
                for i, opt in ipairs(currentOpts) do
                    if opt == tostring(v) then selectIndex(i, false) return end
                end
            end
        }
    end

    UpdateCardGeometry(card)
    return {
        set = function(v, skipCb)
            for i, opt in ipairs(currentOpts) do
                if opt == tostring(v) then selectIndex(i, skipCb == true) return end
            end
        end,
        get = function() return currentOpts[idx] end,
    }
end

-- ============================================================
-- BUILD ALL TABS
-- ============================================================
local HomePage = createTab("Home")
local AimbotPage = createTab("Aimbot")
local PvPPage = createTab("PvP")
local MacroPage = createTab("Macro")
local SoruPage = createTab("Soru")
local EspPage = createTab("Esp")
local WidgetsPage = createTab("Widgets")
local ConfigPage = createTab("Config")
local AutoSavePage = createTab("AutoSave")
local ThemesPage = createTab("Themes")

-- HOME TAB
do
    local profileCard = createCard(HomePage, "Player & Session Overview", 112)
    local infoRow = Instance.new("Frame", profileCard)
    infoRow.Size = UDim2.new(1, 0, 0, 56)
    infoRow.BackgroundTransparency = 1
    infoRow.ZIndex = 13

    local avatar = Instance.new("ImageLabel", infoRow)
    avatar.Size = UDim2.fromOffset(46, 46)
    avatar.Position = UDim2.new(0, 0, 0.5, -23)
    avatar.BackgroundColor3 = Color3.fromRGB(24, 24, 38)
    avatar.ZIndex = 14
    Instance.new("UICorner", avatar).CornerRadius = UDim.new(0, 12)
    local avStroke = Instance.new("UIStroke", avatar)
    avStroke.Thickness = 1.1
    RegisterThemeStroke(avStroke)

    if lp then
        task.spawn(function()
            local ok, thumb = pcall(Players.GetUserThumbnailAsync, Players, lp.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
            if ok and thumb and avatar and avatar.Parent then avatar.Image = thumb end
        end)
    end

    local nameLbl = Instance.new("TextLabel", infoRow)
    nameLbl.Size = UDim2.new(1, -56, 0, 18)
    nameLbl.Position = UDim2.new(0, 56, 0, 3)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Text = (lp and (lp.DisplayName .. " (@" .. lp.Name .. ")")) or "Player"
    nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextSize = 11.5
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    nameLbl.ZIndex = 14

    local statsLbl = Instance.new("TextLabel", infoRow)
    statsLbl.Size = UDim2.new(1, -56, 0, 28)
    statsLbl.Position = UDim2.new(0, 56, 0, 22)
    statsLbl.BackgroundTransparency = 1
    statsLbl.Text = "Loading player stats..."
    statsLbl.TextColor3 = Color3.fromRGB(185, 185, 215)
    statsLbl.Font = Enum.Font.Gotham
    statsLbl.TextSize = 9.5
    statsLbl.TextXAlignment = Enum.TextXAlignment.Left
    statsLbl.TextWrapped = true
    statsLbl.ZIndex = 14

    task.spawn(function()
        while IsScriptRunning do
            if lp and Main.Visible then
                local data = lp:FindFirstChild("Data")
                local lvl = data and data:FindFirstChild("Level") and tostring(data.Level.Value) or "?"
                local beli = data and data:FindFirstChild("Beli") and FormatNumber(data.Beli.Value) or "?"
                local frags = data and data:FindFirstChild("Fragments") and FormatNumber(data.Fragments.Value) or "?"
                local ls = lp:FindFirstChild("leaderstats")
                local bountyObj = ls and (ls:FindFirstChild("Bounty/Honor") or ls:FindFirstChild("Bounty"))
                local bounty = bountyObj and FormatNumber(bountyObj.Value) or "?"
                statsLbl.Text = string.format("Lv.%s  •  Beli: %s  •  Frags: %s\nBounty: %s  •  Server: %d/%d", lvl, beli, frags, bounty, #Players:GetPlayers(), Players.MaxPlayers)
            end
            task.wait(3.0)
        end
    end)

    local quickCard = createCard(HomePage, "Quick Actions & Hub Info", 120)
    createButton(quickCard, "Rejoin Current Server", RejoinServer)
    createButton(quickCard, "Open PvP Combat Tab", function() SelectTabById("PvP") end)
    createButton(quickCard, "Open Smart Macro Tab", function() SelectTabById("Macro") end)
end

-- AIMBOT TAB
do
    local targetCard = createCard(AimbotPage, "Aimbot & Target Selection", 240)
    createToggle(targetCard, "Player Aimbot (Silent Aim)", false, function(v)
        if v then PlayerAimbotModule.enable() else PlayerAimbotModule.disable() end
        Notify("Aimbot", v and "Player Aimbot enabled" or "Player Aimbot disabled")
    end, "aim_player")

    createToggle(targetCard, "NPC Aimbot (Silent Aim)", false, function(v)
        if v then NPCAimbotModule.enable() else NPCAimbotModule.disable() end
        Notify("Aimbot", v and "NPC Aimbot enabled" or "NPC Aimbot disabled")
    end, "aim_npc")

    createToggle(targetCard, "Team Check", false, PlayerAimbotModule.setTeamCheck, "aim_teamcheck")
    createDropdown(targetCard, "Target Part", { "Head", "HumanoidRootPart", "UpperTorso" }, "Head", PlayerAimbotModule.setHitbox, "aim_hitbox")
    createDropdown(targetCard, "Aim Mode", { "360", "180", "FOV" }, "360", PlayerAimbotModule.setAimMode, "aim_mode")
    createDropdown(targetCard, "Priority", { "Nearest", "Low HP", "Looking At Me" }, "Nearest", PlayerAimbotModule.setPriority, "aim_priority")

    local predCard = createCard(AimbotPage, "Prediction & Range", 125)
    createToggle(predCard, "Velocity Prediction", true, function(v) PlayerAimbotModule.setPrediction(v, nil) end, "aim_pred")
    createSlider(predCard, "Prediction Scale", 0, 0.5, 0.12, function(v) PlayerAimbotModule.setPrediction(nil, v) end, "aim_pred_amt")
    createSlider(predCard, "Max Range (Studs)", 50, 2500, 1000, function(v)
        PlayerAimbotModule.setMaxRange(v)
        NPCAimbotModule.setMaxRange(v)
    end, "aim_range")

    local fovCard = createCard(AimbotPage, "FOV Circle & Tracers", 150)
    createToggle(fovCard, "Show FOV Circle", false, function(v) if v then FOVModule.enable() else FOVModule.disable() end end, "fov_vis")
    createSlider(fovCard, "FOV Radius", 20, 600, 100, FOVModule.setRadius, "fov_rad")
    createDropdown(fovCard, "FOV Anchor", { "Center", "Mouse" }, "Center", FOVModule.setMode, "fov_mode")
    createToggle(fovCard, "Target Tracers", false, function(v) if v then TracersModule.enable() else TracersModule.disable() end end, "tracers_vis")

    local blCard = createCard(AimbotPage, "Skill Key Blacklist", 145)
    createToggle(blCard, "Ignore Fruit V", false, function(v) BlacklistModule.set("Fruit", "V", v) end, "bl_fruit_v")
    createToggle(blCard, "Ignore Fruit F", false, function(v) BlacklistModule.set("Fruit", "F", v) end, "bl_fruit_f")
    createToggle(blCard, "Ignore Sword X", false, function(v) BlacklistModule.set("Sword", "X", v) end, "bl_sword_x")
    createButton(blCard, "Reset Skill Blacklist", function()
        BlacklistModule.reset()
        Notify("Blacklist", "All skill keys unblocked.")
    end)
end

-- PVP TAB
do
    local atkCard = createCard(PvPPage, "Fast Attack & Gun M1", 190)
    createToggle(atkCard, "Fast Attack (Auto Hit)", false, function(v)
        if v then FastAttackEngine.enable() else FastAttackEngine.disable() end
        Notify("Fast Attack", v and "Fast Attack enabled" or "Fast Attack disabled")
    end, "pvp_fastattack")

    createSlider(atkCard, "Attack Range", 15, 160, 85, function(v)
        FastAttackEngine.Range = v
        FastAttackModule.Distance = v
    end, "pvp_attack_range")

    createToggle(atkCard, "Dragon Gun Auto-M1", false, DragonGunModule.SetEnabled, "pvp_dragon_m1")
    createToggle(atkCard, "Dragon Gun Keybind [G]", false, DragonGunModule.SetKeybindEnabled, "pvp_dragon_key")
    createSlider(atkCard, "Shots Per Frame", 1, 10, 3, function(v) _G.G_ShotsPerFrame = v end, "pvp_shots_frame")

    local hakiCard = createCard(PvPPage, "Haki & Race Abilities", 170)
    createToggle(hakiCard, "Auto Buso Haki", false, HakiController.SetAutoBuso, "haki_buso")
    createToggle(hakiCard, "Auto Ken (Observation)", false, HakiController.SetAutoKen, "haki_ken")
    createToggle(hakiCard, "Auto Race V3", false, HakiController.SetAutoV3, "haki_v3")
    createToggle(hakiCard, "Auto Race V4", false, HakiController.SetAutoV4, "haki_v4")
    createButton(hakiCard, "Debug Character Haki/Race State", function()
        HakiController.DebugState()
        Notify("Haki Debug", "Printed character attributes to console.")
    end)
end

-- SMART MACRO TAB
do
    local ctrlCard = createCard(MacroPage, "Smart Macro Controller", 210)
    local statusLbl = Instance.new("TextLabel", ctrlCard)
    statusLbl.Size = UDim2.new(1, 0, 0, 16)
    statusLbl.BackgroundTransparency = 1
    statusLbl.Text = "Status: Idle"
    statusLbl.TextColor3 = CurrentAccent
    statusLbl.Font = Enum.Font.GothamBold
    statusLbl.TextSize = 10
    statusLbl.TextXAlignment = Enum.TextXAlignment.Left
    statusLbl.ZIndex = 14
    RegisterThemeText(statusLbl)

    MacroEngine.setStatusCallback(function(st)
        if statusLbl and statusLbl.Parent then statusLbl.Text = "Status: " .. tostring(st) end
    end)

    createToggle(ctrlCard, "Enable Macro Trigger", false, MacroEngine.toggle, "macro_enabled")
    createToggle(ctrlCard, "Loop Sequence", false, function(v) MacroEngine.Loop = v; MacroEngine.LoopMode = v end, "macro_loop")
    createToggle(ctrlCard, "Show Floating Macro Button", false, MacroEngine.ensureMobileButton, "macro_mobile_btn")
    createDropdown(ctrlCard, "Trigger Key", { "F", "R", "T", "G", "H", "V" }, "F", function(v)
        local kc = Enum.KeyCode[tostring(v)]
        if kc then MacroEngine.TriggerKey = kc end
    end, "macro_key")

    createButton(ctrlCard, "Run / Stop Macro Now", MacroEngine.executeCombo)

    for bIdx = 1, MacroEngine.MaxBlocks do
        local blk = MacroEngine.Blocks[bIdx]
        local bCard = createCard(MacroPage, string.format("Macro Block #%d", bIdx), 175)
        createToggle(bCard, "Block Enabled", blk.Enabled, function(v) MacroEngine.setSlot(bIdx, nil, nil, v) end, "macro_b" .. bIdx .. "_en")
        createDropdown(bCard, "Weapon", { "Melee", "Sword", "Fruit", "Gun", "None" }, blk.Weapon, function(v) MacroEngine.setSlot(bIdx, v) end, "macro_b" .. bIdx .. "_wpn")
        createDropdown(bCard, "Skill / Action", { "Z", "X", "C", "V", "F", "Jump", "None" }, blk.Skill, function(v) MacroEngine.setSlot(bIdx, nil, v) end, "macro_b" .. bIdx .. "_skl")
        createDropdown(bCard, "Press Mode", { "Tap", "Hold" }, blk.Mode, function(v) MacroEngine.setSlot(bIdx, nil, nil, nil, v) end, "macro_b" .. bIdx .. "_mode")
        createSlider(bCard, "Hold Time (s)", 0.05, 2.5, blk.Hold, function(v) MacroEngine.setSlot(bIdx, nil, nil, nil, nil, v) end, "macro_b" .. bIdx .. "_hold")
        createSlider(bCard, "Post Jumps", 0, 5, blk.Jumps, function(v) MacroEngine.setSlot(bIdx, nil, nil, nil, nil, nil, v) end, "macro_b" .. bIdx .. "_jmp")
        createSlider(bCard, "Delay After (s)", 0, 2.5, blk.Delay, function(v) MacroEngine.setSlot(bIdx, nil, nil, nil, nil, nil, nil, v) end, "macro_b" .. bIdx .. "_dly")
    end
end

-- SORU / FLASHSTEP TAB
do
    local soruCard = createCard(SoruPage, "Soru & Flashstep Controls", 190)
    createToggle(soruCard, "Infinite Flashstep Cooldown", false, SoruController.setInfinite, "soru_inf")
    createToggle(soruCard, "Flashstep Target Aimbot", false, SoruController.setAimbot, "soru_aim")
    createDropdown(soruCard, "Target Mode", { "Nearest Player", "Selected Player" }, "Nearest Player", function(v) SoruController.TargetMode = v end, "soru_mode")
    createToggle(soruCard, "Auto Skill After Flashstep / [R]", false, SoruController.setSkillCombo, "soru_combo")
    createDropdown(soruCard, "Combo Weapon", { "Fruit", "Melee", "Sword", "Gun" }, "Fruit", function(v) SoruController.SkillWeapon = v end, "soru_wpn")
    createDropdown(soruCard, "Combo Key", { "Z", "X", "C", "V", "F" }, "Z", function(v) SoruController.SkillKey = v end, "soru_key")
    createSlider(soruCard, "Combo Delay (s)", 0, 1.5, 0.25, function(v) SoruController.SkillDelay = v end, "soru_delay")
end

-- VISUALS / ESP TAB
do
    local espMain = createCard(EspPage, "Player ESP", 220)
    createToggle(espMain, "Enable PvP ESP", false, ESPModule.toggle, "esp_enabled")
    createDropdown(espMain, "ESP Style", { "2D Boxes", "Overhead Billboard" }, "2D Boxes", function(v) ESPModule.Style = v end, "esp_style")
    createToggle(espMain, "Boxes", true, function(v) ESPModule.Boxes = v end, "esp_boxes")
    createToggle(espMain, "Names & Level", true, function(v) ESPModule.Names = v end, "esp_names")
    createToggle(espMain, "Health Bar", true, function(v) ESPModule.Health = v end, "esp_hp")
    createToggle(espMain, "Distance", true, function(v) ESPModule.Distance = v end, "esp_dist")
    createToggle(espMain, "Devil Fruit", true, function(v) ESPModule.Fruit = v end, "esp_fruit")
    createToggle(espMain, "Bounty / Honor", true, function(v) ESPModule.Bounty = v end, "esp_bounty")
    createToggle(espMain, "Held Tool", true, function(v) ESPModule.Tool = v end, "esp_tool")
    createToggle(espMain, "Chams Highlight", false, function(v) ESPModule.Chams = v end, "esp_chams")
    createToggle(espMain, "2D Screen Tracers", false, function(v) ESPModule.Tracers = v end, "esp_tracers")
end

-- WIDGETS & MOVEMENT TAB
do
    local moveCard = createCard(WidgetsPage, "Movement Engine", 260)
    createToggle(moveCard, "Custom WalkSpeed", false, function(v) MovementEngine.SetWalkSpeed(v, MovementEngine.WalkSpeedValue) end, "mov_ws_en")
    createSlider(moveCard, "WalkSpeed", 16, 400, 150, MovementEngine.SetWalkSpeedValue, "mov_ws_val")
    createToggle(moveCard, "Custom Dash Length", false, function(v) MovementEngine.SetDashLength(v, MovementEngine.DashLengthValue) end, "mov_dash_en")
    createSlider(moveCard, "Dash Length", 1, 120, 30, MovementEngine.SetDashDistance, "mov_dash_val")
    createToggle(moveCard, "Super Jump Widget", false, function(v) MovementEngine.SetSuperJump(v, MovementEngine.SuperJumpPower) end, "mov_sj_en")
    createSlider(moveCard, "Super Jump Power", 80, 450, 216, MovementEngine.SetSuperJumpPower, "mov_sj_pow")
    createToggle(moveCard, "Infinite Jump", false, MovementEngine.SetInfiniteJump, "mov_infjump")
    createToggle(moveCard, "Noclip", false, MovementEngine.SetNoclip, "mov_noclip")
    createToggle(moveCard, "Walk On Water", false, MovementEngine.SetWalkOnWater, "mov_water")
    createToggle(moveCard, "Anti Lava / Hazards", false, MovementEngine.SetAntiLava, "mov_antilava")
    createToggle(moveCard, "Flight Mode", false, function(v) MovementEngine.SetFly(v, MovementEngine.FlySpeed) end, "mov_fly_en")
    createSlider(moveCard, "Fly Speed", 20, 250, 70, MovementEngine.SetFlySpeed, "mov_fly_spd")

    local extraCard = createCard(WidgetsPage, "Floating Action Widgets", 150)
    createToggle(extraCard, "Camlock Floating Widget", false, ExtraWidgetsModule.SetCamlockWidgetVisible, "wid_camlock")
    createToggle(extraCard, "Dragon M1 Floating Widget", false, ExtraWidgetsModule.SetDragonM1WidgetVisible, "wid_dragonm1")
    createToggle(extraCard, "Sanguine Boost Widget", false, function(v)
        _G.DarlingX_SanguineBoost = v
        ExtraWidgetsModule.SetSanguineWidgetVisible(v)
    end, "wid_sanguine")
    createToggle(extraCard, "Lock Floating Widget Dragging", false, FloatingWidgetModule.LockAll, "wid_lock")
    createButton(extraCard, "Reset All Movement Tweaks", function()
        MovementEngine.ResetAll()
        Notify("Movement", "Reset movement tweaks to default.")
    end)
end

-- CLIENT TWEAKS TAB
do
    local tweakCard = createCard(ConfigPage, "Performance & Client Tweaks", 190)
    createToggle(tweakCard, "FPS Boost & FFlags Suite", false, ClientTweaks.SetFFlags1, "tweak_fflags")
    createToggle(tweakCard, "Disable Idle/Walk Anims (Keep Attacks)", false, ClientTweaks.SetNoAnimations, "tweak_noanim")
    createToggle(tweakCard, "No Camera Shake", false, ClientTweaks.SetNoCameraShake, "tweak_noshake")
    createToggle(tweakCard, "Mute Background Music", false, ClientTweaks.SetMuteBackgroundMusic, "tweak_mute")
    createToggle(tweakCard, "Show FPS & Ping Counter", false, SetFPSPingVisible, "tweak_fpsping")
    createButton(tweakCard, "Reset All Client Tweaks", function()
        ClientTweaks.ResetAll()
        SetFPSPingVisible(false)
        Notify("Client Tweaks", "Restored default rendering & audio.")
    end)
end

-- AUTO SAVE & CONFIG SYSTEM
local CONFIG_FOLDER = "MMHub_Configs"
local CONFIG_FILE = CONFIG_FOLDER .. "/default_config.json"
local AutoSaveEnabled = true

local function SerializeConfig()
    local data = {
        theme = CurrentThemeName,
        font = CurrentFontName,
        wallpaperIdx = currentBgIdx,
        liveMode = LiveWallpaperMode,
        liveSpeed = LiveWallpaperSpeed,
        rainEnabled = RainEnabled,
        rainDrops = MaxRainDrops,
        values = {},
    }
    for k, entry in pairs(ConfigRegistry) do
        local ok, val = pcall(entry.get)
        if ok then data.values[k] = val end
    end
    return HttpService:JSONEncode(data)
end

local function SaveConfigToDisk(silent)
    if not exWriteFile then return false end
    pcall(function()
        if exMakeFolder and exIsFolder and not exIsFolder(CONFIG_FOLDER) then
            exMakeFolder(CONFIG_FOLDER)
        end
    end)
    local ok = pcall(function() exWriteFile(CONFIG_FILE, SerializeConfig()) end)
    if ok and not silent then Notify("Config Saved", "Saved settings to " .. CONFIG_FILE) end
    return ok
end

local function LoadConfigFromDisk(silent)
    if not exReadFile or not exIsFile then return false end
    local okExists, exists = pcall(exIsFile, CONFIG_FILE)
    if not okExists or not exists then return false end

    local okRead, raw = pcall(exReadFile, CONFIG_FILE)
    if not okRead or type(raw) ~= "string" or #raw < 4 then return false end

    local okDecode, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
    if not okDecode or type(decoded) ~= "table" then return false end

    suspendSave = true
    pcall(function()
        if decoded.theme and THEMES[decoded.theme] then ApplyTheme(decoded.theme) end
        if decoded.font and Enum.Font[decoded.font] then ApplyFont(decoded.font) end
        if type(decoded.rainEnabled) == "boolean" then RainEnabled = decoded.rainEnabled end
        if type(decoded.rainDrops) == "number" then
            MaxRainDrops = math.clamp(math.floor(decoded.rainDrops), 0, RainPoolCapacity)
        end
        if type(decoded.liveMode) == "string" then LiveWallpaperMode = decoded.liveMode end
        if type(decoded.liveSpeed) == "number" then
            LiveWallpaperSpeed = math.clamp(decoded.liveSpeed, 0.2, 3.0)
        end
        if type(decoded.wallpaperIdx) == "number" and ApplyWallpaperByIndex then
            ApplyWallpaperByIndex(decoded.wallpaperIdx)
        end
        if type(decoded.values) == "table" then
            for k, v in pairs(decoded.values) do
                local reg = ConfigRegistry[k]
                if reg and reg.set then pcall(reg.set, v) end
            end
        end
    end)
    suspendSave = false

    if not silent then Notify("Config Loaded", "Restored saved configuration.") end
    return true
end

local lastAutoSaveTick = 0
TriggerAutoSave = function()
    if suspendSave or not AutoSaveEnabled or not IsScriptRunning then return end
    local now = os.clock()
    if (now - lastAutoSaveTick) < 1.0 then return end
    lastAutoSaveTick = now
    task.spawn(function() SaveConfigToDisk(true) end)
end

do
    local saveCard = createCard(AutoSavePage, "Auto Save & Profiles", 150)
    createToggle(saveCard, "Auto Save on Change", true, function(v)
        AutoSaveEnabled = v
        if v then SaveConfigToDisk(true) end
    end)
    createButton(saveCard, "Save Configuration Now", function() SaveConfigToDisk(false) end)
    createButton(saveCard, "Load Saved Configuration", function()
        if not LoadConfigFromDisk(false) then Notify("Auto Save", "No saved config file found.") end
    end)
end

-- THEMES & LIVE WALLPAPERS TAB
ApplyWallpaperByIndex = function(idx)
    local count = #WALLPAPERS
    currentBgIdx = ((idx - 1) % count) + 1
    local wp = WALLPAPERS[currentBgIdx]
    local assetId = ResolveWallpaperAsset(wp)

    if assetId and assetId ~= "" then
        WallpaperImage.Image = assetId
        task.spawn(function() pcall(ContentProvider.PreloadAsync, ContentProvider, { WallpaperImage }) end)
        TweenService:Create(WallpaperImage, TweenInfo.new(0.35), { ImageTransparency = 0.22 }):Play()
        WallpaperDimOverlay.BackgroundTransparency = 0.42
    else
        TweenService:Create(WallpaperImage, TweenInfo.new(0.25), { ImageTransparency = 1 }):Play()
        task.delay(0.25, function()
            if currentBgIdx == 1 then WallpaperImage.Image = "" end
        end)
        WallpaperDimOverlay.BackgroundTransparency = 0.78
    end

    if TriggerAutoSave then TriggerAutoSave() end
end

do
    local themeCard = createCard(ThemesPage, "Accent Theme & Typography", 150)
    createDropdown(themeCard, "Accent Theme", THEME_ORDER, CurrentThemeName, ApplyTheme)
    createSlider(themeCard, "Rainbow Speed", 0.1, 2.0, RainbowSpeed, function(v) RainbowSpeed = v end)
    createDropdown(themeCard, "UI Font", FONT_ORDER, CurrentFontName, ApplyFont)
    createButton(themeCard, "Reset Theme to Cyan", ResetTheme)

    local wpCard = createCard(ThemesPage, "Live Wallpapers & Rain FX", 200)
    local wpNames = {}
    for i, w in ipairs(WALLPAPERS) do wpNames[i] = w.name end

    createDropdown(wpCard, "Wallpaper", wpNames, WALLPAPERS[1].name, function(selectedName)
        for i, w in ipairs(WALLPAPERS) do
            if w.name == selectedName then ApplyWallpaperByIndex(i) break end
        end
    end)

    createDropdown(wpCard, "Motion Mode", { "Drift", "Pulse", "Cyber Grid", "Static" }, LiveWallpaperMode, function(v)
        LiveWallpaperMode = v
        if TriggerAutoSave then TriggerAutoSave() end
    end)

    createSlider(wpCard, "Motion Speed", 0.2, 3.0, LiveWallpaperSpeed, function(v)
        LiveWallpaperSpeed = v
        if TriggerAutoSave then TriggerAutoSave() end
    end)

    createToggle(wpCard, "Glass Rain Drops", RainEnabled, function(v)
        RainEnabled = v
        if v and Main.Visible then StartRainAnimation() else StopRainAnimation() end
        if TriggerAutoSave then TriggerAutoSave() end
    end)

    createSlider(wpCard, "Rain Density", 2, RainPoolCapacity, MaxRainDrops, function(v)
        MaxRainDrops = math.clamp(math.floor(v), 2, RainPoolCapacity)
        if RainEnabled and Main.Visible then
            StopRainAnimation()
            StartRainAnimation()
        end
        if TriggerAutoSave then TriggerAutoSave() end
    end)
end

-- ============================================================
-- FINAL INITIALIZATION & STARTUP
-- ============================================================
SelectTabById("Home")
ApplyWallpaperByIndex(1)
LoadConfigFromDisk(true)

trackConn(UserInputService.InputBegan:Connect(function(input, gp)
    if gp or not IsScriptRunning or UserInputService:GetFocusedTextBox() then return end
    if input.KeyCode == Enum.KeyCode.RightShift or input.KeyCode == Enum.KeyCode.Insert then
        if Main.Visible then minimizeUI() else maximizeUI() end
    end
end))

uiReadyToOpen = true
triggerUIOpen()

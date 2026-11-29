--[[
    M_M HUB | Modern Glass UI + Live Wallpapers + Aimbot + ESP + Client Tweaks + Soru + Auto Save
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local Stats = game:GetService("Stats")
local HttpService = game:GetService("HttpService")

local APP_TITLE = "M_M HUB"
local APP_VERSION = "v4.3"
local APP_AUTHOR = "M_M HUB"
local DEFAULT_WALLPAPER_ID = "rbxassetid://103674761222554"
local DEFAULT_LOGO_ID = "rbxassetid://133155251609559"
local GITHUB_REPO_RAW = "https://raw.githubusercontent.com/instagramusa/D/main"
local CONFIG_FILE_PATH = "MMHub/config_v4.json"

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
    local function activate()
        local now = os.clock()
        if now - lastActivation < 0.22 then return end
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

    local touchStartPos = nil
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
                if dist < 14 then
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
                or old.Name == "DarlingPvPESPOverlay" then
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
    for _, stroke in ipairs(ThemeStrokes) do
        if stroke and stroke.Parent then stroke.Color = CurrentAccent end
    end
    for _, label in ipairs(ThemeTexts) do
        if label and label.Parent then label.TextColor3 = CurrentAccent end
    end
    for _, frame in ipairs(ThemeFills) do
        if frame and frame.Parent then frame.BackgroundColor3 = CurrentAccent end
    end
    for toggle, _ in pairs(ActiveToggles) do
        if toggle and toggle.Parent then toggle.BackgroundColor3 = CurrentAccent end
    end
end

local function RegisterThemeStroke(stroke)
    table.insert(ThemeStrokes, stroke)
    stroke.Color = CurrentAccent
end

local function RegisterThemeText(label)
    table.insert(ThemeTexts, label)
    label.TextColor3 = CurrentAccent
end

local function RegisterThemeFill(frame)
    table.insert(ThemeFills, frame)
    frame.BackgroundColor3 = CurrentAccent
end

local function ApplyFont(name)
    CurrentFontName = name
    CurrentFont = Enum.Font[name] or Enum.Font.Gotham
    for _, label in ipairs(ThemeTexts) do
        if label and label.Parent then label.Font = CurrentFont end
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
-- CLIENT TWEAKS & FFLAGS OPTIMIZATION SUITE
-- ============================================================
local ClientTweaks = {
    FFlags1Enabled = false,
    NoAnimEnabled = false,

    FFlagsAddedConn = nil,
    FFlagsThread = nil,
    NoAnimConn = nil,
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

        for _, v in ipairs(Workspace:GetDescendants()) do
            optimizePart(v)
            handleDebris(v)
        end

        if not ClientTweaks.FFlagsAddedConn then
            ClientTweaks.FFlagsAddedConn = Workspace.DescendantAdded:Connect(function(v)
                if not ClientTweaks.FFlags1Enabled or not IsScriptRunning then return end
                RunService.Heartbeat:Wait()
                optimizePart(v)
                handleDebris(v)
            end)
        end

        if not ClientTweaks.FFlagsThread then
            ClientTweaks.FFlagsThread = task.spawn(function()
                while ClientTweaks.FFlags1Enabled and IsScriptRunning do
                    clearAtmosphere()
                    task.wait(2.5)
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

        pcall(function()
            local terrain = Workspace:FindFirstChildOfClass("Terrain")
            if terrain then
                terrain.WaterWaveSize = 0.15
                terrain.WaterWaveSpeed = 10
                terrain.WaterReflectance = 0.05
                terrain.WaterTransparency = 1
            end
        end)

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
    local name = string.lower(track.Name)
    for _, kw in ipairs(ATTACK_KEYWORDS) do
        if string.find(name, kw) then return true end
    end
    if track.Priority == Enum.AnimationPriority.Action then return true end
    return false
end

function ClientTweaks.SetNoAnimations(state)
    local target = (state == true)
    if ClientTweaks.NoAnimEnabled == target then return end
    ClientTweaks.NoAnimEnabled = target

    if ClientTweaks.NoAnimEnabled and not ClientTweaks.NoAnimConn then
        ClientTweaks.NoAnimConn = RunService.Stepped:Connect(function()
            if not ClientTweaks.NoAnimEnabled or not IsScriptRunning then return end
            local char = lp and lp.Character
            if not char then return end
            local hum = char:FindFirstChildOfClass("Humanoid")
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

function ClientTweaks.ResetAll()
    ClientTweaks.SetFFlags1(false)
    ClientTweaks.SetNoAnimations(false)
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
        local id = anim and anim.AnimationId:match("%d+") or ""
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

        pcall(function()
            local oldIndex = nil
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
    end

    local function isToolMatchingType(tool, targetType)
        if not tool or not tool:IsA("Tool") then return false end
        local tt = tool.ToolTip or ""
        local name = tool.Name:lower()
        local tType = (targetType or "Fruit"):lower()

        if tType:find("fruit") then
            return tt:lower():find("fruit") ~= nil or name:find("fruit") ~= nil or name:find("portal") ~= nil
        elseif tType:find("melee") then
            return tt:lower():find("melee") ~= nil or name:find("combat") ~= nil or name:find("fist") ~= nil or name:find("sanguine") ~= nil or name:find("karate") ~= nil
        elseif tType:find("sword") then
            return tt:lower():find("sword") ~= nil or name:find("blade") ~= nil or name:find("katana") ~= nil or name:find("saber") ~= nil
        elseif tType:find("gun") then
            return tt:lower():find("gun") ~= nil or name:find("rifle") ~= nil or name:find("cannon") ~= nil or name:find("flintlock") ~= nil
        end
        return name:find(tType) ~= nil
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
                if keyEnum then
                    local vim = game:GetService("VirtualInputManager")
                    if vim then
                        vim:SendKeyEvent(true, keyEnum, false, game)
                        task.wait(0.06)
                        vim:SendKeyEvent(false, keyEnum, false, game)
                    end
                end
            end)

            task.wait(0.5)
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

        local hum = char:WaitForChild("Humanoid", 4)
        if hum then
            table.insert(Controller.CharConns, hum.AnimationPlayed:Connect(function(track)
                if IsScriptRunning and isFlashstepAnim(track) then
                    executeSkillCombo()
                end
            end))
        end
    end

    trackConn(UserInputService.InputBegan:Connect(function(input, gp)
        if gp or not IsScriptRunning then return end
        if input.KeyCode == Enum.KeyCode.R then
            if Controller.SkillComboEnabled then
                executeSkillCombo()
            end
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
-- FAST ATTACK ENGINE
-- ============================================================
local FastAttackEngine = {
    Enabled = false,
    Cooldown = 0.045,
    Range = 65,
    _loopThread = nil,
    _registerAttack = nil,
    _registerHit = nil,
}

local function resolveNetRemotes()
    if FastAttackEngine._registerAttack and FastAttackEngine._registerHit then
        return FastAttackEngine._registerAttack, FastAttackEngine._registerHit
    end

    pcall(function()
        local mods = ReplicatedStorage:FindFirstChild("Modules")
        local net = mods and mods:FindFirstChild("Net")
        if net then
            for _, obj in ipairs(net:GetDescendants()) do
                if obj:IsA("RemoteEvent") then
                    local lower = obj.Name:lower()
                    if lower:find("registerattack") or (lower:find("attack") and not lower:find("hit")) then
                        FastAttackEngine._registerAttack = FastAttackEngine._registerAttack or obj
                    elseif lower:find("registerhit") or lower:find("hit") then
                        FastAttackEngine._registerHit = FastAttackEngine._registerHit or obj
                    end
                end
            end
        end
    end)

    return FastAttackEngine._registerAttack, FastAttackEngine._registerHit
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

    if toolTip == "Gun" then
        pcall(function()
            local mods = ReplicatedStorage:FindFirstChild("Modules")
            local net = mods and mods:FindFirstChild("Net")
            local shootEvent = net and net:FindFirstChild("RE/ShootGunEvent")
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

    local regAttack, regHit = resolveNetRemotes()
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
            task.wait(FastAttackEngine.Cooldown)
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

-- ============================================================
-- AIMBOT CORE, GUN M1, FRUIT M1, GODHUMAN Z, BUDDY SWORD X, BLACKLIST, FOV & TRACERS
-- ============================================================
local AimbotCore = (function()
    local LocalPlayer = Players.LocalPlayer
    local Camera = Workspace.CurrentCamera

    local Core = {
        PlayerAimEnabled = false,
        NPCAimEnabled = false,
        GunM1AimEnabled = false,
        FruitM1AimEnabled = true,
        TeamCheck = false,

        AimMode = "360",
        TargetPriority = "Nearest",
        TargetPart = "HumanoidRootPart",
        TargetHitbox = "HumanoidRootPart",
        MaxRange = 1000,
        PredictionEnabled = true,
        PredictionAmount = 0.12,

        -- Anti-flicker stabilization for NPC & Player targets
        TargetStickTime = 0.45,
        LockNPCWhenActive = true,
        StickyPart = nil,
        StickyCharacter = nil,
        StickyIsPlayer = false,
        StickyUntil = 0,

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
        local tipLower = ""
        pcall(function() tipLower = string.lower(tool.ToolTip or "") end)
        if string.find(tipLower, "melee") then return "Melee" end
        if string.find(tipLower, "sword") then return "Sword" end
        if string.find(tipLower, "fruit") then return "Fruit" end
        if string.find(tipLower, "gun") then return "Gun" end

        local name = string.lower(tool.Name)
        local gunNames = { "guitar", "rifle", "cannon", "gun", "slingshot", "kabucha", "bow", "flintlock", "pistol" }
        for _, g in ipairs(gunNames) do
            if string.find(name, g) then return "Gun" end
        end

        local meleeNames = { "godhuman", "god human", "claw", "superhuman", "talon", "step", "karate", "breath", "kung fu", "combat", "fist", "sanguine" }
        for _, m in ipairs(meleeNames) do
            if string.find(name, m) then return "Melee" end
        end

        local fruitNames = { "kitsune", "leopard", "dragon", "dough", "venom", "shadow", "spirit", "control", "gas", "yeti", "trex", "t-rex", "mammoth", "light", "ice", "flame", "magma", "quake", "buddha", "portal", "rumble", "lightning", "blizzard", "pain", "gravity", "sound", "phoenix", "love", "spider", "creation", "eagle", "blade", "ghost", "rubber", "barrier", "diamond", "dark", "sand", "falcon", "spike", "smoke", "bomb", "spring", "spin", "rocket" }
        for _, fn in ipairs(fruitNames) do
            if string.find(name, fn) then return "Fruit" end
        end

        if tool.ToolTip == "Blox Fruit" or string.find(name, "fruit") or string.find(name, "-") then
            return "Fruit"
        end

        return "Sword"
    end

    local function getEquippedTool()
        local char = LocalPlayer and LocalPlayer.Character
        local tool = (char and char:FindFirstChildOfClass("Tool")) or Core.CurrentTool
        if tool and tool:IsA("Tool") and char and tool:IsDescendantOf(char) then
            Core.CurrentTool = tool
            Core.CurrentToolCategory = Core.getToolCategory(tool)
            return tool
        end
        return nil
    end

    function Core.isHoldingGun()
        local tool = getEquippedTool()
        if not tool then return false end
        return Core.getToolCategory(tool) == "Gun"
    end

    function Core.isHoldingFruit()
        local tool = getEquippedTool()
        if not tool then return false end
        return Core.getToolCategory(tool) == "Fruit"
    end

    function Core.isBuddySwordRangedSkill(activeKey)
        local tool = getEquippedTool()
        if not tool then return false end
        local lower = string.lower(tool.Name)
        if string.find(lower, "buddy") and (activeKey == "X" or Core.CurrentSkillKey == "X") then
            return true
        end
        return false
    end

    function Core.isGodhumanZ(activeKey)
        local tool = getEquippedTool()
        if not tool then return false end
        local lower = string.lower(tool.Name)
        if (string.find(lower, "godhuman") or string.find(lower, "god human")) and (activeKey == "Z" or Core.CurrentSkillKey == "Z") then
            return true
        end
        return false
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
        local prefPart = aimCfg.TargetPart or aimCfg.Hitbox or Core.TargetHitbox or Core.TargetPart or "HumanoidRootPart"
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
        if fovCfg.Mode == "Mouse" then
            local p = UserInputService:GetMouseLocation()
            if p.X > 0 and p.Y > 0 then return p end
        end
        return Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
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

        local tool = getEquippedTool()
        local toolNameLower = tool and string.lower(tool.Name) or ""
        local isBuddyX = string.find(toolNameLower, "buddy") and Core.CurrentSkillKey == "X"
        local isCloseSword = (Core.CurrentToolCategory == "Sword" or string.find(toolNameLower, "sword")) and not isBuddyX
        if isCloseSword then
            return targetPart.Position
        end

        local aimCfg = getSettingsAim()
        if aimCfg.Prediction == false or Core.PredictionEnabled == false then
            return targetPart.Position
        end

        local hrp = char:FindFirstChild("HumanoidRootPart") or targetPart
        local vel = hrp.Velocity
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

        local factor = (aimCfg.PredictionAmount or Core.PredictionAmount or 0.12) + ping
        if isBuddyX then
            factor = math.max(factor, 0.16)
        end
        if speed > 100 then factor = math.min(factor, 0.15) end

        return targetPart.Position + (vel * factor)
    end

    function Core.getEffectiveAimPosition(activeKey)
        local targetPart = Core.CurrentTargetPart
        if not targetPart then return nil end

        local tool = getEquippedTool()
        local toolNameLower = tool and string.lower(tool.Name) or ""
        local isBuddyX = string.find(toolNameLower, "buddy") and (activeKey == "X" or Core.CurrentSkillKey == "X")
        local isCloseSword = (Core.CurrentToolCategory == "Sword" or string.find(toolNameLower, "sword")) and not isBuddyX

        if isCloseSword then
            return Core.CurrentTargetRawPosition or targetPart.Position
        end
        return Core.predictPosition(targetPart) or Core.CurrentTargetPosition or targetPart.Position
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
    function Core.faceTarget(targetPos, allowVertical)
        if not targetPos then return end
        local now = os.clock()
        if (now - lastFaceTargetTick) < 0.03 then return end
        lastFaceTargetTick = now
        pcall(function()
            local char = LocalPlayer and LocalPlayer.Character
            local hrp = char and getHRP(char)
            if not hrp or not hrp.Parent then return end

            local currentPos = hrp.Position
            local aimPoint = allowVertical and targetPos or Vector3.new(targetPos.X, currentPos.Y, targetPos.Z)
            local diff = aimPoint - currentPos
            if diff.Magnitude < 0.5 then return end

            local look = diff.Unit
            if (look.X == look.X) and (look.Y == look.Y) and (look.Z == look.Z) then
                hrp.CFrame = CFrame.lookAt(currentPos, currentPos + look, Vector3.new(0, 1, 0))
            end
        end)
    end

    local function ensureActiveTarget()
        local char = LocalPlayer and LocalPlayer.Character
        local lpHRP = char and getHRP(char)
        if not lpHRP then return nil, nil end

        local part = Core.CurrentTargetPart
        local charTarget = Core.CurrentTargetCharacter
        local isPlr = Core.CurrentTargetIsPlayer

        if not part or not charTarget or not isAlive(charTarget) then
            if Core.PlayerAimEnabled then
                part, _, charTarget = resolvePlayerTarget(lpHRP)
                isPlr = true
            end
            if (not part or not charTarget) and (Core.NPCAimEnabled or Core.GunM1AimEnabled or Core.FruitM1AimEnabled) then
                part, _, charTarget = resolveNPCTarget(lpHRP)
                isPlr = false
            end
            if (not part or not charTarget) and (Core.GunM1AimEnabled or Core.FruitM1AimEnabled) then
                part, _, charTarget = resolvePlayerTarget(lpHRP)
                isPlr = true
            end
        end

        if not part or not charTarget then return nil, nil end

        local aimPos = Core.predictPosition(part) or part.Position
        Core.CurrentTargetPart = part
        Core.CurrentTargetRawPosition = part.Position
        Core.CurrentTargetPosition = aimPos
        Core.CurrentTargetCharacter = charTarget
        Core.CurrentTargetIsPlayer = isPlr
        _G.DarlingSilentAimTarget = part
        _G.currentSilentAimTarget = part
        return part, aimPos
    end

    function Core.triggerGunM1Aim()
        if not IsScriptRunning or not Core.GunM1AimEnabled then return end
        if not Core.isHoldingGun() then return end

        local part, aimPos = ensureActiveTarget()
        if not part or not aimPos then return end

        Core.faceTarget(aimPos, false)

        pcall(function()
            local char = LocalPlayer and LocalPlayer.Character
            local mods = ReplicatedStorage:FindFirstChild("Modules")
            local net = mods and mods:FindFirstChild("Net")
            local shootEvent = net and net:FindFirstChild("RE/ShootGunEvent")
            local tool = char and char:FindFirstChildOfClass("Tool")
            if tool then
                if tool:GetAttribute("LocalOverheat") then tool:SetAttribute("LocalOverheat", 0) end
                if shootEvent then
                    shootEvent:FireServer(aimPos, { part })
                else
                    tool:Activate()
                end
            end
        end)
    end

    function Core.triggerFruitM1Aim()
        if not IsScriptRunning or not Core.FruitM1AimEnabled then return end
        if not (Core.PlayerAimEnabled or Core.NPCAimEnabled) then return end
        if not Core.isHoldingFruit() then return end
        if Core.isKeyBlacklisted("Fruit", "TAP") then return end

        local part, aimPos = ensureActiveTarget()
        if not part or not aimPos then return end

        Core.CurrentSkillKey = "TAP"
        Core.LastSkillTime = os.clock()
        Core.faceTarget(aimPos, true)

        pcall(function()
            local char = LocalPlayer and LocalPlayer.Character
            local tool = char and char:FindFirstChildOfClass("Tool")
            if tool then
                local rf = tool:FindFirstChild("RemoteFunction") or tool:FindFirstChildWhichIsA("RemoteFunction")
                local re = tool:FindFirstChild("RemoteEvent") or tool:FindFirstChildWhichIsA("RemoteEvent")
                if rf then
                    task.spawn(function()
                        pcall(function() rf:InvokeServer("TAP", aimPos) end)
                    end)
                elseif re then
                    pcall(function() re:FireServer("TAP", aimPos) end)
                end
            end
        end)
    end

    function Core.setCurrentSkillKey(key)
        Core.CurrentSkillKey = key
        Core.LastSkillTime = os.clock()

        local anyAimEnabled = Core.PlayerAimEnabled or Core.NPCAimEnabled or Core.GunM1AimEnabled or Core.LockPlayer
        if anyAimEnabled then
            local part, aimPos = ensureActiveTarget()
            if part and aimPos and not Core.isKeyBlacklisted(Core.CurrentToolCategory, key) then
                local isGodZ = Core.isGodhumanZ(key)
                task.spawn(function()
                    Core.faceTarget(aimPos, isGodZ)
                end)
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

    function Core.installHooks()
        if Core.IsHooked then return end
        Core.IsHooked = true

        local mouse = LocalPlayer and LocalPlayer:GetMouse()
        if mouse then
            pcall(function()
                mouse.Button1Down:Connect(function()
                    if not IsScriptRunning then return end
                    if Core.GunM1AimEnabled and Core.isHoldingGun() then
                        Core.triggerGunM1Aim()
                    elseif Core.FruitM1AimEnabled and (Core.PlayerAimEnabled or Core.NPCAimEnabled) and Core.isHoldingFruit() then
                        Core.triggerFruitM1Aim()
                    end
                end)
            end)
        end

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
                    local gunActive = Core.GunM1AimEnabled and Core.isHoldingGun()
                    local fruitActive = Core.FruitM1AimEnabled and Core.isHoldingFruit() and (Core.PlayerAimEnabled or Core.NPCAimEnabled)
                    local target = Core.CurrentTargetPart or _G.currentSilentAimTarget or _G.DarlingSilentAimTarget
                    if (Core.LockPlayer or Core.PlayerAimEnabled or Core.NPCAimEnabled or gunActive or fruitActive or _G.G_SilentAimM1R or _G.G_SilentAimSkill) and target then
                        local activeKey = Core.CurrentSkillKey
                        if activeKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey) then
                            return oldIndex(self, key)
                        end
                        local tp = Core.getEffectiveAimPosition(activeKey) or (target and target.Position)
                        if tp and (tp.X == tp.X) then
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
        end

        if hookmetamethod and newcclosure and getnamecallmethod then
            pcall(function()
                local oldNamecall
                oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
                    if not IsScriptRunning then return oldNamecall(self, ...) end
                    local method = getnamecallmethod()
                    local args = { ... }

                    local skillKey = getSkillKeyFromArgs(args)
                    if skillKey then
                        Core.setCurrentSkillKey(skillKey)
                    end

                    local activeKey = skillKey or Core.CurrentSkillKey
                    local isTapCall = (args[1] == "TAP" or activeKey == "TAP")

                    if isTapCall then
                        if not Core.FruitM1AimEnabled or not Core.isHoldingFruit() then
                            return oldNamecall(self, ...)
                        end
                        if Core.isKeyBlacklisted("Fruit", "TAP") then
                            return oldNamecall(self, ...)
                        end
                    end

                    local isBlacklisted = false
                    if activeKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey) then
                        isBlacklisted = true
                    end

                    local gunActive = Core.GunM1AimEnabled and Core.isHoldingGun()
                    local fruitActive = Core.FruitM1AimEnabled and Core.isHoldingFruit() and (Core.PlayerAimEnabled or Core.NPCAimEnabled)

                    if not isBlacklisted and (Core.LockPlayer or Core.PlayerAimEnabled or Core.NPCAimEnabled or gunActive or fruitActive) and Core.CurrentTargetPart then
                        local targetPos = Core.getEffectiveAimPosition(activeKey)
                        if targetPos then
                            if method == "FireServer" or method == "InvokeServer" then
                                local sName = tostring(self)
                                if sName == "RemoteEvent" or sName == "CommE" or sName == "RemoteFunction" or sName == "CommF_" or sName == "RE/ShootGunEvent" then
                                    local replacedAny = false
                                    for i, v in ipairs(args) do
                                        if typeof(v) == "Vector3" then
                                            args[i] = targetPos
                                            replacedAny = true
                                        elseif typeof(v) == "CFrame" then
                                            args[i] = CFrame.new(v.Position, targetPos)
                                            replacedAny = true
                                        end
                                    end
                                    if type(args[1]) == "string" and table.find(SKILL_KEYS, args[1]) then
                                        if typeof(args[2]) == "Vector3" or args[2] == nil or not replacedAny then
                                            args[2] = targetPos
                                        elseif typeof(args[2]) == "CFrame" then
                                            args[2] = CFrame.new(args[2].Position, targetPos)
                                        end
                                    end
                                end
                            end
                        end
                    end

                    return oldNamecall(self, unpack(args))
                end))
            end)
        end
    end

    local lastTargetScanTick = 0
    local TARGET_SCAN_INTERVAL = 0.14

    local function isCurrentTargetValid(targetPart, targetChar, lpHRP, maxRange)
        if not targetPart or not targetPart.Parent or not targetChar or not targetChar.Parent then
            return false
        end
        local hum = targetChar:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then
            return false
        end
        if (targetPart.Position - lpHRP.Position).Magnitude > (maxRange + 65) then
            return false
        end
        return true
    end

    local function clearStickyTarget()
        Core.StickyPart = nil
        Core.StickyCharacter = nil
        Core.StickyIsPlayer = false
        Core.StickyUntil = 0
    end

    local function updateTargetCycle()
        if not IsScriptRunning then return end
        pcall(function()
            Camera = Workspace.CurrentCamera or Camera
            local char = LocalPlayer and LocalPlayer.Character
            local lpHRP = char and getHRP(char)
            local gunActive = Core.GunM1AimEnabled and Core.isHoldingGun()
            local fruitActive = Core.FruitM1AimEnabled and Core.isHoldingFruit() and (Core.PlayerAimEnabled or Core.NPCAimEnabled)

            if not lpHRP or (not Core.LockPlayer and not Core.PlayerAimEnabled and not Core.NPCAimEnabled and not gunActive and not fruitActive) then
                clearStickyTarget()
                Core.CurrentTargetPart = nil
                Core.CurrentTargetRawPosition = nil
                Core.CurrentTargetPosition = nil
                Core.CurrentTargetCharacter = nil
                return
            end

            local aimCfg = getSettingsAim()
            local maxRange = aimCfg.MaxRange or Core.MaxRange or 1000
            local now = os.clock()

            if Core.StickyPart and isCurrentTargetValid(Core.StickyPart, Core.StickyCharacter, lpHRP, maxRange) then
                local withinWindow = now < Core.StickyUntil or (Core.LockNPCWhenActive and not Core.StickyIsPlayer)
                if withinWindow then
                    Core.CurrentTargetPart = Core.StickyPart
                    Core.CurrentTargetRawPosition = Core.StickyPart.Position
                    Core.CurrentTargetPosition = Core.predictPosition(Core.StickyPart)
                    Core.CurrentTargetCharacter = Core.StickyCharacter
                    Core.CurrentTargetIsPlayer = Core.StickyIsPlayer
                    _G.DarlingSilentAimTarget = Core.StickyPart
                    _G.currentSilentAimTarget = Core.StickyPart
                    return
                end
            else
                clearStickyTarget()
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
            local targetPart, predictedPos, targetChar, isPlr = nil, nil, nil, false

            if Core.PlayerAimEnabled then
                targetPart, predictedPos, targetChar = resolvePlayerTarget(lpHRP)
                if targetPart then isPlr = true end
            end

            if not targetPart and (Core.NPCAimEnabled or gunActive) then
                targetPart, predictedPos, targetChar = resolveNPCTarget(lpHRP)
                if targetPart then isPlr = false end
            end

            if not targetPart and gunActive and Core.PlayerAimEnabled then
                targetPart, predictedPos, targetChar = resolvePlayerTarget(lpHRP)
                if targetPart then isPlr = true end
            end

            if targetPart and targetChar then
                Core.StickyPart = targetPart
                Core.StickyCharacter = targetChar
                Core.StickyIsPlayer = isPlr
                Core.StickyUntil = now + (tonumber(Core.TargetStickTime) or 0.45)
            else
                clearStickyTarget()
            end

            Core.CurrentTargetPart = targetPart
            Core.CurrentTargetRawPosition = targetPart and targetPart.Position or nil
            Core.CurrentTargetPosition = predictedPos
            Core.CurrentTargetCharacter = targetChar
            Core.CurrentTargetIsPlayer = isPlr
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
        local gunActive = Core.GunM1AimEnabled
        if Core.PlayerAimEnabled or Core.NPCAimEnabled or Core.LockPlayer or gunActive then return end
        if Core.RenderConnection then
            Core.RenderConnection:Disconnect()
            Core.RenderConnection = nil
        end
        lastTargetScanTick = 0
        clearStickyTarget()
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

    if LocalPlayer then
        if LocalPlayer.CharacterAdded then
            LocalPlayer.CharacterAdded:Connect(setupCharacter)
        end
        if LocalPlayer.Character then setupCharacter(LocalPlayer.Character) end
    end

    if UserInputService and UserInputService.InputBegan then
        UserInputService.InputBegan:Connect(function(input, processed)
            if processed or not IsScriptRunning then return end
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                if Core.GunM1AimEnabled and Core.isHoldingGun() then
                    Core.triggerGunM1Aim()
                elseif Core.FruitM1AimEnabled and (Core.PlayerAimEnabled or Core.NPCAimEnabled) and Core.isHoldingFruit() then
                    Core.triggerFruitM1Aim()
                end
            end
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
        end)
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
        if not AimbotCore.NPCAimEnabled and not AimbotCore.LockPlayer and not AimbotCore.GunM1AimEnabled then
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
        if not AimbotCore.PlayerAimEnabled and not AimbotCore.LockPlayer and not AimbotCore.GunM1AimEnabled then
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

local GunM1AimbotModule = (function()
    local GunM1 = {}
    function GunM1.enable()
        AimbotCore.GunM1AimEnabled = true
        AimbotCore.startLoop()
        return true
    end
    function GunM1.disable()
        AimbotCore.GunM1AimEnabled = false
        if not AimbotCore.PlayerAimEnabled and not AimbotCore.NPCAimEnabled and not AimbotCore.LockPlayer then
            _G.currentSilentAimTarget = nil
            _G.DarlingSilentAimTarget = nil
        end
        AimbotCore.stopLoop()
    end
    return GunM1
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

    local function isAimModeFov()
        local mode = (_G.MMHub and _G.MMHub.Settings and _G.MMHub.Settings.Aim and _G.MMHub.Settings.Aim.Mode) or AimbotCore.AimMode
        return tostring(mode or ""):upper() == "FOV"
    end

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

    local function buildFovGui()
        if overlayGui and overlayGui.Parent and ringFrame and ringFrame.Parent then return true end
        cleanupGui()

        local gui = Instance.new("ScreenGui")
        gui.Name = "MMHub_FOV"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 1000000
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        pcall(function() gui.Parent = parentGui end)

        local frame = Instance.new("Frame")
        frame.Name = "Ring"
        frame.AnchorPoint = Vector2.new(0.5, 0.5)
        frame.BackgroundTransparency = 1
        frame.BorderSizePixel = 0
        frame.Active = false
        frame.Size = UDim2.fromOffset(currentRadius * 2, currentRadius * 2)
        frame.Position = UDim2.fromScale(0.5, 0.5)
        frame.Parent = gui

        Instance.new("UICorner", frame).CornerRadius = UDim.new(1, 0)

        local stroke = Instance.new("UIStroke", frame)
        stroke.Thickness = currentThickness
        stroke.Color = rainbowEnabled and Color3.fromRGB(255, 255, 255) or currentColor
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

        local gradient = Instance.new("UIGradient", stroke)
        gradient.Color = rainbowEnabled and makeRainbowSequence() or ColorSequence.new(currentColor)

        overlayGui, ringFrame, ringStroke, ringGradient = gui, frame, stroke, gradient
        return true
    end

    local function onRender()
        if not isEnabled or not IsScriptRunning then return end
        if not isAimModeFov() then
            if ringFrame then ringFrame.Visible = false end
            return
        end

        if rainbowEnabled then
            local activeColor = Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1)
            if ringGradient then ringGradient.Rotation = (os.clock() * 90) % 360 end
            if ringStroke then ringStroke.Color = activeColor end
        elseif ringStroke then
            ringStroke.Color = currentColor
        end

        if UserInputService.TouchEnabled or currentMode == "Center" then
            if ringFrame then ringFrame.Position = UDim2.fromScale(0.5, 0.5) end
        else
            local mousePos = UserInputService:GetMouseLocation()
            if ringFrame then ringFrame.Position = UDim2.fromOffset(mousePos.X, mousePos.Y) end
        end

        if ringFrame then ringFrame.Visible = true end
    end

    function FOV.enable()
        if isEnabled then return end
        isEnabled = true
        buildFovGui()
        if ringFrame then
            ringFrame.Size = UDim2.fromOffset(currentRadius * 2, currentRadius * 2)
            ringFrame.Visible = isAimModeFov()
        end
        if not renderConnection then
            renderConnection = RunService.RenderStepped:Connect(onRender)
        end
        AimbotCore.setFOVRadius(currentRadius)
    end

    function FOV.disable()
        isEnabled = false
        cleanupGui()
    end

    function FOV.setRadius(radius)
        currentRadius = math.clamp(tonumber(radius) or 100, 10, 1200)
        if ringFrame then
            ringFrame.Size = UDim2.fromOffset(currentRadius * 2, currentRadius * 2)
        end
        AimbotCore.setFOVRadius(currentRadius)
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
                local angle = math.atan2(delta.Y, delta.X)
                frame.Size = UDim2.fromOffset(delta.Magnitude, currentThickness)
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
        if team:find("Pirate") then
            color = Color3.fromRGB(245, 60, 60)
        elseif team:find("Marine") then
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

        local entry = { Player = player }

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

        local myChar = lp and lp.Character
        local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local dist = myHRP and math.floor((hrp.Position - myHRP.Position).Magnitude) or 0
        local maxHp = math.max(hum.MaxHealth, 1)
        local hpPct = math.clamp(hum.Health / maxHp, 0, 1)
        local level, fruit, bounty, bountyStr = getPlayerData(player)
        local team, teamCol = getTeamInfo(player)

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
                if entry.Billboard.Adornee ~= parentTarget then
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

    Players.PlayerRemoving:Connect(function(p)
        if ESP.Cache[p] then
            cleanupEntry(ESP.Cache[p])
            ESP.Cache[p] = nil
        end
    end)

    return ESP
end)()

-- ============================================================
-- ASSET RESOLVER & GLOBALS
-- ============================================================
local exGetCustomAsset = getcustomasset or getsynasset or (syn and syn.get_custom_asset)
local exIsFile = isfile or is_file or (syn and syn.isfile)
local exWriteFile = writefile or write_file or (syn and syn.writefile)
local exMakeFolder = makefolder or make_folder or (syn and syn.makefolder)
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
    ["modules/pvp/fast_attack.lua"] = FastAttackEngine,
    ["modules/combat/aimbot_core.lua"] = AimbotCore,
    ["modules/combat/blacklist.lua"] = BlacklistModule,
    ["modules/combat/player_aimbot.lua"] = PlayerAimbotModule,
    ["modules/combat/npc_aimbot.lua"] = NPCAimbotModule,
    ["modules/combat/gun_m1_aimbot.lua"] = GunM1AimbotModule,
    ["modules/combat/fov.lua"] = FOVModule,
    ["modules/combat/tracers.lua"] = TracersModule,
    ["modules/esp/pvp_esp.lua"] = ESPModule,
    ["modules/misc/client_tweaks.lua"] = ClientTweaks,
    ["modules/soru/soru_controller.lua"] = SoruController,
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
            TargetPart = "HumanoidRootPart",
            Prediction = true,
            PredictionAmount = 0.12,
        },
        FOV = { Radius = 100, Mode = "Center", Color = Color3.fromRGB(255, 255, 255) },
        Tracers = { Type = "Both", Origin = "Player", Color = Color3.fromRGB(255, 255, 255) },
        Blacklist = { Melee = {}, Sword = {}, Fruit = {}, Gun = {} },
    },
    Core = AimbotCore,
    Blacklist = BlacklistModule,
    PlayerAimbot = PlayerAimbotModule,
    NPCAimbot = NPCAimbotModule,
    GunM1Aimbot = GunM1AimbotModule,
    FOV = FOVModule,
    Tracers = TracersModule,
    ESP = ESPModule,
    FastAttack = FastAttackEngine,
    ClientTweaks = ClientTweaks,
    SoruController = SoruController,
    Require = function(_, path) return RequireModule(path) end,
}
_G.MMHubCombatCore = AimbotCore
_G.DarlingCombatCore = AimbotCore
_G.DarlingX = _G.MMHub
_G.DarlingHub = _G.MMHub

if getgenv then
    pcall(function()
        getgenv().MMHub = _G.MMHub
        getgenv().MMHubCombatCore = AimbotCore
        getgenv().DarlingCombatCore = AimbotCore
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
-- AUTO SAVE SYSTEM
-- ============================================================
local AutoSaveState = {
    Enabled = true,
    LoadOnStart = true,
    SaveVisuals = true,
    SaveCombatSoru = true,
    LastSavedText = "Last Save: Never",
}
local AutoSaveStatusLabel = nil
local SaveConfigNow = nil
local LoadConfigNow = nil
local ClearConfigNow = nil

local function setAutoSaveStatus(text)
    AutoSaveState.LastSavedText = text
    if AutoSaveStatusLabel and AutoSaveStatusLabel.Parent then
        AutoSaveStatusLabel.Text = text
    end
end

SaveConfigNow = function(silent)
    if suspendSave then return false end
    local payload = {
        AutoSave = {
            Enabled = AutoSaveState.Enabled,
            LoadOnStart = AutoSaveState.LoadOnStart,
            SaveVisuals = AutoSaveState.SaveVisuals,
            SaveCombatSoru = AutoSaveState.SaveCombatSoru,
        },
        Visuals = AutoSaveState.SaveVisuals and {
            Theme = CurrentThemeName,
            Font = CurrentFontName,
            WallpaperIdx = currentBgIdx,
            MotionMode = LiveWallpaperMode,
            MotionSpeed = LiveWallpaperSpeed,
        } or nil,
        CombatSoru = AutoSaveState.SaveCombatSoru and {
            AimMode = AimbotCore.AimMode,
            Priority = AimbotCore.TargetPriority,
            Hitbox = AimbotCore.TargetHitbox,
            MaxRange = AimbotCore.MaxRange,
            Prediction = AimbotCore.PredictionEnabled,
            PredictionAmount = AimbotCore.PredictionAmount,
            TeamCheck = AimbotCore.TeamCheck,
            StickTime = AimbotCore.TargetStickTime,
            LockNPCWhenActive = AimbotCore.LockNPCWhenActive,
            FruitM1AimEnabled = AimbotCore.FruitM1AimEnabled,
            SoruTargetMode = SoruController.TargetMode,
            SoruSelectedPlayer = SoruController.SelectedPlayer,
            SoruMaxDistance = SoruController.MaxDistance,
            SoruWeapon = SoruController.SkillWeapon,
            SoruKey = SoruController.SkillKey,
            SoruDelay = SoruController.SkillDelay,
        } or nil,
    }

    local encoded = nil
    pcall(function() encoded = HttpService:JSONEncode(payload) end)
    if not encoded then return false end

    if exWriteFile then
        pcall(function()
            if exMakeFolder and exIsFile then
                local okDir, existsDir = pcall(exIsFile, "MMHub")
                if not okDir or not existsDir then
                    pcall(exMakeFolder, "MMHub")
                end
            end
            exWriteFile(CONFIG_FILE_PATH, encoded)
        end)
    end

    pcall(function()
        if getgenv then
            getgenv()._MMHub_SavedConfig = encoded
        end
    end)

    local stamp = os.date("%H:%M:%S")
    setAutoSaveStatus("Last Save: " .. tostring(stamp))
    if not silent and Notify then
        Notify("Auto Save", "Configuration saved (" .. tostring(stamp) .. ")")
    end
    return true
end

TriggerAutoSave = function()
    if suspendSave or not AutoSaveState.Enabled then return end
    SaveConfigNow(true)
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

Main:GetPropertyChangedSignal("Visible"):Connect(function()
    if Main.Visible and RainEnabled then
        StartRainAnimation()
    else
        StopRainAnimation()
    end
end)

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

local function minimizeUI()
    TweenService:Create(Main, TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
        Size = UDim2.fromOffset(0, 0), Position = UDim2.fromScale(0.5, 0.5)
    }):Play()
    task.wait(0.24)
    Main.Visible = false
    FloatingOpen.Visible = true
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
    SoruController.disableAll()
    ClientTweaks.ResetAll()
    FastAttackEngine.disable()
    PlayerAimbotModule.disable()
    NPCAimbotModule.disable()
    GunM1AimbotModule.disable()
    FOVModule.disable()
    TracersModule.disable()
    ESPModule.disable()
    for _, c in ipairs(ActiveConnections) do pcall(function() c:Disconnect() end) end
    pcall(function() ScreenGui:Destroy() end)
end

createHeaderBtn("-", -62, Color3.fromRGB(255, 255, 255), minimizeUI)
createHeaderBtn("X", -32, Color3.fromRGB(255, 85, 85), fullCloseUI)
ConnectButton(FloatingOpen, maximizeUI)

local dragging, dragStart, startPos
Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = Main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        if dragging then
            local delta = input.Position - dragStart
            Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end
end)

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
BottomDock.CanvasSize = UDim2.new(0, 0, 0, 260)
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
    { id = "Config",   name = "Tweaks" },
    { id = "AutoSave", name = "Auto Save" },
    { id = "Themes",   name = "Themes" },
}

local TAB_MIN_CANVAS = {
    Home = 950,
    Aimbot = 1750,
    PvP = 1200,
    Macro = 800,
    Soru = 1100,
    Esp = 1150,
    Config = 1100,
    AutoSave = 950,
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
    page.CanvasSize = UDim2.new(0, 0, 0, math.max(math.max(computedTotal, listContent) + 50, minH))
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
    task.defer(function() UpdateCardGeometry(card) end)
    return card
end

local function AddButton(parentCard, btnText, callback)
    local eCount = (CardElementCounters[parentCard] or 0) + 1
    CardElementCounters[parentCard] = eCount
    local btn = Instance.new("TextButton", parentCard)
    btn.LayoutOrder = eCount
    btn.Size = UDim2.new(1, 0, 0, 28)
    btn.BackgroundColor3 = Color3.fromRGB(24, 24, 40)
    btn.BackgroundTransparency = 0.35
    btn.Text = btnText
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 9.5
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.AutoButtonColor = false
    btn.ZIndex = 12
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 9)

    local bStroke = Instance.new("UIStroke", btn)
    bStroke.Thickness = 0.9
    bStroke.Transparency = 0.45
    RegisterThemeStroke(bStroke)

    ConnectButton(btn, function() if callback then pcall(callback) end end)
    UpdateCardGeometry(parentCard)
    return btn
end

local function AddToggle(parentCard, titleText, descText, defaultState, callback)
    local state = defaultState or false
    local eCount = (CardElementCounters[parentCard] or 0) + 1
    CardElementCounters[parentCard] = eCount

    local row = Instance.new("TextButton", parentCard)
    row.LayoutOrder = eCount
    row.Size = UDim2.new(1, 0, 0, descText and 36 or 28)
    row.BackgroundColor3 = Color3.fromRGB(20, 20, 34)
    row.BackgroundTransparency = 0.52
    row.Text = ""
    row.AutoButtonColor = false
    row.ZIndex = 12
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 9)

    local pad = Instance.new("UIPadding", row)
    pad.PaddingLeft = UDim.new(0, 8)
    pad.PaddingRight = UDim.new(0, 8)

    local tLbl = Instance.new("TextLabel", row)
    tLbl.Size = UDim2.new(1, -44, 0, 14)
    tLbl.Position = UDim2.new(0, 0, 0, descText and 4 or 7)
    tLbl.BackgroundTransparency = 1
    tLbl.Text = titleText
    tLbl.Font = Enum.Font.GothamBold
    tLbl.TextSize = 9.5
    tLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.ZIndex = 13

    if descText then
        local dLbl = Instance.new("TextLabel", row)
        dLbl.Size = UDim2.new(1, -44, 0, 12)
        dLbl.Position = UDim2.new(0, 0, 0, 19)
        dLbl.BackgroundTransparency = 1
        dLbl.Text = descText
        dLbl.Font = Enum.Font.Gotham
        dLbl.TextSize = 8
        dLbl.TextColor3 = Color3.fromRGB(158, 156, 184)
        dLbl.TextXAlignment = Enum.TextXAlignment.Left
        dLbl.ZIndex = 13
    end

    local switch = Instance.new("Frame", row)
    switch.Size = UDim2.fromOffset(34, 18)
    switch.Position = UDim2.new(1, -34, 0.5, -9)
    switch.BackgroundColor3 = state and CurrentAccent or Color3.fromRGB(30, 28, 42)
    switch.ZIndex = 13
    Instance.new("UICorner", switch).CornerRadius = UDim.new(1, 0)
    SetActiveToggle(switch, state)

    local knob = Instance.new("Frame", switch)
    knob.Size = UDim2.fromOffset(12, 12)
    knob.Position = state and UDim2.new(1, -15, 0.5, -6) or UDim2.fromOffset(3, 3)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.ZIndex = 14
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local function setState(nextState, runCallback)
        if state == nextState then return end
        state = nextState
        SetActiveToggle(switch, state)
        TweenService:Create(switch, TweenInfo.new(0.18), { BackgroundColor3 = state and CurrentAccent or Color3.fromRGB(30, 28, 42) }):Play()
        TweenService:Create(knob, TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
            Position = state and UDim2.new(1, -15, 0.5, -6) or UDim2.fromOffset(3, 3)
        }):Play()
        if runCallback and callback then pcall(callback, state) end
        if not suspendSave and TriggerAutoSave then TriggerAutoSave() end
    end

    ConnectButton(row, function() setState(not state, true) end)
    UpdateCardGeometry(parentCard)
    return { Set = function(v, runCb) setState(v == true, runCb) end }
end

local function AddSlider(parentCard, titleText, minVal, maxVal, defaultVal, stepVal, callback)
    local currentVal = defaultVal or minVal
    stepVal = stepVal or 1
    local eCount = (CardElementCounters[parentCard] or 0) + 1
    CardElementCounters[parentCard] = eCount

    local container = Instance.new("Frame", parentCard)
    container.LayoutOrder = eCount
    container.Size = UDim2.new(1, 0, 0, 44)
    container.BackgroundColor3 = Color3.fromRGB(20, 20, 34)
    container.BackgroundTransparency = 0.52
    container.ZIndex = 12
    Instance.new("UICorner", container).CornerRadius = UDim.new(0, 9)

    local pad = Instance.new("UIPadding", container)
    pad.PaddingLeft = UDim.new(0, 8)
    pad.PaddingRight = UDim.new(0, 8)

    local tLbl = Instance.new("TextLabel", container)
    tLbl.Size = UDim2.new(1, -56, 0, 16)
    tLbl.Position = UDim2.fromOffset(0, 4)
    tLbl.BackgroundTransparency = 1
    tLbl.Text = titleText
    tLbl.Font = Enum.Font.GothamBold
    tLbl.TextSize = 9.5
    tLbl.TextColor3 = Color3.fromRGB(240, 238, 255)
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.ZIndex = 13

    local vPill = Instance.new("Frame", container)
    vPill.Size = UDim2.fromOffset(48, 16)
    vPill.Position = UDim2.new(1, -48, 0, 4)
    vPill.BackgroundColor3 = Color3.fromRGB(28, 26, 44)
    vPill.ZIndex = 13
    Instance.new("UICorner", vPill).CornerRadius = UDim.new(0, 6)
    local vpStroke = Instance.new("UIStroke", vPill)
    vpStroke.Thickness = 0.8
    RegisterThemeStroke(vpStroke)

    local vLbl = Instance.new("TextLabel", vPill)
    vLbl.Size = UDim2.fromScale(1, 1)
    vLbl.BackgroundTransparency = 1
    vLbl.Text = tostring(currentVal)
    vLbl.Font = Enum.Font.GothamBold
    vLbl.TextSize = 8.5
    vLbl.TextColor3 = CurrentAccent
    vLbl.ZIndex = 14
    RegisterThemeText(vLbl)

    local track = Instance.new("TextButton", container)
    track.Size = UDim2.new(1, 0, 0, 8)
    track.Position = UDim2.fromOffset(0, 26)
    track.BackgroundColor3 = Color3.fromRGB(30, 28, 46)
    track.AutoButtonColor = false
    track.Text = ""
    track.ZIndex = 13
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame", track)
    fill.Size = UDim2.new(math.clamp((currentVal - minVal) / (maxVal - minVal), 0, 1), 0, 1, 0)
    fill.BackgroundColor3 = CurrentAccent
    fill.ZIndex = 13
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
    RegisterThemeFill(fill)

    local function updateValue(inputX, commitSave)
        local absPos = track.AbsolutePosition.X
        local absSize = track.AbsoluteSize.X
        if absSize <= 0 then return end
        local frac = math.clamp((inputX - absPos) / absSize, 0, 1)
        local stepped = math.floor(((minVal + (maxVal - minVal) * frac) / stepVal) + 0.5) * stepVal
        currentVal = math.clamp(stepped, minVal, maxVal)
        fill.Size = UDim2.new((currentVal - minVal) / (maxVal - minVal), 0, 1, 0)
        vLbl.Text = tostring(currentVal)
        if callback then pcall(callback, currentVal) end
        if commitSave and not suspendSave and TriggerAutoSave then TriggerAutoSave() end
    end

    local sliding = false
    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliding = true
            updateValue(input.Position.X, false)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if sliding then
                sliding = false
                if not suspendSave and TriggerAutoSave then TriggerAutoSave() end
            end
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateValue(input.Position.X, false)
        end
    end)

    UpdateCardGeometry(parentCard)
    return {
        SetValue = function(nextVal)
            currentVal = math.clamp(tonumber(nextVal) or minVal, minVal, maxVal)
            fill.Size = UDim2.new((currentVal - minVal) / (maxVal - minVal), 0, 1, 0)
            vLbl.Text = tostring(currentVal)
            if callback then pcall(callback, currentVal) end
        end
    }
end

local function AddChoice(parentCard, label, values, defaultIndex, callback)
    local index = defaultIndex or 1
    local eCount = (CardElementCounters[parentCard] or 0) + 1
    CardElementCounters[parentCard] = eCount

    local container = Instance.new("TextButton", parentCard)
    container.LayoutOrder = eCount
    container.Size = UDim2.new(1, 0, 0, 28)
    container.BackgroundColor3 = Color3.fromRGB(22, 22, 36)
    container.BackgroundTransparency = 0.45
    container.Text = ""
    container.AutoButtonColor = false
    container.ZIndex = 12
    Instance.new("UICorner", container).CornerRadius = UDim.new(0, 9)

    local pad = Instance.new("UIPadding", container)
    pad.PaddingLeft = UDim.new(0, 8)
    pad.PaddingRight = UDim.new(0, 6)

    local lbl = Instance.new("TextLabel", container)
    lbl.Size = UDim2.new(0.46, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 9.5
    lbl.TextColor3 = Color3.fromRGB(240, 238, 255)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 13

    local badge = Instance.new("Frame", container)
    badge.Size = UDim2.new(0.54, -4, 0, 20)
    badge.Position = UDim2.new(0.46, 4, 0.5, -10)
    badge.BackgroundColor3 = Color3.fromRGB(30, 28, 46)
    badge.ZIndex = 13
    Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 6)
    local bStroke = Instance.new("UIStroke", badge)
    bStroke.Thickness = 0.8
    RegisterThemeStroke(bStroke)

    local valLbl = Instance.new("TextLabel", badge)
    valLbl.Size = UDim2.fromScale(1, 1)
    valLbl.BackgroundTransparency = 1
    valLbl.Font = Enum.Font.GothamBold
    valLbl.TextSize = 8.5
    valLbl.TextColor3 = CurrentAccent
    valLbl.TextTruncate = Enum.TextTruncate.AtEnd
    valLbl.ZIndex = 14
    RegisterThemeText(valLbl)

    local function refresh()
        valLbl.Text = tostring(values[index]) .. "  ›"
    end
    refresh()

    ConnectButton(container, function()
        index = (index % #values) + 1
        refresh()
        if callback then callback(values[index], index) end
        if not suspendSave and TriggerAutoSave then TriggerAutoSave() end
    end)
    UpdateCardGeometry(parentCard)
    return {
        SetIndex = function(newIdx, runCb)
            index = math.clamp(tonumber(newIdx) or 1, 1, #values)
            refresh()
            if runCb and callback then pcall(callback, values[index], index) end
        end,
        SetValue = function(valStr, runCb)
            for i, v in ipairs(values) do
                if tostring(v) == tostring(valStr) then
                    index = i
                    refresh()
                    if runCb and callback then pcall(callback, values[index], index) end
                    return
                end
            end
        end
    }
end

local function AddInput(parentCard, titleText, placeholderText, defaultVal, callback)
    local eCount = (CardElementCounters[parentCard] or 0) + 1
    CardElementCounters[parentCard] = eCount
    local container = Instance.new("Frame", parentCard)
    container.LayoutOrder = eCount
    container.Size = UDim2.new(1, 0, 0, 48)
    container.BackgroundColor3 = Color3.fromRGB(20, 20, 34)
    container.BackgroundTransparency = 0.52
    container.ZIndex = 12
    Instance.new("UICorner", container).CornerRadius = UDim.new(0, 9)

    local pad = Instance.new("UIPadding", container)
    pad.PaddingLeft = UDim.new(0, 8)
    pad.PaddingRight = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel", container)
    lbl.Size = UDim2.new(1, 0, 0, 16)
    lbl.Position = UDim2.fromOffset(0, 4)
    lbl.BackgroundTransparency = 1
    lbl.Text = titleText
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 9.5
    lbl.TextColor3 = Color3.fromRGB(240, 238, 255)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 13

    local inputFrame = Instance.new("Frame", container)
    inputFrame.Size = UDim2.new(1, 0, 0, 20)
    inputFrame.Position = UDim2.fromOffset(0, 22)
    inputFrame.BackgroundColor3 = Color3.fromRGB(28, 26, 44)
    inputFrame.BackgroundTransparency = 0.25
    inputFrame.ZIndex = 13
    Instance.new("UICorner", inputFrame).CornerRadius = UDim.new(0, 6)

    local tb = Instance.new("TextBox", inputFrame)
    tb.Size = UDim2.new(1, -8, 1, 0)
    tb.Position = UDim2.fromOffset(4, 0)
    tb.BackgroundTransparency = 1
    tb.Font = Enum.Font.Gotham
    tb.TextSize = 9
    tb.TextColor3 = Color3.fromRGB(255, 255, 255)
    tb.PlaceholderText = placeholderText or "Enter ID..."
    tb.PlaceholderColor3 = Color3.fromRGB(145, 142, 168)
    tb.Text = defaultVal or ""
    tb.ClearTextOnFocus = false
    tb.TextXAlignment = Enum.TextXAlignment.Left
    tb.ZIndex = 14

    pcall(function()
        tb.FocusLost:Connect(function(enterPressed)
            if callback then callback(tb.Text, enterPressed) end
            if not suspendSave and TriggerAutoSave then TriggerAutoSave() end
        end)
    end)

    UpdateCardGeometry(parentCard)
    return {
        GetText = function() return tb.Text end,
        SetText = function(nextText, runCb)
            tb.Text = tostring(nextText or "")
            if runCb and callback then pcall(callback, tb.Text, false) end
        end
    }
end

local WallpaperListeners = {}
local function RegisterWallpaperListener(fn) table.insert(WallpaperListeners, fn) end

local function SetWallpaper(index, button)
    currentBgIdx = ((index - 1) % #WALLPAPERS) + 1
    local selectedWallpaper = WALLPAPERS[currentBgIdx]
    if button then button.Text = "Background: " .. selectedWallpaper.name end
    for _, fn in ipairs(WallpaperListeners) do pcall(fn, currentBgIdx, selectedWallpaper) end

    if selectedWallpaper.id == "" then
        WallpaperImage.Image = ""
        WallpaperImage.ImageTransparency = 1
        if not suspendSave and TriggerAutoSave then TriggerAutoSave() end
        return
    end

    WallpaperImage.Image = selectedWallpaper.id
    WallpaperImage.ImageTransparency = 0.15
    task.spawn(function()
        local asset = ResolveWallpaperAsset(selectedWallpaper)
        if asset and asset ~= "" then
            WallpaperImage.Image = asset
            WallpaperImage.ImageTransparency = 0.15
            pcall(function() ContentProvider:PreloadAsync({ WallpaperImage }) end)
        end
    end)
    if not suspendSave and TriggerAutoSave then TriggerAutoSave() end
end

local function ApplyCustomWallpaper(input)
    if not input or type(input) ~= "string" then return end
    local clean = input:gsub("^%s+", ""):gsub("%s+$", "")
    if #clean == 0 or clean:lower() == "none" or clean:lower() == "clear" then
        WallpaperImage.Image = ""
        WallpaperImage.ImageTransparency = 1
        Notify("Wallpaper", "Cleared wallpaper to Dark Glass")
    elseif clean:match("^%d+$") then
        WallpaperImage.Image = "rbxassetid://" .. clean
        WallpaperImage.ImageTransparency = 0.15
        Notify("Wallpaper", "Applied Asset ID: " .. clean)
    elseif clean:match("^rbxassetid://") then
        WallpaperImage.Image = clean
        WallpaperImage.ImageTransparency = 0.15
        Notify("Wallpaper", "Applied Custom Asset")
    else
        Notify("Wallpaper", "Enter numeric Asset ID or rbxassetid://")
    end
end

-- ============================================================
-- TABS
-- ============================================================
local BoundControls = {}

-- 1. HOME TAB
local HomePage = Pages["Home"]
pcall(function()
    local profileCard = CreateCard(HomePage, nil)
    local pRow = Instance.new("Frame", profileCard)
    pRow.Size = UDim2.new(1, 0, 0, 50)
    pRow.BackgroundTransparency = 1

    local avatarFrame = Instance.new("Frame", pRow)
    avatarFrame.Size = UDim2.fromOffset(46, 46)
    avatarFrame.Position = UDim2.new(0, 2, 0.5, -23)
    avatarFrame.BackgroundColor3 = Color3.fromRGB(24, 24, 38)
    Instance.new("UICorner", avatarFrame).CornerRadius = UDim.new(1, 0)
    local aStroke = Instance.new("UIStroke", avatarFrame)
    aStroke.Thickness = 1.3
    RegisterThemeStroke(aStroke)

    local avatarImg = Instance.new("ImageLabel", avatarFrame)
    avatarImg.Size = UDim2.fromScale(1, 1)
    avatarImg.BackgroundTransparency = 1
    avatarImg.Image = GetLogoAsset()
    avatarImg.ScaleType = Enum.ScaleType.Crop
    Instance.new("UICorner", avatarImg).CornerRadius = UDim.new(1, 0)

    task.spawn(function()
        pcall(function()
            if lp and lp.UserId then
                local url = Players:GetUserThumbnailAsync(lp.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
                if url and avatarImg and avatarImg.Parent then avatarImg.Image = url end
            end
        end)
    end)

    local dNameLbl = Instance.new("TextLabel", pRow)
    dNameLbl.Size = UDim2.new(1, -58, 0, 16)
    dNameLbl.Position = UDim2.fromOffset(56, 5)
    dNameLbl.BackgroundTransparency = 1
    dNameLbl.Text = lp and lp.DisplayName or "Player"
    dNameLbl.Font = Enum.Font.GothamBold
    dNameLbl.TextSize = 13
    dNameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    dNameLbl.TextXAlignment = Enum.TextXAlignment.Left

    local uNameLbl = Instance.new("TextLabel", pRow)
    uNameLbl.Size = UDim2.new(1, -58, 0, 13)
    uNameLbl.Position = UDim2.fromOffset(56, 23)
    uNameLbl.BackgroundTransparency = 1
    uNameLbl.Text = "@" .. (lp and lp.Name or "username") .. "  •  " .. APP_TITLE
    uNameLbl.Font = Enum.Font.GothamBold
    uNameLbl.TextSize = 9
    uNameLbl.TextColor3 = CurrentAccent
    uNameLbl.TextXAlignment = Enum.TextXAlignment.Left
    RegisterThemeText(uNameLbl)

    local quickCard = CreateCard(HomePage, "Quick Actions")
    AddToggle(quickCard, "Show FPS & Ping", "Display real-time FPS and ping overlay", false, function(state)
        SetFPSPingVisible(state)
    end)
    AddToggle(quickCard, "FFlags 1 Boost", "120 FPS cap, shadow/atmosphere & debris boost", false, function(state)
        ClientTweaks.SetFFlags1(state)
        Notify("Client Tweaks", "FFlags 1 Boost: " .. (state and "Enabled" or "Restored"))
    end)
    AddToggle(quickCard, "No Animations", "Stop movement anims while keeping attack anims", false, function(state)
        ClientTweaks.SetNoAnimations(state)
        Notify("Client Tweaks", "No Animations: " .. (state and "Enabled" or "Disabled"))
    end)
    AddToggle(quickCard, "Fast Attack", "Rapid weapon hit bursts", false, function(state)
        if state then FastAttackEngine.enable() else FastAttackEngine.disable() end
    end)
    local homePlayerAimToggle = AddToggle(quickCard, "Player Silent Aim", "Redirect skills toward enemy players", false, function(state)
        if state then PlayerAimbotModule.enable() else PlayerAimbotModule.disable() end
    end)
    BoundControls.PlayerAimToggle = homePlayerAimToggle

    local wpHomeCard = CreateCard(HomePage, "Wallpaper")
    local wpNamesListHome = {}
    for i, wp in ipairs(WALLPAPERS) do
        table.insert(wpNamesListHome, string.format("[%02d] %s", i, wp.name))
    end
    local wpHomeChoice = AddChoice(wpHomeCard, "Wallpaper", wpNamesListHome, currentBgIdx, function(_, idx)
        SetWallpaper(idx)
    end)
    BoundControls.WallpaperChoice = wpHomeChoice
    local homeMotionChoice = AddChoice(wpHomeCard, "Live Motion", { "Drift", "Pulse", "Cyber Grid", "Static" }, 1, function(val)
        LiveWallpaperMode = val
    end)
    BoundControls.MotionChoice = homeMotionChoice
    RegisterWallpaperListener(function(idx)
        if wpHomeChoice then wpHomeChoice.SetIndex(idx) end
    end)

    local statsCard = CreateCard(HomePage, "Game Stats")
    local grid = Instance.new("Frame", statsCard)
    grid.Size = UDim2.new(1, 0, 0, 84)
    grid.BackgroundTransparency = 1
    local gLayout = Instance.new("UIGridLayout", grid)
    gLayout.CellSize = UDim2.new(0.333, -6, 0, 38)
    gLayout.CellPadding = UDim2.fromOffset(8, 8)

    local function createStatPill(headerText, initialVal)
        local frame = Instance.new("Frame", grid)
        frame.BackgroundColor3 = Color3.fromRGB(22, 22, 36)
        frame.BackgroundTransparency = 0.45
        Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
        local t = Instance.new("TextLabel", frame)
        t.Size = UDim2.new(1, -8, 0, 12)
        t.Position = UDim2.fromOffset(4, 4)
        t.BackgroundTransparency = 1
        t.Text = headerText
        t.Font = Enum.Font.GothamBold
        t.TextSize = 7.5
        t.TextColor3 = Color3.fromRGB(155, 152, 182)
        local v = Instance.new("TextLabel", frame)
        v.Size = UDim2.new(1, -8, 0, 18)
        v.Position = UDim2.fromOffset(4, 16)
        v.BackgroundTransparency = 1
        v.Text = initialVal
        v.Font = Enum.Font.GothamBold
        v.TextSize = 9.5
        v.TextColor3 = Color3.fromRGB(255, 255, 255)
        return v
    end

    local statLevel = createStatPill("LEVEL", "--")
    local statBeli = createStatPill("BELI", "--")
    local statBounty = createStatPill("BOUNTY", "--")
    local statFruit = createStatPill("FRUIT", "--")
    local statRace = createStatPill("RACE", "--")
    local statTeam = createStatPill("FACTION", "--")

    task.spawn(function()
        while IsScriptRunning do
            pcall(function()
                local data = lp and (lp:FindFirstChild("Data") or lp:FindFirstChild("leaderstats"))
                if data then
                    local lvl = data:FindFirstChild("Level")
                    statLevel.Text = lvl and tostring(lvl.Value) or "--"
                    local beli = data:FindFirstChild("Beli")
                    statBeli.Text = beli and ("$" .. FormatNumber(beli.Value)) or "--"
                    local bnty = data:FindFirstChild("Bounty") or data:FindFirstChild("Bounty/Honor")
                    statBounty.Text = bnty and FormatNumber(bnty.Value) or "--"
                    local df = data:FindFirstChild("DevilFruit")
                    statFruit.Text = df and tostring(df.Value):gsub("-%w+", "") or "None"
                    local race = data:FindFirstChild("Race")
                    statRace.Text = race and tostring(race.Value) or "--"
                end
                if lp and lp.Team then statTeam.Text = tostring(lp.Team.Name) end
            end)
            task.wait(3)
        end
    end)
end)

-- 2. AIMBOT TAB
local AimbotPage = Pages["Aimbot"]
pcall(function()
    local aimCard = CreateCard(AimbotPage, "Silent Aim & M1 Aimbot")
    local pAimToggle = AddToggle(aimCard, "Player Silent Aim", "Redirect skills toward enemy players", false, function(state)
        if state then PlayerAimbotModule.enable() else PlayerAimbotModule.disable() end
    end)
    BoundControls.PlayerAimToggle = pAimToggle

    local nAimToggle = AddToggle(aimCard, "NPC Silent Aim", "Redirect skills toward mobs and bosses", false, function(state)
        if state then NPCAimbotModule.enable() else NPCAimbotModule.disable() end
    end)
    BoundControls.NPCAimToggle = nAimToggle

    local gunM1Toggle = AddToggle(aimCard, "Gun M1 Aimbot", "Snap and aim gun M1 shots toward active target", false, function(state)
        if state then
            GunM1AimbotModule.enable()
            Notify("Gun M1 Aimbot", "Enabled for Gun tools")
        else
            GunM1AimbotModule.disable()
            Notify("Gun M1 Aimbot", "Disabled")
        end
    end)
    BoundControls.GunM1AimToggle = gunM1Toggle

    local fruitM1Toggle = AddToggle(aimCard, "Fruit M1 Aimbot", "Aim fruit M1 / TAP attacks toward active target", true, function(state)
        AimbotCore.FruitM1AimEnabled = (state == true)
        Notify("Fruit M1 Aimbot", AimbotCore.FruitM1AimEnabled and "Enabled" or "Disabled")
    end)
    BoundControls.FruitM1AimToggle = fruitM1Toggle

    AddToggle(aimCard, "Lock NPC Target", "Prevent rapid switching between nearby NPCs", true, function(state)
        AimbotCore.LockNPCWhenActive = (state == true)
    end)
    AddToggle(aimCard, "Show FOV Circle", "Display aim boundary circle when Aim Mode is FOV", false, function(state)
        if state then FOVModule.enable() else FOVModule.disable() end
    end)
    AddToggle(aimCard, "Show Target Tracers", "Draw 3D beam & 2D snapline to active target", false, function(state)
        if state then TracersModule.enable() else TracersModule.disable() end
    end)
    AddToggle(aimCard, "Velocity Prediction", "Lead moving targets with ping compensation", true, function(state)
        PlayerAimbotModule.setPrediction(state)
    end)
    AddToggle(aimCard, "Team Check", "Ignore same-team players", false, function(state)
        PlayerAimbotModule.setTeamCheck(state)
    end)
    BoundControls.PriorityChoice = AddChoice(aimCard, "Target Priority", { "Nearest", "Low HP", "Looking At Me" }, 1, function(val)
        PlayerAimbotModule.setPriority(val)
    end)
    BoundControls.AimModeChoice = AddChoice(aimCard, "Aim Mode", { "360", "FOV", "180" }, 1, function(val)
        PlayerAimbotModule.setAimMode(val)
    end)
    BoundControls.HitboxChoice = AddChoice(aimCard, "Target Hitbox", { "HumanoidRootPart", "Head", "UpperTorso" }, 1, function(val)
        PlayerAimbotModule.setHitbox(val)
    end)
    BoundControls.StickTimeSlider = AddSlider(aimCard, "Target Stick Time (s)", 0.1, 1.5, 0.45, 0.05, function(val)
        AimbotCore.TargetStickTime = val
    end)
    BoundControls.MaxRangeSlider = AddSlider(aimCard, "Max Range", 100, 3000, 1000, 50, function(val)
        PlayerAimbotModule.setMaxRange(val)
    end)
    BoundControls.FOVRadiusSlider = AddSlider(aimCard, "FOV Radius", 20, 600, 100, 5, function(val)
        FOVModule.setRadius(val)
    end)
    BoundControls.PredictionSlider = AddSlider(aimCard, "Prediction Amount", 0, 0.35, 0.12, 0.01, function(val)
        PlayerAimbotModule.setPrediction(nil, val)
    end)
end)

-- 3. PVP TAB
local PvPPage = Pages["PvP"]
pcall(function()
    local combatCard = CreateCard(PvPPage, "Fast Attack")
    AddToggle(combatCard, "Fast Attack", "Rapid melee, sword, and fruit attack bursts", false, function(state)
        if state then FastAttackEngine.enable() else FastAttackEngine.disable() end
    end)
    AddSlider(combatCard, "Fast Attack Delay (ms)", 20, 250, 45, 5, function(val)
        FastAttackEngine.Cooldown = val / 1000
    end)
    AddSlider(combatCard, "Fast Attack Range", 15, 150, 65, 5, function(val)
        FastAttackEngine.Range = val
    end)
end)

-- 4. MACRO TAB
local MacroPage = Pages["Macro"]
pcall(function()
    local mCard = CreateCard(MacroPage, "Macro")
    local lbl = Instance.new("TextLabel", mCard)
    lbl.Size = UDim2.new(1, 0, 0, 22)
    lbl.BackgroundTransparency = 1
    lbl.Text = "Macro module ready."
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 9
    lbl.TextColor3 = Color3.fromRGB(180, 178, 205)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
end)

-- 5. SORU TAB
local SoruPage = Pages["Soru"]
pcall(function()
    local soruCard = CreateCard(SoruPage, "Soru & Flashstep")
    AddToggle(soruCard, "Infinite Soru", "Keep FlashstepCooldown at 1 for rapid dashes", false, function(state)
        SoruController.setInfinite(state)
        Notify("Soru", "Infinite Soru: " .. (state and "Enabled" or "Disabled"))
    end)
    AddToggle(soruCard, "Soru Aimbot", "Aim mouse target toward players during Soru", false, function(state)
        SoruController.setAimbot(state)
        Notify("Soru", "Soru Aimbot: " .. (state and "Enabled" or "Disabled"))
    end)
    BoundControls.SoruTargetModeChoice = AddChoice(soruCard, "Target Mode", { "Nearest Player", "Selected Player" }, 1, function(val)
        SoruController.TargetMode = val
    end)
    BoundControls.SoruMaxDistSlider = AddSlider(soruCard, "Max Distance", 100, 3000, 2000, 50, function(val)
        SoruController.MaxDistance = val
    end)
    BoundControls.SoruSelectedPlayerInput = AddInput(soruCard, "Selected Player Name", "Exact username (optional)", "", function(val)
        local trimmed = val:gsub("^%s+", ""):gsub("%s+$", "")
        SoruController.SelectedPlayer = (#trimmed > 0) and trimmed or nil
    end)

    local comboCard = CreateCard(SoruPage, "Auto Skill Combo")
    AddToggle(comboCard, "Auto Skill Combo", "Trigger weapon skill on flashstep animation or R key", false, function(state)
        SoruController.setSkillCombo(state)
        Notify("Soru", "Auto Skill Combo: " .. (state and "Enabled" or "Disabled"))
    end)
    BoundControls.SoruWeaponChoice = AddChoice(comboCard, "Combo Weapon", { "Fruit", "Melee", "Sword", "Gun" }, 1, function(val)
        SoruController.SkillWeapon = val
    end)
    BoundControls.SoruKeyChoice = AddChoice(comboCard, "Combo Skill Key", { "Z", "X", "C", "V", "F" }, 1, function(val)
        SoruController.SkillKey = val
    end)
    BoundControls.SoruDelaySlider = AddSlider(comboCard, "Combo Delay (ms)", 50, 1000, 250, 25, function(val)
        SoruController.SkillDelay = val / 1000
    end)
end)

-- 6. VISUALS TAB
local ESPPage = Pages["Esp"]
pcall(function()
    local espCard = CreateCard(ESPPage, "PvP ESP")
    AddToggle(espCard, "PvP ESP", "Toggle player visuals (boxes, billboards, chams)", false, function(state)
        if state then ESPModule.enable() else ESPModule.disable() end
    end)
    AddChoice(espCard, "ESP Style", { "2D Boxes", "Overhead Billboard" }, 1, function(val)
        ESPModule.Style = val
    end)
    AddToggle(espCard, "ESP Boxes", "Show 2D bounding box around players", true, function(state)
        ESPModule.Boxes = state
    end)
    AddToggle(espCard, "ESP Health", "Show dynamic health bar or HP percentage", true, function(state)
        ESPModule.Health = state
    end)
    AddToggle(espCard, "ESP Names & Level", "Display player name and level tag", true, function(state)
        ESPModule.Names = state
        ESPModule.Level = state
    end)
    AddToggle(espCard, "ESP Info (Dist/Fruit/Bounty)", "Show distance, fruit, tool, and bounty info", true, function(state)
        ESPModule.Distance = state
        ESPModule.Fruit = state
        ESPModule.Bounty = state
        ESPModule.Tool = state
    end)
    AddToggle(espCard, "ESP Chams", "Highlight player characters through walls", false, function(state)
        ESPModule.Chams = state
    end)
    AddToggle(espCard, "ESP Tracers", "Draw 2D lines from bottom screen to players", false, function(state)
        ESPModule.Tracers = state
    end)

    local vCard = CreateCard(ESPPage, "Aimbot Visuals")
    AddToggle(vCard, "Show FOV Circle", "Display aim boundary circle when Aim Mode is FOV", false, function(state)
        if state then FOVModule.enable() else FOVModule.disable() end
    end)
    AddToggle(vCard, "Show Target Tracers", "Draw 3D beam & 2D snapline to active target", false, function(state)
        if state then TracersModule.enable() else TracersModule.disable() end
    end)
end)

-- 7. CLIENT TWEAKS & SERVER TAB
local ConfigPage = Pages["Config"]
pcall(function()
    local tweaksCard = CreateCard(ConfigPage, "Client Tweaks & FFlags")
    AddToggle(tweaksCard, "FFlags 1 Boost", "120 FPS cap, smooth plastic, atmosphere & debris boost", false, function(state)
        ClientTweaks.SetFFlags1(state)
        Notify("Client Tweaks", "FFlags 1 Boost: " .. (state and "Enabled" or "Restored"))
    end)
    AddToggle(tweaksCard, "No Animations", "Stop movement anims while preserving attack anims", false, function(state)
        ClientTweaks.SetNoAnimations(state)
        Notify("Client Tweaks", "No Animations: " .. (state and "Enabled" or "Disabled"))
    end)
    AddButton(tweaksCard, "Reset All Client Tweaks", function()
        ClientTweaks.ResetAll()
        Notify("Client Tweaks", "All tweaks and FFlags restored")
    end)

    local serverCard = CreateCard(ConfigPage, "Server")
    AddButton(serverCard, "Copy Server JobId", function()
        pcall(function()
            if setclipboard then
                setclipboard(tostring(game.JobId))
                Notify("Server", "Copied JobId to clipboard!")
            end
        end)
    end)
    AddButton(serverCard, "Rejoin Current Server", function()
        RejoinServer()
    end)
end)

-- 8. AUTO SAVE TAB
local AutoSavePage = Pages["AutoSave"]
pcall(function()
    local saveCard = CreateCard(AutoSavePage, "Auto Save Settings")
    AddToggle(saveCard, "Auto Save Enabled", "Automatically save settings when values change", AutoSaveState.Enabled, function(state)
        AutoSaveState.Enabled = (state == true)
        if AutoSaveState.Enabled then
            SaveConfigNow(true)
            Notify("Auto Save", "Auto Save enabled")
        else
            Notify("Auto Save", "Auto Save paused")
        end
    end)
    AddToggle(saveCard, "Auto Load on Start", "Restore saved settings when script starts", AutoSaveState.LoadOnStart, function(state)
        AutoSaveState.LoadOnStart = (state == true)
    end)
    AddToggle(saveCard, "Save Theme & Wallpaper", "Include theme, font, wallpaper & motion settings", AutoSaveState.SaveVisuals, function(state)
        AutoSaveState.SaveVisuals = (state == true)
    end)
    AddToggle(saveCard, "Save Aim & Soru Settings", "Include aimbot, gun/fruit M1 & soru options", AutoSaveState.SaveCombatSoru, function(state)
        AutoSaveState.SaveCombatSoru = (state == true)
    end)

    local actionsCard = CreateCard(AutoSavePage, "Config Actions")
    AddButton(actionsCard, "Save Config Now", function()
        SaveConfigNow(false)
    end)
    AddButton(actionsCard, "Load Saved Config", function()
        if LoadConfigNow then
            local ok = LoadConfigNow()
            Notify("Auto Save", ok and "Saved config loaded" or "No saved config found")
        end
    end)
    AddButton(actionsCard, "Clear Saved Config", function()
        if ClearConfigNow then
            ClearConfigNow()
            Notify("Auto Save", "Saved configuration cleared")
        end
    end)

    local statusRow = Instance.new("Frame", actionsCard)
    statusRow.LayoutOrder = (CardElementCounters[actionsCard] or 0) + 1
    statusRow.Size = UDim2.new(1, 0, 0, 24)
    statusRow.BackgroundColor3 = Color3.fromRGB(20, 20, 34)
    statusRow.BackgroundTransparency = 0.52
    Instance.new("UICorner", statusRow).CornerRadius = UDim.new(0, 8)
    CardElementCounters[actionsCard] = statusRow.LayoutOrder

    AutoSaveStatusLabel = Instance.new("TextLabel", statusRow)
    AutoSaveStatusLabel.Size = UDim2.new(1, -12, 1, 0)
    AutoSaveStatusLabel.Position = UDim2.fromOffset(6, 0)
    AutoSaveStatusLabel.BackgroundTransparency = 1
    AutoSaveStatusLabel.Text = AutoSaveState.LastSavedText
    AutoSaveStatusLabel.Font = Enum.Font.GothamBold
    AutoSaveStatusLabel.TextSize = 8.5
    AutoSaveStatusLabel.TextColor3 = CurrentAccent
    AutoSaveStatusLabel.TextXAlignment = Enum.TextXAlignment.Left
    RegisterThemeText(AutoSaveStatusLabel)
    UpdateCardGeometry(actionsCard)
end)

-- 9. THEMES & LIVE WALLPAPERS TAB
local ThemesPage = Pages["Themes"]
pcall(function()
    local themeCard = CreateCard(ThemesPage, "Themes")
    local tGrid = Instance.new("Frame", themeCard)
    tGrid.Size = UDim2.new(1, 0, 0, 60)
    tGrid.BackgroundTransparency = 1
    tGrid.ZIndex = 11
    local tgLayout = Instance.new("UIGridLayout", tGrid)
    tgLayout.CellSize = UDim2.fromOffset(62, 26)
    tgLayout.CellPadding = UDim2.fromOffset(5, 4)
    tgLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        tGrid.Size = UDim2.new(1, 0, 0, math.max(tgLayout.AbsoluteContentSize.Y, 60))
        UpdateCardGeometry(themeCard)
    end)

    for _, name in ipairs(THEME_ORDER) do
        local col = THEMES[name]
        local tBtn = Instance.new("TextButton", tGrid)
        tBtn.BackgroundColor3 = col
        tBtn.Text = name
        tBtn.TextColor3 = (name == "White") and Color3.fromRGB(0, 0, 0) or Color3.fromRGB(255, 255, 255)
        tBtn.Font = Enum.Font.GothamBold
        tBtn.TextSize = 7.5
        tBtn.ZIndex = 12
        Instance.new("UICorner", tBtn).CornerRadius = UDim.new(0, 6)
        local btnStr = Instance.new("UIStroke", tBtn)
        btnStr.Color = (name == CurrentThemeName) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(40, 35, 55)
        btnStr.Thickness = (name == CurrentThemeName) and 1.5 or 0.8
        ThemeButtons[name] = tBtn
        ConnectButton(tBtn, function()
            ApplyTheme(name)
            for btnName, b in pairs(ThemeButtons) do
                local s = b:FindFirstChildOfClass("UIStroke")
                if s then
                    s.Color = (btnName == name) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(40, 35, 55)
                    s.Thickness = (btnName == name) and 1.5 or 0.8
                end
            end
            Notify("Theme", "Theme updated to " .. name)
        end)
    end
    UpdateThemeColors()
    UpdateCardGeometry(themeCard)

    local liveCard = CreateCard(ThemesPage, "Live Wallpaper Motion")
    local themeMotionChoice = AddChoice(liveCard, "Motion Mode", { "Drift", "Pulse", "Cyber Grid", "Static" }, 1, function(val)
        LiveWallpaperMode = val
    end)
    BoundControls.ThemeMotionChoice = themeMotionChoice
    BoundControls.MotionSpeedSlider = AddSlider(liveCard, "Motion Speed", 0.2, 3.0, 1.0, 0.1, function(val)
        LiveWallpaperSpeed = val
    end)

    local wpCustomCard = CreateCard(ThemesPage, "Custom Wallpaper")
    local customInput = AddInput(wpCustomCard, "Roblox Asset ID", "e.g. 103674761222554 or rbxassetid://...", "", function(val)
        ApplyCustomWallpaper(val)
    end)

    local btnRow = Instance.new("Frame", wpCustomCard)
    btnRow.Size = UDim2.new(1, 0, 0, 28)
    btnRow.BackgroundTransparency = 1
    btnRow.ZIndex = 11
    local bLayout = Instance.new("UIGridLayout", btnRow)
    bLayout.CellSize = UDim2.new(0.5, -4, 1, 0)
    bLayout.CellPadding = UDim2.fromOffset(8, 0)

    local applyBtn = Instance.new("TextButton", btnRow)
    applyBtn.BackgroundColor3 = Color3.fromRGB(26, 24, 42)
    applyBtn.BackgroundTransparency = 0.35
    applyBtn.Text = "Apply Wallpaper"
    applyBtn.Font = Enum.Font.GothamBold
    applyBtn.TextSize = 8.5
    applyBtn.TextColor3 = CurrentAccent
    applyBtn.ZIndex = 12
    RegisterThemeText(applyBtn)
    Instance.new("UICorner", applyBtn).CornerRadius = UDim.new(0, 7)
    ConnectButton(applyBtn, function() ApplyCustomWallpaper(customInput.GetText()) end)

    local clearBtn = Instance.new("TextButton", btnRow)
    clearBtn.BackgroundColor3 = Color3.fromRGB(26, 24, 42)
    clearBtn.BackgroundTransparency = 0.35
    clearBtn.Text = "Clear / Dark Glass"
    clearBtn.Font = Enum.Font.GothamBold
    clearBtn.TextSize = 8.5
    clearBtn.TextColor3 = Color3.fromRGB(205, 202, 224)
    clearBtn.ZIndex = 12
    Instance.new("UICorner", clearBtn).CornerRadius = UDim.new(0, 7)
    ConnectButton(clearBtn, function() ApplyCustomWallpaper("none") end)
    UpdateCardGeometry(wpCustomCard)

    local vfxCard = CreateCard(ThemesPage, "Interface Effects")
    AddToggle(vfxCard, "Neon Rain Layer", "Toggle animated falling rain streaks", RainEnabled, function(state)
        RainEnabled = state
        if RainEnabled and Main.Visible then StartRainAnimation() else StopRainAnimation() end
    end)
    AddSlider(vfxCard, "Raindrop Density", 4, 30, MaxRainDrops, 2, function(val)
        MaxRainDrops = val
        if RainEnabled and Main.Visible then
            StopRainAnimation()
            StartRainAnimation()
        end
    end)
    AddChoice(vfxCard, "Glass Transparency", { "Subtle (42%)", "Balanced (55%)", "Crystal (72%)" }, 2, function(_, index)
        local transparency = ({ 0.42, 0.55, 0.72 })[index]
        for _, frame in ipairs(GlassFrames) do
            if frame and frame.Parent then frame.BackgroundTransparency = transparency end
        end
    end)
    BoundControls.FontChoice = AddChoice(vfxCard, "Typography Font", FONT_ORDER, 1, function(val)
        ApplyFont(val)
    end)
    AddChoice(vfxCard, "Interface Scale", { "Compact (80%)", "Standard (100%)", "Large (120%)" }, 2, function(_, index)
        MainScale.Scale = ({ 0.8, 1, 1.2 })[index]
    end)

    local resetCard = CreateCard(ThemesPage, "Theme Reset")
    AddButton(resetCard, "Reset All Settings to Defaults", function()
        ApplyFont("Gotham")
        SetWallpaper(1)
        LiveWallpaperMode = "Drift"
        LiveWallpaperSpeed = 1.0
        UpdateMobileScale()
        MaxRainDrops = 14
        RainEnabled = true
        RainbowSpeed = 0.4
        ResetTheme()
        for _, frame in ipairs(GlassFrames) do
            if frame and frame.Parent then frame.BackgroundTransparency = 0.55 end
        end
        Notify(APP_TITLE, "All UI settings reset to defaults")
    end)
end)

LoadConfigNow = function()
    local raw = nil
    if exIsFile then
        local okF, exists = pcall(exIsFile, CONFIG_FILE_PATH)
        if okF and exists and (readfile or read_file) then
            local rf = readfile or read_file
            pcall(function() raw = rf(CONFIG_FILE_PATH) end)
        end
    end
    if not raw and getgenv then
        pcall(function() raw = getgenv()._MMHub_SavedConfig end)
    end
    if type(raw) ~= "string" or #raw < 2 then return false end

    local okDecode, data = pcall(function() return HttpService:JSONDecode(raw) end)
    if not okDecode or type(data) ~= "table" then return false end

    suspendSave = true
    pcall(function()
        if type(data.AutoSave) == "table" then
            if type(data.AutoSave.Enabled) == "boolean" then AutoSaveState.Enabled = data.AutoSave.Enabled end
            if type(data.AutoSave.LoadOnStart) == "boolean" then AutoSaveState.LoadOnStart = data.AutoSave.LoadOnStart end
            if type(data.AutoSave.SaveVisuals) == "boolean" then AutoSaveState.SaveVisuals = data.AutoSave.SaveVisuals end
            if type(data.AutoSave.SaveCombatSoru) == "boolean" then AutoSaveState.SaveCombatSoru = data.AutoSave.SaveCombatSoru end
        end

        if type(data.Visuals) == "table" then
            if type(data.Visuals.Theme) == "string" and THEMES[data.Visuals.Theme] then
                ApplyTheme(data.Visuals.Theme)
            end
            if type(data.Visuals.Font) == "string" then
                ApplyFont(data.Visuals.Font)
                if BoundControls.FontChoice then BoundControls.FontChoice.SetValue(data.Visuals.Font, false) end
            end
            if type(data.Visuals.WallpaperIdx) == "number" then
                SetWallpaper(data.Visuals.WallpaperIdx)
            end
            if type(data.Visuals.MotionMode) == "string" then
                LiveWallpaperMode = data.Visuals.MotionMode
                if BoundControls.MotionChoice then BoundControls.MotionChoice.SetValue(LiveWallpaperMode, false) end
                if BoundControls.ThemeMotionChoice then BoundControls.ThemeMotionChoice.SetValue(LiveWallpaperMode, false) end
            end
            if type(data.Visuals.MotionSpeed) == "number" then
                LiveWallpaperSpeed = data.Visuals.MotionSpeed
                if BoundControls.MotionSpeedSlider then BoundControls.MotionSpeedSlider.SetValue(LiveWallpaperSpeed) end
            end
        end

        if type(data.CombatSoru) == "table" then
            local cs = data.CombatSoru
            if type(cs.AimMode) == "string" then
                PlayerAimbotModule.setAimMode(cs.AimMode)
                if BoundControls.AimModeChoice then BoundControls.AimModeChoice.SetValue(cs.AimMode, false) end
            end
            if type(cs.Priority) == "string" then
                PlayerAimbotModule.setPriority(cs.Priority)
                if BoundControls.PriorityChoice then BoundControls.PriorityChoice.SetValue(cs.Priority, false) end
            end
            if type(cs.Hitbox) == "string" then
                PlayerAimbotModule.setHitbox(cs.Hitbox)
                if BoundControls.HitboxChoice then BoundControls.HitboxChoice.SetValue(cs.Hitbox, false) end
            end
            if type(cs.MaxRange) == "number" then
                PlayerAimbotModule.setMaxRange(cs.MaxRange)
                if BoundControls.MaxRangeSlider then BoundControls.MaxRangeSlider.SetValue(cs.MaxRange) end
            end
            if type(cs.PredictionAmount) == "number" then
                PlayerAimbotModule.setPrediction(cs.Prediction ~= false, cs.PredictionAmount)
                if BoundControls.PredictionSlider then BoundControls.PredictionSlider.SetValue(cs.PredictionAmount) end
            end
            if type(cs.TeamCheck) == "boolean" then
                PlayerAimbotModule.setTeamCheck(cs.TeamCheck)
            end
            if type(cs.StickTime) == "number" then
                AimbotCore.TargetStickTime = cs.StickTime
                if BoundControls.StickTimeSlider then BoundControls.StickTimeSlider.SetValue(cs.StickTime) end
            end
            if type(cs.LockNPCWhenActive) == "boolean" then
                AimbotCore.LockNPCWhenActive = cs.LockNPCWhenActive
            end
            if type(cs.FruitM1AimEnabled) == "boolean" then
                AimbotCore.FruitM1AimEnabled = cs.FruitM1AimEnabled
                if BoundControls.FruitM1AimToggle then BoundControls.FruitM1AimToggle.Set(cs.FruitM1AimEnabled, false) end
            end
            if type(cs.SoruTargetMode) == "string" then
                SoruController.TargetMode = cs.SoruTargetMode
                if BoundControls.SoruTargetModeChoice then BoundControls.SoruTargetModeChoice.SetValue(cs.SoruTargetMode, false) end
            end
            if cs.SoruSelectedPlayer ~= nil then
                SoruController.SelectedPlayer = cs.SoruSelectedPlayer
                if BoundControls.SoruSelectedPlayerInput then BoundControls.SoruSelectedPlayerInput.SetText(tostring(cs.SoruSelectedPlayer), false) end
            end
            if type(cs.SoruMaxDistance) == "number" then
                SoruController.MaxDistance = cs.SoruMaxDistance
                if BoundControls.SoruMaxDistSlider then BoundControls.SoruMaxDistSlider.SetValue(cs.SoruMaxDistance) end
            end
            if type(cs.SoruWeapon) == "string" then
                SoruController.SkillWeapon = cs.SoruWeapon
                if BoundControls.SoruWeaponChoice then BoundControls.SoruWeaponChoice.SetValue(cs.SoruWeapon, false) end
            end
            if type(cs.SoruKey) == "string" then
                SoruController.SkillKey = cs.SoruKey
                if BoundControls.SoruKeyChoice then BoundControls.SoruKeyChoice.SetValue(cs.SoruKey, false) end
            end
            if type(cs.SoruDelay) == "number" then
                SoruController.SkillDelay = cs.SoruDelay
                if BoundControls.SoruDelaySlider then BoundControls.SoruDelaySlider.SetValue(math.floor(cs.SoruDelay * 1000)) end
            end
        end
    end)
    suspendSave = false
    setAutoSaveStatus("Last Save: Loaded")
    return true
end

ClearConfigNow = function()
    pcall(function()
        if getgenv then getgenv()._MMHub_SavedConfig = nil end
        if exIsFile and (delfile or del_file) then
            local okF, exists = pcall(exIsFile, CONFIG_FILE_PATH)
            if okF and exists then
                local df = delfile or del_file
                pcall(df, CONFIG_FILE_PATH)
            end
        end
    end)
    setAutoSaveStatus("Last Save: Cleared")
end

-- ============================================================
-- INITIALIZATION
-- ============================================================
SelectTabById("Home")
pcall(function()
    if AutoSaveState.LoadOnStart then
        LoadConfigNow()
    end
end)
uiReadyToOpen = true
triggerUIOpen()

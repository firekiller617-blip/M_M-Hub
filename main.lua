local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local VirtualInputManager = pcall(function() return game:GetService("VirtualInputManager") end) and game:GetService("VirtualInputManager") or nil

local APP_TITLE = "M_M Hub"
local APP_VERSION = "v1.2"
local APP_AUTHOR = "M_M"
local DEFAULT_WALLPAPER_ID = "rbxassetid://103674761222554"
local DEFAULT_LOGO_ID = "rbxassetid://133155251609559"

local lp = Players.LocalPlayer
local camera = Workspace.CurrentCamera
local ScreenGui

local parentGui = nil
pcall(function() if gethui then parentGui = gethui() end end)
if not parentGui then pcall(function() parentGui = CoreGui end) end
if not parentGui and lp then pcall(function() parentGui = lp:WaitForChild("PlayerGui", 5) end) end

pcall(function()
    local target = parentGui or (lp and lp:FindFirstChild("PlayerGui"))
    if target then
        for _, old in ipairs(target:GetChildren()) do
            if old.Name:find("MMHub_") or old.Name:find("DarlingX") then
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

trackConn(Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    if Workspace.CurrentCamera then
        camera = Workspace.CurrentCamera
    end
end))

local function ConnectButton(button, callback)
    if not button then return end
    pcall(function()
        button.Active = true
        button.Selectable = true
    end)

    local lastActivation = 0
    local function activate()
        local now = os.clock()
        if now - lastActivation < 0.2 then return end
        lastActivation = now
        if callback then
            task.spawn(function()
                local ok, err = pcall(callback)
                if not ok then
                    warn("[M_M Hub] Button callback error: " .. tostring(err))
                end
            end)
        end
    end

    pcall(function() button.Activated:Connect(activate) end)
    pcall(function() button.MouseButton1Click:Connect(activate) end)
    pcall(function() button.TouchTap:Connect(activate) end)

    local touchStartPos = nil
    local touchStartTime = 0
    pcall(function()
        button.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
                touchStartPos = input.Position
                touchStartTime = os.clock()
            end
        end)
        button.InputEnded:Connect(function(input)
            if (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) and touchStartPos then
                local dt = os.clock() - touchStartTime
                local dist = (input.Position - touchStartPos).Magnitude
                touchStartPos = nil
                if dt < 0.35 and dist < 14 then
                    activate()
                end
            end
        end)
    end)
end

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

local CurrentThemeName = "Purple"
local CurrentAccent = THEMES.Purple
local IsRainbowTheme = false
local RainbowSpeed = 0.4

local ThemeStrokes = {}
local ThemeTexts = {}
local ThemeButtons = {}
local ThemeFills = {}
local ActiveToggles = {}
local ToggleControls = {}
local refreshESP = nil

local function SetActiveToggle(toggle, active)
    if not toggle then return end
    if active then
        ActiveToggles[toggle] = true
        toggle.BackgroundColor3 = CurrentAccent
    else
        ActiveToggles[toggle] = nil
        toggle.BackgroundColor3 = Color3.fromRGB(32, 28, 44)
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
    if refreshESP then
        pcall(refreshESP)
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

local function ApplyTheme(name)
    if not THEMES[name] then return end
    CurrentThemeName = name
    IsRainbowTheme = (name == "Rainbow")
    if not IsRainbowTheme then
        CurrentAccent = THEMES[name]
        UpdateThemeColors()
    end
end

local function ResetTheme()
    ApplyTheme("Purple")
end

trackConn(RunService.Heartbeat:Connect(function()
    if not IsScriptRunning then return end
    if IsRainbowTheme then
        local hue = (os.clock() * RainbowSpeed) % 1
        CurrentAccent = Color3.fromHSV(hue, 0.85, 1)
        UpdateThemeColors()
    end
end))

local exGetCustomAsset = getcustomasset or getsynasset or (syn and syn.get_custom_asset)
local exIsFile = isfile or is_file or (syn and syn.isfile)

local function ResolveCustomAsset(relativePath, fallbackAssetId)
    if not exGetCustomAsset or not exIsFile or not relativePath or relativePath == "" then
        return fallbackAssetId
    end
    local candidates = { relativePath, "MMHub/" .. relativePath, relativePath:gsub(".+/", "") }
    for _, path in ipairs(candidates) do
        local okCheck, exists = pcall(exIsFile, path)
        if okCheck and exists then
            local okAsset, asset = pcall(exGetCustomAsset, path)
            if okAsset and type(asset) == "string" and #asset > 0 then
                return asset
            end
        end
    end
    return fallbackAssetId
end

local function GetLogoAsset()
    return ResolveCustomAsset("assets/darling_logo.png", DEFAULT_LOGO_ID)
end

_G.MMHub = {
    Settings = {
        Aim = {
            PlayerSilentAim = true,
            NPCSilentAim = true,
            LockPlayer = false,
            Priority = "Nearest",
            Mode = "360",
            TargetPart = "HumanoidRootPart",
            MaxRange = 1000,
            Prediction = true,
            PredictionAmount = 0.12,
            FOVEnabled = false,
            FOVRadius = 120,
            FOVMode = "Center",
            TracersEnabled = false
        },
        Combat = {
            AutoBusoHaki = false,
            AutoObservation = false,
            AutoObservationDodge = true,
            FastAttack = false,
            FastAttackDelay = 0.12,
            Camlock = false,
            CamlockSmoothness = 0.35
        },
        Mobility = {
            WalkSpeedEnabled = false,
            WalkSpeed = 16,
            InfJump = false,
            Noclip = false,
            WalkOnWater = false,
            SoruDistance = 1
        },
        ESP = {
            Enabled = false,
            NPCs = false
        }
    }
}
_G.DarlingX = _G.MMHub
_G.DarlingHub = _G.MMHub

local function getRoot(char)
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart")
        or char.PrimaryPart
        or char:FindFirstChild("UpperTorso")
        or char:FindFirstChild("Torso")
        or char:FindFirstChild("Head")
end

local function isEnemyPlayer(plr)
    if not plr or plr == lp then return false end
    if lp and lp.Team and plr.Team and lp.Team == plr.Team then return false end
    local char = plr.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    return char ~= nil and hum ~= nil and hum.Health > 0 and getRoot(char) ~= nil
end

local function isValidNPCModel(model)
    if not model or not model:IsA("Model") then return false end
    if Players:GetPlayerFromCharacter(model) then return false end
    if lp and model == lp.Character then return false end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    local root = getRoot(model)
    return root ~= nil
end

local CachedNPCModels = {}
local LastNPCCacheTime = 0

local function getCachedNPCs()
    local now = os.clock()
    if now - LastNPCCacheTime < 1.5 and #CachedNPCModels > 0 then
        local valid = {}
        for _, m in ipairs(CachedNPCModels) do
            if m and m.Parent and isValidNPCModel(m) then
                table.insert(valid, m)
            end
        end
        if #valid > 0 then
            CachedNPCModels = valid
            return CachedNPCModels
        end
    end

    LastNPCCacheTime = now
    local found = {}
    local enemiesFolder = Workspace:FindFirstChild("Enemies")
    local searchRoots = enemiesFolder and { enemiesFolder } or { Workspace }

    for _, rootContainer in ipairs(searchRoots) do
        for _, obj in ipairs(rootContainer:GetDescendants()) do
            if obj:IsA("Humanoid") and obj.Health > 0 then
                local model = obj.Parent
                if model and isValidNPCModel(model) then
                    table.insert(found, model)
                end
            end
        end
    end

    CachedNPCModels = found
    return CachedNPCModels
end

local LockedPlayerTarget = nil

local function collectCandidateModels(includePlayers, includeNPCs)
    local candidates = {}
    if includePlayers then
        for _, plr in ipairs(Players:GetPlayers()) do
            if isEnemyPlayer(plr) then
                table.insert(candidates, { model = plr.Character, player = plr })
            end
        end
    end
    if includeNPCs then
        for _, model in ipairs(getCachedNPCs()) do
            table.insert(candidates, { model = model, player = nil })
        end
    end
    return candidates
end

local function getBestTarget(maxDist, priority, aimMode, fovRadius, includePlayers, includeNPCs)
    maxDist = maxDist or 1000
    priority = priority or "Nearest"
    aimMode = aimMode or "360"
    fovRadius = fovRadius or 120
    if includePlayers == nil then includePlayers = _G.MMHub.Settings.Aim.PlayerSilentAim end
    if includeNPCs == nil then includeNPCs = _G.MMHub.Settings.Aim.NPCSilentAim end

    if not includePlayers and not includeNPCs then
        return nil
    end

    if _G.MMHub.Settings.Aim.LockPlayer and includePlayers then
        if LockedPlayerTarget and isEnemyPlayer(LockedPlayerTarget) then
            local root = getRoot(LockedPlayerTarget.Character)
            local myRoot = getRoot(lp and lp.Character)
            if root and myRoot and (root.Position - myRoot.Position).Magnitude <= maxDist then
                return LockedPlayerTarget.Character
            end
        end
        LockedPlayerTarget = nil
    end

    local myChar = lp and lp.Character
    local myRoot = getRoot(myChar)
    local originPos = (myRoot and myRoot.Position) or (camera and camera.CFrame.Position)
    if not originPos then return nil end

    local centerScreen = camera and Vector2.new(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5) or Vector2.new(500, 300)
    if _G.MMHub.Settings.Aim.FOVMode == "Mouse" then
        centerScreen = UserInputService:GetMouseLocation()
    end

    local bestChar = nil
    local bestScore = math.huge
    local candidates = collectCandidateModels(includePlayers, includeNPCs)

    for _, entry in ipairs(candidates) do
        local char = entry.model
        local root = getRoot(char)
        local hum = char:FindFirstChildOfClass("Humanoid")
        if root and hum and hum.Health > 0 then
            local dist = (root.Position - originPos).Magnitude
            if dist <= maxDist then
                local passesMode = true
                if camera then
                    local screenPos, onScreen = camera:WorldToViewportPoint(root.Position)
                    if aimMode == "FOV" then
                        if not onScreen or screenPos.Z <= 0 then
                            passesMode = false
                        else
                            local sDist = (Vector2.new(screenPos.X, screenPos.Y) - centerScreen).Magnitude
                            if sDist > fovRadius then passesMode = false end
                        end
                    elseif aimMode == "180" then
                        if screenPos.Z <= 0 then
                            passesMode = false
                        end
                    end
                end

                if passesMode then
                    local score = dist
                    if priority == "Low HP" then
                        score = hum.Health
                    elseif priority == "Looking At Me" then
                        local dirFromEnemy = (originPos - root.Position).Unit
                        score = 1 - root.CFrame.LookVector:Dot(dirFromEnemy)
                    end

                    if score < bestScore then
                        bestScore = score
                        bestChar = char
                        if entry.player and _G.MMHub.Settings.Aim.LockPlayer then
                            LockedPlayerTarget = entry.player
                        end
                    end
                end
            end
        end
    end

    return bestChar
end

local function getPredictedPosition(targetModel)
    local partName = _G.MMHub.Settings.Aim.TargetPart or "HumanoidRootPart"
    local part = targetModel and (targetModel:FindFirstChild(partName) or getRoot(targetModel))
    if not part then return nil end
    local pos = part.Position
    if _G.MMHub.Settings.Aim.Prediction then
        local vel = part.AssemblyLinearVelocity or Vector3.zero
        local amt = _G.MMHub.Settings.Aim.PredictionAmount or 0.12
        pos = pos + (vel * amt)
    end
    return pos
end

_G.MMHub.GetTarget = function()
    local model = getBestTarget(
        _G.MMHub.Settings.Aim.MaxRange,
        _G.MMHub.Settings.Aim.Priority,
        _G.MMHub.Settings.Aim.Mode,
        _G.MMHub.Settings.Aim.FOVRadius,
        _G.MMHub.Settings.Aim.PlayerSilentAim,
        _G.MMHub.Settings.Aim.NPCSilentAim
    )
    return model, model and getPredictedPosition(model) or nil
end

local WALLPAPERS = {
    { name = "Clean Dark Glass (Default)", file = nil, id = "" },
    { name = "Ashen One", file = nil, id = DEFAULT_WALLPAPER_ID },
    { name = "2000s Hacker Room", file = "hacker_room.jpg", id = DEFAULT_WALLPAPER_ID },
    { name = "Lycoris Monochrome", file = "lycoris_monochrome.jpg", id = "rbxassetid://129497751007547" },
    { name = "Cyan Neko", file = "cyan_neko.jpg", id = "rbxassetid://122087867919987" },
}
local currentBgIdx = 1

ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MMHub_UI"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 10000
ScreenGui.IgnoreGuiInset = true
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function()
    if syn and syn.protect_gui then syn.protect_gui(ScreenGui) end
    ScreenGui.Parent = parentGui
end)

local ToastContainer = Instance.new("Frame", ScreenGui)
ToastContainer.Name = "ToastContainer"
ToastContainer.Size = UDim2.new(0, 225, 1, -40)
ToastContainer.Position = UDim2.new(1, -240, 0, 20)
ToastContainer.BackgroundTransparency = 1
ToastContainer.ZIndex = 500
Instance.new("UIListLayout", ToastContainer).VerticalAlignment = Enum.VerticalAlignment.Bottom

local activeToast = nil
local activeToastTimer = nil
local function Notify(titleText, msgText, duration)
    duration = duration or 2.2
    if activeToastTimer then pcall(task.cancel, activeToastTimer); activeToastTimer = nil end
    if activeToast and activeToast.Parent then pcall(function() activeToast:Destroy() end); activeToast = nil end

    local toast = Instance.new("Frame", ToastContainer)
    toast.Size = UDim2.new(1, 0, 0, 46)
    toast.BackgroundColor3 = Color3.fromRGB(12, 10, 18)
    toast.BackgroundTransparency = 0.25
    Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 12)
    local stroke = Instance.new("UIStroke", toast)
    stroke.Color = CurrentAccent
    stroke.Thickness = 1
    stroke.Transparency = 0.4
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
    mLbl.Position = UDim2.new(0, 12, 0, 23)
    mLbl.BackgroundTransparency = 1
    mLbl.Text = msgText
    mLbl.Font = Enum.Font.Gotham
    mLbl.TextSize = 9.5
    mLbl.TextColor3 = Color3.fromRGB(185, 180, 200)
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

local FOVCircleFrame = Instance.new("Frame", ScreenGui)
FOVCircleFrame.Name = "MMHub_FOVCircle"
FOVCircleFrame.AnchorPoint = Vector2.new(0.5, 0.5)
FOVCircleFrame.Size = UDim2.new(0, 240, 0, 240)
FOVCircleFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
FOVCircleFrame.BackgroundTransparency = 1
FOVCircleFrame.Visible = false
FOVCircleFrame.Active = false
FOVCircleFrame.ZIndex = 20
Instance.new("UICorner", FOVCircleFrame).CornerRadius = UDim.new(1, 0)
local FOVStroke = Instance.new("UIStroke", FOVCircleFrame)
FOVStroke.Color = CurrentAccent
FOVStroke.Thickness = 2
FOVStroke.Transparency = 0.25
RegisterThemeStroke(FOVStroke)

local Tracer2DFrame = Instance.new("Frame", ScreenGui)
Tracer2DFrame.Name = "MMHub_Tracer2D"
Tracer2DFrame.AnchorPoint = Vector2.new(0.5, 0.5)
Tracer2DFrame.Size = UDim2.new(0, 0, 0, 2)
Tracer2DFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
Tracer2DFrame.BackgroundColor3 = CurrentAccent
Tracer2DFrame.BorderSizePixel = 0
Tracer2DFrame.Visible = false
Tracer2DFrame.Active = false
Tracer2DFrame.ZIndex = 19
RegisterThemeFill(Tracer2DFrame)

local FloatingOpen = Instance.new("ImageButton", ScreenGui)
FloatingOpen.Name = "FloatingOpen"
FloatingOpen.Size = UDim2.new(0, 44, 0, 44)
FloatingOpen.Position = UDim2.new(0, 15, 0.20, 0)
FloatingOpen.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
FloatingOpen.Image = GetLogoAsset()
FloatingOpen.ScaleType = Enum.ScaleType.Crop
FloatingOpen.AutoButtonColor = false
FloatingOpen.ZIndex = 100
FloatingOpen.Visible = false
Instance.new("UICorner", FloatingOpen).CornerRadius = UDim.new(0, 8)
local floatStroke = Instance.new("UIStroke", FloatingOpen)
floatStroke.Color = CurrentAccent
floatStroke.Thickness = 1.8
RegisterThemeStroke(floatStroke)

local Main = Instance.new("Frame", ScreenGui)
Main.Name = "MMHub_MainWindow"
Main.Size = UDim2.new(0, 440, 0, 300)
Main.Position = UDim2.new(0.5, -220, 0.5, -150)
Main.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
Main.BackgroundTransparency = 0.15
Main.BorderSizePixel = 0
Main.ClipsDescendants = true
Main.Active = true
Main.Visible = true
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 22)

local MainScale = Instance.new("UIScale", Main)
MainScale.Scale = 1

local function UpdateMobileScale()
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    MainScale.Scale = math.clamp(math.min((viewport.X - 24) / 440, (viewport.Y - 24) / 300), 0.65, 1)
end
UpdateMobileScale()
if camera then trackConn(camera:GetPropertyChangedSignal("ViewportSize"):Connect(UpdateMobileScale)) end

local MainStroke = Instance.new("UIStroke", Main)
MainStroke.Color = CurrentAccent
MainStroke.Thickness = 1.2
MainStroke.Transparency = 0.35
RegisterThemeStroke(MainStroke)

local WallpaperImage = Instance.new("ImageLabel", Main)
WallpaperImage.Name = "WallpaperImage"
WallpaperImage.Size = UDim2.new(1, 0, 1, 0)
WallpaperImage.BackgroundTransparency = 1
WallpaperImage.ImageTransparency = 1
WallpaperImage.Image = ""
WallpaperImage.ScaleType = Enum.ScaleType.Crop
WallpaperImage.Active = false
WallpaperImage.ZIndex = 0
Instance.new("UICorner", WallpaperImage).CornerRadius = UDim.new(0, 22)

local rainContainer = Instance.new("Frame", Main)
rainContainer.Name = "RainAnimationLayer"
rainContainer.Size = UDim2.new(1, 0, 1, 0)
rainContainer.BackgroundTransparency = 1
rainContainer.ClipsDescendants = true
rainContainer.Active = false
rainContainer.ZIndex = 2
Instance.new("UICorner", rainContainer).CornerRadius = UDim.new(0, 22)

local RainEnabled = true
local MaxRainDrops = 14
task.spawn(function()
    while IsScriptRunning do
        task.wait(0.08)
        if Main.Visible and RainEnabled and #rainContainer:GetChildren() < MaxRainDrops then
            pcall(function()
                local drop = Instance.new("Frame", rainContainer)
                drop.Size = UDim2.new(0, 2, 0, math.random(14, 24))
                drop.Position = UDim2.new(math.random(1, 99) / 100, 0, -0.15, 0)
                drop.BackgroundColor3 = CurrentAccent
                drop.BackgroundTransparency = math.random(2, 5) / 10
                drop.BorderSizePixel = 0
                drop.Active = false
                Instance.new("UICorner", drop).CornerRadius = UDim.new(1, 0)
                local tw = TweenService:Create(drop, TweenInfo.new(math.random(4, 8) / 10, Enum.EasingStyle.Linear), {
                    Position = UDim2.new(drop.Position.X.Scale - 0.05, 0, 1.15, 0),
                    BackgroundTransparency = 1
                })
                tw:Play()
                tw.Completed:Connect(function() pcall(function() drop:Destroy() end) end)
            end)
        end
    end
end)

local Header = Instance.new("Frame", Main)
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 42)
Header.BackgroundTransparency = 1
Header.ZIndex = 15

local LogoBadge = Instance.new("ImageLabel", Header)
LogoBadge.Size = UDim2.new(0, 24, 0, 24)
LogoBadge.Position = UDim2.new(0, 14, 0.5, -12)
LogoBadge.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
LogoBadge.Image = GetLogoAsset()
LogoBadge.ScaleType = Enum.ScaleType.Crop
LogoBadge.ZIndex = 16
Instance.new("UICorner", LogoBadge).CornerRadius = UDim.new(0, 6)
local lStroke = Instance.new("UIStroke", LogoBadge)
lStroke.Color = CurrentAccent
lStroke.Thickness = 1
RegisterThemeStroke(lStroke)

local Title = Instance.new("TextLabel", Header)
Title.Position = UDim2.new(0, 46, 0, 6)
Title.Size = UDim2.new(0, 200, 0, 16)
Title.BackgroundTransparency = 1
Title.Text = APP_TITLE .. "  •  " .. APP_VERSION
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.ZIndex = 16

local SubTitle = Instance.new("TextLabel", Header)
SubTitle.Position = UDim2.new(0, 46, 0, 22)
SubTitle.Size = UDim2.new(0, 160, 0, 12)
SubTitle.BackgroundTransparency = 1
SubTitle.Text = "by " .. APP_AUTHOR .. "  •  Combat Suite"
SubTitle.Font = Enum.Font.GothamMedium
SubTitle.TextSize = 8.5
SubTitle.TextColor3 = Color3.fromRGB(210, 205, 225)
SubTitle.TextXAlignment = Enum.TextXAlignment.Left
SubTitle.ZIndex = 16

local function createHeaderBtn(symbol, offsetRight, color, callback)
    local btn = Instance.new("TextButton", Header)
    btn.Size = UDim2.new(0, 24, 0, 24)
    btn.Position = UDim2.new(1, offsetRight, 0.5, -12)
    btn.BackgroundColor3 = Color3.fromRGB(15, 12, 22)
    btn.BackgroundTransparency = 0.5
    btn.Text = symbol
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.TextColor3 = color
    btn.AutoButtonColor = false
    btn.ZIndex = 16
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
    local str = Instance.new("UIStroke", btn)
    str.Color = color
    str.Thickness = 1
    ConnectButton(btn, callback)
    return btn
end

local function minimizeUI()
    TweenService:Create(Main, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
        Size = UDim2.new(0, 0, 0, 0), Position = UDim2.new(0.5, 0, 0.5, 0)
    }):Play()
    task.wait(0.22)
    Main.Visible = false
    FloatingOpen.Visible = true
    Notify(APP_TITLE, "Minimized. Tap logo to reopen.")
end

local function maximizeUI()
    FloatingOpen.Visible = false
    Main.Visible = true
    Main.Size = UDim2.new(0, 0, 0, 0)
    Main.Position = UDim2.new(0.5, 0, 0.5, 0)
    TweenService:Create(Main, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, 440, 0, 300), Position = UDim2.new(0.5, -220, 0.5, -150)
    }):Play()
end

local function fullCloseUI()
    IsScriptRunning = false
    _G.MMHub.Settings.Aim.PlayerSilentAim = false
    _G.MMHub.Settings.Aim.NPCSilentAim = false
    _G.MMHub.Settings.Aim.LockPlayer = false
    _G.MMHub.Settings.Aim.TracersEnabled = false
    _G.MMHub.Settings.Combat.AutoBusoHaki = false
    _G.MMHub.Settings.Combat.AutoObservation = false
    _G.MMHub.Settings.Combat.FastAttack = false
    _G.MMHub.Settings.Combat.Camlock = false
    _G.MMHub.Settings.ESP.Enabled = false
    _G.MMHub.Settings.ESP.NPCs = false
    for _, c in ipairs(ActiveConnections) do pcall(function() c:Disconnect() end) end
    pcall(function() ScreenGui:Destroy() end)
end

createHeaderBtn("-", -60, Color3.fromRGB(255, 255, 255), minimizeUI)
createHeaderBtn("X", -30, Color3.fromRGB(255, 75, 75), fullCloseUI)
ConnectButton(FloatingOpen, maximizeUI)

local dragging, dragStart, startPos
Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true; dragStart = input.Position; startPos = Main.Position
        input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false end end)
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
PageContainer.Size = UDim2.new(1, -120, 1, -52)
PageContainer.Position = UDim2.new(0, 112, 0, 44)
PageContainer.BackgroundTransparency = 1
PageContainer.ZIndex = 10

local BottomDock = Instance.new("ScrollingFrame", Main)
BottomDock.Name = "BottomDock"
BottomDock.Size = UDim2.new(0, 100, 1, -52)
BottomDock.Position = UDim2.new(0, 8, 0, 44)
BottomDock.BackgroundColor3 = Color3.fromRGB(12, 10, 18)
BottomDock.BackgroundTransparency = 0.55
BottomDock.ZIndex = 15
BottomDock.BorderSizePixel = 0
BottomDock.ScrollBarThickness = 0
BottomDock.AutomaticCanvasSize = Enum.AutomaticSize.Y
BottomDock.CanvasSize = UDim2.new(0, 0, 0, 240)
Instance.new("UICorner", BottomDock).CornerRadius = UDim.new(0, 14)

local dockStroke = Instance.new("UIStroke", BottomDock)
dockStroke.Color = CurrentAccent
dockStroke.Thickness = 1.2
dockStroke.Transparency = 0.45
RegisterThemeStroke(dockStroke)

local dockPadding = Instance.new("UIPadding", BottomDock)
dockPadding.PaddingTop = UDim.new(0, 6)
dockPadding.PaddingBottom = UDim.new(0, 6)
dockPadding.PaddingLeft = UDim.new(0, 4)
dockPadding.PaddingRight = UDim.new(0, 4)

local DockLayout = Instance.new("UIListLayout", BottomDock)
DockLayout.SortOrder = Enum.SortOrder.LayoutOrder
DockLayout.Padding = UDim.new(0, 4)

local TABS_MANIFEST = {
    { id = "Home",     name = "Home",     icon = "rbxassetid://98755624629571" },
    { id = "Aimbot",   name = "Aimbot",   icon = "rbxassetid://134242818164054" },
    { id = "Combat",   name = "Combat",   icon = "rbxassetid://81872698913435" },
    { id = "Mobility", name = "Mobility", icon = "rbxassetid://139192589041315" },
    { id = "Soru",     name = "Soru",     icon = "rbxassetid://130551565616516" },
    { id = "Esp",      name = "Visuals",  icon = "rbxassetid://100033680381365" },
    { id = "Misc",     name = "Misc",     icon = "rbxassetid://85538382643347" },
    { id = "Themes",   name = "Themes",   icon = "rbxassetid://86350350950064" },
}

local Pages = {}
local DockButtons = {}

local function SelectTabById(targetId)
    for _, meta in ipairs(TABS_MANIFEST) do
        local id = meta.id
        local page = Pages[id]
        if page then
            page.Visible = (id == targetId)
            if id == targetId then page.CanvasPosition = Vector2.new(0, 0) end
        end
        local dbtn = DockButtons[id]
        if dbtn then
            local active = (id == targetId)
            dbtn.isSelected = active
            dbtn.btn.BackgroundColor3 = active and CurrentAccent or Color3.fromRGB(20, 16, 32)
            dbtn.btn.BackgroundTransparency = active and 0.72 or 0.55
            dbtn.stroke.Color = active and CurrentAccent or Color3.fromRGB(48, 42, 68)
            dbtn.pill.BackgroundTransparency = active and 0 or 1
            dbtn.icon.ImageColor3 = active and CurrentAccent or Color3.fromRGB(200, 195, 225)
            dbtn.label.TextColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(240, 235, 255)
        end
    end
end

for idx, meta in ipairs(TABS_MANIFEST) do
    local page = Instance.new("ScrollingFrame", PageContainer)
    page.Name = meta.id .. "Page"
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.ScrollBarThickness = 4
    page.ScrollBarImageColor3 = CurrentAccent
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.CanvasSize = UDim2.new(0, 0, 0, 300)
    page.ScrollingDirection = Enum.ScrollingDirection.Y
    page.ClipsDescendants = true
    page.Visible = false
    page.ZIndex = 10

    local pList = Instance.new("UIListLayout", page)
    pList.SortOrder = Enum.SortOrder.LayoutOrder
    pList.Padding = UDim.new(0, 6)
    Instance.new("UIPadding", page).PaddingRight = UDim.new(0, 4)

    local dockBtn = Instance.new("TextButton", BottomDock)
    dockBtn.Name = "DockBtn_" .. meta.id
    dockBtn.LayoutOrder = idx
    dockBtn.Size = UDim2.new(1, 0, 0, 28)
    dockBtn.BackgroundColor3 = Color3.fromRGB(20, 16, 32)
    dockBtn.BackgroundTransparency = 0.55
    dockBtn.AutoButtonColor = false
    dockBtn.Text = ""
    dockBtn.ZIndex = 16
    Instance.new("UICorner", dockBtn).CornerRadius = UDim.new(0, 8)

    local btnStroke = Instance.new("UIStroke", dockBtn)
    btnStroke.Color = Color3.fromRGB(48, 42, 68)
    btnStroke.Thickness = 0.8

    local activePill = Instance.new("Frame", dockBtn)
    activePill.Size = UDim2.new(0, 3, 0, 14)
    activePill.Position = UDim2.new(0, 2, 0.5, -7)
    activePill.BackgroundColor3 = CurrentAccent
    activePill.BackgroundTransparency = 1
    activePill.ZIndex = 17
    Instance.new("UICorner", activePill).CornerRadius = UDim.new(1, 0)
    RegisterThemeFill(activePill)

    local iconImg = Instance.new("ImageLabel", dockBtn)
    iconImg.Size = UDim2.new(0, 15, 0, 15)
    iconImg.Position = UDim2.new(0, 7, 0.5, -7)
    iconImg.BackgroundTransparency = 1
    iconImg.Image = meta.icon
    iconImg.ImageColor3 = Color3.fromRGB(200, 195, 225)
    iconImg.ZIndex = 17

    local tabLabel = Instance.new("TextLabel", dockBtn)
    tabLabel.Size = UDim2.new(1, -26, 1, 0)
    tabLabel.Position = UDim2.new(0, 25, 0, 0)
    tabLabel.BackgroundTransparency = 1
    tabLabel.Text = meta.name
    tabLabel.Font = Enum.Font.GothamBold
    tabLabel.TextSize = 9.5
    tabLabel.TextColor3 = Color3.fromRGB(240, 235, 255)
    tabLabel.TextXAlignment = Enum.TextXAlignment.Left
    tabLabel.TextTruncate = Enum.TextTruncate.AtEnd
    tabLabel.ZIndex = 17

    ConnectButton(dockBtn, function() SelectTabById(meta.id) end)

    Pages[meta.id] = page
    DockButtons[meta.id] = {
        btn = dockBtn, stroke = btnStroke, pill = activePill,
        icon = iconImg, label = tabLabel, isSelected = false
    }
end

local UI_TOGGLES = {}
local UI_SLIDERS = {}
local UI_CHOICES = {}

local function CreateCard(parentPage, cardTitle)
    local card = Instance.new("Frame", parentPage)
    card.Size = UDim2.new(1, 0, 0, 0)
    card.AutomaticSize = Enum.AutomaticSize.Y
    card.BackgroundColor3 = Color3.fromRGB(12, 10, 18)
    card.BackgroundTransparency = 0.65
    card.ZIndex = 10
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
    local stroke = Instance.new("UIStroke", card)
    stroke.Color = CurrentAccent; stroke.Thickness = 0.9; stroke.Transparency = 0.65
    RegisterThemeStroke(stroke)

    local pad = Instance.new("UIPadding", card)
    pad.PaddingTop = UDim.new(0, 7); pad.PaddingBottom = UDim.new(0, 7)
    pad.PaddingLeft = UDim.new(0, 8); pad.PaddingRight = UDim.new(0, 8)
    Instance.new("UIListLayout", card).Padding = UDim.new(0, 5)

    if cardTitle then
        local header = Instance.new("TextLabel", card)
        header.Size = UDim2.new(1, 0, 0, 14)
        header.BackgroundTransparency = 1
        header.Text = cardTitle
        header.Font = Enum.Font.GothamBold
        header.TextSize = 9.5
        header.TextColor3 = CurrentAccent
        header.TextXAlignment = Enum.TextXAlignment.Left
        header.ZIndex = 11
        RegisterThemeText(header)
    end
    return card
end

local function AddButton(parentCard, btnText, callback)
    local btn = Instance.new("TextButton", parentCard)
    btn.Size = UDim2.new(1, 0, 0, 28)
    btn.BackgroundColor3 = Color3.fromRGB(22, 18, 32)
    btn.BackgroundTransparency = 0.45
    btn.Text = btnText
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 9.5
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.AutoButtonColor = false
    btn.ZIndex = 12
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    local bStroke = Instance.new("UIStroke", btn)
    bStroke.Color = CurrentAccent; bStroke.Thickness = 1; bStroke.Transparency = 0.5
    RegisterThemeStroke(bStroke)
    ConnectButton(btn, function()
        TweenService:Create(btn, TweenInfo.new(0.1), { BackgroundTransparency = 0.15 }):Play()
        task.delay(0.12, function() TweenService:Create(btn, TweenInfo.new(0.18), { BackgroundTransparency = 0.45 }):Play() end)
        if callback then pcall(callback) end
    end)
    return btn
end

local function AddToggle(parentCard, titleText, descText, defaultState, callback)
    local state = defaultState or false
    local row = Instance.new("TextButton", parentCard)
    row.Size = UDim2.new(1, 0, 0, descText and 36 or 28)
    row.BackgroundColor3 = Color3.fromRGB(18, 14, 26)
    row.BackgroundTransparency = 0.6
    row.Text = ""
    row.AutoButtonColor = false
    row.ZIndex = 12
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

    local pad = Instance.new("UIPadding", row)
    pad.PaddingLeft = UDim.new(0, 8); pad.PaddingRight = UDim.new(0, 8)

    local tLbl = Instance.new("TextLabel", row)
    tLbl.Size = UDim2.new(1, -44, 0, 14)
    tLbl.Position = UDim2.new(0, 0, 0, descText and 4 or 7)
    tLbl.BackgroundTransparency = 1
    tLbl.Text = titleText
    tLbl.Font = Enum.Font.GothamBold; tLbl.TextSize = 9.5
    tLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    tLbl.TextXAlignment = Enum.TextXAlignment.Left; tLbl.ZIndex = 13

    if descText then
        local dLbl = Instance.new("TextLabel", row)
        dLbl.Size = UDim2.new(1, -44, 0, 12)
        dLbl.Position = UDim2.new(0, 0, 0, 19)
        dLbl.BackgroundTransparency = 1
        dLbl.Text = descText
        dLbl.Font = Enum.Font.Gotham; dLbl.TextSize = 8
        dLbl.TextColor3 = Color3.fromRGB(150, 145, 170)
        dLbl.TextXAlignment = Enum.TextXAlignment.Left; dLbl.ZIndex = 13
    end

    local switch = Instance.new("Frame", row)
    switch.Size = UDim2.new(0, 34, 0, 18)
    switch.Position = UDim2.new(1, -34, 0.5, -9)
    switch.BackgroundColor3 = state and CurrentAccent or Color3.fromRGB(32, 28, 44)
    switch.ZIndex = 13
    Instance.new("UICorner", switch).CornerRadius = UDim.new(1, 0)
    SetActiveToggle(switch, state)

    local knob = Instance.new("Frame", switch)
    knob.Size = UDim2.new(0, 12, 0, 12)
    knob.Position = state and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.ZIndex = 14
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local function setState(nextState, runCb)
        state = (nextState == true)
        SetActiveToggle(switch, state)
        TweenService:Create(switch, TweenInfo.new(0.18, Enum.EasingStyle.Quart), { BackgroundColor3 = state and CurrentAccent or Color3.fromRGB(32, 28, 44) }):Play()
        TweenService:Create(knob, TweenInfo.new(0.18, Enum.EasingStyle.Quart), { Position = state and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6) }):Play()
        if runCb and callback then pcall(callback, state) end
    end

    UI_TOGGLES[titleText] = { default = defaultState or false, set = setState, get = function() return state end }
    table.insert(ToggleControls, function(v) setState(v, true) end)
    ConnectButton(row, function() setState(not state, true) end)
    return row
end

local function AddSlider(parentCard, titleText, minVal, maxVal, defaultVal, stepVal, callback)
    local currentVal = defaultVal or minVal
    stepVal = stepVal or 1
    local container = Instance.new("Frame", parentCard)
    container.Size = UDim2.new(1, 0, 0, 44)
    container.BackgroundColor3 = Color3.fromRGB(18, 14, 26)
    container.BackgroundTransparency = 0.6
    container.ZIndex = 12
    Instance.new("UICorner", container).CornerRadius = UDim.new(0, 8)
    local pad = Instance.new("UIPadding", container)
    pad.PaddingLeft = UDim.new(0, 8); pad.PaddingRight = UDim.new(0, 8)

    local tLbl = Instance.new("TextLabel", container)
    tLbl.Size = UDim2.new(1, -56, 0, 16); tLbl.Position = UDim2.new(0, 0, 0, 4)
    tLbl.BackgroundTransparency = 1; tLbl.Text = titleText
    tLbl.Font = Enum.Font.GothamBold; tLbl.TextSize = 9.5
    tLbl.TextColor3 = Color3.fromRGB(240, 235, 255)
    tLbl.TextXAlignment = Enum.TextXAlignment.Left; tLbl.ZIndex = 13

    local vPill = Instance.new("Frame", container)
    vPill.Size = UDim2.new(0, 46, 0, 16); vPill.Position = UDim2.new(1, -46, 0, 4)
    vPill.BackgroundColor3 = Color3.fromRGB(24, 20, 34); vPill.ZIndex = 13
    Instance.new("UICorner", vPill).CornerRadius = UDim.new(0, 6)
    local vpStroke = Instance.new("UIStroke", vPill); vpStroke.Color = CurrentAccent; vpStroke.Thickness = 0.8
    RegisterThemeStroke(vpStroke)

    local vLbl = Instance.new("TextLabel", vPill)
    vLbl.Size = UDim2.new(1, 0, 1, 0); vLbl.BackgroundTransparency = 1
    vLbl.Text = tostring(currentVal); vLbl.Font = Enum.Font.GothamBold; vLbl.TextSize = 8.5
    vLbl.TextColor3 = CurrentAccent; vLbl.ZIndex = 14
    RegisterThemeText(vLbl)

    local track = Instance.new("TextButton", container)
    track.Size = UDim2.new(1, 0, 0, 8); track.Position = UDim2.new(0, 0, 0, 26)
    track.BackgroundColor3 = Color3.fromRGB(28, 24, 40); track.Text = ""; track.AutoButtonColor = false; track.ZIndex = 13
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame", track)
    fill.Size = UDim2.new(math.clamp((currentVal - minVal) / (maxVal - minVal), 0, 1), 0, 1, 0)
    fill.BackgroundColor3 = CurrentAccent; fill.ZIndex = 13
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
    RegisterThemeFill(fill)

    local knob = Instance.new("Frame", fill)
    knob.Size = UDim2.new(0, 14, 0, 14); knob.Position = UDim2.new(1, -7, 0.5, -7)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255); knob.ZIndex = 14
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local function applyVal(newVal, runCb)
        local stepped = math.floor((math.clamp(newVal, minVal, maxVal) / stepVal) + 0.5) * stepVal
        currentVal = math.clamp(stepped, minVal, maxVal)
        fill.Size = UDim2.new((currentVal - minVal) / (maxVal - minVal), 0, 1, 0)
        vLbl.Text = tostring(currentVal)
        if runCb and callback then pcall(callback, currentVal) end
    end

    local sliding = false
    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliding = true
            local w = track.AbsoluteSize.X
            if w > 0 then applyVal(minVal + (maxVal - minVal) * math.clamp((input.Position.X - track.AbsolutePosition.X) / w, 0, 1), true) end
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliding = false
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local w = track.AbsoluteSize.X
            if w > 0 then applyVal(minVal + (maxVal - minVal) * math.clamp((input.Position.X - track.AbsolutePosition.X) / w, 0, 1), true) end
        end
    end)

    UI_SLIDERS[titleText] = {
        default = defaultVal or minVal,
        set = function(v, runCb) applyVal(v, runCb) end,
        get = function() return currentVal end
    }
    return container
end

local function AddChoice(parentCard, label, values, defaultIndex, callback)
    local index = defaultIndex or 1
    local container = Instance.new("TextButton", parentCard)
    container.Size = UDim2.new(1, 0, 0, 28)
    container.BackgroundColor3 = Color3.fromRGB(20, 16, 28)
    container.BackgroundTransparency = 0.5; container.Text = ""; container.AutoButtonColor = false; container.ZIndex = 12
    Instance.new("UICorner", container).CornerRadius = UDim.new(0, 8)
    local pad = Instance.new("UIPadding", container)
    pad.PaddingLeft = UDim.new(0, 8); pad.PaddingRight = UDim.new(0, 6)

    local lbl = Instance.new("TextLabel", container)
    lbl.Size = UDim2.new(0.5, 0, 1, 0); lbl.BackgroundTransparency = 1; lbl.Text = label
    lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 9.5; lbl.TextColor3 = Color3.fromRGB(240, 235, 255)
    lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 13

    local badge = Instance.new("Frame", container)
    badge.Size = UDim2.new(0.5, -4, 0, 20); badge.Position = UDim2.new(0.5, 4, 0.5, -10)
    badge.BackgroundColor3 = Color3.fromRGB(28, 22, 38); badge.ZIndex = 13
    Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 6)
    local bStroke = Instance.new("UIStroke", badge); bStroke.Color = CurrentAccent; bStroke.Thickness = 0.8
    RegisterThemeStroke(bStroke)

    local valLbl = Instance.new("TextLabel", badge)
    valLbl.Size = UDim2.new(1, 0, 1, 0); valLbl.BackgroundTransparency = 1
    valLbl.Font = Enum.Font.GothamBold; valLbl.TextSize = 8.5; valLbl.TextColor3 = CurrentAccent; valLbl.ZIndex = 14
    RegisterThemeText(valLbl)

    local function refresh() valLbl.Text = tostring(values[index]) .. "  ›" end
    refresh()

    local function setIndex(vOrIdx, runCb)
        if type(vOrIdx) == "string" then
            for i, v in ipairs(values) do if tostring(v) == vOrIdx then index = i; break end end
        elseif type(vOrIdx) == "number" then
            index = math.clamp(math.floor(vOrIdx), 1, #values)
        end
        refresh()
        if runCb and callback then pcall(callback, values[index], index) end
    end

    ConnectButton(container, function()
        index = (index % #values) + 1
        refresh()
        if callback then pcall(callback, values[index], index) end
    end)

    UI_CHOICES[label] = { default = defaultIndex or 1, set = setIndex, get = function() return values[index], index end }
    return container
end

local function SetWallpaper(index)
    currentBgIdx = ((index - 1) % #WALLPAPERS) + 1
    local wp = WALLPAPERS[currentBgIdx]
    if wp.id == "" then
        WallpaperImage.Image = ""; WallpaperImage.ImageTransparency = 1
    else
        WallpaperImage.Image = ResolveCustomAsset(wp.file or "", wp.id)
        WallpaperImage.ImageTransparency = 0
        pcall(function() ContentProvider:PreloadAsync({ WallpaperImage }) end)
    end
    Notify("Wallpaper", "Active: " .. wp.name)
end

-- HOME TAB
do
    local homeCard = CreateCard(Pages.Home, "M_M Hub  •  Status")
    local nameLbl = Instance.new("TextLabel", homeCard)
    nameLbl.Size = UDim2.new(1, 0, 0, 16); nameLbl.BackgroundTransparency = 1
    nameLbl.Text = (lp and lp.DisplayName or "Player") .. " (@" .. (lp and lp.Name or "user") .. ")"
    nameLbl.Font = Enum.Font.GothamBold; nameLbl.TextSize = 11; nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left

    local hpLbl = Instance.new("TextLabel", homeCard)
    hpLbl.Size = UDim2.new(1, 0, 0, 14); hpLbl.BackgroundTransparency = 1
    hpLbl.Text = "Health: 100 / 100"; hpLbl.Font = Enum.Font.GothamBold; hpLbl.TextSize = 9
    hpLbl.TextColor3 = CurrentAccent; hpLbl.TextXAlignment = Enum.TextXAlignment.Left
    RegisterThemeText(hpLbl)

    local targetLbl = Instance.new("TextLabel", homeCard)
    targetLbl.Size = UDim2.new(1, 0, 0, 14); targetLbl.BackgroundTransparency = 1
    targetLbl.Text = "Target: None"; targetLbl.Font = Enum.Font.Gotham; targetLbl.TextSize = 8.5
    targetLbl.TextColor3 = Color3.fromRGB(190, 185, 210); targetLbl.TextXAlignment = Enum.TextXAlignment.Left

    task.spawn(function()
        while IsScriptRunning do
            pcall(function()
                local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
                if hum then hpLbl.Text = string.format("Health: %d / %d", math.floor(hum.Health), math.floor(hum.MaxHealth)) end
                local tModel = getBestTarget(
                    _G.MMHub.Settings.Aim.MaxRange,
                    _G.MMHub.Settings.Aim.Priority,
                    _G.MMHub.Settings.Aim.Mode,
                    _G.MMHub.Settings.Aim.FOVRadius,
                    _G.MMHub.Settings.Aim.PlayerSilentAim,
                    _G.MMHub.Settings.Aim.NPCSilentAim
                )
                targetLbl.Text = tModel and ("Target: " .. tModel.Name) or "Target: None"
            end)
            task.wait(0.35)
        end
    end)
end

-- AIMBOT TAB
do
    local aimCard = CreateCard(Pages.Aimbot, "Target & Visual Aids")
    AddToggle(aimCard, "Player Silent Aim", "Include enemy players in target lock", true, function(s) _G.MMHub.Settings.Aim.PlayerSilentAim = s end)
    AddToggle(aimCard, "NPC Silent Aim", "Include NPCs/mobs in target lock", true, function(s) _G.MMHub.Settings.Aim.NPCSilentAim = s end)
    AddToggle(aimCard, "Lock Player", "Locks onto focused enemy player", false, function(s)
        _G.MMHub.Settings.Aim.LockPlayer = s
        if not s then LockedPlayerTarget = nil end
    end)
    AddChoice(aimCard, "Target Priority", { "Nearest", "Low HP", "Looking At Me" }, 1, function(v) _G.MMHub.Settings.Aim.Priority = v end)
    AddChoice(aimCard, "Aim Mode", { "360", "FOV", "180" }, 1, function(v) _G.MMHub.Settings.Aim.Mode = v end)
    AddChoice(aimCard, "FOV Origin", { "Center", "Mouse" }, 1, function(v) _G.MMHub.Settings.Aim.FOVMode = v end)
    AddSlider(aimCard, "Max Range", 100, 3000, 1000, 50, function(v) _G.MMHub.Settings.Aim.MaxRange = v end)
    AddToggle(aimCard, "Show FOV Circle", "Displays targeting circle", false, function(s)
        _G.MMHub.Settings.Aim.FOVEnabled = s; FOVCircleFrame.Visible = s
    end)
    AddSlider(aimCard, "FOV Radius", 30, 500, 120, 5, function(v)
        _G.MMHub.Settings.Aim.FOVRadius = v; FOVCircleFrame.Size = UDim2.new(0, v * 2, 0, v * 2)
    end)
    AddToggle(aimCard, "Show Tracers", "Draws 2D line toward target", false, function(s)
        _G.MMHub.Settings.Aim.TracersEnabled = s
        if not s then Tracer2DFrame.Visible = false end
    end)
end

-- COMBAT TAB
do
    local hakiCard = CreateCard(Pages.Combat, "Combat & Haki")
    AddToggle(hakiCard, "Camlock", "Turns camera toward target", false, function(s) _G.MMHub.Settings.Combat.Camlock = s end)
    AddSlider(hakiCard, "Camlock Smoothness", 0.1, 1.0, 0.35, 0.05, function(v) _G.MMHub.Settings.Combat.CamlockSmoothness = v end)
    AddToggle(hakiCard, "Fast Attack", "Triggers equipped tool/attack loop", false, function(s) _G.MMHub.Settings.Combat.FastAttack = s end)
    AddSlider(hakiCard, "Attack Delay", 0.05, 0.5, 0.12, 0.01, function(v) _G.MMHub.Settings.Combat.FastAttackDelay = v end)
    AddToggle(hakiCard, "Auto Buso Haki", "Activates Buso Haki when off", false, function(s) _G.MMHub.Settings.Combat.AutoBusoHaki = s end)
    AddToggle(hakiCard, "Auto Observation", "Activates Observation when inactive", false, function(s) _G.MMHub.Settings.Combat.AutoObservation = s end)

    local function isObservationActive(char)
        if not char then return false end
        if char:FindFirstChild("Observation") or char:FindFirstChild("Ken") then return true end
        if lp:GetAttribute("ObservationActive") == true or lp:GetAttribute("KenActive") == true then return true end
        return false
    end

    local function isBusoActive(char)
        if not char then return false end
        return (char:FindFirstChild("HasBuso") or char:FindFirstChild("Buso") or lp:GetAttribute("BusoActive") == true) ~= nil
    end

    task.spawn(function()
        local lastBuso, lastObs = 0, 0
        while IsScriptRunning do
            pcall(function()
                local char = lp and lp.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if not char or not hum or hum.Health <= 0 then return end
                local now = os.clock()

                if _G.MMHub.Settings.Combat.AutoBusoHaki and (now - lastBuso >= 3.0) and not isBusoActive(char) then
                    lastBuso = now
                    local rem = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes") and game.ReplicatedStorage.Remotes:FindFirstChild("CommF_")
                    if rem then pcall(function() rem:InvokeServer("Buso") end) end
                    if VirtualInputManager then
                        VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.J, false, game)
                        task.wait(0.03)
                        VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.J, false, game)
                    end
                end

                if _G.MMHub.Settings.Combat.AutoObservation and (now - lastObs >= 3.5) and not isObservationActive(char) then
                    lastObs = now
                    local rem = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes") and game.ReplicatedStorage.Remotes:FindFirstChild("CommE")
                    if rem then pcall(function() rem:FireServer("Ken", true) end) end
                    if VirtualInputManager then
                        VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                        task.wait(0.03)
                        VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
                    end
                end
            end)
            task.wait(0.4)
        end
    end)

    task.spawn(function()
        while IsScriptRunning do
            if _G.MMHub.Settings.Combat.FastAttack then
                pcall(function()
                    local char = lp and lp.Character
                    local tool = char and char:FindFirstChildOfClass("Tool")
                    if tool then
                        tool:Activate()
                        if VirtualInputManager and camera then
                            local center = Vector2.new(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5)
                            VirtualInputManager:SendMouseButtonEvent(center.X, center.Y, 0, true, game, 1)
                            task.wait(0.02)
                            VirtualInputManager:SendMouseButtonEvent(center.X, center.Y, 0, false, game, 1)
                        end
                    end
                end)
            end
            task.wait(_G.MMHub.Settings.Combat.FastAttackDelay or 0.12)
        end
    end)
end

-- MOBILITY, SORU, ESP, MISC & THEMES
do
    local mCard = CreateCard(Pages.Mobility, "Movement")
    AddToggle(mCard, "Custom WalkSpeed", "Custom walk speed", false, function(s) _G.MMHub.Settings.Mobility.WalkSpeedEnabled = s end)
    AddSlider(mCard, "WalkSpeed Value", 16, 250, 16, 2, function(v) _G.MMHub.Settings.Mobility.WalkSpeed = v end)
    AddToggle(mCard, "Infinite Jump", "Jump in mid-air", false, function(s) _G.MMHub.Settings.Mobility.InfJump = s end)
    AddToggle(mCard, "Noclip Wallpass", "Pass through walls", false, function(s) _G.MMHub.Settings.Mobility.Noclip = s end)
    AddToggle(mCard, "Walk on Water", "Water platform", false, function(s) _G.MMHub.Settings.Mobility.WalkOnWater = s end)

    local sCard = CreateCard(Pages.Soru, "Soru")
    AddSlider(sCard, "Soru Distance Multiplier", 1, 5, 1, 1, function(v) _G.MMHub.Settings.Mobility.SoruDistance = v end)
    AddButton(sCard, "Trigger Soru Dash", function()
        pcall(function()
            local root = getRoot(lp and lp.Character)
            if root then root.CFrame = root.CFrame + (root.CFrame.LookVector * (18 * (_G.MMHub.Settings.Mobility.SoruDistance or 1))) end
        end)
    end)

    local espFolder = Instance.new("Folder", ScreenGui)
    espFolder.Name = "MMHub_ESPFolder"

    refreshESP = function()
        for _, c in ipairs(espFolder:GetChildren()) do c:Destroy() end
        if not (_G.MMHub.Settings.ESP.Enabled or _G.MMHub.Settings.ESP.NPCs) then return end

        if _G.MMHub.Settings.ESP.Enabled then
            for _, plr in ipairs(Players:GetPlayers()) do
                if isEnemyPlayer(plr) and plr.Character then
                    local hl = Instance.new("Highlight", espFolder)
                    hl.Adornee = plr.Character
                    hl.FillColor = CurrentAccent
                    hl.FillTransparency = 0.65
                    hl.OutlineColor = Color3.fromRGB(255, 255, 255)
                end
            end
        end

        if _G.MMHub.Settings.ESP.NPCs then
            for _, entry in ipairs(collectCandidateModels(false, true)) do
                local hl = Instance.new("Highlight", espFolder)
                hl.Adornee = entry.model
                hl.FillColor = CurrentAccent
                hl.FillTransparency = 0.75
                hl.OutlineColor = Color3.fromRGB(255, 220, 120)
            end
        end
    end

    local eCard = CreateCard(Pages.Esp, "Visuals")
    AddToggle(eCard, "Player ESP", "Highlight enemy players", false, function(s)
        _G.MMHub.Settings.ESP.Enabled = s
        refreshESP()
    end)
    AddToggle(eCard, "NPC ESP", "Highlight NPC humanoids", false, function(s)
        _G.MMHub.Settings.ESP.NPCs = s
        refreshESP()
    end)

    task.spawn(function()
        while IsScriptRunning do
            if _G.MMHub.Settings.ESP.Enabled or _G.MMHub.Settings.ESP.NPCs then
                pcall(refreshESP)
            end
            task.wait(1.5)
        end
    end)

    local miscCard = CreateCard(Pages.Misc, "World & Config")
    AddToggle(miscCard, "Fullbright", "Brighter lighting", false, function(s)
        Lighting.Brightness = s and 2 or 1
        Lighting.GlobalShadows = not s
    end)
    AddButton(miscCard, "Reset All", function()
        for _, ctl in pairs(UI_TOGGLES) do ctl.set(ctl.default, true) end
        for _, ctl in pairs(UI_SLIDERS) do ctl.set(ctl.default, true) end
        for _, ctl in pairs(UI_CHOICES) do ctl.set(ctl.default, true) end
        ResetTheme(); SetWallpaper(1)
        if refreshESP then refreshESP() end
    end)

    local tCard = CreateCard(Pages.Themes, "Themes & Rain")
    local grid = Instance.new("Frame", tCard); grid.Size = UDim2.new(1, 0, 0, 56); grid.BackgroundTransparency = 1
    local gl = Instance.new("UIGridLayout", grid); gl.CellSize = UDim2.new(0, 60, 0, 26); gl.CellPadding = UDim2.new(0, 5, 0, 4)
    for _, name in ipairs(THEME_ORDER) do
        local b = Instance.new("TextButton", grid)
        b.BackgroundColor3 = THEMES[name]; b.Text = name
        b.TextColor3 = (name == "White") and Color3.fromRGB(0, 0, 0) or Color3.fromRGB(255, 255, 255)
        b.Font = Enum.Font.GothamBold; b.TextSize = 7.5; b.ZIndex = 12
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        ThemeButtons[name] = b
        ConnectButton(b, function() ApplyTheme(name); Notify("Theme", "Theme set to " .. name) end)
    end
    AddToggle(tCard, "Neon Rain", "Animated rain layer", true, function(s) RainEnabled = s end)
end

local waterPart = nil
trackConn(RunService.RenderStepped:Connect(function()
    if not IsScriptRunning then return end
    if not camera and Workspace.CurrentCamera then camera = Workspace.CurrentCamera end

    if _G.MMHub.Settings.Aim.FOVEnabled then
        FOVCircleFrame.Visible = true
        local r = _G.MMHub.Settings.Aim.FOVRadius or 120
        FOVCircleFrame.Size = UDim2.new(0, r * 2, 0, r * 2)
        if _G.MMHub.Settings.Aim.FOVMode == "Mouse" then
            local m = UserInputService:GetMouseLocation()
            FOVCircleFrame.Position = UDim2.new(0, m.X, 0, m.Y)
        elseif camera then
            FOVCircleFrame.Position = UDim2.new(0, camera.ViewportSize.X * 0.5, 0, camera.ViewportSize.Y * 0.5)
        end
    else
        FOVCircleFrame.Visible = false
    end

    local targetModel = getBestTarget(
        _G.MMHub.Settings.Aim.MaxRange,
        _G.MMHub.Settings.Aim.Priority,
        _G.MMHub.Settings.Aim.Mode,
        _G.MMHub.Settings.Aim.FOVRadius,
        _G.MMHub.Settings.Aim.PlayerSilentAim,
        _G.MMHub.Settings.Aim.NPCSilentAim
    )

    if _G.MMHub.Settings.Aim.TracersEnabled and targetModel and camera then
        local predPos = getPredictedPosition(targetModel)
        local myRoot = getRoot(lp and lp.Character)
        if predPos and myRoot then
            local sp, onScreen = camera:WorldToViewportPoint(predPos)
            local mp = camera:WorldToViewportPoint(myRoot.Position)
            if onScreen and sp.Z > 0 and mp.Z > 0 then
                local delta = Vector2.new(sp.X, sp.Y) - Vector2.new(mp.X, mp.Y)
                if delta.Magnitude > 4 then
                    Tracer2DFrame.Visible = true
                    Tracer2DFrame.Size = UDim2.new(0, delta.Magnitude, 0, 2)
                    Tracer2DFrame.Position = UDim2.new(0, (mp.X + sp.X) * 0.5, 0, (mp.Y + sp.Y) * 0.5)
                    Tracer2DFrame.Rotation = math.deg(math.atan2(delta.Y, delta.X))
                else
                    Tracer2DFrame.Visible = false
                end
            else
                Tracer2DFrame.Visible = false
            end
        else
            Tracer2DFrame.Visible = false
        end
    else
        Tracer2DFrame.Visible = false
    end

    if _G.MMHub.Settings.Combat.Camlock and targetModel and camera then
        local predPos = getPredictedPosition(targetModel)
        if predPos then
            local goalCF = CFrame.lookAt(camera.CFrame.Position, predPos)
            local alpha = math.clamp(_G.MMHub.Settings.Combat.CamlockSmoothness or 0.35, 0.05, 1)
            camera.CFrame = camera.CFrame:Lerp(goalCF, alpha)
        end
    end

    if _G.MMHub.Settings.Mobility.WalkSpeedEnabled then
        local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = _G.MMHub.Settings.Mobility.WalkSpeed end
    end
end))

trackConn(RunService.Stepped:Connect(function()
    if not IsScriptRunning then return end
    local char = lp and lp.Character
    if not char then return end
    if _G.MMHub.Settings.Mobility.Noclip then
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end
    if _G.MMHub.Settings.Mobility.WalkOnWater then
        local root = getRoot(char)
        if root then
            if not waterPart or not waterPart.Parent then
                waterPart = Instance.new("Part", Workspace)
                waterPart.Size = Vector3.new(16, 1, 16)
                waterPart.Anchored = true
                waterPart.Transparency = 0.85
                waterPart.CanCollide = true
            end
            waterPart.Position = Vector3.new(root.Position.X, -0.5, root.Position.Z)
        end
    elseif waterPart and waterPart.Parent then
        waterPart:Destroy(); waterPart = nil
    end
end))

trackConn(UserInputService.JumpRequest:Connect(function()
    if _G.MMHub.Settings.Mobility.InfJump then
        local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end))

SelectTabById("Home")
Notify(APP_TITLE, APP_VERSION .. " ready.")

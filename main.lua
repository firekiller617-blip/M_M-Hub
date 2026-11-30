--[[
    INFINITY SCRIPTS | PvP UI Foundation
    Compact Liquid Glass Theme with Dynamic Themes, Wallpapers & PvP Module Hooks
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local HttpService = game:GetService("HttpService")
local Stats = game:GetService("Stats")
local TeleportService = game:GetService("TeleportService")

local APP_TITLE = "INFINITY SCRIPTS"
local APP_VERSION = "v1.0 PvP"
local APP_AUTHOR = "Infinity Team"
local DEFAULT_WALLPAPER_ID = "rbxassetid://103674761222554"
local DEFAULT_LOGO_ID = "rbxassetid://133155251609559"
local GITHUB_REPO_RAW = "https://raw.githubusercontent.com/instagramusa/D/main"

local FONT_ORDER = { "Gotham", "GothamBold", "GothamBlack", "SourceSans", "Code" }
local CurrentFontName = "Gotham"
local CurrentFont = Enum.Font.Gotham

local TWEEN_FAST = TweenInfo.new(0.15, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local TWEEN_OPEN = TweenInfo.new(0.32, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local TWEEN_CLOSE = TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.In)

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local function GetSafeParent()
    local parent = nil
    pcall(function()
        if gethui then parent = gethui() end
    end)
    if not parent then
        pcall(function() parent = CoreGui end)
    end
    if not parent and LocalPlayer then
        pcall(function() parent = LocalPlayer:WaitForChild("PlayerGui", 5) end)
    end
    return parent
end

local ParentGui = GetSafeParent()

-- Clean up previous instances
pcall(function()
    local target = ParentGui or (LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui"))
    if target then
        for _, old in ipairs(target:GetChildren()) do
            if old.Name:find("InfinityScripts_") or old.Name:find("DarlingX") then
                pcall(function() old:Destroy() end)
            end
        end
    end
end)

local IsScriptRunning = true
local ActiveConnections = {}
local function TrackConn(conn)
    if conn then table.insert(ActiveConnections, conn) end
    return conn
end

local function ConnectButton(button, callback)
    if not button then return end
    pcall(function()
        button.Active = true
        button.Selectable = true
    end)

    local lastActivation = 0
    local function activate()
        if not IsScriptRunning or not callback then return end
        local now = os.clock()
        if now - lastActivation < 0.2 then return end
        lastActivation = now

        task.spawn(function()
            local ok, err = pcall(callback)
            if not ok then
                warn("[INFINITY SCRIPTS] Callback error: " .. tostring(err))
            end
        end)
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
    end)

    pcall(function()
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
local ChoiceRefresherList = {}
local TriggerAutoSave = nil
local suspendSave = false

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
    for i = #ThemeStrokes, 1, -1 do
        local s = ThemeStrokes[i]
        if s and s.Parent then s.Color = CurrentAccent else table.remove(ThemeStrokes, i) end
    end
    for i = #ThemeTexts, 1, -1 do
        local l = ThemeTexts[i]
        if l and l.Parent then l.TextColor3 = CurrentAccent else table.remove(ThemeTexts, i) end
    end
    for i = #ThemeFills, 1, -1 do
        local f = ThemeFills[i]
        if f and f.Parent then f.BackgroundColor3 = CurrentAccent else table.remove(ThemeFills, i) end
    end
    for t in pairs(ActiveToggles) do
        if t and t.Parent then
            t.BackgroundColor3 = CurrentAccent
        else
            ActiveToggles[t] = nil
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
end

local function RegisterThemeFill(frame)
    table.insert(ThemeFills, frame)
    frame.BackgroundColor3 = CurrentAccent
end

local function ApplyFont(name)
    CurrentFontName = name
    CurrentFont = Enum.Font[name] or Enum.Font.Gotham
    for i = #ThemeTexts, 1, -1 do
        local l = ThemeTexts[i]
        if l and l.Parent then l.Font = CurrentFont else table.remove(ThemeTexts, i) end
    end
end

local function ApplyTheme(name)
    if not THEMES[name] then return end
    CurrentThemeName = name
    IsRainbowTheme = (name == "Rainbow")
    if not IsRainbowTheme then
        CurrentAccent = THEMES[name]
        UpdateThemeColors()
    end
    if not suspendSave and TriggerAutoSave then TriggerAutoSave() end
end

local lastRainbowUpdate = 0
TrackConn(RunService.Heartbeat:Connect(function()
    if not IsScriptRunning or not IsRainbowTheme then return end
    local now = os.clock()
    if now - lastRainbowUpdate < 0.05 then return end
    lastRainbowUpdate = now
    local hue = (now * RainbowSpeed) % 1
    CurrentAccent = Color3.fromHSV(hue, 0.85, 1)
    UpdateThemeColors()
end))

-- ============================================================
-- ASSET & PVP MODULE LOADER
-- ============================================================
local exGetCustomAsset = getcustomasset or getsynasset or (syn and syn.get_custom_asset)
local exIsFile = isfile or is_file or (syn and syn.isfile)
local exRequest = request or http_request or (syn and syn.request) or (http and http.request)

local function SafeHttpGet(url)
    local okHttp, body = pcall(function() return game:HttpGet(url, true) end)
    if okHttp and type(body) == "string" and #body > 50 then
        return body
    end
    if exRequest then
        local okReq, res = pcall(exRequest, { Url = url, Method = "GET" })
        if okReq and type(res) == "table" then
            local b = res.Body or res.body
            if type(b) == "string" and #b > 50 then
                return b
            end
        end
    end
    return nil
end

local function ResolveCustomAsset(relativePath, fallbackAssetId)
    if not exGetCustomAsset or not exIsFile then return fallbackAssetId end
    local paths = {
        relativePath,
        "InfinityScripts/" .. relativePath,
        "InfinityScripts/assets/" .. relativePath:gsub("^assets/", ""),
        "assets/" .. relativePath:gsub("^assets/", ""),
        relativePath:gsub(".+/", "")
    }
    for _, path in ipairs(paths) do
        local okC, exists = pcall(exIsFile, path)
        if okC and exists then
            local okA, asset = pcall(exGetCustomAsset, path)
            if okA and type(asset) == "string" and #asset > 0 then
                return asset
            end
        end
    end
    return fallbackAssetId
end

local CachedLogoAsset = nil
local function GetLogoAsset()
    if CachedLogoAsset then return CachedLogoAsset end
    CachedLogoAsset = ResolveCustomAsset("assets/infinity_logo.png", DEFAULT_LOGO_ID)
    return CachedLogoAsset
end

local LoadedModules = {}
local function RequireModule(relPath)
    if LoadedModules[relPath] then return LoadedModules[relPath] end

    local url = GITHUB_REPO_RAW .. "/" .. relPath .. "?t=" .. tostring(os.time())
    local body = SafeHttpGet(url)
    if body and #body > 20 then
        local okCompile, fn = pcall(loadstring, body)
        if okCompile and fn then
            local okRun, res = pcall(fn)
            if okRun and res then
                LoadedModules[relPath] = res
                return res
            end
        end
    end

    local readfileFn = readfile or (syn and syn.readfile)
    if exIsFile and readfileFn then
        local localPaths = { relPath, "InfinityScripts/" .. relPath, "pvp/" .. relPath:gsub("^pvp/", "") }
        for _, p in ipairs(localPaths) do
            local okE, exists = pcall(exIsFile, p)
            if okE and exists then
                local okR, content = pcall(readfileFn, p)
                if okR and content and #content > 20 then
                    local okC, fn = pcall(loadstring, content)
                    if okC and fn then
                        local okRun, res = pcall(fn)
                        if okRun and res then
                            LoadedModules[relPath] = res
                            return res
                        end
                    end
                end
            end
        end
    end

    return nil
end

_G.InfinityScripts = {
    Version = APP_VERSION,
    Mode = "PvP",
    Target = nil,
    PvP = {
        CamLock = false,
        SilentAim = false,
        TargetPriority = "Closest",
        FastAttack = false,
        AutoV4 = false,
        AutoBuso = false,
        KenDodge = false,
        InfiniteGeppo = false,
        SoruBoost = false,
        NoClip = false,
        PlayerESP = false,
        HealthTracers = false,
    },
    Require = function(_, path) return RequireModule(path) end,
}
if getgenv then
    pcall(function() getgenv().InfinityScripts = _G.InfinityScripts end)
end

-- ============================================================
-- WALLPAPERS
-- ============================================================
local WALLPAPERS = {
    { name = "Clean Dark Glass (Default)", id = "" },
    { name = "Neon Cyber Grid", id = DEFAULT_WALLPAPER_ID },
    { name = "Monochrome Horizon", id = "rbxassetid://129497751007547" },
    { name = "Cyan Drift", id = "rbxassetid://122087867919987" },
    { name = "Night Drive", id = "rbxassetid://127123211876541" },
}
local currentBgIdx = 1
local WallpaperListeners = {}

local function RegisterWallpaperListener(fn)
    table.insert(WallpaperListeners, fn)
end

-- ============================================================
-- UI ROOT & COMPONENTS
-- ============================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "InfinityScripts_PvP_UI"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 10000
ScreenGui.IgnoreGuiInset = true
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function()
    if syn and syn.protect_gui then syn.protect_gui(ScreenGui) end
    ScreenGui.Parent = ParentGui
end)

local ToastContainer = Instance.new("Frame", ScreenGui)
ToastContainer.Name = "ToastContainer"
ToastContainer.Size = UDim2.new(0, 220, 1, -40)
ToastContainer.Position = UDim2.new(1, -235, 0, 20)
ToastContainer.BackgroundTransparency = 1
ToastContainer.ZIndex = 500

local ToastList = Instance.new("UIListLayout", ToastContainer)
ToastList.SortOrder = Enum.SortOrder.LayoutOrder
ToastList.VerticalAlignment = Enum.VerticalAlignment.Bottom
ToastList.Padding = UDim.new(0, 8)

local activeToast = nil
local activeToastTimer = nil

local function Notify(titleText, msgText, duration, force)
    if suspendSave and not force then return end
    duration = duration or 2.0

    if activeToastTimer then
        pcall(task.cancel, activeToastTimer)
        activeToastTimer = nil
    end
    if activeToast and activeToast.Parent then
        pcall(function() activeToast:Destroy() end)
        activeToast = nil
    end

    local toast = Instance.new("Frame", ToastContainer)
    toast.Size = UDim2.new(1, 0, 0, 44)
    toast.BackgroundColor3 = Color3.fromRGB(12, 10, 18)
    toast.BackgroundTransparency = 0.25
    Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 10)

    local stroke = Instance.new("UIStroke", toast)
    stroke.Thickness = 1
    stroke.Transparency = 0.35
    RegisterThemeStroke(stroke)

    local tLbl = Instance.new("TextLabel", toast)
    tLbl.Size = UDim2.new(1, -20, 0, 15)
    tLbl.Position = UDim2.new(0, 10, 0, 6)
    tLbl.BackgroundTransparency = 1
    tLbl.Text = tostring(titleText)
    tLbl.Font = Enum.Font.GothamBold
    tLbl.TextSize = 10.5
    tLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    tLbl.TextXAlignment = Enum.TextXAlignment.Left

    local mLbl = Instance.new("TextLabel", toast)
    mLbl.Size = UDim2.new(1, -20, 0, 14)
    mLbl.Position = UDim2.new(0, 10, 0, 22)
    mLbl.BackgroundTransparency = 1
    mLbl.Text = tostring(msgText)
    mLbl.Font = Enum.Font.Gotham
    mLbl.TextSize = 9
    mLbl.TextColor3 = Color3.fromRGB(185, 180, 200)
    mLbl.TextXAlignment = Enum.TextXAlignment.Left

    activeToast = toast
    activeToastTimer = task.delay(duration, function()
        if toast and toast.Parent then
            local outTween = TweenService:Create(toast, TWEEN_CLOSE, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0) })
            outTween:Play()
            outTween.Completed:Wait()
            if toast and toast.Parent then toast:Destroy() end
            if activeToast == toast then activeToast = nil end
        end
    end)
end

-- Floating Open Button
local FloatingOpen = Instance.new("ImageButton", ScreenGui)
FloatingOpen.Name = "FloatingOpen"
FloatingOpen.Size = UDim2.new(0, 44, 0, 44)
FloatingOpen.Position = UDim2.new(0, 15, 0.2, 0)
FloatingOpen.BackgroundColor3 = Color3.fromRGB(12, 10, 18)
FloatingOpen.BackgroundTransparency = 0.25
FloatingOpen.BorderSizePixel = 0
FloatingOpen.Image = GetLogoAsset()
FloatingOpen.ScaleType = Enum.ScaleType.Crop
FloatingOpen.AutoButtonColor = false
FloatingOpen.ZIndex = 100
FloatingOpen.Visible = false
Instance.new("UICorner", FloatingOpen).CornerRadius = UDim.new(0, 10)
local floatStroke = Instance.new("UIStroke", FloatingOpen)
floatStroke.Thickness = 1.2
RegisterThemeStroke(floatStroke)

-- Main Window (Compact 440x300)
local Main = Instance.new("Frame", ScreenGui)
Main.Name = "InfinityScripts_MainWindow"
Main.Visible = false
Main.Size = UDim2.new(0, 440, 0, 300)
Main.Position = UDim2.new(0.5, -220, 0.5, -150)
Main.BackgroundColor3 = Color3.fromRGB(10, 8, 16)
Main.BackgroundTransparency = 0.2
Main.BorderSizePixel = 0
Main.ClipsDescendants = true
Main.Active = true
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 20)

local MainScale = Instance.new("UIScale", Main)
MainScale.Scale = 1

local function UpdateMobileScale()
    local vp = Camera and Camera.ViewportSize or Vector2.new(1280, 720)
    local sx = (vp.X - 24) / 440
    local sy = (vp.Y - 24) / 300
    MainScale.Scale = math.clamp(math.min(sx, sy), 0.65, 1)
end
UpdateMobileScale()
if Camera then
    TrackConn(Camera:GetPropertyChangedSignal("ViewportSize"):Connect(UpdateMobileScale))
end

local MainStroke = Instance.new("UIStroke", Main)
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
WallpaperImage.ZIndex = 0
Instance.new("UICorner", WallpaperImage).CornerRadius = UDim.new(0, 20)

local WallpaperDimOverlay = Instance.new("Frame", Main)
WallpaperDimOverlay.Name = "WallpaperDimOverlay"
WallpaperDimOverlay.Size = UDim2.new(1, 0, 1, 0)
WallpaperDimOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
WallpaperDimOverlay.BackgroundTransparency = 0.35
WallpaperDimOverlay.BorderSizePixel = 0
WallpaperDimOverlay.ZIndex = 1
Instance.new("UICorner", WallpaperDimOverlay).CornerRadius = UDim.new(0, 20)

local function SetWallpaper(index)
    currentBgIdx = ((index - 1) % #WALLPAPERS) + 1
    local wp = WALLPAPERS[currentBgIdx]
    for _, fn in ipairs(WallpaperListeners) do
        pcall(fn, currentBgIdx, wp)
    end
    if not wp.id or wp.id == "" then
        WallpaperImage.Image = ""
        WallpaperImage.ImageTransparency = 1
    else
        WallpaperImage.Image = wp.id
        WallpaperImage.ImageTransparency = 0
        pcall(function() ContentProvider:PreloadAsync({ WallpaperImage }) end)
    end
    if not suspendSave and TriggerAutoSave then TriggerAutoSave() end
end

-- Pooled Rain Layer
local rainContainer = Instance.new("Frame", Main)
rainContainer.Name = "RainLayer"
rainContainer.Size = UDim2.new(1, 0, 1, 0)
rainContainer.BackgroundTransparency = 1
rainContainer.ClipsDescendants = true
rainContainer.ZIndex = 2

local RainEnabled = true
local MaxRainDrops = 12
local RainPoolCapacity = 24
local rainPool = {}
local dropTweens = {}
local rainActive = false

for i = 1, RainPoolCapacity do
    local drop = Instance.new("Frame", rainContainer)
    drop.Size = UDim2.new(0, 2, 0, 18)
    drop.Position = UDim2.new(0, 0, -0.2, 0)
    drop.BackgroundColor3 = CurrentAccent
    drop.BackgroundTransparency = 1
    drop.BorderSizePixel = 0
    drop.Visible = false
    Instance.new("UICorner", drop).CornerRadius = UDim.new(1, 0)
    rainPool[i] = drop
end

local function StopRain()
    rainActive = false
    for i, drop in ipairs(rainPool) do
        if dropTweens[i] then
            pcall(function() dropTweens[i]:Cancel() end)
            dropTweens[i] = nil
        end
        drop.Visible = false
    end
end

local function AnimateDrop(idx)
    if not IsScriptRunning or not Main.Visible or not RainEnabled or idx > MaxRainDrops then
        if rainPool[idx] then rainPool[idx].Visible = false end
        return
    end
    local drop = rainPool[idx]
    local startX = math.random(2, 98) / 100
    local endX = startX - (math.random(3, 8) / 100)
    local duration = math.random(5, 10) / 10

    drop.Size = UDim2.new(0, 2, 0, math.random(14, 24))
    drop.Position = UDim2.new(startX, 0, -0.15, 0)
    drop.BackgroundColor3 = CurrentAccent
    drop.BackgroundTransparency = math.random(3, 6) / 10
    drop.Visible = true

    if dropTweens[idx] then pcall(function() dropTweens[idx]:Cancel() end) end
    local tw = TweenService:Create(drop, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
        Position = UDim2.new(endX, 0, 1.15, 0),
        BackgroundTransparency = 1
    })
    dropTweens[idx] = tw
    tw.Completed:Connect(function(state)
        if state == Enum.PlaybackState.Completed and IsScriptRunning and Main.Visible and RainEnabled and idx <= MaxRainDrops then
            AnimateDrop(idx)
        else
            drop.Visible = false
        end
    end)
    tw:Play()
end

local function StartRain()
    if rainActive or not IsScriptRunning or not Main.Visible or not RainEnabled then return end
    rainActive = true
    for i = 1, math.clamp(MaxRainDrops, 1, RainPoolCapacity) do
        task.delay((i - 1) * 0.06, function()
            if rainActive and Main.Visible and RainEnabled and i <= MaxRainDrops then
                AnimateDrop(i)
            end
        end)
    end
end

TrackConn(Main:GetPropertyChangedSignal("Visible"):Connect(function()
    if Main.Visible and RainEnabled then StartRain() else StopRain() end
end))

-- Header
local Header = Instance.new("Frame", Main)
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 42)
Header.BackgroundTransparency = 1
Header.ZIndex = 15

local LogoBadge = Instance.new("ImageLabel", Header)
LogoBadge.Size = UDim2.new(0, 24, 0, 24)
LogoBadge.Position = UDim2.new(0, 14, 0.5, -12)
LogoBadge.BackgroundColor3 = Color3.fromRGB(16, 14, 24)
LogoBadge.Image = GetLogoAsset()
LogoBadge.ScaleType = Enum.ScaleType.Crop
LogoBadge.ZIndex = 16
Instance.new("UICorner", LogoBadge).CornerRadius = UDim.new(0, 6)
local logoStroke = Instance.new("UIStroke", LogoBadge)
logoStroke.Thickness = 1
RegisterThemeStroke(logoStroke)

local TitleLabel = Instance.new("TextLabel", Header)
TitleLabel.Position = UDim2.new(0, 45, 0, 6)
TitleLabel.Size = UDim2.new(0, 220, 0, 16)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = APP_TITLE .. "  •  " .. APP_VERSION
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 12.5
TitleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.ZIndex = 16

local SubLabel = Instance.new("TextLabel", Header)
SubLabel.Position = UDim2.new(0, 45, 0, 22)
SubLabel.Size = UDim2.new(0, 180, 0, 12)
SubLabel.BackgroundTransparency = 1
SubLabel.Text = "PvP Suite  •  by " .. APP_AUTHOR
SubLabel.Font = Enum.Font.GothamMedium
SubLabel.TextSize = 8.5
SubLabel.TextColor3 = Color3.fromRGB(190, 185, 210)
SubLabel.TextXAlignment = Enum.TextXAlignment.Left
SubLabel.ZIndex = 16

local function MinimizeUI()
    local t = TweenService:Create(Main, TWEEN_CLOSE, { Size = UDim2.new(0, 0, 0, 0), Position = UDim2.new(0.5, 0, 0.5, 0) })
    t:Play()
    t.Completed:Wait()
    Main.Visible = false
    FloatingOpen.Visible = true
end

local function MaximizeUI()
    FloatingOpen.Visible = false
    Main.Size = UDim2.new(0, 0, 0, 0)
    Main.Position = UDim2.new(0.5, 0, 0.5, 0)
    Main.Visible = true
    TweenService:Create(Main, TWEEN_OPEN, { Size = UDim2.new(0, 440, 0, 300), Position = UDim2.new(0.5, -220, 0.5, -150) }):Play()
end

local function CloseUI()
    IsScriptRunning = false
    StopRain()
    for _, c in ipairs(ActiveConnections) do pcall(function() c:Disconnect() end) end
    pcall(function() ScreenGui:Destroy() end)
end

local function CreateHeaderBtn(symbol, offsetRight, color, callback)
    local btn = Instance.new("TextButton", Header)
    btn.Size = UDim2.new(0, 24, 0, 24)
    btn.Position = UDim2.new(1, offsetRight, 0.5, -12)
    btn.BackgroundColor3 = Color3.fromRGB(16, 14, 24)
    btn.BackgroundTransparency = 0.45
    btn.Text = symbol
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.TextColor3 = color
    btn.AutoButtonColor = false
    btn.ZIndex = 16
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
    local s = Instance.new("UIStroke", btn)
    s.Color = color
    s.Thickness = 1
    ConnectButton(btn, callback)
end

CreateHeaderBtn("-", -60, Color3.fromRGB(255, 255, 255), MinimizeUI)
CreateHeaderBtn("X", -30, Color3.fromRGB(255, 75, 75), CloseUI)
ConnectButton(FloatingOpen, MaximizeUI)

-- Dragging
local dragging = false
local dragStart = Vector2.zero
local startPos = UDim2.new()

TrackConn(Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = Main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end))

TrackConn(UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType.Touch) then
        local delta = input.Position - dragStart
        Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end))

-- Dock & Pages
local BottomDock = Instance.new("ScrollingFrame", Main)
BottomDock.Name = "SideDock"
BottomDock.Size = UDim2.new(0, 102, 1, -52)
BottomDock.Position = UDim2.new(0, 8, 0, 44)
BottomDock.BackgroundColor3 = Color3.fromRGB(12, 10, 18)
BottomDock.BackgroundTransparency = 0.55
BottomDock.BorderSizePixel = 0
BottomDock.ScrollBarThickness = 0
BottomDock.CanvasSize = UDim2.new(0, 0, 0, 240)
BottomDock.ZIndex = 15
Instance.new("UICorner", BottomDock).CornerRadius = UDim.new(0, 14)

local dockStroke = Instance.new("UIStroke", BottomDock)
dockStroke.Thickness = 1.1
dockStroke.Transparency = 0.45
RegisterThemeStroke(dockStroke)

local dockPad = Instance.new("UIPadding", BottomDock)
dockPad.PaddingTop = UDim.new(0, 6)
dockPad.PaddingBottom = UDim.new(0, 6)
dockPad.PaddingLeft = UDim.new(0, 4)
dockPad.PaddingRight = UDim.new(0, 4)

local dockLayout = Instance.new("UIListLayout", BottomDock)
dockLayout.SortOrder = Enum.SortOrder.LayoutOrder
dockLayout.Padding = UDim.new(0, 4)
TrackConn(dockLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    BottomDock.CanvasSize = UDim2.new(0, 0, 0, dockLayout.AbsoluteContentSize.Y + 12)
end))

local PageContainer = Instance.new("Frame", Main)
PageContainer.Name = "PageContainer"
PageContainer.Size = UDim2.new(1, -122, 1, -52)
PageContainer.Position = UDim2.new(0, 114, 0, 44)
PageContainer.BackgroundTransparency = 1
PageContainer.ZIndex = 10

local Pages = {}
local DockButtons = {}

local function SelectTab(tabId)
    for id, page in pairs(Pages) do
        local active = (id == tabId)
        page.Visible = active
        if active then page.CanvasPosition = Vector2.zero end

        local d = DockButtons[id]
        if d then
            TweenService:Create(d.btn, TWEEN_FAST, {
                BackgroundColor3 = active and CurrentAccent or Color3.fromRGB(20, 16, 32),
                BackgroundTransparency = active and 0.72 or 0.55
            }):Play()
            TweenService:Create(d.pill, TWEEN_FAST, {
                BackgroundTransparency = active and 0 or 1
            }):Play()
            d.label.TextColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(215, 210, 235)
        end
    end
end

local function CreateTab(tabId, tabName, orderIdx)
    local page = Instance.new("ScrollingFrame", PageContainer)
    page.Name = tabId .. "Page"
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.ScrollBarThickness = 4
    page.ScrollBarImageColor3 = CurrentAccent
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.Visible = false
    page.ZIndex = 10

    local pList = Instance.new("UIListLayout", page)
    pList.SortOrder = Enum.SortOrder.LayoutOrder
    pList.Padding = UDim.new(0, 6)

    local pPad = Instance.new("UIPadding", page)
    pPad.PaddingRight = UDim.new(0, 4)
    pPad.PaddingBottom = UDim.new(0, 8)

    local btn = Instance.new("TextButton", BottomDock)
    btn.Name = "Tab_" .. tabId
    btn.LayoutOrder = orderIdx
    btn.Size = UDim2.new(1, 0, 0, 28)
    btn.BackgroundColor3 = Color3.fromRGB(20, 16, 32)
    btn.BackgroundTransparency = 0.55
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.ZIndex = 16
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

    local pill = Instance.new("Frame", btn)
    pill.Size = UDim2.new(0, 3, 0, 14)
    pill.Position = UDim2.new(0, 2, 0.5, -7)
    pill.BackgroundTransparency = 1
    pill.ZIndex = 17
    Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)
    RegisterThemeFill(pill)

    local lbl = Instance.new("TextLabel", btn)
    lbl.Size = UDim2.new(1, -12, 1, 0)
    lbl.Position = UDim2.new(0, 10, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = tabName
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 9.5
    lbl.TextColor3 = Color3.fromRGB(215, 210, 235)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 17

    ConnectButton(btn, function() SelectTab(tabId) end)

    Pages[tabId] = page
    DockButtons[tabId] = { btn = btn, pill = pill, label = lbl }
    return page
end

-- Builders
local function CreateCard(parent, title)
    local card = Instance.new("Frame", parent)
    card.Size = UDim2.new(1, 0, 0, 0)
    card.AutomaticSize = Enum.AutomaticSize.Y
    card.BackgroundColor3 = Color3.fromRGB(14, 12, 22)
    card.BackgroundTransparency = 0.55
    card.ZIndex = 11
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

    local stroke = Instance.new("UIStroke", card)
    stroke.Thickness = 0.9
    stroke.Transparency = 0.6
    RegisterThemeStroke(stroke)

    local pad = Instance.new("UIPadding", card)
    pad.PaddingTop = UDim.new(0, 7)
    pad.PaddingBottom = UDim.new(0, 7)
    pad.PaddingLeft = UDim.new(0, 8)
    pad.PaddingRight = UDim.new(0, 8)

    local layout = Instance.new("UIListLayout", card)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 5)

    if title then
        local hdr = Instance.new("TextLabel", card)
        hdr.LayoutOrder = 0
        hdr.Size = UDim2.new(1, 0, 0, 14)
        hdr.BackgroundTransparency = 1
        hdr.Text = title
        hdr.Font = Enum.Font.GothamBold
        hdr.TextSize = 9.5
        hdr.TextXAlignment = Enum.TextXAlignment.Left
        hdr.ZIndex = 12
        RegisterThemeText(hdr)
    end

    return card
end

local function AddButton(card, text, callback)
    local btn = Instance.new("TextButton", card)
    btn.Size = UDim2.new(1, 0, 0, 26)
    btn.BackgroundColor3 = Color3.fromRGB(22, 18, 34)
    btn.BackgroundTransparency = 0.45
    btn.Text = text
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 9
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.AutoButtonColor = false
    btn.ZIndex = 12
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

    local s = Instance.new("UIStroke", btn)
    s.Thickness = 0.9
    s.Transparency = 0.45
    RegisterThemeStroke(s)

    ConnectButton(btn, callback)
    return btn
end

local function AddToggle(card, title, desc, defaultState, callback)
    local state = defaultState or false

    local row = Instance.new("TextButton", card)
    row.Size = UDim2.new(1, 0, 0, desc and 34 or 26)
    row.BackgroundColor3 = Color3.fromRGB(18, 15, 28)
    row.BackgroundTransparency = 0.55
    row.Text = ""
    row.AutoButtonColor = false
    row.ZIndex = 12
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

    local tLbl = Instance.new("TextLabel", row)
    tLbl.Size = UDim2.new(1, -44, 0, 13)
    tLbl.Position = UDim2.new(0, 8, 0, desc and 4 or 6)
    tLbl.BackgroundTransparency = 1
    tLbl.Text = title
    tLbl.Font = Enum.Font.GothamBold
    tLbl.TextSize = 9
    tLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.ZIndex = 13

    if desc then
        local dLbl = Instance.new("TextLabel", row)
        dLbl.Size = UDim2.new(1, -44, 0, 11)
        dLbl.Position = UDim2.new(0, 8, 0, 18)
        dLbl.BackgroundTransparency = 1
        dLbl.Text = desc
        dLbl.Font = Enum.Font.Gotham
        dLbl.TextSize = 7.8
        dLbl.TextColor3 = Color3.fromRGB(155, 150, 175)
        dLbl.TextXAlignment = Enum.TextXAlignment.Left
        dLbl.ZIndex = 13
    end

    local switch = Instance.new("Frame", row)
    switch.Size = UDim2.new(0, 32, 0, 16)
    switch.Position = UDim2.new(1, -40, 0.5, -8)
    switch.BackgroundColor3 = state and CurrentAccent or Color3.fromRGB(32, 28, 44)
    switch.ZIndex = 13
    Instance.new("UICorner", switch).CornerRadius = UDim.new(1, 0)
    SetActiveToggle(switch, state)

    local knob = Instance.new("Frame", switch)
    knob.Size = UDim2.new(0, 12, 0, 12)
    knob.Position = state and UDim2.new(1, -14, 0.5, -6) or UDim2.new(0, 2, 0.5, -6)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.ZIndex = 14
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local function setState(nextVal, fireCb)
        state = not not nextVal
        SetActiveToggle(switch, state)
        TweenService:Create(switch, TWEEN_FAST, { BackgroundColor3 = state and CurrentAccent or Color3.fromRGB(32, 28, 44) }):Play()
        TweenService:Create(knob, TWEEN_FAST, { Position = state and UDim2.new(1, -14, 0.5, -6) or UDim2.new(0, 2, 0.5, -6) }):Play()
        if fireCb and callback then pcall(callback, state) end
        if not suspendSave and TriggerAutoSave then TriggerAutoSave() end
    end

    ConnectButton(row, function() setState(not state, true) end)
    return { SetState = setState, GetState = function() return state end }
end

local function AddChoice(card, label, values, defaultIdx, callback)
    local idx = defaultIdx or 1

    local btn = Instance.new("TextButton", card)
    btn.Size = UDim2.new(1, 0, 0, 26)
    btn.BackgroundColor3 = Color3.fromRGB(20, 16, 30)
    btn.BackgroundTransparency = 0.5
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.ZIndex = 12
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

    local lbl = Instance.new("TextLabel", btn)
    lbl.Size = UDim2.new(0.52, -8, 1, 0)
    lbl.Position = UDim2.new(0, 8, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 9
    lbl.TextColor3 = Color3.fromRGB(235, 230, 250)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 13

    local valLbl = Instance.new("TextLabel", btn)
    valLbl.Size = UDim2.new(0.48, -10, 1, 0)
    valLbl.Position = UDim2.new(0.52, 0, 0, 0)
    valLbl.BackgroundTransparency = 1
    valLbl.Font = Enum.Font.GothamBold
    valLbl.TextSize = 8.5
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    valLbl.ZIndex = 13
    RegisterThemeText(valLbl)

    local function refresh()
        valLbl.Text = tostring(values[idx]) .. "  ›"
    end
    refresh()
    table.insert(ChoiceRefresherList, refresh)

    ConnectButton(btn, function()
        idx = (idx % #values) + 1
        refresh()
        if callback then pcall(callback, values[idx], idx) end
        if not suspendSave and TriggerAutoSave then TriggerAutoSave() end
    end)

    return {
        SetIndex = function(newIdx, fireCb)
            idx = math.clamp(tonumber(newIdx) or 1, 1, #values)
            refresh()
            if fireCb and callback then pcall(callback, values[idx], idx) end
        end
    }
end

-- ============================================================
-- BUILD PVP TABS
-- ============================================================
local HomePage = CreateTab("Home", "Home", 1)
local AimPage = CreateTab("Aim", "Aim / Lock", 2)
local CombatPage = CreateTab("Combat", "Combat", 3)
local MovePage = CreateTab("Mobility", "Mobility", 4)
local VisualsPage = CreateTab("Visuals", "Visuals", 5)
local ThemesPage = CreateTab("Themes", "Themes", 6)

-- Home Tab
do
    local card = CreateCard(HomePage, "Match & Telemetry")
    local infoLbl = Instance.new("TextLabel", card)
    infoLbl.Size = UDim2.new(1, 0, 0, 16)
    infoLbl.BackgroundTransparency = 1
    infoLbl.Text = "Player: " .. (LocalPlayer and LocalPlayer.Name or "Unknown") .. "  |  Mode: PvP"
    infoLbl.Font = Enum.Font.GothamSemibold
    infoLbl.TextSize = 8.5
    infoLbl.TextColor3 = Color3.fromRGB(220, 215, 235)
    infoLbl.TextXAlignment = Enum.TextXAlignment.Left
    infoLbl.ZIndex = 12

    local perfLbl = Instance.new("TextLabel", card)
    perfLbl.Size = UDim2.new(1, 0, 0, 16)
    perfLbl.BackgroundTransparency = 1
    perfLbl.Text = "FPS: --  |  Ping: --ms  |  Enemies: " .. tostring(math.max(#Players:GetPlayers() - 1, 0))
    perfLbl.Font = Enum.Font.GothamBold
    perfLbl.TextSize = 8.5
    perfLbl.TextXAlignment = Enum.TextXAlignment.Left
    perfLbl.ZIndex = 12
    RegisterThemeText(perfLbl)

    AddButton(card, "Copy JobId", function()
        if setclipboard then
            pcall(setclipboard, tostring(game.JobId))
            Notify("PvP", "Server JobId copied.")
        end
    end)

    AddButton(card, "Hop / Rejoin Server", function()
        pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer) end)
    end)

    task.spawn(function()
        local frames = 0
        local last = os.clock()
        TrackConn(RunService.RenderStepped:Connect(function()
            frames += 1
        end))
        while IsScriptRunning do
            local now = os.clock()
            local fps = math.floor(frames / math.max(now - last, 0.01))
            frames = 0
            last = now

            local ping = 0
            pcall(function()
                local pItem = Stats.Network.ServerStatsItem["Data Ping"]
                if pItem then ping = math.floor(pItem:GetValue()) end
            end)
            if perfLbl and perfLbl.Parent then
                local enemies = math.max(#Players:GetPlayers() - 1, 0)
                perfLbl.Text = string.format("FPS: %d  |  Ping: %dms  |  Enemies: %d", fps, ping, enemies)
            end
            task.wait(1)
        end
    end)
end

-- Aim / Lock Tab
do
    local card = CreateCard(AimPage, "Target Lock & Aim")
    AddToggle(card, "CamLock", "Lock camera onto selected PvP target", false, function(state)
        _G.InfinityScripts.PvP.CamLock = state
        Notify("Aim", "CamLock " .. (state and "Enabled" or "Disabled"))
    end)
    AddToggle(card, "Silent Aim", "Redirect ranged/skill aim toward target", false, function(state)
        _G.InfinityScripts.PvP.SilentAim = state
        Notify("Aim", "Silent Aim " .. (state and "Enabled" or "Disabled"))
    end)
    AddChoice(card, "Priority", { "Closest", "Lowest HP", "Highest Bounty" }, 1, function(val)
        _G.InfinityScripts.PvP.TargetPriority = val
        Notify("Aim", "Priority: " .. val)
    end)
end

-- Combat Tab
do
    local card = CreateCard(CombatPage, "Duel & Burst")
    AddToggle(card, "Fast Attack", "Reduce melee/skill cooldown delay", false, function(state)
        _G.InfinityScripts.PvP.FastAttack = state
        Notify("Combat", "Fast Attack " .. (state and "Enabled" or "Disabled"))
    end)
    AddToggle(card, "Auto Buso", "Keep armament haki active in fights", false, function(state)
        _G.InfinityScripts.PvP.AutoBuso = state
        Notify("Combat", "Auto Buso " .. (state and "Enabled" or "Disabled"))
    end)
    AddToggle(card, "Auto Ken Dodge", "Toggle observation dodge during pressure", false, function(state)
        _G.InfinityScripts.PvP.KenDodge = state
        Notify("Combat", "Auto Ken " .. (state and "Enabled" or "Disabled"))
    end)
    AddToggle(card, "Auto V4 Awakening", "Trigger race awakening when meter is full", false, function(state)
        _G.InfinityScripts.PvP.AutoV4 = state
        Notify("Combat", "Auto V4 " .. (state and "Enabled" or "Disabled"))
    end)
end

-- Mobility Tab
do
    local card = CreateCard(MovePage, "Air & Dash Mobility")
    AddToggle(card, "Infinite Geppo", "Unlimited mid-air jumps for chasing/kiting", false, function(state)
        _G.InfinityScripts.PvP.InfiniteGeppo = state
        Notify("Mobility", "Infinite Geppo " .. (state and "Enabled" or "Disabled"))
    end)
    AddToggle(card, "Soru Dash Boost", "Enhance dash burst speed & recovery", false, function(state)
        _G.InfinityScripts.PvP.SoruBoost = state
        Notify("Mobility", "Soru Boost " .. (state and "Enabled" or "Disabled"))
    end)
    AddToggle(card, "NoClip", "Pass through obstacles while repositioning", false, function(state)
        _G.InfinityScripts.PvP.NoClip = state
        Notify("Mobility", "NoClip " .. (state and "Enabled" or "Disabled"))
    end)
end

-- Visuals Tab
do
    local card = CreateCard(VisualsPage, "Enemy Awareness")
    AddToggle(card, "Player ESP", "Highlight enemy players & distance", false, function(state)
        _G.InfinityScripts.PvP.PlayerESP = state
        Notify("Visuals", "Player ESP " .. (state and "Enabled" or "Disabled"))
    end)
    AddToggle(card, "HP / Target Tracers", "Show health state & directional indicators", false, function(state)
        _G.InfinityScripts.PvP.HealthTracers = state
        Notify("Visuals", "Tracers " .. (state and "Enabled" or "Disabled"))
    end)
end

-- Themes Tab
do
    local card = CreateCard(ThemesPage, "Theme & Appearance")
    AddChoice(card, "Accent Theme", THEME_ORDER, 8, function(val)
        ApplyTheme(val)
        Notify("Theme", "Switched to " .. val)
    end)

    local wpNames = {}
    for _, wp in ipairs(WALLPAPERS) do table.insert(wpNames, wp.name) end
    AddChoice(card, "Wallpaper", wpNames, 1, function(_, idx)
        SetWallpaper(idx)
        Notify("Wallpaper", "Wallpaper updated")
    end)

    AddToggle(card, "Rain Effect", "Toggle background rain pool", RainEnabled, function(state)
        RainEnabled = state
        if state and Main.Visible then StartRain() else StopRain() end
    end)

    AddChoice(card, "Font", FONT_ORDER, 1, function(val)
        ApplyFont(val)
    end)
end

-- Config Persistence
local CONFIG_FILE = "InfinityScripts_PvP_Config.json"
local function SaveConfig()
    local writeFn = writefile or (syn and syn.writefile)
    if not writeFn then return end
    pcall(function()
        writeFn(CONFIG_FILE, HttpService:JSONEncode({
            Theme = CurrentThemeName,
            WallpaperIdx = currentBgIdx,
            Font = CurrentFontName,
            RainEnabled = RainEnabled,
            PvP = _G.InfinityScripts.PvP
        }))
    end)
end

TriggerAutoSave = function()
    task.defer(SaveConfig)
end

local function LoadConfig()
    local readFn = readfile or (syn and syn.readfile)
    if not (exIsFile and readFn) then return end
    suspendSave = true
    pcall(function()
        if exIsFile(CONFIG_FILE) then
            local raw = readFn(CONFIG_FILE)
            local data = HttpService:JSONDecode(raw)
            if type(data) == "table" then
                if data.Theme and THEMES[data.Theme] then ApplyTheme(data.Theme) end
                if data.WallpaperIdx then SetWallpaper(data.WallpaperIdx) end
                if data.Font then ApplyFont(data.Font) end
                if type(data.RainEnabled) == "boolean" then RainEnabled = data.RainEnabled end
                if type(data.PvP) == "table" then
                    for k, v in pairs(data.PvP) do _G.InfinityScripts.PvP[k] = v end
                end
            end
        end
    end)
    suspendSave = false
end

-- Init
SelectTab("Home")
LoadConfig()
Main.Visible = true
if RainEnabled then StartRain() end
Notify(APP_TITLE, APP_VERSION .. " loaded.")

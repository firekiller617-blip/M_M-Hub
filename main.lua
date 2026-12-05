--[[
    ETHEREAL HUB | Modular UI Foundation
    Liquid Glass Theme with Dynamic Themes, Static Wallpapers, and Modular Engine
    Author: Ethereal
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

local APP_TITLE = "ETHEREAL HUB"
local APP_VERSION = "v1.0"
local APP_AUTHOR = "Ethereal"
local DEFAULT_WALLPAPER_ID = "rbxassetid://103674761222554"
local DEFAULT_LOGO_ID = "rbxassetid://133155251609559"
local MODULE_BASE_URL = "" -- Set to raw base URL if loading remote modules, e.g. "https://raw.githubusercontent.com/<user>/<repo>/main"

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
        if now - lastActivation < 0.28 then return end
        lastActivation = now
        if callback then
            task.spawn(function()
                local ok, err = pcall(callback)
                if not ok then
                    warn("[ETHEREAL HUB] Button callback error: " .. tostring(err))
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
            if old.Name:find("EtherealHub") then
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
    ["Purple"]   = Color3.fromRGB(138, 43, 226),
    ["Blue"]     = Color3.fromRGB(59, 130, 246),
    ["Pink"]     = Color3.fromRGB(236, 72, 153),
    ["Green"]    = Color3.fromRGB(16, 185, 129),
    ["Yellow"]   = Color3.fromRGB(234, 179, 8),
    ["Orange"]   = Color3.fromRGB(249, 115, 22),
    ["Red"]      = Color3.fromRGB(239, 68, 68),
    ["Cyan"]     = Color3.fromRGB(6, 182, 212),
    ["White"]    = Color3.fromRGB(255, 255, 255),
    ["Rainbow"]  = Color3.fromRGB(138, 43, 226),
}
local THEME_ORDER = { "Purple", "Blue", "Pink", "Green", "Yellow", "Orange", "Red", "Cyan", "White", "Rainbow" }
local CurrentThemeName = "White"
local CurrentAccent = THEMES.White
local IsRainbowTheme = false
local RainbowSpeed = 0.4

local ThemeStrokes = {}
local ThemeTexts = {}
local ThemeButtons = {}
local ThemeFills = {}
local ActiveToggles = {}
local ToggleControls = {}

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

-- ============================================================
-- ASSET RESOLVER & GETCUSTOMASSET PIPELINE
-- ============================================================
local exGetCustomAsset = getcustomasset or getsynasset or (syn and syn.get_custom_asset)
local exIsFile = isfile or is_file or (syn and syn.isfile)
local exWriteFile = writefile or (syn and syn.writefile)
local exMakeFolder = makefolder or make_folder or (syn and syn.makefolder)
local exRequest = request or http_request or (syn and syn.request) or (http and http.request)

local function SafeHttpGet(url)
    if not url or url == "" then return nil end
    local okHttp, body = pcall(function()
        return game:HttpGet(url, true)
    end)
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
    if not exGetCustomAsset or not exIsFile then
        return fallbackAssetId
    end

    local candidatePaths = {
        relativePath,
        "EtherealHub/" .. relativePath,
        "EtherealHub/assets/" .. relativePath:gsub("^assets/", ""),
        "assets/" .. relativePath:gsub("^assets/", ""),
        relativePath:gsub(".+/", "")
    }

    for _, path in ipairs(candidatePaths) do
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

local CachedLogoAsset = nil
local function GetLogoAsset()
    if CachedLogoAsset then return CachedLogoAsset end
    local localLogo = ResolveCustomAsset("assets/ethereal_logo.png", nil)
    if localLogo then
        CachedLogoAsset = localLogo
        return localLogo
    end
    CachedLogoAsset = DEFAULT_LOGO_ID
    return DEFAULT_LOGO_ID
end

local CachedCreatorAsset = nil
local function GetCreatorAsset()
    if CachedCreatorAsset then return CachedCreatorAsset end
    local localAsset = ResolveCustomAsset("assets/ethereal_creator.png", nil)
    if localAsset then
        CachedCreatorAsset = localAsset
        return localAsset
    end
    CachedCreatorAsset = DEFAULT_LOGO_ID
    return DEFAULT_LOGO_ID
end

-- ============================================================
-- MODULE LOADER (Local Disk First, Optional Remote Base URL)
-- ============================================================
local LoadedModules = {}

local function RequireModule(relPath)
    if LoadedModules[relPath] then
        return LoadedModules[relPath]
    end

    local candidatePaths = {
        relPath,
        "EtherealHub/" .. relPath,
        "assets/" .. relPath,
        "modules/" .. relPath:gsub("^modules/", ""),
    }

    local readfileFn = readfile or (syn and syn.readfile)
    if exIsFile and readfileFn then
        for _, path in ipairs(candidatePaths) do
            local okCheck, exists = pcall(exIsFile, path)
            if okCheck and exists then
                local okRead, content = pcall(readfileFn, path)
                if okRead and content and #content > 0 then
                    local okCompile, fn = pcall(loadstring, content)
                    if okCompile and fn then
                        local okRun, result = pcall(fn)
                        if okRun and result then
                            LoadedModules[relPath] = result
                            return result
                        end
                    end
                end
            end
        end
    end

    if MODULE_BASE_URL ~= "" then
        local cacheBuster = tostring(os.time()) .. "_" .. tostring(math.random(1000, 9999))
        local remoteUrl = MODULE_BASE_URL .. "/" .. relPath .. "?t=" .. cacheBuster
        local body = SafeHttpGet(remoteUrl)
        if body and #body > 50 then
            local okCompile, fn = pcall(loadstring, body)
            if okCompile and fn then
                local okRun, result = pcall(fn)
                if okRun and result then
                    LoadedModules[relPath] = result
                    pcall(function()
                        if exMakeFolder then pcall(exMakeFolder, "EtherealHub") end
                        if exWriteFile then exWriteFile("EtherealHub/" .. relPath, body) end
                    end)
                    return result
                end
            end
        end
    end

    return nil
end

_G.EtherealHub = {
    Title = APP_TITLE,
    Version = APP_VERSION,
    Author = APP_AUTHOR,
    Settings = {
        Aim = {
            Priority = "Nearest",
            Mode = "360",
            MaxRange = 1000,
            TargetPart = "HumanoidRootPart",
        },
        FOV = {
            Radius = 100,
            Mode = "Center",
            Color = Color3.fromRGB(255, 255, 255),
        },
    },
    Require = function(_, path)
        return RequireModule(path)
    end,
}

if getgenv then
    pcall(function()
        getgenv().EtherealHub = _G.EtherealHub
    end)
end

-- ============================================================
-- WALLPAPERS ENGINE
-- ============================================================
local WALLPAPERS = {
    { name = "Clean Dark Glass (Default)", file = nil, id = "" },
    { name = "Ashen One", file = nil, id = DEFAULT_WALLPAPER_ID },
    { name = "Neon Purple Midnight", file = "purple_midnight.jpg", id = "rbxassetid://129497751007547" },
    { name = "Cyberpunk Megalopolis", file = "cyberpunk_megalopolis.jpg", id = "rbxassetid://122087867919987" },
    { name = "Green Night Driving", file = "green_night_driving.jpg", id = "rbxassetid://127123211876541" },
    { name = "Shorekeeper Blue Sea", file = "shorekeeper.jpg", id = "rbxassetid://129497751007547" },
}
local currentBgIdx = 1
local ResolvedWallpaperCache = {}
local WallpaperListeners = {}

local function RegisterWallpaperListener(fn)
    table.insert(WallpaperListeners, fn)
end

local function ResolveWallpaperAsset(wp)
    if not wp then return DEFAULT_WALLPAPER_ID end
    if wp.id == "" then return "" end
    if ResolvedWallpaperCache[wp.name] then
        return ResolvedWallpaperCache[wp.name]
    end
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

-- ============================================================
-- CINEMATIC INTRO
-- ============================================================
local function playCinematicIntro(onFinish)
    local introGui = Instance.new("ScreenGui")
    introGui.Name = "EtherealHub_IntroGui"
    introGui.DisplayOrder = 999999
    introGui.IgnoreGuiInset = true
    introGui.ResetOnSpawn = false
    pcall(function()
        if syn and syn.protect_gui then syn.protect_gui(introGui) end
        introGui.Parent = parentGui
    end)

    local bg = Instance.new("Frame", introGui)
    bg.Size = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3 = Color3.fromRGB(4, 4, 8)
    bg.BackgroundTransparency = 0.2
    bg.BorderSizePixel = 0
    bg.Active = false

    local center = Instance.new("Frame", bg)
    center.AnchorPoint = Vector2.new(0.5, 0.5)
    center.Position = UDim2.new(0.5, 0, 0.5, 0)
    center.Size = UDim2.new(0, 360, 0, 130)
    center.BackgroundTransparency = 1

    local scale = Instance.new("UIScale", center)
    scale.Scale = 0.65

    local logoImg = Instance.new("ImageLabel", center)
    logoImg.Size = UDim2.new(0, 42, 0, 42)
    logoImg.Position = UDim2.new(0.5, -21, 0, 0)
    logoImg.BackgroundTransparency = 1
    logoImg.Image = GetLogoAsset()
    logoImg.ScaleType = Enum.ScaleType.Crop
    Instance.new("UICorner", logoImg).CornerRadius = UDim.new(0, 8)

    local title = Instance.new("TextLabel", center)
    title.Size = UDim2.new(1, 0, 0, 34)
    title.Position = UDim2.new(0, 0, 0, 46)
    title.BackgroundTransparency = 1
    title.Text = APP_TITLE
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 26
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextTransparency = 1

    local sub = Instance.new("TextLabel", center)
    sub.Size = UDim2.new(1, 0, 0, 20)
    sub.Position = UDim2.new(0, 0, 0, 80)
    sub.BackgroundTransparency = 1
    sub.Text = "by " .. APP_AUTHOR
    sub.Font = Enum.Font.GothamMedium
    sub.TextSize = 11
    sub.TextColor3 = Color3.fromRGB(255, 255, 255)
    sub.TextTransparency = 1

    local halo = Instance.new("Frame", bg)
    halo.AnchorPoint = Vector2.new(0.5, 0.5)
    halo.Position = UDim2.new(0.5, 0, 0.5, 0)
    halo.Size = UDim2.new(0, 80, 0, 80)
    halo.BackgroundTransparency = 1
    Instance.new("UICorner", halo).CornerRadius = UDim.new(1, 0)
    local haloStroke = Instance.new("UIStroke", halo)
    haloStroke.Color = CurrentAccent
    haloStroke.Thickness = 1.8
    haloStroke.Transparency = 0.2

    task.spawn(function()
        TweenService:Create(scale, TweenInfo.new(0.65, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.0 }):Play()
        TweenService:Create(title, TweenInfo.new(0.45), { TextTransparency = 0 }):Play()
        TweenService:Create(sub, TweenInfo.new(0.45), { TextTransparency = 0 }):Play()
        TweenService:Create(halo, TweenInfo.new(0.85, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = UDim2.new(0, 480, 0, 480) }):Play()
        TweenService:Create(haloStroke, TweenInfo.new(0.85), { Transparency = 1 }):Play()

        local elapsed = 0
        local minDuration = 1.5
        local maxWait = 6.0
        while elapsed < maxWait do
            if elapsed >= minDuration and uiReadyToOpen then
                break
            end
            task.wait(0.05)
            elapsed = elapsed + 0.05
        end

        TweenService:Create(scale, TweenInfo.new(0.4, Enum.EasingStyle.Quart, Enum.EasingDirection.In), { Scale = 1.25 }):Play()
        TweenService:Create(title, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
        TweenService:Create(sub, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
        TweenService:Create(logoImg, TweenInfo.new(0.35), { ImageTransparency = 1 }):Play()
        TweenService:Create(bg, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()

        task.wait(0.4)
        pcall(function() introGui:Destroy() end)
        if onFinish then onFinish() end
    end)
end

local Main = nil
local maximizeUI = nil
local Notify = nil
local introCompleted = false
local uiOpened = false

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
        print("[" .. APP_TITLE .. "] " .. APP_VERSION .. " initialized.")
    end
end

task.spawn(function()
    playCinematicIntro(function()
        introCompleted = true
        triggerUIOpen()
    end)
end)

task.delay(6.5, function()
    if not introCompleted then
        introCompleted = true
        triggerUIOpen()
    end
end)

-- ============================================================
-- UI FRAMEWORK: LIQUID GLASS COMPACT
-- ============================================================
ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "EtherealHub_UI"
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
    tLbl.Position = UDim2.new(0, 12, 0, 8)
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
    mLbl.TextColor3 = Color3.fromRGB(180, 175, 195)
    mLbl.TextXAlignment = Enum.TextXAlignment.Left

    activeToast = toast
    activeToastTimer = task.delay(duration, function()
        if toast and toast.Parent then
            TweenService:Create(toast, TweenInfo.new(0.25, Enum.EasingStyle.Quart), { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0) }):Play()
            task.wait(0.25)
            if toast and toast.Parent then toast:Destroy() end
            if activeToast == toast then activeToast = nil end
        end
    end)
end

local FloatingOpen = Instance.new("ImageButton", ScreenGui)
FloatingOpen.Name = "FloatingOpen"
FloatingOpen.Size = UDim2.new(0, 44, 0, 44)
FloatingOpen.Position = UDim2.new(0, 15, 0.20, 0)
FloatingOpen.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
FloatingOpen.BackgroundTransparency = 1
FloatingOpen.BorderSizePixel = 0
FloatingOpen.Image = GetLogoAsset()
FloatingOpen.ScaleType = Enum.ScaleType.Crop
FloatingOpen.AutoButtonColor = false
FloatingOpen.Active = true
FloatingOpen.Selectable = true
FloatingOpen.ZIndex = 100
FloatingOpen.Visible = false
Instance.new("UICorner", FloatingOpen).CornerRadius = UDim.new(0, 8)

Main = Instance.new("Frame", ScreenGui)
Main.Name = "EtherealHub_MainWindow"
Main.Visible = false
Main.Size = UDim2.new(0, 0, 0, 0)
Main.Position = UDim2.new(0.5, 0, 0.5, 0)
Main.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
Main.BackgroundTransparency = 1
Main.BorderSizePixel = 0
Main.ClipsDescendants = true
Main.Active = true
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 22)

local MainScale = Instance.new("UIScale", Main)
MainScale.Scale = 1
local GlassFrames = {}

local function UpdateMobileScale()
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local widthScale = (viewport.X - 24) / 440
    local heightScale = (viewport.Y - 24) / 300
    MainScale.Scale = math.clamp(math.min(widthScale, heightScale), 0.65, 1)
end
UpdateMobileScale()
if camera then
    trackConn(camera:GetPropertyChangedSignal("ViewportSize"):Connect(UpdateMobileScale))
end

local MainStroke = Instance.new("UIStroke", Main)
MainStroke.Color = CurrentAccent
MainStroke.Thickness = 1.2
MainStroke.Transparency = 0.35
MainStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
RegisterThemeStroke(MainStroke)

local WallpaperImage = Instance.new("ImageLabel", Main)
WallpaperImage.Name = "WallpaperImage"
WallpaperImage.Size = UDim2.new(1, 0, 1, 0)
WallpaperImage.Position = UDim2.new(0, 0, 0, 0)
WallpaperImage.BackgroundTransparency = 1
WallpaperImage.ImageTransparency = 1
WallpaperImage.Image = ""
WallpaperImage.ScaleType = Enum.ScaleType.Crop
WallpaperImage.Active = false
WallpaperImage.ZIndex = 0
Instance.new("UICorner", WallpaperImage).CornerRadius = UDim.new(0, 22)

local WallpaperDimOverlay = Instance.new("Frame", Main)
WallpaperDimOverlay.Name = "WallpaperDimOverlay"
WallpaperDimOverlay.Size = UDim2.new(1, 0, 1, 0)
WallpaperDimOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
WallpaperDimOverlay.BackgroundTransparency = 0.35
WallpaperDimOverlay.BorderSizePixel = 0
WallpaperDimOverlay.Active = false
WallpaperDimOverlay.ZIndex = 1
Instance.new("UICorner", WallpaperDimOverlay).CornerRadius = UDim.new(0, 22)

-- Pooled Rain Layer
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
local RainPoolCapacity = 30
local rainPool = {}
local dropTweens = {}
local rainActive = false

for i = 1, RainPoolCapacity do
    local drop = Instance.new("Frame", rainContainer)
    drop.Name = "RainDrop_" .. i
    drop.Size = UDim2.new(0, 2, 0, 20)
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
    local startTrans = math.random(2, 5) / 10
    local duration = math.random(4, 9) / 10

    drop.Size = UDim2.new(0, 2, 0, dropLen)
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
        local stagger = (i - 1) * 0.06
        task.delay(stagger, function()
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

Main:GetPropertyChangedSignal("Visible"):Connect(function()
    if Main.Visible and RainEnabled then
        StartRainAnimation()
    else
        StopRainAnimation()
    end
end)

-- Header
local Header = Instance.new("Frame", Main)
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 42)
Header.BackgroundTransparency = 1
Header.ZIndex = 15

local LogoBadge = Instance.new("ImageLabel", Header)
LogoBadge.Name = "HeaderLogo"
LogoBadge.Size = UDim2.new(0, 24, 0, 24)
LogoBadge.Position = UDim2.new(0, 14, 0.5, -12)
LogoBadge.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
LogoBadge.BackgroundTransparency = 0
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
SubTitle.Size = UDim2.new(0, 140, 0, 12)
SubTitle.BackgroundTransparency = 1
SubTitle.Text = "by " .. APP_AUTHOR
SubTitle.Font = Enum.Font.GothamMedium
SubTitle.TextSize = 8.5
SubTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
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
    btn.Active = true
    btn.ZIndex = 16
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
    local str = Instance.new("UIStroke", btn)
    str.Color = color
    str.Thickness = 1
    ConnectButton(btn, callback)
    return btn
end

local function minimizeUI()
    TweenService:Create(Main, TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
        Size = UDim2.new(0, 0, 0, 0), Position = UDim2.new(0.5, 0, 0.5, 0)
    }):Play()
    task.wait(0.25)
    Main.Visible = false
    FloatingOpen.Visible = true
    Notify(APP_TITLE, "Minimized. Tap floating button to reopen.")
end

local opening = false
maximizeUI = function()
    if opening then return end
    opening = true
    FloatingOpen.Visible = false
    Main.Visible = true
    Main.Size = UDim2.new(0, 0, 0, 0)
    Main.Position = UDim2.new(0.5, 0, 0.5, 0)
    local openTween = TweenService:Create(Main, TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, 440, 0, 300), Position = UDim2.new(0.5, -220, 0.5, -150)
    })
    openTween.Completed:Connect(function()
        opening = false
    end)
    openTween:Play()
end

local function fullCloseUI()
    IsScriptRunning = false
    for _, c in ipairs(ActiveConnections) do pcall(function() c:Disconnect() end) end
    pcall(function() ScreenGui:Destroy() end)
    pcall(function()
        local target = parentGui or (lp and lp:FindFirstChild("PlayerGui"))
        if target then
            for _, old in ipairs(target:GetChildren()) do
                if old.Name:find("EtherealHub") then
                    old:Destroy()
                end
            end
        end
    end)
    print("[" .. APP_TITLE .. "] Closed completely.")
end

createHeaderBtn("-", -60, Color3.fromRGB(255, 255, 255), minimizeUI)
createHeaderBtn("X", -30, Color3.fromRGB(255, 75, 75), fullCloseUI)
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
PageContainer.Size = UDim2.new(1, -120, 1, -52)
PageContainer.Position = UDim2.new(0, 112, 0, 44)
PageContainer.BackgroundTransparency = 1
PageContainer.ZIndex = 10
PageContainer.ClipsDescendants = false
PageContainer.Active = false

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
BottomDock.CanvasSize = UDim2.new(0, 0, 0, 180)
BottomDock.Active = true
Instance.new("UICorner", BottomDock).CornerRadius = UDim.new(0, 14)
table.insert(GlassFrames, BottomDock)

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
DockLayout.FillDirection = Enum.FillDirection.Vertical
DockLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
DockLayout.VerticalAlignment = Enum.VerticalAlignment.Top
DockLayout.Padding = UDim.new(0, 4)

local Pages = {}
local DockButtons = {}
local TabOrderCounter = 0

local TABS_MANIFEST = {
    { id = "Home",     name = "Home",     icon = "rbxassetid://98755624629571" },
    { id = "Main",     name = "Main",     icon = "rbxassetid://81872698913435" },
    { id = "Visuals",  name = "Visuals",  icon = "rbxassetid://100033680381365" },
    { id = "Config",   name = "Config",   icon = "rbxassetid://85538382643347" },
    { id = "Themes",   name = "Themes",   icon = "rbxassetid://86350350950064" },
}

local function UpdatePageCanvas(page)
    if not page or not page:IsA("ScrollingFrame") then return end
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
    if count > 1 then
        computedTotal = computedTotal + (count - 1) * spacing
    end
    local listContent = (pList and pList.AbsoluteContentSize.Y > 0) and pList.AbsoluteContentSize.Y or 0
    page.CanvasSize = UDim2.new(0, 0, 0, math.max(computedTotal + 40, listContent + 40, 300))
end

local function UpdateCardGeometry(card)
    if not card or not card.Parent then return end
    local list = card:FindFirstChildOfClass("UIListLayout")
    local pad = card:FindFirstChildOfClass("UIPadding")
    local padTotal = (pad and (pad.PaddingTop.Offset + pad.PaddingBottom.Offset)) or 14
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
    if count > 1 then
        computedHeight = computedHeight + (count - 1) * spacing
    end
    local layoutH = (list and list.AbsoluteContentSize.Y > 0) and list.AbsoluteContentSize.Y or 0
    card.Size = UDim2.new(1, 0, 0, math.max(math.max(computedHeight, layoutH) + padTotal, 32))
    if card.Parent and card.Parent:IsA("ScrollingFrame") then
        UpdatePageCanvas(card.Parent)
    end
end

local function SelectTabById(targetId)
    for id, p in pairs(Pages) do
        local isTarget = (id == targetId)
        p.Visible = isTarget
        if isTarget then
            p.CanvasPosition = Vector2.new(0, 0)
            for _, card in ipairs(p:GetChildren()) do
                if card:IsA("GuiObject") and not card:IsA("UIListLayout") and not card:IsA("UIPadding") then
                    UpdateCardGeometry(card)
                end
            end
            UpdatePageCanvas(p)
        end
        local dbtn = DockButtons[id]
        if dbtn then
            dbtn.isSelected = isTarget
            TweenService:Create(dbtn.btn, TweenInfo.new(0.18), {
                BackgroundColor3 = isTarget and CurrentAccent or Color3.fromRGB(20, 16, 32),
                BackgroundTransparency = isTarget and 0.72 or 0.55,
            }):Play()
            TweenService:Create(dbtn.stroke, TweenInfo.new(0.18), {
                Color = isTarget and CurrentAccent or Color3.fromRGB(48, 42, 68),
                Thickness = isTarget and 1.2 or 0.8,
            }):Play()
            TweenService:Create(dbtn.pill, TweenInfo.new(0.18), { BackgroundTransparency = isTarget and 0 or 1 }):Play()
            TweenService:Create(dbtn.icon, TweenInfo.new(0.18), { ImageColor3 = isTarget and CurrentAccent or Color3.fromRGB(200, 195, 225) }):Play()
            TweenService:Create(dbtn.label, TweenInfo.new(0.18), { TextColor3 = isTarget and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(240, 235, 255) }):Play()
        end
    end
end

-- ============================================================
-- CONFIG PERSISTENCE
-- ============================================================
local CONFIG_PATHS = {
    "EtherealHub_Config.json",
    "EtherealHub/config.json",
}

local UI_TOGGLES = {}
local UI_SLIDERS = {}
local UI_CHOICES = {}
local UI_INPUTS = {}

local function getExecutorFunc(name)
    local candidates = { name, name:lower() }
    for _, n in ipairs(candidates) do
        if type(rawget(_G, n)) == "function" then return rawget(_G, n) end
        if getgenv then
            local ok, g = pcall(getgenv)
            if ok and type(g) == "table" and type(rawget(g, n)) == "function" then
                return rawget(g, n)
            end
        end
        if syn and type(syn) == "table" and type(rawget(syn, n)) == "function" then
            return rawget(syn, n)
        end
    end
    return nil
end

local function safeWriteFile(content)
    local fn = (type(writefile) == "function" and writefile) or getExecutorFunc("writefile")
    if not fn then return false end
    pcall(function()
        if exMakeFolder and exIsFile and not exIsFile("EtherealHub") then
            pcall(exMakeFolder, "EtherealHub")
        end
    end)
    local anyOk = false
    for _, p in ipairs(CONFIG_PATHS) do
        if pcall(fn, p, content) then anyOk = true end
    end
    return anyOk
end

local function safeReadFile()
    local fn = (type(readfile) == "function" and readfile) or getExecutorFunc("readfile")
    if not fn then return nil end
    for _, p in ipairs(CONFIG_PATHS) do
        local ok, content = pcall(fn, p)
        if ok and type(content) == "string" and #content > 1 then
            local decOk, decData = pcall(function() return HttpService:JSONDecode(content) end)
            if decOk and type(decData) == "table" then
                return decData
            end
        end
    end
    return nil
end

local function SaveConfigProfile(force)
    if suspendSave and not force then return false end
    local cfg = {
        Version = APP_VERSION,
        Theme = CurrentThemeName,
        WallpaperIdx = currentBgIdx,
        Toggles = {},
        Sliders = {},
        Choices = {},
        Inputs = {},
    }
    for k, v in pairs(UI_TOGGLES) do cfg.Toggles[k] = v.get and v.get() or false end
    for k, v in pairs(UI_SLIDERS) do cfg.Sliders[k] = v.get and v.get() end
    for k, v in pairs(UI_CHOICES) do
        local val, idx = v.get()
        cfg.Choices[k] = { index = idx, value = val }
    end
    for k, v in pairs(UI_INPUTS) do cfg.Inputs[k] = v.get and v.get() end
    return safeWriteFile(HttpService:JSONEncode(cfg))
end

local autoSaveThread = nil
TriggerAutoSave = function()
    if suspendSave then return end
    if autoSaveThread then pcall(task.cancel, autoSaveThread) end
    autoSaveThread = task.delay(0.25, function()
        if not suspendSave then SaveConfigProfile(true) end
    end)
end

local SetWallpaper = nil

local function LoadConfigProfile()
    suspendSave = true
    local cfg = safeReadFile()
    if type(cfg) == "table" then
        if cfg.Theme and THEMES[cfg.Theme] then pcall(ApplyTheme, cfg.Theme) end
        if cfg.WallpaperIdx and WALLPAPERS[cfg.WallpaperIdx] and SetWallpaper then pcall(SetWallpaper, cfg.WallpaperIdx) end
        if type(cfg.Toggles) == "table" then
            for k, val in pairs(cfg.Toggles) do
                if UI_TOGGLES[k] then pcall(function() UI_TOGGLES[k].set(val == true, true) end) end
            end
        end
        if type(cfg.Sliders) == "table" then
            for k, val in pairs(cfg.Sliders) do
                local num = tonumber(val)
                if UI_SLIDERS[k] and num then pcall(function() UI_SLIDERS[k].set(num, true) end) end
            end
        end
        if type(cfg.Choices) == "table" then
            for k, entry in pairs(cfg.Choices) do
                if UI_CHOICES[k] then
                    local target = type(entry) == "table" and (entry.index or entry.value) or entry
                    if target ~= nil then pcall(function() UI_CHOICES[k].set(target, true) end) end
                end
            end
        end
        if type(cfg.Inputs) == "table" then
            for k, val in pairs(cfg.Inputs) do
                if UI_INPUTS[k] then pcall(function() UI_INPUTS[k].set(val) end) end
            end
        end
    end
    suspendSave = false
end

-- ============================================================
-- TAB & COMPONENT BUILDERS
-- ============================================================
local function BuildTabEntity(tabId, tabName, iconId, orderIndex)
    local page = Instance.new("ScrollingFrame", PageContainer)
    page.Name = tabId .. "Page"
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.ScrollBarThickness = 5
    page.ScrollBarImageColor3 = CurrentAccent
    page.ScrollBarImageTransparency = 0.2
    page.AutomaticCanvasSize = Enum.AutomaticSize.None
    page.CanvasSize = UDim2.new(0, 0, 0, 400)
    page.ClipsDescendants = true
    page.Active = true
    page.ScrollingEnabled = true
    page.Visible = false
    page.ZIndex = 10

    local pList = Instance.new("UIListLayout", page)
    pList.SortOrder = Enum.SortOrder.LayoutOrder
    pList.Padding = UDim.new(0, 6)
    Instance.new("UIPadding", page).PaddingRight = UDim.new(0, 4)

    local dockBtn = Instance.new("TextButton", BottomDock)
    dockBtn.Name = "DockBtn_" .. tabId
    dockBtn.LayoutOrder = orderIndex
    dockBtn.Size = UDim2.new(1, 0, 0, 28)
    dockBtn.BackgroundColor3 = Color3.fromRGB(20, 16, 32)
    dockBtn.BackgroundTransparency = 0.55
    dockBtn.AutoButtonColor = false
    dockBtn.Text = ""
    dockBtn.Active = true
    dockBtn.Selectable = true
    dockBtn.ZIndex = 16
    Instance.new("UICorner", dockBtn).CornerRadius = UDim.new(0, 8)

    local btnStroke = Instance.new("UIStroke", dockBtn)
    btnStroke.Color = Color3.fromRGB(48, 42, 68)
    btnStroke.Thickness = 0.8
    btnStroke.Transparency = 0.4

    local activePill = Instance.new("Frame", dockBtn)
    activePill.Size = UDim2.new(0, 3, 0, 14)
    activePill.Position = UDim2.new(0, 2, 0.5, -7)
    activePill.BackgroundColor3 = CurrentAccent
    activePill.BackgroundTransparency = 1
    activePill.Active = false
    activePill.ZIndex = 17
    Instance.new("UICorner", activePill).CornerRadius = UDim.new(1, 0)
    RegisterThemeFill(activePill)

    local iconImg = Instance.new("ImageLabel", dockBtn)
    iconImg.Size = UDim2.new(0, 15, 0, 15)
    iconImg.Position = UDim2.new(0, 7, 0.5, -7)
    iconImg.BackgroundTransparency = 1
    iconImg.Image = iconId or "rbxassetid://98755624629571"
    iconImg.ImageColor3 = Color3.fromRGB(200, 195, 225)
    iconImg.Active = false
    iconImg.ZIndex = 17

    local tabLabel = Instance.new("TextLabel", dockBtn)
    tabLabel.Size = UDim2.new(1, -26, 1, 0)
    tabLabel.Position = UDim2.new(0, 25, 0, 0)
    tabLabel.BackgroundTransparency = 1
    tabLabel.Text = tabName
    tabLabel.Font = Enum.Font.GothamBold
    tabLabel.TextSize = 9.5
    tabLabel.TextColor3 = Color3.fromRGB(240, 235, 255)
    tabLabel.TextXAlignment = Enum.TextXAlignment.Left
    tabLabel.TextTruncate = Enum.TextTruncate.AtEnd
    tabLabel.Active = false
    tabLabel.ZIndex = 17

    ConnectButton(dockBtn, function()
        SelectTabById(tabId)
    end)

    Pages[tabId] = page
    DockButtons[tabId] = {
        btn = dockBtn,
        stroke = btnStroke,
        pill = activePill,
        icon = iconImg,
        label = tabLabel,
        isSelected = false,
    }
    return page
end

for _, tabMeta in ipairs(TABS_MANIFEST) do
    TabOrderCounter = TabOrderCounter + 1
    BuildTabEntity(tabMeta.id, tabMeta.name, tabMeta.icon, TabOrderCounter)
end

local function RegisterTab(tabId, tabName, iconId)
    if Pages[tabId] then return Pages[tabId] end
    TabOrderCounter = TabOrderCounter + 1
    return BuildTabEntity(tabId, tabName or tabId, iconId, TabOrderCounter)
end

local PageCardCounters = {}
local CardElementCounters = {}

local function CreateCard(parentPage, cardTitle)
    local cCount = (PageCardCounters[parentPage] or 0) + 1
    PageCardCounters[parentPage] = cCount
    local card = Instance.new("Frame", parentPage)
    card.Name = "Card_" .. (cardTitle and cardTitle:gsub("[^%w_]+", "_") or tostring(cCount))
    card.LayoutOrder = cCount
    card.Size = UDim2.new(1, 0, 0, 36)
    card.BackgroundColor3 = Color3.fromRGB(12, 10, 18)
    card.BackgroundTransparency = 0.65
    card.ClipsDescendants = false
    card.Active = false
    card.ZIndex = 10
    CardElementCounters[card] = 0
    table.insert(GlassFrames, card)
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

    local stroke = Instance.new("UIStroke", card)
    stroke.Color = CurrentAccent
    stroke.Thickness = 0.9
    stroke.Transparency = 0.65
    RegisterThemeStroke(stroke)

    local pad = Instance.new("UIPadding", card)
    pad.PaddingTop = UDim.new(0, 7)
    pad.PaddingBottom = UDim.new(0, 7)
    pad.PaddingLeft = UDim.new(0, 8)
    pad.PaddingRight = UDim.new(0, 8)

    local list = Instance.new("UIListLayout", card)
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Padding = UDim.new(0, 5)

    if cardTitle then
        local eCount = (CardElementCounters[card] or 0) + 1
        CardElementCounters[card] = eCount
        local header = Instance.new("TextLabel", card)
        header.Name = "CardHeader"
        header.LayoutOrder = eCount
        header.Size = UDim2.new(1, 0, 0, 14)
        header.BackgroundTransparency = 1
        header.Text = cardTitle
        header.Font = Enum.Font.GothamBold
        header.TextSize = 9.5
        header.TextColor3 = CurrentAccent
        header.TextXAlignment = Enum.TextXAlignment.Left
        header.Active = false
        header.ZIndex = 11
        RegisterThemeText(header)
    end

    UpdateCardGeometry(card)
    return card
end

local function AddButton(parentCard, btnText, callback)
    local eCount = (CardElementCounters[parentCard] or 0) + 1
    CardElementCounters[parentCard] = eCount
    local btn = Instance.new("TextButton", parentCard)
    btn.Name = "Btn_" .. (btnText and btnText:sub(1, 16):gsub("[^%w_]+", "_") or "Button")
    btn.LayoutOrder = eCount
    btn.Size = UDim2.new(1, 0, 0, 28)
    btn.BackgroundColor3 = Color3.fromRGB(22, 18, 32)
    btn.BackgroundTransparency = 0.45
    btn.Text = btnText
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 9.5
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.AutoButtonColor = false
    btn.Active = true
    btn.Selectable = true
    btn.ZIndex = 12
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

    local bStroke = Instance.new("UIStroke", btn)
    bStroke.Color = CurrentAccent
    bStroke.Thickness = 1
    bStroke.Transparency = 0.5
    RegisterThemeStroke(bStroke)

    ConnectButton(btn, function()
        TweenService:Create(btn, TweenInfo.new(0.1), { BackgroundTransparency = 0.15 }):Play()
        task.delay(0.12, function()
            TweenService:Create(btn, TweenInfo.new(0.18), { BackgroundTransparency = 0.45 }):Play()
        end)
        if callback then pcall(callback) end
    end)
    UpdateCardGeometry(parentCard)
    return btn
end

local function AddToggle(parentCard, titleText, descText, defaultState, callback)
    local state = defaultState or false
    local eCount = (CardElementCounters[parentCard] or 0) + 1
    CardElementCounters[parentCard] = eCount

    local row = Instance.new("TextButton", parentCard)
    row.Name = "Toggle_" .. (titleText and titleText:sub(1, 16):gsub("[^%w_]+", "_") or "Toggle")
    row.LayoutOrder = eCount
    row.Size = UDim2.new(1, 0, 0, descText and 36 or 28)
    row.BackgroundColor3 = Color3.fromRGB(18, 14, 26)
    row.BackgroundTransparency = 0.6
    row.Text = ""
    row.AutoButtonColor = false
    row.Active = true
    row.Selectable = true
    row.ZIndex = 12
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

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
    tLbl.Active = false
    tLbl.ZIndex = 13

    if descText then
        local dLbl = Instance.new("TextLabel", row)
        dLbl.Size = UDim2.new(1, -44, 0, 12)
        dLbl.Position = UDim2.new(0, 0, 0, 19)
        dLbl.BackgroundTransparency = 1
        dLbl.Text = descText
        dLbl.Font = Enum.Font.Gotham
        dLbl.TextSize = 8
        dLbl.TextColor3 = Color3.fromRGB(150, 145, 170)
        dLbl.TextXAlignment = Enum.TextXAlignment.Left
        dLbl.Active = false
        dLbl.ZIndex = 13
    end

    local switch = Instance.new("Frame", row)
    switch.Size = UDim2.new(0, 34, 0, 18)
    switch.Position = UDim2.new(1, -34, 0.5, -9)
    switch.BackgroundColor3 = state and CurrentAccent or Color3.fromRGB(32, 28, 44)
    Instance.new("UICorner", switch).CornerRadius = UDim.new(1, 0)
    switch.Active = false
    switch.ZIndex = 13
    SetActiveToggle(switch, state)

    local knob = Instance.new("Frame", switch)
    knob.Size = UDim2.new(0, 12, 0, 12)
    knob.Position = state and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)
    knob.Active = false
    knob.ZIndex = 14

    local function setState(nextState, runCallback)
        state = nextState == true
        SetActiveToggle(switch, state)
        TweenService:Create(switch, TweenInfo.new(0.2, Enum.EasingStyle.Quart), {
            BackgroundColor3 = state and CurrentAccent or Color3.fromRGB(32, 28, 44)
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
            Position = state and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6)
        }):Play()
        if runCallback and callback then pcall(callback, state) end
        if not suspendSave and TriggerAutoSave then TriggerAutoSave() end
    end

    UI_TOGGLES[titleText] = {
        get = function() return state end,
        set = setState,
    }
    table.insert(ToggleControls, function(nextVal) setState(nextVal, true) end)

    ConnectButton(row, function()
        setState(not state, true)
    end)
    UpdateCardGeometry(parentCard)
    return row
end

local function AddSlider(parentCard, titleText, minVal, maxVal, defaultVal, stepVal, callback)
    local currentVal = defaultVal or minVal
    stepVal = stepVal or 1
    local eCount = (CardElementCounters[parentCard] or 0) + 1
    CardElementCounters[parentCard] = eCount

    local container = Instance.new("Frame", parentCard)
    container.Name = "Slider_" .. (titleText and titleText:sub(1, 16):gsub("[^%w_]+", "_") or "Slider")
    container.LayoutOrder = eCount
    container.Size = UDim2.new(1, 0, 0, 44)
    container.BackgroundColor3 = Color3.fromRGB(18, 14, 26)
    container.BackgroundTransparency = 0.6
    container.Active = false
    container.ZIndex = 12
    Instance.new("UICorner", container).CornerRadius = UDim.new(0, 8)

    local pad = Instance.new("UIPadding", container)
    pad.PaddingLeft = UDim.new(0, 8)
    pad.PaddingRight = UDim.new(0, 8)

    local tLbl = Instance.new("TextLabel", container)
    tLbl.Size = UDim2.new(1, -56, 0, 16)
    tLbl.Position = UDim2.new(0, 0, 0, 4)
    tLbl.BackgroundTransparency = 1
    tLbl.Text = titleText
    tLbl.Font = Enum.Font.GothamBold
    tLbl.TextSize = 9.5
    tLbl.TextColor3 = Color3.fromRGB(240, 235, 255)
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.Active = false
    tLbl.ZIndex = 13

    local vLbl = Instance.new("TextLabel", container)
    vLbl.Size = UDim2.new(0, 46, 0, 16)
    vLbl.Position = UDim2.new(1, -46, 0, 4)
    vLbl.BackgroundTransparency = 1
    vLbl.Text = tostring(currentVal)
    vLbl.Font = Enum.Font.GothamBold
    vLbl.TextSize = 9
    vLbl.TextColor3 = CurrentAccent
    vLbl.TextXAlignment = Enum.TextXAlignment.Right
    vLbl.Active = false
    vLbl.ZIndex = 13
    RegisterThemeText(vLbl)

    local track = Instance.new("TextButton", container)
    track.Size = UDim2.new(1, 0, 0, 8)
    track.Position = UDim2.new(0, 0, 0, 26)
    track.BackgroundColor3 = Color3.fromRGB(28, 24, 40)
    track.AutoButtonColor = false
    track.Text = ""
    track.Active = true
    track.ZIndex = 13
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame", track)
    local initialFrac = math.clamp((currentVal - minVal) / (maxVal - minVal), 0, 1)
    fill.Size = UDim2.new(initialFrac, 0, 1, 0)
    fill.BackgroundColor3 = CurrentAccent
    fill.Active = false
    fill.ZIndex = 13
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
    RegisterThemeFill(fill)

    local function setValue(newVal, runCallback)
        local rawVal = math.clamp(newVal, minVal, maxVal)
        local stepped = math.floor((rawVal / stepVal) + 0.5) * stepVal
        currentVal = math.clamp(stepped, minVal, maxVal)
        local visualFrac = (currentVal - minVal) / (maxVal - minVal)
        fill.Size = UDim2.new(visualFrac, 0, 1, 0)
        vLbl.Text = tostring(currentVal)
        if runCallback and callback then pcall(callback, currentVal) end
        if not suspendSave and TriggerAutoSave then TriggerAutoSave() end
    end

    local sliding = false
    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliding = true
            local absPos = track.AbsolutePosition.X
            local absSize = track.AbsoluteSize.X
            if absSize > 0 then
                local frac = math.clamp((input.Position.X - absPos) / absSize, 0, 1)
                setValue(minVal + (maxVal - minVal) * frac, true)
            end
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliding = false
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local absPos = track.AbsolutePosition.X
            local absSize = track.AbsoluteSize.X
            if absSize > 0 then
                local frac = math.clamp((input.Position.X - absPos) / absSize, 0, 1)
                setValue(minVal + (maxVal - minVal) * frac, true)
            end
        end
    end)

    UI_SLIDERS[titleText] = {
        get = function() return currentVal end,
        set = setValue,
    }
    UpdateCardGeometry(parentCard)
    return container
end

local function AddChoice(parentCard, label, values, defaultIndex, callback)
    local index = defaultIndex or 1
    local eCount = (CardElementCounters[parentCard] or 0) + 1
    CardElementCounters[parentCard] = eCount

    local container = Instance.new("TextButton", parentCard)
    container.Name = "Choice_" .. (label and label:sub(1, 16):gsub("[^%w_]+", "_") or "Choice")
    container.LayoutOrder = eCount
    container.Size = UDim2.new(1, 0, 0, 28)
    container.BackgroundColor3 = Color3.fromRGB(20, 16, 28)
    container.BackgroundTransparency = 0.5
    container.Text = ""
    container.AutoButtonColor = false
    container.Active = true
    container.Selectable = true
    container.ZIndex = 12
    Instance.new("UICorner", container).CornerRadius = UDim.new(0, 8)

    local pad = Instance.new("UIPadding", container)
    pad.PaddingLeft = UDim.new(0, 8)
    pad.PaddingRight = UDim.new(0, 6)

    local lbl = Instance.new("TextLabel", container)
    lbl.Size = UDim2.new(0.5, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 9.5
    lbl.TextColor3 = Color3.fromRGB(240, 235, 255)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Active = false
    lbl.ZIndex = 13

    local valLbl = Instance.new("TextLabel", container)
    valLbl.Size = UDim2.new(0.5, -4, 1, 0)
    valLbl.Position = UDim2.new(0.5, 4, 0, 0)
    valLbl.BackgroundTransparency = 1
    valLbl.Font = Enum.Font.GothamBold
    valLbl.TextSize = 8.5
    valLbl.TextColor3 = CurrentAccent
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    valLbl.Active = false
    valLbl.ZIndex = 13
    RegisterThemeText(valLbl)

    local function refresh()
        valLbl.Text = tostring(values[index]) .. "  >"
    end
    refresh()

    local function setIndex(newIdxOrVal, runCallback)
        if type(newIdxOrVal) == "string" then
            for i, v in ipairs(values) do
                if tostring(v) == newIdxOrVal then index = i break end
            end
        elseif type(newIdxOrVal) == "number" then
            index = math.clamp(math.floor(newIdxOrVal), 1, #values)
        end
        refresh()
        if runCallback and callback then pcall(callback, values[index], index) end
        if not suspendSave and TriggerAutoSave then TriggerAutoSave() end
    end

    UI_CHOICES[label] = {
        get = function() return values[index], index end,
        set = setIndex,
    }

    ConnectButton(container, function()
        index = (index % #values) + 1
        refresh()
        if callback then pcall(callback, values[index], index) end
        if not suspendSave and TriggerAutoSave then TriggerAutoSave() end
    end)
    UpdateCardGeometry(parentCard)
    return container
end

local function AddInput(parentCard, titleText, placeholderText, defaultVal, callback)
    local eCount = (CardElementCounters[parentCard] or 0) + 1
    CardElementCounters[parentCard] = eCount
    local container = Instance.new("Frame", parentCard)
    container.Name = "Input_" .. (titleText and titleText:sub(1, 16):gsub("[^%w_]+", "_") or "Input")
    container.LayoutOrder = eCount
    container.Size = UDim2.new(1, 0, 0, 48)
    container.BackgroundColor3 = Color3.fromRGB(18, 14, 26)
    container.BackgroundTransparency = 0.6
    container.Active = false
    container.ZIndex = 12
    Instance.new("UICorner", container).CornerRadius = UDim.new(0, 8)

    local pad = Instance.new("UIPadding", container)
    pad.PaddingLeft = UDim.new(0, 8)
    pad.PaddingRight = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel", container)
    lbl.Size = UDim2.new(1, 0, 0, 16)
    lbl.Position = UDim2.new(0, 0, 0, 4)
    lbl.BackgroundTransparency = 1
    lbl.Text = titleText
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 9.5
    lbl.TextColor3 = Color3.fromRGB(240, 235, 255)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Active = false
    lbl.ZIndex = 13

    local tb = Instance.new("TextBox", container)
    tb.Size = UDim2.new(1, 0, 0, 20)
    tb.Position = UDim2.new(0, 0, 0, 22)
    tb.BackgroundColor3 = Color3.fromRGB(24, 20, 34)
    tb.BackgroundTransparency = 0.3
    tb.Font = Enum.Font.Gotham
    tb.TextSize = 9
    tb.TextColor3 = Color3.fromRGB(255, 255, 255)
    tb.PlaceholderText = placeholderText or "Enter value..."
    tb.PlaceholderColor3 = Color3.fromRGB(140, 135, 160)
    tb.Text = defaultVal or ""
    tb.ClearTextOnFocus = false
    tb.TextXAlignment = Enum.TextXAlignment.Left
    tb.Active = true
    tb.ZIndex = 14
    Instance.new("UICorner", tb).CornerRadius = UDim.new(0, 6)

    UI_INPUTS[titleText] = {
        get = function() return tb.Text end,
        set = function(val) tb.Text = tostring(val or "") end,
    }

    pcall(function()
        tb.FocusLost:Connect(function(enterPressed)
            if callback then pcall(callback, tb.Text, enterPressed) end
            if not suspendSave and TriggerAutoSave then TriggerAutoSave() end
        end)
    end)

    UpdateCardGeometry(parentCard)
    return {
        GetText = function() return tb.Text end,
        SetText = function(val) tb.Text = tostring(val or "") end,
    }
end

SetWallpaper = function(index)
    currentBgIdx = ((index - 1) % #WALLPAPERS) + 1
    local selected = WALLPAPERS[currentBgIdx]
    for _, fn in ipairs(WallpaperListeners) do
        pcall(fn, currentBgIdx, selected)
    end
    if TriggerAutoSave then TriggerAutoSave() end

    if selected.id == "" then
        WallpaperImage.Image = ""
        WallpaperImage.ImageTransparency = 1
        return
    end
    local asset = ResolveWallpaperAsset(selected)
    WallpaperImage.Image = asset
    WallpaperImage.ImageTransparency = 0
    pcall(function() ContentProvider:PreloadAsync({ WallpaperImage }) end)
end

-- ============================================================
-- STARTER TABS
-- ============================================================
local HomePage = Pages["Home"]
do
    local infoCard = CreateCard(HomePage, "Session Overview")
    local nameLbl = Instance.new("TextLabel", infoCard)
    nameLbl.Size = UDim2.new(1, 0, 0, 18)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Text = (lp and (lp.DisplayName .. " (@" .. lp.Name .. ")") or "Player") .. "  •  " .. APP_TITLE .. " " .. APP_VERSION
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextSize = 10
    nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    nameLbl.ZIndex = 11
    UpdateCardGeometry(infoCard)

    local actionsCard = CreateCard(HomePage, "Quick Actions")
    AddButton(actionsCard, "Copy Server JobId", function()
        pcall(function()
            if setclipboard then
                setclipboard(tostring(game.JobId))
                Notify(APP_TITLE, "Copied JobId to clipboard.")
            end
        end)
    end)
end

local MainPage = Pages["Main"]
do
    local starterCard = CreateCard(MainPage, "Modules")
    AddToggle(starterCard, "Sample Module Toggle", "Wire your feature logic here", false, function(state)
        Notify(APP_TITLE, "Sample Module Toggle: " .. (state and "ON" or "OFF"))
    end)
end

local VisualsPage = Pages["Visuals"]
do
    local visCard = CreateCard(VisualsPage, "Visual Controls")
    AddToggle(visCard, "Neon Rain Layer", "Toggle animated rain streaks", RainEnabled, function(state)
        RainEnabled = state
        if RainEnabled and Main.Visible then StartRainAnimation() else StopRainAnimation() end
    end)
    AddSlider(visCard, "Raindrop Density", 4, 30, MaxRainDrops, 2, function(val)
        MaxRainDrops = val
        if RainEnabled and Main.Visible then StopRainAnimation(); StartRainAnimation() end
    end)
end

local ConfigPage = Pages["Config"]
do
    local cfgCard = CreateCard(ConfigPage, "Configuration")
    AddButton(cfgCard, "Save Config Now", function()
        SaveConfigProfile(true)
        Notify(APP_TITLE, "Configuration saved.")
    end)
end

local ThemesPage = Pages["Themes"]
do
    local themeCard = CreateCard(ThemesPage, "Theme & Wallpaper")
    local tGrid = Instance.new("Frame", themeCard)
    tGrid.Size = UDim2.new(1, 0, 0, 60)
    tGrid.BackgroundTransparency = 1
    tGrid.ZIndex = 11
    local tgLayout = Instance.new("UIGridLayout", tGrid)
    tgLayout.CellSize = UDim2.new(0, 60, 0, 26)
    tgLayout.CellPadding = UDim.new(0, 5, 0, 4)

    for _, name in ipairs(THEME_ORDER) do
        local col = THEMES[name]
        local tBtn = Instance.new("TextButton", tGrid)
        tBtn.BackgroundColor3 = col
        tBtn.Text = name
        tBtn.TextColor3 = (name == "White") and Color3.fromRGB(0, 0, 0) or Color3.fromRGB(255, 255, 255)
        tBtn.Font = Enum.Font.GothamBold
        tBtn.TextSize = 7.5
        tBtn.Active = true
        tBtn.Selectable = true
        tBtn.ZIndex = 12
        Instance.new("UICorner", tBtn).CornerRadius = UDim.new(0, 6)
        local btnStr = Instance.new("UIStroke", tBtn)
        btnStr.Color = (name == CurrentThemeName) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(40, 35, 55)
        btnStr.Thickness = (name == CurrentThemeName) and 1.5 or 0.8
        ThemeButtons[name] = tBtn
        ConnectButton(tBtn, function()
            ApplyTheme(name)
            for bName, b in pairs(ThemeButtons) do
                local s = b:FindFirstChildOfClass("UIStroke")
                if s then
                    s.Color = (bName == name) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(40, 35, 55)
                    s.Thickness = (bName == name) and 1.5 or 0.8
                end
            end
            Notify("Theme", "Theme updated to " .. name)
        end)
    end
    UpdateCardGeometry(themeCard)

    local wpNames = {}
    for i, wp in ipairs(WALLPAPERS) do
        table.insert(wpNames, string.format("[%02d] %s", i, wp.name))
    end
    AddChoice(themeCard, "Wallpaper", wpNames, currentBgIdx, function(_, idx)
        SetWallpaper(idx)
    end)
    AddSlider(themeCard, "Background Dimming (%)", 0, 85, math.floor(WallpaperDimOverlay.BackgroundTransparency * 100), 5, function(val)
        WallpaperDimOverlay.BackgroundTransparency = val / 100
    end)
    AddChoice(themeCard, "Typography Font", FONT_ORDER, 1, function(val)
        ApplyFont(val)
    end)
    AddButton(themeCard, "Reset Theme to Purple", function()
        ResetTheme()
        Notify("Theme", "Theme reset to Purple.")
    end)
end

-- Expose UI API on _G.EtherealHub for external modules
_G.EtherealHub.RegisterTab = RegisterTab
_G.EtherealHub.CreateCard = CreateCard
_G.EtherealHub.AddButton = AddButton
_G.EtherealHub.AddToggle = AddToggle
_G.EtherealHub.AddSlider = AddSlider
_G.EtherealHub.AddChoice = AddChoice
_G.EtherealHub.AddInput = AddInput
_G.EtherealHub.Notify = Notify
_G.EtherealHub.SaveConfig = SaveConfigProfile
_G.EtherealHub.LoadConfig = LoadConfigProfile

-- ============================================================
-- INITIALIZATION
-- ============================================================
SelectTabById("Home")
LoadConfigProfile()
suspendSave = false

uiReadyToOpen = true
triggerUIOpen()

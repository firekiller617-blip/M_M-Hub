--[[
    M_M HUB v4.5-lean | Streamlined & Lag-Reduced
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local Stats = game:GetService("Stats")
local HttpService = game:GetService("HttpService")

local APP_TITLE = "M_M HUB"
local APP_VERSION = "v4.5-lean"
local CONFIG_FILE_PATH = "MMHub/config_v4.json"
local DEFAULT_WALLPAPER_ID = "rbxassetid://103674761222554"
local DEFAULT_LOGO_ID = "rbxassetid://133155251609559"

local lp = Players.LocalPlayer
local camera = Workspace.CurrentCamera
local parentGui = (gethui and pcall(gethui) and gethui()) or CoreGui or lp:WaitForChild("PlayerGui", 5)

-- Remove old UI overlays
for _, old in ipairs(parentGui:GetChildren()) do
    if old.Name:find("MMHub") or old.Name:find("Darling") then
        pcall(function() old:Destroy() end)
    end
end

local Running = true
local Conns = {}
local function on(conn)
    if conn then table.insert(Conns, conn) end
    return conn
end

local function clickBtn(btn, fn)
    if not btn then return end
    btn.Active = true
    btn.Selectable = true
    local last = 0
    local function fire()
        local now = os.clock()
        if now - last < 0.2 then return end
        last = now
        if fn then task.spawn(pcall, fn) end
    end
    btn.Activated:Connect(fire)
    btn.MouseButton1Click:Connect(fire)
end

local cachedPing = 0.05
local lastPing = 0
local function getPingSec()
    local now = os.clock()
    if now - lastPing >= 1.0 then
        lastPing = now
        pcall(function()
            local item = Stats.Network.ServerStatsItem:FindFirstChild("Data Ping")
            cachedPing = math.clamp((item and item:GetValue() or lp:GetNetworkPing() * 1000) / 1000, 0, 0.25)
        end)
    end
    return cachedPing
end

-- ============================================================
-- THEME ENGINE
-- ============================================================
local THEMES = {
    Cyan = Color3.fromRGB(6, 182, 212),
    Purple = Color3.fromRGB(138, 43, 226),
    Blue = Color3.fromRGB(59, 130, 246),
    Pink = Color3.fromRGB(236, 72, 153),
    Green = Color3.fromRGB(16, 185, 129),
    Red = Color3.fromRGB(239, 68, 68),
    Orange = Color3.fromRGB(249, 115, 22),
    White = Color3.fromRGB(255, 255, 255),
    Rainbow = Color3.fromRGB(6, 182, 212),
}
local THEME_LIST = { "Cyan", "Purple", "Blue", "Pink", "Green", "Red", "Orange", "White", "Rainbow" }
local CurrentTheme = "Cyan"
local Accent = THEMES.Cyan
local RainbowOn = false
local ThemeObjs = { strokes = {}, texts = {}, fills = {}, toggles = {} }
local TriggerSave = nil

local function refreshTheme()
    for i = #ThemeObjs.strokes, 1, -1 do
        local o = ThemeObjs.strokes[i]
        if o.Parent then o.Color = Accent else table.remove(ThemeObjs.strokes, i) end
    end
    for i = #ThemeObjs.texts, 1, -1 do
        local o = ThemeObjs.texts[i]
        if o.Parent then o.TextColor3 = Accent else table.remove(ThemeObjs.texts, i) end
    end
    for i = #ThemeObjs.fills, 1, -1 do
        local o = ThemeObjs.fills[i]
        if o.Parent then o.BackgroundColor3 = Accent else table.remove(ThemeObjs.fills, i) end
    end
    for frame, onState in pairs(ThemeObjs.toggles) do
        if frame.Parent then
            frame.BackgroundColor3 = onState and Accent or Color3.fromRGB(30, 28, 42)
        else
            ThemeObjs.toggles[frame] = nil
        end
    end
end

local function setTheme(name)
    if not THEMES[name] then return end
    CurrentTheme = name
    RainbowOn = (name == "Rainbow")
    if not RainbowOn then
        Accent = THEMES[name]
        refreshTheme()
    end
    if TriggerSave then TriggerSave() end
end

-- ============================================================
-- CLIENT TWEAKS (CHUNKED + THROTTLED)
-- ============================================================
local Tweaks = {
    BoostOn = false,
    NoAnimOn = false,
    _addedConn = nil,
    _animConn = nil,
    _queue = {},
    _flushing = false,
}

local function isCharPart(inst)
    local m = inst:FindFirstAncestorOfClass("Model")
    return m and (m == lp.Character or Players:GetPlayerFromCharacter(m) ~= nil)
end

local function cleanPart(v)
    if not v or not v.Parent or isCharPart(v) then return end
    if v:IsA("BasePart") then
        v.Material = Enum.Material.SmoothPlastic
        v.Reflectance = 0
        v.CastShadow = false
        if not v.Anchored and v.Size.Magnitude < 3.4 then
            v.Transparency = 1
            v.CanCollide = false
        end
    elseif v:IsA("Decal") or v:IsA("Texture") then
        v.Transparency = 1
    elseif v:IsA("ParticleEmitter") then
        v.Rate = math.min(v.Rate, 1)
    elseif v:IsA("Smoke") or v:IsA("Fire") or v:IsA("Sparkles") or v:IsA("Trail") or v:IsA("Beam") then
        v.Enabled = false
    end
end

local function cleanLighting()
    pcall(function()
        Lighting.FogStart = 0
        Lighting.FogEnd = 1e5
        Lighting.GlobalShadows = false
        for _, e in ipairs(Lighting:GetDescendants()) do
            if e:IsA("Atmosphere") then e.Density = 0
            elseif e:IsA("BlurEffect") then e.Size = 0
            elseif e:IsA("BloomEffect") then e.Intensity = 0
            elseif e:IsA("SunRaysEffect") then e.Intensity = 0 end
        end
    end)
end

local function setBoost(onState)
    Tweaks.BoostOn = (onState == true)
    if Tweaks.BoostOn then
        pcall(function()
            if type(setfpscap) == "function" then setfpscap(120) end
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        end)
        cleanLighting()
        task.spawn(function()
            local all = Workspace:GetDescendants()
            for i = 1, #all do
                if not Tweaks.BoostOn or not Running then return end
                pcall(cleanPart, all[i])
                if i % 400 == 0 then task.wait() end
            end
        end)
        if not Tweaks._addedConn then
            Tweaks._addedConn = Workspace.DescendantAdded:Connect(function(v)
                if not Tweaks.BoostOn or not Running then return end
                table.insert(Tweaks._queue, v)
                if not Tweaks._flushing then
                    Tweaks._flushing = true
                    task.defer(function()
                        Tweaks._flushing = false
                        local batch = Tweaks._queue
                        Tweaks._queue = {}
                        for _, item in ipairs(batch) do pcall(cleanPart, item) end
                    end)
                end
            end)
        end
    else
        if Tweaks._addedConn then Tweaks._addedConn:Disconnect(); Tweaks._addedConn = nil end
        table.clear(Tweaks._queue)
        pcall(function()
            Lighting.GlobalShadows = true
            settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic
            if type(setfpscap) == "function" then setfpscap(60) end
        end)
    end
end

local function setNoAnim(onState)
    Tweaks.NoAnimOn = (onState == true)
    if Tweaks.NoAnimOn and not Tweaks._animConn then
        local lastSweep = 0
        Tweaks._animConn = RunService.Heartbeat:Connect(function()
            if not Tweaks.NoAnimOn or not Running then return end
            if os.clock() - lastSweep < 0.1 then return end
            lastSweep = os.clock()
            local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
            local animator = hum and hum:FindFirstChildOfClass("Animator")
            if not animator then return end
            for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do
                if tr.Priority ~= Enum.AnimationPriority.Action then
                    pcall(function() tr:Stop(0) end)
                end
            end
        end)
    elseif not Tweaks.NoAnimOn and Tweaks._animConn then
        Tweaks._animConn:Disconnect()
        Tweaks._animConn = nil
    end
end

-- ============================================================
-- SORU CONTROLLER
-- ============================================================
local Soru = {
    Infinite = false,
    Aimbot = false,
    Combo = false,
    Weapon = "Fruit",
    Key = "Z",
    Delay = 0.25,
    _busy = false,
    _charConns = {},
}

local FLASH_IDS = { ["17555632156"] = true, ["18461649274"] = true, ["616006778"] = true, ["616010882"] = true }
local function isFlashTrack(track)
    if not track then return false end
    if track.Name:lower():find("flash") or track.Name:lower():find("soru") then return true end
    local id = track.Animation and track.Animation.AnimationId:match("%d+")
    return id and FLASH_IDS[id] == true
end

local function runSoruCombo()
    if not Running or not Soru.Combo or Soru._busy then return end
    Soru._busy = true
    task.spawn(function()
        if Soru.Delay > 0 then task.wait(Soru.Delay) end
        if Running and Soru.Combo then
            local char = lp.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local tool = char and char:FindFirstChildOfClass("Tool")
            if hum and not tool and lp:FindFirstChild("Backpack") then
                for _, item in ipairs(lp.Backpack:GetChildren()) do
                    if item:IsA("Tool") and item.Name:lower():find(Soru.Weapon:lower()) then
                        pcall(function() hum:EquipTool(item) end)
                        task.wait(0.06)
                        break
                    end
                end
            end
            local kc = Enum.KeyCode[Soru.Key]
            local vim = game:GetService("VirtualInputManager")
            if kc and vim then
                pcall(function()
                    vim:SendKeyEvent(true, kc, false, game)
                    task.wait(0.05)
                    vim:SendKeyEvent(false, kc, false, game)
                end)
            end
        end
        task.wait(0.4)
        Soru._busy = false
    end)
end

local function hookSoruChar(char)
    for _, c in ipairs(Soru._charConns) do pcall(function() c:Disconnect() end) end
    table.clear(Soru._charConns)
    if not char then return end
    if Soru.Infinite then
        pcall(function() char:SetAttribute("FlashstepCooldown", 1) end)
        table.insert(Soru._charConns, char:GetAttributeChangedSignal("FlashstepCooldown"):Connect(function()
            if Running and Soru.Infinite and char:GetAttribute("FlashstepCooldown") ~= 1 then
                pcall(function() char:SetAttribute("FlashstepCooldown", 1) end)
            end
        end))
    end
    local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 3)
    if hum then
        table.insert(Soru._charConns, hum.AnimationPlayed:Connect(function(tr)
            if Running and isFlashTrack(tr) then runSoruCombo() end
        end))
    end
end

if lp.Character then hookSoruChar(lp.Character) end
on(lp.CharacterAdded:Connect(hookSoruChar))
on(UserInputService.InputBegan:Connect(function(inp, gp)
    if not gp and Running and Soru.Combo and inp.KeyCode == Enum.KeyCode.R then
        runSoruCombo()
    end
end))

-- ============================================================
-- FAST ATTACK ENGINE
-- ============================================================
local FastAttack = { Enabled = false, Delay = 0.06, Range = 65, _thread = nil, _remAttack = nil, _remHit = nil }

local function getAttackRemotes()
    if FastAttack._remAttack and FastAttack._remHit then return FastAttack._remAttack, FastAttack._remHit end
    pcall(function()
        local net = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
        if net then
            for _, r in ipairs(net:GetDescendants()) do
                if r:IsA("RemoteEvent") then
                    local n = r.Name:lower()
                    if n:find("registerattack") then FastAttack._remAttack = r
                    elseif n:find("registerhit") then FastAttack._remHit = r end
                end
            end
        end
    end)
    return FastAttack._remAttack, FastAttack._remHit
end

local function setFastAttack(onState)
    FastAttack.Enabled = (onState == true)
    if FastAttack.Enabled and not FastAttack._thread then
        FastAttack._thread = task.spawn(function()
            while Running and FastAttack.Enabled do
                pcall(function()
                    local char = lp.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    local hum = char and char:FindFirstChildOfClass("Humanoid")
                    local tool = char and char:FindFirstChildOfClass("Tool")
                    if not hrp or not hum or hum.Health <= 0 or not tool or tool.ToolTip == "Gun" then return end

                    local maxSq = FastAttack.Range * FastAttack.Range
                    local hits = {}
                    local enemies = Workspace:FindFirstChild("Enemies")
                    if enemies then
                        for _, m in ipairs(enemies:GetChildren()) do
                            local mh = m:FindFirstChildOfClass("Humanoid")
                            local mp = m:FindFirstChild("HumanoidRootPart")
                            if mh and mh.Health > 0 and mp and (mp.Position - hrp.Position):Dot(mp.Position - hrp.Position) <= maxSq then
                                table.insert(hits, { m, mp })
                                if #hits >= 5 then break end
                            end
                        end
                    end
                    if #hits == 0 then return end

                    local ra, rh = getAttackRemotes()
                    if ra then ra:FireServer(0) end
                    if rh then rh:FireServer(hits[1][2], hits) end
                    tool:Activate()
                end)
                task.wait(math.max(FastAttack.Delay, 0.04))
            end
            FastAttack._thread = nil
        end)
    elseif not FastAttack.Enabled and FastAttack._thread then
        pcall(task.cancel, FastAttack._thread)
        FastAttack._thread = nil
    end
end

-- ============================================================
-- AIMBOT / SILENT AIM CORE
-- ============================================================
local Aim = {
    PlayerAim = false,
    NPCAim = false,
    TeamCheck = false,
    Priority = "Nearest",
    AimMode = "360",
    Hitbox = "HumanoidRootPart",
    MaxRange = 1000,
    Predict = true,
    PredictAmt = 0.12,
    FOVVisible = false,
    FOVRadius = 100,
    TargetPart = nil,
    TargetPos = nil,
    _conn = nil,
    _lastScan = 0,
    _hooked = false,
}

local function alive(model)
    local h = model and model:FindFirstChildOfClass("Humanoid")
    return h and h.Health > 0
end

local function partOf(model)
    if not model then return nil end
    return model:FindFirstChild(Aim.Hitbox)
        or model:FindFirstChild("HumanoidRootPart")
        or model:FindFirstChild("UpperTorso")
        or model:FindFirstChild("Head")
end

local function predPos(part)
    if not part or not part.Parent then return nil end
    local p = part.Position
    if not Aim.Predict then return p end
    local v = part.AssemblyLinearVelocity
    if v.Magnitude < 4 then return p end
    return p + v * math.min(Aim.PredictAmt + getPingSec(), 0.25)
end

local function scanTarget()
    local char = lp.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then Aim.TargetPart, Aim.TargetPos = nil, nil; return end

    local maxSq = Aim.MaxRange * Aim.MaxRange
    local bestPart, bestScore = nil, math.huge
    local cam = Workspace.CurrentCamera
    local center = cam and Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2) or Vector2.zero

    local function consider(model, isPlayer)
        if not alive(model) then return end
        local pt = partOf(model)
        if not pt then return end
        local d = pt.Position - hrp.Position
        local dSq = d:Dot(d)
        if dSq > maxSq then return end
        local dist = math.sqrt(dSq)

        if Aim.AimMode == "180" and dist > 0.01 and hrp.CFrame.LookVector:Dot(d / dist) < 0 then
            return
        elseif Aim.AimMode == "FOV" and cam then
            local sp, vis = cam:WorldToViewportPoint(pt.Position)
            if not vis or (Vector2.new(sp.X, sp.Y) - center).Magnitude > Aim.FOVRadius then return end
        end

        local score = dist
        if isPlayer and Aim.Priority == "Low HP" then
            local h = model:FindFirstChildOfClass("Humanoid")
            score = h and h.Health or dist
        end
        if score < bestScore then
            bestScore = score
            bestPart = pt
        end
    end

    if Aim.PlayerAim or Soru.Aimbot then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= lp and p.Character then
                if not (Aim.TeamCheck and lp.Team and p.Team == lp.Team) then
                    consider(p.Character, true)
                end
            end
        end
    end

    if not bestPart and Aim.NPCAim then
        local enemies = Workspace:FindFirstChild("Enemies")
        if enemies then
            for _, m in ipairs(enemies:GetChildren()) do
                if not Players:GetPlayerFromCharacter(m) then
                    consider(m, false)
                end
            end
        end
    end

    Aim.TargetPart = bestPart
    Aim.TargetPos = bestPart and predPos(bestPart) or nil
end

local function installAimHook()
    if Aim._hooked or not hookmetamethod or not newcclosure then return end
    Aim._hooked = true
    local mouse = lp:GetMouse()
    pcall(function()
        local oldIndex
        oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, k)
            if Running and self == mouse and not (checkcaller and checkcaller()) and Aim.TargetPos then
                if (Aim.PlayerAim or Aim.NPCAim or Soru.Aimbot) then
                    if k == "Hit" then return CFrame.new(Aim.TargetPos)
                    elseif k == "Target" then return Aim.TargetPart end
                end
            end
            return oldIndex(self, k)
        end))
    end)
end

-- FOV Circle (only rendered when FOVVisible + AimMode == "FOV" + Running)
local fovGui = Instance.new("ScreenGui")
fovGui.Name = "MMHub_FOV"
fovGui.ResetOnSpawn = false
fovGui.IgnoreGuiInset = true
fovGui.DisplayOrder = 99999
fovGui.Parent = parentGui

local fovRing = Instance.new("Frame", fovGui)
fovRing.AnchorPoint = Vector2.new(0.5, 0.5)
fovRing.Position = UDim2.fromScale(0.5, 0.5)
fovRing.BackgroundTransparency = 1
fovRing.Visible = false
Instance.new("UICorner", fovRing).CornerRadius = UDim.new(1, 0)
local fovStroke = Instance.new("UIStroke", fovRing)
fovStroke.Thickness = 1.5
table.insert(ThemeObjs.strokes, fovStroke)

local function syncAimLoop()
    local needLoop = Running and (Aim.PlayerAim or Aim.NPCAim or Soru.Aimbot or (Aim.FOVVisible and Aim.AimMode == "FOV"))
    if needLoop and not Aim._conn then
        installAimHook()
        Aim._conn = RunService.RenderStepped:Connect(function()
            if not Running then return end
            local showFov = Aim.FOVVisible and Aim.AimMode == "FOV"
            fovRing.Visible = showFov
            if showFov then
                fovRing.Size = UDim2.fromOffset(Aim.FOVRadius * 2, Aim.FOVRadius * 2)
                fovRing.Position = UDim2.fromScale(0.5, 0.5)
            end
            if Aim.PlayerAim or Aim.NPCAim or Soru.Aimbot then
                if os.clock() - Aim._lastScan >= 0.08 then
                    Aim._lastScan = os.clock()
                    scanTarget()
                elseif Aim.TargetPart and Aim.TargetPart.Parent then
                    Aim.TargetPos = predPos(Aim.TargetPart)
                end
            else
                Aim.TargetPart, Aim.TargetPos = nil, nil
            end
        end)
    elseif not needLoop and Aim._conn then
        Aim._conn:Disconnect()
        Aim._conn = nil
        fovRing.Visible = false
        Aim.TargetPart, Aim.TargetPos = nil, nil
    end
end

-- ============================================================
-- LIGHTWEIGHT ESP (NO PER-FRAME BILLBOARD RE-PARENTING)
-- ============================================================
local ESP = { Enabled = false, Boxes = true, Health = true, Names = true, _conn = nil, _lastTick = 0, _ui = {} }
local espGui = Instance.new("ScreenGui")
espGui.Name = "MMHub_ESP"
espGui.ResetOnSpawn = false
espGui.IgnoreGuiInset = true
espGui.DisplayOrder = 50000
espGui.Parent = parentGui

local function clearESP()
    for _, pack in pairs(ESP._ui) do
        if pack.frame then pcall(function() pack.frame:Destroy() end) end
    end
    table.clear(ESP._ui)
end

local function ensureESPPack(plr)
    if ESP._ui[plr] then return ESP._ui[plr] end
    local f = Instance.new("Frame", espGui)
    f.BackgroundTransparency = 1
    f.Visible = false

    local box = Instance.new("Frame", f)
    box.Size = UDim2.fromScale(1, 1)
    box.BackgroundTransparency = 1
    local bs = Instance.new("UIStroke", box)
    bs.Color = Color3.fromRGB(255, 255, 255)
    bs.Thickness = 1.2

    local hpBg = Instance.new("Frame", f)
    hpBg.Size = UDim2.new(0, 3, 1, 0)
    hpBg.Position = UDim2.new(0, -6, 0, 0)
    hpBg.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    hpBg.BorderSizePixel = 0

    local hpBar = Instance.new("Frame", hpBg)
    hpBar.AnchorPoint = Vector2.new(0, 1)
    hpBar.Position = UDim2.new(0, 0, 1, 0)
    hpBar.Size = UDim2.new(1, 0, 1, 0)
    hpBar.BackgroundColor3 = Color3.fromRGB(16, 215, 135)
    hpBar.BorderSizePixel = 0

    local lbl = Instance.new("TextLabel", f)
    lbl.Size = UDim2.new(1, 40, 0, 14)
    lbl.Position = UDim2.new(0, -20, 0, -16)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 11
    lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    lbl.TextStrokeTransparency = 0

    local pack = { frame = f, box = box, hpBg = hpBg, hpBar = hpBar, lbl = lbl }
    ESP._ui[plr] = pack
    return pack
end

local function setESP(onState)
    ESP.Enabled = (onState == true)
    if ESP.Enabled and not ESP._conn then
        ESP._conn = RunService.RenderStepped:Connect(function()
            if not Running or not ESP.Enabled then return end
            -- ~30 FPS ESP update keeps visuals smooth while cutting UI layout overhead in half
            if os.clock() - ESP._lastTick < 0.032 then return end
            ESP._lastTick = os.clock()

            local cam = Workspace.CurrentCamera
            local myHRP = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
            if not cam then return end

            for plr, pack in pairs(ESP._ui) do
                if not plr.Parent then
                    pcall(function() pack.frame:Destroy() end)
                    ESP._ui[plr] = nil
                end
            end

            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= lp then
                    local pack = ensureESPPack(plr)
                    local char = plr.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    local hum = char and char:FindFirstChildOfClass("Humanoid")
                    if hrp and hum and hum.Health > 0 then
                        local pos, vis = cam:WorldToViewportPoint(hrp.Position)
                        if vis and pos.Z > 0 then
                            local top = cam:WorldToViewportPoint(hrp.Position + Vector3.new(0, 2.8, 0))
                            local bot = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.2, 0))
                            local h = math.clamp(math.abs(top.Y - bot.Y), 14, 1500)
                            local w = math.clamp(h * 0.65, 10, 1000)
                            pack.frame.Position = UDim2.fromOffset(pos.X - w / 2, pos.Y - h / 2)
                            pack.frame.Size = UDim2.fromOffset(w, h)
                            pack.frame.Visible = true
                            pack.box.Visible = ESP.Boxes
                            pack.hpBg.Visible = ESP.Health
                            if ESP.Health then
                                pack.hpBar.Size = UDim2.new(1, 0, math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1), 0)
                            end
                            pack.lbl.Visible = ESP.Names
                            if ESP.Names then
                                local dist = myHRP and math.floor((hrp.Position - myHRP.Position).Magnitude) or 0
                                pack.lbl.Text = string.format("%s [%dm]", plr.DisplayName, dist)
                            end
                        else
                            pack.frame.Visible = false
                        end
                    else
                        pack.frame.Visible = false
                    end
                end
            end
        end)
    elseif not ESP.Enabled and ESP._conn then
        ESP._conn:Disconnect()
        ESP._conn = nil
        clearESP()
    end
end

-- ============================================================
-- COMPACT GLASS UI
-- ============================================================
local gui = Instance.new("ScreenGui")
gui.Name = "MMHub_UI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 10000
gui.Parent = parentGui

local dockBtn = Instance.new("TextButton", gui)
dockBtn.Size = UDim2.fromOffset(44, 44)
dockBtn.Position = UDim2.new(0, 16, 0.25, 0)
dockBtn.BackgroundColor3 = Color3.fromRGB(16, 16, 28)
dockBtn.Text = "MM"
dockBtn.Font = Enum.Font.GothamBlack
dockBtn.TextSize = 13
dockBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
dockBtn.Visible = false
Instance.new("UICorner", dockBtn).CornerRadius = UDim.new(0, 12)
local dockStr = Instance.new("UIStroke", dockBtn)
dockStr.Thickness = 1.2
table.insert(ThemeObjs.strokes, dockStr)

local win = Instance.new("Frame", gui)
win.Size = UDim2.fromOffset(440, 300)
win.Position = UDim2.new(0.5, -220, 0.5, -150)
win.BackgroundColor3 = Color3.fromRGB(12, 12, 22)
win.BackgroundTransparency = 0.16
win.ClipsDescendants = true
Instance.new("UICorner", win).CornerRadius = UDim.new(0, 16)
local winStr = Instance.new("UIStroke", win)
winStr.Thickness = 1.2
table.insert(ThemeObjs.strokes, winStr)

local bgImg = Instance.new("ImageLabel", win)
bgImg.Size = UDim2.fromScale(1.1, 1.1)
bgImg.Position = UDim2.fromScale(-0.05, -0.05)
bgImg.BackgroundTransparency = 1
bgImg.Image = ""
bgImg.ImageTransparency = 0.25
bgImg.ScaleType = Enum.ScaleType.Crop
bgImg.ZIndex = 0

local topBar = Instance.new("Frame", win)
topBar.Size = UDim2.new(1, 0, 0, 38)
topBar.BackgroundTransparency = 1
topBar.ZIndex = 5

local titleLbl = Instance.new("TextLabel", topBar)
titleLbl.Position = UDim2.fromOffset(14, 0)
titleLbl.Size = UDim2.new(1, -90, 1, 0)
titleLbl.BackgroundTransparency = 1
titleLbl.Text = APP_TITLE .. " • " .. APP_VERSION
titleLbl.Font = Enum.Font.GothamBlack
titleLbl.TextSize = 13
titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLbl.TextXAlignment = Enum.TextXAlignment.Left

local function topBtn(txt, xOff, fn)
    local b = Instance.new("TextButton", topBar)
    b.Size = UDim2.fromOffset(24, 24)
    b.Position = UDim2.new(1, xOff, 0.5, -12)
    b.BackgroundColor3 = Color3.fromRGB(24, 24, 38)
    b.Text = txt
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
    clickBtn(b, fn)
end

topBtn("-", -56, function() win.Visible = false; dockBtn.Visible = true end)
topBtn("X", -28, function()
    Running = false
    setBoost(false); setNoAnim(false); setFastAttack(false); setESP(false)
    Aim.PlayerAim = false; Aim.NPCAim = false; Soru.Aimbot = false; Soru.Infinite = false; Soru.Combo = false
    syncAimLoop()
    for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
    pcall(function() gui:Destroy(); fovGui:Destroy(); espGui:Destroy() end)
end)
clickBtn(dockBtn, function() win.Visible = true; dockBtn.Visible = false end)

-- Dragging
local dragging, dragStart, winStart
topBar.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragging = true; dragStart = i.Position; winStart = win.Position
        i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then dragging = false end end)
    end
end)
UserInputService.InputChanged:Connect(function(i)
    if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - dragStart
        win.Position = UDim2.new(winStart.X.Scale, winStart.X.Offset + d.X, winStart.Y.Scale, winStart.Y.Offset + d.Y)
    end
end)

local nav = Instance.new("ScrollingFrame", win)
nav.Size = UDim2.new(0, 96, 1, -46)
nav.Position = UDim2.fromOffset(8, 40)
nav.BackgroundColor3 = Color3.fromRGB(16, 16, 28)
nav.BackgroundTransparency = 0.4
nav.ScrollBarThickness = 0
nav.AutomaticCanvasSize = Enum.AutomaticSize.Y
nav.ZIndex = 4
Instance.new("UICorner", nav).CornerRadius = UDim.new(0, 10)
local navList = Instance.new("UIListLayout", nav)
navList.Padding = UDim.new(0, 4)
Instance.new("UIPadding", nav).PaddingTop = UDim.new(0, 5)
Instance.new("UIPadding", nav).PaddingLeft = UDim.new(0, 5)
Instance.new("UIPadding", nav).PaddingRight = UDim.new(0, 5)

local body = Instance.new("Frame", win)
body.Size = UDim2.new(1, -116, 1, -46)
body.Position = UDim2.fromOffset(110, 40)
body.BackgroundTransparency = 1
body.ZIndex = 4

local pages, tabBtns = {}, {}
local function showTab(name)
    for k, p in pairs(pages) do p.Visible = (k == name) end
    for k, b in pairs(tabBtns) do
        b.BackgroundColor3 = (k == name) and Accent or Color3.fromRGB(24, 24, 38)
        b.BackgroundTransparency = (k == name) and 0.65 or 0.3
    end
end

local function makePage(name)
    local p = Instance.new("ScrollingFrame", body)
    p.Size = UDim2.fromScale(1, 1)
    p.BackgroundTransparency = 1
    p.ScrollBarThickness = 3
    p.AutomaticCanvasSize = Enum.AutomaticSize.Y
    p.CanvasSize = UDim2.new(0, 0, 0, 0)
    p.Visible = false
    p.ZIndex = 5
    local l = Instance.new("UIListLayout", p)
    l.Padding = UDim.new(0, 6)
    pages[name] = p

    local b = Instance.new("TextButton", nav)
    b.Size = UDim2.new(1, 0, 0, 28)
    b.BackgroundColor3 = Color3.fromRGB(24, 24, 38)
    b.Text = name
    b.Font = Enum.Font.GothamBold
    b.TextSize = 10
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.ZIndex = 6
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    clickBtn(b, function() showTab(name) end)
    tabBtns[name] = b
    return p
end

local function addToggle(parent, label, init, cb)
    local state = (init == true)
    local row = Instance.new("TextButton", parent)
    row.Size = UDim2.new(1, -4, 0, 30)
    row.BackgroundColor3 = Color3.fromRGB(20, 20, 34)
    row.BackgroundTransparency = 0.45
    row.Text = ""
    row.AutoButtonColor = false
    row.ZIndex = 6
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel", row)
    lbl.Position = UDim2.fromOffset(10, 0)
    lbl.Size = UDim2.new(1, -56, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 10
    lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    lbl.TextXAlignment = Enum.TextXAlignment.Left

    local sw = Instance.new("Frame", row)
    sw.Size = UDim2.fromOffset(34, 18)
    sw.Position = UDim2.new(1, -42, 0.5, -9)
    sw.BackgroundColor3 = state and Accent or Color3.fromRGB(30, 28, 42)
    Instance.new("UICorner", sw).CornerRadius = UDim.new(1, 0)
    ThemeObjs.toggles[sw] = state

    local knob = Instance.new("Frame", sw)
    knob.Size = UDim2.fromOffset(12, 12)
    knob.Position = state and UDim2.new(1, -15, 0.5, -6) or UDim2.fromOffset(3, 3)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local function setVal(v, runCb)
        state = (v == true)
        ThemeObjs.toggles[sw] = state
        sw.BackgroundColor3 = state and Accent or Color3.fromRGB(30, 28, 42)
        TweenService:Create(knob, TweenInfo.new(0.14), {
            Position = state and UDim2.new(1, -15, 0.5, -6) or UDim2.fromOffset(3, 3)
        }):Play()
        if runCb and cb then pcall(cb, state) end
        if TriggerSave then TriggerSave() end
    end

    clickBtn(row, function() setVal(not state, true) end)
    return { Set = setVal }
end

local function addCycle(parent, prefix, opts, startIdx, cb)
    local idx = startIdx or 1
    local b = Instance.new("TextButton", parent)
    b.Size = UDim2.new(1, -4, 0, 28)
    b.BackgroundColor3 = Color3.fromRGB(24, 24, 40)
    b.BackgroundTransparency = 0.35
    b.Font = Enum.Font.GothamBold
    b.TextSize = 10
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.ZIndex = 6
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    local function upd() b.Text = prefix .. ": " .. tostring(opts[idx]) end
    upd()
    clickBtn(b, function()
        idx = (idx % #opts) + 1
        upd()
        if cb then pcall(cb, opts[idx], idx) end
        if TriggerSave then TriggerSave() end
    end)
    return b
end

local function addAction(parent, text, cb)
    local b = Instance.new("TextButton", parent)
    b.Size = UDim2.new(1, -4, 0, 28)
    b.BackgroundColor3 = Color3.fromRGB(28, 28, 46)
    b.BackgroundTransparency = 0.25
    b.Text = text
    b.Font = Enum.Font.GothamBold
    b.TextSize = 10
    b.TextColor3 = Accent
    b.ZIndex = 6
    table.insert(ThemeObjs.texts, b)
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    clickBtn(b, cb)
    return b
end

-- Build Tabs
local pHome = makePage("Home")
local pAim = makePage("Aimbot")
local pPvP = makePage("PvP")
local pSoru = makePage("Soru")
local pESP = makePage("Visuals")
local pCfg = makePage("Tweaks")

addToggle(pHome, "FFlags FPS Boost", false, setBoost)
addToggle(pHome, "No Animations", false, setNoAnim)
addToggle(pHome, "Fast Attack", false, setFastAttack)
addToggle(pHome, "Player Silent Aim", false, function(v) Aim.PlayerAim = v; syncAimLoop() end)

addToggle(pAim, "Player Silent Aim", false, function(v) Aim.PlayerAim = v; syncAimLoop() end)
addToggle(pAim, "NPC Silent Aim", false, function(v) Aim.NPCAim = v; syncAimLoop() end)
addToggle(pAim, "Velocity Prediction", true, function(v) Aim.Predict = v end)
addToggle(pAim, "Team Check", false, function(v) Aim.TeamCheck = v end)
addToggle(pAim, "Show FOV Ring", false, function(v) Aim.FOVVisible = v; syncAimLoop() end)
addCycle(pAim, "Aim Mode", { "360", "FOV", "180" }, 1, function(v) Aim.AimMode = v; syncAimLoop() end)
addCycle(pAim, "Priority", { "Nearest", "Low HP" }, 1, function(v) Aim.Priority = v end)
addCycle(pAim, "Hitbox", { "HumanoidRootPart", "Head", "UpperTorso" }, 1, function(v) Aim.Hitbox = v end)

addToggle(pPvP, "Fast Attack", false, setFastAttack)
addCycle(pPvP, "Attack Delay", { "40ms", "60ms", "100ms", "150ms" }, 2, function(v)
    FastAttack.Delay = (tonumber(v:match("%d+")) or 60) / 1000
end)
addCycle(pPvP, "Attack Range", { "45", "65", "90", "120" }, 2, function(v)
    FastAttack.Range = tonumber(v) or 65
end)

addToggle(pSoru, "Infinite Soru", false, function(v)
    Soru.Infinite = v
    if lp.Character then hookSoruChar(lp.Character) end
end)
addToggle(pSoru, "Soru Aimbot", false, function(v) Soru.Aimbot = v; syncAimLoop() end)
addToggle(pSoru, "Auto Skill Combo (R / Flash)", false, function(v) Soru.Combo = v end)
addCycle(pSoru, "Combo Weapon", { "Fruit", "Melee", "Sword", "Gun" }, 1, function(v) Soru.Weapon = v end)
addCycle(pSoru, "Combo Key", { "Z", "X", "C", "V", "F" }, 1, function(v) Soru.Key = v end)

addToggle(pESP, "Player ESP", false, setESP)
addToggle(pESP, "ESP Boxes", true, function(v) ESP.Boxes = v end)
addToggle(pESP, "ESP Health", true, function(v) ESP.Health = v end)
addToggle(pESP, "ESP Names", true, function(v) ESP.Names = v end)

addCycle(pCfg, "Theme", THEME_LIST, 1, setTheme)
addCycle(pCfg, "Wallpaper", { "Dark Glass", "Ashen One" }, 1, function(_, idx)
    bgImg.Image = (idx == 2) and DEFAULT_WALLPAPER_ID or ""
end)
addAction(pCfg, "Save Config Now", function()
    pcall(function()
        if writefile then
            if makefolder and not (isfile and isfile("MMHub")) then pcall(makefolder, "MMHub") end
            writefile(CONFIG_FILE_PATH, HttpService:JSONEncode({
                Theme = CurrentTheme,
                AimMode = Aim.AimMode,
                Priority = Aim.Priority,
                Hitbox = Aim.Hitbox,
                Predict = Aim.Predict,
                TeamCheck = Aim.TeamCheck,
                SoruWeapon = Soru.Weapon,
                SoruKey = Soru.Key,
            }))
        end
    end)
end)
addAction(pCfg, "Rejoin Server", function()
    pcall(function() game:GetService("TeleportService"):Teleport(game.PlaceId, lp) end)
end)

TriggerSave = function()
    if not Running or not writefile then return end
    pcall(function()
        if makefolder and not (isfile and isfile("MMHub")) then pcall(makefolder, "MMHub") end
        writefile(CONFIG_FILE_PATH, HttpService:JSONEncode({
            Theme = CurrentTheme,
            AimMode = Aim.AimMode,
            Priority = Aim.Priority,
            Hitbox = Aim.Hitbox,
            Predict = Aim.Predict,
            TeamCheck = Aim.TeamCheck,
            SoruWeapon = Soru.Weapon,
            SoruKey = Soru.Key,
        }))
    end)
end

-- Load saved config if present
pcall(function()
    if isfile and readfile and isfile(CONFIG_FILE_PATH) then
        local data = HttpService:JSONDecode(readfile(CONFIG_FILE_PATH))
        if type(data) == "table" then
            if data.Theme then setTheme(data.Theme) end
            if data.AimMode then Aim.AimMode = data.AimMode end
            if data.Priority then Aim.Priority = data.Priority end
            if data.Hitbox then Aim.Hitbox = data.Hitbox end
            if type(data.Predict) == "boolean" then Aim.Predict = data.Predict end
            if type(data.TeamCheck) == "boolean" then Aim.TeamCheck = data.TeamCheck end
            if data.SoruWeapon then Soru.Weapon = data.SoruWeapon end
            if data.SoruKey then Soru.Key = data.SoruKey end
        end
    end
end)

-- Rainbow theme ticker (only runs when Rainbow is chosen and UI is visible)
on(RunService.RenderStepped:Connect(function()
    if Running and RainbowOn and win.Visible then
        Accent = Color3.fromHSV((os.clock() * 0.4) % 1, 0.85, 1)
        refreshTheme()
    end
end))

refreshTheme()
showTab("Home")

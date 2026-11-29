-- M_M Hub v4.7 | Delta Mobile / Blox Fruits (Fault-Tolerant + Soru Controller)
local function showStartupError(errMsg)
	warn("[M_M Hub v4.7 Error] " .. tostring(errMsg))
	pcall(function()
		local plrs = game:GetService("Players")
		local lp = plrs.LocalPlayer
		local parent = (type(gethui) == "function" and gethui()) or (lp and lp:FindFirstChildOfClass("PlayerGui")) or game:GetService("CoreGui")
		if not parent then return end
		local sg = Instance.new("ScreenGui")
		sg.Name = "MMHub_ErrorGui"
		sg.ResetOnSpawn = false
		sg.DisplayOrder = 999
		sg.Parent = parent

		local box = Instance.new("TextLabel", sg)
		box.Size = UDim2.new(0, 320, 0, 70)
		box.Position = UDim2.new(0.5, -160, 0.15, 0)
		box.BackgroundColor3 = Color3.fromRGB(28, 12, 18)
		box.TextColor3 = Color3.fromRGB(255, 110, 110)
		box.Font = Enum.Font.GothamBold
		box.TextSize = 10
		box.TextWrapped = true
		box.Text = "M_M Hub v4.7 failed to start:\n" .. tostring(errMsg)
		Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)
	end)
end

local okMain, mainErr = pcall(function()
	local Players = game:GetService("Players")
	local Workspace = game:GetService("Workspace")
	local UserInputService = game:GetService("UserInputService")
	local RunService = game:GetService("RunService")
	local Lighting = game:GetService("Lighting")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Stats = game:GetService("Stats")
	local SoundService = game:GetService("SoundService")
	local TeleportService = game:GetService("TeleportService")
	local HttpService = game:GetService("HttpService")
	local GuiService = game:GetService("GuiService")

	local VirtualInputManager = nil
	pcall(function() VirtualInputManager = game:GetService("VirtualInputManager") end)

	local VirtualUser = nil
	pcall(function() VirtualUser = game:GetService("VirtualUser") end)

	local APP_TITLE = "M_M Hub"
	local APP_VERSION = "v4.7"
	local APP_AUTHOR = "M_M"
	local DEFAULT_LOGO_ID = "rbxassetid://133155251609559"
	local SAVE_FILE = "MMHub_BloxFruits_v4_7.json"
	local SAVE_GLOBAL_KEY = "_MMHub_BF_Save_v4_7"

	local MEDIA_PRESETS = {
		None = {
			label = "None",
			bg1 = Color3.fromRGB(10, 8, 16),
			bg2 = Color3.fromRGB(16, 13, 26),
			badge = "MM",
			paths = {},
		},
		["skirk_neko.jpg"] = {
			label = "skirk_neko.jpg",
			bg1 = Color3.fromRGB(54, 24, 84),
			bg2 = Color3.fromRGB(18, 12, 34),
			badge = "SK",
			paths = { "skirk_neko.jpg", "MMHub/skirk_neko.jpg", "MMHub/Wallpapers/skirk_neko.jpg", "DarlingX/skirk_neko.jpg", "DarlingX/Wallpapers/skirk_neko.jpg" },
		},
		["zankou_nte.jpg"] = {
			label = "zankou_nte.jpg",
			bg1 = Color3.fromRGB(84, 14, 42),
			bg2 = Color3.fromRGB(22, 8, 18),
			badge = "ZN",
			paths = { "zankou_nte.jpg", "MMHub/zankou_nte.jpg", "MMHub/Wallpapers/zankou_nte.jpg", "DarlingX/zankou_nte.jpg", "DarlingX/Wallpapers/zankou_nte.jpg" },
		},
		["cyan_neko.jpg"] = {
			label = "cyan_neko.jpg",
			bg1 = Color3.fromRGB(14, 56, 62),
			bg2 = Color3.fromRGB(12, 18, 26),
			badge = "CN",
			paths = { "cyan_neko.jpg", "MMHub/cyan_neko.jpg", "MMHub/Wallpapers/cyan_neko.jpg", "DarlingX/cyan_neko.jpg", "DarlingX/Wallpapers/cyan_neko.jpg" },
		},
		["frieren.jpg"] = {
			label = "frieren.jpg",
			bg1 = Color3.fromRGB(38, 38, 44),
			bg2 = Color3.fromRGB(12, 12, 14),
			badge = "FR",
			paths = { "frieren.jpg", "MMHub/frieren.jpg", "MMHub/Wallpapers/frieren.jpg", "DarlingX/frieren.jpg", "DarlingX/Wallpapers/frieren.jpg" },
		},
		["deepseek_chan.jpg"] = {
			label = "deepseek_chan.jpg",
			bg1 = Color3.fromRGB(20, 38, 92),
			bg2 = Color3.fromRGB(14, 12, 34),
			badge = "DS",
			paths = { "deepseek_chan.jpg", "MMHub/deepseek_chan.jpg", "MMHub/Wallpapers/deepseek_chan.jpg", "DarlingX/deepseek_chan.jpg", "DarlingX/Wallpapers/deepseek_chan.jpg" },
		},
	}

	local MEDIA_CHOICES = {
		"None",
		"skirk_neko.jpg",
		"zankou_nte.jpg",
		"cyan_neko.jpg",
		"frieren.jpg",
		"deepseek_chan.jpg",
	}

	local TAB_MIN_CANVAS = {
		Home = 210,
		Aimbot = 520,
		PvP = 660,
		Macro = 320,
		Mobility = 540,
		Visuals = 560,
		Save = 210,
		Themes = 210,
	}

	local function resolveLocalAsset(preset)
		if type(preset) ~= "table" or type(preset.paths) ~= "table" then return nil end
		if type(getcustomasset) ~= "function" or type(isfile) ~= "function" then return nil end
		for _, rel in ipairs(preset.paths) do
			local ok, exists = pcall(isfile, rel)
			if ok and exists then
				local gOk, asset = pcall(getcustomasset, rel)
				if gOk and type(asset) == "string" and #asset > 0 then
					return asset
				end
			end
		end
		return nil
	end

	local lp = Players.LocalPlayer
	if not lp then
		Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
		lp = Players.LocalPlayer
	end

	local mouse = nil
	pcall(function() mouse = lp:GetMouse() end)
	local camera = Workspace.CurrentCamera

	local function getGuiParent()
		local pg = nil
		if lp then
			pcall(function() pg = lp:FindFirstChildOfClass("PlayerGui") or lp:WaitForChild("PlayerGui", 5) end)
		end
		if type(gethui) == "function" then
			local ok, h = pcall(gethui)
			if ok and h then return h end
		end
		if pg then return pg end
		local cg = nil
		pcall(function() cg = game:GetService("CoreGui") end)
		return cg or pg
	end

	local guiParent = getGuiParent()
	if not guiParent then error("No GUI parent available") end

	pcall(function() RunService:UnbindFromRenderStep("MMHub_AntiShake") end)
	pcall(function()
		for _, container in ipairs({ guiParent, lp and lp:FindFirstChildOfClass("PlayerGui") }) do
			if container then
				for _, child in ipairs(container:GetChildren()) do
					if child.Name:match("^MMHub_") or child.Name:match("^DarlingX_") or child.Name == "DarlingFloatingWidgets"
						or child.Name == "DarlingPvPESPOverlay" or child.Name == "DarlingWaterPlatform"
						or child.Name == "SuperJumpWidget" or child.Name == "CamlockWidget" or child.Name == "DragonM1Widget" or child.Name == "SanguineWidget" then
						pcall(function() child:Destroy() end)
					end
				end
			end
		end
	end)

	local Running = true
	local Conns = {}
	local function on(conn)
		if conn then table.insert(Conns, conn) end
		return conn
	end

	local baseFOV = (camera and camera.FieldOfView > 0 and camera.FieldOfView <= 120) and camera.FieldOfView or 70
	local defaultWalkSpeed = 16
	local defaultJumpPower = 50

	local function syncCharacterDefaults(char)
		if not char then return end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			if hum.WalkSpeed > 0 and hum.WalkSpeed <= 100 then defaultWalkSpeed = hum.WalkSpeed end
			if hum.JumpPower > 0 and hum.JumpPower <= 200 then defaultJumpPower = hum.JumpPower end
		end
	end

	if lp then
		if lp.Character then syncCharacterDefaults(lp.Character) end
		on(lp.CharacterAdded:Connect(function(char)
			task.defer(syncCharacterDefaults, char)
		end))
	end

	on(Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		if Workspace.CurrentCamera then
			camera = Workspace.CurrentCamera
			if camera.FieldOfView > 0 and camera.FieldOfView <= 120 then
				baseFOV = camera.FieldOfView
			end
		end
	end))

	local function encodePos(ud)
		return { xs = ud.X.Scale, xo = ud.X.Offset, ys = ud.Y.Scale, yo = ud.Y.Offset }
	end

	local function decodePos(t, fallback)
		if type(t) == "table" and tonumber(t.xs) and tonumber(t.xo) and tonumber(t.ys) and tonumber(t.yo) then
			return UDim2.new(t.xs, t.xo, t.ys, t.yo)
		end
		return fallback
	end

	local DEFAULTS = {
		AutoSave = true,
		Theme = "Purple",
		Aim = {
			Enabled = false, ShowButton = true, LockUI = false, Players = true, NPCs = true,
			LockPlayer = false, Priority = "Nearest", Mode = "360", Part = "HumanoidRootPart",
			Range = 1400, Predict = true, PredictFactor = 0.13, FOV = false, FOVRadius = 150,
			FOVOrigin = "Center", Tracer = false, BL_Z = false, BL_X = false, BL_C = false, BL_V = false, BL_F = false,
		},
		PvP = {
			Camlock = false, CamlockWidget = false, CamlockMaxDist = 800, Smooth = 0.85,
			FastAttack = false, FastAttackDist = 85, AttackDelay = 0.06, DragonGunM1 = false,
			DragonGunWidget = false, DragonGunDist = 400, ShotsPerFrame = 3, SanguineBoost = false,
			SanguineWidget = false, AutoBuso = false, AutoKen = false, AutoV3 = false, AutoV4 = false,
			AntiStun = false, UnbreakableSkills = false, Combo = false, ComboDelay = 0.25,
			SoruInfinite = false, SoruAimbot = false, SoruMaxDist = 2000, SoruCombo = false,
			SoruWeapon = "Fruit", SoruKey = "Z", SoruDelay = 0.25,
		},
		Macro = {
			Enabled = false, ShowButton = true, Slot = "Slot 1", Move = "Z",
			Steps = { { slot = "Slot 1", move = "Z" }, { slot = "Slot 1", move = "X" } },
			Delay = 0.25, Loop = true, AutoEquip = true,
		},
		Move = {
			SpeedOn = false, Speed = 28, JumpOn = false, Jump = 50, DashOn = false, DashLen = 30,
			SuperJump = false, SuperJumpWidget = false, SuperJumpPower = 216, FlyOn = false,
			FlySpeed = 70, InfJump = false, Noclip = false, WaterWalk = false, AntiLava = false,
			SoruDist = 20, AntiAFK = true,
		},
		Visual = {
			FFlags1 = false, NoAnim = false, PlayerESP = false, NPCESP = false, ESPMode = "2D Boxes",
			ESPBoxes = true, ESPHealth = true, ESPDistance = true, ESPExtra = true, ESPChams = false,
			ESPTracers = false, StatsHUD = true, CleanCam = false, NoShake = false, MuteMusic = false,
			FPSBoost = false, IconImage = "zankou_nte.jpg", WallpaperImage = "skirk_neko.jpg", WallpaperOpacity = 0.35,
		},
		UI = {
			MainPos = nil, AimPos = nil, MacroPos = nil, ReopenPos = nil, HudPos = nil,
			W_JumpPos = nil, W_LockPos = nil, W_GunPos = nil, W_BoostPos = nil,
		},
	}

	local function cloneTbl(t)
		if type(t) ~= "table" then return t end
		local r = {}
		for k, v in pairs(t) do r[k] = cloneTbl(v) end
		return r
	end

	local function fillMissing(dst, src)
		for k, v in pairs(src) do
			if type(v) == "table" then
				if type(dst[k]) ~= "table" then dst[k] = cloneTbl(v) else fillMissing(dst[k], v) end
			elseif dst[k] == nil then
				dst[k] = v
			end
		end
	end

	local function loadConfig()
		local rawData = nil
		if type(_G[SAVE_GLOBAL_KEY]) == "table" then
			rawData = cloneTbl(_G[SAVE_GLOBAL_KEY])
		elseif type(isfile) == "function" and type(readfile) == "function" then
			local ok, txt = pcall(function()
				if isfile(SAVE_FILE) then return readfile(SAVE_FILE) end
				return nil
			end)
			if ok and type(txt) == "string" and #txt > 2 then
				local dOk, dec = pcall(function() return HttpService:JSONDecode(txt) end)
				if dOk and type(dec) == "table" then rawData = dec end
			end
		end
		local cfg = cloneTbl(DEFAULTS)
		if rawData then pcall(fillMissing, cfg, rawData) end
		return cfg
	end

	local S = loadConfig()
	S.PvP.AutoBuso = false
	S.PvP.Camlock = false
	S.PvP.DragonGunM1 = false
	S.Visual.FFlags1 = false
	_G.MMHub = { Settings = S }

	local captureUIPositions = nil
	local function saveConfigNow()
		if captureUIPositions then pcall(captureUIPositions) end
		local snap = cloneTbl(S)
		_G[SAVE_GLOBAL_KEY] = snap
		if type(writefile) == "function" then
			pcall(function() writefile(SAVE_FILE, HttpService:JSONEncode(snap)) end)
		end
	end

	local function maybeSave()
		if S.AutoSave then pcall(saveConfigNow) end
	end

	local toast = nil

	local function getRoot(model)
		if not model then return nil end
		return model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso") or model:FindFirstChild("Head")
	end

	local function aliveHum(model)
		if not model or not model:IsA("Model") then return nil end
		local h = model:FindFirstChildOfClass("Humanoid")
		if h and h.Health > 0 and getRoot(model) then return h end
		return nil
	end

	local function enemyPlr(plr)
		if not plr or plr == lp then return false end
		if lp and lp.Team and plr.Team and lp.Team == plr.Team and lp.Team.Name == "Marines" then return false end
		return plr.Character and aliveHum(plr.Character) ~= nil
	end

	local function isBlacklisted(model)
		if not model then return false end
		local map = { Z = S.Aim.BL_Z, X = S.Aim.BL_X, C = S.Aim.BL_C, V = S.Aim.BL_V, F = S.Aim.BL_F }
		for k, bl in pairs(map) do
			if bl and (model:GetAttribute("Skill" .. k) == true or model:GetAttribute("Using" .. k) == true or model:FindFirstChild("Skill" .. k) or model:FindFirstChild(k .. "Active")) then
				return true
			end
		end
		return false
	end

	local npcCache, lastNpcRefresh = {}, 0
	local npcFolder = Workspace:FindFirstChild("Enemies")
	local function getNPCList()
		local now = os.clock()
		if now - lastNpcRefresh < 0.85 then return npcCache end
		lastNpcRefresh = now
		if not npcFolder then npcFolder = Workspace:FindFirstChild("Enemies") end
		table.clear(npcCache)
		local src = npcFolder or Workspace
		for _, item in ipairs(src:GetChildren()) do
			if item:IsA("Model") and (not lp or item ~= lp.Character) and not Players:GetPlayerFromCharacter(item) and aliveHum(item) then
				table.insert(npcCache, item)
			end
		end
		return npcCache
	end

	local cachedPing, lastPingTick = 0, 0
	local function getPing()
		local now = os.clock()
		if now - lastPingTick >= 2.5 then
			lastPingTick = now
			pcall(function()
				local net = Stats and Stats:FindFirstChild("Network")
				local item = net and net:FindFirstChild("ServerStatsItem") and net.ServerStatsItem:FindFirstChild("Data Ping")
				local v = item and item:GetValue()
				if tonumber(v) then cachedPing = math.clamp(math.floor(v + 0.5), 0, 2500) end
			end)
		end
		return cachedPing
	end

	local lockedPlr, bestTargetModel, bestTargetPos = nil, nil, nil

	local function isWithinMode(root, center)
		if not camera then return true end
		local sp, onScreen = camera:WorldToViewportPoint(root.Position)
		if S.Aim.Mode == "FOV" then
			if not onScreen or sp.Z <= 0 then return false end
			return (Vector2.new(sp.X, sp.Y) - center).Magnitude <= S.Aim.FOVRadius
		elseif S.Aim.Mode == "180" then
			if sp.Z <= 0 then return false end
			return camera.CFrame.LookVector:Dot((root.Position - camera.CFrame.Position).Unit) >= -0.1
		end
		return true
	end

	local function pickTarget()
		if not S.Aim.Enabled or (not S.Aim.Players and not S.Aim.NPCs) then return nil end
		local myRoot = getRoot(lp and lp.Character)
		local origin = (myRoot and myRoot.Position) or (camera and camera.CFrame.Position)
		if not origin then return nil end
		local center = camera and Vector2.new(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5) or Vector2.new(500, 300)
		if S.Aim.FOVOrigin == "Mouse" then center = UserInputService:GetMouseLocation() end

		if S.Aim.LockPlayer and S.Aim.Players and lockedPlr and enemyPlr(lockedPlr) and not isBlacklisted(lockedPlr.Character) then
			local r = getRoot(lockedPlr.Character)
			if r and (r.Position - origin).Magnitude <= S.Aim.Range and isWithinMode(r, center) then
				return lockedPlr.Character
			end
			lockedPlr = nil
		end

		local chosen, bestScore = nil, math.huge
		local function check(model, plr)
			if isBlacklisted(model) then return end
			local root, hum = getRoot(model), aliveHum(model)
			if not root or not hum then return end
			local dist = (root.Position - origin).Magnitude
			if dist > S.Aim.Range or not isWithinMode(root, center) then return end
			local score = dist
			if S.Aim.Priority == "Low HP" then score = hum.Health
			elseif S.Aim.Priority == "Looking At Me" then
				local toMe = origin - root.Position
				if toMe.Magnitude > 0.01 then score = 1 - root.CFrame.LookVector:Dot(toMe.Unit) end
			end
			if score < bestScore then
				bestScore = score
				chosen = model
				if plr and S.Aim.LockPlayer then lockedPlr = plr end
			end
		end

		if S.Aim.Players then
			for _, plr in ipairs(Players:GetPlayers()) do if enemyPlr(plr) then check(plr.Character, plr) end end
		end
		if S.Aim.NPCs then
			for _, m in ipairs(getNPCList()) do check(m, nil) end
		end
		return chosen
	end

	local function calcAimPos(model)
		if not model then return nil end
		local part = model:FindFirstChild(S.Aim.Part) or getRoot(model)
		if not part then return nil end
		local p = part.Position
		if S.Aim.Predict then
			local vel = part.AssemblyLinearVelocity or Vector3.zero
			local lead = math.clamp((S.Aim.PredictFactor or 0.13) + (math.clamp(cachedPing / 1000, 0, 0.25) * 0.35), 0, 0.45)
			p = p + vel * lead
		end
		return p
	end

	_G.MMHub.GetTarget = function() return bestTargetModel, bestTargetPos end
	_G.MMHub.GetAimPosition = function() return bestTargetPos end

	local KEYCODES = { Z = Enum.KeyCode.Z, X = Enum.KeyCode.X, C = Enum.KeyCode.C, V = Enum.KeyCode.V, F = Enum.KeyCode.F, T = Enum.KeyCode.T, Y = Enum.KeyCode.Y }
	local heldKeys, heldTool, lastSkillPulse, lastAttackTick = {}, nil, 0, 0

	local function keyDown(kc)
		if not kc then return end
		if VirtualInputManager then pcall(function() VirtualInputManager:SendKeyEvent(true, kc, false, game) end) end
		if type(keypress) == "function" then pcall(keypress, kc) end
	end

	local function keyUp(kc)
		if not kc then return end
		if VirtualInputManager then pcall(function() VirtualInputManager:SendKeyEvent(false, kc, false, game) end) end
		if type(keyrelease) == "function" then pcall(keyrelease, kc) end
	end

	local function releaseAllHeld()
		for kc in pairs(heldKeys) do heldKeys[kc] = nil; keyUp(kc) end
		heldTool = nil
	end

	local function getEquippedTool()
		local char = lp and lp.Character
		if not char then return nil end
		local tool = char:FindFirstChildOfClass("Tool")
		if tool then return tool end
		for _, child in ipairs(char:GetChildren()) do if child:IsA("Tool") then return child end end
		return nil
	end

	local function activateToolNow()
		local tool = getEquippedTool() or heldTool
		if tool and tool.Parent == (lp and lp.Character) then
			pcall(function() tool:Activate() end)
			return true
		end
		return false
	end

	local function triggerSkillKey(kc)
		if not kc then return end
		if S.PvP.UnbreakableSkills then
			heldKeys[kc] = true
			local tool = getEquippedTool()
			if tool then heldTool = tool end
			keyDown(kc); activateToolNow()
			return
		end
		keyDown(kc)
		task.delay(0.02, function() keyUp(kc) end)
	end

	on(UserInputService.InputBegan:Connect(function(inp, gp)
		if gp or not Running or not S.PvP.UnbreakableSkills then return end
		if inp.UserInputType == Enum.UserInputType.Keyboard then
			for _, kc in pairs({ KEYCODES.Z, KEYCODES.X, KEYCODES.C, KEYCODES.V, KEYCODES.F }) do
				if inp.KeyCode == kc then
					heldKeys[kc] = true
					local tool = getEquippedTool()
					if tool then heldTool = tool end
					keyDown(kc); activateToolNow()
				end
			end
		end
	end))

	on(UserInputService.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.Keyboard and heldKeys[inp.KeyCode] then
			heldKeys[inp.KeyCode] = nil
			keyUp(inp.KeyCode)
			if next(heldKeys) == nil then heldTool = nil end
		end
	end))

	-- Soru Controller
	local FLASH_NAMES = { "FlashStepRegular", "FlashStepDraco", "FlashStep", "Flashstep", "Soru" }
	local FLASH_IDS = { "17555632156", "18461649274", "616006778", "616010882", "5403485593", "5403491911" }

	local function isFlashstepAnim(track)
		if not track then return false end
		local name = track.Name and track.Name:lower() or ""
		for _, n in ipairs(FLASH_NAMES) do if name:find(n:lower(), 1, true) then return true end end
		local anim = track.Animation
		local id = anim and anim.AnimationId:match("%d+") or ""
		for _, fid in ipairs(FLASH_IDS) do if id == fid then return true end end
		return false
	end

	local function getSoruAimbotHRP()
		local myChar = lp and lp.Character
		local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if not myHRP then return nil end
		local maxDist = S.PvP.SoruMaxDist or 2000
		if lockedPlr and enemyPlr(lockedPlr) and lockedPlr.Character then
			local eHRP = lockedPlr.Character:FindFirstChild("HumanoidRootPart")
			local eHum = lockedPlr.Character:FindFirstChildOfClass("Humanoid")
			if eHRP and eHum and eHum.Health > 0 and (myHRP.Position - eHRP.Position).Magnitude <= maxDist then return eHRP end
		end
		local closestDist, bestHRP = maxDist, nil
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= lp and p.Character then
				local eHRP = p.Character:FindFirstChild("HumanoidRootPart")
				local eHum = p.Character:FindFirstChildOfClass("Humanoid")
				if eHRP and eHum and eHum.Health > 0 then
					local d = (myHRP.Position - eHRP.Position).Magnitude
					if d < closestDist then closestDist = d; bestHRP = eHRP end
				end
			end
		end
		return bestHRP
	end

	local soruHooked = false
	local function ensureSoruHook()
		if soruHooked or not mouse then return end
		if type(hookmetamethod) ~= "function" or type(newcclosure) ~= "function" then return end
		pcall(function()
			local oldIndex = nil
			oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
				if Running and S.PvP.SoruAimbot and type(checkcaller) == "function" and not checkcaller() and self == mouse and (key == "Hit" or key == "Target") then
					local targetHRP = getSoruAimbotHRP()
					if targetHRP then
						if key == "Hit" then return CFrame.new(targetHRP.Position)
						elseif key == "Target" then return targetHRP end
					end
				end
				return oldIndex(self, key)
			end))
			soruHooked = true
		end)
	end

	local function isToolMatchingType(tool, targetType)
		if not tool or not tool:IsA("Tool") then return false end
		local tt, name = (tool.ToolTip or ""):lower(), tool.Name:lower()
		local tType = (targetType or "Fruit"):lower()
		if tType:find("fruit") then return tt:find("fruit") ~= nil or name:find("fruit") ~= nil or name:find("portal") ~= nil
		elseif tType:find("melee") then return tt:find("melee") ~= nil or name:find("combat") ~= nil or name:find("fist") ~= nil or name:find("sanguine") ~= nil or name:find("karate") ~= nil
		elseif tType:find("sword") then return tt:find("sword") ~= nil or name:find("blade") ~= nil or name:find("katana") ~= nil or name:find("saber") ~= nil
		elseif tType:find("gun") then return tt:find("gun") ~= nil or name:find("rifle") ~= nil or name:find("cannon") ~= nil or name:find("flintlock") ~= nil end
		return name:find(tType) ~= nil
	end

	local soruComboBusy = false
	local function executeSoruCombo()
		if not Running or not S.PvP.SoruCombo or soruComboBusy then return end
		soruComboBusy = true
		task.spawn(function()
			task.wait(tonumber(S.PvP.SoruDelay) or 0.25)
			if not Running or not S.PvP.SoruCombo then soruComboBusy = false; return end
			local myChar = lp and lp.Character
			local hum = myChar and myChar:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 then soruComboBusy = false; return end
			local targetType = S.PvP.SoruWeapon or "Fruit"
			local foundTool = nil
			for _, item in ipairs(myChar:GetChildren()) do
				if isToolMatchingType(item, targetType) then foundTool = item; break end
			end
			if not foundTool and lp and lp:FindFirstChild("Backpack") then
				for _, item in ipairs(lp.Backpack:GetChildren()) do
					if isToolMatchingType(item, targetType) then
						foundTool = item
						pcall(function() hum:EquipTool(foundTool) end)
						task.wait(0.08)
						break
					end
				end
			end
			local kc = KEYCODES[S.PvP.SoruKey or "Z"] or Enum.KeyCode.Z
			pcall(function()
				if VirtualInputManager then
					VirtualInputManager:SendKeyEvent(true, kc, false, game)
					task.wait(0.06)
					VirtualInputManager:SendKeyEvent(false, kc, false, game)
				elseif type(keypress) == "function" then
					keypress(kc); task.wait(0.06)
					if type(keyrelease) == "function" then keyrelease(kc) end
				end
			end)
			task.wait(0.5)
			soruComboBusy = false
		end)
	end

	local function bindSoruCharacter(char)
		if not char then return end
		if S.PvP.SoruInfinite then
			pcall(function() char:SetAttribute("FlashstepCooldown", 1) end)
			on(char:GetAttributeChangedSignal("FlashstepCooldown"):Connect(function()
				if Running and S.PvP.SoruInfinite and char:GetAttribute("FlashstepCooldown") ~= 1 then
					pcall(function() char:SetAttribute("FlashstepCooldown", 1) end)
				end
			end))
		end
		local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 4)
		if hum then
			on(hum.AnimationPlayed:Connect(function(track)
				if Running and S.PvP.SoruCombo and isFlashstepAnim(track) then executeSoruCombo() end
			end))
		end
	end

	if lp then
		if lp.Character then bindSoruCharacter(lp.Character) end
		on(lp.CharacterAdded:Connect(function(char) task.defer(bindSoruCharacter, char) end))
	end

	on(UserInputService.InputBegan:Connect(function(inp, gp)
		if gp or not Running then return end
		if inp.KeyCode == Enum.KeyCode.R and S.PvP.SoruCombo then executeSoruCombo() end
	end))

	local function runAutoCombatPassives()
		local char = lp and lp.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hum or hum.Health <= 0 then return end
		if S.PvP.AutoBuso then
			pcall(function()
				if not char:FindFirstChild("HasBuso") then
					local remotes = ReplicatedStorage:FindFirstChild("Remotes")
					local commF = remotes and (remotes:FindFirstChild("CommF_") or remotes:FindFirstChild("CommF"))
					if commF then commF:InvokeServer("Buso") end
				end
			end)
		end
		if S.PvP.AutoKen then
			pcall(function()
				local commE = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommE")
				if commE then commE:FireServer("Ken", true) end
			end)
		end
		if S.PvP.AutoV3 then
			pcall(function()
				local commE = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommE")
				if commE then commE:FireServer("ActivateAbility") end
			end)
		end
		if S.PvP.AutoV4 then
			pcall(function()
				local awk = (lp.Backpack and lp.Backpack:FindFirstChild("Awakening")) or (char and char:FindFirstChild("Awakening"))
				if awk and awk:FindFirstChild("RemoteFunction") then
					awk.RemoteFunction:InvokeServer(true)
				else
					local commE = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommE")
					if commE then commE:FireServer("Awaken", true) end
				end
			end)
		end
	end

	local RegisterAttack, RegisterHit = nil, nil
	local function resolveAttackRemotes()
		if RegisterAttack and RegisterHit then return true end
		pcall(function()
			local net = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
			if net then
				RegisterAttack = RegisterAttack or net:FindFirstChild("RE/RegisterAttack") or net:FindFirstChild("RegisterAttack")
				RegisterHit = RegisterHit or net:FindFirstChild("RE/RegisterHit") or net:FindFirstChild("RegisterHit")
			end
			if not (RegisterAttack and RegisterHit) then
				for _, v in ipairs(ReplicatedStorage:GetDescendants()) do
					if v:IsA("RemoteEvent") then
						if v.Name == "RE/RegisterHit" or v.Name == "RegisterHit" then RegisterHit = v
						elseif v.Name == "RE/RegisterAttack" or v.Name == "RegisterAttack" then RegisterAttack = v end
					end
					if RegisterHit and RegisterAttack then break end
				end
			end
		end)
		return (RegisterAttack ~= nil and RegisterHit ~= nil)
	end

	local function collectMeleeTargets(maxDist)
		local char = lp and lp.Character
		local root = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
		if not root then return nil, {} end
		local myPos, enemiesList, basePart, shortestDist = root.Position, {}, nil, maxDist or 85
		local function scanFolder(folder)
			if not folder then return end
			for _, enemy in ipairs(folder:GetChildren()) do
				if enemy ~= char and enemy:IsA("Model") and aliveHum(enemy) then
					local head = enemy:FindFirstChild("Head") or enemy:FindFirstChild("HumanoidRootPart")
					if head then
						local d = (head.Position - myPos).Magnitude
						if d <= shortestDist then table.insert(enemiesList, { enemy, head }); shortestDist = d; basePart = head end
					end
				end
			end
		end
		scanFolder(Workspace:FindFirstChild("Enemies"))
		scanFolder(Workspace:FindFirstChild("Characters"))
		for _, p in ipairs(Players:GetPlayers()) do
			if enemyPlr(p) and p.Character then
				local head = p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("HumanoidRootPart")
				if head then
					local d = (head.Position - myPos).Magnitude
					if d <= shortestDist then table.insert(enemiesList, { p.Character, head }); shortestDist = d; basePart = head end
				end
			end
		end
		return basePart, enemiesList
	end

	local function attackOnce()
		local now = os.clock()
		if now - lastAttackTick < math.max((S.PvP.AttackDelay or 0.06), 0.045) then return end
		local tool = getEquippedTool()
		if not tool then return end
		lastAttackTick = now
		if tool.ToolTip ~= "Gun" then
			local basePart, enemiesList = collectMeleeTargets(S.PvP.FastAttackDist or 85)
			if basePart and #enemiesList > 0 then
				resolveAttackRemotes()
				if RegisterAttack then pcall(function() RegisterAttack:FireServer(0) end) end
				if RegisterHit then pcall(function() RegisterHit:FireServer(basePart, enemiesList) end) end
			end
		end
		pcall(function() tool:Activate() end)
	end

	local ShootGunEvent, Validator2, ShootFunction = nil, nil, nil
	local V_Idx = { v26 = 12, v22 = 13, v25 = 14, v21 = 15, v23 = 16, v24 = 17, v27 = 18 }

	local function resolveGunEngine()
		if not ShootGunEvent or not Validator2 then
			pcall(function()
				local net = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
				if net then ShootGunEvent = ShootGunEvent or net:FindFirstChild("RE/ShootGunEvent") end
				local remotes = ReplicatedStorage:FindFirstChild("Remotes")
				if remotes then Validator2 = Validator2 or remotes:FindFirstChild("Validator2") end
			end)
		end
		if not ShootFunction and type(require) == "function" then
			local getupval = (debug and debug.getupvalue) or getupvalue
			if type(getupval) == "function" then
				pcall(function()
					local ccMod = ReplicatedStorage:FindFirstChild("Controllers") and ReplicatedStorage.Controllers:FindFirstChild("CombatController")
					if ccMod then
						local ok, res = pcall(require, ccMod)
						if ok and type(res) == "table" and type(res.Attack) == "function" then ShootFunction = getupval(res.Attack, 9) end
					end
				end)
			end
		end
	end

	local function getNextGunValidator()
		resolveGunEngine()
		if type(ShootFunction) ~= "function" then return 0, 0 end
		local getupval = (debug and debug.getupvalue) or getupvalue
		local setupval = (debug and debug.setupvalue) or setupvalue
		local getupvals = (debug and debug.getupvalues) or getupvalues
		if type(getupval) ~= "function" or type(setupval) ~= "function" or type(getupvals) ~= "function" then return 0, 0 end
		local ok, code, count = pcall(function()
			local upvals = getupvals(ShootFunction)
			if not upvals then return 0, 0 end
			if upvals[V_Idx.v21] ~= 727595 then
				for i, v in pairs(upvals) do
					if v == 727595 then
						local offset = i - 15
						V_Idx.v21, V_Idx.v22, V_Idx.v23, V_Idx.v24, V_Idx.v26, V_Idx.v25, V_Idx.v27 = i, 13 + offset, 16 + offset, 17 + offset, 12 + offset, 14 + offset, 18 + offset
						break
					end
				end
			end
			local v1, v2, v3, v4 = getupval(ShootFunction, V_Idx.v21), getupval(ShootFunction, V_Idx.v22), getupval(ShootFunction, V_Idx.v23), getupval(ShootFunction, V_Idx.v24)
			local v5, v6, v7 = getupval(ShootFunction, V_Idx.v25), getupval(ShootFunction, V_Idx.v26), getupval(ShootFunction, V_Idx.v27)
			if not (v1 and v2 and v3 and v4 and v5 and v6 and v7) then return 0, 0 end
			local v8 = v6 * v2
			local v9 = (v5 * v2 + v6 * v1) % v3
			v9 = (v9 * v3 + v8) % v4
			v5 = math.floor(v9 / v3)
			v6 = v9 - v5 * v3
			v7 = v7 + 1
			setupval(ShootFunction, V_Idx.v25, v5); setupval(ShootFunction, V_Idx.v26, v6); setupval(ShootFunction, V_Idx.v27, v7)
			return math.floor(v9 / v4 * 16777215), v7
		end)
		if ok then return code or 0, count or 0 end
		return 0, 0
	end

	local function getGunPart(entity)
		if not entity then return nil end
		return entity:FindFirstChild("HumanoidRootPart") or entity:FindFirstChild("Engine") or entity:FindFirstChild("Head") or entity:FindFirstChild("Base") or entity.PrimaryPart
	end

	local function getDragonGunTarget()
		local char = lp and lp.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then return nil end
		local closest, dist, myPos = nil, S.PvP.DragonGunDist or 400, root.Position
		local enemies = Workspace:FindFirstChild("Enemies")
		if enemies then
			for _, enemy in ipairs(enemies:GetChildren()) do
				local hum, r = enemy:FindFirstChildOfClass("Humanoid"), getGunPart(enemy)
				if hum and hum.Health > 0 and r then
					local d = (r.Position - myPos).Magnitude
					if d < dist then dist = d; closest = r end
				end
			end
		end
		for _, folderName in ipairs({ "SeaBeasts", "SeaEvents" }) do
			local folder = Workspace:FindFirstChild(folderName)
			if folder then
				for _, seaMob in ipairs(folder:GetChildren()) do
					local hum, r = seaMob:FindFirstChildOfClass("Humanoid"), getGunPart(seaMob)
					if r and (not hum or hum.Health > 0) then
						local d = (r.Position - myPos).Magnitude
						if d < dist then dist = d; closest = r end
					end
				end
			end
		end
		for _, obj in ipairs(Workspace:GetChildren()) do
			if obj:IsA("Model") and obj ~= char then
				local n = obj.Name:lower()
				if n:find("ship") or n:find("boat") or n:find("beast") or n:find("terror") or n:find("piranha") or n:find("leviathan") then
					local hum, r = obj:FindFirstChildOfClass("Humanoid"), getGunPart(obj)
					if r and (not hum or hum.Health > 0) then
						local d = (r.Position - myPos).Magnitude
						if d < dist then dist = d; closest = r end
					end
				end
			end
		end
		for _, p in ipairs(Players:GetPlayers()) do
			if enemyPlr(p) and p.Character then
				local r = p.Character:FindFirstChild("HumanoidRootPart")
				if r then
					local d = (r.Position - myPos).Magnitude
					if d < dist then dist = d; closest = r end
				end
			end
		end
		return closest
	end

	local function burstDragonGun()
		if not S.PvP.DragonGunM1 then return end
		local tool = getEquippedTool()
		if not tool or tool.ToolTip ~= "Gun" then return end
		local target = getDragonGunTarget()
		if not target then return end
		resolveGunEngine()
		local shots = math.clamp(S.PvP.ShotsPerFrame or 3, 1, 6)
		for _ = 1, shots do
			local code, count = getNextGunValidator()
			if code ~= 0 and Validator2 then pcall(function() Validator2:FireServer(code, count) end) end
			pcall(function()
				tool:SetAttribute("LocalOverheat", 0)
				tool:SetAttribute("LocalTotalShots", (tool:GetAttribute("LocalTotalShots") or 0) + 1)
			end)
			if ShootGunEvent then pcall(function() ShootGunEvent:FireServer(target.Position, { target }) end)
			else pcall(function() tool:Activate() end) end
		end
	end

	local camlockTargetPlr, camlockTargetName, updateFloatingLockVisual = nil, nil, nil

	local function findCrosshairCamlockTarget()
		local myHRP = getRoot(lp and lp.Character)
		if not myHRP then return nil, nil end
		local cam = Workspace.CurrentCamera or camera
		local maxDist, bestPlr, bestPart, shortestScreenDist = S.PvP.CamlockMaxDist or 800, nil, nil, math.huge
		local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
		local cx, cy = vp.X * 0.5, vp.Y * 0.5
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= lp and enemyPlr(p) and p.Character then
				local hrp = p.Character:FindFirstChild("HumanoidRootPart") or p.Character:FindFirstChild("Head")
				if hrp then
					local worldDist = (hrp.Position - myHRP.Position).Magnitude
					if worldDist <= maxDist and cam then
						local sp, vis = cam:WorldToViewportPoint(hrp.Position)
						if vis or (sp.Z and sp.Z > 0) then
							local screenDist = math.hypot(sp.X - cx, sp.Y - cy)
							if screenDist < shortestScreenDist then shortestScreenDist = screenDist; bestPlr = p; bestPart = hrp end
						end
					end
				end
			end
		end
		return bestPlr, bestPart
	end

	local function setCamlockActive(state, notify)
		if state then
			local p, part = findCrosshairCamlockTarget()
			if not p or not part then
				S.PvP.Camlock, camlockTargetPlr, camlockTargetName = false, nil, nil
				if updateFloatingLockVisual then updateFloatingLockVisual(false) end
				if notify and toast then toast("Camlock", "No target in front", 1.1) end
				return false
			end
			S.PvP.Camlock, camlockTargetPlr, camlockTargetName = true, p, p.DisplayName or p.Name
			if updateFloatingLockVisual then updateFloatingLockVisual(true) end
			if notify and toast then toast("Camlock", "Locked: " .. camlockTargetName, 1.1) end
			return true
		else
			S.PvP.Camlock, camlockTargetPlr, camlockTargetName = false, nil, nil
			if updateFloatingLockVisual then updateFloatingLockVisual(false) end
			pcall(function()
				local cam = Workspace.CurrentCamera or camera
				local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
				if cam and hum and cam.CameraSubject ~= hum then cam.CameraSubject = hum end
			end)
			return false
		end
	end

	local function doSuperJump()
		local char = lp and lp.Character
		local hum, hrp = char and char:FindFirstChildOfClass("Humanoid"), char and char:FindFirstChild("HumanoidRootPart")
		if not char or not hum or not hrp or hum.Health <= 0 then return end
		pcall(function()
			hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
			hum.Jump = true
			local existing = hrp:FindFirstChild("DarlingSuperJump")
			if existing then existing:Destroy() end
			local force = tonumber(S.Move.SuperJumpPower) or 216
			local bv = Instance.new("BodyVelocity")
			bv.Name = "DarlingSuperJump"
			bv.MaxForce = Vector3.new(0, 1e7, 0)
			bv.Velocity = Vector3.new(0, force, 0)
			bv.Parent = hrp
			hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, force, hrp.AssemblyLinearVelocity.Z)
			task.delay(0.18, function() if bv and bv.Parent then pcall(function() bv:Destroy() end) end end)
		end)
	end

	local sanguineCooldown, updateFloatingBoostVisual = false, nil
	local function doSanguineBoost()
		if sanguineCooldown then return end
		local hrp = getRoot(lp and lp.Character)
		if not hrp then return end
		sanguineCooldown = true
		if updateFloatingBoostVisual then updateFloatingBoostVisual(true) end
		local cam = Workspace.CurrentCamera or camera
		local dir = cam and cam.CFrame.LookVector or hrp.CFrame.LookVector
		local att = Instance.new("Attachment"); att.Parent = hrp
		local lv = Instance.new("LinearVelocity")
		lv.MaxForce = math.huge; lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		lv.VectorVelocity = dir * 400; lv.Attachment0 = att; lv.Parent = hrp
		task.delay(0.9, function()
			if lv and lv.Parent then pcall(function() lv:Destroy() end) end
			if att and att.Parent then pcall(function() att:Destroy() end) end
		end)
		task.delay(0.35, function()
			if updateFloatingBoostVisual then updateFloatingBoostVisual(false) end
			sanguineCooldown = false
		end)
	end

	local function getExecFunc(name)
		if type(rawget) == "function" and rawget(_G, name) then return _G[name] end
		if type(getgenv) == "function" then
			local ok, gv = pcall(getgenv)
			if ok and type(gv) == "table" and gv[name] then return gv[name] end
		end
		return nil
	end

	local function isCharacterPart(obj)
		local char = lp and lp.Character
		if char and obj:IsDescendantOf(char) then return true end
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Character and obj:IsDescendantOf(p.Character) then return true end
		end
		return false
	end

	local function optimizePart(obj)
		pcall(function()
			if isCharacterPart(obj) then return end
			if obj:IsA("BasePart") then
				obj.Material = Enum.Material.SmoothPlastic; obj.Reflectance = 0; obj.CastShadow = false
			elseif obj:IsA("Decal") or obj:IsA("Texture") then
				obj.Transparency = 1
			elseif obj:IsA("ParticleEmitter") then
				obj.Rate = math.min(obj.Rate, 1); obj.Speed = NumberRange.new(0)
			elseif obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") or obj:IsA("Trail") or obj:IsA("Beam") then
				obj.Enabled = false
			end
		end)
	end

	local function clearAtmosphere()
		pcall(function()
			Lighting.FogStart = 0; Lighting.FogEnd = 1e5; Lighting.Brightness = 1; Lighting.GlobalShadows = false
			for _, effect in ipairs(Lighting:GetDescendants()) do
				if effect:IsA("Atmosphere") then effect.Density = 0; effect.Haze = 0; effect.Glare = 0; effect.Offset = 0
				elseif effect:IsA("BlurEffect") then effect.Size = 0
				elseif effect:IsA("BloomEffect") then effect.Intensity = 0; effect.Size = 0; effect.Threshold = 1
				elseif effect:IsA("DepthOfFieldEffect") then effect.InFocusRadius = 1e5
				elseif effect:IsA("SunRaysEffect") then effect.Intensity = 0
				elseif effect:IsA("ColorCorrectionEffect") then effect.Brightness = 0; effect.Contrast = 0; effect.Saturation = 0 end
			end
		end)
	end

	local function handleDebris(obj)
		if not obj:IsA("BasePart") or obj.Anchored or isCharacterPart(obj) then return end
		local sz = obj.Size
		if sz.X < 2 and sz.Y < 2 and sz.Z < 2 then
			pcall(function() obj.Transparency = 1; obj.CanCollide = false end)
		end
	end

	local fflagsAddedConn = nil
	local function setFFlags1(state)
		local target = (state == true)
		S.Visual.FFlags1 = target
		if target then
			pcall(function()
				local setfps = (type(setfpscap) == "function" and setfpscap) or getExecFunc("setfpscap")
				if setfps then pcall(setfps, 120) end
			end)
			pcall(function()
				local sff = (type(setfflag) == "function" and setfflag) or getExecFunc("setfflag")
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
			local terrain = Workspace:FindFirstChildOfClass("Terrain")
			if terrain then
				pcall(function() terrain.WaterWaveSize = 0; terrain.WaterWaveSpeed = 0; terrain.WaterReflectance = 0; terrain.WaterTransparency = 0 end)
			end
			clearAtmosphere()
			for _, v in ipairs(Workspace:GetDescendants()) do optimizePart(v); handleDebris(v) end
			if not fflagsAddedConn then
				fflagsAddedConn = Workspace.DescendantAdded:Connect(function(v)
					if not S.Visual.FFlags1 or not Running then return end
					RunService.Heartbeat:Wait()
					optimizePart(v); handleDebris(v)
				end)
			end
		else
			if fflagsAddedConn then pcall(function() fflagsAddedConn:Disconnect() end); fflagsAddedConn = nil end
			pcall(function() Lighting.GlobalShadows = true; Lighting.FogStart = 0; Lighting.FogEnd = 100000; Lighting.Brightness = 2 end)
			pcall(function()
				settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic
				settings().Physics.PhysicsEnvironmentalThrottle = Enum.EnviromentalPhysicsThrottle.Default
			end)
			pcall(function()
				local setfps = (type(setfpscap) == "function" and setfpscap) or getExecFunc("setfpscap")
				if setfps then pcall(setfps, 60) end
			end)
		end
	end

	local ATTACK_KEYWORDS = { "attack", "slash", "punch", "m1", "combo", "hit", "tool", "ability", "skill", "kamehameha", "bullet", "gun", "sword", "melee", "fruit" }
	local function isAttackAnim(track)
		local name = string.lower(track.Name)
		for _, kw in ipairs(ATTACK_KEYWORDS) do if string.find(name, kw) then return true end end
		return track.Priority == Enum.AnimationPriority.Action
	end

	local function stepNoAnimations()
		if not S.Visual.NoAnim then return end
		local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
		if not hum then return end
		hum.AutoRotate = true
		local animator = hum:FindFirstChildOfClass("Animator")
		if not animator then return end
		for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
			if not isAttackAnim(track) then pcall(function() track:Stop(0) end) end
		end
	end

	local function disableGameCameraShakeSetting()
		if not guiParent or type(getconnections) ~= "function" then return end
		for _, d in ipairs(guiParent:GetDescendants()) do
			if d:IsA("GuiButton") then
				local n, t = d.Name:lower(), (d:IsA("TextButton") and d.Text:lower() or "")
				if (n:find("shake") or t:find("camera shake")) and t:find("on") and not t:find("off") then
					pcall(function()
						for _, ev in ipairs({ "Activated", "MouseButton1Click" }) do
							if d[ev] then
								for _, c in ipairs(getconnections(d[ev])) do if c.Function then task.spawn(c.Function) end end
							end
						end
					end)
				end
			end
		end
	end

	local function suppressCameraShake()
		if not S.Visual.NoShake then return end
		local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.CameraOffset ~= Vector3.zero then hum.CameraOffset = Vector3.zero end
	end

	local savedSoundVolumes = {}
	local function applyMusicMute(muted)
		if muted then
			for _, s in ipairs(SoundService:GetDescendants()) do
				if s:IsA("Sound") then
					if savedSoundVolumes[s] == nil then savedSoundVolumes[s] = s.Volume end
					s.Volume = 0
				end
			end
		else
			for s, origVol in pairs(savedSoundVolumes) do
				if s and s.Parent then s.Volume = origVol end
				savedSoundVolumes[s] = nil
			end
		end
	end

	local THEMES = {
		Purple = Color3.fromRGB(138, 43, 226), Blue = Color3.fromRGB(59, 130, 246), Pink = Color3.fromRGB(236, 72, 153),
		Green = Color3.fromRGB(16, 185, 129), Yellow = Color3.fromRGB(234, 179, 8), Orange = Color3.fromRGB(249, 115, 22),
		Red = Color3.fromRGB(239, 68, 68), Cyan = Color3.fromRGB(6, 182, 212), White = Color3.fromRGB(255, 255, 255),
		Rainbow = Color3.fromRGB(138, 43, 226),
	}
	local THEME_LIST = { "Purple", "Blue", "Pink", "Green", "Yellow", "Orange", "Red", "Cyan", "White", "Rainbow" }

	local Accent = THEMES[S.Theme] or THEMES.Purple
	local isRainbow = (S.Theme == "Rainbow")
	local strokes, texts, fills, toggles = {}, {}, {}, {}
	local rebuildESP, applyVisualMedia, cancelActiveDrags = nil, nil, nil

	pcall(function() on(GuiService.MenuOpened:Connect(function() if cancelActiveDrags then pcall(cancelActiveDrags) end end)) end)
	on(UserInputService.TouchEnded:Connect(function() if cancelActiveDrags then pcall(cancelActiveDrags) end end))

	local function regStroke(s) table.insert(strokes, s); s.Color = Accent end
	local function regText(t) table.insert(texts, t); t.TextColor3 = Accent end
	local function regFill(f) table.insert(fills, f); f.BackgroundColor3 = Accent end

	local function paintAccent()
		for i = #strokes, 1, -1 do if strokes[i].Parent then strokes[i].Color = Accent else table.remove(strokes, i) end end
		for i = #texts, 1, -1 do if texts[i].Parent then texts[i].TextColor3 = Accent else table.remove(texts, i) end end
		for i = #fills, 1, -1 do if fills[i].Parent then fills[i].BackgroundColor3 = Accent else table.remove(fills, i) end end
		for fr, onState in pairs(toggles) do
			if fr.Parent then fr.BackgroundColor3 = onState and Accent or Color3.fromRGB(34, 30, 48) else toggles[fr] = nil end
		end
		if rebuildESP then pcall(rebuildESP) end
	end

	local function applyTheme(name)
		if not THEMES[name] then return end
		S.Theme = name
		isRainbow = (name == "Rainbow")
		if not isRainbow then Accent = THEMES[name]; paintAccent() end
	end

	local lastHue = 0
	on(RunService.Heartbeat:Connect(function()
		if not Running or not isRainbow then return end
		local now = os.clock()
		if now - lastHue < 0.08 then return end
		lastHue = now
		Accent = Color3.fromHSV((now * 0.35) % 1, 0.85, 1)
		paintAccent()
	end))

	local Gui = Instance.new("ScreenGui")
	Gui.Name = "MMHub_MainGui"
	Gui.ResetOnSpawn = false
	Gui.DisplayOrder = 50
	Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	Gui.Parent = guiParent

	local ToastBox = Instance.new("Frame", Gui)
	ToastBox.Size = UDim2.new(0, 210, 0, 46); ToastBox.Position = UDim2.new(1, -222, 1, -58)
	ToastBox.BackgroundTransparency = 1; ToastBox.ZIndex = 200

	local curToast, curToastJob
	toast = function(title, msg, secs)
		secs = secs or 1.6
		if curToastJob then pcall(task.cancel, curToastJob); curToastJob = nil end
		if curToast and curToast.Parent then pcall(function() curToast:Destroy() end); curToast = nil end
		local f = Instance.new("Frame", ToastBox)
		f.Size = UDim2.new(1, 0, 0, 40); f.BackgroundColor3 = Color3.fromRGB(14, 12, 22); f.BackgroundTransparency = 0.18
		Instance.new("UICorner", f).CornerRadius = UDim.new(0, 9)
		local st = Instance.new("UIStroke", f); st.Thickness = 1; st.Transparency = 0.35; regStroke(st)
		local l1 = Instance.new("TextLabel", f)
		l1.Size = UDim2.new(1, -14, 0, 14); l1.Position = UDim2.new(0, 7, 0, 5); l1.BackgroundTransparency = 1
		l1.Text = title; l1.Font = Enum.Font.GothamBold; l1.TextSize = 10; l1.TextColor3 = Color3.fromRGB(255, 255, 255); l1.TextXAlignment = Enum.TextXAlignment.Left
		local l2 = Instance.new("TextLabel", f)
		l2.Size = UDim2.new(1, -14, 0, 12); l2.Position = UDim2.new(0, 7, 0, 20); l2.BackgroundTransparency = 1
		l2.Text = msg; l2.Font = Enum.Font.Gotham; l2.TextSize = 8.5; l2.TextColor3 = Color3.fromRGB(185, 180, 205); l2.TextXAlignment = Enum.TextXAlignment.Left
		curToast = f
		curToastJob = task.delay(secs, function()
			if f and f.Parent then pcall(function() f:Destroy() end); if curToast == f then curToast = nil end end
		end)
	end

	local function bindClick(b, fn)
		if not b or not fn then return end
		pcall(function() b.Active = true; b.Selectable = true end)
		local last, downPos, downTime = 0, nil, 0
		local function run()
			if not Running then return end
			local now = os.clock()
			if now - last < 0.08 then return end
			last = now
			task.spawn(function() local ok, err = pcall(fn); if not ok then warn("[M_M Hub] " .. tostring(err)) end end)
		end
		on(b.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				downPos, downTime = inp.Position, os.clock()
			end
		end))
		on(b.InputEnded:Connect(function(inp)
			if (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) and downPos then
				local moved = (inp.Position - downPos).Magnitude
				local dt = os.clock() - downTime
				downPos = nil
				if dt < 0.5 and moved < 16 then run() end
			end
		end))
	end

	local dragCancelers = {}
	cancelActiveDrags = function() for _, fn in ipairs(dragCancelers) do pcall(fn) end end

	local function makeDrag(obj, onTap)
		if not obj then return end
		local drag, moved, pStart, oStart, lastStep, endConn = false, false, nil, nil, 0, nil
		local function finishDrag()
			if endConn then endConn:Disconnect(); endConn = nil end
			local wasDrag = drag and moved
			drag, moved, pStart = false, false, nil
			if wasDrag then maybeSave() elseif onTap then onTap() end
		end
		table.insert(dragCancelers, function() if endConn then endConn:Disconnect(); endConn = nil end; drag, moved, pStart = false, false, nil end)
		on(obj.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				if endConn then endConn:Disconnect(); endConn = nil end
				pStart, oStart, moved, drag = inp.Position, obj.Position, false, not S.Aim.LockUI
				endConn = inp.Changed:Connect(function() if inp.UserInputState == Enum.UserInputState.End then finishDrag() end end)
			end
		end))
		on(UserInputService.InputChanged:Connect(function(inp)
			if not drag or not pStart then return end
			if inp.UserInputType ~= Enum.UserInputType.MouseMovement and inp.UserInputType ~= Enum.UserInputType.Touch then return end
			local now = os.clock()
			if now - lastStep < 0.016 then return end
			lastStep = now
			local d = inp.Position - pStart
			if d.Magnitude > 6 then moved = true end
			if moved then obj.Position = UDim2.new(oStart.X.Scale, oStart.X.Offset + d.X, oStart.Y.Scale, oStart.Y.Offset + d.Y) end
		end))
	end

	local HudFrame = Instance.new("Frame", Gui)
	HudFrame.Name = "MMHub_HUD"; HudFrame.Size = UDim2.new(0, 140, 0, 24); HudFrame.Position = decodePos(S.UI.HudPos, UDim2.new(0.5, -70, 0, 8))
	HudFrame.BackgroundColor3 = Color3.fromRGB(14, 12, 22); HudFrame.BackgroundTransparency = 0.2; HudFrame.Visible = S.Visual.StatsHUD == true; HudFrame.ZIndex = 110
	Instance.new("UICorner", HudFrame).CornerRadius = UDim.new(0, 8)
	local hudSt = Instance.new("UIStroke", HudFrame); hudSt.Thickness = 1; hudSt.Transparency = 0.35; regStroke(hudSt)
	local HudLabel = Instance.new("TextLabel", HudFrame)
	HudLabel.Size = UDim2.new(1, -10, 1, 0); HudLabel.Position = UDim2.new(0, 5, 0, 0); HudLabel.BackgroundTransparency = 1
	HudLabel.Text = "FPS: -- | Ping: --ms"; HudLabel.Font = Enum.Font.GothamBold; HudLabel.TextSize = 9.5; HudLabel.TextColor3 = Color3.fromRGB(255, 255, 255); HudLabel.ZIndex = 111
	makeDrag(HudFrame, nil)

	local FovRing = Instance.new("Frame", Gui)
	FovRing.AnchorPoint = Vector2.new(0.5, 0.5); FovRing.BackgroundTransparency = 1; FovRing.Visible = false; FovRing.ZIndex = 20
	Instance.new("UICorner", FovRing).CornerRadius = UDim.new(1, 0)
	local fovSt = Instance.new("UIStroke", FovRing); fovSt.Thickness = 2; fovSt.Transparency = 0.2; regStroke(fovSt)

	local TracerLine = Instance.new("Frame", Gui)
	TracerLine.AnchorPoint = Vector2.new(0.5, 0.5); TracerLine.Size = UDim2.new(0, 0, 0, 2); TracerLine.BorderSizePixel = 0; TracerLine.Visible = false; TracerLine.ZIndex = 19
	regFill(TracerLine)

	local function makeFloat(name, pos, w, txt, bg)
		local f = Instance.new("TextButton", Gui)
		f.Name = name; f.Size = UDim2.new(0, w or 82, 0, 30); f.Position = pos
		f.BackgroundColor3 = bg or Color3.fromRGB(16, 14, 24); f.BackgroundTransparency = 0.18
		f.Text = txt; f.Font = Enum.Font.GothamBold; f.TextSize = 9.5; f.TextColor3 = Color3.fromRGB(255, 255, 255); f.AutoButtonColor = false; f.ZIndex = 120
		Instance.new("UICorner", f).CornerRadius = UDim.new(0, 8)
		local s = Instance.new("UIStroke", f); s.Thickness = 1.2; regStroke(s)
		return f
	end

	local AimFloat = makeFloat("MMHub_AimFloat", decodePos(S.UI.AimPos, UDim2.new(1, -98, 0.28, 0)), 82, "AIM: OFF")
	local MacroFloat = makeFloat("MMHub_MacroFloat", decodePos(S.UI.MacroPos, UDim2.new(1, -98, 0.35, 0)), 82, "MACRO: OFF")
	local LockFloat = makeFloat("MMHub_LockFloat", decodePos(S.UI.W_LockPos, UDim2.new(1, -108, 0.42, 0)), 92, "LOCK: OFF", Color3.fromRGB(36, 30, 50)); LockFloat.Visible = false; LockFloat.ZIndex = 121
	local GunFloat = makeFloat("MMHub_GunFloat", decodePos(S.UI.W_GunPos, UDim2.new(1, -108, 0.49, 0)), 92, "M1: OFF", Color3.fromRGB(48, 38, 72)); GunFloat.Visible = false; GunFloat.ZIndex = 121
	local BoostFloat = makeFloat("MMHub_BoostFloat", decodePos(S.UI.W_BoostPos, UDim2.new(1, -108, 0.56, 0)), 92, "BOOST Z", Color3.fromRGB(110, 45, 170)); BoostFloat.Visible = false; BoostFloat.ZIndex = 121
	local JumpFloat = makeFloat("MMHub_JumpFloat", decodePos(S.UI.W_JumpPos, UDim2.new(1, -108, 0.63, 0)), 92, "JUMP", Color3.fromRGB(48, 38, 72)); JumpFloat.Visible = false; JumpFloat.ZIndex = 121

	updateFloatingLockVisual = function(active)
		if active then
			LockFloat.BackgroundColor3 = Color3.fromRGB(0, 180, 80); LockFloat.BackgroundTransparency = 0.2
			local nm = camlockTargetName and tostring(camlockTargetName) or ""
			if #nm > 8 then nm = nm:sub(1, 7) .. ".." end
			LockFloat.Text = (#nm > 0) and ("LOCK: " .. nm) or "LOCK: ON"
		else
			LockFloat.BackgroundColor3 = Color3.fromRGB(36, 30, 50); LockFloat.BackgroundTransparency = 0.35; LockFloat.Text = "LOCK: OFF"
		end
	end

	local function updateFloatingGunVisual(active)
		GunFloat.BackgroundColor3 = active and Color3.fromRGB(0, 190, 90) or Color3.fromRGB(48, 38, 72)
		GunFloat.BackgroundTransparency = active and 0.2 or 0.35
		GunFloat.Text = active and "M1: ON" or "M1: OFF"
	end

	updateFloatingBoostVisual = function(boosting)
		BoostFloat.BackgroundColor3 = boosting and Color3.fromRGB(0, 220, 100) or Color3.fromRGB(110, 45, 170)
		BoostFloat.BackgroundTransparency = boosting and 0.2 or 0.35
		BoostFloat.Text = boosting and "BOOST!" or "BOOST Z"
	end

	local syncAimUI, syncMacroUI, syncHudUI, syncFlyUI, syncUnbreakUI, syncSaveUI
	local syncCamlockUI, syncGunM1UI, syncBoostUI, syncSuperJumpUI, syncFFlagsUI
	local syncSoruInfUI, syncSoruAimUI, syncSoruComboUI, syncHomeWallChoice = nil, nil, nil, nil

	local function refreshFloats()
		AimFloat.Visible = S.Aim.ShowButton == true; AimFloat.Text = S.Aim.Enabled and "AIM: ON" or "AIM: OFF"
		if syncAimUI then syncAimUI(S.Aim.Enabled, false) end
		MacroFloat.Visible = S.Macro.ShowButton == true; MacroFloat.Text = S.Macro.Enabled and "MACRO: ON" or "MACRO: OFF"
		if syncMacroUI then syncMacroUI(S.Macro.Enabled, false) end
		LockFloat.Visible = S.PvP.CamlockWidget == true; updateFloatingLockVisual(S.PvP.Camlock == true)
		if syncCamlockUI then syncCamlockUI(S.PvP.Camlock, false) end
		GunFloat.Visible = S.PvP.DragonGunWidget == true; updateFloatingGunVisual(S.PvP.DragonGunM1 == true)
		if syncGunM1UI then syncGunM1UI(S.PvP.DragonGunM1, false) end
		BoostFloat.Visible = S.PvP.SanguineWidget == true
		if syncBoostUI then syncBoostUI(S.PvP.SanguineBoost, false) end
		JumpFloat.Visible = S.Move.SuperJumpWidget == true
		if syncSuperJumpUI then syncSuperJumpUI(S.Move.SuperJump, false) end
		HudFrame.Visible = S.Visual.StatsHUD == true
		if syncHudUI then syncHudUI(S.Visual.StatsHUD, false) end
		if syncFlyUI then syncFlyUI(S.Move.FlyOn, false) end
		if syncUnbreakUI then syncUnbreakUI(S.PvP.UnbreakableSkills, false) end
		if syncSaveUI then syncSaveUI(S.AutoSave, false) end
		if syncFFlagsUI then syncFFlagsUI(S.Visual.FFlags1, false) end
		if syncSoruInfUI then syncSoruInfUI(S.PvP.SoruInfinite, false) end
		if syncSoruAimUI then syncSoruAimUI(S.PvP.SoruAimbot, false) end
		if syncSoruComboUI then syncSoruComboUI(S.PvP.SoruCombo, false) end
	end

	makeDrag(AimFloat, function() S.Aim.Enabled = not S.Aim.Enabled; if not S.Aim.Enabled then bestTargetModel, bestTargetPos, lockedPlr = nil, nil, nil end; maybeSave(); refreshFloats(); toast("Aimbot", S.Aim.Enabled and "ON" or "OFF", 1.1) end)
	makeDrag(MacroFloat, function() S.Macro.Enabled = not S.Macro.Enabled; maybeSave(); refreshFloats(); toast("Macro", S.Macro.Enabled and "ON" or "OFF", 1.1) end)
	makeDrag(LockFloat, function() if S.PvP.CamlockWidget then setCamlockActive(not S.PvP.Camlock, true); if syncCamlockUI then syncCamlockUI(S.PvP.Camlock, false) end end end)
	makeDrag(GunFloat, function() if S.PvP.DragonGunWidget then S.PvP.DragonGunM1 = not S.PvP.DragonGunM1; updateFloatingGunVisual(S.PvP.DragonGunM1); if syncGunM1UI then syncGunM1UI(S.PvP.DragonGunM1, false) end; maybeSave(); toast("Dragon Gun M1", S.PvP.DragonGunM1 and "ON" or "OFF", 1.1) end end)
	makeDrag(BoostFloat, function() if S.PvP.SanguineBoost then doSanguineBoost() end end)
	makeDrag(JumpFloat, function() if S.Move.SuperJump then doSuperJump() end end)

	on(UserInputService.InputBegan:Connect(function(inp, gp)
		if gp or not Running or inp.UserInputType ~= Enum.UserInputType.Keyboard then return end
		if inp.KeyCode == Enum.KeyCode.C and S.PvP.CamlockWidget then setCamlockActive(not S.PvP.Camlock, true); if syncCamlockUI then syncCamlockUI(S.PvP.Camlock, false) end
		elseif inp.KeyCode == Enum.KeyCode.G and S.PvP.DragonGunWidget then S.PvP.DragonGunM1 = not S.PvP.DragonGunM1; updateFloatingGunVisual(S.PvP.DragonGunM1); if syncGunM1UI then syncGunM1UI(S.PvP.DragonGunM1, false) end
		elseif inp.KeyCode == Enum.KeyCode.Z and S.PvP.SanguineBoost then doSanguineBoost() end
	end))

	local Reopen = Instance.new("ImageButton", Gui)
	Reopen.Size = UDim2.new(0, 44, 0, 44); Reopen.Position = decodePos(S.UI.ReopenPos, UDim2.new(0, 14, 0.22, 0))
	Reopen.BackgroundColor3 = Color3.fromRGB(10, 8, 16); Reopen.Image = DEFAULT_LOGO_ID; Reopen.ScaleType = Enum.ScaleType.Crop
	Reopen.AutoButtonColor = false; Reopen.Visible = false; Reopen.ZIndex = 100
	Instance.new("UICorner", Reopen).CornerRadius = UDim.new(0, 10)
	local reSt = Instance.new("UIStroke", Reopen); reSt.Thickness = 1.6; regStroke(reSt)
	local ReopenBadge = Instance.new("TextLabel", Reopen)
	ReopenBadge.Size = UDim2.new(1, 0, 1, 0); ReopenBadge.BackgroundTransparency = 1; ReopenBadge.Font = Enum.Font.GothamBlack; ReopenBadge.TextSize = 15; ReopenBadge.TextColor3 = Color3.fromRGB(255, 255, 255); ReopenBadge.Text = ""; ReopenBadge.ZIndex = 101

	local Main = Instance.new("Frame", Gui)
	Main.Size = UDim2.new(0, 446, 0, 300); Main.Position = decodePos(S.UI.MainPos, UDim2.new(0.5, -223, 0.5, -150))
	Main.BackgroundColor3 = Color3.fromRGB(10, 8, 16); Main.BackgroundTransparency = 0.14; Main.BorderSizePixel = 0; Main.ClipsDescendants = true; Main.Active = true; Main.Visible = true
	Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 18)
	local mainSt = Instance.new("UIStroke", Main); mainSt.Thickness = 1.2; mainSt.Transparency = 0.35; regStroke(mainSt)

	local Wallpaper = Instance.new("ImageLabel", Main)
	Wallpaper.Name = "MMHub_Wallpaper"; Wallpaper.Size = UDim2.new(1, 0, 1, 0); Wallpaper.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	Wallpaper.BackgroundTransparency = 1; Wallpaper.Image = ""; Wallpaper.ImageTransparency = 0; Wallpaper.ScaleType = Enum.ScaleType.Crop; Wallpaper.Visible = false; Wallpaper.ZIndex = 2
	local WallpaperGrad = Instance.new("UIGradient", Wallpaper)
	WallpaperGrad.Rotation = 35
	WallpaperGrad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(54, 24, 84)), ColorSequenceKeypoint.new(1, Color3.fromRGB(18, 12, 34)) })

	captureUIPositions = function()
		S.UI.MainPos = encodePos(Main.Position); S.UI.AimPos = encodePos(AimFloat.Position); S.UI.MacroPos = encodePos(MacroFloat.Position)
		S.UI.ReopenPos = encodePos(Reopen.Position); S.UI.HudPos = encodePos(HudFrame.Position); S.UI.W_JumpPos = encodePos(JumpFloat.Position)
		S.UI.W_LockPos = encodePos(LockFloat.Position); S.UI.W_GunPos = encodePos(GunFloat.Position); S.UI.W_BoostPos = encodePos(BoostFloat.Position)
	end

	local scale = Instance.new("UIScale", Main)
	do
		local vp = camera and camera.ViewportSize or Vector2.new(1280, 720)
		if vp.X > 0 and vp.Y > 0 then
			scale.Scale = math.clamp(math.min((vp.X - 24) / 446, (vp.Y - 24) / 300), 0.65, 1.0)
		end
	end

	local Header = Instance.new("Frame", Main); Header.Size = UDim2.new(1, 0, 0, 40); Header.BackgroundTransparency = 1; Header.ZIndex = 15
	local Logo = Instance.new("ImageLabel", Header)
	Logo.Size = UDim2.new(0, 24, 0, 24); Logo.Position = UDim2.new(0, 14, 0.5, -12); Logo.BackgroundColor3 = Color3.fromRGB(22, 16, 38); Logo.Image = DEFAULT_LOGO_ID; Logo.ScaleType = Enum.ScaleType.Crop
	Instance.new("UICorner", Logo).CornerRadius = UDim.new(0, 6)
	local lgSt = Instance.new("UIStroke", Logo); lgSt.Thickness = 1; regStroke(lgSt)
	local LogoBadge = Instance.new("TextLabel", Logo)
	LogoBadge.Size = UDim2.new(1, 0, 1, 0); LogoBadge.BackgroundTransparency = 1; LogoBadge.Font = Enum.Font.GothamBlack; LogoBadge.TextSize = 10; LogoBadge.TextColor3 = Color3.fromRGB(255, 255, 255); LogoBadge.Text = ""; LogoBadge.ZIndex = 16

	applyVisualMedia = function()
		local iconKey = S.Visual.IconImage or "None"
		local iconPreset = MEDIA_PRESETS[iconKey] or MEDIA_PRESETS.None
		local customIcon = resolveLocalAsset(iconPreset)
		if customIcon then
			Logo.Image, Reopen.Image, Logo.ImageTransparency, Reopen.ImageTransparency, LogoBadge.Text, ReopenBadge.Text = customIcon, customIcon, 0, 0, "", ""
		elseif iconKey == "None" then
			Logo.Image, Reopen.Image, Logo.ImageTransparency, Reopen.ImageTransparency, LogoBadge.Text, ReopenBadge.Text = DEFAULT_LOGO_ID, DEFAULT_LOGO_ID, 0, 0, "", ""
		else
			Logo.Image, Reopen.Image, Logo.BackgroundColor3, Reopen.BackgroundColor3, LogoBadge.Text, ReopenBadge.Text = "", "", iconPreset.bg1, iconPreset.bg1, iconPreset.badge, iconPreset.badge
		end

		local wallKey = S.Visual.WallpaperImage or "None"
		local wallPreset = MEDIA_PRESETS[wallKey] or MEDIA_PRESETS.None
		local customWall = resolveLocalAsset(wallPreset)
		local trans = math.clamp(1 - math.clamp(tonumber(S.Visual.WallpaperOpacity) or 0.35, 0.05, 0.9), 0.1, 0.95)
		if wallKey == "None" then
			Wallpaper.Visible, Wallpaper.Image, Wallpaper.ImageTransparency, Wallpaper.BackgroundTransparency = false, "", 1, 1
		elseif customWall then
			Wallpaper.Visible, Wallpaper.Image, Wallpaper.BackgroundTransparency, Wallpaper.ImageTransparency = true, customWall, 1, trans
		else
			Wallpaper.Visible, Wallpaper.Image, Wallpaper.ImageTransparency, Wallpaper.BackgroundColor3, Wallpaper.BackgroundTransparency = true, "", 1, Color3.fromRGB(255, 255, 255), trans
			WallpaperGrad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, wallPreset.bg1), ColorSequenceKeypoint.new(1, wallPreset.bg2) })
		end
	end

	local TitleLbl = Instance.new("TextLabel", Header)
	TitleLbl.Position = UDim2.new(0, 45, 0, 5); TitleLbl.Size = UDim2.new(0, 230, 0, 16); TitleLbl.BackgroundTransparency = 1
	TitleLbl.Text = APP_TITLE .. " • " .. APP_VERSION; TitleLbl.Font = Enum.Font.GothamBold; TitleLbl.TextSize = 13; TitleLbl.TextColor3 = Color3.fromRGB(255, 255, 255); TitleLbl.TextXAlignment = Enum.TextXAlignment.Left

	local SubLbl = Instance.new("TextLabel", Header)
	SubLbl.Position = UDim2.new(0, 45, 0, 21); SubLbl.Size = UDim2.new(0, 240, 0, 12); SubLbl.BackgroundTransparency = 1
	SubLbl.Text = "by " .. APP_AUTHOR .. " • Delta Mobile Blox Fruits"; SubLbl.Font = Enum.Font.GothamMedium; SubLbl.TextSize = 8.5; SubLbl.TextColor3 = Color3.fromRGB(190, 185, 210); SubLbl.TextXAlignment = Enum.TextXAlignment.Left

	local function hdrBtn(txt, xOff, col, fn)
		local b = Instance.new("TextButton", Header)
		b.Size = UDim2.new(0, 24, 0, 24); b.Position = UDim2.new(1, xOff, 0.5, -12); b.BackgroundColor3 = Color3.fromRGB(18, 15, 28); b.BackgroundTransparency = 0.45
		b.Text = txt; b.Font = Enum.Font.GothamBold; b.TextSize = 12; b.TextColor3 = col; b.AutoButtonColor = false; b.ZIndex = 16
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
		local s = Instance.new("UIStroke", b); s.Color = col; s.Thickness = 1
		bindClick(b, fn)
		return b
	end

	hdrBtn("-", -58, Color3.fromRGB(255, 255, 255), function() Main.Visible = false; Reopen.Visible = true; maybeSave() end)
	hdrBtn("X", -28, Color3.fromRGB(255, 80, 80), function()
		Running = false; setCamlockActive(false, false); releaseAllHeld(); applyMusicMute(false); maybeSave()
		pcall(function() RunService:UnbindFromRenderStep("MMHub_AntiShake") end)
		for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
		pcall(function() Gui:Destroy() end)
	end)
	makeDrag(Reopen, function() Reopen.Visible = false; Main.Visible = true end)

	local wDrag, wStart, wOrig, lastW, wEndConn = false, nil, nil, 0, nil
	table.insert(dragCancelers, function() if wEndConn then wEndConn:Disconnect(); wEndConn = nil end; wDrag = false end)
	on(Header.InputBegan:Connect(function(inp)
		if (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) and not S.Aim.LockUI then
			if wEndConn then wEndConn:Disconnect(); wEndConn = nil end
			wDrag, wStart, wOrig = true, inp.Position, Main.Position
			wEndConn = inp.Changed:Connect(function() if inp.UserInputState == Enum.UserInputState.End then if wEndConn then wEndConn:Disconnect(); wEndConn = nil end; if wDrag then wDrag = false; maybeSave() end end end)
		end
	end))
	on(UserInputService.InputChanged:Connect(function(inp)
		if not wDrag or (inp.UserInputType ~= Enum.UserInputType.MouseMovement and inp.UserInputType ~= Enum.UserInputType.Touch) then return end
		local now = os.clock(); if now - lastW < 0.016 then return end; lastW = now
		local d = inp.Position - wStart
		Main.Position = UDim2.new(wOrig.X.Scale, wOrig.X.Offset + d.X, wOrig.Y.Scale, wOrig.Y.Offset + d.Y)
	end))

	local Dock = Instance.new("ScrollingFrame", Main)
	Dock.Size = UDim2.new(0, 100, 1, -50); Dock.Position = UDim2.new(0, 8, 0, 42); Dock.BackgroundColor3 = Color3.fromRGB(14, 12, 22); Dock.BackgroundTransparency = 0.55
	Dock.BorderSizePixel = 0; Dock.ScrollBarThickness = 0; Dock.AutomaticCanvasSize = Enum.AutomaticSize.Y; Dock.CanvasSize = UDim2.new(0, 0, 260, 0); Dock.ZIndex = 12
	Instance.new("UICorner", Dock).CornerRadius = UDim.new(0, 12)
	local dSt = Instance.new("UIStroke", Dock); dSt.Thickness = 1; dSt.Transparency = 0.45; regStroke(dSt)
	local dPad = Instance.new("UIPadding", Dock); dPad.PaddingTop = UDim.new(0, 5); dPad.PaddingBottom = UDim.new(0, 5); dPad.PaddingLeft = UDim.new(0, 4); dPad.PaddingRight = UDim.new(0, 4)
	local dLay = Instance.new("UIListLayout", Dock); dLay.SortOrder = Enum.SortOrder.LayoutOrder; dLay.Padding = UDim.new(0, 4)

	local Content = Instance.new("Frame", Main); Content.Size = UDim2.new(1, -118, 1, -50); Content.Position = UDim2.new(0, 114, 0, 42); Content.BackgroundTransparency = 1; Content.ZIndex = 10
	local Pages, Navs, Resets = {}, {}, {}
	local TABS = { "Home", "Aimbot", "PvP", "Macro", "Mobility", "Visuals", "Save", "Themes" }

	local function openTab(name)
		for _, t in ipairs(TABS) do
			if Pages[t] then Pages[t].Visible = (t == name); if t == name then Pages[t].CanvasPosition = Vector2.new(0, 0) end end
			if Navs[t] then
				local act = (t == name)
				Navs[t].btn.BackgroundColor3 = act and Accent or Color3.fromRGB(22, 18, 34); Navs[t].btn.BackgroundTransparency = act and 0.72 or 0.55
				Navs[t].bar.BackgroundTransparency = act and 0 or 1
				Navs[t].lbl.TextColor3 = act and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(210, 205, 230)
			end
		end
	end

	for i, t in ipairs(TABS) do
		local p = Instance.new("ScrollingFrame", Content)
		p.Size = UDim2.new(1, 0, 1, 0); p.BackgroundTransparency = 1; p.ScrollBarThickness = 3; p.ScrollBarImageColor3 = Accent
		p.AutomaticCanvasSize = Enum.AutomaticSize.Y; p.CanvasSize = UDim2.new(0, 0, 0, TAB_MIN_CANVAS[t] or 240); p.Visible = false; p.ZIndex = 11
		Instance.new("UIListLayout", p).Padding = UDim.new(0, 6)
		Instance.new("UIPadding", p).PaddingRight = UDim.new(0, 4)
		Pages[t] = p

		local b = Instance.new("TextButton", Dock)
		b.LayoutOrder = i; b.Size = UDim2.new(1, 0, 0, 26); b.BackgroundColor3 = Color3.fromRGB(22, 18, 34); b.BackgroundTransparency = 0.55; b.Text = ""; b.AutoButtonColor = false; b.ZIndex = 13
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
		local bar = Instance.new("Frame", b); bar.Size = UDim2.new(0, 3, 0, 13); bar.Position = UDim2.new(0, 3, 0.5, -6.5); bar.BackgroundColor3 = Accent; bar.BackgroundTransparency = 1; bar.ZIndex = 14
		Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0); regFill(bar)
		local l = Instance.new("TextLabel", b); l.Size = UDim2.new(1, -14, 1, 0); l.Position = UDim2.new(0, 12, 0, 0); l.BackgroundTransparency = 1; l.Text = t; l.Font = Enum.Font.GothamBold; l.TextSize = 10; l.TextColor3 = Color3.fromRGB(210, 205, 230); l.TextXAlignment = Enum.TextXAlignment.Left; l.ZIndex = 14
		bindClick(b, function() openTab(t) end)
		Navs[t] = { btn = b, bar = bar, lbl = l }
	end

	local function card(page, head)
		local f = Instance.new("Frame", page); f.Size = UDim2.new(1, 0, 0, 0); f.AutomaticSize = Enum.AutomaticSize.Y; f.BackgroundColor3 = Color3.fromRGB(16, 14, 24); f.BackgroundTransparency = 0.55; f.ZIndex = 12
		Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
		local s = Instance.new("UIStroke", f); s.Thickness = 0.9; s.Transparency = 0.6; regStroke(s)
		local pad = Instance.new("UIPadding", f); pad.PaddingTop = UDim.new(0, 7); pad.PaddingBottom = UDim.new(0, 7); pad.PaddingLeft = UDim.new(0, 8); pad.PaddingRight = UDim.new(0, 8)
		local lay = Instance.new("UIListLayout", f); lay.Padding = UDim.new(0, 5); lay.SortOrder = Enum.SortOrder.LayoutOrder
		if head then
			local hl = Instance.new("TextLabel", f); hl.Size = UDim2.new(1, 0, 0, 14); hl.BackgroundTransparency = 1; hl.Text = head; hl.Font = Enum.Font.GothamBold; hl.TextSize = 9.5; hl.TextXAlignment = Enum.TextXAlignment.Left; regText(hl)
		end
		return f
	end

	local function btn(parent, txt, fn)
		local b = Instance.new("TextButton", parent); b.Size = UDim2.new(1, 0, 0, 27); b.BackgroundColor3 = Color3.fromRGB(26, 22, 38); b.BackgroundTransparency = 0.4
		b.Text = txt; b.Font = Enum.Font.GothamBold; b.TextSize = 9.5; b.TextColor3 = Color3.fromRGB(255, 255, 255); b.AutoButtonColor = false; b.ZIndex = 13
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
		local s = Instance.new("UIStroke", b); s.Thickness = 0.9; s.Transparency = 0.5; regStroke(s)
		bindClick(b, fn)
		return b
	end

	local function toggle(parent, title, desc, def, fn)
		local st = def == true
		local row = Instance.new("TextButton", parent); row.Size = UDim2.new(1, 0, 0, desc and 35 or 27); row.BackgroundColor3 = Color3.fromRGB(20, 17, 30); row.BackgroundTransparency = 0.55; row.Text = ""; row.AutoButtonColor = false; row.ZIndex = 13
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
		local tl = Instance.new("TextLabel", row); tl.Size = UDim2.new(1, -52, 0, 14); tl.Position = UDim2.new(0, 8, 0, desc and 4 or 6); tl.BackgroundTransparency = 1; tl.Text = title; tl.Font = Enum.Font.GothamBold; tl.TextSize = 9.5; tl.TextColor3 = Color3.fromRGB(255, 255, 255); tl.TextXAlignment = Enum.TextXAlignment.Left; tl.ZIndex = 14
		if desc then
			local dl = Instance.new("TextLabel", row); dl.Size = UDim2.new(1, -52, 0, 12); dl.Position = UDim2.new(0, 8, 0, 18); dl.BackgroundTransparency = 1; dl.Text = desc; dl.Font = Enum.Font.Gotham; dl.TextSize = 8; dl.TextColor3 = Color3.fromRGB(155, 150, 175); dl.TextXAlignment = Enum.TextXAlignment.Left; dl.ZIndex = 14
		end
		local sw = Instance.new("Frame", row); sw.Size = UDim2.new(0, 34, 0, 18); sw.Position = UDim2.new(1, -42, 0.5, -9); sw.BackgroundColor3 = st and Accent or Color3.fromRGB(34, 30, 48); sw.ZIndex = 14
		Instance.new("UICorner", sw).CornerRadius = UDim.new(1, 0); toggles[sw] = st
		local kb = Instance.new("Frame", sw); kb.Size = UDim2.new(0, 12, 0, 12); kb.Position = st and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6); kb.BackgroundColor3 = Color3.fromRGB(255, 255, 255); kb.ZIndex = 15
		Instance.new("UICorner", kb).CornerRadius = UDim.new(1, 0)
		local function apply(v, fireCb)
			st = (v == true); toggles[sw] = st; sw.BackgroundColor3 = st and Accent or Color3.fromRGB(34, 30, 48); kb.Position = st and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6)
			if fireCb and fn then pcall(fn, st) end
			if fireCb then maybeSave() end
		end
		table.insert(Resets, function() apply(def == true, false) end)
		bindClick(row, function() apply(not st, true) end)
		return row, apply
	end

	local function slider(parent, title, minV, maxV, defV, stepV, fn)
		local val, step = defV or minV, stepV or 1
		local box = Instance.new("Frame", parent); box.Size = UDim2.new(1, 0, 0, 42); box.BackgroundColor3 = Color3.fromRGB(20, 17, 30); box.BackgroundTransparency = 0.55; box.ZIndex = 13
		Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)
		local l = Instance.new("TextLabel", box); l.Size = UDim2.new(1, -60, 0, 15); l.Position = UDim2.new(0, 8, 0, 4); l.BackgroundTransparency = 1; l.Text = title; l.Font = Enum.Font.GothamBold; l.TextSize = 9.5; l.TextColor3 = Color3.fromRGB(240, 235, 255); l.TextXAlignment = Enum.TextXAlignment.Left; l.ZIndex = 14
		local vl = Instance.new("TextLabel", box); vl.Size = UDim2.new(0, 46, 0, 15); vl.Position = UDim2.new(1, -54, 0, 4); vl.BackgroundTransparency = 1; vl.Text = tostring(val); vl.Font = Enum.Font.GothamBold; vl.TextSize = 9; vl.TextXAlignment = Enum.TextXAlignment.Right; vl.ZIndex = 14; regText(vl)
		local tr = Instance.new("TextButton", box); tr.Size = UDim2.new(1, -16, 0, 8); tr.Position = UDim2.new(0, 8, 0, 25); tr.BackgroundColor3 = Color3.fromRGB(32, 28, 46); tr.Text = ""; tr.AutoButtonColor = false; tr.ZIndex = 14
		Instance.new("UICorner", tr).CornerRadius = UDim.new(1, 0)
		local fl = Instance.new("Frame", tr); fl.Size = UDim2.new(math.clamp((val - minV) / (maxV - minV), 0, 1), 0, 1, 0); fl.ZIndex = 14
		Instance.new("UICorner", fl).CornerRadius = UDim.new(1, 0); regFill(fl)
		local function setV(raw, fireCb)
			val = math.clamp(math.floor((math.clamp(raw, minV, maxV) / step) + 0.5) * step, minV, maxV)
			fl.Size = UDim2.new((val - minV) / (maxV - minV), 0, 1, 0); vl.Text = tostring(val)
			if fireCb and fn then pcall(fn, val) end
			if fireCb then maybeSave() end
		end
		local sliding = false
		table.insert(dragCancelers, function() sliding = false end)
		on(tr.InputBegan:Connect(function(inp)
			if (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) and tr.AbsoluteSize.X > 0 then
				sliding = true; setV(minV + (maxV - minV) * math.clamp((inp.Position.X - tr.AbsolutePosition.X) / tr.AbsoluteSize.X, 0, 1), true)
			end
		end))
		on(UserInputService.InputEnded:Connect(function(inp) if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then sliding = false end end))
		on(UserInputService.InputChanged:Connect(function(inp)
			if sliding and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) and tr.AbsoluteSize.X > 0 then
				setV(minV + (maxV - minV) * math.clamp((inp.Position.X - tr.AbsolutePosition.X) / tr.AbsoluteSize.X, 0, 1), true)
			end
		end))
		table.insert(Resets, function() setV(defV or minV, false) end)
		return box, setV
	end

	local function choice(parent, label, opts, defIdx, fn)
		local idx = defIdx or 1
		local row = Instance.new("TextButton", parent); row.Size = UDim2.new(1, 0, 0, 27); row.BackgroundColor3 = Color3.fromRGB(20, 17, 30); row.BackgroundTransparency = 0.55; row.Text = ""; row.AutoButtonColor = false; row.ZIndex = 13
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
		local l = Instance.new("TextLabel", row); l.Size = UDim2.new(0.45, 0, 1, 0); l.Position = UDim2.new(0, 8, 0, 0); l.BackgroundTransparency = 1; l.Text = label; l.Font = Enum.Font.GothamBold; l.TextSize = 9.5; l.TextColor3 = Color3.fromRGB(240, 235, 255); l.TextXAlignment = Enum.TextXAlignment.Left; l.ZIndex = 14
		local v = Instance.new("TextLabel", row); v.Size = UDim2.new(0.55, -12, 1, 0); v.Position = UDim2.new(0.45, 0, 0, 0); v.BackgroundTransparency = 1; v.Font = Enum.Font.GothamBold; v.TextSize = 9; v.TextXAlignment = Enum.TextXAlignment.Right; v.ZIndex = 14; regText(v)
		local function fmtOpt(o) local p = MEDIA_PRESETS[o]; return p and p.label or tostring(o) end
		v.Text = fmtOpt(opts[idx]) .. " ›"
		local function setI(ni, fireCb)
			idx = ((ni - 1) % #opts) + 1; v.Text = fmtOpt(opts[idx]) .. " ›"
			if fireCb and fn then pcall(fn, opts[idx], idx) end
			if fireCb then maybeSave() end
		end
		table.insert(Resets, function() setI(defIdx or 1, false) end)
		bindClick(row, function() setI(idx + 1, true) end)
		return row, setI
	end

	local function idxOf(list, val) for i, v in ipairs(list) do if v == val then return i end end; return 1 end

	-- Home
	do
		local c = card(Pages.Home, "Status")
		local pl = Instance.new("TextLabel", c); pl.Size = UDim2.new(1, 0, 0, 15); pl.BackgroundTransparency = 1; pl.TextXAlignment = Enum.TextXAlignment.Left; pl.Font = Enum.Font.GothamBold; pl.TextSize = 10.5; pl.TextColor3 = Color3.fromRGB(255, 255, 255); pl.Text = (lp and lp.DisplayName or "Player") .. " (@" .. (lp and lp.Name or "user") .. ")"
		local hl = Instance.new("TextLabel", c); hl.Size = UDim2.new(1, 0, 0, 14); hl.BackgroundTransparency = 1; hl.TextXAlignment = Enum.TextXAlignment.Left; hl.Font = Enum.Font.GothamBold; hl.TextSize = 9; hl.Text = "HP: --"; regText(hl)
		local cw = card(Pages.Home, "Quick Wallpaper")
		local _, homeWallSet = choice(cw, "Wallpaper", MEDIA_CHOICES, idxOf(MEDIA_CHOICES, S.Visual.WallpaperImage), function(v) S.Visual.WallpaperImage = v; if applyVisualMedia then applyVisualMedia() end end)
		syncHomeWallChoice = homeWallSet
		local cs = card(Pages.Home, "Server")
		btn(cs, "Rejoin Server", function() maybeSave(); pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp) end) end)
		btn(cs, "Server Hop", function() maybeSave(); pcall(function() TeleportService:Teleport(game.PlaceId, lp) end) end)
		task.spawn(function()
			while Running do
				local h = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
				if h then hl.Text = string.format("HP: %d / %d", math.floor(h.Health), math.floor(h.MaxHealth)) end
				task.wait(0.75)
			end
		end)
	end

	-- Aimbot
	do
		local c0 = card(Pages.Aimbot, "Aimbot")
		local _, aSync = toggle(c0, "Aimbot", "Target tracking, FOV & Tracer (no camera freeze)", S.Aim.Enabled, function(v) S.Aim.Enabled = v; if not v then bestTargetModel, bestTargetPos, lockedPlr = nil, nil, nil end; refreshFloats() end)
		syncAimUI = aSync
		toggle(c0, "Show Aim Button", "Floating AIM button", S.Aim.ShowButton, function(v) S.Aim.ShowButton = v; refreshFloats() end)
		toggle(c0, "Lock UI Positions", "Prevent accidental drags", S.Aim.LockUI, function(v) S.Aim.LockUI = v end)
		local c1 = card(Pages.Aimbot, "Targeting")
		toggle(c1, "Players", "Target enemy players", S.Aim.Players, function(v) S.Aim.Players = v end)
		toggle(c1, "NPCs", "Target mobs and bosses", S.Aim.NPCs, function(v) S.Aim.NPCs = v end)
		toggle(c1, "Lock Player", "Stick to locked enemy player", S.Aim.LockPlayer, function(v) S.Aim.LockPlayer = v; if not v then lockedPlr = nil end end)
		local prios = { "Nearest", "Low HP", "Looking At Me" }
		choice(c1, "Priority", prios, idxOf(prios, S.Aim.Priority), function(v) S.Aim.Priority = v end)
		local modes = { "360", "FOV", "180" }
		choice(c1, "Mode", modes, idxOf(modes, S.Aim.Mode), function(v) S.Aim.Mode = v end)
		local parts = { "HumanoidRootPart", "Head", "UpperTorso" }
		choice(c1, "Part", parts, idxOf(parts, S.Aim.Part), function(v) S.Aim.Part = v end)
		slider(c1, "Range", 100, 3000, S.Aim.Range, 50, function(v) S.Aim.Range = v end)
		toggle(c1, "Prediction", "Lead target movement", S.Aim.Predict, function(v) S.Aim.Predict = v end)
		slider(c1, "Predict %", 5, 30, math.floor((S.Aim.PredictFactor or 0.13) * 100 + 0.5), 1, function(v) S.Aim.PredictFactor = v / 100 end)
		local c2 = card(Pages.Aimbot, "Visuals & Blacklist")
		toggle(c2, "FOV Circle", "Show FOV ring", S.Aim.FOV, function(v) S.Aim.FOV = v end)
		slider(c2, "FOV Radius", 30, 450, S.Aim.FOVRadius, 5, function(v) S.Aim.FOVRadius = v end)
		local fOrig = { "Center", "Mouse" }
		choice(c2, "FOV Origin", fOrig, idxOf(fOrig, S.Aim.FOVOrigin), function(v) S.Aim.FOVOrigin = v end)
		toggle(c2, "Target Tracer", "Line to current target", S.Aim.Tracer, function(v) S.Aim.Tracer = v; if not v then TracerLine.Visible = false end end)
		toggle(c2, "Blacklist Z", nil, S.Aim.BL_Z, function(v) S.Aim.BL_Z = v end)
		toggle(c2, "Blacklist X", nil, S.Aim.BL_X, function(v) S.Aim.BL_X = v end)
		toggle(c2, "Blacklist C", nil, S.Aim.BL_C, function(v) S.Aim.BL_C = v end)
		toggle(c2, "Blacklist V", nil, S.Aim.BL_V, function(v) S.Aim.BL_V = v end)
		toggle(c2, "Blacklist F", nil, S.Aim.BL_F, function(v) S.Aim.BL_F = v end)
	end

	-- PvP
	do
		local c0 = card(Pages.PvP, "Camlock & Floating Widget")
		toggle(c0, "Camlock Widget", "Show LOCK floating button (Key C)", S.PvP.CamlockWidget, function(v) S.PvP.CamlockWidget = v; if not v then setCamlockActive(false, false) end; refreshFloats() end)
		local _, cSync = toggle(c0, "Camlock Lock", "Lock onto enemy in front (Key C)", S.PvP.Camlock, function(v) setCamlockActive(v, true) end)
		syncCamlockUI = cSync
		slider(c0, "Camlock Range", 100, 1500, S.PvP.CamlockMaxDist or 800, 50, function(v) S.PvP.CamlockMaxDist = v end)
		slider(c0, "Smoothness %", 5, 100, math.floor((S.PvP.Smooth or 0.85) * 100 + 0.5), 5, function(v) S.PvP.Smooth = v / 100 end)

		local c1 = card(Pages.PvP, "Fast Attack & Dragon Gun M1")
		toggle(c1, "Fast Attack", "RegisterAttack + RegisterHit + tool M1", S.PvP.FastAttack, function(v) S.PvP.FastAttack = v end)
		slider(c1, "Fast Attack Dist", 20, 200, S.PvP.FastAttackDist or 85, 5, function(v) S.PvP.FastAttackDist = v end)
		slider(c1, "Attack Delay (ms)", 45, 400, math.floor((S.PvP.AttackDelay or 0.06) * 1000 + 0.5), 5, function(v) S.PvP.AttackDelay = v / 1000 end)
		toggle(c1, "Dragon Gun Widget", "Show M1 floating button (Key G)", S.PvP.DragonGunWidget, function(v) S.PvP.DragonGunWidget = v; if not v then S.PvP.DragonGunM1 = false end; refreshFloats() end)
		local _, gSync = toggle(c1, "Dragon Gun M1", "Rapid gun shots on mobs/players/sea (Key G)", S.PvP.DragonGunM1, function(v) S.PvP.DragonGunM1 = v; updateFloatingGunVisual(v) end)
		syncGunM1UI = gSync
		slider(c1, "Gun Range", 50, 1000, S.PvP.DragonGunDist or 400, 25, function(v) S.PvP.DragonGunDist = v end)
		slider(c1, "Shots / Frame", 1, 6, S.PvP.ShotsPerFrame or 3, 1, function(v) S.PvP.ShotsPerFrame = v end)

		local cSoru = card(Pages.PvP, "Soru Controller")
		local _, sInfSync = toggle(cSoru, "Infinite Soru", "Keep FlashstepCooldown at 1", S.PvP.SoruInfinite, function(v) S.PvP.SoruInfinite = v; if v and lp and lp.Character then bindSoruCharacter(lp.Character) end end)
		syncSoruInfUI = sInfSync
		local _, sAimSync = toggle(cSoru, "Soru Aimbot", "Redirect Mouse.Hit/Target on flashstep", S.PvP.SoruAimbot, function(v) S.PvP.SoruAimbot = v; if v then ensureSoruHook() end end)
		syncSoruAimUI = sAimSync
		slider(cSoru, "Soru Aimbot Dist", 100, 3000, S.PvP.SoruMaxDist or 2000, 100, function(v) S.PvP.SoruMaxDist = v end)
		local _, sCmbSync = toggle(cSoru, "Soru Skill Combo", "Auto-fire skill on Soru / R key", S.PvP.SoruCombo, function(v) S.PvP.SoruCombo = v end)
		syncSoruComboUI = sCmbSync
		local sWeapons = { "Fruit", "Melee", "Sword", "Gun" }
		choice(cSoru, "Soru Weapon", sWeapons, idxOf(sWeapons, S.PvP.SoruWeapon), function(v) S.PvP.SoruWeapon = v end)
		local sKeys = { "Z", "X", "C", "V", "F" }
		choice(cSoru, "Soru Skill", sKeys, idxOf(sKeys, S.PvP.SoruKey), function(v) S.PvP.SoruKey = v end)
		slider(cSoru, "Soru Delay (ms)", 50, 900, math.floor((S.PvP.SoruDelay or 0.25) * 1000 + 0.5), 25, function(v) S.PvP.SoruDelay = v / 1000 end)

		local c2 = card(Pages.PvP, "Auto Combat & Sanguine Boost")
		toggle(c2, "Auto Buso", "Keep Armament Haki active", S.PvP.AutoBuso, function(v) S.PvP.AutoBuso = v; if v then runAutoCombatPassives() end end)
		toggle(c2, "Auto Ken", "Keep Observation active", S.PvP.AutoKen, function(v) S.PvP.AutoKen = v end)
		toggle(c2, "Auto V3", "Auto-trigger Race V3 ability", S.PvP.AutoV3, function(v) S.PvP.AutoV3 = v; if v then runAutoCombatPassives() end end)
		toggle(c2, "Auto V4", "Auto-trigger Race V4 Awakening", S.PvP.AutoV4, function(v) S.PvP.AutoV4 = v; if v then runAutoCombatPassives() end end)
		toggle(c2, "Sanguine Boost Widget", "Show BOOST Z button (Key Z)", S.PvP.SanguineWidget, function(v) S.PvP.SanguineWidget = v; refreshFloats() end)
		local _, bSync = toggle(c2, "Sanguine Boost", "Enable camera impulse dash (Key Z)", S.PvP.SanguineBoost, function(v) S.PvP.SanguineBoost = v end)
		syncBoostUI = bSync

		local c3 = card(Pages.PvP, "Skills & Combo")
		toggle(c3, "Anti-Stun", "Clear stun/sit/platform states", S.PvP.AntiStun, function(v) S.PvP.AntiStun = v end)
		local _, uSync = toggle(c3, "Unbreakable Skills", "Hold & keep active skills engaged until released", S.PvP.UnbreakableSkills, function(v) S.PvP.UnbreakableSkills = v; if not v then releaseAllHeld() end end)
		syncUnbreakUI = uSync
		toggle(c3, "Auto Z-X-C", "Cycle Z, X, C skills", S.PvP.Combo, function(v) S.PvP.Combo = v end)
		slider(c3, "Combo Delay (ms)", 120, 800, math.floor((S.PvP.ComboDelay or 0.25) * 1000 + 0.5), 20, function(v) S.PvP.ComboDelay = v / 1000 end)
		btn(c3, "Run Z-X-C Once", function()
			for _, k in ipairs({ "Z", "X", "C" }) do
				if not Running then break end
				triggerSkillKey(KEYCODES[k])
				task.wait(math.max(S.PvP.ComboDelay, 0.1))
			end
		end)

		task.spawn(function()
			while Running do
				if S.PvP.SoruInfinite and lp and lp.Character then
					pcall(function() if lp.Character:GetAttribute("FlashstepCooldown") ~= 1 then lp.Character:SetAttribute("FlashstepCooldown", 1) end end)
				end
				if S.PvP.AutoBuso or S.PvP.AutoKen or S.PvP.AutoV3 or S.PvP.AutoV4 then runAutoCombatPassives(); task.wait(1.2)
				else task.wait(0.35) end
			end
		end)

		task.spawn(function()
			while Running do
				if S.PvP.FastAttack then attackOnce(); task.wait(math.max(S.PvP.AttackDelay or 0.06, 0.045))
				else task.wait(0.2) end
			end
		end)

		task.spawn(function()
			local seq, idx = { "Z", "X", "C" }, 1
			while Running do
				if S.PvP.Combo then
					local k = seq[idx]; idx = (idx % #seq) + 1
					if getEquippedTool() then triggerSkillKey(KEYCODES[k]); task.wait(math.max(S.PvP.ComboDelay, 0.1)) else task.wait(0.2) end
				else task.wait(0.25) end
			end
		end)
	end

	-- Macro
	do
		local c1 = card(Pages.Macro, "Macro Builder")
		local _, mSync = toggle(c1, "Enable Macro", "Run custom steps", S.Macro.Enabled, function(v) S.Macro.Enabled = v; refreshFloats() end)
		syncMacroUI = mSync
		toggle(c1, "Show Macro Button", "Floating MACRO button", S.Macro.ShowButton, function(v) S.Macro.ShowButton = v; refreshFloats() end)
		local slots = { "Slot 1", "Slot 2", "Slot 3", "Slot 4", "Equipped" }
		choice(c1, "Slot", slots, idxOf(slots, S.Macro.Slot), function(v) S.Macro.Slot = v end)
		local moves = { "Z", "X", "C", "V", "F", "M1" }
		choice(c1, "Move", moves, idxOf(moves, S.Macro.Move), function(v) S.Macro.Move = v end)
		local sumLbl = Instance.new("TextLabel", c1); sumLbl.Size = UDim2.new(1, 0, 0, 24); sumLbl.BackgroundTransparency = 1; sumLbl.TextWrapped = true; sumLbl.TextXAlignment = Enum.TextXAlignment.Left; sumLbl.Font = Enum.Font.Gotham; sumLbl.TextSize = 8.5; sumLbl.TextColor3 = Color3.fromRGB(205, 200, 225)
		local function drawSteps()
			if type(S.Macro.Steps) ~= "table" or #S.Macro.Steps == 0 then sumLbl.Text = "Steps (0): Empty"; return end
			local t = {}; for _, s in ipairs(S.Macro.Steps) do table.insert(t, tostring(s.slot) .. ":" .. tostring(s.move)) end
			sumLbl.Text = string.format("Steps (%d): %s", #S.Macro.Steps, table.concat(t, " -> "))
		end
		drawSteps()
		btn(c1, "+ Add Step", function() if type(S.Macro.Steps) ~= "table" then S.Macro.Steps = {} end; table.insert(S.Macro.Steps, { slot = S.Macro.Slot, move = S.Macro.Move }); drawSteps(); maybeSave() end)
		btn(c1, "Undo Last", function() if type(S.Macro.Steps) == "table" and #S.Macro.Steps > 0 then table.remove(S.Macro.Steps); drawSteps(); maybeSave() end end)
		btn(c1, "Clear Steps", function() S.Macro.Steps = {}; drawSteps(); maybeSave() end)
		local c2 = card(Pages.Macro, "Playback")
		slider(c2, "Step Delay (ms)", 120, 900, math.floor((S.Macro.Delay or 0.25) * 1000 + 0.5), 20, function(v) S.Macro.Delay = v / 1000 end)
		toggle(c2, "Loop", "Repeat macro", S.Macro.Loop, function(v) S.Macro.Loop = v end)
		toggle(c2, "Auto-Equip", "Equip Slot 1 if unarmed", S.Macro.AutoEquip, function(v) S.Macro.AutoEquip = v end)

		local function equipSlot(slotName)
			if not lp or not slotName or slotName == "Equipped" then return end
			local num = tonumber(slotName:match("Slot%s*(%d+)"))
			local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
			local bp = lp:FindFirstChildOfClass("Backpack")
			if not num or not hum or not bp then return end
			local tools = {}; for _, item in ipairs(bp:GetChildren()) do if item:IsA("Tool") then table.insert(tools, item) end end
			if tools[num] and tools[num].Parent ~= lp.Character then pcall(function() hum:EquipTool(tools[num]) end) end
		end

		task.spawn(function()
			while Running do
				if S.Macro.Enabled then
					if type(S.Macro.Steps) == "table" and #S.Macro.Steps > 0 then
						if S.Macro.AutoEquip and not getEquippedTool() then equipSlot("Slot 1") end
						for _, stp in ipairs(S.Macro.Steps) do
							if not Running or not S.Macro.Enabled then break end
							equipSlot(stp.slot)
							if stp.move == "M1" then attackOnce() else triggerSkillKey(KEYCODES[stp.move]) end
							task.wait(math.max(S.Macro.Delay, 0.12))
						end
					end
					if not S.Macro.Loop then S.Macro.Enabled = false; maybeSave(); refreshFloats() end
					task.wait(0.25)
				else task.wait(0.25) end
			end
		end)
	end

	local restoreCharacterCollide, restoreCharacterSpeed, restoreCharacterJump, restoreCharacterTouch = nil, nil, nil, nil

	-- Mobility
	do
		local c = card(Pages.Mobility, "Movement Engine")
		toggle(c, "Custom WalkSpeed", nil, S.Move.SpeedOn, function(v) S.Move.SpeedOn = v; if not v and restoreCharacterSpeed then restoreCharacterSpeed() end end)
		slider(c, "WalkSpeed", 16, 250, S.Move.Speed, 2, function(v) S.Move.Speed = v end)
		toggle(c, "Custom JumpPower", nil, S.Move.JumpOn, function(v) S.Move.JumpOn = v; if not v and restoreCharacterJump then restoreCharacterJump() end end)
		slider(c, "JumpPower", 50, 300, S.Move.Jump, 5, function(v) S.Move.Jump = v end)
		toggle(c, "Dash Length", "Override DashLength / DashLengthAir", S.Move.DashOn, function(v)
			S.Move.DashOn = v
			if not v and lp and lp.Character then pcall(function() lp.Character:SetAttribute("DashLength", 1); lp.Character:SetAttribute("DashLengthAir", 1) end) end
		end)
		slider(c, "Dash Distance", 5, 100, S.Move.DashLen or 30, 5, function(v) S.Move.DashLen = v end)
		toggle(c, "Super Jump Widget", "Show JUMP floating button", S.Move.SuperJumpWidget, function(v) S.Move.SuperJumpWidget = v; refreshFloats() end)
		local _, sjSync = toggle(c, "Super Jump Impulse", "Enable JUMP button upward velocity", S.Move.SuperJump, function(v) S.Move.SuperJump = v end)
		syncSuperJumpUI = sjSync
		slider(c, "Super Jump Force", 80, 350, S.Move.SuperJumpPower or 216, 8, function(v) S.Move.SuperJumpPower = v end)
		local _, fSync = toggle(c, "Fly", "Fly with joystick / WASD & Gyro", S.Move.FlyOn, function(v) S.Move.FlyOn = v; if not v and restoreCharacterCollide then restoreCharacterCollide() end end)
		syncFlyUI = fSync
		slider(c, "Fly Speed", 15, 220, S.Move.FlySpeed or 70, 5, function(v) S.Move.FlySpeed = v end)
		slider(c, "Soru Distance", 10, 80, S.Move.SoruDist, 5, function(v) S.Move.SoruDist = v end)
		btn(c, "Soru Forward", function() local r = getRoot(lp and lp.Character); if r then r.CFrame = r.CFrame + r.CFrame.LookVector * S.Move.SoruDist end end)
		toggle(c, "Infinite Jump", nil, S.Move.InfJump, function(v) S.Move.InfJump = v end)
		toggle(c, "Noclip", nil, S.Move.Noclip, function(v) S.Move.Noclip = v; if not v and restoreCharacterCollide then restoreCharacterCollide() end end)
		toggle(c, "Walk on Water", nil, S.Move.WaterWalk, function(v) S.Move.WaterWalk = v end)
		toggle(c, "Anti-Lava", "Disable limb touch & remove lava parts", S.Move.AntiLava, function(v)
			S.Move.AntiLava = v
			if v then
				pcall(function() for _, obj in ipairs(Workspace:GetDescendants()) do if obj.Name == "Lava" or obj.Name == "LavaParts" then pcall(function() obj:Destroy() end) end end end)
			elseif restoreCharacterTouch then restoreCharacterTouch() end
		end)
		toggle(c, "Anti-AFK", nil, S.Move.AntiAFK, function(v) S.Move.AntiAFK = v end)
	end

	-- Visuals
	do
		local espFolder = Instance.new("Folder", Gui); espFolder.Name = "MMHub_ESP"
		local espMap = {}

		local function getTeamColor(plr)
			local team = plr.Team and plr.Team.Name or ""
			if team:find("Pirate") then return Color3.fromRGB(245, 60, 60) end
			if team:find("Marine") then return Color3.fromRGB(60, 140, 255) end
			return Accent
		end

		local function getPlrMeta(plr)
			local level, fruit, bountyStr = "--", "None", ""
			pcall(function()
				local data = plr:FindFirstChild("Data")
				if data then
					local lvl = data:FindFirstChild("Level"); if lvl then level = tostring(lvl.Value) end
					local df = data:FindFirstChild("DevilFruit")
					if df and df.Value and #tostring(df.Value) > 0 then fruit = tostring(df.Value):gsub("-%w+", "") end
				end
				local ls = plr:FindFirstChild("leaderstats")
				if ls then
					local b = ls:FindFirstChild("Bounty/Honor") or ls:FindFirstChild("Bounty")
					local amt = b and tonumber(b.Value) or 0
					if amt >= 1000000 then bountyStr = string.format("%.1fM", amt / 1000000)
					elseif amt >= 1000 then bountyStr = math.floor(amt / 1000) .. "K" end
				end
			end)
			return level, fruit, bountyStr
		end

		local function dropEsp(m)
			local e = espMap[m]; if not e then return end
			if e.bb then pcall(function() e.bb:Destroy() end) end
			if e.hl then pcall(function() e.hl:Destroy() end) end
			if e.box then pcall(function() e.box:Destroy() end) end
			if e.tracer then pcall(function() e.tracer:Destroy() end) end
			espMap[m] = nil
		end

		local function drawEsp(m, plr)
			local root, hum = getRoot(m), aliveHum(m)
			if not root or not hum then dropEsp(m); return end
			local isPlr, e = (plr ~= nil), espMap[m]
			if not e then
				local bb = Instance.new("BillboardGui", espFolder); bb.Size = UDim2.new(0, 170, 0, 34); bb.StudsOffset = Vector3.new(0, 3.0, 0); bb.AlwaysOnTop = true; bb.MaxDistance = 2000
				local pill = Instance.new("Frame", bb); pill.Size = UDim2.new(1, 0, 0, 16); pill.BackgroundColor3 = Color3.fromRGB(12, 10, 18); pill.BackgroundTransparency = 0.25; pill.BorderSizePixel = 0
				Instance.new("UICorner", pill).CornerRadius = UDim.new(0, 5)
				local st = Instance.new("UIStroke", pill); st.Thickness = 1; st.Transparency = 0.35
				local tl = Instance.new("TextLabel", pill); tl.Size = UDim2.new(1, -6, 1, 0); tl.Position = UDim2.new(0, 3, 0, 0); tl.BackgroundTransparency = 1; tl.Font = Enum.Font.GothamBold; tl.TextSize = 8.5; tl.TextColor3 = Color3.fromRGB(255, 255, 255); tl.TextTruncate = Enum.TextTruncate.AtEnd
				local barBg = Instance.new("Frame", bb); barBg.Size = UDim2.new(0.8, 0, 0, 3); barBg.Position = UDim2.new(0.1, 0, 0, 18); barBg.BackgroundColor3 = Color3.fromRGB(25, 22, 35); barBg.BorderSizePixel = 0
				Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)
				local barFill = Instance.new("Frame", barBg); barFill.Size = UDim2.new(1, 0, 1, 0); barFill.BorderSizePixel = 0
				Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)
				local subLbl = Instance.new("TextLabel", bb); subLbl.Size = UDim2.new(1, 0, 0, 11); subLbl.Position = UDim2.new(0, 0, 0, 22); subLbl.BackgroundTransparency = 1; subLbl.Font = Enum.Font.Gotham; subLbl.TextSize = 8; subLbl.TextColor3 = Color3.fromRGB(220, 220, 235); subLbl.TextStrokeTransparency = 0.2; subLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
				local box = Instance.new("Frame", Gui); box.Name = "MMHub_ESPBox"; box.BackgroundTransparency = 1; box.BorderSizePixel = 0; box.Visible = false; box.ZIndex = 18
				local boxSt = Instance.new("UIStroke", box); boxSt.Thickness = 1.4
				local tracer = Instance.new("Frame", Gui); tracer.Name = "MMHub_ESPTracer"; tracer.AnchorPoint = Vector2.new(0.5, 0.5); tracer.Size = UDim2.new(0, 0, 0, 1.5); tracer.BorderSizePixel = 0; tracer.Visible = false; tracer.ZIndex = 18
				local hl = Instance.new("Highlight", espFolder); hl.Adornee = m; hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop; hl.FillTransparency = 0.55; hl.OutlineTransparency = 0.1
				e = { bb = bb, st = st, tl = tl, barBg = barBg, fill = barFill, subLbl = subLbl, box = box, boxSt = boxSt, tracer = tracer, hl = hl }
				espMap[m] = e
			end
			local col = isPlr and getTeamColor(plr) or Color3.fromRGB(220, 195, 120)
			local hpPct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
			local myR = getRoot(lp and lp.Character)
			local dist = myR and math.floor((root.Position - myR.Position).Magnitude) or 0
			e.st.Color, e.boxSt.Color, e.tracer.BackgroundColor3, e.hl.OutlineColor, e.hl.FillColor = col, col, col, col, col
			e.hl.Enabled = (S.Visual.ESPChams == true)
			e.bb.Adornee = m:FindFirstChild("Head") or root
			e.barBg.Visible = (S.Visual.ESPHealth == true)
			e.fill.Size = UDim2.new(hpPct, 0, 1, 0)
			e.fill.BackgroundColor3 = hpPct > 0.5 and Color3.fromRGB(16, 215, 135) or (hpPct > 0.25 and Color3.fromRGB(245, 180, 20) or Color3.fromRGB(245, 60, 60))
			if isPlr then
				local lvl, fruit, bountyStr = getPlrMeta(plr)
				local pvpTag = (plr:GetAttribute("PvpDisabled") == true) and "OFF" or "ON"
				e.tl.Text = string.format("%s [Lv.%s] • %dm", plr.DisplayName, lvl, dist)
				if S.Visual.ESPExtra then
					local parts = { "PvP:" .. pvpTag }
					if fruit ~= "None" then table.insert(parts, fruit) end
					if bountyStr ~= "" then table.insert(parts, bountyStr) end
					local tool = m:FindFirstChildOfClass("Tool"); if tool then table.insert(parts, tool.Name) end
					e.subLbl.Visible = true; e.subLbl.Text = table.concat(parts, " | ")
				else
					e.subLbl.Visible = (S.Visual.ESPDistance == true); e.subLbl.Text = dist .. "m"
				end
			else
				e.tl.Text = string.format("%s • %dm", m.Name, dist); e.subLbl.Visible = false
			end
			if S.Visual.ESPBoxes and S.Visual.ESPMode == "2D Boxes" and camera then
				local hrpPos, onScreen = camera:WorldToViewportPoint(root.Position)
				if onScreen and hrpPos.Z > 0 then
					local headPos, footPos = camera:WorldToViewportPoint(root.Position + Vector3.new(0, 2.8, 0)), camera:WorldToViewportPoint(root.Position - Vector3.new(0, 3.2, 0))
					local h = math.clamp(math.abs(headPos.Y - footPos.Y), 14, 1800)
					local w = math.clamp(h * 0.65, 10, 1200)
					e.box.Position, e.box.Size, e.box.Visible = UDim2.fromOffset(hrpPos.X - w * 0.5, hrpPos.Y - h * 0.5), UDim2.fromOffset(w, h), true
				else e.box.Visible = false end
			else e.box.Visible = false end
			if S.Visual.ESPTracers and camera then
				local hrpPos, onScreen = camera:WorldToViewportPoint(root.Position)
				if onScreen and hrpPos.Z > 0 then
					local origin, target = Vector2.new(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y), Vector2.new(hrpPos.X, hrpPos.Y)
					local delta = target - origin
					e.tracer.Position, e.tracer.Size, e.tracer.Rotation, e.tracer.Visible = UDim2.fromOffset(origin.X + delta.X * 0.5, origin.Y + delta.Y * 0.5), UDim2.fromOffset(delta.Magnitude, 1.5), math.deg(math.atan2(delta.Y, delta.X)), true
				else e.tracer.Visible = false end
			else e.tracer.Visible = false end
		end

		rebuildESP = function()
			local want = {}
			if S.Visual.PlayerESP then
				for _, p in ipairs(Players:GetPlayers()) do if p ~= lp and p.Character and aliveHum(p.Character) then want[p.Character] = p end end
			end
			if S.Visual.NPCESP then
				for _, m in ipairs(getNPCList()) do want[m] = false end
			end
			for m in pairs(espMap) do if want[m] == nil or not m.Parent then dropEsp(m) end end
			for m, plrOrFalse in pairs(want) do drawEsp(m, plrOrFalse or nil) end
		end

		local cMedia = card(Pages.Visuals, "Icon & Wallpaper")
		choice(cMedia, "Script Icon", MEDIA_CHOICES, idxOf(MEDIA_CHOICES, S.Visual.IconImage), function(v) S.Visual.IconImage = v; if applyVisualMedia then applyVisualMedia() end end)
		local _, visWallSet = choice(cMedia, "GUI Wallpaper", MEDIA_CHOICES, idxOf(MEDIA_CHOICES, S.Visual.WallpaperImage), function(v)
			S.Visual.WallpaperImage = v
			if applyVisualMedia then applyVisualMedia() end
			if syncHomeWallChoice then syncHomeWallChoice(idxOf(MEDIA_CHOICES, v), false) end
		end)
		if syncHomeWallChoice then
			local prevHomeSet = syncHomeWallChoice
			syncHomeWallChoice = function(ni, fireCb) prevHomeSet(ni, fireCb); visWallSet(ni, false) end
		end
		slider(cMedia, "Wallpaper Opacity %", 5, 90, math.floor((S.Visual.WallpaperOpacity or 0.35) * 100 + 0.5), 5, function(v) S.Visual.WallpaperOpacity = v / 100; if applyVisualMedia then applyVisualMedia() end end)

		local cTweaks = card(Pages.Visuals, "Client Tweaks & FFlags")
		local _, ffSync = toggle(cTweaks, "FFlags 1 Booster", "120 FPS cap, FFlags, smooth parts & clear sky", S.Visual.FFlags1, function(v) setFFlags1(v) end)
		syncFFlagsUI = ffSync
		toggle(cTweaks, "No Animations", "Stops non-attack anims (fixes freeze/sideways)", S.Visual.NoAnim, function(v) S.Visual.NoAnim = v; if v then stepNoAnimations() end end)

		local c1 = card(Pages.Visuals, "Camera & Audio")
		local _, hSync = toggle(c1, "FPS & Ping HUD", nil, S.Visual.StatsHUD, function(v) S.Visual.StatsHUD = v; HudFrame.Visible = v end)
		syncHudUI = hSync
		toggle(c1, "Clean Camera", "Keep FOV steady when toggled ON", S.Visual.CleanCam, function(v) S.Visual.CleanCam = v end)
		toggle(c1, "Stop Camera Shake", "Turns off in-game shake & clears offset", S.Visual.NoShake, function(v) S.Visual.NoShake = v; if v then disableGameCameraShakeSetting(); suppressCameraShake() end end)
		toggle(c1, "Mute Background Music", "Mute BGM/ambience sounds", S.Visual.MuteMusic, function(v) S.Visual.MuteMusic = v; applyMusicMute(v) end)
		toggle(c1, "FPS Boost (Light)", "Disable shadows & post effects", S.Visual.FPSBoost, function(v)
			S.Visual.FPSBoost = v
			if v then pcall(function() Lighting.GlobalShadows = false; for _, e in ipairs(Lighting:GetChildren()) do if e:IsA("PostEffect") or e:IsA("Atmosphere") then e.Enabled = false end end end) end
		end)

		local c2 = card(Pages.Visuals, "PvP & NPC ESP")
		local eModes = { "2D Boxes", "Overhead Billboard" }
		choice(c2, "ESP Style", eModes, idxOf(eModes, S.Visual.ESPMode), function(v) S.Visual.ESPMode = v; rebuildESP() end)
		toggle(c2, "Player ESP", nil, S.Visual.PlayerESP, function(v) S.Visual.PlayerESP = v; rebuildESP() end)
		toggle(c2, "NPC ESP", nil, S.Visual.NPCESP, function(v) S.Visual.NPCESP = v; rebuildESP() end)
		toggle(c2, "2D Boxes", nil, S.Visual.ESPBoxes, function(v) S.Visual.ESPBoxes = v; rebuildESP() end)
		toggle(c2, "Health Bars", nil, S.Visual.ESPHealth, function(v) S.Visual.ESPHealth = v; rebuildESP() end)
		toggle(c2, "Fruit / Bounty / Tool", nil, S.Visual.ESPExtra, function(v) S.Visual.ESPExtra = v; rebuildESP() end)
		toggle(c2, "Chams Highlight", nil, S.Visual.ESPChams, function(v) S.Visual.ESPChams = v; rebuildESP() end)
		toggle(c2, "ESP Tracers", nil, S.Visual.ESPTracers, function(v) S.Visual.ESPTracers = v; rebuildESP() end)

		task.spawn(function()
			while Running do
				if S.Visual.PlayerESP or S.Visual.NPCESP then pcall(rebuildESP) else for m in pairs(espMap) do dropEsp(m) end end
				if S.Visual.FFlags1 then clearAtmosphere() end
				if S.Visual.NoShake then suppressCameraShake() end
				if S.Visual.MuteMusic then applyMusicMute(true) end
				task.wait(0.45)
			end
		end)
	end

	local waterPart, flyBV, flyBG = nil, nil, nil
	local function clearWaterPart() if waterPart and waterPart.Parent then pcall(function() waterPart:Destroy() end) end; waterPart = nil end
	restoreCharacterCollide = function()
		local char = lp and lp.Character; if not char then return end
		for _, part in ipairs(char:GetDescendants()) do if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then part.CanCollide = true end end
	end
	restoreCharacterSpeed = function() local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid"); if hum then hum.WalkSpeed = defaultWalkSpeed end end
	restoreCharacterJump = function() local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid"); if hum then hum.JumpPower = defaultJumpPower end end
	restoreCharacterTouch = function()
		local char = lp and lp.Character; if not char then return end
		for _, part in ipairs(char:GetDescendants()) do if part:IsA("BasePart") then part.CanTouch = true end end
	end

	-- Save
	do
		local c = card(Pages.Save, "Persistence Across Updates")
		local _, sSync = toggle(c, "Auto-Save", "Save settings, macro & UI positions", S.AutoSave, function(v) S.AutoSave = v; if v then saveConfigNow() end end)
		syncSaveUI = sSync
		btn(c, "Save Now", function() saveConfigNow(); toast("Save", "Saved.", 1.1) end)
		btn(c, "Reset All", function()
			for k, v in pairs(DEFAULTS) do S[k] = cloneTbl(v) end
			S.PvP.AutoBuso, S.PvP.Camlock, S.PvP.DragonGunM1, S.Visual.FFlags1 = false, false, false, false
			setFFlags1(false); camlockTargetPlr, camlockTargetName, lockedPlr, bestTargetModel, bestTargetPos = nil, nil, nil, nil, nil
			releaseAllHeld(); clearWaterPart(); restoreCharacterCollide(); restoreCharacterSpeed(); restoreCharacterJump(); restoreCharacterTouch(); applyMusicMute(false)
			Main.Position = UDim2.new(0.5, -223, 0.5, -150); AimFloat.Position = UDim2.new(1, -98, 0.28, 0); MacroFloat.Position = UDim2.new(1, -98, 0.35, 0)
			LockFloat.Position = UDim2.new(1, -108, 0.42, 0); GunFloat.Position = UDim2.new(1, -108, 0.49, 0); BoostFloat.Position = UDim2.new(1, -108, 0.56, 0)
			JumpFloat.Position = UDim2.new(1, -108, 0.63, 0); Reopen.Position = UDim2.new(0, 14, 0.22, 0); HudFrame.Position = UDim2.new(0.5, -70, 0, 8)
			for _, fn in ipairs(Resets) do pcall(fn) end
			applyTheme("Purple"); if applyVisualMedia then applyVisualMedia() end; if rebuildESP then pcall(rebuildESP) end
			saveConfigNow(); refreshFloats(); toast("Save", "Reset to defaults.", 1.2)
		end)
	end

	-- Themes
	do
		local c = card(Pages.Themes, "Accent")
		local g = Instance.new("Frame", c); g.Size = UDim2.new(1, 0, 0, 56); g.BackgroundTransparency = 1
		local gl = Instance.new("UIGridLayout", g); gl.CellSize = UDim2.new(0, 60, 0, 25); gl.CellPadding = UDim2.new(0, 5, 0, 5)
		for _, name in ipairs(THEME_LIST) do
			local b = Instance.new("TextButton", g); b.BackgroundColor3 = THEMES[name]; b.Text = name
			b.TextColor3 = (name == "White") and Color3.fromRGB(0, 0, 0) or Color3.fromRGB(255, 255, 255); b.Font = Enum.Font.GothamBold; b.TextSize = 8; b.ZIndex = 13
			Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
			bindClick(b, function() applyTheme(name); maybeSave(); toast("Theme", name, 1) end)
		end
	end

	local ctrlMod = nil
	if lp then
		pcall(function()
			local cm = lp:FindFirstChild("PlayerScripts") and lp.PlayerScripts:FindFirstChild("PlayerModule") and lp.PlayerScripts.PlayerModule:FindFirstChild("ControlModule")
			if cm then ctrlMod = require(cm) end
		end)
	end

	local function clearFly()
		if flyBV then pcall(function() flyBV:Destroy() end); flyBV = nil end
		if flyBG then pcall(function() flyBG:Destroy() end); flyBG = nil end
	end

	local function moveDir()
		if ctrlMod and type(ctrlMod.GetMoveVector) == "function" then
			local ok, mv = pcall(function() return ctrlMod:GetMoveVector() end)
			if ok and typeof(mv) == "Vector3" and mv.Magnitude > 0.01 then return mv end
		end
		local x, z = 0, 0
		if UserInputService:IsKeyDown(Enum.KeyCode.A) then x -= 1 end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) then x += 1 end
		if UserInputService:IsKeyDown(Enum.KeyCode.W) then z -= 1 end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) then z += 1 end
		return Vector3.new(x, 0, z)
	end

	local lastTargetScan, lastSlowTick, fpsFrames, lastFpsT, fpsVal = 0, 0, 0, os.clock(), 60

	on(RunService.RenderStepped:Connect(function()
		if not Running then return end
		if not camera and Workspace.CurrentCamera then camera = Workspace.CurrentCamera end

		fpsFrames += 1
		local now = os.clock()
		if now - lastFpsT >= 0.65 then
			fpsVal = math.floor(fpsFrames / (now - lastFpsT) + 0.5); fpsFrames = 0; lastFpsT = now
			if S.Visual.StatsHUD then HudLabel.Text = string.format("FPS: %d | Ping: %dms", fpsVal, getPing()) end
		end

		if S.Visual.NoAnim then stepNoAnimations() end
		if S.Visual.NoShake then suppressCameraShake() end
		if S.Visual.CleanCam and camera and baseFOV > 0 and math.abs(camera.FieldOfView - baseFOV) > 0.2 then camera.FieldOfView = baseFOV end

		if S.Aim.FOV and camera then
			FovRing.Visible = true; local d = S.Aim.FOVRadius * 2; FovRing.Size = UDim2.new(0, d, 0, d)
			if S.Aim.FOVOrigin == "Mouse" then local m = UserInputService:GetMouseLocation(); FovRing.Position = UDim2.new(0, m.X, 0, m.Y)
			else FovRing.Position = UDim2.new(0, camera.ViewportSize.X * 0.5, 0, camera.ViewportSize.Y * 0.5) end
		else FovRing.Visible = false end

		if S.Aim.Enabled then
			if now - lastTargetScan >= 0.045 then lastTargetScan = now; bestTargetModel = pickTarget() end
			bestTargetPos = bestTargetModel and calcAimPos(bestTargetModel) or nil
		else bestTargetModel, bestTargetPos = nil, nil end

		if S.Aim.Tracer and bestTargetPos and camera then
			local mr = getRoot(lp and lp.Character)
			local sp, onS = camera:WorldToViewportPoint(bestTargetPos)
			local mp = mr and camera:WorldToViewportPoint(mr.Position)
			if onS and mp and sp.Z > 0 and mp.Z > 0 then
				local p1, p2 = Vector2.new(mp.X, mp.Y), Vector2.new(sp.X, sp.Y)
				local delta = p2 - p1
				if delta.Magnitude > 4 and delta.Magnitude < 2500 then
					TracerLine.Visible = true; TracerLine.Size = UDim2.new(0, delta.Magnitude, 0, 2); TracerLine.Position = UDim2.new(0, (p1.X + p2.X) * 0.5, 0, (p1.Y + p2.Y) * 0.5); TracerLine.Rotation = math.deg(math.atan2(delta.Y, delta.X))
				else TracerLine.Visible = false end
			else TracerLine.Visible = false end
		else TracerLine.Visible = false end

		if S.PvP.Camlock and camera then
			local tPlr, myHRP = camlockTargetPlr, getRoot(lp and lp.Character)
			local eHRP = tPlr and tPlr.Character and aliveHum(tPlr.Character) and (tPlr.Character:FindFirstChild("HumanoidRootPart") or tPlr.Character:FindFirstChild("Head"))
			if not myHRP or not eHRP or (eHRP.Position - myHRP.Position).Magnitude > (S.PvP.CamlockMaxDist or 800) then
				setCamlockActive(false, false); if syncCamlockUI then syncCamlockUI(false, false) end
			else
				local camPos, aimPos = camera.CFrame.Position, eHRP.Position + Vector3.new(0, 1.5, 0)
				if (aimPos - camPos).Magnitude > 0.5 then camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(camPos, aimPos), math.clamp(S.PvP.Smooth or 0.85, 0.05, 1)) end
			end
		end

		if S.PvP.DragonGunM1 then burstDragonGun() end

		local char = lp and lp.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			if S.PvP.AntiStun or S.PvP.UnbreakableSkills then
				if hum.PlatformStand then hum.PlatformStand = false end
				if hum.Sit then hum.Sit = false end
				hum.AutoRotate = true
			end
			if S.PvP.UnbreakableSkills and heldTool and heldTool.Parent == lp:FindFirstChildOfClass("Backpack") then pcall(function() hum:EquipTool(heldTool) end) end
			if S.PvP.UnbreakableSkills and next(heldKeys) ~= nil and now - lastSkillPulse >= 0.08 then
				lastSkillPulse = now
				for kc in pairs(heldKeys) do keyDown(kc) end
				activateToolNow()
			end
			if S.Move.SpeedOn then hum.WalkSpeed = S.Move.Speed end
			if S.Move.JumpOn then hum.UseJumpPower = true; hum.JumpPower = S.Move.Jump end
		end

		local root = getRoot(char)
		if S.Move.FlyOn and root and camera then
			if not flyBV or flyBV.Parent ~= root then
				clearFly()
				flyBV = Instance.new("BodyVelocity"); flyBV.Name = "MMHub_FlyBV"; flyBV.MaxForce = Vector3.new(1e6, 1e6, 1e6); flyBV.Parent = root
				flyBG = Instance.new("BodyGyro"); flyBG.Name = "MMHub_FlyBG"; flyBG.MaxTorque = Vector3.new(1e6, 1e6, 1e6); flyBG.P = 10000; flyBG.CFrame = camera.CFrame; flyBG.Parent = root
			else flyBG.CFrame = camera.CFrame end
			local mv = moveDir()
			local dir = (camera.CFrame.RightVector * mv.X) + (camera.CFrame.LookVector * (-mv.Z))
			flyBV.Velocity = dir.Magnitude > 0.01 and (dir.Unit * (S.Move.FlySpeed or 70)) or Vector3.zero
		else clearFly() end

		if now - lastSlowTick >= 0.12 then
			lastSlowTick = now
			if char then
				if S.Move.DashOn then
					local dLen = S.Move.DashLen or 30
					if char:GetAttribute("DashLength") ~= dLen then pcall(function() char:SetAttribute("DashLength", dLen); char:SetAttribute("DashLengthAir", dLen) end) end
				end
				if S.Move.Noclip or S.Move.FlyOn then
					for _, part in ipairs(char:GetDescendants()) do if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end end
				end
				if S.Move.AntiLava then
					for _, part in ipairs(char:GetDescendants()) do
						if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.Name ~= "Torso" and part.Name ~= "UpperTorso" and part.Name ~= "LowerTorso" and part.Name ~= "Head" then
							part.CanTouch = false
						end
					end
				end
			end
			if S.Move.WaterWalk and root then
				if not waterPart or not waterPart.Parent then
					waterPart = Instance.new("Part"); waterPart.Name = "MMHub_WaterWalk"; waterPart.Size = Vector3.new(40, 1, 40); waterPart.Anchored = true; waterPart.Transparency = 0.85; waterPart.CanCollide = true; waterPart.Parent = Workspace
				end
				waterPart.Position = Vector3.new(root.Position.X, -0.5, root.Position.Z)
			else clearWaterPart() end
		end
	end))

	on(UserInputService.JumpRequest:Connect(function()
		if S.Move.InfJump then local h = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid"); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end
	end))

	if lp then
		on(lp.Idled:Connect(function()
			if S.Move.AntiAFK and VirtualUser then pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.zero) end) end
		end))
	end

	applyTheme(S.Theme)
	if applyVisualMedia then applyVisualMedia() end
	if S.Visual.MuteMusic then applyMusicMute(true) end
	if S.Visual.NoShake then disableGameCameraShakeSetting(); suppressCameraShake() end
	refreshFloats()
	openTab("Home")
	maybeSave()
	toast(APP_TITLE, APP_VERSION .. " ready.", 1.5)
end)

if not okMain then
	showStartupError(mainErr)
end

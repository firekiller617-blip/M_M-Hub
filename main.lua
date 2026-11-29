-- M_M Hub v4.4 | Darling X Liquid Glass & Touch Polish + Working Wallpaper + Smooth Combat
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
local APP_VERSION = "v4.4"
local APP_AUTHOR = "M_M"
local DEFAULT_LOGO_ID = "rbxassetid://133155251609559"
local SAVE_FILE = "MMHub_Settings_v4_4.json"
local SAVE_GLOBAL_KEY = "_MMHub_Persistent_Save_v4_4"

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
	PvP = 380,
	Macro = 320,
	Mobility = 380,
	Visuals = 400,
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
local camera = Workspace.CurrentCamera

local function getGuiParent()
	local pg = nil
	if lp then
		pcall(function() pg = lp:FindFirstChildOfClass("PlayerGui") or lp:WaitForChild("PlayerGui", 4) end)
	end
	if pg then return pg end
	if type(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and h then return h end
	end
	return game:GetService("CoreGui")
end

local guiParent = getGuiParent()

pcall(function() RunService:UnbindFromRenderStep("MMHub_AntiShake") end)
pcall(function()
	for _, container in ipairs({ guiParent, lp and lp:FindFirstChildOfClass("PlayerGui") }) do
		if container then
			for _, child in ipairs(container:GetChildren()) do
				if child.Name:match("^MMHub_") or child.Name:match("^DarlingX_") then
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

-- ============================================================
-- 1. PERSISTENT SAVE SYSTEM
-- ============================================================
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
		Enabled = false,
		ShowButton = true,
		LockUI = false,
		Players = true,
		NPCs = true,
		LockPlayer = false,
		Priority = "Nearest",
		Mode = "360",
		Part = "HumanoidRootPart",
		Range = 1400,
		Predict = true,
		PredictFactor = 0.13,
		FOV = false,
		FOVRadius = 150,
		FOVOrigin = "Center",
		Tracer = false,
		BL_Z = false,
		BL_X = false,
		BL_C = false,
		BL_V = false,
		BL_F = false,
	},
	PvP = {
		Camlock = false,
		Smooth = 0.35,
		FastAttack = false,
		AttackDelay = 0.14,
		AutoBuso = false,
		AutoKen = false,
		AutoV3 = false,
		AutoV4 = false,
		AntiStun = false,
		UnbreakableSkills = false,
		Combo = false,
		ComboDelay = 0.25,
	},
	Macro = {
		Enabled = false,
		ShowButton = true,
		Slot = "Slot 1",
		Move = "Z",
		Steps = {
			{ slot = "Slot 1", move = "Z" },
			{ slot = "Slot 1", move = "X" },
		},
		Delay = 0.25,
		Loop = true,
		AutoEquip = true,
	},
	Move = {
		SpeedOn = false,
		Speed = 28,
		JumpOn = false,
		Jump = 50,
		FlyOn = false,
		FlySpeed = 65,
		InfJump = false,
		Noclip = false,
		WaterWalk = false,
		SoruDist = 20,
		AntiAFK = true,
	},
	Visual = {
		PlayerESP = false,
		NPCESP = false,
		ESPMode = "Tags",
		StatsHUD = true,
		CleanCam = false,
		NoShake = false,
		MuteMusic = false,
		FPSBoost = false,
		IconImage = "zankou_nte.jpg",
		WallpaperImage = "skirk_neko.jpg",
		WallpaperOpacity = 0.35,
	},
	UI = {
		MainPos = nil,
		AimPos = nil,
		MacroPos = nil,
		ReopenPos = nil,
		HudPos = nil,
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
			if type(dst[k]) ~= "table" then
				dst[k] = cloneTbl(v)
			else
				fillMissing(dst[k], v)
			end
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
	if rawData then fillMissing(cfg, rawData) end
	return cfg
end

local S = loadConfig()
S.PvP.AutoBuso = false
S.PvP.Camlock = false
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
	if S.AutoSave then saveConfigNow() end
end

-- ============================================================
-- 2. INPUT, BUSO, V3/V4, FAST ATTACK & UNBREAKABLE SKILLS
-- ============================================================
local KEYCODES = {
	Z = Enum.KeyCode.Z,
	X = Enum.KeyCode.X,
	C = Enum.KeyCode.C,
	V = Enum.KeyCode.V,
	F = Enum.KeyCode.F,
	T = Enum.KeyCode.T,
	Y = Enum.KeyCode.Y,
}

local heldKeys = {}
local heldTool = nil
local lastSkillPulse = 0
local lastAttackTick = 0
local busoWasActive = false

local function isBusoActive()
	local char = lp and lp.Character
	if not char then return false end
	if char:FindFirstChild("Buso") or char:FindFirstChild("BusoAura") or char:FindFirstChild("HasBuso") then
		return true
	end
	if char:GetAttribute("Buso") == true or char:GetAttribute("Haki") == true then
		return true
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	for _, part in ipairs(char:GetChildren()) do
		if part:IsA("BasePart") and part ~= hrp then
			for _, child in ipairs(part:GetChildren()) do
				if child:IsA("Texture") or child:IsA("Decal") then
					if child.Name:lower():find("buso") or child.Name:lower():find("haki") then
						return true
					end
				end
			end
		end
	end
	return false
end

local function ensureBusoOn()
	if not S.PvP.AutoBuso then return end
	if isBusoActive() then
		busoWasActive = true
		return
	end
	local cf = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommF_")
	if cf then
		pcall(function() cf:InvokeServer("Buso") end)
		busoWasActive = true
	end
end

local function keyDown(kc)
	if not kc then return end
	if VirtualInputManager then
		pcall(function() VirtualInputManager:SendKeyEvent(true, kc, false, game) end)
	end
	if type(keypress) == "function" then
		pcall(keypress, kc)
	end
end

local function keyUp(kc)
	if not kc then return end
	if VirtualInputManager then
		pcall(function() VirtualInputManager:SendKeyEvent(false, kc, false, game) end)
	end
	if type(keyrelease) == "function" then
		pcall(keyrelease, kc)
	end
end

local function releaseAllHeld()
	for kc in pairs(heldKeys) do
		heldKeys[kc] = nil
		keyUp(kc)
	end
	heldTool = nil
end

local function getEquippedTool()
	local char = lp and lp.Character
	if not char then return nil end
	local tool = char:FindFirstChildOfClass("Tool")
	if tool then return tool end
	for _, child in ipairs(char:GetChildren()) do
		if child:IsA("Tool") then return child end
	end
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
		keyDown(kc)
		activateToolNow()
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
				keyDown(kc)
				activateToolNow()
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

local function fireGuiMatch(terms)
	if not guiParent then return false end
	for _, d in ipairs(guiParent:GetDescendants()) do
		if d:IsA("GuiButton") and d.Visible then
			local str = (d.Name .. " " .. tostring(d.Text)):lower()
			for _, term in ipairs(terms) do
				if str:find(term, 1, true) then
					local okFire = false
					if type(getconnections) == "function" then
						pcall(function()
							for _, ev in ipairs({ "Activated", "MouseButton1Click" }) do
								if d[ev] then
									for _, c in ipairs(getconnections(d[ev])) do
										if c.Function then
											task.spawn(c.Function)
											okFire = true
										end
									end
								end
							end
						end)
					end
					if okFire then return true end
				end
			end
		end
	end
	return false
end

local function activateV3()
	local commE = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommE")
	if commE then
		pcall(function() commE:FireServer("ActivateAbility") end)
	end
	if not fireGuiMatch({ "v3", "race ability", "ability" }) then
		keyDown(KEYCODES.T)
		task.delay(0.02, function() keyUp(KEYCODES.T) end)
	end
end

local function activateV4()
	local commE = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommE")
	if commE then
		pcall(function() commE:FireServer("Awaken", true) end)
		pcall(function() commE:FireServer("Awaken") end)
	end
	if not fireGuiMatch({ "v4", "awaken", "awakening" }) then
		keyDown(KEYCODES.Y)
		task.delay(0.02, function() keyUp(KEYCODES.Y) end)
	end
end

local function attackOnce()
	local now = os.clock()
	local minInterval = math.max((S.PvP.AttackDelay or 0.14) * 0.75, 0.06)
	if now - lastAttackTick < minInterval then return end

	local tool = getEquippedTool()
	if not tool then return end

	lastAttackTick = now
	local ok = pcall(function() tool:Activate() end)
	if not ok and VirtualInputManager then
		pcall(function()
			local vp = camera and camera.ViewportSize or Vector2.new(640, 360)
			VirtualInputManager:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, true, game, 0)
			task.delay(0.015, function()
				pcall(function()
					VirtualInputManager:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, false, game, 0)
				end)
			end)
		end)
	end
end

-- ============================================================
-- 3. TARGETING (NO __namecall HOOK, NO CAMERA FREEZE)
-- ============================================================
local function getRoot(model)
	if not model then return nil end
	return model:FindFirstChild("HumanoidRootPart")
		or model.PrimaryPart
		or model:FindFirstChild("UpperTorso")
		or model:FindFirstChild("Torso")
		or model:FindFirstChild("Head")
end

local function aliveHum(model)
	if not model or not model:IsA("Model") then return nil end
	local h = model:FindFirstChildOfClass("Humanoid")
	if h and h.Health > 0 and getRoot(model) then return h end
	return nil
end

local function enemyPlr(plr)
	if not plr or plr == lp then return false end
	if lp and lp.Team and plr.Team and lp.Team == plr.Team then return false end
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

local npcCache = {}
local lastNpcRefresh = 0
local npcFolder = Workspace:FindFirstChild("Enemies")

local function getNPCList()
	local now = os.clock()
	if now - lastNpcRefresh < 0.85 then return npcCache end
	lastNpcRefresh = now
	if not npcFolder then npcFolder = Workspace:FindFirstChild("Enemies") end
	table.clear(npcCache)
	local src = npcFolder or Workspace
	for _, item in ipairs(src:GetChildren()) do
		if item:IsA("Model") and (not lp or item ~= lp.Character) and not Players:GetPlayerFromCharacter(item) then
			if aliveHum(item) then
				table.insert(npcCache, item)
			end
		end
	end
	return npcCache
end

local cachedPing = 0
local lastPingTick = 0
local function getPing()
	local now = os.clock()
	if now - lastPingTick >= 2.5 then
		lastPingTick = now
		pcall(function()
			local v = Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
			if tonumber(v) then cachedPing = math.clamp(math.floor(v + 0.5), 0, 2500) end
		end)
	end
	return cachedPing
end

local lockedPlr = nil
local bestTargetModel = nil
local bestTargetPos = nil

local function isWithinMode(root, center)
	if not camera then return true end
	local sp, onScreen = camera:WorldToViewportPoint(root.Position)
	if S.Aim.Mode == "FOV" then
		if not onScreen or sp.Z <= 0 then return false end
		return (Vector2.new(sp.X, sp.Y) - center).Magnitude <= S.Aim.FOVRadius
	elseif S.Aim.Mode == "180" then
		if sp.Z <= 0 then return false end
		local look = camera.CFrame.LookVector
		local toTarget = (root.Position - camera.CFrame.Position).Unit
		return look:Dot(toTarget) >= -0.1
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
		local root = getRoot(model)
		local hum = aliveHum(model)
		if not root or not hum then return end

		local dist = (root.Position - origin).Magnitude
		if dist > S.Aim.Range then return end
		if not isWithinMode(root, center) then return end

		local score = dist
		if S.Aim.Priority == "Low HP" then
			score = hum.Health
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
		for _, plr in ipairs(Players:GetPlayers()) do
			if enemyPlr(plr) then check(plr.Character, plr) end
		end
	end
	if S.Aim.NPCs then
		for _, m in ipairs(getNPCList()) do
			check(m, nil)
		end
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

-- ============================================================
-- 4. CAMERA SHAKE & AUDIO HELPERS
-- ============================================================
local function disableGameCameraShakeSetting()
	if not guiParent then return end
	for _, d in ipairs(guiParent:GetDescendants()) do
		if d:IsA("GuiButton") then
			local n = d.Name:lower()
			local t = d:IsA("TextButton") and d.Text:lower() or ""
			if (n:find("shake") or t:find("camera shake")) and t:find("on") and not t:find("off") then
				if type(getconnections) == "function" then
					pcall(function()
						for _, ev in ipairs({ "Activated", "MouseButton1Click" }) do
							if d[ev] then
								for _, c in ipairs(getconnections(d[ev])) do
									if c.Function then task.spawn(c.Function) end
								end
							end
						end
					end)
				end
			end
		end
	end
end

local function suppressCameraShake()
	if not S.Visual.NoShake then return end
	local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	if hum and hum.CameraOffset ~= Vector3.zero then
		hum.CameraOffset = Vector3.zero
	end
end

local savedSoundVolumes = {}
local function applyMusicMute(muted)
	if muted then
		for _, s in ipairs(SoundService:GetDescendants()) do
			if s:IsA("Sound") then
				if savedSoundVolumes[s] == nil then
					savedSoundVolumes[s] = s.Volume
				end
				s.Volume = 0
			end
		end
	else
		for s, origVol in pairs(savedSoundVolumes) do
			if s and s.Parent then
				s.Volume = origVol
			end
			savedSoundVolumes[s] = nil
		end
	end
end

-- ============================================================
-- 5. DARLING X LIQUID GLASS UI, TOUCH TAP/SWIPE & WALLPAPER
-- ============================================================
local THEMES = {
	Purple  = Color3.fromRGB(138, 43, 226),
	Blue    = Color3.fromRGB(59, 130, 246),
	Pink    = Color3.fromRGB(236, 72, 153),
	Green   = Color3.fromRGB(16, 185, 129),
	Yellow  = Color3.fromRGB(234, 179, 8),
	Orange  = Color3.fromRGB(249, 115, 22),
	Red     = Color3.fromRGB(239, 68, 68),
	Cyan    = Color3.fromRGB(6, 182, 212),
	White   = Color3.fromRGB(255, 255, 255),
	Rainbow = Color3.fromRGB(138, 43, 226),
}
local THEME_LIST = { "Purple", "Blue", "Pink", "Green", "Yellow", "Orange", "Red", "Cyan", "White", "Rainbow" }

local Accent = THEMES[S.Theme] or THEMES.Purple
local isRainbow = (S.Theme == "Rainbow")
local strokes, texts, fills, toggles = {}, {}, {}, {}
local rebuildESP = nil
local applyVisualMedia = nil
local cancelActiveDrags = nil

on(GuiService.MenuOpened:Connect(function()
	if cancelActiveDrags then pcall(cancelActiveDrags) end
end))

on(UserInputService.TouchEnded:Connect(function()
	if cancelActiveDrags then pcall(cancelActiveDrags) end
end))

local function regStroke(s) table.insert(strokes, s); s.Color = Accent end
local function regText(t) table.insert(texts, t); t.TextColor3 = Accent end
local function regFill(f) table.insert(fills, f); f.BackgroundColor3 = Accent end

local function paintAccent()
	for i = #strokes, 1, -1 do
		if strokes[i].Parent then strokes[i].Color = Accent else table.remove(strokes, i) end
	end
	for i = #texts, 1, -1 do
		if texts[i].Parent then texts[i].TextColor3 = Accent else table.remove(texts, i) end
	end
	for i = #fills, 1, -1 do
		if fills[i].Parent then fills[i].BackgroundColor3 = Accent else table.remove(fills, i) end
	end
	for fr, onState in pairs(toggles) do
		if fr.Parent then
			fr.BackgroundColor3 = onState and Accent or Color3.fromRGB(34, 30, 48)
		else
			toggles[fr] = nil
		end
	end
	if rebuildESP then pcall(rebuildESP) end
end

local function applyTheme(name)
	if not THEMES[name] then return end
	S.Theme = name
	isRainbow = (name == "Rainbow")
	if not isRainbow then
		Accent = THEMES[name]
		paintAccent()
	end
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
ToastBox.Size = UDim2.new(0, 210, 0, 46)
ToastBox.Position = UDim2.new(1, -222, 1, -58)
ToastBox.BackgroundTransparency = 1
ToastBox.ZIndex = 200

local curToast, curToastJob
local function toast(title, msg, secs)
	secs = secs or 1.6
	if curToastJob then pcall(task.cancel, curToastJob); curToastJob = nil end
	if curToast and curToast.Parent then pcall(function() curToast:Destroy() end); curToast = nil end

	local f = Instance.new("Frame", ToastBox)
	f.Size = UDim2.new(1, 0, 0, 40)
	f.BackgroundColor3 = Color3.fromRGB(14, 12, 22)
	f.BackgroundTransparency = 0.18
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 9)
	local st = Instance.new("UIStroke", f); st.Thickness = 1; st.Transparency = 0.35; regStroke(st)

	local l1 = Instance.new("TextLabel", f)
	l1.Size = UDim2.new(1, -14, 0, 14); l1.Position = UDim2.new(0, 7, 0, 5)
	l1.BackgroundTransparency = 1; l1.Text = title; l1.Font = Enum.Font.GothamBold; l1.TextSize = 10
	l1.TextColor3 = Color3.fromRGB(255, 255, 255); l1.TextXAlignment = Enum.TextXAlignment.Left

	local l2 = Instance.new("TextLabel", f)
	l2.Size = UDim2.new(1, -14, 0, 12); l2.Position = UDim2.new(0, 7, 0, 20)
	l2.BackgroundTransparency = 1; l2.Text = msg; l2.Font = Enum.Font.Gotham; l2.TextSize = 8.5
	l2.TextColor3 = Color3.fromRGB(185, 180, 205); l2.TextXAlignment = Enum.TextXAlignment.Left

	curToast = f
	curToastJob = task.delay(secs, function()
		if f and f.Parent then
			pcall(function() f:Destroy() end)
			if curToast == f then curToast = nil end
		end
	end)
end

-- Tap-vs-swipe filter inspired by Darling X v3.3 for smooth scrolling & touch screens
local function bindClick(btn, fn)
	if not btn or not fn then return end
	pcall(function() btn.Active = true; btn.Selectable = true end)
	local last = 0
	local function run()
		if not Running then return end
		local now = os.clock()
		if now - last < 0.08 then return end
		last = now
		task.spawn(function()
			local ok, err = pcall(fn)
			if not ok then warn("[M_M Hub] " .. tostring(err)) end
		end)
	end

	local downPos, downTime = nil, 0
	on(btn.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			downPos = inp.Position
			downTime = os.clock()
		end
	end))
	on(btn.InputEnded:Connect(function(inp)
		if (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) and downPos then
			local moved = (inp.Position - downPos).Magnitude
			local dt = os.clock() - downTime
			downPos = nil
			if dt < 0.5 and moved < 16 then
				run()
			end
		end
	end))
end

local dragCancelers = {}
cancelActiveDrags = function()
	for _, fn in ipairs(dragCancelers) do
		pcall(fn)
	end
end

local function makeDrag(obj, onTap)
	if not obj then return end
	local drag, moved, pStart, oStart, lastStep = false, false, nil, nil, 0
	local endConn = nil

	local function finishDrag()
		if endConn then endConn:Disconnect(); endConn = nil end
		local wasDrag = drag and moved
		drag = false
		moved = false
		pStart = nil
		if wasDrag then
			maybeSave()
		elseif onTap then
			onTap()
		end
	end

	table.insert(dragCancelers, function()
		if endConn then endConn:Disconnect(); endConn = nil end
		drag = false
		moved = false
		pStart = nil
	end)

	on(obj.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			if endConn then endConn:Disconnect(); endConn = nil end
			pStart = inp.Position
			oStart = obj.Position
			moved = false
			drag = not S.Aim.LockUI
			endConn = inp.Changed:Connect(function()
				if inp.UserInputState == Enum.UserInputState.End then
					finishDrag()
				end
			end)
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
		if moved then
			obj.Position = UDim2.new(oStart.X.Scale, oStart.X.Offset + d.X, oStart.Y.Scale, oStart.Y.Offset + d.Y)
		end
	end))
end

local HudFrame = Instance.new("Frame", Gui)
HudFrame.Name = "MMHub_HUD"
HudFrame.Size = UDim2.new(0, 140, 0, 24)
HudFrame.Position = decodePos(S.UI.HudPos, UDim2.new(0.5, -70, 0, 8))
HudFrame.BackgroundColor3 = Color3.fromRGB(14, 12, 22)
HudFrame.BackgroundTransparency = 0.2
HudFrame.Visible = S.Visual.StatsHUD == true
HudFrame.ZIndex = 110
Instance.new("UICorner", HudFrame).CornerRadius = UDim.new(0, 8)
local hudSt = Instance.new("UIStroke", HudFrame); hudSt.Thickness = 1; hudSt.Transparency = 0.35; regStroke(hudSt)

local HudLabel = Instance.new("TextLabel", HudFrame)
HudLabel.Size = UDim2.new(1, -10, 1, 0); HudLabel.Position = UDim2.new(0, 5, 0, 0)
HudLabel.BackgroundTransparency = 1; HudLabel.Text = "FPS: -- | Ping: --ms"
HudLabel.Font = Enum.Font.GothamBold; HudLabel.TextSize = 9.5; HudLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
HudLabel.ZIndex = 111
makeDrag(HudFrame, nil)

local FovRing = Instance.new("Frame", Gui)
FovRing.AnchorPoint = Vector2.new(0.5, 0.5)
FovRing.BackgroundTransparency = 1
FovRing.Visible = false
FovRing.ZIndex = 20
Instance.new("UICorner", FovRing).CornerRadius = UDim.new(1, 0)
local fovSt = Instance.new("UIStroke", FovRing); fovSt.Thickness = 2; fovSt.Transparency = 0.2; regStroke(fovSt)

local TracerLine = Instance.new("Frame", Gui)
TracerLine.AnchorPoint = Vector2.new(0.5, 0.5)
TracerLine.Size = UDim2.new(0, 0, 0, 2)
TracerLine.BorderSizePixel = 0
TracerLine.Visible = false
TracerLine.ZIndex = 19
regFill(TracerLine)

local AimFloat = Instance.new("TextButton", Gui)
AimFloat.Name = "MMHub_AimFloat"
AimFloat.Size = UDim2.new(0, 82, 0, 30)
AimFloat.Position = decodePos(S.UI.AimPos, UDim2.new(1, -98, 0.34, 0))
AimFloat.BackgroundColor3 = Color3.fromRGB(16, 14, 24); AimFloat.BackgroundTransparency = 0.18
AimFloat.Text = "AIM: OFF"; AimFloat.Font = Enum.Font.GothamBold; AimFloat.TextSize = 10
AimFloat.TextColor3 = Color3.fromRGB(255, 255, 255); AimFloat.AutoButtonColor = false; AimFloat.ZIndex = 120
Instance.new("UICorner", AimFloat).CornerRadius = UDim.new(0, 8)
local aimFSt = Instance.new("UIStroke", AimFloat); aimFSt.Thickness = 1.2; regStroke(aimFSt)

local MacroFloat = Instance.new("TextButton", Gui)
MacroFloat.Name = "MMHub_MacroFloat"
MacroFloat.Size = UDim2.new(0, 82, 0, 30)
MacroFloat.Position = decodePos(S.UI.MacroPos, UDim2.new(1, -98, 0.42, 0))
MacroFloat.BackgroundColor3 = Color3.fromRGB(16, 14, 24); MacroFloat.BackgroundTransparency = 0.18
MacroFloat.Text = "MACRO: OFF"; MacroFloat.Font = Enum.Font.GothamBold; MacroFloat.TextSize = 9.5
MacroFloat.TextColor3 = Color3.fromRGB(255, 255, 255); MacroFloat.AutoButtonColor = false; MacroFloat.ZIndex = 120
Instance.new("UICorner", MacroFloat).CornerRadius = UDim.new(0, 8)
local macFSt = Instance.new("UIStroke", MacroFloat); macFSt.Thickness = 1.2; regStroke(macFSt)

local syncAimUI, syncMacroUI, syncHudUI, syncFlyUI, syncUnbreakUI, syncSaveUI
local syncSpeedUI, syncJumpUI, syncInfJumpUI, syncNoclipUI, syncWaterUI, syncAntiAfkUI
local syncCleanCamUI, syncNoShakeUI, syncMuteUI, syncFpsBoostUI, syncPlayerEspUI, syncNpcEspUI
local syncCamlockUI, syncFastAtkUI, syncBusoUI, syncKenUI, syncV3UI, syncV4UI, syncAntiStunUI, syncComboUI
local syncHomeWallChoice = nil

local function refreshFloats()
	AimFloat.Visible = S.Aim.ShowButton == true
	AimFloat.Text = S.Aim.Enabled and "AIM: ON" or "AIM: OFF"
	if syncAimUI then syncAimUI(S.Aim.Enabled, false) end

	MacroFloat.Visible = S.Macro.ShowButton == true
	MacroFloat.Text = S.Macro.Enabled and "MACRO: ON" or "MACRO: OFF"
	if syncMacroUI then syncMacroUI(S.Macro.Enabled, false) end

	HudFrame.Visible = S.Visual.StatsHUD == true
	if syncHudUI then syncHudUI(S.Visual.StatsHUD, false) end

	if syncFlyUI then syncFlyUI(S.Move.FlyOn, false) end
	if syncUnbreakUI then syncUnbreakUI(S.PvP.UnbreakableSkills, false) end
	if syncSaveUI then syncSaveUI(S.AutoSave, false) end
end

makeDrag(AimFloat, function()
	S.Aim.Enabled = not S.Aim.Enabled
	if not S.Aim.Enabled then bestTargetModel, bestTargetPos, lockedPlr = nil, nil, nil end
	maybeSave()
	refreshFloats()
	toast("Aimbot", S.Aim.Enabled and "ON" or "OFF", 1.1)
end)

makeDrag(MacroFloat, function()
	S.Macro.Enabled = not S.Macro.Enabled
	maybeSave()
	refreshFloats()
	toast("Macro", S.Macro.Enabled and "ON" or "OFF", 1.1)
end)

local Reopen = Instance.new("ImageButton", Gui)
Reopen.Size = UDim2.new(0, 44, 0, 44)
Reopen.Position = decodePos(S.UI.ReopenPos, UDim2.new(0, 14, 0.22, 0))
Reopen.BackgroundColor3 = Color3.fromRGB(10, 8, 16)
Reopen.Image = DEFAULT_LOGO_ID; Reopen.ScaleType = Enum.ScaleType.Crop
Reopen.AutoButtonColor = false; Reopen.Visible = false; Reopen.ZIndex = 100
Instance.new("UICorner", Reopen).CornerRadius = UDim.new(0, 10)
local reSt = Instance.new("UIStroke", Reopen); reSt.Thickness = 1.6; regStroke(reSt)

local ReopenBadge = Instance.new("TextLabel", Reopen)
ReopenBadge.Size = UDim2.new(1, 0, 1, 0)
ReopenBadge.BackgroundTransparency = 1
ReopenBadge.Font = Enum.Font.GothamBlack
ReopenBadge.TextSize = 15
ReopenBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
ReopenBadge.Text = ""
ReopenBadge.ZIndex = 101

local Main = Instance.new("Frame", Gui)
Main.Size = UDim2.new(0, 446, 0, 300)
Main.Position = decodePos(S.UI.MainPos, UDim2.new(0.5, -223, 0.5, -150))
Main.BackgroundColor3 = Color3.fromRGB(10, 8, 16)
Main.BackgroundTransparency = 0.14
Main.BorderSizePixel = 0; Main.ClipsDescendants = true; Main.Active = true
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 18)
local mainSt = Instance.new("UIStroke", Main); mainSt.Thickness = 1.2; mainSt.Transparency = 0.35; regStroke(mainSt)

-- Wallpaper layer: shows custom image if present on disk, or rich Liquid Glass preset gradient/tint when set
local Wallpaper = Instance.new("ImageLabel", Main)
Wallpaper.Name = "MMHub_Wallpaper"
Wallpaper.Size = UDim2.new(1, 0, 1, 0)
Wallpaper.Position = UDim2.new(0, 0, 0, 0)
Wallpaper.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Wallpaper.BackgroundTransparency = 1
Wallpaper.Image = ""
Wallpaper.ImageTransparency = 0
Wallpaper.ScaleType = Enum.ScaleType.Crop
Wallpaper.Visible = false
Wallpaper.ZIndex = 2

local WallpaperGrad = Instance.new("UIGradient", Wallpaper)
WallpaperGrad.Rotation = 35
WallpaperGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(54, 24, 84)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(18, 12, 34)),
})

captureUIPositions = function()
	S.UI.MainPos = encodePos(Main.Position)
	S.UI.AimPos = encodePos(AimFloat.Position)
	S.UI.MacroPos = encodePos(MacroFloat.Position)
	S.UI.ReopenPos = encodePos(Reopen.Position)
	S.UI.HudPos = encodePos(HudFrame.Position)
end

local scale = Instance.new("UIScale", Main)
do
	local vp = camera and camera.ViewportSize or Vector2.new(1280, 720)
	scale.Scale = math.clamp(math.min((vp.X - 24) / 446, (vp.Y - 24) / 300), 0.65, 1.0)
end

local Header = Instance.new("Frame", Main)
Header.Size = UDim2.new(1, 0, 0, 40); Header.BackgroundTransparency = 1; Header.ZIndex = 15

local Logo = Instance.new("ImageLabel", Header)
Logo.Size = UDim2.new(0, 24, 0, 24); Logo.Position = UDim2.new(0, 14, 0.5, -12)
Logo.BackgroundColor3 = Color3.fromRGB(22, 16, 38); Logo.Image = DEFAULT_LOGO_ID; Logo.ScaleType = Enum.ScaleType.Crop
Instance.new("UICorner", Logo).CornerRadius = UDim.new(0, 6)
local lgSt = Instance.new("UIStroke", Logo); lgSt.Thickness = 1; regStroke(lgSt)

local LogoBadge = Instance.new("TextLabel", Logo)
LogoBadge.Size = UDim2.new(1, 0, 1, 0)
LogoBadge.BackgroundTransparency = 1
LogoBadge.Font = Enum.Font.GothamBlack
LogoBadge.TextSize = 10
LogoBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
LogoBadge.Text = ""
LogoBadge.ZIndex = 16

applyVisualMedia = function()
	local iconKey = S.Visual.IconImage or "None"
	local iconPreset = MEDIA_PRESETS[iconKey] or MEDIA_PRESETS.None
	local customIcon = resolveLocalAsset(iconPreset)
	if customIcon then
		Logo.Image = customIcon
		Reopen.Image = customIcon
		Logo.ImageTransparency = 0
		Reopen.ImageTransparency = 0
		LogoBadge.Text = ""
		ReopenBadge.Text = ""
	elseif iconKey == "None" then
		Logo.Image = DEFAULT_LOGO_ID
		Reopen.Image = DEFAULT_LOGO_ID
		Logo.ImageTransparency = 0
		Reopen.ImageTransparency = 0
		LogoBadge.Text = ""
		ReopenBadge.Text = ""
	else
		Logo.Image = ""
		Reopen.Image = ""
		Logo.BackgroundColor3 = iconPreset.bg1
		Reopen.BackgroundColor3 = iconPreset.bg1
		LogoBadge.Text = iconPreset.badge
		ReopenBadge.Text = iconPreset.badge
	end

	local wallKey = S.Visual.WallpaperImage or "None"
	local wallPreset = MEDIA_PRESETS[wallKey] or MEDIA_PRESETS.None
	local customWall = resolveLocalAsset(wallPreset)
	local opacity = math.clamp(tonumber(S.Visual.WallpaperOpacity) or 0.35, 0.05, 0.9)
	-- WallpaperOpacity = desired visibility (0.35 => 0.65 ImageTransparency / BackgroundTransparency)
	local trans = math.clamp(1 - opacity, 0.1, 0.95)

	if wallKey == "None" then
		Wallpaper.Visible = false
		Wallpaper.Image = ""
		Wallpaper.ImageTransparency = 1
		Wallpaper.BackgroundTransparency = 1
	elseif customWall then
		Wallpaper.Visible = true
		Wallpaper.Image = customWall
		Wallpaper.BackgroundTransparency = 1
		Wallpaper.ImageTransparency = trans
	else
		Wallpaper.Visible = true
		Wallpaper.Image = ""
		Wallpaper.ImageTransparency = 1
		Wallpaper.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		Wallpaper.BackgroundTransparency = trans
		WallpaperGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, wallPreset.bg1),
			ColorSequenceKeypoint.new(1, wallPreset.bg2),
		})
	end
end

local TitleLbl = Instance.new("TextLabel", Header)
TitleLbl.Position = UDim2.new(0, 45, 0, 5); TitleLbl.Size = UDim2.new(0, 230, 0, 16)
TitleLbl.BackgroundTransparency = 1; TitleLbl.Text = APP_TITLE .. " • " .. APP_VERSION
TitleLbl.Font = Enum.Font.GothamBold; TitleLbl.TextSize = 13; TitleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left

local SubLbl = Instance.new("TextLabel", Header)
SubLbl.Position = UDim2.new(0, 45, 0, 21); SubLbl.Size = UDim2.new(0, 240, 0, 12)
SubLbl.BackgroundTransparency = 1; SubLbl.Text = "by " .. APP_AUTHOR .. " • Liquid Glass & Fast Combat"
SubLbl.Font = Enum.Font.GothamMedium; SubLbl.TextSize = 8.5; SubLbl.TextColor3 = Color3.fromRGB(190, 185, 210)
SubLbl.TextXAlignment = Enum.TextXAlignment.Left

local function hdrBtn(txt, xOff, col, fn)
	local b = Instance.new("TextButton", Header)
	b.Size = UDim2.new(0, 24, 0, 24); b.Position = UDim2.new(1, xOff, 0.5, -12)
	b.BackgroundColor3 = Color3.fromRGB(18, 15, 28); b.BackgroundTransparency = 0.45
	b.Text = txt; b.Font = Enum.Font.GothamBold; b.TextSize = 12; b.TextColor3 = col
	b.AutoButtonColor = false; b.ZIndex = 16
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
	local s = Instance.new("UIStroke", b); s.Color = col; s.Thickness = 1
	bindClick(b, fn)
	return b
end

hdrBtn("-", -58, Color3.fromRGB(255, 255, 255), function()
	Main.Visible = false; Reopen.Visible = true; maybeSave()
end)

hdrBtn("X", -28, Color3.fromRGB(255, 80, 80), function()
	Running = false
	releaseAllHeld()
	applyMusicMute(false)
	maybeSave()
	pcall(function() RunService:UnbindFromRenderStep("MMHub_AntiShake") end)
	for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
	pcall(function() Gui:Destroy() end)
end)

makeDrag(Reopen, function() Reopen.Visible = false; Main.Visible = true end)

local wDrag, wStart, wOrig, lastW, wEndConn = false, nil, nil, 0, nil
table.insert(dragCancelers, function()
	if wEndConn then wEndConn:Disconnect(); wEndConn = nil end
	wDrag = false
end)

on(Header.InputBegan:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
		if not S.Aim.LockUI then
			if wEndConn then wEndConn:Disconnect(); wEndConn = nil end
			wDrag, wStart, wOrig = true, inp.Position, Main.Position
			wEndConn = inp.Changed:Connect(function()
				if inp.UserInputState == Enum.UserInputState.End then
					if wEndConn then wEndConn:Disconnect(); wEndConn = nil end
					if wDrag then wDrag = false; maybeSave() end
				end
			end)
		end
	end
end))
on(UserInputService.InputChanged:Connect(function(inp)
	if not wDrag then return end
	if inp.UserInputType ~= Enum.UserInputType.MouseMovement and inp.UserInputType ~= Enum.UserInputType.Touch then return end
	local now = os.clock()
	if now - lastW < 0.016 then return end
	lastW = now
	local d = inp.Position - wStart
	Main.Position = UDim2.new(wOrig.X.Scale, wOrig.X.Offset + d.X, wOrig.Y.Scale, wOrig.Y.Offset + d.Y)
end))

local Dock = Instance.new("ScrollingFrame", Main)
Dock.Size = UDim2.new(0, 100, 1, -50); Dock.Position = UDim2.new(0, 8, 0, 42)
Dock.BackgroundColor3 = Color3.fromRGB(14, 12, 22); Dock.BackgroundTransparency = 0.55
Dock.BorderSizePixel = 0; Dock.ScrollBarThickness = 0; Dock.AutomaticCanvasSize = Enum.AutomaticSize.Y; Dock.CanvasSize = UDim2.new(0, 0, 260, 0)
Dock.ZIndex = 12
Instance.new("UICorner", Dock).CornerRadius = UDim.new(0, 12)
local dSt = Instance.new("UIStroke", Dock); dSt.Thickness = 1; dSt.Transparency = 0.45; regStroke(dSt)
local dPad = Instance.new("UIPadding", Dock)
dPad.PaddingTop = UDim.new(0, 5); dPad.PaddingBottom = UDim.new(0, 5); dPad.PaddingLeft = UDim.new(0, 4); dPad.PaddingRight = UDim.new(0, 4)
local dLay = Instance.new("UIListLayout", Dock); dLay.SortOrder = Enum.SortOrder.LayoutOrder; dLay.Padding = UDim.new(0, 4)

local Content = Instance.new("Frame", Main)
Content.Size = UDim2.new(1, -118, 1, -50); Content.Position = UDim2.new(0, 114, 0, 42)
Content.BackgroundTransparency = 1; Content.ZIndex = 10

local Pages, Navs, Resets = {}, {}, {}
local TABS = { "Home", "Aimbot", "PvP", "Macro", "Mobility", "Visuals", "Save", "Themes" }

local function openTab(name)
	for _, t in ipairs(TABS) do
		if Pages[t] then
			Pages[t].Visible = (t == name)
			if t == name then Pages[t].CanvasPosition = Vector2.new(0, 0) end
		end
		if Navs[t] then
			local act = (t == name)
			Navs[t].btn.BackgroundColor3 = act and Accent or Color3.fromRGB(22, 18, 34)
			Navs[t].btn.BackgroundTransparency = act and 0.72 or 0.55
			Navs[t].bar.BackgroundTransparency = act and 0 or 1
			Navs[t].lbl.TextColor3 = act and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(210, 205, 230)
		end
	end
end

for i, t in ipairs(TABS) do
	local p = Instance.new("ScrollingFrame", Content)
	p.Size = UDim2.new(1, 0, 1, 0); p.BackgroundTransparency = 1; p.ScrollBarThickness = 3
	p.ScrollBarImageColor3 = Accent; p.AutomaticCanvasSize = Enum.AutomaticSize.Y
	p.CanvasSize = UDim2.new(0, 0, 0, TAB_MIN_CANVAS[t] or 240)
	p.Visible = false; p.ZIndex = 11
	local pLay = Instance.new("UIListLayout", p); pLay.Padding = UDim.new(0, 6); pLay.SortOrder = Enum.SortOrder.LayoutOrder
	local pp = Instance.new("UIPadding", p); pp.PaddingRight = UDim.new(0, 4)
	Pages[t] = p

	local b = Instance.new("TextButton", Dock)
	b.LayoutOrder = i; b.Size = UDim2.new(1, 0, 0, 26)
	b.BackgroundColor3 = Color3.fromRGB(22, 18, 34); b.BackgroundTransparency = 0.55
	b.Text = ""; b.AutoButtonColor = false; b.ZIndex = 13
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)

	local bar = Instance.new("Frame", b)
	bar.Size = UDim2.new(0, 3, 0, 13); bar.Position = UDim2.new(0, 3, 0.5, -6.5)
	bar.BackgroundColor3 = Accent; bar.BackgroundTransparency = 1; bar.ZIndex = 14
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0); regFill(bar)

	local l = Instance.new("TextLabel", b)
	l.Size = UDim2.new(1, -14, 1, 0); l.Position = UDim2.new(0, 12, 0, 0)
	l.BackgroundTransparency = 1; l.Text = t; l.Font = Enum.Font.GothamBold; l.TextSize = 10
	l.TextColor3 = Color3.fromRGB(210, 205, 230); l.TextXAlignment = Enum.TextXAlignment.Left; l.ZIndex = 14

	bindClick(b, function() openTab(t) end)
	Navs[t] = { btn = b, bar = bar, lbl = l }
end

local function card(page, head)
	local f = Instance.new("Frame", page)
	f.Size = UDim2.new(1, 0, 0, 0); f.AutomaticSize = Enum.AutomaticSize.Y
	f.BackgroundColor3 = Color3.fromRGB(16, 14, 24); f.BackgroundTransparency = 0.55; f.ZIndex = 12
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
	local s = Instance.new("UIStroke", f); s.Thickness = 0.9; s.Transparency = 0.6; regStroke(s)
	local pad = Instance.new("UIPadding", f)
	pad.PaddingTop = UDim.new(0, 7); pad.PaddingBottom = UDim.new(0, 7); pad.PaddingLeft = UDim.new(0, 8); pad.PaddingRight = UDim.new(0, 8)
	local lay = Instance.new("UIListLayout", f); lay.Padding = UDim.new(0, 5); lay.SortOrder = Enum.SortOrder.LayoutOrder
	if head then
		local hl = Instance.new("TextLabel", f)
		hl.Size = UDim2.new(1, 0, 0, 14); hl.BackgroundTransparency = 1; hl.Text = head
		hl.Font = Enum.Font.GothamBold; hl.TextSize = 9.5; hl.TextXAlignment = Enum.TextXAlignment.Left; regText(hl)
	end
	return f
end

local function btn(parent, txt, fn)
	local b = Instance.new("TextButton", parent)
	b.Size = UDim2.new(1, 0, 0, 27); b.BackgroundColor3 = Color3.fromRGB(26, 22, 38); b.BackgroundTransparency = 0.4
	b.Text = txt; b.Font = Enum.Font.GothamBold; b.TextSize = 9.5; b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.AutoButtonColor = false; b.ZIndex = 13
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
	local s = Instance.new("UIStroke", b); s.Thickness = 0.9; s.Transparency = 0.5; regStroke(s)
	bindClick(b, fn)
	return b
end

local function toggle(parent, title, desc, def, fn)
	local st = def == true
	local row = Instance.new("TextButton", parent)
	row.Size = UDim2.new(1, 0, 0, desc and 35 or 27)
	row.BackgroundColor3 = Color3.fromRGB(20, 17, 30); row.BackgroundTransparency = 0.55
	row.Text = ""; row.AutoButtonColor = false; row.ZIndex = 13
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local tl = Instance.new("TextLabel", row)
	tl.Size = UDim2.new(1, -52, 0, 14); tl.Position = UDim2.new(0, 8, 0, desc and 4 or 6)
	tl.BackgroundTransparency = 1; tl.Text = title; tl.Font = Enum.Font.GothamBold; tl.TextSize = 9.5
	tl.TextColor3 = Color3.fromRGB(255, 255, 255); tl.TextXAlignment = Enum.TextXAlignment.Left; tl.ZIndex = 14

	if desc then
		local dl = Instance.new("TextLabel", row)
		dl.Size = UDim2.new(1, -52, 0, 12); dl.Position = UDim2.new(0, 8, 0, 18)
		dl.BackgroundTransparency = 1; dl.Text = desc; dl.Font = Enum.Font.Gotham; dl.TextSize = 8
		dl.TextColor3 = Color3.fromRGB(155, 150, 175); dl.TextXAlignment = Enum.TextXAlignment.Left; dl.ZIndex = 14
	end

	local sw = Instance.new("Frame", row)
	sw.Size = UDim2.new(0, 34, 0, 18); sw.Position = UDim2.new(1, -42, 0.5, -9)
	sw.BackgroundColor3 = st and Accent or Color3.fromRGB(34, 30, 48); sw.ZIndex = 14
	Instance.new("UICorner", sw).CornerRadius = UDim.new(1, 0)
	toggles[sw] = st

	local kb = Instance.new("Frame", sw)
	kb.Size = UDim2.new(0, 12, 0, 12)
	kb.Position = st and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6)
	kb.BackgroundColor3 = Color3.fromRGB(255, 255, 255); kb.ZIndex = 15
	Instance.new("UICorner", kb).CornerRadius = UDim.new(1, 0)

	local function apply(v, fireCb)
		st = (v == true)
		toggles[sw] = st
		sw.BackgroundColor3 = st and Accent or Color3.fromRGB(34, 30, 48)
		kb.Position = st and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6)
		if fireCb and fn then pcall(fn, st) end
		if fireCb then maybeSave() end
	end

	table.insert(Resets, function() apply(def == true, false) end)
	bindClick(row, function() apply(not st, true) end)
	return row, apply
end

local function slider(parent, title, minV, maxV, defV, stepV, fn)
	local val = defV or minV
	stepV = stepV or 1
	local box = Instance.new("Frame", parent)
	box.Size = UDim2.new(1, 0, 0, 42); box.BackgroundColor3 = Color3.fromRGB(20, 17, 30); box.BackgroundTransparency = 0.55; box.ZIndex = 13
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)

	local l = Instance.new("TextLabel", box)
	l.Size = UDim2.new(1, -60, 0, 15); l.Position = UDim2.new(0, 8, 0, 4)
	l.BackgroundTransparency = 1; l.Text = title; l.Font = Enum.Font.GothamBold; l.TextSize = 9.5
	l.TextColor3 = Color3.fromRGB(240, 235, 255); l.TextXAlignment = Enum.TextXAlignment.Left; l.ZIndex = 14

	local vl = Instance.new("TextLabel", box)
	vl.Size = UDim2.new(0, 46, 0, 15); vl.Position = UDim2.new(1, -54, 0, 4)
	vl.BackgroundTransparency = 1; vl.Text = tostring(val); vl.Font = Enum.Font.GothamBold; vl.TextSize = 9
	vl.TextXAlignment = Enum.TextXAlignment.Right; vl.ZIndex = 14; regText(vl)

	local tr = Instance.new("TextButton", box)
	tr.Size = UDim2.new(1, -16, 0, 8); tr.Position = UDim2.new(0, 8, 0, 25)
	tr.BackgroundColor3 = Color3.fromRGB(32, 28, 46); tr.Text = ""; tr.AutoButtonColor = false; tr.ZIndex = 14
	Instance.new("UICorner", tr).CornerRadius = UDim.new(1, 0)

	local fl = Instance.new("Frame", tr)
	fl.Size = UDim2.new(math.clamp((val - minV) / (maxV - minV), 0, 1), 0, 1, 0); fl.ZIndex = 14
	Instance.new("UICorner", fl).CornerRadius = UDim.new(1, 0); regFill(fl)

	local function setV(raw, fireCb)
		local s = math.floor((math.clamp(raw, minV, maxV) / stepV) + 0.5) * stepV
		val = math.clamp(s, minV, maxV)
		fl.Size = UDim2.new((val - minV) / (maxV - minV), 0, 1, 0)
		vl.Text = tostring(val)
		if fireCb and fn then pcall(fn, val) end
		if fireCb then maybeSave() end
	end

	local sliding = false
	table.insert(dragCancelers, function() sliding = false end)

	on(tr.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			sliding = true
			if tr.AbsoluteSize.X > 0 then
				setV(minV + (maxV - minV) * math.clamp((inp.Position.X - tr.AbsolutePosition.X) / tr.AbsoluteSize.X, 0, 1), true)
			end
		end
	end))
	on(UserInputService.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then sliding = false end
	end))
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
	local row = Instance.new("TextButton", parent)
	row.Size = UDim2.new(1, 0, 0, 27); row.BackgroundColor3 = Color3.fromRGB(20, 17, 30); row.BackgroundTransparency = 0.55
	row.Text = ""; row.AutoButtonColor = false; row.ZIndex = 13
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local l = Instance.new("TextLabel", row)
	l.Size = UDim2.new(0.45, 0, 1, 0); l.Position = UDim2.new(0, 8, 0, 0)
	l.BackgroundTransparency = 1; l.Text = label; l.Font = Enum.Font.GothamBold; l.TextSize = 9.5
	l.TextColor3 = Color3.fromRGB(240, 235, 255); l.TextXAlignment = Enum.TextXAlignment.Left; l.ZIndex = 14

	local v = Instance.new("TextLabel", row)
	v.Size = UDim2.new(0.55, -12, 1, 0); v.Position = UDim2.new(0.45, 0, 0, 0)
	v.BackgroundTransparency = 1; v.Font = Enum.Font.GothamBold; v.TextSize = 9
	v.TextXAlignment = Enum.TextXAlignment.Right; v.ZIndex = 14; regText(v)

	local function fmtOpt(o)
		local p = MEDIA_PRESETS[o]
		return p and p.label or tostring(o)
	end
	v.Text = fmtOpt(opts[idx]) .. " ›"

	local function setI(ni, fireCb)
		idx = ((ni - 1) % #opts) + 1
		v.Text = fmtOpt(opts[idx]) .. " ›"
		if fireCb and fn then pcall(fn, opts[idx], idx) end
		if fireCb then maybeSave() end
	end

	table.insert(Resets, function() setI(defIdx or 1, false) end)
	bindClick(row, function() setI(idx + 1, true) end)
	return row, setI
end

local function idxOf(list, val)
	for i, v in ipairs(list) do if v == val then return i end end
	return 1
end

-- ============================================================
-- 6. TABS
-- ============================================================
do
	local c = card(Pages.Home, "Status")
	local pl = Instance.new("TextLabel", c)
	pl.Size = UDim2.new(1, 0, 0, 15); pl.BackgroundTransparency = 1; pl.TextXAlignment = Enum.TextXAlignment.Left
	pl.Font = Enum.Font.GothamBold; pl.TextSize = 10.5; pl.TextColor3 = Color3.fromRGB(255, 255, 255)
	pl.Text = (lp and lp.DisplayName or "Player") .. " (@" .. (lp and lp.Name or "user") .. ")"

	local hl = Instance.new("TextLabel", c)
	hl.Size = UDim2.new(1, 0, 0, 14); hl.BackgroundTransparency = 1; hl.TextXAlignment = Enum.TextXAlignment.Left
	hl.Font = Enum.Font.GothamBold; hl.TextSize = 9; hl.Text = "HP: --"; regText(hl)

	-- Quick Wallpaper Switcher (inspired by Darling X v2.2 Home quick controls)
	local cw = card(Pages.Home, "Quick Wallpaper")
	local _, homeWallSet = choice(cw, "Wallpaper", MEDIA_CHOICES, idxOf(MEDIA_CHOICES, S.Visual.WallpaperImage), function(v)
		S.Visual.WallpaperImage = v
		if applyVisualMedia then applyVisualMedia() end
	end)
	syncHomeWallChoice = homeWallSet

	local cs = card(Pages.Home, "Server")
	btn(cs, "Rejoin Server", function()
		maybeSave()
		pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp) end)
	end)
	btn(cs, "Server Hop", function()
		maybeSave()
		pcall(function() TeleportService:Teleport(game.PlaceId, lp) end)
	end)

	task.spawn(function()
		while Running do
			local h = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
			if h then hl.Text = string.format("HP: %d / %d", math.floor(h.Health), math.floor(h.MaxHealth)) end
			task.wait(0.75)
		end
	end)
end

do
	local c0 = card(Pages.Aimbot, "Aimbot")
	local _, aSync = toggle(c0, "Aimbot", "Target tracking, FOV & Tracer (no camera freeze)", S.Aim.Enabled, function(v)
		S.Aim.Enabled = v
		if not v then bestTargetModel, bestTargetPos, lockedPlr = nil, nil, nil end
		refreshFloats()
	end)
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

do
	local c1 = card(Pages.PvP, "Combat & Race")
	local _, cSync = toggle(c1, "Camlock", "Softly aim camera when toggled ON", S.PvP.Camlock, function(v) S.PvP.Camlock = v end)
	syncCamlockUI = cSync
	slider(c1, "Smoothness", 5, 100, math.floor((S.PvP.Smooth or 0.35) * 100 + 0.5), 5, function(v) S.PvP.Smooth = v / 100 end)
	local _, faSync = toggle(c1, "Fast Attack", "Auto-activate equipped tool", S.PvP.FastAttack, function(v) S.PvP.FastAttack = v end)
	syncFastAtkUI = faSync
	slider(c1, "Attack Delay (ms)", 80, 500, math.floor((S.PvP.AttackDelay or 0.14) * 1000 + 0.5), 10, function(v) S.PvP.AttackDelay = v / 1000 end)
	local _, bSync = toggle(c1, "Auto Buso", "Turns Buso ON only when inactive", S.PvP.AutoBuso, function(v)
		S.PvP.AutoBuso = v
		if v then
			busoWasActive = isBusoActive()
			ensureBusoOn()
		elseif busoWasActive and isBusoActive() then
			local cf = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommF_")
			if cf then pcall(function() cf:InvokeServer("Buso") end) end
			busoWasActive = false
		end
	end)
	syncBusoUI = bSync
	local _, kSync = toggle(c1, "Auto Ken", "Keep Observation active", S.PvP.AutoKen, function(v) S.PvP.AutoKen = v end)
	syncKenUI = kSync
	local _, v3Sync = toggle(c1, "Auto V3", "Auto-trigger Race V3", S.PvP.AutoV3, function(v) S.PvP.AutoV3 = v; if v then activateV3() end end)
	syncV3UI = v3Sync
	local _, v4Sync = toggle(c1, "Auto V4", "Auto-trigger Race V4", S.PvP.AutoV4, function(v) S.PvP.AutoV4 = v; if v then activateV4() end end)
	syncV4UI = v4Sync

	local c2 = card(Pages.PvP, "Skills & Combo")
	local _, asSync = toggle(c2, "Anti-Stun", "Clear stun/sit/platform states", S.PvP.AntiStun, function(v) S.PvP.AntiStun = v end)
	syncAntiStunUI = asSync
	local _, uSync = toggle(c2, "Unbreakable Skills", "Hold & keep active skills engaged until released", S.PvP.UnbreakableSkills, function(v)
		S.PvP.UnbreakableSkills = v
		if not v then releaseAllHeld() end
	end)
	syncUnbreakUI = uSync

	local _, cbSync = toggle(c2, "Auto Z-X-C", "Cycle Z, X, C skills", S.PvP.Combo, function(v) S.PvP.Combo = v end)
	syncComboUI = cbSync
	slider(c2, "Combo Delay (ms)", 120, 800, math.floor((S.PvP.ComboDelay or 0.25) * 1000 + 0.5), 20, function(v) S.PvP.ComboDelay = v / 1000 end)
	btn(c2, "Run Z-X-C Once", function()
		for _, k in ipairs({ "Z", "X", "C" }) do
			if not Running then break end
			triggerSkillKey(KEYCODES[k])
			task.wait(math.max(S.PvP.ComboDelay, 0.1))
		end
	end)

	task.spawn(function()
		local tBuso, tKen, tV3, tV4 = 0, 0, 0, 0
		while Running do
			local now = os.clock()
			local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				if S.PvP.AutoBuso == true and now - tBuso >= 6 then
					tBuso = now
					ensureBusoOn()
				end
				if S.PvP.AutoKen == true and now - tKen >= 6 then
					tKen = now
					local ce = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommE")
					if ce then pcall(function() ce:FireServer("Ken", true) end) end
				end
				if S.PvP.AutoV3 == true and now - tV3 >= 3.5 then tV3 = now; activateV3() end
				if S.PvP.AutoV4 == true and now - tV4 >= 4 then tV4 = now; activateV4() end
			end
			task.wait(0.45)
		end
	end)

	task.spawn(function()
		while Running do
			if S.PvP.FastAttack then
				attackOnce()
				task.wait(math.max(S.PvP.AttackDelay or 0.14, 0.08))
			else
				task.wait(0.2)
			end
		end
	end)

	task.spawn(function()
		local seq = { "Z", "X", "C" }
		local idx = 1
		while Running do
			if S.PvP.Combo then
				local k = seq[idx]
				idx = (idx % #seq) + 1
				if getEquippedTool() then
					triggerSkillKey(KEYCODES[k])
					task.wait(math.max(S.PvP.ComboDelay, 0.1))
				else
					task.wait(0.2)
				end
			else
				task.wait(0.25)
			end
		end
	end)
end

do
	local c1 = card(Pages.Macro, "Macro Builder")
	local _, mSync = toggle(c1, "Enable Macro", "Run custom steps", S.Macro.Enabled, function(v) S.Macro.Enabled = v; refreshFloats() end)
	syncMacroUI = mSync
	toggle(c1, "Show Macro Button", "Floating MACRO button", S.Macro.ShowButton, function(v) S.Macro.ShowButton = v; refreshFloats() end)

	local slots = { "Slot 1", "Slot 2", "Slot 3", "Slot 4", "Equipped" }
	choice(c1, "Slot", slots, idxOf(slots, S.Macro.Slot), function(v) S.Macro.Slot = v end)
	local moves = { "Z", "X", "C", "V", "F", "M1" }
	choice(c1, "Move", moves, idxOf(moves, S.Macro.Move), function(v) S.Macro.Move = v end)

	local sumLbl = Instance.new("TextLabel", c1)
	sumLbl.Size = UDim2.new(1, 0, 0, 24); sumLbl.BackgroundTransparency = 1; sumLbl.TextWrapped = true
	sumLbl.TextXAlignment = Enum.TextXAlignment.Left; sumLbl.Font = Enum.Font.Gotham; sumLbl.TextSize = 8.5
	sumLbl.TextColor3 = Color3.fromRGB(205, 200, 225)

	local function drawSteps()
		if type(S.Macro.Steps) ~= "table" or #S.Macro.Steps == 0 then
			sumLbl.Text = "Steps (0): Empty"
			return
		end
		local t = {}
		for _, s in ipairs(S.Macro.Steps) do table.insert(t, tostring(s.slot) .. ":" .. tostring(s.move)) end
		sumLbl.Text = string.format("Steps (%d): %s", #S.Macro.Steps, table.concat(t, " -> "))
	end
	drawSteps()

	btn(c1, "+ Add Step", function()
		if type(S.Macro.Steps) ~= "table" then S.Macro.Steps = {} end
		table.insert(S.Macro.Steps, { slot = S.Macro.Slot, move = S.Macro.Move })
		drawSteps(); maybeSave()
	end)
	btn(c1, "Undo Last", function()
		if type(S.Macro.Steps) == "table" and #S.Macro.Steps > 0 then
			table.remove(S.Macro.Steps); drawSteps(); maybeSave()
		end
	end)
	btn(c1, "Clear Steps", function()
		S.Macro.Steps = {}; drawSteps(); maybeSave()
	end)

	local c2 = card(Pages.Macro, "Playback")
	slider(c2, "Step Delay (ms)", 120, 900, math.floor((S.Macro.Delay or 0.25) * 1000 + 0.5), 20, function(v) S.Macro.Delay = v / 1000 end)
	toggle(c2, "Loop", "Repeat macro", S.Macro.Loop, function(v) S.Macro.Loop = v end)
	toggle(c2, "Auto-Equip", "Equip Slot 1 if unarmed", S.Macro.AutoEquip, function(v) S.Macro.AutoEquip = v end)

	local function getBackpackTools()
		local bp = lp and lp:FindFirstChildOfClass("Backpack")
		if not bp then return {} end
		local tools = {}
		for _, item in ipairs(bp:GetChildren()) do
			if item:IsA("Tool") then
				table.insert(tools, item)
			end
		end
		return tools
	end

	local function equipSlot(slotName)
		if not lp or not slotName or slotName == "Equipped" then return end
		local num = tonumber(slotName:match("Slot%s*(%d+)"))
		local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
		if not num or not hum then return end
		local tools = getBackpackTools()
		if tools[num] and tools[num].Parent ~= lp.Character then
			pcall(function() hum:EquipTool(tools[num]) end)
		end
	end

	local function runOnce()
		if type(S.Macro.Steps) ~= "table" or #S.Macro.Steps == 0 then return end
		if S.Macro.AutoEquip and not getEquippedTool() then
			equipSlot("Slot 1")
		end
		for _, stp in ipairs(S.Macro.Steps) do
			if not Running or not S.Macro.Enabled then break end
			equipSlot(stp.slot)
			if stp.move == "M1" then attackOnce() else triggerSkillKey(KEYCODES[stp.move]) end
			task.wait(math.max(S.Macro.Delay, 0.12))
		end
	end

	task.spawn(function()
		while Running do
			if S.Macro.Enabled then
				runOnce()
				if not S.Macro.Loop then
					S.Macro.Enabled = false; maybeSave(); refreshFloats()
				end
				task.wait(0.25)
			else
				task.wait(0.25)
			end
		end
	end)
end

local restoreCharacterCollide = nil
local restoreCharacterSpeed = nil
local restoreCharacterJump = nil

do
	local c = card(Pages.Mobility, "Movement")
	local _, spSync = toggle(c, "Custom WalkSpeed", nil, S.Move.SpeedOn, function(v)
		S.Move.SpeedOn = v
		if not v and restoreCharacterSpeed then restoreCharacterSpeed() end
	end)
	syncSpeedUI = spSync
	slider(c, "WalkSpeed", 16, 250, S.Move.Speed, 2, function(v) S.Move.Speed = v end)

	local _, jpSync = toggle(c, "Custom JumpPower", nil, S.Move.JumpOn, function(v)
		S.Move.JumpOn = v
		if not v and restoreCharacterJump then restoreCharacterJump() end
	end)
	syncJumpUI = jpSync
	slider(c, "JumpPower", 50, 300, S.Move.Jump, 5, function(v) S.Move.Jump = v end)

	local _, fSync = toggle(c, "Fly", "Fly with joystick / WASD", S.Move.FlyOn, function(v)
		S.Move.FlyOn = v
		if not v and restoreCharacterCollide then restoreCharacterCollide() end
	end)
	syncFlyUI = fSync
	slider(c, "Fly Speed", 15, 220, S.Move.FlySpeed, 5, function(v) S.Move.FlySpeed = v end)

	slider(c, "Soru Distance", 10, 80, S.Move.SoruDist, 5, function(v) S.Move.SoruDist = v end)
	btn(c, "Soru Forward", function()
		local r = getRoot(lp and lp.Character)
		if r then r.CFrame = r.CFrame + r.CFrame.LookVector * S.Move.SoruDist end
	end)

	local _, ijSync = toggle(c, "Infinite Jump", nil, S.Move.InfJump, function(v) S.Move.InfJump = v end)
	syncInfJumpUI = ijSync

	local _, ncSync = toggle(c, "Noclip", nil, S.Move.Noclip, function(v)
		S.Move.Noclip = v
		if not v and restoreCharacterCollide then restoreCharacterCollide() end
	end)
	syncNoclipUI = ncSync

	local _, wwSync = toggle(c, "Walk on Water", nil, S.Move.WaterWalk, function(v) S.Move.WaterWalk = v end)
	syncWaterUI = wwSync

	local _, afSync = toggle(c, "Anti-AFK", nil, S.Move.AntiAFK, function(v) S.Move.AntiAFK = v end)
	syncAntiAfkUI = afSync
end

do
	local espFolder = Instance.new("Folder", Gui)
	espFolder.Name = "MMHub_ESP"
	local espMap = {}

	local function dropEsp(m)
		local e = espMap[m]
		if not e then return end
		if e.bb then pcall(function() e.bb:Destroy() end) end
		if e.hl then pcall(function() e.hl:Destroy() end) end
		espMap[m] = nil
	end

	local function drawEsp(m, isPlr)
		local root = getRoot(m)
		local hum = aliveHum(m)
		if not root or not hum then dropEsp(m); return end

		local e = espMap[m]
		if not e then
			local bb = Instance.new("BillboardGui", espFolder)
			bb.Adornee = root; bb.Size = UDim2.new(0, 114, 0, 22); bb.StudsOffset = Vector3.new(0, 2.7, 0)
			bb.AlwaysOnTop = true; bb.MaxDistance = 1500

			local pill = Instance.new("Frame", bb)
			pill.Size = UDim2.new(1, 0, 0, 16); pill.BackgroundColor3 = Color3.fromRGB(12, 10, 18)
			pill.BackgroundTransparency = 0.25; pill.BorderSizePixel = 0
			Instance.new("UICorner", pill).CornerRadius = UDim.new(0, 5)
			local st = Instance.new("UIStroke", pill); st.Thickness = 1; st.Transparency = 0.35

			local tl = Instance.new("TextLabel", pill)
			tl.Size = UDim2.new(1, -6, 1, 0); tl.Position = UDim2.new(0, 3, 0, 0)
			tl.BackgroundTransparency = 1; tl.Font = Enum.Font.GothamBold; tl.TextSize = 8.5
			tl.TextColor3 = Color3.fromRGB(255, 255, 255); tl.TextTruncate = Enum.TextTruncate.AtEnd

			local barBg = Instance.new("Frame", bb)
			barBg.Size = UDim2.new(0.8, 0, 0, 3); barBg.Position = UDim2.new(0.1, 0, 0, 18)
			barBg.BackgroundColor3 = Color3.fromRGB(25, 22, 35); barBg.BorderSizePixel = 0
			Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

			local barFill = Instance.new("Frame", barBg)
			barFill.Size = UDim2.new(1, 0, 1, 0); barFill.BorderSizePixel = 0
			Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)

			local hl = Instance.new("Highlight", espFolder)
			hl.Adornee = m; hl.DepthMode = Enum.HighlightDepthMode.Occluded
			hl.FillTransparency = 0.94; hl.OutlineTransparency = 0.3

			e = { bb = bb, st = st, tl = tl, fill = barFill, hl = hl }
			espMap[m] = e
		end

		local col = isPlr and Accent or Color3.fromRGB(220, 195, 120)
		e.st.Color = col; e.fill.BackgroundColor3 = col
		e.hl.OutlineColor = col; e.hl.FillColor = col
		e.hl.Enabled = (S.Visual.ESPMode == "Tags + Box")

		local myR = getRoot(lp and lp.Character)
		local dist = myR and math.floor((root.Position - myR.Position).Magnitude) or 0
		e.fill.Size = UDim2.new(math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1), 0, 1, 0)
		e.tl.Text = string.format("%s • %dm", m.Name, dist)
	end

	rebuildESP = function()
		local want = {}
		if S.Visual.PlayerESP then
			for _, p in ipairs(Players:GetPlayers()) do
				if enemyPlr(p) and p.Character then want[p.Character] = true end
			end
		end
		if S.Visual.NPCESP then
			for _, m in ipairs(getNPCList()) do want[m] = true end
		end
		for m in pairs(espMap) do
			if not want[m] or not m.Parent then dropEsp(m) end
		end
		for m in pairs(want) do
			drawEsp(m, Players:GetPlayerFromCharacter(m) ~= nil)
		end
	end

	local cMedia = card(Pages.Visuals, "Icon & Wallpaper")
	choice(cMedia, "Script Icon", MEDIA_CHOICES, idxOf(MEDIA_CHOICES, S.Visual.IconImage), function(v)
		S.Visual.IconImage = v
		if applyVisualMedia then applyVisualMedia() end
	end)
	local _, visWallSet = choice(cMedia, "GUI Wallpaper", MEDIA_CHOICES, idxOf(MEDIA_CHOICES, S.Visual.WallpaperImage), function(v)
		S.Visual.WallpaperImage = v
		if applyVisualMedia then applyVisualMedia() end
		if syncHomeWallChoice then syncHomeWallChoice(idxOf(MEDIA_CHOICES, v), false) end
	end)
	if syncHomeWallChoice then
		local prevHomeSet = syncHomeWallChoice
		syncHomeWallChoice = function(ni, fireCb)
			prevHomeSet(ni, fireCb)
			visWallSet(ni, false)
		end
	end
	slider(cMedia, "Wallpaper Opacity %", 5, 90, math.floor((S.Visual.WallpaperOpacity or 0.35) * 100 + 0.5), 5, function(v)
		S.Visual.WallpaperOpacity = v / 100
		if applyVisualMedia then applyVisualMedia() end
	end)

	local c1 = card(Pages.Visuals, "Camera & Audio")
	local _, hSync = toggle(c1, "FPS & Ping HUD", nil, S.Visual.StatsHUD, function(v) S.Visual.StatsHUD = v; HudFrame.Visible = v end)
	syncHudUI = hSync
	local _, ccSync = toggle(c1, "Clean Camera", "Keep FOV steady when toggled ON", S.Visual.CleanCam, function(v) S.Visual.CleanCam = v end)
	syncCleanCamUI = ccSync
	local _, nsSync = toggle(c1, "Stop Camera Shake", "Turns off in-game shake & clears offset", S.Visual.NoShake, function(v)
		S.Visual.NoShake = v
		if v then
			disableGameCameraShakeSetting()
			suppressCameraShake()
		end
	end)
	syncNoShakeUI = nsSync
	local _, muSync = toggle(c1, "Mute Background Music", "Mute BGM/ambience sounds", S.Visual.MuteMusic, function(v)
		S.Visual.MuteMusic = v
		applyMusicMute(v)
	end)
	syncMuteUI = muSync
	local _, fbSync = toggle(c1, "FPS Boost (Light)", "Disable shadows & post effects", S.Visual.FPSBoost, function(v)
		S.Visual.FPSBoost = v
		if v then
			Lighting.GlobalShadows = false
			for _, e in ipairs(Lighting:GetChildren()) do
				if e:IsA("PostEffect") or e:IsA("Atmosphere") then e.Enabled = false end
			end
		end
	end)
	syncFpsBoostUI = fbSync

	local c2 = card(Pages.Visuals, "ESP")
	local eModes = { "Tags", "Tags + Box" }
	choice(c2, "ESP Style", eModes, idxOf(eModes, S.Visual.ESPMode), function(v) S.Visual.ESPMode = v; rebuildESP() end)
	local _, peSync = toggle(c2, "Player ESP", nil, S.Visual.PlayerESP, function(v) S.Visual.PlayerESP = v; rebuildESP() end)
	syncPlayerEspUI = peSync
	local _, neSync = toggle(c2, "NPC ESP", nil, S.Visual.NPCESP, function(v) S.Visual.NPCESP = v; rebuildESP() end)
	syncNpcEspUI = neSync

	task.spawn(function()
		while Running do
			if S.Visual.PlayerESP or S.Visual.NPCESP then
				pcall(rebuildESP)
			else
				for m in pairs(espMap) do dropEsp(m) end
			end
			if S.Visual.NoShake then suppressCameraShake() end
			if S.Visual.MuteMusic then applyMusicMute(true) end
			task.wait(0.45)
		end
	end)
end

local waterPart, flyBV = nil, nil
local function clearWaterPart()
	if waterPart and waterPart.Parent then
		pcall(function() waterPart:Destroy() end)
	end
	waterPart = nil
end

restoreCharacterCollide = function()
	local char = lp and lp.Character
	if not char then return end
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			part.CanCollide = true
		end
	end
end

restoreCharacterSpeed = function()
	local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = defaultWalkSpeed end
end

restoreCharacterJump = function()
	local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum.JumpPower = defaultJumpPower end
end

do
	local c = card(Pages.Save, "Persistence Across Updates")
	local _, sSync = toggle(c, "Auto-Save", "Save settings, macro & UI positions", S.AutoSave, function(v) S.AutoSave = v; if v then saveConfigNow() end end)
	syncSaveUI = sSync
	btn(c, "Save Now", function() saveConfigNow(); toast("Save", "Saved.", 1.1) end)
	btn(c, "Reset All", function()
		for k, v in pairs(DEFAULTS) do S[k] = cloneTbl(v) end
		S.PvP.AutoBuso = false
		S.PvP.Camlock = false
		lockedPlr = nil
		bestTargetModel, bestTargetPos = nil, nil
		releaseAllHeld()
		clearWaterPart()
		restoreCharacterCollide()
		restoreCharacterSpeed()
		restoreCharacterJump()
		applyMusicMute(false)

		Main.Position = UDim2.new(0.5, -223, 0.5, -150)
		AimFloat.Position = UDim2.new(1, -98, 0.34, 0)
		MacroFloat.Position = UDim2.new(1, -98, 0.42, 0)
		Reopen.Position = UDim2.new(0, 14, 0.22, 0)
		HudFrame.Position = UDim2.new(0.5, -70, 0, 8)
		for _, fn in ipairs(Resets) do pcall(fn) end
		applyTheme("Purple")
		if applyVisualMedia then applyVisualMedia() end
		if rebuildESP then pcall(rebuildESP) end
		saveConfigNow()
		refreshFloats()
		toast("Save", "Reset to defaults.", 1.2)
	end)
end

do
	local c = card(Pages.Themes, "Accent")
	local g = Instance.new("Frame", c)
	g.Size = UDim2.new(1, 0, 0, 56); g.BackgroundTransparency = 1
	local gl = Instance.new("UIGridLayout", g); gl.CellSize = UDim2.new(0, 60, 0, 25); gl.CellPadding = UDim2.new(0, 5, 0, 5)
	for _, name in ipairs(THEME_LIST) do
		local b = Instance.new("TextButton", g)
		b.BackgroundColor3 = THEMES[name]; b.Text = name
		b.TextColor3 = (name == "White") and Color3.fromRGB(0, 0, 0) or Color3.fromRGB(255, 255, 255)
		b.Font = Enum.Font.GothamBold; b.TextSize = 8; b.ZIndex = 13
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
		bindClick(b, function() applyTheme(name); maybeSave(); toast("Theme", name, 1) end)
	end
end

-- ============================================================
-- 7. FRAME LOOP
-- ============================================================
local ctrlMod = nil
if lp then
	pcall(function()
		local ps = lp:WaitForChild("PlayerScripts", 3)
		local pm = ps and ps:FindFirstChild("PlayerModule")
		if pm then ctrlMod = require(pm:FindFirstChild("ControlModule")) end
	end)
end

local function clearFly()
	if flyBV then pcall(function() flyBV:Destroy() end); flyBV = nil end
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
		fpsVal = math.floor(fpsFrames / (now - lastFpsT) + 0.5)
		fpsFrames = 0
		lastFpsT = now
		if S.Visual.StatsHUD then
			HudLabel.Text = string.format("FPS: %d | Ping: %dms", fpsVal, getPing())
		end
	end

	if S.Visual.NoShake then
		suppressCameraShake()
	end

	if S.Visual.CleanCam and camera and baseFOV > 0 and math.abs(camera.FieldOfView - baseFOV) > 0.2 then
		camera.FieldOfView = baseFOV
	end

	if S.Aim.FOV and camera then
		FovRing.Visible = true
		local d = S.Aim.FOVRadius * 2
		FovRing.Size = UDim2.new(0, d, 0, d)
		if S.Aim.FOVOrigin == "Mouse" then
			local m = UserInputService:GetMouseLocation()
			FovRing.Position = UDim2.new(0, m.X, 0, m.Y)
		else
			FovRing.Position = UDim2.new(0, camera.ViewportSize.X * 0.5, 0, camera.ViewportSize.Y * 0.5)
		end
	else
		FovRing.Visible = false
	end

	if S.Aim.Enabled then
		if now - lastTargetScan >= 0.045 then
			lastTargetScan = now
			bestTargetModel = pickTarget()
		end
		bestTargetPos = bestTargetModel and calcAimPos(bestTargetModel) or nil
	else
		bestTargetModel, bestTargetPos = nil, nil
	end

	if S.Aim.Tracer and bestTargetPos and camera then
		local mr = getRoot(lp and lp.Character)
		local sp, onS = camera:WorldToViewportPoint(bestTargetPos)
		local mp = mr and camera:WorldToViewportPoint(mr.Position)
		if onS and mp and sp.Z > 0 and mp.Z > 0 then
			local p1, p2 = Vector2.new(mp.X, mp.Y), Vector2.new(sp.X, sp.Y)
			local delta = p2 - p1
			if delta.Magnitude > 4 and delta.Magnitude < 2500 then
				TracerLine.Visible = true
				TracerLine.Size = UDim2.new(0, delta.Magnitude, 0, 2)
				TracerLine.Position = UDim2.new(0, (p1.X + p2.X) * 0.5, 0, (p1.Y + p2.Y) * 0.5)
				TracerLine.Rotation = math.deg(math.atan2(delta.Y, delta.X))
			else
				TracerLine.Visible = false
			end
		else
			TracerLine.Visible = false
		end
	else
		TracerLine.Visible = false
	end

	if S.PvP.Camlock and bestTargetPos and camera then
		camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(camera.CFrame.Position, bestTargetPos), math.clamp(S.PvP.Smooth, 0.05, 1))
	end

	local char = lp and lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		if S.PvP.AntiStun or S.PvP.UnbreakableSkills then
			if hum.PlatformStand then hum.PlatformStand = false end
			if hum.Sit then hum.Sit = false end
			hum.AutoRotate = true
		end
		if S.PvP.UnbreakableSkills and heldTool and heldTool.Parent == lp:FindFirstChildOfClass("Backpack") then
			pcall(function() hum:EquipTool(heldTool) end)
		end
		if S.PvP.UnbreakableSkills and next(heldKeys) ~= nil and now - lastSkillPulse >= 0.08 then
			lastSkillPulse = now
			for kc in pairs(heldKeys) do
				keyDown(kc)
			end
			activateToolNow()
		end
		if S.Move.SpeedOn then
			hum.WalkSpeed = S.Move.Speed
		end
		if S.Move.JumpOn then
			hum.UseJumpPower = true
			hum.JumpPower = S.Move.Jump
		end
	end

	local root = getRoot(char)
	if S.Move.FlyOn and root and camera then
		if not flyBV or flyBV.Parent ~= root then
			clearFly()
			flyBV = Instance.new("BodyVelocity")
			flyBV.MaxForce = Vector3.new(1e6, 1e6, 1e6)
			flyBV.Parent = root
		end
		local mv = moveDir()
		local dir = (camera.CFrame.RightVector * mv.X) + (camera.CFrame.LookVector * (-mv.Z))
		flyBV.Velocity = dir.Magnitude > 0.01 and (dir.Unit * S.Move.FlySpeed) or Vector3.zero
	else
		clearFly()
	end

	if now - lastSlowTick >= 0.1 then
		lastSlowTick = now
		if char and (S.Move.Noclip or S.Move.FlyOn) then
			for _, part in ipairs(char:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
			end
		end
		if S.Move.WaterWalk and root then
			if not waterPart or not waterPart.Parent then
				waterPart = Instance.new("Part")
				waterPart.Size = Vector3.new(22, 1, 22); waterPart.Anchored = true
				waterPart.Transparency = 0.85; waterPart.CanCollide = true; waterPart.Parent = Workspace
			end
			waterPart.Position = Vector3.new(root.Position.X, -0.5, root.Position.Z)
		else
			clearWaterPart()
		end
	end
end))

on(UserInputService.JumpRequest:Connect(function()
	if S.Move.InfJump then
		local h = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
		if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end))

if lp then
	on(lp.Idled:Connect(function()
		if S.Move.AntiAFK and VirtualUser then
			pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.zero) end)
		end
	end))
end

applyTheme(S.Theme)
if applyVisualMedia then applyVisualMedia() end
if S.Visual.MuteMusic then applyMusicMute(true) end
if S.Visual.NoShake then
	disableGameCameraShakeSetting()
	suppressCameraShake()
end
refreshFloats()
openTab("Home")
maybeSave()
toast(APP_TITLE, APP_VERSION .. " ready.", 1.5)

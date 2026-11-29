-- M_M Hub v2.9 | Fixed Aimbot, Camera Shake, Auto V3/V4, Unbreakable Skills, Clean ESP & Cross-Version Save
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
local VirtualInputManager = pcall(function() return game:GetService("VirtualInputManager") end) and game:GetService("VirtualInputManager") or nil
local VirtualUser = pcall(function() return game:GetService("VirtualUser") end) and game:GetService("VirtualUser") or nil

local APP_TITLE = "M_M Hub"
local APP_VERSION = "v2.9"
local APP_AUTHOR = "M_M"
local DEFAULT_LOGO_ID = "rbxassetid://133155251609559"
local SAVE_FILE_PATH = "MMHub_SaveData.json"

local lp = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local parentGui = nil
if lp then
	pcall(function() parentGui = lp:FindFirstChildOfClass("PlayerGui") or lp:WaitForChild("PlayerGui", 5) end)
end
if not parentGui then
	pcall(function() if gethui then parentGui = gethui() end end)
end

-- Clean previous instances
pcall(function()
	local target = parentGui or (lp and lp:FindFirstChild("PlayerGui"))
	if target then
		for _, old in ipairs(target:GetChildren()) do
			if old.Name:find("MMHub_") or old.Name:find("DarlingX_") then
				pcall(function() old:Destroy() end)
			end
		end
	end
	pcall(function() RunService:UnbindFromRenderStep("MMHub_CameraShakeOff") end)
end)

local IsScriptRunning = true
local ActiveConnections = {}
local function trackConn(conn)
	if conn then table.insert(ActiveConnections, conn) end
	return conn
end

local baseFOV = (camera and camera.FieldOfView) or 70
trackConn(Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	if Workspace.CurrentCamera then
		camera = Workspace.CurrentCamera
		if camera.FieldOfView > 0 and camera.FieldOfView <= 120 then
			baseFOV = camera.FieldOfView
		end
	end
end))

-- ============================================================
-- CROSS-VERSION SAVE SYSTEM
-- ============================================================
local function posToTable(udim)
	return {
		xs = udim.X.Scale,
		xo = udim.X.Offset,
		ys = udim.Y.Scale,
		yo = udim.Y.Offset,
	}
end

local function tableToPos(t, fallback)
	if type(t) == "table"
		and tonumber(t.xs) and tonumber(t.xo)
		and tonumber(t.ys) and tonumber(t.yo) then
		return UDim2.new(t.xs, t.xo, t.ys, t.yo)
	end
	return fallback
end

local DEFAULT_SETTINGS = {
	AutoSave = true,
	Aim = {
		Enabled = false,
		ShowAimButton = true,
		LockUIPositions = false,
		PlayerAim = true,
		NPCAim = true,
		LockPlayer = false,
		Priority = "Nearest",
		Mode = "360",
		TargetPart = "HumanoidRootPart",
		MaxRange = 1400,
		Prediction = true,
		PredictionAmount = 0.13,
		FOVEnabled = false,
		FOVRadius = 150,
		FOVMode = "Center",
		TracersEnabled = false,
	},
	PvP = {
		Camlock = false,
		CamlockSmoothness = 0.35,
		FastAttack = false,
		FastAttackDelay = 0.14,
		AutoBuso = false,
		AutoKen = false,
		AutoV3 = false,
		AutoV4 = false,
		AntiStun = false,
		UnbreakableSkills = false,
		BlacklistZ = false,
		BlacklistX = false,
		BlacklistC = false,
		BlacklistV = false,
		BlacklistF = false,
		ComboEnabled = false,
		ComboDelay = 0.25,
	},
	Macro = {
		Enabled = false,
		ShowMacroButton = true,
		SelectedSlot = "Slot 1",
		SelectedMove = "Z",
		Steps = {
			{ slot = "Slot 1", move = "Z" },
			{ slot = "Slot 1", move = "X" },
			{ slot = "Slot 2", move = "Z" },
			{ slot = "Slot 2", move = "X" },
		},
		StepDelay = 0.25,
		Loop = true,
		AutoEquipTool = true,
	},
	Mobility = {
		WalkSpeedEnabled = false,
		WalkSpeed = 28,
		JumpPowerEnabled = false,
		JumpPower = 50,
		FlyEnabled = false,
		FlySpeed = 65,
		InfJump = false,
		Noclip = false,
		WalkOnWater = false,
		SoruDistance = 20,
		AntiAFK = true,
	},
	Visuals = {
		Players = false,
		NPCs = false,
		ESPStyle = "Clean Tag",
		StatsHUD = true,
		CleanCamera = true,
		NoCameraShake = true,
		MuteMusic = false,
		FPSBoost = false,
	},
	Theme = "Purple",
	UI = {
		MainPos = nil,
		AimBtnPos = nil,
		MacroBtnPos = nil,
		ReopenBtnPos = nil,
		StatsHudPos = nil,
	},
}

local function deepCopy(tbl)
	if type(tbl) ~= "table" then return tbl end
	local out = {}
	for k, v in pairs(tbl) do
		out[k] = deepCopy(v)
	end
	return out
end

local function mergeDefaults(target, defaults)
	for k, v in pairs(defaults) do
		if type(v) == "table" then
			if type(target[k]) ~= "table" then
				target[k] = deepCopy(v)
			else
				mergeDefaults(target[k], v)
			end
		elseif target[k] == nil then
			target[k] = v
		end
	end
end

local function loadSavedSettings()
	local loaded = nil
	local candidates = {
		_G.MMHub_SavedSettings_v1,
		_G.MMHubSaveData,
		_G.MMHub and _G.MMHub.Settings,
		_G.DarlingX and _G.DarlingX.Settings,
	}
	for _, c in ipairs(candidates) do
		if type(c) == "table" then
			loaded = deepCopy(c)
			break
		end
	end

	if not loaded and type(isfile) == "function" and type(readfile) == "function" then
		local files = { SAVE_FILE_PATH, "MMHub_v28_Save.json" }
		for _, path in ipairs(files) do
			local ok, raw = pcall(function()
				if isfile(path) then return readfile(path) end
				return nil
			end)
			if ok and type(raw) == "string" and #raw > 2 then
				local decOk, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
				if decOk and type(decoded) == "table" then
					loaded = decoded
					break
				end
			end
		end
	end

	local merged = deepCopy(DEFAULT_SETTINGS)
	if loaded then
		mergeDefaults(merged, loaded)
	end
	return merged
end

_G.MMHub = {
	Settings = loadSavedSettings()
}
_G.DarlingX = _G.MMHub
_G.DarlingHub = _G.MMHub

local S = _G.MMHub.Settings
local CurrentTheme = S.Theme or "Purple"

local savePositionsHook = nil
local function writeSaveNow()
	if savePositionsHook then pcall(savePositionsHook) end
	S.Theme = CurrentTheme
	pcall(function()
		local snapshot = deepCopy(S)
		_G.MMHub_SavedSettings_v1 = snapshot
		_G.MMHubSaveData = deepCopy(snapshot)
		if type(writefile) == "function" then
			writefile(SAVE_FILE_PATH, HttpService:JSONEncode(snapshot))
		end
	end)
end

local function autoSaveIfEnabled()
	if S.AutoSave then
		writeSaveNow()
	end
end

-- ============================================================
-- ABILITIES, AUTO V3/V4 & UNBREAKABLE SKILLS
-- ============================================================
local KEY_MAP = {
	Z = Enum.KeyCode.Z,
	X = Enum.KeyCode.X,
	C = Enum.KeyCode.C,
	V = Enum.KeyCode.V,
	F = Enum.KeyCode.F,
}

local heldSkillKeys = {}
local heldEquippedTool = nil

local function sendKeyState(keyCode, down)
	if not VirtualInputManager or not keyCode then return end
	pcall(function()
		VirtualInputManager:SendKeyEvent(down == true, keyCode, false, game)
	end)
end

local function pressKey(keyCode)
	if not keyCode then return end
	if S.PvP.UnbreakableSkills then
		heldSkillKeys[keyCode] = true
		local char = lp and lp.Character
		local tool = char and char:FindFirstChildOfClass("Tool")
		if tool then heldEquippedTool = tool end
		sendKeyState(keyCode, true)
		return
	end
	sendKeyState(keyCode, true)
	task.delay(0.015, function()
		sendKeyState(keyCode, false)
	end)
end

local function releaseAllHeldSkills()
	for kc, _ in pairs(heldSkillKeys) do
		heldSkillKeys[kc] = nil
		sendKeyState(kc, false)
	end
	heldEquippedTool = nil
end

trackConn(UserInputService.InputBegan:Connect(function(input, gp)
	if gp or not IsScriptRunning or not S.PvP.UnbreakableSkills then return end
	if input.UserInputType == Enum.UserInputType.Keyboard then
		for _, kc in pairs(KEY_MAP) do
			if input.KeyCode == kc then
				heldSkillKeys[kc] = true
				local char = lp and lp.Character
				local tool = char and char:FindFirstChildOfClass("Tool")
				if tool then heldEquippedTool = tool end
				sendKeyState(kc, true)
			end
		end
	end
end))

trackConn(UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Keyboard and heldSkillKeys[input.KeyCode] then
		heldSkillKeys[input.KeyCode] = nil
		sendKeyState(input.KeyCode, false)
		if next(heldSkillKeys) == nil then
			heldEquippedTool = nil
		end
	end
end))

local function triggerGameGuiButtonByName(patterns)
	if not parentGui then return false end
	for _, gui in ipairs(parentGui:GetDescendants()) do
		if gui:IsA("GuiButton") and gui.Visible then
			local n = (gui.Name .. " " .. tostring(gui.Text)):lower()
			for _, pat in ipairs(patterns) do
				if n:find(pat, 1, true) then
					local triggered = false
					if type(getconnections) == "function" then
						pcall(function()
							for _, sig in ipairs({ "Activated", "MouseButton1Click" }) do
								if gui[sig] then
									for _, conn in ipairs(getconnections(gui[sig])) do
										if conn.Function then
											task.spawn(conn.Function)
											triggered = true
										end
									end
								end
							end
						end)
					end
					if triggered then return true end
				end
			end
		end
	end
	return false
end

local function silentAttackOnce()
	local char = lp and lp.Character
	if not char then return end
	local tool = char:FindFirstChildOfClass("Tool")
	if tool then
		pcall(function() tool:Activate() end)
	end
end

local function silentActivateV3()
	local usedGui = triggerGameGuiButtonByName({ "v3", "race ability", "ability" })
	local commE = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommE")
	if commE then
		pcall(function() commE:FireServer("ActivateAbility") end)
	end
	if not usedGui then
		sendKeyState(Enum.KeyCode.T, true)
		task.delay(0.015, function() sendKeyState(Enum.KeyCode.T, false) end)
	end
end

local function silentActivateV4()
	local usedGui = triggerGameGuiButtonByName({ "v4", "awaken", "awakening" })
	local commE = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommE")
	if commE then
		pcall(function() commE:FireServer("Awaken", true) end)
		pcall(function() commE:FireServer("Awaken") end)
	end
	if not usedGui then
		sendKeyState(Enum.KeyCode.Y, true)
		task.delay(0.015, function() sendKeyState(Enum.KeyCode.Y, false) end)
	end
end

local function isSkillBlacklistedForAimbot(skillKey)
	if skillKey == "Z" then return S.PvP.BlacklistZ == true end
	if skillKey == "X" then return S.PvP.BlacklistX == true end
	if skillKey == "C" then return S.PvP.BlacklistC == true end
	if skillKey == "V" then return S.PvP.BlacklistV == true end
	if skillKey == "F" then return S.PvP.BlacklistF == true end
	return false
end

local function isModelUsingBlacklistedSkill(model)
	if not model then return false end
	for _, k in ipairs({ "Z", "X", "C", "V", "F" }) do
		if isSkillBlacklistedForAimbot(k) then
			if model:GetAttribute("Skill" .. k) == true
				or model:GetAttribute("Using" .. k) == true
				or model:FindFirstChild("Skill" .. k) ~= nil
				or model:FindFirstChild(k .. "Active") ~= nil then
				return true
			end
		end
	end
	return false
end

local function ConnectButton(button, callback)
	if not button or not callback then return end
	pcall(function()
		button.Active = true
		button.Selectable = true
	end)

	local lastClick = 0
	local function fire()
		if not IsScriptRunning then return end
		local now = os.clock()
		if now - lastClick < 0.08 then return end
		lastClick = now
		task.spawn(function()
			local ok, err = pcall(callback)
			if not ok then
				warn("[M_M Hub] Callback error: " .. tostring(err))
			end
		end)
	end

	if button:IsA("GuiButton") then
		trackConn(button.Activated:Connect(fire))
	else
		local downPos, downTime = nil, 0
		trackConn(button.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				downPos = input.Position
				downTime = os.clock()
			end
		end))
		trackConn(button.InputEnded:Connect(function(input)
			if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and downPos then
				local dt = os.clock() - downTime
				local dist = (input.Position - downPos).Magnitude
				downPos = nil
				if dt < 0.45 and dist < 20 then
					fire()
				end
			end
		end))
	end
end

local function makeDraggable(guiObj, onTap)
	if not guiObj then return end
	local dragging = false
	local moved = false
	local dragStart = nil
	local startPos = nil
	local lastDragStep = 0

	trackConn(guiObj.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragStart = input.Position
			startPos = guiObj.Position
			moved = false
			dragging = not S.Aim.LockUIPositions

			local endConn
			endConn = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					if endConn then endConn:Disconnect() end
					local wasDragging = dragging and moved
					dragging = false
					if wasDragging then
						autoSaveIfEnabled()
					elseif onTap then
						onTap()
					end
				end
			end)
		end
	end))

	trackConn(UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local now = os.clock()
		if now - lastDragStep < 0.016 then return end
		lastDragStep = now

		local delta = input.Position - dragStart
		if delta.Magnitude > 6 then
			moved = true
		end
		if moved then
			guiObj.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end))
end

local function getBackpackTools()
	local list = {}
	if not lp then return list end
	local bp = lp:FindFirstChildOfClass("Backpack")
	if bp then
		for _, item in ipairs(bp:GetChildren()) do
			if item:IsA("Tool") then
				table.insert(list, item)
			end
		end
	end
	local char = lp.Character
	if char then
		for _, item in ipairs(char:GetChildren()) do
			if item:IsA("Tool") then
				local exists = false
				for _, t in ipairs(list) do
					if t == item then exists = true break end
				end
				if not exists then table.insert(list, item) end
			end
		end
	end
	return list
end

local function equipSlotFast(slotName)
	if not lp or not slotName or slotName == "Equipped" then return end
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not hum then return end

	local slotNum = tonumber(slotName:match("Slot%s*(%d+)"))
	if not slotNum then return end

	local tools = getBackpackTools()
	local targetTool = tools[slotNum]
	if targetTool and targetTool.Parent ~= char then
		pcall(function()
			hum:EquipTool(targetTool)
		end)
	end
end

local function executeMove(moveName)
	if not moveName then return end
	if moveName == "M1" then
		silentAttackOnce()
	else
		local kc = KEY_MAP[moveName]
		if kc then pressKey(kc) end
	end
end

-- ============================================================
-- SERVER REJOIN & SERVER HOP HELPERS
-- ============================================================
local function httpGetJson(url)
	local raw = nil
	if syn and type(syn.request) == "function" then
		local res = syn.request({ Url = url, Method = "GET" })
		if res and res.Body then raw = res.Body end
	elseif type(http_request) == "function" then
		local res = http_request({ Url = url, Method = "GET" })
		if res and res.Body then raw = res.Body end
	elseif type(request) == "function" then
		local res = request({ Url = url, Method = "GET" })
		if res and res.Body then raw = res.Body end
	elseif type(game.HttpGet) == "function" then
		raw = game:HttpGet(url)
	end
	if not raw then return nil end
	local ok, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
	return ok and decoded or nil
end

local Notify -- forward declaration

local function rejoinServer()
	if not lp then return end
	autoSaveIfEnabled()
	Notify("Server", "Rejoining current server...", 2)
	local ok, err = pcall(function()
		TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp)
	end)
	if not ok then
		pcall(function() TeleportService:Teleport(game.PlaceId, lp) end)
		warn("[M_M Hub] Rejoin fallback: " .. tostring(err))
	end
end

local function serverHop()
	if not lp then return end
	autoSaveIfEnabled()
	Notify("Server", "Searching for another server...", 2)
	local cursor = ""
	for _ = 1, 4 do
		local url = string.format(
			"https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100%s",
			game.PlaceId,
			cursor ~= "" and ("&cursor=" .. cursor) or ""
		)
		local data = httpGetJson(url)
		if data and type(data.data) == "table" then
			for _, srv in ipairs(data.data) do
				if type(srv.id) == "string"
					and srv.id ~= game.JobId
					and tonumber(srv.playing)
					and tonumber(srv.maxPlayers)
					and srv.playing < srv.maxPlayers then
					local ok = pcall(function()
						TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, lp)
					end)
					if ok then return end
				end
			end
			if data.nextPageCursor then
				cursor = tostring(data.nextPageCursor)
			else
				break
			end
		else
			break
		end
	end
	pcall(function() TeleportService:Teleport(game.PlaceId, lp) end)
end

-- ============================================================
-- CLEAN CAMERA, SHAKE STOPPER, MUSIC & FPS BOOST
-- ============================================================
local savedVolumes = {}
local fpsBoostApplied = false
local lastCleanCamApply = 0

local function applyCleanCamera()
	if not S.Visuals.CleanCamera then return end
	local now = os.clock()
	if now - lastCleanCamApply < 0.2 then return end
	lastCleanCamApply = now
	pcall(function()
		if camera and baseFOV > 0 then
			camera.FieldOfView = baseFOV
		end
		for _, inst in ipairs(Lighting:GetChildren()) do
			if inst:IsA("BlurEffect") or inst:IsA("DepthOfFieldEffect") then
				inst.Enabled = false
			end
		end
		if camera then
			for _, inst in ipairs(camera:GetChildren()) do
				if inst:IsA("BlurEffect") or inst:IsA("DepthOfFieldEffect") then
					inst.Enabled = false
				end
			end
		end
	end)
end

local function suppressCameraShake()
	if not S.Visuals.NoCameraShake then return end
	local char = lp and lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.CameraOffset.Magnitude > 0.0005 then
		hum.CameraOffset = Vector3.zero
	end
	if camera and not S.PvP.Camlock then
		local cf = camera.CFrame
		local _, _, roll = cf:ToEulerAnglesYXZ()
		if math.abs(roll) > 0.015 then
			local look = cf.LookVector
			camera.CFrame = CFrame.lookAt(cf.Position, cf.Position + look)
		end
	end
end

local function applyMuteMusic(mute)
	pcall(function()
		local containers = { SoundService, Workspace }
		for _, root in ipairs(containers) do
			for _, snd in ipairs(root:GetDescendants()) do
				if snd:IsA("Sound") then
					local n = snd.Name:lower()
					local isMusic = n:find("music") or n:find("bgm") or n:find("theme") or n:find("ambience") or n:find("ambient") or (snd.Parent == SoundService)
					if mute and isMusic then
						if savedVolumes[snd] == nil then
							savedVolumes[snd] = snd.Volume
						end
						snd.Volume = 0
					elseif (not mute) and savedVolumes[snd] ~= nil then
						snd.Volume = savedVolumes[snd]
						savedVolumes[snd] = nil
					end
				end
			end
		end
	end)
end

local function applyFPSBoost(enabled)
	if not enabled or fpsBoostApplied then return end
	fpsBoostApplied = true
	pcall(function()
		Lighting.GlobalShadows = false
		Lighting.FogEnd = 1e6
		for _, inst in ipairs(Lighting:GetChildren()) do
			if inst:IsA("PostEffect") or inst:IsA("Atmosphere") then
				inst.Enabled = false
			end
		end
		for _, obj in ipairs(Workspace:GetDescendants()) do
			if obj:IsA("BasePart") then
				obj.Material = Enum.Material.SmoothPlastic
				obj.Reflectance = 0
			elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
				obj.Enabled = false
			end
		end
	end)
end

-- ============================================================
-- THEME SYSTEM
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
local THEME_ORDER = { "Purple", "Blue", "Pink", "Green", "Yellow", "Orange", "Red", "Cyan", "White", "Rainbow" }

local CurrentAccent = THEMES[CurrentTheme] or THEMES.Purple
local RainbowMode = (CurrentTheme == "Rainbow")
local ThemeStrokes, ThemeTexts, ThemeFills, ActiveToggleFrames = {}, {}, {}, {}
local refreshESP = nil

local function registerStroke(s) table.insert(ThemeStrokes, s); s.Color = CurrentAccent end
local function registerText(t) table.insert(ThemeTexts, t); t.TextColor3 = CurrentAccent end
local function registerFill(f) table.insert(ThemeFills, f); f.BackgroundColor3 = CurrentAccent end

local function applyAccent()
	for i = #ThemeStrokes, 1, -1 do
		local s = ThemeStrokes[i]
		if s.Parent then s.Color = CurrentAccent else table.remove(ThemeStrokes, i) end
	end
	for i = #ThemeTexts, 1, -1 do
		local t = ThemeTexts[i]
		if t.Parent then t.TextColor3 = CurrentAccent else table.remove(ThemeTexts, i) end
	end
	for i = #ThemeFills, 1, -1 do
		local f = ThemeFills[i]
		if f.Parent then f.BackgroundColor3 = CurrentAccent else table.remove(ThemeFills, i) end
	end
	for frame, active in pairs(ActiveToggleFrames) do
		if frame.Parent then
			frame.BackgroundColor3 = active and CurrentAccent or Color3.fromRGB(34, 30, 48)
		else
			ActiveToggleFrames[frame] = nil
		end
	end
	if refreshESP then pcall(refreshESP) end
end

local function setTheme(name)
	if not THEMES[name] then return end
	CurrentTheme = name
	RainbowMode = (name == "Rainbow")
	if not RainbowMode then
		CurrentAccent = THEMES[name]
		applyAccent()
	end
end

local lastRainbowApply = 0
trackConn(RunService.Heartbeat:Connect(function()
	if not IsScriptRunning or not RainbowMode then return end
	local now = os.clock()
	if now - lastRainbowApply < 0.08 then return end
	lastRainbowApply = now
	CurrentAccent = Color3.fromHSV((now * 0.35) % 1, 0.85, 1)
	applyAccent()
end))

-- ============================================================
-- CACHED ENTITY & AIMBOT ENGINE
-- ============================================================
local function getRoot(char)
	if not char then return nil end
	return char:FindFirstChild("HumanoidRootPart")
		or char.PrimaryPart
		or char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("Torso")
		or char:FindFirstChild("Head")
end

local function isAliveHumanoid(model)
	if not model or not model:IsA("Model") then return false end
	local hum = model:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0 and getRoot(model) ~= nil
end

local function isEnemyPlayer(plr)
	if not plr or plr == lp then return false end
	if lp and lp.Team and plr.Team and lp.Team == plr.Team then return false end
	return plr.Character ~= nil and isAliveHumanoid(plr.Character)
end

local NPCModels = {}
local lastNPCScan = 0
local enemiesFolder = Workspace:FindFirstChild("Enemies")
local npcSearchRoot = enemiesFolder or Workspace

local function getNPCs()
	local now = os.clock()
	if (now - lastNPCScan) < 0.85 then
		return NPCModels
	end
	lastNPCScan = now
	table.clear(NPCModels)

	for _, child in ipairs(npcSearchRoot:GetChildren()) do
		if child:IsA("Model") and (not lp or child ~= lp.Character) and not Players:GetPlayerFromCharacter(child) then
			local hum = child:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 and getRoot(child) then
				table.insert(NPCModels, child)
			end
		end
	end
	return NPCModels
end

local cachedPing = 0
local lastPingRead = 0
local function getPingMs()
	local now = os.clock()
	if now - lastPingRead > 2.5 then
		lastPingRead = now
		pcall(function()
			local v = Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
			if tonumber(v) then
				cachedPing = math.clamp(v, 0, 2000)
			end
		end)
	end
	return math.floor(cachedPing + 0.5)
end

local LockedPlayer = nil

local function computeBestTarget()
	if not S.Aim.Enabled then
		return nil
	end
	if not S.Aim.PlayerAim and not S.Aim.NPCAim then
		return nil
	end

	local myChar = lp and lp.Character
	local myRoot = getRoot(myChar)
	local origin = (myRoot and myRoot.Position) or (camera and camera.CFrame.Position)
	if not origin then return nil end

	if S.Aim.LockPlayer and S.Aim.PlayerAim then
		if LockedPlayer and isEnemyPlayer(LockedPlayer) and not isModelUsingBlacklistedSkill(LockedPlayer.Character) then
			local tRoot = getRoot(LockedPlayer.Character)
			if tRoot and (tRoot.Position - origin).Magnitude <= S.Aim.MaxRange then
				return LockedPlayer.Character
			end
		end
		LockedPlayer = nil
	end

	local fovCenter = camera and Vector2.new(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5) or Vector2.new(500, 300)
	if S.Aim.FOVMode == "Mouse" then
		fovCenter = UserInputService:GetMouseLocation()
	end

	local bestModel = nil
	local bestScore = math.huge

	local function evaluateModel(model, plr)
		if isModelUsingBlacklistedSkill(model) then return end
		local root = getRoot(model)
		local hum = model:FindFirstChildOfClass("Humanoid")
		if not root or not hum or hum.Health <= 0 then return end

		local dist = (root.Position - origin).Magnitude
		if dist > S.Aim.MaxRange then return end

		if camera then
			local sp, onScreen = camera:WorldToViewportPoint(root.Position)
			if S.Aim.Mode == "FOV" then
				if not onScreen or sp.Z <= 0 then return end
				local screenDist = (Vector2.new(sp.X, sp.Y) - fovCenter).Magnitude
				if screenDist > S.Aim.FOVRadius then return end
			elseif S.Aim.Mode == "180" then
				if sp.Z <= 0 then return end
			end
		end

		local score = dist
		if S.Aim.Priority == "Low HP" then
			score = hum.Health
		elseif S.Aim.Priority == "Looking At Me" then
			local toMe = (origin - root.Position)
			if toMe.Magnitude > 0.01 then
				score = 1 - root.CFrame.LookVector:Dot(toMe.Unit)
			end
		end

		if score < bestScore then
			bestScore = score
			bestModel = model
			if plr and S.Aim.LockPlayer then
				LockedPlayer = plr
			end
		end
	end

	if S.Aim.PlayerAim then
		for _, plr in ipairs(Players:GetPlayers()) do
			if isEnemyPlayer(plr) then
				evaluateModel(plr.Character, plr)
			end
		end
	end

	if S.Aim.NPCAim then
		for _, model in ipairs(getNPCs()) do
			if isAliveHumanoid(model) then
				evaluateModel(model, nil)
			end
		end
	end

	return bestModel
end

local function getAimPosition(model)
	if not model then return nil end
	local part = model:FindFirstChild(S.Aim.TargetPart) or getRoot(model)
	if not part then return nil end

	local pos = part.Position
	if S.Aim.Prediction then
		local vel = part.AssemblyLinearVelocity or Vector3.zero
		local pingSec = math.clamp(cachedPing / 1000, 0, 0.25)
		local leadTime = math.clamp((S.Aim.PredictionAmount or 0.13) + (pingSec * 0.35), 0, 0.45)
		pos = pos + (vel * leadTime)
	end
	return pos
end

local CurrentTargetModel = nil
local CurrentTargetPos = nil

local function getAimOrigin()
	local myRoot = getRoot(lp and lp.Character)
	if myRoot then
		return myRoot.Position
	end
	return camera and camera.CFrame.Position or Vector3.zero
end

_G.MMHub.GetTarget = function()
	return CurrentTargetModel, CurrentTargetPos
end
_G.MMHub.GetAimPosition = function()
	return CurrentTargetPos
end
_G.MMHub.GetAimOrigin = function()
	return getAimOrigin()
end
_G.MMHub.GetAimCFrame = function()
	if not CurrentTargetPos then return nil end
	return CFrame.lookAt(getAimOrigin(), CurrentTargetPos)
end

local silentHookInstalled = false
local function ensureSilentHook()
	if silentHookInstalled then return true end
	if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then
		return false
	end

	local ok = pcall(function()
		local oldNamecall
		oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
			if not IsScriptRunning or not S.Aim.Enabled or not CurrentTargetPos then
				return oldNamecall(self, ...)
			end
			local method = getnamecallmethod()
			if self == Workspace and (method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList") then
				local args = { ... }
				if typeof(args[1]) == "Ray" then
					local orig = args[1].Origin
					local dir = (CurrentTargetPos - orig)
					if dir.Magnitude > 0.01 then
						args[1] = Ray.new(orig, dir.Unit * math.min(dir.Magnitude + 25, S.Aim.MaxRange))
						return oldNamecall(self, table.unpack(args))
					end
				end
			elseif self == Workspace and method == "Raycast" then
				local args = { ... }
				if typeof(args[1]) == "Vector3" then
					local orig = args[1]
					local dir = (CurrentTargetPos - orig)
					if dir.Magnitude > 0.01 then
						args[2] = dir.Unit * math.min(dir.Magnitude + 25, S.Aim.MaxRange)
						return oldNamecall(self, table.unpack(args))
					end
				end
			end
			return oldNamecall(self, ...)
		end)
	end)

	if ok then
		silentHookInstalled = true
	end
	return ok
end

-- ============================================================
-- GUI CONSTRUCTION
-- ============================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MMHub_UI"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 50
ScreenGui.IgnoreGuiInset = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = parentGui

local ToastHolder = Instance.new("Frame", ScreenGui)
ToastHolder.Size = UDim2.new(0, 210, 0, 52)
ToastHolder.Position = UDim2.new(1, -222, 1, -64)
ToastHolder.BackgroundTransparency = 1
ToastHolder.ZIndex = 200

local activeToast, activeToastTask
Notify = function(title, msg, dur)
	dur = dur or 1.8
	if activeToastTask then pcall(task.cancel, activeToastTask); activeToastTask = nil end
	if activeToast and activeToast.Parent then pcall(function() activeToast:Destroy() end); activeToast = nil end

	local f = Instance.new("Frame", ToastHolder)
	f.Size = UDim2.new(1, 0, 0, 42)
	f.BackgroundColor3 = Color3.fromRGB(14, 12, 22)
	f.BackgroundTransparency = 0.2
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
	local st = Instance.new("UIStroke", f); st.Thickness = 1; st.Transparency = 0.35; registerStroke(st)

	local t1 = Instance.new("TextLabel", f)
	t1.Size = UDim2.new(1, -16, 0, 15); t1.Position = UDim2.new(0, 8, 0, 5)
	t1.BackgroundTransparency = 1; t1.Text = title; t1.Font = Enum.Font.GothamBold; t1.TextSize = 10.5
	t1.TextColor3 = Color3.fromRGB(255, 255, 255); t1.TextXAlignment = Enum.TextXAlignment.Left

	local t2 = Instance.new("TextLabel", f)
	t2.Size = UDim2.new(1, -16, 0, 13); t2.Position = UDim2.new(0, 8, 0, 21)
	t2.BackgroundTransparency = 1; t2.Text = msg; t2.Font = Enum.Font.Gotham; t2.TextSize = 9
	t2.TextColor3 = Color3.fromRGB(185, 180, 205); t2.TextXAlignment = Enum.TextXAlignment.Left

	activeToast = f
	activeToastTask = task.delay(dur, function()
		if f and f.Parent then
			pcall(function() f:Destroy() end)
			if activeToast == f then activeToast = nil end
		end
	end)
end

-- Toggleable Draggable FPS & Ping Showcase HUD
local StatsHud = Instance.new("Frame", ScreenGui)
StatsHud.Name = "MMHub_StatsHUD"
StatsHud.Size = UDim2.new(0, 138, 0, 24)
StatsHud.Position = tableToPos(S.UI.StatsHudPos, UDim2.new(0.5, -69, 0, 8))
StatsHud.BackgroundColor3 = Color3.fromRGB(14, 12, 22)
StatsHud.BackgroundTransparency = 0.22
StatsHud.Active = true
StatsHud.ZIndex = 110
StatsHud.Visible = S.Visuals.StatsHUD == true
Instance.new("UICorner", StatsHud).CornerRadius = UDim.new(0, 8)
local statsStroke = Instance.new("UIStroke", StatsHud); statsStroke.Thickness = 1; statsStroke.Transparency = 0.35; registerStroke(statsStroke)

local StatsHudLbl = Instance.new("TextLabel", StatsHud)
StatsHudLbl.Size = UDim2.new(1, -12, 1, 0)
StatsHudLbl.Position = UDim2.new(0, 6, 0, 0)
StatsHudLbl.BackgroundTransparency = 1
StatsHudLbl.Text = "FPS: -- | Ping: --ms"
StatsHudLbl.Font = Enum.Font.GothamBold
StatsHudLbl.TextSize = 9.5
StatsHudLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
StatsHudLbl.ZIndex = 111

makeDraggable(StatsHud, nil)

-- FOV Circle & Clean Tracer Line
local FOVCircle = Instance.new("Frame", ScreenGui)
FOVCircle.AnchorPoint = Vector2.new(0.5, 0.5)
FOVCircle.BackgroundTransparency = 1
FOVCircle.Visible = false
FOVCircle.Active = false
FOVCircle.ZIndex = 20
Instance.new("UICorner", FOVCircle).CornerRadius = UDim.new(1, 0)
local fovStroke = Instance.new("UIStroke", FOVCircle); fovStroke.Thickness = 2; fovStroke.Transparency = 0.2; registerStroke(fovStroke)

local drawTracer = nil
if type(Drawing) == "table" and type(Drawing.new) == "function" then
	pcall(function()
		local line = Drawing.new("Line")
		line.Thickness = 2
		line.Visible = false
		drawTracer = line
	end)
end

local TracerFallback = Instance.new("Frame", ScreenGui)
TracerFallback.AnchorPoint = Vector2.new(0.5, 0.5)
TracerFallback.Size = UDim2.new(0, 0, 0, 2)
TracerFallback.BorderSizePixel = 0
TracerFallback.Visible = false
TracerFallback.Active = false
TracerFallback.ZIndex = 19
registerFill(TracerFallback)

local function setTracerVisible(vis, p1, p2)
	if drawTracer then
		if vis and p1 and p2 then
			drawTracer.From = p1
			drawTracer.To = p2
			drawTracer.Color = CurrentAccent
			drawTracer.Visible = true
		else
			drawTracer.Visible = false
		end
		TracerFallback.Visible = false
	else
		if vis and p1 and p2 then
			local delta = p2 - p1
			if delta.Magnitude > 4 and delta.Magnitude < 2500 then
				TracerFallback.Visible = true
				TracerFallback.Size = UDim2.new(0, delta.Magnitude, 0, 2)
				TracerFallback.Position = UDim2.new(0, (p1.X + p2.X) * 0.5, 0, (p1.Y + p2.Y) * 0.5)
				TracerFallback.Rotation = math.deg(math.atan2(delta.Y, delta.X))
			else
				TracerFallback.Visible = false
			end
		else
			TracerFallback.Visible = false
		end
	end
end

-- Floating Draggable Aimbot & Macro Buttons
local MobileAimBtn = Instance.new("TextButton", ScreenGui)
MobileAimBtn.Name = "MMHub_MobileAimBtn"
MobileAimBtn.Size = UDim2.new(0, 82, 0, 30)
MobileAimBtn.Position = tableToPos(S.UI.AimBtnPos, UDim2.new(1, -98, 0.34, 0))
MobileAimBtn.BackgroundColor3 = Color3.fromRGB(16, 14, 24)
MobileAimBtn.BackgroundTransparency = 0.2
MobileAimBtn.Text = "AIM: OFF"
MobileAimBtn.Font = Enum.Font.GothamBold
MobileAimBtn.TextSize = 10
MobileAimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MobileAimBtn.Active = true
MobileAimBtn.AutoButtonColor = false
MobileAimBtn.ZIndex = 120
Instance.new("UICorner", MobileAimBtn).CornerRadius = UDim.new(0, 8)
local mobAimStroke = Instance.new("UIStroke", MobileAimBtn); mobAimStroke.Thickness = 1.2; registerStroke(mobAimStroke)

local MobileMacroBtn = Instance.new("TextButton", ScreenGui)
MobileMacroBtn.Name = "MMHub_MobileMacroBtn"
MobileMacroBtn.Size = UDim2.new(0, 82, 0, 30)
MobileMacroBtn.Position = tableToPos(S.UI.MacroBtnPos, UDim2.new(1, -98, 0.42, 0))
MobileMacroBtn.BackgroundColor3 = Color3.fromRGB(16, 14, 24)
MobileMacroBtn.BackgroundTransparency = 0.2
MobileMacroBtn.Text = "MACRO: OFF"
MobileMacroBtn.Font = Enum.Font.GothamBold
MobileMacroBtn.TextSize = 9.5
MobileMacroBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MobileMacroBtn.Active = true
MobileMacroBtn.AutoButtonColor = false
MobileMacroBtn.ZIndex = 120
Instance.new("UICorner", MobileMacroBtn).CornerRadius = UDim.new(0, 8)
local mobMacroStroke = Instance.new("UIStroke", MobileMacroBtn); mobMacroStroke.Thickness = 1.2; registerStroke(mobMacroStroke)

local AimbotToggleSync = nil
local MacroToggleSync = nil
local StatsHudToggleSync = nil
local FlyToggleSync = nil
local UnbreakableToggleSync = nil
local AutoSaveToggleSync = nil

local function syncFloatingButtons()
	MobileAimBtn.Visible = S.Aim.ShowAimButton == true
	local aimActive = S.Aim.Enabled == true
	MobileAimBtn.Text = aimActive and "AIM: ON" or "AIM: OFF"
	MobileAimBtn.BackgroundColor3 = aimActive and Color3.fromRGB(24, 18, 38) or Color3.fromRGB(16, 14, 24)
	if AimbotToggleSync then AimbotToggleSync(aimActive, false) end

	MobileMacroBtn.Visible = S.Macro.ShowMacroButton == true
	local macroActive = S.Macro.Enabled == true
	MobileMacroBtn.Text = macroActive and "MACRO: ON" or "MACRO: OFF"
	MobileMacroBtn.BackgroundColor3 = macroActive and Color3.fromRGB(24, 18, 38) or Color3.fromRGB(16, 14, 24)
	if MacroToggleSync then MacroToggleSync(macroActive, false) end

	local hudActive = S.Visuals.StatsHUD == true
	StatsHud.Visible = hudActive
	if StatsHudToggleSync then StatsHudToggleSync(hudActive, false) end

	if FlyToggleSync then FlyToggleSync(S.Mobility.FlyEnabled == true, false) end
	if UnbreakableToggleSync then UnbreakableToggleSync(S.PvP.UnbreakableSkills == true, false) end
	if AutoSaveToggleSync then AutoSaveToggleSync(S.AutoSave == true, false) end
end

local function toggleAimbot()
	S.Aim.Enabled = not S.Aim.Enabled
	if S.Aim.Enabled then ensureSilentHook() end
	autoSaveIfEnabled()
	syncFloatingButtons()
	Notify("Aimbot", S.Aim.Enabled and "Aimbot enabled" or "Aimbot disabled", 1.2)
end

local function toggleMacro()
	S.Macro.Enabled = not S.Macro.Enabled
	autoSaveIfEnabled()
	syncFloatingButtons()
	Notify("Macro", S.Macro.Enabled and "Custom macro running" or "Macro stopped", 1.2)
end

makeDraggable(MobileAimBtn, toggleAimbot)
makeDraggable(MobileMacroBtn, toggleMacro)

-- Floating Draggable Reopen Button
local ReopenBtn = Instance.new("ImageButton", ScreenGui)
ReopenBtn.Size = UDim2.new(0, 44, 0, 44)
ReopenBtn.Position = tableToPos(S.UI.ReopenBtnPos, UDim2.new(0, 14, 0.22, 0))
ReopenBtn.BackgroundColor3 = Color3.fromRGB(10, 8, 16)
ReopenBtn.Image = DEFAULT_LOGO_ID
ReopenBtn.ScaleType = Enum.ScaleType.Crop
ReopenBtn.AutoButtonColor = false
ReopenBtn.Visible = false
ReopenBtn.ZIndex = 100
Instance.new("UICorner", ReopenBtn).CornerRadius = UDim.new(0, 10)
local rStroke = Instance.new("UIStroke", ReopenBtn); rStroke.Thickness = 1.6; registerStroke(rStroke)

-- Main Window
local Main = Instance.new("Frame", ScreenGui)
Main.Size = UDim2.new(0, 446, 0, 300)
Main.Position = tableToPos(S.UI.MainPos, UDim2.new(0.5, -223, 0.5, -150))
Main.BackgroundColor3 = Color3.fromRGB(10, 8, 16)
Main.BackgroundTransparency = 0.14
Main.BorderSizePixel = 0
Main.ClipsDescendants = true
Main.Active = true
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 18)
local mainStroke = Instance.new("UIStroke", Main); mainStroke.Thickness = 1.2; mainStroke.Transparency = 0.35; registerStroke(mainStroke)

savePositionsHook = function()
	S.UI.MainPos = posToTable(Main.Position)
	S.UI.AimBtnPos = posToTable(MobileAimBtn.Position)
	S.UI.MacroBtnPos = posToTable(MobileMacroBtn.Position)
	S.UI.ReopenBtnPos = posToTable(ReopenBtn.Position)
	S.UI.StatsHudPos = posToTable(StatsHud.Position)
end

local MainScale = Instance.new("UIScale", Main)
do
	local vp = camera and camera.ViewportSize or Vector2.new(1280, 720)
	MainScale.Scale = math.clamp(math.min((vp.X - 24) / 446, (vp.Y - 24) / 300), 0.65, 1.0)
end

-- Header
local Header = Instance.new("Frame", Main)
Header.Size = UDim2.new(1, 0, 0, 40)
Header.BackgroundTransparency = 1
Header.ZIndex = 15

local Logo = Instance.new("ImageLabel", Header)
Logo.Size = UDim2.new(0, 24, 0, 24); Logo.Position = UDim2.new(0, 14, 0.5, -12)
Logo.BackgroundColor3 = Color3.fromRGB(0, 0, 0); Logo.Image = DEFAULT_LOGO_ID; Logo.ScaleType = Enum.ScaleType.Crop
Instance.new("UICorner", Logo).CornerRadius = UDim.new(0, 6)
local lStroke = Instance.new("UIStroke", Logo); lStroke.Thickness = 1; registerStroke(lStroke)

local TitleLbl = Instance.new("TextLabel", Header)
TitleLbl.Position = UDim2.new(0, 45, 0, 5); TitleLbl.Size = UDim2.new(0, 220, 0, 16)
TitleLbl.BackgroundTransparency = 1; TitleLbl.Text = APP_TITLE .. " • " .. APP_VERSION
TitleLbl.Font = Enum.Font.GothamBold; TitleLbl.TextSize = 13; TitleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left

local SubLbl = Instance.new("TextLabel", Header)
SubLbl.Position = UDim2.new(0, 45, 0, 21); SubLbl.Size = UDim2.new(0, 240, 0, 12)
SubLbl.BackgroundTransparency = 1; SubLbl.Text = "by " .. APP_AUTHOR .. " • Fixed & Polished"
SubLbl.Font = Enum.Font.GothamMedium; SubLbl.TextSize = 8.5; SubLbl.TextColor3 = Color3.fromRGB(190, 185, 210)
SubLbl.TextXAlignment = Enum.TextXAlignment.Left

local function makeHdrBtn(txt, rightOffset, col, cb)
	local b = Instance.new("TextButton", Header)
	b.Size = UDim2.new(0, 24, 0, 24); b.Position = UDim2.new(1, rightOffset, 0.5, -12)
	b.BackgroundColor3 = Color3.fromRGB(18, 15, 28); b.BackgroundTransparency = 0.45
	b.Text = txt; b.Font = Enum.Font.GothamBold; b.TextSize = 12; b.TextColor3 = col
	b.AutoButtonColor = false; b.ZIndex = 16
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
	local s = Instance.new("UIStroke", b); s.Color = col; s.Thickness = 1
	ConnectButton(b, cb)
	return b
end

makeHdrBtn("-", -58, Color3.fromRGB(255, 255, 255), function()
	Main.Visible = false
	ReopenBtn.Visible = true
	autoSaveIfEnabled()
	Notify(APP_TITLE, "Minimized.")
end)

makeHdrBtn("X", -28, Color3.fromRGB(255, 80, 80), function()
	IsScriptRunning = false
	releaseAllHeldSkills()
	autoSaveIfEnabled()
	pcall(function() RunService:UnbindFromRenderStep("MMHub_CameraShakeOff") end)
	setTracerVisible(false)
	if drawTracer then pcall(function() drawTracer:Remove() end) end
	for _, c in ipairs(ActiveConnections) do pcall(function() c:Disconnect() end) end
	pcall(function() ScreenGui:Destroy() end)
end)

makeDraggable(ReopenBtn, function()
	ReopenBtn.Visible = false
	Main.Visible = true
end)

-- Dragging main window
local dragging, dragStart, startPos, lastWinDrag = false, nil, nil, 0
Header.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if not S.Aim.LockUIPositions then
			dragging = true; dragStart = input.Position; startPos = Main.Position
		end
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				if dragging then
					dragging = false
					autoSaveIfEnabled()
				end
			end
		end)
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if not dragging then return end
	if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
	local now = os.clock()
	if now - lastWinDrag < 0.016 then return end
	lastWinDrag = now
	local d = input.Position - dragStart
	Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
end)

-- Dock & Content Area
local Dock = Instance.new("ScrollingFrame", Main)
Dock.Size = UDim2.new(0, 100, 1, -50); Dock.Position = UDim2.new(0, 8, 0, 42)
Dock.BackgroundColor3 = Color3.fromRGB(14, 12, 22); Dock.BackgroundTransparency = 0.55
Dock.BorderSizePixel = 0; Dock.ScrollBarThickness = 0; Dock.AutomaticCanvasSize = Enum.AutomaticSize.Y; Dock.CanvasSize = UDim2.new(0, 0, 0, 0)
Dock.ZIndex = 12
Instance.new("UICorner", Dock).CornerRadius = UDim.new(0, 12)
local dStroke = Instance.new("UIStroke", Dock); dStroke.Thickness = 1; dStroke.Transparency = 0.45; registerStroke(dStroke)
local dPad = Instance.new("UIPadding", Dock); dPad.PaddingTop = UDim.new(0, 5); dPad.PaddingBottom = UDim.new(0, 5); dPad.PaddingLeft = UDim.new(0, 4); dPad.PaddingRight = UDim.new(0, 4)
local dList = Instance.new("UIListLayout", Dock); dList.SortOrder = Enum.SortOrder.LayoutOrder; dList.Padding = UDim.new(0, 4)

local Content = Instance.new("Frame", Main)
Content.Size = UDim2.new(1, -118, 1, -50); Content.Position = UDim2.new(0, 114, 0, 42)
Content.BackgroundTransparency = 1; Content.ZIndex = 10

-- ============================================================
-- UI BUILDER HELPERS
-- ============================================================
local Pages, DockItems = {}, {}
local ResetCallbacks = {}

local TABS = {
	{ id = "Home",     name = "Home" },
	{ id = "Aimbot",   name = "Aimbot" },
	{ id = "PvP",      name = "PvP" },
	{ id = "Macro",    name = "Macro" },
	{ id = "Mobility", name = "Mobility" },
	{ id = "Visuals",  name = "Visuals" },
	{ id = "Save",     name = "Save" },
	{ id = "Themes",   name = "Themes" },
}

local function selectTab(id)
	for _, t in ipairs(TABS) do
		local page = Pages[t.id]
		if page then
			page.Visible = (t.id == id)
			if t.id == id then page.CanvasPosition = Vector2.new(0, 0) end
		end
		local item = DockItems[t.id]
		if item then
			local active = (t.id == id)
			item.btn.BackgroundColor3 = active and CurrentAccent or Color3.fromRGB(22, 18, 34)
			item.btn.BackgroundTransparency = active and 0.72 or 0.55
			item.pill.BackgroundTransparency = active and 0 or 1
			item.lbl.TextColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(210, 205, 230)
		end
	end
end

for idx, t in ipairs(TABS) do
	local page = Instance.new("ScrollingFrame", Content)
	page.Size = UDim2.new(1, 0, 1, 0); page.BackgroundTransparency = 1
	page.ScrollBarThickness = 3; page.ScrollBarImageColor3 = CurrentAccent
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y; page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.Visible = false; page.ZIndex = 11
	local pList = Instance.new("UIListLayout", page); pList.SortOrder = Enum.SortOrder.LayoutOrder; pList.Padding = UDim.new(0, 6)
	local pPad = Instance.new("UIPadding", page); pPad.PaddingRight = UDim.new(0, 4)

	local btn = Instance.new("TextButton", Dock)
	btn.LayoutOrder = idx; btn.Size = UDim2.new(1, 0, 0, 26)
	btn.BackgroundColor3 = Color3.fromRGB(22, 18, 34); btn.BackgroundTransparency = 0.55
	btn.Text = ""; btn.AutoButtonColor = false; btn.ZIndex = 13
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

	local pill = Instance.new("Frame", btn)
	pill.Size = UDim2.new(0, 3, 0, 13); pill.Position = UDim2.new(0, 3, 0.5, -6.5)
	pill.BackgroundColor3 = CurrentAccent; pill.BackgroundTransparency = 1; pill.ZIndex = 14
	Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)
	registerFill(pill)

	local lbl = Instance.new("TextLabel", btn)
	lbl.Size = UDim2.new(1, -14, 1, 0); lbl.Position = UDim2.new(0, 12, 0, 0)
	lbl.BackgroundTransparency = 1; lbl.Text = t.name; lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 10
	lbl.TextColor3 = Color3.fromRGB(210, 205, 230); lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 14

	ConnectButton(btn, function() selectTab(t.id) end)
	Pages[t.id] = page
	DockItems[t.id] = { btn = btn, pill = pill, lbl = lbl }
end

local function createCard(page, titleText)
	local card = Instance.new("Frame", page)
	card.Size = UDim2.new(1, 0, 0, 0); card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundColor3 = Color3.fromRGB(16, 14, 24); card.BackgroundTransparency = 0.55; card.ZIndex = 12
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
	local s = Instance.new("UIStroke", card); s.Thickness = 0.9; s.Transparency = 0.6; registerStroke(s)
	local pad = Instance.new("UIPadding", card)
	pad.PaddingTop = UDim.new(0, 7); pad.PaddingBottom = UDim.new(0, 7); pad.PaddingLeft = UDim.new(0, 8); pad.PaddingRight = UDim.new(0, 8)
	Instance.new("UIListLayout", card).Padding = UDim.new(0, 5)

	if titleText then
		local h = Instance.new("TextLabel", card)
		h.Size = UDim2.new(1, 0, 0, 14); h.BackgroundTransparency = 1; h.Text = titleText
		h.Font = Enum.Font.GothamBold; h.TextSize = 9.5; h.TextXAlignment = Enum.TextXAlignment.Left; registerText(h)
	end
	return card
end

local function addButton(card, text, cb)
	local b = Instance.new("TextButton", card)
	b.Size = UDim2.new(1, 0, 0, 27); b.BackgroundColor3 = Color3.fromRGB(26, 22, 38); b.BackgroundTransparency = 0.4
	b.Text = text; b.Font = Enum.Font.GothamBold; b.TextSize = 9.5; b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.AutoButtonColor = false; b.ZIndex = 13
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
	local s = Instance.new("UIStroke", b); s.Thickness = 0.9; s.Transparency = 0.5; registerStroke(s)
	ConnectButton(b, cb)
	return b
end

local function addToggle(card, title, desc, default, cb)
	local state = default == true
	local row = Instance.new("TextButton", card)
	row.Size = UDim2.new(1, 0, 0, desc and 35 or 27)
	row.BackgroundColor3 = Color3.fromRGB(20, 17, 30); row.BackgroundTransparency = 0.55
	row.Text = ""; row.AutoButtonColor = false; row.ZIndex = 13
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local tLbl = Instance.new("TextLabel", row)
	tLbl.Size = UDim2.new(1, -52, 0, 14); tLbl.Position = UDim2.new(0, 8, 0, desc and 4 or 6)
	tLbl.BackgroundTransparency = 1; tLbl.Text = title; tLbl.Font = Enum.Font.GothamBold; tLbl.TextSize = 9.5
	tLbl.TextColor3 = Color3.fromRGB(255, 255, 255); tLbl.TextXAlignment = Enum.TextXAlignment.Left; tLbl.ZIndex = 14

	if desc then
		local dLbl = Instance.new("TextLabel", row)
		dLbl.Size = UDim2.new(1, -52, 0, 12); dLbl.Position = UDim2.new(0, 8, 0, 18)
		dLbl.BackgroundTransparency = 1; dLbl.Text = desc; dLbl.Font = Enum.Font.Gotham; dLbl.TextSize = 8
		dLbl.TextColor3 = Color3.fromRGB(155, 150, 175); dLbl.TextXAlignment = Enum.TextXAlignment.Left; dLbl.ZIndex = 14
	end

	local sw = Instance.new("Frame", row)
	sw.Size = UDim2.new(0, 34, 0, 18); sw.Position = UDim2.new(1, -42, 0.5, -9)
	sw.BackgroundColor3 = state and CurrentAccent or Color3.fromRGB(34, 30, 48); sw.ZIndex = 14
	Instance.new("UICorner", sw).CornerRadius = UDim.new(1, 0)
	ActiveToggleFrames[sw] = state

	local knob = Instance.new("Frame", sw)
	knob.Size = UDim2.new(0, 12, 0, 12)
	knob.Position = state and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255); knob.ZIndex = 15
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	local function apply(nextState, runCb)
		state = (nextState == true)
		ActiveToggleFrames[sw] = state
		sw.BackgroundColor3 = state and CurrentAccent or Color3.fromRGB(34, 30, 48)
		knob.Position = state and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6)
		if runCb and cb then pcall(cb, state) end
		if runCb then autoSaveIfEnabled() end
	end

	table.insert(ResetCallbacks, function() apply(default == true, false) end)
	ConnectButton(row, function() apply(not state, true) end)
	return row, apply
end

local function addSlider(card, title, minV, maxV, defaultV, stepV, cb)
	local val = defaultV or minV
	stepV = stepV or 1
	local box = Instance.new("Frame", card)
	box.Size = UDim2.new(1, 0, 0, 42); box.BackgroundColor3 = Color3.fromRGB(20, 17, 30); box.BackgroundTransparency = 0.55; box.ZIndex = 13
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)

	local lbl = Instance.new("TextLabel", box)
	lbl.Size = UDim2.new(1, -60, 0, 15); lbl.Position = UDim2.new(0, 8, 0, 4)
	lbl.BackgroundTransparency = 1; lbl.Text = title; lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 9.5
	lbl.TextColor3 = Color3.fromRGB(240, 235, 255); lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.ZIndex = 14

	local vLbl = Instance.new("TextLabel", box)
	vLbl.Size = UDim2.new(0, 46, 0, 15); vLbl.Position = UDim2.new(1, -54, 0, 4)
	vLbl.BackgroundTransparency = 1; vLbl.Text = tostring(val); vLbl.Font = Enum.Font.GothamBold; vLbl.TextSize = 9
	vLbl.TextXAlignment = Enum.TextXAlignment.Right; vLbl.ZIndex = 14; registerText(vLbl)

	local track = Instance.new("TextButton", box)
	track.Size = UDim2.new(1, -16, 0, 8); track.Position = UDim2.new(0, 8, 0, 25)
	track.BackgroundColor3 = Color3.fromRGB(32, 28, 46); track.Text = ""; track.AutoButtonColor = false; track.ZIndex = 14
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

	local fill = Instance.new("Frame", track)
	fill.Size = UDim2.new(math.clamp((val - minV) / (maxV - minV), 0, 1), 0, 1, 0)
	fill.ZIndex = 14; Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0); registerFill(fill)

	local function setVal(raw, runCb)
		local stepped = math.floor((math.clamp(raw, minV, maxV) / stepV) + 0.5) * stepV
		val = math.clamp(stepped, minV, maxV)
		fill.Size = UDim2.new((val - minV) / (maxV - minV), 0, 1, 0)
		vLbl.Text = tostring(val)
		if runCb and cb then pcall(cb, val) end
		if runCb then autoSaveIfEnabled() end
	end

	local draggingSlider = false
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			draggingSlider = true
			if track.AbsoluteSize.X > 0 then
				setVal(minV + (maxV - minV) * math.clamp((input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1), true)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			draggingSlider = false
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if draggingSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			if track.AbsoluteSize.X > 0 then
				setVal(minV + (maxV - minV) * math.clamp((input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1), true)
			end
		end
	end)

	table.insert(ResetCallbacks, function() setVal(defaultV or minV, false) end)
	return box, setVal
end

local function addChoice(card, label, options, defaultIdx, cb)
	local idx = defaultIdx or 1
	local row = Instance.new("TextButton", card)
	row.Size = UDim2.new(1, 0, 0, 27); row.BackgroundColor3 = Color3.fromRGB(20, 17, 30); row.BackgroundTransparency = 0.55
	row.Text = ""; row.AutoButtonColor = false; row.ZIndex = 13
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local l = Instance.new("TextLabel", row)
	l.Size = UDim2.new(0.48, 0, 1, 0); l.Position = UDim2.new(0, 8, 0, 0)
	l.BackgroundTransparency = 1; l.Text = label; l.Font = Enum.Font.GothamBold; l.TextSize = 9.5
	l.TextColor3 = Color3.fromRGB(240, 235, 255); l.TextXAlignment = Enum.TextXAlignment.Left; l.ZIndex = 14

	local v = Instance.new("TextLabel", row)
	v.Size = UDim2.new(0.52, -12, 1, 0); v.Position = UDim2.new(0.48, 0, 0, 0)
	v.BackgroundTransparency = 1; v.Text = tostring(options[idx]) .. " ›"; v.Font = Enum.Font.GothamBold; v.TextSize = 9
	v.TextXAlignment = Enum.TextXAlignment.Right; v.ZIndex = 14; registerText(v)

	local function setIdx(nextIdx, runCb)
		idx = ((nextIdx - 1) % #options) + 1
		v.Text = tostring(options[idx]) .. " ›"
		if runCb and cb then pcall(cb, options[idx], idx) end
		if runCb then autoSaveIfEnabled() end
	end

	table.insert(ResetCallbacks, function() setIdx(defaultIdx or 1, false) end)
	ConnectButton(row, function() setIdx(idx + 1, true) end)
	return row, setIdx
end

local function findOptionIndex(options, value)
	for i, opt in ipairs(options) do
		if opt == value then return i end
	end
	return 1
end

-- ============================================================
-- PAGES
-- ============================================================
-- HOME
do
	local c = createCard(Pages.Home, "Live Status")
	local pLbl = Instance.new("TextLabel", c)
	pLbl.Size = UDim2.new(1, 0, 0, 15); pLbl.BackgroundTransparency = 1; pLbl.TextXAlignment = Enum.TextXAlignment.Left
	pLbl.Font = Enum.Font.GothamBold; pLbl.TextSize = 10.5; pLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	pLbl.Text = (lp and lp.DisplayName or "Player") .. " (@" .. (lp and lp.Name or "user") .. ")"

	local hpLbl = Instance.new("TextLabel", c)
	hpLbl.Size = UDim2.new(1, 0, 0, 14); hpLbl.BackgroundTransparency = 1; hpLbl.TextXAlignment = Enum.TextXAlignment.Left
	hpLbl.Font = Enum.Font.GothamBold; hpLbl.TextSize = 9; hpLbl.Text = "HP: --"; registerText(hpLbl)

	local tgtLbl = Instance.new("TextLabel", c)
	tgtLbl.Size = UDim2.new(1, 0, 0, 14); tgtLbl.BackgroundTransparency = 1; tgtLbl.TextXAlignment = Enum.TextXAlignment.Left
	tgtLbl.Font = Enum.Font.Gotham; tgtLbl.TextSize = 9; tgtLbl.TextColor3 = Color3.fromRGB(190, 185, 210); tgtLbl.Text = "Target: None"

	local cSrv = createCard(Pages.Home, "Server Controls")
	addButton(cSrv, "Rejoin Server", rejoinServer)
	addButton(cSrv, "Server Hop", serverHop)
	addButton(cSrv, "Copy Server JobId", function()
		if setclipboard then setclipboard(tostring(game.JobId)); Notify("Server", "Copied JobId") end
	end)

	task.spawn(function()
		while IsScriptRunning do
			pcall(function()
				local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
				if hum then
					hpLbl.Text = string.format("HP: %d / %d", math.floor(hum.Health), math.floor(hum.MaxHealth))
				end
				tgtLbl.Text = CurrentTargetModel and ("Target: " .. CurrentTargetModel.Name) or "Target: None"
			end)
			task.wait(0.6)
		end
	end)
end

-- AIMBOT
do
	local c0 = createCard(Pages.Aimbot, "Aimbot & Floating Controls")
	local _, applyAimbotToggle = addToggle(c0, "Aimbot", "Smooth target redirection without lag", S.Aim.Enabled, function(s)
		S.Aim.Enabled = s
		if s then ensureSilentHook() end
		syncFloatingButtons()
	end)
	AimbotToggleSync = applyAimbotToggle

	addToggle(c0, "Show Aim Button", "Display floating AIM button on screen", S.Aim.ShowAimButton, function(s)
		S.Aim.ShowAimButton = s
		syncFloatingButtons()
	end)

	addToggle(c0, "Lock UI Positions", "Lock or unlock dragging on floating buttons", S.Aim.LockUIPositions, function(s)
		S.Aim.LockUIPositions = s
		Notify("UI Lock", s and "Floating buttons locked" or "Floating buttons unlocked", 1.2)
	end)

	local c1 = createCard(Pages.Aimbot, "Targeting & Prediction")
	addToggle(c1, "Player Aim", "Target enemy players", S.Aim.PlayerAim, function(s) S.Aim.PlayerAim = s end)
	addToggle(c1, "NPC Aim", "Target mobs and bosses", S.Aim.NPCAim, function(s) S.Aim.NPCAim = s end)
	addToggle(c1, "Lock Player", "Keep lock on current enemy player", S.Aim.LockPlayer, function(s)
		S.Aim.LockPlayer = s
		if not s then LockedPlayer = nil end
	end)
	local prioOpts = { "Nearest", "Low HP", "Looking At Me" }
	addChoice(c1, "Priority", prioOpts, findOptionIndex(prioOpts, S.Aim.Priority), function(v) S.Aim.Priority = v end)
	local modeOpts = { "360", "FOV", "180" }
	addChoice(c1, "Aim Mode", modeOpts, findOptionIndex(modeOpts, S.Aim.Mode), function(v) S.Aim.Mode = v end)
	local partOpts = { "HumanoidRootPart", "Head", "UpperTorso" }
	addChoice(c1, "Hitbox", partOpts, findOptionIndex(partOpts, S.Aim.TargetPart), function(v) S.Aim.TargetPart = v end)
	addSlider(c1, "Max Range", 100, 3000, S.Aim.MaxRange, 50, function(v) S.Aim.MaxRange = v end)
	addToggle(c1, "Velocity Prediction", "Lead moving targets using velocity & ping", S.Aim.Prediction, function(s) S.Aim.Prediction = s end)
	addSlider(c1, "Prediction Factor", 5, 30, math.floor((S.Aim.PredictionAmount or 0.13) * 100 + 0.5), 1, function(v) S.Aim.PredictionAmount = v / 100 end)

	local cBl = createCard(Pages.Aimbot, "Aimbot Skill Blacklist")
	addToggle(cBl, "Blacklist Z", "Skip aimbot on targets using Z skill", S.PvP.BlacklistZ, function(s) S.PvP.BlacklistZ = s end)
	addToggle(cBl, "Blacklist X", "Skip aimbot on targets using X skill", S.PvP.BlacklistX, function(s) S.PvP.BlacklistX = s end)
	addToggle(cBl, "Blacklist C", "Skip aimbot on targets using C skill", S.PvP.BlacklistC, function(s) S.PvP.BlacklistC = s end)
	addToggle(cBl, "Blacklist V", "Skip aimbot on targets using V skill", S.PvP.BlacklistV, function(s) S.PvP.BlacklistV = s end)
	addToggle(cBl, "Blacklist F", "Skip aimbot on targets using F skill", S.PvP.BlacklistF, function(s) S.PvP.BlacklistF = s end)

	local c2 = createCard(Pages.Aimbot, "FOV & Tracers")
	addToggle(c2, "Show FOV Circle", "Draw aim radius circle", S.Aim.FOVEnabled, function(s) S.Aim.FOVEnabled = s end)
	addSlider(c2, "FOV Radius", 30, 450, S.Aim.FOVRadius, 5, function(v) S.Aim.FOVRadius = v end)
	local fovOriginOpts = { "Center", "Mouse" }
	addChoice(c2, "FOV Origin", fovOriginOpts, findOptionIndex(fovOriginOpts, S.Aim.FOVMode), function(v) S.Aim.FOVMode = v end)
	addToggle(c2, "2D Target Tracer", "Draw line to active target", S.Aim.TracersEnabled, function(s)
		S.Aim.TracersEnabled = s
		if not s then setTracerVisible(false) end
	end)
end

-- PVP
do
	local c1 = createCard(Pages.PvP, "Combat & Race")
	addToggle(c1, "Camlock (Optional)", "Locks camera (off by default)", S.PvP.Camlock, function(s) S.PvP.Camlock = s end)
	addSlider(c1, "Camlock Smoothness", 5, 100, math.floor((S.PvP.CamlockSmoothness or 0.35) * 100 + 0.5), 5, function(v) S.PvP.CamlockSmoothness = v / 100 end)
	addToggle(c1, "Fast Attack", "Silent tool activation loop", S.PvP.FastAttack, function(s) S.PvP.FastAttack = s end)
	addSlider(c1, "Attack Delay (ms)", 80, 450, math.floor((S.PvP.FastAttackDelay or 0.14) * 1000 + 0.5), 10, function(v) S.PvP.FastAttackDelay = v / 1000 end)
	addToggle(c1, "Auto Buso Haki", "Keep Armament Haki active", S.PvP.AutoBuso, function(s) S.PvP.AutoBuso = s end)
	addToggle(c1, "Auto Observation", "Keep Ken/Observation active", S.PvP.AutoKen, function(s) S.PvP.AutoKen = s end)
	addToggle(c1, "Auto V3", "Activate Race V3 ability via remote/UI/key", S.PvP.AutoV3, function(s)
		S.PvP.AutoV3 = s
		if s then silentActivateV3() end
	end)
	addToggle(c1, "Auto V4", "Activate Race V4 awakening via remote/UI/key", S.PvP.AutoV4, function(s)
		S.PvP.AutoV4 = s
		if s then silentActivateV4() end
	end)

	local cProt = createCard(Pages.PvP, "Protection")
	addToggle(cProt, "Anti-Stun", "Prevents stun & keeps movement active", S.PvP.AntiStun, function(s) S.PvP.AntiStun = s end)
	local _, applyUnbreakable = addToggle(cProt, "Unbreakable Skills", "Hold skills until released; blocks stun cancel", S.PvP.UnbreakableSkills, function(s)
		S.PvP.UnbreakableSkills = s
		if not s then releaseAllHeldSkills() end
	end)
	UnbreakableToggleSync = applyUnbreakable

	local c2 = createCard(Pages.PvP, "Quick Combo (Z - X - C)")
	addToggle(c2, "Auto Z-X-C Combo", "Cycles Z, X, C skills", S.PvP.ComboEnabled, function(s) S.PvP.ComboEnabled = s end)
	addSlider(c2, "Skill Delay (ms)", 120, 800, math.floor((S.PvP.ComboDelay or 0.25) * 1000 + 0.5), 20, function(v) S.PvP.ComboDelay = v / 1000 end)
	addButton(c2, "Run Z-X-C Combo Once", function()
		for _, kName in ipairs({ "Z", "X", "C" }) do
			if not IsScriptRunning then break end
			pressKey(KEY_MAP[kName])
			task.wait(math.max(S.PvP.ComboDelay, 0.08))
		end
	end)

	task.spawn(function()
		local lastBuso, lastKen, lastV3, lastV4 = 0, 0, 0, 0
		while IsScriptRunning do
			pcall(function()
				local char = lp and lp.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if not char or not hum or hum.Health <= 0 then return end
				local now = os.clock()

				if S.PvP.AutoBuso and now - lastBuso >= 4.0 then
					lastBuso = now
					local commF = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommF_")
					if commF then pcall(function() commF:InvokeServer("Buso") end) end
				end

				if S.PvP.AutoKen and now - lastKen >= 4.5 then
					lastKen = now
					local commE = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommE")
					if commE then pcall(function() commE:FireServer("Ken", true) end) end
				end

				if S.PvP.AutoV3 and now - lastV3 >= 3.5 then
					lastV3 = now
					silentActivateV3()
				end

				if S.PvP.AutoV4 and now - lastV4 >= 4.0 then
					lastV4 = now
					silentActivateV4()
				end
			end)
			task.wait(0.45)
		end
	end)

	task.spawn(function()
		while IsScriptRunning do
			if S.PvP.FastAttack then
				silentAttackOnce()
				task.wait(math.max(S.PvP.FastAttackDelay, 0.08))
			else
				task.wait(0.25)
			end
		end
	end)

	task.spawn(function()
		local keys = { "Z", "X", "C" }
		local idx = 1
		while IsScriptRunning do
			if S.PvP.ComboEnabled then
				local char = lp and lp.Character
				local kName = keys[idx]
				idx = (idx % #keys) + 1
				if char and char:FindFirstChildOfClass("Tool") then
					pressKey(KEY_MAP[kName])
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

-- MACRO TAB
do
	local c1 = createCard(Pages.Macro, "Custom Macro Builder")
	local _, applyMacroToggle = addToggle(c1, "Enable Macro", "Run custom weapon & move steps", S.Macro.Enabled, function(s)
		S.Macro.Enabled = s
		syncFloatingButtons()
	end)
	MacroToggleSync = applyMacroToggle

	addToggle(c1, "Show Macro Button", "Display floating MACRO button on screen", S.Macro.ShowMacroButton, function(s)
		S.Macro.ShowMacroButton = s
		syncFloatingButtons()
	end)

	local slotOpts = { "Slot 1", "Slot 2", "Slot 3", "Slot 4", "Equipped" }
	addChoice(c1, "Weapon Slot", slotOpts, findOptionIndex(slotOpts, S.Macro.SelectedSlot), function(v)
		S.Macro.SelectedSlot = v
	end)

	local moveOpts = { "Z", "X", "C", "V", "F", "M1" }
	addChoice(c1, "Move Key", moveOpts, findOptionIndex(moveOpts, S.Macro.SelectedMove), function(v)
		S.Macro.SelectedMove = v
	end)

	local seqSummaryLbl = Instance.new("TextLabel", c1)
	seqSummaryLbl.Size = UDim2.new(1, 0, 0, 26); seqSummaryLbl.BackgroundTransparency = 1
	seqSummaryLbl.TextWrapped = true; seqSummaryLbl.TextXAlignment = Enum.TextXAlignment.Left
	seqSummaryLbl.Font = Enum.Font.Gotham; seqSummaryLbl.TextSize = 8.5; seqSummaryLbl.TextColor3 = Color3.fromRGB(205, 200, 225)

	local function refreshMacroSummary()
		if type(S.Macro.Steps) ~= "table" or #S.Macro.Steps == 0 then
			seqSummaryLbl.Text = "Steps (0): Empty"
			return
		end
		local parts = {}
		for _, st in ipairs(S.Macro.Steps) do
			table.insert(parts, tostring(st.slot) .. ":" .. tostring(st.move))
		end
		seqSummaryLbl.Text = string.format("Steps (%d): %s", #S.Macro.Steps, table.concat(parts, " -> "))
	end
	refreshMacroSummary()

	addButton(c1, "+ Add Step (Weapon + Move)", function()
		if type(S.Macro.Steps) ~= "table" then S.Macro.Steps = {} end
		table.insert(S.Macro.Steps, {
			slot = S.Macro.SelectedSlot or "Slot 1",
			move = S.Macro.SelectedMove or "Z",
		})
		refreshMacroSummary()
		autoSaveIfEnabled()
		Notify("Macro", "Added " .. tostring(S.Macro.SelectedSlot) .. " " .. tostring(S.Macro.SelectedMove), 1.1)
	end)

	addButton(c1, "Undo Last Step", function()
		if type(S.Macro.Steps) == "table" and #S.Macro.Steps > 0 then
			table.remove(S.Macro.Steps)
			refreshMacroSummary()
			autoSaveIfEnabled()
		end
	end)

	addButton(c1, "Clear All Steps", function()
		S.Macro.Steps = {}
		refreshMacroSummary()
		autoSaveIfEnabled()
	end)

	local c2 = createCard(Pages.Macro, "Macro Playback")
	addSlider(c2, "Step Delay (ms)", 100, 900, math.floor((S.Macro.StepDelay or 0.25) * 1000 + 0.5), 20, function(v)
		S.Macro.StepDelay = v / 1000
	end)
	addToggle(c2, "Loop Sequence", "Repeat custom macro continuously", S.Macro.Loop, function(s) S.Macro.Loop = s end)
	addToggle(c2, "Auto-Equip Tool", "Equip first tool if unarmed", S.Macro.AutoEquipTool, function(s) S.Macro.AutoEquipTool = s end)

	local function runCustomSequenceOnce()
		if type(S.Macro.Steps) ~= "table" or #S.Macro.Steps == 0 then return end
		if S.Macro.AutoEquipTool and lp and lp.Character and not lp.Character:FindFirstChildOfClass("Tool") then
			equipSlotFast("Slot 1")
		end
		for _, step in ipairs(S.Macro.Steps) do
			if not IsScriptRunning or not S.Macro.Enabled then break end
			equipSlotFast(step.slot)
			executeMove(step.move)
			task.wait(math.max(S.Macro.StepDelay, 0.1))
		end
	end

	addButton(c2, "Run Custom Macro Once", function()
		if type(S.Macro.Steps) ~= "table" or #S.Macro.Steps == 0 then return end
		for _, step in ipairs(S.Macro.Steps) do
			if not IsScriptRunning then break end
			equipSlotFast(step.slot)
			executeMove(step.move)
			task.wait(math.max(S.Macro.StepDelay, 0.1))
		end
	end)

	task.spawn(function()
		while IsScriptRunning do
			if S.Macro.Enabled then
				runCustomSequenceOnce()
				if not S.Macro.Loop then
					S.Macro.Enabled = false
					autoSaveIfEnabled()
					syncFloatingButtons()
				end
				task.wait(0.25)
			else
				task.wait(0.25)
			end
		end
	end)
end

-- MOBILITY
do
	local c = createCard(Pages.Mobility, "Movement, Fly & Soru")
	addToggle(c, "Custom WalkSpeed", "Off = normal game speed", S.Mobility.WalkSpeedEnabled, function(s) S.Mobility.WalkSpeedEnabled = s end)
	addSlider(c, "WalkSpeed", 16, 250, S.Mobility.WalkSpeed, 2, function(v) S.Mobility.WalkSpeed = v end)
	addToggle(c, "Custom JumpPower", "Off = normal jump power", S.Mobility.JumpPowerEnabled, function(s) S.Mobility.JumpPowerEnabled = s end)
	addSlider(c, "JumpPower", 50, 300, S.Mobility.JumpPower, 5, function(v) S.Mobility.JumpPower = v end)

	local _, applyFlyToggle = addToggle(c, "Fly", "Fly with mobile joystick or WASD", S.Mobility.FlyEnabled, function(s) S.Mobility.FlyEnabled = s end)
	FlyToggleSync = applyFlyToggle
	addSlider(c, "Fly Speed", 15, 220, S.Mobility.FlySpeed, 5, function(v) S.Mobility.FlySpeed = v end)

	addSlider(c, "Soru Dash Distance", 10, 80, S.Mobility.SoruDistance, 5, function(v) S.Mobility.SoruDistance = v end)
	addButton(c, "Soru Dash Forward", function()
		local root = getRoot(lp and lp.Character)
		if root then
			root.CFrame = root.CFrame + (root.CFrame.LookVector * S.Mobility.SoruDistance)
		end
	end)
	addToggle(c, "Infinite Jump", "Jump mid-air", S.Mobility.InfJump, function(s) S.Mobility.InfJump = s end)
	addToggle(c, "Noclip", "Pass through walls", S.Mobility.Noclip, function(s) S.Mobility.Noclip = s end)
	addToggle(c, "Walk on Water", "Platform on sea level", S.Mobility.WalkOnWater, function(s) S.Mobility.WalkOnWater = s end)
	addToggle(c, "Anti-AFK", "Prevent idle kick", S.Mobility.AntiAFK, function(s) S.Mobility.AntiAFK = s end)
end

-- VISUALS (CLEAN ESP + PERSISTENT ANTI-SHAKE)
do
	local espFolder = Instance.new("Folder", ScreenGui)
	espFolder.Name = "MMHub_ESP"
	local activeESP = {}

	local function clearESPModel(model)
		local entry = activeESP[model]
		if not entry then return end
		if entry.billboard then pcall(function() entry.billboard:Destroy() end) end
		if entry.outline then pcall(function() entry.outline:Destroy() end) end
		activeESP[model] = nil
	end

	local function ensureESPForModel(model, isPlayer)
		if not model or not model.Parent then return end
		local root = getRoot(model)
		local hum = model:FindFirstChildOfClass("Humanoid")
		if not root or not hum or hum.Health <= 0 then return end

		local entry = activeESP[model]
		if not entry then
			local bb = Instance.new("BillboardGui")
			bb.Name = "MMHub_Tag"
			bb.Adornee = root
			bb.Size = UDim2.new(0, 120, 0, 26)
			bb.StudsOffset = Vector3.new(0, 2.8, 0)
			bb.AlwaysOnTop = true
			bb.MaxDistance = 1600
			bb.Parent = espFolder

			local pill = Instance.new("Frame", bb)
			pill.Size = UDim2.new(1, 0, 0, 18)
			pill.Position = UDim2.new(0, 0, 0, 0)
			pill.BackgroundColor3 = Color3.fromRGB(12, 10, 18)
			pill.BackgroundTransparency = 0.25
			pill.BorderSizePixel = 0
			Instance.new("UICorner", pill).CornerRadius = UDim.new(0, 6)

			local stroke = Instance.new("UIStroke", pill)
			stroke.Thickness = 1
			stroke.Transparency = 0.35
			stroke.Color = CurrentAccent

			local title = Instance.new("TextLabel", pill)
			title.Size = UDim2.new(1, -8, 1, 0)
			title.Position = UDim2.new(0, 4, 0, 0)
			title.BackgroundTransparency = 1
			title.Font = Enum.Font.GothamBold
			title.TextSize = 9
			title.TextColor3 = Color3.fromRGB(255, 255, 255)
			title.TextTruncate = Enum.TextTruncate.AtEnd

			local hpBarBg = Instance.new("Frame", bb)
			hpBarBg.Size = UDim2.new(0.84, 0, 0, 3)
			hpBarBg.Position = UDim2.new(0.08, 0, 0, 21)
			hpBarBg.BackgroundColor3 = Color3.fromRGB(25, 22, 35)
			hpBarBg.BackgroundTransparency = 0.2
			hpBarBg.BorderSizePixel = 0
			Instance.new("UICorner", hpBarBg).CornerRadius = UDim.new(1, 0)

			local hpBarFill = Instance.new("Frame", hpBarBg)
			hpBarFill.Size = UDim2.new(1, 0, 1, 0)
			hpBarFill.BackgroundColor3 = CurrentAccent
			hpBarFill.BorderSizePixel = 0
			Instance.new("UICorner", hpBarFill).CornerRadius = UDim.new(1, 0)

			local hl = Instance.new("Highlight")
			hl.Name = "MMHub_SubtleHL"
			hl.Adornee = model
			hl.DepthMode = Enum.HighlightDepthMode.Occluded
			hl.FillTransparency = 0.92
			hl.OutlineTransparency = 0.25
			hl.OutlineColor = CurrentAccent
			hl.FillColor = CurrentAccent
			hl.Parent = espFolder

			entry = {
				billboard = bb,
				stroke = stroke,
				title = title,
				hpFill = hpBarFill,
				outline = hl,
			}
			activeESP[model] = entry
		end

		local style = S.Visuals.ESPStyle or "Clean Tag"
		entry.billboard.Enabled = true
		entry.outline.Enabled = (style == "Tag + Outline")
		entry.stroke.Color = isPlayer and CurrentAccent or Color3.fromRGB(220, 195, 120)
		entry.hpFill.BackgroundColor3 = isPlayer and CurrentAccent or Color3.fromRGB(220, 195, 120)
		entry.outline.OutlineColor = isPlayer and CurrentAccent or Color3.fromRGB(220, 195, 120)
		entry.outline.FillColor = isPlayer and CurrentAccent or Color3.fromRGB(220, 195, 120)

		local myRoot = getRoot(lp and lp.Character)
		local dist = myRoot and math.floor((root.Position - myRoot.Position).Magnitude) or 0
		local hpPct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
		entry.hpFill.Size = UDim2.new(hpPct, 0, 1, 0)
		entry.title.Text = string.format("%s • %dm", model.Name, dist)
	end

	refreshESP = function()
		local wanted = {}

		if S.Visuals.Players then
			for _, plr in ipairs(Players:GetPlayers()) do
				if isEnemyPlayer(plr) and plr.Character then
					wanted[plr.Character] = true
				end
			end
		end

		if S.Visuals.NPCs then
			for _, model in ipairs(getNPCs()) do
				if isAliveHumanoid(model) then
					wanted[model] = true
				end
			end
		end

		for model, _ in pairs(activeESP) do
			if not wanted[model] or not model.Parent then
				clearESPModel(model)
			end
		end

		for model, _ in pairs(wanted) do
			local isPlr = Players:GetPlayerFromCharacter(model) ~= nil
			ensureESPForModel(model, isPlr)
		end
	end

	local cHud = createCard(Pages.Visuals, "Camera, Audio & Performance")
	local _, applyHudToggle = addToggle(cHud, "FPS & Ping Showcase", "Toggle live FPS and Ping display", S.Visuals.StatsHUD, function(s)
		S.Visuals.StatsHUD = s
		StatsHud.Visible = s
	end)
	StatsHudToggleSync = applyHudToggle

	addToggle(cHud, "Clean Camera (No Blur/Zoom)", "Stops unwanted FOV zoom & blur effects", S.Visuals.CleanCamera, function(s)
		S.Visuals.CleanCamera = s
		if s then applyCleanCamera() end
	end)

	addToggle(cHud, "Turn Off Camera Shake", "Re-blocks camera shake if game re-applies it", S.Visuals.NoCameraShake, function(s)
		S.Visuals.NoCameraShake = s
		if s then suppressCameraShake() end
	end)

	addToggle(cHud, "Turn Off Background Music", "Mute background music & ambience", S.Visuals.MuteMusic, function(s)
		S.Visuals.MuteMusic = s
		applyMuteMusic(s)
	end)

	addToggle(cHud, "FPS Boost", "Lower part/effect load for higher FPS", S.Visuals.FPSBoost, function(s)
		S.Visuals.FPSBoost = s
		if s then applyFPSBoost(true) end
	end)

	local c = createCard(Pages.Visuals, "Clean ESP")
	local espOpts = { "Clean Tag", "Tag + Outline" }
	addChoice(c, "ESP Style", espOpts, findOptionIndex(espOpts, S.Visuals.ESPStyle), function(v)
		S.Visuals.ESPStyle = v
		refreshESP()
	end)
	addToggle(c, "Player ESP", "Clean name, HP & distance tags", S.Visuals.Players, function(s) S.Visuals.Players = s; refreshESP() end)
	addToggle(c, "NPC ESP", "Clean tags on active mobs/bosses", S.Visuals.NPCs, function(s) S.Visuals.NPCs = s; refreshESP() end)

	task.spawn(function()
		while IsScriptRunning do
			if S.Visuals.Players or S.Visuals.NPCs then
				pcall(refreshESP)
			else
				for model, _ in pairs(activeESP) do
					clearESPModel(model)
				end
			end
			if S.Visuals.MuteMusic then
				pcall(applyMuteMusic, true)
			end
			if S.Visuals.NoCameraShake then
				pcall(suppressCameraShake)
			end
			task.wait(0.35)
		end
	end)
end

-- SAVE TAB
do
	local cSave = createCard(Pages.Save, "Auto-Save & Update Persistence")
	local statusLbl = Instance.new("TextLabel", cSave)
	statusLbl.Size = UDim2.new(1, 0, 0, 15); statusLbl.BackgroundTransparency = 1
	statusLbl.TextXAlignment = Enum.TextXAlignment.Left; statusLbl.Font = Enum.Font.GothamBold; statusLbl.TextSize = 9.5
	statusLbl.TextColor3 = Color3.fromRGB(255, 255, 255)

	local function refreshSaveStatus()
		statusLbl.Text = "Auto-Save: " .. (S.AutoSave and "ON (Carries Across Updates)" or "OFF (Manual Only)")
	end
	refreshSaveStatus()

	local _, applyAutoSave = addToggle(cSave, "Auto-Save", "Keep settings, macro & UI across updates", S.AutoSave, function(s)
		S.AutoSave = s
		refreshSaveStatus()
		if s then
			writeSaveNow()
			Notify("Save", "Auto-Save ON", 1.2)
		else
			Notify("Save", "Auto-Save OFF", 1.2)
		end
	end)
	AutoSaveToggleSync = applyAutoSave

	addButton(cSave, "Save Now", function()
		writeSaveNow()
		refreshSaveStatus()
		Notify("Save", "Saved settings & UI positions.", 1.3)
	end)

	addButton(cSave, "Reset All Settings & UI", function()
		S.AutoSave = DEFAULT_SETTINGS.AutoSave
		S.UI = {
			MainPos = nil,
			AimBtnPos = nil,
			MacroBtnPos = nil,
			ReopenBtnPos = nil,
			StatsHudPos = nil,
		}
		Main.Position = UDim2.new(0.5, -223, 0.5, -150)
		MobileAimBtn.Position = UDim2.new(1, -98, 0.34, 0)
		MobileMacroBtn.Position = UDim2.new(1, -98, 0.42, 0)
		ReopenBtn.Position = UDim2.new(0, 14, 0.22, 0)
		StatsHud.Position = UDim2.new(0.5, -69, 0, 8)
		for _, fn in ipairs(ResetCallbacks) do pcall(fn) end
		setTheme("Purple")
		writeSaveNow()
		refreshSaveStatus()
		syncFloatingButtons()
		Notify(APP_TITLE, "Reset to defaults.")
	end)
end

-- THEMES
do
	local c1 = createCard(Pages.Themes, "Accent Theme")
	local grid = Instance.new("Frame", c1)
	grid.Size = UDim2.new(1, 0, 0, 56); grid.BackgroundTransparency = 1
	local gl = Instance.new("UIGridLayout", grid); gl.CellSize = UDim2.new(0, 60, 0, 25); gl.CellPadding = UDim2.new(0, 5, 0, 5)
	for _, name in ipairs(THEME_ORDER) do
		local b = Instance.new("TextButton", grid)
		b.BackgroundColor3 = THEMES[name]; b.Text = name
		b.TextColor3 = (name == "White") and Color3.fromRGB(0, 0, 0) or Color3.fromRGB(255, 255, 255)
		b.Font = Enum.Font.GothamBold; b.TextSize = 8; b.ZIndex = 13
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
		ConnectButton(b, function() setTheme(name); autoSaveIfEnabled(); Notify("Theme", name) end)
	end

	local c2 = createCard(Pages.Themes, "Lighting")
	addToggle(c2, "Fullbright", "Brighter lighting & no shadows", false, function(s)
		Lighting.Brightness = s and 2 or 1
		Lighting.GlobalShadows = not s
	end)
end

-- ============================================================
-- ANTI-SHAKE, FLY & PHYSICS LOOPS
-- ============================================================
local waterPart = nil
local flyBodyVel = nil
local controlModule = nil
if lp then
	pcall(function()
		local playerScripts = lp:WaitForChild("PlayerScripts", 3)
		local playerModule = playerScripts and playerScripts:FindFirstChild("PlayerModule")
		if playerModule then
			controlModule = require(playerModule:FindFirstChild("ControlModule"))
		end
	end)
end

local function clearFlyForce()
	if flyBodyVel then
		pcall(function() flyBodyVel:Destroy() end)
		flyBodyVel = nil
	end
end

local function getMoveVector()
	if controlModule and type(controlModule.GetMoveVector) == "function" then
		local ok, mv = pcall(function() return controlModule:GetMoveVector() end)
		if ok and typeof(mv) == "Vector3" and mv.Magnitude > 0.01 then
			return mv
		end
	end
	local x, z = 0, 0
	if UserInputService:IsKeyDown(Enum.KeyCode.A) then x = x - 1 end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) then x = x + 1 end
	if UserInputService:IsKeyDown(Enum.KeyCode.W) then z = z - 1 end
	if UserInputService:IsKeyDown(Enum.KeyCode.S) then z = z + 1 end
	return Vector3.new(x, 0, z)
end

pcall(function()
	RunService:BindToRenderStep("MMHub_CameraShakeOff", Enum.RenderPriority.Camera.Value + 1, function()
		if not IsScriptRunning then return end
		if not camera and Workspace.CurrentCamera then camera = Workspace.CurrentCamera end
		if S.Visuals.NoCameraShake then
			suppressCameraShake()
		end
	end)
end)

local lastAimScan = 0
local lastPhysicsStep = 0
local frameCount = 0
local lastFpsClock = os.clock()
local currentFps = 60

trackConn(RunService.RenderStepped:Connect(function()
	if not IsScriptRunning then return end
	if not camera and Workspace.CurrentCamera then camera = Workspace.CurrentCamera end

	frameCount = frameCount + 1
	local now = os.clock()
	if now - lastFpsClock >= 0.5 then
		currentFps = math.floor((frameCount / (now - lastFpsClock)) + 0.5)
		frameCount = 0
		lastFpsClock = now
		if S.Visuals.StatsHUD then
			StatsHudLbl.Text = string.format("FPS: %d | Ping: %dms", currentFps, getPingMs())
		end
	end

	if S.Visuals.CleanCamera then
		applyCleanCamera()
	end

	if S.Aim.FOVEnabled and camera then
		FOVCircle.Visible = true
		local d = S.Aim.FOVRadius * 2
		FOVCircle.Size = UDim2.new(0, d, 0, d)
		if S.Aim.FOVMode == "Mouse" then
			local m = UserInputService:GetMouseLocation()
			FOVCircle.Position = UDim2.new(0, m.X, 0, m.Y)
		else
			FOVCircle.Position = UDim2.new(0, camera.ViewportSize.X * 0.5, 0, camera.ViewportSize.Y * 0.5)
		end
	else
		FOVCircle.Visible = false
	end

	if S.Aim.Enabled then
		if (now - lastAimScan) >= 0.06 then
			lastAimScan = now
			CurrentTargetModel = computeBestTarget()
		end
		CurrentTargetPos = CurrentTargetModel and getAimPosition(CurrentTargetModel) or nil
	else
		CurrentTargetModel = nil
		CurrentTargetPos = nil
	end

	if S.Aim.TracersEnabled and CurrentTargetPos and camera then
		local myRoot = getRoot(lp and lp.Character)
		local sp, onScreen = camera:WorldToViewportPoint(CurrentTargetPos)
		local mp = myRoot and camera:WorldToViewportPoint(myRoot.Position)
		if onScreen and mp and sp.Z > 0 and mp.Z > 0 then
			setTracerVisible(true, Vector2.new(mp.X, mp.Y), Vector2.new(sp.X, sp.Y))
		else
			setTracerVisible(false)
		end
	else
		setTracerVisible(false)
	end

	if S.PvP.Camlock and CurrentTargetPos and camera then
		local goal = CFrame.lookAt(camera.CFrame.Position, CurrentTargetPos)
		camera.CFrame = camera.CFrame:Lerp(goal, math.clamp(S.PvP.CamlockSmoothness, 0.05, 1))
	end

	local char = lp and lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		if S.PvP.AntiStun or S.PvP.UnbreakableSkills then
			if hum.PlatformStand then hum.PlatformStand = false end
			if hum.Sit then hum.Sit = false end
			hum.AutoRotate = true
		end
		if S.PvP.UnbreakableSkills and heldEquippedTool and heldEquippedTool.Parent == lp:FindFirstChildOfClass("Backpack") then
			pcall(function() hum:EquipTool(heldEquippedTool) end)
		end
		if S.Mobility.WalkSpeedEnabled then
			hum.WalkSpeed = S.Mobility.WalkSpeed
		elseif hum.WalkSpeed > 0 and hum.WalkSpeed < 16 and not hum.Sit then
			hum.WalkSpeed = 16
		end
		if S.Mobility.JumpPowerEnabled then
			hum.UseJumpPower = true
			hum.JumpPower = S.Mobility.JumpPower
		end
	end

	local root = getRoot(char)
	if S.Mobility.FlyEnabled and root and camera then
		if not flyBodyVel or flyBodyVel.Parent ~= root then
			clearFlyForce()
			flyBodyVel = Instance.new("BodyVelocity")
			flyBodyVel.Name = "MMHub_FlyVel"
			flyBodyVel.MaxForce = Vector3.new(1e6, 1e6, 1e6)
			flyBodyVel.Parent = root
		end
		local mv = getMoveVector()
		local look = camera.CFrame.LookVector
		local right = camera.CFrame.RightVector
		local dir = (right * mv.X) + (look * (-mv.Z))
		if dir.Magnitude > 0.01 then
			flyBodyVel.Velocity = dir.Unit * S.Mobility.FlySpeed
		else
			flyBodyVel.Velocity = Vector3.zero
		end
	else
		clearFlyForce()
	end
end))

trackConn(RunService.Stepped:Connect(function()
	if not IsScriptRunning then return end
	if S.Visuals.NoCameraShake then
		suppressCameraShake()
	end

	local now = os.clock()
	if now - lastPhysicsStep < 0.06 then return end
	lastPhysicsStep = now

	local char = lp and lp.Character
	if not char then return end

	if S.Mobility.Noclip or S.Mobility.FlyEnabled then
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") and part.CanCollide then
				part.CanCollide = false
			end
		end
	end

	if S.Mobility.WalkOnWater then
		local root = getRoot(char)
		if root then
			if not waterPart or not waterPart.Parent then
				waterPart = Instance.new("Part")
				waterPart.Name = "MMHub_WaterWalk"
				waterPart.Size = Vector3.new(20, 1, 20)
				waterPart.Anchored = true
				waterPart.Transparency = 0.85
				waterPart.CanCollide = true
				waterPart.Parent = Workspace
			end
			waterPart.Position = Vector3.new(root.Position.X, -0.5, root.Position.Z)
		end
	elseif waterPart and waterPart.Parent then
		waterPart:Destroy()
		waterPart = nil
	end
end))

trackConn(UserInputService.JumpRequest:Connect(function()
	if S.Mobility.InfJump then
		local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end))

if lp then
	trackConn(lp.Idled:Connect(function()
		if S.Mobility.AntiAFK and VirtualUser then
			pcall(function()
				VirtualUser:CaptureController()
				VirtualUser:ClickButton2(Vector2.zero)
			end)
		end
	end))
end

setTheme(CurrentTheme)
if S.Aim.Enabled then
	ensureSilentHook()
end
if S.Visuals.MuteMusic then
	applyMuteMusic(true)
end
if S.Visuals.FPSBoost then
	applyFPSBoost(true)
end
if S.Visuals.CleanCamera then
	applyCleanCamera()
end
if S.Visuals.NoCameraShake then
	suppressCameraShake()
end
syncFloatingButtons()
selectTab("Home")
autoSaveIfEnabled()
Notify(APP_TITLE, APP_VERSION .. " loaded.")

-- ============================================================================
-- COMBAT SUITE (EXPANDED REMOTES + FALLBACKS)
-- ============================================================================
local AutoCombat = {
	AutoBusoEnabled = false,
	AutoV3Enabled = false,
	AutoV4Enabled = false,
	CombatThread = nil,
}

local function findRemoteByNames(names, classFilter)
	for _, name in ipairs(names) do
		local direct = ReplicatedStorage:FindFirstChild(name, true)
		if direct and (not classFilter or direct:IsA(classFilter)) then
			return direct
		end
	end
	for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
		if (not classFilter or obj:IsA(classFilter)) then
			for _, name in ipairs(names) do
				if string.lower(obj.Name) == string.lower(name) then
					return obj
				end
			end
		end
	end
	return nil
end

local function checkAutoCombatLoop()
	local needLoop = AutoCombat.AutoBusoEnabled or AutoCombat.AutoV3Enabled or AutoCombat.AutoV4Enabled
	if needLoop and not AutoCombat.CombatThread then
		AutoCombat.CombatThread = task.spawn(function()
			while AutoCombat.AutoBusoEnabled or AutoCombat.AutoV3Enabled or AutoCombat.AutoV4Enabled do
				local lp = Players.LocalPlayer or LocalPlayer
				local char = lp and lp.Character

				if AutoCombat.AutoBusoEnabled and char then
					pcall(function()
						local hasBuso = char:FindFirstChild("HasBuso")
							or char:FindFirstChild("Buso")
							or (char:GetAttribute("BusoActive") == true)
							or (char:GetAttribute("HasBuso") == true)
						if not hasBuso then
							local commF = findRemoteByNames({ "CommF_", "CommF", "Buso" })
							if commF then
								if commF:IsA("RemoteFunction") then
									pcall(function() commF:InvokeServer("Buso") end)
									pcall(function() commF:InvokeServer("Buso", true) end)
								elseif commF:IsA("RemoteEvent") then
									pcall(function() commF:FireServer("Buso") end)
									pcall(function() commF:FireServer("Buso", true) end)
								end
							end
						end
					end)
				end

				if AutoCombat.AutoV3Enabled then
					pcall(function()
						local commE = findRemoteByNames({ "CommE", "RaceV3", "V3", "ActivateAbility" })
						if commE then
							if commE:IsA("RemoteEvent") then
								pcall(function() commE:FireServer("ActivateAbility") end)
								pcall(function() commE:FireServer() end)
							elseif commE:IsA("RemoteFunction") then
								pcall(function() commE:InvokeServer("ActivateAbility") end)
								pcall(function() commE:InvokeServer() end)
							end
						end
					end)
				end

				if AutoCombat.AutoV4Enabled and lp then
					pcall(function()
						local awk = (lp.Backpack and lp.Backpack:FindFirstChild("Awakening"))
							or (char and char:FindFirstChild("Awakening"))
						local rf = (awk and (awk:FindFirstChild("RemoteFunction") or awk:FindFirstChildOfClass("RemoteFunction")))
							or findRemoteByNames({ "Awakening", "RaceV4", "V4" })
						if rf then
							if rf:IsA("RemoteFunction") then
								pcall(function() rf:InvokeServer(true) end)
								pcall(function() rf:InvokeServer() end)
							elseif rf:IsA("RemoteEvent") then
								pcall(function() rf:FireServer(true) end)
								pcall(function() rf:FireServer() end)
							end
						end
					end)
				end

				task.wait(1.0)
			end
			AutoCombat.CombatThread = nil
		end)
	elseif not needLoop and AutoCombat.CombatThread then
		pcall(task.cancel, AutoCombat.CombatThread)
		AutoCombat.CombatThread = nil
	end
end

function AutoCombat.SetAutoBuso(state)
	AutoCombat.AutoBusoEnabled = (state == true)
	MMHub.Settings.Combat.AutoBuso = AutoCombat.AutoBusoEnabled
	checkAutoCombatLoop()
end

function AutoCombat.SetAutoV3(state)
	AutoCombat.AutoV3Enabled = (state == true)
	MMHub.Settings.Combat.AutoV3 = AutoCombat.AutoV3Enabled
	checkAutoCombatLoop()
end

function AutoCombat.SetAutoV4(state)
	AutoCombat.AutoV4Enabled = (state == true)
	MMHub.Settings.Combat.AutoV4 = AutoCombat.AutoV4Enabled
	checkAutoCombatLoop()
end

local FastAttack = {
	Enabled = false,
	Distance = 100,
	ClickDelay = 0,
	Thread = nil,
}

local RegisterAttack, RegisterHit = nil, nil
local function resolveAttackRemotes()
	if RegisterAttack and RegisterHit then return true end
	pcall(function()
		local net = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
		if net then
			RegisterAttack = RegisterAttack or net:FindFirstChild("RE/RegisterAttack") or net:FindFirstChild("RegisterAttack")
			RegisterHit = RegisterHit or net:FindFirstChild("RE/RegisterHit") or net:FindFirstChild("RegisterHit")
		end
		if not RegisterAttack then
			RegisterAttack = findRemoteByNames({ "RE/RegisterAttack", "RegisterAttack", "Attack" }, "RemoteEvent")
		end
		if not RegisterHit then
			RegisterHit = findRemoteByNames({ "RE/RegisterHit", "RegisterHit", "Hit" }, "RemoteEvent")
		end
	end)
	return (RegisterAttack ~= nil or RegisterHit ~= nil)
end

local function collectAttackTargets()
	local lp = Players.LocalPlayer or LocalPlayer
	local char = lp and lp.Character
	local root = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
	if not root then return nil, {} end
	local myPos = root.Position
	local list = {}
	local basePart = nil
	local bestDist = tonumber(FastAttack.Distance) or 100

	local function scanFolder(folder)
		if not folder then return end
		for _, enemy in ipairs(folder:GetChildren()) do
			if enemy ~= char and isAlive(enemy) then
				local part = enemy:FindFirstChild("HumanoidRootPart") or enemy:FindFirstChild("Head")
				if part then
					local d = (part.Position - myPos).Magnitude
					if d <= bestDist then
						table.insert(list, { enemy, part })
						if not basePart or d < (basePart.Position - myPos).Magnitude then basePart = part end
					end
				end
			end
		end
	end

	scanFolder(Workspace:FindFirstChild("Enemies"))
	scanFolder(Workspace:FindFirstChild("Characters"))

	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= lp and p.Character and isAlive(p.Character) then
			local part = p.Character:FindFirstChild("HumanoidRootPart") or p.Character:FindFirstChild("Head")
			if part then
				local d = (part.Position - myPos).Magnitude
				if d <= bestDist then
					table.insert(list, { p.Character, part })
					if not basePart or d < (basePart.Position - myPos).Magnitude then basePart = part end
				end
			end
		end
	end

	return basePart, list
end

function FastAttack.SetEnabled(state)
	FastAttack.Enabled = (state == true)
	MMHub.Settings.Combat.FastAttack = FastAttack.Enabled
	if FastAttack.Enabled and not FastAttack.Thread then
		FastAttack.Thread = task.spawn(function()
			while FastAttack.Enabled do
				task.wait(0.06)
				pcall(function()
					local lp = Players.LocalPlayer or LocalPlayer
					local char = lp and lp.Character
					local tool = char and char:FindFirstChildOfClass("Tool")
					if not tool then return end

					local basePart, list = collectAttackTargets()
					resolveAttackRemotes()
					if basePart and #list > 0 then
						if RegisterAttack then pcall(function() RegisterAttack:FireServer(FastAttack.ClickDelay) end) end
						if RegisterHit then pcall(function() RegisterHit:FireServer(basePart, list) end) end
					end
					if tool:FindFirstChild("Activate") and typeof(tool.Activate) == "function" then
						pcall(function() tool:Activate() end)
					end
				end)
			end
			FastAttack.Thread = nil
		end)
	elseif not FastAttack.Enabled and FastAttack.Thread then
		pcall(task.cancel, FastAttack.Thread)
		FastAttack.Thread = nil
	end
end

_G.DarlingX_DragonM1Enabled = false
_G.G_DragonGunM1 = false
_G.G_AttackMobs = true
_G.G_AttackPlayers = true
_G.G_AttackSeaEvents = true
_G.G_MaxDistance = 400
_G.G_ShotsPerFrame = 2

local getupval = debug.getupvalue or getupvalue
local setupval = debug.setupvalue or setupvalue
local getupvals = debug.getupvalues or getupvalues
local ShootFunction = nil
local V_Idx = { v26 = 12, v22 = 13, v25 = 14, v21 = 15, v23 = 16, v24 = 17, v27 = 18 }

local function InitDragonGun()
	if not getupval then return end
	pcall(function()
		local ctrlMod = ReplicatedStorage:FindFirstChild("Controllers") and ReplicatedStorage.Controllers:FindFirstChild("CombatController")
		if ctrlMod then
			local ok, result = pcall(require, ctrlMod)
			if ok and type(result) == "table" and result.Attack then
				ShootFunction = getupval(result.Attack, 9)
			end
		end
	end)
end

local function GetNextValidator()
	if not ShootFunction then InitDragonGun() end
	if not ShootFunction or not getupvals or not setupval then return 0, 0 end
	local upvals = getupvals(ShootFunction)
	if not upvals then return 0, 0 end
	if upvals[V_Idx.v21] ~= 727595 then
		for i, v in pairs(upvals) do
			if v == 727595 then
				local offset = i - 15
				V_Idx.v21 = i; V_Idx.v22 = 13 + offset; V_Idx.v23 = 16 + offset
				V_Idx.v24 = 17 + offset; V_Idx.v26 = 12 + offset; V_Idx.v25 = 14 + offset; V_Idx.v27 = 18 + offset
				break
			end
		end
	end
	local v1, v2, v3, v4, v5, v6, v7 =
		getupval(ShootFunction, V_Idx.v21), getupval(ShootFunction, V_Idx.v22), getupval(ShootFunction, V_Idx.v23),
		getupval(ShootFunction, V_Idx.v24), getupval(ShootFunction, V_Idx.v25), getupval(ShootFunction, V_Idx.v26),
		getupval(ShootFunction, V_Idx.v27)
	if not (type(v1) == "number" and type(v2) == "number" and type(v3) == "number" and type(v4) == "number" and type(v5) == "number" and type(v6) == "number" and type(v7) == "number") or v3 == 0 or v4 == 0 then
		return 0, 0
	end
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
	if not entity then return nil end
	return entity:FindFirstChild("HumanoidRootPart") or entity:FindFirstChild("Engine") or entity:FindFirstChild("Head") or entity:FindFirstChild("Base") or entity.PrimaryPart
end

local function GetClosestGunTarget()
	local lp = Players.LocalPlayer or LocalPlayer
	local root = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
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
		for _, name in ipairs({ "SeaBeasts", "SeaEvents" }) do
			local folder = Workspace:FindFirstChild(name)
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
	end

	if _G.G_AttackPlayers then
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= lp and player.Character then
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

local lastGunShot = 0
RunService.Heartbeat:Connect(function()
	if not _G.G_DragonGunM1 or not _G.DarlingX_DragonM1Enabled then return end
	if (os.clock() - lastGunShot) < 0.08 then return end
	lastGunShot = os.clock()
	local lp = Players.LocalPlayer or LocalPlayer
	local tool = lp and lp.Character and lp.Character:FindFirstChildOfClass("Tool")
	if not tool or tool.ToolTip ~= "Gun" then return end
	local target = GetClosestGunTarget()
	if not target then return end
	local net = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
	local shootEvent = net and (net:FindFirstChild("RE/ShootGunEvent") or net:FindFirstChild("ShootGunEvent"))
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local validator2 = remotes and remotes:FindFirstChild("Validator2")
	local shots = math.clamp(tonumber(_G.G_ShotsPerFrame) or 2, 1, 5)
	for _ = 1, shots do
		pcall(function()
			local code, count = GetNextValidator()
			if code ~= 0 and validator2 then validator2:FireServer(code, count) end
			tool:SetAttribute("LocalOverheat", 0)
			if shootEvent then shootEvent:FireServer(target.Position, { target }) end
		end)
	end
end)

local DragonGunModule = {}
function DragonGunModule.UpdateVisual(state)
	local active = (state == true)
	local w = FloatingWidget.GetWidget("DragonM1Widget")
	if w then w:SetState(active); w:SetLabel(active and "M1: ON" or "M1: OFF") end
end
function DragonGunModule.SetEnabled(state)
	local active = (state == true)
	_G.DarlingX_DragonM1Enabled = active
	_G.G_DragonGunM1 = active
	MMHub.Settings.Combat.DragonGunM1 = active
	DragonGunModule.UpdateVisual(active)
end
function DragonGunModule.SetWidgetVisible(state)
	FloatingWidget.SetWidgetVisible("DragonM1Widget", state == true)
end

_G.DarlingX_SanguineBoost = false
local SanguineCooldown = false
local function doSanguineImpulse()
	local lp = Players.LocalPlayer or LocalPlayer
	local hrp = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local cam = Workspace.CurrentCamera
	local dir = (cam and cam.CFrame.LookVector) or hrp.CFrame.LookVector
	local boostVec = Vector3.new(dir.X * 180, math.max(dir.Y * 120, 28), dir.Z * 180)
	pcall(function()
		local curVel = hrp.AssemblyLinearVelocity or Vector3.zero
		hrp.AssemblyLinearVelocity = Vector3.new(boostVec.X, math.max(curVel.Y, boostVec.Y), boostVec.Z)

		local att = Instance.new("Attachment")
		att.Parent = hrp
		local lv = Instance.new("LinearVelocity")
		lv.MaxForce = 5e6
		lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		lv.VectorVelocity = boostVec
		lv.Attachment0 = att
		lv.Parent = hrp
		task.delay(0.28, function()
			if lv and lv.Parent then lv:Destroy() end
			if att and att.Parent then att:Destroy() end
		end)
	end)
end

local SanguineModule = {}
function SanguineModule.Trigger()
	if not _G.DarlingX_SanguineBoost or SanguineCooldown then return end
	SanguineCooldown = true
	doSanguineImpulse()
	local w = FloatingWidget.GetWidget("SanguineWidget")
	if w then w:SetLabel("BOOST!") end
	task.delay(0.35, function()
		if w then w:SetLabel("BOOST Z") end
		SanguineCooldown = false
	end)
end
function SanguineModule.SetEnabled(state)
	_G.DarlingX_SanguineBoost = (state == true)
	MMHub.Settings.Combat.SanguineBoost = _G.DarlingX_SanguineBoost
	FloatingWidget.SetWidgetVisible("SanguineWidget", _G.DarlingX_SanguineBoost)
end

local Camlock = {
	Enabled = false,
	Active = false,
	Keybind = "C",
	Smoothness = 0.75,
	MaxDistance = 1200,
	Target = nil,
	RenderConn = nil,
}

local function findCamlockTarget()
	local lp = Players.LocalPlayer or LocalPlayer
	local myHRP = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not myHRP then return nil, nil end
	local cam = Workspace.CurrentCamera
	local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
	local cx, cy = vp.X * 0.5, vp.Y * 0.5
	local bestP, bestPart = nil, nil
	local bestDist = math.huge

	for _, p in ipairs(Players:GetPlayers()) do
		if isEnemyPlayer(p) and isAlive(p.Character) then
			local part = p.Character:FindFirstChild("HumanoidRootPart") or p.Character:FindFirstChild("Head")
			if part then
				local wDist = (part.Position - myHRP.Position).Magnitude
				if wDist <= (Camlock.MaxDistance or 1200) then
					local sDist = wDist
					if cam then
						local sp, onScreen = cam:WorldToViewportPoint(part.Position)
						if onScreen and sp.Z > 0 then
							local dx, dy = sp.X - cx, sp.Y - cy
							sDist = math.sqrt(dx * dx + dy * dy)
						else
							sDist = wDist + 2000
						end
					end
					if sDist < bestDist then
						bestDist = sDist; bestP = p; bestPart = part
					end
				end
			end
		end
	end
	return bestP, bestPart
end

function Camlock.Unlock()
	if Camlock.RenderConn then pcall(function() Camlock.RenderConn:Disconnect() end); Camlock.RenderConn = nil end
	Camlock.Active = false
	Camlock.Target = nil
	_G.DarlingX_Camlock = false
	local w = FloatingWidget.GetWidget("CamlockWidget")
	if w then w:SetState(false); w:SetLabel("LOCK: OFF") end
	return false
end

function Camlock.Lock(tPlayer, tPart)
	if not tPlayer or not tPart then tPlayer, tPart = findCamlockTarget() end
	if not tPlayer or not tPart then return Camlock.Unlock() end
	Camlock.Target = tPlayer
	Camlock.Active = true
	_G.DarlingX_Camlock = true
	local w = FloatingWidget.GetWidget("CamlockWidget")
	if w then
		w:SetState(true)
		local n = tostring(tPlayer.DisplayName or tPlayer.Name)
		if #n > 7 then n = string.sub(n, 1, 6) .. ".." end
		w:SetLabel("LOCK: " .. n)
	end
	if Camlock.RenderConn then pcall(function() Camlock.RenderConn:Disconnect() end); Camlock.RenderConn = nil end
	Camlock.RenderConn = RunService.RenderStepped:Connect(function()
		if not Camlock.Active or not _G.DarlingX_Camlock then Camlock.Unlock(); return end
		local curP = Camlock.Target
		if not curP or not curP.Character or not isAlive(curP.Character) then Camlock.Unlock(); return end
		local lp = Players.LocalPlayer or LocalPlayer
		local myHRP = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		local ePart = curP.Character:FindFirstChild("HumanoidRootPart") or curP.Character:FindFirstChild("Head")
		if not myHRP or not ePart or (ePart.Position - myHRP.Position).Magnitude > (Camlock.MaxDistance or 1200) then
			Camlock.Unlock(); return
		end
		local cam = Workspace.CurrentCamera
		if cam then
			pcall(function()
				if cam.CameraType ~= Enum.CameraType.Custom then
					cam.CameraType = Enum.CameraType.Custom
				end
				local camPos = cam.CFrame.Position
				local aimPos = ePart.Position + Vector3.new(0, 1.5, 0)
				if (aimPos - camPos).Magnitude > 0.5 then
					local targetCF = CFrame.new(camPos, aimPos)
					local sm = tonumber(Camlock.Smoothness) or 0.75
					cam.CFrame = (sm > 0 and sm < 1) and cam.CFrame:Lerp(targetCF, sm) or targetCF
				end
			end)
		end
	end)
	return true
end

function Camlock.Toggle()
	return (Camlock.Active or _G.DarlingX_Camlock) and Camlock.Unlock() or Camlock.Lock()
end

function Camlock.SetEnabled(state)
	Camlock.Enabled = (state == true)
	MMHub.Settings.Combat.Camlock = Camlock.Enabled
	FloatingWidget.SetWidgetVisible("CamlockWidget", Camlock.Enabled)
	Camlock.Unlock()
end

UserInputService.InputBegan:Connect(function(input, gpe)
	if gpe then return end
	if input.KeyCode == Enum.KeyCode.G and _G.DarlingX_DragonM1Enabled then
		DragonGunModule.SetEnabled(not _G.G_DragonGunM1)
	elseif input.KeyCode == Enum.KeyCode.Z and _G.DarlingX_SanguineBoost then
		SanguineModule.Trigger()
	elseif input.KeyCode == Enum.KeyCode.C and Camlock.Enabled then
		Camlock.Toggle()
	end
end)

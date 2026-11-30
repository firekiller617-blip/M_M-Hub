--!nocheck
--[[ Fixed Aimbot Core + Guaranteed Buddy Sword X Lock + Fixed Tracers ]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Stats = game:GetService("Stats")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local Core = {
	PlayerAimEnabled = false,
	NPCAimEnabled = false,
	CameraLockEnabled = false,
	BuddySwordXAlwaysHit = true,
	TeamCheck = false,

	AimMode = "360", -- "360", "FOV", "180"
	TargetPriority = "Nearest", -- "Nearest", "Low HP", "Looking At Me"
	TargetPart = "Head", -- "Head", "HumanoidRootPart"
	TargetHitbox = "Head",
	MaxRange = 1200,
	PredictionEnabled = true,
	PredictionAmount = 0.12,

	FOV = {
		Visible = false,
		Radius = 120,
		Mode = "Center", -- "Center", "Mouse"
		Color = Color3.fromRGB(255, 255, 255),
		Thickness = 1.5,
	},

	Tracers = {
		Visible = false,
		Color = Color3.fromRGB(255, 255, 255),
		Thickness = 2,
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

function Core.getToolCategory(tool)
	if not tool or not tool:IsA("Tool") then return "Melee" end
	local tip = string.lower(tostring(tool.ToolTip or ""))
	if string.find(tip, "melee", 1, true) then return "Melee" end
	if string.find(tip, "sword", 1, true) then return "Sword" end
	if string.find(tip, "fruit", 1, true) or tip == "blox fruit" then return "Fruit" end
	if string.find(tip, "gun", 1, true) then return "Gun" end

	local name = string.lower(tool.Name or "")
	for _, g in ipairs({ "guitar", "rifle", "cannon", "gun", "slingshot", "kabucha", "bow" }) do
		if string.find(name, g, 1, true) then return "Gun" end
	end
	for _, m in ipairs({ "claw", "godhuman", "superhuman", "talon", "step", "karate", "breath", "kung fu", "combat", "fist", "sanguine" }) do
		if string.find(name, m, 1, true) then return "Melee" end
	end
	if string.find(name, "fruit", 1, true) or string.find(name, "-", 1, true) then
		return "Fruit"
	end
	return "Sword"
end

function Core.isBuddySword(tool)
	tool = tool or Core.CurrentTool
	if not tool then
		local char = LocalPlayer and LocalPlayer.Character
		tool = char and char:FindFirstChildOfClass("Tool")
	end
	if not tool then return false end
	local n = string.lower(tool.Name or "")
	return string.find(n, "buddy", 1, true) ~= nil
end

function Core.isKeyBlacklisted(category, key)
	if not key then return false end
	category = category or Core.CurrentToolCategory or "Melee"
	if Core.BlacklistedKeys[category] and Core.BlacklistedKeys[category][key] == true then
		return true
	end
	if _G.DarlingHub and _G.DarlingHub.Settings and _G.DarlingHub.Settings.Blacklist then
		local b = _G.DarlingHub.Settings.Blacklist[category]
		if b and b[key] == true then return true end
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
	if not char or not char.Parent then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

local function getEntityPart(char)
	if not char then return nil end
	local hubSettings = (_G.DarlingHub and _G.DarlingHub.Settings and _G.DarlingHub.Settings.Aim)
	local prefPart = (hubSettings and hubSettings.Hitbox) or Core.TargetHitbox or Core.TargetPart or "HumanoidRootPart"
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

local function isEnemy(targetPlayer)
	if not targetPlayer or targetPlayer == LocalPlayer then return false end
	if Core.isPlayerBlacklisted(targetPlayer) then return false end
	local myTeam = LocalPlayer and LocalPlayer.Team
	local targetTeam = targetPlayer.Team
	if Core.TeamCheck and myTeam and targetTeam and myTeam == targetTeam then
		return false
	end
	return true
end

function Core.getFOVCenter()
	Camera = Workspace.CurrentCamera or Camera
	local hubSettings = (_G.DarlingHub and _G.DarlingHub.Settings and _G.DarlingHub.Settings.FOV) or Core.FOV
	if hubSettings.Mode == "Mouse" and not UserInputService.TouchEnabled then
		local p = UserInputService:GetMouseLocation()
		if p.X > 0 and p.Y > 0 then return p end
	end
	return Camera and Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2) or Vector2.new(640, 360)
end

function Core.getFOVRadius()
	local hubSettings = (_G.DarlingHub and _G.DarlingHub.Settings and _G.DarlingHub.Settings.FOV) or Core.FOV
	return tonumber(hubSettings.Radius or Core.FOV.Radius) or 120
end

function Core.predictPosition(targetPart)
	if not targetPart or not targetPart.Parent then return nil end
	local char = targetPart.Parent
	if not isAlive(char) then return targetPart.Position end

	if Core.isBuddySword() or Core.CurrentToolCategory == "Sword" or Core.PredictionEnabled == false then
		return targetPart.Position
	end

	local hrp = char:FindFirstChild("HumanoidRootPart") or targetPart
	local vel = hrp.AssemblyLinearVelocity
	if vel.Magnitude < 3 then
		return targetPart.Position
	end

	local ping = 0
	pcall(function()
		local pingItem = Stats.Network and Stats.Network:FindFirstChild("ServerStatsItem") and Stats.Network.ServerStatsItem:FindFirstChild("Data Ping")
		if pingItem then ping = math.clamp(pingItem:GetValue() / 1000, 0, 0.25) end
	end)

	local factor = math.clamp((tonumber(Core.PredictionAmount) or 0.12) + ping, 0, 0.35)
	return targetPart.Position + (vel * factor)
end

local function resolvePlayerTarget(lpHRP)
	if not lpHRP then return nil, nil, nil end
	Camera = Workspace.CurrentCamera or Camera

	local maxRange = tonumber(Core.MaxRange) or 1200
	local aimMode = Core.AimMode or "360"
	local fovCenter = Core.getFOVCenter()
	local fovRadius = Core.getFOVRadius()
	local priority = Core.TargetPriority or "Nearest"
	local myPos = lpHRP.Position

	if Core.SelectedPlayer and Core.SelectedPlayer ~= LocalPlayer and isAlive(Core.SelectedPlayer.Character) then
		local part = getEntityPart(Core.SelectedPlayer.Character)
		if part and (part.Position - myPos).Magnitude <= maxRange then
			return part, Core.predictPosition(part), Core.SelectedPlayer.Character
		end
	end

	if Core.LockPlayer and Core.LockedTargetPlayer and isAlive(Core.LockedTargetPlayer.Character) and not Core.isPlayerBlacklisted(Core.LockedTargetPlayer) then
		local part = getEntityPart(Core.LockedTargetPlayer.Character)
		if part and (part.Position - myPos).Magnitude <= maxRange then
			return part, Core.predictPosition(part), Core.LockedTargetPlayer.Character
		end
		Core.LockedTargetPlayer = nil
	end

	local bestPart, bestScore, bestChar, bestPlayer = nil, math.huge, nil, nil
	for _, pl in ipairs(Players:GetPlayers()) do
		if isEnemy(pl) and isAlive(pl.Character) then
			local part = getEntityPart(pl.Character)
			if part then
				local worldDist = (part.Position - myPos).Magnitude
				if worldDist <= maxRange then
					local allowed = true
					local score = worldDist

					if aimMode == "FOV" and Camera then
						local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
						local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - fovCenter).Magnitude
						allowed = onScreen and screenDist <= fovRadius
						score = screenDist
					elseif aimMode == "180" then
						local dir = part.Position - myPos
						if dir.Magnitude > 0.01 then
							allowed = lpHRP.CFrame.LookVector:Dot(dir.Unit) >= 0
						end
					end

					if allowed then
						if priority == "Low HP" then
							local hum = pl.Character:FindFirstChildOfClass("Humanoid")
							if hum then score = hum.Health end
						elseif priority == "Looking At Me" then
							local plHRP = getHRP(pl.Character)
							if plHRP then
								local toMe = myPos - plHRP.Position
								if toMe.Magnitude > 0.01 then
									score = 1 - plHRP.CFrame.LookVector:Dot(toMe.Unit)
								end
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

	local maxRange = tonumber(Core.MaxRange) or 1200
	local aimMode = Core.AimMode or "360"
	local fovCenter = Core.getFOVCenter()
	local fovRadius = Core.getFOVRadius()
	local myPos = lpHRP.Position

	local closestPart, shortestDist, targetChar = nil, math.huge, nil

	local function checkEntity(entity)
		if not entity or not entity:IsA("Model") or Players:GetPlayerFromCharacter(entity) or not isAlive(entity) then
			return
		end
		local part = getEntityPart(entity)
		if not part then return end
		local worldDist = (part.Position - myPos).Magnitude
		if worldDist > maxRange then return end

		if aimMode == "FOV" and Camera then
			local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
			local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - fovCenter).Magnitude
			if onScreen and screenDist <= fovRadius and screenDist < shortestDist then
				shortestDist = screenDist
				closestPart = part
				targetChar = entity
			end
		elseif aimMode == "180" then
			local dir = part.Position - myPos
			if dir.Magnitude > 0.01 and lpHRP.CFrame.LookVector:Dot(dir.Unit) >= 0 and worldDist < shortestDist then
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

	local folders = { Workspace:FindFirstChild("Enemies"), Workspace:FindFirstChild("Characters") }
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

function Core.resolveAnyTarget()
	local char = LocalPlayer and LocalPlayer.Character
	local lpHRP = char and getHRP(char)
	if not lpHRP then return nil, nil, nil end

	if Core.PlayerAimEnabled or Core.LockPlayer then
		local pPart, pPos, pChar = resolvePlayerTarget(lpHRP)
		if pPart and pPos then return pPart, pPos, pChar end
		if not Core.NPCAimEnabled then return nil, nil, nil end
	end

	if Core.NPCAimEnabled then
		return resolveNPCTarget(lpHRP)
	end

	local pPart, pPos, pChar = resolvePlayerTarget(lpHRP)
	if pPart and pPos then return pPart, pPos, pChar end
	return resolveNPCTarget(lpHRP)
end

-- Snap character & camera toward exact target so Buddy Sword X never misses
function Core.snapToTarget(targetPart, targetPos)
	local pos = targetPos or (targetPart and targetPart.Parent and targetPart.Position) or Core.CurrentTargetRawPosition or Core.CurrentTargetPosition
	if not pos or pos.X ~= pos.X then return end

	pcall(function()
		local char = LocalPlayer and LocalPlayer.Character
		local hrp = char and getHRP(char)
		if hrp and hrp.Parent then
			local flatLook = Vector3.new(pos.X, hrp.Position.Y, pos.Z)
			if (flatLook - hrp.Position).Magnitude > 0.25 then
				hrp.CFrame = CFrame.lookAt(hrp.Position, flatLook)
			end
		end

		local cam = Workspace.CurrentCamera
		if cam and (Core.CameraLockEnabled or Core.isBuddySword()) then
			local aimPos = pos + Vector3.new(0, 1.2, 0)
			if (aimPos - cam.CFrame.Position).Magnitude > 0.25 then
				local desired = CFrame.lookAt(cam.CFrame.Position, aimPos)
				cam.CFrame = Core.isBuddySword() and desired or cam.CFrame:Lerp(desired, 0.35)
			end
		end
	end)
end

function Core.setCurrentSkillKey(key)
	Core.CurrentSkillKey = key
	Core.LastSkillTime = os.clock()

	if Core.BuddySwordXAlwaysHit and Core.isBuddySword() and key == "X" then
		local part, pos = Core.resolveAnyTarget()
		if part then
			Core.CurrentTargetPart = part
			Core.CurrentTargetRawPosition = part.Position
			Core.CurrentTargetPosition = part.Position
			_G.currentSilentAimTarget = part
			_G.DarlingSilentAimTarget = part
			Core.snapToTarget(part, part.Position)
		end
	end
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

	local mouse = nil
	pcall(function() mouse = LocalPlayer and LocalPlayer:GetMouse() end)

	if mouse and type(hookmetamethod) == "function" and type(newcclosure) == "function" then
		pcall(function()
			local oldIndex
			oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
				if self ~= mouse or (checkcaller and checkcaller()) then
					return oldIndex(self, key)
				end
				if key ~= "Hit" and key ~= "Target" and key ~= "UnitRay" and key ~= "Origin" and key ~= "Direction" then
					return oldIndex(self, key)
				end

				local buddyActive = Core.BuddySwordXAlwaysHit and Core.isBuddySword()
				local aimActive = Core.PlayerAimEnabled or Core.NPCAimEnabled or Core.LockPlayer or buddyActive
				local target = Core.CurrentTargetPart or _G.currentSilentAimTarget or _G.DarlingSilentAimTarget

				if aimActive and target and target.Parent then
					local activeKey = Core.CurrentSkillKey
					if activeKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey) and not buddyActive then
						return oldIndex(self, key)
					end

					local tp = (buddyActive or Core.CurrentToolCategory == "Sword") and target.Position or (Core.CurrentTargetPosition or target.Position)
					if tp and tp.X == tp.X then
						local cam = Workspace.CurrentCamera
						local cp = cam and cam.CFrame.Position or Vector3.zero
						if key == "Hit" then
							return CFrame.new(tp)
						elseif key == "Target" then
							return target
						elseif key == "UnitRay" then
							local diff = tp - cp
							if diff.Magnitude > 0.01 then return Ray.new(cp, diff.Unit) end
						elseif key == "Origin" then
							return CFrame.new(cp, tp)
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

	if type(hookmetamethod) == "function" and type(newcclosure) == "function" and type(getnamecallmethod) == "function" then
		pcall(function()
			local oldNamecall
			oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
				local method = getnamecallmethod()
				local args = { ... }

				local skillKey = getSkillKeyFromArgs(args)
				if skillKey then
					Core.setCurrentSkillKey(skillKey)
				end

				local buddyActive = Core.BuddySwordXAlwaysHit and Core.isBuddySword()
				local aimActive = Core.PlayerAimEnabled or Core.NPCAimEnabled or Core.LockPlayer or buddyActive
				local target = Core.CurrentTargetPart

				if aimActive and target and target.Parent and (method == "FireServer" or method == "InvokeServer") then
					local activeKey = skillKey or Core.CurrentSkillKey
					if not (activeKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey) and not buddyActive) then
						local tp = (buddyActive or Core.CurrentToolCategory == "Sword") and target.Position or (Core.CurrentTargetPosition or target.Position)
						if tp and tp.X == tp.X then
							for i, v in ipairs(args) do
								if typeof(v) == "Vector3" then
									args[i] = tp
								elseif typeof(v) == "CFrame" and skillKey == "X" and buddyActive then
									args[i] = CFrame.new(tp)
								end
							end
							return oldNamecall(self, unpack(args))
						end
					end
				end

				return oldNamecall(self, ...)
			end))
		end)
	end
end

local function updateTargetCycle()
	pcall(function()
		Camera = Workspace.CurrentCamera or Camera
		local char = LocalPlayer and LocalPlayer.Character
		local lpHRP = char and getHRP(char)
		local buddyActive = Core.BuddySwordXAlwaysHit and Core.isBuddySword()

		if not lpHRP or (not Core.LockPlayer and not Core.PlayerAimEnabled and not Core.NPCAimEnabled and not Core.CameraLockEnabled and not buddyActive) then
			Core.CurrentTargetPart = nil
			Core.CurrentTargetRawPosition = nil
			Core.CurrentTargetPosition = nil
			Core.CurrentTargetCharacter = nil
			return
		end

		local part, pos, targetChar = nil, nil, nil
		if Core.PlayerAimEnabled or Core.LockPlayer or buddyActive then
			part, pos, targetChar = resolvePlayerTarget(lpHRP)
			if part then Core.CurrentTargetIsPlayer = true end
		end
		if not part and (Core.NPCAimEnabled or buddyActive) then
			part, pos, targetChar = resolveNPCTarget(lpHRP)
			if part then Core.CurrentTargetIsPlayer = false end
		end

		Core.CurrentTargetPart = part
		Core.CurrentTargetRawPosition = part and part.Position or nil
		Core.CurrentTargetPosition = buddyActive and (part and part.Position or nil) or pos
		Core.CurrentTargetCharacter = targetChar
		_G.DarlingSilentAimTarget = part
		_G.currentSilentAimTarget = part

		if part and (Core.CameraLockEnabled or buddyActive) then
			Core.snapToTarget(part, Core.CurrentTargetPosition or part.Position)
		end
	end)
end

function Core.startLoop()
	if Core.RenderConnection then return end
	Core.installHooks()
	Core.RenderConnection = RunService.RenderStepped:Connect(updateTargetCycle)
end

function Core.stopLoop()
	if Core.PlayerAimEnabled or Core.NPCAimEnabled or Core.LockPlayer or Core.CameraLockEnabled or (Core.BuddySwordXAlwaysHit and Core.isBuddySword()) then
		return
	end
	if Core.RenderConnection then
		Core.RenderConnection:Disconnect()
		Core.RenderConnection = nil
	end
	Core.CurrentTargetPart = nil
	Core.CurrentTargetRawPosition = nil
	Core.CurrentTargetPosition = nil
	Core.CurrentTargetCharacter = nil
end

local function setupCharacter(char)
	for _, c in ipairs(Core.CharConnections) do pcall(function() c:Disconnect() end) end
	Core.CharConnections = {}
	if not char then return end

	local function checkTool(child)
		if child:IsA("Tool") then
			Core.CurrentTool = child
			Core.CurrentToolCategory = Core.getToolCategory(child)
			if Core.BuddySwordXAlwaysHit and Core.isBuddySword(child) then
				Core.startLoop()
			end
		end
	end

	for _, child in ipairs(char:GetChildren()) do checkTool(child) end
	table.insert(Core.CharConnections, char.ChildAdded:Connect(checkTool))
	table.insert(Core.CharConnections, char.ChildRemoved:Connect(function(child)
		if child == Core.CurrentTool then
			Core.CurrentTool = nil
			Core.CurrentToolCategory = "Melee"
			Core.stopLoop()
		end
	end))

	local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
	if hum then
		table.insert(Core.CharConnections, hum.AnimationPlayed:Connect(function(track)
			if Core.BuddySwordXAlwaysHit and Core.isBuddySword() then
				local animName = string.lower(track.Name or "")
				if string.find(animName, "x", 1, true) or string.find(animName, "buddy", 1, true) or string.find(animName, "slash", 1, true) then
					Core.setCurrentSkillKey("X")
				end
			end
		end))
	end
end

if LocalPlayer then
	if LocalPlayer.Character then setupCharacter(LocalPlayer.Character) end
	LocalPlayer.CharacterAdded:Connect(setupCharacter)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	local map = {
		[Enum.KeyCode.Z] = "Z",
		[Enum.KeyCode.X] = "X",
		[Enum.KeyCode.C] = "C",
		[Enum.KeyCode.V] = "V",
		[Enum.KeyCode.F] = "F",
	}
	local mapped = input and input.KeyCode and map[input.KeyCode]
	if mapped then Core.setCurrentSkillKey(mapped) end
end)

_G.DarlingCombatCore = Core
if getgenv then pcall(function() getgenv().DarlingCombatCore = Core end) end
pcall(function() Core.installHooks() end)

return Core

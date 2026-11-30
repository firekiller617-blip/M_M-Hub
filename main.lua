-- Safe M_M HUB NPC Aimbot Patch (No game/__namecall/__index/ReplicatedStorage hooks)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local npcConn = nil

local function isAliveModel(model)
	if not model or not model:IsA("Model") then return false end
	local hum = model:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

local function getAimPart(model, preferredName)
	if not model then return nil end
	return model:FindFirstChild(preferredName or "Head")
		or model:FindFirstChild("HumanoidRootPart")
		or model:FindFirstChild("UpperTorso")
		or model:FindFirstChild("Torso")
		or model:FindFirstChildWhichIsA("BasePart")
end

local function findClosestNPC(maxRange)
	local char = LocalPlayer and LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end

	local enemiesFolder = Workspace:FindFirstChild("Enemies")
	if not enemiesFolder then return nil end

	local bestPart = nil
	local bestDist = maxRange or 1000
	local myPos = hrp.Position

	for _, npc in ipairs(enemiesFolder:GetChildren()) do
		if isAliveModel(npc) and not Players:GetPlayerFromCharacter(npc) then
			local part = getAimPart(npc, (MMHub and MMHub.Settings and MMHub.Settings.Aim and MMHub.Settings.Aim.Hitbox) or "Head")
			if part then
				local dist = (part.Position - myPos).Magnitude
				if dist <= bestDist then
					bestDist = dist
					bestPart = part
				end
			end
		end
	end

	return bestPart
end

local function setSafeNPCAim(enabled)
	if npcConn then
		npcConn:Disconnect()
		npcConn = nil
	end

	if not enabled then
		_G.currentSilentAimTarget = nil
		if _G.DarlingCombatCore then
			_G.DarlingCombatCore.NPCAimEnabled = false
			_G.DarlingCombatCore.CurrentTargetPart = nil
		end
		return
	end

	if _G.DarlingCombatCore then
		_G.DarlingCombatCore.NPCAimEnabled = true
	end

	local lastTick = 0
	npcConn = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if (now - lastTick) < 0.1 then return end
		lastTick = now

		local range = (MMHub and MMHub.Settings and MMHub.Settings.Aim and MMHub.Settings.Aim.MaxRange) or 1000
		local targetPart = findClosestNPC(range)

		_G.currentSilentAimTarget = targetPart
		if _G.DarlingCombatCore then
			_G.DarlingCombatCore.CurrentTargetPart = targetPart
			_G.DarlingCombatCore.CurrentTargetRawPosition = targetPart and targetPart.Position or nil
			_G.DarlingCombatCore.CurrentTargetPosition = targetPart and targetPart.Position or nil
			_G.DarlingCombatCore.CurrentTargetCharacter = targetPart and targetPart.Parent or nil
		end
	end)
end

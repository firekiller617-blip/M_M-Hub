--!strict
-- ETHEREAL BOUNTY v3.7.0 :: Working UI Controls + Reliable Move & Skill Execution (by firekiller)

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualInputManager = game:GetService("VirtualInputManager")
local Stats = game:GetService("Stats")

export type RuntimeState = "Idle" | "Hunting" | "Panic" | "Hopping"
export type AimPriority = "Nearest" | "Low HP" | "Looking At Me"

local EtherealBounty = {
	Name = "ETHEREAL BOUNTY",
	Version = "3.7.0",
	State = ("Idle" :: RuntimeState),
	Setup = {
		["PC-er"] = false,
		["Team"] = "Pirates",
		["Auto Team"] = {
			["Enabled"] = false,
			["Lock"] = {
				["Pirate"] = { 0, 30000000 },
				["Marines"] = { 0, 30000000 },
			},
		},
		["Panic % Health"] = { 35, 55 },
		["Chatting"] = {},
		["Lock Cam"] = false,
		["Hop Region"] = "Singapore",
		["Min Bounty"] = 0,
		["Max Bounty"] = 100000000,
		["Random Y Tween"] = false,
		["Click Delay"] = 0.09,
	},
	Hunter = {
		["Auto Bounty"] = true,
		["Auto Attack"] = true,
		["Aimbot"] = true,
		["NPC Aimbot"] = false,
		["Aim Mode"] = "360", -- "360" | "FOV" | "180"
		["Aim Priority"] = ("Nearest" :: AimPriority),
		["Target Part"] = "HumanoidRootPart", -- "Head" | "HumanoidRootPart"
		["Selected Target"] = "",
		["Move Mode"] = "Instant TP", -- "Instant TP" | "Fly"
		["Use Blade F On TP"] = true,
		["Fly Speed"] = 280,
		["Void Move"] = false,
		["Void Skill Category"] = "Blox Fruit",
		["Void Skill Key"] = "C",
		["Auto V3"] = true,
		["Auto V4"] = true,
		["Auto Haki"] = true,
		["Auto Observation"] = true,
		["Level Range"] = 500,
		["Max Range"] = 1000,
		["Auto Hop"] = true,
		["Hop On Empty"] = true,
		["Hop Minutes"] = 5,
		["Auto Load AFK"] = true,
		["Ignore"] = {
			["Fruit"] = { "Meme-Meme" },
			["Timer"] = 72,
			["V4"] = false,
		},
		["Gun Mode"] = false,
		["Predict Move"] = true,
		["Prediction Amount"] = 0.12,
		["Hit And Run"] = false,
		["Random Position"] = false,
	},
	FOV = {
		["Enabled"] = false,
		["Radius"] = 150,
		["Thickness"] = 2,
		["Mode"] = "Center", -- "Center" | "Mouse"
		["Rainbow"] = true,
	},
	ESP = {
		["Enabled"] = true,
		["Style"] = "2D Boxes",
		["Boxes"] = true,
		["Names"] = true,
		["Health"] = true,
		["Distance"] = true,
		["Fruit"] = true,
		["Bounty"] = true,
		["Level"] = true,
		["Tool"] = true,
		["PvPStatus"] = true,
		["Chams"] = false,
		["Tracers"] = false,
	},
	Booster = {
		["Hide Gui"] = false,
		["Showcase Mode"] = false,
		["White Screen"] = false,
		["Hide Map"] = false,
	},
	Skills = {
		["Melee"] = {
			["Enabled"] = { true, true },
			["Z"] = { true, 0.04, 0.08 },
			["X"] = { true, 0.04, 0.08 },
			["C"] = { true, 0.04, 0.08 },
		},
		["Sword"] = {
			["Enabled"] = { true, true },
			["Z"] = { true, 0.04, 0.08 },
			["X"] = { true, 0.04, 0.08 },
		},
		["Blox Fruit"] = {
			["Enabled"] = { true, true },
			["Z"] = { true, 0.04, 0.08 },
			["X"] = { true, 0.04, 0.08 },
			["C"] = { true, 0.04, 0.08 },
			["V"] = { true, 0.06, 0.10 },
			["F"] = { true, 0.04, 0.08 },
		},
		["Gun"] = {
			["Enabled"] = { true, true },
			["Z"] = { true, 0.04, 0.08 },
			["X"] = { true, 0.04, 0.08 },
		},
	},
	Macro = {
		["Enabled"] = true,
		["Skills"] = {
			[1] = { "Melee", { "Z", "X", "C" } },
			[2] = { "Sword", { "Z", "X" } },
			[3] = { "Blox Fruit", { "Z", "X", "C", "V", "F" } },
			[4] = { "Gun", { "Z", "X" } },
		},
	},
	Counter = {
		["Enabled"] = true,
		["Webhook"] = {
			["Enabled"] = false,
			["Url"] = "",
		},
		["Theme"] = {
			["Character"] = "Yae",
			["Custom"] = {
				["Enabled"] = false,
				["Config"] = {
					["Background"] = "",
					["Character"] = "",
					["Icon"] = "",
					["Button Image"] = "",
					["Color"] = {
						["Text"] = Color3.fromRGB(255, 255, 255),
						["Stroke"] = Color3.fromRGB(255, 255, 255),
					},
				},
			},
		},
	},
}

local lp = Players.LocalPlayer
local parentGui: Instance = CoreGui
pcall(function()
	local g = (gethui :: any)()
	if g then
		parentGui = g
	end
end)
if parentGui == CoreGui and lp then
	local pg = lp:FindFirstChildOfClass("PlayerGui") or lp:WaitForChild("PlayerGui", 3)
	if pg and not pcall(function() return CoreGui:GetChildren() end) then
		parentGui = pg
	end
end

local function safeParentScreenGui(sg: ScreenGui): boolean
	if not sg then
		return false
	end
	if gethui then
		local ok, h = pcall(gethui)
		if ok and h and typeof(h) == "Instance" then
			local okP = pcall(function() sg.Parent = h end)
			if okP and sg.Parent == h then
				return true
			end
		end
	end
	if lp then
		local pg = lp:FindFirstChildOfClass("PlayerGui") or lp:FindFirstChild("PlayerGui")
		if pg then
			local okP = pcall(function() sg.Parent = pg end)
			if okP and sg.Parent == pg then
				return true
			end
		end
	end
	if CoreGui then
		local okP = pcall(function() sg.Parent = CoreGui end)
		if okP and sg.Parent == CoreGui then
			return true
		end
	end
	return sg.Parent ~= nil
end

-- ============================================================================
-- 1. DARLING COMBAT CORE + BLACKLIST + PLAYER/NPC AIMBOT
-- ============================================================================
local SKILL_KEYS = { "Z", "X", "C", "V", "F", "TAP" }
local WEAPON_CYCLE = { "Melee", "Sword", "Blox Fruit", "Gun" }
local KEY_MAP: { [string]: Enum.KeyCode } = {
	Z = Enum.KeyCode.Z,
	X = Enum.KeyCode.X,
	C = Enum.KeyCode.C,
	V = Enum.KeyCode.V,
	F = Enum.KeyCode.F,
}

local Core: { [string]: any } = {
	PlayerAimEnabled = true,
	NPCAimEnabled = false,
	TeamCheck = false,

	AimMode = "360",
	TargetPriority = "Nearest",
	TargetPart = "HumanoidRootPart",
	TargetHitbox = "HumanoidRootPart",
	SelectedPlayer = nil,
	MaxRange = 1000,
	PredictionEnabled = true,
	PredictionAmount = 0.12,

	FOV = {
		Visible = false,
		Radius = 150,
		Mode = "Center",
		Color = Color3.fromRGB(255, 255, 255),
		Thickness = 2,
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

local Blacklist = {}
function Blacklist.set(category: string, key: string, state: boolean)
	local cat = if category == "Blox Fruit" then "Fruit" else category
	if Core.BlacklistedKeys[cat] and Core.BlacklistedKeys[cat][key] ~= nil then
		Core.BlacklistedKeys[cat][key] = (state == true)
	end
end
function Blacklist.get(category: string, key: string): boolean
	local cat = if category == "Blox Fruit" then "Fruit" else category
	return (Core.BlacklistedKeys[cat] and Core.BlacklistedKeys[cat][key]) == true
end

function Core.getToolCategory(tool: Instance?): string
	if not tool or not tool:IsA("Tool") then
		return "Melee"
	end
	local tip = string.lower(tool.ToolTip or "")
	if string.find(tip, "melee", 1, true) then return "Melee" end
	if string.find(tip, "sword", 1, true) then return "Sword" end
	if string.find(tip, "fruit", 1, true) then return "Fruit" end
	if string.find(tip, "gun", 1, true) then return "Gun" end

	local name = string.lower(tool.Name)
	local gunNames = { "guitar", "rifle", "cannon", "gun", "slingshot", "kabucha", "bow", "pistol", "musket", "flintlock" }
	for _, g in ipairs(gunNames) do
		if string.find(name, g, 1, true) then
			return "Gun"
		end
	end

	local meleeNames = { "claw", "godhuman", "superhuman", "talon", "step", "karate", "breath", "kung fu", "combat", "fist", "sanguine", "melee", "fighting" }
	for _, m in ipairs(meleeNames) do
		if string.find(name, m, 1, true) then
			return "Melee"
		end
	end

	if tool.ToolTip == "Blox Fruit" or string.find(name, "fruit", 1, true) or string.find(name, "blade", 1, true) or string.find(name, "-", 1, true) then
		return "Fruit"
	end

	return "Sword"
end

function Core.isKeyBlacklisted(category: string?, key: string?): boolean
	if not key then
		return false
	end
	local cat = category or Core.CurrentToolCategory or "Melee"
	if cat == "Blox Fruit" then
		cat = "Fruit"
	end
	if Core.BlacklistedKeys[cat] and Core.BlacklistedKeys[cat][key] == true then
		return true
	end
	if (key == "V" or key == "F" or key == "TAP") and Core.BlacklistedKeys.Fruit and Core.BlacklistedKeys.Fruit[key] == true then
		return true
	end
	return false
end

function Core.isPlayerBlacklisted(player: Player?): boolean
	if not player then
		return false
	end
	local bl = rawget(_G, "DarlingBlacklistedPlayers")
	if typeof(bl) == "table" then
		return bl[player.UserId] == true or bl[player.Name] == true
	end
	return false
end

local function isAlive(char: Model?): boolean
	if not char then
		return false
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

local function getHRP(char: Model?): BasePart?
	if not char then
		return nil
	end
	return (char:FindFirstChild("HumanoidRootPart")
		or char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("Torso")
		or char:FindFirstChild("Head")) :: BasePart?
end

local function getEntityPart(char: Model?): BasePart?
	if not char then
		return nil
	end
	local prefPart = Core.TargetHitbox or Core.TargetPart or "HumanoidRootPart"
	return (char:FindFirstChild(prefPart)
		or char:FindFirstChild("HumanoidRootPart")
		or char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("Torso")
		or char:FindFirstChild("Head")
		or char:FindFirstChildWhichIsA("BasePart")) :: BasePart?
end

local function isSilentAimAlly(player: Player?): boolean
	if not player or not lp then
		return false
	end
	local pg = lp:FindFirstChild("PlayerGui")
	local main = pg and pg:FindFirstChild("Main")
	local allies = main and main:FindFirstChild("Allies")
	local container = allies and allies:FindFirstChild("Container")
	local innerAllies = container and container:FindFirstChild("Allies")
	local sf = innerAllies and innerAllies:FindFirstChild("ScrollingFrame")
	local frame = sf and sf:FindFirstChild("Frame")
	return frame ~= nil and frame:FindFirstChild(player.Name) ~= nil
end

local function isEnemy(targetPlayer: Player?): boolean
	if not targetPlayer or targetPlayer == lp then
		return false
	end
	if Core.isPlayerBlacklisted(targetPlayer) or isSilentAimAlly(targetPlayer) then
		return false
	end
	local myTeam = lp and lp.Team
	local targetTeam = targetPlayer.Team
	if Core.TeamCheck and myTeam and targetTeam and myTeam == targetTeam then
		return false
	end
	if myTeam and targetTeam and myTeam.Name == "Marines" and targetTeam.Name == "Marines" then
		return false
	end
	return true
end

function Core.getFOVCenter(): Vector2
	local cam = Workspace.CurrentCamera
	if Core.FOV.Mode == "Mouse" and not UserInputService.TouchEnabled then
		local p = UserInputService:GetMouseLocation()
		if p.X > 0 and p.Y > 0 then
			return p
		end
	end
	local vp = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	return Vector2.new(vp.X / 2, vp.Y / 2)
end

function Core.getFOVRadius(): number
	return tonumber(Core.FOV.Radius) or 150
end

function Core.predictPosition(targetPart: BasePart?): Vector3?
	if not targetPart then
		return nil
	end
	local char = targetPart.Parent :: Model?
	if not isAlive(char) then
		return targetPart.Position
	end

	local isSword = (Core.CurrentToolCategory == "Sword")
		or (Core.CurrentTool and (string.find(Core.CurrentTool.Name, "Sword", 1, true) or string.find(Core.CurrentTool.Name, "Buddy", 1, true)))
	if isSword or Core.PredictionEnabled == false then
		return targetPart.Position
	end

	local hrp = ((char and char:FindFirstChild("HumanoidRootPart")) or targetPart) :: BasePart
	local vel = hrp.AssemblyLinearVelocity
	if vel.Magnitude < 1 then
		vel = hrp.Velocity
	end
	local speed = vel.Magnitude
	if speed < 4 then
		Core.LastVelocity = nil
		Core.LastDirection = nil
		return targetPart.Position
	end

	local currentDir = vel.Unit
	if Core.LastDirection and Core.LastDirection:Dot(currentDir) < 0.65 then
		Core.LastVelocity = nil
		Core.LastDirection = nil
		return targetPart.Position
	end

	Core.LastDirection = currentDir
	Core.LastVelocity = vel

	local ping = 0
	pcall(function()
		local serverStats = Stats.Network:FindFirstChild("ServerStatsItem")
		local pingItem = serverStats and serverStats:FindFirstChild("Data Ping")
		if pingItem and (pingItem :: any).GetValue then
			ping = (pingItem :: any):GetValue() / 1000
		end
	end)
	ping = math.clamp(ping, 0, 0.25)

	local factor = (tonumber(Core.PredictionAmount) or 0.12) + ping
	if speed > 100 then
		factor = math.min(factor, 0.14)
	end

	return targetPart.Position + (vel * factor)
end

local function resolvePlayerTarget(lpHRP: BasePart): (BasePart?, Vector3?, Model?, Player?)
	local cam = Workspace.CurrentCamera
	local maxRange = tonumber(Core.MaxRange) or 1000
	local aimMode = tostring(Core.AimMode or "360")
	local fovCenter = Core.getFOVCenter()
	local fovRadius = Core.getFOVRadius()
	local priority = tostring(Core.TargetPriority or "Nearest")
	local myPos = lpHRP.Position

	if Core.SelectedPlayer and Core.SelectedPlayer ~= lp and Core.SelectedPlayer.Character and isAlive(Core.SelectedPlayer.Character) then
		local part = getEntityPart(Core.SelectedPlayer.Character)
		if part and (part.Position - myPos).Magnitude <= maxRange then
			return part, Core.predictPosition(part), Core.SelectedPlayer.Character, Core.SelectedPlayer
		end
	end

	if Core.LockPlayer and Core.LockedTargetPlayer and Core.LockedTargetPlayer ~= lp and Core.LockedTargetPlayer.Character and isAlive(Core.LockedTargetPlayer.Character) and not Core.isPlayerBlacklisted(Core.LockedTargetPlayer) then
		local part = getEntityPart(Core.LockedTargetPlayer.Character)
		if part and (part.Position - myPos).Magnitude <= maxRange then
			return part, Core.predictPosition(part), Core.LockedTargetPlayer.Character, Core.LockedTargetPlayer
		else
			Core.LockedTargetPlayer = nil
		end
	end

	local bestPart: BasePart? = nil
	local bestScore = math.huge
	local bestChar: Model? = nil
	local bestPlayer: Player? = nil

	for _, pl in ipairs(Players:GetPlayers()) do
		if pl ~= lp and isEnemy(pl) and not Core.isPlayerBlacklisted(pl) and pl.Character and isAlive(pl.Character) then
			local part = getEntityPart(pl.Character)
			if part then
				local worldDist = (part.Position - myPos).Magnitude
				if worldDist <= maxRange then
					local allowed = false
					local distScore = worldDist

					if aimMode == "FOV" and cam then
						local screenPos, onScreen = cam:WorldToViewportPoint(part.Position)
						if onScreen and screenPos.Z > 0 then
							local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - fovCenter).Magnitude
							if screenDist <= fovRadius then
								allowed = true
								distScore = screenDist
							end
						end
					elseif aimMode == "180" then
						local dir = (part.Position - myPos).Unit
						if lpHRP.CFrame.LookVector:Dot(dir) >= 0 then
							allowed = true
							distScore = worldDist
						end
					else
						allowed = true
						distScore = worldDist
					end

					if allowed then
						local score = distScore
						if priority == "Low HP" then
							local hum = pl.Character:FindFirstChildOfClass("Humanoid")
							score = if hum then hum.Health else distScore
						elseif priority == "Looking At Me" then
							local plHRP = getHRP(pl.Character)
							if plHRP then
								local toMe = (myPos - plHRP.Position).Unit
								score = 1 - plHRP.CFrame.LookVector:Dot(toMe)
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
		return bestPart, Core.predictPosition(bestPart), bestChar, bestPlayer
	end
	return nil, nil, nil, nil
end

local function resolveNPCTarget(lpHRP: BasePart): (BasePart?, Vector3?, Model?)
	local cam = Workspace.CurrentCamera
	local maxRange = tonumber(Core.MaxRange) or 1000
	local aimMode = tostring(Core.AimMode or "360")
	local fovCenter = Core.getFOVCenter()
	local fovRadius = Core.getFOVRadius()
	local myPos = lpHRP.Position

	local closestPart: BasePart? = nil
	local shortestDist = math.huge
	local targetChar: Model? = nil

	local nonCombat = { "quest", "dealer", "shop", "spawn", "trainer", "boat", "blacksmith", "recruiter", "hunter", "luxury", "garrick" }
	local function isAttackableEnemy(entity: Instance): boolean
		if not entity or not entity:IsA("Model") then
			return false
		end
		if Players:GetPlayerFromCharacter(entity) then
			return false
		end
		if not isAlive(entity) then
			return false
		end
		if entity:FindFirstChildWhichIsA("Dialog") or entity:FindFirstChildWhichIsA("ClickDetector") then
			return false
		end
		local lowerName = string.lower(entity.Name)
		for _, kw in ipairs(nonCombat) do
			if string.find(lowerName, kw, 1, true) then
				return false
			end
		end
		return true
	end

	local folders = {
		Workspace:FindFirstChild("Enemies"),
		Workspace:FindFirstChild("Characters"),
	}
	for _, f in ipairs(folders) do
		if f then
			for _, entity in ipairs(f:GetChildren()) do
				if isAttackableEnemy(entity) then
					local part = getEntityPart(entity :: Model)
					if part then
						local worldDist = (part.Position - myPos).Magnitude
						if worldDist <= maxRange then
							if aimMode == "FOV" and cam then
								local screenPos, onScreen = cam:WorldToViewportPoint(part.Position)
								if onScreen and screenPos.Z > 0 then
									local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - fovCenter).Magnitude
									if screenDist <= fovRadius and screenDist < shortestDist then
										shortestDist = screenDist
										closestPart = part
										targetChar = entity :: Model
									end
								end
							elseif aimMode == "180" then
								local dir = (part.Position - myPos).Unit
								if lpHRP.CFrame.LookVector:Dot(dir) >= 0 and worldDist < shortestDist then
									shortestDist = worldDist
									closestPart = part
									targetChar = entity :: Model
								end
							else
								if worldDist < shortestDist then
									shortestDist = worldDist
									closestPart = part
									targetChar = entity :: Model
								end
							end
						end
					end
				end
			end
		end
	end

	if closestPart then
		return closestPart, Core.predictPosition(closestPart), targetChar
	end
	return nil, nil, nil
end

local lastFaceTargetTick = 0
function Core.faceTarget(targetPos: Vector3?)
	if not targetPos then
		return
	end
	local now = os.clock()
	if (now - lastFaceTargetTick) < 0.08 then
		return
	end
	lastFaceTargetTick = now
	pcall(function()
		local char = lp and lp.Character
		local hrp = char and getHRP(char)
		if not hrp or not hrp.Parent then
			return
		end
		local currentPos = hrp.Position
		local diff = Vector3.new(targetPos.X, currentPos.Y, targetPos.Z) - currentPos
		if diff.Magnitude < 0.4 then
			return
		end
		local look = diff.Unit
		if look.X == look.X and look.Z == look.Z then
			hrp.CFrame = hrp.CFrame:Lerp(CFrame.lookAt(currentPos, currentPos + look, Vector3.new(0, 1, 0)), 0.7)
		end
	end)
end

function Core.setCurrentSkillKey(key: string?)
	Core.CurrentSkillKey = key
	Core.LastSkillTime = os.clock()

	if (Core.PlayerAimEnabled or Core.NPCAimEnabled) and Core.CurrentTargetPart and not Core.isKeyBlacklisted(Core.CurrentToolCategory, key) then
		local pos = Core.CurrentTargetPosition or Core.CurrentTargetPart.Position
		task.spawn(function()
			Core.faceTarget(pos)
		end)
	end

	task.spawn(function()
		local captured = Core.LastSkillTime
		task.wait(1.2)
		if Core.LastSkillTime == captured and Core.CurrentSkillKey == key then
			Core.CurrentSkillKey = nil
		end
	end)
end

local function getSkillKeyFromArgs(args: { any }): string?
	for _, arg in ipairs(args) do
		if typeof(arg) == "string" and table.find(SKILL_KEYS, arg) then
			return arg
		end
	end
	return nil
end

function Core.installHooks()
	if Core.IsHooked then
		return
	end
	Core.IsHooked = true

	local mouse = lp and lp:GetMouse()
	local function getRedirectPos(): Vector3?
		local target = Core.CurrentTargetPart or rawget(_G, "currentSilentAimTarget") or rawget(_G, "DarlingSilentAimTarget")
		if not target or not (Core.LockPlayer or Core.PlayerAimEnabled or Core.NPCAimEnabled) then
			return nil
		end
		local activeKey = Core.CurrentSkillKey
		if activeKey and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey) then
			return nil
		end
		local isSword = (Core.CurrentToolCategory == "Sword")
			or (Core.CurrentTool and (string.find(Core.CurrentTool.Name, "Sword", 1, true) or string.find(Core.CurrentTool.Name, "Buddy", 1, true)))
		local tp = if isSword then Core.CurrentTargetRawPosition else (Core.CurrentTargetPosition or (target and target.Position) or Core.CurrentTargetRawPosition)
		if typeof(tp) == "Vector3" and tp.X == tp.X then
			return tp
		end
		return nil
	end

	if mouse and hookmetamethod then
		pcall(function()
			local oldIndex: any
			oldIndex = hookmetamethod(game, "__index", newcclosure(function(self: any, key: any)
				if self ~= mouse or (checkcaller and checkcaller()) then
					return oldIndex(self, key)
				end
				if key ~= "Hit" and key ~= "Target" and key ~= "UnitRay" and key ~= "Origin" and key ~= "Direction" then
					return oldIndex(self, key)
				end
				local tp = getRedirectPos()
				local target = Core.CurrentTargetPart
				if tp and target then
					local cam = Workspace.CurrentCamera
					local cp = if cam then cam.CFrame.Position else Vector3.zero
					if key == "Hit" then
						return CFrame.new(tp)
					elseif key == "Target" then
						return target
					elseif key == "UnitRay" then
						local diff = tp - cp
						if diff.Magnitude > 0.01 then
							return Ray.new(cp, diff.Unit)
						end
					elseif key == "Origin" then
						return CFrame.new(cp, tp)
					elseif key == "Direction" then
						local diff = tp - cp
						if diff.Magnitude > 0.01 then
							return diff.Unit
						end
					end
				end
				return oldIndex(self, key)
			end))
		end)
	end

	local function hookMouseModule()
		local mouseModInstance = ReplicatedStorage:FindFirstChild("Mouse")
		if not mouseModInstance then
			return
		end
		pcall(function()
			local mouseMod = require(mouseModInstance)
			if typeof(mouseMod) == "table" then
				local realStore: { [string]: any } = {
					Hit = rawget(mouseMod, "Hit"),
					Target = rawget(mouseMod, "Target"),
				}
				local mmt = getrawmetatable(mouseMod) or {}
				pcall(setreadonly, mmt, false)
				rawset(mouseMod, "Hit", nil)
				rawset(mouseMod, "Target", nil)
				mmt.__index = function(self: any, key: any)
					local tp = getRedirectPos()
					if tp then
						if key == "Hit" then return CFrame.new(tp) end
						if key == "Target" then return Core.CurrentTargetPart end
					end
					return realStore[key] or rawget(self, key)
				end
				mmt.__newindex = function(self: any, key: any, value: any)
					if key == "Hit" or key == "Target" then
						realStore[key] = value
					else
						rawset(self, key, value)
					end
				end
				setmetatable(mouseMod, mmt)
				pcall(setreadonly, mmt, true)
			end
		end)
	end
	hookMouseModule()

	if hookmetamethod then
		pcall(function()
			local oldNamecall: any
			oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self: any, ...)
				local method = getnamecallmethod()
				local args = { ... }

				if args[1] == "TAP" then
					return oldNamecall(self, ...)
				end

				local skillKey = getSkillKeyFromArgs(args)
				if skillKey then
					Core.setCurrentSkillKey(skillKey)
				end

				local activeKey = skillKey or Core.CurrentSkillKey
				local blocked = activeKey ~= nil and Core.isKeyBlacklisted(Core.CurrentToolCategory, activeKey)
				local tp = if not blocked then getRedirectPos() else nil

				if tp and (method == "FireServer" or method == "InvokeServer") then
					local sName = tostring(self)
					if sName == "RemoteEvent" or sName == "CommE" or sName == "RemoteFunction" or sName == "CommF_" then
						for i, v in ipairs(args) do
							if typeof(v) == "Vector3" then
								args[i] = tp
							end
						end
						if method == "InvokeServer" and typeof(args[1]) == "string" and table.find(SKILL_KEYS, args[1]) then
							args[2] = tp
						end
					end
				end

				return oldNamecall(self, unpack(args))
			end))
		end)
	end
end

local lastTargetScanTick = 0
local TARGET_SCAN_INTERVAL = 0.08

function Core.updateTargetCycle()
	pcall(function()
		local char = lp and lp.Character
		local lpHRP = char and getHRP(char)

		if not lpHRP or (not Core.LockPlayer and not Core.PlayerAimEnabled and not Core.NPCAimEnabled) then
			Core.CurrentTargetPart = nil
			Core.CurrentTargetRawPosition = nil
			Core.CurrentTargetPosition = nil
			Core.CurrentTargetCharacter = nil
			rawset(_G, "DarlingSilentAimTarget", nil)
			rawset(_G, "currentSilentAimTarget", nil)
			return
		end

		local maxRange = tonumber(Core.MaxRange) or 1000
		local now = os.clock()

		if Core.LockPlayer then
			if not Core.LockedTargetPlayer or not isAlive(Core.LockedTargetPlayer.Character) then
				local myPos = lpHRP.Position
				local closestPlayer: Player? = nil
				local closestDist = maxRange
				for _, p in ipairs(Players:GetPlayers()) do
					if p ~= lp and isEnemy(p) and not Core.isPlayerBlacklisted(p) and p.Character and isAlive(p.Character) then
						local pHRP = getHRP(p.Character)
						if pHRP then
							local d = (pHRP.Position - myPos).Magnitude
							if d < closestDist then
								closestDist = d
								closestPlayer = p
							end
						end
					end
				end
				Core.LockedTargetPlayer = closestPlayer
			end

			if Core.LockedTargetPlayer and isAlive(Core.LockedTargetPlayer.Character) then
				local tPart = getEntityPart(Core.LockedTargetPlayer.Character)
				if tPart then
					Core.CurrentTargetPart = tPart
					Core.CurrentTargetRawPosition = tPart.Position
					Core.CurrentTargetPosition = Core.predictPosition(tPart)
					Core.CurrentTargetCharacter = Core.LockedTargetPlayer.Character
					Core.CurrentTargetIsPlayer = true
					rawset(_G, "DarlingSilentAimTarget", tPart)
					rawset(_G, "currentSilentAimTarget", tPart)

					if EtherealBounty.Setup["Lock Cam"] then
						local cam = Workspace.CurrentCamera
						if cam then
							local camPos = cam.CFrame.Position
							local aimPos = tPart.Position + Vector3.new(0, 1.5, 0)
							if (aimPos - camPos).Magnitude > 0.5 then
								cam.CFrame = CFrame.lookAt(camPos, aimPos)
							end
						end
					end
					return
				end
			else
				Core.LockedTargetPlayer = nil
			end
		end

		local curPart: BasePart? = Core.CurrentTargetPart
		local curChar: Model? = Core.CurrentTargetCharacter
		if curPart and curPart.Parent and curChar and curChar.Parent and isAlive(curChar) and (curPart.Position - lpHRP.Position).Magnitude <= (maxRange + 50) then
			if not (Core.PlayerAimEnabled and not Core.CurrentTargetIsPlayer) and (now - lastTargetScanTick) < TARGET_SCAN_INTERVAL then
				Core.CurrentTargetRawPosition = curPart.Position
				Core.CurrentTargetPosition = Core.predictPosition(curPart)
				return
			end
		end

		lastTargetScanTick = now
		local targetPart: BasePart? = nil
		local predictedPos: Vector3? = nil
		local targetChar: Model? = nil

		if Core.PlayerAimEnabled then
			targetPart, predictedPos, targetChar = resolvePlayerTarget(lpHRP)
			if targetPart then
				Core.CurrentTargetIsPlayer = true
			end
		end

		if not targetPart and Core.NPCAimEnabled then
			targetPart, predictedPos, targetChar = resolveNPCTarget(lpHRP)
			if targetPart then
				Core.CurrentTargetIsPlayer = false
			end
		end

		Core.CurrentTargetPart = targetPart
		Core.CurrentTargetRawPosition = if targetPart then targetPart.Position else nil
		Core.CurrentTargetPosition = predictedPos
		Core.CurrentTargetCharacter = targetChar
		rawset(_G, "DarlingSilentAimTarget", targetPart)
		rawset(_G, "currentSilentAimTarget", targetPart)
	end)
end

local function setupCharacter(char: Model)
	for _, c in ipairs(Core.CharConnections) do
		pcall(function() (c :: RBXScriptConnection):Disconnect() end)
	end
	Core.CharConnections = {}

	local function checkTool(child: Instance)
		if child:IsA("Tool") then
			Core.CurrentTool = child
			Core.CurrentToolCategory = Core.getToolCategory(child)
			Core.CurrentSkillKey = nil
			table.insert(Core.CharConnections, child.AncestryChanged:Connect(function(_, parent)
				if not parent and Core.CurrentTool == child then
					Core.CurrentTool = nil
				end
			end))
		end
	end

	for _, child in ipairs(char:GetChildren()) do
		checkTool(child)
	end
	table.insert(Core.CharConnections, char.ChildAdded:Connect(checkTool))
	table.insert(Core.CharConnections, char.ChildRemoved:Connect(function(child)
		if child == Core.CurrentTool then
			Core.CurrentTool = nil
		end
	end))
end

if lp then
	lp.CharacterAdded:Connect(setupCharacter)
	if lp.Character then
		setupCharacter(lp.Character)
	end
end

UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if processed then
		return
	end
	local kMap: { [Enum.KeyCode]: string } = {
		[Enum.KeyCode.Z] = "Z",
		[Enum.KeyCode.X] = "X",
		[Enum.KeyCode.C] = "C",
		[Enum.KeyCode.V] = "V",
		[Enum.KeyCode.F] = "F",
	}
	if input and input.KeyCode and kMap[input.KeyCode] then
		Core.setCurrentSkillKey(kMap[input.KeyCode])
	end
end)

rawset(_G, "DarlingCombatCore", Core)
pcall(function()
	Core.installHooks()
end)

-- ============================================================================
-- 2. FOV CIRCLE MODULE
-- ============================================================================
local FOVModule = {}
local fovEnabled = false
local fovOverlayGui: ScreenGui? = nil
local fovRingFrame: Frame? = nil
local fovRingStroke: UIStroke? = nil
local fovRingGradient: UIGradient? = nil
local drawingCircle: any = nil
local hasDrawing = (typeof(Drawing) == "table" or typeof(Drawing) == "userdata") and (typeof((Drawing :: any).new) == "function")

local function makeRainbowSequence(): ColorSequence
	local kps: { ColorSequenceKeypoint } = {}
	for i = 0, 6 do
		table.insert(kps, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 0.85, 1)))
	end
	return ColorSequence.new(kps)
end

local function makeSolidSequence(color: Color3): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, color),
		ColorSequenceKeypoint.new(1, color),
	})
end

local function cleanupFovGui()
	if fovOverlayGui then
		pcall(function() fovOverlayGui:Destroy() end)
		fovOverlayGui = nil
	end
	fovRingFrame = nil
	fovRingStroke = nil
	fovRingGradient = nil
end

local function buildFovGui(): boolean
	if fovOverlayGui and fovOverlayGui.Parent and fovRingFrame and fovRingFrame.Parent then
		return true
	end
	cleanupFovGui()

	local sg = Instance.new("ScreenGui")
	sg.Name = "EtherealBounty_FOV"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.DisplayOrder = 100000
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local frame = Instance.new("Frame")
	frame.Name = "Ring"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Active = false
	frame.Size = UDim2.fromOffset(Core.FOV.Radius * 2, Core.FOV.Radius * 2)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Parent = sg

	Instance.new("UICorner", frame).CornerRadius = UDim.new(1, 0)

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = Core.FOV.Thickness
	stroke.Color = if EtherealBounty.FOV.Rainbow then Color3.fromRGB(255, 255, 255) else Core.FOV.Color
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = frame

	local gradient = Instance.new("UIGradient")
	gradient.Color = if EtherealBounty.FOV.Rainbow then makeRainbowSequence() else makeSolidSequence(Core.FOV.Color)
	gradient.Parent = stroke

	if not safeParentScreenGui(sg) then
		return false
	end
	fovOverlayGui = sg
	fovRingFrame = frame
	fovRingStroke = stroke
	fovRingGradient = gradient
	return true
end

function FOVModule.enable()
	fovEnabled = true
	Core.FOV.Visible = true
	buildFovGui()
end

function FOVModule.disable()
	fovEnabled = false
	Core.FOV.Visible = false
	if drawingCircle then
		pcall(function() drawingCircle.Visible = false end)
	end
	cleanupFovGui()
end

function FOVModule.stepRender()
	if not fovEnabled then
		return
	end
	local showRing = string.upper(tostring(Core.AimMode)) == "FOV"
	if not showRing then
		if fovRingFrame then fovRingFrame.Visible = false end
		if drawingCircle then pcall(function() drawingCircle.Visible = false end) end
		return
	end

	local activeColor = Core.FOV.Color
	if EtherealBounty.FOV.Rainbow then
		activeColor = Color3.fromHSV((os.clock() * 0.25) % 1, 0.85, 1)
		if fovRingGradient then
			fovRingGradient.Rotation = (os.clock() * 90) % 360
		end
	end
	if fovRingStroke then
		fovRingStroke.Color = activeColor
		fovRingStroke.Thickness = Core.FOV.Thickness
	end
	if fovRingFrame then
		fovRingFrame.Size = UDim2.fromOffset(Core.FOV.Radius * 2, Core.FOV.Radius * 2)
		fovRingFrame.Visible = true
	end

	local cam = Workspace.CurrentCamera
	local vp = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	local screenPos = Vector2.new(vp.X / 2, vp.Y / 2)
	if not UserInputService.TouchEnabled and Core.FOV.Mode == "Mouse" then
		local m = UserInputService:GetMouseLocation()
		if m.X > 0 and m.Y > 0 then
			screenPos = m
			if fovRingFrame then
				fovRingFrame.Position = UDim2.fromOffset(m.X, m.Y)
			end
		end
	elseif fovRingFrame then
		fovRingFrame.Position = UDim2.fromScale(0.5, 0.5)
	end

	if hasDrawing then
		if not drawingCircle then
			pcall(function()
				drawingCircle = (Drawing :: any).new("Circle")
				drawingCircle.Filled = false
				drawingCircle.Transparency = 1
			end)
		end
		if drawingCircle then
			pcall(function()
				drawingCircle.Visible = true
				drawingCircle.Radius = Core.FOV.Radius
				drawingCircle.Thickness = Core.FOV.Thickness
				drawingCircle.Position = screenPos
				drawingCircle.Color = activeColor
			end)
		end
	end
end

-- ============================================================================
-- 3. TRACERS MODULE
-- ============================================================================
local TracersModule = {}
local tracersEnabled = false
local tracerHolder: Part? = nil
local tracerAtt0: Attachment? = nil
local tracerAtt1: Attachment? = nil
local tracerBeam: Beam? = nil
local tracerOverlayGui: ScreenGui? = nil
local tracerGuiLine: Frame? = nil
local tracerDrawingLine: any = nil

local function ensureTracerBeam()
	if tracerBeam and tracerBeam.Parent then
		return
	end
	pcall(function()
		local folder = Workspace:FindFirstChild("EtherealVisuals")
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = "EtherealVisuals"
			folder.Parent = Workspace
		end
		local holder = Instance.new("Part")
		holder.Name = "TracerHolder"
		holder.Transparency = 1
		holder.Anchored = true
		holder.CanCollide = false
		holder.CanTouch = false
		holder.CanQuery = false
		holder.Size = Vector3.new(1, 1, 1)
		holder.Parent = folder

		local a0 = Instance.new("Attachment")
		a0.Parent = holder
		local a1 = Instance.new("Attachment")
		a1.Parent = holder

		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.Width0 = math.clamp(Core.Tracers.Thickness * 0.08, 0.1, 0.6)
		beam.Width1 = math.clamp(Core.Tracers.Thickness * 0.08, 0.1, 0.6)
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Enabled = false
		beam.Parent = holder

		tracerHolder = holder
		tracerAtt0 = a0
		tracerAtt1 = a1
		tracerBeam = beam
	end)
end

local function ensureTracerOverlay(): ScreenGui?
	if tracerOverlayGui and tracerOverlayGui.Parent then
		return tracerOverlayGui
	end
	local sg = Instance.new("ScreenGui")
	sg.Name = "EtherealBounty_Tracers"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.DisplayOrder = 99998
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	if safeParentScreenGui(sg) then
		tracerOverlayGui = sg
		return sg
	end
	return nil
end

local function ensureTracerGuiLine(): Frame?
	if tracerGuiLine and tracerGuiLine.Parent then
		return tracerGuiLine
	end
	local ov = ensureTracerOverlay()
	if not ov then
		return nil
	end
	local line = Instance.new("Frame")
	line.Name = "TracerLine"
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.BorderSizePixel = 0
	line.BackgroundColor3 = Core.Tracers.Color
	line.ZIndex = 100
	line.Visible = false
	line.Parent = ov
	tracerGuiLine = line
	return line
end

function TracersModule.enable()
	tracersEnabled = true
	Core.Tracers.Visible = true
	ensureTracerBeam()
	ensureTracerGuiLine()
end

function TracersModule.disable()
	tracersEnabled = false
	Core.Tracers.Visible = false
	if tracerBeam then tracerBeam.Enabled = false end
	if tracerGuiLine then tracerGuiLine.Visible = false end
	if tracerDrawingLine then pcall(function() tracerDrawingLine.Visible = false end) end
end

function TracersModule.stepRender()
	if not tracersEnabled then
		return
	end
	local myChar = lp and lp.Character
	local myHRP = myChar and getHRP(myChar)
	local tPart: BasePart? = Core.CurrentTargetPart
	if not myHRP or not tPart or not tPart.Parent then
		if tracerBeam then tracerBeam.Enabled = false end
		if tracerGuiLine then tracerGuiLine.Visible = false end
		if tracerDrawingLine then pcall(function() tracerDrawingLine.Visible = false end) end
		return
	end

	ensureTracerBeam()
	if tracerBeam and tracerAtt0 and tracerAtt1 then
		tracerAtt0.WorldPosition = myHRP.Position
		tracerAtt1.WorldPosition = tPart.Position
		tracerBeam.Color = ColorSequence.new(Color3.fromHSV((os.clock() * 0.5) % 1, 0.85, 1))
		tracerBeam.Enabled = true
	end

	local cam = Workspace.CurrentCamera
	if cam then
		local sPos, onScreen = cam:WorldToViewportPoint(tPart.Position)
		if onScreen and sPos.Z > 0 then
			local fromPos = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y - 10)
			local toPos = Vector2.new(sPos.X, sPos.Y)
			local dynColor = Color3.fromHSV((os.clock() * 0.5) % 1, 0.85, 1)

			if hasDrawing then
				if not tracerDrawingLine then
					pcall(function()
						tracerDrawingLine = (Drawing :: any).new("Line")
						tracerDrawingLine.Thickness = Core.Tracers.Thickness
						tracerDrawingLine.Transparency = 1
					end)
				end
				if tracerDrawingLine then
					pcall(function()
						tracerDrawingLine.From = fromPos
						tracerDrawingLine.To = toPos
						tracerDrawingLine.Color = dynColor
						tracerDrawingLine.Visible = true
					end)
					return
				end
			end

			local gLine = ensureTracerGuiLine()
			local ov = ensureTracerOverlay()
			if gLine and ov then
				local delta = toPos - fromPos
				local ox = ov.AbsolutePosition.X
				local oy = ov.AbsolutePosition.Y
				gLine.Size = UDim2.fromOffset(delta.Magnitude, Core.Tracers.Thickness)
				gLine.Position = UDim2.fromOffset((fromPos.X + toPos.X) / 2 - ox, (fromPos.Y + toPos.Y) / 2 - oy)
				gLine.Rotation = math.deg(math.atan2(delta.Y, delta.X))
				gLine.BackgroundColor3 = dynColor
				gLine.Visible = true
			end
		elseif tracerGuiLine then
			tracerGuiLine.Visible = false
		end
	end
end

function TracersModule.cleanup()
	TracersModule.disable()
	if tracerHolder then pcall(function() tracerHolder:Destroy() end) tracerHolder = nil end
	if tracerGuiLine then pcall(function() tracerGuiLine:Destroy() end) tracerGuiLine = nil end
	if tracerOverlayGui then pcall(function() tracerOverlayGui:Destroy() end) tracerOverlayGui = nil end
	if tracerDrawingLine then pcall(function() tracerDrawingLine:Remove() end) tracerDrawingLine = nil end
end

-- ============================================================================
-- 4. BOUNTY ENGINE, RELIABLE MOVES, PUBLIC HOP & VOID PULL
-- ============================================================================
local Engine = {}
Engine.Logs = {} :: { string }
Engine.Cooldowns = {} :: { [string]: number }
Engine.TargetPlayer = nil :: Player?
Engine.ActiveCategory = "Melee"
Engine.LastTpTarget = nil :: Player?
Engine.LastTpPos = nil :: Vector3?
Engine.LastBladeFCast = 0
Engine.LastVoidMove = 0
Engine.LastAttack = 0
Engine.LastWeaponSwap = 0
Engine.LastRemoteFire = 0
Engine.LastV3 = 0
Engine.LastV4 = 0
Engine.LastHaki = 0
Engine.LastKen = 0
Engine.SessionStart = os.clock()
Engine.EmptySince = nil :: number?
Engine.HopInProgress = false
Engine.OnLog = nil :: ((string) -> ())?
Engine.OnStateChange = nil :: ((RuntimeState) -> ())?
Engine.OnTargetChange = nil :: ((string) -> ())?

local saveConfigRef: (() -> ())? = nil
local queueTeleportOnce = false

local function normalizeCategory(cat: string): string
	if cat == "Blox Fruit" then
		return "Fruit"
	end
	return cat
end

local function sendKeyHold(keyCode: Enum.KeyCode, holdTime: number?)
	local dur = math.clamp(holdTime or 0.04, 0.02, 0.2)
	pcall(function()
		VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
		task.delay(dur, function()
			pcall(function()
				VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
			end)
		end)
	end)
end

local function fireToolAttack(tool: Tool?, aimPos: Vector3?, skillKey: string?)
	if tool then
		pcall(function()
			tool:Activate()
		end)
		for _, desc in ipairs(tool:GetDescendants()) do
			if desc:IsA("RemoteEvent") then
				pcall(function()
					if skillKey and aimPos then
						desc:FireServer(skillKey, aimPos)
					elseif aimPos then
						desc:FireServer(aimPos)
					else
						desc:FireServer()
					end
				end)
			elseif desc:IsA("RemoteFunction") then
				pcall(function()
					if skillKey and aimPos then
						desc:InvokeServer(skillKey, aimPos)
					elseif aimPos then
						desc:InvokeServer(aimPos)
					else
						desc:InvokeServer()
					end
				end)
			end
		end
	end

	if aimPos and (os.clock() - Engine.LastRemoteFire) >= 0.10 then
		Engine.LastRemoteFire = os.clock()
		pcall(function()
			for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
				if obj:IsA("RemoteEvent") then
					local lower = string.lower(obj.Name)
					if lower == "hit" or lower == "attack" or lower == "skill" or string.find(lower, "combat", 1, true) then
						if skillKey then
							obj:FireServer(skillKey, aimPos)
						else
							obj:FireServer(aimPos)
						end
					end
				end
			end
		end)
	end
end

function Engine.QueueAfkReload()
	if not EtherealBounty.Hunter["Auto Load AFK"] or queueTeleportOnce then
		return
	end
	local qFn = (queue_on_teleport :: any) or (syn and (syn :: any).queue_on_teleport)
	if typeof(qFn) ~= "function" then
		return
	end
	queueTeleportOnce = true
	pcall(function()
		qFn([[
			if not _G.ETHEREAL_BOUNTY_LOADED then
				_G.ETHEREAL_BOUNTY_LOADED = true
				local ok, src = pcall(function()
					return isfile and isfile("EtherealBounty_Runner.luau") and readfile("EtherealBounty_Runner.luau") or nil
				end)
				if ok and typeof(src) == "string" and #src > 0 then
					local fn = loadstring(src)
					if fn then pcall(fn) end
				end
			end
		]])
	end)
end

function Engine.Log(message: string)
	local entry = string.format("[%s] %s", tostring(os.date("!%H:%M:%S")), message)
	table.insert(Engine.Logs, 1, entry)
	if #Engine.Logs > 80 then
		table.remove(Engine.Logs)
	end
	if Engine.OnLog then
		Engine.OnLog(entry)
	end
end

function Engine.SetState(newState: RuntimeState)
	if EtherealBounty.State == newState then
		return
	end
	EtherealBounty.State = newState
	Engine.Log("State -> " .. newState)
	if Engine.OnStateChange then
		Engine.OnStateChange(newState)
	end
end

function Engine.GetPlayerLevel(plr: Player): number
	local data = plr:FindFirstChild("Data")
	local levelVal = data and data:FindFirstChild("Level")
	if levelVal and (levelVal:IsA("IntValue") or levelVal:IsA("NumberValue")) then
		return levelVal.Value
	end
	local leaderstats = plr:FindFirstChild("leaderstats")
	if leaderstats then
		local lvl = leaderstats:FindFirstChild("Level") or leaderstats:FindFirstChild("Lvl")
		if lvl and (lvl:IsA("IntValue") or lvl:IsA("NumberValue")) then
			return lvl.Value
		end
	end
	return 1
end

function Engine.GetPlayerBounty(plr: Player): number
	local ls = plr:FindFirstChild("leaderstats")
	if ls then
		local b = ls:FindFirstChild("Bounty/Honor") or ls:FindFirstChild("Bounty") or ls:FindFirstChild("Honor")
		if b and (b:IsA("IntValue") or b:IsA("NumberValue")) then
			return b.Value
		end
	end
	local data = plr:FindFirstChild("Data")
	local db = data and (data:FindFirstChild("Bounty") or data:FindFirstChild("Honor"))
	if db and (db:IsA("IntValue") or db:IsA("NumberValue")) then
		return db.Value
	end
	return 0
end

function Engine.GetServerBountyTotal(): number
	local total = 0
	for _, plr in ipairs(Players:GetPlayers()) do
		total += Engine.GetPlayerBounty(plr)
	end
	return total
end

function Engine.IsInSafeZone(char: Model?): boolean
	if not char then
		return false
	end
	local hrp = getHRP(char)
	if not hrp then
		return false
	end
	if char:FindFirstChildOfClass("ForceField") or char:GetAttribute("SafeZone") == true or char:GetAttribute("InSafeZone") == true then
		return true
	end
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { char }
	for _, part in ipairs(Workspace:GetPartBoundsInRadius(hrp.Position, 16, overlap)) do
		local n = string.lower(part.Name)
		if string.find(n, "safe", 1, true) or string.find(n, "sanctuary", 1, true) or string.find(n, "protected", 1, true) then
			return true
		end
	end
	return false
end

function Engine.IsValidTarget(plr: Player, myLevel: number, range: number): boolean
	if not lp or plr == lp or not isEnemy(plr) or Core.isPlayerBlacklisted(plr) then
		return false
	end
	local char = plr.Character
	local hrp = getHRP(char)
	if not isAlive(char) or not hrp or Engine.IsInSafeZone(char) then
		return false
	end
	local targetLevel = Engine.GetPlayerLevel(plr)
	if myLevel > 1 and targetLevel > 1 then
		return math.abs(targetLevel - myLevel) <= range
	end
	return true
end

function Engine.FindTarget(): Player?
	if not lp then
		return nil
	end
	local myChar = lp.Character
	local myRoot = getHRP(myChar)
	local myLevel = Engine.GetPlayerLevel(lp)
	local range = EtherealBounty.Hunter["Level Range"]
	local priority = EtherealBounty.Hunter["Aim Priority"]

	if Core.SelectedPlayer and Core.SelectedPlayer:IsA("Player") and Engine.IsValidTarget(Core.SelectedPlayer, myLevel, range) then
		return Core.SelectedPlayer
	end

	local wanted = string.lower(EtherealBounty.Hunter["Selected Target"])
	if #wanted > 0 then
		for _, plr in ipairs(Players:GetPlayers()) do
			if Engine.IsValidTarget(plr, myLevel, range) then
				if string.find(string.lower(plr.Name), wanted, 1, true) or string.find(string.lower(plr.DisplayName), wanted, 1, true) then
					return plr
				end
			end
		end
	end

	local bestPlr: Player? = nil
	local bestScore = math.huge
	for _, plr in ipairs(Players:GetPlayers()) do
		if Engine.IsValidTarget(plr, myLevel, range) then
			local root = getHRP(plr.Character)
			local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
			local score = math.huge
			if priority == "Low HP" and hum then
				score = hum.Health
			elseif priority == "Looking At Me" and root and myRoot then
				local toMe = (myRoot.Position - root.Position).Unit
				score = 1 - root.CFrame.LookVector:Dot(toMe)
			elseif myRoot and root then
				score = (root.Position - myRoot.Position).Magnitude
			else
				score = 0
			end
			if score < bestScore then
				bestScore = score
				bestPlr = plr
			end
		end
	end
	return bestPlr
end

function Engine.EquipToolByCategory(category: string?): Tool?
	local char = lp and lp.Character
	local backpack = lp and lp:FindFirstChildOfClass("Backpack")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not hum then
		return nil
	end

	local equipped = char:FindFirstChildOfClass("Tool")
	if not category then
		if equipped then
			Core.CurrentTool = equipped
			Core.CurrentToolCategory = Core.getToolCategory(equipped)
		end
		return equipped
	end

	local targetCoreCat = normalizeCategory(category)
	if equipped and Core.getToolCategory(equipped) == targetCoreCat then
		Engine.ActiveCategory = category
		Core.CurrentTool = equipped
		Core.CurrentToolCategory = targetCoreCat
		return equipped
	end

	if backpack then
		for _, item in ipairs(backpack:GetChildren()) do
			if item:IsA("Tool") and Core.getToolCategory(item) == targetCoreCat then
				pcall(function() hum:EquipTool(item) end)
				Engine.ActiveCategory = category
				Core.CurrentTool = item
				Core.CurrentToolCategory = targetCoreCat
				return item
			end
		end

		for _, item in ipairs(backpack:GetChildren()) do
			if item:IsA("Tool") then
				pcall(function() hum:EquipTool(item) end)
				Engine.ActiveCategory = category
				Core.CurrentTool = item
				Core.CurrentToolCategory = Core.getToolCategory(item)
				return item
			end
		end
	end

	return equipped
end

function Engine.TriggerBladeFruitF()
	if not EtherealBounty.Hunter["Use Blade F On TP"] or Core.isKeyBlacklisted("Fruit", "F") then
		return
	end
	if (os.clock() - Engine.LastBladeFCast) < 0.7 then
		return
	end
	Engine.LastBladeFCast = os.clock()
	Engine.EquipToolByCategory("Blox Fruit")
	Core.setCurrentSkillKey("F")
	sendKeyHold(Enum.KeyCode.F, 0.05)
end

function Engine.StepAbilities()
	local char = lp and lp.Character
	if not char then
		return
	end
	if EtherealBounty.Hunter["Auto Haki"] and (os.clock() - Engine.LastHaki) >= 6 then
		Engine.LastHaki = os.clock()
		if not char:FindFirstChild("Buso") and not char:FindFirstChild("HasBuso") then
			sendKeyHold(Enum.KeyCode.J, 0.03)
			pcall(function()
				local rem = ReplicatedStorage:FindFirstChild("Remotes")
				local comm = rem and rem:FindFirstChild("CommF_")
				if comm and comm:IsA("RemoteFunction") then
					comm:InvokeServer("Buso")
				end
			end)
		end
	end
	if EtherealBounty.Hunter["Auto Observation"] and (os.clock() - Engine.LastKen) >= 8 then
		Engine.LastKen = os.clock()
		sendKeyHold(Enum.KeyCode.E, 0.03)
	end
	if EtherealBounty.Hunter["Auto V3"] and (os.clock() - Engine.LastV3) >= 12 then
		Engine.LastV3 = os.clock()
		sendKeyHold(Enum.KeyCode.T, 0.03)
	end
	if EtherealBounty.Hunter["Auto V4"] and (os.clock() - Engine.LastV4) >= 18 then
		Engine.LastV4 = os.clock()
		sendKeyHold(Enum.KeyCode.Y, 0.03)
	end
end

function Engine.PerformAttackAndSkills(targetChar: Model)
	if not EtherealBounty.Hunter["Auto Attack"] then
		return
	end
	Core.updateTargetCycle()
	local aimPos: Vector3? = Core.CurrentTargetPosition or (Core.CurrentTargetPart and Core.CurrentTargetPart.Position)
	if not aimPos then
		local tr = getHRP(targetChar)
		aimPos = tr and tr.Position
	end
	if aimPos and EtherealBounty.Hunter["Aimbot"] then
		Core.faceTarget(aimPos)
	end

	local categories: { string } = {}
	if EtherealBounty.Macro.Enabled and #EtherealBounty.Macro.Skills > 0 then
		for _, step in ipairs(EtherealBounty.Macro.Skills) do
			if typeof(step) == "table" and typeof(step[1]) == "string" then
				table.insert(categories, step[1])
			end
		end
	else
		categories = WEAPON_CYCLE
	end
	if EtherealBounty.Hunter["Gun Mode"] then
		table.insert(categories, 1, "Gun")
	end

	local now = os.clock()
	for _, catName in ipairs(categories) do
		local catTable = (EtherealBounty.Skills :: any)[catName]
		if typeof(catTable) == "table" and (typeof(catTable.Enabled) ~= "table" or catTable.Enabled[1] ~= false) then
			for _, keyName in ipairs({ "Z", "X", "C", "V", "F" }) do
				local skillTuple = catTable[keyName]
				if typeof(skillTuple) == "table" and skillTuple[1] == true and not Core.isKeyBlacklisted(catName, keyName) then
					local cdKey = catName .. ":" .. keyName
					if now >= (Engine.Cooldowns[cdKey] or 0) then
						Engine.Cooldowns[cdKey] = now + 0.45
						local equipped = Engine.EquipToolByCategory(catName)
						Core.setCurrentSkillKey(keyName)
						local kc = KEY_MAP[keyName]
						local holdDur = if typeof(skillTuple[2]) == "number" then skillTuple[2] else 0.04
						if kc then
							sendKeyHold(kc, holdDur)
						end
						fireToolAttack(equipped, Core.CurrentTargetPosition or aimPos, keyName)
						Engine.Log(string.format("[%s] %s + M1", catName, keyName))
					end
				end
			end
		end
	end

	local clickDelay = math.max(0.05, EtherealBounty.Setup["Click Delay"])
	if (now - Engine.LastAttack) >= clickDelay then
		Engine.LastAttack = now
		if (now - Engine.LastWeaponSwap) >= 0.25 then
			Engine.LastWeaponSwap = now
			local curIdx = 1
			for i, c in ipairs(WEAPON_CYCLE) do
				if c == Engine.ActiveCategory then
					curIdx = i
					break
				end
			end
			Engine.EquipToolByCategory(WEAPON_CYCLE[(curIdx % #WEAPON_CYCLE) + 1])
		end
		local tool = Engine.EquipToolByCategory(nil)
		fireToolAttack(tool, aimPos, nil)
	end
end

function Engine.ExecuteVoidMove(targetChar: Model)
	if not EtherealBounty.Hunter["Void Move"] or (os.clock() - Engine.LastVoidMove) < 0.35 then
		return
	end
	local targetRoot = getHRP(targetChar)
	if not targetRoot then
		return
	end
	Engine.LastVoidMove = os.clock()

	local cat = EtherealBounty.Hunter["Void Skill Category"]
	local keyName = EtherealBounty.Hunter["Void Skill Key"]
	if not Core.isKeyBlacklisted(cat, keyName) then
		local equipped = Engine.EquipToolByCategory(cat)
		Core.setCurrentSkillKey(keyName)
		local kc = KEY_MAP[keyName]
		if kc then
			sendKeyHold(kc, 0.05)
		end
		fireToolAttack(equipped, targetRoot.Position, keyName)
	end

	local fallLimit = Workspace.FallenPartsDestroyHeight
	local voidY = if fallLimit < 0 and fallLimit > -10000 then fallLimit - 350 else -8000

	pcall(function()
		for _, part in ipairs(targetChar:GetDescendants()) do
			if part:IsA("BasePart") then
				part.AssemblyLinearVelocity = Vector3.new(0, -2500, 0)
				part.Velocity = Vector3.new(0, -2500, 0)
				local bv = part:FindFirstChild("EtherealVoidPull") :: BodyVelocity?
				if not bv then
					bv = Instance.new("BodyVelocity")
					bv.Name = "EtherealVoidPull"
					bv.MaxForce = Vector3.new(0, 1e6, 0)
					bv.Parent = part
				end
				bv.Velocity = Vector3.new(0, -2500, 0)
				task.delay(0.6, function()
					if bv and bv.Parent then
						bv:Destroy()
					end
				end)
			end
		end
		targetChar:PivotTo(CFrame.new(targetRoot.Position.X, math.max(voidY, targetRoot.Position.Y - 120), targetRoot.Position.Z))
	end)
	Engine.Log(string.format("Void pull -> %s (%s %s)", targetChar.Name, cat, keyName))
end

function Engine.MoveToPosition(myRoot: BasePart, goalPos: Vector3, lookAtPos: Vector3, dt: number, forceSnap: boolean)
	local char = myRoot.Parent :: Model?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if EtherealBounty.Hunter["Move Mode"] == "Instant TP" then
		local movedEnough = (not Engine.LastTpPos) or ((goalPos - Engine.LastTpPos).Magnitude > 1.2) or ((myRoot.Position - goalPos).Magnitude > 2.5)
		if not forceSnap and not movedEnough then
			return
		end
		Engine.LastTpPos = goalPos
		local targetCf = CFrame.lookAt(goalPos, lookAtPos)
		pcall(function()
			if hum then
				hum.Sit = false
				hum.PlatformStand = false
			end
			myRoot.AssemblyLinearVelocity = Vector3.zero
			myRoot.AssemblyAngularVelocity = Vector3.zero
			if char then
				char:PivotTo(if forceSnap then targetCf else myRoot.CFrame:Lerp(targetCf, 0.75))
			end
		end)
		return
	end

	local delta = goalPos - myRoot.Position
	local dist = delta.Magnitude
	local speed = math.max(50, EtherealBounty.Hunter["Fly Speed"])
	local nextPos = if dist <= speed * dt then goalPos else myRoot.Position + (delta.Unit * speed * dt)
	myRoot.AssemblyLinearVelocity = Vector3.zero
	myRoot.CFrame = myRoot.CFrame:Lerp(CFrame.lookAt(nextPos, lookAtPos), 0.85)
end

function Engine.SyncCoreConfig()
	Core.PlayerAimEnabled = EtherealBounty.Hunter["Auto Bounty"] and EtherealBounty.Hunter["Aimbot"]
	Core.NPCAimEnabled = EtherealBounty.Hunter["NPC Aimbot"]
	Core.AimMode = EtherealBounty.Hunter["Aim Mode"]
	Core.TargetPriority = EtherealBounty.Hunter["Aim Priority"]
	Core.TargetPart = EtherealBounty.Hunter["Target Part"]
	Core.TargetHitbox = EtherealBounty.Hunter["Target Part"]
	Core.MaxRange = EtherealBounty.Hunter["Max Range"]
	Core.PredictionEnabled = EtherealBounty.Hunter["Predict Move"]
	Core.PredictionAmount = EtherealBounty.Hunter["Prediction Amount"]
	Core.TeamCheck = EtherealBounty.Setup["Auto Team"].Enabled
	Core.FOV.Radius = EtherealBounty.FOV.Radius
	Core.FOV.Thickness = EtherealBounty.FOV.Thickness
	Core.FOV.Mode = EtherealBounty.FOV.Mode
	Core.Tracers.Visible = EtherealBounty.ESP["Tracers"]
end

function Engine.StepBountyHunt(dt: number)
	Engine.SyncCoreConfig()

	if not EtherealBounty.Hunter["Auto Bounty"] then
		Engine.EmptySince = nil
		Engine.LastTpTarget = nil
		Engine.LastTpPos = nil
		if Engine.TargetPlayer then
			Engine.TargetPlayer = nil
			if Engine.OnTargetChange then
				Engine.OnTargetChange("None")
			end
		end
		if EtherealBounty.State == "Hunting" then
			Engine.SetState("Idle")
		end
		return
	end

	if EtherealBounty.State == "Panic" or EtherealBounty.State == "Hopping" then
		return
	end

	local myChar = lp and lp.Character
	if Engine.IsInSafeZone(myChar) then
		if Engine.OnTargetChange then
			Engine.OnTargetChange("In Safezone")
		end
		return
	end

	local myRoot = getHRP(myChar)
	local myLevel = if lp then Engine.GetPlayerLevel(lp) else 1
	local range = EtherealBounty.Hunter["Level Range"]

	local current = Engine.TargetPlayer
	if not current or not current.Parent or not Engine.IsValidTarget(current, myLevel, range) then
		current = Engine.FindTarget()
		Engine.TargetPlayer = current
		Core.SelectedPlayer = current
		Engine.LastTpPos = nil
		if current then
			Engine.EmptySince = nil
			Engine.Log(string.format("Target: %s (Lvl %d)", current.Name, Engine.GetPlayerLevel(current)))
			if Engine.OnTargetChange then
				Engine.OnTargetChange(string.format("%s (Lv.%d)", current.Name, Engine.GetPlayerLevel(current)))
			end
		else
			Core.SelectedPlayer = nil
			Engine.LastTpTarget = nil
			if not Engine.EmptySince then
				Engine.EmptySince = os.clock()
			end
			if Engine.OnTargetChange then
				Engine.OnTargetChange("No PvP Target")
			end
		end
	end

	Core.updateTargetCycle()

	if current and current.Character then
		Engine.SetState("Hunting")
		local targetRoot = getHRP(current.Character)
		if myRoot and targetRoot then
			local isNewTarget = Engine.LastTpTarget ~= current
			if isNewTarget then
				Engine.LastTpTarget = current
			end

			local aimPoint = Core.CurrentTargetPosition or targetRoot.Position
			local offset = Vector3.new(0, 2.5, -2.8)
			if EtherealBounty.Hunter["Random Position"] then
				offset = Vector3.new(0, 4.0, -3.2)
			elseif EtherealBounty.Hunter["Hit And Run"] then
				offset = Vector3.new(0, 7.5, -3.8)
			end

			Engine.MoveToPosition(myRoot, aimPoint + offset, aimPoint, dt, isNewTarget)
			if isNewTarget and EtherealBounty.Hunter["Move Mode"] == "Instant TP" then
				Engine.TriggerBladeFruitF()
			end
			if EtherealBounty.Hunter["Aimbot"] then
				Core.faceTarget(aimPoint)
			end
			Engine.StepAbilities()
			Engine.PerformAttackAndSkills(current.Character)
			Engine.ExecuteVoidMove(current.Character)
		end
	elseif EtherealBounty.State == "Hunting" then
		Engine.SetState("Idle")
	end
end

function Engine.TriggerImmediateHunt()
	task.spawn(function()
		if lp and not lp.Character then
			lp.CharacterAdded:Wait()
		end
		Engine.EvaluateHealthState()
		Engine.StepBountyHunt(0.05)
	end)
end

function Engine.ServerHop(reason: string?)
	if Engine.HopInProgress then
		return
	end
	Engine.HopInProgress = true
	Engine.SetState("Hopping")
	Engine.Log(string.format("Public Hop (%s)", reason or "Manual"))

	if saveConfigRef then
		saveConfigRef()
	end
	Engine.QueueAfkReload()

	local placeId = game.PlaceId
	local jobId = game.JobId
	local publicServers: { string } = {}

	pcall(function()
		local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Desc&limit=100", placeId)
		local raw = game:HttpGet(url)
		local decoded = HttpService:JSONDecode(raw)
		if typeof(decoded) == "table" and typeof(decoded.data) == "table" then
			for _, srv in ipairs(decoded.data) do
				if typeof(srv) == "table" and typeof(srv.id) == "string" and #srv.id > 0 and srv.id ~= jobId then
					local playing = tonumber(srv.playing) or 0
					local maxPlayers = tonumber(srv.maxPlayers) or 0
					if maxPlayers > 0 and playing > 0 and playing < maxPlayers then
						table.insert(publicServers, srv.id)
					end
				end
			end
		end
	end)

	local hopped = false
	if #publicServers > 0 and lp then
		local picked = publicServers[math.random(1, #publicServers)]
		hopped = pcall(function()
			TeleportService:TeleportToPlaceInstance(placeId, picked, lp)
		end)
	end
	if not hopped and lp then
		pcall(function()
			TeleportService:Teleport(placeId, lp)
		end)
	end

	task.delay(7, function()
		Engine.HopInProgress = false
		Engine.SessionStart = os.clock()
		Engine.EmptySince = nil
		if EtherealBounty.State == "Hopping" then
			Engine.SetState("Idle")
		end
	end)
end

function Engine.CheckAutoHop()
	if not EtherealBounty.Hunter["Auto Hop"] or Engine.HopInProgress then
		return
	end
	local minB = EtherealBounty.Setup["Min Bounty"]
	local maxB = EtherealBounty.Setup["Max Bounty"]
	local srvBounty = Engine.GetServerBountyTotal()
	if maxB > 0 and (srvBounty < minB or srvBounty > maxB) then
		Engine.ServerHop("Bounty Filter")
		return
	end
	if (os.clock() - Engine.SessionStart) >= (math.max(1, EtherealBounty.Hunter["Hop Minutes"]) * 60) then
		Engine.ServerHop("Timer")
		return
	end
	if EtherealBounty.Hunter["Hop On Empty"] and EtherealBounty.Hunter["Auto Bounty"] and not Engine.TargetPlayer then
		if Engine.EmptySince and (os.clock() - Engine.EmptySince) >= 4 then
			Engine.ServerHop("No PvP Targets")
		end
	end
end

function Engine.GetHealthPercent(): number
	local char = lp and lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.MaxHealth > 0 then
		return (hum.Health / hum.MaxHealth) * 100
	end
	return 100
end

function Engine.EvaluateHealthState()
	local hpPct = Engine.GetHealthPercent()
	local lowThreshold = EtherealBounty.Setup["Panic % Health"][1] or 35
	local recoverThreshold = EtherealBounty.Setup["Panic % Health"][2] or 55
	if hpPct <= lowThreshold then
		Engine.SetState("Panic")
	elseif EtherealBounty.State == "Panic" and hpPct >= recoverThreshold then
		Engine.SetState("Idle")
	end
end

-- ============================================================================
-- 5. BOOSTER & LIQUID GLASS UI (FIXED 440x300, NO VIRTUAL CURSOR)
-- ============================================================================
local BoosterSystem = {}
local screenOverlay: Frame? = nil

local APP_TITLE = EtherealBounty.Name
local APP_VERSION = "v" .. EtherealBounty.Version
local APP_AUTHOR = "firekiller"
local DEFAULT_LOGO_ID = "rbxassetid://133155251609559"
local CONFIG_FILE = "EtherealBounty_Config.json"

pcall(function()
	for _, old in ipairs(parentGui:GetChildren()) do
		if old.Name:find("EtherealBounty") or old.Name:find("DarlingX") then
			old:Destroy()
		end
	end
end)

local function ConnectButton(button: GuiButton, callback: () -> ())
	button.Active = true
	button.Selectable = true
	local lastClick = 0
	local function fire()
		local now = os.clock()
		if now - lastClick < 0.14 then
			return
		end
		lastClick = now
		local ok, err = pcall(callback)
		if not ok then
			Engine.Log("UI error: " .. tostring(err))
		end
	end
	button.Activated:Connect(fire)
	button.MouseButton1Click:Connect(fire)
	button.TouchTap:Connect(fire)
end

local THEMES: { [string]: Color3 } = {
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

local CurrentThemeName = "Purple"
local CurrentAccent = THEMES.Purple
local IsRainbowTheme = false
local ThemeStrokes: { UIStroke } = {}
local ThemeTexts: { TextLabel } = {}
local ThemeFills: { Frame } = {}
local ActiveToggles: { [Frame]: boolean } = {}
local suspendSave = false
local TriggerAutoSave: (() -> ())? = nil

local function SetActiveToggle(toggle: Frame, active: boolean)
	ActiveToggles[toggle] = active or nil
	toggle.BackgroundColor3 = if active then CurrentAccent else Color3.fromRGB(32, 28, 44)
end

local function UpdateThemeColors()
	for _, s in ipairs(ThemeStrokes) do
		if s.Parent then s.Color = CurrentAccent end
	end
	for _, l in ipairs(ThemeTexts) do
		if l.Parent then l.TextColor3 = CurrentAccent end
	end
	for _, f in ipairs(ThemeFills) do
		if f.Parent then f.BackgroundColor3 = CurrentAccent end
	end
	for t in pairs(ActiveToggles) do
		if t.Parent then t.BackgroundColor3 = CurrentAccent end
	end
end

local function RegisterThemeStroke(s: UIStroke)
	table.insert(ThemeStrokes, s)
	s.Color = CurrentAccent
end

local function RegisterThemeText(l: TextLabel)
	table.insert(ThemeTexts, l)
	l.TextColor3 = CurrentAccent
end

local function RegisterThemeFill(f: Frame)
	table.insert(ThemeFills, f)
	f.BackgroundColor3 = CurrentAccent
end

local function ApplyTheme(name: string)
	if not THEMES[name] then return end
	CurrentThemeName = name
	IsRainbowTheme = (name == "Rainbow")
	if not IsRainbowTheme then
		CurrentAccent = THEMES[name]
		UpdateThemeColors()
	end
	if TriggerAutoSave then TriggerAutoSave() end
end

RunService.Heartbeat:Connect(function()
	if IsRainbowTheme then
		CurrentAccent = Color3.fromHSV((os.clock() * 0.4) % 1, 0.85, 1)
		UpdateThemeColors()
	end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "EtherealBounty_LiquidGlass"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10000
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
safeParentScreenGui(gui)

local ToastContainer = Instance.new("Frame")
ToastContainer.Size = UDim2.new(0, 220, 1, -40)
ToastContainer.Position = UDim2.new(1, -235, 0, 20)
ToastContainer.BackgroundTransparency = 1
ToastContainer.ZIndex = 500
ToastContainer.Parent = gui
Instance.new("UIListLayout", ToastContainer).VerticalAlignment = Enum.VerticalAlignment.Bottom

local activeToast: Frame? = nil
local activeToastTimer: thread? = nil

local function Notify(titleText: string, msgText: string, duration: number?, force: boolean?)
	if suspendSave and not force then return end
	local dur = duration or 2.2
	if activeToastTimer then pcall(task.cancel, activeToastTimer) activeToastTimer = nil end
	if activeToast and activeToast.Parent then activeToast:Destroy() activeToast = nil end

	local toast = Instance.new("Frame")
	toast.Size = UDim2.new(1, 0, 0, 46)
	toast.BackgroundColor3 = Color3.fromRGB(12, 10, 18)
	toast.BackgroundTransparency = 1
	toast.Parent = ToastContainer
	Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 12)

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.Transparency = 0.4
	stroke.Parent = toast
	RegisterThemeStroke(stroke)

	local tLbl = Instance.new("TextLabel")
	tLbl.Size = UDim2.new(1, -20, 0, 16)
	tLbl.Position = UDim2.fromOffset(10, 7)
	tLbl.BackgroundTransparency = 1
	tLbl.Text = titleText
	tLbl.Font = Enum.Font.GothamBold
	tLbl.TextSize = 11
	tLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.Parent = toast

	local mLbl = Instance.new("TextLabel")
	mLbl.Size = UDim2.new(1, -20, 0, 14)
	mLbl.Position = UDim2.fromOffset(10, 23)
	mLbl.BackgroundTransparency = 1
	mLbl.Text = msgText
	mLbl.Font = Enum.Font.Gotham
	mLbl.TextSize = 9.5
	mLbl.TextColor3 = Color3.fromRGB(185, 180, 205)
	mLbl.TextXAlignment = Enum.TextXAlignment.Left
	mLbl.Parent = toast

	activeToast = toast
	TweenService:Create(toast, TweenInfo.new(0.22, Enum.EasingStyle.Quart), { BackgroundTransparency = 0.22 }):Play()
	activeToastTimer = task.delay(dur, function()
		if toast.Parent then
			local outTw = TweenService:Create(toast, TweenInfo.new(0.22, Enum.EasingStyle.Quart), { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0) })
			outTw:Play()
			outTw.Completed:Wait()
			if toast.Parent then toast:Destroy() end
			if activeToast == toast then activeToast = nil end
		end
	end)
end

local FloatingOpen = Instance.new("ImageButton")
FloatingOpen.Name = "FloatingOpen"
FloatingOpen.Size = UDim2.fromOffset(44, 44)
FloatingOpen.Position = UDim2.new(0, 15, 0.2, 0)
FloatingOpen.BackgroundColor3 = Color3.fromRGB(14, 12, 22)
FloatingOpen.BackgroundTransparency = 0.25
FloatingOpen.Image = DEFAULT_LOGO_ID
FloatingOpen.ScaleType = Enum.ScaleType.Crop
FloatingOpen.AutoButtonColor = false
FloatingOpen.ZIndex = 100
FloatingOpen.Visible = false
FloatingOpen.Parent = gui
Instance.new("UICorner", FloatingOpen).CornerRadius = UDim.new(0, 10)
local fStroke = Instance.new("UIStroke")
fStroke.Thickness = 1.2
fStroke.Transparency = 0.35
fStroke.Parent = FloatingOpen
RegisterThemeStroke(fStroke)

local main = Instance.new("Frame")
main.Name = "MainWindow"
main.Visible = false
main.Size = UDim2.fromOffset(0, 0)
main.Position = UDim2.new(0.5, 0, 0.5, 0)
main.BackgroundColor3 = Color3.fromRGB(12, 10, 20)
main.BackgroundTransparency = 0.35
main.BorderSizePixel = 0
main.ClipsDescendants = true
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 22)

local mainStroke = Instance.new("UIStroke")
mainStroke.Thickness = 1.2
mainStroke.Transparency = 0.35
mainStroke.Parent = main
RegisterThemeStroke(mainStroke)

local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, 42)
header.BackgroundTransparency = 1
header.ZIndex = 15
header.Parent = main

local logoBadge = Instance.new("ImageLabel")
logoBadge.Size = UDim2.fromOffset(24, 24)
logoBadge.Position = UDim2.new(0, 14, 0.5, -12)
logoBadge.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
logoBadge.Image = DEFAULT_LOGO_ID
logoBadge.ScaleType = Enum.ScaleType.Crop
logoBadge.ZIndex = 16
logoBadge.Parent = header
Instance.new("UICorner", logoBadge).CornerRadius = UDim.new(0, 6)
local lStroke = Instance.new("UIStroke")
lStroke.Thickness = 1
lStroke.Parent = logoBadge
RegisterThemeStroke(lStroke)

local titleLbl = Instance.new("TextLabel")
titleLbl.Position = UDim2.fromOffset(46, 6)
titleLbl.Size = UDim2.fromOffset(190, 16)
titleLbl.BackgroundTransparency = 1
titleLbl.Text = APP_TITLE .. "  •  " .. APP_VERSION
titleLbl.Font = Enum.Font.GothamBold
titleLbl.TextSize = 13
titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.ZIndex = 16
titleLbl.Parent = header

local subLbl = Instance.new("TextLabel")
subLbl.Position = UDim2.fromOffset(46, 22)
subLbl.Size = UDim2.fromOffset(140, 12)
subLbl.BackgroundTransparency = 1
subLbl.Text = "by " .. APP_AUTHOR
subLbl.Font = Enum.Font.GothamMedium
subLbl.TextSize = 8.5
subLbl.TextColor3 = Color3.fromRGB(205, 200, 225)
subLbl.TextXAlignment = Enum.TextXAlignment.Left
subLbl.ZIndex = 16
subLbl.Parent = header

local statusBadge = Instance.new("TextLabel")
statusBadge.Size = UDim2.fromOffset(78, 22)
statusBadge.Position = UDim2.new(1, -144, 0.5, -11)
statusBadge.BackgroundColor3 = Color3.fromRGB(22, 18, 34)
statusBadge.BackgroundTransparency = 0.35
statusBadge.Font = Enum.Font.GothamBold
statusBadge.TextSize = 9
statusBadge.TextColor3 = Color3.fromRGB(130, 224, 175)
statusBadge.Text = EtherealBounty.State
statusBadge.ZIndex = 16
statusBadge.Parent = header
Instance.new("UICorner", statusBadge).CornerRadius = UDim.new(0, 6)
local sbStroke = Instance.new("UIStroke")
sbStroke.Thickness = 0.8
sbStroke.Transparency = 0.45
sbStroke.Parent = statusBadge
RegisterThemeStroke(sbStroke)

local function createHeaderBtn(symbol: string, offsetRight: number, color: Color3, callback: () -> ())
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(24, 24)
	btn.Position = UDim2.new(1, offsetRight, 0.5, -12)
	btn.BackgroundColor3 = Color3.fromRGB(15, 12, 22)
	btn.BackgroundTransparency = 0.5
	btn.Text = symbol
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 12
	btn.TextColor3 = color
	btn.AutoButtonColor = false
	btn.ZIndex = 16
	btn.Parent = header
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
	local str = Instance.new("UIStroke")
	str.Color = color
	str.Thickness = 1
	str.Parent = btn
	ConnectButton(btn, callback)
end

local isTransitioning = false
local function setWindowOpen(open: boolean)
	if isTransitioning then return end
	isTransitioning = true
	if open then
		FloatingOpen.Visible = false
		main.Visible = true
		main.Position = UDim2.new(0.5, -220, 0.5, -150)
		main.Size = UDim2.fromOffset(0, 0)
		local tw = TweenService:Create(main, TweenInfo.new(0.32, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(440, 300),
			Position = UDim2.new(0.5, -220, 0.5, -150),
		})
		tw.Completed:Connect(function() isTransitioning = false end)
		tw:Play()
	else
		local tw = TweenService:Create(main, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
			Size = UDim2.fromOffset(0, 0),
			Position = UDim2.new(0.5, 0, 0.5, 0),
		})
		tw.Completed:Connect(function()
			main.Visible = false
			FloatingOpen.Visible = true
			isTransitioning = false
		})
		tw:Play()
	end
end

createHeaderBtn("-", -60, Color3.fromRGB(255, 255, 255), function() setWindowOpen(false) end)

local espCleanupRef: (() -> ())? = nil
createHeaderBtn("X", -30, Color3.fromRGB(255, 75, 75), function()
	FOVModule.disable()
	TracersModule.cleanup()
	if espCleanupRef then espCleanupRef() end
	if screenOverlay then screenOverlay:Destroy() end
	gui:Destroy()
end)

ConnectButton(FloatingOpen, function() setWindowOpen(true) end)

local dragging = false
local dragStart = Vector2.zero
local startPos = main.Position

header.InputBegan:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = main.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then dragging = false end
		end)
	end
end)

UserInputService.InputChanged:Connect(function(input: InputObject)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType.Touch) then
		local delta = input.Position - dragStart
		main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
	end
end)

local dock = Instance.new("ScrollingFrame")
dock.Name = "SideDock"
dock.Size = UDim2.new(0, 100, 1, -52)
dock.Position = UDim2.fromOffset(8, 44)
dock.BackgroundColor3 = Color3.fromRGB(12, 10, 18)
dock.BackgroundTransparency = 0.55
dock.BorderSizePixel = 0
dock.ScrollBarThickness = 0
dock.AutomaticCanvasSize = Enum.AutomaticSize.Y
dock.CanvasSize = UDim2.fromOffset(0, 0)
dock.ZIndex = 15
dock.Parent = main
Instance.new("UICorner", dock).CornerRadius = UDim.new(0, 14)
local dockStroke = Instance.new("UIStroke")
dockStroke.Thickness = 1.2
dockStroke.Transparency = 0.45
dockStroke.Parent = dock
RegisterThemeStroke(dockStroke)

local dockPad = Instance.new("UIPadding")
dockPad.PaddingTop = UDim.new(0, 6)
dockPad.PaddingBottom = UDim.new(0, 6)
dockPad.PaddingLeft = UDim.new(0, 4)
dockPad.PaddingRight = UDim.new(0, 4)
dockPad.Parent = dock

local dockLayout = Instance.new("UIListLayout")
dockLayout.SortOrder = Enum.SortOrder.LayoutOrder
dockLayout.Padding = UDim.new(0, 4)
dockLayout.Parent = dock

local pageContainer = Instance.new("Frame")
pageContainer.Name = "PageContainer"
pageContainer.Size = UDim2.new(1, -120, 1, -52)
pageContainer.Position = UDim2.fromOffset(112, 44)
pageContainer.BackgroundTransparency = 1
pageContainer.ZIndex = 10
pageContainer.Parent = main

type DockItem = { btn: TextButton, pill: Frame, lbl: TextLabel }
local Pages: { [string]: ScrollingFrame } = {}
local DockItems: { [string]: DockItem } = {}
local tabCounter = 0

local function updatePageCanvas(page: ScrollingFrame)
	local list = page:FindFirstChildOfClass("UIListLayout")
	if list then
		page.CanvasSize = UDim2.fromOffset(0, list.AbsoluteContentSize.Y + 20)
	end
end

local function updateCardGeometry(card: Frame)
	local list = card:FindFirstChildOfClass("UIListLayout")
	local pad = card:FindFirstChildOfClass("UIPadding")
	local padH = if pad then pad.PaddingTop.Offset + pad.PaddingBottom.Offset else 14
	if list then
		card.Size = UDim2.new(1, 0, 0, math.max(list.AbsoluteContentSize.Y + padH, 32))
	end
	local parentPage = card.Parent
	if parentPage and parentPage:IsA("ScrollingFrame") then
		updatePageCanvas(parentPage)
	end
end

local function selectTab(id: string)
	for k, page in pairs(Pages) do
		local active = (k == id)
		page.Visible = active
		if active then
			page.CanvasPosition = Vector2.zero
			updatePageCanvas(page)
		end
		local d = DockItems[k]
		if d then
			TweenService:Create(d.btn, TweenInfo.new(0.16), {
				BackgroundColor3 = if active then CurrentAccent else Color3.fromRGB(20, 16, 32),
				BackgroundTransparency = if active then 0.72 else 0.55,
			}):Play()
			TweenService:Create(d.pill, TweenInfo.new(0.16), { BackgroundTransparency = if active then 0 else 1 }):Play()
			d.lbl.TextColor3 = if active then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(210, 205, 230)
		end
	end
end

local function registerTab(id: string, labelText: string): ScrollingFrame
	if Pages[id] then return Pages[id] end
	tabCounter += 1
	local page = Instance.new("ScrollingFrame")
	page.Name = id .. "Page"
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundTransparency = 1
	page.ScrollBarThickness = 4
	page.ScrollBarImageColor3 = CurrentAccent
	page.CanvasSize = UDim2.fromOffset(0, 0)
	page.Visible = false
	page.ZIndex = 10
	page.Parent = pageContainer

	local pList = Instance.new("UIListLayout")
	pList.SortOrder = Enum.SortOrder.LayoutOrder
	pList.Padding = UDim.new(0, 6)
	pList.Parent = page
	pList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() updatePageCanvas(page) end)

	local btn = Instance.new("TextButton")
	btn.LayoutOrder = tabCounter
	btn.Size = UDim2.new(1, 0, 0, 28)
	btn.BackgroundColor3 = Color3.fromRGB(20, 16, 32)
	btn.BackgroundTransparency = 0.55
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.ZIndex = 16
	btn.Parent = dock
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

	local pill = Instance.new("Frame")
	pill.Size = UDim2.fromOffset(3, 14)
	pill.Position = UDim2.new(0, 2, 0.5, -7)
	pill.BackgroundTransparency = 1
	pill.ZIndex = 17
	pill.Parent = btn
	Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)
	RegisterThemeFill(pill)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -14, 1, 0)
	lbl.Position = UDim2.fromOffset(10, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 9.5
	lbl.TextColor3 = Color3.fromRGB(210, 205, 230)
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.ZIndex = 17
	lbl.Parent = btn

	ConnectButton(btn, function() selectTab(id) end)
	Pages[id] = page
	DockItems[id] = { btn = btn, pill = pill, lbl = lbl }
	if tabCounter == 1 then selectTab(id) end
	return page
end

local cardCounter = 0
local function createCard(parentPage: ScrollingFrame, title: string?): Frame
	cardCounter += 1
	local card = Instance.new("Frame")
	card.LayoutOrder = cardCounter
	card.Size = UDim2.new(1, 0, 0, 36)
	card.BackgroundColor3 = Color3.fromRGB(12, 10, 18)
	card.BackgroundTransparency = 0.65
	card.ZIndex = 10
	card.Parent = parentPage
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 0.9
	stroke.Transparency = 0.65
	stroke.Parent = card
	RegisterThemeStroke(stroke)

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 7)
	pad.PaddingBottom = UDim.new(0, 7)
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = card

	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 5)
	list.Parent = card
	list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() updateCardGeometry(card) end)

	if title then
		local hdr = Instance.new("TextLabel")
		hdr.LayoutOrder = 0
		hdr.Size = UDim2.new(1, 0, 0, 14)
		hdr.BackgroundTransparency = 1
		hdr.Text = title
		hdr.Font = Enum.Font.GothamBold
		hdr.TextSize = 9.5
		hdr.TextXAlignment = Enum.TextXAlignment.Left
		hdr.ZIndex = 11
		hdr.Parent = card
		RegisterThemeText(hdr)
	end

	updateCardGeometry(card)
	return card
end

local function addButton(card: Frame, text: string, callback: () -> ()): TextButton
	local btn = Instance.new("TextButton")
	btn.LayoutOrder = #card:GetChildren()
	btn.Size = UDim2.new(1, 0, 0, 28)
	btn.BackgroundColor3 = Color3.fromRGB(22, 18, 32)
	btn.BackgroundTransparency = 0.45
	btn.Text = text
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 9.5
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.AutoButtonColor = false
	btn.ZIndex = 12
	btn.Parent = card
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
	local s = Instance.new("UIStroke")
	s.Thickness = 1
	s.Transparency = 0.5
	s.Parent = btn
	RegisterThemeStroke(s)
	ConnectButton(btn, callback)
	updateCardGeometry(card)
	return btn
end

local function addToggle(card: Frame, title: string, desc: string?, defaultState: boolean, callback: (boolean) -> ())
	local state = defaultState
	local row = Instance.new("TextButton")
	row.LayoutOrder = #card:GetChildren()
	row.Size = UDim2.new(1, 0, 0, if desc then 36 else 28)
	row.BackgroundColor3 = Color3.fromRGB(18, 14, 26)
	row.BackgroundTransparency = 0.6
	row.Text = ""
	row.AutoButtonColor = false
	row.ZIndex = 12
	row.Parent = card
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = row

	local tLbl = Instance.new("TextLabel")
	tLbl.Size = UDim2.new(1, -44, 0, 14)
	tLbl.Position = UDim2.fromOffset(0, if desc then 4 else 7)
	tLbl.BackgroundTransparency = 1
	tLbl.Text = title
	tLbl.Font = Enum.Font.GothamBold
	tLbl.TextSize = 9.5
	tLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.ZIndex = 13
	tLbl.Parent = row

	if desc then
		local dLbl = Instance.new("TextLabel")
		dLbl.Size = UDim2.new(1, -44, 0, 12)
		dLbl.Position = UDim2.fromOffset(0, 19)
		dLbl.BackgroundTransparency = 1
		dLbl.Text = desc
		dLbl.Font = Enum.Font.Gotham
		dLbl.TextSize = 8
		dLbl.TextColor3 = Color3.fromRGB(150, 145, 170)
		dLbl.TextXAlignment = Enum.TextXAlignment.Left
		dLbl.ZIndex = 13
		dLbl.Parent = row
	end

	local switch = Instance.new("Frame")
	switch.Size = UDim2.fromOffset(34, 18)
	switch.Position = UDim2.new(1, -34, 0.5, -9)
	switch.ZIndex = 13
	switch.Parent = row
	Instance.new("UICorner", switch).CornerRadius = UDim.new(1, 0)
	SetActiveToggle(switch, state)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(12, 12)
	knob.Position = if state then UDim2.new(1, -15, 0.5, -6) else UDim2.new(0, 3, 0.5, -6)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.ZIndex = 14
	knob.Parent = switch
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	ConnectButton(row, function()
		state = not state
		SetActiveToggle(switch, state)
		TweenService:Create(knob, TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Position = if state then UDim2.new(1, -15, 0.5, -6) else UDim2.new(0, 3, 0.5, -6),
		}):Play()
		callback(state)
		Engine.SyncCoreConfig()
		Engine.Log(string.format("%s -> %s", title, tostring(state)))
	end)
	updateCardGeometry(card)
end

local function addSlider(card: Frame, title: string, minVal: number, maxVal: number, defaultVal: number, stepVal: number, callback: (number) -> ())
	local currentVal = math.clamp(defaultVal, minVal, maxVal)
	local container = Instance.new("Frame")
	container.LayoutOrder = #card:GetChildren()
	container.Size = UDim2.new(1, 0, 0, 44)
	container.BackgroundColor3 = Color3.fromRGB(18, 14, 26)
	container.BackgroundTransparency = 0.6
	container.ZIndex = 12
	container.Parent = card
	Instance.new("UICorner", container).CornerRadius = UDim.new(0, 8)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = container

	local tLbl = Instance.new("TextLabel")
	tLbl.Size = UDim2.new(1, -54, 0, 16)
	tLbl.Position = UDim2.fromOffset(0, 4)
	tLbl.BackgroundTransparency = 1
	tLbl.Text = title
	tLbl.Font = Enum.Font.GothamBold
	tLbl.TextSize = 9.5
	tLbl.TextColor3 = Color3.fromRGB(240, 235, 255)
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.ZIndex = 13
	tLbl.Parent = container

	local vLbl = Instance.new("TextLabel")
	vLbl.Size = UDim2.fromOffset(46, 16)
	vLbl.Position = UDim2.new(1, -46, 0, 4)
	vLbl.BackgroundTransparency = 1
	vLbl.Text = tostring(currentVal)
	vLbl.Font = Enum.Font.GothamBold
	vLbl.TextSize = 9
	vLbl.ZIndex = 13
	vLbl.Parent = container
	RegisterThemeText(vLbl)

	local track = Instance.new("TextButton")
	track.Size = UDim2.new(1, 0, 0, 8)
	track.Position = UDim2.fromOffset(0, 26)
	track.BackgroundColor3 = Color3.fromRGB(28, 24, 40)
	track.Text = ""
	track.AutoButtonColor = false
	track.ZIndex = 13
	track.Parent = container
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.new((currentVal - minVal) / (maxVal - minVal), 0, 1, 0)
	fill.ZIndex = 13
	fill.Parent = track
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	RegisterThemeFill(fill)

	local function setValue(newVal: number)
		local stepped = math.floor((math.clamp(newVal, minVal, maxVal) / stepVal) + 0.5) * stepVal
		currentVal = math.clamp(stepped, minVal, maxVal)
		fill.Size = UDim2.new((currentVal - minVal) / (maxVal - minVal), 0, 1, 0)
		vLbl.Text = tostring(currentVal)
		callback(currentVal)
		Engine.SyncCoreConfig()
	end

	local sliding = false
	track.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			sliding = true
			if track.AbsoluteSize.X > 0 then
				setValue(minVal + (maxVal - minVal) * math.clamp((input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1))
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then sliding = false end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) and track.AbsoluteSize.X > 0 then
			setValue(minVal + (maxVal - minVal) * math.clamp((input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1))
		end
	end)
	updateCardGeometry(card)
end

local function addChoice(card: Frame, label: string, values: { string }, defaultIndex: number, callback: (string, number) -> ())
	local index = math.clamp(defaultIndex, 1, #values)
	local row = Instance.new("TextButton")
	row.LayoutOrder = #card:GetChildren()
	row.Size = UDim2.new(1, 0, 0, 28)
	row.BackgroundColor3 = Color3.fromRGB(20, 16, 28)
	row.BackgroundTransparency = 0.5
	row.Text = ""
	row.AutoButtonColor = false
	row.ZIndex = 12
	row.Parent = card
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 6)
	pad.Parent = row

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.48, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = label
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 9.5
	lbl.TextColor3 = Color3.fromRGB(240, 235, 255)
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.ZIndex = 13
	lbl.Parent = row

	local valLbl = Instance.new("TextLabel")
	valLbl.Size = UDim2.new(0.52, -4, 1, 0)
	valLbl.Position = UDim2.new(0.48, 4, 0, 0)
	valLbl.BackgroundTransparency = 1
	valLbl.Font = Enum.Font.GothamBold
	valLbl.TextSize = 9
	valLbl.ZIndex = 13
	valLbl.Parent = row
	RegisterThemeText(valLbl)

	local function refresh() valLbl.Text = tostring(values[index]) .. "  ›" end
	refresh()

	ConnectButton(row, function()
		index = (index % #values) + 1
		refresh()
		callback(values[index], index)
		Engine.SyncCoreConfig()
	end)
	updateCardGeometry(card)
end

local function addInput(card: Frame, title: string, placeholder: string, defaultVal: string, callback: (string) -> ())
	local container = Instance.new("Frame")
	container.LayoutOrder = #card:GetChildren()
	container.Size = UDim2.new(1, 0, 0, 48)
	container.BackgroundColor3 = Color3.fromRGB(18, 14, 26)
	container.BackgroundTransparency = 0.6
	container.ZIndex = 12
	container.Parent = card
	Instance.new("UICorner", container).CornerRadius = UDim.new(0, 8)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = container

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 0, 16)
	lbl.Position = UDim2.fromOffset(0, 4)
	lbl.BackgroundTransparency = 1
	lbl.Text = title
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 9.5
	lbl.TextColor3 = Color3.fromRGB(240, 235, 255)
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.ZIndex = 13
	lbl.Parent = container

	local tb = Instance.new("TextBox")
	tb.Size = UDim2.new(1, 0, 0, 20)
	tb.Position = UDim2.fromOffset(0, 22)
	tb.BackgroundColor3 = Color3.fromRGB(24, 20, 34)
	tb.Font = Enum.Font.Gotham
	tb.TextSize = 9
	tb.TextColor3 = Color3.fromRGB(255, 255, 255)
	tb.PlaceholderText = placeholder
	tb.Text = defaultVal
	tb.ClearTextOnFocus = false
	tb.ZIndex = 14
	tb.Parent = container
	Instance.new("UICorner", tb).CornerRadius = UDim.new(0, 6)

	tb.FocusLost:Connect(function()
		callback(tb.Text)
		Engine.SyncCoreConfig()
	end)
	updateCardGeometry(card)
end

local function addReadout(card: Frame, text: string): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.LayoutOrder = #card:GetChildren()
	lbl.Size = UDim2.new(1, 0, 0, 20)
	lbl.BackgroundColor3 = Color3.fromRGB(20, 16, 30)
	lbl.BackgroundTransparency = 0.55
	lbl.Text = "  " .. text
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 8.5
	lbl.TextColor3 = Color3.fromRGB(215, 210, 235)
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.ZIndex = 12
	lbl.Parent = card
	Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 6)
	updateCardGeometry(card)
	return lbl
end

function BoosterSystem.Apply(mainFrame: Frame, setOpenFn: ((boolean) -> ())?)
	local b = EtherealBounty.Booster
	if setOpenFn then setOpenFn(not b["Hide Gui"]) else mainFrame.Visible = not b["Hide Gui"] end
	if b["White Screen"] then
		if not screenOverlay then
			local ov = Instance.new("Frame")
			ov.Name = "WhiteScreenBooster"
			ov.Size = UDim2.fromScale(1, 1)
			ov.BackgroundColor3 = Color3.fromRGB(248, 250, 252)
			ov.BorderSizePixel = 0
			ov.ZIndex = -1
			if mainFrame.Parent then ov.Parent = mainFrame.Parent end
			screenOverlay = ov
		end
		if screenOverlay then screenOverlay.Visible = true end
	elseif screenOverlay then
		screenOverlay.Visible = false
	end
end

-- ============================================================================
-- 6. TABS & MAIN RENDER LOOP
-- ============================================================================
local hunterTab = registerTab("Hunter", "Hunter")
local hunterCard = createCard(hunterTab, "Darling Combat Core & Bounty")
addToggle(hunterCard, "Auto Bounty", "Hunts targets outside safezone", EtherealBounty.Hunter["Auto Bounty"], function(v)
	EtherealBounty.Hunter["Auto Bounty"] = v
	if v then Engine.TriggerImmediateHunt() end
end)
addToggle(hunterCard, "Aimbot", "Player silent/combat aim via Core", EtherealBounty.Hunter["Aimbot"], function(v)
	EtherealBounty.Hunter["Aimbot"] = v
end)
addToggle(hunterCard, "NPC Aimbot", "Targets NPCs/enemies when enabled", EtherealBounty.Hunter["NPC Aimbot"], function(v)
	EtherealBounty.Hunter["NPC Aimbot"] = v
end)
addToggle(hunterCard, "Auto Attack", "Cycles Sword/Melee/Fruit/Gun + Skills + M1", EtherealBounty.Hunter["Auto Attack"], function(v)
	EtherealBounty.Hunter["Auto Attack"] = v
end)
addChoice(hunterCard, "Aim Mode", { "360", "FOV", "180" }, 1, function(v)
	EtherealBounty.Hunter["Aim Mode"] = v
end)
addChoice(hunterCard, "Aim Priority", { "Nearest", "Low HP", "Looking At Me" }, 1, function(v)
	EtherealBounty.Hunter["Aim Priority"] = v :: AimPriority
	Engine.TargetPlayer = nil
	Engine.TriggerImmediateHunt()
end)
addChoice(hunterCard, "Target Hitbox", { "HumanoidRootPart", "Head" }, 1, function(v)
	EtherealBounty.Hunter["Target Part"] = v
end)
addInput(hunterCard, "Selected Player", "Username or display name...", EtherealBounty.Hunter["Selected Target"], function(v)
	EtherealBounty.Hunter["Selected Target"] = v
	Engine.TargetPlayer = nil
	Engine.TriggerImmediateHunt()
end)
addChoice(hunterCard, "Move Mode", { "Instant TP", "Fly" }, 1, function(v)
	EtherealBounty.Hunter["Move Mode"] = v
	Engine.LastTpPos = nil
end)
addToggle(hunterCard, "Void Move", "Uses void skill + pulls target down", EtherealBounty.Hunter["Void Move"], function(v)
	EtherealBounty.Hunter["Void Move"] = v
end)
addChoice(hunterCard, "Void Skill Cat", { "Blox Fruit", "Sword", "Melee", "Gun" }, 1, function(v)
	EtherealBounty.Hunter["Void Skill Category"] = v
end)
addChoice(hunterCard, "Void Skill Key", { "Z", "X", "C", "V", "F" }, 3, function(v)
	EtherealBounty.Hunter["Void Skill Key"] = v
end)
addSlider(hunterCard, "Level Range (±)", 50, 2500, EtherealBounty.Hunter["Level Range"], 50, function(v)
	EtherealBounty.Hunter["Level Range"] = v
end)
addSlider(hunterCard, "Max Aim Range", 100, 2000, EtherealBounty.Hunter["Max Range"], 50, function(v)
	EtherealBounty.Hunter["Max Range"] = v
end)
local targetLbl = addReadout(hunterCard, "Target: None")

local buffCard = createCard(hunterTab, "Prediction, Buffs & Server Hop")
addToggle(buffCard, "Predict Move", "Leads target velocity (skips swords)", EtherealBounty.Hunter["Predict Move"], function(v)
	EtherealBounty.Hunter["Predict Move"] = v
end)
addSlider(buffCard, "Pred Factor (x0.01)", 1, 30, math.floor(EtherealBounty.Hunter["Prediction Amount"] * 100), 1, function(v)
	EtherealBounty.Hunter["Prediction Amount"] = v / 100
end)
addToggle(buffCard, "Auto V3", nil, EtherealBounty.Hunter["Auto V3"], function(v) EtherealBounty.Hunter["Auto V3"] = v end)
addToggle(buffCard, "Auto V4", nil, EtherealBounty.Hunter["Auto V4"], function(v) EtherealBounty.Hunter["Auto V4"] = v end)
addToggle(buffCard, "Auto Haki", nil, EtherealBounty.Hunter["Auto Haki"], function(v) EtherealBounty.Hunter["Auto Haki"] = v end)
addToggle(buffCard, "Auto Observation", nil, EtherealBounty.Hunter["Auto Observation"], function(v) EtherealBounty.Hunter["Auto Observation"] = v end)
addToggle(buffCard, "Auto Hop", nil, EtherealBounty.Hunter["Auto Hop"], function(v)
	EtherealBounty.Hunter["Auto Hop"] = v
	Engine.SessionStart = os.clock()
end)
addSlider(buffCard, "Hop Minutes", 1, 60, EtherealBounty.Hunter["Hop Minutes"], 1, function(v)
	EtherealBounty.Hunter["Hop Minutes"] = v
end)
addButton(buffCard, "Hop Public Server Now", function() Engine.ServerHop("Manual") end)
local hopTimerLbl = addReadout(buffCard, "Hop Timer: --:--")

local espTab = registerTab("Visuals", "Visuals")
local fovCard = createCard(espTab, "FOV Circle & Tracers")
addToggle(fovCard, "FOV Circle", "Shows ring when Aim Mode is FOV", EtherealBounty.FOV["Enabled"], function(v)
	EtherealBounty.FOV["Enabled"] = v
	if v then FOVModule.enable() else FOVModule.disable() end
end)
addChoice(fovCard, "FOV Anchor", { "Center", "Mouse" }, 1, function(v)
	EtherealBounty.FOV["Mode"] = v
end)
addSlider(fovCard, "FOV Radius", 20, 600, EtherealBounty.FOV["Radius"], 10, function(v)
	EtherealBounty.FOV["Radius"] = v
end)
addToggle(fovCard, "FOV Rainbow", nil, EtherealBounty.FOV["Rainbow"], function(v)
	EtherealBounty.FOV["Rainbow"] = v
end)
addToggle(fovCard, "Tracers", "3D Beam + 2D line to active target", EtherealBounty.ESP["Tracers"], function(v)
	EtherealBounty.ESP["Tracers"] = v
	if v then TracersModule.enable() else TracersModule.disable() end
end)
addToggle(fovCard, "Blacklist Fruit F", "Skip F key on Fruit skills", Blacklist.get("Fruit", "F"), function(v)
	Blacklist.set("Fruit", "F", v)
end)

local setupTab = registerTab("Setup", "Setup")
local setupCard = createCard(setupTab, "Setup & Theme")
addToggle(setupCard, "Auto Team", nil, EtherealBounty.Setup["Auto Team"].Enabled, function(v)
	EtherealBounty.Setup["Auto Team"].Enabled = v
end)
addToggle(setupCard, "Lock Cam", "Optional camera lock on LockPlayer", EtherealBounty.Setup["Lock Cam"], function(v)
	EtherealBounty.Setup["Lock Cam"] = v
end)
addSlider(setupCard, "Click Delay (x0.05s)", 1, 40, math.floor((EtherealBounty.Setup["Click Delay"] / 0.05) + 0.5), 1, function(v)
	EtherealBounty.Setup["Click Delay"] = v * 0.05
end)
addChoice(setupCard, "Accent Theme", THEME_ORDER, 1, function(v) ApplyTheme(v) end)
local latestLogLbl = addReadout(setupCard, "Ready.")

Engine.OnStateChange = function(newState: RuntimeState)
	statusBadge.Text = newState
	Notify("State", "Changed to " .. newState)
end
Engine.OnTargetChange = function(targetInfo: string)
	targetLbl.Text = "  Target: " .. targetInfo
end
Engine.OnLog = function(entry: string)
	latestLogLbl.Text = "  " .. entry
end

RunService.RenderStepped:Connect(function()
	Core.updateTargetCycle()
	FOVModule.stepRender()
	TracersModule.stepRender()
end)

local loopTimer = 0
RunService.Heartbeat:Connect(function(dt: number)
	loopTimer += dt
	if loopTimer >= 0.04 then
		local stepDt = loopTimer
		loopTimer = 0
		Engine.EvaluateHealthState()
		Engine.StepBountyHunt(stepDt)
		Engine.CheckAutoHop()

		if EtherealBounty.Hunter["Auto Hop"] then
			local remaining = math.max(0, math.floor((EtherealBounty.Hunter["Hop Minutes"] * 60) - (os.clock() - Engine.SessionStart)))
			hopTimerLbl.Text = string.format("  Hop Timer: %02d:%02d", math.floor(remaining / 60), remaining % 60)
		else
			hopTimerLbl.Text = "  Hop Timer: Disabled"
		end
	end
end)

if EtherealBounty.Hunter["Auto Load AFK"] then
	Engine.QueueAfkReload()
end
setWindowOpen(true)
Engine.Log(APP_TITLE .. " " .. APP_VERSION .. " by " .. APP_AUTHOR .. " loaded.")
Engine.TriggerImmediateHunt()

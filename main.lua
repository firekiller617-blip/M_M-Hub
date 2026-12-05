--!strict
-- ETHEREAL BOUNTY v3.3.0 :: Silent Aimbot + Weapon Cycling + Fixed UI & Void (by firekiller)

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

export type RuntimeState = "Idle" | "Hunting" | "Panic" | "Hopping"
export type AimPriority = "Nearest" | "Lowest HP" | "Selected"

local EtherealBounty = {
	Name = "ETHEREAL BOUNTY",
	Version = "3.3.0",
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
		["Click Delay"] = 0.14,
	},
	Hunter = {
		["Auto Bounty"] = true,
		["Auto Attack"] = true,
		["Aimbot"] = true,
		["Aim Priority"] = ("Nearest" :: AimPriority), -- "Nearest" | "Lowest HP" | "Selected"
		["Selected Target"] = "",
		["Silent Aim"] = true, -- Aims toward target without forcing Camlock
		["Move Mode"] = "Instant TP", -- "Instant TP" | "Fly"
		["Use Blade F On TP"] = true,
		["Fly Speed"] = 260,
		["Void Move"] = false,
		["Void Skill Category"] = "Blox Fruit", -- "Blox Fruit" | "Sword" | "Melee" | "Gun"
		["Void Skill Key"] = "C", -- "Z" | "X" | "C" | "V" | "F"
		["Auto V3"] = true,
		["Auto V4"] = true,
		["Auto Haki"] = true,
		["Auto Observation"] = true,
		["Level Range"] = 500,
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
		["Hit And Run"] = false,
		["Random Position"] = false,
	},
	ESP = {
		["Enabled"] = true,
		["Style"] = "2D Boxes", -- "2D Boxes" | "Overhead Billboard"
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
			["Z"] = { true, 0.06, 0.12 },
			["X"] = { true, 0.08, 0.14 },
			["C"] = { true, 0.08, 0.14 },
		},
		["Sword"] = {
			["Enabled"] = { true, true },
			["Z"] = { true, 0.06, 0.12 },
			["X"] = { true, 0.08, 0.14 },
		},
		["Blox Fruit"] = {
			["Enabled"] = { true, true },
			["Z"] = { true, 0.08, 0.14 },
			["X"] = { true, 0.08, 0.14 },
			["C"] = { true, 0.08, 0.14 },
			["V"] = { true, 0.10, 0.16 },
			["F"] = { true, 0.06, 0.12 },
		},
		["Gun"] = {
			["Enabled"] = { true, true },
			["Z"] = { true, 0.06, 0.12 },
			["X"] = { true, 0.08, 0.14 },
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

-- ============================================================================
-- 1. RUNTIME ENGINE: SILENT AIMBOT, WEAPON CYCLING, INSTANT TP & VOID MOVE
-- ============================================================================
local Engine = {}
Engine.Logs = {} :: { string }
Engine.Cooldowns = {} :: { [string]: number }
Engine.TargetPlayer = nil :: Player?
Engine.AimPoint = nil :: Vector3?
Engine.ActiveCategory = "Melee"
Engine.LastTpTarget = nil :: Player?
Engine.LastTpPos = nil :: Vector3?
Engine.LastBladeFCast = 0
Engine.LastVoidMove = 0
Engine.LastAttack = 0
Engine.LastWeaponSwap = 0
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

local SKILL_ORDER = { "Z", "X", "C", "V", "F" }
local WEAPON_CYCLE = { "Melee", "Sword", "Blox Fruit", "Gun" }
local KEY_MAP: { [string]: Enum.KeyCode } = {
	Z = Enum.KeyCode.Z,
	X = Enum.KeyCode.X,
	C = Enum.KeyCode.C,
	V = Enum.KeyCode.V,
	F = Enum.KeyCode.F,
}

local function getAimScreenCoords(worldPos: Vector3?): (number, number)
	local cam = Workspace.CurrentCamera
	local vp = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	if cam and worldPos then
		local screenPt, onScreen = cam:WorldToViewportPoint(worldPos)
		if onScreen and screenPt.Z > 0 then
			return math.clamp(math.floor(screenPt.X), 1, math.max(1, math.floor(vp.X - 1))),
				math.clamp(math.floor(screenPt.Y), 1, math.max(1, math.floor(vp.Y - 1)))
		end
	end
	return math.floor(vp.X * 0.5), math.floor(vp.Y * 0.5)
end

local function sendKey(keyCode: Enum.KeyCode)
	pcall(function()
		VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
		task.delay(0.035, function()
			pcall(function()
				VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
			end)
		end)
	end)
end

local function sendM1At(worldPos: Vector3?)
	local x, y = getAimScreenCoords(worldPos)
	pcall(function()
		VirtualInputManager:SendMouseMoveEvent(x, y, game)
		VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 0)
		task.delay(0.03, function()
			pcall(function()
				VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 0)
			end)
		end)
	end)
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
	local stamp = os.date("!%H:%M:%S")
	local entry = string.format("[%s] %s", tostring(stamp), message)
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
	local attrLvl = plr:GetAttribute("Level")
	if typeof(attrLvl) == "number" then
		return attrLvl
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
	local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return false
	end
	if char:FindFirstChildOfClass("ForceField") then
		return true
	end
	if char:GetAttribute("SafeZone") == true or char:GetAttribute("InSafeZone") == true then
		return true
	end

	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { char }

	local parts = Workspace:GetPartBoundsInRadius(hrp.Position, 16, overlap)
	for _, part in ipairs(parts) do
		local n = string.lower(part.Name)
		if string.find(n, "safe", 1, true) or string.find(n, "sanctuary", 1, true) or string.find(n, "protected", 1, true) then
			return true
		end
		local parentModel = part.Parent
		if parentModel then
			local pn = string.lower(parentModel.Name)
			if string.find(pn, "safezone", 1, true) or string.find(pn, "safe zone", 1, true) then
				return true
			end
		end
	end
	return false
end

function Engine.IsValidTarget(plr: Player, myLevel: number, range: number): boolean
	local lp = Players.LocalPlayer
	if not lp or plr == lp then
		return false
	end
	if EtherealBounty.Setup["Auto Team"].Enabled and plr.Team and lp.Team and plr.Team == lp.Team then
		return false
	end
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or hum.Health <= 0 or not hrp then
		return false
	end
	if Engine.IsInSafeZone(char) then
		return false
	end
	local targetLevel = Engine.GetPlayerLevel(plr)
	if myLevel > 1 and targetLevel > 1 then
		return math.abs(targetLevel - myLevel) <= range
	end
	return true
end

function Engine.FindTarget(): Player?
	local lp = Players.LocalPlayer
	if not lp then
		return nil
	end
	local myChar = lp.Character
	local myRoot = myChar and (myChar:FindFirstChild("HumanoidRootPart") :: BasePart?)
	local myLevel = Engine.GetPlayerLevel(lp)
	local range = EtherealBounty.Hunter["Level Range"]
	local priority = EtherealBounty.Hunter["Aim Priority"]

	if priority == "Selected" then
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
	end

	local bestPlr: Player? = nil
	local bestScore = math.huge

	for _, plr in ipairs(Players:GetPlayers()) do
		if Engine.IsValidTarget(plr, myLevel, range) then
			local root = plr.Character and (plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?)
			local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
			local score = math.huge
			if priority == "Lowest HP" and hum then
				score = hum.Health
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

local function matchesCategory(toolName: string, category: string): boolean
	local n = string.lower(toolName)
	local cat = string.lower(category)
	if cat == "blox fruit" then
		return string.find(n, "fruit", 1, true) ~= nil
			or string.find(n, "blade", 1, true) ~= nil
			or string.find(n, "dough", 1, true) ~= nil
			or string.find(n, "leopard", 1, true) ~= nil
			or string.find(n, "kitsune", 1, true) ~= nil
			or string.find(n, "portal", 1, true) ~= nil
			or string.find(n, "buddha", 1, true) ~= nil
			or string.find(n, "magma", 1, true) ~= nil
			or string.find(n, "light", 1, true) ~= nil
			or string.find(n, "ice", 1, true) ~= nil
			or string.find(n, "flame", 1, true) ~= nil
			or string.find(n, "dark", 1, true) ~= nil
			or string.find(n, "venom", 1, true) ~= nil
			or string.find(n, "shadow", 1, true) ~= nil
			or string.find(n, "mammoth", 1, true) ~= nil
			or string.find(n, "dragon", 1, true) ~= nil
			or string.find(n, "phoenix", 1, true) ~= nil
			or string.find(n, "rumble", 1, true) ~= nil
			or string.find(n, "spirit", 1, true) ~= nil
			or string.find(n, "control", 1, true) ~= nil
	elseif cat == "sword" then
		return string.find(n, "sword", 1, true) ~= nil
			or string.find(n, "katana", 1, true) ~= nil
			or string.find(n, "cutlass", 1, true) ~= nil
			or string.find(n, " saber", 1, true) ~= nil
			or string.find(n, "saber", 1, true) ~= nil
			or string.find(n, "bisento", 1, true) ~= nil
			or string.find(n, "trident", 1, true) ~= nil
			or string.find(n, "yami", 1, true) ~= nil
			or string.find(n, "ttk", 1, true) ~= nil
			or string.find(n, "cdk", 1, true) ~= nil
			or string.find(n, "anchor", 1, true) ~= nil
	elseif cat == "gun" then
		return string.find(n, "gun", 1, true) ~= nil
			or string.find(n, "pistol", 1, true) ~= nil
			or string.find(n, "rifle", 1, true) ~= nil
			or string.find(n, "bow", 1, true) ~= nil
			or string.find(n, "musket", 1, true) ~= nil
			or string.find(n, "flintlock", 1, true) ~= nil
			or string.find(n, "slingshot", 1, true) ~= nil
			or string.find(n, "guitar", 1, true) ~= nil
			or string.find(n, "kabucha", 1, true) ~= nil
			or string.find(n, "bazaar", 1, true) ~= nil
	elseif cat == "melee" then
		return string.find(n, "combat", 1, true) ~= nil
			or string.find(n, "melee", 1, true) ~= nil
			or string.find(n, "style", 1, true) ~= nil
			or string.find(n, "fighting", 1, true) ~= nil
			or string.find(n, "step", 1, true) ~= nil
			or string.find(n, "claw", 1, true) ~= nil
			or string.find(n, "talon", 1, true) ~= nil
			or string.find(n, "karate", 1, true) ~= nil
			or string.find(n, "sanguine", 1, true) ~= nil
			or string.find(n, "godhuman", 1, true) ~= nil
			or string.find(n, "superhuman", 1, true) ~= nil
			or string.find(n, "dragon breath", 1, true) ~= nil
	end
	return false
end

function Engine.EquipToolByCategory(category: string?): Tool?
	local lp = Players.LocalPlayer
	local char = lp and lp.Character
	local backpack = lp and lp:FindFirstChildOfClass("Backpack")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not backpack or not hum then
		return nil
	end

	local equipped = char:FindFirstChildOfClass("Tool")
	if not category then
		return equipped
	end

	if equipped and matchesCategory(equipped.Name, category) then
		Engine.ActiveCategory = category
		return equipped
	end

	for _, item in ipairs(backpack:GetChildren()) do
		if item:IsA("Tool") and matchesCategory(item.Name, category) then
			pcall(function()
				hum:EquipTool(item)
			end)
			Engine.ActiveCategory = category
			return item
		end
	end

	-- Fallback: if a category has no named match, pick an unused tool when cycling
	for _, item in ipairs(backpack:GetChildren()) do
		if item:IsA("Tool") then
			pcall(function()
				hum:EquipTool(item)
			end)
			Engine.ActiveCategory = category
			return item
		end
	end

	return equipped
end

function Engine.TriggerBladeFruitF()
	if not EtherealBounty.Hunter["Use Blade F On TP"] then
		return
	end
	if (os.clock() - Engine.LastBladeFCast) < 0.8 then
		return
	end
	Engine.LastBladeFCast = os.clock()
	Engine.EquipToolByCategory("Blox Fruit")
	sendKey(Enum.KeyCode.F)
end

-- Computes target aim point & aims silently toward target without forcing Camlock
function Engine.ComputeAndApplyAim()
	if not EtherealBounty.Hunter["Aimbot"] then
		return
	end
	local target = Engine.TargetPlayer
	local char = target and target.Character
	local targetRoot = char and (char:FindFirstChild("HumanoidRootPart") :: BasePart?)
	local head = char and (char:FindFirstChild("Head") :: BasePart?)
	if not target or not targetRoot then
		Engine.AimPoint = nil
		return
	end

	local basePos = if head then head.Position:Lerp(targetRoot.Position, 0.35) else targetRoot.Position
	if EtherealBounty.Hunter["Predict Move"] then
		local lp = Players.LocalPlayer
		local myRoot = lp and lp.Character and (lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?)
		local dist = if myRoot then (targetRoot.Position - myRoot.Position).Magnitude else 20
		local lead = math.clamp(dist / 240, 0.03, 0.20)
		basePos += targetRoot.AssemblyLinearVelocity * lead
	end
	Engine.AimPoint = basePos

	local lp = Players.LocalPlayer
	local myRoot = lp and lp.Character and (lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?)
	if myRoot then
		local lookGoal = Vector3.new(basePos.X, myRoot.Position.Y, basePos.Z)
		if (lookGoal - myRoot.Position).Magnitude > 0.2 then
			myRoot.CFrame = CFrame.lookAt(myRoot.Position, lookGoal)
		end
	end

	-- Optional Lock Cam only if user explicitly enables Setup["Lock Cam"]
	if EtherealBounty.Setup["Lock Cam"] then
		local cam = Workspace.CurrentCamera
		if cam then
			cam.CameraType = Enum.CameraType.Custom
			local goalCf = CFrame.lookAt(cam.CFrame.Position, basePos)
			cam.CFrame = cam.CFrame:Lerp(goalCf, 0.22)
		end
	end
end

function Engine.StepAbilities()
	local lp = Players.LocalPlayer
	local char = lp and lp.Character
	if not char then
		return
	end

	if EtherealBounty.Hunter["Auto Haki"] and (os.clock() - Engine.LastHaki) >= 6 then
		Engine.LastHaki = os.clock()
		local hasBuso = char:FindFirstChild("Buso") ~= nil or char:FindFirstChild("HasBuso") ~= nil
		if not hasBuso then
			sendKey(Enum.KeyCode.J)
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
		sendKey(Enum.KeyCode.E)
	end

	if EtherealBounty.Hunter["Auto V3"] and (os.clock() - Engine.LastV3) >= 12 then
		Engine.LastV3 = os.clock()
		sendKey(Enum.KeyCode.T)
	end

	if EtherealBounty.Hunter["Auto V4"] and (os.clock() - Engine.LastV4) >= 18 then
		Engine.LastV4 = os.clock()
		sendKey(Enum.KeyCode.Y)
	end
end

function Engine.PerformAttackAndSkills(targetChar: Model)
	if not EtherealBounty.Hunter["Auto Attack"] then
		return
	end

	Engine.ComputeAndApplyAim()
	local aimPos = Engine.AimPoint
	if not aimPos then
		local tr = targetChar:FindFirstChild("HumanoidRootPart") :: BasePart?
		aimPos = tr and tr.Position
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

	local firedSkill = false
	for _, catName in ipairs(categories) do
		local catTable = (EtherealBounty.Skills :: any)[catName]
		if typeof(catTable) == "table" and (typeof(catTable.Enabled) ~= "table" or catTable.Enabled[1] ~= false) then
			for _, keyName in ipairs(SKILL_ORDER) do
				local skillTuple = catTable[keyName]
				if typeof(skillTuple) == "table" and skillTuple[1] == true then
					local cdKey = catName .. ":" .. keyName
					local readyAt = Engine.Cooldowns[cdKey] or 0
					if os.clock() >= readyAt then
						local preDelay = tonumber(skillTuple[2]) or 0.05
						local postDelay = tonumber(skillTuple[3]) or 0.12
						Engine.Cooldowns[cdKey] = os.clock() + math.max(0.28, preDelay + postDelay + 0.12)

						local equipped = Engine.EquipToolByCategory(catName)
						Engine.ComputeAndApplyAim()
						local kc = KEY_MAP[keyName]
						if kc then
							sendKey(kc)
						end
						if equipped then
							pcall(function()
								equipped:Activate()
							end)
						end
						task.delay(0.05, function()
							sendM1At(Engine.AimPoint or aimPos)
						end)
						firedSkill = true
						Engine.Log(string.format("[%s] %s + M1", catName, keyName))
						break
					end
				end
			end
		end
		if firedSkill then
			break
		end
	end

	-- Cycle weapons & M1 continuously between skill cooldowns
	local clickDelay = math.max(0.06, EtherealBounty.Setup["Click Delay"])
	if (os.clock() - Engine.LastAttack) >= clickDelay then
		Engine.LastAttack = os.clock()
		if (os.clock() - Engine.LastWeaponSwap) >= 0.35 then
			Engine.LastWeaponSwap = os.clock()
			local curIdx = 1
			for i, c in ipairs(WEAPON_CYCLE) do
				if c == Engine.ActiveCategory then
					curIdx = i
					break
				end
			end
			local nextCat = WEAPON_CYCLE[(curIdx % #WEAPON_CYCLE) + 1]
			Engine.EquipToolByCategory(nextCat)
		end
		local tool = Engine.EquipToolByCategory(nil)
		if tool then
			pcall(function()
				tool:Activate()
			end)
		end
		sendM1At(aimPos)
	end
end

function Engine.ExecuteVoidMove(targetChar: Model)
	if not EtherealBounty.Hunter["Void Move"] then
		return
	end
	if (os.clock() - Engine.LastVoidMove) < 0.85 then
		return
	end
	local targetRoot = targetChar:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not targetRoot then
		return
	end
	Engine.LastVoidMove = os.clock()

	local cat = EtherealBounty.Hunter["Void Skill Category"]
	local keyName = EtherealBounty.Hunter["Void Skill Key"]
	Engine.EquipToolByCategory(cat)
	local kc = KEY_MAP[keyName]
	if kc then
		sendKey(kc)
	end

	local fallLimit = Workspace.FallenPartsDestroyHeight
	local voidY = if fallLimit < 0 and fallLimit > -10000 then fallLimit - 250 else -6000
	local voidCf = CFrame.new(targetRoot.Position.X, voidY, targetRoot.Position.Z)

	pcall(function()
		for _, part in ipairs(targetChar:GetDescendants()) do
			if part:IsA("BasePart") then
				part.AssemblyLinearVelocity = Vector3.new(0, -1200, 0)
				part.Velocity = Vector3.new(0, -1200, 0)
			end
		end
		targetChar:PivotTo(voidCf)
		targetRoot.CFrame = voidCf
	end)
	Engine.Log(string.format("Void -> %s (%s %s)", targetChar.Name, cat, keyName))
end

function Engine.InstantTeleportTo(goalPos: Vector3, lookAtPos: Vector3, forceSnap: boolean)
	local lp = Players.LocalPlayer
	local char = lp and lp.Character
	local myRoot = char and (char:FindFirstChild("HumanoidRootPart") :: BasePart?)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not myRoot then
		return
	end

	local movedEnough = (not Engine.LastTpPos) or ((goalPos - Engine.LastTpPos).Magnitude > 2.2) or ((myRoot.Position - goalPos).Magnitude > 4.5)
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
		char:PivotTo(targetCf)
		myRoot.CFrame = targetCf
	end)
end

function Engine.MoveToPosition(myRoot: BasePart, goalPos: Vector3, lookAtPos: Vector3, dt: number, forceSnap: boolean)
	local mode = EtherealBounty.Hunter["Move Mode"]
	if mode == "Instant TP" then
		Engine.InstantTeleportTo(goalPos, lookAtPos, forceSnap)
		return
	end

	local delta = goalPos - myRoot.Position
	local dist = delta.Magnitude
	local speed = math.max(40, EtherealBounty.Hunter["Fly Speed"])
	local nextPos = if dist <= speed * dt then goalPos else myRoot.Position + (delta.Unit * speed * dt)
	myRoot.AssemblyLinearVelocity = Vector3.zero
	myRoot.CFrame = CFrame.lookAt(nextPos, lookAtPos)
end

function Engine.StepBountyHunt(dt: number)
	if not EtherealBounty.Hunter["Auto Bounty"] then
		Engine.EmptySince = nil
		Engine.LastTpTarget = nil
		Engine.LastTpPos = nil
		Engine.AimPoint = nil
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

	local lp = Players.LocalPlayer
	local myChar = lp and lp.Character
	if Engine.IsInSafeZone(myChar) then
		if Engine.OnTargetChange then
			Engine.OnTargetChange("In Safezone")
		end
		return
	end

	local myRoot = myChar and (myChar:FindFirstChild("HumanoidRootPart") :: BasePart?)
	local myLevel = if lp then Engine.GetPlayerLevel(lp) else 1
	local range = EtherealBounty.Hunter["Level Range"]

	local current = Engine.TargetPlayer
	if not current or not current.Parent or not Engine.IsValidTarget(current, myLevel, range) then
		current = Engine.FindTarget()
		Engine.TargetPlayer = current
		Engine.LastTpPos = nil
		if current then
			Engine.EmptySince = nil
			Engine.Log(string.format("Target: %s (Lvl %d)", current.Name, Engine.GetPlayerLevel(current)))
			if Engine.OnTargetChange then
				Engine.OnTargetChange(string.format("%s (Lv.%d)", current.Name, Engine.GetPlayerLevel(current)))
			end
		else
			Engine.LastTpTarget = nil
			Engine.AimPoint = nil
			if not Engine.EmptySince then
				Engine.EmptySince = os.clock()
			end
			if Engine.OnTargetChange then
				Engine.OnTargetChange("No PvP Target")
			end
		end
	end

	if current and current.Character then
		Engine.SetState("Hunting")
		local targetRoot = current.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if myRoot and targetRoot then
			local isNewTarget = Engine.LastTpTarget ~= current
			if isNewTarget then
				Engine.LastTpTarget = current
			end

			local aimPoint = targetRoot.Position
			if EtherealBounty.Hunter["Predict Move"] then
				aimPoint += targetRoot.AssemblyLinearVelocity * 0.10
			end

			local offset = Vector3.new(0, 3.0, -3.0)
			if EtherealBounty.Hunter["Random Position"] then
				offset = Vector3.new(0, 4.5, -3.5)
			elseif EtherealBounty.Hunter["Hit And Run"] then
				offset = Vector3.new(0, 8, -4)
			end

			local goalPos = aimPoint + offset
			Engine.MoveToPosition(myRoot, goalPos, aimPoint, dt, isNewTarget)
			if isNewTarget and EtherealBounty.Hunter["Move Mode"] == "Instant TP" then
				Engine.TriggerBladeFruitF()
			end
			Engine.ComputeAndApplyAim()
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
		local lp = Players.LocalPlayer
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
	Engine.Log(string.format("Hop (%s | Region: %s)", reason or "Manual", EtherealBounty.Setup["Hop Region"]))

	if saveConfigRef then
		saveConfigRef()
	end
	Engine.QueueAfkReload()

	local placeId = game.PlaceId
	local jobId = game.JobId
	local servers: { string } = {}

	pcall(function()
		local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100", placeId)
		local raw = game:HttpGet(url)
		local decoded = HttpService:JSONDecode(raw)
		if typeof(decoded) == "table" and typeof(decoded.data) == "table" then
			for _, srv in ipairs(decoded.data) do
				if typeof(srv) == "table" and typeof(srv.id) == "string" and srv.id ~= jobId then
					local playing = tonumber(srv.playing) or 0
					local maxPlayers = tonumber(srv.maxPlayers) or 1
					if playing < maxPlayers then
						table.insert(servers, srv.id)
					end
				end
			end
		end
	end)

	local ok = false
	if #servers > 0 then
		local chosen = servers[math.random(1, #servers)]
		ok = pcall(function()
			TeleportService:TeleportToPlaceInstance(placeId, chosen, Players.LocalPlayer)
		end)
	end
	if not ok then
		pcall(function()
			TeleportService:Teleport(placeId, Players.LocalPlayer)
		end)
	end

	task.delay(8, function()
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

	local hopSeconds = math.max(1, EtherealBounty.Hunter["Hop Minutes"]) * 60
	if (os.clock() - Engine.SessionStart) >= hopSeconds then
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
	local lp = Players.LocalPlayer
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
-- 2. BOOSTER SUBSYSTEM
-- ============================================================================
local BoosterSystem = {}
local screenOverlay: Frame? = nil

function BoosterSystem.Apply(mainFrame: Frame, setOpenFn: ((boolean) -> ())?)
	local b = EtherealBounty.Booster
	if setOpenFn then
		setOpenFn(not b["Hide Gui"])
	else
		mainFrame.Visible = not b["Hide Gui"]
	end

	if b["White Screen"] then
		if not screenOverlay then
			local overlay = Instance.new("Frame")
			overlay.Name = "WhiteScreenBooster"
			overlay.Size = UDim2.fromScale(1, 1)
			overlay.BackgroundColor3 = Color3.fromRGB(248, 250, 252)
			overlay.BorderSizePixel = 0
			overlay.ZIndex = -1
			if mainFrame.Parent then
				overlay.Parent = mainFrame.Parent
			end
			screenOverlay = overlay
		end
		if screenOverlay then
			screenOverlay.Visible = true
		end
	elseif screenOverlay then
		screenOverlay.Visible = false
	end
end

-- ============================================================================
-- 3. DARLING X LIQUID GLASS UI (by firekiller)
-- ============================================================================
local APP_TITLE = EtherealBounty.Name
local APP_VERSION = "v" .. EtherealBounty.Version
local APP_AUTHOR = "firekiller"
local DEFAULT_LOGO_ID = "rbxassetid://133155251609559"
local CONFIG_FILE = "EtherealBounty_Config.json"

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
		if now - lastClick < 0.2 then
			return
		end
		lastClick = now
		task.spawn(function()
			local ok, err = pcall(callback)
			if not ok then
				Engine.Log("UI error: " .. tostring(err))
			end
		end)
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
local RainbowSpeed = 0.4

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
		if s.Parent then
			s.Color = CurrentAccent
		end
	end
	for _, l in ipairs(ThemeTexts) do
		if l.Parent then
			l.TextColor3 = CurrentAccent
		end
	end
	for _, f in ipairs(ThemeFills) do
		if f.Parent then
			f.BackgroundColor3 = CurrentAccent
		end
	end
	for t in pairs(ActiveToggles) do
		if t.Parent then
			t.BackgroundColor3 = CurrentAccent
		end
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
	if not THEMES[name] then
		return
	end
	CurrentThemeName = name
	IsRainbowTheme = (name == "Rainbow")
	if not IsRainbowTheme then
		CurrentAccent = THEMES[name]
		UpdateThemeColors()
	end
	if TriggerAutoSave then
		TriggerAutoSave()
	end
end

RunService.Heartbeat:Connect(function()
	if IsRainbowTheme then
		CurrentAccent = Color3.fromHSV((os.clock() * RainbowSpeed) % 1, 0.85, 1)
		UpdateThemeColors()
	end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "EtherealBounty_LiquidGlass"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10000
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function()
	if (syn :: any) and (syn :: any).protect_gui then
		(syn :: any).protect_gui(gui)
	end
	gui.Parent = parentGui
end)

local ToastContainer = Instance.new("Frame")
ToastContainer.Size = UDim2.new(0, 220, 1, -40)
ToastContainer.Position = UDim2.new(1, -235, 0, 20)
ToastContainer.BackgroundTransparency = 1
ToastContainer.ZIndex = 500
ToastContainer.Parent = gui

local ToastList = Instance.new("UIListLayout")
ToastList.VerticalAlignment = Enum.VerticalAlignment.Bottom
ToastList.Padding = UDim.new(0, 8)
ToastList.Parent = ToastContainer

local activeToast: Frame? = nil
local activeToastTimer: thread? = nil

local function Notify(titleText: string, msgText: string, duration: number?, force: boolean?)
	if suspendSave and not force then
		return
	end
	local dur = duration or 2.2
	if activeToastTimer then
		pcall(task.cancel, activeToastTimer)
		activeToastTimer = nil
	end
	if activeToast and activeToast.Parent then
		activeToast:Destroy()
		activeToast = nil
	end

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
			local outTw = TweenService:Create(toast, TweenInfo.new(0.22, Enum.EasingStyle.Quart), {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 0),
			})
			outTw:Play()
			outTw.Completed:Wait()
			if toast.Parent then
				toast:Destroy()
			end
			if activeToast == toast then
				activeToast = nil
			end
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

local rainContainer = Instance.new("Frame")
rainContainer.Name = "RainLayer"
rainContainer.Size = UDim2.fromScale(1, 1)
rainContainer.BackgroundTransparency = 1
rainContainer.ClipsDescendants = true
rainContainer.ZIndex = 2
rainContainer.Parent = main
Instance.new("UICorner", rainContainer).CornerRadius = UDim.new(0, 22)

local RainEnabled = true
local MaxRainDrops = 14
local rainPool: { Frame } = {}
local dropTweens: { [number]: Tween } = {}
local rainActive = false

for i = 1, 30 do
	local drop = Instance.new("Frame")
	drop.Size = UDim2.fromOffset(2, 20)
	drop.BackgroundTransparency = 1
	drop.BorderSizePixel = 0
	drop.Visible = false
	drop.Parent = rainContainer
	Instance.new("UICorner", drop).CornerRadius = UDim.new(1, 0)
	table.insert(rainPool, drop)
end

local function stopRain()
	rainActive = false
	for i, drop in ipairs(rainPool) do
		if dropTweens[i] then
			pcall(function()
				dropTweens[i]:Cancel()
			end)
			dropTweens[i] = nil
		end
		drop.Visible = false
	end
end

local function animateDrop(i: number)
	local drop = rainPool[i]
	if not rainActive or not main.Visible or not RainEnabled or i > MaxRainDrops or not drop then
		if drop then
			drop.Visible = false
		end
		return
	end
	local startX = math.random(1, 99) / 100
	drop.Size = UDim2.fromOffset(2, math.random(14, 26))
	drop.Position = UDim2.fromScale(startX, -0.15)
	drop.BackgroundColor3 = CurrentAccent
	drop.BackgroundTransparency = math.random(2, 5) / 10
	drop.Visible = true

	if dropTweens[i] then
		pcall(function()
			dropTweens[i]:Cancel()
		end)
	end
	local tw = TweenService:Create(drop, TweenInfo.new(math.random(4, 9) / 10, Enum.EasingStyle.Linear), {
		Position = UDim2.fromScale(startX - (math.random(3, 8) / 100), 1.15),
		BackgroundTransparency = 1,
	})
	dropTweens[i] = tw
	tw.Completed:Connect(function()
		if rainActive and main.Visible and RainEnabled and i <= MaxRainDrops then
			task.delay(math.random(1, 5) / 50, function()
				animateDrop(i)
			end)
		else
			drop.Visible = false
		end
	end)
	tw:Play()
end

local function startRain()
	if rainActive or not main.Visible or not RainEnabled then
		return
	end
	rainActive = true
	for i = 1, math.clamp(MaxRainDrops, 1, 30) do
		task.delay((i - 1) * 0.06, function()
			if rainActive and main.Visible and RainEnabled and i <= MaxRainDrops then
				animateDrop(i)
			end
		end)
	end
end

main:GetPropertyChangedSignal("Visible"):Connect(function()
	if main.Visible and RainEnabled then
		startRain()
	else
		stopRain()
	end
end)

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
	if isTransitioning then
		return
	end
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
		tw.Completed:Connect(function()
			isTransitioning = false
		end)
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
		end)
		tw:Play()
	end
end

createHeaderBtn("-", -60, Color3.fromRGB(255, 255, 255), function()
	setWindowOpen(false)
end)

local espCleanupRef: (() -> ())? = nil
createHeaderBtn("X", -30, Color3.fromRGB(255, 75, 75), function()
	stopRain()
	if espCleanupRef then
		espCleanupRef()
	end
	if screenOverlay then
		screenOverlay:Destroy()
	end
	gui:Destroy()
end)

ConnectButton(FloatingOpen, function()
	setWindowOpen(true)
end)

local dragging = false
local dragStart = Vector2.zero
local startPos = main.Position

header.InputBegan:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = main.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end
end)

UserInputService.InputChanged:Connect(function(input: InputObject)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - dragStart
		main.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + delta.X,
			startPos.Y.Scale,
			startPos.Y.Offset + delta.Y
		)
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

type ToggleEntry = { set: (boolean, boolean?) -> (), get: () -> boolean }
type SliderEntry = { set: (number, boolean?) -> (), get: () -> number }
type ChoiceEntry = { set: (string | number, boolean?) -> (), get: () -> (any, number) }
type InputEntry = { set: (string) -> (), get: () -> string }

local UI_TOGGLES: { [string]: ToggleEntry } = {}
local UI_SLIDERS: { [string]: SliderEntry } = {}
local UI_CHOICES: { [string]: ChoiceEntry } = {}
local UI_INPUTS: { [string]: InputEntry } = {}

local function saveConfig()
	if suspendSave then
		return
	end
	local wFn = (writefile :: any)
	if typeof(wFn) ~= "function" then
		return
	end
	pcall(function()
		local togglesOut: { [string]: boolean } = {}
		for k, v in pairs(UI_TOGGLES) do
			togglesOut[k] = v.get()
		end
		local slidersOut: { [string]: number } = {}
		for k, v in pairs(UI_SLIDERS) do
			slidersOut[k] = v.get()
		end
		local choicesOut: { [string]: { value: any, index: number } } = {}
		for k, v in pairs(UI_CHOICES) do
			local val, idx = v.get()
			choicesOut[k] = { value = val, index = idx }
		end
		local inputsOut: { [string]: string } = {}
		for k, v in pairs(UI_INPUTS) do
			inputsOut[k] = v.get()
		end
		wFn(CONFIG_FILE, HttpService:JSONEncode({
			Theme = CurrentThemeName,
			Toggles = togglesOut,
			Sliders = slidersOut,
			Choices = choicesOut,
			Inputs = inputsOut,
		}))
	end)
end

saveConfigRef = saveConfig

TriggerAutoSave = function()
	if not suspendSave then
		task.defer(saveConfig)
	end
end

local function loadConfig()
	local iFn = (isfile :: any)
	local rFn = (readfile :: any)
	if typeof(iFn) ~= "function" or typeof(rFn) ~= "function" then
		return
	end
	local okExists, exists = pcall(iFn, CONFIG_FILE)
	if not okExists or not exists then
		return
	end
	suspendSave = true
	pcall(function()
		local cfg = HttpService:JSONDecode(rFn(CONFIG_FILE))
		if typeof(cfg) ~= "table" then
			return
		end
		if typeof(cfg.Theme) == "string" and THEMES[cfg.Theme] then
			ApplyTheme(cfg.Theme)
		end
		if typeof(cfg.Toggles) == "table" then
			for k, val in pairs(cfg.Toggles) do
				if UI_TOGGLES[k] then
					UI_TOGGLES[k].set(val == true, true)
				end
			end
		end
		if typeof(cfg.Sliders) == "table" then
			for k, val in pairs(cfg.Sliders) do
				local num = tonumber(val)
				if UI_SLIDERS[k] and num then
					UI_SLIDERS[k].set(num, true)
				end
			end
		end
		if typeof(cfg.Choices) == "table" then
			for k, entry in pairs(cfg.Choices) do
				if UI_CHOICES[k] then
					local target = if typeof(entry) == "table" then (entry.index or entry.value) else entry
					if target ~= nil then
						UI_CHOICES[k].set(target, true)
					end
				end
			end
		end
		if typeof(cfg.Inputs) == "table" then
			for k, val in pairs(cfg.Inputs) do
				if UI_INPUTS[k] then
					UI_INPUTS[k].set(tostring(val))
				end
			end
		end
	end)
	suspendSave = false
end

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
			TweenService:Create(d.pill, TweenInfo.new(0.16), {
				BackgroundTransparency = if active then 0 else 1,
			}):Play()
			d.lbl.TextColor3 = if active then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(210, 205, 230)
		end
	end
end

local function registerTab(id: string, labelText: string): ScrollingFrame
	if Pages[id] then
		return Pages[id]
	end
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
	pList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		updatePageCanvas(page)
	end)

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

	ConnectButton(btn, function()
		selectTab(id)
	end)

	Pages[id] = page
	DockItems[id] = { btn = btn, pill = pill, lbl = lbl }
	if tabCounter == 1 then
		selectTab(id)
	end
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
	list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		updateCardGeometry(card)
	end)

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

	ConnectButton(btn, function()
		TweenService:Create(btn, TweenInfo.new(0.1), { BackgroundTransparency = 0.15 }):Play()
		task.delay(0.12, function()
			TweenService:Create(btn, TweenInfo.new(0.16), { BackgroundTransparency = 0.45 }):Play()
		end)
		callback()
	end)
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

	local function setState(nextVal: boolean, runCb: boolean?)
		state = nextVal
		SetActiveToggle(switch, state)
		TweenService:Create(knob, TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Position = if state then UDim2.new(1, -15, 0.5, -6) else UDim2.new(0, 3, 0.5, -6),
		}):Play()
		if runCb then
			callback(state)
		end
		if TriggerAutoSave then
			TriggerAutoSave()
		end
	end

	UI_TOGGLES[title] = { set = setState, get = function() return state end }
	ConnectButton(row, function()
		setState(not state, true)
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

	local function setValue(newVal: number, runCb: boolean?)
		local stepped = math.floor((math.clamp(newVal, minVal, maxVal) / stepVal) + 0.5) * stepVal
		currentVal = math.clamp(stepped, minVal, maxVal)
		fill.Size = UDim2.new((currentVal - minVal) / (maxVal - minVal), 0, 1, 0)
		vLbl.Text = tostring(currentVal)
		if runCb then
			callback(currentVal)
		end
		if TriggerAutoSave then
			TriggerAutoSave()
		end
	end

	local sliding = false
	track.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			sliding = true
			if track.AbsoluteSize.X > 0 then
				setValue(minVal + (maxVal - minVal) * math.clamp((input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1), true)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			sliding = false
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) and track.AbsoluteSize.X > 0 then
			setValue(minVal + (maxVal - minVal) * math.clamp((input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1), true)
		end
	end)

	UI_SLIDERS[title] = { set = setValue, get = function() return currentVal end }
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

	local function refresh()
		valLbl.Text = tostring(values[index]) .. "  ›"
	end
	refresh()

	local function setIndex(target: string | number, runCb: boolean?)
		if typeof(target) == "string" then
			for i, v in ipairs(values) do
				if v == target then
					index = i
					break
				end
			end
		elseif typeof(target) == "number" then
			index = math.clamp(math.floor(target), 1, #values)
		end
		refresh()
		if runCb then
			callback(values[index], index)
		end
		if TriggerAutoSave then
			TriggerAutoSave()
		end
	end

	UI_CHOICES[label] = { set = setIndex, get = function() return values[index], index end }
	ConnectButton(row, function()
		setIndex((index % #values) + 1, true)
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
		if TriggerAutoSave then
			TriggerAutoSave()
		end
	end)

	UI_INPUTS[title] = { set = function(v: string) tb.Text = v end, get = function() return tb.Text end }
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

-- ============================================================================
-- 4. PVP ESP SUBSYSTEM
-- ============================================================================
type ESPEntry = {
	Player: Player,
	Container: Frame,
	BoxOutline: Frame,
	Box: Frame,
	HealthBarBg: Frame,
	HealthBar: Frame,
	NameLabel: TextLabel,
	InfoLabel: TextLabel,
	Billboard: BillboardGui,
	BillLabel: TextLabel,
	Highlight: Highlight?,
	TracerLine: Frame,
}

local ESPController = {}
local espOverlay: ScreenGui? = nil
local espCache: { [Player]: ESPEntry } = {}
local espConn: RBXScriptConnection? = nil

local function getEspOverlay(): ScreenGui?
	if espOverlay and espOverlay.Parent then
		return espOverlay
	end
	local sg = Instance.new("ScreenGui")
	sg.Name = "EtherealPvPESPOverlay"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.DisplayOrder = 9999
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	pcall(function()
		if (syn :: any) and (syn :: any).protect_gui then
			(syn :: any).protect_gui(sg)
		end
		sg.Parent = parentGui
	end)
	espOverlay = sg
	return sg
end

local function getTeamInfo(player: Player): (string, Color3)
	local teamName = if player.Team then player.Team.Name else "Neutral"
	if string.find(teamName, "Pirate", 1, true) then
		return teamName, Color3.fromRGB(245, 60, 60)
	elseif string.find(teamName, "Marine", 1, true) then
		return teamName, Color3.fromRGB(60, 140, 255)
	end
	return teamName, Color3.fromRGB(255, 255, 255)
end

local function getPlayerStats(player: Player): (string, string, number)
	local level = tostring(Engine.GetPlayerLevel(player))
	local fruit = "None"
	local bounty = Engine.GetPlayerBounty(player)
	pcall(function()
		local data = player:FindFirstChild("Data")
		if data then
			local df = data:FindFirstChild("DevilFruit")
			if df and df:IsA("StringValue") and #df.Value > 0 then
				fruit = string.gsub(df.Value, "%-%w+", "")
			end
		end
	end)
	return level, fruit, bounty
end

local function cleanupEspEntry(entry: ESPEntry)
	if entry.Highlight then
		pcall(function() entry.Highlight:Destroy() end)
	end
	pcall(function() entry.Container:Destroy() end)
	pcall(function() entry.Billboard:Destroy() end)
	pcall(function() entry.TracerLine:Destroy() end)
end

local function createEspEntry(player: Player): ESPEntry?
	local overlay = getEspOverlay()
	if not overlay then
		return nil
	end

	local container = Instance.new("Frame")
	container.Name = "PlayerESPContainer"
	container.BackgroundTransparency = 1
	container.BorderSizePixel = 0
	container.Visible = false
	container.Parent = overlay

	local boxOutline = Instance.new("Frame")
	boxOutline.Name = "BoxOutline"
	boxOutline.BackgroundTransparency = 1
	boxOutline.BorderSizePixel = 0
	boxOutline.Size = UDim2.fromScale(1, 1)
	boxOutline.Visible = false
	boxOutline.Parent = container

	local strokeOut = Instance.new("UIStroke")
	strokeOut.Color = Color3.fromRGB(0, 0, 0)
	strokeOut.Thickness = 2
	strokeOut.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	strokeOut.Parent = boxOutline

	local box = Instance.new("Frame")
	box.Name = "Box"
	box.BackgroundTransparency = 1
	box.BorderSizePixel = 0
	box.Size = UDim2.fromScale(1, 1)
	box.Parent = boxOutline

	local strokeIn = Instance.new("UIStroke")
	strokeIn.Color = Color3.fromRGB(255, 255, 255)
	strokeIn.Thickness = 1
	strokeIn.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	strokeIn.Parent = box

	local hpBg = Instance.new("Frame")
	hpBg.Name = "HPBg"
	hpBg.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	hpBg.BorderSizePixel = 0
	hpBg.Size = UDim2.new(0, 3, 1, 0)
	hpBg.Position = UDim2.fromOffset(-6, 0)
	hpBg.Parent = container

	local hpFill = Instance.new("Frame")
	hpFill.Name = "HPFill"
	hpFill.BackgroundColor3 = Color3.fromRGB(16, 215, 135)
	hpFill.BorderSizePixel = 0
	hpFill.Size = UDim2.fromScale(1, 1)
	hpFill.AnchorPoint = Vector2.new(0, 1)
	hpFill.Position = UDim2.fromScale(0, 1)
	hpFill.Parent = hpBg

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Name = "NameLabel"
	nameLbl.BackgroundTransparency = 1
	nameLbl.Size = UDim2.new(1, 0, 0, 14)
	nameLbl.Position = UDim2.fromOffset(0, -16)
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextSize = 12
	nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameLbl.TextStrokeTransparency = 0
	nameLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	nameLbl.Text = player.DisplayName
	nameLbl.Parent = container

	local infoLbl = Instance.new("TextLabel")
	infoLbl.Name = "InfoLabel"
	infoLbl.BackgroundTransparency = 1
	infoLbl.Size = UDim2.new(1, 0, 0, 13)
	infoLbl.Position = UDim2.new(0, 0, 1, 2)
	infoLbl.Font = Enum.Font.Gotham
	infoLbl.TextSize = 10
	infoLbl.TextColor3 = Color3.fromRGB(220, 220, 220)
	infoLbl.TextStrokeTransparency = 0
	infoLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	infoLbl.Parent = container

	local bbg = Instance.new("BillboardGui")
	bbg.Name = "EtherealOverheadESP"
	bbg.Size = UDim2.fromOffset(240, 70)
	bbg.StudsOffset = Vector3.new(0, 3.2, 0)
	bbg.AlwaysOnTop = true
	bbg.MaxDistance = math.huge
	bbg.LightInfluence = 0
	bbg.Enabled = false

	local bLbl = Instance.new("TextLabel")
	bLbl.Size = UDim2.fromScale(1, 1)
	bLbl.BackgroundTransparency = 1
	bLbl.Font = Enum.Font.GothamBold
	bLbl.TextSize = 12
	bLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	bLbl.TextStrokeTransparency = 0
	bLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	bLbl.TextYAlignment = Enum.TextYAlignment.Bottom
	bLbl.Parent = bbg

	local tracer = Instance.new("Frame")
	tracer.Name = "Tracer"
	tracer.BorderSizePixel = 0
	tracer.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	tracer.BackgroundTransparency = 0.25
	tracer.AnchorPoint = Vector2.new(0.5, 0.5)
	tracer.Visible = false
	tracer.Parent = overlay

	return {
		Player = player,
		Container = container,
		BoxOutline = boxOutline,
		Box = box,
		HealthBarBg = hpBg,
		HealthBar = hpFill,
		NameLabel = nameLbl,
		InfoLabel = infoLbl,
		Billboard = bbg,
		BillLabel = bLbl,
		Highlight = nil,
		TracerLine = tracer,
	}
end

local function updateEspEntry(entry: ESPEntry)
	local espCfg = EtherealBounty.ESP
	local player = entry.Player
	if not player.Parent then
		cleanupEspEntry(entry)
		espCache[player] = nil
		return
	end

	local char = player.Character
	local hrp = char and (char:FindFirstChild("HumanoidRootPart") :: BasePart?)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local head = char and char:FindFirstChild("Head")

	if not char or not hrp or not hum or hum.Health <= 0 then
		entry.Container.Visible = false
		entry.BoxOutline.Visible = false
		entry.Billboard.Enabled = false
		entry.TracerLine.Visible = false
		return
	end

	local myRoot = lp and lp.Character and (lp.Character:FindFirstChild("HumanoidRootPart") :: BasePart?)
	local dist = if myRoot then math.floor((hrp.Position - myRoot.Position).Magnitude) else 0
	local hpPct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
	local level, fruit, bounty = getPlayerStats(player)
	local team, teamCol = getTeamInfo(player)
	local bountyStr = if bounty >= 1000000
		then tostring(math.floor(bounty / 1000000)) .. "M"
		else tostring(math.floor(bounty / 1000)) .. "K"

	if espCfg["Chams"] then
		if not entry.Highlight or entry.Highlight.Parent ~= char then
			if entry.Highlight then
				pcall(function() entry.Highlight:Destroy() end)
			end
			local hl = Instance.new("Highlight")
			hl.Name = "EtherealChams"
			hl.FillColor = Color3.fromRGB(244, 63, 94)
			hl.FillTransparency = 0.4
			hl.OutlineColor = Color3.fromRGB(255, 255, 255)
			hl.OutlineTransparency = 0.1
			hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			hl.Adornee = char
			hl.Parent = char
			entry.Highlight = hl
		else
			entry.Highlight.Enabled = true
		end
	elseif entry.Highlight then
		entry.Highlight.Enabled = false
	end

	if espCfg["Style"] == "Overhead Billboard" then
		entry.Container.Visible = false
		entry.BoxOutline.Visible = false
		local adornee = head or hrp
		if entry.Billboard.Adornee ~= adornee then
			entry.Billboard.Adornee = adornee
			entry.Billboard.Parent = adornee
		end

		local parts: { string } = {}
		if espCfg["Names"] then
			local nStr = string.format("[%s] %s", team, player.DisplayName)
			if espCfg["Level"] then
				nStr ..= string.format(" [Lv.%s]", level)
			end
			table.insert(parts, nStr)
		end
		if espCfg["PvPStatus"] then
			table.insert(parts, if player:GetAttribute("PvpDisabled") == true then "[PVP OFF]" else "[PVP ON]")
		end
		if espCfg["Tool"] then
			local held = char:FindFirstChildOfClass("Tool")
			if held then
				table.insert(parts, "Tool: " .. held.Name)
			end
		end
		if espCfg["Fruit"] and fruit ~= "None" then
			table.insert(parts, "Fruit: " .. fruit)
		end
		if espCfg["Bounty"] and bounty > 0 then
			table.insert(parts, "Bounty: " .. bountyStr)
		end
		if espCfg["Distance"] or espCfg["Health"] then
			local sub = ""
			if espCfg["Distance"] then
				sub ..= tostring(dist) .. "m"
			end
			if espCfg["Distance"] and espCfg["Health"] then
				sub ..= " | "
			end
			if espCfg["Health"] then
				sub ..= "HP " .. tostring(math.floor(hpPct * 100)) .. "%"
			end
			table.insert(parts, sub)
		end

		entry.BillLabel.Text = table.concat(parts, "\n")
		entry.BillLabel.TextColor3 = teamCol
		entry.Billboard.Enabled = true
	else
		entry.Billboard.Enabled = false
		local cam = Workspace.CurrentCamera
		if not cam then
			return
		end

		local hrpPos, onScreen = cam:WorldToViewportPoint(hrp.Position)
		if not onScreen or hrpPos.Z <= 0 then
			entry.Container.Visible = false
			entry.BoxOutline.Visible = false
			entry.TracerLine.Visible = false
			return
		end

		local headPos = cam:WorldToViewportPoint(hrp.Position + Vector3.new(0, 2.8, 0))
		local footPos = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.2, 0))
		local height = math.clamp(math.abs(headPos.Y - footPos.Y), 14, 2000)
		local width = math.clamp(height * 0.65, 10, 1400)

		entry.Container.Position = UDim2.fromOffset(hrpPos.X - width / 2, hrpPos.Y - height / 2)
		entry.Container.Size = UDim2.fromOffset(width, height)
		entry.Container.Visible = espCfg["Boxes"] or espCfg["Health"] or espCfg["Names"] or espCfg["Distance"] or espCfg["Fruit"] or espCfg["Tool"] or espCfg["Bounty"]
		entry.BoxOutline.Visible = espCfg["Boxes"]

		entry.HealthBarBg.Visible = espCfg["Health"]
		if espCfg["Health"] then
			entry.HealthBar.Size = UDim2.new(1, 0, hpPct, 0)
			entry.HealthBar.BackgroundColor3 = if hpPct > 0.5
				then Color3.fromRGB(16, 215, 135)
				elseif hpPct > 0.25 then Color3.fromRGB(245, 180, 20)
				else Color3.fromRGB(245, 60, 60)
		end

		entry.NameLabel.Visible = espCfg["Names"]
		if espCfg["Names"] then
			local nStr = player.DisplayName
			if espCfg["Level"] then
				nStr ..= string.format(" [Lv.%s]", level)
			end
			entry.NameLabel.Text = nStr
		end

		local hasInfo = espCfg["Distance"] or espCfg["Fruit"] or espCfg["Tool"] or espCfg["Bounty"]
		entry.InfoLabel.Visible = hasInfo
		if hasInfo then
			local infoParts: { string } = {}
			if espCfg["Distance"] then
				table.insert(infoParts, tostring(dist) .. " studs")
			end
			if espCfg["Tool"] then
				local held = char:FindFirstChildOfClass("Tool")
				if held then
					table.insert(infoParts, held.Name)
				end
			end
			if espCfg["Fruit"] and fruit ~= "None" then
				table.insert(infoParts, fruit)
			end
			if espCfg["Bounty"] and bounty > 0 then
				table.insert(infoParts, bountyStr)
			end
			entry.InfoLabel.Text = table.concat(infoParts, " | ")
		end
	end

	if espCfg["Tracers"] then
		local cam = Workspace.CurrentCamera
		if cam then
			local hrpPos, onScreen = cam:WorldToViewportPoint(hrp.Position)
			if onScreen then
				local origin = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y)
				local target = Vector2.new(hrpPos.X, hrpPos.Y)
				local delta = target - origin
				entry.TracerLine.Position = UDim2.fromOffset(origin.X + delta.X / 2, origin.Y + delta.Y / 2)
				entry.TracerLine.Size = UDim2.fromOffset(delta.Magnitude, 1.5)
				entry.TracerLine.Rotation = math.deg(math.atan2(delta.Y, delta.X))
				entry.TracerLine.Visible = true
			else
				entry.TracerLine.Visible = false
			end
		end
	else
		entry.TracerLine.Visible = false
	end
end

local function onEspRender()
	if not EtherealBounty.ESP["Enabled"] then
		return
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= lp then
			local entry = espCache[p]
			if not entry then
				entry = createEspEntry(p)
				if entry then
					espCache[p] = entry
				end
			end
			if entry then
				updateEspEntry(entry)
			end
		end
	end
end

function ESPController.SetEnabled(enabled: boolean)
	EtherealBounty.ESP["Enabled"] = enabled
	if enabled then
		if not espConn then
			espConn = RunService.RenderStepped:Connect(onEspRender)
		end
	else
		if espConn then
			espConn:Disconnect()
			espConn = nil
		end
		for _, entry in pairs(espCache) do
			cleanupEspEntry(entry)
		end
		table.clear(espCache)
		if espOverlay then
			pcall(function() espOverlay:Destroy() end)
			espOverlay = nil
		end
	end
end

espCleanupRef = function()
	ESPController.SetEnabled(false)
end

Players.PlayerRemoving:Connect(function(p)
	local entry = espCache[p]
	if entry then
		cleanupEspEntry(entry)
		espCache[p] = nil
	end
end)

-- ============================================================================
-- 5. POPULATE TABS & WIRE ETHEREAL BOUNTY
-- ============================================================================
local hunterTab = registerTab("Hunter", "Hunter")
local hunterCard = createCard(hunterTab, "Auto Bounty & Aimbot")
addToggle(hunterCard, "Auto Bounty", "Hunts targets outside safezone", EtherealBounty.Hunter["Auto Bounty"], function(v)
	EtherealBounty.Hunter["Auto Bounty"] = v
	if v then
		Engine.TriggerImmediateHunt()
	end
end)
addToggle(hunterCard, "Auto Attack", "Cycles Sword/Melee/Fruit/Gun + Skills + M1", EtherealBounty.Hunter["Auto Attack"], function(v)
	EtherealBounty.Hunter["Auto Attack"] = v
end)
addToggle(hunterCard, "Aimbot", "Aims toward target without Camlock", EtherealBounty.Hunter["Aimbot"], function(v)
	EtherealBounty.Hunter["Aimbot"] = v
end)
addChoice(hunterCard, "Aim Priority", { "Nearest", "Lowest HP", "Selected" }, 1, function(v)
	EtherealBounty.Hunter["Aim Priority"] = v :: AimPriority
	Engine.TargetPlayer = nil
	Engine.TriggerImmediateHunt()
end)
addInput(hunterCard, "Selected Player", "Username or display name...", EtherealBounty.Hunter["Selected Target"], function(v)
	EtherealBounty.Hunter["Selected Target"] = v
	if EtherealBounty.Hunter["Aim Priority"] == "Selected" then
		Engine.TargetPlayer = nil
		Engine.TriggerImmediateHunt()
	end
end)
addChoice(hunterCard, "Move Mode", { "Instant TP", "Fly" }, 1, function(v)
	EtherealBounty.Hunter["Move Mode"] = v
	Engine.LastTpPos = nil
	if v == "Instant TP" and EtherealBounty.Hunter["Auto Bounty"] then
		Engine.TriggerImmediateHunt()
	end
end)
addToggle(hunterCard, "Use Blade F On TP", "Casts Blade Fruit F on target TP", EtherealBounty.Hunter["Use Blade F On TP"], function(v)
	EtherealBounty.Hunter["Use Blade F On TP"] = v
end)
addSlider(hunterCard, "Fly Speed", 60, 600, EtherealBounty.Hunter["Fly Speed"], 20, function(v)
	EtherealBounty.Hunter["Fly Speed"] = v
end)
addToggle(hunterCard, "Void Move", "Uses void skill + pulls target into void", EtherealBounty.Hunter["Void Move"], function(v)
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
local targetLbl = addReadout(hunterCard, "Target: None")

local buffCard = createCard(hunterTab, "Auto V3, V4, Haki & Observation")
addToggle(buffCard, "Auto V3", nil, EtherealBounty.Hunter["Auto V3"], function(v)
	EtherealBounty.Hunter["Auto V3"] = v
end)
addToggle(buffCard, "Auto V4", nil, EtherealBounty.Hunter["Auto V4"], function(v)
	EtherealBounty.Hunter["Auto V4"] = v
end)
addToggle(buffCard, "Auto Haki", "Buso / Armament Haki", EtherealBounty.Hunter["Auto Haki"], function(v)
	EtherealBounty.Hunter["Auto Haki"] = v
end)
addToggle(buffCard, "Auto Observation", "Ken / Observation Haki", EtherealBounty.Hunter["Auto Observation"], function(v)
	EtherealBounty.Hunter["Auto Observation"] = v
end)
addToggle(buffCard, "Gun Mode", nil, EtherealBounty.Hunter["Gun Mode"], function(v)
	EtherealBounty.Hunter["Gun Mode"] = v
end)
addToggle(buffCard, "Predict Move", nil, EtherealBounty.Hunter["Predict Move"], function(v)
	EtherealBounty.Hunter["Predict Move"] = v
end)
addToggle(buffCard, "Hit And Run", nil, EtherealBounty.Hunter["Hit And Run"], function(v)
	EtherealBounty.Hunter["Hit And Run"] = v
end)
addToggle(buffCard, "Random Position", nil, EtherealBounty.Hunter["Random Position"], function(v)
	EtherealBounty.Hunter["Random Position"] = v
end)

local hopCard = createCard(hunterTab, "Server Hop & Bounty Filter")
addToggle(hopCard, "Auto Hop", "Hops on timer, empty, or bounty range", EtherealBounty.Hunter["Auto Hop"], function(v)
	EtherealBounty.Hunter["Auto Hop"] = v
	Engine.SessionStart = os.clock()
end)
addToggle(hopCard, "Hop On Empty", "Hops when no PvP target found", EtherealBounty.Hunter["Hop On Empty"], function(v)
	EtherealBounty.Hunter["Hop On Empty"] = v
end)
addChoice(hopCard, "Hop Region", { "Singapore", "Japan", "US East", "US West", "Germany" }, 1, function(v)
	EtherealBounty.Setup["Hop Region"] = v
end)
addSlider(hopCard, "Min Bounty (M)", 0, 100, 0, 1, function(v)
	EtherealBounty.Setup["Min Bounty"] = v * 1000000
end)
addSlider(hopCard, "Max Bounty (M)", 1, 100, 100, 1, function(v)
	EtherealBounty.Setup["Max Bounty"] = v * 1000000
end)
addSlider(hopCard, "Hop Minutes", 1, 60, EtherealBounty.Hunter["Hop Minutes"], 1, function(v)
	EtherealBounty.Hunter["Hop Minutes"] = v
end)
addToggle(hopCard, "Auto Load AFK", "Queues script across server hops", EtherealBounty.Hunter["Auto Load AFK"], function(v)
	EtherealBounty.Hunter["Auto Load AFK"] = v
	if v then
		Engine.QueueAfkReload()
	end
end)
addButton(hopCard, "Hop Server Now", function()
	Engine.ServerHop("Manual")
end)
local hopTimerLbl = addReadout(hopCard, "Hop Timer: --:--")

local espTab = registerTab("ESP", "ESP")
local espCard = createCard(espTab, "PvP Visuals")
addToggle(espCard, "PvP ESP", "Player boxes, stats & health", EtherealBounty.ESP["Enabled"], function(v)
	ESPController.SetEnabled(v)
end)
addChoice(espCard, "ESP Style", { "2D Boxes", "Overhead Billboard" }, 1, function(v)
	EtherealBounty.ESP["Style"] = v
end)
addToggle(espCard, "Boxes", nil, EtherealBounty.ESP["Boxes"], function(v)
	EtherealBounty.ESP["Boxes"] = v
end)
addToggle(espCard, "Health Bar", nil, EtherealBounty.ESP["Health"], function(v)
	EtherealBounty.ESP["Health"] = v
end)
addToggle(espCard, "Names & Level", nil, EtherealBounty.ESP["Names"], function(v)
	EtherealBounty.ESP["Names"] = v
end)
addToggle(espCard, "Distance & Info", nil, EtherealBounty.ESP["Distance"], function(v)
	EtherealBounty.ESP["Distance"] = v
end)
addToggle(espCard, "Chams", nil, EtherealBounty.ESP["Chams"], function(v)
	EtherealBounty.ESP["Chams"] = v
end)
addToggle(espCard, "Tracers", nil, EtherealBounty.ESP["Tracers"], function(v)
	EtherealBounty.ESP["Tracers"] = v
end)

local setupTab = registerTab("Setup", "Setup")
local setupCard = createCard(setupTab, "Setup & Panic")
addToggle(setupCard, "PC-er Mode", nil, EtherealBounty.Setup["PC-er"], function(v)
	EtherealBounty.Setup["PC-er"] = v
end)
addToggle(setupCard, "Auto Team", nil, EtherealBounty.Setup["Auto Team"].Enabled, function(v)
	EtherealBounty.Setup["Auto Team"].Enabled = v
end)
addToggle(setupCard, "Lock Cam", "Optional manual camera lock", EtherealBounty.Setup["Lock Cam"], function(v)
	EtherealBounty.Setup["Lock Cam"] = v
end)
addToggle(setupCard, "Random Y Tween", nil, EtherealBounty.Setup["Random Y Tween"], function(v)
	EtherealBounty.Setup["Random Y Tween"] = v
end)
addSlider(setupCard, "Click Delay (x0.05s)", 1, 40, math.floor((EtherealBounty.Setup["Click Delay"] / 0.05) + 0.5), 1, function(v)
	EtherealBounty.Setup["Click Delay"] = v * 0.05
end)
addSlider(setupCard, "Panic Low %", 5, 80, EtherealBounty.Setup["Panic % Health"][1], 1, function(v)
	EtherealBounty.Setup["Panic % Health"][1] = v
end)
addSlider(setupCard, "Panic High %", 10, 100, EtherealBounty.Setup["Panic % Health"][2], 1, function(v)
	EtherealBounty.Setup["Panic % Health"][2] = v
end)
addChoice(setupCard, "Team", { "Pirates", "Marines" }, if EtherealBounty.Setup.Team == "Marines" then 2 else 1, function(v)
	EtherealBounty.Setup.Team = v
end)

local macroTab = registerTab("Macro", "Macro")
local macroCard = createCard(macroTab, "Combo Sequence")
addToggle(macroCard, "Macro Enabled", nil, EtherealBounty.Macro.Enabled, function(v)
	EtherealBounty.Macro.Enabled = v
end)
for idx, step in ipairs(EtherealBounty.Macro.Skills) do
	addReadout(macroCard, string.format("[%d] %s -> %s", idx, tostring(step[1]), table.concat(step[2], ", ")))
end
addButton(macroCard, "Fire Next Skill + M1", function()
	if Engine.TargetPlayer and Engine.TargetPlayer.Character then
		Engine.PerformAttackAndSkills(Engine.TargetPlayer.Character)
	else
		sendM1At(Engine.AimPoint)
	end
	Notify("Combo", "Fired skill + M1")
end)

local boosterTab = registerTab("Booster", "Booster")
local boosterCard = createCard(boosterTab, "Performance & Display")
addToggle(boosterCard, "Hide Gui", nil, EtherealBounty.Booster["Hide Gui"], function(v)
	EtherealBounty.Booster["Hide Gui"] = v
	BoosterSystem.Apply(main, setWindowOpen)
end)
addToggle(boosterCard, "Showcase Mode", nil, EtherealBounty.Booster["Showcase Mode"], function(v)
	EtherealBounty.Booster["Showcase Mode"] = v
	BoosterSystem.Apply(main, setWindowOpen)
end)
addToggle(boosterCard, "White Screen", nil, EtherealBounty.Booster["White Screen"], function(v)
	EtherealBounty.Booster["White Screen"] = v
	BoosterSystem.Apply(main, setWindowOpen)
end)
addToggle(boosterCard, "Hide Map", nil, EtherealBounty.Booster["Hide Map"], function(v)
	EtherealBounty.Booster["Hide Map"] = v
end)
addToggle(boosterCard, "Neon Rain", nil, RainEnabled, function(v)
	RainEnabled = v
	if RainEnabled and main.Visible then
		startRain()
	else
		stopRain()
	end
end)
addSlider(boosterCard, "Rain Density", 4, 30, MaxRainDrops, 2, function(v)
	MaxRainDrops = v
	if RainEnabled and main.Visible then
		stopRain()
		startRain()
	end
end)

local counterTab = registerTab("Counter", "Counter")
local counterCard = createCard(counterTab, "Webhook & Logs")
addToggle(counterCard, "Counter Enabled", nil, EtherealBounty.Counter.Enabled, function(v)
	EtherealBounty.Counter.Enabled = v
end)
addToggle(counterCard, "Webhook Enabled", nil, EtherealBounty.Counter.Webhook.Enabled, function(v)
	EtherealBounty.Counter.Webhook.Enabled = v
end)
addInput(counterCard, "Webhook URL", "https://...", EtherealBounty.Counter.Webhook.Url, function(v)
	EtherealBounty.Counter.Webhook.Url = v
end)
addChoice(counterCard, "Accent Theme", THEME_ORDER, 1, function(v)
	ApplyTheme(v)
end)
local latestLogLbl = addReadout(counterCard, "Ready.")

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
	if EtherealBounty.Hunter["Auto Bounty"] and EtherealBounty.State == "Hunting" then
		Engine.ComputeAndApplyAim()
	end
end)

local loopTimer = 0
RunService.Heartbeat:Connect(function(dt: number)
	loopTimer += dt
	if loopTimer >= 0.06 then
		local stepDt = loopTimer
		loopTimer = 0
		Engine.EvaluateHealthState()
		Engine.StepBountyHunt(stepDt)
		Engine.CheckAutoHop()

		if EtherealBounty.Hunter["Auto Hop"] then
			local remaining = math.max(0, math.floor((EtherealBounty.Hunter["Hop Minutes"] * 60) - (os.clock() - Engine.SessionStart)))
			local mins = math.floor(remaining / 60)
			local secs = remaining % 60
			hopTimerLbl.Text = string.format("  Hop Timer: %02d:%02d", mins, secs)
		else
			hopTimerLbl.Text = "  Hop Timer: Disabled"
		end
	end
end)

loadConfig()
if EtherealBounty.ESP["Enabled"] then
	ESPController.SetEnabled(true)
end
if EtherealBounty.Hunter["Auto Load AFK"] then
	Engine.QueueAfkReload()
end
setWindowOpen(true)
if RainEnabled then
	startRain()
end
Engine.Log(APP_TITLE .. " " .. APP_VERSION .. " by " .. APP_AUTHOR .. " loaded.")
Engine.TriggerImmediateHunt()

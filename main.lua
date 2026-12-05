--[[
	ETHEREAL HUB - Standalone Targeting & UI Lab (Executor-Ready Single Script)
	Includes:
	- Liquid-glass draggable UI with tabs, toggles, sliders, choice selectors, toasts & minimize/close
	- Entity classifier (Players vs NPCs/dummies, alive check, team filter)
	- Targeting math (3D/XZ/Y distance, direction, dot-product angle, raycast LOS, quadratic intercept)
	- Target cycling (Q / Shift+Q), Manual Lock (L), FOV ring, off-screen indicator, 3D lead marker & beam
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- ============================================================
-- 1. SAFE GUI PARENT RESOLVER
-- ============================================================
local function GetSafeGuiParent(): Instance
	if typeof(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then
			return hui
		end
	end
	local okCore, core = pcall(function()
		return CoreGui
	end)
	if okCore and core then
		return core
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

-- ============================================================
-- 2. AIM MATH MODULE
-- ============================================================
local AimMath = {}

function AimMath.GetDistanceMetrics(originPos: Vector3, targetPos: Vector3)
	local delta = targetPos - originPos
	local dist3D = delta.Magnitude
	local horizontalDist = Vector2.new(delta.X, delta.Z).Magnitude
	local verticalDelta = delta.Y
	return dist3D, horizontalDist, verticalDelta, delta
end

function AimMath.GetDirection(originPos: Vector3, targetPos: Vector3): Vector3
	local delta = targetPos - originPos
	if delta.Magnitude < 1e-5 then
		return Vector3.zero
	end
	return delta.Unit
end

function AimMath.GetAngleDegrees(dirA: Vector3, dirB: Vector3): number
	if dirA.Magnitude < 1e-5 or dirB.Magnitude < 1e-5 then
		return 180
	end
	local dot = math.clamp(dirA.Unit:Dot(dirB.Unit), -1, 1)
	return math.deg(math.acos(dot))
end

function AimMath.HasLineOfSight(originPos: Vector3, targetPos: Vector3, ignoreInstances: { Instance }?): boolean
	local delta = targetPos - originPos
	local dist = delta.Magnitude
	if dist < 1e-4 then
		return true
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignoreInstances or {}
	params.IgnoreWater = true

	local result = workspace:Raycast(originPos, delta.Unit * dist, params)
	if not result then
		return true
	end

	for _, item in ipairs(ignoreInstances or {}) do
		if result.Instance:IsDescendantOf(item) then
			return true
		end
	end
	return false
end

function AimMath.SolveInterceptPoint(
	originPos: Vector3,
	targetPos: Vector3,
	targetVel: Vector3,
	projectileSpeed: number,
	gravity: number?
): (Vector3?, number?)
	if projectileSpeed <= 1e-4 then
		return targetPos, 0
	end

	local relPos = targetPos - originPos
	local a = targetVel:Dot(targetVel) - (projectileSpeed * projectileSpeed)
	local b = 2 * relPos:Dot(targetVel)
	local c = relPos:Dot(relPos)

	local t = nil
	if math.abs(a) < 1e-6 then
		if math.abs(b) > 1e-6 then
			local candidate = -c / b
			if candidate > 0 then
				t = candidate
			end
		end
	else
		local disc = (b * b) - (4 * a * c)
		if disc >= 0 then
			local sqrtDisc = math.sqrt(disc)
			local t1 = (-b - sqrtDisc) / (2 * a)
			local t2 = (-b + sqrtDisc) / (2 * a)
			if t1 > 0 and t2 > 0 then
				t = math.min(t1, t2)
			elseif t1 > 0 then
				t = t1
			elseif t2 > 0 then
				t = t2
			end
		end
	end

	if not t then
		return nil, nil
	end

	local g = gravity or 0
	local aimPos = targetPos + (targetVel * t) + Vector3.new(0, 0.5 * g * t * t, 0)
	return aimPos, t
end

-- ============================================================
-- 3. ENTITY CLASSIFIER MODULE
-- ============================================================
local EntityClassifier = {}

function EntityClassifier.IsAlive(model: Model?): (boolean, Humanoid?)
	if not model or not model:IsA("Model") then
		return false, nil
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return false, nil
	end
	if hum:GetState() == Enum.HumanoidStateType.Dead then
		return false, nil
	end
	return true, hum
end

function EntityClassifier.ClassifyModel(model: Model?, localPlayer: Player): ("Player" | "NPC" | "Invalid", Player?)
	if not model or not model:IsA("Model") then
		return "Invalid", nil
	end
	local player = Players:GetPlayerFromCharacter(model)
	if player then
		if player == localPlayer then
			return "Invalid", player
		end
		return "Player", player
	end
	local alive = EntityClassifier.IsAlive(model)
	if alive then
		return "NPC", nil
	end
	return "Invalid", nil
end

function EntityClassifier.GetAimPart(model: Model, preferredName: string?): BasePart?
	if preferredName then
		local part = model:FindFirstChild(preferredName)
		if part and part:IsA("BasePart") then
			return part
		end
	end
	local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChild("Head")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- ============================================================
-- 4. TARGET SELECTOR MODULE
-- ============================================================
local TargetSelector = {}

function TargetSelector.ScoreCandidate(
	model: Model,
	part: BasePart,
	hum: Humanoid,
	originPos: Vector3,
	camera: Camera,
	config
): number?
	local dist = (part.Position - originPos).Magnitude
	if dist > config.MaxRange then
		return nil
	end

	local screenPos, onScreen = camera:WorldToViewportPoint(part.Position)
	if not config.AllowOffScreen and (not onScreen or screenPos.Z <= 0) then
		return nil
	end

	if not config.AllowOffScreen and config.FovRadiusPx > 0 then
		local center = Vector2.new(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5)
		local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
		if screenDist > config.FovRadiusPx then
			return nil
		end
	end

	if config.RequireLOS then
		local localChar = LocalPlayer.Character
		local clear = AimMath.HasLineOfSight(originPos, part.Position, { localChar, model })
		if not clear then
			return nil
		end
	end

	local score = dist
	if config.Priority == "LowestHealth" then
		score = hum.Health + (dist * 0.15)
	elseif config.Priority == "ClosestToView" then
		local lookDir = camera.CFrame.LookVector
		local toTarget = AimMath.GetDirection(camera.CFrame.Position, part.Position)
		local angle = AimMath.GetAngleDegrees(lookDir, toTarget)
		score = (angle * 12) + (dist * 0.25)
	end

	if config.StickyTarget and model == config.StickyTarget then
		score -= (config.StickyBonus or 35)
	end

	return score
end

function TargetSelector.GetCandidates(
	npcFolder: Instance?,
	originPos: Vector3,
	camera: Camera,
	config
)
	local list = {}

	local function evaluateModel(model: Model)
		local kind, player = EntityClassifier.ClassifyModel(model, LocalPlayer)
		if kind == "Invalid" then return end
		if config.TargetMode == "Players" and kind ~= "Player" then return end
		if config.TargetMode == "NPCs" and kind ~= "NPC" then return end

		if kind == "Player" and config.IgnoreTeam and LocalPlayer.Team and player and player.Team == LocalPlayer.Team then
			return
		end

		local alive, hum = EntityClassifier.IsAlive(model)
		if not alive or not hum then return end

		local part = EntityClassifier.GetAimPart(model, config.HitboxName)
		if not part then return end

		local score = TargetSelector.ScoreCandidate(model, part, hum, originPos, camera, config)
		if score then
			table.insert(list, {
				Model = model,
				Part = part,
				Humanoid = hum,
				Kind = kind,
				Score = score,
			})
		end
	end

	if config.TargetMode == "Players" or config.TargetMode == "Both" then
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and plr.Character then
				evaluateModel(plr.Character)
			end
		end
	end

	if (config.TargetMode == "NPCs" or config.TargetMode == "Both") and npcFolder then
		for _, child in ipairs(npcFolder:GetChildren()) do
			if child:IsA("Model") then
				evaluateModel(child)
			end
		end
	end

	table.sort(list, function(a, b)
		return a.Score < b.Score
	end)

	return list
end

function TargetSelector.FindBestTarget(npcFolder: Instance?, originPos: Vector3, camera: Camera, config)
	local candidates = TargetSelector.GetCandidates(npcFolder, originPos, camera, config)
	if #candidates == 0 then
		return nil
	end

	if config.SelectionMode == "Manual" and config.ManualTarget then
		for _, cand in ipairs(candidates) do
			if cand.Model == config.ManualTarget then
				return cand
			end
		end
	end

	return candidates[1]
end

function TargetSelector.CycleCandidate(
	npcFolder: Instance?,
	originPos: Vector3,
	camera: Camera,
	config,
	currentModel: Model?,
	step: number?
)
	local candidates = TargetSelector.GetCandidates(npcFolder, originPos, camera, config)
	if #candidates == 0 then
		return nil
	end

	local delta = step or 1
	if not currentModel then
		return candidates[1]
	end

	for i, cand in ipairs(candidates) do
		if cand.Model == currentModel then
			local nextIdx = ((i - 1 + delta) % #candidates) + 1
			return candidates[nextIdx]
		end
	end

	return candidates[1]
end

-- ============================================================
-- 5. ETHEREAL HUB UI MODULE
-- ============================================================
local EtherealUI = {}
EtherealUI.__index = EtherealUI

local THEMES = {
	Purple = Color3.fromRGB(138, 43, 226),
	Cyan = Color3.fromRGB(6, 182, 212),
	Blue = Color3.fromRGB(59, 130, 246),
	Emerald = Color3.fromRGB(16, 185, 129),
	Rose = Color3.fromRGB(244, 63, 94),
	Amber = Color3.fromRGB(245, 158, 11),
	White = Color3.fromRGB(255, 255, 255),
	Rainbow = Color3.fromRGB(138, 43, 226),
}

local function bindInput(button, callback)
	if not button then return end
	button.Active = true
	button.Selectable = true

	local lastTrigger = 0
	local function fire()
		local now = os.clock()
		if now - lastTrigger < 0.22 then return end
		lastTrigger = now
		if callback then
			task.spawn(callback)
		end
	end

	button.Activated:Connect(fire)

	local pressPos, pressTime = nil, 0
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			pressPos = input.Position
			pressTime = os.clock()
		end
	end)

	button.InputEnded:Connect(function(input)
		if (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) and pressPos then
			local elapsed = os.clock() - pressTime
			local travel = (input.Position - pressPos).Magnitude
			pressPos = nil
			if elapsed < 0.35 and travel < 14 then
				fire()
			end
		end
	end)
end

function EtherealUI.new(options)
	options = options or {}
	local parent = GetSafeGuiParent()
	local camera = workspace.CurrentCamera

	local old = parent:FindFirstChild("ETHEREAL_HUB_UI")
	if old then
		pcall(function() old:Destroy() end)
	end

	local self = setmetatable({}, EtherealUI)
	self.Title = options.Title or "ETHEREAL HUB"
	self.Subtitle = options.Subtitle or "Targeting & Combat Lab"
	self.ThemeName = options.Theme or "Cyan"
	self.Accent = THEMES[self.ThemeName] or THEMES.Cyan
	self.Rainbow = (self.ThemeName == "Rainbow")
	self.RainbowSpeed = 0.35
	self.Running = true
	self.Connections = {}
	self.WorldVisuals = {}

	self._strokes = {}
	self._texts = {}
	self._fills = {}
	self._activeToggles = {}
	self._pages = {}
	self._dockButtons = {}

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "ETHEREAL_HUB_UI"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.DisplayOrder = 1000
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	pcall(function()
		if syn and syn.protect_gui then
			syn.protect_gui(screenGui)
		end
	end)
	screenGui.Parent = parent
	self.ScreenGui = screenGui

	-- 2D FOV Ring
	local fovRing = Instance.new("Frame")
	fovRing.Name = "FovRing"
	fovRing.AnchorPoint = Vector2.new(0.5, 0.5)
	fovRing.Position = UDim2.new(0.5, 0, 0.5, 0)
	fovRing.Size = UDim2.new(0, 300, 0, 300)
	fovRing.BackgroundTransparency = 1
	fovRing.Visible = false
	fovRing.ZIndex = 5
	fovRing.Parent = screenGui
	Instance.new("UICorner", fovRing).CornerRadius = UDim.new(1, 0)
	local fovStroke = Instance.new("UIStroke", fovRing)
	fovStroke.Thickness = 1.4
	fovStroke.Transparency = 0.35
	fovStroke.Parent = fovRing
	self:RegisterStroke(fovStroke)
	self._fovRing = fovRing

	-- Off-screen indicator
	local pointer = Instance.new("TextLabel")
	pointer.Name = "OffScreenPointer"
	pointer.AnchorPoint = Vector2.new(0.5, 0.5)
	pointer.Size = UDim2.new(0, 120, 0, 24)
	pointer.Position = UDim2.new(0.5, 0, 0.15, 0)
	pointer.BackgroundColor3 = Color3.fromRGB(12, 13, 22)
	pointer.BackgroundTransparency = 0.25
	pointer.Font = Enum.Font.GothamBold
	pointer.TextSize = 10
	pointer.TextColor3 = self.Accent
	pointer.Text = ""
	pointer.Visible = false
	pointer.ZIndex = 80
	pointer.Parent = screenGui
	Instance.new("UICorner", pointer).CornerRadius = UDim.new(0, 8)
	local ptrStroke = Instance.new("UIStroke", pointer)
	ptrStroke.Thickness = 1
	ptrStroke.Parent = pointer
	self:RegisterStroke(ptrStroke)
	self:RegisterText(pointer)
	self._pointer = pointer

	-- Toast holder
	local toastHolder = Instance.new("Frame")
	toastHolder.Name = "ToastHolder"
	toastHolder.Size = UDim2.new(0, 230, 1, -36)
	toastHolder.Position = UDim2.new(1, -246, 0, 18)
	toastHolder.BackgroundTransparency = 1
	toastHolder.ZIndex = 200
	toastHolder.Parent = screenGui

	local toastList = Instance.new("UIListLayout")
	toastList.SortOrder = Enum.SortOrder.LayoutOrder
	toastList.VerticalAlignment = Enum.VerticalAlignment.Bottom
	toastList.Padding = UDim.new(0, 8)
	toastList.Parent = toastHolder
	self._toastHolder = toastHolder

	-- Floating reopen button
	local reopenBtn = Instance.new("TextButton")
	reopenBtn.Name = "EtherealReopen"
	reopenBtn.Size = UDim2.new(0, 96, 0, 32)
	reopenBtn.Position = UDim2.new(0, 16, 0.25, 0)
	reopenBtn.BackgroundColor3 = Color3.fromRGB(14, 14, 22)
	reopenBtn.BackgroundTransparency = 0.2
	reopenBtn.Text = "ETHEREAL"
	reopenBtn.Font = Enum.Font.GothamBold
	reopenBtn.TextSize = 11
	reopenBtn.TextColor3 = self.Accent
	reopenBtn.Visible = false
	reopenBtn.ZIndex = 120
	reopenBtn.Parent = screenGui
	Instance.new("UICorner", reopenBtn).CornerRadius = UDim.new(0, 10)
	local reopenStroke = Instance.new("UIStroke", reopenBtn)
	reopenStroke.Thickness = 1.2
	reopenStroke.Parent = reopenBtn
	self:RegisterStroke(reopenStroke)
	self:RegisterText(reopenBtn)
	self.ReopenButton = reopenBtn

	-- Main window
	local main = Instance.new("Frame")
	main.Name = "MainWindow"
	main.Size = UDim2.new(0, 460, 0, 310)
	main.Position = UDim2.new(0.5, -230, 0.5, -155)
	main.BackgroundColor3 = Color3.fromRGB(10, 11, 18)
	main.BackgroundTransparency = 0.15
	main.BorderSizePixel = 0
	main.ClipsDescendants = true
	main.ZIndex = 10
	main.Parent = screenGui
	Instance.new("UICorner", main).CornerRadius = UDim.new(0, 18)
	self.Main = main

	local uiScale = Instance.new("UIScale")
	uiScale.Parent = main
	self.Scale = uiScale

	local function refreshScale()
		local vp = camera and camera.ViewportSize or Vector2.new(1280, 720)
		local s = math.clamp(math.min((vp.X - 24) / 460, (vp.Y - 24) / 310), 0.65, 1.15)
		uiScale.Scale = s
	end
	refreshScale()
	if camera then
		table.insert(self.Connections, camera:GetPropertyChangedSignal("ViewportSize"):Connect(refreshScale))
	end

	local mainStroke = Instance.new("UIStroke", main)
	mainStroke.Thickness = 1.2
	mainStroke.Transparency = 0.35
	self:RegisterStroke(mainStroke)

	-- Header
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, 42)
	header.BackgroundColor3 = Color3.fromRGB(16, 17, 27)
	header.BackgroundTransparency = 0.35
	header.BorderSizePixel = 0
	header.ZIndex = 15
	header.Parent = main

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Size = UDim2.new(1, -110, 0, 18)
	titleLbl.Position = UDim2.new(0, 14, 0, 5)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = self.Title
	titleLbl.Font = Enum.Font.GothamBlack
	titleLbl.TextSize = 13
	titleLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.ZIndex = 16
	titleLbl.Parent = header

	local subLbl = Instance.new("TextLabel")
	subLbl.Size = UDim2.new(1, -110, 0, 13)
	subLbl.Position = UDim2.new(0, 14, 0, 23)
	subLbl.BackgroundTransparency = 1
	subLbl.Text = self.Subtitle
	subLbl.Font = Enum.Font.GothamMedium
	subLbl.TextSize = 9.5
	subLbl.TextColor3 = self.Accent
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.ZIndex = 16
	subLbl.Parent = header
	self:RegisterText(subLbl)

	local function makeCtrlBtn(label, xOffset, color, fn)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0, 26, 0, 26)
		btn.Position = UDim2.new(1, xOffset, 0.5, -13)
		btn.BackgroundColor3 = Color3.fromRGB(22, 23, 35)
		btn.BackgroundTransparency = 0.25
		btn.Text = label
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 12
		btn.TextColor3 = color
		btn.ZIndex = 17
		btn.Parent = header
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
		local s = Instance.new("UIStroke", btn)
		s.Color = color
		s.Thickness = 1
		s.Transparency = 0.4
		bindInput(btn, fn)
	end

	makeCtrlBtn("-", -62, Color3.fromRGB(225, 230, 245), function()
		main.Visible = false
		reopenBtn.Visible = true
		self:Notify(self.Title, "Minimized to floating button.", 2)
	end)

	makeCtrlBtn("X", -32, Color3.fromRGB(244, 63, 94), function()
		self:Destroy()
	end)

	bindInput(reopenBtn, function()
		reopenBtn.Visible = false
		main.Visible = true
	end)

	-- Dragging
	local dragging, dragOrigin, startPos = false, nil, nil
	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragOrigin = input.Position
			startPos = main.Position
		end
	end)
	table.insert(self.Connections, UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragOrigin
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end))
	table.insert(self.Connections, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))

	-- Dock & PageContainer
	local dock = Instance.new("ScrollingFrame")
	dock.Name = "NavDock"
	dock.Size = UDim2.new(0, 106, 1, -54)
	dock.Position = UDim2.new(0, 8, 0, 48)
	dock.BackgroundColor3 = Color3.fromRGB(15, 16, 26)
	dock.BackgroundTransparency = 0.35
	dock.BorderSizePixel = 0
	dock.ScrollBarThickness = 0
	dock.AutomaticCanvasSize = Enum.AutomaticSize.Y
	dock.CanvasSize = UDim2.new(0, 0, 0, 0)
	dock.ZIndex = 12
	dock.Parent = main
	Instance.new("UICorner", dock).CornerRadius = UDim.new(0, 12)
	local dockStroke = Instance.new("UIStroke", dock)
	dockStroke.Thickness = 1
	dockStroke.Transparency = 0.5
	dockStroke.Parent = dock
	self:RegisterStroke(dockStroke)

	local dockLayout = Instance.new("UIListLayout")
	dockLayout.Padding = UDim.new(0, 5)
	dockLayout.Parent = dock
	local dockPad = Instance.new("UIPadding")
	dockPad.PaddingTop = UDim.new(0, 6)
	dockPad.PaddingBottom = UDim.new(0, 6)
	dockPad.PaddingLeft = UDim.new(0, 5)
	dockPad.PaddingRight = UDim.new(0, 5)
	dockPad.Parent = dock

	local pageContainer = Instance.new("Frame")
	pageContainer.Name = "PageContainer"
	pageContainer.Size = UDim2.new(1, -126, 1, -54)
	pageContainer.Position = UDim2.new(0, 120, 0, 48)
	pageContainer.BackgroundTransparency = 1
	pageContainer.ZIndex = 12
	pageContainer.Parent = main
	self.PageContainer = pageContainer

	table.insert(self.Connections, RunService.Heartbeat:Connect(function()
		if not self.Running then return end
		if self.Rainbow then
			self.Accent = Color3.fromHSV((os.clock() * self.RainbowSpeed) % 1, 0.85, 1)
			self:ApplyAccent()
		end
	end))

	self:ApplyAccent()
	return self
end

function EtherealUI:SetFovCircle(visible: boolean, radiusPx: number)
	if not self._fovRing then return end
	self._fovRing.Visible = visible == true
	local diameter = math.max(16, (radiusPx or 100) * 2)
	self._fovRing.Size = UDim2.new(0, diameter, 0, diameter)
end

function EtherealUI:SetOffScreenIndicator(worldTargetPos: Vector3?, labelText: string?, camera: Camera)
	if not self._pointer or not worldTargetPos or not camera then
		if self._pointer then self._pointer.Visible = false end
		return
	end

	local vp = camera.ViewportSize
	local screenPos, onScreen = camera:WorldToViewportPoint(worldTargetPos)
	if onScreen and screenPos.Z > 0 and screenPos.X >= 0 and screenPos.X <= vp.X and screenPos.Y >= 0 and screenPos.Y <= vp.Y then
		self._pointer.Visible = false
		return
	end

	local center = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
	local targetVec = Vector2.new(screenPos.X, screenPos.Y) - center
	if screenPos.Z < 0 then
		targetVec = -targetVec
	end
	if targetVec.Magnitude < 1e-3 then
		targetVec = Vector2.new(0, -1)
	end

	local dir = targetVec.Unit
	local marginX = math.max(60, vp.X * 0.12)
	local marginY = math.max(50, vp.Y * 0.14)
	local clamped = Vector2.new(
		math.clamp(center.X + dir.X * (vp.X * 0.5 - marginX), marginX, vp.X - marginX),
		math.clamp(center.Y + dir.Y * (vp.Y * 0.5 - marginY), marginY, vp.Y - marginY)
	)

	self._pointer.Position = UDim2.new(0, clamped.X, 0, clamped.Y)
	self._pointer.Text = labelText or "OFF-SCREEN"
	self._pointer.Visible = true
end

function EtherealUI:RegisterStroke(stroke)
	table.insert(self._strokes, stroke)
	stroke.Color = self.Accent
end

function EtherealUI:RegisterText(label)
	table.insert(self._texts, label)
	label.TextColor3 = self.Accent
end

function EtherealUI:RegisterFill(frame)
	table.insert(self._fills, frame)
	frame.BackgroundColor3 = self.Accent
end

function EtherealUI:ApplyAccent()
	for _, s in ipairs(self._strokes) do
		if s.Parent then s.Color = self.Accent end
	end
	for _, t in ipairs(self._texts) do
		if t.Parent then t.TextColor3 = self.Accent end
	end
	for _, f in ipairs(self._fills) do
		if f.Parent then f.BackgroundColor3 = self.Accent end
	end
	for toggleFrame, isOn in pairs(self._activeToggles) do
		if toggleFrame.Parent and isOn then
			toggleFrame.BackgroundColor3 = self.Accent
		end
	end
end

function EtherealUI:SetTheme(themeName)
	if not THEMES[themeName] then return end
	self.ThemeName = themeName
	self.Rainbow = (themeName == "Rainbow")
	if not self.Rainbow then
		self.Accent = THEMES[themeName]
	end
	self:ApplyAccent()
end

function EtherealUI:Notify(title, message, duration)
	duration = duration or 2.2
	for _, child in ipairs(self._toastHolder:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end

	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, 0, 0, 46)
	card.BackgroundColor3 = Color3.fromRGB(14, 15, 24)
	card.BackgroundTransparency = 0.15
	card.ZIndex = 205
	card.Parent = self._toastHolder
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

	local stroke = Instance.new("UIStroke", card)
	stroke.Thickness = 1
	stroke.Parent = card
	self:RegisterStroke(stroke)

	local tLbl = Instance.new("TextLabel")
	tLbl.Size = UDim2.new(1, -16, 0, 16)
	tLbl.Position = UDim2.new(0, 8, 0, 6)
	tLbl.BackgroundTransparency = 1
	tLbl.Text = tostring(title)
	tLbl.Font = Enum.Font.GothamBold
	tLbl.TextSize = 11
	tLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.ZIndex = 206
	tLbl.Parent = card

	local mLbl = Instance.new("TextLabel")
	mLbl.Size = UDim2.new(1, -16, 0, 14)
	mLbl.Position = UDim2.new(0, 8, 0, 23)
	mLbl.BackgroundTransparency = 1
	mLbl.Text = tostring(message)
	mLbl.Font = Enum.Font.Gotham
	mLbl.TextSize = 9.5
	mLbl.TextColor3 = Color3.fromRGB(185, 190, 210)
	mLbl.TextXAlignment = Enum.TextXAlignment.Left
	mLbl.ZIndex = 206
	mLbl.Parent = card

	task.delay(duration, function()
		if card.Parent then
			TweenService:Create(card, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
			task.wait(0.2)
			if card.Parent then card:Destroy() end
		end
	end)
end

function EtherealUI:AddTab(tabId, labelText)
	local dock = self.Main:FindFirstChild("NavDock")
	local page = Instance.new("ScrollingFrame")
	page.Name = tabId .. "Page"
	page.Size = UDim2.new(1, 0, 1, 0)
	page.BackgroundTransparency = 1
	page.ScrollBarThickness = 4
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.Visible = false
	page.ZIndex = 13
	page.Parent = self.PageContainer
	self:RegisterFill(page)

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 7)
	layout.Parent = page
	local pad = Instance.new("UIPadding")
	pad.PaddingRight = UDim.new(0, 5)
	pad.Parent = page

	local btn = Instance.new("TextButton")
	btn.Name = "Tab_" .. tabId
	btn.Size = UDim2.new(1, 0, 0, 30)
	btn.BackgroundColor3 = Color3.fromRGB(22, 24, 38)
	btn.BackgroundTransparency = 0.4
	btn.Text = labelText or tabId
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 10.5
	btn.TextColor3 = Color3.fromRGB(220, 224, 240)
	btn.ZIndex = 14
	btn.Parent = dock
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
	local bStroke = Instance.new("UIStroke", btn)
	bStroke.Thickness = 1
	bStroke.Transparency = 0.6
	bStroke.Parent = btn

	self._pages[tabId] = page
	self._dockButtons[tabId] = { button = btn, stroke = bStroke }

	bindInput(btn, function()
		self:SelectTab(tabId)
	end)

	if #dock:GetChildren() == 3 then
		self:SelectTab(tabId)
	end

	return page
end

function EtherealUI:SelectTab(tabId)
	for id, page in pairs(self._pages) do
		local active = (id == tabId)
		page.Visible = active
		local entry = self._dockButtons[id]
		if entry then
			entry.button.TextColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(185, 190, 210)
			entry.button.BackgroundColor3 = active and self.Accent or Color3.fromRGB(22, 24, 38)
			entry.button.BackgroundTransparency = active and 0.65 or 0.4
			entry.stroke.Color = active and self.Accent or Color3.fromRGB(60, 64, 85)
		end
	end
end

function EtherealUI:AddCard(page, titleText)
	local card = Instance.new("Frame")
	card.Name = "Card_" .. tostring(titleText or "Section")
	card.Size = UDim2.new(1, 0, 0, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundColor3 = Color3.fromRGB(15, 16, 26)
	card.BackgroundTransparency = 0.35
	card.ZIndex = 14
	card.Parent = page
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

	local stroke = Instance.new("UIStroke", card)
	stroke.Thickness = 1
	stroke.Transparency = 0.6
	stroke.Parent = card
	self:RegisterStroke(stroke)

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.Parent = card

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = card

	if titleText then
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 0, 16)
		lbl.BackgroundTransparency = 1
		lbl.Text = titleText
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 10.5
		lbl.TextColor3 = self.Accent
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.ZIndex = 15
		lbl.Parent = card
		self:RegisterText(lbl)
	end

	return card
end

function EtherealUI:AddToggle(card, titleText, descText, defaultState, callback)
	local state = defaultState == true

	local row = Instance.new("TextButton")
	row.Size = UDim2.new(1, 0, 0, descText and 38 or 30)
	row.BackgroundColor3 = Color3.fromRGB(20, 22, 34)
	row.BackgroundTransparency = 0.35
	row.Text = ""
	row.ZIndex = 15
	row.Parent = card
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local tLbl = Instance.new("TextLabel")
	tLbl.Size = UDim2.new(1, -52, 0, 15)
	tLbl.Position = UDim2.new(0, 8, 0, descText and 4 or 7)
	tLbl.BackgroundTransparency = 1
	tLbl.Text = titleText
	tLbl.Font = Enum.Font.GothamBold
	tLbl.TextSize = 10
	tLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.ZIndex = 16
	tLbl.Parent = row

	if descText then
		local dLbl = Instance.new("TextLabel")
		dLbl.Size = UDim2.new(1, -52, 0, 13)
		dLbl.Position = UDim2.new(0, 8, 0, 20)
		dLbl.BackgroundTransparency = 1
		dLbl.Text = descText
		dLbl.Font = Enum.Font.Gotham
		dLbl.TextSize = 8.5
		dLbl.TextColor3 = Color3.fromRGB(165, 170, 190)
		dLbl.TextXAlignment = Enum.TextXAlignment.Left
		dLbl.ZIndex = 16
		dLbl.Parent = row
	end

	local switch = Instance.new("Frame")
	switch.Size = UDim2.new(0, 36, 0, 18)
	switch.Position = UDim2.new(1, -44, 0.5, -9)
	switch.BackgroundColor3 = state and self.Accent or Color3.fromRGB(40, 42, 58)
	switch.ZIndex = 16
	switch.Parent = row
	Instance.new("UICorner", switch).CornerRadius = UDim.new(1, 0)
	self._activeToggles[switch] = state

	local knob = Instance.new("Frame")
	knob.Size = UDim2.new(0, 12, 0, 12)
	knob.Position = state and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.ZIndex = 17
	knob.Parent = switch
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	local function setState(nextState, invoke)
		state = nextState == true
		self._activeToggles[switch] = state
		switch.BackgroundColor3 = state and self.Accent or Color3.fromRGB(40, 42, 58)
		TweenService:Create(knob, TweenInfo.new(0.16, Enum.EasingStyle.Quad), {
			Position = state and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6)
		}):Play()
		if invoke and callback then
			callback(state)
		end
	end

	bindInput(row, function()
		setState(not state, true)
	end)

	return {
		Set = function(v, invoke) setState(v, invoke) end,
		Get = function() return state end,
	}
end

function EtherealUI:AddSlider(card, titleText, minVal, maxVal, defaultVal, stepVal, callback)
	stepVal = stepVal or 1
	local current = math.clamp(defaultVal or minVal, minVal, maxVal)

	local box = Instance.new("Frame")
	box.Size = UDim2.new(1, 0, 0, 44)
	box.BackgroundColor3 = Color3.fromRGB(20, 22, 34)
	box.BackgroundTransparency = 0.35
	box.ZIndex = 15
	box.Parent = card
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -64, 0, 16)
	lbl.Position = UDim2.new(0, 8, 0, 4)
	lbl.BackgroundTransparency = 1
	lbl.Text = titleText
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 10
	lbl.TextColor3 = Color3.fromRGB(240, 242, 250)
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.ZIndex = 16
	lbl.Parent = box

	local valLbl = Instance.new("TextLabel")
	valLbl.Size = UDim2.new(0, 52, 0, 16)
	valLbl.Position = UDim2.new(1, -60, 0, 4)
	valLbl.BackgroundTransparency = 1
	valLbl.Text = tostring(current)
	valLbl.Font = Enum.Font.GothamBold
	valLbl.TextSize = 9.5
	valLbl.TextColor3 = self.Accent
	valLbl.TextXAlignment = Enum.TextXAlignment.Right
	valLbl.ZIndex = 16
	valLbl.Parent = box
	self:RegisterText(valLbl)

	local track = Instance.new("TextButton")
	track.Size = UDim2.new(1, -16, 0, 8)
	track.Position = UDim2.new(0, 8, 0, 27)
	track.BackgroundColor3 = Color3.fromRGB(36, 38, 54)
	track.Text = ""
	track.AutoButtonColor = false
	track.ZIndex = 16
	track.Parent = box
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

	local fill = Instance.new("Frame")
	local pct = (maxVal > minVal) and ((current - minVal) / (maxVal - minVal)) or 0
	fill.Size = UDim2.new(pct, 0, 1, 0)
	fill.ZIndex = 17
	fill.Parent = track
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	self:RegisterFill(fill)

	local function applyPosX(x)
		if track.AbsoluteSize.X <= 0 then return end
		local alpha = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		local raw = minVal + (maxVal - minVal) * alpha
		local snapped = math.floor((raw / stepVal) + 0.5) * stepVal
		current = math.clamp(snapped, minVal, maxVal)
		local ratio = (maxVal > minVal) and ((current - minVal) / (maxVal - minVal)) or 0
		fill.Size = UDim2.new(ratio, 0, 1, 0)
		valLbl.Text = tostring(current)
		if callback then callback(current) end
	end

	local dragging = false
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			applyPosX(input.Position.X)
		end
	end)
	table.insert(self.Connections, UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			applyPosX(input.Position.X)
		end
	end))
	table.insert(self.Connections, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))

	return {
		Get = function() return current end,
		Set = function(v, invoke)
			current = math.clamp(math.floor((v / stepVal) + 0.5) * stepVal, minVal, maxVal)
			local ratio = (maxVal > minVal) and ((current - minVal) / (maxVal - minVal)) or 0
			fill.Size = UDim2.new(ratio, 0, 1, 0)
			valLbl.Text = tostring(current)
			if invoke and callback then callback(current) end
		end,
	}
end

function EtherealUI:AddChoice(card, labelText, items, defaultIdx, callback)
	local idx = math.clamp(defaultIdx or 1, 1, #items)

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 30)
	btn.BackgroundColor3 = Color3.fromRGB(20, 22, 34)
	btn.BackgroundTransparency = 0.35
	btn.Text = ""
	btn.ZIndex = 15
	btn.Parent = card
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

	local left = Instance.new("TextLabel")
	left.Size = UDim2.new(0.52, -8, 1, 0)
	left.Position = UDim2.new(0, 8, 0, 0)
	left.BackgroundTransparency = 1
	left.Text = labelText
	left.Font = Enum.Font.GothamBold
	left.TextSize = 10
	left.TextColor3 = Color3.fromRGB(240, 242, 250)
	left.TextXAlignment = Enum.TextXAlignment.Left
	left.ZIndex = 16
	left.Parent = btn

	local right = Instance.new("TextLabel")
	right.Size = UDim2.new(0.48, -8, 1, 0)
	right.Position = UDim2.new(0.52, 0, 0, 0)
	right.BackgroundTransparency = 1
	right.Text = tostring(items[idx]) .. " >"
	right.Font = Enum.Font.GothamBold
	right.TextSize = 9.5
	right.TextColor3 = self.Accent
	right.TextXAlignment = Enum.TextXAlignment.Right
	right.ZIndex = 16
	right.Parent = btn
	self:RegisterText(right)

	local function selectIndex(nextIdx, invoke)
		idx = ((nextIdx - 1) % #items) + 1
		right.Text = tostring(items[idx]) .. " >"
		if invoke and callback then
			callback(items[idx], idx)
		end
	end

	bindInput(btn, function()
		selectIndex(idx + 1, true)
	end)

	return {
		Get = function() return items[idx], idx end,
		Set = function(v, invoke)
			for i, item in ipairs(items) do
				if item == v or i == v then
					selectIndex(i, invoke)
					return
				end
			end
		end,
	}
end

function EtherealUI:Destroy()
	self.Running = false
	for _, conn in ipairs(self.Connections) do
		pcall(function() conn:Disconnect() end)
	end
	table.clear(self.Connections)
	for _, inst in ipairs(self.WorldVisuals) do
		pcall(function() inst:Destroy() end)
	end
	table.clear(self.WorldVisuals)
	if self.ScreenGui then
		pcall(function() self.ScreenGui:Destroy() end)
	end
end

-- ============================================================
-- 6. BOOTSTRAP & RUNTIME LOOP
-- ============================================================
local npcFolder = workspace:FindFirstChild("TestDummies")

local ui = EtherealUI.new({
	Title = "ETHEREAL HUB",
	Subtitle = "Targeting & UI Lab",
	Theme = "Cyan",
})

local aimTab = ui:AddTab("Aim", "Targeting")
local uiTab = ui:AddTab("UI", "Theme")

local state = {
	Enabled = true,
	TargetMode = "Both",
	SelectionMode = "Automatic",
	ManualTarget = nil,
	Priority = "Nearest",
	MaxRange = 250,
	RequireLOS = false,
	IgnoreTeam = true,
	HitboxName = "HumanoidRootPart",
	AllowOffScreen = true,
	ShowFov = false,
	FovRadiusPx = 150,
	ProjectileSpeed = 140,
	DebugVisuals = true,
	ShowBeam = true,
	StickyTarget = nil,
	StickyBonus = 35,
}

local modeCard = ui:AddCard(aimTab, "Target Selection")
ui:AddToggle(modeCard, "Targeting Active", "Evaluate candidates every frame", true, function(v)
	state.Enabled = v
	ui:Notify("Targeting", v and "Enabled" or "Paused", 1.5)
end)

local selectionChoice = ui:AddChoice(modeCard, "Lock Mode", { "Automatic", "Manual" }, 1, function(v)
	state.SelectionMode = v
	if v == "Manual" and state.StickyTarget then
		state.ManualTarget = state.StickyTarget
		ui:Notify("Manual Lock", "Locked: " .. state.ManualTarget.Name, 1.5)
	elseif v == "Automatic" then
		state.ManualTarget = nil
	end
end)

ui:AddChoice(modeCard, "Target Mode", { "Both", "Players", "NPCs" }, 1, function(v)
	state.TargetMode = v
end)
ui:AddChoice(modeCard, "Priority", { "Nearest", "LowestHealth", "ClosestToView" }, 1, function(v)
	state.Priority = v
end)
ui:AddToggle(modeCard, "Allow Off-Screen", "Select targets outside camera viewport", true, function(v)
	state.AllowOffScreen = v
end)
ui:AddToggle(modeCard, "Line-of-Sight Check", "Raycast against world obstacles", false, function(v)
	state.RequireLOS = v
end)

local mathCard = ui:AddCard(aimTab, "Range & Prediction")
ui:AddSlider(mathCard, "Max Range (studs)", 50, 600, 250, 10, function(v)
	state.MaxRange = v
end)
ui:AddSlider(mathCard, "Projectile Speed", 40, 400, 140, 10, function(v)
	state.ProjectileSpeed = v
end)
ui:AddToggle(mathCard, "Show FOV Ring", "Display 2D center boundary circle", false, function(v)
	state.ShowFov = v
	ui:SetFovCircle(v, state.FovRadiusPx)
end)
ui:AddSlider(mathCard, "FOV Radius (px)", 40, 320, 150, 10, function(v)
	state.FovRadiusPx = v
	if state.ShowFov then
		ui:SetFovCircle(true, v)
	end
end)
ui:AddToggle(mathCard, "3D Lead Marker", "Show lead sphere at intercept point", true, function(v)
	state.DebugVisuals = v
end)
ui:AddToggle(mathCard, "3D Aim Beam", "Draw beam from origin to lead point", true, function(v)
	state.ShowBeam = v
end)

local themeCard = ui:AddCard(uiTab, "Accent Palette")
ui:AddChoice(themeCard, "Theme", { "Cyan", "Purple", "Blue", "Emerald", "Rose", "Amber", "Rainbow" }, 1, function(v)
	ui:SetTheme(v)
end)

local marker = Instance.new("Part")
marker.Name = "EtherealLeadMarker"
marker.Shape = Enum.PartType.Ball
marker.Size = Vector3.new(1.2, 1.2, 1.2)
marker.Material = Enum.Material.Neon
marker.Color = ui.Accent
marker.Anchored = true
marker.CanCollide = false
marker.CanQuery = false
marker.CanTouch = false
marker.Transparency = 1
marker.Parent = workspace
table.insert(ui.WorldVisuals, marker)

local leadAttachment = Instance.new("Attachment")
leadAttachment.Name = "EtherealLeadAttachment"
leadAttachment.Parent = marker

local originPart = Instance.new("Part")
originPart.Name = "EtherealOriginAnchor"
originPart.Size = Vector3.new(0.2, 0.2, 0.2)
originPart.Transparency = 1
originPart.Anchored = true
originPart.CanCollide = false
originPart.CanQuery = false
originPart.CanTouch = false
originPart.Parent = workspace
table.insert(ui.WorldVisuals, originPart)

local originAttachment = Instance.new("Attachment")
originAttachment.Name = "EtherealOriginAttachment"
originAttachment.Parent = originPart

local beam = Instance.new("Beam")
beam.Name = "EtherealAimBeam"
beam.Attachment0 = originAttachment
beam.Attachment1 = leadAttachment
beam.Width0 = 0.14
beam.Width1 = 0.08
beam.FaceCamera = true
beam.LightEmission = 0.85
beam.Transparency = NumberSequence.new(0.2)
beam.Enabled = false
beam.Parent = originPart

local function cycleTarget(step: number)
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not state.Enabled or not root or not Camera then return end

	local currentRef = state.ManualTarget or state.StickyTarget
	local nextCand = TargetSelector.CycleCandidate(npcFolder, root.Position, Camera, state, currentRef, step)
	if nextCand then
		state.StickyTarget = nextCand.Model
		if state.SelectionMode == "Manual" then
			state.ManualTarget = nextCand.Model
		end
		ui:Notify("Target Cycled", string.format("%s (%s)", nextCand.Model.Name, nextCand.Kind), 1.4)
	else
		ui:Notify("Target Cycle", "No valid candidates in range", 1.4)
	end
end

local function toggleManualLock()
	if state.SelectionMode == "Manual" then
		state.SelectionMode = "Automatic"
		state.ManualTarget = nil
		selectionChoice.Set("Automatic", false)
		ui:Notify("Lock Mode", "Switched to Automatic", 1.5)
	elseif state.StickyTarget then
		state.SelectionMode = "Manual"
		state.ManualTarget = state.StickyTarget
		selectionChoice.Set("Manual", false)
		ui:Notify("Manual Lock", "Locked onto " .. state.ManualTarget.Name, 1.5)
	else
		ui:Notify("Manual Lock", "No active target to lock", 1.5)
	end
end

table.insert(ui.Connections, UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or not ui.Running then return end
	if input.KeyCode == Enum.KeyCode.Q then
		local shiftHeld = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
		cycleTarget(shiftHeld and -1 or 1)
	elseif input.KeyCode == Enum.KeyCode.L then
		toggleManualLock()
	elseif input.KeyCode == Enum.KeyCode.RightShift then
		local isOpen = ui.Main.Visible
		ui.Main.Visible = not isOpen
		ui.ReopenButton.Visible = isOpen
	end
end))

table.insert(ui.Connections, RunService.Heartbeat:Connect(function()
	if not ui.Running then return end
	Camera = workspace.CurrentCamera or Camera
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not state.Enabled or not root or not Camera then
		marker.Transparency = 1
		beam.Enabled = false
		ui:SetOffScreenIndicator(nil, nil, Camera)
		return
	end

	local pick = TargetSelector.FindBestTarget(npcFolder, root.Position, Camera, state)
	if not pick then
		state.StickyTarget = nil
		if state.SelectionMode == "Manual" then
			state.ManualTarget = nil
		end
		marker.Transparency = 1
		beam.Enabled = false
		ui:SetOffScreenIndicator(nil, nil, Camera)
		return
	end

	state.StickyTarget = pick.Model

	local aimPoint = AimMath.SolveInterceptPoint(
		root.Position,
		pick.Part.Position,
		pick.Part.AssemblyLinearVelocity,
		state.ProjectileSpeed,
		workspace.Gravity
	) or pick.Part.Position

	originPart.Position = root.Position

	if state.DebugVisuals then
		marker.Transparency = 0.2
		marker.Color = ui.Accent
		marker.Position = aimPoint
	else
		marker.Transparency = 1
	end

	if state.ShowBeam then
		beam.Enabled = true
		beam.Color = ColorSequence.new(ui.Accent)
	else
		beam.Enabled = false
	end

	local dist = (pick.Part.Position - root.Position).Magnitude
	local lockTag = (state.SelectionMode == "Manual") and "[LOCK] " or ""
	ui:SetOffScreenIndicator(
		pick.Part.Position,
		string.format("%s%s | %.0fm", lockTag, pick.Model.Name, dist),
		Camera
	)
end))

ui:Notify(ui.Title, "Loaded. Q: Cycle | L: Lock | RightShift: Toggle UI", 3)

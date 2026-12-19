--[[
	Hey! I see you're looking to modify the script or just take a look, right? Well, feel free!
]]

do
	local queueTeleport = queue_on_teleport or (syn and syn.queue_on_teleport)
	local requiredApis = {
		{ "getrawmetatable",   getrawmetatable   },
		{ "setreadonly",       setreadonly       },
		{ "newcclosure",       newcclosure       },
		{ "getnamecallmethod", getnamecallmethod },
		{ "getgc",             getgc             },
		{ "queue_on_teleport", queueTeleport     },
	}
	local missing, report = {}, "[FakeVR] UNC:\n"
	for _, entry in ipairs(requiredApis) do
		local ok = type(entry[2]) == "function"
		report = report .. ("  [%s] %s\n"):format(ok and "+" or "-", entry[1])
		if not ok then table.insert(missing, entry[1]) end
	end
	print(report)
	if #missing > 0 then
		warn("[FakeVR] Missing: " .. table.concat(missing, ", "))
		return
	end
end

local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")

local payload = [==[
local VRService = game:GetService("VRService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local IDENTITY = CFrame.identity

local function installVRHook()
	local ok = false
	pcall(function()
		local mt = getrawmetatable(game)
		if not mt then return end
		ok = true
		if mt.__fakevr_hooked then return end
		local oldIndex = mt.__index
		local oldNamecall = mt.__namecall
		setreadonly(mt, false)
		mt.__fakevr_hooked = true
		mt.__index = newcclosure(function(self, key)
			if key == "VREnabled" and (self == VRService or self == UIS) then
				return true
			end
			return oldIndex(self, key)
		end)
		mt.__namecall = newcclosure(function(self, ...)
			if self == VRService then
				local method = getnamecallmethod()
				if method == "GetUserCFrameEnabled" then return true end
				if method == "GetUserCFrame" then return IDENTITY end
			end
			return oldNamecall(self, ...)
		end)
		setreadonly(mt, true)
	end)
	return ok
end

installVRHook()

local lp = Players.LocalPlayer
while not lp do
	task.wait()
	lp = Players.LocalPlayer
end
if not lp.Character then
	lp.CharacterAdded:Wait()
end
installVRHook()

local pg = lp:WaitForChild("PlayerGui", 15)

local function setBar(text, pct, bgColor)
	pcall(function()
		if not pg then return end
		local gui = pg:FindFirstChild("FakeVR_Bar")
		if not gui then
			gui = Instance.new("ScreenGui")
			gui.Name = "FakeVR_Bar"
			gui.ResetOnSpawn = false
			gui.IgnoreGuiInset = true
			gui.DisplayOrder = 1000
			gui.Parent = pg

			local lbl = Instance.new("TextLabel", gui)
			lbl.Name = "Lbl"
			lbl.Size = UDim2.new(0, 320, 0, 28)
			lbl.Position = UDim2.new(0.5, -160, 0, 68)
			lbl.BackgroundColor3 = Color3.fromRGB(18, 18, 26)
			lbl.BackgroundTransparency = 0.15
			lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
			lbl.Font = Enum.Font.Code
			lbl.TextSize = 10
			lbl.TextWrapped = true

			local barBg = Instance.new("Frame", gui)
			barBg.Name = "BarBg"
			barBg.Size = UDim2.new(0, 320, 0, 8)
			barBg.Position = UDim2.new(0.5, -160, 0, 98)
			barBg.BackgroundColor3 = Color3.fromRGB(32, 34, 46)
			barBg.BackgroundTransparency = 0.15
			barBg.BorderSizePixel = 0

			local fill = Instance.new("Frame", barBg)
			fill.Name = "Fill"
			fill.Size = UDim2.new(0, 0, 1, 0)
			fill.BackgroundColor3 = Color3.fromRGB(70, 165, 255)
			fill.BorderSizePixel = 0
		end
		local lbl = gui:FindFirstChild("Lbl")
		local fill = gui:FindFirstChild("BarBg") and gui.BarBg:FindFirstChild("Fill")
		if lbl then
			lbl.Text = tostring(text)
			if bgColor then lbl.BackgroundColor3 = bgColor end
		end
		if fill then
			fill.Size = UDim2.new(math.clamp(tonumber(pct) or 0, 0, 1), 0, 1, 0)
			if bgColor then fill.BackgroundColor3 = bgColor end
		end
	end)
end

setBar("Loading VR [1/4]: Hook & Camera...", 0.22)

task.spawn(function()
	local function ensurePart(cam, folderName, partName)
		local folder = cam:FindFirstChild(folderName) or Instance.new("Folder", cam)
		folder.Name = folderName
		local part = folder:FindFirstChild(partName) or Instance.new("Part", folder)
		part.Name = partName
		part.Anchored = true
		part.CanCollide = false
		part.Transparency = 1
		part.Size = Vector3.new(1, 1, 1)
	end
	local function populate(cam)
		if not cam then return end
		ensurePart(cam, "VRCoreEffectParts", "Cursor")
		ensurePart(cam, "VRCorePanelParts", "BottomBar_Part")
	end
	populate(workspace.CurrentCamera)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		populate(workspace.CurrentCamera)
	end)
end)
]==]
payload = payload .. [==[
setBar("Loading VR [2/4]: Hands & Controls...", 0.48)
local uid = tostring(lp.UserId)
local cam = workspace.CurrentCamera or workspace:WaitForChild("CurrentCamera", 15)

local function resolveRig()
	local vrPlayers = workspace:FindFirstChild("VRPlayers")
	if vrPlayers then
		local r = vrPlayers:FindFirstChild(uid)
		if r then return r, r:FindFirstChild("VRScale") end
	end
	return nil, nil
end

local rig, scaleVal = resolveRig()
if not rig then
	local vrPlayers = workspace:FindFirstChild("VRPlayers")
	if not vrPlayers then
		local addedConn
		addedConn = workspace.ChildAdded:Connect(function(ch)
			if ch.Name == "VRPlayers" then
				vrPlayers = ch
				if addedConn then addedConn:Disconnect() end
			end
		end)
		local t0 = os.clock()
		while not vrPlayers and os.clock() - t0 < 25 do
			installVRHook()
			task.wait(0.1)
		end
		if addedConn then addedConn:Disconnect() end
	end
	if vrPlayers then
		rig = vrPlayers:FindFirstChild(uid)
		if not rig then
			local rigConn
			rigConn = vrPlayers.ChildAdded:Connect(function(ch)
				if ch.Name == uid then
					rig = ch
					if rigConn then rigConn:Disconnect() end
				end
			end)
			local t0 = os.clock()
			while not rig and os.clock() - t0 < 25 do
				installVRHook()
				task.wait(0.1)
			end
			if rigConn then rigConn:Disconnect() end
		end
	end
	if rig then scaleVal = rig:FindFirstChild("VRScale") end
end

local cfgState = {
	reach = 0.65,
	spread = 0.58,
	height = -0.22,
	touchSens = 0.009,
	moveK = 0.06,
	scale = 10,
	maxYawAngle = 0.85,
	maxPitchAngle = 0.75,
	maxRollAngle = math.pi,
	aimThickness = 0.08,
	dotSize = 0.22,
}
local moveStick, leftStick, rightStick = Vector2.zero, Vector2.zero, Vector2.zero
local leftRollVal, rightRollVal, verticalDir = 0, 0, 0
local lGrab, rGrab, lPinch, rPinch, lTrig, rTrig = false, false, false, false, false, false
local activeLEmote, activeREmote, swapLR, aimLeftDefault = nil, nil, false, false
local classicLayout = false
local aimEnabled = true
local followVRHand = true
local showFollowOptionInMenu = false
local aimColors = {
	{ name = "White",  col = Color3.fromRGB(255, 255, 255) },
	{ name = "Cyan",   col = Color3.fromRGB(0, 220, 255) },
	{ name = "Lime",   col = Color3.fromRGB(80, 255, 110) },
	{ name = "Yellow", col = Color3.fromRGB(255, 230, 60) },
	{ name = "Pink",   col = Color3.fromRGB(255, 110, 190) },
	{ name = "Red",    col = Color3.fromRGB(255, 70, 70) },
}
local aimColorIdx = 1
local dotColorIdx = 2

local function computeHandCF(sideSign, stickVec, rollNorm)
	local pivot = CFrame.new(sideSign * cfgState.spread, cfgState.height, -0.12)
	local rot = CFrame.fromEulerAnglesYXZ(
		stickVec.Y * cfgState.maxPitchAngle,
		-stickVec.X * cfgState.maxYawAngle,
		rollNorm * cfgState.maxRollAngle
	)
	return pivot * rot * CFrame.new(0, 0, -cfgState.reach)
end

local function hookVRUtilsSafe()
	pcall(function()
		local ps = lp:FindFirstChild("PlayerScripts")
		local cl = ps and ps:FindFirstChild("ClientLoader")
		local pm = cl and cl:FindFirstChild("PlayerModule")
		local vm = pm and pm:FindFirstChild("VRModule")
		local vuMod = vm and vm:FindFirstChild("VRUtils")
		if vuMod then
			local VRUtils = require(vuMod)
			if type(VRUtils) == "table" then
				VRUtils.GetUserCFrame = function(uc, scale)
					scale = scale or (cam and cam.HeadScale) or 1
					if scale <= 1 then
						scale = math.max((scaleVal and scaleVal.Value or 1) * 60, 6)
					end
					if uc == Enum.UserCFrame.LeftHand then
						local c = computeHandCF(-1, leftStick, leftRollVal)
						return c.Rotation + c.Position * scale
					elseif uc == Enum.UserCFrame.RightHand then
						local c = computeHandCF(1, rightStick, rightRollVal)
						return c.Rotation + c.Position * scale
					end
					return IDENTITY
				end
			end
		end
	end)
end

local inputTables = {}
local scannedOnce = false
local function registerInputTable(tbl)
	if type(tbl) ~= "table" then return end
	if rawget(tbl, "lFist") ~= nil or rawget(tbl, "rFist") ~= nil
		or rawget(tbl, "lIndex") ~= nil or rawget(tbl, "rIndex") ~= nil
		or rawget(tbl, "lThumb") ~= nil or rawget(tbl, "rThumb") ~= nil then
		for _, existing in ipairs(inputTables) do
			if existing == tbl then return end
		end
		table.insert(inputTables, tbl)
	end
end

local function refreshInputTables()
	pcall(function()
		for _, obj in pairs(getgc(true)) do
			if type(obj) == "table" then
				registerInputTable(obj)
				registerInputTable(rawget(obj, "Input"))
			end
		end
	end)
	scannedOnce = true
end

local function reattachOnRig()
	installVRHook()
	hookVRUtilsSafe()
	refreshInputTables()
end

reattachOnRig()
task.delay(1.5, reattachOnRig)
do
	local vrPlayers = workspace:FindFirstChild("VRPlayers")
	if vrPlayers then
		vrPlayers.ChildAdded:Connect(function(ch)
			if ch.Name == uid then
				rig = ch
				scaleVal = ch:FindFirstChild("VRScale")
				task.defer(reattachOnRig)
			end
		end)
	end
	workspace.ChildAdded:Connect(function(ch)
		if ch.Name == "VRPlayers" then
			ch.ChildAdded:Connect(function(rCh)
				if rCh.Name == uid then
					rig = rCh
					scaleVal = rCh:FindFirstChild("VRScale")
					task.defer(reattachOnRig)
				end
			end)
		end
	end)
end

local function applyToAllInputs(fn)
	if not scannedOnce and #inputTables == 0 then refreshInputTables() end
	for i = 1, #inputTables do
		local tbl = inputTables[i]
		if type(tbl) == "table" then fn(tbl) end
	end
end

local function setPose(side, thumb, index, fist)
	applyToAllInputs(function(tbl)
		if side == "L" then
			if rawget(tbl, "lThumb") ~= nil then tbl.lThumb = thumb end
			if rawget(tbl, "lIndex") ~= nil then tbl.lIndex = index end
			if rawget(tbl, "lFist")  ~= nil then tbl.lFist  = fist end
		else
			if rawget(tbl, "rThumb") ~= nil then tbl.rThumb = thumb end
			if rawget(tbl, "rIndex") ~= nil then tbl.rIndex = index end
			if rawget(tbl, "rFist")  ~= nil then tbl.rFist  = fist end
		end
	end)
end

local function syncHand(side)
	if side == "L" then
		if lTrig then setPose("L", 0, 1, 0); return end
		if activeLEmote == "thumb" then setPose("L", 1, 1, 1); return end
		if activeLEmote == "point" then setPose("L", 1, 0, 1); return end
		if lPinch then setPose("L", 0, 1, 0)
		elseif lGrab then setPose("L", 0, 1, 1)
		else setPose("L", 0, 0, 0) end
	else
		if rTrig then setPose("R", 0, 1, 0); return end
		if activeREmote == "thumb" then setPose("R", 1, 1, 1); return end
		if activeREmote == "point" then setPose("R", 1, 0, 1); return end
		if rPinch then setPose("R", 0, 1, 0)
		elseif rGrab then setPose("R", 0, 1, 1)
		else setPose("R", 0, 0, 0) end
	end
end

local function computeFarSpawnPos()
	local ref = cam and cam.CFrame.Position or Vector3.new(0, 5, 0)
	local spawn = workspace:FindFirstChildOfClass("SpawnLocation")
	if spawn then ref = spawn.Position end
	return ref + Vector3.new(260, 85, 260)
end

if cam then cam.HeadLocked = true end
local lv = cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
local yaw = math.atan2(-lv.X, -lv.Z)
local pitch = math.asin(math.clamp(lv.Y, -1, 1))
local camPos = computeFarSpawnPos()
local lookTouch, lastLookPos = nil, nil

local oldGui = pg and pg:FindFirstChild("FakeVR_MobileJoysticks")
if oldGui then oldGui:Destroy() end
local gui = Instance.new("ScreenGui", pg)
gui.Name = "FakeVR_MobileJoysticks"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 500

local function isTouchOverGui(pos)
	for _, obj in ipairs(pg:GetGuiObjectsAtPosition(pos.X, pos.Y)) do
		if obj:IsDescendantOf(gui) and obj.Visible then return true end
	end
	return false
end

UIS.InputBegan:Connect(function(io, gp)
	if gp then return end
	if io.UserInputType == Enum.UserInputType.Touch and not lookTouch then
		if isTouchOverGui(io.Position) then return end
		lookTouch, lastLookPos = io, io.Position
	end
end)
UIS.InputChanged:Connect(function(io, gp)
	if io == lookTouch and io.UserInputType == Enum.UserInputType.Touch then
		if not lastLookPos then lookTouch, lastLookPos = nil, nil; return end
		local dx, dy = io.Position.X - lastLookPos.X, io.Position.Y - lastLookPos.Y
		lastLookPos = io.Position
		yaw = yaw - (dx * cfgState.touchSens)
		pitch = math.clamp(pitch - (dy * cfgState.touchSens), -1.45, 1.45)
	end
end)
UIS.InputEnded:Connect(function(io)
	if io == lookTouch then lookTouch, lastLookPos = nil, nil end
end)
]==]
payload = payload .. [==[
setBar("Loading VR [3/4]: Aim Line & Raycast...", 0.74)

pcall(function()
	local function makeAimLine(name)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = aimColors[aimColorIdx].col
		p.Transparency = 0.55
		p.Size = Vector3.new(cfgState.aimThickness, cfgState.aimThickness, 1)
		p.Parent = workspace
		return p
	end

	local function makeAimDot(name)
		local p = Instance.new("Part")
		p.Name = name
		p.Shape = Enum.PartType.Ball
		p.Anchored = true
		p.CanCollide = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = aimColors[dotColorIdx].col
		p.Transparency = 0.25
		p.Size = Vector3.new(cfgState.dotSize, cfgState.dotSize, cfgState.dotSize)
		p.Parent = workspace
		return p
	end

	local aimLineL = makeAimLine("FakeVR_AimLine_L")
	local aimLineR = makeAimLine("FakeVR_AimLine_R")
	local aimDotL  = makeAimDot("FakeVR_AimDot_L")
	local aimDotR  = makeAimDot("FakeVR_AimDot_R")

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude

	local function findHandPart(side)
		local r = resolveRig()
		local names = (side == "L")
			and { "LeftHand", "LHand", "Left_Hand", "LeftArm" }
			or { "RightHand", "RHand", "Right_Hand", "RightArm" }
		if r then
			for _, n in ipairs(names) do
				local obj = r:FindFirstChild(n, true)
				if obj and obj:IsA("BasePart") then return obj end
			end
		end
		local char = lp.Character
		if char then
			for _, n in ipairs(names) do
				local obj = char:FindFirstChild(n, true)
				if obj and obj:IsA("BasePart") then return obj end
			end
		end
		return nil
	end

	local function getHeldParts(handPart, side)
		local held = {}
		local isHolding = (side == "L") and (lGrab or lTrig) or (rGrab or rTrig)
		if not isHolding then return held end
		local roots = {}
		if handPart then table.insert(roots, handPart) end
		local r = resolveRig()
		if r then table.insert(roots, r) end
		if lp.Character then table.insert(roots, lp.Character) end

		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("WeldConstraint") or d:IsA("Motor6D") or d:IsA("Weld")
				or d:IsA("RigidConstraint") or d:IsA("BallSocketConstraint")
				or d:IsA("RodConstraint") or d:IsA("SpringConstraint") then
				local p0 = d.Part0 or (d.Attachment0 and d.Attachment0.Parent)
				local p1 = d.Part1 or (d.Attachment1 and d.Attachment1.Parent)
				local touchesHand = false
				for _, rt in ipairs(roots) do
					if p0 and (p0 == rt or p0:IsDescendantOf(rt)) then touchesHand = true end
					if p1 and (p1 == rt or p1:IsDescendantOf(rt)) then touchesHand = true end
				end
				if touchesHand then
					if p0 and p0:IsA("BasePart") and not p0:IsDescendantOf(lp.Character or workspace) and (not r or not p0:IsDescendantOf(r)) then
						table.insert(held, p0)
					end
					if p1 and p1:IsA("BasePart") and not p1:IsDescendantOf(lp.Character or workspace) and (not r or not p1:IsDescendantOf(r)) then
						table.insert(held, p1)
					end
				end
			end
		end
		return held
	end

	local function updateSingleAimLine(linePart, dotPart, side, isPointing, isHidden)
		if isHidden or not aimEnabled then
			linePart.Transparency = 1
			dotPart.Transparency = 1
			return
		end
		local hp = findHandPart(side)
		local sign = (side == "L") and -1 or 1
		local st = (side == "L") and leftStick or rightStick
		local rl = (side == "L") and leftRollVal or rightRollVal
		local rot = CFrame.fromEulerAnglesYXZ(pitch, yaw, 0)
		local hs = (cam and cam.HeadScale) or 1
		if hs <= 1 then hs = cfgState.scale * 6 end
		local localHand = computeHandCF(sign, st, rl)
		local fallbackCF = CFrame.new(camPos) * rot * CFrame.new(localHand.Position * hs) * localHand.Rotation
		local originCF = (followVRHand and hp) and hp.CFrame or fallbackCF

		if isPointing then
			local indexSideOffset = -sign * (hp and (hp.Size.X * 0.14) or 0.025)
			local indexUpOffset = hp and (hp.Size.Y * 0.12) or 0.02
			local indexMidOffset = hp and (hp.Size.Z * 0.45) or 0.22
			originCF = originCF * CFrame.new(indexSideOffset, indexUpOffset, -indexMidOffset)
		end

		local excl = { aimLineL, aimLineR, aimDotL, aimDotR }
		if lp.Character then table.insert(excl, lp.Character) end
		local r = resolveRig()
		if r then table.insert(excl, r) end
		for _, hPart in ipairs(getHeldParts(hp, side)) do
			table.insert(excl, hPart)
		end
		rayParams.FilterDescendantsInstances = excl

		local maxDist = 250
		local dir = originCF.LookVector * maxDist
		local hit = workspace:Raycast(originCF.Position, dir, rayParams)
		local endPos = hit and hit.Position or (originCF.Position + dir)
		local dist = math.max((endPos - originCF.Position).Magnitude, 0.05)
		local midPos = (originCF.Position + endPos) * 0.5

		linePart.Color = aimColors[aimColorIdx].col
		linePart.Size = Vector3.new(cfgState.aimThickness, cfgState.aimThickness, dist)
		linePart.CFrame = CFrame.lookAt(midPos, endPos)
		linePart.Transparency = 0.55

		dotPart.Color = aimColors[dotColorIdx].col
		dotPart.Size = Vector3.new(cfgState.dotSize, cfgState.dotSize, cfgState.dotSize)
		dotPart.CFrame = CFrame.new(endPos)
		dotPart.Transparency = 0.25
	end

	local function updateAimLines()
		local lMoving = leftStick.Magnitude > 0.05 or math.abs(leftRollVal) > 0.05
		local rMoving = rightStick.Magnitude > 0.05 or math.abs(rightRollVal) > 0.05
		local lPoint = (activeLEmote == "point")
		local rPoint = (activeREmote == "point")
		local lActive = lMoving or lPoint
		local rActive = rMoving or rPoint

		local showL, showR = false, false
		if lActive and rActive then showL, showR = true, true
		elseif lActive then showL = true
		elseif rActive then showR = true
		else
			if aimLeftDefault then showL = true else showR = true end
		end

		local lHidden = (not showL) or lGrab or (activeLEmote == "thumb")
		local rHidden = (not showR) or rGrab or (activeREmote == "thumb")

		updateSingleAimLine(aimLineL, aimDotL, "L", lPoint, lHidden)
		updateSingleAimLine(aimLineR, aimDotR, "R", rPoint, rHidden)
	end

	RunService:BindToRenderStep("FakeVR_Loop", Enum.RenderPriority.Camera.Value + 1, function(dt)
		pcall(function()
			cam = workspace.CurrentCamera or cam
			if not cam then return end
			local rot = CFrame.fromEulerAnglesYXZ(pitch, yaw, 0)
			local hs = cam.HeadScale
			if hs <= 1 then hs = cfgState.scale * 6 end
			local spd = (10 + cfgState.scale * 4) * hs * cfgState.moveK
			local mv = Vector3.new(moveStick.X, verticalDir, -moveStick.Y)
			if mv.Magnitude > 0.05 then camPos = camPos + (rot * mv.Unit) * spd * dt end
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = CFrame.new(camPos) * rot
			applyToAllInputs(function(tbl)
				if rawget(tbl, "directionLateral") ~= nil then tbl.directionLateral = Vector2.zero end
				if rawget(tbl, "directionVertical") ~= nil then tbl.directionVertical = 0 end
				if rawget(tbl, "turnDirection") ~= nil then tbl.turnDirection = 0 end
			end)
			syncHand("L")
			syncHand("R")
			updateAimLines()
		end)
	end)

	local function makeStick(title, ax, px, py, col, cb)
		local bg = Instance.new("Frame", gui)
		bg.Size = UDim2.new(0, 88, 0, 88)
		bg.Position = UDim2.new(ax, px, 1, py)
		bg.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
		bg.BackgroundTransparency = 0.35
		bg.Active = true
		bg.ZIndex = 10

		local knob = Instance.new("Frame", bg)
		knob.Size = UDim2.new(0, 32, 0, 32)
		knob.Position = UDim2.new(0.5, -16, 0.5, -16)
		knob.BackgroundColor3 = col
		knob.ZIndex = 11

		local lbl = Instance.new("TextLabel", bg)
		lbl.Size = UDim2.new(1, 0, 0, 14)
		lbl.Position = UDim2.new(0, 0, 0, -16)
		lbl.BackgroundTransparency = 1
		lbl.Text = title
		lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		lbl.Font = Enum.Font.Code
		lbl.TextSize = 10
		lbl.ZIndex = 11

		local touch, rad = nil, 28
		local function upd(pos)
			local off = Vector2.new(pos.X - (bg.AbsolutePosition.X + bg.AbsoluteSize.X * 0.5), pos.Y - (bg.AbsolutePosition.Y + bg.AbsoluteSize.Y * 0.5))
			if off.Magnitude > rad then off = off.Unit * rad end
			knob.Position = UDim2.new(0.5, off.X - 16, 0.5, off.Y - 16)
			cb(Vector2.new(off.X / rad, -(off.Y / rad)))
		end
		bg.InputBegan:Connect(function(io)
			if io.UserInputType == Enum.UserInputType.Touch and not touch then touch = io; upd(io.Position) end
		end)
		UIS.InputChanged:Connect(function(io)
			if io == touch and io.UserInputType == Enum.UserInputType.Touch then upd(io.Position) end
		end)
		UIS.InputEnded:Connect(function(io)
			if io == touch then touch = nil; knob.Position = UDim2.new(0.5, -16, 0.5, -16); cb(Vector2.zero) end
		end)
	end

	local function makeRoll(ax, px, py, col, cb)
		local bar = Instance.new("Frame", gui)
		bar.Size = UDim2.new(0, 88, 0, 22)
		bar.Position = UDim2.new(ax, px, 1, py)
		bar.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
		bar.BackgroundTransparency = 0.3
		bar.Active = true
		bar.ZIndex = 10

		local tr = Instance.new("Frame", bar)
		tr.Size = UDim2.new(1, -16, 0, 3)
		tr.Position = UDim2.new(0, 8, 0.5, -1)
		tr.BackgroundColor3 = Color3.fromRGB(90, 90, 105)
		tr.BorderSizePixel = 0
		tr.ZIndex = 11

		local ball = Instance.new("Frame", bar)
		ball.Size = UDim2.new(0, 16, 0, 16)
		ball.Position = UDim2.new(0.5, -8, 0.5, -8)
		ball.BackgroundColor3 = col
		ball.ZIndex = 12
		Instance.new("UICorner", ball).CornerRadius = UDim.new(1, 0)

		local touch, maxS = nil, 34
		local function upd(x)
			local dx = math.clamp(x - (bar.AbsolutePosition.X + bar.AbsoluteSize.X * 0.5), -maxS, maxS)
			ball.Position = UDim2.new(0.5, dx - 8, 0.5, -8)
			cb(dx / maxS)
		end
		bar.InputBegan:Connect(function(io)
			if io.UserInputType == Enum.UserInputType.Touch and not touch then touch = io; upd(io.Position.X) end
		end)
		UIS.InputChanged:Connect(function(io)
			if io == touch and io.UserInputType == Enum.UserInputType.Touch then upd(io.Position.X) end
		end)
		UIS.InputEnded:Connect(function(io)
			if io == touch then touch = nil; ball.Position = UDim2.new(0.5, -8, 0.5, -8); cb(0) end
		end)
	end

	makeStick("MOVE", 0, 14, -104, Color3.fromRGB(150, 150, 170), function(v) moveStick = v end)
	makeStick("LEFT HAND", 0, 114, -104, Color3.fromRGB(255, 110, 180), function(v) leftStick = v end)
	makeStick("RIGHT HAND", 1, -102, -104, Color3.fromRGB(0, 200, 255), function(v) rightStick = v end)
	makeRoll(0, 114, -144, Color3.fromRGB(255, 110, 180), function(v) leftRollVal = v end)
	makeRoll(1, -102, -144, Color3.fromRGB(0, 200, 255), function(v) rightRollVal = v end)
end)
]==]
payload = payload .. [==[
setBar("Loading VR [4/4]: Menu & Buttons...", 0.94)
local function makeBtn(txt, xo, yo, w, cb)
	local b = Instance.new("TextButton", gui)
	b.Size = UDim2.new(0, w or 76, 0, 24)
	b.Position = UDim2.new(0.5, xo, 0, yo)
	b.BackgroundColor3 = Color3.fromRGB(32, 32, 42)
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Font = Enum.Font.Code
	b.TextSize = 10
	b.Text = txt
	b.Active = true
	b.ZIndex = 15
	if cb then b.MouseButton1Click:Connect(cb) end
	return b
end

local upBtn = makeBtn("Up +", -164, 8, 74, function() verticalDir = (verticalDir == 1) and 0 or 1 end)
local dnBtn = makeBtn("Down -", -86, 8, 74, function() verticalDir = (verticalDir == -1) and 0 or -1 end)

local emotes = { L = {}, R = {} }
local function resetEmotes(side)
	for _, it in ipairs(emotes[side]) do
		it.btn.Text = it.lbl
		it.btn.BackgroundColor3 = Color3.fromRGB(32, 32, 42)
	end
end
local function clearEmote(side)
	if side == "L" then activeLEmote = nil; resetEmotes("L")
	else activeREmote = nil; resetEmotes("R") end
end

local function makeHoldTrig(txt, ax, px, py, cb)
	local b = Instance.new("TextButton", gui)
	b.Size = UDim2.new(0, 88, 0, 22)
	b.Position = UDim2.new(ax, px, 1, py)
	b.BackgroundColor3 = Color3.fromRGB(45, 45, 62)
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Font = Enum.Font.Code
	b.TextSize = 10
	b.Text = txt
	b.Active = true
	b.AutoButtonColor = false
	b.ZIndex = 15

	local isDown = false
	local function press()
		if isDown then return end
		isDown = true
		b.BackgroundColor3 = Color3.fromRGB(80, 145, 220)
		cb(true)
	end
	local function release()
		if not isDown then return end
		isDown = false
		b.BackgroundColor3 = Color3.fromRGB(45, 45, 62)
		cb(false)
	end

	b.MouseButton1Down:Connect(press)
	b.MouseButton1Up:Connect(release)
	b.InputBegan:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1 then press() end
	end)
	b.InputEnded:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1 then release() end
	end)
	return b
end

local function makeToggle(txt, cb)
	local b = Instance.new("TextButton", gui)
	b.Size = UDim2.new(0, 44, 0, 20)
	b.BackgroundColor3 = Color3.fromRGB(32, 32, 42)
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Font = Enum.Font.Code
	b.TextSize = 8
	b.Text = txt
	b.Active = true
	b.AutoButtonColor = false
	b.ZIndex = 15
	b.MouseButton1Click:Connect(function() cb(b) end)
	return b
end

local lPnBtn, lGrBtn, rPnBtn, rGrBtn

local function refreshHandToggleVisuals()
	if lPnBtn then
		lPnBtn.Text = lPinch and "L Pn:ON" or "L Pn:OFF"
		lPnBtn.BackgroundColor3 = lPinch and Color3.fromRGB(70, 120, 190) or Color3.fromRGB(32, 32, 42)
	end
	if lGrBtn then
		lGrBtn.Text = lGrab and "L Gr:ON" or "L Gr:OFF"
		lGrBtn.BackgroundColor3 = lGrab and Color3.fromRGB(70, 120, 190) or Color3.fromRGB(32, 32, 42)
	end
	if rPnBtn then
		rPnBtn.Text = rPinch and "R Pn:ON" or "R Pn:OFF"
		rPnBtn.BackgroundColor3 = rPinch and Color3.fromRGB(70, 120, 190) or Color3.fromRGB(32, 32, 42)
	end
	if rGrBtn then
		rGrBtn.Text = rGrab and "R Gr:ON" or "R Gr:OFF"
		rGrBtn.BackgroundColor3 = rGrab and Color3.fromRGB(70, 120, 190) or Color3.fromRGB(32, 32, 42)
	end
end

lPnBtn = makeToggle("L Pn:OFF", function()
	lPinch = not lPinch
	if lPinch then lGrab = false; clearEmote("L") end
	refreshHandToggleVisuals()
	syncHand("L")
end)

lGrBtn = makeToggle("L Gr:OFF", function()
	lGrab = not lGrab
	if lGrab then lPinch = false; clearEmote("L") end
	refreshHandToggleVisuals()
	syncHand("L")
end)

local lTrBtn = makeHoldTrig("L TRIGGER", 0, 114, -170, function(h) lTrig = h; syncHand("L") end)

rPnBtn = makeToggle("R Pn:OFF", function()
	rPinch = not rPinch
	if rPinch then rGrab = false; clearEmote("R") end
	refreshHandToggleVisuals()
	syncHand("R")
end)

rGrBtn = makeToggle("R Gr:OFF", function()
	rGrab = not rGrab
	if rGrab then rPinch = false; clearEmote("R") end
	refreshHandToggleVisuals()
	syncHand("R")
end)

local rTrBtn = makeHoldTrig("R TRIGGER", 1, -102, -170, function(h) rTrig = h; syncHand("R") end)

local function makeSideBtn(txt, ax, px, py)
	local b = Instance.new("TextButton", gui)
	b.Size = UDim2.new(0, 36, 0, 38)
	b.Position = UDim2.new(ax, px, 1, py)
	b.BackgroundColor3 = Color3.fromRGB(32, 32, 42)
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Font = Enum.Font.Code
	b.TextSize = 14
	b.Text = txt
	b.Active = true
	b.AutoButtonColor = false
	b.ZIndex = 15
	return b
end

local function clearSide(side)
	if side == "L" then lGrab, lPinch = false, false
	else rGrab, rPinch = false, false end
	refreshHandToggleVisuals()
end

local function bindEmote(btn, side, id, lbl)
	table.insert(emotes[side], { btn = btn, lbl = lbl })
	btn.MouseButton1Click:Connect(function()
		local isSameActive = ((side == "L") and (activeLEmote == id)) or ((side == "R") and (activeREmote == id))
		clearSide(side)
		resetEmotes(side)
		if isSameActive then
			if side == "L" then activeLEmote = nil else activeREmote = nil end
			setPose(side, 0, 0, 0)
		else
			if side == "L" then activeLEmote = id else activeREmote = id end
			btn.Text = lbl .. "*"
			btn.BackgroundColor3 = Color3.fromRGB(70, 120, 190)
		end
		syncHand(side)
	end)
end

local lThBtn = makeSideBtn("👍", 0, 206, -104)
local lPtBtn = makeSideBtn("☝️", 0, 206, -54)
local rThBtn = makeSideBtn("👍", 1, -142, -104)
local rPtBtn = makeSideBtn("☝️", 1, -142, -54)
bindEmote(lThBtn, "L", "thumb", "👍"); bindEmote(lPtBtn, "L", "point", "☝️")
bindEmote(rThBtn, "R", "thumb", "👍"); bindEmote(rPtBtn, "R", "point", "☝️")

local speeds = { { l = "Spd: Slow", v = 0.06 }, { l = "Spd: Normal", v = 0.12 }, { l = "Spd: Fast", v = 0.18 } }
local spIdx = 1
local spBtn = makeBtn(speeds[1].l, -8, 8, 82)
spBtn.MouseButton1Click:Connect(function()
	spIdx = (spIdx % #speeds) + 1
	cfgState.moveK = speeds[spIdx].v
	spBtn.Text = speeds[spIdx].l
end)

local closeBtn = Instance.new("TextButton", gui)
closeBtn.Name = "FakeVR_CloseNotice"
closeBtn.Size = UDim2.new(0, 126, 0, 24)
closeBtn.Position = UDim2.new(0.5, -63, 0, 40)
closeBtn.BackgroundColor3 = Color3.fromRGB(160, 35, 35)
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.Code
closeBtn.TextSize = 10
closeBtn.Text = "Close Notice [X]"
closeBtn.ZIndex = 50
closeBtn.Active = true
closeBtn.MouseButton1Click:Connect(function()
	for _, root in ipairs({ pg, workspace }) do
		for _, d in ipairs(root:GetDescendants()) do
			if d ~= closeBtn and not d:IsDescendantOf(gui) then
				local hit = false
				if (d:IsA("TextLabel") or d:IsA("TextButton")) and type(d.Text) == "string" then
					local low = string.lower(d.Text)
					if string.find(low, "open the settings", 1, true)
						or string.find(low, "show the bottom bar", 1, true)
						or string.find(low, "left wrist", 1, true)
						or string.find(low, "settings", 1, true) then hit = true end
				end
				if not hit and (d:IsA("Frame") or d:IsA("TextLabel") or d:IsA("TextButton")) then
					local bg = d.BackgroundColor3
					if bg and bg.G > 0.45 and bg.R < 0.45 then hit = true end
				end
				if hit then
					local cur, top = d, d
					while cur.Parent and cur.Parent ~= root and cur.Parent ~= game do
						cur = cur.Parent
						if cur:IsA("ScreenGui") or cur:IsA("BillboardGui") or cur:IsA("SurfaceGui") then
							top = cur
							break
						elseif cur:IsA("GuiObject") then
							top = cur
						end
					end
					if top:IsA("ScreenGui") or top:IsA("BillboardGui") or top:IsA("SurfaceGui") then
						top.Enabled = false
					elseif top:IsA("GuiObject") then
						top.Visible = false
					end
				end
			end
		end
	end
	closeBtn:Destroy()
end)

local cfg = Instance.new("Frame", gui)
cfg.Size = UDim2.new(0, 224, 0, 192)
cfg.Position = UDim2.new(0.5, -112, 0, 68)
cfg.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
cfg.BackgroundTransparency = 0.12
cfg.Visible = false
cfg.Active = true
cfg.ZIndex = 40

local cfgT = Instance.new("TextLabel", cfg)
cfgT.Size = UDim2.new(1, -28, 0, 20)
cfgT.Position = UDim2.new(0, 6, 0, 2)
cfgT.BackgroundTransparency = 1
cfgT.Text = "VR CONFIG"
cfgT.TextColor3 = Color3.fromRGB(160, 235, 255)
cfgT.Font = Enum.Font.Code
cfgT.TextSize = 10
cfgT.TextXAlignment = Enum.TextXAlignment.Left
cfgT.ZIndex = 41

local cfgX = Instance.new("TextButton", cfg)
cfgX.Size = UDim2.new(0, 20, 0, 18)
cfgX.Position = UDim2.new(1, -24, 0, 3)
cfgX.BackgroundColor3 = Color3.fromRGB(130, 35, 35)
cfgX.TextColor3 = Color3.fromRGB(255, 255, 255)
cfgX.Font = Enum.Font.Code
cfgX.TextSize = 10
cfgX.Text = "X"
cfgX.ZIndex = 41
cfgX.MouseButton1Click:Connect(function() cfg.Visible = false end)

local scroll = Instance.new("ScrollingFrame", cfg)
scroll.Size = UDim2.new(1, -8, 1, -26)
scroll.Position = UDim2.new(0, 4, 0, 24)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 5
scroll.ScrollingDirection = Enum.ScrollingDirection.Y
scroll.CanvasSize = UDim2.new(0, 0, 0, 344)
scroll.Active = true
scroll.ZIndex = 41

do
	local dragTouch, lastY = nil, nil
	local dragSens = 0.55
	local function isControl(obj)
		while obj and obj ~= scroll do
			if obj:IsA("TextButton") or obj:IsA("ImageButton") then return true end
			obj = obj.Parent
		end
		return false
	end
	scroll.InputBegan:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.Touch and not dragTouch then
			local hitBtn = false
			for _, gObj in ipairs(pg:GetGuiObjectsAtPosition(io.Position.X, io.Position.Y)) do
				if isControl(gObj) then hitBtn = true; break end
			end
			if not hitBtn then
				dragTouch = io
				lastY = io.Position.Y
			end
		end
	end)
	UIS.InputChanged:Connect(function(io)
		if dragTouch and io == dragTouch and io.UserInputType == Enum.UserInputType.Touch and lastY then
			local dy = (io.Position.Y - lastY) * dragSens
			lastY = io.Position.Y
			local maxY = math.max(0, scroll.CanvasSize.Y.Offset - scroll.AbsoluteSize.Y)
			scroll.CanvasPosition = Vector2.new(0, math.clamp(scroll.CanvasPosition.Y - dy, 0, maxY))
		end
	end)
	UIS.InputEnded:Connect(function(io)
		if io == dragTouch then dragTouch = nil; lastY = nil end
	end)
end

local function applyMode()
	if classicLayout then
		lPnBtn.Position = UDim2.new(0.5, -164, 0, 36)
		lGrBtn.Position = UDim2.new(0.5, -116, 0, 36)
		rPnBtn.Position = UDim2.new(0.5, 72,   0, 36)
		rGrBtn.Position = UDim2.new(0.5, 120,  0, 36)
	else
		lPnBtn.Position = swapLR and UDim2.new(1, -102, 1, -191) or UDim2.new(0, 114, 1, -191)
		lGrBtn.Position = swapLR and UDim2.new(1, -56,  1, -191) or UDim2.new(0, 160, 1, -191)
		rPnBtn.Position = swapLR and UDim2.new(0, 114,  1, -191) or UDim2.new(1, -102, 1, -191)
		rGrBtn.Position = swapLR and UDim2.new(0, 160,  1, -191) or UDim2.new(1, -56,  1, -191)
	end
	lTrBtn.Position = UDim2.new(0, 114, 1, -170); rTrBtn.Position = UDim2.new(1, -102, 1, -170)
	lThBtn.Position = UDim2.new(0, 206, 1, -104); lPtBtn.Position = UDim2.new(0, 206, 1, -54)
	rThBtn.Position = UDim2.new(1, -142, 1, -104); rPtBtn.Position = UDim2.new(1, -142, 1, -54)
	refreshHandToggleVisuals()
end

local function addCategory(y, title)
	local h = Instance.new("TextLabel", scroll)
	h.Size = UDim2.new(1, -12, 0, 16)
	h.Position = UDim2.new(0, 2, 0, y)
	h.BackgroundColor3 = Color3.fromRGB(30, 36, 52)
	h.BackgroundTransparency = 0.25
	h.BorderSizePixel = 0
	h.Text = " " .. title
	h.TextColor3 = Color3.fromRGB(145, 220, 255)
	h.Font = Enum.Font.Code
	h.TextSize = 9
	h.TextXAlignment = Enum.TextXAlignment.Left
	h.ZIndex = 42
end

local function addRow(y, lblTxt, decFn, incFn, valFn)
	local l = Instance.new("TextLabel", scroll)
	l.Size = UDim2.new(0, 128, 0, 22)
	l.Position = UDim2.new(0, 2, 0, y)
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.fromRGB(240, 240, 245)
	l.Font = Enum.Font.Code
	l.TextSize = 9
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.ZIndex = 42

	local bm = Instance.new("TextButton", scroll)
	bm.Size = UDim2.new(0, 30, 0, 20)
	bm.Position = UDim2.new(1, -74, 0, y + 1)
	bm.BackgroundColor3 = Color3.fromRGB(42, 44, 58)
	bm.TextColor3 = Color3.fromRGB(255, 255, 255)
	bm.Font = Enum.Font.Code
	bm.TextSize = 11
	bm.Text = "-"
	bm.ZIndex = 42

	local bp = Instance.new("TextButton", scroll)
	bp.Size = UDim2.new(0, 30, 0, 20)
	bp.Position = UDim2.new(1, -40, 0, y + 1)
	bp.BackgroundColor3 = Color3.fromRGB(42, 44, 58)
	bp.TextColor3 = Color3.fromRGB(255, 255, 255)
	bp.Font = Enum.Font.Code
	bp.TextSize = 11
	bp.Text = "+"
	bp.ZIndex = 42

	local function ref() l.Text = lblTxt .. ": " .. tostring(valFn()) end
	ref()
	bm.MouseButton1Click:Connect(function() decFn(); ref() end)
	bp.MouseButton1Click:Connect(function() incFn(); ref() end)
end

local function addMenuOpt(y, txt, bgCol, cb)
	local b = Instance.new("TextButton", scroll)
	b.Size = UDim2.new(1, -12, 0, 20)
	b.Position = UDim2.new(0, 2, 0, y)
	b.BackgroundColor3 = bgCol or Color3.fromRGB(52, 58, 82)
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Font = Enum.Font.Code
	b.TextSize = 9
	b.Text = txt
	b.ZIndex = 42
	b.MouseButton1Click:Connect(function() cb(b) end)
	return b
end

addCategory(2, "[ HANDS ]")
addRow(20, "Hand Reach",
	function() cfgState.reach = math.clamp(tonumber(string.format("%.2f", cfgState.reach - 0.10)), 0.15, 2.50) end,
	function() cfgState.reach = math.clamp(tonumber(string.format("%.2f", cfgState.reach + 0.10)), 0.15, 2.50) end,
	function() return string.format("%.2f", cfgState.reach) end)
addRow(44, "Hand Height",
	function() cfgState.height = math.clamp(tonumber(string.format("%.2f", cfgState.height - 0.08)), -1.00, 0.80) end,
	function() cfgState.height = math.clamp(tonumber(string.format("%.2f", cfgState.height + 0.08)), -1.00, 0.80) end,
	function() return string.format("%.2f", cfgState.height) end)
addMenuOpt(68, "Layout: Default", Color3.fromRGB(52, 58, 82), function(b)
	classicLayout = not classicLayout
	b.Text = classicLayout and "Layout: Classic" or "Layout: Default"
	b.BackgroundColor3 = classicLayout and Color3.fromRGB(70, 120, 190) or Color3.fromRGB(52, 58, 82)
	applyMode()
end)
addMenuOpt(90, "Swap L/R Grab/Pinch: OFF", Color3.fromRGB(52, 58, 82), function(b)
	swapLR = not swapLR
	b.Text = swapLR and "Swap L/R Grab/Pinch: ON" or "Swap L/R Grab/Pinch: OFF"
	b.BackgroundColor3 = swapLR and Color3.fromRGB(70, 120, 190) or Color3.fromRGB(52, 58, 82)
	applyMode()
end)

addCategory(116, "[ AIM LINE & DOT ]")
addMenuOpt(134, "Aim Line: ON", Color3.fromRGB(52, 95, 72), function(b)
	aimEnabled = not aimEnabled
	b.Text = aimEnabled and "Aim Line: ON" or "Aim Line: OFF"
	b.BackgroundColor3 = aimEnabled and Color3.fromRGB(52, 95, 72) or Color3.fromRGB(95, 45, 45)
end)
if showFollowOptionInMenu then
	addMenuOpt(156, "Follow VR Hand: ON", Color3.fromRGB(52, 95, 72), function(b)
		followVRHand = not followVRHand
		b.Text = followVRHand and "Follow VR Hand: ON" or "Follow VR Hand: OFF"
		b.BackgroundColor3 = followVRHand and Color3.fromRGB(52, 95, 72) or Color3.fromRGB(95, 45, 45)
	end)
end
addRow(156, "Aim Size",
	function() cfgState.aimThickness = math.clamp(tonumber(string.format("%.2f", cfgState.aimThickness - 0.08)), 0.02, 2.00) end,
	function() cfgState.aimThickness = math.clamp(tonumber(string.format("%.2f", cfgState.aimThickness + 0.08)), 0.02, 2.00) end,
	function() return string.format("%.2f", cfgState.aimThickness) end)
addRow(180, "Dot Size",
	function() cfgState.dotSize = math.clamp(tonumber(string.format("%.2f", cfgState.dotSize - 0.08)), 0.04, 2.00) end,
	function() cfgState.dotSize = math.clamp(tonumber(string.format("%.2f", cfgState.dotSize + 0.08)), 0.04, 2.00) end,
	function() return string.format("%.2f", cfgState.dotSize) end)
addMenuOpt(204, "Aim Color: " .. aimColors[aimColorIdx].name, Color3.fromRGB(52, 58, 82), function(b)
	aimColorIdx = (aimColorIdx % #aimColors) + 1
	b.Text = "Aim Color: " .. aimColors[aimColorIdx].name
end)
addMenuOpt(226, "Dot Color: " .. aimColors[dotColorIdx].name, Color3.fromRGB(52, 58, 82), function(b)
	dotColorIdx = (dotColorIdx % #aimColors) + 1
	b.Text = "Dot Color: " .. aimColors[dotColorIdx].name
end)
addMenuOpt(248, "Aim Hand: Right", Color3.fromRGB(52, 58, 82), function(b)
	aimLeftDefault = not aimLeftDefault
	b.Text = aimLeftDefault and "Aim Hand: Left" or "Aim Hand: Right"
	b.BackgroundColor3 = aimLeftDefault and Color3.fromRGB(70, 120, 190) or Color3.fromRGB(52, 58, 82)
end)

addCategory(274, "[ CONTROLS ]")
addRow(292, "Move Speed",
	function() cfgState.moveK = math.clamp(tonumber(string.format("%.2f", cfgState.moveK - 0.04)), 0.02, 0.40) end,
	function() cfgState.moveK = math.clamp(tonumber(string.format("%.2f", cfgState.moveK + 0.04)), 0.02, 0.40) end,
	function() return string.format("%.2f", cfgState.moveK) end)

applyMode()
makeBtn("VR Config", 78, 8, 86, function() cfg.Visible = not cfg.Visible end)

setBar("Done! Enjoy the Fake VR!", 1, Color3.fromRGB(25, 105, 55))
task.delay(3.5, function()
	pcall(function()
		local g = pg and pg:FindFirstChild("FakeVR_Bar")
		if g then g:Destroy() end
	end)
end)
]==]

local queueTeleport = queue_on_teleport or (syn and syn.queue_on_teleport)
if not queueTeleport then return end
queueTeleport(payload)
TeleportService:Teleport(game.PlaceId, Players.LocalPlayer)

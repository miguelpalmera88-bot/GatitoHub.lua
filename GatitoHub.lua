-- ============================================================
--  GATITO HUB - CANDY + ENVY EDITION (ANTI RAGDOLL CORRIGIDO)
-- ============================================================
repeat task.wait() until game and game:IsLoaded()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")

local LP = Players.LocalPlayer or Players.PlayerAdded:Wait()
local env = (type(getgenv) == "function" and getgenv()) or _G
local getconnections = getconnections or get_signal_cons or getconnects or (syn and syn.get_signal_cons)

if type(env.__GatitoCandyEnvyCleanup) == "function" then
	pcall(env.__GatitoCandyEnvyCleanup)
end

for _, name in ipairs({ "GatitoHub", "GatitoHubMobileButtons", "GatitoStealProgress" }) do
	pcall(function()
		local g = CoreGui:FindFirstChild(name)
		if g then g:Destroy() end
	end)
	pcall(function()
		if gethui then
			local hg = gethui():FindFirstChild(name)
			if hg then hg:Destroy() end
		end
	end)
	local pg = LP:FindFirstChild("PlayerGui")
	if pg then
		pcall(function()
			local g = pg:FindFirstChild(name)
			if g then g:Destroy() end
		end)
	end
end

local GATITO_COLORS = {
	BG = Color3.fromRGB(0, 0, 0),
	PANEL = Color3.fromRGB(0, 0, 0),
	CARD = Color3.fromRGB(9, 9, 12),
	ACCENT = Color3.fromRGB(255, 92, 181),
	ICE = Color3.fromRGB(0, 180, 255),
	TEXT = Color3.fromRGB(240, 240, 240),
	SECONDARY = Color3.fromRGB(170, 170, 170),
	STROKE = Color3.fromRGB(24, 28, 36),
	INPUT = Color3.fromRGB(255, 92, 181),
	OFF = Color3.fromRGB(32, 32, 38),
}

local GATITO_BRAND = "Gatito Hub"
local GATITO_SUB = "Candy + Envy Edition"

local IsMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled
local GUI_W, GUI_H = IsMobile and 248 or 360, IsMobile and 360 or 462
local HDR_H = IsMobile and 52 or 58
local PAD = IsMobile and 8 or 10
local PROGRESS_H = 30
local PAGE_TOP = HDR_H + (IsMobile and 10 or 12)
local PAGE_BOTTOM = PAGE_TOP + (IsMobile and 8 or 10)
local ROW_H = IsMobile and 28 or 31
local SECTION_H = IsMobile and 16 or 18

-- ============================================================
--  ESTADOS E CONFIGURAÇÕES
-- ============================================================
NS = 60
CS = 30
LAGGER_SPEED = 15
LAGGER_CARRY_SPEED = 24.5

speedMode = false
laggerToggled = false
laggerPhase = 0 -- 0 = off, 1 = lagger, 2 = lagger carry

autoBatEnabled = false
autoSwingEnabled = true
hittingCooldown = false
batCounterEnabled = false
batCounterDebounce = false
medusaCounterEnabled = false
medusaLastUsed = 0
medusaDebounce = false

autoLeftEnabled = false
autoRightEnabled = false
alPhase, arPhase = 1, 1
alConn, arConn = nil, nil

antiRagdollEnabled = false
unwalkEnabled = false
unwalkSavedAnimate = nil
infJumpEnabled = false
autoTPEnabled = false
autoTPHeight = 20
dropActive = false

stretchRezEnabled = false
antiLagEnabled = false
uiLocked = false
_anyKeyListening = false

lastMoveDir = Vector3.zero
MOVE_KEYS = {
	[Enum.KeyCode.W] = true, [Enum.KeyCode.A] = true, [Enum.KeyCode.S] = true, [Enum.KeyCode.D] = true,
	[Enum.KeyCode.Up] = true, [Enum.KeyCode.Left] = true, [Enum.KeyCode.Down] = true, [Enum.KeyCode.Right] = true,
}

local Conns = {}
local function track(c)
	if c then table.insert(Conns, c) end
	return c
end

local function getChar()
	return LP.Character
end

local function getHum()
	local c = getChar()
	return c and c:FindFirstChildOfClass("Humanoid")
end

local function getHRP()
	local c = getChar()
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function isRagdollState(hum)
	if not hum then return false end
	local st = hum:GetState()
	return hum.PlatformStand
		or st == Enum.HumanoidStateType.Physics
		or st == Enum.HumanoidStateType.Ragdoll
		or st == Enum.HumanoidStateType.FallingDown
end

local modeValLbl, aimbotKeyBtn, autoLeftToggle, autoRightToggle
local setAutoBatVisual, setAutoTPVisual, setUnwalkVisual, setAntiRagVisual, setInfJumpVisual

local function refreshModeLabel()
	if not modeValLbl then return end
	if laggerToggled then
		modeValLbl.Text = (laggerPhase == 2 or speedMode) and "Lagger Carry" or "Lagger"
	elseif speedMode then
		modeValLbl.Text = "Carry"
	else
		modeValLbl.Text = "Normal"
	end
end

function getActiveMoveSpeed()
	if laggerToggled then
		return (laggerPhase == 2 or speedMode) and LAGGER_CARRY_SPEED or LAGGER_SPEED
	elseif speedMode then
		return CS
	end
	return NS
end

-- ============================================================
--  MOVEMENT: AUTO LEFT & AUTO RIGHT
-- ============================================================
local AP_L1, AP_L2 = Vector3.new(-476.47, -6.28, 92.73), Vector3.new(-483.12, -4.95, 94.81)
local AP_R1, AP_R2 = Vector3.new(-476.16, -6.52, 25.62), Vector3.new(-483.06, -5.03, 25.48)

function stopAutoLeft()
	if alConn then alConn:Disconnect(); alConn = nil end
	alPhase = 1
	local hum = getHum()
	if hum then pcall(function() hum:Move(Vector3.zero, false) end) end
end

function stopAutoRight()
	if arConn then arConn:Disconnect(); arConn = nil end
	arPhase = 1
	local hum = getHum()
	if hum then pcall(function() hum:Move(Vector3.zero, false) end) end
end

function startAutoLeft()
	stopAutoLeft()
	if autoRightEnabled then
		autoRightEnabled = false
		if autoRightToggle then autoRightToggle(false) end
		stopAutoRight()
	end
	alPhase = 1
	alConn = RunService.Heartbeat:Connect(function()
		if not autoLeftEnabled then return end
		local hrp = getHRP()
		local hum = getHum()
		if not hrp or not hum or isRagdollState(hum) then
			if hum then hum:Move(Vector3.zero, false) end
			return
		end
		local spd = NS
		local tgt = alPhase == 1 and AP_L1 or AP_L2
		local flatTgt = Vector3.new(tgt.X, hrp.Position.Y, tgt.Z)
		if (flatTgt - hrp.Position).Magnitude < 1 then
			if alPhase == 1 then
				alPhase = 2
			else
				hum:Move(Vector3.zero, false)
				hrp.AssemblyLinearVelocity = Vector3.zero
				autoLeftEnabled = false
				alPhase = 1
				if autoLeftToggle then autoLeftToggle(false) end
				stopAutoLeft()
				return
			end
		end
		local dir = tgt - hrp.Position
		if dir.Magnitude > 0.01 then
			local mv = Vector3.new(dir.X, 0, dir.Z).Unit
			hum:Move(mv, false)
			hrp.AssemblyLinearVelocity = Vector3.new(mv.X * spd, hrp.AssemblyLinearVelocity.Y, mv.Z * spd)
		end
	end)
end

function startAutoRight()
	stopAutoRight()
	if autoLeftEnabled then
		autoLeftEnabled = false
		if autoLeftToggle then autoLeftToggle(false) end
		stopAutoLeft()
	end
	arPhase = 1
	arConn = RunService.Heartbeat:Connect(function()
		if not autoRightEnabled then return end
		local hrp = getHRP()
		local hum = getHum()
		if not hrp or not hum or isRagdollState(hum) then
			if hum then hum:Move(Vector3.zero, false) end
			return
		end
		local spd = NS
		local tgt = arPhase == 1 and AP_R1 or AP_R2
		local flatTgt = Vector3.new(tgt.X, hrp.Position.Y, tgt.Z)
		if (flatTgt - hrp.Position).Magnitude < 1 then
			if arPhase == 1 then
				arPhase = 2
			else
				hum:Move(Vector3.zero, false)
				hrp.AssemblyLinearVelocity = Vector3.zero
				autoRightEnabled = false
				arPhase = 1
				if autoRightToggle then autoRightToggle(false) end
				stopAutoRight()
				return
			end
		end
		local dir = tgt - hrp.Position
		if dir.Magnitude > 0.01 then
			local mv = Vector3.new(dir.X, 0, dir.Z).Unit
			hum:Move(mv, false)
			hrp.AssemblyLinearVelocity = Vector3.new(mv.X * spd, hrp.AssemblyLinearVelocity.Y, mv.Z * spd)
		end
	end)
end

local DROP_ASCEND_DURATION = 0.2
local DROP_ASCEND_SPEED = 150

function runDrop()
	if dropActive then return end
	local char = getChar()
	local root = getHRP()
	if not char or not root then return end
	dropActive = true
	task.spawn(function()
		local t0 = tick()
		while tick() - t0 < DROP_ASCEND_DURATION and dropActive do
			root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, DROP_ASCEND_SPEED, root.AssemblyLinearVelocity.Z)
			RunService.Heartbeat:Wait()
		end
		local rp = RaycastParams.new()
		rp.FilterDescendantsInstances = { char }
		rp.FilterType = Enum.RaycastFilterType.Exclude
		local res = workspace:Raycast(root.Position, Vector3.new(0, -2000, 0), rp)
		if res then
			local hum = getHum()
			local off = (hum and hum.HipHeight or 2) + (root.Size.Y / 2)
			root.CFrame = CFrame.new(root.Position.X, res.Position.Y + off, root.Position.Z)
			root.AssemblyLinearVelocity = Vector3.zero
		else
			root.CFrame = CFrame.new(root.Position.X, -7.00, root.Position.Z) * CFrame.Angles(0, select(2, root.CFrame:ToEulerAnglesYXZ()), 0)
			root.AssemblyLinearVelocity = Vector3.zero
		end
		dropActive = false
	end)
end

function doAutoTPDown(force)
	local char = getChar()
	local hrp = getHRP()
	local hum = getHum()
	if not char or not hrp or not hum then return end
	if not force then
		if hum.FloorMaterial ~= Enum.Material.Air then return end
		if not (hrp.Position.Y >= autoTPHeight) then return end
	end
	local rp = RaycastParams.new()
	rp.FilterDescendantsInstances = { char }
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local res = workspace:Raycast(hrp.Position, Vector3.new(0, -2000, 0), rp)
	local off = (hum.HipHeight or 2) + (hrp.Size.Y / 2)
	local targetY = res and (res.Position.Y + off) or -7.00
	hrp.CFrame = CFrame.new(hrp.Position.X, targetY, hrp.Position.Z) * CFrame.Angles(0, select(2, hrp.CFrame:ToEulerAnglesYXZ()), 0)
	hrp.AssemblyLinearVelocity = Vector3.zero
end

task.spawn(function()
	while task.wait(0.1) do
		if autoTPEnabled then
			pcall(function() doAutoTPDown(false) end)
		end
	end
end)

function runTPFloor()
	pcall(function() doAutoTPDown(true) end)
end

function startUnwalk()
	local c = getChar()
	if not c then return end
	local hum = getHum()
	if hum then
		for _, tr in ipairs(hum:GetPlayingAnimationTracks()) do
			pcall(function() tr:Stop() end)
		end
	end
	local anim = c:FindFirstChild("Animate")
	if anim and not unwalkSavedAnimate then
		unwalkSavedAnimate = anim:Clone()
		anim:Destroy()
	end
end

function stopUnwalk()
	local c = getChar()
	if c and unwalkSavedAnimate and not c:FindFirstChild("Animate") then
		unwalkSavedAnimate:Clone().Parent = c
		unwalkSavedAnimate = nil
	end
end

-- ============================================================
--  BAT AIMBOT, BAT COUNTER & MEDUSA COUNTER
-- ============================================================
local aimbotConn = nil

function findBat()
	local char = getChar()
	if char then
		for _, tool in ipairs(char:GetChildren()) do
			if tool:IsA("Tool") and (tool.Name:lower():find("bat") or tool.Name:lower():find("slap")) then
				return tool
			end
		end
	end
	local bp = LP:FindFirstChild("Backpack")
	if bp then
		for _, tool in ipairs(bp:GetChildren()) do
			if tool:IsA("Tool") and (tool.Name:lower():find("bat") or tool.Name:lower():find("slap")) then
				return tool
			end
		end
	end
	return nil
end

function getClosestTarget()
	local root = getHRP()
	if not root then return nil end
	local closest, minDist = nil, math.huge
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LP and plr.Character then
			local tRoot = plr.Character:FindFirstChild("HumanoidRootPart")
			local hum = plr.Character:FindFirstChildOfClass("Humanoid")
			if tRoot and hum and hum.Health > 0 then
				local dist = (tRoot.Position - root.Position).Magnitude
				if dist < minDist then minDist = dist; closest = tRoot end
			end
		end
	end
	return closest
end

function swingCurrentBat()
	if not autoSwingEnabled or hittingCooldown then return end
	local char = getChar()
	local bat = findBat()
	if char and bat and bat.Parent == char and bat:IsA("Tool") then
		hittingCooldown = true
		pcall(function()
			local remote = bat:FindFirstChildOfClass("RemoteEvent")
			if remote then remote:FireServer() else bat:Activate() end
		end)
		task.delay(0.08, function() hittingCooldown = false end)
	end
end

function stopBatAimbot()
	if aimbotConn then aimbotConn:Disconnect(); aimbotConn = nil end
	autoBatEnabled = false
	if setAutoBatVisual then setAutoBatVisual(false) end
	if aimbotKeyBtn then aimbotKeyBtn.BackgroundColor3 = GATITO_COLORS.INPUT end
	local root = getHRP()
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end
	local hum = getHum()
	if hum then hum.AutoRotate = true end
end

function startBatAimbot()
	stopBatAimbot()
	autoBatEnabled = true
	if setAutoBatVisual then setAutoBatVisual(true) end
	if aimbotKeyBtn then aimbotKeyBtn.BackgroundColor3 = GATITO_COLORS.ICE end
	if autoLeftEnabled then autoLeftEnabled = false; if autoLeftToggle then autoLeftToggle(false) end; stopAutoLeft() end
	if autoRightEnabled then autoRightEnabled = false; if autoRightToggle then autoRightToggle(false) end; stopAutoRight() end

	local hum0 = getHum()
	if hum0 then hum0.AutoRotate = false end

	aimbotConn = RunService.RenderStepped:Connect(function()
		if not autoBatEnabled then return end
		local char = getChar()
		local root = getHRP()
		local hum = getHum()
		if not char or not root or not hum then return end

		if not char:FindFirstChildOfClass("Tool") then
			local bat = findBat()
			if bat then pcall(function() hum:EquipTool(bat) end) end
		end

		local target = getClosestTarget()
		if not target then swingCurrentBat(); return end

		local targetVel = target.AssemblyLinearVelocity
		local myPos = root.Position
		local targetPos = target.Position
		local predictPos = targetPos + targetVel * 0.14 + target.CFrame.LookVector * 0.3
		local direction = predictPos - myPos
		local flatDir = Vector3.new(direction.X, 0, direction.Z).Unit
		local chaseSpeed = 58
		local desiredHeight = targetPos.Y + 3.7
		local yVel = (desiredHeight - myPos.Y) * 19.5 + targetVel.Y * 0.8
		if hum.FloorMaterial ~= Enum.Material.Air then yVel = math.max(yVel, 13) end
		yVel = math.clamp(yVel, -70, 110)

		root.AssemblyLinearVelocity = root.AssemblyLinearVelocity:Lerp(Vector3.new(flatDir.X * chaseSpeed, yVel, flatDir.Z * chaseSpeed), 0.8)

		local predictedPos = targetPos + targetVel * math.clamp(targetVel.Magnitude / 150, 0.05, 0.2)
		local toPredict = predictedPos - myPos
		if toPredict.Magnitude > 0.1 then
			local goalCF = CFrame.lookAt(myPos, predictedPos)
			local diffCF = root.CFrame:Inverse() * goalCF
			local rx, ry, rz = diffCF:ToEulerAnglesXYZ()
			root.AssemblyAngularVelocity = root.CFrame:VectorToWorldSpace(Vector3.new(
				math.clamp(rx, -2.5, 2.5) * 42,
				math.clamp(ry, -2.5, 2.5) * 42,
				math.clamp(rz, -2.5, 2.5) * 42
			))
		end
		swingCurrentBat()
	end)
end

track(RunService.Heartbeat:Connect(function()
	if not batCounterEnabled or batCounterDebounce then return end
	local char = getChar()
	local hum = getHum()
	if not char or not hum or not isRagdollState(hum) then return end
	local bat = findBat()
	if bat then
		batCounterDebounce = true
		task.spawn(function()
			if bat.Parent ~= char then pcall(function() hum:EquipTool(bat) end); task.wait(0.05) end
			pcall(function() bat:Activate() end)
			task.wait(0.15)
			pcall(function() bat:Activate() end)
			task.wait(0.4)
			batCounterDebounce = false
		end)
	end
end))

function findMedusa()
	local c = getChar()
	if c then
		for _, t in ipairs(c:GetChildren()) do
			if t:IsA("Tool") then
				local n = t.Name:lower()
				if n:find("medusa") or n:find("head") or n:find("stone") then return t end
			end
		end
	end
	local bp = LP:FindFirstChild("Backpack")
	if bp then
		for _, t in ipairs(bp:GetChildren()) do
			if t:IsA("Tool") then
				local n = t.Name:lower()
				if n:find("medusa") or n:find("head") or n:find("stone") then return t end
			end
		end
	end
	return nil
end

function hookMedusaPart(part)
	if not part:IsA("BasePart") then return end
	track(part:GetPropertyChangedSignal("Anchored"):Connect(function()
		if medusaCounterEnabled and not medusaDebounce and part.Anchored and part.Transparency == 1 and (tick() - medusaLastUsed) >= 25 then
			medusaDebounce = true
			local c = getChar()
			local med = findMedusa()
			if c and med then
				if med.Parent ~= c then
					local hum = getHum()
					if hum then pcall(function() hum:EquipTool(med) end); task.wait(0.05) end
				end
				pcall(function() med:Activate() end)
				medusaLastUsed = tick()
			end
			medusaDebounce = false
		end
	end))
end

function setupMedusa(char)
	if not char then return end
	for _, part in ipairs(char:GetDescendants()) do hookMedusaPart(part) end
	track(char.DescendantAdded:Connect(hookMedusaPart))
end

if LP.Character then setupMedusa(LP.Character) end
track(LP.CharacterAdded:Connect(function(char)
	setupMedusa(char)
	if unwalkEnabled then task.wait(0.3); startUnwalk() end
end))

-- ============================================================
--  JUMP, VELOCIDADE (COM ANTI RAGDOLL ANDANDO) & VISUALS
-- ============================================================
track(UIS.JumpRequest:Connect(function()
	if not infJumpEnabled then return end
	local root = getHRP()
	if root then
		root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, 50, root.AssemblyLinearVelocity.Z)
	end
end))

track(RunService.RenderStepped:Connect(function()
	local hum = getHum()
	local hrp = getHRP()
	if not hum or not hrp then return end

	local ragdolled = isRagdollState(hum)
	if antiRagdollEnabled and ragdolled then
		hum.PlatformStand = false
		pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
		hrp.AssemblyAngularVelocity = Vector3.zero
	end

	if not autoBatEnabled and not autoLeftEnabled and not autoRightEnabled then
		local md = hum.MoveDirection
		local spd = getActiveMoveSpeed()
		local moveVec = Vector3.zero

		if md.Magnitude > 0.01 then
			moveVec = Vector3.new(md.X, 0, md.Z).Unit
			lastMoveDir = moveVec
		elseif antiRagdollEnabled and ragdolled and lastMoveDir.Magnitude > 0.01 then
			local anyHeld = false
			for key in pairs(MOVE_KEYS) do
				if UIS:IsKeyDown(key) then anyHeld = true; break end
			end
			if anyHeld or UIS.TouchEnabled then
				moveVec = lastMoveDir
			end
		end

		if moveVec.Magnitude > 0.01 then
			if antiRagdollEnabled and ragdolled then
				pcall(function() hum:Move(moveVec, false) end)
			end
			hrp.AssemblyLinearVelocity = Vector3.new(moveVec.X * spd, hrp.AssemblyLinearVelocity.Y, moveVec.Z * spd)
		elseif antiRagdollEnabled and ragdolled then
			hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0)
		end
	end
end))

function enableStretchRez()
	stretchRezEnabled = true
	pcall(function() workspace.CurrentCamera.FieldOfView = 107 end)
end

function disableStretchRez()
	stretchRezEnabled = false
	pcall(function() workspace.CurrentCamera.FieldOfView = 70 end)
end

function enableAntiLag()
	antiLagEnabled = true
	pcall(function()
		Lighting.GlobalShadows = false
		Lighting.FogEnd = 1e10
		Lighting.Brightness = 1
		for _, v in ipairs(workspace:GetDescendants()) do
			if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam") then
				v.Enabled = false
			elseif v:IsA("BasePart") then
				v.Material = Enum.Material.Plastic
				v.CastShadow = false
			end
		end
	end)
end

function disableAntiLag()
	antiLagEnabled = false
	pcall(function()
		Lighting.GlobalShadows = true
		Lighting.FogEnd = 100000
		Lighting.Brightness = 2
	end)
end

-- ============================================================
--  AUTO STEAL (CANDY + ENVY SYNC)
-- ============================================================
local plots = workspace:FindFirstChild("Plots")
local AnimalsData = {}
local syncRemotes = nil
local plotAnimalSync = { caches = {}, connections = {} }
local allAnimalsCache = {}
local PromptMemoryCache = {}
local InternalStealCache = {}
local stealConnection = nil
local StealState = { active = false, startTime = 0, phase = "idle", label = "", lastResult = "", lastResultTime = 0 }
local progressRadLbl, progressFill, progressPct = nil, nil, nil
local progressLastFill = 0

CONFIG_AUTO_STEAL = {
	AUTO_STEAL_ENABLED = false,
	HOLD_MIN = 1.3,
	HOLD_MAX = 2.6,
	ENTRY_DELAY = 0.3,
	COOLDOWN = 0.05,
	STEAL_RANGE = 9,
	PRIME_RANGE = 80,
}

function initializeAutoStealSync()
	if not plots then plots = workspace:FindFirstChild("Plots") end
	local ok = pcall(function()
		local Packages = ReplicatedStorage:FindFirstChild("Packages")
		local Datas = ReplicatedStorage:FindFirstChild("Datas")
		if Packages and Datas then
			local animMod = Datas:FindFirstChild("Animals")
			if animMod then AnimalsData = require(animMod) end
			local folder = Packages:FindFirstChild("Synchronizer")
			if folder then
				syncRemotes = {
					channelFolder = folder:FindFirstChild("Channel"),
					routeRemote = folder:FindFirstChild("CommunicationRoute"),
					requestData = folder:FindFirstChild("RequestData"),
				}
			end
		end
	end)
	return ok and syncRemotes ~= nil
end

function splitSyncPath(path)
	if typeof(path) == "table" then return path end
	local out = {}
	for part in string.gmatch(tostring(path), "[^%.]+") do
		table.insert(out, tonumber(part) or part)
	end
	return out
end

function resolveSyncPath(path, root)
	local current, parent, key = root, nil, nil
	for _, part in ipairs(splitSyncPath(path)) do
		parent = current
		key = part
		current = current and current[part] or nil
	end
	return current, parent, key
end

function applyPlotSyncDiff(channelName, packet)
	local cache = plotAnimalSync.caches[channelName]
	if typeof(cache) ~= "table" or typeof(packet) ~= "table" then return end
	local path, action, a, b = packet[1], packet[2], packet[3], packet[4]
	local current, parent, key = resolveSyncPath(path, cache)
	if action == "Changed" and parent ~= nil then
		parent[key] = a
	elseif action == "ArrayInsert" and current ~= nil then
		table.insert(current, b, a)
	elseif action == "ArrayRemoved" and current ~= nil then
		table.remove(current, b)
	elseif action == "DictionaryInsert" and current ~= nil then
		current[b] = a
	elseif action == "DictionaryRemoved" and current ~= nil then
		current[b] = nil
	end
end

function attachPlotChannel(remote)
	if not syncRemotes or plotAnimalSync.connections[remote] or not plots then return end
	local channelName = tostring(remote.Name)
	if not plots:FindFirstChild(channelName) then return end
	if plotAnimalSync.caches[channelName] == nil then
		if syncRemotes.requestData then
			local ok, data = pcall(function() return syncRemotes.requestData:InvokeServer(channelName) end)
			plotAnimalSync.caches[channelName] = (ok and typeof(data) == "table") and data or {}
		else
			plotAnimalSync.caches[channelName] = {}
		end
	end
	plotAnimalSync.connections[remote] = track(remote.OnClientEvent:Connect(function(queue)
		if typeof(queue) == "table" then
			for _, packet in ipairs(queue) do applyPlotSyncDiff(channelName, packet) end
		end
	end))
end

function startAutoStealSync()
	if not initializeAutoStealSync() then return false end
	if syncRemotes.channelFolder then
		for _, child in ipairs(syncRemotes.channelFolder:GetChildren()) do
			if child:IsA("RemoteEvent") then attachPlotChannel(child) end
		end
		track(syncRemotes.channelFolder.ChildAdded:Connect(function(child)
			if child:IsA("RemoteEvent") then attachPlotChannel(child) end
		end))
	end
	return true
end

function getPlotOwner(plot)
	local sign = plot:FindFirstChild("PlotSign")
	if sign then
		local yb = sign:FindFirstChild("YourBase")
		if yb and yb:IsA("BillboardGui") and yb.Enabled == true then
			return LP.DisplayName
		end
		local frame = sign:FindFirstChild("SurfaceGui") and sign.SurfaceGui:FindFirstChild("Frame")
		local label = frame and frame:FindFirstChild("TextLabel")
		if label and label.Text ~= "" and label.Text ~= "Empty Base" then
			return label.Text:gsub("'s [Bb]ase$", ""):gsub("\%s+$", "")
		end
	end
	return nil
end

function isMyBaseAnimal(animalData)
	if not animalData or not animalData.plot or not plots then return false end
	local plot = plots:FindFirstChild(animalData.plot)
	if not plot then return false end
	local owner = getPlotOwner(plot)
	return owner == LP.DisplayName or owner == LP.Name
end

function findProximityPromptForAnimal(animalData)
	if not animalData or not plots then return nil end
	local cached = PromptMemoryCache[animalData.uid]
	if cached and cached.Parent then return cached end
	local plot = plots:FindFirstChild(animalData.plot)
	local podiums = plot and plot:FindFirstChild("AnimalPodiums")
	local podium = podiums and podiums:FindFirstChild(animalData.slot)
	local base = podium and podium:FindFirstChild("Base")
	local spawn = base and base:FindFirstChild("Spawn")
	local attach = spawn and spawn:FindFirstChild("PromptAttachment")
	if attach then
		for _, p in ipairs(attach:GetChildren()) do
			if p:IsA("ProximityPrompt") then
				PromptMemoryCache[animalData.uid] = p
				return p
			end
		end
	end
	return nil
end

function getAnimalPosition(animalData)
	if not animalData or not plots then return nil end
	local plot = plots:FindFirstChild(animalData.plot)
	local podiums = plot and plot:FindFirstChild("AnimalPodiums")
	local podium = podiums and podiums:FindFirstChild(animalData.slot)
	return podium and podium:GetPivot().Position or nil
end

function distToAnimal(animalData)
	local hrp = getHRP()
	if not hrp then return math.huge end
	local pos = getAnimalPosition(animalData)
	if not pos then return math.huge end
	return (hrp.Position - pos).Magnitude
end

function pickClosest()
	local hrp = getHRP()
	if not hrp then return nil end
	local best, bestDist = nil, math.huge
	for _, animalData in ipairs(allAnimalsCache) do
		if isMyBaseAnimal(animalData) then continue end
		local pos = getAnimalPosition(animalData)
		if not pos then continue end
		local dist = (hrp.Position - pos).Magnitude
		if dist > CONFIG_AUTO_STEAL.PRIME_RANGE then continue end
		if dist < bestDist then bestDist = dist; best = animalData end
	end
	return best
end

function buildStealCallbacks(prompt)
	if InternalStealCache[prompt] then return end
	local data = { holdCallbacks = {}, triggerCallbacks = {}, ready = true }
	if getconnections then
		pcall(function()
			for _, conn in ipairs(getconnections(prompt.PromptButtonHoldBegan)) do
				if type(conn.Function) == "function" then table.insert(data.holdCallbacks, conn.Function) end
			end
			for _, conn in ipairs(getconnections(prompt.Triggered)) do
				if type(conn.Function) == "function" then table.insert(data.triggerCallbacks, conn.Function) end
			end
		end)
	end
	InternalStealCache[prompt] = data
end

function executeStealAsync(prompt, animalData)
	local data = InternalStealCache[prompt]
	if not data or not data.ready then return false end
	data.ready = false
	local label = (animalData and animalData.name) or "Animal"
	StealState.active = true
	StealState.startTime = tick()
	StealState.phase = "holding"
	StealState.label = label
	task.spawn(function()
		pcall(function()
			for _, fn in ipairs(data.holdCallbacks) do task.spawn(fn) end
			if #data.holdCallbacks == 0 and prompt.InputHoldBegin then prompt:InputHoldBegin() end
		end)
		task.wait(CONFIG_AUTO_STEAL.HOLD_MIN)
		StealState.phase = "waitingRange"
		local alreadyInRange = animalData and (distToAnimal(animalData) <= CONFIG_AUTO_STEAL.STEAL_RANGE) or true
		local fired = false
		while true do
			local elapsed = tick() - StealState.startTime
			if elapsed > CONFIG_AUTO_STEAL.HOLD_MAX or not prompt.Parent then break end
			if not animalData or distToAnimal(animalData) <= CONFIG_AUTO_STEAL.STEAL_RANGE then
				if not alreadyInRange then task.wait(CONFIG_AUTO_STEAL.ENTRY_DELAY) end
				pcall(function()
					for _, fn in ipairs(data.triggerCallbacks) do task.spawn(fn) end
					if #data.triggerCallbacks == 0 and fireproximityprompt then fireproximityprompt(prompt) end
					if #data.holdCallbacks == 0 and prompt.InputHoldEnd then prompt:InputHoldEnd() end
				end)
				fired = true
				break
			end
			task.wait(0.05)
		end
		StealState.lastResult = fired and ("Stole " .. label) or ("Missed: " .. label)
		StealState.phase = fired and "success" or "failed"
		StealState.active = false
		StealState.lastResultTime = tick()
		task.wait(CONFIG_AUTO_STEAL.COOLDOWN)
		data.ready = true
	end)
	return true
end

function attemptSteal(prompt, animalData)
	if not prompt or not prompt.Parent then return false end
	buildStealCallbacks(prompt)
	return executeStealAsync(prompt, animalData)
end

function scanAllPlots()
	if not plots then plots = workspace:FindFirstChild("Plots") end
	if not plots then return 0 end
	local newCache = {}
	for _, plot in ipairs(plots:GetChildren()) do
		local cache = plotAnimalSync.caches[plot.Name]
		local animalList = cache and cache.AnimalList
		if typeof(animalList) == "table" then
			for slot, animalData in pairs(animalList) do
				if typeof(animalData) == "table" then
					local animalName = animalData.Index
					local animalInfo = AnimalsData[animalName]
					table.insert(newCache, {
						name = (animalInfo and animalInfo.DisplayName) or tostring(animalName or "Animal"),
						plot = plot.Name,
						slot = tostring(slot),
						uid = plot.Name .. "_" .. tostring(slot),
					})
				end
			end
		end
	end
	allAnimalsCache = newCache
	return #allAnimalsCache
end

function startAutoSteal()
	if stealConnection then return end
	stealConnection = RunService.Heartbeat:Connect(function()
		if not CONFIG_AUTO_STEAL.AUTO_STEAL_ENABLED or StealState.active then return end
		local target = pickClosest()
		if target then
			local prompt = PromptMemoryCache[target.uid]
			if not prompt or not prompt.Parent then prompt = findProximityPromptForAnimal(target) end
			if prompt and prompt.Enabled then
				attemptSteal(prompt, target)
				return
			end
		end
		local hrp = getHRP()
		if hrp then
			for _, obj in ipairs(workspace:GetDescendants()) do
				if obj:IsA("ProximityPrompt") and obj.Enabled then
					local part = obj.Parent and obj.Parent:IsA("BasePart") and obj.
            function initializeAutoStealSync()
	if not plots then plots = workspace:FindFirstChild("Plots") end
	local ok = pcall(function()
		local Packages = ReplicatedStorage:FindFirstChild("Packages")
		local Datas = ReplicatedStorage:FindFirstChild("Datas")
		if Packages and Datas then
			local animMod = Datas:FindFirstChild("Animals")
			if animMod then AnimalsData = require(animMod) end
			local folder = Packages:FindFirstChild("Synchronizer")
			if folder then
				syncRemotes = {
					channelFolder = folder:FindFirstChild("Channel"),
					routeRemote = folder:FindFirstChild("CommunicationRoute"),
					requestData = folder:FindFirstChild("RequestData"),
				}
			end
		end
	end)
	return ok and syncRemotes ~= nil
end

function splitSyncPath(path)
	if typeof(path) == "table" then return path end
	local out = {}
	for part in string.gmatch(tostring(path), "[^%.]+") do
		table.insert(out, tonumber(part) or part)
	end
	return out
end

function resolveSyncPath(path, root)
	local current, parent, key = root, nil, nil
	for _, part in ipairs(splitSyncPath(path)) do
		parent = current
		key = part
		current = current and current[part] or nil
	end
	return current, parent, key
end

function applyPlotSyncDiff(channelName, packet)
	local cache = plotAnimalSync.caches[channelName]
	if typeof(cache) ~= "table" or typeof(packet) ~= "table" then return end
	local path, action, a, b = packet[1], packet[2], packet[3], packet[4]
	local current, parent, key = resolveSyncPath(path, cache)
	if action == "Changed" and parent ~= nil then
		parent[key] = a
	elseif action == "ArrayInsert" and current ~= nil then
		table.insert(current, b, a)
	elseif action == "ArrayRemoved" and current ~= nil then
		table.remove(current, b)
	elseif action == "DictionaryInsert" and current ~= nil then
		current[b] = a
	elseif action == "DictionaryRemoved" and current ~= nil then
		current[b] = nil
	end
end

function attachPlotChannel(remote)
	if not syncRemotes or plotAnimalSync.connections[remote] or not plots then return end
	local channelName = tostring(remote.Name)
	if not plots:FindFirstChild(channelName) then return end
	if plotAnimalSync.caches[channelName] == nil then
		if syncRemotes.requestData then
			local ok, data = pcall(function() return syncRemotes.requestData:InvokeServer(channelName) end)
			plotAnimalSync.caches[channelName] = (ok and typeof(data) == "table") and data or {}
		else
			plotAnimalSync.caches[channelName] = {}
		end
	end
	plotAnimalSync.connections[remote] = track(remote.OnClientEvent:Connect(function(queue)
		if typeof(queue) == "table" then
			for _, packet in ipairs(queue) do applyPlotSyncDiff(channelName, packet) end
		end
	end))
end

function startAutoStealSync()
	if not initializeAutoStealSync() then return false end
	if syncRemotes.channelFolder then
		for _, child in ipairs(syncRemotes.channelFolder:GetChildren()) do
			if child:IsA("RemoteEvent") then attachPlotChannel(child) end
		end
		track(syncRemotes.channelFolder.ChildAdded:Connect(function(child)
			if child:IsA("RemoteEvent") then attachPlotChannel(child) end
		end))
	end
	return true
end

function getPlotOwner(plot)
	local sign = plot:FindFirstChild("PlotSign")
	if sign then
		local yb = sign:FindFirstChild("YourBase")
		if yb and yb:IsA("BillboardGui") and yb.Enabled == true then
			return LP.DisplayName
		end
		local frame = sign:FindFirstChild("SurfaceGui") and sign.SurfaceGui:FindFirstChild("Frame")
		local label = frame and frame:FindFirstChild("TextLabel")
		if label and label.Text ~= "" and label.Text ~= "Empty Base" then
			return label.Text:gsub("'s [Bb]ase$", ""):gsub("%s+$", "")
		end
	end
	return nil
end

function isMyBaseAnimal(animalData)
	if not animalData or not animalData.plot or not plots then return false end
	local plot = plots:FindFirstChild(animalData.plot)
	if not plot then return false end
	local owner = getPlotOwner(plot)
	return owner == LP.DisplayName or owner == LP.Name
end

function findProximityPromptForAnimal(animalData)
	if not animalData or not plots then return nil end
	local cached = PromptMemoryCache[animalData.uid]
	if cached and cached.Parent then return cached end
	local plot = plots:FindFirstChild(animalData.plot)
	local podiums = plot and plot:FindFirstChild("AnimalPodiums")
	local podium = podiums and podiums:FindFirstChild(animalData.slot)
	local base = podium and podium:FindFirstChild("Base")
	local spawn = base and base:FindFirstChild("Spawn")
	local attach = spawn and spawn:FindFirstChild("PromptAttachment")
	if attach then
		for _, p in ipairs(attach:GetChildren()) do
			if p:IsA("ProximityPrompt") then
				PromptMemoryCache[animalData.uid] = p
				return p
			end
		end
	end
	return nil
end

function getAnimalPosition(animalData)
	if not animalData or not plots then return nil end
	local plot = plots:FindFirstChild(animalData.plot)
	local podiums = plot and plot:FindFirstChild("AnimalPodiums")
	local podium = podiums and podiums:FindFirstChild(animalData.slot)
	return podium and podium:GetPivot().Position or nil
end

function distToAnimal(animalData)
	local hrp = getHRP()
	if not hrp then return math.huge end
	local pos = getAnimalPosition(animalData)
	if not pos then return math.huge end
	return (hrp.Position - pos).Magnitude
end

function pickClosest()
	local hrp = getHRP()
	if not hrp then return nil end
	local best, bestDist = nil, math.huge
	for _, animalData in ipairs(allAnimalsCache) do
		if isMyBaseAnimal(animalData) then continue end
		local pos = getAnimalPosition(animalData)
		if not pos then continue end
		local dist = (hrp.Position - pos).Magnitude
		if dist > CONFIG_AUTO_STEAL.PRIME_RANGE then continue end
		if dist < bestDist then bestDist = dist; best = animalData end
	end
	return best
end

function buildStealCallbacks(prompt)
	if InternalStealCache[prompt] then return end
	local data = { holdCallbacks = {}, triggerCallbacks = {}, ready = true }
	if getconnections then
		pcall(function()
			for _, conn in ipairs(getconnections(prompt.PromptButtonHoldBegan)) do
				if type(conn.Function) == "function" then table.insert(data.holdCallbacks, conn.Function) end
			end
			for _, conn in ipairs(getconnections(prompt.Triggered)) do
				if type(conn.Function) == "function" then table.insert(data.triggerCallbacks, conn.Function) end
			end
		end)
	end
	InternalStealCache[prompt] = data
end

function executeStealAsync(prompt, animalData)
	local data = InternalStealCache[prompt]
	if not data or not data.ready then return false end
	data.ready = false
	local label = (animalData and animalData.name) or "Animal"
	StealState.active = true
	StealState.startTime = tick()
	StealState.phase = "holding"
	StealState.label = label
	task.spawn(function()
		pcall(function()
			for _, fn in ipairs(data.holdCallbacks) do task.spawn(fn) end
			if #data.holdCallbacks == 0 and prompt.InputHoldBegin then prompt:InputHoldBegin() end
		end)
		task.wait(CONFIG_AUTO_STEAL.HOLD_MIN)
		StealState.phase = "waitingRange"
		local alreadyInRange = animalData and (distToAnimal(animalData) <= CONFIG_AUTO_STEAL.STEAL_RANGE) or true
		local fired = false
		while true do
			local elapsed = tick() - StealState.startTime
			if elapsed > CONFIG_AUTO_STEAL.HOLD_MAX or not prompt.Parent then break end
			if not animalData or distToAnimal(animalData) <= CONFIG_AUTO_STEAL.STEAL_RANGE then
				if not alreadyInRange then task.wait(CONFIG_AUTO_STEAL.ENTRY_DELAY) end
				pcall(function()
					for _, fn in ipairs(data.triggerCallbacks) do task.spawn(fn) end
					if #data.triggerCallbacks == 0 and fireproximityprompt then fireproximityprompt(prompt) end
					if #data.holdCallbacks == 0 and prompt.InputHoldEnd then prompt:InputHoldEnd() end
				end)
				fired = true
				break
			end
			task.wait(0.05)
		end
		StealState.lastResult = fired and ("Stole " .. label) or ("Missed: " .. label)
		StealState.phase = fired and "success" or "failed"
		StealState.active = false
		StealState.lastResultTime = tick()
		task.wait(CONFIG_AUTO_STEAL.COOLDOWN)
		data.ready = true
	end)
	return true
end

function attemptSteal(prompt, animalData)
	if not prompt or not prompt.Parent then return false end
	buildStealCallbacks(prompt)
	return executeStealAsync(prompt, animalData)
end

function scanAllPlots()
	if not plots then plots = workspace:FindFirstChild("Plots") end
	if not plots then return 0 end
	local newCache = {}
	for _, plot in ipairs(plots:GetChildren()) do
		local cache = plotAnimalSync.caches[plot.Name]
		local animalList = cache and cache.AnimalList
		if typeof(animalList) == "table" then
			for slot, animalData in pairs(animalList) do
				if typeof(animalData) == "table" then
					local animalName = animalData.Index
					local animalInfo = AnimalsData[animalName]
					table.insert(newCache, {
						name = (animalInfo and animalInfo.DisplayName) or tostring(animalName or "Animal"),
						plot = plot.Name,
						slot = tostring(slot),
						uid = plot.Name .. "_" .. tostring(slot),
					})
				end
			end
		end
	end
	allAnimalsCache = newCache
	return #allAnimalsCache
end

function startAutoSteal()
	if stealConnection then return end
	stealConnection = RunService.Heartbeat:Connect(function()
		if not CONFIG_AUTO_STEAL.AUTO_STEAL_ENABLED or StealState.active then return end
		local target = pickClosest()
		if target then
			local prompt = PromptMemoryCache[target.uid]
			if not prompt or not prompt.Parent then prompt = findProximityPromptForAnimal(target) end
			if prompt and prompt.Enabled then
				attemptSteal(prompt, target)
				return
			end
		end
		local hrp = getHRP()
		if hrp then
			for _, obj in ipairs(workspace:GetDescendants()) do
				if obj:IsA("ProximityPrompt") and obj.Enabled then
					local part = obj.Parent and obj.Parent:IsA("BasePart") and obj.Parent
						or (obj.Parent and obj.Parent.Parent and obj.Parent.Parent:IsA("BasePart") and obj.Parent.Parent)
					if part and (part.Position - hrp.Position).Magnitude <= CONFIG_AUTO_STEAL.STEAL_RANGE then
						attemptSteal(obj, nil)
						break
					end
				end
			end
		end
	end)
end

function stopAutoSteal()
	if stealConnection then stealConnection:Disconnect(); stealConnection = nil end
	StealState.active = false
	StealState.phase = "idle"
end

function updateGatitoStealBar(dt)
	if not progressFill or not progressPct then return end
	local recent = StealState.lastResultTime > 0 and (tick() - StealState.lastResultTime) < 1.4
	local targetPct, targetColor, status = 0, GATITO_COLORS.ACCENT, CONFIG_AUTO_STEAL.AUTO_STEAL_ENABLED and "READY" or "IDLE"
	if StealState.active then
		targetPct = math.clamp((tick() - StealState.startTime) / CONFIG_AUTO_STEAL.HOLD_MAX, 0, 1)
		if StealState.phase == "waitingRange" then
			status = "WAITING RANGE"
			targetColor = GATITO_COLORS.ICE
		else
			status = "STEALING"
			targetColor = GATITO_COLORS.ACCENT
		end
	elseif recent then
		local success = StealState.phase == "success"
		targetPct = 1
		status = success and "SUCCESS" or "FAILED"
		targetColor = success and Color3.fromRGB(120, 255, 190) or Color3.fromRGB(255, 90, 120)
	elseif StealState.phase ~= "idle" then
		StealState.phase = "idle"
	end
	progressLastFill = progressLastFill + (targetPct - progressLastFill) * math.min((dt or 0.016) * 14, 1)
	progressFill.Size = UDim2.new(progressLastFill, 0, 1, 0)
	progressFill.BackgroundColor3 = progressFill.BackgroundColor3:Lerp(targetColor, math.min((dt or 0.016) * 8, 1))
	progressPct.Text = status .. " |"
	progressPct.TextColor3 = targetColor
end

task.spawn(function()
	if startAutoStealSync() then
		scanAllPlots()
		while task.wait(5) do scanAllPlots() end
	end
end)
track(RunService.RenderStepped:Connect(updateGatitoStealBar))

-- ============================================================
--  INTERFACE NO ESTILO CANDY HUB (GATITO HUB)
-- ============================================================
local gui, main, miniBtn, mainPage, lockBtn, lockStroke

function drag(f, getLockedFunc)
	local dn, ds, sp, di = false
	local threshold = 6
	track(f.InputBegan:Connect(function(i)
		if getLockedFunc and getLockedFunc() then return end
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dn = true; ds = i.Position; sp = f.Position
			i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then dn = false end
			end)
		end
	end))
	track(f.InputChanged:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then di = i end
	end))
	track(UIS.InputChanged:Connect(function(i)
		if i == di and dn then
			if getLockedFunc and getLockedFunc() then return end
			local dx, dy = i.Position.X - ds.X, i.Position.Y - ds.Y
			if math.abs(dx) > threshold or math.abs(dy) > threshold then
				f.Position = UDim2.new(sp.X.Scale, sp.X.Offset + dx, sp.Y.Scale, sp.Y.Offset + dy)
			end
		end
	end))
end

function mkSect(parent, txt)
	local f = Instance.new("Frame", parent)
	f.Size = UDim2.new(1, 0, 0, SECTION_H)
	f.BackgroundTransparency = 1
	local bullet = Instance.new("Frame", f)
	bullet.Size = UDim2.new(0, 5, 0, 5)
	bullet.Position = UDim2.new(0, 2, 0.5, -2)
	bullet.BackgroundColor3 = GATITO_COLORS.ACCENT
	Instance.new("UICorner", bullet).CornerRadius = UDim.new(0, 2)
	local l = Instance.new("TextLabel", f)
	l.Size = UDim2.new(1, -18, 1, 0)
	l.Position = UDim2.new(0, 14, 0, 0)
	l.BackgroundTransparency = 1
	l.Text = txt:upper()
	l.TextColor3 = GATITO_COLORS.ACCENT
	l.Font = Enum.Font.GothamBlack
	l.TextSize = IsMobile and 8 or 9
	l.TextXAlignment = Enum.TextXAlignment.Left
end

function mkRow(parent, h, toggleRow)
	local base = toggleRow and Color3.fromRGB(7, 15, 23) or GATITO_COLORS.CARD
	local f = Instance.new("Frame", parent)
	f.Size = UDim2.new(1, 0, 0, h or ROW_H)
	f.BackgroundColor3 = base
	f.BorderSizePixel = 0
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 12)
	local st = Instance.new("UIStroke", f)
	st.Color = toggleRow and GATITO_COLORS.ICE or GATITO_COLORS.STROKE
	st.Thickness = 1
	st.Transparency = toggleRow and 0.68 or 0.45
	f.MouseEnter:Connect(function()
		TS:Create(f, TweenInfo.new(0.12), { BackgroundColor3 = toggleRow and Color3.fromRGB(10, 22, 34) or Color3.fromRGB(12, 12, 16) }):Play()
		TS:Create(st, TweenInfo.new(0.12), { Color = GATITO_COLORS.ICE, Transparency = 0.12 }):Play()
	end)
	f.MouseLeave:Connect(function()
		TS:Create(f, TweenInfo.new(0.12), { BackgroundColor3 = base }):Play()
		TS:Create(st, TweenInfo.new(0.12), { Color = toggleRow and GATITO_COLORS.ICE or GATITO_COLORS.STROKE, Transparency = toggleRow and 0.68 or 0.45 }):Play()
	end)
	return f
end

function mkLabel(row, txt)
	local l = Instance.new("TextLabel", row)
	l.Size = UDim2.new(0.62, 0, 1, 0)
	l.Position = UDim2.new(0, 10, 0, 0)
	l.BackgroundTransparency = 1
	l.Text = txt
	l.TextColor3 = GATITO_COLORS.TEXT
	l.Font = Enum.Font.GothamBold
	l.TextSize = IsMobile and 9 or 10
	l.TextXAlignment = Enum.TextXAlignment.Left
	return l
end

function mkPill(row, offset)
	local pill = Instance.new("Frame", row)
	pill.Size = UDim2.new(0, 36, 0, 18)
	pill.Position = UDim2.new(1, -(offset or 44), 0.5, -9)
	pill.BackgroundColor3 = GATITO_COLORS.OFF
	Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)
	local dot = Instance.new("Frame", pill)
	dot.Size = UDim2.new(0, 12, 0, 12)
	dot.Position = UDim2.new(0, 3, 0.5, -6)
	dot.BackgroundColor3 = GATITO_COLORS.SECONDARY
	Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
	return pill, dot
end

function animPill(pill, dot, on)
	TS:Create(pill, TweenInfo.new(0.18), { BackgroundColor3 = on and GATITO_COLORS.ICE or GATITO_COLORS.OFF }):Play()
	TS:Create(dot, TweenInfo.new(0.18), {
		Position = on and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6),
		BackgroundColor3 = on and Color3.fromRGB(0, 0, 0) or GATITO_COLORS.SECONDARY,
	}):Play()
end

function mkToggle(parent, txt, cb, initialState)
	local row = mkRow(parent, ROW_H, true)
	mkLabel(row, txt)
	local pill, dot = mkPill(row, 46)
	local on = false
	local function setVisualOnly(s)
		on = s
		animPill(pill, dot, s)
	end
	local function sv(s)
		setVisualOnly(s)
		if cb then cb(s) end
	end
	local clk = Instance.new("TextButton", pill)
	clk.Size = UDim2.new(1, 0, 1, 0)
	clk.BackgroundTransparency = 1
	clk.Text = ""
	clk.Activated:Connect(function() sv(not on) end)
	if initialState ~= nil then setVisualOnly(initialState) end
	return sv, setVisualOnly
end

function mkBox(parent, default, w, xOff, cb)
	local tb = Instance.new("TextBox", parent)
	tb.Size = UDim2.new(0, w or 58, 0, 22)
	tb.Position = UDim2.new(1, -(xOff or 66), 0.5, -11)
	tb.BackgroundColor3 = GATITO_COLORS.INPUT
	tb.BorderSizePixel = 0
	tb.Text = tostring(default)
	tb.TextColor3 = Color3.fromRGB(0, 0, 0)
	tb.Font = Enum.Font.GothamBlack
	tb.TextSize = 10
	Instance.new("UICorner", tb).CornerRadius = UDim.new(1, 0)
	local bs = Instance.new("UIStroke", tb)
	bs.Color = GATITO_COLORS.ACCENT
	bs.Thickness = 1
	bs.Transparency = 0.34
	tb.FocusLost:Connect(function()
		if cb then
			local n = tonumber(tb.Text)
			if n then cb(n) else tb.Text = tostring(default) end
		end
	end)
	return tb
end

function buildMainFrame()
	local parentGui = CoreGui
	pcall(function()
		if gethui then parentGui = gethui() end
	end)

	gui = Instance.new("ScreenGui")
	gui.Name = "GatitoHub"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10
	gui.IgnoreGuiInset = true
	gui.Parent = parentGui
	if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

	main = Instance.new("Frame", gui)
	main.Size = UDim2.new(0, GUI_W, 0, GUI_H)
	main.Position = UDim2.new(0, 20, 0, 20)
	main.BackgroundColor3 = GATITO_COLORS.BG
	main.BorderSizePixel = 0
	main.ClipsDescendants = false
	Instance.new("UICorner", main).CornerRadius = UDim.new(0, 16)
	local mainStroke = Instance.new("UIStroke", main)
	mainStroke.Color = GATITO_COLORS.ICE
	mainStroke.Thickness = 1
	mainStroke.Transparency = 0.28
	drag(main, function() return uiLocked end)

	local hdr = Instance.new("Frame", main)
	hdr.Size = UDim2.new(1, 0, 0, HDR_H)
	hdr.BackgroundColor3 = GATITO_COLORS.BG
	Instance.new("UICorner", hdr).CornerRadius = UDim.new(0, 16)

	local badge = Instance.new("Frame", hdr)
	badge.Size = UDim2.new(0, 34, 0, 34)
	badge.Position = UDim2.new(0, 12, 0, IsMobile and 11 or 12)
	badge.BackgroundColor3 = GATITO_COLORS.CARD
	Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 10)
	local badgeStroke = Instance.new("UIStroke", badge)
	badgeStroke.Color = GATITO_COLORS.ACCENT
	badgeStroke.Thickness = 1
	badgeStroke.Transparency = 0.15
	local badgeTxt = Instance.new("TextLabel", badge)
	badgeTxt.Size = UDim2.new(1, 0, 1, 0)
	badgeTxt.BackgroundTransparency = 1
	badgeTxt.Text = "GH"
	badgeTxt.TextColor3 = GATITO_COLORS.ACCENT
	badgeTxt.Font = Enum.Font.GothamBlack
	badgeTxt.TextSize = 13

	local ttl = Instance.new("TextLabel", hdr)
	ttl.Size = UDim2.new(1, -(IsMobile and 84 or 98), 0, IsMobile and 19 or 22)
	ttl.Position = UDim2.new(0, IsMobile and 50 or 56, 0, IsMobile and 10 or 11)
	ttl.BackgroundTransparency = 1
	ttl.Text = GATITO_BRAND
	ttl.TextColor3 = GATITO_COLORS.TEXT
	ttl.Font = Enum.Font.GothamBlack
	ttl.TextSize = IsMobile and 14 or 17
	ttl.TextXAlignment = Enum.TextXAlignment.Left

	local sub = Instance.new("TextLabel", hdr)
	sub.Size = UDim2.new(1, -(IsMobile and 84 or 98), 0, 15)
	sub.Position = UDim2.new(0, IsMobile and 50 or 56, 0, IsMobile and 29 or 34)
	sub.BackgroundTransparency = 1
	sub.Text = GATITO_SUB
	sub.TextColor3 = GATITO_COLORS.ICE
	sub.Font = Enum.Font.GothamMedium
	sub.TextSize = IsMobile and 9 or 10
	sub.TextXAlignment = Enum.TextXAlignment.Left

	local closeBtn = Instance.new("TextButton", hdr)
	closeBtn.Size = UDim2.new(0, IsMobile and 23 or 26, 0, IsMobile and 23 or 26)
	closeBtn.Position = UDim2.new(1, IsMobile and -32 or -38, 0, IsMobile and 11 or 14)
	closeBtn.BackgroundColor3 = GATITO_COLORS.CARD
	closeBtn.Text = "-"
	closeBtn.TextColor3 = GATITO_COLORS.ACCENT
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = IsMobile and 17 or 20
	Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(1, 0)

	lockBtn = Instance.new("TextButto	lockBtn = Instance.new("TextButton", hdr)
	lockBtn.Size = UDim2.new(0, IsMobile and 34 or 42, 0, IsMobile and 23 or 26)
	lockBtn.Position = UDim2.new(1, IsMobile and -70 or -88, 0, IsMobile and 11 or 14)
	lockBtn.BackgroundColor3 = GATITO_COLORS.CARD
	lockBtn.Text = "🔓"
	lockBtn.TextColor3 = GATITO_COLORS.SECONDARY
	lockBtn.Font = Enum.Font.GothamBlack
	lockBtn.TextSize = IsMobile and 13 or 15
	lockBtn.AutoButtonColor = false
	Instance.new("UICorner", lockBtn).CornerRadius = UDim.new(1, 0)
	lockStroke = Instance.new("UIStroke", lockBtn)
	lockStroke.Color = GATITO_COLORS.STROKE
	lockStroke.Thickness = 1
	lockStroke.Transparency = 0.38

	local divider = Instance.new("Frame", hdr)
	divider.Size = UDim2.new(1, -24, 0, 1)
	divider.Position = UDim2.new(0, 12, 1, -1)
	divider.BackgroundColor3 = GATITO_COLORS.TEXT
	divider.BackgroundTransparency = 0.15
	local divGrad = Instance.new("UIGradient", divider)
	divGrad.Color = ColorSequence.new(GATITO_COLORS.ACCENT, GATITO_COLORS.ICE)

	miniBtn = Instance.new("TextButton", gui)
	miniBtn.Size = UDim2.new(0, 116, 0, 32)
	miniBtn.Position = UDim2.new(0, 26, 0, 26)
	miniBtn.BackgroundColor3 = GATITO_COLORS.PANEL
	miniBtn.Text = "Gatito Hub"
	miniBtn.TextColor3 = GATITO_COLORS.TEXT
	miniBtn.Font = Enum.Font.GothamBold
	miniBtn.TextSize = 12
	miniBtn.Visible = false
	Instance.new("UICorner", miniBtn).CornerRadius = UDim.new(0, 8)
	local miniStroke = Instance.new("UIStroke", miniBtn)
	miniStroke.Color = GATITO_COLORS.ACCENT
	miniStroke.Thickness = 1
	miniStroke.Transparency = 0.2
	drag(miniBtn, function() return uiLocked end)

	function showGui() main.Visible = true; miniBtn.Visible = false end
	function hideGui() main.Visible = false; miniBtn.Visible = true end
	closeBtn.MouseButton1Click:Connect(hideGui)
	miniBtn.Activated:Connect(function() showGui() end)

	mainPage = Instance.new("ScrollingFrame", main)
	mainPage.Name = "MainPage"
	mainPage.Size = UDim2.new(1, -(PAD * 2), 1, -PAGE_BOTTOM)
	mainPage.Position = UDim2.new(0, PAD, 0, PAGE_TOP)
	mainPage.BackgroundTransparency = 1
	mainPage.ScrollBarThickness = 2
	mainPage.ScrollBarImageColor3 = GATITO_COLORS.ICE
	mainPage.CanvasSize = UDim2.new(0, 0, 0, 0)
	mainPage.AutomaticCanvasSize = Enum.AutomaticSize.Y
	local pageLayout = Instance.new("UIListLayout", mainPage)
	pageLayout.SortOrder = Enum.SortOrder.LayoutOrder
	pageLayout.Padding = UDim.new(0, IsMobile and 5 or 7)

	return mainPage
end

function buildProgressBar(parent)
	local pbFrame = Instance.new("Frame", parent)
	pbFrame.Name = "GatitoStealProgress"
	pbFrame.Size = UDim2.new(0, 260, 0, PROGRESS_H)
	pbFrame.Position = UDim2.new(0.5, -130, 1, -50)
	pbFrame.BackgroundColor3 = GATITO_COLORS.BG
	pbFrame.BackgroundTransparency = 0.2
	Instance.new("UICorner", pbFrame).CornerRadius = UDim.new(0, 12)
	local pbs = Instance.new("UIStroke", pbFrame)
	pbs.Color = GATITO_COLORS.ICE; pbs.Thickness = 1; pbs.Transparency = 0.2

	progressPct = Instance.new("TextLabel", pbFrame)
	progressPct.Size = UDim2.new(0, 128, 0, 16)
	progressPct.Position = UDim2.new(0, 10, 0, 8)
	progressPct.BackgroundTransparency = 1
	progressPct.Text = "IDLE |"
	progressPct.TextColor3 = GATITO_COLORS.TEXT
	progressPct.Font = Enum.Font.GothamBlack
	progressPct.TextSize = 10
	progressPct.TextXAlignment = Enum.TextXAlignment.Left

	progressRadLbl = Instance.new("TextLabel", pbFrame)
	progressRadLbl.Size = UDim2.new(0, 118, 0, 16)
	progressRadLbl.Position = UDim2.new(1, -128, 0, 8)
	progressRadLbl.BackgroundTransparency = 1
	progressRadLbl.Text = string.format("Radius: %.2g", CONFIG_AUTO_STEAL.STEAL_RANGE)
	progressRadLbl.TextColor3 = GATITO_COLORS.ICE
	progressRadLbl.Font = Enum.Font.GothamBlack
	progressRadLbl.TextSize = 10
	progressRadLbl.TextXAlignment = Enum.TextXAlignment.Right

	local pbg = Instance.new("Frame", pbFrame)
	pbg.Size = UDim2.new(1, -20, 0, 6)
	pbg.Position = UDim2.new(0, 10, 1, -11)
	pbg.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
	Instance.new("UICorner", pbg).CornerRadius = UDim.new(1, 0)

	progressFill = Instance.new("Frame", pbg)
	progressFill.Size = UDim2.new(0, 0, 1, 0)
	progressFill.BackgroundColor3 = GATITO_COLORS.ACCENT
	Instance.new("UICorner", progressFill).CornerRadius = UDim.new(1, 0)
	drag(pbFrame, function() return uiLocked end)
end

function buildSpeedValues(parent)
	mkSect(parent, "Speed Values")
	local row = mkRow(parent, ROW_H, false)
	mkLabel(row, "Normal Speed")
	mkBox(row, NS, 58, 68, function(v) if v > 0 and v <= 500 then NS = v end end)

	row = mkRow(parent, ROW_H, false)
	mkLabel(row, "Carry Speed")
	mkBox(row, CS, 58, 68, function(v) if v > 0 and v <= 500 then CS = v end end)

	row = mkRow(parent, ROW_H, false)
	mkLabel(row, "Lagger Speed")
	mkBox(row, LAGGER_SPEED, 58, 68, function(v) if v > 0 and v <= 500 then LAGGER_SPEED = v end end)

	row = mkRow(parent, ROW_H, false)
	mkLabel(row, "Lagger Carry Speed")
	mkBox(row, LAGGER_CARRY_SPEED, 58, 68, function(v) if v > 0 and v <= 500 then LAGGER_CARRY_SPEED = v end end)

	row = mkRow(parent, ROW_H, false)
	mkLabel(row, "Mode")
	modeValLbl = Instance.new("TextLabel", row)
	modeValLbl.Size = UDim2.new(0, 110, 1, 0)
	modeValLbl.Position = UDim2.new(1, -118, 0, 0)
	modeValLbl.BackgroundTransparency = 1
	modeValLbl.Text = "Normal"
	modeValLbl.TextColor3 = GATITO_COLORS.ACCENT
	modeValLbl.Font = Enum.Font.GothamBlack
	modeValLbl.TextSize = 11
	modeValLbl.TextXAlignment = Enum.TextXAlignment.Right

	local modeBtn = Instance.new("TextButton", row)
	modeBtn.Size = UDim2.new(1, 0, 1, 0)
	modeBtn.BackgroundTransparency = 1
	modeBtn.Text = ""
	modeBtn.Activated:Connect(function()
		speedMode = not speedMode
		refreshModeLabel()
	end)
end

function buildBatAimbot(parent)
	mkSect(parent, "Bat Aimbot & Counters")
	mkToggle(parent, "Auto Swing", function(on) autoSwingEnabled = on end, true)
	mkToggle(parent, "Bat Counter", function(on) batCounterEnabled = on end, false)
	mkToggle(parent, "Medusa Counter", function(on)
		medusaCounterEnabled = on
		if on then setupMedusa(getChar()) end
	end, false)

	local row = mkRow(parent, ROW_H, false)
	mkLabel(row, "Aimbot Toggle")
	aimbotKeyBtn = Instance.new("TextButton", row)
	aimbotKeyBtn.Size = UDim2.new(0, 58, 0, 22)
	aimbotKeyBtn.Position = UDim2.new(1, -66, 0.5, -11)
	aimbotKeyBtn.BackgroundColor3 = GATITO_COLORS.INPUT
	aimbotKeyBtn.Text = "E"
	aimbotKeyBtn.TextColor3 = Color3.fromRGB(0, 0, 0)
	aimbotKeyBtn.Font = Enum.Font.GothamBlack
	aimbotKeyBtn.TextSize = 8
	Instance.new("UICorner", aimbotKeyBtn).CornerRadius = UDim.new(1, 0)
	aimbotKeyBtn.Activated:Connect(function()
		if not autoBatEnabled then startBatAimbot() else stopBatAimbot() end
	end)

	_, setAutoBatVisual = mkToggle(parent, "Auto Bat Aimbot", function(on)
		if on then startBatAimbot() else stopBatAimbot() end
	end, false)
end

function buildInstaGrab(parent)
	mkSect(parent, "Auto Steal")
	mkToggle(parent, "Auto Steal", function(on)
		CONFIG_AUTO_STEAL.AUTO_STEAL_ENABLED = on
		if on then pcall(startAutoSteal) else stopAutoSteal() end
	end, false)

	local row = mkRow(parent, ROW_H, false)
	mkLabel(row, "Steal Radius")
	mkBox(row, CONFIG_AUTO_STEAL.STEAL_RANGE, 58, 68, function(v)
		if v >= 0.5 and v <= 300 then
			CONFIG_AUTO_STEAL.STEAL_RANGE = v
			if progressRadLbl then
				progressRadLbl.Text = string.format("Radius: %.2g", CONFIG_AUTO_STEAL.STEAL_RANGE)
			end
		end
	end)
end

function buildMovement(parent)
	mkSect(parent, "Movement & Teleport")
	_, autoLeftToggle = mkToggle(parent, "Auto Left", function(on)
		autoLeftEnabled = on
		if on then startAutoLeft() else stopAutoLeft() end
	end, false)

	_, autoRightToggle = mkToggle(parent, "Auto Right", function(on)
		autoRightEnabled = on
		if on then startAutoRight() else stopAutoRight() end
	end, false)

	local row = mkRow(parent, ROW_H, false)
	mkLabel(row, "Drop Brainrot")
	local btn = Instance.new("TextButton", row)
	btn.Size = UDim2.new(0, 58, 0, 22); btn.Position = UDim2.new(1, -66, 0.5, -11)
	btn.BackgroundColor3 = GATITO_COLORS.INPUT; btn.Text = "X"; btn.TextColor3 = Color3.fromRGB(0, 0, 0)
	btn.Font = Enum.Font.GothamBlack; btn.TextSize = 8
	Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
	btn.Activated:Connect(runDrop)

	row = mkRow(parent, ROW_H, false)
	mkLabel(row, "TP Down")
	btn = Instance.new("TextButton", row)
	btn.Size = UDim2.new(0, 58, 0, 22); btn.Position = UDim2.new(1, -66, 0.5, -11)
	btn.BackgroundColor3 = GATITO_COLORS.INPUT; btn.Text = "F"; btn.TextColor3 = Color3.fromRGB(0, 0, 0)
	btn.Font = Enum.Font.GothamBlack; btn.TextSize = 8
	Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
	btn.Activated:Connect(runTPFloor)

	_, setAutoTPVisual = mkToggle(parent, "Auto TP Down", function(on)
		autoTPEnabled = on
	end, false)

	row = mkRow(parent, ROW_H, false)
	mkLabel(row, "TP Height")
	mkBox(row, autoTPHeight, 64, 74, function(v)
		if v >= 0 and v <= 500 then autoTPHeight = v end
	end)

	_, setInfJumpVisual = mkToggle(parent, "Infinite Jump", function(on) infJumpEnabled = on end, false)
	_, setUnwalkVisual = mkToggle(parent, "Unwalk", function(on)
		unwalkEnabled = on
		if on then startUnwalk() else stopUnwalk() end
	end, false)
	_, setAntiRagVisual = mkToggle(parent, "Anti Ragdoll", function(on) antiRagdollEnabled = on end, false)
end

function buildVisuals(parent)
	mkSect(parent, "Visuals & Performance")
	mkToggle(parent, "Stretch Rez (107 FOV)", function(on)
		if on then enableStretchRez() else disableStretchRez() end
	end, false)
	mkToggle(parent, "Anti Lag", function(on)
		if on then enableAntiLag() else disableAntiLag() end
	end, false)
end

function buildSettings(parent)
	mkSect(parent, "Settings")
	mkToggle(parent, "Lock GUI", function(on)
		uiLocked = on
		if on then
			lockBtn.BackgroundColor3 = GATITO_COLORS.ICE
			lockBtn.TextColor3 = Color3.fromRGB(0, 0, 0)
			lockBtn.Text = "🔒"
			lockStroke.Color = GATITO_COLORS.ICE
			lockStroke.Transparency = 0.08
		else
			lockBtn.BackgroundColor3 = GATITO_COLORS.CARD
			lockBtn.TextColor3 = GATITO_COLORS.SECONDARY
			lockBtn.Text = "🔓"
			lockStroke.Color = GATITO_COLORS.STROKE
			lockStroke.Transparency = 0.38
		end
	end, false)

	local row = mkRow(parent, ROW_H, false)
	mkLabel(row, "Hide / Show GUI")
	local btn = Instance.new("TextButton", row)
	btn.Size = UDim2.new(0, 58, 0, 22); btn.Position = UDim2.new(1, -66, 0.5, -11)
	btn.BackgroundColor3 = GATITO_COLORS.INPUT; btn.Text = "LCTRL"; btn.TextColor3 = Color3.fromRGB(0, 0, 0)
	btn.Font = Enum.Font.GothamBlack; btn.TextSize = 8
	Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
	btn.Activated:Connect(function()
		if main.Visible then hideGui() else showGui() end
	end)
end

local mobileGui, mobileContainer
function buildMobileButtons()
	local parentGui = CoreGui
	pcall(function()
		if gethui then parentGui = gethui() end
	end)

	mobileGui = Instance.new("ScreenGui")
	mobileGui.Name = "GatitoHubMobileButtons"
	mobileGui.ResetOnSpawn = false
	mobileGui.DisplayOrder = 998
	mobileGui.IgnoreGuiInset = true
	mobileGui.Parent = parentGui
	if not mobileGui.Parent then mobileGui.Parent = LP:WaitForChild("PlayerGui") end

	local BW, BH = 60, 60
	local COL_GAP, ROW_GAP = 14, 12

	mobileContainer = Instance.new("Frame", mobileGui)
	mobileContainer.Name = "MobileButtons"
	mobileContainer.AnchorPoint = Vector2.new(1, 0)
	mobileContainer.Size = UDim2.new(0, (BW * 2) + COL_GAP, 0, (BH * 4) + (ROW_GAP * 3))
	mobileContainer.Position = UDim2.new(1, -18, 0.14, 0)
	mobileContainer.BackgroundTransparency = 1
	drag(mobileContainer, function() return uiLocked end)

	local function makeBtn(label, col, row, accentColor, onAct)
		local f = Instance.new("Frame", mobileContainer)
		f.Size = UDim2.new(0, BW, 0, BH)
		f.Position = UDim2.new(0, (col - 1) * (BW + COL_GAP), 0, (row - 1) * (BH + ROW_GAP))
		f.BackgroundColor3 = GATITO_COLORS.CARD
		f.BorderSizePixel = 0
		Instance.new("UICorner", f).CornerRadius = UDim.new(0, 8)
		local st = Instance.new("UIStroke", f)
		st.Color = GATITO_COLORS.ICE; st.Thickness = 1; st.Transparency = 0.34

		local btn = Instance.new("TextButton", f)
		btn.Size = UDim2.new(1, 0, 1, 0)
		btn.BackgroundTransparency = 1
		btn.Text = label
		btn.TextColor3 = GATITO_COLORS.TEXT
		btn.Font = Enum.Font.GothamBlack
		btn.TextSize = 9
		btn.TextWrapped = true
		btn.AutoButtonColor = false

		local function setActive(on)
			TS:Create(f, TweenInfo.new(0.15), { BackgroundColor3 = on and Color3.fromRGB(8, 18, 28) or GATITO_COLORS.CARD }):Play()
			TS:Create(st, TweenInfo.new(0.15), { Color = on and accentColor or GATITO_COLORS.ICE, Transparency = on and 0.04 or 0.34 }):Play()
			TS:Create(btn, TweenInfo.new(0.15), { TextColor3 = on and accentColor or GATITO_COLORS.TEXT }):Play()
		end

		btn.Activated:Connect(function()
			if onAct then onAct(setActive) end
		end)
		return setActive
	end

	local setAL = makeBtn("AUTO\nLEFT", 1, 1, GATITO_COLORS.ACCENT, function()
		autoLeftEnabled = not autoLeftEnabled
		if autoLeftToggle then autoLeftToggle(autoLeftEnabled) end
		if autoLeftEnabled then startAutoLeft() else stopAutoLeft() end
	end)

	local setAR = makeBtn("AUTO\nRIGHT", 2, 1, GATITO_COLORS.ICE, function()
		autoRightEnabled = not autoRightEnabled
		if autoRightToggle then autoRightToggle(autoRightEnabled) end
		if autoRightEnabled then startAutoRight() else stopAutoRight() end
	end)

	local setAB = makeBtn("AIMBOT", 1, 2, GATITO_COLORS.ICE, function()
		if not autoBatEnabled then startBatAimbot() else stopBatAimbot() end
	end)

	local setSP = makeBtn("CARRY\nSPEED", 2, 2, GATITO_COLORS.ACCENT, function()
		speedMode = not speedMode
		if speedMode then laggerToggled = false; laggerPhase = 0 end
		refreshModeLabel()
	end)

	makeBtn("DROP\nBR", 1, 3, GATITO_COLORS.ACCENT, function()
		runDrop()
	end)

	makeBtn("TP\nDOWN", 2, 3, GATITO_COLORS.ICE, function()
		runTPFloor()
	end)

	local setLC = makeBtn("LAGGER\nCARRY", 1, 4, GATITO_COLORS.ICE, function()
		local nextState = not (laggerToggled and laggerPhase == 2)
		laggerToggled = nextState
		laggerPhase = nextState and 2 or 0
		if nextState then speedMode = false end
		refreshModeLabel()
	end)

	local setLG = makeBtn("LAGGER\nSPEED", 2, 4, GATITO_COLORS.ACCENT, function()
		local nextState = not (laggerToggled and laggerPhase == 1)
		laggerToggled = nextState
		laggerPhase = nextState and 1 or 0
		if nextState then speedMode = false end
		refreshModeLabel()
	end)

	track(RunService.Heartbeat:Connect(function()
		setAL(autoLeftEnabled)
		setAR(autoRightEnabled)
		setAB(autoBatEnabled)
		setSP(speedMode)
		setLC(laggerToggled and (laggerPhase == 2 or speedMode))
		setLG(laggerToggled and laggerPhase == 1)
	end))
end

function setupKeybinds()
	track(UIS.InputBegan:Connect(function(input, gpe)
		if gpe or UIS:GetFocusedTextBox() or _anyKeyListening then return end
		local kc = input.KeyCode
		if kc == Enum.KeyCode.Q then
			speedMode = not speedMode
			if speedMode then laggerToggled = false; laggerPhase = 0 end
			refreshModeLabel()
		elseif kc == Enum.KeyCode.R then
			if laggerToggled and laggerPhase == 1 then
				laggerPhase = 2
			elseif laggerToggled and laggerPhase == 2 then
				laggerToggled = false
				laggerPhase = 0
			else
				laggerToggled = true
				laggerPhase = 1
				speedMode = false
			end
			refreshModeLabel()
		elseif kc == Enum.KeyCode.X then
			runDrop()
		elseif kc == Enum.KeyCode.F then
			runTPFloor()
		elseif kc == Enum.KeyCode.Z then
			autoLeftEnabled = not autoLeftEnabled
			if autoLeftToggle then autoLeftToggle(autoLeftEnabled) end
			if autoLeftEnabled then startAutoLeft() else stopAutoLeft() end
		elseif kc == Enum.KeyCode.C then
			autoRightEnabled = not autoRightEnabled
			if autoRightToggle then autoRightToggle(autoRightEnabled) end
			if autoRightEnabled then startAutoRight() else stopAutoRight() end
		elseif kc == Enum.KeyCode.E then
			if not autoBatEnabled then startBatAimbot() else stopBatAimbot() end
		elseif kc == Enum.KeyCode.LeftControl then
			if main.Visible then hideGui() else showGui() end
		end
	end))
end

local page = buildMainFrame()
buildProgressBar(gui)
buildSpeedValues(page)
buildBatAimbot(page)
buildInstaGrab(page)
buildMovement(page)
buildVisuals(page)
buildSettings(page)
buildMobileButtons()
setupKeybinds()
showGui()

env.__GatitoCandyEnvyCleanup = function()
	stopAutoLeft()
	stopAutoRight()
	stopBatAimbot()
	stopAutoSteal()
	for _, c in ipairs(Conns) do
		pcall(function() c:Disconnect() end)
	end
	table.clear(Conns)
	pcall(function() if mobileGui then mobileGui:Destroy() end end)
	pcall(function() if gui then gui:Destroy() end end)
end

print("[Gatito Hub] Anti Ragdoll corrigido carregado!")
              

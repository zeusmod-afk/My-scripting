--[[
BURZ'A hub - shell, menu 1 (ghost tab: sprint / teleport to player), menu 2 (pin tab: pins,
sprint / teleport to pin), menu 3 (bolt tab: speed, fly, inf jump, fps booster, x-ray,
ESP MENU's: holo char, Athena char, holo nametag; EMOTE MENU's: sleep emote, flying mode,
walk in air, invisible char), menu 4 (CUSTOM SPEED* tab: custom speed player/pin, speed switch item,
high jump, Fly V2, auto switch item + floating item picker up to 6 items with GO / edit / STOP
controls, plus: buat tombol pintasan pin di layar, auto move recorder maks 3*, hapus pin),
menu 5 / tab scroll (REKOMENDASI SET: speed N-N, fly speed N-N, high jump N-N;
Random Feature: kalkulator, free cam, auto parkour atas/bawah).
Client-side Luau in one file; builds a ScreenGui under PlayerGui.
No game offsets are used. Tunables live in Config; asset ids stay nil until provided.
Handle (also kept in shared["__BurzaHub"]): setEnabled(id, on), setCustomSpeed(n),
getCustomSpeed(), destroy().
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local PathfindingService = game:GetService("PathfindingService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local VirtualInputManager = nil
pcall(function()
	VirtualInputManager = game:GetService("VirtualInputManager")
end)

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
	local okWait, plr = pcall(function()
		return Players.LocalPlayer or Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	end)
	LocalPlayer = okWait and (Players.LocalPlayer or plr) or nil
end
if not LocalPlayer then
	warn("[Burza] LocalPlayer tidak ditemukan pada konteks saat ini")
	return nil
end

-- ------------------------------------------------------------------ config

local Config = {
	Version = "0.6.1",
	GuiName = "BurzaHub",
	SingletonKey = "__BurzaHub",
	DragThreshold = 6,

	Assets = {
		Logo = nil,
		Background = nil,
	},

	Window = {
		Width = 500,
		Height = 272,
		SidebarWidth = 48,
		MinScale = 0.5,
		MaxScale = 1,
		KeepVisible = 60,
		RowHeight = 26,
		RowGap = 4,
		TabSize = 42,
		TabGap = 2,
	},
	Bubble = { Size = 44, StartX = 16, StartY = 72 },
	Picker = { Width = 260, Height = 280 },
	ItemPicker = { Width = 250, Height = 260, MaxSelected = 6 },
	ShortcutPins = { Size = 46, StartX = 16, PlusY = 148, GoY = 204, ModeY = 260 },
	AutoMove = { MaxSlots = 3, SampleInterval = 0.03 },

	Move = {
		ArriveDistance = 5,
		TeleportOffset = Vector3.new(0, 0, 3),
		SpamInterval = 0.05,
		CustomSpeedDefault = 32,
		CustomSpeedMin = 1,
		CustomSpeedMax = 200,
		MaxCoordinate = 1e6,
		WaypointReach = 3,
		MinRepathInterval = 0.25,
		RepathMaxAge = 1.5,
		RepathTargetMoved = 8,
		StuckWindow = 1.2,
		StuckMinMove = 1,
		MaxPathFailures = 6,
		FailRetryDelay = 0.4,
		TargetMissingTimeout = 6,
		Agent = {
			AgentRadius = 2,
			AgentHeight = 5,
			AgentCanJump = true,
			AgentCanClimb = false,
			WaypointSpacing = 4,
		},
	},

	Pins = {
		Max = 16,
		Columns = 8,
		Rows = 2,
		Cell = 40,
		CellGap = 8,
		BoxHeight = 94,
		FolderName = "BurzaPins",
		StandRadius = 3,
		StandHeight = 6,
		StandHold = 0.4,
		RetryDelay = 0.15,
		TeleportMaxTries = 5,
		GroundProbe = 30,
		GroundFallback = 3,
		Marker = {
			Color = Color3.fromRGB(206, 87, 79),
			PadDiameter = 4,
			PoleHeight = 4,
			HeadSize = 1.4,
		},
	},

	Speed = { Min = 1, Max = 1000 },
	Jump = { Min = 1, Max = 500, Default = 75 },
	Switch = { MinInterval = 0.05, MaxInterval = 30, DefaultInterval = 0.5, MaxItems = 6 },
	Fly = {
		DefaultSpeed = 50,
		DeadZone = 0.05,
		BobAmplitude = 0.22,
		BobFrequency = 5.5,
		PitchMaxRad = math.rad(28),
	},
	Sweep = { BatchSize = 2000 },
	XRay = { Level = 0.5 },

	HoloChar = {
		FillColor = Color3.fromRGB(0, 210, 255),
		OutlineColor = Color3.fromRGB(140, 245, 255),
		FillTransparency = 0.55,
		OutlineTransparency = 0.05,
		PartTransparency = 0.45,
	},
	AthenaChar = {
		BeamColor = Color3.fromRGB(255, 65, 130),
		BeamHeight = 140,
		BeamWidth = 0.28,
		Transparency = 0.15,
	},
	HoloNametag = {
		MaxDistance = 600,
		TextColor = Color3.fromRGB(120, 240, 255),
		StrokeColor = Color3.fromRGB(0, 35, 55),
		OffsetY = 3.2,
	},
	SleepEmote = {
		LieOffsetY = -1.85,
		PitchRad = math.rad(-90),
	},
	FlyingMode = {
		TouchRadius = 7.5,
		FlingSpeed = 6500,
		UpwardSpeed = 3800,
		SpinSpeed = 1400,
		Cooldown = 0.14,
	},
	WalkInAir = {
		FloorSize = Vector3.new(7, 0.5, 7),
		OffsetY = -3.15,
		Transparency = 0.72,
	},
	InvisibleChar = {
		HiddenModifier = 1,
		HideAccessories = true,
		HideGuis = true,
		HideEffects = true,
	},

	FreeCam = {
		MoveSpeed = 42,
		FastMultiplier = 2.2,
		Sensitivity = 0.004,
	},
	AutoParkour = {
		ScanRadius = 45,
		ApproachDistance = 9.5,
		CenterSnapDistance = 2.4,
		CenterPullSpeed = 24,
	},

	Anim = { Fast = 0.14, Press = 0.08, Slide = 0.22, PressScale = 0.92 },
}

local Palette = {
	Window = Color3.fromRGB(7, 11, 16),
	Stroke = Color3.fromRGB(12, 36, 52),
	SidebarFrom = Color3.fromRGB(125, 103, 16),
	SidebarTo = Color3.fromRGB(13, 105, 114),
	TabActive = Color3.fromRGB(210, 210, 210),
	Text = Color3.fromRGB(255, 255, 255),
	Muted = Color3.fromRGB(132, 132, 132),
	Brand = Color3.fromRGB(1, 95, 129),
	BrandHex = "#015F81",
	Search = Color3.fromRGB(117, 118, 120),
	SearchPlaceholder = Color3.fromRGB(220, 222, 225),
	Bubble = Color3.fromRGB(33, 150, 244),
	BubbleTransparency = 0.39,
	Row = Color3.fromRGB(20, 30, 42),
	PinBox = Color3.fromRGB(127, 129, 131),
	PinBoxTransparency = 0.15,
	PinRed = Color3.fromRGB(206, 87, 79),
	Accent = Color3.fromRGB(33, 150, 244),
	AccentLight = Color3.fromRGB(100, 181, 246),
	SwitchOff = Color3.fromRGB(98, 104, 112),
	Knob = Color3.fromRGB(245, 246, 248),
	InputBg = Color3.fromRGB(133, 161, 183),
	InputText = Color3.fromRGB(14, 22, 30),
	InputPlaceholder = Color3.fromRGB(70, 90, 108),
	HintText = Color3.fromRGB(206, 207, 208),
	BtnGo = Color3.fromRGB(46, 160, 67),
	BtnStop = Color3.fromRGB(218, 54, 51),
	BtnEdit = Color3.fromRGB(210, 153, 34),
	SelectedRow = Color3.fromRGB(28, 78, 118),
	RecGreen = Color3.fromRGB(45, 226, 70),
	RecYellow = Color3.fromRGB(255, 226, 16),
	RecRed = Color3.fromRGB(240, 36, 36),
	ShortcutRed = Color3.fromRGB(235, 35, 35),
	ShortcutBlue = Color3.fromRGB(30, 155, 245),
}

-- ------------------------------------------------------------ single-load guard

local registry = (type(shared) == "table" and shared) or (type(_G) == "table" and _G) or {}
do
	local existing = registry[Config.SingletonKey]
	if existing ~= nil then
		local guiParent = LocalPlayer:FindFirstChild("PlayerGui")
		local guiPresent = guiParent and guiParent:FindFirstChild(Config.GuiName) ~= nil
		if type(existing) == "table" and (existing._loaded == true or guiPresent) then
			return existing
		end
	end
end

-- ------------------------------------------------------------ pure helpers

-- PURE:BEGIN
local Pure = {}

function Pure.isFinite(x)
	return type(x) == "number" and x == x and x ~= math.huge and x ~= -math.huge
end

function Pure.isSaneVector(x, y, z, limit)
	return Pure.isFinite(x) and Pure.isFinite(y) and Pure.isFinite(z)
		and math.abs(x) <= limit and math.abs(y) <= limit and math.abs(z) <= limit
end

function Pure.clampSpeed(value, minValue, maxValue)
	if not Pure.isFinite(value) then
		return nil
	end
	return math.min(math.max(value, minValue), maxValue)
end

function Pure.trim(text)
	if type(text) ~= "string" then
		return ""
	end
	local result = string.gsub(text, "^%s+", "")
	result = string.gsub(result, "%s+$", "")
	return result
end

function Pure.matches(query, haystack)
	local needle = string.lower(Pure.trim(query))
	if needle == "" then
		return true
	end
	local text = string.lower(tostring(haystack or ""))
	for token in string.gmatch(needle, "%S+") do
		if not string.find(text, token, 1, true) then
			return false
		end
	end
	return true
end

function Pure.playerLabel(displayName, userName)
	if displayName == nil or displayName == "" or displayName == userName then
		return userName
	end
	return displayName .. " (@" .. userName .. ")"
end

function Pure.nameLess(aDisplay, aName, bDisplay, bName)
	local a = string.lower(aDisplay ~= "" and aDisplay or aName)
	local b = string.lower(bDisplay ~= "" and bDisplay or bName)
	if a ~= b then
		return a < b
	end
	return aName < bName
end

function Pure.reachThreshold(base, speed, dt)
	if not (Pure.isFinite(speed) and Pure.isFinite(dt)) then
		return base
	end
	return math.max(base, speed * dt * 2)
end

function Pure.advanceIndex(px, pz, jump, count, idx, rx, rz, reach)
	local needJump = false
	while idx <= count do
		local dx = px[idx] - rx
		local dz = pz[idx] - rz
		if dx * dx + dz * dz > reach * reach then
			break
		end
		idx = idx + 1
		if idx <= count and jump[idx] then
			needJump = true
		end
	end
	return idx, needJump
end

function Pure.decideRepath(s, cfg)
	if s.blocked then
		return "blocked"
	end
	if s.idx > s.count then
		return "pathEnd"
	end
	if s.targetMoved > cfg.RepathTargetMoved then
		return "targetMoved"
	end
	if s.age > cfg.RepathMaxAge then
		return "stale"
	end
	if s.stuckElapsed >= cfg.StuckWindow and s.stuckMoved < cfg.StuckMinMove then
		return "stuck"
	end
	return nil
end

function Pure.clampPosition(x, y, width, vpW, vpH, keep)
	local minX = keep - width
	local maxX = math.max(vpW - keep, minX)
	local maxY = math.max(vpH - keep, 0)
	return math.min(math.max(x, minX), maxX), math.min(math.max(y, 0), maxY)
end

function Pure.fitScale(vpW, vpH, baseW, baseH, minScale, maxScale)
	if not (Pure.isFinite(vpW) and Pure.isFinite(vpH)) or vpW <= 0 or vpH <= 0 then
		return maxScale
	end
	local fit = math.min(vpW * 0.94 / baseW, vpH * 0.9 / baseH, maxScale)
	return math.max(fit, minScale)
end

function Pure.isStanding(dx, dy, dz, radius, height)
	return dx * dx + dz * dz <= radius * radius and math.abs(dy) <= height
end

function Pure.isValidSlot(index, maxSlots)
	return type(index) == "number" and index == math.floor(index) and index >= 1 and index <= maxSlots
end

function Pure.firstFreeSlot(used, maxSlots)
	for index = 1, maxSlots do
		if not used[index] then
			return index
		end
	end
	return nil
end

function Pure.slotOffset(index, rowsPerColumn, columns, cell, gap, boxWidth, boxHeight)
	local column = math.floor((index - 1) / rowsPerColumn)
	local row = (index - 1) % rowsPerColumn
	local gridWidth = columns * cell + (columns - 1) * gap
	local gridHeight = rowsPerColumn * cell + (rowsPerColumn - 1) * gap
	return (boxWidth - gridWidth) / 2 + column * (cell + gap), (boxHeight - gridHeight) / 2 + row * (cell + gap)
end

function Pure.pinCountText(count, maxPins)
	return string.format("maks pin %d/%d", count, maxPins)
end

function Pure.pinTeleportStep(standing, standingFor, sinceTeleport, tries, cfg)
	if standing then
		if standingFor >= cfg.StandHold then
			return "done"
		end
		return "wait"
	end
	if sinceTeleport < cfg.RetryDelay then
		return "wait"
	end
	if tries >= cfg.TeleportMaxTries then
		return "fail"
	end
	return "teleport"
end

function Pure.parseSpeed(text, minV, maxV)
	local trimmed = Pure.trim(text)
	if trimmed == "" then
		return nil
	end
	local value = tonumber(trimmed)
	if not Pure.isFinite(value) then
		return nil
	end
	local clamped = math.min(math.max(value, minV), maxV)
	return clamped, clamped ~= value
end

function Pure.formatNumber(value)
	return string.format("%g", value)
end

function Pure.speedHintText(maxSpeed)
	return string.format("maks speed setting %g", maxSpeed)
end

function Pure.moveInput(mx, mz, lookX, lookZ)
	local length = math.sqrt(lookX * lookX + lookZ * lookZ)
	if length < 1e-4 then
		return 0, 0
	end
	local fx, fz = lookX / length, lookZ / length
	return mx * -fz + mz * fx, mx * fx + mz * fz
end

function Pure.flyVelocity(right, forward, lookX, lookY, lookZ, rightX, rightY, rightZ, speed, deadZone)
	local magnitude = math.sqrt(right * right + forward * forward)
	if magnitude < deadZone then
		return 0, 0, 0
	end
	if magnitude > 1 then
		right, forward = right / magnitude, forward / magnitude
	end
	return (lookX * forward + rightX * right) * speed,
		(lookY * forward + rightY * right) * speed,
		(lookZ * forward + rightZ * right) * speed
end

function Pure.flyAnimationOffset(elapsed, forward, speed, amp, freq, maxPitch)
	if not (Pure.isFinite(elapsed) and Pure.isFinite(forward) and Pure.isFinite(speed)) then
		return 0, 0
	end
	local speedFactor = math.clamp(speed / 50, 0.4, 2.5)
	local bobY = math.sin(elapsed * freq) * amp * speedFactor
	local pitch = -math.clamp(forward, -1, 1) * maxPitch
	return bobY, pitch
end

function Pure.computeHiddenTransparency(currentTrans, hiddenMod)
	if not Pure.isFinite(currentTrans) then
		currentTrans = 0
	end
	if not Pure.isFinite(hiddenMod) then
		hiddenMod = 1
	end
	return math.clamp(math.max(currentTrans, hiddenMod), 0, 1)
end

function Pure.shouldHideCharacterDescendant(className, instanceName, hideAccessories, isAccessoryDescendant)
	if type(className) ~= "string" then
		return false
	end
	if instanceName == "HumanoidRootPart" then
		return false
	end
	if isAccessoryDescendant and not hideAccessories then
		return false
	end
	if className == "BasePart" or className == "Part" or className == "MeshPart"
		or className == "UnionOperation" or className == "CornerWedgePart"
		or className == "WedgePart" or className == "TrussPart" then
		return true
	end
	return false
end

function Pure.relativeDelta(startX, startY, startZ, curX, curY, curZ)
	if not (Pure.isFinite(startX) and Pure.isFinite(startY) and Pure.isFinite(startZ)
		and Pure.isFinite(curX) and Pure.isFinite(curY) and Pure.isFinite(curZ)) then
		return 0, 0, 0
	end
	return curX - startX, curY - startY, curZ - startZ
end

function Pure.flingVector(dx, dy, dz, radius, flingSpeed, upwardSpeed)
	local distSq = dx * dx + dy * dy + dz * dz
	if distSq > radius * radius then
		return nil
	end
	local dist = math.sqrt(math.max(distSq, 1e-6))
	local nx, nz = dx / dist, dz / dist
	if dist <= 1e-4 then
		nx, nz = 0, -1
	end
	return nx * flingSpeed, upwardSpeed, nz * flingSpeed
end

function Pure.nextPinIndex(currentIndex, maxSlots)
	if type(maxSlots) ~= "number" or maxSlots < 1 then
		return 1
	end
	if type(currentIndex) ~= "number" or currentIndex < 1 or currentIndex >= maxSlots then
		return 1
	end
	return currentIndex + 1
end

function Pure.tabCenterY(index, count, size, gap, height)
	local total = count * size + (count - 1) * gap
	return (height - total) / 2 + (index - 1) * (size + gap) + size / 2
end

function Pure.nextSwitchIndex(currentIndex, count)
	if type(count) ~= "number" or count <= 0 then
		return nil
	end
	if type(currentIndex) ~= "number" or currentIndex < 1 or currentIndex >= count then
		return 1
	end
	return currentIndex + 1
end

function Pure.computeSafeRange(baseValue, obstacleDensity, minFloor, maxCeiling, spread)
	local base = Pure.isFinite(baseValue) and baseValue > 0 and baseValue or 16
	local density = Pure.isFinite(obstacleDensity) and math.clamp(obstacleDensity, 0, 1) or 0.25
	local halfSpan = math.max(2, spread or 4)
	local center = base * (1.35 - density * 0.35)
	local low = math.floor(math.clamp(center - halfSpan, minFloor, maxCeiling))
	local high = math.floor(math.clamp(center + halfSpan, low + 1, maxCeiling))
	return low, high
end

function Pure.evalCalcExpr(expr)
	if type(expr) ~= "string" then
		return nil, "Input kosong"
	end
	local s = string.gsub(expr, "%s+", "")
	s = string.gsub(s, "×", "*")
	s = string.gsub(s, "÷", "/")
	if s == "" then
		return nil, "Input kosong"
	end
	if string.match(s, "[^%d%+%-%*/%.%(%)]") then
		return nil, "Karakter tidak valid"
	end

	local pos = 1
	local len = #s
	local parseExpr, parseTerm, parseFactor

	local function peek()
		if pos <= len then
			return string.sub(s, pos, pos)
		end
		return nil
	end

	parseFactor = function()
		local ch = peek()
		if ch == "+" then
			pos = pos + 1
			return parseFactor()
		elseif ch == "-" then
			pos = pos + 1
			local v = parseFactor()
			return v and -v or nil
		elseif ch == "(" then
			pos = pos + 1
			local val = parseExpr()
			if not val or peek() ~= ")" then
				return nil
			end
			pos = pos + 1
			return val
		end

		local startPos = pos
		local hasDot = false
		while pos <= len do
			local c = string.sub(s, pos, pos)
			if string.match(c, "%d") then
				pos = pos + 1
			elseif c == "." and not hasDot then
				hasDot = true
				pos = pos + 1
			else
				break
			end
		end
		if pos == startPos then
			return nil
		end
		local num = tonumber(string.sub(s, startPos, pos - 1))
		if not Pure.isFinite(num) then
			return nil
		end
		return num
	end

	parseTerm = function()
		local left = parseFactor()
		if not left then
			return nil
		end
		while true do
			local op = peek()
			if op == "*" or op == "/" then
				pos = pos + 1
				local right = parseFactor()
				if not right then
					return nil
				end
				if op == "*" then
					left = left * right
				else
					if right == 0 then
						return nil
					end
					left = left / right
				end
			else
				break
			end
		end
		return left
	end

	parseExpr = function()
		local left = parseTerm()
		if not left then
			return nil
		end
		while true do
			local op = peek()
			if op == "+" or op == "-" then
				pos = pos + 1
				local right = parseTerm()
				if not right then
					return nil
				end
				if op == "+" then
					left = left + right
				else
					left = left - right
				end
			else
				break
			end
		end
		return left
	end

	local result = parseExpr()
	if not result or pos <= len or not Pure.isFinite(result) then
		return nil, "Ekspresi salah"
	end
	return result, nil
end
-- PURE:END

-- ------------------------------------------------------------------ setup

local connections = {}
local viewportConnection = nil

local function track(connection)
	if connection and type(connection.Disconnect) == "function" then
		table.insert(connections, connection)
	end
	return connection
end

local function new(className, props, parent)
	local instance = Instance.new(className)
	for key, value in pairs(props or {}) do
		pcall(function()
			instance[key] = value
		end)
	end
	if parent then
		pcall(function()
			instance.Parent = parent
		end)
	end
	return instance
end

local function notify(title, text)
	pcall(function()
		StarterGui:SetCore("SendNotification", { Title = title, Text = text, Duration = 4 })
	end)
end

local function hasAsset(id)
	return type(id) == "string" and id ~= ""
end

local function tween(instance, seconds, goals, style, onDone)
	if not instance then
		return nil
	end
	local info = TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local ok, playing = pcall(function()
		return TweenService:Create(instance, info, goals)
	end)
	if not ok or not playing then
		return nil
	end
	if type(onDone) == "function" then
		playing.Completed:Connect(onDone)
	end
	playing:Play()
	return playing
end

local function attachPress(button)
	if not button then
		return
	end
	local pressScale = new("UIScale", { Name = "Press", Scale = 1 }, button)
	local function release()
		tween(pressScale, Config.Anim.Press, { Scale = 1 })
	end
	track(button.InputBegan:Connect(function(input)
		local inputType = input.UserInputType
		if inputType == Enum.UserInputType.MouseButton1 or inputType == Enum.UserInputType.Touch then
			tween(pressScale, Config.Anim.Press, { Scale = Config.Anim.PressScale })
		end
	end))
	track(button.InputEnded:Connect(release))
	track(button.MouseLeave:Connect(release))
end

local function viewportSize()
	local camera = workspace.CurrentCamera
	if camera then
		return camera.ViewportSize
	end
	return Vector2.new(800, 400)
end

local scale
do
	local vp = viewportSize()
	scale = Pure.fitScale(vp.X, vp.Y, Config.Window.Width, Config.Window.Height,
		Config.Window.MinScale, Config.Window.MaxScale)
end

local playerGui = LocalPlayer:WaitForChild("PlayerGui")
local leftover = playerGui:FindFirstChild(Config.GuiName)
if leftover then
	leftover:Destroy()
end

local screenGui = new("ScreenGui", {
	Name = Config.GuiName,
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 1000,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local function reclamp(target, width)
	local vp = viewportSize()
	local x, y = Pure.clampPosition(target.Position.X.Offset, target.Position.Y.Offset, width,
		vp.X, vp.Y, Config.Window.KeepVisible)
	target.Position = UDim2.fromOffset(x, y)
end

local function placeCentered(target, width, height)
	local vp = viewportSize()
	local x, y = Pure.clampPosition((vp.X - width) / 2, (vp.Y - height) / 2, width,
		vp.X, vp.Y, Config.Window.KeepVisible)
	target.Position = UDim2.fromOffset(x, y)
end

local function attachDrag(handle, target, getWidth)
	local state = { moved = false }
	local dragging = false
	local dragInput = nil
	local dragStart = nil
	local startX, startY = 0, 0

	track(handle.InputBegan:Connect(function(input)
		local inputType = input.UserInputType
		if inputType == Enum.UserInputType.MouseButton1 or inputType == Enum.UserInputType.Touch then
			dragging = true
			state.moved = false
			dragStart = input.Position
			startX = target.Position.X.Offset
			startY = target.Position.Y.Offset
			local ended
			ended = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					if ended then
						ended:Disconnect()
					end
				end
			end)
		end
	end))

	track(handle.InputChanged:Connect(function(input)
		local inputType = input.UserInputType
		if inputType == Enum.UserInputType.MouseMovement or inputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end))

	track(UserInputService.InputChanged:Connect(function(input)
		if not dragging or input ~= dragInput then
			return
		end
		local delta = input.Position - dragStart
		if delta.Magnitude > Config.DragThreshold then
			state.moved = true
		end
		if not state.moved then
			return
		end
		local vp = viewportSize()
		local w = type(getWidth) == "function" and getWidth() or Config.Window.Width
		local x, y = Pure.clampPosition(startX + delta.X, startY + delta.Y, w,
			vp.X, vp.Y, Config.Window.KeepVisible)
		target.Position = UDim2.fromOffset(x, y)
	end))

	return state
end

-- ------------------------------------------------------------------ window

local window = new("Frame", {
	Name = "Window",
	Size = UDim2.fromOffset(Config.Window.Width, Config.Window.Height),
	BackgroundColor3 = Palette.Window,
	BackgroundTransparency = 0.04,
	BorderSizePixel = 0,
	Active = true,
	ClipsDescendants = true,
}, screenGui)
local windowScale = new("UIScale", { Scale = scale }, window)
new("UIStroke", { Color = Palette.Stroke, Thickness = 1.5 }, window)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, window)

if hasAsset(Config.Assets.Background) then
	new("ImageLabel", {
		Name = "Background",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = Config.Assets.Background,
		ImageTransparency = 0.35,
		ScaleType = Enum.ScaleType.Crop,
		ZIndex = 1,
	}, window)
end

local Tabs = {
	{ id = "home", icon = "🏠" },
	{ id = "ghost", icon = "👻" },
	{ id = "pin", icon = "📌" },
	{ id = "bolt", icon = "⚡" },
	{ id = "gear", icon = "⚙️" },
	{ id = "scroll", icon = "📜" },
}
local tabIndex, tabCenters = {}, {}
for index, tab in ipairs(Tabs) do
	tabIndex[tab.id] = index
	tabCenters[index] = Pure.tabCenterY(index, #Tabs, Config.Window.TabSize, Config.Window.TabGap, Config.Window.Height)
end

local sidebar = new("Frame", {
	Name = "Sidebar",
	Size = UDim2.new(0, Config.Window.SidebarWidth, 1, 0),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 2,
}, window)
new("UIGradient", { Color = ColorSequence.new(Palette.SidebarFrom, Palette.SidebarTo), Rotation = 0 }, sidebar)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, sidebar)
local tabHighlight = new("Frame", {
	Name = "TabHighlight",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0, tabCenters[1]),
	Size = UDim2.fromOffset(Config.Window.TabSize, Config.Window.TabSize),
	BackgroundColor3 = Palette.TabActive,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 1,
}, sidebar)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, tabHighlight)

local content = new("Frame", {
	Name = "Content",
	Position = UDim2.new(0, Config.Window.SidebarWidth, 0, 0),
	Size = UDim2.new(1, -Config.Window.SidebarWidth, 1, 0),
	BackgroundTransparency = 1,
	ZIndex = 2,
}, window)

local grip = new("Frame", {
	Name = "Grip",
	Size = UDim2.new(1, 0, 0, 16),
	BackgroundTransparency = 1,
	Active = true,
	ZIndex = 4,
}, content)
local gripBar = new("Frame", {
	Name = "Bar",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0, 7),
	Size = UDim2.fromOffset(36, 3),
	BackgroundColor3 = Palette.Muted,
	BackgroundTransparency = 0.45,
	BorderSizePixel = 0,
}, grip)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, gripBar)

local home = new("Frame", {
	Name = "Home",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ZIndex = 2,
}, content)

if hasAsset(Config.Assets.Logo) then
	new("ImageLabel", {
		Name = "Logo",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromScale(0.85, 0.62),
		BackgroundTransparency = 1,
		Image = Config.Assets.Logo,
		ScaleType = Enum.ScaleType.Fit,
	}, home)
else
	local hex = Palette.BrandHex
	new("TextLabel", {
		Name = "Wordmark",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.4),
		Size = UDim2.new(1, -20, 0, 64),
		BackgroundTransparency = 1,
		RichText = true,
		Text = string.format("<font color=\"%s\">{</font>BUR<font color=\"%s\">Z</font>'A<font color=\"%s\">}</font>", hex, hex, hex),
		TextColor3 = Palette.Muted,
		Font = Enum.Font.GothamBlack,
		TextSize = 52,
	}, home)
	new("TextLabel", {
		Name = "Subtitle",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.62),
		Size = UDim2.new(1, -20, 0, 24),
		BackgroundTransparency = 1,
		Text = "SCRIPTER // DEVELOPER",
		TextColor3 = Palette.Brand,
		Font = Enum.Font.GothamBold,
		TextSize = 17,
	}, home)
end

local customSpeedHeader = new("TextLabel", {
	Name = "CustomSpeedHeader",
	LayoutOrder = 0,
	Size = UDim2.new(1, -6, 0, 22),
	BackgroundTransparency = 1,
	Text = "CUSTOM SPEED*",
	TextColor3 = Palette.AccentLight,
	Font = Enum.Font.GothamBlack,
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left,
	Visible = false,
	ZIndex = 2,
}, nil)

local recSetHeader = new("TextLabel", {
	Name = "RekomendasiSetHeader",
	LayoutOrder = 0,
	Size = UDim2.new(1, -6, 0, 22),
	BackgroundTransparency = 1,
	Text = "REKOMENDASI SET",
	TextColor3 = Palette.AccentLight,
	Font = Enum.Font.GothamBlack,
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left,
	Visible = false,
	ZIndex = 2,
}, nil)

local list = new("ScrollingFrame", {
	Name = "Features",
	Position = UDim2.fromOffset(10, 16),
	Size = UDim2.new(1, -20, 1, -56),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = Palette.Muted,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	Active = true,
	Visible = false,
	ZIndex = 2,
}, content)
customSpeedHeader.Parent = list
recSetHeader.Parent = list
new("UIListLayout", { Padding = UDim.new(0, Config.Window.RowGap), SortOrder = Enum.SortOrder.LayoutOrder }, list)

local PinStore = { slots = {}, folder = nil, armed = nil, activeSlot = 1, onChange = nil }
local View = { tab = "home", query = "" }
local pinBoxWidth = Config.Window.Width - Config.Window.SidebarWidth - 20 - 6
local pinBox = new("Frame", {
	Name = "PinBox",
	LayoutOrder = 1000,
	Size = UDim2.fromOffset(pinBoxWidth, Config.Pins.BoxHeight),
	BackgroundColor3 = Palette.PinBox,
	BackgroundTransparency = Palette.PinBoxTransparency,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 2,
}, list)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, pinBox)
local pinSlots, pinStrokes = {}, {}
for index = 1, Config.Pins.Max do
	local x, y = Pure.slotOffset(index, Config.Pins.Rows, Config.Pins.Columns, Config.Pins.Cell,
		Config.Pins.CellGap, pinBoxWidth, Config.Pins.BoxHeight)
	local slot = new("TextButton", {
		Name = "Slot_" .. index,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x + Config.Pins.Cell / 2, y + Config.Pins.Cell / 2),
		Size = UDim2.fromOffset(Config.Pins.Cell, Config.Pins.Cell),
		BackgroundColor3 = Palette.PinRed,
		BackgroundTransparency = 0.8,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = tostring(index),
		TextColor3 = Palette.Text,
		TextTransparency = 0.5,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		ZIndex = 2,
	}, pinBox)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, slot)
	pinStrokes[index] = new("UIStroke", {
		Color = Palette.Text,
		Thickness = 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Transparency = 1,
	}, slot)
	attachPress(slot)
	pinSlots[index] = slot
	track(slot.Activated:Connect(function()
		PinStore.activeSlot = index
		PinStore.tap(index)
	end))
end

local tabHint = new("TextLabel", {
	Name = "Hint",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 2),
	Size = UDim2.fromOffset(170, 14),
	BackgroundTransparency = 1,
	Text = "",
	TextColor3 = Palette.HintText,
	Font = Enum.Font.GothamMedium,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Right,
	Visible = false,
	ZIndex = 5,
}, content)

local function updateHint()
	local text = nil
	if Pure.trim(View.query) == "" then
		if View.tab == "pin" then
			text = Pure.pinCountText(PinStore.count(), Config.Pins.Max)
		elseif View.tab == "bolt" then
			text = Pure.speedHintText(Config.Speed.Max)
		elseif View.tab == "gear" then
			text = "CUSTOM SPEED*"
		elseif View.tab == "scroll" then
			text = "REKOMENDASI SET"
		end
	end
	tabHint.Visible = text ~= nil
	if text then
		tabHint.Text = text
	end
end

local emptyLabel = new("TextLabel", {
	Name = "Empty",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.45, 0),
	Size = UDim2.new(1, -40, 0, 40),
	BackgroundTransparency = 1,
	Text = "",
	TextColor3 = Palette.Muted,
	Font = Enum.Font.GothamMedium,
	TextSize = 14,
	TextWrapped = true,
	Visible = false,
	ZIndex = 2,
}, content)

local searchBar = new("Frame", {
	Name = "SearchBar",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -8),
	Size = UDim2.new(0.8, 0, 0, 28),
	BackgroundColor3 = Palette.Search,
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
	ZIndex = 3,
}, content)
new("TextLabel", {
	Name = "Icon",
	Size = UDim2.fromOffset(28, 28),
	BackgroundTransparency = 1,
	Text = "🔍",
	TextSize = 16,
	Font = Enum.Font.SourceSans,
	TextColor3 = Palette.Text,
	ZIndex = 3,
}, searchBar)
local searchBox = new("TextBox", {
	Name = "Input",
	Position = UDim2.fromOffset(30, 0),
	Size = UDim2.new(1, -34, 1, 0),
	BackgroundTransparency = 1,
	ClearTextOnFocus = false,
	Text = "",
	PlaceholderText = "search feature...",
	PlaceholderColor3 = Palette.SearchPlaceholder,
	TextColor3 = Palette.Text,
	TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamMedium,
	TextSize = 15,
	ZIndex = 3,
}, searchBar)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, searchBar)
local searchStroke = new("UIStroke", { Color = Palette.Accent, Thickness = 1.5, Transparency = 1 }, searchBar)
track(searchBox.Focused:Connect(function()
	tween(searchStroke, Config.Anim.Fast, { Transparency = 0 })
	tween(searchBar, Config.Anim.Fast, { BackgroundTransparency = 0 })
end))
track(searchBox.FocusLost:Connect(function()
	tween(searchStroke, Config.Anim.Fast, { Transparency = 1 })
	tween(searchBar, Config.Anim.Fast, { BackgroundTransparency = 0.1 })
end))

-- ------------------------------------------------------------ player picker

local picker = new("Frame", {
	Name = "Picker",
	Size = UDim2.fromOffset(Config.Picker.Width, Config.Picker.Height),
	BackgroundColor3 = Palette.Window,
	BackgroundTransparency = 0.04,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
	ZIndex = 5,
}, screenGui)
local pickerScale = new("UIScale", { Scale = scale }, picker)
new("UIStroke", { Color = Palette.Stroke, Thickness = 1 }, picker)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, picker)

local pickerTitleBar = new("Frame", {
	Name = "TitleBar",
	Size = UDim2.new(1, 0, 0, 32),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Active = true,
}, picker)
new("UIGradient", { Color = ColorSequence.new(Palette.SidebarFrom, Palette.SidebarTo), Rotation = 0 }, pickerTitleBar)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, pickerTitleBar)
local pickerTitle = new("TextLabel", {
	Name = "Title",
	Position = UDim2.fromOffset(10, 0),
	Size = UDim2.new(1, -48, 1, 0),
	BackgroundTransparency = 1,
	Text = "",
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
}, pickerTitleBar)
local pickerClose = new("TextButton", {
	Name = "Close",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -4, 0.5, 0),
	Size = UDim2.fromOffset(26, 26),
	BackgroundTransparency = 1,
	Text = "X",
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 16,
}, pickerTitleBar)
local pickerList = new("ScrollingFrame", {
	Name = "Players",
	Position = UDim2.fromOffset(6, 38),
	Size = UDim2.new(1, -12, 1, -44),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = Palette.Muted,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	Active = true,
}, picker)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, pickerList)
local pickerEmpty = new("TextLabel", {
	Name = "Empty",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(1, -24, 0, 40),
	BackgroundTransparency = 1,
	Text = "No other players in this server",
	TextColor3 = Palette.Muted,
	Font = Enum.Font.GothamMedium,
	TextSize = 14,
	TextWrapped = true,
	Visible = false,
}, picker)

local Picker = { owner = nil, onPick = nil, onCancel = nil }
local playerButtons = {}

function Picker.refresh()
	for _, button in ipairs(playerButtons) do
		button:Destroy()
	end
	playerButtons = {}

	local others = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer then
			table.insert(others, player)
		end
	end
	table.sort(others, function(a, b)
		return Pure.nameLess(a.DisplayName, a.Name, b.DisplayName, b.Name)
	end)

	for index, player in ipairs(others) do
		local button = new("TextButton", {
			Name = "Player_" .. player.Name,
			LayoutOrder = index,
			Size = UDim2.new(1, -6, 0, 30),
			BackgroundColor3 = Palette.Row,
			BorderSizePixel = 0,
			Text = Pure.playerLabel(player.DisplayName, player.Name),
			TextColor3 = Palette.Text,
			Font = Enum.Font.GothamMedium,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, pickerList)
		new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8) }, button)
		new("UICorner", { CornerRadius = UDim.new(0, 6) }, button)
		button.Activated:Connect(function()
			Picker.choose(player)
		end)
		table.insert(playerButtons, button)
	end
	pickerEmpty.Visible = #others == 0
end

function Picker.open(owner, title, onPick, onCancel)
	Picker.owner, Picker.onPick, Picker.onCancel = owner, onPick, onCancel
	pickerTitle.Text = title
	Picker.refresh()
	picker.Visible = true
end

function Picker.close()
	Picker.owner, Picker.onPick, Picker.onCancel = nil, nil, nil
	picker.Visible = false
end

function Picker.closeFor(owner)
	if Picker.owner == owner then
		Picker.close()
	end
end

function Picker.choose(player)
	local onPick = Picker.onPick
	if type(onPick) ~= "function" then
		return
	end
	if player.Parent ~= Players then
		Picker.refresh()
		return
	end
	Picker.close()
	onPick(player)
end

function Picker.cancel()
	local onCancel = Picker.onCancel
	Picker.close()
	if type(onCancel) == "function" then
		onCancel()
	end
end

track(pickerClose.Activated:Connect(Picker.cancel))

local function refreshPickerIfOpen()
	if picker.Visible then
		Picker.refresh()
	end
end
track(Players.PlayerAdded:Connect(function()
	task.delay(0.2, refreshPickerIfOpen)
end))
track(Players.PlayerRemoving:Connect(function()
	task.delay(0.2, refreshPickerIfOpen)
end))

-- --------------------------------------------------- floating item picker

local ItemState = {
	selectedOrder = {},
	selectedSet = {},
	running = false,
	paused = false,
	activeIndex = nil,
	onSelectionChanged = nil,
	onStateChanged = nil,
}

local function notifySelectionChanged()
	if type(ItemState.onSelectionChanged) == "function" then
		ItemState.onSelectionChanged(ItemState.selectedOrder)
	end
end

local function notifyStateChanged()
	if type(ItemState.onStateChanged) == "function" then
		ItemState.onStateChanged(ItemState.running, ItemState.paused)
	end
end

local function getOwnedItems()
	local listOut, seen = {}, {}
	local function collect(container)
		if not container then
			return
		end
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Tool") and not seen[child.Name] then
				seen[child.Name] = true
				table.insert(listOut, child.Name)
			end
		end
	end
	collect(LocalPlayer:FindFirstChild("Backpack"))
	collect(LocalPlayer.Character)
	table.sort(listOut, function(a, b)
		return string.lower(a) < string.lower(b)
	end)
	return listOut
end

local itemFloating = new("Frame", {
	Name = "FloatingItemPicker",
	Size = UDim2.fromOffset(Config.ItemPicker.Width, Config.ItemPicker.Height),
	BackgroundColor3 = Palette.Window,
	BackgroundTransparency = 0.03,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
	ZIndex = 7,
}, screenGui)
local itemFloatingScale = new("UIScale", { Scale = scale }, itemFloating)
new("UIStroke", { Color = Palette.Accent, Thickness = 1.2 }, itemFloating)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, itemFloating)

local itemTitleBar = new("Frame", {
	Name = "TitleBar",
	Size = UDim2.new(1, 0, 0, 30),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 7,
}, itemFloating)
new("UIGradient", { Color = ColorSequence.new(Palette.SidebarFrom, Palette.SidebarTo), Rotation = 0 }, itemTitleBar)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, itemTitleBar)

local itemTitleLabel = new("TextLabel", {
	Name = "Title",
	Position = UDim2.fromOffset(10, 0),
	Size = UDim2.new(1, -66, 1, 0),
	BackgroundTransparency = 1,
	Text = "pilih item mu (0/6)",
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	ZIndex = 8,
}, itemTitleBar)

local itemClearBtn = new("TextButton", {
	Name = "Clear",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -32, 0.5, 0),
	Size = UDim2.fromOffset(34, 20),
	BackgroundColor3 = Palette.SwitchOff,
	BorderSizePixel = 0,
	Text = "CLR",
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 10,
	ZIndex = 8,
}, itemTitleBar)
new("UICorner", { CornerRadius = UDim.new(0, 5) }, itemClearBtn)

local itemCloseBtn = new("TextButton", {
	Name = "Close",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -4, 0.5, 0),
	Size = UDim2.fromOffset(22, 22),
	BackgroundTransparency = 1,
	Text = "X",
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	ZIndex = 8,
}, itemTitleBar)

local itemScroll = new("ScrollingFrame", {
	Name = "Items",
	Position = UDim2.fromOffset(6, 36),
	Size = UDim2.new(1, -12, 1, -42),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = Palette.Muted,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	Active = true,
	ZIndex = 7,
}, itemFloating)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, itemScroll)

local itemEmptyLabel = new("TextLabel", {
	Name = "Empty",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.55, 0),
	Size = UDim2.new(1, -20, 0, 36),
	BackgroundTransparency = 1,
	Text = "Tidak ada item di Backpack / Character",
	TextColor3 = Palette.Muted,
	Font = Enum.Font.GothamMedium,
	TextSize = 12,
	TextWrapped = true,
	Visible = false,
	ZIndex = 8,
}, itemFloating)

local itemButtons = {}

local function refreshFloatingItems()
	for _, btn in ipairs(itemButtons) do
		btn:Destroy()
	end
	itemButtons = {}

	local items = getOwnedItems()
	itemTitleLabel.Text = string.format("pilih item mu (%d/%d)", #ItemState.selectedOrder, Config.ItemPicker.MaxSelected)
	itemEmptyLabel.Visible = #items == 0

	for idx, itemName in ipairs(items) do
		local isPicked = ItemState.selectedSet[itemName] == true
		local orderPos = nil
		if isPicked then
			for i, name in ipairs(ItemState.selectedOrder) do
				if name == itemName then
					orderPos = i
					break
				end
			end
		end

		local btn = new("TextButton", {
			Name = "Item_" .. tostring(idx),
			LayoutOrder = idx,
			Size = UDim2.new(1, -4, 0, 28),
			BackgroundColor3 = isPicked and Palette.SelectedRow or Palette.Row,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = isPicked and string.format("[%d] %s", orderPos, itemName) or itemName,
			TextColor3 = Palette.Text,
			Font = isPicked and Enum.Font.GothamBold or Enum.Font.GothamMedium,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 8,
		}, itemScroll)
		new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, btn)
		new("UICorner", { CornerRadius = UDim.new(0, 5) }, btn)
		attachPress(btn)

		track(btn.Activated:Connect(function()
			if ItemState.selectedSet[itemName] then
				ItemState.selectedSet[itemName] = nil
				for i = #ItemState.selectedOrder, 1, -1 do
					if ItemState.selectedOrder[i] == itemName then
						table.remove(ItemState.selectedOrder, i)
					end
				end
				notifySelectionChanged()
				refreshFloatingItems()
				return
			end

			if #ItemState.selectedOrder >= Config.ItemPicker.MaxSelected then
				notify("Auto Switch", string.format("Maksimal pilihan %d item", Config.ItemPicker.MaxSelected))
				return
			end

			ItemState.selectedSet[itemName] = true
			table.insert(ItemState.selectedOrder, itemName)
			notifySelectionChanged()
			refreshFloatingItems()
		end))

		table.insert(itemButtons, btn)
	end
end

local function toggleFloatingItemPicker()
	local nextVisible = not itemFloating.Visible
	if nextVisible then
		refreshFloatingItems()
	end
	itemFloating.Visible = nextVisible
end

track(itemCloseBtn.Activated:Connect(function()
	itemFloating.Visible = false
end))

track(itemClearBtn.Activated:Connect(function()
	ItemState.selectedOrder = {}
	ItemState.selectedSet = {}
	ItemState.activeIndex = nil
	notifySelectionChanged()
	refreshFloatingItems()
end))

-- ----------------------------------------------------------- feature core

local Session = {}
Session.__index = Session

function Session.new()
	return setmetatable({ cancelled = false, connections = {}, cleanups = {} }, Session)
end

function Session:connect(signal, handler)
	local connection = signal:Connect(handler)
	table.insert(self.connections, connection)
	return connection
end

function Session:onCleanup(fn)
	if type(fn) == "function" then
		table.insert(self.cleanups, fn)
	end
end

function Session:cancel()
	if self.cancelled then
		return
	end
	self.cancelled = true
	for _, connection in ipairs(self.connections) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	self.connections = {}
	for i = #self.cleanups, 1, -1 do
		local ok, err = pcall(self.cleanups[i])
		if not ok then
			warn("[Burza] cleanup failed: " .. tostring(err))
		end
	end
	self.cleanups = {}
end

local Manager = { features = {}, byId = {} }

function Manager.register(feature)
	feature.enabled = false
	table.insert(Manager.features, feature)
	Manager.byId[feature.id] = feature
end

function Manager.set(id, on)
	local feature = Manager.byId[id]
	if not feature or feature.enabled == on then
		return
	end
	if on then
		feature.enabled = true
		for _, other in ipairs(Manager.features) do
			if other ~= feature and other.enabled and other.group == feature.group then
				Manager.set(other.id, false)
			end
		end
		if feature.ui and type(feature.ui.setOn) == "function" then
			feature.ui.setOn(true)
		end
		local ok, err = pcall(feature.start)
		if not ok then
			warn("[Burza] " .. tostring(feature.name) .. " failed to start: " .. tostring(err))
			notify("Burza", tostring(feature.name) .. " failed to start")
			feature.enabled = false
			if feature.ui and type(feature.ui.setOn) == "function" then
				feature.ui.setOn(false)
			end
			if type(feature.stop) == "function" then
				pcall(feature.stop)
			end
		end
	else
		feature.enabled = false
		if feature.ui and type(feature.ui.setOn) == "function" then
			feature.ui.setOn(false)
		end
		if type(feature.stop) == "function" then
			local ok, err = pcall(feature.stop)
			if not ok then
				warn("[Burza] " .. tostring(feature.name) .. " failed to stop cleanly: " .. tostring(err))
			end
		end
	end
end

function Manager.stopAll()
	for _, feature in ipairs(Manager.features) do
		if feature.enabled then
			Manager.set(feature.id, false)
		end
	end
end

-- ----------------------------------------------------------------- movement

local customSpeed = Pure.clampSpeed(Config.Move.CustomSpeedDefault, Config.Move.CustomSpeedMin,
	Config.Move.CustomSpeedMax)
local customHighJump = Config.Jump.Default
local switchInterval = Config.Switch.DefaultInterval

local function getParts(player)
	if not player then
		return nil
	end
	local character = player.Character
	if not character or not character.Parent then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") or humanoid.Health <= 0 then
		return nil
	end
	local p = root.Position
	if not Pure.isSaneVector(p.X, p.Y, p.Z, Config.Move.MaxCoordinate) then
		return nil
	end
	return character, humanoid, root
end

local SpeedControl = {
	Changer = 1,
	Sprint = 2,
	claims = {},
	counter = 0,
	humanoid = nil,
	original = nil,
	applied = nil,
	connection = nil,
}

local function topClaim()
	local best = nil
	for _, claim in pairs(SpeedControl.claims) do
		if not best or claim.priority > best.priority
			or (claim.priority == best.priority and claim.order > best.order) then
			best = claim
		end
	end
	return best
end

local function enforceSpeed()
	local _, humanoid = getParts(LocalPlayer)
	if not humanoid then
		return
	end
	if humanoid ~= SpeedControl.humanoid then
		SpeedControl.humanoid = humanoid
		SpeedControl.original = humanoid.WalkSpeed
		SpeedControl.applied = nil
	end
	local claim = topClaim()
	if not claim or type(claim.value) ~= "function" then
		return
	end
	local wanted = claim.value()
	if wanted and humanoid.WalkSpeed ~= wanted then
		humanoid.WalkSpeed = wanted
	end
	SpeedControl.applied = wanted
end

function SpeedControl.claim(owner, priority, value)
	SpeedControl.counter = SpeedControl.counter + 1
	SpeedControl.claims[owner] = { priority = priority, order = SpeedControl.counter, value = value }
	if not SpeedControl.connection then
		SpeedControl.humanoid = nil
		SpeedControl.connection = RunService.Heartbeat:Connect(enforceSpeed)
	end
	enforceSpeed()
end

function SpeedControl.release(owner)
	if not SpeedControl.claims[owner] then
		return
	end
	SpeedControl.claims[owner] = nil
	if next(SpeedControl.claims) ~= nil then
		enforceSpeed()
		return
	end
	if SpeedControl.connection then
		SpeedControl.connection:Disconnect()
		SpeedControl.connection = nil
	end
	local humanoid = SpeedControl.humanoid
	if humanoid and humanoid.Parent and SpeedControl.original and humanoid.WalkSpeed == SpeedControl.applied then
		humanoid.WalkSpeed = SpeedControl.original
	end
	SpeedControl.humanoid, SpeedControl.original, SpeedControl.applied = nil, nil, nil
end

function SpeedControl.releaseAll()
	local owners = {}
	for owner in pairs(SpeedControl.claims) do
		owners[#owners + 1] = owner
	end
	for _, owner in ipairs(owners) do
		SpeedControl.release(owner)
	end
end

local function applyJumpPower(humanoid, jumpVal)
	if not humanoid or not Pure.isFinite(jumpVal) then
		return
	end
	pcall(function()
		if humanoid.UseJumpPower then
			humanoid.JumpPower = jumpVal
		else
			humanoid.JumpHeight = math.clamp(jumpVal / 4, 1, 250)
		end
	end)
end

local function teleportNear(character, root, targetRoot)
	character:PivotTo(targetRoot.CFrame * CFrame.new(Config.Move.TeleportOffset))
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

local function teleportTo(character, root, position)
	character:PivotTo(CFrame.new(position))
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

-- ---------------------------------------------------------------------- pins

do
	local leftover = workspace:FindFirstChild(Config.Pins.FolderName)
	if leftover then
		leftover:Destroy()
	end
end

function PinStore.getFolder()
	if not PinStore.folder or not PinStore.folder.Parent then
		PinStore.folder = new("Folder", { Name = Config.Pins.FolderName }, workspace)
	end
	return PinStore.folder
end

local function findGround(character, root)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, PinStore.getFolder() }
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -Config.Pins.GroundProbe, 0), params)
	if hit then
		return hit.Position
	end
	return root.Position - Vector3.new(0, Config.Pins.GroundFallback, 0)
end

local function markerPart(parent, name, props)
	props.Name = name
	props.Anchored = true
	props.CanCollide = false
	props.CanQuery = false
	props.CanTouch = false
	props.CastShadow = false
	props.Material = Enum.Material.Neon
	props.Color = Config.Pins.Marker.Color
	return new("Part", props, parent)
end

local function createMarker(index, ground)
	local look = Config.Pins.Marker
	local model = new("Model", { Name = "Pin_" .. index }, PinStore.getFolder())
	markerPart(model, "Pad", {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, look.PadDiameter, look.PadDiameter),
		CFrame = CFrame.new(ground + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Transparency = 0.4,
	})
	markerPart(model, "Pole", {
		Size = Vector3.new(0.2, look.PoleHeight, 0.2),
		CFrame = CFrame.new(ground + Vector3.new(0, look.PoleHeight / 2, 0)),
	})
	local head = markerPart(model, "Head", {
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(look.HeadSize, look.HeadSize, look.HeadSize),
		CFrame = CFrame.new(ground + Vector3.new(0, look.PoleHeight + look.HeadSize / 2, 0)),
	})
	local label = new("BillboardGui", {
		Name = "Label",
		Adornee = head,
		AlwaysOnTop = true,
		Size = UDim2.fromOffset(44, 44),
		StudsOffset = Vector3.new(0, 2, 0),
	}, model)
	new("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = tostring(index),
		TextColor3 = Palette.Text,
		TextStrokeTransparency = 0,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
	}, label)
	return model
end

function PinStore.count()
	local n = 0
	for index = 1, Config.Pins.Max do
		if PinStore.slots[index] then
			n = n + 1
		end
	end
	return n
end

function PinStore.get(index)
	if not Pure.isValidSlot(index, Config.Pins.Max) then
		return nil
	end
	return PinStore.slots[index]
end

function PinStore.refreshUi()
	local armed = PinStore.armed ~= nil
	for index = 1, Config.Pins.Max do
		local filled = PinStore.slots[index] ~= nil
		tween(pinSlots[index], Config.Anim.Fast, {
			BackgroundTransparency = filled and 0.1 or 0.8,
			TextTransparency = filled and 0 or 0.5,
		})
		tween(pinStrokes[index], Config.Anim.Fast, { Transparency = (armed and filled) and 0 or 1 })
	end
	updateHint()
	if type(PinStore.onChange) == "function" then
		PinStore.onChange()
	end
end

function PinStore.add(character, root)
	local index = Pure.firstFreeSlot(PinStore.slots, Config.Pins.Max)
	if not index then
		return nil, string.format("Pin limit reached (%d/%d)", Config.Pins.Max, Config.Pins.Max)
	end

	local position = root.Position
	local groundOk, ground = pcall(findGround, character, root)
	if not groundOk then
		warn("[Burza] ground probe failed: " .. tostring(ground))
		ground = position - Vector3.new(0, Config.Pins.GroundFallback, 0)
	end
	local markerOk, marker = pcall(createMarker, index, ground)
	if not markerOk then
		warn("[Burza] pin marker failed: " .. tostring(marker))
		local partial = PinStore.getFolder():FindFirstChild("Pin_" .. index)
		if partial then
			partial:Destroy()
		end
		marker = nil
	end

	PinStore.slots[index] = { position = position, marker = marker }
	PinStore.activeSlot = index
	PinStore.refreshUi()
	return index, markerOk
end

function PinStore.remove(index)
	if not Pure.isValidSlot(index, Config.Pins.Max) then
		return false
	end
	local entry = PinStore.slots[index]
	if not entry then
		return false
	end
	if entry.marker then
		pcall(function()
			entry.marker:Destroy()
		end)
	end
	PinStore.slots[index] = nil
	PinStore.refreshUi()
	return true
end

function PinStore.arm(id, go)
	PinStore.armed = { id = id, go = go }
	PinStore.refreshUi()
end

function PinStore.disarm(id)
	if PinStore.armed and PinStore.armed.id == id then
		PinStore.armed = nil
		PinStore.refreshUi()
	end
end

function PinStore.tap(index)
	local armed = PinStore.armed
	if not armed or type(armed.go) ~= "function" then
		notify("Pins", "Turn on a travel mode first")
		return
	end
	local ok, err = pcall(armed.go, index)
	if not ok then
		warn("[Burza] pin travel failed: " .. tostring(err))
		notify("Pins", "Travel failed to start")
	end
end

function PinStore.clear()
	PinStore.armed = nil
	if PinStore.folder then
		PinStore.folder:Destroy()
		PinStore.folder = nil
	end
	PinStore.slots = {}
	if type(PinStore.onChange) == "function" then
		PinStore.onChange()
	end
end

local function followPath(session, ctx)
	local move = Config.Move
	local humanoid = ctx.humanoid
	local path = ctx.path
	local goal = ctx.goal

	ctx.lastComputeAt = os.clock()
	local computed, err = pcall(function()
		path:ComputeAsync(ctx.root.Position, goal)
	end)
	if session.cancelled then
		return "cancelled"
	end
	if not computed then
		return "nopath", tostring(err)
	end
	if path.Status ~= Enum.PathStatus.Success then
		return "nopath", tostring(path.Status)
	end

	local waypoints = path:GetWaypoints()
	local count = #waypoints
	if count < 2 then
		return "nopath", "path has no segments"
	end

	local positions, px, pz, jump = {}, {}, {}, {}
	for i, waypoint in ipairs(waypoints) do
		local position = waypoint.Position
		positions[i] = position
		px[i] = position.X
		pz[i] = position.Z
		jump[i] = waypoint.Action == Enum.PathWaypointAction.Jump
	end

	ctx.blocked = false
	ctx.idx = 2
	if jump[2] then
		humanoid.Jump = true
	end
	humanoid:MoveTo(positions[2])

	local startedAt = os.clock()
	local lastCommand = startedAt
	local anchorPosition, anchorAt = ctx.root.Position, startedAt

	while not session.cancelled do
		local dt = RunService.Heartbeat:Wait()
		if session.cancelled then
			return "cancelled"
		end

		local character, _, root = getParts(LocalPlayer)
		if character ~= ctx.character or not root then
			return "abort", "Your character is gone"
		end
		local status, goalNow, reason = ctx.resolve()
		if status == "gone" then
			return "abort", reason
		end
		if status ~= "ok" then
			return "retry"
		end

		local now = os.clock()
		local rootPosition = root.Position
		if ctx.arrived(rootPosition, goalNow) then
			return "arrived"
		end

		local reach = Pure.reachThreshold(move.WaypointReach, humanoid.WalkSpeed, dt)
		local newIdx, needJump = Pure.advanceIndex(px, pz, jump, count, ctx.idx,
			rootPosition.X, rootPosition.Z, reach)
		if newIdx ~= ctx.idx then
			ctx.idx = newIdx
			if newIdx <= count then
				humanoid:MoveTo(positions[newIdx])
				lastCommand = now
			end
		end
		if needJump then
			humanoid.Jump = true
		end

		local stuckElapsed = now - anchorAt
		local reason2 = Pure.decideRepath({
			idx = ctx.idx,
			count = count,
			blocked = ctx.blocked,
			targetMoved = (goalNow - goal).Magnitude,
			age = now - startedAt,
			stuckElapsed = stuckElapsed,
			stuckMoved = (rootPosition - anchorPosition).Magnitude,
		}, move)
		if reason2 then
			if reason2 == "stuck" then
				humanoid.Jump = true
			end
			return "retry"
		end
		if stuckElapsed >= move.StuckWindow then
			anchorPosition, anchorAt = rootPosition, now
		end
		if now - lastCommand >= 0.25 and ctx.idx <= count then
			humanoid:MoveTo(positions[ctx.idx])
			lastCommand = now
		end
	end
	return "cancelled"
end

local function runSprint(session, featureId, ctx)
	local move = Config.Move
	local failures = 0

	local function finish(message)
		if message then
			notify("Sprint", message)
		end
		Manager.set(featureId, false)
	end

	while not session.cancelled do
		local character, _, root = getParts(LocalPlayer)
		if character ~= ctx.character or not root then
			return finish("Your character is gone")
		end

		local status, goalNow, reason = ctx.resolve()
		if status == "gone" then
			return finish(reason)
		end
		if status ~= "ok" then
			ctx.missingSince = ctx.missingSince or os.clock()
			if os.clock() - ctx.missingSince > move.TargetMissingTimeout then
				return finish(ctx.missingMessage)
			end
			task.wait(0.25)
		else
			ctx.missingSince = nil
			ctx.root, ctx.goal = root, goalNow
			if ctx.arrived(root.Position, goalNow) then
				return finish(ctx.arrivedMessage)
			end

			local sinceCompute = os.clock() - ctx.lastComputeAt
			if sinceCompute < move.MinRepathInterval then
				task.wait(move.MinRepathInterval - sinceCompute)
			end
			if session.cancelled then
				return
			end

			local result, info = followPath(session, ctx)
			if result == "arrived" then
				return finish(ctx.arrivedMessage)
			elseif result == "abort" then
				return finish(info)
			elseif result == "nopath" then
				failures = failures + 1
				if failures >= move.MaxPathFailures then
					return finish("No path to " .. ctx.label .. " (" .. tostring(info) .. ")")
				end
				task.wait(move.FailRetryDelay)
			elseif result == "retry" then
				failures = 0
			else
				return
			end
		end
	end
end

-- ----------------------------------------------------------------- features

local function makeSessionSlot()
	local slot = { session = nil }
	function slot.stop()
		local active = slot.session
		if active then
			slot.session = nil
			active:cancel()
		end
	end
	return slot
end

local function beginSprint(feature, slot, getSpeed, trip)
	local character, humanoid, root = getParts(LocalPlayer)
	if not character then
		notify("Sprint", "Your character is not ready")
		return false
	end

	local active = Session.new()
	slot.session = active
	local ctx = {
		character = character,
		humanoid = humanoid,
		root = root,
		goal = root.Position,
		path = PathfindingService:CreatePath(Config.Move.Agent),
		blocked = false,
		idx = 2,
		lastComputeAt = -math.huge,
		missingSince = nil,
		label = trip.label,
		resolve = trip.resolve,
		arrived = trip.arrived,
		arrivedMessage = trip.arrivedMessage,
		missingMessage = trip.missingMessage,
	}
	active:connect(ctx.path.Blocked, function(blockedIndex)
		if blockedIndex >= ctx.idx then
			ctx.blocked = true
		end
	end)
	active:onCleanup(function()
		SpeedControl.release(ctx)
		local currentCharacter = humanoid.Parent
		if not currentCharacter then
			return
		end
		local currentRoot = currentCharacter:FindFirstChild("HumanoidRootPart")
		if currentRoot then
			humanoid:MoveTo(currentRoot.Position)
		end
	end)

	if getSpeed then
		SpeedControl.claim(ctx, SpeedControl.Sprint, getSpeed)
	end

	task.spawn(function()
		local ok, err = pcall(runSprint, active, feature.id, ctx)
		if not ok then
			warn("[Burza] sprint error: " .. tostring(err))
			notify("Sprint", "Stopped because of an internal error")
			Manager.set(feature.id, false)
		end
	end)
	return true
end

local function makeSprintFeature(def)
	local feature = {
		id = def.id,
		category = "ghost",
		group = "movement",
		name = def.name,
		keywords = def.keywords,
	}
	local slot = makeSessionSlot()

	local function begin(target)
		local trip = {
			label = target.Name,
			resolve = function()
				if target.Parent ~= Players then
					return "gone", nil, target.Name .. " left the game"
				end
				local _, _, targetRoot = getParts(target)
				if not targetRoot then
					return "missing"
				end
				return "ok", targetRoot.Position
			end,
			arrived = function(rootPosition, goalPosition)
				return (rootPosition - goalPosition).Magnitude <= Config.Move.ArriveDistance
			end,
			arrivedMessage = "Arrived at " .. target.Name,
			missingMessage = target.Name .. " has no character",
		}
		if not beginSprint(feature, slot, def.getSpeed, trip) then
			Manager.set(feature.id, false)
		end
	end

	function feature.start()
		Picker.open(feature.id, feature.name, begin, function()
			Manager.set(feature.id, false)
		end)
	end

	function feature.stop()
		Picker.closeFor(feature.id)
		slot.stop()
	end

	return feature
end

local function makeTeleportOnceFeature()
	local feature = {
		id = "tp_once",
		category = "ghost",
		group = "movement",
		name = "tp to player (1×)",
		keywords = "teleport tp warp player once sekali 1x",
	}

	function feature.start()
		Picker.open(feature.id, feature.name, function(target)
			local character, _, root = getParts(LocalPlayer)
			local _, _, targetRoot = getParts(target)
			if not character then
				notify("TP", "Your character is not ready")
			elseif not targetRoot then
				notify("TP", target.Name .. " has no character")
			else
				teleportNear(character, root, targetRoot)
			end
			Manager.set(feature.id, false)
		end, function()
			Manager.set(feature.id, false)
		end)
	end

	function feature.stop()
		Picker.closeFor(feature.id)
	end

	return feature
end

local function makeTeleportSpamFeature()
	local feature = {
		id = "tp_spam",
		category = "ghost",
		group = "movement",
		name = "tp to player (spam)",
		keywords = "teleport tp warp player spam terus continuous loop",
	}
	local session = nil

	local function begin(target)
		local active = Session.new()
		session = active
		local elapsed = 0
		local missingSince = nil

		local function tick(dt)
			elapsed = elapsed + dt
			if elapsed < Config.Move.SpamInterval then
				return
			end
			elapsed = 0

			if target.Parent ~= Players then
				notify("TP spam", target.Name .. " left the game")
				Manager.set(feature.id, false)
				return
			end
			local character, _, root = getParts(LocalPlayer)
			local _, _, targetRoot = getParts(target)
			if character and targetRoot then
				missingSince = nil
				teleportNear(character, root, targetRoot)
				return
			end
			missingSince = missingSince or os.clock()
			if os.clock() - missingSince > Config.Move.TargetMissingTimeout then
				notify("TP spam", character and (target.Name .. " has no character") or "Your character is gone")
				Manager.set(feature.id, false)
			end
		end

		active:connect(RunService.Heartbeat, function(dt)
			local ok, err = pcall(tick, dt)
			if not ok then
				warn("[Burza] tp spam error: " .. tostring(err))
				notify("TP spam", "Stopped because of an internal error")
				Manager.set(feature.id, false)
			end
		end)
		active:onCleanup(function()
			local _, _, root = getParts(LocalPlayer)
			if root then
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
			end
		end)
	end

	function feature.start()
		Picker.open(feature.id, feature.name, begin, function()
			Manager.set(feature.id, false)
		end)
	end

	function feature.stop()
		Picker.closeFor(feature.id)
		if session then
			local active = session
			session = nil
			active:cancel()
		end
	end

	return feature
end

local function runPinTeleport(session, featureId, index)
	local cfg = Config.Pins
	local label = "pin " .. index
	local firstCharacter = nil
	local standingSince = nil
	local lastTeleportAt = -math.huge
	local tries = 0

	local function finish(message)
		notify("TP", message)
		if featureId then
			Manager.set(featureId, false)
		end
	end

	while not session.cancelled do
		local character, _, root = getParts(LocalPlayer)
		if not character then
			return finish("Your character is gone")
		end
		firstCharacter = firstCharacter or character
		if character ~= firstCharacter then
			return finish("Your character is gone")
		end
		local now = os.clock()
		local pinEntry = PinStore.get(index)
		if not pinEntry then
			return finish(label .. " was removed")
		end
		local rootPosition, pinPosition = root.Position, pinEntry.position
		local standing = Pure.isStanding(pinPosition.X - rootPosition.X, pinPosition.Y - rootPosition.Y,
			pinPosition.Z - rootPosition.Z, cfg.StandRadius, cfg.StandHeight)
		if standing then
			standingSince = standingSince or now
		else
			standingSince = nil
		end

		local action = Pure.pinTeleportStep(standing, standingSince and (now - standingSince) or 0,
			now - lastTeleportAt, tries, cfg)
		if action == "done" then
			return finish("Standing on " .. label)
		elseif action == "fail" then
			return finish(string.format("Could not stay on %s after %d tries", label, tries))
		elseif action == "teleport" then
			tries = tries + 1
			lastTeleportAt = now
			teleportTo(character, root, pinPosition)
		end
		RunService.Heartbeat:Wait()
	end
end

local function makePinHereFeature()
	local feature = {
		id = "pin_here",
		category = "pin",
		group = "pin_add",
		name = "pin here",
		keywords = "pin in here tandai tanda lokasi tambah add mark marker",
		actionLabel = "place",
	}

	function feature.start()
		local character, _, root = getParts(LocalPlayer)
		if not character then
			notify("Pins", "Your character is not ready")
		else
			local index, info = PinStore.add(character, root)
			if not index then
				notify("Pins", info)
			elseif info then
				notify("Pins", string.format("Pin %d placed (%d/%d)", index, PinStore.count(), Config.Pins.Max))
			else
				notify("Pins", string.format("Pin %d placed (%d/%d), but its marker could not be drawn",
					index, PinStore.count(), Config.Pins.Max))
			end
		end
		Manager.set(feature.id, false)
	end

	function feature.stop() end

	return feature
end

local function makePinSprintFeature(def)
	local feature = {
		id = def.id,
		category = "pin",
		group = "movement",
		name = def.name,
		keywords = def.keywords,
	}
	local slot = makeSessionSlot()

	local function go(index)
		if not PinStore.get(index) then
			notify("Pins", "Pin " .. index .. " is empty")
			return
		end
		slot.stop()
		local label = "pin " .. index
		local trip = {
			label = label,
			resolve = function()
				local entry = PinStore.get(index)
				if not entry then
					return "gone", nil, label .. " was removed"
				end
				return "ok", entry.position
			end,
			arrived = function(rootPosition, goalPosition)
				return Pure.isStanding(goalPosition.X - rootPosition.X, goalPosition.Y - rootPosition.Y,
					goalPosition.Z - rootPosition.Z, Config.Pins.StandRadius, Config.Pins.StandHeight)
			end,
			arrivedMessage = "Standing on " .. label,
		}
		if not beginSprint(feature, slot, def.getSpeed, trip) then
			Manager.set(feature.id, false)
		end
	end

	function feature.start()
		PinStore.arm(feature.id, go)
	end

	function feature.stop()
		PinStore.disarm(feature.id)
		slot.stop()
	end

	return feature
end

local function makePinTeleportFeature()
	local feature = {
		id = "pin_tp",
		category = "pin",
		group = "movement",
		name = "tp to pin",
		keywords = "teleport tp warp pin tanda",
	}
	local slot = makeSessionSlot()

	local function go(index)
		if not PinStore.get(index) then
			notify("Pins", "Pin " .. index .. " is empty")
			return
		end
		slot.stop()
		local active = Session.new()
		slot.session = active
		task.spawn(function()
			local ok, err = pcall(runPinTeleport, active, feature.id, index)
			if not ok then
				warn("[Burza] pin teleport error: " .. tostring(err))
				notify("TP", "Stopped because of an internal error")
				Manager.set(feature.id, false)
			end
		end)
	end

	function feature.start()
		PinStore.arm(feature.id, go)
	end

	function feature.stop()
		PinStore.disarm(feature.id)
		slot.stop()
	end

	return feature
end

-- --------------------------------------------------------------- menu 3 (bolt)

local Speed = { value = nil }

local function makeSpeedFeature()
	local feature = {
		id = "speed",
		category = "bolt",
		group = "speed",
		name = "ubah kecepatan",
		keywords = "speed kecepatan walkspeed ubah change",
	}

	local function commit(text)
		local value, clamped = Pure.parseSpeed(text, Config.Speed.Min, Config.Speed.Max)
		if not value then
			if Pure.trim(text) ~= "" then
				notify("Speed", string.format("Type a number from %g to %g", Config.Speed.Min, Config.Speed.Max))
			end
			return Speed.value and Pure.formatNumber(Speed.value) or ""
		end
		Speed.value = value
		if clamped then
			notify("Speed", "Limited to " .. Pure.formatNumber(value))
		end
		return Pure.formatNumber(value)
	end

	feature.input = {
		placeholder = "speed",
		commit = commit,
		read = function()
			return ""
		end,
	}

	function feature.start()
		commit(feature.input.read())
		if not Speed.value then
			notify("Speed", string.format("Type a speed first (%g-%g)", Config.Speed.Min, Config.Speed.Max))
			Manager.set(feature.id, false)
			return
		end
		SpeedControl.claim(feature, SpeedControl.Changer, function()
			return Speed.value
		end)
	end

	function feature.stop()
		SpeedControl.release(feature)
	end

	return feature
end

local cachedControls = nil

local function getControls()
	if cachedControls then
		return cachedControls
	end
	local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
	local module = scripts and scripts:FindFirstChild("PlayerModule")
	if not module then
		return nil
	end
	local ok, controls = pcall(function()
		return require(module):GetControls()
	end)
	if ok and controls then
		cachedControls = controls
	end
	return cachedControls
end

local function readMoveInput(humanoid, cameraCFrame)
	local controls = getControls()
	if controls and type(controls.GetMoveVector) == "function" then
		local ok, vector = pcall(controls.GetMoveVector, controls)
		if ok and vector then
			return vector.X, -vector.Z
		end
	end
	local direction = (humanoid and humanoid.MoveDirection) or Vector3.zero
	local look = cameraCFrame.LookVector
	return Pure.moveInput(direction.X, direction.Z, look.X, look.Z)
end

local function makeFlyFeature()
	local feature = {
		id = "fly",
		category = "bolt",
		group = "movement",
		name = "fly and wall hack (just mobile)",
		keywords = "fly terbang noclip wall tembok hack mobile",
	}
	local slot = makeSessionSlot()

	function feature.start()
		local character, humanoid, root = getParts(LocalPlayer)
		if not character or not humanoid or not root then
			notify("Fly", "Your character is not ready")
			Manager.set(feature.id, false)
			return
		end

		local active = Session.new()
		slot.session = active
		local collide = {}
		local anchorPos = root.Position

		local function noclip()
			for _, part in ipairs(character:GetDescendants()) do
				if part:IsA("BasePart") then
					if collide[part] == nil then
						collide[part] = part.CanCollide
					end
					if part.CanCollide then
						part.CanCollide = false
					end
				end
			end
			local currentChar, _, currentRoot = getParts(LocalPlayer)
			if currentChar == character and currentRoot then
				currentRoot.AssemblyLinearVelocity = Vector3.zero
				currentRoot.AssemblyAngularVelocity = Vector3.zero
			end
		end

		local function step(dt)
			local currentCharacter, currentHumanoid, currentRoot = getParts(LocalPlayer)
			if currentCharacter ~= character or not currentRoot then
				notify("Fly", "Your character is gone")
				Manager.set(feature.id, false)
				return
			end
			currentHumanoid:ChangeState(Enum.HumanoidStateType.Physics)
			local camera = workspace.CurrentCamera
			if not camera then
				return
			end
			local cameraCFrame = camera.CFrame
			local look, rightVector = cameraCFrame.LookVector, cameraCFrame.RightVector
			local right, forward = readMoveInput(currentHumanoid, cameraCFrame)
			local vx, vy, vz = Pure.flyVelocity(right, forward, look.X, look.Y, look.Z,
				rightVector.X, rightVector.Y, rightVector.Z, Speed.value or Config.Fly.DefaultSpeed,
				Config.Fly.DeadZone)

			anchorPos = anchorPos + Vector3.new(vx * dt, vy * dt, vz * dt)
			currentRoot.AssemblyLinearVelocity = Vector3.zero
			currentRoot.AssemblyAngularVelocity = Vector3.zero
			local flatLook = Vector3.new(look.X, 0, look.Z)
			if flatLook.Magnitude > 1e-4 then
				currentRoot.CFrame = CFrame.lookAt(anchorPos, anchorPos + flatLook.Unit)
			else
				currentRoot.CFrame = CFrame.new(anchorPos) * currentRoot.CFrame.Rotation
			end
		end

		noclip()
		humanoid.PlatformStand = true
		active:connect(RunService.Stepped, noclip)
		active:connect(RunService.Heartbeat, function(dt)
			local ok, err = pcall(step, dt)
			if not ok then
				warn("[Burza] fly error: " .. tostring(err))
				notify("Fly", "Stopped because of an internal error")
				Manager.set(feature.id, false)
			end
		end)
		active:onCleanup(function()
			pcall(function()
				humanoid.PlatformStand = false
				humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			end)
			for part, value in pairs(collide) do
				if part and part.Parent then
					part.CanCollide = value
				end
			end
		end)
	end

	function feature.stop()
		slot.stop()
	end

	return feature
end

local function makeInfiniteJumpFeature()
	local feature = {
		id = "inf_jump",
		category = "bolt",
		group = "inf_jump",
		name = "infinite jump",
		keywords = "infinite jump lompat tak terbatas tinggi high jump",
	}
	local slot = makeSessionSlot()

	function feature.start()
		local active = Session.new()
		slot.session = active
		local _, humanoid = getParts(LocalPlayer)
		local prevJumpPower = humanoid and humanoid.JumpPower or nil
		local prevJumpHeight = humanoid and humanoid.JumpHeight or nil
		if humanoid then
			applyJumpPower(humanoid, customHighJump)
		end

		active:connect(UserInputService.JumpRequest, function()
			local _, currentHumanoid = getParts(LocalPlayer)
			if currentHumanoid then
				applyJumpPower(currentHumanoid, customHighJump)
				currentHumanoid:ChangeState(Enum.HumanoidStateType.Jumping)
			end
		end)

		active:onCleanup(function()
			local _, currentHumanoid = getParts(LocalPlayer)
			if currentHumanoid then
				pcall(function()
					if prevJumpPower ~= nil then
						currentHumanoid.JumpPower = prevJumpPower
					end
					if prevJumpHeight ~= nil then
						currentHumanoid.JumpHeight = prevJumpHeight
					end
				end)
			end
		end)
	end

	function feature.stop()
		slot.stop()
	end

	return feature
end

local function makeSweepFeature(def)
	local feature = {
		id = def.id,
		category = "bolt",
		group = def.id,
		name = def.name,
		keywords = def.keywords,
	}
	local slot = makeSessionSlot()
	local restoring = false

	function feature.start()
		if restoring then
			notify(def.title, "Still restoring, try again in a moment")
			Manager.set(feature.id, false)
			return
		end

		local active = Session.new()
		slot.session = active
		local log = {}

		local function set(instance, property, value)
			if not instance then
				return
			end
			local okGet, old = pcall(function()
				return instance[property]
			end)
			if okGet and old ~= value then
				local okSet = pcall(function()
					instance[property] = value
				end)
				if okSet then
					log[#log + 1] = { instance, property, old }
				end
			end
		end
		local function apply(instance)
			if active.cancelled or type(def.apply) ~= "function" then
				return
			end
			pcall(def.apply, instance, set)
		end

		if type(def.globals) == "function" then
			pcall(def.globals, set)
		end
		for _, root in ipairs(def.roots()) do
			active:connect(root.DescendantAdded, apply)
		end

		task.spawn(function()
			local count = 0
			for _, root in ipairs(def.roots()) do
				for _, instance in ipairs(root:GetDescendants()) do
					if active.cancelled then
						return
					end
					apply(instance)
					count = count + 1
					if count % Config.Sweep.BatchSize == 0 then
						RunService.Heartbeat:Wait()
					end
				end
			end
		end)

		active:onCleanup(function()
			restoring = true
			task.spawn(function()
				for i = #log, 1, -1 do
					local entry = log[i]
					pcall(function()
						entry[1][entry[2]] = entry[3]
					end)
					if i % Config.Sweep.BatchSize == 0 then
						RunService.Heartbeat:Wait()
					end
				end
				restoring = false
			end)
		end)
	end

	function feature.stop()
		slot.stop()
	end

	return feature
end

local function reduceGraphics(instance, set)
	if instance:IsA("BasePart") then
		if not instance:IsA("Terrain") then
			set(instance, "Material", Enum.Material.Plastic)
			set(instance, "Reflectance", 0)
			set(instance, "CastShadow", false)
			if instance:IsA("MeshPart") and instance.TextureID ~= "" then
				set(instance, "TextureID", "")
			end
		end
	elseif instance:IsA("Decal") then
		set(instance, "Transparency", 1)
	elseif instance:IsA("ParticleEmitter") or instance:IsA("Trail") or instance:IsA("Beam")
		or instance:IsA("Fire") or instance:IsA("Smoke") or instance:IsA("Sparkles")
		or instance:IsA("Light") or instance:IsA("PostEffect") then
		set(instance, "Enabled", false)
	elseif instance:IsA("ForceField") then
		set(instance, "Visible", false)
	elseif instance:IsA("Atmosphere") then
		set(instance, "Density", 0)
		set(instance, "Haze", 0)
	elseif instance:IsA("SurfaceAppearance") then
		set(instance, "Parent", nil)
	end
end

local function makeFpsBoosterFeature()
	return makeSweepFeature({
		id = "fps_boost",
		title = "FPS",
		name = "fps booster",
		keywords = "fps booster graphics grafik lag texture tekstur effect efek",
		roots = function()
			return { workspace, Lighting }
		end,
		apply = reduceGraphics,
		globals = function(set)
			pcall(function()
				local gs = settings()
				if gs and gs.Rendering then
					set(gs.Rendering, "QualityLevel", Enum.QualityLevel.Level01)
				end
			end)
			set(Lighting, "GlobalShadows", false)
			local terrain = workspace:FindFirstChildOfClass("Terrain")
			if terrain then
				set(terrain, "WaterReflectance", 0)
				set(terrain, "WaterWaveSize", 0)
				set(terrain, "WaterWaveSpeed", 0)
			end
		end,
	})
end

local function makeXRayFeature()
	return makeSweepFeature({
		id = "xray",
		title = "X-Ray",
		name = "X-Ray",
		keywords = "xray x-ray transparan transparent see through tembus pandang",
		roots = function()
			return { workspace }
		end,
		apply = function(instance, set)
			if instance:IsA("BasePart") and not instance:IsA("Terrain") then
				local character = LocalPlayer.Character
				if not (character and instance:IsDescendantOf(character)) then
					set(instance, "LocalTransparencyModifier", Config.XRay.Level)
				end
			end
		end,
	})
end

-- ESP MENU's (Menu 3)
local function makeHoloCharFeature()
	local feature = {
		id = "holo_char",
		category = "bolt",
		group = "holo_char",
		name = "holo char",
		keywords = "holo char hologram esp tembus pandang wallhack karakter avatar",
		sectionHeader = "ESP MENU's",
	}
	local slot = makeSessionSlot()

	function feature.start()
		local active = Session.new()
		slot.session = active
		local folder = new("Folder", { Name = "BurzaHoloChar" }, workspace)
		local highlights = {}
		local savedTrans = {}

		local function applyChar(player)
			if player == LocalPlayer or active.cancelled then
				return
			end
			local char = player.Character
			if not char then
				return
			end
			if not highlights[player] then
				local hl = new("Highlight", {
					Name = "Holo_" .. player.Name,
					Adornee = char,
					FillColor = Config.HoloChar.FillColor,
					OutlineColor = Config.HoloChar.OutlineColor,
					FillTransparency = Config.HoloChar.FillTransparency,
					OutlineTransparency = Config.HoloChar.OutlineTransparency,
					DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
				}, folder)
				highlights[player] = hl
			else
				highlights[player].Adornee = char
			end
			for _, part in ipairs(char:GetDescendants()) do
				if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
					if savedTrans[part] == nil then
						savedTrans[part] = part.LocalTransparencyModifier
					end
					part.LocalTransparencyModifier = Config.HoloChar.PartTransparency
				end
			end
		end

		local function cleanupPlayer(player)
			if highlights[player] then
				highlights[player]:Destroy()
				highlights[player] = nil
			end
		end

		local function bindPlayer(plr)
			if plr == LocalPlayer then
				return
			end
			applyChar(plr)
			active:connect(plr.CharacterAdded, function()
				task.wait(0.1)
				if not active.cancelled then
					applyChar(plr)
				end
			end)
		end

		for _, plr in ipairs(Players:GetPlayers()) do
			bindPlayer(plr)
		end

		active:connect(Players.PlayerAdded, bindPlayer)
		active:connect(Players.PlayerRemoving, cleanupPlayer)

		active:connect(RunService.Heartbeat, function()
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= LocalPlayer and plr.Character then
					applyChar(plr)
				end
			end
		end)

		active:onCleanup(function()
			for part, oldMod in pairs(savedTrans) do
				if part and part.Parent then
					part.LocalTransparencyModifier = oldMod
				end
			end
			folder:Destroy()
		end)
	end

	function feature.stop()
		slot.stop()
	end

	return feature
end

local function makeAthenaCharFeature()
	local feature = {
		id = "athena_char",
		category = "bolt",
		group = "athena_char",
		name = "Athena char",
		keywords = "athena char garis lurus tinggi tracer esp karakter",
	}
	local slot = makeSessionSlot()

	function feature.start()
		local active = Session.new()
		slot.session = active
		local folder = new("Folder", { Name = "BurzaAthenaChar" }, workspace)
		local lines = {}

		local function getOrCreateLine(player)
			if lines[player] and lines[player].part and lines[player].part.Parent then
				return lines[player].part
			end
			local line = new("Part", {
				Name = "AthenaLine_" .. player.Name,
				Anchored = true,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
				CastShadow = false,
				Material = Enum.Material.Neon,
				Color = Config.AthenaChar.BeamColor,
				Transparency = Config.AthenaChar.Transparency,
				Size = Vector3.new(Config.AthenaChar.BeamWidth, Config.AthenaChar.BeamHeight, Config.AthenaChar.BeamWidth),
			}, folder)
			lines[player] = { part = line }
			return line
		end

		active:connect(Players.PlayerRemoving, function(plr)
			if lines[plr] and lines[plr].part then
				lines[plr].part:Destroy()
				lines[plr] = nil
			end
		end)

		active:connect(RunService.Heartbeat, function()
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= LocalPlayer then
					local _, _, root = getParts(plr)
					if root then
						local line = getOrCreateLine(plr)
						local pos = root.Position + Vector3.new(0, Config.AthenaChar.BeamHeight * 0.5 - 2, 0)
						line.CFrame = CFrame.new(pos)
					elseif lines[plr] and lines[plr].part then
						lines[plr].part:Destroy()
						lines[plr] = nil
					end
				end
			end
		end)

		active:onCleanup(function()
			folder:Destroy()
		end)
	end

	function feature.stop()
		slot.stop()
	end

	return feature
end

local function makeHoloNametagFeature()
	local feature = {
		id = "holo_nametag",
		category = "bolt",
		group = "holo_nametag",
		name = "holo nametag",
		keywords = "holo nametag nama user esp jarak jauh tembus pandang",
	}
	local slot = makeSessionSlot()

	function feature.start()
		local active = Session.new()
		slot.session = active
		local folder = new("Folder", { Name = "BurzaHoloNametag" }, workspace)
		local tags = {}

		local function ensureTag(player)
			if player == LocalPlayer then
				return nil
			end
			local char = player.Character
			local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
			if not head or not head:IsA("BasePart") then
				return nil
			end
			local entry = tags[player]
			if not entry or not entry.gui or not entry.gui.Parent then
				local gui = new("BillboardGui", {
					Name = "HoloTag_" .. player.Name,
					Adornee = head,
					AlwaysOnTop = true,
					MaxDistance = Config.HoloNametag.MaxDistance,
					Size = UDim2.fromOffset(180, 28),
					StudsOffset = Vector3.new(0, Config.HoloNametag.OffsetY, 0),
				}, folder)
				local label = new("TextLabel", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					Text = Pure.playerLabel(player.DisplayName, player.Name),
					TextColor3 = Config.HoloNametag.TextColor,
					TextStrokeColor3 = Config.HoloNametag.StrokeColor,
					TextStrokeTransparency = 0,
					Font = Enum.Font.GothamBold,
					TextSize = 14,
					TextScaled = false,
				}, gui)
				entry = { gui = gui, label = label }
				tags[player] = entry
			else
				entry.gui.Adornee = head
			end
			return entry
		end

		active:connect(Players.PlayerRemoving, function(plr)
			if tags[plr] and tags[plr].gui then
				tags[plr].gui:Destroy()
				tags[plr] = nil
			end
		end)

		active:connect(RunService.Heartbeat, function()
			local myChar, _, myRoot = getParts(LocalPlayer)
			local myPos = myRoot and myRoot.Position or nil
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= LocalPlayer then
					local entry = ensureTag(plr)
					local _, _, pRoot = getParts(plr)
					if entry and pRoot then
						if myPos and myChar then
							local dist = math.floor((pRoot.Position - myPos).Magnitude)
							entry.label.Text = string.format("%s [%dm]", Pure.playerLabel(plr.DisplayName, plr.Name), dist)
						else
							entry.label.Text = Pure.playerLabel(plr.DisplayName, plr.Name)
						end
					elseif entry then
						entry.label.Text = Pure.playerLabel(plr.DisplayName, plr.Name)
					end
				end
			end
		end)

		active:onCleanup(function()
			folder:Destroy()
		end)
	end

	function feature.stop()
		slot.stop()
	end

	return feature
end

-- EMOTE MENU's (Menu 3)
local function makeSleepEmoteFeature()
	local feature = {
		id = "sleep_emote",
		category = "bolt",
		group = "emote_pose",
		name = "sleep emote",
		keywords = "sleep emote tidur terlentang pose rebahan",
		sectionHeader = "EMOTE MENU's",
	}
	local slot = makeSessionSlot()

	function feature.start()
		local character, humanoid, root = getParts(LocalPlayer)
		if not character or not humanoid or not root then
			notify("Sleep Emote", "Character belum siap")
			Manager.set(feature.id, false)
			return
		end

		local active = Session.new()
		slot.session = active
		local prevAutoRotate = humanoid.AutoRotate
		local prevWalkSpeed = humanoid.WalkSpeed
		local prevJumpPower = humanoid.JumpPower
		local prevJumpHeight = humanoid.JumpHeight

		humanoid.AutoRotate = false
		humanoid.WalkSpeed = 0
		pcall(function()
			humanoid.JumpPower = 0
			humanoid.JumpHeight = 0
		end)

		local animator = humanoid:FindFirstChildOfClass("Animator")
		local savedSpeeds = {}
		if animator then
			for _, trackObj in ipairs(animator:GetPlayingAnimationTracks()) do
				savedSpeeds[trackObj] = trackObj.Speed
				trackObj:AdjustSpeed(0)
			end
		end

		local look = root.CFrame.LookVector
		local fixedYaw = math.atan2(-look.X, -look.Z)
		local anchorLiePos = root.Position + Vector3.new(0, Config.SleepEmote.LieOffsetY, 0)
		local lieCFrame = CFrame.new(anchorLiePos)
			* CFrame.Angles(0, fixedYaw, 0)
			* CFrame.Angles(Config.SleepEmote.PitchRad, 0, 0)

		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = lieCFrame

		active:connect(RunService.Heartbeat, function()
			local curChar, curHum, curRoot = getParts(LocalPlayer)
			if curChar ~= character or not curRoot then
				return
			end
			curHum.AutoRotate = false
			curHum.WalkSpeed = 0
			curRoot.AssemblyLinearVelocity = Vector3.zero
			curRoot.AssemblyAngularVelocity = Vector3.zero
			curRoot.CFrame = lieCFrame
		end)

		active:onCleanup(function()
			pcall(function()
				humanoid.AutoRotate = prevAutoRotate
				humanoid.WalkSpeed = prevWalkSpeed
				humanoid.JumpPower = prevJumpPower
				humanoid.JumpHeight = prevJumpHeight
				for trackObj, spd in pairs(savedSpeeds) do
					if trackObj.IsPlaying then
						trackObj:AdjustSpeed(spd)
					end
				end
				humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			end)
		end)
	end

	function feature.stop()
		slot.stop()
	end

	return feature
end

local function makeFlyingModeFeature()
	local feature = {
		id = "flying_mode",
		category = "bolt",
		group = "flying_mode",
		name = "flying mode",
		keywords = "flying mode mental jauh dorong fling velocity osilasi",
	}
	local slot = makeSessionSlot()
	local recoveryConn = nil

	local function stopRecoveryWatcher()
		if recoveryConn then
			recoveryConn:Disconnect()
			recoveryConn = nil
		end
	end

	local function snapToOffPoint(offCFrame)
		if not offCFrame then
			return
		end
		local char, hum, hrp = getParts(LocalPlayer)
		if char and hrp then
			char:PivotTo(offCFrame)
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			if hum then
				pcall(function()
					hum:ChangeState(Enum.HumanoidStateType.GettingUp)
				end)
			end
		end
	end

	function feature.start()
		stopRecoveryWatcher()
		local active = Session.new()
		slot.session = active

		local _, _, startHrp = getParts(LocalPlayer)
		local lastSafeCFrame = startHrp and startHrp.CFrame or nil

		active:onCleanup(function()
			local _, _, curHrp = getParts(LocalPlayer)
			local offCFrame = (curHrp and curHrp.CFrame) or lastSafeCFrame
			snapToOffPoint(offCFrame)
			if offCFrame then
				local startedAt = os.clock()
				local maxDriftSq = 4 * 4
				stopRecoveryWatcher()
				recoveryConn = RunService.Heartbeat:Connect(function()
					if os.clock() - startedAt > 0.75 then
						stopRecoveryWatcher()
						return
					end
					local c, h, r = getParts(LocalPlayer)
					if not c or not r then
						return
					end
					local delta = r.Position - offCFrame.Position
					if delta:Dot(delta) > maxDriftSq or r.AssemblyLinearVelocity.Magnitude > 15 then
						c:PivotTo(offCFrame)
						r.AssemblyLinearVelocity = Vector3.zero
						r.AssemblyAngularVelocity = Vector3.zero
						if h then
							pcall(function()
								h:ChangeState(Enum.HumanoidStateType.GettingUp)
							end)
						end
					end
				end)
			end
		end)

		task.spawn(function()
			local movel = 0.1
			local power = 50000
			local upBoost = 25000

			while not active.cancelled do
				RunService.Heartbeat:Wait()
				if active.cancelled then
					break
				end

				local char, _, hrp = getParts(LocalPlayer)
				if char and hrp then
					lastSafeCFrame = hrp.CFrame
					local vel = hrp.AssemblyLinearVelocity
					local dir = hrp.CFrame.LookVector
					local push = Vector3.new(dir.X * power, upBoost, dir.Z * power)
					hrp.AssemblyLinearVelocity = vel * power + push

					RunService.RenderStepped:Wait()
					if active.cancelled then
						break
					end
					_, _, hrp = getParts(LocalPlayer)
					if hrp then
						hrp.AssemblyLinearVelocity = vel
					end

					RunService.Stepped:Wait()
					if active.cancelled then
						break
					end
					_, _, hrp = getParts(LocalPlayer)
					if hrp then
						hrp.AssemblyLinearVelocity = vel + Vector3.new(0, movel, 0)
					end

					movel = -movel
				end
			end
		end)
	end

	function feature.stop()
		slot.stop()
	end

	return feature
end

local function makeWalkInAirFeature()
	local feature = {
		id = "walk_in_air",
		category = "bolt",
		group = "walk_in_air",
		name = "walk in air",
		keywords = "walk in air jalan di udara melayang platform tidak jatuh",
	}
	local slot = makeSessionSlot()

	function feature.start()
		local active = Session.new()
		slot.session = active
		local floorPart = new("Part", {
			Name = "BurzaAirFloor",
			Anchored = true,
			CanCollide = true,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Material = Enum.Material.ForceField,
			Color = Palette.AccentLight,
			Transparency = Config.WalkInAir.Transparency,
			Size = Config.WalkInAir.FloorSize,
		}, workspace)

		local _, _, initRoot = getParts(LocalPlayer)
		local floorY = initRoot and (initRoot.Position.Y + Config.WalkInAir.OffsetY) or nil

		active:connect(RunService.Heartbeat, function()
			local char, hum, root = getParts(LocalPlayer)
			if not char or not root then
				floorPart.CanCollide = false
				return
			end

			local desiredFloorY = root.Position.Y + Config.WalkInAir.OffsetY
			if not floorY then
				floorY = desiredFloorY
			else
				local isJumping = hum and (hum:GetState() == Enum.HumanoidStateType.Jumping or root.AssemblyLinearVelocity.Y > 2)
				if isJumping and desiredFloorY > floorY then
					floorY = desiredFloorY
				elseif not isJumping and desiredFloorY < floorY then
					floorY = desiredFloorY
				end
			end

			floorPart.CanCollide = true
			floorPart.CFrame = CFrame.new(root.Position.X, floorY, root.Position.Z)
		end)

		active:onCleanup(function()
			pcall(function()
				floorPart:Destroy()
			end)
		end)
	end

	function feature.stop()
		slot.stop()
	end

	return feature
end

local function makeInvisibleCharFeature()
	local feature = {
		id = "invisible_char",
		category = "bolt",
		group = "invisible_char",
		name = "invisible char",
		keywords = "invisible char invis hilang tidak terlihat hide avatar character karakter",
	}
	local slot = makeSessionSlot()

	local function isDescendantOfAccessory(instance)
		local cur = instance.Parent
		while cur do
			if cur:IsA("Accessory") or cur:IsA("Accoutrement") then
				return true
			end
			cur = cur.Parent
		end
		return false
	end

	function feature.start()
		local active = Session.new()
		slot.session = active

		local savedPartMods = {}
		local savedPartTrans = {}
		local savedDecalTrans = {}
		local savedEnabled = {}

		local function recordAndSet(instance, prop, newVal, store)
			if store[instance] == nil then
				local ok, oldVal = pcall(function()
					return instance[prop]
				end)
				if ok then
					store[instance] = oldVal
				end
			end
			pcall(function()
				instance[prop] = newVal
			end)
		end

		local function applyToCharacter(character)
			if not character or active.cancelled then
				return
			end
			local cfg = Config.InvisibleChar
			for _, desc in ipairs(character:GetDescendants()) do
				local cls = desc.ClassName
				local isAcc = isDescendantOfAccessory(desc)
				if desc:IsA("BasePart") then
					if Pure.shouldHideCharacterDescendant(cls, desc.Name, cfg.HideAccessories, isAcc) then
						local modVal = Pure.computeHiddenTransparency(desc.LocalTransparencyModifier, cfg.HiddenModifier)
						recordAndSet(desc, "LocalTransparencyModifier", modVal, savedPartMods)

						local transVal = Pure.computeHiddenTransparency(desc.Transparency, cfg.HiddenModifier)
						recordAndSet(desc, "Transparency", transVal, savedPartTrans)
					end
				elseif desc:IsA("Decal") or desc:IsA("Texture") then
					if not isAcc or cfg.HideAccessories then
						recordAndSet(desc, "Transparency", 1, savedDecalTrans)
					end
				elseif cfg.HideGuis and (desc:IsA("BillboardGui") or desc:IsA("SurfaceGui")) then
					recordAndSet(desc, "Enabled", false, savedEnabled)
				elseif cfg.HideEffects and (desc:IsA("ParticleEmitter") or desc:IsA("Trail") or desc:IsA("Beam") or desc:IsA("Fire") or desc:IsA("Smoke") or desc:IsA("Sparkles")) then
					recordAndSet(desc, "Enabled", false, savedEnabled)
				end
			end
		end

		local initialChar = LocalPlayer.Character
		if initialChar then
			applyToCharacter(initialChar)
		end

		active:connect(LocalPlayer.CharacterAdded, function(newChar)
			task.wait(0.1)
			if not active.cancelled then
				applyToCharacter(newChar)
			end
		end)

		active:connect(RunService.Heartbeat, function()
			local curChar = LocalPlayer.Character
			if curChar and curChar.Parent then
				applyToCharacter(curChar)
			end
		end)

		active:onCleanup(function()
			for inst, oldMod in pairs(savedPartMods) do
				if inst and inst.Parent then
					pcall(function()
						inst.LocalTransparencyModifier = oldMod
					end)
				end
			end
			for inst, oldTrans in pairs(savedPartTrans) do
				if inst and inst.Parent then
					pcall(function()
						inst.Transparency = oldTrans
					end)
				end
			end
			for inst, oldDecal in pairs(savedDecalTrans) do
				if inst and inst.Parent then
					pcall(function()
						inst.Transparency = oldDecal
					end)
				end
			end
			for inst, oldEnabled in pairs(savedEnabled) do
				if inst and inst.Parent then
					pcall(function()
						inst.Enabled = oldEnabled
					end)
				end
			end
		end)
	end

	function feature.stop()
		slot.stop()
	end

	return feature
end

-- ---------------------------------------------------------- menu 4 (CUSTOM SPEED*)

local flyV2Speed = nil

local function makeSetSpeedToPlayerFeature()
	local feature = {
		id = "set_speed_player",
		category = "gear",
		group = "custom_speed_player",
		name = "set speed to player",
		keywords = "set speed to player sprint to player custom kecepatan",
	}

	local function commit(text)
		local value, clamped = Pure.parseSpeed(text, Config.Move.CustomSpeedMin, Config.Move.CustomSpeedMax)
		if not value then
			if Pure.trim(text) ~= "" then
				notify("Speed Player", string.format("Masukkan angka %g - %g", Config.Move.CustomSpeedMin, Config.Move.CustomSpeedMax))
			end
			return Pure.formatNumber(customSpeed)
		end
		customSpeed = value
		if clamped then
			notify("Speed Player", "Dibatasi ke " .. Pure.formatNumber(value))
		end
		return Pure.formatNumber(value)
	end

	feature.input = {
		placeholder = tostring(customSpeed),
		commit = commit,
		read = function()
			return tostring(customSpeed)
		end,
	}

	function feature.start()
		commit(feature.input.read())
		Manager.set("sprint_custom", true)
		Manager.set(feature.id, false)
	end

	function feature.stop() end

	return feature
end

local function makeSetSpeedToPinFeature()
	local feature = {
		id = "set_speed_pin",
		category = "gear",
		group = "custom_speed_pin",
		name = "set speed to pin",
		keywords = "set speed to pin sprint to pin custom kecepatan",
	}

	local function commit(text)
		local value, clamped = Pure.parseSpeed(text, Config.Move.CustomSpeedMin, Config.Move.CustomSpeedMax)
		if not value then
			if Pure.trim(text) ~= "" then
				notify("Speed Pin", string.format("Masukkan angka %g - %g", Config.Move.CustomSpeedMin, Config.Move.CustomSpeedMax))
			end
			return Pure.formatNumber(customSpeed)
		end
		customSpeed = value
		if clamped then
			notify("Speed Pin", "Dibatasi ke " .. Pure.formatNumber(value))
		end
		return Pure.formatNumber(value)
	end

	feature.input = {
		placeholder = tostring(customSpeed),
		commit = commit,
		read = function()
			return tostring(customSpeed)
		end,
	}

	function feature.start()
		commit(feature.input.read())
		Manager.set("pin_sprint_custom", true)
		Manager.set(feature.id, false)
	end

	function feature.stop() end

	return feature
end

local function makeSetSpeedSwitchItemFeature()
	local feature = {
		id = "set_speed_switch_item",
		category = "gear",
		group = "switch_interval",
		name = "set speed switch item",
		keywords = "set speed switch item auto switch interval jeda waktu",
	}

	local function commit(text)
		local value, clamped = Pure.parseSpeed(text, Config.Switch.MinInterval, Config.Switch.MaxInterval)
		if not value then
			if Pure.trim(text) ~= "" then
				notify("Switch Speed", string.format("Masukkan jeda detik %g - %g", Config.Switch.MinInterval, Config.Switch.MaxInterval))
			end
			return Pure.formatNumber(switchInterval)
		end
		switchInterval = value
		if clamped then
			notify("Switch Speed", "Dibatasi ke " .. Pure.formatNumber(value) .. "s")
		end
		return Pure.formatNumber(value)
	end

	feature.input = {
		placeholder = tostring(switchInterval),
		commit = commit,
		read = function()
			return tostring(switchInterval)
		end,
	}

	function feature.start()
		commit(feature.input.read())
		notify("Switch Speed", "Interval switch item: " .. Pure.formatNumber(switchInterval) .. "s")
		Manager.set(feature.id, false)
	end

	function feature.stop() end

	return feature
end

local function makeSetHighJumpFeature()
	local feature = {
		id = "set_high_jump",
		category = "gear",
		group = "high_jump_set",
		name = "set hight jump",
		keywords = "set hight jump high jump infinite jump lompat tinggi",
	}

	local function commit(text)
		local value, clamped = Pure.parseSpeed(text, Config.Jump.Min, Config.Jump.Max)
		if not value then
			if Pure.trim(text) ~= "" then
				notify("High Jump", string.format("Masukkan nilai %g - %g", Config.Jump.Min, Config.Jump.Max))
			end
			return Pure.formatNumber(customHighJump)
		end
		customHighJump = value
		if clamped then
			notify("High Jump", "Dibatasi ke " .. Pure.formatNumber(value))
		end
		return Pure.formatNumber(value)
	end

	feature.input = {
		placeholder = tostring(customHighJump),
		commit = commit,
		read = function()
			return tostring(customHighJump)
		end,
	}

	function feature.start()
		commit(feature.input.read())
		Manager.set("inf_jump", true)
		Manager.set(feature.id, false)
	end

	function feature.stop() end

	return feature
end

local flyV2AutoTrigger = nil

local function makeFlyV2Feature()
	local feature = {
		id = "fly_v2",
		category = "gear",
		group = "movement",
		name = "fly V2",
		keywords = "fly v2 terbang animasi flight noclip kecepatan",
	}
	local slot = makeSessionSlot()

	local function commit(text)
		local value, clamped = Pure.parseSpeed(text, Config.Speed.Min, Config.Speed.Max)
		if not value then
			if Pure.trim(text) ~= "" then
				notify("Fly V2", string.format("Masukkan speed %g - %g", Config.Speed.Min, Config.Speed.Max))
			end
			return flyV2Speed and Pure.formatNumber(flyV2Speed) or ""
		end
		flyV2Speed = value
		if clamped then
			notify("Fly V2", "Speed dibatasi ke " .. Pure.formatNumber(value))
		end
		if type(flyV2AutoTrigger) == "function" then
			flyV2AutoTrigger()
		end
		return Pure.formatNumber(value)
	end

	feature.input = {
		placeholder = "speed",
		commit = commit,
		read = function()
			return flyV2Speed and Pure.formatNumber(flyV2Speed) or ""
		end,
	}

	flyV2AutoTrigger = function()
		if not flyV2Speed then
			return
		end
		if not feature.enabled then
			Manager.set(feature.id, true)
		end
	end

	function feature.start()
		if not flyV2Speed then
			local parsed = Pure.parseSpeed(feature.input.read(), Config.Speed.Min, Config.Speed.Max)
			if parsed then
				flyV2Speed = parsed
			else
				notify("Fly V2", "Ketik speed dulu agar Fly V2 otomatis terbang")
				Manager.set(feature.id, false)
				return
			end
		end

		local character, humanoid, root = getParts(LocalPlayer)
		if not character or not humanoid or not root then
			notify("Fly V2", "Character belum siap")
			Manager.set(feature.id, false)
			return
		end

		local active = Session.new()
		slot.session = active
		local collide = {}
		local elapsed = 0
		local anchorPos = root.Position

		local animator = humanoid:FindFirstChildOfClass("Animator")
		local savedTrackSpeeds = {}
		if animator then
			for _, trackObj in ipairs(animator:GetPlayingAnimationTracks()) do
				savedTrackSpeeds[trackObj] = trackObj.Speed
				trackObj:AdjustSpeed(0.25)
			end
		end

		local function noclip()
			for _, part in ipairs(character:GetDescendants()) do
				if part:IsA("BasePart") then
					if collide[part] == nil then
						collide[part] = part.CanCollide
					end
					if part.CanCollide then
						part.CanCollide = false
					end
				end
			end
			local curChar, _, curRoot = getParts(LocalPlayer)
			if curChar == character and curRoot then
				curRoot.AssemblyLinearVelocity = Vector3.zero
				curRoot.AssemblyAngularVelocity = Vector3.zero
			end
		end

		local function step(dt)
			local currentCharacter, currentHumanoid, currentRoot = getParts(LocalPlayer)
			if currentCharacter ~= character or not currentRoot then
				notify("Fly V2", "Character hilang")
				Manager.set(feature.id, false)
				return
			end
			currentHumanoid:ChangeState(Enum.HumanoidStateType.Physics)
			local camera = workspace.CurrentCamera
			if not camera then
				return
			end

			elapsed = elapsed + dt
			local activeSpeed = flyV2Speed or Config.Fly.DefaultSpeed
			local cameraCFrame = camera.CFrame
			local look, rightVector = cameraCFrame.LookVector, cameraCFrame.RightVector
			local right, forward = readMoveInput(currentHumanoid, cameraCFrame)
			local vx, vy, vz = Pure.flyVelocity(right, forward, look.X, look.Y, look.Z,
				rightVector.X, rightVector.Y, rightVector.Z, activeSpeed, Config.Fly.DeadZone)

			local bobY, pitch = Pure.flyAnimationOffset(elapsed, forward, activeSpeed,
				Config.Fly.BobAmplitude, Config.Fly.BobFrequency, Config.Fly.PitchMaxRad)

			anchorPos = anchorPos + Vector3.new(vx * dt, vy * dt, vz * dt)
			currentRoot.AssemblyLinearVelocity = Vector3.zero
			currentRoot.AssemblyAngularVelocity = Vector3.zero

			local flatLook = Vector3.new(look.X, 0, look.Z)
			local facingCFrame = currentRoot.CFrame
			if flatLook.Magnitude > 1e-4 then
				facingCFrame = CFrame.lookAt(anchorPos, anchorPos + flatLook.Unit)
			else
				facingCFrame = CFrame.new(anchorPos) * currentRoot.CFrame.Rotation
			end

			local renderPos = anchorPos + Vector3.new(0, bobY, 0)
			local animTilt = CFrame.Angles(pitch, 0, math.sin(elapsed * Config.Fly.BobFrequency * 0.5) * math.rad(7))
			currentRoot.CFrame = CFrame.lookAt(renderPos, renderPos + facingCFrame.LookVector) * animTilt
		end

		noclip()
		humanoid.PlatformStand = true
		active:connect(RunService.Stepped, noclip)
		active:connect(RunService.Heartbeat, function(dt)
			local ok, err = pcall(step, dt)
			if not ok then
				warn("[Burza] fly v2 error: " .. tostring(err))
				notify("Fly V2", "Dihentikan karena error")
				Manager.set(feature.id, false)
			end
		end)
		active:onCleanup(function()
			pcall(function()
				humanoid.PlatformStand = false
				humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			end)
			for trackObj, spd in pairs(savedTrackSpeeds) do
				pcall(function()
					if trackObj.IsPlaying then
						trackObj:AdjustSpeed(spd)
					end
				end)
			end
			for part, value in pairs(collide) do
				if part and part.Parent then
					part.CanCollide = value
				end
			end
		end)
	end

	function feature.stop()
		slot.stop()
	end

	return feature
end

local autoSwitchRowRefs = {
	selectedLabel = nil,
	goBtn = nil,
	editBtn = nil,
	stopBtn = nil,
}

local function syncAutoSwitchButtons()
	local running = ItemState.running
	local paused = ItemState.paused
	if autoSwitchRowRefs.selectedLabel then
		local count = #ItemState.selectedOrder
		if count == 0 then
			autoSwitchRowRefs.selectedLabel.Text = "pilih item mu (0/6)"
		else
			autoSwitchRowRefs.selectedLabel.Text = string.format("pilih item mu (%d/6): %s",
				count, table.concat(ItemState.selectedOrder, ", "))
		end
	end
	if autoSwitchRowRefs.goBtn then
		autoSwitchRowRefs.goBtn.BackgroundColor3 = (running and not paused) and Palette.AccentLight or Palette.BtnGo
	end
	if autoSwitchRowRefs.editBtn then
		autoSwitchRowRefs.editBtn.BackgroundColor3 = paused and Palette.AccentLight or Palette.BtnEdit
	end
	if autoSwitchRowRefs.stopBtn then
		autoSwitchRowRefs.stopBtn.BackgroundColor3 = (not running and not paused) and Palette.BtnStop or Palette.PinRed
	end
end

ItemState.onSelectionChanged = syncAutoSwitchButtons
ItemState.onStateChanged = syncAutoSwitchButtons

local autoSwitchSlot = makeSessionSlot()

local function equipItemByName(itemName)
	local character, humanoid = getParts(LocalPlayer)
	if not character or not humanoid then
		return false
	end
	local equipped = character:FindFirstChild(itemName)
	if equipped and equipped:IsA("Tool") then
		return true
	end
	local backpack = LocalPlayer:FindFirstChild("Backpack")
	local tool = backpack and backpack:FindFirstChild(itemName)
	if tool and tool:IsA("Tool") then
		pcall(function()
			humanoid:EquipTool(tool)
		end)
		return true
	end
	return false
end

local function startAutoSwitchCycle()
	autoSwitchSlot.stop()
	if #ItemState.selectedOrder == 0 then
		notify("Auto Switch", "Pilih minimal 1 item dulu lewat view all your item*")
		ItemState.running = false
		ItemState.paused = false
		notifyStateChanged()
		return
	end

	ItemState.running = true
	ItemState.paused = false
	ItemState.activeIndex = nil
	notifyStateChanged()

	local active = Session.new()
	autoSwitchSlot.session = active

	task.spawn(function()
		while not active.cancelled do
			if ItemState.running and not ItemState.paused then
				local total = #ItemState.selectedOrder
				if total > 0 then
					ItemState.activeIndex = Pure.nextSwitchIndex(ItemState.activeIndex, total)
					local targetName = ItemState.selectedOrder[ItemState.activeIndex]
					if targetName then
						equipItemByName(targetName)
					end
				end
			end

			local waitDuration = math.max(Config.Switch.MinInterval, switchInterval)
			local waited = 0
			while not active.cancelled and waited < waitDuration do
				local dt = RunService.Heartbeat:Wait()
				waited = waited + dt
			end
		end
	end)
end

local function pauseAutoSwitchForEdit()
	if not ItemState.running and not ItemState.paused then
		ItemState.paused = true
		notifyStateChanged()
		if not itemFloating.Visible then
			toggleFloatingItemPicker()
		end
		notify("Auto Switch", "Pause aktif: silakan ganti pilihan item (maks 6)")
		return
	end
	ItemState.paused = not ItemState.paused
	notifyStateChanged()
	if ItemState.paused then
		if not itemFloating.Visible then
			toggleFloatingItemPicker()
		end
		notify("Auto Switch", "Auto switch di-pause untuk mengganti item")
	else
		notify("Auto Switch", "Auto switch dilanjutkan")
	end
end

local function stopAutoSwitchCycle()
	ItemState.running = false
	ItemState.paused = false
	ItemState.activeIndex = nil
	autoSwitchSlot.stop()
	notifyStateChanged()
	notify("Auto Switch", "Auto switch dihentikan")
end

local function makeAutoSwitchItemFeature()
	local feature = {
		id = "auto_switch_item",
		category = "gear",
		group = "auto_switch",
		name = "auto switch item",
		keywords = "auto switch item ganti item go stop edit view all your item",
		customWidget = "auto_switch_block",
	}

	function feature.start()
		startAutoSwitchCycle()
	end

	function feature.stop()
		stopAutoSwitchCycle()
	end

	return feature
end

-- ------------------------------------------ floating widgets (pin shortcut + auto move)

local shortcutPlusBtn = new("TextButton", {
	Name = "ShortcutPinPlus",
	Position = UDim2.fromOffset(Config.ShortcutPins.StartX, Config.ShortcutPins.PlusY),
	Size = UDim2.fromOffset(Config.ShortcutPins.Size, Config.ShortcutPins.Size),
	BackgroundColor3 = Palette.ShortcutRed,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "+",
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBlack,
	TextSize = 28,
	Active = true,
	Visible = false,
	ZIndex = 6,
}, screenGui)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, shortcutPlusBtn)
new("UIStroke", { Color = Palette.Text, Thickness = 2.5 }, shortcutPlusBtn)
attachPress(shortcutPlusBtn)
local shortcutPlusDrag = attachDrag(shortcutPlusBtn, shortcutPlusBtn, function()
	return Config.ShortcutPins.Size
end)

local shortcutGoBtn = new("TextButton", {
	Name = "ShortcutPinGo",
	Position = UDim2.fromOffset(Config.ShortcutPins.StartX, Config.ShortcutPins.GoY),
	Size = UDim2.fromOffset(Config.ShortcutPins.Size, Config.ShortcutPins.Size),
	BackgroundColor3 = Palette.ShortcutBlue,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "GO",
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBlack,
	TextSize = 15,
	Active = true,
	Visible = false,
	ZIndex = 6,
}, screenGui)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, shortcutGoBtn)
new("UIStroke", { Color = Palette.Text, Thickness = 2.5 }, shortcutGoBtn)
attachPress(shortcutGoBtn)
local shortcutGoDrag = attachDrag(shortcutGoBtn, shortcutGoBtn, function()
	return Config.ShortcutPins.Size
end)

local shortcutModeBtn = new("TextButton", {
	Name = "ShortcutPinMode",
	Position = UDim2.fromOffset(Config.ShortcutPins.StartX, Config.ShortcutPins.ModeY),
	Size = UDim2.fromOffset(Config.ShortcutPins.Size, Config.ShortcutPins.Size),
	BackgroundColor3 = Palette.BtnEdit,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "P" .. tostring(PinStore.activeSlot),
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBlack,
	TextSize = 13,
	Active = true,
	Visible = false,
	ZIndex = 6,
}, screenGui)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, shortcutModeBtn)
new("UIStroke", { Color = Palette.Text, Thickness = 2.5 }, shortcutModeBtn)
attachPress(shortcutModeBtn)
local shortcutModeDrag = attachDrag(shortcutModeBtn, shortcutModeBtn, function()
	return Config.ShortcutPins.Size
end)

local function syncShortcutModeLabel()
	shortcutModeBtn.Text = "P" .. tostring(PinStore.activeSlot)
end

local pinQuickModal = new("Frame", {
	Name = "PinQuickModal",
	Size = UDim2.fromOffset(270, 238),
	BackgroundColor3 = Palette.Window,
	BackgroundTransparency = 0.03,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
	ZIndex = 8,
}, screenGui)
local pinQuickScale = new("UIScale", { Scale = scale }, pinQuickModal)
new("UIStroke", { Color = Palette.Accent, Thickness = 1.4 }, pinQuickModal)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, pinQuickModal)

local pinQuickTitleBar = new("Frame", {
	Name = "TitleBar",
	Size = UDim2.new(1, 0, 0, 30),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 8,
}, pinQuickModal)
new("UIGradient", { Color = ColorSequence.new(Palette.SidebarFrom, Palette.SidebarTo), Rotation = 0 }, pinQuickTitleBar)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, pinQuickTitleBar)
new("TextLabel", {
	Position = UDim2.fromOffset(10, 0),
	Size = UDim2.new(1, -38, 1, 0),
	BackgroundTransparency = 1,
	Text = "pilih pin tujuan",
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 9,
}, pinQuickTitleBar)
local pinQuickClose = new("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -4, 0.5, 0),
	Size = UDim2.fromOffset(24, 24),
	BackgroundTransparency = 1,
	Text = "X",
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	ZIndex = 9,
}, pinQuickTitleBar)

local pinQuickModeRowBtn = new("TextButton", {
	Name = "SwitchPinModeBtn",
	Position = UDim2.fromOffset(10, 34),
	Size = UDim2.new(1, -20, 0, 24),
	BackgroundColor3 = Palette.BtnEdit,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "ganti mode pin: slot " .. tostring(PinStore.activeSlot),
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 11,
	ZIndex = 9,
}, pinQuickModal)
new("UICorner", { CornerRadius = UDim.new(0, 6) }, pinQuickModeRowBtn)
attachPress(pinQuickModeRowBtn)

local pinQuickGrid = new("Frame", {
	Position = UDim2.fromOffset(10, 64),
	Size = UDim2.new(1, -20, 1, -72),
	BackgroundTransparency = 1,
	ZIndex = 8,
}, pinQuickModal)
new("UIGridLayout", {
	CellSize = UDim2.fromOffset(52, 34),
	CellPadding = UDim2.fromOffset(8, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, pinQuickGrid)
local pinQuickButtons = {}
local pinQuickTpSlot = makeSessionSlot()

local function cyclePinTargetMode()
	local nextSlot = Pure.nextPinIndex(PinStore.activeSlot, Config.Pins.Max)
	PinStore.activeSlot = nextSlot
	syncShortcutModeLabel()
	pinQuickModeRowBtn.Text = "ganti mode pin: slot " .. tostring(nextSlot)
	notify("Pintasan Pin", "Mode ganti pin ke slot " .. tostring(nextSlot))
end

track(shortcutModeBtn.Activated:Connect(function()
	if shortcutModeDrag.moved then
		return
	end
	cyclePinTargetMode()
end))

track(pinQuickModeRowBtn.Activated:Connect(function()
	cyclePinTargetMode()
end))

local function refreshPinQuickModal()
	pinQuickModeRowBtn.Text = "ganti mode pin: slot " .. tostring(PinStore.activeSlot)
	syncShortcutModeLabel()
	for _, b in ipairs(pinQuickButtons) do
		b:Destroy()
	end
	pinQuickButtons = {}
	for i = 1, Config.Pins.Max do
		local filled = PinStore.get(i) ~= nil
		local isSelected = (PinStore.activeSlot == i)
		local btn = new("TextButton", {
			LayoutOrder = i,
			BackgroundColor3 = isSelected and Palette.Accent or (filled and Palette.PinRed or Palette.Row),
			BackgroundTransparency = filled and 0.05 or 0.5,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = tostring(i),
			TextColor3 = Palette.Text,
			TextTransparency = filled and 0 or 0.6,
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			ZIndex = 9,
		}, pinQuickGrid)
		new("UICorner", { CornerRadius = UDim.new(0, 7) }, btn)
		attachPress(btn)
		track(btn.Activated:Connect(function()
			PinStore.activeSlot = i
			syncShortcutModeLabel()
			if not PinStore.get(i) then
				notify("Pins", "Pin " .. i .. " kosong (mode diganti ke slot " .. i .. ")")
				refreshPinQuickModal()
				return
			end
			pinQuickModal.Visible = false
			if PinStore.armed then
				PinStore.tap(i)
			else
				pinQuickTpSlot.stop()
				local active = Session.new()
				pinQuickTpSlot.session = active
				task.spawn(function()
					local ok, err = pcall(runPinTeleport, active, nil, i)
					if not ok then
						warn("[Burza] quick pin tp error: " .. tostring(err))
					end
				end)
			end
		end))
		table.insert(pinQuickButtons, btn)
	end
end

track(pinQuickClose.Activated:Connect(function()
	pinQuickModal.Visible = false
end))
attachDrag(pinQuickTitleBar, pinQuickModal, function()
	return 270 * scale
end)

track(shortcutPlusBtn.Activated:Connect(function()
	if shortcutPlusDrag.moved then
		return
	end
	local character, _, root = getParts(LocalPlayer)
	if not character then
		notify("Pins", "Your character is not ready")
		return
	end
	local index, info = PinStore.add(character, root)
	if not index then
		notify("Pins", info)
	else
		syncShortcutModeLabel()
		notify("Pins", string.format("Pin %d ditambahkan (%d/%d)", index, PinStore.count(), Config.Pins.Max))
	end
end))

track(shortcutGoBtn.Activated:Connect(function()
	if shortcutGoDrag.moved then
		return
	end
	pinQuickModal.Visible = not pinQuickModal.Visible
	if pinQuickModal.Visible then
		refreshPinQuickModal()
	end
end))

local deletePinModal = new("Frame", {
	Name = "DeletePinModal",
	Size = UDim2.fromOffset(270, 210),
	BackgroundColor3 = Palette.Window,
	BackgroundTransparency = 0.03,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
	ZIndex = 8,
}, screenGui)
local deletePinScale = new("UIScale", { Scale = scale }, deletePinModal)
new("UIStroke", { Color = Palette.PinRed, Thickness = 1.4 }, deletePinModal)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, deletePinModal)

local deletePinTitleBar = new("Frame", {
	Name = "TitleBar",
	Size = UDim2.new(1, 0, 0, 30),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 8,
}, deletePinModal)
new("UIGradient", { Color = ColorSequence.new(Palette.PinRed, Palette.SidebarTo), Rotation = 0 }, deletePinTitleBar)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, deletePinTitleBar)
new("TextLabel", {
	Position = UDim2.fromOffset(10, 0),
	Size = UDim2.new(1, -38, 1, 0),
	BackgroundTransparency = 1,
	Text = "pilih pin untuk dihapus",
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 9,
}, deletePinTitleBar)
local deletePinClose = new("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -4, 0.5, 0),
	Size = UDim2.fromOffset(24, 24),
	BackgroundTransparency = 1,
	Text = "X",
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	ZIndex = 9,
}, deletePinTitleBar)

local deletePinGrid = new("Frame", {
	Position = UDim2.fromOffset(10, 38),
	Size = UDim2.new(1, -20, 1, -48),
	BackgroundTransparency = 1,
	ZIndex = 8,
}, deletePinModal)
new("UIGridLayout", {
	CellSize = UDim2.fromOffset(52, 34),
	CellPadding = UDim2.fromOffset(8, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, deletePinGrid)
local deletePinButtons = {}
local deletePinCountLabel = nil

local function refreshDeletePinModal()
	for _, b in ipairs(deletePinButtons) do
		b:Destroy()
	end
	deletePinButtons = {}
	for i = 1, Config.Pins.Max do
		local filled = PinStore.get(i) ~= nil
		local btn = new("TextButton", {
			LayoutOrder = i,
			BackgroundColor3 = filled and Palette.RecRed or Palette.Row,
			BackgroundTransparency = filled and 0.1 or 0.55,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = filled and (tostring(i) .. " ×") or tostring(i),
			TextColor3 = Palette.Text,
			TextTransparency = filled and 0 or 0.6,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			ZIndex = 9,
		}, deletePinGrid)
		new("UICorner", { CornerRadius = UDim.new(0, 7) }, btn)
		attachPress(btn)
		track(btn.Activated:Connect(function()
			if not PinStore.get(i) then
				return
			end
			PinStore.remove(i)
			notify("Hapus Pin", string.format("Pin %d dihapus (%d/%d)", i, PinStore.count(), Config.Pins.Max))
			refreshDeletePinModal()
		end))
		table.insert(deletePinButtons, btn)
	end
end

track(deletePinClose.Activated:Connect(function()
	deletePinModal.Visible = false
end))
attachDrag(deletePinTitleBar, deletePinModal, function()
	return 270 * scale
end)

PinStore.onChange = function()
	if deletePinCountLabel then
		deletePinCountLabel.Text = string.format("%d/%d", PinStore.count(), Config.Pins.Max)
	end
	if pinQuickModal.Visible then
		refreshPinQuickModal()
	end
	if deletePinModal.Visible then
		refreshDeletePinModal()
	end
end

local AutoMove = {
	slots = {},
	recording = false,
	paused = false,
	playingSlot = nil,
	recConn = nil,
	holdBeganConn = nil,
	holdEndedConn = nil,
	heldKeyCodes = {},
	heldMouseButtons = {},
	playSlot = makeSessionSlot(),
	buffer = {},
	startCF = nil,
	elapsed = 0,
	lastSample = 0,
	onUiSync = nil,
}

local autoMoveBar = new("Frame", {
	Name = "AutoMoveBar",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 14),
	Size = UDim2.fromOffset(148, 44),
	BackgroundColor3 = Palette.Window,
	BackgroundTransparency = 0.25,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
	ZIndex = 9,
}, screenGui)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, autoMoveBar)
new("UIStroke", { Color = Palette.Stroke, Thickness = 1.2 }, autoMoveBar)
attachDrag(autoMoveBar, autoMoveBar, function()
	return 148
end)

local recGreenBtn = new("TextButton", {
	Name = "RecStart",
	Position = UDim2.fromOffset(12, 6),
	Size = UDim2.fromOffset(32, 32),
	BackgroundColor3 = Palette.RecGreen,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "",
	ZIndex = 10,
}, autoMoveBar)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, recGreenBtn)
local recGreenStroke = new("UIStroke", { Color = Palette.Text, Thickness = 2, Transparency = 1 }, recGreenBtn)
attachPress(recGreenBtn)

local recYellowBtn = new("TextButton", {
	Name = "RecPause",
	Position = UDim2.fromOffset(58, 6),
	Size = UDim2.fromOffset(32, 32),
	BackgroundColor3 = Palette.RecYellow,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "",
	ZIndex = 10,
}, autoMoveBar)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, recYellowBtn)
local recYellowStroke = new("UIStroke", { Color = Palette.Text, Thickness = 2, Transparency = 1 }, recYellowBtn)
attachPress(recYellowBtn)

local recRedBtn = new("TextButton", {
	Name = "RecSave",
	Position = UDim2.fromOffset(104, 6),
	Size = UDim2.fromOffset(32, 32),
	BackgroundColor3 = Palette.RecRed,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "",
	ZIndex = 10,
}, autoMoveBar)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, recRedBtn)
attachPress(recRedBtn)

local function syncRecStrokes()
	recGreenStroke.Transparency = (AutoMove.recording and not AutoMove.paused) and 0 or 1
	recYellowStroke.Transparency = (AutoMove.recording and AutoMove.paused) and 0 or 1
end

local function releaseAllSyntheticHolds()
	if not VirtualInputManager then
		AutoMove.heldKeyCodes = {}
		AutoMove.heldMouseButtons = {}
		return
	end
	for keyCode in pairs(AutoMove.heldKeyCodes) do
		pcall(function()
			VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
		end)
	end
	for mouseType, pos in pairs(AutoMove.heldMouseButtons) do
		pcall(function()
			VirtualInputManager:SendMouseButtonEvent(pos.X, pos.Y, mouseType, false, game, 0)
		end)
	end
	AutoMove.heldKeyCodes = {}
	AutoMove.heldMouseButtons = {}
end

local function applySyntheticHoldState(keyList, mouseList)
	if not VirtualInputManager then
		return
	end
	local wantKey = {}
	for _, kc in ipairs(keyList or {}) do
		wantKey[kc] = true
		if not AutoMove.heldKeyCodes[kc] then
			AutoMove.heldKeyCodes[kc] = true
			pcall(function()
				VirtualInputManager:SendKeyEvent(true, kc, false, game)
			end)
		end
	end
	for kc in pairs(AutoMove.heldKeyCodes) do
		if not wantKey[kc] then
			AutoMove.heldKeyCodes[kc] = nil
			pcall(function()
				VirtualInputManager:SendKeyEvent(false, kc, false, game)
			end)
		end
	end

	local wantMouse = {}
	for _, entry in ipairs(mouseList or {}) do
		wantMouse[entry.btn] = entry
		if not AutoMove.heldMouseButtons[entry.btn] then
			AutoMove.heldMouseButtons[entry.btn] = entry.pos
			pcall(function()
				VirtualInputManager:SendMouseButtonEvent(entry.pos.X, entry.pos.Y, entry.btn, true, game, 0)
			end)
		end
	end
	for btn in pairs(AutoMove.heldMouseButtons) do
		if not wantMouse[btn] then
			AutoMove.heldMouseButtons[btn] = nil
			pcall(function()
				VirtualInputManager:SendMouseButtonEvent(0, 0, btn, false, game, 0)
			end)
		end
	end
end

local function stopRecordingLoop()
	if AutoMove.recConn then
		AutoMove.recConn:Disconnect()
		AutoMove.recConn = nil
	end
	if AutoMove.holdBeganConn then
		AutoMove.holdBeganConn:Disconnect()
		AutoMove.holdBeganConn = nil
	end
	if AutoMove.holdEndedConn then
		AutoMove.holdEndedConn:Disconnect()
		AutoMove.holdEndedConn = nil
	end
end

local function stopAutoMovePlayback()
	AutoMove.playingSlot = nil
	releaseAllSyntheticHolds()
	AutoMove.playSlot.stop()
	if type(AutoMove.onUiSync) == "function" then
		AutoMove.onUiSync()
	end
end

local function playAutoMoveSlot(slotIndex)
	if AutoMove.playingSlot == slotIndex then
		stopAutoMovePlayback()
		notify("Auto Move", "Playback slot " .. slotIndex .. " dihentikan")
		return
	end
	local data = AutoMove.slots[slotIndex]
	if not data or #data.frames == 0 then
		notify("Auto Move", "Slot " .. slotIndex .. " kosong")
		return
	end

	stopAutoMovePlayback()
	AutoMove.playingSlot = slotIndex
	if type(AutoMove.onUiSync) == "function" then
		AutoMove.onUiSync()
	end

	local active = Session.new()
	AutoMove.playSlot.session = active
	active:onCleanup(releaseAllSyntheticHolds)
	notify("Auto Move", "Memutar slot " .. slotIndex .. " (berulang)")

	task.spawn(function()
		while not active.cancelled do
			local idx = 1
			local loopStart = os.clock()
			local frames = data.frames
			local recStartCF = data.startCF or frames[1].cf

			do
				local initChar, _, initRoot = getParts(LocalPlayer)
				if initChar and initRoot then
					initChar:PivotTo(recStartCF)
					initRoot.AssemblyLinearVelocity = Vector3.zero
					initRoot.AssemblyAngularVelocity = Vector3.zero
				end
			end

			while not active.cancelled and idx <= #frames do
				local character, humanoid, root = getParts(LocalPlayer)
				if not character or not root then
					RunService.Heartbeat:Wait()
				else
					local nowElapsed = os.clock() - loopStart
					local f = frames[idx]
					if nowElapsed >= f.t then
						local dx, dy, dz = Pure.relativeDelta(
							recStartCF.Position.X, recStartCF.Position.Y, recStartCF.Position.Z,
							f.cf.Position.X, f.cf.Position.Y, f.cf.Position.Z
						)
						local targetPos = recStartCF.Position + Vector3.new(dx, dy, dz)
						local _, rotY, rotZ = f.cf:ToEulerAnglesYXZ()
						local targetCF = CFrame.new(targetPos) * CFrame.fromEulerAnglesYXZ(0, rotY, rotZ)
						character:PivotTo(targetCF)
						root.AssemblyLinearVelocity = Vector3.zero
						root.AssemblyAngularVelocity = Vector3.zero
						if f.jump and humanoid then
							humanoid.Jump = true
						end
						if f.toolName then
							local equipped = character:FindFirstChildOfClass("Tool")
							if not equipped or equipped.Name ~= f.toolName then
								equipItemByName(f.toolName)
							end
						end
						applySyntheticHoldState(f.heldKeys, f.heldMouse)
						idx = idx + 1
					else
						RunService.Heartbeat:Wait()
					end
				end
			end
			releaseAllSyntheticHolds()
			RunService.Heartbeat:Wait()
		end
	end)
end

local activeRecordedKeys = {}
local activeRecordedMouse = {}

track(recGreenBtn.Activated:Connect(function()
	if AutoMove.recording then
		if AutoMove.paused then
			AutoMove.paused = false
			syncRecStrokes()
			notify("Auto Move", "Rekaman dilanjutkan")
		end
		return
	end
	local freeSlot = Pure.firstFreeSlot(AutoMove.slots, Config.AutoMove.MaxSlots)
	if not freeSlot then
		notify("Auto Move", string.format("Slot penuh (maks %d). Hapus salah satu dulu.", Config.AutoMove.MaxSlots))
		return
	end
	local initChar, initHum, initRoot = getParts(LocalPlayer)
	local startAnchorCF = initRoot and initRoot.CFrame or nil
	AutoMove.recording = true
	AutoMove.paused = false
	AutoMove.buffer = {}
	AutoMove.startCF = startAnchorCF
	AutoMove.elapsed = 0
	AutoMove.lastSample = -math.huge
	activeRecordedKeys = {}
	activeRecordedMouse = {}

	if startAnchorCF and initChar and initRoot then
		local initTool = initChar:FindFirstChildOfClass("Tool")
		table.insert(AutoMove.buffer, {
			cf = startAnchorCF,
			jump = initHum and initHum.Jump or false,
			toolName = initTool and initTool.Name or nil,
			heldKeys = {},
			heldMouse = {},
			t = 0,
		})
		AutoMove.lastSample = 0
	end

	syncRecStrokes()
	notify("Auto Move", "Rekaman dimulai...")

	stopRecordingLoop()

	AutoMove.holdBeganConn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed or not AutoMove.recording or AutoMove.paused then
			return
		end
		if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
			activeRecordedKeys[input.KeyCode] = true
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			activeRecordedMouse[0] = input.Position
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			activeRecordedMouse[1] = input.Position
		end
	end)

	AutoMove.holdEndedConn = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Keyboard then
			activeRecordedKeys[input.KeyCode] = nil
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			activeRecordedMouse[0] = nil
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			activeRecordedMouse[1] = nil
		end
	end)

	AutoMove.recConn = RunService.Heartbeat:Connect(function(dt)
		if not AutoMove.recording or AutoMove.paused then
			return
		end
		AutoMove.elapsed = AutoMove.elapsed + dt
		if AutoMove.elapsed - AutoMove.lastSample < Config.AutoMove.SampleInterval then
			return
		end
		AutoMove.lastSample = AutoMove.elapsed
		local character, humanoid, root = getParts(LocalPlayer)
		if not character or not root then
			return
		end
		if not AutoMove.startCF then
			AutoMove.startCF = root.CFrame
		end
		local tool = character:FindFirstChildOfClass("Tool")
		local keySnapshot = {}
		for kc in pairs(activeRecordedKeys) do
			table.insert(keySnapshot, kc)
		end
		local mouseSnapshot = {}
		for btn, pos in pairs(activeRecordedMouse) do
			table.insert(mouseSnapshot, { btn = btn, pos = pos })
		end
		table.insert(AutoMove.buffer, {
			cf = root.CFrame,
			jump = humanoid and humanoid.Jump or false,
			toolName = tool and tool.Name or nil,
			heldKeys = keySnapshot,
			heldMouse = mouseSnapshot,
			t = AutoMove.elapsed,
		})
	end)
end))

track(recYellowBtn.Activated:Connect(function()
	if not AutoMove.recording then
		notify("Auto Move", "Tekan tombol hijau dulu untuk mulai merekam")
		return
	end
	AutoMove.paused = not AutoMove.paused
	syncRecStrokes()
	notify("Auto Move", AutoMove.paused and "Rekaman di-pause" or "Rekaman dilanjutkan")
end))

track(recRedBtn.Activated:Connect(function()
	stopRecordingLoop()
	activeRecordedKeys = {}
	activeRecordedMouse = {}
	if AutoMove.recording and #AutoMove.buffer > 0 then
		local freeSlot = Pure.firstFreeSlot(AutoMove.slots, Config.AutoMove.MaxSlots)
		if freeSlot then
			local savedStart = AutoMove.startCF or AutoMove.buffer[1].cf
			AutoMove.slots[freeSlot] = {
				frames = AutoMove.buffer,
				startCF = savedStart,
				duration = AutoMove.elapsed,
			}
			notify("Auto Move", string.format("Rekaman disimpan di slot %d (%d frame)", freeSlot, #AutoMove.buffer))
		else
			notify("Auto Move", "Slot penuh, rekaman tidak tersimpan")
		end
	end
	AutoMove.recording = false
	AutoMove.paused = false
	AutoMove.buffer = {}
	AutoMove.startCF = nil
	syncRecStrokes()
	autoMoveBar.Visible = false
	if type(AutoMove.onUiSync) == "function" then
		AutoMove.onUiSync()
	end
end))

local function makeShortcutPinsFeature()
	local feature = {
		id = "shortcut_pins",
		category = "gear",
		group = "shortcut_pins",
		name = "buat tombol pintasan pin di layar",
		keywords = "shortcut pintasan pin tombol layar + go mode",
	}

	function feature.start()
		syncShortcutModeLabel()
		shortcutPlusBtn.Visible = true
		shortcutGoBtn.Visible = true
		shortcutModeBtn.Visible = true
	end

	function feature.stop()
		shortcutPlusBtn.Visible = false
		shortcutGoBtn.Visible = false
		shortcutModeBtn.Visible = false
		pinQuickModal.Visible = false
	end

	return feature
end

local function makeAutoMoveFeature()
	local feature = {
		id = "auto_move",
		category = "gear",
		group = "auto_move_ui",
		name = "auto move",
		keywords = "auto move rekam record playback gerak berulang",
		customWidget = "auto_move_block",
	}
	function feature.start() end
	function feature.stop()
		stopAutoMovePlayback()
	end
	return feature
end

local function makeDeletePinFeature()
	local feature = {
		id = "hapus_pin",
		category = "gear",
		group = "hapus_pin_ui",
		name = "hapus pin",
		keywords = "hapus delete remove pin tanda",
		customWidget = "hapus_pin_block",
	}
	function feature.start() end
	function feature.stop() end
	return feature
end

-- ---------------------------------------------------------- menu 5 / scroll (REKOMENDASI SET & RANDOM FEATURE)

local recRangeLabels = {
	speed = nil,
	fly_speed = nil,
	high_jump = nil,
}

local function scanEnvironmentDensity(originPos, radius)
	local char = LocalPlayer.Character
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	if char then
		params.FilterDescendantsInstances = { char }
	end
	local nearParts = {}
	pcall(function()
		nearParts = workspace:GetPartBoundsInRadius(originPos, radius, params)
	end)
	local obstacles = 0
	for _, p in ipairs(nearParts) do
		if p:IsA("BasePart") and p.CanCollide and p.Size.Magnitude > 2 then
			obstacles = obstacles + 1
		end
	end
	return math.clamp(obstacles / 35, 0.05, 0.95)
end

local function scanAndRecommend(mode)
	local _, humanoid, root = getParts(LocalPlayer)
	local baseWalk = humanoid and humanoid.WalkSpeed or 16
	local baseJump = (humanoid and (humanoid.UseJumpPower and humanoid.JumpPower or humanoid.JumpHeight * 4)) or 50
	local origin = root and root.Position or Vector3.zero
	local density = scanEnvironmentDensity(origin, 36)

	if mode == "speed" then
		local minS, maxS = Pure.computeSafeRange(math.max(baseWalk, 16), density, 16, 65, 5)
		local mid = math.floor((minS + maxS) / 2)
		Speed.value = mid
		customSpeed = Pure.clampSpeed(mid, Config.Move.CustomSpeedMin, Config.Move.CustomSpeedMax) or mid
		return string.format("%d-%d", minS, maxS), mid
	elseif mode == "fly_speed" then
		local minF, maxF = Pure.computeSafeRange(Config.Fly.DefaultSpeed, density * 0.85, 18, 95, 7)
		local mid = math.floor((minF + maxF) / 2)
		flyV2Speed = mid
		Speed.value = mid
		return string.format("%d-%d", minF, maxF), mid
	elseif mode == "high_jump" then
		local minJ, maxJ = Pure.computeSafeRange(math.max(baseJump, 50), density * 0.7, 45, 160, 10)
		local mid = math.floor((minJ + maxJ) / 2)
		customHighJump = math.clamp(mid, Config.Jump.Min, Config.Jump.Max)
		return string.format("%d-%d", minJ, maxJ), customHighJump
	end
	return "16-24", 20
end

local function makeScanRecommendFeature(def)
	local feature = {
		id = def.id,
		category = "scroll",
		group = def.id,
		name = def.name,
		keywords = def.keywords,
		customWidget = "rec_range_row",
		scanMode = def.scanMode,
		sectionHeader = def.sectionHeader,
	}

	function feature.start()
		local rangeText, picked = scanAndRecommend(def.scanMode)
		if recRangeLabels[def.scanMode] then
			recRangeLabels[def.scanMode].Text = rangeText
		end
		notify("Rekomendasi Aman", string.format("%s: aman %s (set %g)", def.name, rangeText, picked))
		Manager.set(feature.id, false)
	end

	function feature.stop() end

	return feature
end

-- Kalkulator melayang (tanpa keluar game)
local calcFloatingBtn = new("TextButton", {
	Name = "KalkulatorFloatBtn",
	Position = UDim2.fromOffset(16, 316),
	Size = UDim2.fromOffset(46, 46),
	BackgroundColor3 = Palette.Accent,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "🧮",
	TextSize = 22,
	Font = Enum.Font.SourceSans,
	TextColor3 = Palette.Text,
	Active = true,
	Visible = false,
	ZIndex = 7,
}, screenGui)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, calcFloatingBtn)
new("UIStroke", { Color = Palette.Text, Thickness = 2 }, calcFloatingBtn)
attachPress(calcFloatingBtn)
local calcFloatDrag = attachDrag(calcFloatingBtn, calcFloatingBtn, function()
	return 46
end)

local calcModal = new("Frame", {
	Name = "KalkulatorModal",
	Size = UDim2.fromOffset(220, 268),
	BackgroundColor3 = Palette.Window,
	BackgroundTransparency = 0.03,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
	ZIndex = 9,
}, screenGui)
local calcScale = new("UIScale", { Scale = scale }, calcModal)
new("UIStroke", { Color = Palette.Accent, Thickness = 1.4 }, calcModal)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, calcModal)

local calcTitleBar = new("Frame", {
	Name = "TitleBar",
	Size = UDim2.new(1, 0, 0, 28),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 9,
}, calcModal)
new("UIGradient", { Color = ColorSequence.new(Palette.SidebarFrom, Palette.SidebarTo), Rotation = 0 }, calcTitleBar)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, calcTitleBar)
new("TextLabel", {
	Position = UDim2.fromOffset(10, 0),
	Size = UDim2.new(1, -36, 1, 0),
	BackgroundTransparency = 1,
	Text = "KALKULATOR",
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 10,
}, calcTitleBar)
local calcCloseBtn = new("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -4, 0.5, 0),
	Size = UDim2.fromOffset(22, 22),
	BackgroundTransparency = 1,
	Text = "X",
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	ZIndex = 10,
}, calcTitleBar)
attachDrag(calcTitleBar, calcModal, function()
	return 220 * scale
end)

local calcScreen = new("TextLabel", {
	Name = "Display",
	Position = UDim2.fromOffset(8, 34),
	Size = UDim2.new(1, -16, 0, 34),
	BackgroundColor3 = Palette.Row,
	BorderSizePixel = 0,
	Text = "0",
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	TextXAlignment = Enum.TextXAlignment.Right,
	TextTruncate = Enum.TextTruncate.AtEnd,
	ZIndex = 10,
}, calcModal)
new("UICorner", { CornerRadius = UDim.new(0, 6) }, calcScreen)
new("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8) }, calcScreen)

local calcExpr = ""
local calcJustEvaluated = false

local function setCalcDisplay(txt)
	calcScreen.Text = txt
end

local calcPad = new("Frame", {
	Position = UDim2.fromOffset(8, 74),
	Size = UDim2.new(1, -16, 1, -82),
	BackgroundTransparency = 1,
	ZIndex = 10,
}, calcModal)
new("UIGridLayout", {
	CellSize = UDim2.fromOffset(46, 38),
	CellPadding = UDim2.fromOffset(6, 6),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, calcPad)

local calcKeys = {
	"C", "⌫", "÷", "×",
	"7", "8", "9", "-",
	"4", "5", "6", "+",
	"1", "2", "3", "=",
	"0", ".", "(", ")",
}

for idx, keyText in ipairs(calcKeys) do
	local keyBtn = new("TextButton", {
		LayoutOrder = idx,
		BackgroundColor3 = (keyText == "=") and Palette.BtnGo
			or (keyText == "C" or keyText == "⌫") and Palette.BtnStop
			or Palette.Row,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = keyText,
		TextColor3 = Palette.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		ZIndex = 11,
	}, calcPad)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, keyBtn)
	attachPress(keyBtn)
	track(keyBtn.Activated:Connect(function()
		if keyText == "C" then
			calcExpr = ""
			calcJustEvaluated = false
			setCalcDisplay("0")
		elseif keyText == "⌫" then
			if calcJustEvaluated then
				calcExpr = ""
				calcJustEvaluated = false
				setCalcDisplay("0")
			elseif #calcExpr > 0 then
				calcExpr = string.sub(calcExpr, 1, #calcExpr - 1)
				setCalcDisplay(calcExpr ~= "" and calcExpr or "0")
			end
		elseif keyText == "=" then
			local result, errMsg = Pure.evalCalcExpr(calcExpr)
			if result ~= nil then
				calcExpr = Pure.formatNumber(result)
				calcJustEvaluated = true
				setCalcDisplay(calcExpr)
			else
				setCalcDisplay(errMsg or "Error")
				calcJustEvaluated = true
			end
		else
			if calcJustEvaluated and string.match(keyText, "[%d%.]") then
				calcExpr = keyText
			else
				calcExpr = calcExpr .. keyText
			end
			calcJustEvaluated = false
			setCalcDisplay(calcExpr ~= "" and calcExpr or "0")
		end
	end))
end

track(calcCloseBtn.Activated:Connect(function()
	calcModal.Visible = false
end))

track(calcFloatingBtn.Activated:Connect(function()
	if calcFloatDrag.moved then
		return
	end
	calcModal.Visible = not calcModal.Visible
end))

local function makeKalkulatorFeature()
	local feature = {
		id = "kalkulator",
		category = "scroll",
		group = "kalkulator",
		name = "kalkulator",
		keywords = "kalkulator calculator hitung matematika tombol melayang",
		sectionHeader = "Random Feature",
	}

	function feature.start()
		calcFloatingBtn.Visible = true
	end

	function feature.stop()
		calcFloatingBtn.Visible = false
		calcModal.Visible = false
	end

	return feature
end

local function makeFreeCamFeature()
	local feature = {
		id = "free_cam",
		category = "scroll",
		group = "free_cam",
		name = "free cam",
		keywords = "free cam kamera bebas tanpa halangan noclip camera",
	}
	local slot = makeSessionSlot()

	function feature.start()
		local camera = workspace.CurrentCamera
		if not camera then
			notify("Free Cam", "Kamera tidak ditemukan")
			Manager.set(feature.id, false)
			return
		end

		local active = Session.new()
		slot.session = active

		local prevType = camera.CameraType
		local prevSubject = camera.CameraSubject
		local prevCFrame = camera.CFrame
		local pos = prevCFrame.Position
		local yaw, pitch = prevCFrame:ToEulerAnglesYXZ()

		camera.CameraType = Enum.CameraType.Scriptable

		active:connect(UserInputService.InputChanged, function(input, gameProcessed)
			if gameProcessed or active.cancelled then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch then
				local delta = input.Delta
				yaw = yaw - delta.X * Config.FreeCam.Sensitivity
				pitch = math.clamp(pitch - delta.Y * Config.FreeCam.Sensitivity, math.rad(-85), math.rad(85))
			end
		end)

		active:connect(RunService.RenderStepped, function(dt)
			local curCam = workspace.CurrentCamera
			if not curCam or active.cancelled then
				return
			end
			curCam.CameraType = Enum.CameraType.Scriptable
			local rot = CFrame.fromEulerAnglesYXZ(pitch, yaw, 0)
			local _, hum = getParts(LocalPlayer)
			local right, forward = readMoveInput(hum or { MoveDirection = Vector3.zero }, rot)
			local upDown = 0
			if UserInputService:IsKeyDown(Enum.KeyCode.E) or UserInputService:IsKeyDown(Enum.KeyCode.Space) then
				upDown = upDown + 1
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.Q) or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
				upDown = upDown - 1
			end
			local speed = Config.FreeCam.MoveSpeed
			if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
				speed = speed * Config.FreeCam.FastMultiplier
			end
			local moveVec = (rot.LookVector * forward + rot.RightVector * right + Vector3.new(0, upDown, 0))
			if moveVec.Magnitude > 1 then
				moveVec = moveVec.Unit
			end
			pos = pos + moveVec * speed * dt
			curCam.CFrame = CFrame.new(pos) * rot
		end)

		active:onCleanup(function()
			local curCam = workspace.CurrentCamera
			if curCam then
				pcall(function()
					curCam.CameraType = prevType
					if prevSubject then
						curCam.CameraSubject = prevSubject
					end
					curCam.CFrame = prevCFrame
				end)
			end
		end)
	end

	function feature.stop()
		slot.stop()
	end

	return feature
end

-- Auto Parkour (pilih daratan terdekat: Atas atau Bawah, lalu otomatis lompat & berhenti di tengah)
local parkourState = {
	choice = nil, -- "atas" atau "bawah"
	onChoiceChanged = nil,
}

local function findNearestPlatform(rootPos, directionChoice)
	local char = LocalPlayer.Character
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	if char then
		params.FilterDescendantsInstances = { char }
	end
	local candidates = {}
	pcall(function()
		candidates = workspace:GetPartBoundsInRadius(rootPos, Config.AutoParkour.ScanRadius, params)
	end)

	local bestPart = nil
	local bestScore = math.huge
	for _, p in ipairs(candidates) do
		if p:IsA("BasePart") and p.Anchored and p.CanCollide and p.Size.X >= 2 and p.Size.Z >= 2 then
			local topY = p.Position.Y + p.Size.Y * 0.5
			local dy = topY - rootPos.Y
			local validDir = (directionChoice == "atas" and dy > 1.2) or (directionChoice == "bawah" and dy < -1.2)
			if validDir then
				local centerTop = Vector3.new(p.Position.X, topY, p.Position.Z)
				local dist = (centerTop - rootPos).Magnitude
				if dist < bestScore then
					bestScore = dist
					bestPart = p
				end
			end
		end
	end
	return bestPart
end

local function makeAutoParkourFeature()
	local feature = {
		id = "auto_parkour",
		category = "scroll",
		group = "auto_parkour",
		name = "auto parkour",
		keywords = "auto parkour lompat daratan terdekat atas bawah tengah",
		customWidget = "auto_parkour_block",
	}
	local slot = makeSessionSlot()

	function feature.start()
		if not parkourState.choice then
			parkourState.choice = "atas"
			if type(parkourState.onChoiceChanged) == "function" then
				parkourState.onChoiceChanged()
			end
		end
		notify("Auto Parkour", "Pilih daratan terdekat: Atas atau Bawah, lalu berjalan mendekat")

		local active = Session.new()
		slot.session = active
		local lastJumpAt = -math.huge

		active:connect(RunService.Heartbeat, function(dt)
			local char, hum, root = getParts(LocalPlayer)
			if not char or not hum or not root or not parkourState.choice then
				return
			end
			local targetPart = findNearestPlatform(root.Position, parkourState.choice)
			if not targetPart then
				return
			end

			local topY = targetPart.Position.Y + targetPart.Size.Y * 0.5
			local centerTarget = Vector3.new(targetPart.Position.X, topY + 2.5, targetPart.Position.Z)
			local horizDelta = Vector3.new(centerTarget.X - root.Position.X, 0, centerTarget.Z - root.Position.Z)
			local horizDist = horizDelta.Magnitude

			if horizDist <= Config.AutoParkour.ApproachDistance then
				local now = os.clock()
				if now - lastJumpAt > 0.45 then
					lastJumpAt = now
					hum.Jump = true
					hum:ChangeState(Enum.HumanoidStateType.Jumping)
				end
				if horizDist <= Config.AutoParkour.CenterSnapDistance and math.abs(root.Position.Y - (topY + 3)) <= 3.5 then
					local pullStep = math.min(1, Config.AutoParkour.CenterPullSpeed * dt)
					local centeredPos = root.Position:Lerp(Vector3.new(targetPart.Position.X, root.Position.Y, targetPart.Position.Z), pullStep)
					char:PivotTo(CFrame.new(centeredPos) * root.CFrame.Rotation)
					root.AssemblyLinearVelocity = Vector3.zero
					root.AssemblyAngularVelocity = Vector3.zero
					hum:MoveTo(Vector3.new(targetPart.Position.X, topY, targetPart.Position.Z))
				end
			end
		end)
	end

	function feature.stop()
		slot.stop()
	end

	return feature
end

Manager.register(makeSprintFeature({
	id = "sprint_normal",
	name = "sprint to player (normal)",
	keywords = "sprint run lari ikuti follow player normal avoid obstacle pathfinding",
}))
Manager.register(makeSprintFeature({
	id = "sprint_custom",
	name = "sprint to player (custom speed)",
	keywords = "sprint run lari ikuti follow player custom speed kecepatan avoid obstacle pathfinding",
	getSpeed = function()
		return customSpeed
	end,
}))
Manager.register(makeTeleportOnceFeature())
Manager.register(makeTeleportSpamFeature())
Manager.register(makePinHereFeature())
Manager.register(makePinSprintFeature({
	id = "pin_sprint_custom",
	name = "sprint to pin (custom speed)",
	keywords = "sprint run lari ke pin custom speed kecepatan avoid obstacle pathfinding",
	getSpeed = function()
		return customSpeed
	end,
}))
Manager.register(makePinTeleportFeature())
Manager.register(makePinSprintFeature({
	id = "pin_sprint_normal",
	name = "normal sprint to pin",
	keywords = "sprint run lari ke pin normal avoid obstacle pathfinding",
}))
Manager.register(makeSpeedFeature())
Manager.register(makeFlyFeature())
Manager.register(makeInfiniteJumpFeature())
Manager.register(makeFpsBoosterFeature())
Manager.register(makeXRayFeature())
Manager.register(makeHoloCharFeature())
Manager.register(makeAthenaCharFeature())
Manager.register(makeHoloNametagFeature())
Manager.register(makeSleepEmoteFeature())
Manager.register(makeFlyingModeFeature())
Manager.register(makeWalkInAirFeature())
Manager.register(makeInvisibleCharFeature())

Manager.register(makeSetSpeedToPlayerFeature())
Manager.register(makeSetSpeedToPinFeature())
Manager.register(makeSetSpeedSwitchItemFeature())
Manager.register(makeSetHighJumpFeature())
Manager.register(makeFlyV2Feature())
Manager.register(makeAutoSwitchItemFeature())
Manager.register(makeShortcutPinsFeature())
Manager.register(makeAutoMoveFeature())
Manager.register(makeDeletePinFeature())

Manager.register(makeScanRecommendFeature({
	id = "rec_speed",
	name = "speed",
	keywords = "rekomendasi speed scan aman kecepatan",
	scanMode = "speed",
	sectionHeader = "REKOMENDASI SET",
}))
Manager.register(makeScanRecommendFeature({
	id = "rec_fly_speed",
	name = "fly speed",
	keywords = "rekomendasi fly speed scan aman terbang",
	scanMode = "fly_speed",
}))
Manager.register(makeScanRecommendFeature({
	id = "rec_high_jump",
	name = "high jump",
	keywords = "rekomendasi high jump scan aman lompat tinggi",
	scanMode = "high_jump",
}))
Manager.register(makeKalkulatorFeature())
Manager.register(makeFreeCamFeature())
Manager.register(makeAutoParkourFeature())

-- -------------------------------------------------------- tabs, rows, search

local rows = {}
local tabButtons = {}

local function refreshView()
	local query = Pure.trim(View.query)
	local searching = query ~= ""

	local shown = 0
	for _, row in ipairs(rows) do
		local visible
		if searching then
			visible = row.haystack ~= nil and Pure.matches(query, row.haystack)
		else
			visible = row.category == View.tab
		end
		row.frame.Visible = visible
		if visible then
			shown = shown + 1
		end
	end

	customSpeedHeader.Visible = (not searching) and (View.tab == "gear")
	recSetHeader.Visible = (not searching) and (View.tab == "scroll")

	local showHome = (not searching) and View.tab == "home"
	home.Visible = showHome
	updateHint()
	list.Visible = not showHome
	emptyLabel.Visible = (not showHome) and shown == 0
	if emptyLabel.Visible then
		if searching then
			emptyLabel.Text = 'No feature matches "' .. query .. '"'
		else
			emptyLabel.Text = "No features in this tab yet"
		end
	end

	local activeIndex = (not searching) and tabIndex[View.tab] or nil
	if activeIndex then
		tween(tabHighlight, Config.Anim.Slide, {
			Position = UDim2.new(0.5, 0, 0, tabCenters[activeIndex]),
			BackgroundTransparency = 0.35,
		}, Enum.EasingStyle.Back)
	else
		tween(tabHighlight, Config.Anim.Fast, { BackgroundTransparency = 1 })
	end
	for id, button in pairs(tabButtons) do
		tween(button, Config.Anim.Fast, { TextTransparency = (activeIndex and id == View.tab) and 0 or 0.4 })
	end
end

local function selectTab(id)
	View.tab = id
	View.query = ""
	searchBox.Text = ""
	searchBox:ReleaseFocus()
	refreshView()
end

for index, tab in ipairs(Tabs) do
	local button = new("TextButton", {
		Name = "Tab_" .. tab.id,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, tabCenters[index]),
		Size = UDim2.fromOffset(Config.Window.TabSize, Config.Window.TabSize),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = tab.icon,
		TextSize = 22,
		Font = Enum.Font.SourceSans,
		TextColor3 = Palette.Text,
		TextTransparency = 0.4,
		ZIndex = 2,
	}, sidebar)
	attachPress(button)
	tabButtons[tab.id] = button
	track(button.Activated:Connect(function()
		selectTab(tab.id)
	end))
end

local KNOB_OFF = UDim2.new(1, -41, 0.5, 0)
local KNOB_ON = UDim2.new(1, -15, 0.5, 0)

for order, feature in ipairs(Manager.features) do
	if feature.sectionHeader then
		local secLabel = new("TextLabel", {
			Name = "Section_" .. feature.id,
			LayoutOrder = order * 10 - 1,
			Size = UDim2.new(1, -6, 0, 20),
			BackgroundTransparency = 1,
			Text = feature.sectionHeader,
			TextColor3 = Palette.AccentLight,
			Font = Enum.Font.GothamBlack,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			Visible = false,
			ZIndex = 2,
		}, list)
		table.insert(rows, {
			frame = secLabel,
			category = feature.category,
			haystack = feature.sectionHeader .. " " .. feature.name,
		})
	end

	local rowLayoutOrder = order * 10
	if feature.customWidget == "rec_range_row" then
		local frame = new("Frame", {
			Name = "Row_" .. feature.id,
			LayoutOrder = rowLayoutOrder,
			Size = UDim2.new(1, -6, 0, Config.Window.RowHeight),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 2,
		}, list)

		new("TextLabel", {
			Name = "Label",
			Size = UDim2.new(0.45, 0, 1, 0),
			BackgroundTransparency = 1,
			Text = feature.name,
			TextColor3 = Palette.Text,
			Font = Enum.Font.GothamMedium,
			TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 2,
		}, frame)

		local rangeBadge = new("TextButton", {
			Name = "RangeBadge",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -2, 0.5, 0),
			Size = UDim2.fromOffset(78, 22),
			BackgroundColor3 = Palette.Row,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "N-N",
			TextColor3 = Palette.AccentLight,
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			ZIndex = 3,
		}, frame)
		new("UICorner", { CornerRadius = UDim.new(0, 6) }, rangeBadge)
		new("UIStroke", { Color = Palette.Stroke, Thickness = 1 }, rangeBadge)
		attachPress(rangeBadge)
		recRangeLabels[feature.scanMode] = rangeBadge

		track(rangeBadge.Activated:Connect(function()
			local txt, val = scanAndRecommend(feature.scanMode)
			rangeBadge.Text = txt
			notify("Rekomendasi Aman", string.format("%s: aman %s (set %g)", feature.name, txt, val))
		end))

		table.insert(rows, {
			frame = frame,
			category = feature.category,
			haystack = feature.name .. " " .. feature.keywords .. " rekomendasi aman n-n",
		})
	elseif feature.customWidget == "auto_parkour_block" then
		local block = new("Frame", {
			Name = "Row_" .. feature.id,
			LayoutOrder = rowLayoutOrder,
			Size = UDim2.new(1, -6, 0, 52),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 2,
		}, list)

		new("TextLabel", {
			Position = UDim2.fromOffset(0, 0),
			Size = UDim2.new(0.55, 0, 0, 24),
			BackgroundTransparency = 1,
			Text = feature.name,
			TextColor3 = Palette.Text,
			Font = Enum.Font.GothamMedium,
			TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 2,
		}, block)

		local toggle = new("TextButton", {
			Name = "Toggle",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(1, -28, 0, 0),
			Size = UDim2.fromOffset(52, 24),
			BackgroundColor3 = Palette.SwitchOff,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "OFF",
			TextColor3 = Palette.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 2,
		}, block)
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, toggle)
		new("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) }, toggle)

		local knob = new("Frame", {
			Name = "Knob",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = KNOB_OFF,
			Size = UDim2.fromOffset(18, 18),
			BackgroundColor3 = Palette.Knob,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, toggle)
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, knob)

		feature.ui = {
			setOn = function(on)
				toggle.Text = on and "ON" or "OFF"
				toggle.TextXAlignment = on and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
				tween(toggle, Config.Anim.Fast, { BackgroundColor3 = on and Palette.Accent or Palette.SwitchOff })
				tween(knob, Config.Anim.Fast, { Position = on and KNOB_ON or KNOB_OFF }, Enum.EasingStyle.Back)
			end,
		}
		track(toggle.Activated:Connect(function()
			Manager.set(feature.id, not feature.enabled)
		end))

		local atasBtn = new("TextButton", {
			Name = "DirAtas",
			Position = UDim2.fromOffset(0, 27),
			Size = UDim2.fromOffset(72, 22),
			BackgroundColor3 = Palette.Row,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "Atas",
			TextColor3 = Palette.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 11,
			ZIndex = 3,
		}, block)
		new("UICorner", { CornerRadius = UDim.new(0, 6) }, atasBtn)
		attachPress(atasBtn)

		local bawahBtn = new("TextButton", {
			Name = "DirBawah",
			Position = UDim2.fromOffset(78, 27),
			Size = UDim2.fromOffset(78, 22),
			BackgroundColor3 = Palette.Row,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "Bawah",
			TextColor3 = Palette.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 11,
			ZIndex = 3,
		}, block)
		new("UICorner", { CornerRadius = UDim.new(0, 6) }, bawahBtn)
		attachPress(bawahBtn)

		local function syncParkourChoice()
			atasBtn.BackgroundColor3 = (parkourState.choice == "atas") and Palette.Accent or Palette.Row
			bawahBtn.BackgroundColor3 = (parkourState.choice == "bawah") and Palette.Accent or Palette.Row
		end
		parkourState.onChoiceChanged = syncParkourChoice
		syncParkourChoice()

		track(atasBtn.Activated:Connect(function()
			parkourState.choice = "atas"
			syncParkourChoice()
			if not feature.enabled then
				Manager.set(feature.id, true)
			end
			notify("Auto Parkour", "Target daratan terdekat: ATAS")
		end))

		track(bawahBtn.Activated:Connect(function()
			parkourState.choice = "bawah"
			syncParkourChoice()
			if not feature.enabled then
				Manager.set(feature.id, true)
			end
			notify("Auto Parkour", "Target daratan terdekat: BAWAH")
		end))

		table.insert(rows, {
			frame = block,
			category = feature.category,
			haystack = feature.name .. " " .. feature.keywords .. " atas bawah tengah",
		})
	elseif feature.customWidget == "auto_switch_block" then
		local blockHeight = 56
		local block = new("Frame", {
			Name = "Row_" .. feature.id,
			LayoutOrder = rowLayoutOrder,
			Size = UDim2.new(1, -6, 0, blockHeight),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 2,
		}, list)

		new("TextLabel", {
			Name = "Label",
			Position = UDim2.fromOffset(0, 0),
			Size = UDim2.new(0.32, 0, 0, 24),
			BackgroundTransparency = 1,
			Text = feature.name,
			TextColor3 = Palette.Text,
			Font = Enum.Font.GothamMedium,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 2,
		}, block)

		local selectedLabel = new("TextLabel", {
			Name = "SelectedItemsLabel",
			Position = UDim2.new(0.33, 0, 0, 0),
			Size = UDim2.new(0.27, 0, 0, 24),
			BackgroundTransparency = 1,
			Text = "pilih item mu (0/6)",
			TextColor3 = Palette.HintText,
			Font = Enum.Font.GothamMedium,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 2,
		}, block)
		autoSwitchRowRefs.selectedLabel = selectedLabel

		local viewAllBtn = new("TextButton", {
			Name = "ViewAllItems",
			Position = UDim2.new(0.61, 0, 0, 1),
			Size = UDim2.new(0.39, 0, 0, 22),
			BackgroundColor3 = Palette.Accent,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "view all your item*",
			TextColor3 = Palette.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 11,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 3,
		}, block)
		new("UICorner", { CornerRadius = UDim.new(0, 6) }, viewAllBtn)
		attachPress(viewAllBtn)
		track(viewAllBtn.Activated:Connect(toggleFloatingItemPicker))

		local goBtn = new("TextButton", {
			Name = "GoButton",
			Position = UDim2.new(0.34, 0, 0, 28),
			Size = UDim2.fromOffset(44, 24),
			BackgroundColor3 = Palette.BtnGo,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "GO",
			TextColor3 = Palette.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 11,
			ZIndex = 3,
		}, block)
		new("UICorner", { CornerRadius = UDim.new(0, 12) }, goBtn)
		attachPress(goBtn)
		autoSwitchRowRefs.goBtn = goBtn

		local editBtn = new("TextButton", {
			Name = "EditButton",
			Position = UDim2.new(0.34, 52, 0, 28),
			Size = UDim2.fromOffset(44, 24),
			BackgroundColor3 = Palette.BtnEdit,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "edit",
			TextColor3 = Palette.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 11,
			ZIndex = 3,
		}, block)
		new("UICorner", { CornerRadius = UDim.new(0, 12) }, editBtn)
		attachPress(editBtn)
		autoSwitchRowRefs.editBtn = editBtn

		local stopBtn = new("TextButton", {
			Name = "StopButton",
			Position = UDim2.new(0.34, 104, 0, 28),
			Size = UDim2.fromOffset(50, 24),
			BackgroundColor3 = Palette.BtnStop,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "STOP",
			TextColor3 = Palette.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 11,
			ZIndex = 3,
		}, block)
		new("UICorner", { CornerRadius = UDim.new(0, 12) }, stopBtn)
		attachPress(stopBtn)
		autoSwitchRowRefs.stopBtn = stopBtn

		track(goBtn.Activated:Connect(function()
			feature.enabled = true
			startAutoSwitchCycle()
		end))
		track(editBtn.Activated:Connect(function()
			pauseAutoSwitchForEdit()
		end))
		track(stopBtn.Activated:Connect(function()
			feature.enabled = false
			stopAutoSwitchCycle()
		end))

		feature.ui = {
			setOn = function(on)
				if not on then
					ItemState.running = false
					ItemState.paused = false
					syncAutoSwitchButtons()
				end
			end,
		}

		table.insert(rows, {
			frame = block,
			category = feature.category,
			haystack = feature.name .. " " .. feature.keywords .. " pilih item mu view all your item go stop edit",
		})
	elseif feature.customWidget == "auto_move_block" then
		local block = new("Frame", {
			Name = "Row_" .. feature.id,
			LayoutOrder = rowLayoutOrder,
			Size = UDim2.new(1, -6, 0, 96),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 2,
		}, list)

		new("TextLabel", {
			Position = UDim2.fromOffset(0, 0),
			Size = UDim2.new(0.38, 0, 0, 20),
			BackgroundTransparency = 1,
			Text = "auto move",
			TextColor3 = Palette.Text,
			Font = Enum.Font.GothamMedium,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 2,
		}, block)

		new("TextLabel", {
			Position = UDim2.new(0.38, 0, 0, 0),
			Size = UDim2.new(0.28, 0, 0, 20),
			BackgroundTransparency = 1,
			Text = "maks 3*",
			TextColor3 = Palette.HintText,
			Font = Enum.Font.GothamMedium,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 2,
		}, block)

		local slotContainer = new("Frame", {
			Position = UDim2.fromOffset(0, 22),
			Size = UDim2.new(0.56, 0, 0, 66),
			BackgroundColor3 = Palette.PinBox,
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
			ZIndex = 2,
		}, block)
		new("UICorner", { CornerRadius = UDim.new(0, 8) }, slotContainer)
		new("UIStroke", { Color = Palette.Stroke, Thickness = 1 }, slotContainer)

		local amButtons, amStrokes, amDelButtons = {}, {}, {}
		for i = 1, Config.AutoMove.MaxSlots do
			local slotBtn = new("TextButton", {
				Name = "AMSlot_" .. i,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new((i - 0.5) / Config.AutoMove.MaxSlots, 0, 0.5, 0),
				Size = UDim2.fromOffset(50, 50),
				BackgroundColor3 = Palette.RecYellow,
				BackgroundTransparency = 0.85,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Text = tostring(i),
				TextColor3 = Palette.Window,
				TextTransparency = 0.6,
				Font = Enum.Font.GothamBlack,
				TextSize = 18,
				ZIndex = 3,
			}, slotContainer)
			new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, slotBtn)
			amStrokes[i] = new("UIStroke", { Color = Palette.RecGreen, Thickness = 3, Transparency = 1 }, slotBtn)
			attachPress(slotBtn)
			track(slotBtn.Activated:Connect(function()
				playAutoMoveSlot(i)
			end))
			amButtons[i] = slotBtn

			local delBtn = new("TextButton", {
				Name = "AMDel_" .. i,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, 2, 0, -2),
				Size = UDim2.fromOffset(18, 18),
				BackgroundColor3 = Palette.RecRed,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Text = "×",
				TextColor3 = Palette.Text,
				Font = Enum.Font.GothamBlack,
				TextSize = 12,
				Visible = false,
				ZIndex = 4,
			}, slotBtn)
			new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, delBtn)
			attachPress(delBtn)
			track(delBtn.Activated:Connect(function()
				if AutoMove.playingSlot == i then
					stopAutoMovePlayback()
				end
				AutoMove.slots[i] = nil
				if type(AutoMove.onUiSync) == "function" then
					AutoMove.onUiSync()
				end
				notify("Auto Move", "Rekaman slot " .. i .. " dihapus")
			end))
			amDelButtons[i] = delBtn
		end

		AutoMove.onUiSync = function()
			for i = 1, Config.AutoMove.MaxSlots do
				local filled = AutoMove.slots[i] ~= nil
				local playing = AutoMove.playingSlot == i
				amButtons[i].BackgroundTransparency = filled and 0.05 or 0.82
				amButtons[i].TextTransparency = filled and 0 or 0.65
				amStrokes[i].Transparency = playing and 0 or 1
				amDelButtons[i].Visible = filled
			end
		end

		new("TextLabel", {
			Position = UDim2.new(0.59, 0, 0, 22),
			Size = UDim2.new(0.41, 0, 0, 18),
			BackgroundTransparency = 1,
			Text = "munculkan tombol",
			TextColor3 = Palette.Text,
			Font = Enum.Font.GothamMedium,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 2,
		}, block)

		local showBarBtn = new("TextButton", {
			Name = "ShowRecBar",
			Position = UDim2.new(0.59, 0, 0, 44),
			Size = UDim2.fromOffset(36, 36),
			BackgroundColor3 = Palette.RecGreen,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "●",
			TextColor3 = Palette.Window,
			Font = Enum.Font.GothamBlack,
			TextSize = 18,
			ZIndex = 3,
		}, block)
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, showBarBtn)
		new("UIStroke", { Color = Palette.Text, Thickness = 1.5, Transparency = 0.5 }, showBarBtn)
		attachPress(showBarBtn)
		track(showBarBtn.Activated:Connect(function()
			autoMoveBar.Visible = not autoMoveBar.Visible
		end))

		table.insert(rows, {
			frame = block,
			category = feature.category,
			haystack = feature.name .. " " .. feature.keywords .. " munculkan tombol maks 3",
		})
	elseif feature.customWidget == "hapus_pin_block" then
		local block = new("Frame", {
			Name = "Row_" .. feature.id,
			LayoutOrder = rowLayoutOrder,
			Size = UDim2.new(1, -6, 0, Config.Window.RowHeight + 4),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 2,
		}, list)

		new("TextLabel", {
			Size = UDim2.fromOffset(82, Config.Window.RowHeight + 4),
			BackgroundTransparency = 1,
			Text = "hapus pin",
			TextColor3 = Palette.Text,
			Font = Enum.Font.GothamMedium,
			TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 2,
		}, block)

		local openDelBtn = new("TextButton", {
			Name = "OpenDeletePin",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 88, 0.5, 0),
			Size = UDim2.fromOffset(64, 24),
			BackgroundColor3 = Palette.Accent,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = string.format("%d/%d", PinStore.count(), Config.Pins.Max),
			TextColor3 = Palette.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			ZIndex = 3,
		}, block)
		new("UICorner", { CornerRadius = UDim.new(0, 6) }, openDelBtn)
		attachPress(openDelBtn)
		deletePinCountLabel = openDelBtn

		track(openDelBtn.Activated:Connect(function()
			deletePinModal.Visible = not deletePinModal.Visible
			if deletePinModal.Visible then
				refreshDeletePinModal()
			end
		end))

		table.insert(rows, {
			frame = block,
			category = feature.category,
			haystack = feature.name .. " " .. feature.keywords,
		})
	else
		local isAction = feature.actionLabel ~= nil
		local frame = new("Frame", {
			Name = "Row_" .. feature.id,
			LayoutOrder = rowLayoutOrder,
			Size = UDim2.new(1, -6, 0, Config.Window.RowHeight),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 2,
		}, list)
		new("TextLabel", {
			Name = "Label",
			Size = UDim2.new(1, -(60 + (feature.input and 74 or 0)), 1, 0),
			BackgroundTransparency = 1,
			Text = feature.name,
			TextColor3 = Palette.Text,
			Font = Enum.Font.GothamMedium,
			TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 2,
		}, frame)

		local toggle = new("TextButton", {
			Name = "Toggle",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -28, 0.5, 0),
			Size = UDim2.fromOffset(52, 24),
			BackgroundColor3 = isAction and Palette.Accent or Palette.SwitchOff,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = isAction and feature.actionLabel or "OFF",
			TextColor3 = Palette.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextXAlignment = isAction and Enum.TextXAlignment.Center or Enum.TextXAlignment.Right,
			ZIndex = 2,
		}, frame)
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, toggle)
		new("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) }, toggle)

		if isAction then
			attachPress(toggle)
			feature.ui = {
				setOn = function(on)
					if on then
						tween(toggle, Config.Anim.Press, { BackgroundColor3 = Palette.AccentLight }, nil, function()
							tween(toggle, Config.Anim.Slide, { BackgroundColor3 = Palette.Accent })
						end)
					end
				end,
			}
		else
			local knob = new("Frame", {
				Name = "Knob",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = KNOB_OFF,
				Size = UDim2.fromOffset(18, 18),
				BackgroundColor3 = Palette.Knob,
				BorderSizePixel = 0,
				ZIndex = 3,
			}, frame)
			new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, knob)
			local function squash(wide)
				tween(knob, Config.Anim.Press, { Size = UDim2.fromOffset(wide and 24 or 18, 18) })
			end
			track(toggle.InputBegan:Connect(function(input)
				local inputType = input.UserInputType
				if inputType == Enum.UserInputType.MouseButton1 or inputType == Enum.UserInputType.Touch then
					squash(true)
				end
			end))
			track(toggle.InputEnded:Connect(function()
				squash(false)
			end))
			track(toggle.MouseLeave:Connect(function()
				squash(false)
			end))
			feature.ui = {
				setOn = function(on)
					toggle.Text = on and "ON" or "OFF"
					toggle.TextXAlignment = on and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
					tween(toggle, Config.Anim.Fast, { BackgroundColor3 = on and Palette.Accent or Palette.SwitchOff })
					tween(knob, Config.Anim.Fast, { Position = on and KNOB_ON or KNOB_OFF }, Enum.EasingStyle.Back)
				end,
			}
		end
		track(toggle.Activated:Connect(function()
			Manager.set(feature.id, not feature.enabled)
		end))

		if feature.input then
			local box = new("TextBox", {
				Name = "Input",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -62, 0.5, 0),
				Size = UDim2.fromOffset(64, 22),
				BackgroundColor3 = Palette.InputBg,
				BorderSizePixel = 0,
				ClearTextOnFocus = false,
				Text = "",
				PlaceholderText = feature.input.placeholder,
				PlaceholderColor3 = Palette.InputPlaceholder,
				TextColor3 = Palette.InputText,
				Font = Enum.Font.GothamMedium,
				TextSize = 13,
				ZIndex = 2,
			}, frame)
			new("UICorner", { CornerRadius = UDim.new(0, 6) }, box)
			feature.input.read = function()
				return box.Text
			end
			track(box.FocusLost:Connect(function()
				box.Text = feature.input.commit(box.Text)
			end))
		end

		table.insert(rows, {
			frame = frame,
			category = feature.category,
			haystack = feature.name .. " " .. feature.keywords,
		})
	end
end

table.insert(rows, { frame = pinBox, category = "pin" })
syncAutoSwitchButtons()

track(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	View.query = searchBox.Text
	refreshView()
end))

-- ------------------------------------------------------------------ bubble

local bubble = new("TextButton", {
	Name = "Bubble",
	Position = UDim2.fromOffset(Config.Bubble.StartX, Config.Bubble.StartY),
	Size = UDim2.fromOffset(Config.Bubble.Size, Config.Bubble.Size),
	BackgroundColor3 = Palette.Bubble,
	BackgroundTransparency = Palette.BubbleTransparency,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "",
	Active = true,
	ZIndex = 6,
}, screenGui)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, bubble)

local bubbleDrag = attachDrag(bubble, bubble, function()
	return Config.Bubble.Size
end)
track(bubble.InputBegan:Connect(function(input)
	local inputType = input.UserInputType
	if inputType == Enum.UserInputType.MouseButton1 or inputType == Enum.UserInputType.Touch then
		tween(bubble, Config.Anim.Press, { BackgroundTransparency = 0.15 })
	end
end))
track(bubble.InputEnded:Connect(function()
	tween(bubble, Config.Anim.Fast, { BackgroundTransparency = Palette.BubbleTransparency })
end))

local windowShown = true
local windowRest = nil
local windowAnim = 0

local function setWindowShown(shown)
	if shown == windowShown then
		return
	end
	windowShown = shown
	windowAnim = windowAnim + 1
	local mine = windowAnim
	local slide = UDim2.fromOffset(0, 14)
	if shown then
		window.Visible = true
		window.Position = (windowRest or window.Position) + slide
		tween(window, Config.Anim.Slide, { Position = windowRest or window.Position }, Enum.EasingStyle.Back)
	else
		windowRest = window.Position
		tween(window, Config.Anim.Fast, { Position = windowRest + slide }, nil, function()
			if mine == windowAnim then
				window.Visible = false
				window.Position = windowRest
			end
		end)
	end
end

track(bubble.Activated:Connect(function()
	if bubbleDrag.moved then
		return
	end
	setWindowShown(not windowShown)
end))

-- ------------------------------------------------------------------ layout

local function windowWidth()
	return Config.Window.Width * scale
end

local function pickerWidth()
	return Config.Picker.Width * scale
end

local function itemPickerWidth()
	return Config.ItemPicker.Width * scale
end

attachDrag(grip, window, windowWidth)
attachDrag(sidebar, window, windowWidth)
attachDrag(pickerTitleBar, picker, pickerWidth)
attachDrag(itemTitleBar, itemFloating, itemPickerWidth)

local function applyLayout()
	local vp = viewportSize()
	scale = Pure.fitScale(vp.X, vp.Y, Config.Window.Width, Config.Window.Height,
		Config.Window.MinScale, Config.Window.MaxScale)
	windowScale.Scale = scale
	pickerScale.Scale = scale
	itemFloatingScale.Scale = scale
	pinQuickScale.Scale = scale
	deletePinScale.Scale = scale
	calcScale.Scale = scale
	reclamp(window, windowWidth())
	reclamp(picker, pickerWidth())
	reclamp(itemFloating, itemPickerWidth())
	reclamp(pinQuickModal, 270 * scale)
	reclamp(deletePinModal, 270 * scale)
	reclamp(calcModal, 220 * scale)
	reclamp(bubble, Config.Bubble.Size)
	reclamp(calcFloatingBtn, 46)
	reclamp(shortcutPlusBtn, Config.ShortcutPins.Size)
	reclamp(shortcutGoBtn, Config.ShortcutPins.Size)
	reclamp(shortcutModeBtn, Config.ShortcutPins.Size)
end

local function bindCamera()
	if viewportConnection then
		viewportConnection:Disconnect()
		viewportConnection = nil
	end
	local camera = workspace.CurrentCamera
	if camera then
		viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyLayout)
	end
	applyLayout()
end

placeCentered(window, windowWidth(), Config.Window.Height * scale)
placeCentered(picker, pickerWidth(), Config.Picker.Height * scale)
placeCentered(itemFloating, itemPickerWidth(), Config.ItemPicker.Height * scale)
placeCentered(pinQuickModal, 270 * scale, 238 * scale)
placeCentered(deletePinModal, 270 * scale, 210 * scale)
placeCentered(calcModal, 220 * scale, 268 * scale)
track(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera))
bindCamera()
PinStore.refreshUi()
refreshView()

-- --------------------------------------------------------------- public API

local Burza = {}
Burza.Version = Config.Version
Burza._loaded = true

function Burza.setEnabled(id, on)
	Manager.set(id, on and true or false)
end

function Burza.setCustomSpeed(value)
	local clamped = Pure.clampSpeed(value, Config.Move.CustomSpeedMin, Config.Move.CustomSpeedMax)
	if not clamped then
		return false
	end
	customSpeed = clamped
	return true
end

function Burza.getCustomSpeed()
	return customSpeed
end

function Burza.destroy()
	stopAutoSwitchCycle()
	stopRecordingLoop()
	stopAutoMovePlayback()
	pinQuickTpSlot.stop()
	Manager.stopAll()
	SpeedControl.releaseAll()
	Picker.close()
	itemFloating.Visible = false
	pinQuickModal.Visible = false
	deletePinModal.Visible = false
	calcModal.Visible = false
	calcFloatingBtn.Visible = false
	autoMoveBar.Visible = false
	shortcutPlusBtn.Visible = false
	shortcutGoBtn.Visible = false
	shortcutModeBtn.Visible = false
	for _, connection in ipairs(connections) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	connections = {}
	if viewportConnection then
		viewportConnection:Disconnect()
		viewportConnection = nil
	end
	PinStore.clear()
	screenGui:Destroy()
	if registry[Config.SingletonKey] == Burza then
		registry[Config.SingletonKey] = nil
	end
end

registry[Config.SingletonKey] = Burza
return Burza

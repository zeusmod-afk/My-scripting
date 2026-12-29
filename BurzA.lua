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
	error("[Burza] client-side only", 0)
end

local Config = {
	Version = "0.7.0",
	GuiName = "BurzaHub",
	SingletonKey = "__BurzaHub",
	DragThreshold = 6,

	Window = {
		Width = 500,
		Height = 272,
		SidebarWidth = 48,
		MinScale = 0.5,
		MaxScale = 1,
		KeepVisible = 60,
		RowHeight = 28,
		RowGap = 5,
		TabSize = 42,
		TabGap = 2,
	},
	Bubble = { Size = 44, StartX = 16, StartY = 72 },
	Picker = { Width = 260, Height = 280 },
	ItemPicker = { Width = 250, Height = 260, MaxSelected = 6 },
	ShortcutPins = { Size = 46, StartX = 16, PlusY = 148, GoY = 204, ModeY = 260 },
	AutoMove = { MaxSlots = 3, SampleInterval = 0.03 },
	FloatingToggle = {
		Width = 136,
		Height = 32,
		StartX = 16,
		StartY = 320,
		StepY = 38,
		DoubleClickWindow = 0.35,
	},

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
		MarkerColor = Color3.fromRGB(206, 87, 79),
	},

	Speed = { Min = 1, Max = 1000 },
	Jump = { Min = 1, Max = 500, Default = 75 },
	Switch = { MinInterval = 0.05, MaxInterval = 30, DefaultInterval = 0.5, MaxItems = 6 },
	Fly = {
		DefaultSpeed = 50,
		DeadZone = 0.05,
		BobAmplitude = 0.16,
		BobFrequency = 5.5,
		WallPushAssist = true,
		VerticalSpeedFactor = 0.9,
	},
	Sweep = { BatchSize = 2000 },
	XRay = { Level = 0.5 },
	Flashlight = {
		Brightness = 3.2,
		ClockTime = 14,
		LightRange = 140,
		LightBrightness = 4,
	},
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
	SleepEmote = { LieOffsetY = -1.85, PitchRad = math.rad(-90) },
	WalkInAir = { FloorSize = Vector3.new(7, 0.5, 7), OffsetY = -3.15, Transparency = 0.72 },
	Anim = { Fast = 0.14, Press = 0.08, Slide = 0.22, PressScale = 0.93 },
}

local Palette = {
	Window = Color3.fromRGB(10, 15, 22),
	Stroke = Color3.fromRGB(24, 52, 74),
	SidebarFrom = Color3.fromRGB(125, 103, 16),
	SidebarTo = Color3.fromRGB(13, 105, 114),
	TabActive = Color3.fromRGB(220, 228, 236),
	Text = Color3.fromRGB(255, 255, 255),
	Muted = Color3.fromRGB(142, 152, 164),
	Brand = Color3.fromRGB(1, 95, 129),
	BrandHex = "#015F81",
	Search = Color3.fromRGB(36, 48, 62),
	SearchPlaceholder = Color3.fromRGB(190, 202, 214),
	Bubble = Color3.fromRGB(33, 150, 244),
	BubbleTransparency = 0.28,
	Row = Color3.fromRGB(20, 30, 42),
	PinBox = Color3.fromRGB(48, 60, 74),
	PinBoxTransparency = 0.25,
	PinRed = Color3.fromRGB(206, 87, 79),
	Accent = Color3.fromRGB(33, 150, 244),
	AccentLight = Color3.fromRGB(100, 181, 246),
	SwitchOff = Color3.fromRGB(82, 92, 104),
	Knob = Color3.fromRGB(248, 250, 252),
	InputBg = Color3.fromRGB(133, 161, 183),
	InputText = Color3.fromRGB(14, 22, 30),
	InputPlaceholder = Color3.fromRGB(64, 84, 102),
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
	GrayNeutral = Color3.fromRGB(140, 140, 140),
}

local registry = shared or _G
do
	local existing = registry[Config.SingletonKey]
	local guiParent = LocalPlayer:FindFirstChild("PlayerGui")
	if type(existing) == "table" and (existing._loaded == true or (guiParent and guiParent:FindFirstChild(Config.GuiName))) then
		return existing
	end
end

local function trim(s)
	return (string.gsub(string.gsub(s, "^%s+", ""), "%s+$", ""))
end

local function isSaneVector(v, limit)
	return v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) <= limit and math.abs(v.Y) <= limit and math.abs(v.Z) <= limit
end

local function parseNumber(text, minV, maxV)
	local num = tonumber(trim(text))
	if not num or num ~= num or num == math.huge or num == -math.huge then
		return nil
	end
	local clamped = math.clamp(num, minV, maxV)
	return clamped, clamped ~= num
end

local function matchesQuery(query, haystack)
	local q = string.lower(trim(query))
	if q == "" then
		return true
	end
	local h = string.lower(haystack)
	for token in string.gmatch(q, "%S+") do
		if not string.find(h, token, 1, true) then
			return false
		end
	end
	return true
end

local function playerLabel(displayName, userName)
	if displayName == nil or displayName == "" or displayName == userName then
		return userName
	end
	return displayName .. " (@" .. userName .. ")"
end

local function clampPosition(x, y, width, vpW, vpH, keep)
	local minX = keep - width
	return math.clamp(x, minX, math.max(vpW - keep, minX)), math.clamp(y, 0, math.max(vpH - keep, 0))
end

local function firstFreeSlot(tbl, maxSlots)
	for i = 1, maxSlots do
		if not tbl[i] then
			return i
		end
	end
	return nil
end

local connections = {}
local viewportConnection = nil

local function track(conn)
	table.insert(connections, conn)
	return conn
end

local function new(className, props, parent)
	local inst = Instance.new(className)
	for k, v in pairs(props) do
		inst[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function notify(title, text)
	pcall(function()
		StarterGui:SetCore("SendNotification", { Title = title, Text = text, Duration = 4 })
	end)
end

local function tween(inst, seconds, goals, style, onDone)
	local tw = TweenService:Create(inst, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goals)
	if onDone then
		tw.Completed:Connect(onDone)
	end
	tw:Play()
	return tw
end

local function attachPress(button)
	local sc = new("UIScale", { Name = "Press", Scale = 1 }, button)
	local function release()
		tween(sc, Config.Anim.Press, { Scale = 1 })
	end
	track(button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			tween(sc, Config.Anim.Press, { Scale = Config.Anim.PressScale })
		end
	end))
	track(button.InputEnded:Connect(release))
	track(button.MouseLeave:Connect(release))
end

local function viewportSize()
	local cam = workspace.CurrentCamera
	return cam and cam.ViewportSize or Vector2.new(800, 400)
end

local function fitScale(vp)
	local s = math.min(vp.X * 0.94 / Config.Window.Width, vp.Y * 0.9 / Config.Window.Height, Config.Window.MaxScale)
	return math.clamp(s, Config.Window.MinScale, Config.Window.MaxScale)
end

local scale = fitScale(viewportSize())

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
	local x, y = clampPosition(target.Position.X.Offset, target.Position.Y.Offset, width, vp.X, vp.Y, Config.Window.KeepVisible)
	target.Position = UDim2.fromOffset(x, y)
end

local function placeCentered(target, width, height)
	local vp = viewportSize()
	local x, y = clampPosition((vp.X - width) / 2, (vp.Y - height) / 2, width, vp.X, vp.Y, Config.Window.KeepVisible)
	target.Position = UDim2.fromOffset(x, y)
end

local function attachDrag(handle, target, getWidth)
	local state = { moved = false }
	local dragging = false
	local dragInput = nil
	local dragStart = nil
	local startX, startY = 0, 0

	track(handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			state.moved = false
			dragStart = input.Position
			startX = target.Position.X.Offset
			startY = target.Position.Y.Offset
			local ended
			ended = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					ended:Disconnect()
				end
			end)
		end
	end))

	track(handle.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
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
		local x, y = clampPosition(startX + delta.X, startY + delta.Y, getWidth(), vp.X, vp.Y, Config.Window.KeepVisible)
		target.Position = UDim2.fromOffset(x, y)
	end))

	return state
end

local FloatingQueue = { items = {}, byId = {}, lastTap = 0 }
local Manager = { features = {}, byId = {} }

local function relayoutFloating()
	local cfg = Config.FloatingToggle
	for i, entry in ipairs(FloatingQueue.items) do
		if entry.button and entry.button.Parent then
			entry.button.Position = UDim2.fromOffset(cfg.StartX, cfg.StartY + (i - 1) * cfg.StepY)
		end
	end
end

local function setFloatingState(id, isOn)
	local entry = FloatingQueue.byId[id]
	if not entry or not entry.button then
		return
	end
	entry.button.Text = string.format("%s: %s", entry.name, isOn and "ON" or "OFF")
	entry.button.BackgroundColor3 = isOn and Palette.Accent or Palette.SwitchOff
end

local function ensureFloatingToggle(feature)
	if feature.actionLabel then
		return
	end
	if FloatingQueue.byId[feature.id] then
		setFloatingState(feature.id, true)
		return
	end

	local cfg = Config.FloatingToggle
	local btn = new("TextButton", {
		Name = "Float_" .. feature.id,
		Size = UDim2.fromOffset(cfg.Width, cfg.Height),
		BackgroundColor3 = Palette.Accent,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = feature.name .. ": ON",
		TextColor3 = Palette.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Active = true,
		ZIndex = 12,
	}, screenGui)
	new("UICorner", { CornerRadius = UDim.new(0, 16) }, btn)
	new("UIStroke", { Color = Palette.Text, Thickness = 1.4, Transparency = 0.25 }, btn)
	attachPress(btn)

	local drag = attachDrag(btn, btn, function()
		return cfg.Width
	end)
	track(btn.Activated:Connect(function()
		if not drag.moved then
			Manager.set(feature.id, not feature.enabled)
		end
	end))

	local entry = { id = feature.id, name = feature.name, button = btn }
	table.insert(FloatingQueue.items, entry)
	FloatingQueue.byId[feature.id] = entry
	relayoutFloating()
end

local function dismissOldestFloating()
	if #FloatingQueue.items == 0 then
		return
	end
	local oldest = table.remove(FloatingQueue.items, 1)
	FloatingQueue.byId[oldest.id] = nil
	if oldest.button and oldest.button.Parent then
		oldest.button:Destroy()
	end
	relayoutFloating()
end

local function clearFloatingToggles()
	for _, entry in ipairs(FloatingQueue.items) do
		if entry.button and entry.button.Parent then
			entry.button:Destroy()
		end
	end
	FloatingQueue.items = {}
	FloatingQueue.byId = {}
end

track(UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local now = os.clock()
	if now - FloatingQueue.lastTap <= Config.FloatingToggle.DoubleClickWindow then
		FloatingQueue.lastTap = 0
		dismissOldestFloating()
	else
		FloatingQueue.lastTap = now
	end
end))

local window = new("Frame", {
	Name = "Window",
	Size = UDim2.fromOffset(Config.Window.Width, Config.Window.Height),
	BackgroundColor3 = Palette.Window,
	BackgroundTransparency = 0.04,
	BorderSizePixel = 0,
	Active = true,
	ClipsDescendants = true,
	ZIndex = 2,
}, screenGui)
local windowScale = new("UIScale", { Scale = scale }, window)
new("UIStroke", { Color = Palette.Stroke, Thickness = 1.5 }, window)
new("UICorner", { CornerRadius = UDim.new(0, 12) }, window)

local Tabs = {
	{ id = "home", icon = "🏠" },
	{ id = "ghost", icon = "👻" },
	{ id = "pin", icon = "📌" },
	{ id = "bolt", icon = "⚡" },
	{ id = "gear", icon = "⚙️" },
	{ id = "scroll", icon = "📜" },
}
local tabIndex, tabCenters = {}, {}
local totalTabH = #Tabs * Config.Window.TabSize + (#Tabs - 1) * Config.Window.TabGap
for i, t in ipairs(Tabs) do
	tabIndex[t.id] = i
	tabCenters[i] = (Config.Window.Height - totalTabH) / 2 + (i - 1) * (Config.Window.TabSize + Config.Window.TabGap) + Config.Window.TabSize / 2
end

local sidebar = new("Frame", {
	Name = "Sidebar",
	Size = UDim2.new(0, Config.Window.SidebarWidth, 1, 0),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 3,
}, window)
new("UIGradient", { Color = ColorSequence.new(Palette.SidebarFrom, Palette.SidebarTo) }, sidebar)
new("UICorner", { CornerRadius = UDim.new(0, 12) }, sidebar)

local tabHighlight = new("Frame", {
	Name = "TabHighlight",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0, tabCenters[1]),
	Size = UDim2.fromOffset(Config.Window.TabSize, Config.Window.TabSize),
	BackgroundColor3 = Palette.TabActive,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 3,
}, sidebar)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, tabHighlight)

local content = new("Frame", {
	Name = "Content",
	Position = UDim2.fromOffset(Config.Window.SidebarWidth, 0),
	Size = UDim2.new(1, -Config.Window.SidebarWidth, 1, 0),
	BackgroundTransparency = 1,
	ZIndex = 3,
}, window)

local grip = new("Frame", {
	Name = "Grip",
	Size = UDim2.new(1, 0, 0, 16),
	BackgroundTransparency = 1,
	Active = true,
	ZIndex = 5,
}, content)
local gripBar = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0, 7),
	Size = UDim2.fromOffset(36, 3),
	BackgroundColor3 = Palette.Muted,
	BackgroundTransparency = 0.4,
	BorderSizePixel = 0,
	ZIndex = 5,
}, grip)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, gripBar)

local home = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4 }, content)
new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.4),
	Size = UDim2.new(1, -20, 0, 64),
	BackgroundTransparency = 1,
	RichText = true,
	Text = string.format('<font color="%s">{</font>BUR<font color="%s">Z</font>\'A<font color="%s">}</font>', Palette.BrandHex, Palette.BrandHex, Palette.BrandHex),
	TextColor3 = Palette.Muted,
	Font = Enum.Font.GothamBlack,
	TextSize = 52,
	ZIndex = 4,
}, home)
new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.62),
	Size = UDim2.new(1, -20, 0, 24),
	BackgroundTransparency = 1,
	Text = "SCRIPTER // DEVELOPER",
	TextColor3 = Palette.Brand,
	Font = Enum.Font.GothamBold,
	TextSize = 17,
	ZIndex = 4,
}, home)

local list = new("ScrollingFrame", {
	Name = "Features",
	Position = UDim2.fromOffset(10, 18),
	Size = UDim2.new(1, -20, 1, -58),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = Palette.Muted,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	Active = true,
	Visible = false,
	ZIndex = 4,
}, content)

local customSpeedHeader = new("TextLabel", {
	LayoutOrder = 0,
	Size = UDim2.new(1, -6, 0, 22),
	BackgroundTransparency = 1,
	Text = "CUSTOM SPEED*",
	TextColor3 = Palette.AccentLight,
	Font = Enum.Font.GothamBlack,
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left,
	Visible = false,
	ZIndex = 4,
}, list)
new("UIListLayout", { Padding = UDim.new(0, Config.Window.RowGap), SortOrder = Enum.SortOrder.LayoutOrder }, list)

local PinStore = { slots = {}, folder = nil, armed = nil, activeSlot = 1, onChange = nil }
local View = { tab = "home", query = "" }

local pinBoxWidth = Config.Window.Width - Config.Window.SidebarWidth - 26
local pinBox = new("Frame", {
	LayoutOrder = 1000,
	Size = UDim2.fromOffset(pinBoxWidth, Config.Pins.BoxHeight),
	BackgroundColor3 = Palette.PinBox,
	BackgroundTransparency = Palette.PinBoxTransparency,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 4,
}, list)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, pinBox)

local pinSlots, pinStrokes = {}, {}
local gridW = Config.Pins.Columns * Config.Pins.Cell + (Config.Pins.Columns - 1) * Config.Pins.CellGap
local gridH = Config.Pins.Rows * Config.Pins.Cell + (Config.Pins.Rows - 1) * Config.Pins.CellGap
for i = 1, Config.Pins.Max do
	local col = math.floor((i - 1) / Config.Pins.Rows)
	local row = (i - 1) % Config.Pins.Rows
	local x = (pinBoxWidth - gridW) / 2 + col * (Config.Pins.Cell + Config.Pins.CellGap)
	local y = (Config.Pins.BoxHeight - gridH) / 2 + row * (Config.Pins.Cell + Config.Pins.CellGap)
	local slot = new("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x + Config.Pins.Cell / 2, y + Config.Pins.Cell / 2),
		Size = UDim2.fromOffset(Config.Pins.Cell, Config.Pins.Cell),
		BackgroundColor3 = Palette.PinRed,
		BackgroundTransparency = 0.8,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = tostring(i),
		TextColor3 = Palette.Text,
		TextTransparency = 0.5,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		ZIndex = 5,
	}, pinBox)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, slot)
	pinStrokes[i] = new("UIStroke", { Color = Palette.Text, Thickness = 2, Transparency = 1 }, slot)
	attachPress(slot)
	pinSlots[i] = slot
	track(slot.Activated:Connect(function()
		PinStore.activeSlot = i
		PinStore.tap(i)
	end))
end

local tabHint = new("TextLabel", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 2),
	Size = UDim2.fromOffset(180, 14),
	BackgroundTransparency = 1,
	TextColor3 = Palette.HintText,
	Font = Enum.Font.GothamMedium,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Right,
	Visible = false,
	ZIndex = 6,
}, content)

local function updateHint()
	local text = nil
	if trim(View.query) == "" then
		if View.tab == "pin" then
			text = string.format("maks pin %d/%d", PinStore.count(), Config.Pins.Max)
		elseif View.tab == "bolt" then
			text = string.format("maks speed setting %d", Config.Speed.Max)
		elseif View.tab == "gear" then
			text = "CUSTOM SPEED*"
		end
	end
	tabHint.Visible = text ~= nil
	if text then
		tabHint.Text = text
	end
end

local emptyLabel = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.45, 0),
	Size = UDim2.new(1, -40, 0, 40),
	BackgroundTransparency = 1,
	TextColor3 = Palette.Muted,
	Font = Enum.Font.GothamMedium,
	TextSize = 14,
	TextWrapped = true,
	Visible = false,
	ZIndex = 4,
}, content)

local searchBar = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -8),
	Size = UDim2.new(0.84, 0, 0, 28),
	BackgroundColor3 = Palette.Search,
	BackgroundTransparency = 0.08,
	BorderSizePixel = 0,
	ZIndex = 5,
}, content)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, searchBar)
new("TextLabel", { Size = UDim2.fromOffset(28, 28), BackgroundTransparency = 1, Text = "🔍", TextSize = 15, ZIndex = 6 }, searchBar)
local searchBox = new("TextBox", {
	Position = UDim2.fromOffset(30, 0),
	Size = UDim2.new(1, -34, 1, 0),
	BackgroundTransparency = 1,
	ClearTextOnFocus = false,
	PlaceholderText = "search feature...",
	PlaceholderColor3 = Palette.SearchPlaceholder,
	TextColor3 = Palette.Text,
	TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamMedium,
	TextSize = 14,
	ZIndex = 6,
}, searchBar)
local searchStroke = new("UIStroke", { Color = Palette.Accent, Thickness = 1.5, Transparency = 1 }, searchBar)
track(searchBox.Focused:Connect(function()
	tween(searchStroke, Config.Anim.Fast, { Transparency = 0 })
end))
track(searchBox.FocusLost:Connect(function()
	tween(searchStroke, Config.Anim.Fast, { Transparency = 1 })
end))

local picker = new("Frame", {
	Size = UDim2.fromOffset(Config.Picker.Width, Config.Picker.Height),
	BackgroundColor3 = Palette.Window,
	BackgroundTransparency = 0.04,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
	ZIndex = 8,
}, screenGui)
local pickerScale = new("UIScale", { Scale = scale }, picker)
new("UIStroke", { Color = Palette.Stroke, Thickness = 1.2 }, picker)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, picker)

local pickerTitleBar = new("Frame", {
	Size = UDim2.new(1, 0, 0, 32),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 8,
}, picker)
new("UIGradient", { Color = ColorSequence.new(Palette.SidebarFrom, Palette.SidebarTo) }, pickerTitleBar)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, pickerTitleBar)
local pickerTitle = new("TextLabel", {
	Position = UDim2.fromOffset(10, 0),
	Size = UDim2.new(1, -48, 1, 0),
	BackgroundTransparency = 1,
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	ZIndex = 9,
}, pickerTitleBar)
local pickerClose = new("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -4, 0.5, 0),
	Size = UDim2.fromOffset(26, 26),
	BackgroundTransparency = 1,
	Text = "X",
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	ZIndex = 9,
}, pickerTitleBar)
local pickerList = new("ScrollingFrame", {
	Position = UDim2.fromOffset(6, 38),
	Size = UDim2.new(1, -12, 1, -44),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = Palette.Muted,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Active = true,
	ZIndex = 8,
}, picker)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, pickerList)
local pickerEmpty = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(1, -24, 0, 40),
	BackgroundTransparency = 1,
	Text = "No other players in this server",
	TextColor3 = Palette.Muted,
	Font = Enum.Font.GothamMedium,
	TextSize = 14,
	Visible = false,
	ZIndex = 9,
}, picker)

local Picker = { owner = nil, onPick = nil, onCancel = nil }
local playerButtons = {}

function Picker.refresh()
	for _, b in ipairs(playerButtons) do
		b:Destroy()
	end
	playerButtons = {}
	local others = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl ~= LocalPlayer then
			table.insert(others, pl)
		end
	end
	table.sort(others, function(a, b)
		return string.lower(playerLabel(a.DisplayName, a.Name)) < string.lower(playerLabel(b.DisplayName, b.Name))
	end)
	for i, pl in ipairs(others) do
		local b = new("TextButton", {
			LayoutOrder = i,
			Size = UDim2.new(1, -6, 0, 30),
			BackgroundColor3 = Palette.Row,
			BorderSizePixel = 0,
			Text = playerLabel(pl.DisplayName, pl.Name),
			TextColor3 = Palette.Text,
			Font = Enum.Font.GothamMedium,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 9,
		}, pickerList)
		new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8) }, b)
		new("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
		b.Activated:Connect(function()
			if Picker.onPick and pl.Parent == Players then
				local fn = Picker.onPick
				Picker.close()
				fn(pl)
			end
		end)
		table.insert(playerButtons, b)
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

track(pickerClose.Activated:Connect(function()
	local fn = Picker.onCancel
	Picker.close()
	if fn then
		fn()
	end
end))

local ItemState = { selectedOrder = {}, selectedSet = {}, running = false, paused = false, activeIndex = nil, onSelectionChanged = nil }

local function getOwnedItems()
	local out, seen = {}, {}
	for _, container in ipairs({ LocalPlayer:FindFirstChild("Backpack"), LocalPlayer.Character }) do
		if container then
			for _, tool in ipairs(container:GetChildren()) do
				if tool:IsA("Tool") and not seen[tool.Name] then
					seen[tool.Name] = true
					table.insert(out, tool.Name)
				end
			end
		end
	end
	table.sort(out, function(a, b)
		return string.lower(a) < string.lower(b)
	end)
	return out
end

local itemFloating = new("Frame", {
	Size = UDim2.fromOffset(Config.ItemPicker.Width, Config.ItemPicker.Height),
	BackgroundColor3 = Palette.Window,
	BackgroundTransparency = 0.03,
	BorderSizePixel = 0,
	Active = true,
	Visible = false,
	ZIndex = 8,
}, screenGui)
local itemFloatingScale = new("UIScale", { Scale = scale }, itemFloating)
new("UIStroke", { Color = Palette.Accent, Thickness = 1.2 }, itemFloating)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, itemFloating)

local itemTitleBar = new("Frame", {
	Size = UDim2.new(1, 0, 0, 30),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 8,
}, itemFloating)
new("UIGradient", { Color = ColorSequence.new(Palette.SidebarFrom, Palette.SidebarTo) }, itemTitleBar)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, itemTitleBar)
local itemTitleLabel = new("TextLabel", {
	Position = UDim2.fromOffset(10, 0),
	Size = UDim2.new(1, -66, 1, 0),
	BackgroundTransparency = 1,
	Text = "pilih item mu (0/6)",
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 9,
}, itemTitleBar)
local itemClearBtn = new("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -32, 0.5, 0),
	Size = UDim2.fromOffset(34, 20),
	BackgroundColor3 = Palette.SwitchOff,
	BorderSizePixel = 0,
	Text = "CLR",
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 10,
	ZIndex = 9,
}, itemTitleBar)
new("UICorner", { CornerRadius = UDim.new(0, 5) }, itemClearBtn)
local itemCloseBtn = new("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -4, 0.5, 0),
	Size = UDim2.fromOffset(22, 22),
	BackgroundTransparency = 1,
	Text = "X",
	TextColor3 = Palette.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	ZIndex = 9,
}, itemTitleBar)
local itemScroll = new("ScrollingFrame", {
	Position = UDim2.fromOffset(6, 36),
	Size = UDim2.new(1, -12, 1, -42),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = Palette.Muted,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Active = true,
	ZIndex = 8,
}, itemFloating)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, itemScroll)

local itemButtons = {}
local function refreshFloatingItems()
	for _, b in ipairs(itemButtons) do
		b:Destroy()
	end
	itemButtons = {}
	local items = getOwnedItems()
	itemTitleLabel.Text = string.format("pilih item mu (%d/%d)", #ItemState.selectedOrder, Config.ItemPicker.MaxSelected)
	for i, name in ipairs(items) do
		local picked = ItemState.selectedSet[name] == true
		local pos = nil
		if picked then
			for k, v in ipairs(ItemState.selectedOrder) do
				if v == name then
					pos = k
					break
				end
			end
		end
		local b = new("TextButton", {
			LayoutOrder = i,
			Size = UDim2.new(1, -4, 0, 28),
			BackgroundColor3 = picked and Palette.SelectedRow or Palette.Row,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = picked and string.format("[%d] %s", pos, name) or name,
			TextColor3 = Palette.Text,
			Font = picked and Enum.Font.GothamBold or Enum.Font.GothamMedium,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 9,
		}, itemScroll)
		new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, b)
		new("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
		track(b.Activated:Connect(function()
			if ItemState.selectedSet[name] then
				ItemState.selectedSet[name] = nil
				for k = #ItemState.selectedOrder, 1, -1 do
					if ItemState.selectedOrder[k] == name then
						table.remove(ItemState.selectedOrder, k)
					end
				end
			elseif #ItemState.selectedOrder < Config.ItemPicker.MaxSelected then
				ItemState.selectedSet[name] = true
				table.insert(ItemState.selectedOrder, name)
			else
				notify("Auto Switch", string.format("Maksimal %d item", Config.ItemPicker.MaxSelected))
				return
			end
			if ItemState.onSelectionChanged then
				ItemState.onSelectionChanged()
			end
			refreshFloatingItems()
		end))
		table.insert(itemButtons, b)
	end
end

local function toggleFloatingItemPicker()
	itemFloating.Visible = not itemFloating.Visible
	if itemFloating.Visible then
		refreshFloatingItems()
	end
end

track(itemCloseBtn.Activated:Connect(function()
	itemFloating.Visible = false
end))
track(itemClearBtn.Activated:Connect(function()
	ItemState.selectedOrder = {}
	ItemState.selectedSet = {}
	ItemState.activeIndex = nil
	if ItemState.onSelectionChanged then
		ItemState.onSelectionChanged()
	end
	refreshFloatingItems()
end))

local Session = {}
Session.__index = Session

function Session.new()
	return setmetatable({ cancelled = false, connections = {}, cleanups = {} }, Session)
end
function Session:connect(signal, handler)
	local c = signal:Connect(handler)
	table.insert(self.connections, c)
	return c
end
function Session:onCleanup(fn)
	table.insert(self.cleanups, fn)
end
function Session:cancel()
	if self.cancelled then
		return
	end
	self.cancelled = true
	for _, c in ipairs(self.connections) do
		c:Disconnect()
	end
	self.connections = {}
	for i = #self.cleanups, 1, -1 do
		pcall(self.cleanups[i])
	end
	self.cleanups = {}
end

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
		if feature.ui then
			feature.ui.setOn(true)
		end
		ensureFloatingToggle(feature)
		setFloatingState(feature.id, true)
		local ok, err = pcall(feature.start)
		if not ok then
			warn("[Burza] " .. feature.name .. ": " .. tostring(err))
			feature.enabled = false
			if feature.ui then
				feature.ui.setOn(false)
			end
			setFloatingState(feature.id, false)
			pcall(feature.stop)
		end
	else
		feature.enabled = false
		if feature.ui then
			feature.ui.setOn(false)
		end
		setFloatingState(feature.id, false)
		pcall(feature.stop)
	end
end

function Manager.stopAll()
	for _, feature in ipairs(Manager.features) do
		if feature.enabled then
			Manager.set(feature.id, false)
		end
	end
end

local customSpeed = Config.Move.CustomSpeedDefault
local customHighJump = Config.Jump.Default
local switchInterval = Config.Switch.DefaultInterval

local function getParts(player)
	local char = player.Character
	if not char or not char.Parent then
		return nil
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or not root:IsA("BasePart") or hum.Health <= 0 or not isSaneVector(root.Position, Config.Move.MaxCoordinate) then
		return nil
	end
	return char, hum, root
end

local SpeedControl = { claims = {}, counter = 0, humanoid = nil, original = nil, applied = nil, connection = nil }

local function enforceSpeed()
	local _, hum = getParts(LocalPlayer)
	if not hum then
		return
	end
	if hum ~= SpeedControl.humanoid then
		SpeedControl.humanoid = hum
		SpeedControl.original = hum.WalkSpeed
		SpeedControl.applied = nil
	end
	local best = nil
	for _, claim in pairs(SpeedControl.claims) do
		if not best or claim.priority > best.priority or (claim.priority == best.priority and claim.order > best.order) then
			best = claim
		end
	end
	if not best then
		return
	end
	local wanted = best.value()
	if wanted and hum.WalkSpeed ~= wanted then
		hum.WalkSpeed = wanted
	end
	SpeedControl.applied = wanted
end

function SpeedControl.claim(owner, priority, value)
	SpeedControl.counter += 1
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
	if next(SpeedControl.claims) then
		enforceSpeed()
		return
	end
	if SpeedControl.connection then
		SpeedControl.connection:Disconnect()
		SpeedControl.connection = nil
	end
	if SpeedControl.humanoid and SpeedControl.humanoid.Parent and SpeedControl.original and SpeedControl.humanoid.WalkSpeed == SpeedControl.applied then
		SpeedControl.humanoid.WalkSpeed = SpeedControl.original
	end
	SpeedControl.humanoid, SpeedControl.original, SpeedControl.applied = nil, nil, nil
end

function SpeedControl.releaseAll()
	for owner in pairs(SpeedControl.claims) do
		SpeedControl.release(owner)
	end
end

local function applyJumpPower(hum, val)
	pcall(function()
		if hum.UseJumpPower then
			hum.JumpPower = val
		else
			hum.JumpHeight = math.clamp(val / 4, 1, 250)
		end
	end)
end

local function teleportTo(char, root, cframe)
	char:PivotTo(cframe)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

local oldPins = workspace:FindFirstChild(Config.Pins.FolderName)
if oldPins then
	oldPins:Destroy()
end

function PinStore.getFolder()
	if not PinStore.folder or not PinStore.folder.Parent then
		PinStore.folder = new("Folder", { Name = Config.Pins.FolderName }, workspace)
	end
	return PinStore.folder
end

function PinStore.count()
	local n = 0
	for i = 1, Config.Pins.Max do
		if PinStore.slots[i] then
			n += 1
		end
	end
	return n
end

function PinStore.get(index)
	return (type(index) == "number" and index >= 1 and index <= Config.Pins.Max) and PinStore.slots[index] or nil
end

function PinStore.refreshUi()
	local armed = PinStore.armed ~= nil
	for i = 1, Config.Pins.Max do
		local filled = PinStore.slots[i] ~= nil
		tween(pinSlots[i], Config.Anim.Fast, { BackgroundTransparency = filled and 0.1 or 0.8, TextTransparency = filled and 0 or 0.5 })
		tween(pinStrokes[i], Config.Anim.Fast, { Transparency = (armed and filled) and 0 or 1 })
	end
	updateHint()
	if PinStore.onChange then
		PinStore.onChange()
	end
end

local function createMarker(index, ground)
	local model = new("Model", { Name = "Pin_" .. index }, PinStore.getFolder())
	local function part(name, props)
		props.Name = name
		props.Anchored = true
		props.CanCollide = false
		props.CastShadow = false
		props.Material = Enum.Material.Neon
		props.Color = Config.Pins.MarkerColor
		return new("Part", props, model)
	end
	part("Pad", { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 4, 4), CFrame = CFrame.new(ground + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 0.4 })
	part("Pole", { Size = Vector3.new(0.2, 4, 0.2), CFrame = CFrame.new(ground + Vector3.new(0, 2, 0)) })
	local head = part("Head", { Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), CFrame = CFrame.new(ground + Vector3.new(0, 4.7, 0)) })
	local gui = new("BillboardGui", { Adornee = head, AlwaysOnTop = true, Size = UDim2.fromOffset(44, 44), StudsOffset = Vector3.new(0, 2, 0) }, model)
	new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = tostring(index), TextColor3 = Palette.Text, TextStrokeTransparency = 0, Font = Enum.Font.GothamBold, TextScaled = true }, gui)
	return model
end

function PinStore.add(char, root)
	local index = firstFreeSlot(PinStore.slots, Config.Pins.Max)
	if not index then
		return nil, "Pin penuh"
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char, PinStore.getFolder() }
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -Config.Pins.GroundProbe, 0), params)
	local ground = hit and hit.Position or (root.Position - Vector3.new(0, Config.Pins.GroundFallback, 0))
	local ok, marker = pcall(createMarker, index, ground)
	PinStore.slots[index] = { position = root.Position, marker = ok and marker or nil }
	PinStore.activeSlot = index
	PinStore.refreshUi()
	return index
end

function PinStore.remove(index)
	local entry = PinStore.get(index)
	if not entry then
		return false
	end
	if entry.marker then
		pcall(function() entry.marker:Destroy() end)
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
	if not PinStore.armed then
		notify("Pins", "Nyalakan mode dulu")
		return
	end
	pcall(PinStore.armed.go, index)
end

function PinStore.clear()
	PinStore.armed = nil
	if PinStore.folder then
		PinStore.folder:Destroy()
		PinStore.folder = nil
	end
	PinStore.slots = {}
	if PinStore.onChange then
		PinStore.onChange()
	end
end

local function makeSlot()
	local slot = { session = nil }
	function slot.stop()
		if slot.session then
			local active = slot.session
			slot.session = nil
			active:cancel()
		end
	end
	return slot
end

local function runSprint(featureId, slot, getSpeed, resolve, arrived, label)
	local char, hum, root = getParts(LocalPlayer)
	if not char then
		notify("Sprint", "Character belum siap")
		Manager.set(featureId, false)
		return
	end
	local active = Session.new()
	slot.session = active
	local path = PathfindingService:CreatePath(Config.Move.Agent)
	local blocked, failures, missingSince = false, 0, nil
	active:connect(path.Blocked, function()
		blocked = true
	end)
	active:onCleanup(function()
		SpeedControl.release(path)
		if root.Parent then
			hum:MoveTo(root.Position)
		end
	end)
	if getSpeed then
		SpeedControl.claim(path, 2, getSpeed)
	end

	task.spawn(function()
		while not active.cancelled do
			local c, _, r = getParts(LocalPlayer)
			if c ~= char or not r then
				break
			end
			local status, goal, msg = resolve()
			if status == "gone" then
				notify("Sprint", msg)
				break
			elseif status ~= "ok" then
				missingSince = missingSince or os.clock()
				if os.clock() - missingSince > Config.Move.TargetMissingTimeout then
					notify("Sprint", label .. " tidak ditemukan")
					break
				end
				task.wait(0.25)
			else
				missingSince = nil
				if arrived(r.Position, goal) then
					notify("Sprint", "Sampai di " .. label)
					break
				end
				pcall(function() path:ComputeAsync(r.Position, goal) end)
				if path.Status == Enum.PathStatus.Success then
					failures, blocked = 0, false
					local waypoints = path:GetWaypoints()
					local idx = 2
					local anchor, anchorAt, startedAt = r.Position, os.clock(), os.clock()
					while not active.cancelled and idx <= #waypoints do
						local dt = RunService.Heartbeat:Wait()
						local c2, h2, r2 = getParts(LocalPlayer)
						if c2 ~= char or not r2 then
							return
						end
						local status2, goal2 = resolve()
						if status2 ~= "ok" or arrived(r2.Position, goal2) then
							break
						end
						local wp = waypoints[idx]
						if wp.Action == Enum.PathWaypointAction.Jump then
							h2.Jump = true
						end
						h2:MoveTo(wp.Position)
						local horizDist = Vector2.new(wp.Position.X - r2.Position.X, wp.Position.Z - r2.Position.Z).Magnitude
						if horizDist <= math.max(Config.Move.WaypointReach, h2.WalkSpeed * dt * 2) then
							idx += 1
						end
						local now = os.clock()
						if blocked or (goal2 - goal).Magnitude > Config.Move.RepathTargetMoved or now - startedAt > Config.Move.RepathMaxAge then
							break
						end
						if now - anchorAt >= Config.Move.StuckWindow then
							if (r2.Position - anchor).Magnitude < Config.Move.StuckMinMove then
								h2.Jump = true
								break
							end
							anchor, anchorAt = r2.Position, now
						end
					end
				else
					failures += 1
					if failures >= Config.Move.MaxPathFailures then
						notify("Sprint", "Tidak ada jalur ke " .. label)
						break
					end
					task.wait(Config.Move.FailRetryDelay)
				end
			end
		end
		Manager.set(featureId, false)
	end)
end

local Speed = { value = nil }
local flyV2Speed = nil

local function runFlightSession(featureId, slot, getSpeed, requireSpeed)
	if requireSpeed and not getSpeed() then
		notify("Fly V2", "Ketik speed dulu")
		Manager.set(featureId, false)
		return
	end
	local char, hum, root = getParts(LocalPlayer)
	if not char then
		notify("Fly", "Character belum siap")
		Manager.set(featureId, false)
		return
	end

	local active = Session.new()
	slot.session = active
	local animate = char:FindFirstChild("Animate")
	local savedAnimate = animate and animate:IsA("LocalScript") and not animate.Disabled
	if savedAnimate then
		animate.Disabled = true
	end

	local savedAutoRotate = hum.AutoRotate
	local savedPlatformStand = hum.PlatformStand
	local collide = {}
	local verticalInput = 0
	local lastPos = root.Position
	local vel = Vector3.zero
	local elapsed = 0

	active:connect(UserInputService.InputBegan, function(input, gp)
		if gp then
			return
		end
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.E then
			verticalInput = 1
		elseif input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.Q then
			verticalInput = -1
		end
	end)
	active:connect(UserInputService.InputEnded, function(input)
		if (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.E) and verticalInput > 0 then
			verticalInput = 0
		elseif (input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.Q) and verticalInput < 0 then
			verticalInput = 0
		end
	end)

	local function applyWallhack()
		local c, h = getParts(LocalPlayer)
		if not c then
			return
		end
		for _, part in ipairs(c:GetDescendants()) do
			if part:IsA("BasePart") then
				if collide[part] == nil then
					collide[part] = part.CanCollide
				end
				part.CanCollide = false
			end
		end
		h.PlatformStand = true
	end

	local mass = math.max(root.AssemblyMass, 1)
	local att = new("Attachment", { Name = "BurzaFlyAtt" }, root)
	local lv = new("LinearVelocity", {
		Attachment0 = att,
		RelativeTo = Enum.ActuatorRelativeTo.World,
		MaxForce = math.clamp(mass * 2600, 60000, 350000),
	}, root)
	local ao = new("AlignOrientation", {
		Mode = Enum.OrientationAlignmentMode.OneAttachment,
		Attachment0 = att,
		Responsiveness = 28,
		MaxTorque = math.clamp(mass * 1800, 40000, 220000),
		RigidityEnabled = false,
	}, root)

	applyWallhack()
	hum.PlatformStand = true
	active:connect(RunService.Stepped, applyWallhack)

	active:connect(RunService.Heartbeat, function(dt)
		local c, h, r = getParts(LocalPlayer)
		local cam = workspace.CurrentCamera
		if c ~= char or not r or not cam then
			return
		end
		applyWallhack()
		elapsed += dt

		local cf = cam.CFrame
		local fL = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		fL = fL.Magnitude > 1e-3 and fL.Unit or Vector3.new(0, 0, -1)
		local fR = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
		fR = fR.Magnitude > 1e-3 and fR.Unit or Vector3.new(1, 0, 0)

		local mv = h.MoveDirection
		local forwardAmt = mv:Dot(fL)
		local rightAmt = mv:Dot(fR)

		local dir = cf.LookVector * forwardAmt + cf.RightVector * rightAmt
		if verticalInput ~= 0 then
			dir += Vector3.new(0, verticalInput * Config.Fly.VerticalSpeedFactor, 0)
		end

		local moving = dir.Magnitude > Config.Fly.DeadZone
		dir = moving and dir.Unit or Vector3.zero

		local speed = math.clamp(getSpeed() or Config.Fly.DefaultSpeed, Config.Speed.Min, Config.Speed.Max)
		local bob = math.sin(elapsed * Config.Fly.BobFrequency) * Config.Fly.BobAmplitude * math.clamp(speed / 50, 0.4, 2.5)
		local desired = moving and (dir * speed + Vector3.new(0, verticalInput == 0 and bob * 3 or 0, 0)) or Vector3.zero
		vel = vel:Lerp(desired, math.clamp(dt * 16, 0, 1))
		lv.VectorVelocity = vel

		if Config.Fly.WallPushAssist and moving and dt > 0 and (r.Position - lastPos).Magnitude < speed * dt * 0.25 then
			r.CFrame += dir * math.min(speed * dt, 2.2)
		end
		lastPos = r.Position

		local look = cf.LookVector
		local yaw = math.atan2(-look.X, -look.Z)
		local pitch = math.clamp(math.asin(math.clamp(look.Y, -1, 1)) * (moving and 0.65 or 1), -math.rad(78), math.rad(78))
		ao.CFrame = ao.CFrame:Lerp(CFrame.fromEulerAnglesYXZ(0, yaw, 0) * CFrame.Angles(pitch, 0, 0), math.clamp(dt * 20, 0, 1))
		if r.AssemblyAngularVelocity.Magnitude > 6 then
			r.AssemblyAngularVelocity = Vector3.zero
		end
	end)

	active:onCleanup(function()
		lv:Destroy()
		ao:Destroy()
		att:Destroy()
		for part, oldCanCollide in pairs(collide) do
			if part.Parent then
				part.CanCollide = oldCanCollide
			end
		end
		if root.Parent then
			root.AssemblyAngularVelocity = Vector3.zero
			local look = root.CFrame.LookVector
			root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0)
		end
		if hum.Parent then
			hum.AutoRotate = savedAutoRotate
			hum.PlatformStand = savedPlatformStand
			pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
		end
		if savedAnimate and animate.Parent then
			animate.Disabled = false
		end
	end)
end

local function makeSweepFeature(def)
	local slot = makeSlot()
	local restoring = false
	local feature = {
		id = def.id,
		category = "bolt",
		group = def.group or def.id,
		name = def.name,
		keywords = def.keywords,
	}

	function feature.start()
		if restoring then
			notify(def.name, "Sedang memulihkan, tunggu sebentar")
			Manager.set(feature.id, false)
			return
		end
		local active = Session.new()
		slot.session = active
		local log = {}
		local function set(inst, prop, val)
			if inst[prop] ~= val then
				table.insert(log, { inst, prop, inst[prop] })
				inst[prop] = val
			end
		end
		local function apply(inst)
			if not active.cancelled then
				pcall(def.apply, inst, set)
			end
		end
		if def.globals then
			pcall(def.globals, set)
		end
		for _, root in ipairs(def.roots()) do
			active:connect(root.DescendantAdded, apply)
		end
		task.spawn(function()
			local count = 0
			for _, root in ipairs(def.roots()) do
				for _, inst in ipairs(root:GetDescendants()) do
					if active.cancelled then
						return
					end
					apply(inst)
					count += 1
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
					local e = log[i]
					pcall(function() e[1][e[2]] = e[3] end)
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

local function isNonInteractive(inst)
	return inst:IsA("Decal") or inst:IsA("Texture")
		or inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam")
		or inst:IsA("Fire") or inst:IsA("Smoke") or inst:IsA("Sparkles")
		or inst:IsA("Light") or inst:IsA("PostEffect")
end

local function makeSprintFeature(id, name, kw, getSpeed)
	local slot = makeSlot()
	return {
		id = id, category = "ghost", group = "movement", name = name, keywords = kw,
		start = function()
			Picker.open(id, name, function(target)
				runSprint(id, slot, getSpeed, function()
					if target.Parent ~= Players then
						return "gone", nil, target.Name .. " keluar"
					end
					local _, _, tr = getParts(target)
					return tr and "ok" or "missing", tr and tr.Position
				end, function(rp, gp)
					return (rp - gp).Magnitude <= Config.Move.ArriveDistance
				end, target.Name)
			end, function()
				Manager.set(id, false)
			end)
		end,
		stop = function()
			Picker.closeFor(id)
			slot.stop()
		end,
	}
end

Manager.register(makeSprintFeature("sprint_normal", "sprint to player (normal)", "sprint lari player"))
Manager.register(makeSprintFeature("sprint_custom", "sprint to player (custom speed)", "sprint lari custom speed", function() return customSpeed end))

Manager.register({
	id = "tp_once", category = "ghost", group = "movement", name = "tp to player (1×)", keywords = "tp teleport",
	start = function()
		Picker.open("tp_once", "tp to player (1×)", function(target)
			local c, _, r = getParts(LocalPlayer)
			local _, _, tr = getParts(target)
			if c and tr then
				teleportTo(c, r, tr.CFrame * CFrame.new(Config.Move.TeleportOffset))
			end
			Manager.set("tp_once", false)
		end, function()
			Manager.set("tp_once", false)
		end)
	end,
	stop = function() Picker.closeFor("tp_once") end,
})

Manager.register({
	id = "tp_spam", category = "ghost", group = "movement", name = "tp to player (spam)", keywords = "tp spam",
	start = function()
		local slot = makeSlot()
		Picker.open("tp_spam", "tp to player (spam)", function(target)
			local active = Session.new()
			slot.session = active
			local elapsed = 0
			active:connect(RunService.Heartbeat, function(dt)
				elapsed += dt
				if elapsed < Config.Move.SpamInterval then
					return
				end
				elapsed = 0
				if target.Parent ~= Players then
					Manager.set("tp_spam", false)
					return
				end
				local c, _, r = getParts(LocalPlayer)
				local _, _, tr = getParts(target)
				if c and tr then
					teleportTo(c, r, tr.CFrame * CFrame.new(Config.Move.TeleportOffset))
				end
			end)
		end, function()
			Manager.set("tp_spam", false)
		end)
	end,
	stop = function() Picker.closeFor("tp_spam") end,
})

Manager.register({
	id = "pin_here", category = "pin", group = "pin_add", name = "pin here", keywords = "pin tandai", actionLabel = "place",
	start = function()
		local c, _, r = getParts(LocalPlayer)
		if c then
			PinStore.add(c, r)
		end
		Manager.set("pin_here", false)
	end,
	stop = function() end,
})

local function makePinSprintFeature(id, name, kw, getSpeed)
	local slot = makeSlot()
	return {
		id = id, category = "pin", group = "movement", name = name, keywords = kw,
		start = function()
			PinStore.arm(id, function(i)
				local entry = PinStore.get(i)
				if not entry then
					notify("Pins", "Pin kosong")
					return
				end
				slot.stop()
				runSprint(id, slot, getSpeed, function()
					local cur = PinStore.get(i)
					return cur and "ok" or "gone", cur and cur.position, "pin dihapus"
				end, function(rp, gp)
					local d = Vector2.new(gp.X - rp.X, gp.Z - rp.Z).Magnitude
					return d <= Config.Pins.StandRadius and math.abs(gp.Y - rp.Y) <= Config.Pins.StandHeight
				end, "pin " .. i)
			end)
		end,
		stop = function()
			PinStore.disarm(id)
			slot.stop()
		end,
	}
end

Manager.register(makePinSprintFeature("pin_sprint_custom", "sprint to pin (custom speed)", "pin sprint custom", function() return customSpeed end))
Manager.register({
	id = "pin_tp", category = "pin", group = "movement", name = "tp to pin", keywords = "tp pin",
	start = function()
		local slot = makeSlot()
		PinStore.arm("pin_tp", function(i)
			local entry = PinStore.get(i)
			if not entry then
				notify("Pins", "Pin kosong")
				return
			end
			local active = Session.new()
			slot.session = active
			task.spawn(function()
				local tries = 0
				while not active.cancelled and tries < Config.Pins.TeleportMaxTries do
					local c, _, r = getParts(LocalPlayer)
					local cur = PinStore.get(i)
					if not c or not cur then
						break
					end
					if (r.Position - cur.position).Magnitude <= Config.Pins.StandRadius then
						notify("TP", "Sampai di pin " .. i)
						break
					end
					teleportTo(c, r, CFrame.new(cur.position))
					tries += 1
					task.wait(Config.Pins.RetryDelay)
				end
				Manager.set("pin_tp", false)
			end)
		end)
	end,
	stop = function() PinStore.disarm("pin_tp") end,
})
Manager.register(makePinSprintFeature("pin_sprint_normal", "normal sprint to pin", "pin sprint"))

local speedFeature = { id = "speed", category = "bolt", group = "speed", name = "ubah kecepatan", keywords = "speed walkspeed" }
speedFeature.input = {
	placeholder = "speed",
	read = function() return "" end,
	commit = function(text)
		local val, clamped = parseNumber(text, Config.Speed.Min, Config.Speed.Max)
		if not val then
			return Speed.value and tostring(Speed.value) or ""
		end
		Speed.value = val
		if clamped then
			notify("Speed", "Dibatasi ke " .. val)
		end
		return tostring(val)
	end,
}
speedFeature.start = function()
	speedFeature.input.commit(speedFeature.input.read())
	if not Speed.value then
		Manager.set("speed", false)
		return
	end
	SpeedControl.claim(speedFeature, 1, function() return Speed.value end)
end
speedFeature.stop = function() SpeedControl.release(speedFeature) end
Manager.register(speedFeature)

local flySlot = makeSlot()
Manager.register({
	id = "fly", category = "bolt", group = "movement", name = "fly and wall hack (just mobile)", keywords = "fly noclip",
	start = function() runFlightSession("fly", flySlot, function() return Speed.value or Config.Fly.DefaultSpeed end, false) end,
	stop = function() flySlot.stop() end,
})

local jumpSlot = makeSlot()
Manager.register({
	id = "inf_jump", category = "bolt", group = "inf_jump", name = "infinite jump", keywords = "jump lompat",
	start = function()
		local active = Session.new()
		jumpSlot.session = active
		local _, h = getParts(LocalPlayer)
		local oldJP, oldJH = h and h.JumpPower, h and h.JumpHeight
		if h then
			applyJumpPower(h, customHighJump)
		end
		active:connect(UserInputService.JumpRequest, function()
			local _, ch = getParts(LocalPlayer)
			if ch then
				applyJumpPower(ch, customHighJump)
				ch:ChangeState(Enum.HumanoidStateType.Jumping)
			end
		end)
		active:onCleanup(function()
			local _, ch = getParts(LocalPlayer)
			if ch then
				pcall(function()
					ch.JumpPower = oldJP or ch.JumpPower
					ch.JumpHeight = oldJH or ch.JumpHeight
				end)
			end
		end)
	end,
	stop = function() jumpSlot.stop() end,
})

Manager.register(makeSweepFeature({
	id = "fps_boost_low", group = "fps_boost", name = "fps booster (rendah)", keywords = "fps rendah halus tekstur non-interaktif",
	roots = function() return { workspace, Lighting } end,
	apply = function(inst, set)
		if isNonInteractive(inst) then
			set(inst, "Enabled", false)
			if inst:IsA("Decal") or inst:IsA("Texture") then
				set(inst, "Transparency", 1)
			end
		elseif inst:IsA("SurfaceAppearance") then
			set(inst, "Parent", nil)
		elseif inst:IsA("BasePart") and not inst:IsA("Terrain") then
			set(inst, "Material", Enum.Material.Plastic)
			set(inst, "Reflectance", 0)
			set(inst, "CastShadow", false)
			if inst:IsA("MeshPart") and inst.TextureID ~= "" then
				set(inst, "TextureID", "")
			end
		end
	end,
}))

Manager.register(makeSweepFeature({
	id = "fps_boost_high", group = "fps_boost", name = "fps booster (tinggi)", keywords = "fps tinggi abu abu gray hapus objek",
	roots = function() return { workspace, Lighting } end,
	globals = function(set)
		set(settings().Rendering, "QualityLevel", Enum.QualityLevel.Level01)
		set(Lighting, "GlobalShadows", false)
		set(Lighting, "Brightness", 2)
		set(Lighting, "Ambient", Palette.GrayNeutral)
		set(Lighting, "OutdoorAmbient", Palette.GrayNeutral)
		set(Lighting, "FogEnd", 1e6)
	end,
	apply = function(inst, set)
		if isNonInteractive(inst) or inst:IsA("SurfaceAppearance") or inst:IsA("Atmosphere") then
			set(inst, "Parent", nil)
		elseif inst:IsA("Accessory") then
			local ch = LocalPlayer.Character
			if not (ch and inst:IsDescendantOf(ch)) then
				set(inst, "Parent", nil)
			end
		elseif inst:IsA("BasePart") and not inst:IsA("Terrain") then
			set(inst, "Material", Enum.Material.SmoothPlastic)
			set(inst, "Reflectance", 0)
			set(inst, "CastShadow", false)
			set(inst, "Color", Palette.GrayNeutral)
			if inst:IsA("MeshPart") and inst.TextureID ~= "" then
				set(inst, "TextureID", "")
			end
		end
	end,
}))

local flashSlot = makeSlot()
Manager.register({
	id = "flashlight", category = "bolt", group = "flashlight", name = "flashlight", keywords = "flashlight senter terang gelap",
	start = function()
		local active = Session.new()
		flashSlot.session = active
		local saved = {
			Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, Ambient = Lighting.Ambient,
			OutdoorAmbient = Lighting.OutdoorAmbient, GlobalShadows = Lighting.GlobalShadows,
			FogStart = Lighting.FogStart, FogEnd = Lighting.FogEnd, ExposureCompensation = Lighting.ExposureCompensation,
		}
		local savedEffects, pointLight = {}, nil
		local function brighten()
			Lighting.GlobalShadows = false
			Lighting.Brightness = Config.Flashlight.Brightness
			Lighting.ClockTime = Config.Flashlight.ClockTime
			Lighting.Ambient = Color3.new(1, 1, 1)
			Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
			Lighting.FogStart = 0
			Lighting.FogEnd = 1e6
			Lighting.ExposureCompensation = 0
			for _, d in ipairs(Lighting:GetDescendants()) do
				if d:IsA("Atmosphere") then
					if savedEffects[d] == nil then
						savedEffects[d] = { "Density", d.Density }
					end
					d.Density = 0
				elseif d:IsA("ColorCorrectionEffect") or d:IsA("BlurEffect") or d:IsA("SunRaysEffect") or d:IsA("DepthOfFieldEffect") then
					if savedEffects[d] == nil then
						savedEffects[d] = { "Enabled", d.Enabled }
					end
					d.Enabled = false
				end
			end
			local _, _, root = getParts(LocalPlayer)
			if root and (not pointLight or not pointLight.Parent) then
				pointLight = new("PointLight", { Name = "BurzaFlashlight", Range = Config.Flashlight.LightRange, Brightness = Config.Flashlight.LightBrightness, Shadows = false }, root)
			elseif root and pointLight.Parent ~= root then
				pointLight.Parent = root
			end
		end
		brighten()
		active:connect(RunService.Heartbeat, brighten)
		active:onCleanup(function()
			if pointLight and pointLight.Parent then
				pcall(function() pointLight:Destroy() end)
			end
			for obj, info in pairs(savedEffects) do
				if obj.Parent then
					pcall(function() obj[info[1]] = info[2] end)
				end
			end
			pcall(function()
				for k, v in pairs(saved) do
					Lighting[k] = v
				end
			end)
		end)
	end,
	stop = function() flashSlot.stop() end,
})

Manager.register(makeSweepFeature({
	id = "xray", name = "X-Ray", keywords = "xray transparan",
	roots = function() return { workspace } end,
	apply = function(inst, set)
		if inst:IsA("BasePart") and not inst:IsA("Terrain") then
			local ch = LocalPlayer.Character
			if not (ch and inst:IsDescendantOf(ch)) then
				set(inst, "LocalTransparencyModifier", Config.XRay.Level)
			end
		end
	end,
}))

local holoSlot = makeSlot()
Manager.register({
	id = "holo_char", category = "bolt", group = "holo_char", name = "holo char", keywords = "holo esp", sectionHeader = "ESP MENU's",
	start = function()
		local active = Session.new()
		holoSlot.session = active
		local folder = new("Folder", { Name = "BurzaHoloChar" }, workspace)
		local highlights, savedTrans = {}, {}
		active:connect(RunService.Heartbeat, function()
			for _, pl in ipairs(Players:GetPlayers()) do
				if pl ~= LocalPlayer and pl.Character then
					if not highlights[pl] then
						highlights[pl] = new("Highlight", {
							Adornee = pl.Character, FillColor = Config.HoloChar.FillColor, OutlineColor = Config.HoloChar.OutlineColor,
							FillTransparency = Config.HoloChar.FillTransparency, OutlineTransparency = Config.HoloChar.OutlineTransparency,
							DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
						}, folder)
					else
						highlights[pl].Adornee = pl.Character
					end
					for _, part in ipairs(pl.Character:GetDescendants()) do
						if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
							if savedTrans[part] == nil then
								savedTrans[part] = part.LocalTransparencyModifier
							end
							part.LocalTransparencyModifier = Config.HoloChar.PartTransparency
						end
					end
				end
			end
		end)
		active:onCleanup(function()
			for part, oldVal in pairs(savedTrans) do
				if part.Parent then
					part.LocalTransparencyModifier = oldVal
				end
			end
			folder:Destroy()
		end)
	end,
	stop = function() holoSlot.stop() end,
})

local athenaSlot = makeSlot()
Manager.register({
	id = "athena_char", category = "bolt", group = "athena_char", name = "Athena char", keywords = "athena tracer",
	start = function()
		local active = Session.new()
		athenaSlot.session = active
		local folder = new("Folder", { Name = "BurzaAthenaChar" }, workspace)
		local lines = {}
		active:connect(RunService.Heartbeat, function()
			for _, pl in ipairs(Players:GetPlayers()) do
				if pl ~= LocalPlayer then
					local _, _, root = getParts(pl)
					if root then
						local line = lines[pl] or new("Part", {
							Anchored = true, CanCollide = false, CastShadow = false, Material = Enum.Material.Neon,
							Color = Config.AthenaChar.BeamColor, Transparency = Config.AthenaChar.Transparency,
							Size = Vector3.new(Config.AthenaChar.BeamWidth, Config.AthenaChar.BeamHeight, Config.AthenaChar.BeamWidth),
						}, folder)
						lines[pl] = line
						line.CFrame = CFrame.new(root.Position + Vector3.new(0, Config.AthenaChar.BeamHeight * 0.5 - 2, 0))
					elseif lines[pl] then
						lines[pl]:Destroy()
						lines[pl] = nil
					end
				end
			end
		end)
		active:onCleanup(function() folder:Destroy() end)
	end,
	stop = function() athenaSlot.stop() end,
})

local tagSlot = makeSlot()
Manager.register({
	id = "holo_nametag", category = "bolt", group = "holo_nametag", name = "holo nametag", keywords = "nametag esp",
	start = function()
		local active = Session.new()
		tagSlot.session = active
		local folder = new("Folder", { Name = "BurzaHoloNametag" }, workspace)
		local tags = {}
		active:connect(RunService.Heartbeat, function()
			local _, _, myRoot = getParts(LocalPlayer)
			for _, pl in ipairs(Players:GetPlayers()) do
				if pl ~= LocalPlayer and pl.Character then
					local head = pl.Character:FindFirstChild("Head") or pl.Character:FindFirstChild("HumanoidRootPart")
					if head and head:IsA("BasePart") then
						local entry = tags[pl]
						if not entry then
							local gui = new("BillboardGui", { Adornee = head, AlwaysOnTop = true, MaxDistance = Config.HoloNametag.MaxDistance, Size = UDim2.fromOffset(180, 28), StudsOffset = Vector3.new(0, Config.HoloNametag.OffsetY, 0) }, folder)
							entry = new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextColor3 = Config.HoloNametag.TextColor, TextStrokeColor3 = Config.HoloNametag.StrokeColor, TextStrokeTransparency = 0, Font = Enum.Font.GothamBold, TextSize = 14 }, gui)
							tags[pl] = entry
						else
							entry.Parent.Adornee = head
						end
						local dist = myRoot and string.format(" [%dm]", math.floor((head.Position - myRoot.Position).Magnitude)) or ""
						entry.Text = playerLabel(pl.DisplayName, pl.Name) .. dist
					end
				end
			end
		end)
		active:onCleanup(function() folder:Destroy() end)
	end,
	stop = function() tagSlot.stop() end,
})

local sleepSlot = makeSlot()
Manager.register({
	id = "sleep_emote", category = "bolt", group = "emote_pose", name = "sleep emote", keywords = "sleep tidur", sectionHeader = "EMOTE MENU's",
	start = function()
		local char, hum, root = getParts(LocalPlayer)
		if not char then
			Manager.set("sleep_emote", false)
			return
		end
		local active = Session.new()
		sleepSlot.session = active
		local oldRot, oldSpd = hum.AutoRotate, hum.WalkSpeed
		hum.AutoRotate, hum.WalkSpeed = false, 0
		local look = root.CFrame.LookVector
		local lieCF = CFrame.new(root.Position + Vector3.new(0, Config.SleepEmote.LieOffsetY, 0))
			* CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0)
			* CFrame.Angles(Config.SleepEmote.PitchRad, 0, 0)
		active:connect(RunService.Heartbeat, function()
			local c2, h2, r2 = getParts(LocalPlayer)
			if c2 == char and r2 then
				h2.AutoRotate = false
				h2.WalkSpeed = 0
				r2.AssemblyLinearVelocity = Vector3.zero
				r2.AssemblyAngularVelocity = Vector3.zero
				r2.CFrame = lieCF
			end
		end)
		active:onCleanup(function()
			if hum.Parent then
				hum.AutoRotate, hum.WalkSpeed = oldRot, oldSpd
				pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
			end
		end)
	end,
	stop = function() sleepSlot.stop() end,
})

local flingSlot = makeSlot()
Manager.register({
	id = "flying_mode", category = "bolt", group = "flying_mode", name = "flying mode", keywords = "fling mental",
	start = function()
		local active = Session.new()
		flingSlot.session = active
		task.spawn(function()
			local movel = 0.1
			while not active.cancelled do
				RunService.Heartbeat:Wait()
				local c, _, r = getParts(LocalPlayer)
				if c and r then
					local v = r.AssemblyLinearVelocity
					r.AssemblyLinearVelocity = v * 50000 + r.CFrame.LookVector * 50000 + Vector3.new(0, 25000, 0)
					RunService.RenderStepped:Wait()
					if r.Parent then r.AssemblyLinearVelocity = v end
					RunService.Stepped:Wait()
					if r.Parent then r.AssemblyLinearVelocity = v + Vector3.new(0, movel, 0) end
					movel = -movel
				end
			end
		end)
	end,
	stop = function() flingSlot.stop() end,
})

local airSlot = makeSlot()
Manager.register({
	id = "walk_in_air", category = "bolt", group = "walk_in_air", name = "walk in air", keywords = "air udara",
	start = function()
		local active = Session.new()
		airSlot.session = active
		local floor = new("Part", { Anchored = true, CanCollide = true, CastShadow = false, Material = Enum.Material.ForceField, Color = Palette.AccentLight, Transparency = Config.WalkInAir.Transparency, Size = Config.WalkInAir.FloorSize }, workspace)
		local _, _, initRoot = getParts(LocalPlayer)
		local floorY = initRoot and (initRoot.Position.Y + Config.WalkInAir.OffsetY) or nil
		active:connect(RunService.Heartbeat, function()
			local c, h, r = getParts(LocalPlayer)
			if not c then
				floor.CanCollide = false
				return
			end
			local desiredY = r.Position.Y + Config.WalkInAir.OffsetY
			if not floorY then
				floorY = desiredY
			elseif (h and h:GetState() == Enum.HumanoidStateType.Jumping and desiredY > floorY) or desiredY < floorY then
				floorY = desiredY
			end
			floor.CanCollide = true
			floor.CFrame = CFrame.new(r.Position.X, floorY, r.Position.Z)
		end)
		active:onCleanup(function() floor:Destroy() end)
	end,
	stop = function() airSlot.stop() end,
})

local function makeGearNumberFeature(id, name, kw, getVal, setVal, minV, maxV, targetFeature)
	local feature = { id = id, category = "gear", group = id, name = name, keywords = kw }
	feature.input = {
		placeholder = tostring(getVal()),
		read = function() return tostring(getVal()) end,
		commit = function(text)
			local val, clamped = parseNumber(text, minV, maxV)
			if not val then
				return tostring(getVal())
			end
			setVal(val)
			if clamped then
				notify(name, "Dibatasi ke " .. val)
			end
			return tostring(val)
		end,
	}
	feature.start = function()
		feature.input.commit(feature.input.read())
		if targetFeature then
			Manager.set(targetFeature, true)
		end
		Manager.set(id, false)
	end
	feature.stop = function() end
	return feature
end

Manager.register(makeGearNumberFeature("set_speed_player", "set speed to player", "speed player", function() return customSpeed end, function(v) customSpeed = v end, Config.Move.CustomSpeedMin, Config.Move.CustomSpeedMax, "sprint_custom"))
Manager.register(makeGearNumberFeature("set_speed_pin", "set speed to pin", "speed pin", function() return customSpeed end, function(v) customSpeed = v end, Config.Move.CustomSpeedMin, Config.Move.CustomSpeedMax, "pin_sprint_custom"))
Manager.register(makeGearNumberFeature("set_speed_switch_item", "set speed switch item", "switch speed", function() return switchInterval end, function(v) switchInterval = v end, Config.Switch.MinInterval, Config.Switch.MaxInterval))
Manager.register(makeGearNumberFeature("set_high_jump", "set hight jump", "high jump", function() return customHighJump end, function(v) customHighJump = v end, Config.Jump.Min, Config.Jump.Max, "inf_jump"))

local flyV2Slot = makeSlot()
local flyV2 = { id = "fly_v2", category = "gear", group = "movement", name = "fly V2", keywords = "fly v2" }
flyV2.input = {
	placeholder = "speed",
	read = function() return flyV2Speed and tostring(flyV2Speed) or "" end,
	commit = function(text)
		local val, clamped = parseNumber(text, Config.Speed.Min, Config.Speed.Max)
		if not val then
			return flyV2Speed and tostring(flyV2Speed) or ""
		end
		flyV2Speed = val
		if clamped then
			notify("Fly V2", "Dibatasi ke " .. val)
		end
		if not flyV2.enabled then
			Manager.set("fly_v2", true)
		end
		return tostring(val)
	end,
}
flyV2.start = function() runFlightSession("fly_v2", flyV2Slot, function() return flyV2Speed end, true) end
flyV2.stop = function() flyV2Slot.stop() end
Manager.register(flyV2)

local switchSlot, switchRefs = makeSlot(), {}
local function syncSwitchButtons()
	if switchRefs.label then
		switchRefs.label.Text = #ItemState.selectedOrder == 0 and "pilih item mu (0/6)"
			or string.format("pilih item mu (%d/6): %s", #ItemState.selectedOrder, table.concat(ItemState.selectedOrder, ", "))
	end
	if switchRefs.go then
		switchRefs.go.BackgroundColor3 = (ItemState.running and not ItemState.paused) and Palette.AccentLight or Palette.BtnGo
	end
	if switchRefs.edit then
		switchRefs.edit.BackgroundColor3 = ItemState.paused and Palette.AccentLight or Palette.BtnEdit
	end
	if switchRefs.stop then
		switchRefs.stop.BackgroundColor3 = (not ItemState.running and not ItemState.paused) and Palette.BtnStop or Palette.PinRed
	end
end
ItemState.onSelectionChanged = syncSwitchButtons

local function startAutoSwitch()
	switchSlot.stop()
	if #ItemState.selectedOrder == 0 then
		notify("Auto Switch", "Pilih minimal 1 item dulu")
		ItemState.running, ItemState.paused = false, false
		syncSwitchButtons()
		return
	end
	ItemState.running, ItemState.paused, ItemState.activeIndex = true, false, 0
	syncSwitchButtons()
	local active = Session.new()
	switchSlot.session = active
	task.spawn(function()
		while not active.cancelled do
			if ItemState.running and not ItemState.paused and #ItemState.selectedOrder > 0 then
				ItemState.activeIndex = (ItemState.activeIndex % #ItemState.selectedOrder) + 1
				local c, h = getParts(LocalPlayer)
				local bp = LocalPlayer:FindFirstChild("Backpack")
				local tool = bp and bp:FindFirstChild(ItemState.selectedOrder[ItemState.activeIndex])
				if c and h and tool and tool:IsA("Tool") then
					pcall(function() h:EquipTool(tool) end)
				end
			end
			task.wait(math.max(Config.Switch.MinInterval, switchInterval))
		end
	end)
end

Manager.register({
	id = "auto_switch_item", category = "gear", group = "auto_switch", name = "auto switch item", keywords = "auto switch", customWidget = "auto_switch_block",
	start = startAutoSwitch,
	stop = function() ItemState.running, ItemState.paused = false, false; switchSlot.stop(); syncSwitchButtons() end,
})

local plusBtn = new("TextButton", { Position = UDim2.fromOffset(Config.ShortcutPins.StartX, Config.ShortcutPins.PlusY), Size = UDim2.fromOffset(Config.ShortcutPins.Size, Config.ShortcutPins.Size), BackgroundColor3 = Palette.ShortcutRed, BorderSizePixel = 0, AutoButtonColor = false, Text = "+", TextColor3 = Palette.Text, Font = Enum.Font.GothamBlack, TextSize = 28, Visible = false, ZIndex = 7 }, screenGui)
local goBtn = new("TextButton", { Position = UDim2.fromOffset(Config.ShortcutPins.StartX, Config.ShortcutPins.GoY), Size = UDim2.fromOffset(Config.ShortcutPins.Size, Config.ShortcutPins.Size), BackgroundColor3 = Palette.ShortcutBlue, BorderSizePixel = 0, AutoButtonColor = false, Text = "GO", TextColor3 = Palette.Text, Font = Enum.Font.GothamBlack, TextSize = 15, Visible = false, ZIndex = 7 }, screenGui)
local modeBtn = new("TextButton", { Position = UDim2.fromOffset(Config.ShortcutPins.StartX, Config.ShortcutPins.ModeY), Size = UDim2.fromOffset(Config.ShortcutPins.Size, Config.ShortcutPins.Size), BackgroundColor3 = Palette.BtnEdit, BorderSizePixel = 0, AutoButtonColor = false, Text = "P1", TextColor3 = Palette.Text, Font = Enum.Font.GothamBlack, TextSize = 13, Visible = false, ZIndex = 7 }, screenGui)
for _, b in ipairs({ plusBtn, goBtn, modeBtn }) do
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, b)
	new("UIStroke", { Color = Palette.Text, Thickness = 2.2 }, b)
	attachPress(b)
end
local dPlus = attachDrag(plusBtn, plusBtn, function() return Config.ShortcutPins.Size end)
local dGo = attachDrag(goBtn, goBtn, function() return Config.ShortcutPins.Size end)
local dMode = attachDrag(modeBtn, modeBtn, function() return Config.ShortcutPins.Size end)

track(plusBtn.Activated:Connect(function()
	if dPlus.moved then return end
	local c, _, r = getParts(LocalPlayer)
	if c then
		PinStore.add(c, r)
		modeBtn.Text = "P" .. PinStore.activeSlot
	end
end))
track(modeBtn.Activated:Connect(function()
	if dMode.moved then return end
	PinStore.activeSlot = (PinStore.activeSlot % Config.Pins.Max) + 1
	modeBtn.Text = "P" .. PinStore.activeSlot
end))

local pinModal = new("Frame", { Size = UDim2.fromOffset(270, 238), BackgroundColor3 = Palette.Window, BackgroundTransparency = 0.03, BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 9 }, screenGui)
local pinModalScale = new("UIScale", { Scale = scale }, pinModal)
new("UIStroke", { Color = Palette.Accent, Thickness = 1.3 }, pinModal)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, pinModal)
local pinModalBar = new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Active = true, ZIndex = 9 }, pinModal)
new("UIGradient", { Color = ColorSequence.new(Palette.SidebarFrom, Palette.SidebarTo) }, pinModalBar)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, pinModalBar)
local pinModalClose = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, Text = "X", TextColor3 = Palette.Text, Font = Enum.Font.GothamBold, TextSize = 14, ZIndex = 10 }, pinModalBar)
local pinGrid = new("Frame", { Position = UDim2.fromOffset(10, 42), Size = UDim2.new(1, -20, 1, -50), BackgroundTransparency = 1, ZIndex = 9 }, pinModal)
new("UIGridLayout", { CellSize = UDim2.fromOffset(52, 34), CellPadding = UDim2.fromOffset(8, 8) }, pinGrid)

local function refreshPinModal()
	for _, c in ipairs(pinGrid:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end
	for i = 1, Config.Pins.Max do
		local filled = PinStore.get(i) ~= nil
		local b = new("TextButton", { BackgroundColor3 = PinStore.activeSlot == i and Palette.Accent or (filled and Palette.PinRed or Palette.Row), BackgroundTransparency = filled and 0.05 or 0.5, BorderSizePixel = 0, Text = tostring(i), TextColor3 = Palette.Text, Font = Enum.Font.GothamBold, TextSize = 14, ZIndex = 10 }, pinGrid)
		new("UICorner", { CornerRadius = UDim.new(0, 7) }, b)
		b.Activated:Connect(function()
			PinStore.activeSlot = i
			modeBtn.Text = "P" .. i
			if not filled then return end
			pinModal.Visible = false
			if PinStore.armed then
				PinStore.tap(i)
			else
				local c, _, r = getParts(LocalPlayer)
				if c then teleportTo(c, r, CFrame.new(PinStore.get(i).position)) end
			end
		end)
	end
end
track(pinModalClose.Activated:Connect(function() pinModal.Visible = false end))
attachDrag(pinModalBar, pinModal, function() return 270 * scale end)
track(goBtn.Activated:Connect(function()
	if dGo.moved then return end
	pinModal.Visible = not pinModal.Visible
	if pinModal.Visible then refreshPinModal() end
end))

local delModal = new("Frame", { Size = UDim2.fromOffset(270, 210), BackgroundColor3 = Palette.Window, BackgroundTransparency = 0.03, BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 9 }, screenGui)
local delModalScale = new("UIScale", { Scale = scale }, delModal)
new("UIStroke", { Color = Palette.PinRed, Thickness = 1.3 }, delModal)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, delModal)
local delBar = new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Palette.PinRed, BorderSizePixel = 0, Active = true, ZIndex = 9 }, delModal)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, delBar)
local delClose = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, Text = "X", TextColor3 = Palette.Text, Font = Enum.Font.GothamBold, TextSize = 14, ZIndex = 10 }, delBar)
local delGrid = new("Frame", { Position = UDim2.fromOffset(10, 38), Size = UDim2.new(1, -20, 1, -48), BackgroundTransparency = 1, ZIndex = 9 }, delModal)
new("UIGridLayout", { CellSize = UDim2.fromOffset(52, 34), CellPadding = UDim2.fromOffset(8, 8) }, delGrid)
local delCountLabel = nil

local function refreshDelModal()
	for _, c in ipairs(delGrid:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end
	for i = 1, Config.Pins.Max do
		local filled = PinStore.get(i) ~= nil
		local b = new("TextButton", { BackgroundColor3 = filled and Palette.RecRed or Palette.Row, BackgroundTransparency = filled and 0.1 or 0.55, BorderSizePixel = 0, Text = filled and (i .. " ×") or tostring(i), TextColor3 = Palette.Text, Font = Enum.Font.GothamBold, TextSize = 13, ZIndex = 10 }, delGrid)
		new("UICorner", { CornerRadius = UDim.new(0, 7) }, b)
		b.Activated:Connect(function()
			if filled then
				PinStore.remove(i)
				refreshDelModal()
			end
		end)
	end
end
track(delClose.Activated:Connect(function() delModal.Visible = false end))
attachDrag(delBar, delModal, function() return 270 * scale end)
PinStore.onChange = function()
	if delCountLabel then delCountLabel.Text = PinStore.count() .. "/" .. Config.Pins.Max end
	if pinModal.Visible then refreshPinModal() end
	if delModal.Visible then refreshDelModal() end
end

local AutoMove = { slots = {}, recording = false, paused = false, playing = nil, conn = nil, slot = makeSlot(), buf = {}, startCF = nil, elapsed = 0, lastSample = -math.huge, sync = nil }
local recBar = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(148, 44), BackgroundColor3 = Palette.Window, BackgroundTransparency = 0.2, BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 10 }, screenGui)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, recBar)
attachDrag(recBar, recBar, function() return 148 end)
local bG = new("TextButton", { Position = UDim2.fromOffset(12, 6), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = Palette.RecGreen, BorderSizePixel = 0, Text = "", ZIndex = 11 }, recBar)
local bY = new("TextButton", { Position = UDim2.fromOffset(58, 6), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = Palette.RecYellow, BorderSizePixel = 0, Text = "", ZIndex = 11 }, recBar)
local bR = new("TextButton", { Position = UDim2.fromOffset(104, 6), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = Palette.RecRed, BorderSizePixel = 0, Text = "", ZIndex = 11 }, recBar)
for _, b in ipairs({ bG, bY, bR }) do
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, b)
	attachPress(b)
end

track(bG.Activated:Connect(function()
	if AutoMove.recording then
		AutoMove.paused = false
		return
	end
	if not firstFreeSlot(AutoMove.slots, Config.AutoMove.MaxSlots) then
		notify("Auto Move", "Slot penuh")
		return
	end
	local _, _, r = getParts(LocalPlayer)
	AutoMove.recording, AutoMove.paused, AutoMove.buf, AutoMove.startCF, AutoMove.elapsed, AutoMove.lastSample = true, false, {}, r and r.CFrame, 0, -math.huge
	if AutoMove.conn then AutoMove.conn:Disconnect() end
	AutoMove.conn = RunService.Heartbeat:Connect(function(dt)
		if not AutoMove.recording or AutoMove.paused then return end
		AutoMove.elapsed += dt
		if AutoMove.elapsed - AutoMove.lastSample < Config.AutoMove.SampleInterval then return end
		AutoMove.lastSample = AutoMove.elapsed
		local c, h, root = getParts(LocalPlayer)
		if not c then return end
		AutoMove.startCF = AutoMove.startCF or root.CFrame
		table.insert(AutoMove.buf, { cf = root.CFrame, jump = h.Jump, t = AutoMove.elapsed })
	end)
end))
track(bY.Activated:Connect(function()
	if AutoMove.recording then AutoMove.paused = not AutoMove.paused end
end))
track(bR.Activated:Connect(function()
	if AutoMove.conn then AutoMove.conn:Disconnect(); AutoMove.conn = nil end
	if AutoMove.recording and #AutoMove.buf > 0 then
		local s = firstFreeSlot(AutoMove.slots, Config.AutoMove.MaxSlots)
		if s then
			AutoMove.slots[s] = { frames = AutoMove.buf, startCF = AutoMove.startCF or AutoMove.buf[1].cf }
			notify("Auto Move", "Simpan slot " .. s)
		end
	end
	AutoMove.recording, AutoMove.paused, AutoMove.buf, recBar.Visible = false, false, {}, false
	if AutoMove.sync then AutoMove.sync() end
end))

local function playAutoMoveSlot(index)
	if AutoMove.playing == index then
		AutoMove.playing = nil
		AutoMove.slot.stop()
		if AutoMove.sync then AutoMove.sync() end
		return
	end
	local data = AutoMove.slots[index]
	if not data then return end
	AutoMove.playing = index
	AutoMove.slot.stop()
	local active = Session.new()
	AutoMove.slot.session = active
	if AutoMove.sync then AutoMove.sync() end
	task.spawn(function()
		while not active.cancelled do
			local t0 = os.clock()
			for _, frame in ipairs(data.frames) do
				if active.cancelled then return end
				while os.clock() - t0 < frame.t do
					if active.cancelled then return end
					RunService.Heartbeat:Wait()
				end
				local c, h, r = getParts(LocalPlayer)
				if c and r then
					local offset = frame.cf.Position - data.startCF.Position
					local _, ry, rz = frame.cf:ToEulerAnglesYXZ()
					teleportTo(c, r, CFrame.new(data.startCF.Position + offset) * CFrame.fromEulerAnglesYXZ(0, ry, rz))
					if frame.jump then h.Jump = true end
				end
			end
		end
	end)
end

Manager.register({ id = "shortcut_pins", category = "gear", group = "shortcut_pins", name = "buat tombol pintasan pin di layar", keywords = "pintasan pin", start = function() plusBtn.Visible, goBtn.Visible, modeBtn.Visible = true, true, true end, stop = function() plusBtn.Visible, goBtn.Visible, modeBtn.Visible, pinModal.Visible = false, false, false, false end })
Manager.register({ id = "auto_move", category = "gear", group = "auto_move_ui", name = "auto move", keywords = "auto move", customWidget = "auto_move_block", start = function() end, stop = function() AutoMove.playing = nil; AutoMove.slot.stop() end })
Manager.register({ id = "hapus_pin", category = "gear", group = "hapus_pin_ui", name = "hapus pin", keywords = "hapus pin", customWidget = "hapus_pin_block", start = function() end, stop = function() end })

local rows, tabButtons = {}, {}

local function refreshView()
	local q = trim(View.query)
	local searching = q ~= ""
	local shown = 0
	for _, r in ipairs(rows) do
		local visible = searching and (r.haystack and matchesQuery(q, r.haystack)) or (r.category == View.tab)
		r.frame.Visible = visible
		if visible then shown += 1 end
	end
	customSpeedHeader.Visible = (not searching) and (View.tab == "gear")
	home.Visible = (not searching) and (View.tab == "home")
	updateHint()
	list.Visible = not home.Visible
	emptyLabel.Visible = (not home.Visible) and shown == 0
	if emptyLabel.Visible then
		emptyLabel.Text = searching and ('No feature matches "' .. q .. '"') or "No features in this tab yet"
	end
	local idx = (not searching) and tabIndex[View.tab] or nil
	if idx then
		tween(tabHighlight, Config.Anim.Slide, { Position = UDim2.new(0.5, 0, 0, tabCenters[idx]), BackgroundTransparency = 0.35 }, Enum.EasingStyle.Back)
	else
		tween(tabHighlight, Config.Anim.Fast, { BackgroundTransparency = 1 })
	end
	for id, b in pairs(tabButtons) do
		tween(b, Config.Anim.Fast, { TextTransparency = (idx and id == View.tab) and 0 or 0.45 })
	end
end

for i, t in ipairs(Tabs) do
	local b = new("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, tabCenters[i]),
		Size = UDim2.fromOffset(Config.Window.TabSize, Config.Window.TabSize),
		BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false,
		Text = t.icon, TextSize = 22, TextColor3 = Palette.Text, TextTransparency = 0.45, ZIndex = 4,
	}, sidebar)
	attachPress(b)
	tabButtons[t.id] = b
	track(b.Activated:Connect(function()
		View.tab, View.query, searchBox.Text = t.id, "", ""
		searchBox:ReleaseFocus()
		refreshView()
	end))
end

local KNOB_OFF = UDim2.new(1, -41, 0.5, 0)
local KNOB_ON = UDim2.new(1, -15, 0.5, 0)

for order, feature in ipairs(Manager.features) do
	if feature.sectionHeader then
		table.insert(rows, {
			frame = new("TextLabel", { LayoutOrder = order * 10 - 1, Size = UDim2.new(1, -6, 0, 20), BackgroundTransparency = 1, Text = feature.sectionHeader, TextColor3 = Palette.AccentLight, Font = Enum.Font.GothamBlack, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Visible = false, ZIndex = 4 }, list),
			category = feature.category,
			haystack = feature.sectionHeader .. " " .. feature.name,
		})
	end

	if feature.customWidget == "auto_switch_block" then
		local block = new("Frame", { LayoutOrder = order * 10, Size = UDim2.new(1, -6, 0, 58), BackgroundTransparency = 1, Visible = false, ZIndex = 4 }, list)
		new("TextLabel", { Size = UDim2.new(0.32, 0, 0, 24), BackgroundTransparency = 1, Text = feature.name, TextColor3 = Palette.Text, Font = Enum.Font.GothamMedium, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 }, block)
		switchRefs.label = new("TextLabel", { Position = UDim2.new(0.33, 0, 0, 0), Size = UDim2.new(0.27, 0, 0, 24), BackgroundTransparency = 1, Text = "pilih item mu (0/6)", TextColor3 = Palette.HintText, Font = Enum.Font.GothamMedium, TextSize = 11, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4 }, block)
		local viewAll = new("TextButton", { Position = UDim2.new(0.61, 0, 0, 1), Size = UDim2.new(0.39, 0, 0, 22), BackgroundColor3 = Palette.Accent, BorderSizePixel = 0, Text = "view all your item*", TextColor3 = Palette.Text, Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 5 }, block)
		new("UICorner", { CornerRadius = UDim.new(0, 6) }, viewAll)
		track(viewAll.Activated:Connect(toggleFloatingItemPicker))
		switchRefs.go = new("TextButton", { Position = UDim2.new(0.34, 0, 0, 29), Size = UDim2.fromOffset(44, 24), BackgroundColor3 = Palette.BtnGo, BorderSizePixel = 0, Text = "GO", TextColor3 = Palette.Text, Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 5 }, block)
		switchRefs.edit = new("TextButton", { Position = UDim2.new(0.34, 52, 0, 29), Size = UDim2.fromOffset(44, 24), BackgroundColor3 = Palette.BtnEdit, BorderSizePixel = 0, Text = "edit", TextColor3 = Palette.Text, Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 5 }, block)
		switchRefs.stop = new("TextButton", { Position = UDim2.new(0.34, 104, 0, 29), Size = UDim2.fromOffset(50, 24), BackgroundColor3 = Palette.BtnStop, BorderSizePixel = 0, Text = "STOP", TextColor3 = Palette.Text, Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 5 }, block)
		for _, btn in ipairs({ switchRefs.go, switchRefs.edit, switchRefs.stop }) do new("UICorner", { CornerRadius = UDim.new(0, 12) }, btn) end
		track(switchRefs.go.Activated:Connect(function() feature.enabled = true; startAutoSwitch() end))
		track(switchRefs.edit.Activated:Connect(function() ItemState.paused = not ItemState.paused; syncSwitchButtons(); if ItemState.paused and not itemFloating.Visible then toggleFloatingItemPicker() end end))
		track(switchRefs.stop.Activated:Connect(function() feature.enabled = false; feature.stop() end))
		feature.ui = { setOn = function(on) if not on then ItemState.running, ItemState.paused = false, false; syncSwitchButtons() end end }
		table.insert(rows, { frame = block, category = feature.category, haystack = feature.name .. " " .. feature.keywords })
	elseif feature.customWidget == "auto_move_block" then
		local block = new("Frame", { LayoutOrder = order * 10, Size = UDim2.new(1, -6, 0, 96), BackgroundTransparency = 1, Visible = false, ZIndex = 4 }, list)
		new("TextLabel", { Size = UDim2.new(0.38, 0, 0, 20), BackgroundTransparency = 1, Text = "auto move", TextColor3 = Palette.Text, Font = Enum.Font.GothamMedium, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 }, block)
		local box = new("Frame", { Position = UDim2.fromOffset(0, 22), Size = UDim2.new(0.56, 0, 0, 66), BackgroundColor3 = Palette.PinBox, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 4 }, block)
		new("UICorner", { CornerRadius = UDim.new(0, 8) }, box)
		local btns, strokes, dels = {}, {}, {}
		for i = 1, Config.AutoMove.MaxSlots do
			local b = new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new((i - 0.5) / Config.AutoMove.MaxSlots, 0, 0.5, 0), Size = UDim2.fromOffset(50, 50), BackgroundColor3 = Palette.RecYellow, BackgroundTransparency = 0.85, BorderSizePixel = 0, Text = tostring(i), TextColor3 = Palette.Window, Font = Enum.Font.GothamBlack, TextSize = 18, ZIndex = 5 }, box)
			new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, b)
			strokes[i] = new("UIStroke", { Color = Palette.RecGreen, Thickness = 3, Transparency = 1 }, b)
			btns[i] = b
			track(b.Activated:Connect(function() playAutoMoveSlot(i) end))
			local d = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 2, 0, -2), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = Palette.RecRed, BorderSizePixel = 0, Text = "×", TextColor3 = Palette.Text, Font = Enum.Font.GothamBlack, TextSize = 12, Visible = false, ZIndex = 6 }, b)
			new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, d)
			dels[i] = d
			track(d.Activated:Connect(function()
				if AutoMove.playing == i then AutoMove.playing = nil; AutoMove.slot.stop() end
				AutoMove.slots[i] = nil
				AutoMove.sync()
			end))
		end
		AutoMove.sync = function()
			for i = 1, Config.AutoMove.MaxSlots do
				local ok = AutoMove.slots[i] ~= nil
				btns[i].BackgroundTransparency = ok and 0.05 or 0.82
				strokes[i].Transparency = AutoMove.playing == i and 0 or 1
				dels[i].Visible = ok
			end
		end
		local sb = new("TextButton", { Position = UDim2.new(0.59, 0, 0, 44), Size = UDim2.fromOffset(36, 36), BackgroundColor3 = Palette.RecGreen, BorderSizePixel = 0, Text = "●", TextColor3 = Palette.Window, Font = Enum.Font.GothamBlack, TextSize = 18, ZIndex = 5 }, block)
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, sb)
		track(sb.Activated:Connect(function() recBar.Visible = not recBar.Visible end))
		table.insert(rows, { frame = block, category = feature.category, haystack = feature.name .. " " .. feature.keywords })
	elseif feature.customWidget == "hapus_pin_block" then
		local block = new("Frame", { LayoutOrder = order * 10, Size = UDim2.new(1, -6, 0, Config.Window.RowHeight + 4), BackgroundTransparency = 1, Visible = false, ZIndex = 4 }, list)
		new("TextLabel", { Size = UDim2.fromOffset(82, Config.Window.RowHeight + 4), BackgroundTransparency = 1, Text = "hapus pin", TextColor3 = Palette.Text, Font = Enum.Font.GothamMedium, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 }, block)
		delCountLabel = new("TextButton", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 88, 0.5, 0), Size = UDim2.fromOffset(64, 24), BackgroundColor3 = Palette.Accent, BorderSizePixel = 0, Text = "0/" .. Config.Pins.Max, TextColor3 = Palette.Text, Font = Enum.Font.GothamBold, TextSize = 13, ZIndex = 5 }, block)
		new("UICorner", { CornerRadius = UDim.new(0, 6) }, delCountLabel)
		track(delCountLabel.Activated:Connect(function() delModal.Visible = not delModal.Visible; if delModal.Visible then refreshDelModal() end end))
		table.insert(rows, { frame = block, category = feature.category, haystack = feature.name .. " " .. feature.keywords })
	else
		local isAction = feature.actionLabel ~= nil
		local frame = new("Frame", { LayoutOrder = order * 10, Size = UDim2.new(1, -6, 0, Config.Window.RowHeight), BackgroundTransparency = 1, Visible = false, ZIndex = 4 }, list)
		new("TextLabel", { Size = UDim2.new(1, -(60 + (feature.input and 74 or 0)), 1, 0), BackgroundTransparency = 1, Text = feature.name, TextColor3 = Palette.Text, Font = Enum.Font.GothamMedium, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4 }, frame)
		local toggle = new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -28, 0.5, 0), Size = UDim2.fromOffset(52, 24), BackgroundColor3 = isAction and Palette.Accent or Palette.SwitchOff, BorderSizePixel = 0, AutoButtonColor = false, Text = isAction and feature.actionLabel or "OFF", TextColor3 = Palette.Text, Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = isAction and Enum.TextXAlignment.Center or Enum.TextXAlignment.Right, ZIndex = 5 }, frame)
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, toggle)
		new("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) }, toggle)
		if isAction then
			attachPress(toggle)
			feature.ui = { setOn = function(on) if on then tween(toggle, Config.Anim.Press, { BackgroundColor3 = Palette.AccentLight }, nil, function() tween(toggle, Config.Anim.Slide, { BackgroundColor3 = Palette.Accent }) end) end end }
		else
			local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = KNOB_OFF, Size = UDim2.fromOffset(18, 18), BackgroundColor3 = Palette.Knob, BorderSizePixel = 0, ZIndex = 6 }, frame)
			new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, knob)
			feature.ui = {
				setOn = function(on)
					toggle.Text = on and "ON" or "OFF"
					toggle.TextXAlignment = on and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
					tween(toggle, Config.Anim.Fast, { BackgroundColor3 = on and Palette.Accent or Palette.SwitchOff })
					tween(knob, Config.Anim.Fast, { Position = on and KNOB_ON or KNOB_OFF }, Enum.EasingStyle.Back)
				end,
			}
		end
		track(toggle.Activated:Connect(function() Manager.set(feature.id, not feature.enabled) end))
		if feature.input then
			local box = new("TextBox", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -62, 0.5, 0), Size = UDim2.fromOffset(64, 22), BackgroundColor3 = Palette.InputBg, BorderSizePixel = 0, ClearTextOnFocus = false, PlaceholderText = feature.input.placeholder, PlaceholderColor3 = Palette.InputPlaceholder, TextColor3 = Palette.InputText, Font = Enum.Font.GothamMedium, TextSize = 13, ZIndex = 5 }, frame)
			new("UICorner", { CornerRadius = UDim.new(0, 6) }, box)
			feature.input.read = function() return box.Text end
			track(box.FocusLost:Connect(function() box.Text = feature.input.commit(box.Text) end))
		end
		table.insert(rows, { frame = frame, category = feature.category, haystack = feature.name .. " " .. feature.keywords })
	end
end

table.insert(rows, { frame = pinBox, category = "pin" })
syncSwitchButtons()
track(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	View.query = searchBox.Text
	refreshView()
end))

local bubble = new("TextButton", {
	Position = UDim2.fromOffset(Config.Bubble.StartX, Config.Bubble.StartY),
	Size = UDim2.fromOffset(Config.Bubble.Size, Config.Bubble.Size),
	BackgroundColor3 = Palette.Bubble,
	BackgroundTransparency = Palette.BubbleTransparency,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "",
	ZIndex = 7,
}, screenGui)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, bubble)
local bubbleDrag = attachDrag(bubble, bubble, function() return Config.Bubble.Size end)
local windowShown, windowRest = true, nil
track(bubble.Activated:Connect(function()
	if bubbleDrag.moved then return end
	windowShown = not windowShown
	if windowShown then
		window.Visible = true
		tween(window, Config.Anim.Slide, { Position = windowRest }, Enum.EasingStyle.Back)
	else
		windowRest = window.Position
		tween(window, Config.Anim.Fast, { Position = windowRest + UDim2.fromOffset(0, 14) }, nil, function()
			window.Visible = false
			window.Position = windowRest
		end)
	end
end))

attachDrag(grip, window, function() return Config.Window.Width * scale end)
attachDrag(sidebar, window, function() return Config.Window.Width * scale end)
attachDrag(pickerTitleBar, picker, function() return Config.Picker.Width * scale end)
attachDrag(itemTitleBar, itemFloating, function() return Config.ItemPicker.Width * scale end)

local function applyLayout()
	scale = fitScale(viewportSize())
	for _, sc in ipairs({ windowScale, pickerScale, itemFloatingScale, pinModalScale, delModalScale }) do
		sc.Scale = scale
	end
	for _, pair in ipairs({
		{ window, Config.Window.Width * scale }, { picker, Config.Picker.Width * scale }, { itemFloating, Config.ItemPicker.Width * scale },
		{ pinModal, 270 * scale }, { delModal, 270 * scale }, { bubble, Config.Bubble.Size },
		{ plusBtn, Config.ShortcutPins.Size }, { goBtn, Config.ShortcutPins.Size }, { modeBtn, Config.ShortcutPins.Size },
	}) do
		reclamp(pair[1], pair[2])
	end
	relayoutFloating()
end

local function bindCamera()
	if viewportConnection then
		viewportConnection:Disconnect()
		viewportConnection = nil
	end
	local cam = workspace.CurrentCamera
	if cam then
		viewportConnection = cam:GetPropertyChangedSignal("ViewportSize"):Connect(applyLayout)
	end
	applyLayout()
end

placeCentered(window, Config.Window.Width * scale, Config.Window.Height * scale)
placeCentered(picker, Config.Picker.Width * scale, Config.Picker.Height * scale)
placeCentered(itemFloating, Config.ItemPicker.Width * scale, Config.ItemPicker.Height * scale)
placeCentered(pinModal, 270 * scale, 238 * scale)
placeCentered(delModal, 270 * scale, 210 * scale)
track(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera))
bindCamera()
PinStore.refreshUi()
refreshView()

local Burza = {
	Version = Config.Version,
	_loaded = true,
	setEnabled = function(id, on) Manager.set(id, not not on) end,
	setCustomSpeed = function(v)
		local c = parseNumber(tostring(v), Config.Move.CustomSpeedMin, Config.Move.CustomSpeedMax)
		if not c then return false end
		customSpeed = c
		return true
	end,
	getCustomSpeed = function() return customSpeed end,
	destroy = function()
		clearFloatingToggles()
		if AutoMove.conn then AutoMove.conn:Disconnect() end
		AutoMove.slot.stop()
		Manager.stopAll()
		SpeedControl.releaseAll()
		Picker.close()
		PinStore.clear()
		for _, c in ipairs(connections) do c:Disconnect() end
		if viewportConnection then viewportConnection:Disconnect() end
		screenGui:Destroy()
		if registry[Config.SingletonKey] == Burza then registry[Config.SingletonKey] = nil end
	end,
}
registry[Config.SingletonKey] = Burza
return Burza

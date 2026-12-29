local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local PathfindingService = game:GetService("PathfindingService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local VirtualInputManager
pcall(function() VirtualInputManager = game:GetService("VirtualInputManager") end)

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then error("[Burza] client only", 0) end

local Config = {
	Version = "0.6.1",
	GuiName = "BurzaHub",
	SingletonKey = "__BurzaHub",
	DragThreshold = 6,
	Window = { W = 500, H = 272, Side = 48, MinS = 0.5, MaxS = 1, Keep = 60, RowH = 26, Gap = 4, Tab = 42, TabGap = 2 },
	Bubble = { Size = 44, X = 16, Y = 72 },
	Picker = { W = 260, H = 280 },
	ItemPicker = { W = 250, H = 260, Max = 6 },
	ShortcutPins = { Size = 46, X = 16, PlusY = 148, GoY = 204, ModeY = 260 },
	AutoMove = { Max = 3, Sample = 0.03 },
	Float = { W = 128, H = 32, X = 16, Y = 320, StepY = 38, DblClick = 0.35 },
	Move = {
		Arrive = 5, TpOff = Vector3.new(0, 0, 3), Spam = 0.05, SpeedDef = 32, SpeedMin = 1, SpeedMax = 200, MaxCoord = 1e6,
		Reach = 3, MinRepath = 0.25, MaxAge = 1.5, RepathMove = 8, StuckWin = 1.2, StuckMin = 1, MaxFail = 6, Retry = 0.4, Missing = 6,
		Agent = { AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = false, WaypointSpacing = 4 },
	},
	Pins = { Max = 16, Cols = 8, Rows = 2, Cell = 40, Gap = 8, BoxH = 94, Folder = "BurzaPins", Rad = 3, H = 6, Hold = 0.4, Ground = 30, Fall = 3, Color = Color3.fromRGB(206, 87, 79) },
	Speed = { Min = 1, Max = 1000 },
	Jump = { Min = 1, Max = 500, Def = 75 },
	Switch = { Min = 0.05, Max = 30, Def = 0.5, MaxItems = 6 },
	Fly = { Def = 50, Dead = 0.05, BobA = 0.18, BobF = 5.5, Pitch = math.rad(28), Push = true, Vert = 0.85 },
	Sweep = { Batch = 2000 },
	XRay = 0.5,
	Flashlight = { Bright = 3.2, Time = 14, Range = 140, LightB = 4 },
	Holo = { Fill = Color3.fromRGB(0, 210, 255), Out = Color3.fromRGB(140, 245, 255), FT = 0.55, OT = 0.05, PT = 0.45 },
	Athena = { Color = Color3.fromRGB(255, 65, 130), H = 140, W = 0.28, T = 0.15 },
	Tag = { Max = 600, Color = Color3.fromRGB(120, 240, 255), Stroke = Color3.fromRGB(0, 35, 55), Y = 3.2 },
	SleepY = -1.85,
	Air = { Size = Vector3.new(7, 0.5, 7), Y = -3.15, T = 0.72 },
	Anim = { Fast = 0.14, Press = 0.08, Slide = 0.22, Scale = 0.92 },
}

local P = {
	Win = Color3.fromRGB(7, 11, 16), Stroke = Color3.fromRGB(12, 36, 52), SideA = Color3.fromRGB(125, 103, 16), SideB = Color3.fromRGB(13, 105, 114),
	TabAct = Color3.fromRGB(210, 210, 210), Text = Color3.new(1, 1, 1), Muted = Color3.fromRGB(132, 132, 132), Brand = Color3.fromRGB(1, 95, 129),
	Search = Color3.fromRGB(117, 118, 120), Ph = Color3.fromRGB(220, 222, 225), Bubble = Color3.fromRGB(33, 150, 244), Row = Color3.fromRGB(20, 30, 42),
	PinBox = Color3.fromRGB(127, 129, 131), Red = Color3.fromRGB(206, 87, 79), Acc = Color3.fromRGB(33, 150, 244), AccL = Color3.fromRGB(100, 181, 246),
	Off = Color3.fromRGB(98, 104, 112), Knob = Color3.fromRGB(245, 246, 248), InBg = Color3.fromRGB(133, 161, 183), InTx = Color3.fromRGB(14, 22, 30),
	InPh = Color3.fromRGB(70, 90, 108), Hint = Color3.fromRGB(206, 207, 208), Go = Color3.fromRGB(46, 160, 67), Stop = Color3.fromRGB(218, 54, 51),
	Edit = Color3.fromRGB(210, 153, 34), Sel = Color3.fromRGB(28, 78, 118), G = Color3.fromRGB(45, 226, 70), Y = Color3.fromRGB(255, 226, 16),
	R = Color3.fromRGB(240, 36, 36), SRed = Color3.fromRGB(235, 35, 35), SBlue = Color3.fromRGB(30, 155, 245), Gray = Color3.fromRGB(140, 140, 140),
}

local reg = shared or _G
do
	local ex = reg[Config.SingletonKey]
	local pg = LocalPlayer:FindFirstChild("PlayerGui")
	if type(ex) == "table" and (ex._loaded or (pg and pg:FindFirstChild(Config.GuiName))) then return ex end
end

local function trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
local function sane(v, lim) return v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) <= lim and math.abs(v.Y) <= lim and math.abs(v.Z) <= lim end
local function parseNum(txt, lo, hi)
	local n = tonumber(trim(txt))
	if not n or n ~= n or n == math.huge or n == -math.huge then return nil end
	local c = math.clamp(n, lo, hi)
	return c, c ~= n
end
local function matches(q, hay)
	q = trim(q):lower()
	if q == "" then return true end
	hay = hay:lower()
	for tok in q:gmatch("%S+") do if not hay:find(tok, 1, true) then return false end end
	return true
end
local function pLabel(d, u) return (d and d ~= "" and d ~= u) and (d .. " (@" .. u .. ")") or u end
local function clampPos(x, y, w, vw, vh, k)
	local minX = k - w
	return math.clamp(x, minX, math.max(vw - k, minX)), math.clamp(y, 0, math.max(vh - k, 0))
end
local function firstFree(tbl, maxN)
	for i = 1, maxN do if not tbl[i] then return i end end
end

local conns, vpConn = {}, nil
local function track(c) conns[#conns + 1] = c; return c end
local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function notify(t, tx) pcall(function() StarterGui:SetCore("SendNotification", { Title = t, Text = tx, Duration = 4 }) end) end
local function tween(o, s, g, st, cb)
	local tw = TweenService:Create(o, TweenInfo.new(s, st or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), g)
	if cb then tw.Completed:Connect(cb) end
	tw:Play()
	return tw
end
local function attachPress(b)
	local sc = new("UIScale", { Name = "Press", Scale = 1 }, b)
	local function rel() tween(sc, Config.Anim.Press, { Scale = 1 }) end
	track(b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType.Touch == i.UserInputType then
			tween(sc, Config.Anim.Press, { Scale = Config.Anim.Scale })
		end
	end))
	track(b.InputEnded:Connect(rel)); track(b.MouseLeave:Connect(rel))
end
local function vpSize() local c = workspace.CurrentCamera; return c and c.ViewportSize or Vector2.new(800, 400) end
local scale = math.clamp(math.min(vpSize().X * 0.94 / Config.Window.W, vpSize().Y * 0.9 / Config.Window.H, Config.Window.MaxS), Config.Window.MinS, Config.Window.MaxS)

local pg = LocalPlayer:WaitForChild("PlayerGui")
local oldGui = pg:FindFirstChild(Config.GuiName)
if oldGui then oldGui:Destroy() end
local screenGui = new("ScreenGui", { Name = Config.GuiName, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1000, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, pg)

local function reclamp(t, w) local vp = vpSize(); local x, y = clampPos(t.Position.X.Offset, t.Position.Y.Offset, w, vp.X, vp.Y, Config.Window.Keep); t.Position = UDim2.fromOffset(x, y) end
local function center(t, w, h) local vp = vpSize(); local x, y = clampPos((vp.X - w) / 2, (vp.Y - h) / 2, w, vp.X, vp.Y, Config.Window.Keep); t.Position = UDim2.fromOffset(x, y) end

local function attachDrag(handle, target, getW)
	local st = { moved = false }
	local drag, inp, start, sx, sy = false
	track(handle.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			drag, st.moved, start, sx, sy = true, false, i.Position, target.Position.X.Offset, target.Position.Y.Offset
			local e; e = i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then drag = false; e:Disconnect() end end)
		end
	end))
	track(handle.InputChanged:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then inp = i end
	end))
	track(UserInputService.InputChanged:Connect(function(i)
		if not drag or i ~= inp then return end
		local d = i.Position - start
		if d.Magnitude > Config.DragThreshold then st.moved = true end
		if not st.moved then return end
		local vp = vpSize()
		local x, y = clampPos(sx + d.X, sy + d.Y, getW(), vp.X, vp.Y, Config.Window.Keep)
		target.Position = UDim2.fromOffset(x, y)
	end))
	return st
end

-- floating per-feature ON/OFF (FIFO double-click dismiss)
local FloatQ = { items = {}, byId = {}, lastTap = 0 }
local Manager = { features = {}, byId = {} }

local function relayoutFloat()
	for i, e in ipairs(FloatQ.items) do
		if e.btn and e.btn.Parent then e.btn.Position = UDim2.fromOffset(Config.Float.X, Config.Float.Y + (i - 1) * Config.Float.StepY) end
	end
end
local function setFloatState(id, on)
	local e = FloatQ.byId[id]
	if not e or not e.btn then return end
	e.btn.Text = e.name .. ": " .. (on and "ON" or "OFF")
	e.btn.BackgroundColor3 = on and P.Acc or P.Off
end
local function ensureFloat(feat)
	if feat.actionLabel then return end
	if FloatQ.byId[feat.id] then setFloatState(feat.id, true); return end
	local btn = new("TextButton", {
		Name = "Float_" .. feat.id, Size = UDim2.fromOffset(Config.Float.W, Config.Float.H), BackgroundColor3 = P.Acc,
		BorderSizePixel = 0, AutoButtonColor = false, Text = feat.name .. ": ON", TextColor3 = P.Text, Font = Enum.Font.GothamBold,
		TextSize = 11, TextTruncate = Enum.TextTruncate.AtEnd, Active = true, ZIndex = 12,
	}, screenGui)
	new("UICorner", { CornerRadius = UDim.new(0, 16) }, btn)
	new("UIStroke", { Color = P.Text, Thickness = 1.5, Transparency = 0.2 }, btn)
	attachPress(btn)
	local drag = attachDrag(btn, btn, function() return Config.Float.W end)
	track(btn.Activated:Connect(function() if not drag.moved then Manager.set(feat.id, not feat.enabled) end end))
	local entry = { id = feat.id, name = feat.name, btn = btn }
	FloatQ.items[#FloatQ.items + 1] = entry
	FloatQ.byId[feat.id] = entry
	relayoutFloat()
end
local function dismissOldestFloat()
	if #FloatQ.items == 0 then return end
	local oldest = table.remove(FloatQ.items, 1)
	FloatQ.byId[oldest.id] = nil
	if oldest.btn then oldest.btn:Destroy() end
	relayoutFloat()
end
local function clearFloats()
	for _, e in ipairs(FloatQ.items) do if e.btn then e.btn:Destroy() end end
	FloatQ.items, FloatQ.byId = {}, {}
end
track(UserInputService.InputBegan:Connect(function(i, gp)
	if gp or (i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch) then return end
	local now = os.clock()
	if now - FloatQ.lastTap <= Config.Float.DblClick then FloatQ.lastTap = 0; dismissOldestFloat() else FloatQ.lastTap = now end
end))

-- window
local window = new("Frame", { Name = "Window", Size = UDim2.fromOffset(Config.Window.W, Config.Window.H), BackgroundColor3 = P.Win, BackgroundTransparency = 0.04, BorderSizePixel = 0, Active = true, ClipsDescendants = true }, screenGui)
local winScale = new("UIScale", { Scale = scale }, window)
new("UIStroke", { Color = P.Stroke, Thickness = 1.5 }, window)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, window)

local Tabs = { { id = "home", icon = "🏠" }, { id = "ghost", icon = "👻" }, { id = "pin", icon = "📌" }, { id = "bolt", icon = "⚡" }, { id = "gear", icon = "⚙️" }, { id = "scroll", icon = "📜" } }
local tabIdx, tabY = {}, {}
local totalTabH = #Tabs * Config.Window.Tab + (#Tabs - 1) * Config.Window.TabGap
for i, t in ipairs(Tabs) do tabIdx[t.id] = i; tabY[i] = (Config.Window.H - totalTabH) / 2 + (i - 1) * (Config.Window.Tab + Config.Window.TabGap) + Config.Window.Tab / 2 end

local sidebar = new("Frame", { Name = "Sidebar", Size = UDim2.new(0, Config.Window.Side, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Active = true, ZIndex = 2 }, window)
new("UIGradient", { Color = ColorSequence.new(P.SideA, P.SideB) }, sidebar)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, sidebar)
local tabHi = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, tabY[1]), Size = UDim2.fromOffset(Config.Window.Tab, Config.Window.Tab), BackgroundColor3 = P.TabAct, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1 }, sidebar)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, tabHi)

local content = new("Frame", { Position = UDim2.fromOffset(Config.Window.Side, 0), Size = UDim2.new(1, -Config.Window.Side, 1, 0), BackgroundTransparency = 1, ZIndex = 2 }, window)
local grip = new("Frame", { Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Active = true, ZIndex = 4 }, content)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 7), Size = UDim2.fromOffset(36, 3), BackgroundColor3 = P.Muted, BackgroundTransparency = 0.45, BorderSizePixel = 0 }, grip))

local home = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, content)
new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.new(1, -20, 0, 64), BackgroundTransparency = 1, RichText = true, Text = '<font color="#015F81">{</font>BUR<font color="#015F81">Z</font>\'A<font color="#015F81">}</font>', TextColor3 = P.Muted, Font = Enum.Font.GothamBlack, TextSize = 52 }, home)
new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.new(1, -20, 0, 24), BackgroundTransparency = 1, Text = "SCRIPTER // DEVELOPER", TextColor3 = P.Brand, Font = Enum.Font.GothamBold, TextSize = 17 }, home)

local list = new("ScrollingFrame", { Position = UDim2.fromOffset(10, 16), Size = UDim2.new(1, -20, 1, -56), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = P.Muted, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Active = true, Visible = false, ZIndex = 2 }, content)
local customSpeedHeader = new("TextLabel", { LayoutOrder = 0, Size = UDim2.new(1, -6, 0, 22), BackgroundTransparency = 1, Text = "CUSTOM SPEED*", TextColor3 = P.AccL, Font = Enum.Font.GothamBlack, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Visible = false, ZIndex = 2 }, list)
new("UIListLayout", { Padding = UDim.new(0, Config.Window.Gap), SortOrder = Enum.SortOrder.LayoutOrder }, list)

local PinStore = { slots = {}, folder = nil, armed = nil, activeSlot = 1, onChange = nil }
local View = { tab = "home", query = "" }
local pinBoxW = Config.Window.W - Config.Window.Side - 26
local pinBox = new("Frame", { LayoutOrder = 1000, Size = UDim2.fromOffset(pinBoxW, Config.Pins.BoxH), BackgroundColor3 = P.PinBox, BackgroundTransparency = 0.15, BorderSizePixel = 0, Visible = false, ZIndex = 2 }, list)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, pinBox)
local pinSlots, pinStrokes = {}, {}
local gridW = Config.Pins.Cols * Config.Pins.Cell + (Config.Pins.Cols - 1) * Config.Pins.Gap
local gridH = Config.Pins.Rows * Config.Pins.Cell + (Config.Pins.Rows - 1) * Config.Pins.Gap
for i = 1, Config.Pins.Max do
	local col, row = math.floor((i - 1) / Config.Pins.Rows), (i - 1) % Config.Pins.Rows
	local x = (pinBoxW - gridW) / 2 + col * (Config.Pins.Cell + Config.Pins.Gap)
	local y = (Config.Pins.BoxH - gridH) / 2 + row * (Config.Pins.Cell + Config.Pins.Gap)
	local slot = new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + Config.Pins.Cell / 2, y + Config.Pins.Cell / 2), Size = UDim2.fromOffset(Config.Pins.Cell, Config.Pins.Cell), BackgroundColor3 = P.Red, BackgroundTransparency = 0.8, BorderSizePixel = 0, AutoButtonColor = false, Text = tostring(i), TextColor3 = P.Text, TextTransparency = 0.5, Font = Enum.Font.GothamBold, TextSize = 16, ZIndex = 2 }, pinBox)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, slot)
	pinStrokes[i] = new("UIStroke", { Color = P.Text, Thickness = 2, Transparency = 1 }, slot)
	attachPress(slot); pinSlots[i] = slot
	track(slot.Activated:Connect(function() PinStore.activeSlot = i; PinStore.tap(i) end))
end

local tabHint = new("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 2), Size = UDim2.fromOffset(170, 14), BackgroundTransparency = 1, TextColor3 = P.Hint, Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right, Visible = false, ZIndex = 5 }, content)
local function updateHint()
	local tx = trim(View.query) == "" and (View.tab == "pin" and ("maks pin " .. PinStore.count() .. "/" .. Config.Pins.Max) or View.tab == "bolt" and ("maks speed setting " .. Config.Speed.Max) or View.tab == "gear" and "CUSTOM SPEED*" or nil) or nil
	tabHint.Visible = tx ~= nil; if tx then tabHint.Text = tx end
end

local emptyLabel = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.45, 0), Size = UDim2.new(1, -40, 0, 40), BackgroundTransparency = 1, TextColor3 = P.Muted, Font = Enum.Font.GothamMedium, TextSize = 14, TextWrapped = true, Visible = false, ZIndex = 2 }, content)
local searchBar = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(0.8, 0, 0, 28), BackgroundColor3 = P.Search, BackgroundTransparency = 0.1, BorderSizePixel = 0, ZIndex = 3 }, content)
new("TextLabel", { Size = UDim2.fromOffset(28, 28), BackgroundTransparency = 1, Text = "🔍", TextSize = 16, ZIndex = 3 }, searchBar)
local searchBox = new("TextBox", { Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -34, 1, 0), BackgroundTransparency = 1, ClearTextOnFocus = false, PlaceholderText = "search feature...", PlaceholderColor3 = P.Ph, TextColor3 = P.Text, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamMedium, TextSize = 15, ZIndex = 3 }, searchBar)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, searchBar)
local searchStroke = new("UIStroke", { Color = P.Acc, Thickness = 1.5, Transparency = 1 }, searchBar)
track(searchBox.Focused:Connect(function() tween(searchStroke, Config.Anim.Fast, { Transparency = 0 }); tween(searchBar, Config.Anim.Fast, { BackgroundTransparency = 0 }) end))
track(searchBox.FocusLost:Connect(function() tween(searchStroke, Config.Anim.Fast, { Transparency = 1 }); tween(searchBar, Config.Anim.Fast, { BackgroundTransparency = 0.1 }) end))

-- player picker
local picker = new("Frame", { Size = UDim2.fromOffset(Config.Picker.W, Config.Picker.H), BackgroundColor3 = P.Win, BackgroundTransparency = 0.04, BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 5 }, screenGui)
local pickerScale = new("UIScale", { Scale = scale }, picker)
new("UIStroke", { Color = P.Stroke, Thickness = 1 }, picker); new("UICorner", { CornerRadius = UDim.new(0, 8) }, picker)
local pickerTitleBar = new("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Active = true }, picker)
new("UIGradient", { Color = ColorSequence.new(P.SideA, P.SideB) }, pickerTitleBar); new("UICorner", { CornerRadius = UDim.new(0, 8) }, pickerTitleBar)
local pickerTitle = new("TextLabel", { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -48, 1, 0), BackgroundTransparency = 1, TextColor3 = P.Text, Font = Enum.Font.GothamBold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, pickerTitleBar)
local pickerClose = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1, Text = "X", TextColor3 = P.Text, Font = Enum.Font.GothamBold, TextSize = 16 }, pickerTitleBar)
local pickerList = new("ScrollingFrame", { Position = UDim2.fromOffset(6, 38), Size = UDim2.new(1, -12, 1, -44), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = P.Muted, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Active = true }, picker)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, pickerList)
local pickerEmpty = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(1, -24, 0, 40), BackgroundTransparency = 1, Text = "No other players", TextColor3 = P.Muted, Font = Enum.Font.GothamMedium, TextSize = 14, Visible = false }, picker)

local Picker, playerBtns = { owner = nil, onPick = nil, onCancel = nil }, {}
function Picker.refresh()
	for _, b in ipairs(playerBtns) do b:Destroy() end; playerBtns = {}
	local others = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl ~= LocalPlayer then others[#others + 1] = pl end end
	table.sort(others, function(a, b) return pLabel(a.DisplayName, a.Name):lower() < pLabel(b.DisplayName, b.Name):lower() end)
	for i, pl in ipairs(others) do
		local b = new("TextButton", { LayoutOrder = i, Size = UDim2.new(1, -6, 0, 30), BackgroundColor3 = P.Row, BorderSizePixel = 0, Text = pLabel(pl.DisplayName, pl.Name), TextColor3 = P.Text, Font = Enum.Font.GothamMedium, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, pickerList)
		new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8) }, b); new("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
		b.Activated:Connect(function() if Picker.onPick and pl.Parent == Players then local fn = Picker.onPick; Picker.close(); fn(pl) end end)
		playerBtns[#playerBtns + 1] = b
	end
	pickerEmpty.Visible = #others == 0
end
function Picker.open(o, t, ok, cancel) Picker.owner, Picker.onPick, Picker.onCancel = o, ok, cancel; pickerTitle.Text = t; Picker.refresh(); picker.Visible = true end
function Picker.close() Picker.owner, Picker.onPick, Picker.onCancel = nil, nil, nil; picker.Visible = false end
function Picker.closeFor(o) if Picker.owner == o then Picker.close() end end
track(pickerClose.Activated:Connect(function() local fn = Picker.onCancel; Picker.close(); if fn then fn() end end))

-- floating item picker
local ItemState = { order = {}, set = {}, running = false, paused = false, idx = nil, onSel = nil, onSt = nil }
local function ownedItems()
	local out, seen = {}, {}
	for _, c in ipairs({ LocalPlayer:FindFirstChild("Backpack"), LocalPlayer.Character }) do
		if c then for _, t in ipairs(c:GetChildren()) do if t:IsA("Tool") and not seen[t.Name] then seen[t.Name] = true; out[#out + 1] = t.Name end end end
	end
	table.sort(out, function(a, b) return a:lower() < b:lower() end)
	return out
end
local itemFloating = new("Frame", { Size = UDim2.fromOffset(Config.ItemPicker.W, Config.ItemPicker.H), BackgroundColor3 = P.Win, BackgroundTransparency = 0.03, BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 7 }, screenGui)
local itemScale = new("UIScale", { Scale = scale }, itemFloating)
new("UIStroke", { Color = P.Acc, Thickness = 1.2 }, itemFloating); new("UICorner", { CornerRadius = UDim.new(0, 8) }, itemFloating)
local itemTitleBar = new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Active = true, ZIndex = 7 }, itemFloating)
new("UIGradient", { Color = ColorSequence.new(P.SideA, P.SideB) }, itemTitleBar); new("UICorner", { CornerRadius = UDim.new(0, 8) }, itemTitleBar)
local itemTitle = new("TextLabel", { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -66, 1, 0), BackgroundTransparency = 1, TextColor3 = P.Text, Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 8 }, itemTitleBar)
local itemClr = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -32, 0.5, 0), Size = UDim2.fromOffset(34, 20), BackgroundColor3 = P.Off, BorderSizePixel = 0, Text = "CLR", TextColor3 = P.Text, Font = Enum.Font.GothamBold, TextSize = 10, ZIndex = 8 }, itemTitleBar)
new("UICorner", { CornerRadius = UDim.new(0, 5) }, itemClr)
local itemClose = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1, Text = "X", TextColor3 = P.Text, Font = Enum.Font.GothamBold, TextSize = 14, ZIndex = 8 }, itemTitleBar)
local itemScroll = new("ScrollingFrame", { Position = UDim2.fromOffset(6, 36), Size = UDim2.new(1, -12, 1, -42), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = P.Muted, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Active = true, ZIndex = 7 }, itemFloating)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, itemScroll)
local itemBtns = {}
local function refreshItems()
	for _, b in ipairs(itemBtns) do b:Destroy() end; itemBtns = {}
	local items = ownedItems()
	itemTitle.Text = ("pilih item mu (%d/%d)"):format(#ItemState.order, Config.ItemPicker.Max)
	for i, name in ipairs(items) do
		local picked, pos = ItemState.set[name], nil
		if picked then for k, v in ipairs(ItemState.order) do if v == name then pos = k; break end end end
		local b = new("TextButton", { LayoutOrder = i, Size = UDim2.new(1, -4, 0, 28), BackgroundColor3 = picked and P.Sel or P.Row, BorderSizePixel = 0, AutoButtonColor = false, Text = picked and ("[%d] %s"):format(pos, name) or name, TextColor3 = P.Text, Font = picked and Enum.Font.GothamBold or Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 8 }, itemScroll)
		new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, b); new("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
		track(b.Activated:Connect(function()
			if ItemState.set[name] then
				ItemState.set[name] = nil
				for k = #ItemState.order, 1, -1 do if ItemState.order[k] == name then table.remove(ItemState.order, k) end end
			elseif #ItemState.order < Config.ItemPicker.Max then
				ItemState.set[name] = true; ItemState.order[#ItemState.order + 1] = name
			else
				notify("Auto Switch", "Maksimal " .. Config.ItemPicker.Max .. " item"); return
			end
			if ItemState.onSel then ItemState.onSel() end; refreshItems()
		end))
		itemBtns[#itemBtns + 1] = b
	end
end
local function toggleItems() itemFloating.Visible = not itemFloating.Visible; if itemFloating.Visible then refreshItems() end end
track(itemClose.Activated:Connect(function() itemFloating.Visible = false end))
track(itemClr.Activated:Connect(function() ItemState.order, ItemState.set, ItemState.idx = {}, {}, nil; if ItemState.onSel then ItemState.onSel() end; refreshItems() end))

-- session & manager
local Session = {}; Session.__index = Session
function Session.new() return setmetatable({ cancelled = false, conns = {}, cleanups = {} }, Session) end
function Session:connect(sig, fn) local c = sig:Connect(fn); self.conns[#self.conns + 1] = c; return c end
function Session:onCleanup(fn) self.cleanups[#self.cleanups + 1] = fn end
function Session:cancel()
	if self.cancelled then return end; self.cancelled = true
	for _, c in ipairs(self.conns) do c:Disconnect() end; self.conns = {}
	for i = #self.cleanups, 1, -1 do pcall(self.cleanups[i]) end; self.cleanups = {}
end

function Manager.register(f) f.enabled = false; Manager.features[#Manager.features + 1] = f; Manager.byId[f.id] = f end
function Manager.set(id, on)
	local f = Manager.byId[id]
	if not f or f.enabled == on then return end
	if on then
		f.enabled = true
		for _, o in ipairs(Manager.features) do if o ~= f and o.enabled and o.group == f.group then Manager.set(o.id, false) end end
		if f.ui then f.ui.setOn(true) end
		ensureFloat(f); setFloatState(f.id, true)
		local ok, err = pcall(f.start)
		if not ok then warn("[Burza] " .. f.name .. ": " .. tostring(err)); f.enabled = false; if f.ui then f.ui.setOn(false) end; setFloatState(f.id, false); pcall(f.stop) end
	else
		f.enabled = false; if f.ui then f.ui.setOn(false) end; setFloatState(f.id, false); pcall(f.stop)
	end
end
function Manager.stopAll() for _, f in ipairs(Manager.features) do if f.enabled then Manager.set(f.id, false) end end end

-- movement & speed
local customSpeed = Config.Move.SpeedDef
local customJump = Config.Jump.Def
local switchInterval = Config.Switch.Def

local function getParts(pl)
	local ch = pl.Character; if not ch or not ch.Parent then return end
	local hum, root = ch:FindFirstChildOfClass("Humanoid"), ch:FindFirstChild("HumanoidRootPart")
	if not hum or not root or not root:IsA("BasePart") or hum.Health <= 0 or not sane(root.Position, Config.Move.MaxCoord) then return end
	return ch, hum, root
end

local SpeedControl = { claims = {}, n = 0, hum = nil, orig = nil, applied = nil, conn = nil }
local function enforceSpeed()
	local _, hum = getParts(LocalPlayer); if not hum then return end
	if hum ~= SpeedControl.hum then SpeedControl.hum, SpeedControl.orig, SpeedControl.applied = hum, hum.WalkSpeed, nil end
	local best
	for _, c in pairs(SpeedControl.claims) do
		if not best or c.prio > best.prio or (c.prio == best.prio and c.ord > best.ord) then best = c end
	end
	if not best then return end
	local w = best.val()
	if w and hum.WalkSpeed ~= w then hum.WalkSpeed = w end
	SpeedControl.applied = w
end
function SpeedControl.claim(owner, prio, val)
	SpeedControl.n += 1; SpeedControl.claims[owner] = { prio = prio, ord = SpeedControl.n, val = val }
	if not SpeedControl.conn then SpeedControl.hum = nil; SpeedControl.conn = RunService.Heartbeat:Connect(enforceSpeed) end
	enforceSpeed()
end
function SpeedControl.release(owner)
	if not SpeedControl.claims[owner] then return end
	SpeedControl.claims[owner] = nil
	if next(SpeedControl.claims) then enforceSpeed(); return end
	if SpeedControl.conn then SpeedControl.conn:Disconnect(); SpeedControl.conn = nil end
	if SpeedControl.hum and SpeedControl.hum.Parent and SpeedControl.orig and SpeedControl.hum.WalkSpeed == SpeedControl.applied then SpeedControl.hum.WalkSpeed = SpeedControl.orig end
	SpeedControl.hum, SpeedControl.orig, SpeedControl.applied = nil, nil, nil
end
function SpeedControl.releaseAll() for k in pairs(SpeedControl.claims) do SpeedControl.release(k) end end

local function applyJump(hum, v)
	pcall(function() if hum.UseJumpPower then hum.JumpPower = v else hum.JumpHeight = math.clamp(v / 4, 1, 250) end end)
end
local function tpChar(ch, root, cf) ch:PivotTo(cf); root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero end

-- pins
local oldPins = workspace:FindFirstChild(Config.Pins.Folder); if oldPins then oldPins:Destroy() end
function PinStore.getFolder()
	if not PinStore.folder or not PinStore.folder.Parent then PinStore.folder = new("Folder", { Name = Config.Pins.Folder }, workspace) end
	return PinStore.folder
end
function PinStore.count() local n = 0; for i = 1, Config.Pins.Max do if PinStore.slots[i] then n += 1 end end; return n end
function PinStore.get(i) return (type(i) == "number" and i >= 1 and i <= Config.Pins.Max) and PinStore.slots[i] or nil end
function PinStore.refreshUi()
	local arm = PinStore.armed ~= nil
	for i = 1, Config.Pins.Max do
		local f = PinStore.slots[i] ~= nil
		tween(pinSlots[i], Config.Anim.Fast, { BackgroundTransparency = f and 0.1 or 0.8, TextTransparency = f and 0 or 0.5 })
		tween(pinStrokes[i], Config.Anim.Fast, { Transparency = (arm and f) and 0 or 1 })
	end
	updateHint(); if PinStore.onChange then PinStore.onChange() end
end
local function createMarker(i, pos)
	local m = new("Model", { Name = "Pin_" .. i }, PinStore.getFolder())
	local function mk(name, props) props.Name, props.Anchored, props.CanCollide, props.CastShadow, props.Material, props.Color = name, true, false, false, Enum.Material.Neon, Config.Pins.Color; return new("Part", props, m) end
	mk("Pad", { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 4, 4), CFrame = CFrame.new(pos + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 0.4 })
	mk("Pole", { Size = Vector3.new(0.2, 4, 0.2), CFrame = CFrame.new(pos + Vector3.new(0, 2, 0)) })
	local h = mk("Head", { Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), CFrame = CFrame.new(pos + Vector3.new(0, 4.7, 0)) })
	local g = new("BillboardGui", { Adornee = h, AlwaysOnTop = true, Size = UDim2.fromOffset(44, 44), StudsOffset = Vector3.new(0, 2, 0) }, m)
	new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = tostring(i), TextColor3 = P.Text, TextStrokeTransparency = 0, Font = Enum.Font.GothamBold, TextScaled = true }, g)
	return m
end
function PinStore.add(ch, root)
	local i = firstFree(PinStore.slots, Config.Pins.Max); if not i then return nil, "Pin penuh" end
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = { ch, PinStore.getFolder() }
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -Config.Pins.Ground, 0), rp)
	local ok, mk = pcall(createMarker, i, hit and hit.Position or (root.Position - Vector3.new(0, Config.Pins.Fall, 0)))
	PinStore.slots[i] = { position = root.Position, marker = ok and mk or nil }; PinStore.activeSlot = i; PinStore.refreshUi(); return i
end
function PinStore.remove(i)
	local e = PinStore.get(i); if not e then return false end
	if e.marker then pcall(function() e.marker:Destroy() end) end
	PinStore.slots[i] = nil; PinStore.refreshUi(); return true
end
function PinStore.arm(id, go) PinStore.armed = { id = id, go = go }; PinStore.refreshUi() end
function PinStore.disarm(id) if PinStore.armed and PinStore.armed.id == id then PinStore.armed = nil; PinStore.refreshUi() end end
function PinStore.tap(i) if not PinStore.armed then notify("Pins", "Nyalakan mode dulu"); return end; pcall(PinStore.armed.go, i) end
function PinStore.clear() PinStore.armed = nil; if PinStore.folder then PinStore.folder:Destroy(); PinStore.folder = nil end; PinStore.slots = {}; if PinStore.onChange then PinStore.onChange() end end

local function makeSlot() local s = { session = nil }; function s.stop() if s.session then local a = s.session; s.session = nil; a:cancel() end end; return s end

local function runSprint(featId, slot, getSpd, resolve, arrived, label)
	local ch, hum, root = getParts(LocalPlayer); if not ch then notify("Sprint", "Character belum siap"); Manager.set(featId, false); return end
	local a = Session.new(); slot.session = a
	local path = PathfindingService:CreatePath(Config.Move.Agent)
	local blocked, fail, missingAt = false, 0, nil
	a:onCleanup(function() SpeedControl.release(path); if root.Parent then hum:MoveTo(root.Position) end end)
	if getSpd then SpeedControl.claim(path, 2, getSpd) end
	task.spawn(function()
		while not a.cancelled do
			local c, _, r = getParts(LocalPlayer); if c ~= ch or not r then break end
			local st, goal, msg = resolve()
			if st == "gone" then notify("Sprint", msg); break
			elseif st ~= "ok" then
				missingAt = missingAt or os.clock()
				if os.clock() - missingAt > Config.Move.Missing then notify("Sprint", label .. " tidak ada"); break end
				task.wait(0.25)
			else
				missingAt = nil
				if arrived(r.Position, goal) then notify("Sprint", "Sampai di " .. label); break end
				pcall(function() path:ComputeAsync(r.Position, goal) end)
				if path.Status == Enum.PathStatus.Success then
					fail = 0; blocked = false
					local wps = path:GetWaypoints(); local idx = 2
					local anc, ancAt, startAt = r.Position, os.clock(), os.clock()
					while not a.cancelled and idx <= #wps do
						local dt = RunService.Heartbeat:Wait()
						local c2, h2, r2 = getParts(LocalPlayer); if c2 ~= ch or not r2 then return end
						local st2, g2 = resolve(); if st2 ~= "ok" or arrived(r2.Position, g2) then break end
						local wp = wps[idx]
						if wp.Action == Enum.PathWaypointAction.Jump then h2.Jump = true end
						h2:MoveTo(wp.Position)
						if (Vector2.new(wp.Position.X - r2.Position.X, wp.Position.Z - r2.Position.Z)).Magnitude <= math.max(Config.Move.Reach, h2.WalkSpeed * dt * 2) then idx += 1 end
						local now = os.clock()
						if blocked or (g2 - goal).Magnitude > Config.Move.RepathMove or now - startAt > Config.Move.MaxAge then break end
						if now - ancAt >= Config.Move.StuckWin then
							if (r2.Position - anc).Magnitude < Config.Move.StuckMin then h2.Jump = true; break end
							anc, ancAt = r2.Position, now
						end
					end
				else
					fail += 1; if fail >= Config.Move.MaxFail then notify("Sprint", "Gagal ke " .. label); break end
					task.wait(Config.Move.Retry)
				end
			end
		end
		Manager.set(featId, false)
	end)
end

-- flight (fix turun ke bawah penuh)
local Speed = { value = nil }
local flyV2Speed = nil

local function runFlight(featId, slot, getSpd, needSpd)
	if needSpd and not getSpd() then notify("Fly V2", "Ketik speed dulu"); Manager.set(featId, false); return end
	local ch, hum, root = getParts(LocalPlayer); if not ch then notify("Fly", "Character belum siap"); Manager.set(featId, false); return end
	local a = Session.new(); slot.session = a
	local anim = ch:FindFirstChild("Animate"); local animWas = anim and anim:IsA("LocalScript") and not anim.Disabled
	if animWas then anim.Disabled = true end
	local oldRot, oldStand, collide, vert, lastPos, vel, t = hum.AutoRotate, hum.PlatformStand, {}, 0, root.Position, Vector3.zero, 0
	a:connect(UserInputService.InputBegan, function(i, gp)
		if gp then return end
		if i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.E then vert = 1
		elseif i.KeyCode == Enum.KeyCode.LeftControl or i.KeyCode == Enum.KeyCode.Q then vert = -1 end
	end)
	a:connect(UserInputService.InputEnded, function(i)
		if (i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.E) and vert > 0 then vert = 0
		elseif (i.KeyCode == Enum.KeyCode.LeftControl or i.KeyCode == Enum.KeyCode.Q) and vert < 0 then vert = 0 end
	end)
	local function noclip()
		local c, h = getParts(LocalPlayer); if not c then return end
		for _, p in ipairs(c:GetDescendants()) do
			if p:IsA("BasePart") then if collide[p] == nil then collide[p] = p.CanCollide end; p.CanCollide = false end
		end
		h.PlatformStand = true
	end
	local mass = math.max(root.AssemblyMass, 1)
	local att = new("Attachment", { Name = "BurzaFlyAtt" }, root)
	local lv = new("LinearVelocity", { Attachment0 = att, RelativeTo = Enum.ActuatorRelativeTo.World, MaxForce = math.clamp(mass * 2600, 60000, 350000) }, root)
	local ao = new("AlignOrientation", { Mode = Enum.OrientationAlignmentMode.OneAttachment, Attachment0 = att, Responsiveness = 28, MaxTorque = math.clamp(mass * 1800, 40000, 220000), RigidityEnabled = false }, root)
	noclip(); hum.PlatformStand = true
	a:connect(RunService.Stepped, noclip)
	a:connect(RunService.Heartbeat, function(dt)
		local c, h, r = getParts(LocalPlayer); local cam = workspace.CurrentCamera
		if c ~= ch or not r or not cam then return end
		noclip(); t += dt
		local cf = cam.CFrame
		local fL = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z); fL = fL.Magnitude > 1e-3 and fL.Unit or Vector3.new(0, 0, -1)
		local fR = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z); fR = fR.Magnitude > 1e-3 and fR.Unit or Vector3.new(1, 0, 0)
		local mv = h.MoveDirection; local fwd, right = mv:Dot(fL), mv:Dot(fR)
		local dir = cf.LookVector * fwd + cf.RightVector * right + Vector3.new(0, vert * Config.Fly.Vert, 0)
		local moving = dir.Magnitude > Config.Fly.Dead
		dir = moving and dir.Unit or Vector3.zero
		local spd = math.clamp(getSpd() or Config.Fly.Def, Config.Speed.Min, Config.Speed.Max)
		local bob = math.sin(t * Config.Fly.BobF) * Config.Fly.BobA * math.clamp(spd / 50, 0.4, 2.5)
		local want = moving and (dir * spd + Vector3.new(0, vert == 0 and bob * 3 or 0, 0)) or Vector3.zero
		vel = vel:Lerp(want, math.clamp(dt * 16, 0, 1)); lv.VectorVelocity = vel
		if Config.Fly.Push and moving and dt > 0 and (r.Position - lastPos).Magnitude < spd * dt * 0.25 then r.CFrame += dir * math.min(spd * dt, 2.2) end
		lastPos = r.Position
		local lk = cf.LookVector; local yaw = math.atan2(-lk.X, -lk.Z)
		local pitch = math.clamp(math.asin(math.clamp(lk.Y, -1, 1)) * (moving and 0.65 or 1) + (moving and 0 or math.sin(t * 2.4) * 0.06), -math.rad(78), math.rad(78))
		ao.CFrame = ao.CFrame:Lerp(CFrame.fromEulerAnglesYXZ(0, yaw, 0) * CFrame.Angles(pitch, 0, 0), math.clamp(dt * 20, 0, 1))
		if r.AssemblyAngularVelocity.Magnitude > 6 then r.AssemblyAngularVelocity = Vector3.zero end
	end)
	a:onCleanup(function()
		lv:Destroy(); ao:Destroy(); att:Destroy()
		for p, v in pairs(collide) do if p.Parent then p.CanCollide = v end end
		if root.Parent then root.AssemblyAngularVelocity = Vector3.zero; local lk = root.CFrame.LookVector; root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, math.atan2(-lk.X, -lk.Z), 0) end
		if hum.Parent then hum.AutoRotate, hum.PlatformStand = oldRot, oldStand; pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end) end
		if animWas and anim.Parent then anim.Disabled = false end
	end)
end

-- sweep (FPS booster rendah/tinggi & X-Ray)
local function makeSweep(def)
	local slot, restoring = makeSlot(), false
	local f = { id = def.id, category = "bolt", group = def.group or def.id, name = def.name, keywords = def.keywords }
	function f.start()
		if restoring then notify(def.name, "Masih restore"); Manager.set(f.id, false); return end
		local a = Session.new(); slot.session = a; local log = {}
		local function set(o, k, v) if o[k] ~= v then log[#log + 1] = { o, k, o[k] }; o[k] = v end end
		local function apply(o) if not a.cancelled then pcall(def.apply, o, set) end end
		if def.globals then pcall(def.globals, set) end
		for _, r in ipairs(def.roots()) do a:connect(r.DescendantAdded, apply) end
		task.spawn(function()
			local n = 0
			for _, r in ipairs(def.roots()) do for _, o in ipairs(r:GetDescendants()) do if a.cancelled then return end; apply(o); n += 1; if n % Config.Sweep.Batch == 0 then RunService.Heartbeat:Wait() end end end
		end)
		a:onCleanup(function()
			restoring = true
			task.spawn(function()
				for i = #log, 1, -1 do local e = log[i]; pcall(function() e[1][e[2]] = e[3] end); if i % Config.Sweep.Batch == 0 then RunService.Heartbeat:Wait() end end
				restoring = false
			end)
		end)
	end
	function f.stop() slot.stop() end
	return f
end

local function isEffect(o)
	return o:IsA("Decal") or o:IsA("Texture") or o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Fire") or o:IsA("Smoke") or o:IsA("Sparkles") or o:IsA("Light") or o:IsA("PostEffect")
end

-- features registration
local function sprintFeat(id, name, kw, getSpd)
	local slot = makeSlot()
	return { id = id, category = "ghost", group = "move", name = name, keywords = kw,
		start = function() Picker.open(id, name, function(pl)
			runSprint(id, slot, getSpd, function()
				if pl.Parent ~= Players then return "gone", nil, pl.Name .. " keluar" end
				local _, _, tr = getParts(pl); return tr and "ok" or "miss", tr and tr.Position
			end, function(rp, gp) return (rp - gp).Magnitude <= Config.Move.Arrive end, pl.Name)
		end, function() Manager.set(id, false) end) end,
		stop = function() Picker.closeFor(id); slot.stop() end }
end

Manager.register(sprintFeat("sprint_normal", "sprint to player (normal)", "sprint lari player"))
Manager.register(sprintFeat("sprint_custom", "sprint to player (custom speed)", "sprint lari custom speed", function() return customSpeed end))
Manager.register({ id = "tp_once", category = "ghost", group = "move", name = "tp to player (1×)", keywords = "tp teleport",
	start = function() Picker.open("tp_once", "tp to player (1×)", function(pl)
		local c, _, r = getParts(LocalPlayer); local _, _, tr = getParts(pl)
		if c and tr then tpChar(c, r, tr.CFrame * CFrame.new(Config.Move.TpOff)) end; Manager.set("tp_once", false)
	end, function() Manager.set("tp_once", false) end) end, stop = function() Picker.closeFor("tp_once") end })
Manager.register({ id = "tp_spam", category = "ghost", group = "move", name = "tp to player (spam)", keywords = "tp spam",
	start = function() local s = makeSlot(); Picker.open("tp_spam", "tp to player (spam)", function(pl)
		local a = Session.new(); s.session = a; local el = 0
		a:connect(RunService.Heartbeat, function(dt)
			el += dt; if el < Config.Move.Spam then return end; el = 0
			if pl.Parent ~= Players then Manager.set("tp_spam", false); return end
			local c, _, r = getParts(LocalPlayer); local _, _, tr = getParts(pl)
			if c and tr then tpChar(c, r, tr.CFrame * CFrame.new(Config.Move.TpOff)) end
		end)
	end, function() Manager.set("tp_spam", false) end) end, stop = function() Picker.closeFor("tp_spam") end })

Manager.register({ id = "pin_here", category = "pin", group = "pin_add", name = "pin here", keywords = "pin tandai", actionLabel = "place",
	start = function() local c, _, r = getParts(LocalPlayer); if c then PinStore.add(c, r) end; Manager.set("pin_here", false) end, stop = function() end })

local function pinSprintFeat(id, name, kw, getSpd)
	local slot = makeSlot()
	return { id = id, category = "pin", group = "move", name = name, keywords = kw,
		start = function() PinStore.arm(id, function(i)
			local e = PinStore.get(i); if not e then notify("Pins", "Pin kosong"); return end
			slot.stop(); runSprint(id, slot, getSpd, function()
				local cur = PinStore.get(i); return cur and "ok" or "gone", cur and cur.position, "pin dihapus"
			end, function(rp, gp) return (Vector2.new(gp.X - rp.X, gp.Z - rp.Z)).Magnitude <= Config.Pins.Rad and math.abs(gp.Y - rp.Y) <= Config.Pins.H end, "pin " .. i)
		end) end,
		stop = function() PinStore.disarm(id); slot.stop() end }
end
Manager.register(pinSprintFeat("pin_sprint_custom", "sprint to pin (custom speed)", "pin sprint custom", function() return customSpeed end))
Manager.register({ id = "pin_tp", category = "pin", group = "move", name = "tp to pin", keywords = "tp pin",
	start = function() local slot = makeSlot(); PinStore.arm("pin_tp", function(i)
		local e = PinStore.get(i); if not e then notify("Pins", "Pin kosong"); return end
		local a = Session.new(); slot.session = a
		task.spawn(function()
			local tries = 0
			while not a.cancelled and tries < 5 do
				local c, _, r = getParts(LocalPlayer); local cur = PinStore.get(i); if not c or not cur then break end
				if (r.Position - cur.position).Magnitude <= Config.Pins.Rad then notify("TP", "Sampai di pin " .. i); break end
				tpChar(c, r, CFrame.new(cur.position)); tries += 1; task.wait(0.15)
			end
			Manager.set("pin_tp", false)
		end)
	end) end, stop = function() PinStore.disarm("pin_tp") end })
Manager.register(pinSprintFeat("pin_sprint_normal", "normal sprint to pin", "pin sprint"))

local speedFeat = { id = "speed", category = "bolt", group = "speed", name = "ubah kecepatan", keywords = "speed walkspeed" }
speedFeat.input = { placeholder = "speed", read = function() return "" end, commit = function(t)
	local v, cl = parseNum(t, Config.Speed.Min, Config.Speed.Max)
	if not v then return Speed.value and tostring(Speed.value) or "" end
	Speed.value = v; if cl then notify("Speed", "Dibatasi " .. v) end; return tostring(v)
end }
speedFeat.start = function() speedFeat.input.commit(speedFeat.input.read()); if not Speed.value then Manager.set("speed", false); return end; SpeedControl.claim(speedFeat, 1, function() return Speed.value end) end
speedFeat.stop = function() SpeedControl.release(speedFeat) end
Manager.register(speedFeat)

local flySlot = makeSlot()
Manager.register({ id = "fly", category = "bolt", group = "move", name = "fly and wall hack (just mobile)", keywords = "fly noclip",
	start = function() runFlight("fly", flySlot, function() return Speed.value or Config.Fly.Def end, false) end, stop = function() flySlot.stop() end })

local jumpSlot = makeSlot()
Manager.register({ id = "inf_jump", category = "bolt", group = "jump", name = "infinite jump", keywords = "jump lompat",
	start = function()
		local a = Session.new(); jumpSlot.session = a
		local _, h = getParts(LocalPlayer); local oldJP, oldJH = h and h.JumpPower, h and h.JumpHeight
		if h then applyJump(h, customJump) end
		a:connect(UserInputService.JumpRequest, function() local _, ch = getParts(LocalPlayer); if ch then applyJump(ch, customJump); ch:ChangeState(Enum.HumanoidStateType.Jumping) end end)
		a:onCleanup(function() local _, ch = getParts(LocalPlayer); if ch then pcall(function() ch.JumpPower = oldJP or ch.JumpPower; ch.JumpHeight = oldJH or ch.JumpHeight end) end end)
	end, stop = function() jumpSlot.stop() end })

Manager.register(makeSweep({ id = "fps_boost_low", group = "fps", name = "fps booster (rendah)", keywords = "fps rendah halus tekstur",
	roots = function() return { workspace, Lighting } end,
	apply = function(o, set)
		if isEffect(o) then set(o, "Enabled", false); if o:IsA("Decal") or o:IsA("Texture") then set(o, "Transparency", 1) end
		elseif o:IsA("SurfaceAppearance") then set(o, "Parent", nil)
		elseif o:IsA("BasePart") and not o:IsA("Terrain") then set(o, "Material", Enum.Material.Plastic); set(o, "Reflectance", 0); set(o, "CastShadow", false); if o:IsA("MeshPart") and o.TextureID ~= "" then set(o, "TextureID", "") end end
	end }))

Manager.register(makeSweep({ id = "fps_boost_high", group = "fps", name = "fps booster (tinggi)", keywords = "fps tinggi abu abu gray",
	roots = function() return { workspace, Lighting } end,
	globals = function(set) set(settings().Rendering, "QualityLevel", Enum.QualityLevel.Level01); set(Lighting, "GlobalShadows", false); set(Lighting, "Brightness", 2); set(Lighting, "Ambient", P.Gray); set(Lighting, "OutdoorAmbient", P.Gray); set(Lighting, "FogEnd", 1e6) end,
	apply = function(o, set)
		if isEffect(o) or o:IsA("SurfaceAppearance") or o:IsA("Atmosphere") then set(o, "Parent", nil)
		elseif o:IsA("Accessory") then local ch = LocalPlayer.Character; if not (ch and o:IsDescendantOf(ch)) then set(o, "Parent", nil) end
		elseif o:IsA("BasePart") and not o:IsA("Terrain") then set(o, "Material", Enum.Material.SmoothPlastic); set(o, "Reflectance", 0); set(o, "CastShadow", false); set(o, "Color", P.Gray); if o:IsA("MeshPart") and o.TextureID ~= "" then set(o, "TextureID", "") end end
	end }))

local flashSlot = makeSlot()
Manager.register({ id = "flashlight", category = "bolt", group = "flash", name = "flashlight", keywords = "flashlight senter terang gelap",
	start = function()
		local a = Session.new(); flashSlot.session = a
		local saved = { Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, GlobalShadows = Lighting.GlobalShadows, FogStart = Lighting.FogStart, FogEnd = Lighting.FogEnd, ExposureCompensation = Lighting.ExposureCompensation }
		local eff, pt = {}, nil
		local function apply()
			Lighting.GlobalShadows, Lighting.Brightness, Lighting.ClockTime = false, Config.Flashlight.Bright, Config.Flashlight.Time
			Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.FogStart, Lighting.FogEnd, Lighting.ExposureCompensation = Color3.new(1, 1, 1), Color3.new(1, 1, 1), 0, 1e6, 0
			for _, d in ipairs(Lighting:GetDescendants()) do
				if d:IsA("Atmosphere") then if eff[d] == nil then eff[d] = { "Density", d.Density } end; d.Density = 0
				elseif d:IsA("ColorCorrectionEffect") or d:IsA("BlurEffect") or d:IsA("SunRaysEffect") or d:IsA("DepthOfFieldEffect") then if eff[d] == nil then eff[d] = { "Enabled", d.Enabled } end; d.Enabled = false end
			end
			local _, _, r = getParts(LocalPlayer)
			if r and (not pt or not pt.Parent) then pt = new("PointLight", { Name = "BurzaFlash", Range = Config.Flashlight.Range, Brightness = Config.Flashlight.LightB, Shadows = false }, r)
			elseif r and pt.Parent ~= r then pt.Parent = r end
		end
		apply(); a:connect(RunService.Heartbeat, apply)
		a:onCleanup(function()
			if pt then pcall(function() pt:Destroy() end) end
			for o, x in pairs(eff) do if o.Parent then pcall(function() o[x[1]] = x[2] end) end end
			pcall(function() for k, v in pairs(saved) do Lighting[k] = v end end)
		end)
	end, stop = function() flashSlot.stop() end })

Manager.register(makeSweep({ id = "xray", name = "X-Ray", keywords = "xray transparan", roots = function() return { workspace } end,
	apply = function(o, set) if o:IsA("BasePart") and not o:IsA("Terrain") then local ch = LocalPlayer.Character; if not (ch and o:IsDescendantOf(ch)) then set(o, "LocalTransparencyModifier", Config.XRay) end end end }))

-- ESP & Emote
local holoSlot = makeSlot()
Manager.register({ id = "holo_char", category = "bolt", group = "holo", name = "holo char", keywords = "holo esp", sectionHeader = "ESP MENU's",
	start = function()
		local a = Session.new(); holoSlot.session = a; local f = new("Folder", { Name = "BurzaHolo" }, workspace); local hl, tr = {}, {}
		a:connect(RunService.Heartbeat, function()
			for _, pl in ipairs(Players:GetPlayers()) do
				if pl ~= LocalPlayer and pl.Character then
					if not hl[pl] then hl[pl] = new("Highlight", { Adornee = pl.Character, FillColor = Config.Holo.Fill, OutlineColor = Config.Holo.Out, FillTransparency = Config.Holo.FT, OutlineTransparency = Config.Holo.OT, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop }, f) else hl[pl].Adornee = pl.Character end
					for _, p in ipairs(pl.Character:GetDescendants()) do if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then if tr[p] == nil then tr[p] = p.LocalTransparencyModifier end; p.LocalTransparencyModifier = Config.Holo.PT end end
				end
			end
		end)
		a:onCleanup(function() for p, v in pairs(tr) do if p.Parent then p.LocalTransparencyModifier = v end end; f:Destroy() end)
	end, stop = function() holoSlot.stop() end })

local athenaSlot = makeSlot()
Manager.register({ id = "athena_char", category = "bolt", group = "athena", name = "Athena char", keywords = "athena tracer",
	start = function()
		local a = Session.new(); athenaSlot.session = a; local f = new("Folder", { Name = "BurzaAthena" }, workspace); local ln = {}
		a:connect(RunService.Heartbeat, function()
			for _, pl in ipairs(Players:GetPlayers()) do
				if pl ~= LocalPlayer then
					local _, _, r = getParts(pl)
					if r then
						local p = ln[pl] or new("Part", { Anchored = true, CanCollide = false, CastShadow = false, Material = Enum.Material.Neon, Color = Config.Athena.Color, Transparency = Config.Athena.T, Size = Vector3.new(Config.Athena.W, Config.Athena.H, Config.Athena.W) }, f)
						ln[pl] = p; p.CFrame = CFrame.new(r.Position + Vector3.new(0, Config.Athena.H * 0.5 - 2, 0))
					elseif ln[pl] then ln[pl]:Destroy(); ln[pl] = nil end
				end
			end
		end)
		a:onCleanup(function() f:Destroy() end)
	end, stop = function() athenaSlot.stop() end })

local tagSlot = makeSlot()
Manager.register({ id = "holo_nametag", category = "bolt", group = "tag", name = "holo nametag", keywords = "nametag esp",
	start = function()
		local a = Session.new(); tagSlot.session = a; local f = new("Folder", { Name = "BurzaTag" }, workspace); local tags = {}
		a:connect(RunService.Heartbeat, function()
			local _, _, mr = getParts(LocalPlayer)
			for _, pl in ipairs(Players:GetPlayers()) do
				if pl ~= LocalPlayer and pl.Character then
					local h = pl.Character:FindFirstChild("Head") or pl.Character:FindFirstChild("HumanoidRootPart")
					if h and h:IsA("BasePart") then
						local e = tags[pl]
						if not e then
							local g = new("BillboardGui", { Adornee = h, AlwaysOnTop = true, MaxDistance = Config.Tag.Max, Size = UDim2.fromOffset(180, 28), StudsOffset = Vector3.new(0, Config.Tag.Y, 0) }, f)
							e = new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextColor3 = Config.Tag.Color, TextStrokeColor3 = Config.Tag.Stroke, TextStrokeTransparency = 0, Font = Enum.Font.GothamBold, TextSize = 14 }, g)
							tags[pl] = e
						else e.Parent.Adornee = h end
						local d = mr and (" [" .. math.floor((h.Position - mr.Position).Magnitude) .. "m]") or ""
						e.Text = pLabel(pl.DisplayName, pl.Name) .. d
					end
				end
			end
		end)
		a:onCleanup(function() f:Destroy() end)
	end, stop = function() tagSlot.stop() end })

local sleepSlot = makeSlot()
Manager.register({ id = "sleep_emote", category = "bolt", group = "emote", name = "sleep emote", keywords = "sleep tidur", sectionHeader = "EMOTE MENU's",
	start = function()
		local c, h, r = getParts(LocalPlayer); if not c then Manager.set("sleep_emote", false); return end
		local a = Session.new(); sleepSlot.session = a; local oldRot, oldSpd = h.AutoRotate, h.WalkSpeed
		h.AutoRotate, h.WalkSpeed = false, 0
		local lk = r.CFrame.LookVector; local cf = CFrame.new(r.Position + Vector3.new(0, Config.SleepY, 0)) * CFrame.Angles(0, math.atan2(-lk.X, -lk.Z), 0) * CFrame.Angles(math.rad(-90), 0, 0)
		a:connect(RunService.Heartbeat, function() local c2, h2, r2 = getParts(LocalPlayer); if c2 == c and r2 then h2.AutoRotate, h2.WalkSpeed, r2.AssemblyLinearVelocity, r2.AssemblyAngularVelocity, r2.CFrame = false, 0, Vector3.zero, Vector3.zero, cf end end)
		a:onCleanup(function() if h.Parent then h.AutoRotate, h.WalkSpeed = oldRot, oldSpd; pcall(function() h:ChangeState(Enum.HumanoidStateType.GettingUp) end) end end)
	end, stop = function() sleepSlot.stop() end })

local flingSlot = makeSlot()
Manager.register({ id = "flying_mode", category = "bolt", group = "fling", name = "flying mode", keywords = "fling mental",
	start = function()
		local a = Session.new(); flingSlot.session = a
		task.spawn(function()
			local movel = 0.1
			while not a.cancelled do
				RunService.Heartbeat:Wait()
				local c, _, r = getParts(LocalPlayer)
				if c and r then
					local v = r.AssemblyLinearVelocity; r.AssemblyLinearVelocity = v * 50000 + r.CFrame.LookVector * 50000 + Vector3.new(0, 25000, 0)
					RunService.RenderStepped:Wait(); if r.Parent then r.AssemblyLinearVelocity = v end
					RunService.Stepped:Wait(); if r.Parent then r.AssemblyLinearVelocity = v + Vector3.new(0, movel, 0) end
					movel = -movel
				end
			end
		end)
	end, stop = function() flingSlot.stop() end })

local airSlot = makeSlot()
Manager.register({ id = "walk_in_air", category = "bolt", group = "air", name = "walk in air", keywords = "air udara",
	start = function()
		local a = Session.new(); airSlot.session = a
		local p = new("Part", { Anchored = true, CanCollide = true, CastShadow = false, Material = Enum.Material.ForceField, Color = P.AccL, Transparency = Config.Air.T, Size = Config.Air.Size }, workspace)
		local _, _, ir = getParts(LocalPlayer); local y = ir and (ir.Position.Y + Config.Air.Y) or nil
		a:connect(RunService.Heartbeat, function()
			local c, h, r = getParts(LocalPlayer); if not c then p.CanCollide = false; return end
			local dy = r.Position.Y + Config.Air.Y; y = not y and dy or ((h and h:GetState() == Enum.HumanoidStateType.Jumping and dy > y) or dy < y) and dy or y
			p.CanCollide = true; p.CFrame = CFrame.new(r.Position.X, y, r.Position.Z)
		end)
		a:onCleanup(function() p:Destroy() end)
	end, stop = function() airSlot.stop() end })

-- menu 4 (gear)
local function gearNum(id, name, kw, getV, setV, lo, hi, targetFeat)
	local f = { id = id, category = "gear", group = id, name = name, keywords = kw }
	f.input = { placeholder = tostring(getV()), read = function() return tostring(getV()) end, commit = function(t)
		local v, cl = parseNum(t, lo, hi); if not v then return tostring(getV()) end; setV(v); if cl then notify(name, "Dibatasi " .. v) end; return tostring(v)
	end }
	f.start = function() f.input.commit(f.input.read()); if targetFeat then Manager.set(targetFeat, true) end; Manager.set(id, false) end
	f.stop = function() end
	return f
end
Manager.register(gearNum("set_speed_player", "set speed to player", "speed player", function() return customSpeed end, function(v) customSpeed = v end, Config.Move.SpeedMin, Config.Move.SpeedMax, "sprint_custom"))
Manager.register(gearNum("set_speed_pin", "set speed to pin", "speed pin", function() return customSpeed end, function(v) customSpeed = v end, Config.Move.SpeedMin, Config.Move.SpeedMax, "pin_sprint_custom"))
Manager.register(gearNum("set_speed_switch_item", "set speed switch item", "switch speed", function() return switchInterval end, function(v) switchInterval = v end, Config.Switch.Min, Config.Switch.Max))
Manager.register(gearNum("set_high_jump", "set hight jump", "high jump", function() return customJump end, function(v) customJump = v end, Config.Jump.Min, Config.Jump.Max, "inf_jump"))

local flyV2Slot = makeSlot()
local flyV2 = { id = "fly_v2", category = "gear", group = "move", name = "fly V2", keywords = "fly v2" }
flyV2.input = { placeholder = "speed", read = function() return flyV2Speed and tostring(flyV2Speed) or "" end, commit = function(t)
	local v, cl = parseNum(t, Config.Speed.Min, Config.Speed.Max); if not v then return flyV2Speed and tostring(flyV2Speed) or "" end
	flyV2Speed = v; if cl then notify("Fly V2", "Dibatasi " .. v) end; if not flyV2.enabled then Manager.set("fly_v2", true) end; return tostring(v)
end }
flyV2.start = function() runFlight("fly_v2", flyV2Slot, function() return flyV2Speed end, true) end
flyV2.stop = function() flyV2Slot.stop() end
Manager.register(flyV2)

local switchSlot, switchRefs = makeSlot(), {}
local function syncSwitch()
	if switchRefs.lbl then switchRefs.lbl.Text = #ItemState.order == 0 and "pilih item mu (0/6)" or ("pilih item mu (%d/6): %s"):format(#ItemState.order, table.concat(ItemState.order, ", ")) end
	if switchRefs.go then switchRefs.go.BackgroundColor3 = (ItemState.running and not ItemState.paused) and P.AccL or P.Go end
	if switchRefs.edit then switchRefs.edit.BackgroundColor3 = ItemState.paused and P.AccL or P.Edit end
	if switchRefs.stop then switchRefs.stop.BackgroundColor3 = (not ItemState.running and not ItemState.paused) and P.Stop or P.Red end
end
ItemState.onSel = syncSwitch
local function startSwitch()
	switchSlot.stop()
	if #ItemState.order == 0 then notify("Auto Switch", "Pilih item dulu"); ItemState.running, ItemState.paused = false, false; syncSwitch(); return end
	ItemState.running, ItemState.paused, ItemState.idx = true, false, 0; syncSwitch()
	local a = Session.new(); switchSlot.session = a
	task.spawn(function()
		while not a.cancelled do
			if ItemState.running and not ItemState.paused and #ItemState.order > 0 then
				ItemState.idx = (ItemState.idx % #ItemState.order) + 1
				local c, h = getParts(LocalPlayer); local bp = LocalPlayer:FindFirstChild("Backpack")
				local t = bp and bp:FindFirstChild(ItemState.order[ItemState.idx])
				if c and h and t and t:IsA("Tool") then pcall(function() h:EquipTool(t) end) end
			end
			task.wait(math.max(Config.Switch.Min, switchInterval))
		end
	end)
end
Manager.register({ id = "auto_switch_item", category = "gear", group = "switch", name = "auto switch item", keywords = "auto switch", customWidget = "switch", start = startSwitch, stop = function() ItemState.running, ItemState.paused = false, false; switchSlot.stop(); syncSwitch() end })

-- shortcut pins & auto move
local plusBtn = new("TextButton", { Position = UDim2.fromOffset(Config.ShortcutPins.X, Config.ShortcutPins.PlusY), Size = UDim2.fromOffset(Config.ShortcutPins.Size, Config.ShortcutPins.Size), BackgroundColor3 = P.SRed, BorderSizePixel = 0, AutoButtonColor = false, Text = "+", TextColor3 = P.Text, Font = Enum.Font.GothamBlack, TextSize = 28, Visible = false, ZIndex = 6 }, screenGui)
local goBtn = new("TextButton", { Position = UDim2.fromOffset(Config.ShortcutPins.X, Config.ShortcutPins.GoY), Size = UDim2.fromOffset(Config.ShortcutPins.Size, Config.ShortcutPins.Size), BackgroundColor3 = P.SBlue, BorderSizePixel = 0, AutoButtonColor = false, Text = "GO", TextColor3 = P.Text, Font = Enum.Font.GothamBlack, TextSize = 15, Visible = false, ZIndex = 6 }, screenGui)
local modeBtn = new("TextButton", { Position = UDim2.fromOffset(Config.ShortcutPins.X, Config.ShortcutPins.ModeY), Size = UDim2.fromOffset(Config.ShortcutPins.Size, Config.ShortcutPins.Size), BackgroundColor3 = P.Edit, BorderSizePixel = 0, AutoButtonColor = false, Text = "P1", TextColor3 = P.Text, Font = Enum.Font.GothamBlack, TextSize = 13, Visible = false, ZIndex = 6 }, screenGui)
for _, b in ipairs({ plusBtn, goBtn, modeBtn }) do new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, b); new("UIStroke", { Color = P.Text, Thickness = 2.5 }, b); attachPress(b) end
local dPlus, dGo, dMode = attachDrag(plusBtn, plusBtn, function() return Config.ShortcutPins.Size end), attachDrag(goBtn, goBtn, function() return Config.ShortcutPins.Size end), attachDrag(modeBtn, modeBtn, function() return Config.ShortcutPins.Size end)
track(plusBtn.Activated:Connect(function() if dPlus.moved then return end; local c, _, r = getParts(LocalPlayer); if c then PinStore.add(c, r); modeBtn.Text = "P" .. PinStore.activeSlot end end))
track(modeBtn.Activated:Connect(function() if dMode.moved then return end; PinStore.activeSlot = (PinStore.activeSlot % Config.Pins.Max) + 1; modeBtn.Text = "P" .. PinStore.activeSlot end))

local pinModal = new("Frame", { Size = UDim2.fromOffset(270, 238), BackgroundColor3 = P.Win, BackgroundTransparency = 0.03, BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 8 }, screenGui)
local pinModalScale = new("UIScale", { Scale = scale }, pinModal); new("UIStroke", { Color = P.Acc, Thickness = 1.4 }, pinModal); new("UICorner", { CornerRadius = UDim.new(0, 10) }, pinModal)
local pinModalBar = new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Active = true }, pinModal)
new("UIGradient", { Color = ColorSequence.new(P.SideA, P.SideB) }, pinModalBar); new("UICorner", { CornerRadius = UDim.new(0, 10) }, pinModalBar)
local pinModalClose = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, Text = "X", TextColor3 = P.Text, Font = Enum.Font.GothamBold, TextSize = 14 }, pinModalBar)
local pinGrid = new("Frame", { Position = UDim2.fromOffset(10, 42), Size = UDim2.new(1, -20, 1, -50), BackgroundTransparency = 1 }, pinModal)
new("UIGridLayout", { CellSize = UDim2.fromOffset(52, 34), CellPadding = UDim2.fromOffset(8, 8) }, pinGrid)
local function refreshPinModal()
	for _, c in ipairs(pinGrid:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
	for i = 1, Config.Pins.Max do
		local f = PinStore.get(i) ~= nil
		local b = new("TextButton", { BackgroundColor3 = PinStore.activeSlot == i and P.Acc or (f and P.Red or P.Row), BackgroundTransparency = f and 0.05 or 0.5, BorderSizePixel = 0, Text = tostring(i), TextColor3 = P.Text, Font = Enum.Font.GothamBold, TextSize = 14 }, pinGrid)
		new("UICorner", { CornerRadius = UDim.new(0, 7) }, b)
		b.Activated:Connect(function()
			PinStore.activeSlot = i; modeBtn.Text = "P" .. i
			if not f then return end; pinModal.Visible = false
			if PinStore.armed then PinStore.tap(i) else local c, _, r = getParts(LocalPlayer); if c then tpChar(c, r, CFrame.new(PinStore.get(i).position)) end end
		end)
	end
end
track(pinModalClose.Activated:Connect(function() pinModal.Visible = false end)); attachDrag(pinModalBar, pinModal, function() return 270 * scale end)
track(goBtn.Activated:Connect(function() if dGo.moved then return end; pinModal.Visible = not pinModal.Visible; if pinModal.Visible then refreshPinModal() end end))

local delModal = new("Frame", { Size = UDim2.fromOffset(270, 210), BackgroundColor3 = P.Win, BackgroundTransparency = 0.03, BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 8 }, screenGui)
local delModalScale = new("UIScale", { Scale = scale }, delModal); new("UIStroke", { Color = P.Red, Thickness = 1.4 }, delModal); new("UICorner", { CornerRadius = UDim.new(0, 10) }, delModal)
local delBar = new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = P.Red, BorderSizePixel = 0, Active = true }, delModal); new("UICorner", { CornerRadius = UDim.new(0, 10) }, delBar)
local delClose = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, Text = "X", TextColor3 = P.Text, Font = Enum.Font.GothamBold, TextSize = 14 }, delBar)
local delGrid = new("Frame", { Position = UDim2.fromOffset(10, 38), Size = UDim2.new(1, -20, 1, -48), BackgroundTransparency = 1 }, delModal)
new("UIGridLayout", { CellSize = UDim2.fromOffset(52, 34), CellPadding = UDim2.fromOffset(8, 8) }, delGrid)
local delCountLbl
local function refreshDelModal()
	for _, c in ipairs(delGrid:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
	for i = 1, Config.Pins.Max do
		local f = PinStore.get(i) ~= nil
		local b = new("TextButton", { BackgroundColor3 = f and P.R or P.Row, BackgroundTransparency = f and 0.1 or 0.55, BorderSizePixel = 0, Text = f and (i .. " ×") or tostring(i), TextColor3 = P.Text, Font = Enum.Font.GothamBold, TextSize = 13 }, delGrid)
		new("UICorner", { CornerRadius = UDim.new(0, 7) }, b)
		b.Activated:Connect(function() if f then PinStore.remove(i); refreshDelModal() end end)
	end
end
track(delClose.Activated:Connect(function() delModal.Visible = false end)); attachDrag(delBar, delModal, function() return 270 * scale end)
PinStore.onChange = function() if delCountLbl then delCountLbl.Text = PinStore.count() .. "/" .. Config.Pins.Max end; if pinModal.Visible then refreshPinModal() end; if delModal.Visible then refreshDelModal() end end

local AutoMove = { slots = {}, rec = false, pause = false, play = nil, conn = nil, slot = makeSlot(), buf = {}, startCF = nil, el = 0, last = -math.huge, sync = nil }
local recBar = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(148, 44), BackgroundColor3 = P.Win, BackgroundTransparency = 0.25, BorderSizePixel = 0, Active = true, Visible = false, ZIndex = 9 }, screenGui)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, recBar); attachDrag(recBar, recBar, function() return 148 end)
local bG = new("TextButton", { Position = UDim2.fromOffset(12, 6), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = P.G, BorderSizePixel = 0, Text = "" }, recBar)
local bY = new("TextButton", { Position = UDim2.fromOffset(58, 6), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = P.Y, BorderSizePixel = 0, Text = "" }, recBar)
local bR = new("TextButton", { Position = UDim2.fromOffset(104, 6), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = P.R, BorderSizePixel = 0, Text = "" }, recBar)
for _, b in ipairs({ bG, bY, bR }) do new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, b); attachPress(b) end
track(bG.Activated:Connect(function()
	if AutoMove.rec then AutoMove.pause = false; return end
	if not firstFree(AutoMove.slots, Config.AutoMove.Max) then notify("Auto Move", "Slot penuh"); return end
	local _, _, r = getParts(LocalPlayer)
	AutoMove.rec, AutoMove.pause, AutoMove.buf, AutoMove.startCF, AutoMove.el, AutoMove.last = true, false, {}, r and r.CFrame, 0, -math.huge
	if AutoMove.conn then AutoMove.conn:Disconnect() end
	AutoMove.conn = RunService.Heartbeat:Connect(function(dt)
		if not AutoMove.rec or AutoMove.pause then return end
		AutoMove.el += dt; if AutoMove.el - AutoMove.last < Config.AutoMove.Sample then return end; AutoMove.last = AutoMove.el
		local c, h, root = getParts(LocalPlayer); if not c then return end
		AutoMove.startCF = AutoMove.startCF or root.CFrame
		AutoMove.buf[#AutoMove.buf + 1] = { cf = root.CFrame, jump = h.Jump, t = AutoMove.el }
	end)
end))
track(bY.Activated:Connect(function() if AutoMove.rec then AutoMove.pause = not AutoMove.pause end end))
track(bR.Activated:Connect(function()
	if AutoMove.conn then AutoMove.conn:Disconnect(); AutoMove.conn = nil end
	if AutoMove.rec and #AutoMove.buf > 0 then
		local s = firstFree(AutoMove.slots, Config.AutoMove.Max)
		if s then AutoMove.slots[s] = { frames = AutoMove.buf, startCF = AutoMove.startCF or AutoMove.buf[1].cf }; notify("Auto Move", "Simpan slot " .. s) end
	end
	AutoMove.rec, AutoMove.pause, AutoMove.buf, recBar.Visible = false, false, {}, false
	if AutoMove.sync then AutoMove.sync() end
end))
local function playSlot(i)
	if AutoMove.play == i then AutoMove.play = nil; AutoMove.slot.stop(); if AutoMove.sync then AutoMove.sync() end; return end
	local d = AutoMove.slots[i]; if not d then return end
	AutoMove.play = i; AutoMove.slot.stop(); local a = Session.new(); AutoMove.slot.session = a; if AutoMove.sync then AutoMove.sync() end
	task.spawn(function()
		while not a.cancelled do
			local t0 = os.clock()
			for _, f in ipairs(d.frames) do
				if a.cancelled then return end
				while os.clock() - t0 < f.t do if a.cancelled then return end; RunService.Heartbeat:Wait() end
				local c, h, r = getParts(LocalPlayer)
				if c and r then
					local off = f.cf.Position - d.startCF.Position
					local _, ry, rz = f.cf:ToEulerAnglesYXZ()
					tpChar(c, r, CFrame.new(d.startCF.Position + off) * CFrame.fromEulerAnglesYXZ(0, ry, rz))
					if f.jump then h.Jump = true end
				end
			end
		end
	end)
end

Manager.register({ id = "shortcut_pins", category = "gear", group = "sp", name = "buat tombol pintasan pin di layar", keywords = "pintasan pin",
	start = function() plusBtn.Visible, goBtn.Visible, modeBtn.Visible = true, true, true end,
	stop = function() plusBtn.Visible, goBtn.Visible, modeBtn.Visible, pinModal.Visible = false, false, false, false end })
Manager.register({ id = "auto_move", category = "gear", group = "am", name = "auto move", keywords = "auto move", customWidget = "automove", start = function() end, stop = function() AutoMove.play = nil; AutoMove.slot.stop() end })
Manager.register({ id = "hapus_pin", category = "gear", group = "hp", name = "hapus pin", keywords = "hapus pin", customWidget = "delpin", start = function() end, stop = function() end })

-- UI rows & tabs
local rows, tabBtns = {}, {}
local function refreshView()
	local q = trim(View.query); local searching = q ~= ""; local shown = 0
	for _, r in ipairs(rows) do local v = searching and (r.hay and matches(q, r.hay)) or (r.cat == View.tab); r.f.Visible = v; if v then shown += 1 end end
	customSpeedHeader.Visible = not searching and View.tab == "gear"
	home.Visible = not searching and View.tab == "home"; updateHint()
	list.Visible = not home.Visible; emptyLabel.Visible = not home.Visible and shown == 0
	if emptyLabel.Visible then emptyLabel.Text = searching and ('No feature matches "' .. q .. '"') or "No features in this tab yet" end
	local idx = not searching and tabIdx[View.tab]
	if idx then tween(tabHi, Config.Anim.Slide, { Position = UDim2.new(0.5, 0, 0, tabY[idx]), BackgroundTransparency = 0.35 }, Enum.EasingStyle.Back) else tween(tabHi, Config.Anim.Fast, { BackgroundTransparency = 1 }) end
	for id, b in pairs(tabBtns) do tween(b, Config.Anim.Fast, { TextTransparency = (idx and id == View.tab) and 0 or 0.4 }) end
end
for i, t in ipairs(Tabs) do
	local b = new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, tabY[i]), Size = UDim2.fromOffset(Config.Window.Tab, Config.Window.Tab), BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = t.icon, TextSize = 22, TextColor3 = P.Text, TextTransparency = 0.4, ZIndex = 2 }, sidebar)
	attachPress(b); tabBtns[t.id] = b
	track(b.Activated:Connect(function() View.tab, View.query, searchBox.Text = t.id, "", ""; searchBox:ReleaseFocus(); refreshView() end))
end

local KNOB_OFF, KNOB_ON = UDim2.new(1, -41, 0.5, 0), UDim2.new(1, -15, 0.5, 0)
for ord, f in ipairs(Manager.features) do
	if f.sectionHeader then
		rows[#rows + 1] = { f = new("TextLabel", { LayoutOrder = ord * 10 - 1, Size = UDim2.new(1, -6, 0, 20), BackgroundTransparency = 1, Text = f.sectionHeader, TextColor3 = P.AccL, Font = Enum.Font.GothamBlack, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Visible = false, ZIndex = 2 }, list), cat = f.category, hay = f.sectionHeader .. " " .. f.name }
	end
	if f.customWidget == "switch" then
		local blk = new("Frame", { LayoutOrder = ord * 10, Size = UDim2.new(1, -6, 0, 56), BackgroundTransparency = 1, Visible = false, ZIndex = 2 }, list)
		new("TextLabel", { Size = UDim2.new(0.32, 0, 0, 24), BackgroundTransparency = 1, Text = f.name, TextColor3 = P.Text, Font = Enum.Font.GothamMedium, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left }, blk)
		switchRefs.lbl = new("TextLabel", { Position = UDim2.new(0.33, 0, 0, 0), Size = UDim2.new(0.27, 0, 0, 24), BackgroundTransparency = 1, Text = "pilih item mu (0/6)", TextColor3 = P.Hint, Font = Enum.Font.GothamMedium, TextSize = 11, TextTruncate = Enum.TextTruncate.AtEnd }, blk)
		local va = new("TextButton", { Position = UDim2.new(0.61, 0, 0, 1), Size = UDim2.new(0.39, 0, 0, 22), BackgroundColor3 = P.Acc, BorderSizePixel = 0, Text = "view all your item*", TextColor3 = P.Text, Font = Enum.Font.GothamBold, TextSize = 11 }, blk); new("UICorner", { CornerRadius = UDim.new(0, 6) }, va); track(va.Activated:Connect(toggleItems))
		switchRefs.go = new("TextButton", { Position = UDim2.new(0.34, 0, 0, 28), Size = UDim2.fromOffset(44, 24), BackgroundColor3 = P.Go, BorderSizePixel = 0, Text = "GO", TextColor3 = P.Text, Font = Enum.Font.GothamBold, TextSize = 11 }, blk); new("UICorner", { CornerRadius = UDim.new(0, 12) }, switchRefs.go)
		switchRefs.edit = new("TextButton", { Position = UDim2.new(0.34, 52, 0, 28), Size = UDim2.fromOffset(44, 24), BackgroundColor3 = P.Edit, BorderSizePixel = 0, Text = "edit", TextColor3 = P.Text, Font = Enum.Font.GothamBold, TextSize = 11 }, blk); new("UICorner", { CornerRadius = UDim.new(0, 12) }, switchRefs.edit)
		switchRefs.stop = new("TextButton", { Position = UDim2.new(0.34, 104, 0, 28), Size = UDim2.fromOffset(50, 24), BackgroundColor3 = P.Stop, BorderSizePixel = 0, Text = "STOP", TextColor3 = P.Text, Font = Enum.Font.GothamBold, TextSize = 11 }, blk); new("UICorner", { CornerRadius = UDim.new(0, 12) }, switchRefs.stop)
		track(switchRefs.go.Activated:Connect(function() f.enabled = true; startSwitch() end))
		track(switchRefs.edit.Activated:Connect(function() ItemState.paused = not ItemState.paused; syncSwitch(); if ItemState.paused and not itemFloating.Visible then toggleItems() end end))
		track(switchRefs.stop.Activated:Connect(function() f.enabled = false; f.stop() end))
		f.ui = { setOn = function(on) if not on then ItemState.running, ItemState.paused = false, false; syncSwitch() end end }
		rows[#rows + 1] = { f = blk, cat = f.category, hay = f.name .. " " .. f.keywords }
	elseif f.customWidget == "automove" then
		local blk = new("Frame", { LayoutOrder = ord * 10, Size = UDim2.new(1, -6, 0, 96), BackgroundTransparency = 1, Visible = false, ZIndex = 2 }, list)
		new("TextLabel", { Size = UDim2.new(0.38, 0, 0, 20), BackgroundTransparency = 1, Text = "auto move", TextColor3 = P.Text, Font = Enum.Font.GothamMedium, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left }, blk)
		local box = new("Frame", { Position = UDim2.fromOffset(0, 22), Size = UDim2.new(0.56, 0, 0, 66), BackgroundColor3 = P.PinBox, BackgroundTransparency = 0.25, BorderSizePixel = 0 }, blk); new("UICorner", { CornerRadius = UDim.new(0, 8) }, box)
		local btns, strs, dels = {}, {}, {}
		for i = 1, Config.AutoMove.Max do
			local b = new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new((i - 0.5) / Config.AutoMove.Max, 0, 0.5, 0), Size = UDim2.fromOffset(50, 50), BackgroundColor3 = P.Y, BackgroundTransparency = 0.85, BorderSizePixel = 0, Text = tostring(i), TextColor3 = P.Win, Font = Enum.Font.GothamBlack, TextSize = 18 }, box); new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, b)
			strs[i] = new("UIStroke", { Color = P.G, Thickness = 3, Transparency = 1 }, b); btns[i] = b; track(b.Activated:Connect(function() playSlot(i) end))
			local d = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 2, 0, -2), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = P.R, BorderSizePixel = 0, Text = "×", TextColor3 = P.Text, Font = Enum.Font.GothamBlack, TextSize = 12, Visible = false }, b); new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, d); dels[i] = d
			track(d.Activated:Connect(function() if AutoMove.play == i then AutoMove.play = nil; AutoMove.slot.stop() end; AutoMove.slots[i] = nil; AutoMove.sync() end))
		end
		AutoMove.sync = function() for i = 1, Config.AutoMove.Max do local ok = AutoMove.slots[i] ~= nil; btns[i].BackgroundTransparency = ok and 0.05 or 0.82; strs[i].Transparency = AutoMove.play == i and 0 or 1; dels[i].Visible = ok end end
		local sb = new("TextButton", { Position = UDim2.new(0.59, 0, 0, 44), Size = UDim2.fromOffset(36, 36), BackgroundColor3 = P.G, BorderSizePixel = 0, Text = "●", TextColor3 = P.Win, Font = Enum.Font.GothamBlack, TextSize = 18 }, blk); new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, sb); track(sb.Activated:Connect(function() recBar.Visible = not recBar.Visible end))
		rows[#rows + 1] = { f = blk, cat = f.category, hay = f.name .. " " .. f.keywords }
	elseif f.customWidget == "delpin" then
		local blk = new("Frame", { LayoutOrder = ord * 10, Size = UDim2.new(1, -6, 0, Config.Window.RowH + 4), BackgroundTransparency = 1, Visible = false, ZIndex = 2 }, list)
		new("TextLabel", { Size = UDim2.fromOffset(82, Config.Window.RowH + 4), BackgroundTransparency = 1, Text = "hapus pin", TextColor3 = P.Text, Font = Enum.Font.GothamMedium, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left }, blk)
		delCountLbl = new("TextButton", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 88, 0.5, 0), Size = UDim2.fromOffset(64, 24), BackgroundColor3 = P.Acc, BorderSizePixel = 0, Text = "0/" .. Config.Pins.Max, TextColor3 = P.Text, Font = Enum.Font.GothamBold, TextSize = 13 }, blk); new("UICorner", { CornerRadius = UDim.new(0, 6) }, delCountLbl)
		track(delCountLbl.Activated:Connect(function() delModal.Visible = not delModal.Visible; if delModal.Visible then refreshDelModal() end end))
		rows[#rows + 1] = { f = blk, cat = f.category, hay = f.name .. " " .. f.keywords }
	else
		local isAct = f.actionLabel ~= nil
		local fr = new("Frame", { LayoutOrder = ord * 10, Size = UDim2.new(1, -6, 0, Config.Window.RowH), BackgroundTransparency = 1, Visible = false, ZIndex = 2 }, list)
		new("TextLabel", { Size = UDim2.new(1, -(60 + (f.input and 74 or 0)), 1, 0), BackgroundTransparency = 1, Text = f.name, TextColor3 = P.Text, Font = Enum.Font.GothamMedium, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, fr)
		local tg = new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -28, 0.5, 0), Size = UDim2.fromOffset(52, 24), BackgroundColor3 = isAct and P.Acc or P.Off, BorderSizePixel = 0, AutoButtonColor = false, Text = isAct and f.actionLabel or "OFF", TextColor3 = P.Text, Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = isAct and Enum.TextXAlignment.Center or Enum.TextXAlignment.Right }, fr)
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, tg); new("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) }, tg)
		if isAct then
			attachPress(tg); f.ui = { setOn = function(on) if on then tween(tg, Config.Anim.Press, { BackgroundColor3 = P.AccL }, nil, function() tween(tg, Config.Anim.Slide, { BackgroundColor3 = P.Acc }) end) end end }
		else
			local kb = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = KNOB_OFF, Size = UDim2.fromOffset(18, 18), BackgroundColor3 = P.Knob, BorderSizePixel = 0, ZIndex = 3 }, fr); new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, kb)
			f.ui = { setOn = function(on) tg.Text = on and "ON" or "OFF"; tg.TextXAlignment = on and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right; tween(tg, Config.Anim.Fast, { BackgroundColor3 = on and P.Acc or P.Off }); tween(kb, Config.Anim.Fast, { Position = on and KNOB_ON or KNOB_OFF }, Enum.EasingStyle.Back) end }
		end
		track(tg.Activated:Connect(function() Manager.set(f.id, not f.enabled) end))
		if f.input then
			local bx = new("TextBox", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -62, 0.5, 0), Size = UDim2.fromOffset(64, 22), BackgroundColor3 = P.InBg, BorderSizePixel = 0, ClearTextOnFocus = false, PlaceholderText = f.input.placeholder, PlaceholderColor3 = P.InPh, TextColor3 = P.InTx, Font = Enum.Font.GothamMedium, TextSize = 13 }, fr); new("UICorner", { CornerRadius = UDim.new(0, 6) }, bx)
			f.input.read = function() return bx.Text end; track(bx.FocusLost:Connect(function() bx.Text = f.input.commit(bx.Text) end))
		end
		rows[#rows + 1] = { f = fr, cat = f.category, hay = f.name .. " " .. f.keywords }
	end
end
rows[#rows + 1] = { f = pinBox, cat = "pin" }
syncSwitch()
track(searchBox:GetPropertyChangedSignal("Text"):Connect(function() View.query = searchBox.Text; refreshView() end))

-- bubble & layout
local bubble = new("TextButton", { Position = UDim2.fromOffset(Config.Bubble.X, Config.Bubble.Y), Size = UDim2.fromOffset(Config.Bubble.Size, Config.Bubble.Size), BackgroundColor3 = P.Bubble, BackgroundTransparency = 0.39, BorderSizePixel = 0, AutoButtonColor = false, Text = "", ZIndex = 6 }, screenGui)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, bubble)
local bDrag = attachDrag(bubble, bubble, function() return Config.Bubble.Size end)
local shown, rest = true
track(bubble.Activated:Connect(function()
	if bDrag.moved then return end
	shown = not shown
	if shown then window.Visible = true; tween(window, Config.Anim.Slide, { Position = rest }, Enum.EasingStyle.Back)
	else rest = window.Position; tween(window, Config.Anim.Fast, { Position = rest + UDim2.fromOffset(0, 14) }, nil, function() window.Visible = false; window.Position = rest end) end
end))

attachDrag(grip, window, function() return Config.Window.W * scale end)
attachDrag(sidebar, window, function() return Config.Window.W * scale end)
attachDrag(pickerTitleBar, picker, function() return Config.Picker.W * scale end)
attachDrag(itemTitleBar, itemFloating, function() return Config.ItemPicker.W * scale end)

local function applyLayout()
	local vp = vpSize()
	scale = math.clamp(math.min(vp.X * 0.94 / Config.Window.W, vp.Y * 0.9 / Config.Window.H, Config.Window.MaxS), Config.Window.MinS, Config.Window.MaxS)
	for _, sc in ipairs({ winScale, pickerScale, itemScale, pinModalScale, delModalScale }) do sc.Scale = scale end
	for _, pair in ipairs({ { window, Config.Window.W * scale }, { picker, Config.Picker.W * scale }, { itemFloating, Config.ItemPicker.W * scale }, { pinModal, 270 * scale }, { delModal, 270 * scale }, { bubble, Config.Bubble.Size }, { plusBtn, Config.ShortcutPins.Size }, { goBtn, Config.ShortcutPins.Size }, { modeBtn, Config.ShortcutPins.Size } }) do reclamp(pair[1], pair[2]) end
	relayoutFloat()
end
local function bindCam()
	if vpConn then vpConn:Disconnect() end
	local c = workspace.CurrentCamera; if c then vpConn = c:GetPropertyChangedSignal("ViewportSize"):Connect(applyLayout) end
	applyLayout()
end
center(window, Config.Window.W * scale, Config.Window.H * scale); center(picker, Config.Picker.W * scale, Config.Picker.H * scale); center(itemFloating, Config.ItemPicker.W * scale, Config.ItemPicker.H * scale); center(pinModal, 270 * scale, 238 * scale); center(delModal, 270 * scale, 210 * scale)
track(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCam)); bindCam(); PinStore.refreshUi(); refreshView()

local Burza = {
	Version = Config.Version, _loaded = true,
	setEnabled = function(id, on) Manager.set(id, not not on) end,
	setCustomSpeed = function(v) local c = parseNum(tostring(v), Config.Move.SpeedMin, Config.Move.SpeedMax); if not c then return false end; customSpeed = c; return true end,
	getCustomSpeed = function() return customSpeed end,
	destroy = function()
		clearFloats(); Manager.stopAll(); SpeedControl.releaseAll(); Picker.close(); PinStore.clear()
		for _, c in ipairs(conns) do c:Disconnect() end; if vpConn then vpConn:Disconnect() end
		screenGui:Destroy(); if reg[Config.SingletonKey] == Burza then reg[Config.SingletonKey] = nil end
	end,
}
reg[Config.SingletonKey] = Burza
return Burza

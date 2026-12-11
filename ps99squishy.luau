-- OsamaHub PS99 | Squishy Trading event | own UI
-- STATE shim: live-reload provides STATE; a plain loadstring/execute does not, so build an equivalent
local STATE = STATE
if type(STATE) ~= "table" then
	local prev = getgenv().__OsamaHubPS99State
	if prev and prev.cleanup then
		pcall(prev.cleanup)
	end
	local conns, cleanups = {}, {}
	STATE = {
		connect = function(signal, fn)
			local c = signal:Connect(fn)
			conns[#conns + 1] = c
			return c
		end,
		onCleanup = function(fn)
			cleanups[#cleanups + 1] = fn
		end,
		alive = function()
			return true
		end,
		cleanup = function()
			for _, c in ipairs(conns) do
				pcall(function()
					c:Disconnect()
				end)
			end
			for _, f in ipairs(cleanups) do
				pcall(f)
			end
			conns, cleanups = {}, {}
		end,
	}
	getgenv().__OsamaHubPS99State = STATE
end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")
local VIM = game:GetService("VirtualInputManager")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer

do
	local old = getgenv().OsamaHubPS99
	if old and old.cfg then
		for k, v in pairs(old.cfg) do
			if v == true then
				old.cfg[k] = false
			end
		end
	end
	local prev = gethui():FindFirstChild("OsamaHubUI_PS99")
	if prev then
		prev:Destroy()
	end
end

------------------------------------------------------------------ icons (generated with Higgsfield, cached in workspace/OsamaHub)
local BASE = "https://d8j0ntlcm91z4.cloudfront.net/user_3DDOTMOE15NMrSVAaizVqlDXljP/"
local ICON_URL = {
	home = BASE .. "hf_20261207_111851_46b902cf-81d4-4c2d-90dc-bb693a663486.png",
	box = BASE .. "hf_20261207_111852_cb2434b8-8c25-4d2e-9801-d29608a7b7fc.png",
	shop = BASE .. "hf_20261207_111854_ae44c7f7-7504-4385-974b-a3e54105874e.png",
	farm = BASE .. "hf_20261207_111855_c2f97d8c-99d3-4956-b926-f9c8a83638ef.png",
	gear = BASE .. "hf_20261207_111856_01275b73-1d40-46dd-b7a7-d523081d6eab.png",
	chat = BASE .. "hf_20261207_111857_fafb8f8d-f645-456f-a8a9-97b947df8452.png",
	logo = BASE .. "hf_20261207_111858_323b1e05-8094-45cb-8411-44d4afc0bf5c.png",
}
local function loadIcon(kind, onReady)
	task.spawn(function()
		pcall(function()
			pcall(makefolder, "OsamaHub")
			local path = "OsamaHub/icon_v4_" .. kind .. ".png"
			local have = false
			pcall(function()
				have = isfile(path)
			end)
			if not have then
				writefile(path, game:HttpGet(ICON_URL[kind]))
			end
			onReady(getcustomasset(path))
		end)
	end)
end

------------------------------------------------------------------ UI library (macOS glass style, v2)
local C = {
	bg0 = Color3.fromRGB(22, 38, 92),
	bg1 = Color3.fromRGB(7, 12, 32),
	side = Color3.fromRGB(8, 14, 36),
	card = Color3.fromRGB(14, 27, 66),
	card2 = Color3.fromRGB(26, 46, 104),
	accent = Color3.fromRGB(46, 120, 255),
	accent2 = Color3.fromRGB(110, 196, 255),
	text = Color3.fromRGB(245, 248, 255),
	muted = Color3.fromRGB(140, 160, 208),
	line = Color3.fromRGB(70, 96, 170),
	off = Color3.fromRGB(70, 82, 128),
	red = Color3.fromRGB(255, 95, 87),
	yellow = Color3.fromRGB(254, 188, 46),
	green = Color3.fromRGB(40, 200, 64),
}
local WHITE = Color3.new(1, 1, 1)
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local GuiService = game:GetService("GuiService")

local function tw(o, t, p, style, dir)
	local tween = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), p)
	tween:Play()
	return tween
end
local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end
local function corner(o, r)
	return make("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end
local function stroke(o, col, th, tr)
	return make("UIStroke", { Color = col, Thickness = th or 1, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
local function grad(o, a, b, rot)
	return make("UIGradient", { Color = ColorSequence.new(a, b), Rotation = rot or 90 }, o)
end
local function text(parent, props)
	local p = { BackgroundTransparency = 1, TextColor3 = C.text, Font = Enum.Font.GothamMedium, TextSize = 14, TextXAlignment = LEFT, Text = "" }
	for k, v in pairs(props) do
		p[k] = v
	end
	return make("TextLabel", p, parent)
end
local function safe(cb, ...)
	if cb then
		local ok, e = pcall(cb, ...)
		if not ok then
			warn("[OsamaHubUI] callback error: " .. tostring(e))
		end
	end
end

local Tab = {}
Tab.__index = Tab

function Tab:_order()
	self._n += 1
	return self._n
end

function Tab:Section(name)
	local l = text(self.page, {
		Size = UDim2.new(1, 0, 0, 28),
		Text = string.upper(name),
		TextSize = 11,
		Font = Enum.Font.GothamBold,
		TextColor3 = C.muted,
		LayoutOrder = self:_order(),
	})
	make("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 10) }, l)
end

function Tab:_row(h)
	local r = make("Frame", {
		Size = UDim2.new(1, 0, 0, h),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.93,
		BorderSizePixel = 0,
		LayoutOrder = self:_order(),
	}, self.page)
	corner(r, 14)
	stroke(r, WHITE, 1, 0.9)
	r.MouseEnter:Connect(function()
		tw(r, 0.2, { BackgroundTransparency = 0.89 })
	end)
	r.MouseLeave:Connect(function()
		tw(r, 0.2, { BackgroundTransparency = 0.93 })
	end)
	return r
end

local function rowTitle(r, o, rightPad)
	rightPad = rightPad or 90
	if o.description then
		text(r, { Position = UDim2.fromOffset(18, 10), Size = UDim2.new(1, -18 - rightPad, 0, 22), Text = o.name, TextSize = 15, Font = Enum.Font.GothamSemibold })
		text(r, {
			Position = UDim2.fromOffset(18, 32),
			Size = UDim2.new(1, -18 - rightPad, 0, 30),
			Text = o.description,
			TextSize = 12,
			Font = Enum.Font.Gotham,
			TextColor3 = C.muted,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
	else
		text(r, { Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -18 - rightPad, 1, 0), Text = o.name, TextSize = 15, Font = Enum.Font.GothamSemibold, TextTruncate = Enum.TextTruncate.AtEnd })
	end
end

function Tab:Toggle(o)
	local r = self:_row(o.description and 70 or 54)
	rowTitle(r, o, 90)
	local pill = make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -18, 0.5, 0),
		Size = UDim2.fromOffset(50, 28),
		BackgroundColor3 = C.off,
		BorderSizePixel = 0,
	}, r)
	corner(pill, 14)
	local pg = grad(pill, C.accent2, C.accent, 90)
	pg.Enabled = false
	local glow = stroke(pill, C.accent2, 1.5, 1)
	local knob = make("Frame", { Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, pill)
	corner(knob, 11)
	local state = false
	local h = {}
	function h:Set(v, silent)
		state = v and true or false
		pg.Enabled = state
		tw(pill, 0.28, { BackgroundColor3 = state and WHITE or C.off })
		tw(glow, 0.28, { Transparency = state and 0.55 or 1 })
		tw(knob, 0.32, { Position = state and UDim2.fromOffset(25, 3) or UDim2.fromOffset(3, 3) }, Enum.EasingStyle.Back)
		if not silent then
			safe(o.callback, state)
		end
	end
	function h:Get()
		return state
	end
	local b = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, r)
	b.MouseButton1Click:Connect(function()
		h:Set(not state)
	end)
	b.MouseButton1Down:Connect(function()
		tw(knob, 0.12, { Size = UDim2.fromOffset(26, 22) })
	end)
	b.MouseButton1Up:Connect(function()
		tw(knob, 0.12, { Size = UDim2.fromOffset(22, 22) })
	end)
	if o.value then
		h:Set(true, true)
	end
	return h
end

function Tab:Slider(o)
	local r = self:_row(56)
	text(r, { Position = UDim2.fromOffset(18, 0), Size = UDim2.new(0.3, 0, 1, 0), Text = o.name, TextSize = 15, Font = Enum.Font.GothamSemibold, TextTruncate = Enum.TextTruncate.AtEnd })
	local valLbl = text(r, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, 0), Size = UDim2.fromOffset(84, 20), TextXAlignment = RIGHT, TextSize = 14, Font = Enum.Font.GothamMedium, TextColor3 = C.muted })
	local track = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0.34, 0, 0.5, 0),
		Size = UDim2.new(0.66, -118, 0, 6),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
	}, r)
	corner(track, 3)
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, track)
	corner(fill, 3)
	grad(fill, C.accent2, C.accent, 0)
	local knob = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, track)
	corner(knob, 10)
	local ks = stroke(knob, C.accent2, 2, 0.25)
	local lo, hi, step = o.min, o.max, o.step or 1
	local cur = math.clamp(o.value or lo, lo, hi)
	local function show()
		local f = hi > lo and (cur - lo) / (hi - lo) or 0
		fill.Size = UDim2.fromScale(f, 1)
		knob.Position = UDim2.fromScale(f, 0.5)
		valLbl.Text = o.format and o.format(cur) or (tostring(cur) .. (o.suffix or ""))
	end
	local h = {}
	function h:Set(v, silent)
		v = math.clamp(math.floor((v - lo) / step + 0.5) * step + lo, lo, hi)
		v = math.floor(v * 1000 + 0.5) / 1000
		if v == cur and not silent then
			return
		end
		cur = v
		show()
		if not silent then
			safe(o.callback, cur)
		end
	end
	function h:Get()
		return cur
	end
	local hit = make("TextButton", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0.34, -10, 0.5, 0),
		Size = UDim2.new(0.66, -98, 0, 34),
		BackgroundTransparency = 1,
		Text = "",
	}, r)
	local dragging = false
	local function fromX(x)
		local f = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		h:Set(lo + f * (hi - lo))
	end
	hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			tw(knob, 0.15, { Size = UDim2.fromOffset(24, 24) }, Enum.EasingStyle.Back)
			tw(ks, 0.15, { Transparency = 0 })
			fromX(i.Position.X)
		end
	end)
	STATE.connect(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			fromX(i.Position.X)
		end
	end)
	STATE.connect(UIS.InputEnded, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			tw(knob, 0.18, { Size = UDim2.fromOffset(20, 20) })
			tw(ks, 0.18, { Transparency = 0.25 })
		end
	end)
	show()
	return h
end

local function glassButton(parent, props)
	local b = make("TextButton", {
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size,
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.88,
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
	}, parent)
	corner(b, 12)
	stroke(b, WHITE, 1, 0.88)
	b.MouseEnter:Connect(function()
		tw(b, 0.15, { BackgroundTransparency = 0.8 })
	end)
	b.MouseLeave:Connect(function()
		tw(b, 0.15, { BackgroundTransparency = 0.88 })
	end)
	return b
end

function Tab:Dropdown(o)
	local r = self:_row(54)
	text(r, { Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -230, 1, 0), Text = o.name, TextSize = 15, Font = Enum.Font.GothamSemibold })
	local btn = glassButton(r, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, 0), Size = UDim2.fromOffset(180, 34) })
	local cur = o.value or o.options[1]
	local val = text(btn, { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -40, 1, 0), Text = cur, TextSize = 13 })
	local chev = text(btn, { Position = UDim2.new(1, -26, 0, 0), Size = UDim2.fromOffset(14, 34), Text = "v", TextSize = 11, TextColor3 = C.muted, Font = Enum.Font.GothamBold })
	local h = {}
	function h:Set(v, silent)
		cur = v
		val.Text = v
		if not silent then
			safe(o.callback, v)
		end
	end
	function h:Get()
		return cur
	end
	local blocker, popup
	local function close()
		if blocker then
			blocker:Destroy()
			blocker = nil
		end
		if popup then
			popup:Destroy()
			popup = nil
		end
		chev.Text = "v"
	end
	btn.MouseButton1Click:Connect(function()
		if popup then
			close()
			return
		end
		local gui = self.win.gui
		chev.Text = "^"
		blocker = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 50 }, gui)
		blocker.MouseButton1Click:Connect(close)
		local h2 = math.min(#o.options, 6) * 34 + 12
		local px, py = btn.AbsolutePosition.X - gui.AbsolutePosition.X, btn.AbsolutePosition.Y - gui.AbsolutePosition.Y + 40
		popup = make("Frame", {
			Position = UDim2.fromOffset(px, py - 8),
			Size = UDim2.fromOffset(180, h2),
			BackgroundColor3 = C.card2,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 51,
		}, gui)
		corner(popup, 14)
		stroke(popup, WHITE, 1, 0.8)
		tw(popup, 0.2, { Position = UDim2.fromOffset(px, py), BackgroundTransparency = 0.02 })
		local list = make("ScrollingFrame", {
			Size = UDim2.new(1, -12, 1, -12),
			Position = UDim2.fromOffset(6, 6),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 2,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ZIndex = 52,
		}, popup)
		make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, list)
		for i, opt in ipairs(o.options) do
			local it = make("TextButton", {
				Size = UDim2.new(1, 0, 0, 34),
				BackgroundColor3 = C.accent,
				BackgroundTransparency = 1,
				Text = "  " .. opt,
				TextXAlignment = LEFT,
				TextSize = 13,
				Font = Enum.Font.GothamMedium,
				TextColor3 = opt == cur and C.accent2 or C.text,
				AutoButtonColor = false,
				LayoutOrder = i,
				ZIndex = 53,
			}, list)
			corner(it, 9)
			it.MouseEnter:Connect(function()
				tw(it, 0.12, { BackgroundTransparency = 0.75 })
			end)
			it.MouseLeave:Connect(function()
				tw(it, 0.12, { BackgroundTransparency = 1 })
			end)
			it.MouseButton1Click:Connect(function()
				h:Set(opt)
				close()
			end)
		end
	end)
	return h
end

function Tab:Buttons(list)
	local n = #list
	local row = make("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, LayoutOrder = self:_order() }, self.page)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	for i, b in ipairs(list) do
		local btn = make("TextButton", {
			Size = UDim2.new(1 / n, -(10 * (n - 1)) / n, 1, 0),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = b.primary and 0 or 0.88,
			Text = b.name,
			TextSize = 14,
			Font = Enum.Font.GothamBold,
			TextColor3 = WHITE,
			AutoButtonColor = false,
			BorderSizePixel = 0,
			LayoutOrder = i,
		}, row)
		corner(btn, 13)
		local sc = make("UIScale", { Scale = 1 }, btn)
		if b.primary then
			-- a UIGradient tints the button's own text too (white on blue = invisible), so the gradient lives on a child
			-- frame and the label is a separate TextLabel above it
			btn.BackgroundTransparency = 1
			btn.Text = ""
			local bg = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, btn)
			corner(bg, 13)
			grad(bg, C.accent2, C.accent, 90)
			text(btn, { Size = UDim2.fromScale(1, 1), Text = b.name, TextSize = 14, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2 })
		else
			stroke(btn, WHITE, 1, 0.85)
		end
		btn.MouseEnter:Connect(function()
			tw(sc, 0.15, { Scale = 1.02 })
			if not b.primary then
				tw(btn, 0.15, { BackgroundTransparency = 0.8 })
			end
		end)
		btn.MouseLeave:Connect(function()
			tw(sc, 0.15, { Scale = 1 })
			if not b.primary then
				tw(btn, 0.15, { BackgroundTransparency = 0.88 })
			end
		end)
		btn.MouseButton1Down:Connect(function()
			tw(sc, 0.1, { Scale = 0.96 })
		end)
		btn.MouseButton1Up:Connect(function()
			tw(sc, 0.2, { Scale = 1.02 }, Enum.EasingStyle.Back)
		end)
		btn.MouseButton1Click:Connect(function()
			safe(b.callback)
		end)
	end
end

function Tab:Keybind(o)
	local r = self:_row(54)
	text(r, { Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -190, 1, 0), Text = o.name, TextSize = 15, Font = Enum.Font.GothamSemibold })
	local btn = glassButton(r, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, 0), Size = UDim2.fromOffset(120, 34) })
	local st = btn:FindFirstChildOfClass("UIStroke")
	local cur = o.value or Enum.KeyCode.RightShift
	local lbl = text(btn, { Size = UDim2.fromScale(1, 1), Text = cur.Name, TextXAlignment = Enum.TextXAlignment.Center, TextSize = 13 })
	local listening = false
	btn.MouseButton1Click:Connect(function()
		listening = true
		lbl.Text = "press a key..."
		tw(st, 0.15, { Transparency = 0 })
		st.Color = C.accent2
	end)
	STATE.connect(UIS.InputBegan, function(i, gp)
		if listening then
			if i.UserInputType == Enum.UserInputType.Keyboard then
				listening = false
				if i.KeyCode ~= Enum.KeyCode.Escape then
					cur = i.KeyCode
				end
				lbl.Text = cur.Name
				st.Color = WHITE
				tw(st, 0.15, { Transparency = 0.88 })
			end
		elseif not gp and i.UserInputType == Enum.UserInputType.Keyboard and i.KeyCode == cur then
			safe(o.callback, cur)
		end
	end)
	local h = {}
	function h:Get()
		return cur
	end
	function h:Set(k)
		cur = k
		lbl.Text = k.Name
	end
	return h
end

function Tab:Info(o)
	local r = self:_row(o.height or 90)
	local lbl = text(r, {
		Position = UDim2.fromOffset(18, 10),
		Size = UDim2.new(1, -36, 1, -20),
		Text = o.text or "",
		TextSize = 12,
		TextWrapped = true,
		RichText = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Font = Enum.Font.Gotham,
		TextColor3 = C.muted,
	})
	local h = {}
	function h:Set(t)
		lbl.Text = t
	end
	return h
end

local function CreateWindow(o)
	local W = {}
	local gui = make("ScreenGui", {
		Name = o.guiName or "OsamaHubUI",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 100000,
		IgnoreGuiInset = true,
	}, gethui())
	W.screen = gui

	local holder = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(800, 480),
		BackgroundTransparency = 1,
	}, gui)
	W.gui = holder
	local scale = make("UIScale", { Scale = 0.92 }, holder)

	make("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 10),
		Size = UDim2.new(1, 70, 1, 70),
		BackgroundTransparency = 1,
		Image = "rbxassetid://6014261993",
		ImageColor3 = Color3.new(0, 0, 0),
		ImageTransparency = 0.45,
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(49, 49, 450, 450),
	}, holder)

	local main = make("CanvasGroup", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		GroupTransparency = 1,
	}, holder)
	corner(main, 24)
	-- the gradient lives on an inner frame: a UIGradient on a CanvasGroup would tint every child
	local bgFill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.03, BorderSizePixel = 0 }, main)
	grad(bgFill, C.bg0, C.bg1, 120)
	local mst = stroke(main, WHITE, 1.5, 0.35)
	make("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, C.accent2),
			ColorSequenceKeypoint.new(0.5, C.line),
			ColorSequenceKeypoint.new(1, C.accent),
		}),
		Rotation = 135,
	}, mst)

	-- sidebar
	local side = make("Frame", { Size = UDim2.new(0, 200, 1, 0), BackgroundColor3 = C.side, BackgroundTransparency = 0.35, BorderSizePixel = 0 }, main)
	make("Frame", { Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, BorderSizePixel = 0 }, side)

	local logo = make("ImageLabel", { Position = UDim2.fromOffset(16, 46), Size = UDim2.fromOffset(42, 42), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit }, side)
	loadIcon("logo", function(asset)
		logo.Image = asset
	end)
	text(side, { Position = UDim2.fromOffset(68, 50), Size = UDim2.new(1, -74, 0, 20), Text = o.title, Font = Enum.Font.GothamBold, TextSize = 17 })
	text(side, { Position = UDim2.fromOffset(68, 70), Size = UDim2.new(1, -74, 0, 16), Text = o.subtitle or "", TextSize = 11, Font = Enum.Font.Gotham, TextColor3 = C.muted, TextTruncate = Enum.TextTruncate.AtEnd })

	local tabList = make("Frame", { Position = UDim2.fromOffset(12, 108), Size = UDim2.new(1, -24, 1, -108 - 72), BackgroundTransparency = 1 }, side)
	make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, tabList)

	-- discord button
	local dc = make("TextButton", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, -14),
		Size = UDim2.new(1, -24, 0, 46),
		BackgroundColor3 = WHITE,
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
	}, side)
	corner(dc, 14)
	grad(dc, C.accent2, C.accent, 90)
	local dcs = make("UIScale", { Scale = 1 }, dc)
	local dcImg = make("ImageLabel", { Position = UDim2.fromOffset(16, 13), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit }, dc)
	loadIcon("chat", function(asset)
		dcImg.Image = asset
	end)
	text(dc, { Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -50, 1, 0), Text = "Discord", Font = Enum.Font.GothamBold, TextSize = 14 })
	dc.MouseEnter:Connect(function()
		tw(dcs, 0.15, { Scale = 1.03 })
	end)
	dc.MouseLeave:Connect(function()
		tw(dcs, 0.15, { Scale = 1 })
	end)

	-- content header
	local titleLbl = text(main, { Position = UDim2.fromOffset(228, 18), Size = UDim2.new(1, -330, 0, 34), Text = "", Font = Enum.Font.GothamBold, TextSize = 26 })
	local pages = make("Frame", { Position = UDim2.fromOffset(200, 64), Size = UDim2.new(1, -200, 1, -64), BackgroundTransparency = 1, ClipsDescendants = true }, main)

	-- drag bar (behind buttons)
	local dragBar = make("TextButton", { Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, main)
	local dragging, startMouse, startCenter = false, nil, nil
	dragBar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true
			startMouse = UIS:GetMouseLocation()
			startCenter = holder.AbsolutePosition + holder.AbsoluteSize / 2
		end
	end)
	STATE.connect(UIS.InputChanged, function(i)
		if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
			local m = UIS:GetMouseLocation()
			local c = startCenter + (m - startMouse)
			holder.Position = UDim2.fromOffset(c.X, c.Y)
		end
	end)
	STATE.connect(UIS.InputEnded, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = false
		end
	end)

	-- traffic lights
	local lights = make("Frame", { Position = UDim2.fromOffset(16, 14), Size = UDim2.fromOffset(72, 18), BackgroundTransparency = 1 }, main)
	local glyphs = {}
	local function light(x, col, glyph, cb)
		local b = make("TextButton", { Position = UDim2.fromOffset(x, 2), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = col, Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, lights)
		corner(b, 7)
		stroke(b, Color3.new(0, 0, 0), 1, 0.8)
		local g = text(b, { Size = UDim2.fromScale(1, 1), Text = glyph, TextSize = 12, Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(70, 20, 20), TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1 })
		glyphs[#glyphs + 1] = g
		b.MouseButton1Click:Connect(cb)
	end
	local zoomed = false
	light(0, C.red, "x", function()
		safe(o.onClose)
	end)
	light(22, C.yellow, "-", function()
		W:Toggle()
	end)
	light(44, C.green, "+", function()
		zoomed = not zoomed
		tw(scale, 0.35, { Scale = zoomed and 1.12 or 1 }, Enum.EasingStyle.Back)
	end)
	lights.MouseEnter:Connect(function()
		for _, g in ipairs(glyphs) do
			tw(g, 0.12, { TextTransparency = 0 })
		end
	end)
	lights.MouseLeave:Connect(function()
		for _, g in ipairs(glyphs) do
			tw(g, 0.12, { TextTransparency = 1 })
		end
	end)

	-- right header buttons
	local function headBtn(xOff, glyph, cb)
		local b = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, xOff, 0, 20), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = WHITE, BackgroundTransparency = 1, Text = glyph, TextSize = 18, Font = Enum.Font.GothamBold, TextColor3 = C.muted, AutoButtonColor = false }, main)
		corner(b, 8)
		b.MouseEnter:Connect(function()
			tw(b, 0.12, { BackgroundTransparency = 0.88, TextColor3 = C.text })
		end)
		b.MouseLeave:Connect(function()
			tw(b, 0.12, { BackgroundTransparency = 1, TextColor3 = C.muted })
		end)
		b.MouseButton1Click:Connect(cb)
	end
	headBtn(-54, "-", function()
		W:Toggle()
	end)
	headBtn(-20, "x", function()
		safe(o.onClose)
	end)

	-- tabs
	local tabs, current = {}, nil
	local function select(t)
		if current == t then
			return
		end
		for _, x in ipairs(tabs) do
			local on = x == t
			x.g.Enabled = on
			tw(x.btn, 0.25, { BackgroundTransparency = on and 0 or 1 })
			x.lbl.Font = on and Enum.Font.GothamBold or Enum.Font.GothamMedium
			tw(x.lbl, 0.25, { TextColor3 = on and WHITE or C.muted })
			x.wrap.Visible = false
		end
		current = t
		titleLbl.Text = t.name
		t.wrap.Position = UDim2.fromOffset(0, 12)
		t.wrap.GroupTransparency = 1
		t.wrap.Visible = true
		tw(t.wrap, 0.35, { Position = UDim2.fromOffset(0, 0), GroupTransparency = 0 })
	end
	function W:Tab(name, icon)
		local btn = make("TextButton", { Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = WHITE, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = #tabs + 1 }, tabList)
		corner(btn, 13)
		local g = grad(btn, C.accent2, C.accent, 90)
		g.Enabled = false
		local img = make("ImageLabel", { Position = UDim2.fromOffset(14, 11), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit }, btn)
		loadIcon(icon or "home", function(asset)
			img.Image = asset
		end)
		local lbl = text(btn, { Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -54, 1, 0), Text = name, TextSize = 14, TextColor3 = C.muted })
		local wrap = make("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, pages)
		local page = make("ScrollingFrame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = C.accent2,
			ScrollBarImageTransparency = 0.4,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
		}, wrap)
		make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10) }, page)
		make("UIPadding", { PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 22), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 22) }, page)
		local t = setmetatable({ name = name, page = page, wrap = wrap, btn = btn, g = g, lbl = lbl, _n = 0, win = W }, Tab)
		tabs[#tabs + 1] = t
		btn.MouseEnter:Connect(function()
			if current ~= t then
				tw(btn, 0.15, { BackgroundTransparency = 0.9 })
			end
		end)
		btn.MouseLeave:Connect(function()
			if current ~= t then
				tw(btn, 0.15, { BackgroundTransparency = 1 })
			end
		end)
		btn.MouseButton1Click:Connect(function()
			select(t)
		end)
		if #tabs == 1 then
			select(t)
		end
		return t
	end

	-- toasts
	local toasts = make("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -24), Size = UDim2.fromOffset(310, 500), BackgroundTransparency = 1 }, gui)
	make("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, toasts)
	function W:Toast(ttl, msg, dur)
		local wrap = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, toasts)
		local t = make("CanvasGroup", { Position = UDim2.fromOffset(330, 0), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.card2, BackgroundTransparency = 0.05, BorderSizePixel = 0 }, wrap)
		corner(t, 16)
		stroke(t, WHITE, 1, 0.8)
		make("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12) }, t)
		make("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, t)
		text(t, { Size = UDim2.new(1, 0, 0, 18), Text = tostring(ttl), TextSize = 14, Font = Enum.Font.GothamBold, LayoutOrder = 1 })
		text(t, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = tostring(msg or ""), TextWrapped = true, TextSize = 12, TextColor3 = C.muted, Font = Enum.Font.Gotham, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 2 })
		tw(t, 0.45, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back)
		task.delay(dur or 4, function()
			if t.Parent then
				tw(t, 0.3, { Position = UDim2.fromOffset(330, 0), GroupTransparency = 1 })
				task.wait(0.35)
				wrap:Destroy()
			end
		end)
	end

	-- show / hide
	local open = true
	function W:Toggle()
		open = not open
		if open then
			holder.Visible = true
			scale.Scale = zoomed and 1.06 or 0.94
			tw(scale, 0.4, { Scale = zoomed and 1.12 or 1 }, Enum.EasingStyle.Back)
			tw(main, 0.3, { GroupTransparency = 0 })
		else
			tw(scale, 0.22, { Scale = 0.94 })
			tw(main, 0.22, { GroupTransparency = 1 })
			task.delay(0.24, function()
				if not open then
					holder.Visible = false
				end
			end)
		end
	end
	function W:Destroy()
		gui:Destroy()
	end
	dc.MouseButton1Click:Connect(function()
		local ok = pcall(setclipboard, "https://" .. (o.discord or "discord.gg/bXEmKqywD2"))
		W:Toast("Discord", ok and "Invite link copied to clipboard" or "Could not copy the link", 3)
	end)
	tw(scale, 0.55, { Scale = 1 }, Enum.EasingStyle.Back)
	tw(main, 0.4, { GroupTransparency = 0 })
	return W
end

------------------------------------------------------------------ game logic (Squishy Trading = internal "MysteryStore")
local ui
local unload
if game.PlaceId ~= 8737899170 then
	warn("[OsamaHub PS99] wrong place: " .. tostring(game.PlaceId))
	return
end

local Lib = RS:WaitForChild("Library")
local MS = require(Lib.Types.MysteryStore)
local Boxes = require(Lib.Types.MysteryStore.Boxes)
local Up = require(Lib.Types.MysteryStore.Upgrades)
local Comb = require(Lib.Util.MysteryStoreCombine)
local Items = require(Lib.Items)
local Cmds = require(Lib.Client.MysteryStoreCmds)
local ClientPlot = require(Lib.Client.PlotCmds.ClientPlot)
local EU = require(Lib.Client.EventUpgradeCmds)
local Network = require(Lib.Client.Network)
local CurrencyCmds = require(Lib.Client.CurrencyCmds)
local ConsumableCmds = require(Lib.Client.ConsumableCmds)
local LootboxCmds = require(Lib.Client.LootboxCmds)
local BoostCmds = require(Lib.Client.BoostCmds)
local InstancingCmds = require(Lib.Client.InstancingCmds)

local CFG = {
	paused = false,
	stock = false, -- stand on the Stock Pad
	manageLocks = false,
	allow = { [2] = true, [3] = true, [4] = true, [5] = true }, -- box tiers allowed on the booth (tier 1 always stays on sale)
	combine = false,
	combineTo = 5, -- highest tier to produce
	reserve = 2, -- boxes kept per tier before combining
	levels = false,
	levelTo = 5,
	upgrades = false,
	upTrack = { BoothSlots = true, PadSpeed = true, BoxDrops = true, CoinYield = true, CustomerFlow = true },
	aura = false,
	auraReach = 135,
	auraRate = 8, -- breakable hits per second
	antiAfk = true,
	boostRarity = false, -- auto-use Customer Rarity Boost (lowest tier first)
	boostDrops = false, -- auto-use Box Drops Boost
	gifts = false, -- auto-open Squishy Gifts
	autoEnter = false, -- re-enter the Squishy Trading instance when outside it
}

local stats = { afkPulses = 0, enters = 0, boosts = 0, gifts = 0, combined = 0, levels = 0, upgrades = 0, hits = 0, lastLevelWhy = "-", lastCombineWhy = "-" }
local backoff = {}

local function now()
	return os.clock()
end
local function plot()
	local ok, p = pcall(ClientPlot.GetLocal, MS.PLOT_DIR)
	if ok and type(p) == "table" then
		return p
	end
	return nil
end
local function feature(n)
	local ok, f = pcall(Cmds.Feature, n)
	if ok then
		return f
	end
	return nil
end
local function coins()
	local ok, v = pcall(CurrencyCmds.Get, Up.CURRENCY)
	return (ok and tonumber(v)) or 0
end
local function myRoot()
	local ch = LP.Character
	local h = ch and ch:FindFirstChild("HumanoidRootPart")
	if h and h:IsA("BasePart") then
		return h
	end
	return nil
end
local function fmt(n)
	local units = { "", "k", "m", "b", "t" }
	local i = 1
	while n >= 1000 and i < #units do
		n /= 1000
		i += 1
	end
	return (i == 1 and ("%d"):format(n)) or ("%.1f%s"):format(n, units[i])
end

-- inventory boxes by tier index: { [idx] = { item = LootboxItem, amt = number } }
local function boxInventory()
	local out = {}
	local ok, all = pcall(function()
		return Items.Lootbox:All()
	end)
	if not ok or type(all) ~= "table" then
		return out
	end
	for _, it in pairs(all) do
		local okId, id = pcall(function()
			return it:GetId()
		end)
		local idx = okId and Boxes.Index(id) or nil
		if idx then
			local amt = it:GetAmount()
			local cur = out[idx]
			if not cur or amt > cur.amt then
				out[idx] = { item = it, amt = amt }
			end
		end
	end
	return out
end

local function padPart()
	local Base = feature("Base")
	local p = Base and Base.Plot()
	local part = p and Base.Find(p, "StockPad")
	if part and part:IsA("BasePart") then
		return part
	end
	return nil
end

local function onPad()
	local Pad = feature("Pad")
	return Pad ~= nil and Pad.OnPad() == true
end

local function boothCount()
	local p = plot()
	local b = p and p:Save(MS.VAR.Booth)
	local n = 0
	if type(b) == "table" then
		for k, v in pairs(b) do
			if MS.SlotIndex(tostring(k)) and type(v) == "table" and type(v.Id) == "string" then
				n += 1
			end
		end
	end
	return n
end
------------------------------------------------------------------ actions
local function stockStep()
	if not plot() then
		return
	end
	local part, root = padPart(), myRoot()
	if not part or not root then
		return
	end
	if not onPad() then
		root.CFrame = CFrame.new(part.Position + Vector3.new(0, 3.5, 0))
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

local function lockStep()
	local p = plot()
	if not p then
		return
	end
	local inst = (Cmds.Instance and Cmds.Instance()) or p
	local okL, locks = pcall(function()
		return inst:GetSavedValue(MS.OWN.BoxLocks)
	end)
	if not okL then
		return
	end
	for tier = MS.LOCKABLE_FROM, 5 do
		local wantLocked = not CFG.allow[tier]
		local isLocked = MS.BoxLocked(locks, tier)
		if wantLocked ~= isLocked then
			pcall(function()
				return p:Invoke(MS.NET.LockBox, tier, wantLocked)
			end)
			task.wait(0.35)
		end
	end
end

local function combineStep()
	local p = plot()
	if not p then
		return
	end
	local inv = boxInventory()
	for idx = 1, math.min(CFG.combineTo, Boxes.Count()) - 1 do
		local e = inv[idx]
		local ratio = Comb.Ratio(idx)
		if e and ratio > 0 then
			local sets = math.min(math.floor((e.amt - CFG.reserve) / ratio), Comb.MAX_SETS)
			if sets > 0 then
				local ok, a, b, c, d = pcall(function()
					return p:Invoke(MS.NET.CombineBoxes, e.item:GetUID(), sets)
				end)
				if ok and a == true then
					stats.combined += d or sets
					stats.lastCombineWhy = "ok"
				else
					stats.lastCombineWhy = tostring(ok and b or a)
				end
				task.wait(0.4)
			end
		end
	end
end

local function levelStep()
	local p = plot()
	local Lv = feature("Levels")
	if not p or not Lv then
		return
	end
	local ok, lv = pcall(Lv.Level)
	if not ok or type(lv) ~= "number" or lv >= CFG.levelTo or (backoff.level or 0) > now() then
		return
	end
	local okI, a, why = pcall(function()
		return p:Invoke(MS.NET.BuyLevel, lv + 1)
	end)
	if okI and a == true then
		stats.levels += 1
		stats.lastLevelWhy = "bought " .. (lv + 1)
	else
		stats.lastLevelWhy = tostring(okI and why or a)
		backoff.level = now() + 8
	end
end

local function upgradeStep()
	local bank = coins()
	local best, bestCost
	for _, track in ipairs(Up.TRACKS) do
		if CFG.upTrack[track] and (backoff[track] or 0) <= now() then
			local id = Up.Id(track)
			local tier = EU.GetTier(id)
			if tier < Up.TopTier(track) then
				local cost = Up.ROWS[track].Costs[tier + 1]
				if cost and bank >= cost and (not bestCost or cost < bestCost) then
					best, bestCost = track, cost
				end
			end
		end
	end
	if best then
		local ok, res = pcall(EU.Purchase, Up.Id(best))
		if ok and res then
			stats.upgrades += 1
		else
			backoff[best] = now() + 10
		end
	end
end

local breakFolder = workspace:WaitForChild("__THINGS"):WaitForChild("Breakables")
local function auraStep(maxHits)
	local root = myRoot()
	if not root or not plot() then
		return
	end
	local n = 0
	for _, m in ipairs(breakFolder:GetChildren()) do
		if m:IsA("Model") and m:GetAttribute("ParentID") == MS.PLOT_DIR then
			local uid = m:GetAttribute("BreakableUID")
			if uid ~= nil and (m:GetPivot().Position - root.Position).Magnitude <= CFG.auraReach then
				pcall(Network.UnreliableFire or Network.Fire, "Breakables_PlayerDealDamage", uid)
				stats.hits += 1
				n += 1
				if n >= maxHits then
					return
				end
			end
		end
	end
end

local BOOST_IDS = {
	rarity = { "MysteryStoreCustomerRarity1", "MysteryStoreCustomerRarity2" },
	drops = { "MysteryStoreBoxDrops1", "MysteryStoreBoxDrops2" },
}
local BOOST_NAMES = {
	rarity = { "Customer Rarity Boost", "Customer Rarity Boost II" },
	drops = { "Box Drops Boost", "Box Drops Boost II" },
}
local function boostStep(axis)
	-- skip while any tier of this axis is still running
	for _, id in ipairs(BOOST_IDS[axis]) do
		local ok, t = pcall(BoostCmds.GetTimer, id)
		if ok and type(t) == "number" and t > 0 then
			return
		end
	end
	if (backoff["boost" .. axis] or 0) > now() then
		return
	end
	for tier = 1, #BOOST_NAMES[axis] do
		for _, it in pairs(Items.Consumable:All()) do
			if it:GetName() == BOOST_NAMES[axis][tier] and (it:GetAmount() or 0) > 0 then
				local ok = pcall(ConsumableCmds.Consume, it, 1)
				backoff["boost" .. axis] = now() + 5
				if ok then
					stats.boosts += 1
				end
				return
			end
		end
	end
end

local function giftStep()
	for _, it in pairs(Items.Lootbox:All()) do
		if it:GetId() == "Squishy Gift" and (it:GetAmount() or 0) > 0 then
			if pcall(LootboxCmds.Open, it, it:GetAmount()) then
				stats.gifts += 1
			end
			return
		end
	end
end

local function enterStep()
	local okI, id = pcall(InstancingCmds.GetInstanceID)
	if not okI or id == MS.PLOT_DIR then
		return
	end
	local okB, busy = pcall(InstancingCmds.IsBusy)
	if okB and busy then
		return
	end
	if (backoff.enter or 0) > now() then
		return
	end
	backoff.enter = now() + 8
	if pcall(InstancingCmds.Enter, "MysteryStore", nil, true, "You are joining the minigame!") then
		stats.enters += 1
	end
end

-- The game has its own idle tracker (Idle Tracking script): only real keyboard / mouse-button / wheel input resets it,
-- and about 1000 s idle makes the server move you. A wheel tick up then down registers as input and leaves the zoom unchanged.
local function afkPulse()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local vp = cam.ViewportSize
	VIM:SendMouseWheelEvent(vp.X / 2, vp.Y / 2, true, game)
	task.wait(0.15)
	VIM:SendMouseWheelEvent(vp.X / 2, vp.Y / 2, false, game)
	stats.afkPulses += 1
end

local function statusText()
	local p = plot()
	if not p then
		return "<b>Not in the Squishy Trading world.</b> Enter the event first (event button)."
	end
	local inv = boxInventory()
	local parts = {}
	for i = 1, 5 do
		parts[#parts + 1] = ("%s:%d"):format(Boxes.Box(i).Rarity:sub(1, 3), inv[i] and inv[i].amt or 0)
	end
	local tiers = {}
	for _, tr in ipairs(Up.TRACKS) do
		tiers[#tiers + 1] = ("%d/%d"):format(EU.GetTier(Up.Id(tr)), Up.TopTier(tr))
	end
	local Lv = feature("Levels")
	local okL, lv = pcall(function()
		return Lv.Level()
	end)
	return ("Level <b>%s</b> | Coins <b>%s</b> | On pad: <b>%s</b>\nBooth boxes: <b>%d</b>\nBoxes  %s\nUpgrades (slots/pad/drops/coin/cust): %s\nBoosts %d | Gifts %d | Combined %d | Levels %d | Upgrades %d | Aura hits %d\nLast level: %s | last combine: %s"):format(
		okL and tostring(lv) or "?",
		fmt(coins()),
		tostring(onPad()),
		boothCount(),
		table.concat(parts, "  "),
		table.concat(tiers, "  "),
		stats.boosts,
		stats.gifts,
		stats.combined,
		stats.levels,
		stats.upgrades,
		stats.hits,
		stats.lastLevelWhy,
		stats.lastCombineWhy
	)
end

------------------------------------------------------------------ menu
ui = CreateWindow({ title = "osamahub", subtitle = "Pet Simulator 99 | Squishy Trading", guiName = "OsamaHubUI_PS99", discord = "discord.gg/bXEmKqywD2", onClose = function() unload() end })

local tMain = ui:Tab("Main", "home")
local tBox = ui:Tab("Boxes & Booth", "box")
local tShop = ui:Tab("Shop", "shop")
local tFarm = ui:Tab("Farming", "farm")
local tSet = ui:Tab("Settings", "gear")

tMain:Section("Live status")
local info = tMain:Info({ text = "...", height = 112 })
tMain:Section("Master controls")
tMain:Toggle({ name = "Pause all automation", description = "Stops every loop below without changing their switches.", callback = function(v) CFG.paused = v end })

tBox:Section("Booth")
tBox:Toggle({ name = "Auto stock (stand on Stock Pad)", description = "Keeps you on the Stock Pad so the booth fills from your boxes.", callback = function(v) CFG.stock = v end })
tBox:Toggle({ name = "Auto manage box locks", description = "Applies the switches below to the booth. Basic boxes always stay on sale.", callback = function(v) CFG.manageLocks = v end })
for tier = 2, 5 do
	tBox:Toggle({
		name = ("Allow stocking %s Boxes (Tier %d)"):format(Boxes.Box(tier).Rarity, tier),
		value = true,
		callback = function(v)
			CFG.allow[tier] = v
		end,
	})
end
tBox:Section("Auto combine boxes")
tBox:Toggle({ name = "Auto combine boxes", description = "Merges 5 boxes of a tier into the next tier at the server ratio.", callback = function(v) CFG.combine = v end })
tBox:Dropdown({
	name = "Max combine target tier",
	options = { "Tier 2 (Rare)", "Tier 3 (Epic)", "Tier 4 (Legendary)", "Tier 5 (Mythical)" },
	value = "Tier 5 (Mythical)",
	callback = function(v)
		CFG.combineTo = tonumber(v:match("Tier (%d)")) or 5
	end,
})
tBox:Slider({ name = "Keep reserve boxes per tier", min = 0, max = 20, step = 1, value = 2, callback = function(v) CFG.reserve = v end })

tShop:Section("Levels")
tShop:Toggle({ name = "Auto buy shop levels", callback = function(v) CFG.levels = v end })
tShop:Slider({ name = "Buy levels up to", min = 2, max = 8, step = 1, value = 5, callback = function(v) CFG.levelTo = v end })
tShop:Section("Upgrade Register (cheapest first)")
tShop:Toggle({ name = "Auto buy upgrades", callback = function(v) CFG.upgrades = v end })
local names = { BoothSlots = "Booth Slots", PadSpeed = "Pad Speed", BoxDrops = "Box Drops", CoinYield = "Coin Bonus", CustomerFlow = "More Customers" }
for _, tr in ipairs(Up.TRACKS) do
	tShop:Toggle({ name = "Upgrade: " .. names[tr], value = true, callback = function(v) CFG.upTrack[tr] = v end })
end

tFarm:Section("Breakables")
tFarm:Toggle({ name = "Click aura", description = "Damages every Mystery Store breakable in reach. Boxes drop from these.", callback = function(v) CFG.aura = v end })
tFarm:Slider({ name = "Aura reach", min = 20, max = 135, step = 5, value = 135, callback = function(v) CFG.auraReach = v end })
tFarm:Slider({ name = "Hits per second", min = 1, max = 20, step = 1, value = 8, callback = function(v) CFG.auraRate = v end })

tFarm:Section("Boosts & gifts")
tFarm:Toggle({ name = "Auto use Customer Rarity Boost", description = "Uses tier I, then II, whenever no rarity boost is running.", callback = function(v) CFG.boostRarity = v end })
tFarm:Toggle({ name = "Auto use Box Drops Boost", description = "Uses tier I, then II, whenever no drops boost is running.", callback = function(v) CFG.boostDrops = v end })
tFarm:Toggle({ name = "Auto open Squishy Gifts", callback = function(v) CFG.gifts = v end })

tMain:Toggle({ name = "Auto enter Squishy Trading", description = "Joins the event instance again whenever you are outside it.", callback = function(v) CFG.autoEnter = v end })

tSet:Section("Interface")
tSet:Keybind({ name = "Toggle UI", value = Enum.KeyCode.LeftControl, callback = function() ui:Toggle() end })
tSet:Toggle({ name = "Anti AFK", value = true, callback = function(v) CFG.antiAfk = v end })
tSet:Buttons({ { name = "Unload", callback = function() unload() end } })

------------------------------------------------------------------ loops
local busy = {}
local function every(name, gap, dt, fn, enabled)
	local t = (busy[name .. "_t"] or 0) + dt
	if t < gap then
		busy[name .. "_t"] = t
		return
	end
	busy[name .. "_t"] = 0
	if busy[name] or CFG.paused or not enabled() then
		return
	end
	busy[name] = true
	task.spawn(function()
		local ok, e = xpcall(fn, function(m)
			return tostring(m) .. "\n" .. debug.traceback()
		end)
		if not ok then
			warn("[OsamaHub PS99] " .. name .. ": " .. tostring(e))
		end
		busy[name] = false
	end)
end

local auraAcc = 0
STATE.connect(RunService.Heartbeat, function(dt)
	every("stock", 0.3, dt, stockStep, function() return CFG.stock end)
	every("locks", 2, dt, lockStep, function() return CFG.manageLocks end)
	every("combine", 2.5, dt, combineStep, function() return CFG.combine end)
	every("levels", 3, dt, levelStep, function() return CFG.levels end)
	every("upgrades", 2, dt, upgradeStep, function() return CFG.upgrades end)
	every("boostR", 3, dt, function() boostStep("rarity") end, function() return CFG.boostRarity end)
	every("boostD", 3, dt, function() boostStep("drops") end, function() return CFG.boostDrops end)
	every("afk", 45, dt, afkPulse, function() return CFG.antiAfk end)
	every("enter", 2, dt, enterStep, function() return CFG.autoEnter end)
	every("gifts", 3, dt, giftStep, function() return CFG.gifts end)
	every("info", 1, dt, function()
		local ok, s = pcall(statusText)
		if not ok then
			stats.infoErr = "status: " .. tostring(s)
			return
		end
		task.wait() -- game calls taint the thread's capabilities until it yields; UI writes need a clean thread
		local ok2, e2 = pcall(info.Set, info, s)
		stats.infoErr = ok2 and "none" or ("set: " .. tostring(e2))
	end, function() return true end)
	if CFG.aura and not CFG.paused then
		auraAcc += dt * CFG.auraRate
		if auraAcc >= 1 then
			local n = math.floor(auraAcc)
			auraAcc -= n
			auraStep(n)
		end
	else
		auraAcc = 0
	end
end)

STATE.connect(LP.Idled, function()
	if CFG.antiAfk then
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end
end)

getgenv().OsamaHubPS99 = { cfg = CFG, stats = stats, status = statusText, combineStep = combineStep, levelStep = levelStep, upgradeStep = upgradeStep, lockStep = lockStep, stockStep = stockStep, auraStep = auraStep }
unload = function()
	for k, v in pairs(CFG) do
		if v == true then
			CFG[k] = false
		end
	end
	pcall(function() ui:Destroy() end)
	getgenv().OsamaHubPS99 = nil
	if STATE.cleanup then
		STATE.cleanup()
	end
end
STATE.onCleanup(function()
	for k, v in pairs(CFG) do
		if v == true then
			CFG[k] = false
		end
	end
	getgenv().OsamaHubPS99 = nil
	pcall(function() ui:Destroy() end)
end)
ui:Toast("OsamaHub", "Loaded. LeftCtrl toggles the menu.", 4)

-- OsamaHub v3.4 | Snipe For Animals | own UI (no Rayfield)
-- STATE shim: live-reload provides STATE; a plain loadstring/execute does not, so build an equivalent
local STATE = STATE
if type(STATE) ~= "table" then
	local prev = getgenv().__OsamaHubState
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
	getgenv().__OsamaHubState = STATE
end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer

do
	local old = getgenv().OsamaHub
	if old and old.cfg then
		for k, v in pairs(old.cfg) do
			if v == true then
				old.cfg[k] = false
			end
		end
	end
	local prev = gethui():FindFirstChild("OsamaHubUI")
	if prev then
		prev:Destroy()
	end
end

------------------------------------------------------------------ icons (generated with Higgsfield, cached in workspace/OsamaHub)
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
	function h:SetRange(newHi)
		-- move the upper end of the slider (e.g. to follow a changing balance); the value is clamped, callback runs if it changed
		hi = math.max(newHi, lo)
		local old = cur
		cur = math.min(cur, hi)
		show()
		if cur ~= old then
			safe(o.callback, cur)
		end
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

function Tab:TextBox(o)
	local r = self:_row(o.description and 70 or 54)
	rowTitle(r, o, 290)
	local box = make("TextBox", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -18, 0.5, 0),
		Size = UDim2.fromOffset(260, 34),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.88,
		BorderSizePixel = 0,
		Text = o.value or "",
		PlaceholderText = o.placeholder or "",
		PlaceholderColor3 = C.muted,
		TextColor3 = C.text,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		ClearTextOnFocus = false,
		TextXAlignment = LEFT,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, r)
	corner(box, 10)
	stroke(box, WHITE, 1, 0.85)
	make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, box)
	box.FocusLost:Connect(function()
		safe(o.callback, box.Text)
	end)
	local h = {}
	function h:Set(v)
		box.Text = v
	end
	function h:Get()
		return box.Text
	end
	return h
end

function Tab:Deal(o)
	-- one row of a live feed: rich text on the left, a button on the right. Newest rows are created on top.
	local r = self:_row(o.height or 58)
	r.LayoutOrder = 100000 - self:_order()
	local lbl = text(r, {
		Position = UDim2.fromOffset(16, 0),
		Size = UDim2.new(1, -120, 1, 0),
		Text = o.text or "",
		TextSize = 12,
		TextWrapped = true,
		RichText = true,
		Font = Enum.Font.Gotham,
	})
	local btn = glassButton(r, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(84, 34) })
	local btnLbl = text(btn, { Size = UDim2.fromScale(1, 1), Text = o.button or "Buy", TextSize = 14, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center })
	local enabled = true
	btn.MouseButton1Click:Connect(function()
		if enabled then
			safe(o.callback)
		end
	end)
	local h = {}
	function h:SetText(t)
		lbl.Text = t
	end
	function h:SetButton(t, on)
		enabled = on ~= false
		btnLbl.Text = t
		btnLbl.TextTransparency = enabled and 0 or 0.55
	end
	function h:Destroy()
		r:Destroy()
	end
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
	local toggleKey = o.toggleKey or Enum.KeyCode.LeftControl
	STATE.connect(UIS.InputBegan, function(i, gp)
		if not gp and i.UserInputType == Enum.UserInputType.Keyboard and i.KeyCode == toggleKey then
			W:Toggle()
		end
	end)
	dc.MouseButton1Click:Connect(function()
		local ok = pcall(setclipboard, "https://" .. (o.discord or "discord.gg/bXEmKqywD2"))
		W:Toast("Discord", ok and "Invite link copied to clipboard" or "Could not copy the link", 3)
	end)
	tw(scale, 0.55, { Scale = 1 }, Enum.EasingStyle.Back)
	tw(main, 0.4, { GroupTransparency = 0 })
	return W
end

------------------------------------------------------------------ game logic
local Remotes = RS:WaitForChild("Remotes")
local Shared = RS:WaitForChild("Shared")
local ScopeReach = require(Shared:WaitForChild("ScopeReach"))
local GunShop = require(Shared:WaitForChild("GunShop"))
local AfkStation = require(Shared:WaitForChild("AfkStation"))
local Clock = require(Shared:WaitForChild("Clock"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local ClientFolder = LP:WaitForChild("PlayerScripts"):WaitForChild("Client")
local Private = require(ClientFolder:WaitForChild("Private"))
local okLucky, LuckySwitch = pcall(function()
	return require(ClientFolder:WaitForChild("LuckySnipeSwitch", 5))
end)

local R = {
	ShotFx = Remotes:WaitForChild("ShotFx"),
	HerdShoot = Remotes:WaitForChild("HerdShoot"),
	HerdKill = Remotes:WaitForChild("HerdKill"),
	HerdRefused = Remotes:WaitForChild("HerdRefused"),
	GunShopBuy = Remotes:WaitForChild("GunShopBuy"),
	GunShopEquip = Remotes:WaitForChild("GunShopEquip"),
	FarmUpgrade = Remotes:WaitForChild("FarmUpgrade"),
	AfkUpgrade = Remotes:WaitForChild("AfkUpgrade"),
	AfkBoost = Remotes:WaitForChild("AfkBoost"),
	AfkLeave = Remotes:WaitForChild("AfkLeave"),
	EggAction = Remotes:WaitForChild("EggAction"),
	FreeChestClaim = Remotes:WaitForChild("FreeChestClaim"),
}

local CFG = {
	snipe = false,
	interval = 5.0, -- seconds between shots; measured: 4.4-6 s leaves almost no "Wait" refusals, 1 s retries are refused
	targetMode = "Nearest",
	sell = false,
	sellGap = 30,
	equipBestFirst = true,
	farmUp = false,
	afkUp = false,
	afkBoost = false,
	autoTrain = false,
	buyGun = false,
	antiAfk = true,
}

local stats = { shots = 0, kills = 0, refused = 0, taps = 0 }
local recent = {}
local homeCF = nil
local lineHome = nil
local nextShotAt = 0
local lastLineFix = 0
local shopBusy = false
local lastTapAt = nil
local ui

local function luckyOn()
	if okLucky and LuckySwitch then
		local ok, v = pcall(LuckySwitch.isOn)
		return ok and v == true
	end
	return false
end

local function zoomInfo()
	local zoom = ScopeReach.zoomOf(LP)
	return zoom, ScopeReach.edge(zoom), ScopeReach.rangeEnd()
end

local valueCache = {}
local function valueOf(name)
	local v = valueCache[name]
	if v == nil then
		local ok, r = pcall(Eggs.petCash, name)
		v = (ok and type(r) == "number") and r or 0
		valueCache[name] = v
	end
	return v
end

local function pickTarget()
	local view = workspace:FindFirstChild("HerdView")
	local cam = workspace.CurrentCamera
	if not view or not cam then
		return nil
	end
	local mode = CFG.targetMode
	local now = os.clock()
	local best, bestD, bestV, bestPos, bestId
	for _, m in view:GetChildren() do
		if m:IsA("Model") then
			local id = m:GetAttribute("HerdId")
			if id and (recent[id] or 0) + 2 < now then
				local pos = m:GetPivot().Position
				if ScopeReach.canShoot(LP, pos.Z) then
					local d = (pos - cam.CFrame.Position).Magnitude
					local v = mode == "Most expensive" and valueOf(m.Name) or 0
					local better
					if not best then
						better = true
					elseif mode == "Most expensive" then
						better = v > bestV or (v == bestV and d < bestD)
					elseif mode == "Farthest" then
						better = d > bestD
					else
						better = d < bestD
					end
					if better then
						best, bestD, bestV, bestPos, bestId = m, d, v, pos, id
					end
				end
			end
		end
	end
	return best, bestPos, bestId
end

local function snipeOnce()
	if LP:GetAttribute("AfkTraining") then
		return false, "you are training: the server refuses shots while on the station"
	end
	if shopBusy then
		return false, "shop trip in progress"
	end
	local m, pos, id = pickTarget()
	if not m then
		local _, edge = zoomInfo()
		return false, ("nothing in range (edge Z %.0f)"):format(edge or 0)
	end
	local nowT = os.clock()
	for k, at in pairs(recent) do
		if nowT - at > 10 then
			recent[k] = nil
		end
	end
	recent[id] = nowT
	R.ShotFx:FireServer(pos)
	R.HerdShoot:FireServer(id, luckyOn())
	stats.shots += 1
	return true, m.Name
end

-- shooting line: the server answers "Step back on the line!" (Line) unless you stand on a part tagged ScopeZone
local function myRoot()
	local char = LP.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hum and hrp and hum.Health > 0 then
		return hrp, hum
	end
end

local function nearestLine(hrp)
	local ok, lines = pcall(ScopeReach.lines)
	if not ok or type(lines) ~= "table" then
		return nil
	end
	local bestPart, bestPos, bestFacing, bestD
	for _, part in ipairs(lines) do
		local ok2, pos, facing = pcall(ScopeReach.lineOf, part)
		if ok2 and typeof(pos) == "Vector3" then
			local d = (pos - hrp.Position).Magnitude
			if not bestD or d < bestD then
				bestPart, bestPos, bestFacing, bestD = part, pos, facing, d
			end
		end
	end
	return bestPart, bestPos, bestFacing
end

local function onLine(hrp, part, pos)
	local rel = part.CFrame:PointToObjectSpace(hrp.Position)
	local half = part.Size / 2
	local inZone = math.abs(rel.X) <= half.X and math.abs(rel.Z) <= half.Z and rel.Y > -2 and rel.Y < 10
	if inZone then
		return true
	end
	local flat = Vector3.new(hrp.Position.X - pos.X, 0, hrp.Position.Z - pos.Z).Magnitude
	return flat <= 3 and math.abs(hrp.Position.Y - pos.Y) < 10
end

-- returns true if the character had to be moved
local function ensureOnLine()
	if LP:GetAttribute("AfkTraining") or CFG.autoTrain or shopBusy then
		return false
	end
	local hrp, hum = myRoot()
	if not hrp then
		return false
	end
	local part, pos, facing = nearestLine(hrp)
	if not part then
		return false
	end
	if onLine(hrp, part, pos) then
		return false
	end
	if os.clock() - lastLineFix < 1 then
		return false
	end
	lastLineFix = os.clock()
	if not lineHome then
		lineHome = hrp.CFrame
	end
	local p = pos + Vector3.new(0, hum.HipHeight + hrp.Size.Y / 2, 0)
	local look = typeof(facing) == "Vector3" and facing.Magnitude > 0 and facing or Vector3.new(0, 0, 1)
	hrp.CFrame = CFrame.lookAt(p, p + look)
	return true
end

local function leaveLine()
	if lineHome and not LP:GetAttribute("AfkTraining") and not shopBusy then
		local hrp = myRoot()
		if hrp then
			hrp.CFrame = lineHome
		end
		lineHome = nil
	end
end

STATE.connect(R.HerdKill.OnClientEvent, function()
	stats.kills += 1
end)
STATE.connect(R.HerdRefused.OnClientEvent, function(_, why)
	stats.refused += 1
	if why == "Line" then
		lastLineFix = 0
		nextShotAt = os.clock() + 0.5
	end
end)

local function myStation()
	local folder = workspace:FindFirstChild("AfkStations")
	return folder and folder:FindFirstChild(tostring(LP.UserId))
end

local function goTrain()
	local st = myStation()
	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local origin = st and st:GetAttribute("Origin")
	if not hrp or typeof(origin) ~= "CFrame" then
		return false
	end
	if not homeCF then
		homeCF = hrp.CFrame
	end
	hrp.CFrame = CFrame.new(origin.Position + Vector3.new(0, 3, 0))
	return true
end

local function stopTrain()
	if LP:GetAttribute("AfkTraining") then
		R.AfkLeave:FireServer()
	end
	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp and homeCF then
		task.wait(0.3)
		hrp.CFrame = homeCF
	end
	homeCF = nil
end

local function nextAfk()
	local lvl = AfkStation.level(LP)
	return AfkStation.after(lvl), lvl
end

local function nextGunToBuy()
	local owned = GunShop.owned(LP)
	for i = 1, #GunShop.Guns do
		local g = GunShop.ById[GunShop.Guns[i][1]]
		if g and not owned[g.Id] then
			return g, GunShop.price(LP, g)
		end
	end
	return nil
end

-- the server only accepts GunShopBuy/GunShopEquip within GunShop.ServerReach (20 studs) of a GunShopPad
local function shopTrip()
	if shopBusy or LP:GetAttribute("AfkTraining") then
		return false
	end
	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local pad = CollectionService:GetTagged(GunShop.PadTag)[1]
	if not hrp or not pad then
		return false
	end
	shopBusy = true
	local home = hrp.CFrame
	hrp.CFrame = CFrame.new(pad.Position + Vector3.new(0, 4, 0))
	task.wait(0.7)
	local bought = {}
	for _ = 1, 6 do
		local g, price = nextGunToBuy()
		if not g or (LP:GetAttribute("Money") or 0) < price then
			break
		end
		R.GunShopBuy:FireServer(g.Id)
		bought[#bought + 1] = g.Name
		task.wait(0.8)
	end
	local best = GunShop.best(LP)
	if best and LP:GetAttribute("GunId") ~= best.Id then
		R.GunShopEquip:FireServer(best.Id)
		task.wait(0.6)
	end
	if hrp.Parent then
		hrp.CFrame = home
	end
	shopBusy = false
	lastLineFix = 0
	if #bought > 0 and ui then
		ui:Toast("Gun shop", "Bought: " .. table.concat(bought, ", "), 5)
	end
	return #bought > 0
end

------------------------------------------------------------------ menu
local unload
ui = CreateWindow({ title = "osamahub", subtitle = "Snipe for Animals", discord = "discord.gg/bXEmKqywD2", onClose = function() unload() end })

local tSnipe = ui:Tab("Sniper", "farm")
local tEco = ui:Tab("Economy", "shop")
local tAfk = ui:Tab("AFK Train", "home")
local tMisc = ui:Tab("Misc", "box")
local tSet = ui:Tab("Settings", "gear")

tSnipe:Section("Automation")
tSnipe:Toggle({
	name = "Auto snipe",
	description = "Moves you onto the shooting line, shoots animals inside your range and opens the logger. Turning it off sends you back. Not while training.",
	callback = function(v)
		CFG.snipe = v
		if v then
			nextShotAt = 0
			lastLineFix = 0
		else
			task.spawn(leaveLine)
		end
	end,
})
tSnipe:Section("Targeting")
tSnipe:Dropdown({
	name = "Target mode",
	options = { "Nearest", "Farthest", "Most expensive" },
	value = "Nearest",
	callback = function(v)
		CFG.targetMode = v
	end,
})
tSnipe:Slider({
	name = "Shot interval",
	min = 42,
	max = 100,
	step = 1,
	value = 50,
	format = function(v)
		return ("%.1f s"):format(v / 10)
	end,
	callback = function(v)
		CFG.interval = v / 10
	end,
})
tSnipe:Buttons({
	{ name = "Snipe once", primary = true, callback = function()
		local moved = ensureOnLine()
		if moved then
			task.wait(0.4)
		end
		local ok, info = snipeOnce()
		ui:Toast(ok and "Shot fired" or "No shot", tostring(info), 3)
		if moved and not CFG.snipe then
			task.delay(1, function()
				if not CFG.snipe then
					leaveLine()
				end
			end)
		end
	end },
	{ name = "Range info", callback = function()
		local zoom, edge, cap = zoomInfo()
		local nxt, lvl = nextAfk()
		ui:Toast("Shooting range", ("Zoom %.2f, edge Z %.0f of %.0f\nScope points %s\nAFK level %d%s"):format(
			zoom, edge or 0, cap, tostring(LP:GetAttribute("ScopePoints") or 0), lvl,
			nxt and (" (next: " .. nxt.Name .. ", $" .. nxt.Price .. ")") or " (max)"), 8)
	end },
})

tEco:Section("Selling")
tEco:Toggle({ name = "Auto sell all animals", description = "Same SellAll request as the Sell Animals menu. Equipped pets are kept.", callback = function(v) CFG.sell = v end })
tEco:Toggle({ name = "Equip best pets before selling", value = true, callback = function(v) CFG.equipBestFirst = v end })
local sellSlider = tEco:Slider({ name = "Sell every", min = 5, max = 120, step = 5, value = 30, suffix = " s", callback = function(v) CFG.sellGap = v end })
tEco:Section("Upgrades")
tEco:Toggle({ name = "Auto upgrade farm", callback = function(v) CFG.farmUp = v end })
tEco:Toggle({ name = "Auto buy next gun and equip best", description = "The shop only accepts you within 20 studs of its pad, so you are taken there and back when you can afford the next gun.", callback = function(v) CFG.buyGun = v end })
tEco:Buttons({
	{ name = "Sell all now", primary = true, callback = function()
		if CFG.equipBestFirst then R.EggAction:FireServer("EquipBest") end
		R.EggAction:FireServer("SellAll")
	end },
	{ name = "Shop trip now", callback = function()
		task.spawn(function()
			local ok = shopTrip()
			ui:Toast("Gun shop", ok and "Bought something" or "Nothing affordable", 3)
		end)
	end },
})

tAfk:Section("Scope points = your range")
tAfk:Toggle({
	name = "Auto train at AFK station",
	description = "Moves you onto your station so training starts. Turn Auto snipe off while training. Turning this off sends you back.",
	callback = function(v)
		CFG.autoTrain = v
		if not v then task.spawn(stopTrain) end
	end,
})
tAfk:Toggle({ name = "Auto tap x2 boost", description = "Taps the purple x2 button the moment the server shows it (every 3 to 5 s). Needs training.", callback = function(v) CFG.afkBoost = v end })
tAfk:Toggle({ name = "Auto upgrade AFK station", description = "Buys the next station level as soon as you can afford it. Needs training.", callback = function(v) CFG.afkUp = v end })

tMisc:Section("Utility")
tMisc:Toggle({ name = "Anti AFK", value = true, callback = function(v) CFG.antiAfk = v end })
tMisc:Buttons({ { name = "Claim free chest", primary = true, callback = function()
	if LP:GetAttribute("FreeChestClaimed") ~= true then
		R.FreeChestClaim:FireServer()
	else
		ui:Toast("Free chest", "Already claimed", 2)
	end
end } })

tSet:Section("Interface")
tSet:Keybind({ name = "Toggle UI", value = Enum.KeyCode.RightControl, callback = function() ui:Toggle() end })
tSet:Buttons({ { name = "Unload", callback = function() unload() end } })

------------------------------------------------------------------ loops
local t = { sell = 0, farm = 0, afk = 0, gun = 0, train = 0 }
STATE.connect(RunService.Heartbeat, function(dt)
	for k in pairs(t) do t[k] += dt end
	if CFG.snipe and not shopBusy and os.clock() >= nextShotAt then
		if ensureOnLine() then
			nextShotAt = os.clock() + 0.4
		elseif snipeOnce() then
			nextShotAt = os.clock() + CFG.interval
		else
			nextShotAt = os.clock() + 0.5
		end
	end
	if CFG.afkBoost and LP:GetAttribute("AfkTraining") then
		local tapAt = Private.get("AfkTapAt")
		if type(tapAt) == "number" and tapAt ~= lastTapAt then
			local now = Clock.now()
			if now >= tapAt + 0.12 then
				lastTapAt = tapAt
				if now <= tapAt + 3.5 then
					R.AfkBoost:FireServer()
					stats.taps += 1
				end
			end
		end
	end
	if CFG.sell and t.sell >= CFG.sellGap then
		t.sell = 0
		if CFG.equipBestFirst then R.EggAction:FireServer("EquipBest") end
		R.EggAction:FireServer("SellAll")
	end
	if CFG.farmUp and t.farm >= 2 then
		t.farm = 0
		R.FarmUpgrade:FireServer()
	end
	if CFG.autoTrain and t.train >= 1.5 then
		t.train = 0
		if not LP:GetAttribute("AfkTraining") and not shopBusy then goTrain() end
	end
	if CFG.afkUp and t.afk >= 1 and LP:GetAttribute("AfkTraining") then
		t.afk = 0
		local nxt = nextAfk()
		if nxt and (LP:GetAttribute("Money") or 0) >= nxt.Price then R.AfkUpgrade:FireServer() end
	end
	if CFG.buyGun and not shopBusy and t.gun >= 3 then
		t.gun = 0
		local g, price = nextGunToBuy()
		if g and (LP:GetAttribute("Money") or 0) >= price then task.spawn(shopTrip) end
	end
end)

STATE.connect(LP.Idled, function()
	if CFG.antiAfk then
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new())
	end
end)

------------------------------------------------------------------ logger overlay (shown while Auto snipe is on)
do
	local Refused = RS:WaitForChild("Remotes"):WaitForChild("HerdRefused")
	-- plain table read once at load; no game function is ever called from the update loop
	local Levels = require(RS:WaitForChild("Shared"):WaitForChild("AfkStation")).Levels
	local MOVE_PER_ZOOM, VIEW_DISTANCE = 20, 100 -- GunVisuals.Scope.MoveStudsPerZoom, ScopeReach.ViewDistance

	local gui = Instance.new("ScreenGui")
	gui.Name = "OsamaHubLogger"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 50
	gui.Parent = gethui()

	local frame = Instance.new("Frame")
	frame.Name = "Frame"
	frame.Size = UDim2.fromOffset(270, 252)
	frame.Position = UDim2.new(0, 16, 0.5, -126)
	frame.BackgroundColor3 = Color3.fromRGB(9, 17, 44)
	frame.BackgroundTransparency = 0.08
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.Active = true
	frame.Parent = gui
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 14)

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1.5
	stroke.Color = Color3.fromRGB(59, 130, 246)
	stroke.Parent = frame

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -16, 0, 28)
	title.Position = UDim2.fromOffset(8, 4)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextSize = 15
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = Color3.fromRGB(96, 165, 250)
	title.Text = "OsamaHub  |  Snipe Logger"
	title.Parent = frame

	local body = Instance.new("TextLabel")
	body.Name = "Body"
	body.Size = UDim2.new(1, -16, 1, -64)
	body.Position = UDim2.fromOffset(8, 34)
	body.BackgroundTransparency = 1
	body.Font = Enum.Font.Code
	body.TextSize = 13
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = Enum.TextYAlignment.Top
	body.TextColor3 = Color3.fromRGB(240, 244, 255)
	body.Text = "starting..."
	body.Parent = frame

	local status = Instance.new("TextLabel")
	status.Name = "Status"
	status.Size = UDim2.new(1, -16, 0, 18)
	status.Position = UDim2.new(0, 8, 1, -24)
	status.BackgroundTransparency = 1
	status.Font = Enum.Font.GothamBold
	status.TextSize = 13
	status.TextXAlignment = Enum.TextXAlignment.Left
	status.TextColor3 = Color3.fromRGB(138, 232, 138)
	status.Text = ""
	status.Parent = frame

	local dragging, dragStart, startPos
	STATE.connect(title.InputBegan, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, i.Position, frame.Position
		end
	end)
	STATE.connect(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - dragStart
			frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	STATE.connect(UIS.InputEnded, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	local S = { on = false, t0 = 0, shots0 = 0, kills0 = 0, ref0 = 0, money0 = 0, pts0 = 0, reasons = {} }

	local function fmt(n)
		n = math.floor(n or 0)
		local a = math.abs(n)
		local units = { { 1e15, "Qa" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
		for _, u in units do
			if a >= u[1] then
				return ("%.2f%s"):format(n / u[1], u[2])
			end
		end
		return tostring(n)
	end

	local function clock(s)
		return ("%02d:%02d:%02d"):format(s // 3600, (s % 3600) // 60, s % 60)
	end

	-- same formula as ScopeReach.edge/rangeEnd, but built only from Instance reads
	local function rangeEdge(zoom)
		local rangeEnd = 0
		local stages = workspace:FindFirstChild("Stages")
		if stages then
			for _, s in stages:GetChildren() do
				local a, b = s:GetAttribute("StartZ"), s:GetAttribute("EndZ")
				if typeof(a) == "number" and typeof(b) == "number" and s:GetAttribute("Fogged") ~= true then
					rangeEnd = math.max(rangeEnd, a, b)
				end
			end
		end
		local line
		for _, p in CollectionService:GetTagged("ScopeZone") do
			if p:IsA("BasePart") and p:IsDescendantOf(workspace) then
				line = p
				break
			end
		end
		if not line then
			return nil, rangeEnd
		end
		local facing = line:GetAttribute("ScopeFacing")
		if typeof(facing) ~= "Vector3" then
			facing = line.CFrame.LookVector
		end
		local flat = Vector3.new(facing.X, 0, facing.Z)
		flat = flat.Magnitude > 0.001 and flat.Unit or Vector3.new(0, 0, 1)
		local z = (line.Position + flat * (math.max(zoom - 1, 0) * MOVE_PER_ZOOM + VIEW_DISTANCE)).Z
		if rangeEnd > 0 then
			z = math.min(z, rangeEnd)
		end
		return z, rangeEnd
	end

	local function update(H)
		local el = math.max(os.clock() - S.t0, 1)
		local shots = H.stats.shots - S.shots0
		local kills = H.stats.kills - S.kills0
		local ref = H.stats.refused - S.ref0
		local moneyNow = LP:GetAttribute("Money") or 0
		local money = moneyNow - S.money0
		local zoom = LP:GetAttribute("ScopeZoom")
		if type(zoom) ~= "number" then
			zoom = 1
		end
		local edge, cap = rangeEdge(zoom)
		local lvl = math.clamp(math.floor(tonumber(LP:GetAttribute("AfkTargetLevel")) or 1), 1, #Levels)
		local nxt = Levels[lvl + 1]
		local rate = shots > 0 and (kills / shots * 100) or 0
		local rs = {}
		for k, v in pairs(S.reasons) do
			rs[#rs + 1] = k .. " x" .. v
		end
		local train = LP:GetAttribute("AfkTraining") == true
		local pts = LP:GetAttribute("ScopePoints") or 0
		body.Text = table.concat({
			("Time          %s"):format(clock(math.floor(el))),
			("Shots         %d"):format(shots),
			("Caught        %d  (%.0f%%)"):format(kills, rate),
			("Refused       %d%s"):format(ref, #rs > 0 and ("  [" .. table.concat(rs, ", ") .. "]") or ""),
			("Caught/min    %.1f"):format(kills / el * 60),
			("Money         %s  (%s%s)"):format(fmt(moneyNow), money >= 0 and "+" or "-", fmt(math.abs(money))),
			("Money/min     %s"):format(fmt(money / el * 60)),
			("Range edge    Z %.0f / %.0f"):format(edge or 0, cap),
			("Zoom          %.2f"):format(zoom),
			("Scope points  %s (+%s)"):format(fmt(pts), fmt(pts - S.pts0)),
			("AFK level     %d%s"):format(lvl, nxt and ("  next $" .. fmt(nxt.Price)) or "  max"),
		}, "\n")
		if train then
			status.Text = "TRAINING: server refuses shots"
			status.TextColor3 = Color3.fromRGB(255, 138, 106)
		else
			status.Text = "HUNTING"
			status.TextColor3 = Color3.fromRGB(138, 232, 138)
		end
	end

	getgenv().OsamaLoggerErr = nil
	local acc = 0
	STATE.connect(RunService.Heartbeat, function(dt)
		local H = getgenv().OsamaHub
		if not H then
			frame.Visible = false
			return
		end
		local want = H.cfg.snipe == true
		if want and not S.on then
			S.on = true
			S.t0 = os.clock()
			S.shots0, S.kills0, S.ref0 = H.stats.shots, H.stats.kills, H.stats.refused
			S.money0 = LP:GetAttribute("Money") or 0
			S.pts0 = LP:GetAttribute("ScopePoints") or 0
			S.reasons = {}
		elseif not want and S.on then
			S.on = false
		end
		frame.Visible = want
		if not want then
			return
		end
		acc += dt
		if acc < 0.25 then
			return
		end
		acc = 0
		local ok, err = pcall(update, H)
		if not ok then
			getgenv().OsamaLoggerErr = tostring(err)
		end
	end)

	STATE.connect(Refused.OnClientEvent, function(_, why)
		if S.on then
			local k = tostring(why)
			S.reasons[k] = (S.reasons[k] or 0) + 1
		end
	end)

	STATE.onCleanup(function()
		gui:Destroy()
	end)
end

pcall(function() sellSlider:Set(30, true) end)
getgenv().OsamaHub = { snipeOnce = snipeOnce, stats = stats, cfg = CFG, zoomInfo = zoomInfo, nextAfk = nextAfk, stopTrain = stopTrain, shopTrip = shopTrip, sellSlider = sellSlider, ensureOnLine = ensureOnLine, leaveLine = leaveLine }
unload = function()
	CFG.snipe = false
	pcall(leaveLine)
	pcall(function() ui:Destroy() end)
	getgenv().OsamaHub = nil
	if STATE.cleanup then
		STATE.cleanup()
	end
end
STATE.onCleanup(function()
	CFG.snipe = false
	pcall(leaveLine)
	getgenv().OsamaHub = nil
	pcall(function() ui:Destroy() end)
end)
ui:Toast("OsamaHub", "Loaded. RightCtrl toggles the menu.", 4)

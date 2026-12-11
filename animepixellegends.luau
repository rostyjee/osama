-- OsamaHub | Anime Pixel Legends
-- STATE shim: live-reload provides STATE; a plain loadstring/execute does not, so build an equivalent
local STATE = STATE
if type(STATE) ~= "table" then
	local prev = getgenv().__OsamaHubAPLState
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
	getgenv().__OsamaHubAPLState = STATE
end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")
local VIM = game:GetService("VirtualInputManager")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local LP = Players.LocalPlayer

do
	local old = getgenv().OsamaHubAPL
	if old and old.cfg then
		old.cfg.enabled = false
	end
	local prev = gethui():FindFirstChild("OsamaHubUI_APL")
	if prev then
		prev:Destroy()
	end
end

local APL_PLACE = 127888232241302 -- Anime Pixel Legends (observed)
if game.PlaceId ~= APL_PLACE then
	warn("[OsamaHub APL] Join Anime Pixel Legends first (this place is " .. tostring(game.PlaceId) .. ").")
	return
end

local ui, unload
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
			grad(btn, C.accent2, C.accent, 90)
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

------------------------------------------------------------------ Anime Pixel Legends logic
-- Everything below talks to the game through its own remotes/modules (verified live on place 127888232241302):
--   Setting:FireServer("auto"|"speed"|"storyAuto"|"raidAuto", v)   Story/Raid/Rush/WorldBoss/Roll/Claim:InvokeServer(...)
-- Game modules are only touched from spawned threads (requiring them on the long-lived thread broke UI creation in another game).
local function main()
	local RS = game:GetService("ReplicatedStorage")
	local Remotes = RS:WaitForChild("Remotes", 15)
	if not Remotes then
		warn("[OsamaHub APL] Remotes folder not found")
		return
	end
	local R = {}
	for _, n in ipairs({ "Setting", "Story", "Raid", "Rush", "WorldBoss", "Roll", "Claim", "Level", "Evolve", "Gear", "SetTeam" }) do
		R[n] = Remotes:WaitForChild(n, 10)
		if not R[n] then
			warn("[OsamaHub APL] remote missing: " .. n)
			return
		end
	end

	local CONFIG_FILE = "osama_apl_config.json"
	local CFG = {
		enabled = false, -- master switch (off until the user turns it on)
		farm = true, -- keep the game's own auto-battle on in the wave mode
		speed = true, -- battle speed = the highest speed the account has unlocked
		story = true,
		storyMode = "Next stage", -- "Next stage" | "Repeat stage"
		raid = false,
		raidBoss = "raid_gun",
		raidDiff = "NORMAL",
		raidStopAfter = 2, -- consecutive lost raids before pausing
		raidPauseMin = 30,
		wb = true,
		rush = false,
		summon = false,
		banner = "Standard",
		batch = 10,
		keepGems = 0,
		sessionMax = 0, -- 0 = no limit (pulls)
		free = true,
		claim = true,
		lvl = false, -- spend XP scrolls on heroes
		lvlWho = "Team", -- "Team" | "All owned"
		lvlTarget = 0, -- 0 = up to the current cap
		awaken = false,
		medals = false,
		dupes = false,
		gear = false, -- put the best unworn gear on the heroes
		team = false, -- pick a sensible team (tank / healer / one support / damage)
		teamStyle = "Strongest now", -- "Strongest now" | "Best potential"
		teamEveryMin = 10,
		gearUpgrade = false, -- spend gems on +levels of the worn pieces
		gearSell = false, -- sell junk when the bag is nearly full
		sellMaxRarity = 2, -- 1 Common, 2 Rare, 3 Epic (Legendary and above are never sold)
		sellBagAt = 80, -- only sell when the bag holds at least this many pieces (cap is 100)
		reconnect = true, -- teleport back after a kick / disconnect prompt
		lowPower = false, -- no 3D rendering, low fps cap
		lowFps = 15,
	}
	local DEFAULT_TYPES = {}
	for k, v in pairs(CFG) do
		DEFAULT_TYPES[k] = type(v)
	end
	local stopped = false

	------------------------------------------------------------ log
	local LOG, LOG_MAX, logDirty = {}, 300, true
	local function log(level, msg)
		LOG[#LOG + 1] = { os.date("%H:%M:%S"), level, tostring(msg) }
		if #LOG > LOG_MAX then
			table.remove(LOG, 1)
		end
		logDirty = true
	end
	local function logText(lines)
		local t = {}
		for i = #LOG, math.max(1, #LOG - lines + 1), -1 do
			local e = LOG[i]
			t[#t + 1] = ("<font color='#8CA0D0'>%s</font> <b>%s</b> %s"):format(e[1], e[2], e[3])
		end
		return table.concat(t, "\n")
	end

	------------------------------------------------------------ settings memory
	local configLoaded = false
	local function loadConfig()
		local ok, raw = pcall(function()
			if isfile(CONFIG_FILE) then
				return readfile(CONFIG_FILE)
			end
		end)
		if not ok or type(raw) ~= "string" then
			return
		end
		local okj, t = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if not okj or type(t) ~= "table" then
			return
		end
		for k, v in pairs(t) do
			if DEFAULT_TYPES[k] and type(v) == DEFAULT_TYPES[k] then
				CFG[k] = v
			end
		end
		CFG.batch = math.clamp(CFG.batch, 1, 50)
		CFG.keepGems = math.max(0, CFG.keepGems)
		CFG.sessionMax = math.max(0, CFG.sessionMax)
		CFG.raidStopAfter = math.clamp(CFG.raidStopAfter, 1, 10)
		CFG.raidPauseMin = math.clamp(CFG.raidPauseMin, 1, 240)
		CFG.lvlTarget = math.clamp(CFG.lvlTarget, 0, 200)
		CFG.teamEveryMin = math.clamp(CFG.teamEveryMin, 2, 120)
		CFG.sellMaxRarity = math.clamp(CFG.sellMaxRarity, 1, 3)
		CFG.sellBagAt = math.clamp(CFG.sellBagAt, 10, 100)
		CFG.lowFps = math.clamp(CFG.lowFps, 5, 60)
		if CFG.teamStyle ~= "Best potential" then
			CFG.teamStyle = "Strongest now"
		end
		if CFG.lvlWho ~= "All owned" then
			CFG.lvlWho = "Team"
		end
		configLoaded = true
	end
	local function snapshot()
		local keys = {}
		for k in pairs(DEFAULT_TYPES) do
			keys[#keys + 1] = k
		end
		table.sort(keys)
		local parts = {}
		for _, k in ipairs(keys) do
			parts[#parts + 1] = k .. "=" .. tostring(CFG[k])
		end
		return table.concat(parts, ";")
	end
	loadConfig()

	------------------------------------------------------------ game modules (bound from a spawned thread)
	local M = { ready = false }
	task.spawn(function()
		local ok, err = pcall(function()
			local C, S = RS:WaitForChild("Client", 15), RS:WaitForChild("Shared", 15)
			M.UI = require(C:WaitForChild("UI"))
			M.StoryUI = require(C.StoryUI)
			M.RaidUI = require(C.RaidUI)
			M.BossRushUI = require(C.BossRushUI)
			M.BannerUI = require(C.BannerUI)
			M.ElemRushUI = require(C.ElemRushUI)
			M.DungeonUI = require(C.DungeonUI)
			M.ArenaUI = require(C.ArenaUI)
			M.DuelUI = require(C.DuelUI)
			M.Defs = require(S.Defs)
			M.Story = require(S.Story)
			M.Raid = require(S.Raid)
			M.BossRush = require(S.BossRush)
			M.Balance = require(S.Balance)
			M.Equip = require(S.Equip)
			M.Meta = require(S.Meta)
		end)
		M.err = not ok and tostring(err) or nil
		M.ready = ok
	end)
	do
		local t0 = os.clock()
		while not M.ready and not M.err and os.clock() - t0 < 20 do
			task.wait(0.1)
		end
		if not M.ready then
			warn("[OsamaHub APL] game modules did not load: " .. tostring(M.err or "timeout"))
			return
		end
	end

	-- banner choices (live ones, by display name)
	local bannerOptions, bannerId = { "Standard" }, {}
	do
		local done = false
		task.spawn(function()
			pcall(function()
				local now = M.BannerUI.Now()
				for _, b in ipairs(M.Defs.Banners) do
					if M.Defs.BannerLive(b, now) then
						local nm = tostring(b.name or b.id)
						bannerOptions[#bannerOptions + 1] = nm
						bannerId[nm] = b.id
					end
				end
			end)
			done = true
		end)
		local t0 = os.clock()
		while not done and os.clock() - t0 < 5 do
			task.wait(0.05)
		end
	end
	if CFG.banner ~= "Standard" and not bannerId[CFG.banner] then
		CFG.banner = "Standard"
	end
	local raidOptions, raidDiffOptions = {}, {}
	pcall(function()
		for _, k in ipairs(M.Raid.List) do
			raidOptions[#raidOptions + 1] = tostring(k)
		end
		for _, dd in ipairs(M.Raid.Diffs) do
			raidDiffOptions[#raidDiffOptions + 1] = tostring(dd.name or dd.id)
		end
	end)
	if #raidOptions == 0 then
		raidOptions = { CFG.raidBoss }
	end
	if #raidDiffOptions == 0 then
		raidDiffOptions = { "NORMAL" }
	end
	if not table.find(raidOptions, CFG.raidBoss) then
		CFG.raidBoss = raidOptions[1]
	end
	if not table.find(raidDiffOptions, CFG.raidDiff) then
		CFG.raidDiff = raidDiffOptions[1]
	end

	------------------------------------------------------------ helpers
	local stats = {
		pulls = 0, gemsSpent = 0, newFighters = 0, claimedGems = 0, raidWins = 0, raidLosses = 0, rushes = 0, bossFights = 0,
		storyStarts = 0, errors = 0, scrollsUsed = 0, gearEquipped = 0, teamChanges = 0, gearFreed = 0, gearUpgrades = 0, gearSold = 0, soldGems = 0, reconnects = 0, awakened = 0, medalsCrafted = 0, dupesApplied = 0,
	}
	local status = { mode = "farm", note = "starting", raidPausedUntil = 0, wbNote = "-", rushReadyAt = 0, summonNote = "-" }

	-- InvokeServer with a timeout so one stuck call can never freeze a worker loop
	local function call(remote, ...)
		local args = table.pack(...)
		local done, ok, res = false, false, nil
		task.spawn(function()
			ok, res = pcall(function()
				return remote:InvokeServer(table.unpack(args, 1, args.n))
			end)
			done = true
		end)
		local t0 = os.clock()
		while not done and os.clock() - t0 < 12 do
			task.wait(0.05)
		end
		if not done then
			return nil, "timeout"
		end
		if not ok then
			return nil, tostring(res)
		end
		return res
	end
	local function setting(...)
		local args = table.pack(...)
		pcall(function()
			R.Setting:FireServer(table.unpack(args, 1, args.n))
		end)
	end
	local function data()
		local ok, d = pcall(M.UI.Data)
		if ok and type(d) == "table" then
			return d
		end
	end
	local function flag(mod, fn)
		local ok, v = pcall(mod[fn])
		return ok and v == true
	end
	local function currentMode()
		if flag(M.RaidUI, "InRaid") then
			return "raid"
		elseif flag(M.BossRushUI, "InRush") then
			return "rush"
		elseif flag(M.StoryUI, "InStory") then
			return "story"
		elseif flag(M.ElemRushUI, "InFight") or flag(M.DungeonUI, "InFight") or flag(M.ArenaUI, "InArena") or flag(M.DuelUI, "InDuel") then
			return "other"
		end
		return "farm"
	end
	local function msgOf(r, e)
		if type(r) == "table" then
			return tostring(r.msg or (r.ok and "ok" or "failed"))
		end
		return tostring(e or r or "no answer")
	end
	local function fmt(n)
		n = tonumber(n) or 0
		local s = tostring(math.floor(n + 0.5))
		return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
	end

	------------------------------------------------------------ scheduler (story / raid / world boss / boss rush / farm)
	local lastMode = "farm"
	local raidStartWins, raidStartedAt, raidFailStreak = 0, 0, 0
	local rushStartedAt = 0
	local backoff = { story = 0, raid = 0, wb = 0, rush = 0 }
	local wbView, wbViewAt, wbBusyUntil = nil, 0, 0
	local storyWanted = nil -- last storyAuto value we sent

	local function leaveCurrent(mode)
		if mode == "story" then
			call(R.Story, "leave")
		elseif mode == "raid" then
			call(R.Raid, "leave")
		elseif mode == "rush" then
			call(R.Rush, "leave")
		end
		task.wait(1)
	end

	local function startStory(d)
		local diff = 1
		local okF, a = pcall(M.Story.First, d)
		if okF and type(a) == "number" then
			diff = a
		end
		local okN, stage = pcall(function()
			return M.Story.Next(M.Story.Prog(d, diff))
		end)
		if not okN or type(stage) ~= "number" or not M.Story.Stage(stage) then
			backoff.story = os.clock() + 30
			status.note = "story: nothing to start (all stages cleared?)"
			log("INFO", "story: no next stage found for difficulty " .. tostring(diff))
			return
		end
		local repeatMode = CFG.storyMode == "Repeat stage"
		if repeatMode then
			stage = math.max(1, stage - 1)
		end
		local want = repeatMode and "repeat" or true
		if storyWanted ~= want then
			setting("storyAuto", want)
			storyWanted = want
		end
		local r, e = call(R.Story, "start", stage, diff)
		if type(r) == "table" and r.ok then
			stats.storyStarts += 1
			status.note = ("story stage %d (difficulty %d)"):format(stage, diff)
			log("OK", ("story started: stage %d, difficulty %d (%s)"):format(stage, diff, CFG.storyMode))
		else
			backoff.story = os.clock() + 20
			log("WARN", "story start failed: " .. msgOf(r, e))
		end
	end

	local function startRaid(d)
		setting("raidAuto", false)
		local diffIdx = table.find(raidDiffOptions, CFG.raidDiff) or 1
		local c, e = call(R.Raid, "create", diffIdx, CFG.raidBoss)
		if not (type(c) == "table" and c.ok) then
			backoff.raid = os.clock() + 60
			log("WARN", "raid create failed: " .. msgOf(c, e))
			return
		end
		local s, e2 = call(R.Raid, "start")
		if type(s) == "table" and s.ok then
			raidStartWins = tonumber(d.raidWins) or 0
			raidStartedAt = os.clock()
			log("OK", ("raid started: %s (%s)"):format(CFG.raidBoss, CFG.raidDiff))
		else
			call(R.Raid, "leave")
			backoff.raid = os.clock() + 60
			log("WARN", "raid start failed: " .. msgOf(s, e2))
		end
	end

	local function startRush()
		local id = "bijuu"
		pcall(function()
			id = M.BossRush.Rushes[1].id or id
		end)
		local r, e = call(R.Rush, "start", id)
		if type(r) == "table" and r.ok then
			rushStartedAt = os.clock()
			status.rushReadyAt = os.clock() + (tonumber(M.BossRush.Cooldown) or 3600) + 15
			stats.rushes += 1
			log("OK", "boss rush started: " .. id)
		else
			status.rushReadyAt = os.clock() + 300
			log("WARN", "boss rush start failed: " .. msgOf(r, e))
		end
	end

	local function worldBossDue()
		if not CFG.wb or os.clock() < backoff.wb then
			return false
		end
		if os.clock() - wbViewAt > 20 then
			wbViewAt = os.clock()
			local v = call(R.WorldBoss, "view")
			if type(v) == "table" and v.ok then
				wbView = v
			end
		end
		local v = wbView
		if v and v.up and not v.dead and (tonumber(v.hp) or 1) > 0 then
			status.wbNote = "boss is up"
			return true
		end
		status.wbNote = v and (v.dead and "boss is dead" or not v.up and "boss is not up" or "waiting") or "no data"
		return false
	end

	task.spawn(function()
		while STATE.alive() and not stopped do
			task.wait(1)
			local ok, err = pcall(function()
				local d = data()
				if not d then
					return
				end
				local mode = currentMode()
				if mode ~= lastMode then
					-- a raid just ended: count the result from the account counter
					if lastMode == "raid" then
						if (tonumber(d.raidWins) or 0) > raidStartWins then
							stats.raidWins += 1
							raidFailStreak = 0
							log("OK", "raid won")
						else
							stats.raidLosses += 1
							raidFailStreak += 1
							log("WARN", ("raid lost (%d in a row)"):format(raidFailStreak))
							if raidFailStreak >= CFG.raidStopAfter then
								status.raidPausedUntil = os.clock() + CFG.raidPauseMin * 60
								raidFailStreak = 0
								log("WARN", ("raids paused for %d min - the team is too weak for %s %s"):format(CFG.raidPauseMin, CFG.raidBoss, CFG.raidDiff))
							end
						end
					end
					lastMode = mode
				end
				status.mode = mode
				if not CFG.enabled then
					status.note = "master switch is OFF"
					return
				end

				-- standing settings
				if CFG.farm and d.auto ~= true then
					setting("auto", true)
				end
				if CFG.speed and mode ~= "raid" then
					local okS, mx = pcall(M.Defs.MaxSpeed, d)
					if okS and type(mx) == "number" and d.speed ~= mx then
						setting("speed", mx)
					end
				end

				-- safety nets: a result screen that never closes
				if mode == "raid" and raidStartedAt > 0 and os.clock() - raidStartedAt > 180 then
					log("WARN", "raid result screen stuck - leaving")
					leaveCurrent("raid")
					return
				end
				if mode == "rush" and rushStartedAt > 0 and os.clock() - rushStartedAt > 900 then
					log("WARN", "boss rush stuck - leaving")
					leaveCurrent("rush")
					return
				end
				if mode == "other" then
					status.note = "another game mode is running - waiting"
					return
				end

				-- what should run now (priority: world boss > raid > boss rush > story > farm)
				local want = "farm"
				if os.clock() >= wbBusyUntil and worldBossDue() then
					want = "wb"
				elseif CFG.raid and os.clock() >= status.raidPausedUntil and os.clock() >= backoff.raid then
					want = "raid"
				elseif CFG.rush and os.clock() >= status.rushReadyAt and os.clock() >= backoff.rush then
					want = "rush"
				elseif CFG.story and os.clock() >= backoff.story then
					want = "story"
				end

				if want == "wb" then
					if mode ~= "farm" then
						leaveCurrent(mode)
					end
					local r, e = call(R.WorldBoss, "fight")
					if type(r) == "table" and r.ok then
						stats.bossFights += 1
						wbBusyUntil = os.clock() + 45
						wbViewAt = 0
						log("OK", "world boss fight started")
					else
						backoff.wb = os.clock() + 30
						log("WARN", "world boss fight failed: " .. msgOf(r, e))
					end
				elseif want == "raid" then
					if mode == "raid" then
						status.note = "raid running"
						return
					end
					if mode ~= "farm" then
						leaveCurrent(mode)
					end
					startRaid(d)
				elseif want == "rush" then
					if mode == "rush" then
						status.note = "boss rush running"
						return
					end
					if mode ~= "farm" then
						leaveCurrent(mode)
					end
					startRush()
				elseif want == "story" then
					if mode == "story" then
						status.note = "story running"
						return
					end
					if mode == "farm" then
						startStory(d)
					else
						-- raid/rush result screens close on their own; do not cut them short
						status.note = mode .. " finishing"
					end
				else
					if mode == "farm" then
						status.note = "farming waves"
					elseif mode == "story" and not CFG.story then
						leaveCurrent("story")
					end
				end
			end)
			if not ok then
				stats.errors += 1
				log("ERR", "scheduler: " .. tostring(err))
			end
		end
	end)

	------------------------------------------------------------ summon
	task.spawn(function()
		local freeAt = 0
		local lastWarn = 0
		while STATE.alive() and not stopped do
			task.wait(0.4)
			local ok, err = pcall(function()
				if not CFG.enabled or not CFG.summon then
					status.summonNote = "off"
					return
				end
				local d = data()
				if not d then
					return
				end
				local id = CFG.banner ~= "Standard" and bannerId[CFG.banner] or nil
				local now = M.BannerUI.Now()
				if id and not M.Defs.BannerLive(M.Defs.BannerById[id], now) then
					status.summonNote = "banner ended"
					return
				end
				local featured = nil
				if not id then
					featured = M.BannerUI.FeaturedNow() or nil
				end
				local tier = M.BannerUI.TierId()

				-- free summon (never costs gems)
				if CFG.free and os.clock() >= freeAt then
					local left = M.Defs.FreeLeft(d, now)
					if type(left) == "number" and left <= 0 then
						local r, e = call(R.Roll, 10, id, "free", featured, nil)
						freeAt = os.clock() + 20
						if type(r) == "table" and r.ok then
							stats.pulls += 10
							log("OK", "free summon x10 done")
						else
							log("WARN", "free summon: " .. msgOf(r, e))
						end
						return
					end
				end

				local count = CFG.batch
				if CFG.sessionMax > 0 and stats.pulls >= CFG.sessionMax then
					status.summonNote = "session limit reached"
					return
				end
				local cost = M.Defs.SummonCost(d, count, nil, M.BannerUI.Tier())
				if type(cost) ~= "number" then
					status.summonNote = "cost unknown"
					return
				end
				local gems = tonumber(d.gems) or 0
				if gems - cost < CFG.keepGems then
					status.summonNote = ("waiting for gems (need %s + keep %s)"):format(fmt(cost), fmt(CFG.keepGems))
					task.wait(2)
					return
				end
				status.summonNote = "summoning x" .. count
				local r, e = call(R.Roll, count, id, nil, featured, tier)
				if type(r) == "table" and r.ok and type(r.results) == "table" then
					stats.pulls += count
					stats.gemsSpent += cost
					local best, new = 0, 0
					for _, x in ipairs(r.results) do
						local def = M.Defs.Chars[x.key]
						best = math.max(best, def and def.rarity or 0)
						if x.new then
							new += 1
						end
					end
					stats.newFighters += new
					if new > 0 or best >= 5 then
						log("OK", ("summon x%d: %d new, best rarity %d"):format(count, new, best))
					end
					pcall(function()
						M.UI.RebuildCards()
					end)
					task.wait((tonumber(M.Defs.SummonWait(count)) or 1) + 0.2)
				else
					local m = msgOf(r, e)
					if m:lower():find("too fast", 1, true) then
						task.wait(1)
					else
						if os.clock() - lastWarn > 10 then
							lastWarn = os.clock()
							log("WARN", "summon failed: " .. m)
						end
						task.wait(5)
					end
				end
			end)
			if not ok then
				stats.errors += 1
				log("ERR", "summon: " .. tostring(err))
				task.wait(3)
			end
		end
	end)

	------------------------------------------------------------ gems: claim everything
	task.spawn(function()
		local lastAll, lastExtra = 0, 0
		while STATE.alive() and not stopped do
			task.wait(2)
			if CFG.enabled and CFG.claim then
				local ok, err = pcall(function()
					if os.clock() - lastAll >= 60 then
						lastAll = os.clock()
						local r = call(R.Claim, "all")
						if type(r) == "table" and r.ok and type(r.reward) == "table" then
							local g = tonumber(r.reward.gems) or 0
							stats.claimedGems += g
							if g > 0 then
								log("OK", ("claimed rewards: +%s gems"):format(fmt(g)))
							end
						end
					end
					if os.clock() - lastExtra >= 300 then
						lastExtra = os.clock()
						for _, k in ipairs({ "daily", "bonus", "offline" }) do
							local r = call(R.Claim, k)
							if type(r) == "table" and r.ok and type(r.reward) == "table" then
								local g = tonumber(r.reward.gems) or 0
								stats.claimedGems += g
								log("OK", ("claimed %s: +%s gems"):format(k, fmt(g)))
							end
							task.wait(0.4)
						end
					end
				end)
				if not ok then
					stats.errors += 1
					log("ERR", "claim: " .. tostring(err))
				end
			end
		end
	end)


	------------------------------------------------------------ heroes: scrolls, awaken, medals, duplicates
	local heroNote = "-"
	local heroBackoff = {} -- [action..key] = os.clock() until which the server said no
	local function heroKeys(d)
		local keys = {}
		if CFG.lvlWho == "All owned" then
			if type(d.owned) == "table" then
				for k in pairs(d.owned) do
					keys[#keys + 1] = k
				end
			end
			table.sort(keys)
		elseif type(d.team) == "table" then
			for _, k in ipairs(d.team) do
				if type(k) == "string" then
					keys[#keys + 1] = k
				end
			end
		end
		return keys
	end
	task.spawn(function()
		while STATE.alive() and not stopped do
			task.wait(3)
			local ok, err = pcall(function()
				if not CFG.enabled or not (CFG.lvl or CFG.awaken or CFG.medals or CFG.dupes) then
					heroNote = "off"
					return
				end
				local d = data()
				if not d then
					return
				end
				local mode = status.mode
				if mode == "raid" or mode == "rush" then
					return
				end
				local keys = heroKeys(d)
				-- lowest level first
				local lvOf = {}
				for _, k in ipairs(keys) do
					local okL, lv, cap = pcall(M.Defs.LevelOf, d, k)
					lvOf[k] = { okL and tonumber(lv) or 1, okL and tonumber(cap) or 1 }
				end
				table.sort(keys, function(a, b)
					return lvOf[a][1] < lvOf[b][1]
				end)
				for _, k in ipairs(keys) do
					if stopped or not CFG.enabled then
						return
					end
					local lv, cap = lvOf[k][1], lvOf[k][2]
					local target = CFG.lvlTarget > 0 and math.min(CFG.lvlTarget, cap) or cap
					if CFG.lvl and lv < target and type(d.scrolls) == "table" then
						for _, sid in ipairs({ "s", "m", "l" }) do
							local have = tonumber(d.scrolls[sid]) or 0
							if have > 0 then
								local r, e = call(R.Level, "scroll", k, sid, math.min(have, 10))
								if type(r) == "table" and r.ok then
									stats.scrollsUsed += tonumber(r.used) or 0
									d.scrolls = r.scrolls or d.scrolls
									d.lv = d.lv or {}
									d.lv[k] = r.lv or d.lv[k]
									d.cxp = d.cxp or {}
									d.cxp[k] = (tonumber(r.cxp) or 0) > 0 and r.cxp or nil
									heroNote = ("leveled %s to %s"):format(k, tostring(r.lv))
									task.wait(0.3)
								else
									heroBackoff["scroll" .. k] = os.clock() + 30
									log("WARN", ("scroll on %s: %s"):format(k, msgOf(r, e)))
								end
								break
							end
						end
					end
					if lv >= cap and cap < (tonumber(M.Balance and M.Balance.AwakenedMaxLevel) or 1e9) then
						if CFG.medals and os.clock() >= (heroBackoff["medal" .. k] or 0) then
							local r, e = call(R.Evolve, k, "craftmedal")
							if type(r) == "table" and r.ok then
								stats.medalsCrafted += 1
								log("OK", "medal crafted for " .. k)
							else
								heroBackoff["medal" .. k] = os.clock() + 120
							end
						end
						if CFG.awaken and os.clock() >= (heroBackoff["evo" .. k] or 0) then
							local r, e = call(R.Evolve, k)
							if type(r) == "table" and r.ok then
								stats.awakened += 1
								log("OK", "awakened " .. k)
							else
								heroBackoff["evo" .. k] = os.clock() + 120
							end
						end
					end
					if CFG.dupes and type(d.dupes) == "table" and (tonumber(d.dupes[k]) or 0) > 0 and os.clock() >= (heroBackoff["dupe" .. k] or 0) then
						local r, e = call(R.Level, "dupe", k)
						if type(r) == "table" and r.ok then
							stats.dupesApplied += 1
							-- the client table is not refreshed by this call: keep the count honest locally
							d.dupes[k] = math.max(0, (tonumber(d.dupes[k]) or 1) - 1)
							heroBackoff["dupe" .. k] = os.clock() + 2
							log("OK", "duplicates applied to " .. k)
						else
							heroBackoff["dupe" .. k] = os.clock() + 120
						end
					end
				end
			end)
			if not ok then
				stats.errors += 1
				log("ERR", "heroes: " .. tostring(err))
			end
		end
	end)



	------------------------------------------------------------ team: a logical line-up
	-- Power = the game's own PWR number (Meta.Power(Meta.FighterStats)). Gear is left out of the comparison so heroes that
	-- already wear it are not favoured. Roles come from Balance.RoleOf: tank / balanced / dps / support / healer.
	local teamNote = "-"
	local lastTeamChange = 0
	local ROLE_ORDER = { tank = 1, balanced = 2, dps = 3, support = 4, healer = 5 }
	local function copyTable(t)
		local c = {}
		for k, v in pairs(t) do
			c[k] = v
		end
		return c
	end
	local function rankHeroes(d)
		local d2 = copyTable(d)
		d2.lv = copyTable(type(d.lv) == "table" and d.lv or {})
		d2.equip = {}
		local list = {}
		for k in pairs(d.owned) do
			local def = M.Defs.Chars[k]
			if def then
				if CFG.teamStyle == "Best potential" then
					local okL, _, cap = pcall(M.Defs.LevelOf, d, k)
					if okL and tonumber(cap) then
						d2.lv[k] = cap
					end
				end
				local ok, st = pcall(M.Meta.FighterStats, d2, k)
				local okP, pw = false, 0
				if ok and type(st) == "table" then
					okP, pw = pcall(M.Meta.Power, st)
				end
				if okP and tonumber(pw) then
					list[#list + 1] = { k = k, p = tonumber(pw), role = M.Balance.RoleOf(def) }
				end
			end
		end
		table.sort(list, function(a, b)
			return a.p > b.p
		end)
		return list
	end
	local function pickTeam(list)
		local chosen, used = {}, {}
		if #list == 0 then
			return chosen
		end
		local floor_ = list[1].p * 0.5 -- a tank/healer far weaker than the best hero would just die
		local function best(role)
			for _, h in ipairs(list) do
				if h.role == role and h.p >= floor_ then
					return h
				end
			end
		end
		local function add(h)
			if h and not used[h.k] and #chosen < 4 then
				used[h.k] = true
				chosen[#chosen + 1] = h
			end
		end
		add(best("tank"))
		add(best("healer"))
		local supportUsed = false
		for _, h in ipairs(list) do
			if #chosen >= 4 then
				break
			end
			if not used[h.k] and h.role ~= "tank" and h.role ~= "healer" and not (h.role == "support" and supportUsed) then
				add(h)
				if h.role == "support" then
					supportUsed = true
				end
			end
		end
		for _, h in ipairs(list) do -- tiny roster: fill with whatever is left
			add(h)
		end
		table.sort(chosen, function(a, b)
			local ra, rb = ROLE_ORDER[a.role] or 2, ROLE_ORDER[b.role] or 2
			if ra ~= rb then
				return ra < rb
			end
			return a.p > b.p
		end)
		return chosen
	end
	local teamCheckAt = 0
	task.spawn(function()
		while STATE.alive() and not stopped do
			task.wait(15)
			local ok, err = pcall(function()
				if not CFG.enabled or not CFG.team then
					teamCheckAt = 0
					teamNote = "off"
					return
				end
				if status.mode == "raid" or status.mode == "rush" or status.mode == "other" then
					return
				end
				if os.clock() - lastTeamChange < CFG.teamEveryMin * 60 and lastTeamChange > 0 then
					return
				end
				if os.clock() < teamCheckAt then
					return
				end
				local d = data()
				if not d or type(d.owned) ~= "table" or type(d.team) ~= "table" then
					return
				end
				teamCheckAt = os.clock() + 60 -- ranking 55 heroes once a minute is plenty
				local list = rankHeroes(d)
				local powerOf, roleOf = {}, {}
				for _, h in ipairs(list) do
					powerOf[h.k], roleOf[h.k] = h.p, h.role
				end
				local newTeam = pickTeam(list)
				if #newTeam == 0 then
					return
				end
				local curSet, curTotal, curHeal, curTank = {}, 0, false, false
				for _, k in ipairs(d.team) do
					curSet[k] = true
					curTotal += powerOf[k] or 0
					curHeal = curHeal or roleOf[k] == "healer"
					curTank = curTank or roleOf[k] == "tank"
				end
				local newTotal, newKeys, same, newHeal, newTank = 0, {}, #newTeam == #d.team, false, false
				for _, h in ipairs(newTeam) do
					newTotal += h.p
					newKeys[#newKeys + 1] = h.k
					newHeal = newHeal or h.role == "healer"
					newTank = newTank or h.role == "tank"
					if not curSet[h.k] then
						same = false
					end
				end
				if same then
					teamNote = ("team is already the best line-up (%s)"):format(table.concat(newKeys, ", "))
					return
				end
				local better = newTotal >= curTotal * 1.10
				local roleFix = CFG.teamStyle == "Strongest now" and ((newHeal and not curHeal) or (newTank and not curTank)) and newTotal >= curTotal * 0.85
				if not (better or roleFix) then
					teamNote = ("keeping the team: new line-up is only %d%% of its power"):format(math.floor(newTotal / math.max(1, curTotal) * 100))
					return
				end
				pcall(function()
					R.SetTeam:FireServer(newKeys)
				end)
				d.team = table.clone(newKeys)
				if type(d.teams) == "table" then
					d.teams[d.teamSlot or 1] = table.clone(newKeys)
				end
				lastTeamChange = os.clock()
				stats.teamChanges += 1
				teamNote = "team: " .. table.concat(newKeys, ", ")
				log("OK", ("team changed to %s (power %d -> %d, %s)"):format(table.concat(newKeys, "/"), curTotal, newTotal, CFG.teamStyle))
			end)
			if not ok then
				stats.errors += 1
				log("ERR", "team: " .. tostring(err))
			end
		end
	end)

	------------------------------------------------------------ gear: best unworn pieces on the chosen heroes
	-- score is a heuristic (rarity x level bonus x roll quality), the game's own sort is a local function
	local function gearScore(p)
		local okq, q = pcall(M.Equip.Quality, p)
		q = okq and tonumber(q) or 0
		local rm = (type(M.Equip.RarityMult) == "table" and M.Equip.RarityMult[p.r]) or p.r or 1
		return rm * (1 + (tonumber(M.Meta.GearLevelBonus) or 0.2) * (p.l or 0)) * (0.5 + q)
	end
	local gearBackoff = {}
	local gearNote = "-"
	task.spawn(function()
		while STATE.alive() and not stopped do
			task.wait(8)
			local ok, err = pcall(function()
				if not CFG.enabled or not CFG.gear then
					gearNote = "off"
					return
				end
				if status.mode == "raid" or status.mode == "rush" then
					return
				end
				local d = data()
				if not d or type(d.gear) ~= "table" then
					return
				end
				local slots = tonumber(M.Meta.GearSlots) or 2
				local eq = type(d.equip) == "table" and d.equip or {}
				-- with Auto team ON the heroes that left the team give their gear back
				if CFG.team and CFG.lvlWho == "Team" then
					local inTeam = {}
					for _, k in ipairs(heroKeys(d)) do
						inTeam[k] = true
					end
					local freed = false
					for hero, arr in pairs(eq) do
						if not inTeam[hero] and type(arr) == "table" then
							for slot = 1, slots do
								local id = arr[slot]
								if type(id) == "string" and id ~= "" and os.clock() >= (gearBackoff["free" .. hero .. slot] or 0) then
									local r, e = call(R.Gear, "unequip", hero, slot)
									if type(r) == "table" and r.ok then
										stats.gearFreed += 1
										freed = true
										log("OK", ("gear: took %s off %s (not in the team)"):format(tostring(d.gear[id] and d.gear[id].t), hero))
									else
										gearBackoff["free" .. hero .. slot] = os.clock() + 120
										log("WARN", ("gear unequip %s slot %d: %s"):format(hero, slot, msgOf(r, e)))
									end
									task.wait(0.4)
								end
							end
						end
					end
					if freed then
						task.wait(12)
						return
					end
				end
				local worn = {}
				for _, arr in pairs(eq) do
					if type(arr) == "table" then
						for _, id in pairs(arr) do
							if type(id) == "string" and id ~= "" then
								worn[id] = true
							end
						end
					end
				end
				local free = {}
				for id, p in pairs(d.gear) do
					if not worn[id] and type(p) == "table" and M.Equip.Is(p) then
						free[#free + 1] = { id = id, t = p.t, s = gearScore(p) }
					end
				end
				table.sort(free, function(a, b)
					return a.s > b.s
				end)
				local changed = 0
				for _, hero in ipairs(heroKeys(d)) do
					local cur = {}
					for i = 1, slots do
						cur[i] = type(eq[hero]) == "table" and eq[hero][i] or ""
					end
					for slot = 1, slots do
						if stopped or not CFG.enabled then
							return
						end
						local curId = cur[slot]
						local curP = curId ~= "" and d.gear[curId] or nil
						local curS = curP and gearScore(curP) or -1
						local other = cur[slot == 1 and 2 or 1]
						local otherT = other and other ~= "" and d.gear[other] and d.gear[other].t or nil
						local pickIdx
						for i, f in ipairs(free) do
							if f.s > curS * 1.001 and f.t ~= otherT then
								pickIdx = i
								break
							end
						end
						if pickIdx and os.clock() >= (gearBackoff[hero .. slot] or 0) then
							local f = free[pickIdx]
							local r, e = call(R.Gear, "equip", hero, slot, f.id)
							if type(r) == "table" and r.ok then
								table.remove(free, pickIdx)
								if curP then
									free[#free + 1] = { id = curId, t = curP.t, s = curS }
									table.sort(free, function(a, b)
										return a.s > b.s
									end)
								end
								cur[slot] = f.id
								changed += 1
								stats.gearEquipped += 1
								gearNote = ("%s slot %d <- %s"):format(hero, slot, f.id)
								log("OK", ("gear: %s slot %d now wears %s"):format(hero, slot, tostring(d.gear[f.id] and d.gear[f.id].t)))
								task.wait(0.4)
							else
								gearBackoff[hero .. slot] = os.clock() + 60
								log("WARN", ("gear equip %s slot %d: %s"):format(hero, slot, msgOf(r, e)))
							end
						end
					end
				end
				if changed == 0 then
					gearNote = "everything best is worn"
				else
					task.wait(12) -- the client copy of the equipment table refreshes a moment later
				end
			end)
			if not ok then
				stats.errors += 1
				log("ERR", "gear: " .. tostring(err))
			end
		end
	end)

	------------------------------------------------------------ gear upkeep: upgrades and junk sale
	local upkeepNote = "-"
	local upBackoff = {}
	task.spawn(function()
		while STATE.alive() and not stopped do
			task.wait(10)
			local ok, err = pcall(function()
				if not CFG.enabled or not (CFG.gearUpgrade or CFG.gearSell) then
					upkeepNote = "off"
					return
				end
				if status.mode == "raid" or status.mode == "rush" then
					return
				end
				local d = data()
				if not d or type(d.gear) ~= "table" then
					return
				end
				local eq = type(d.equip) == "table" and d.equip or {}
				local worn = {}
				for hero, arr in pairs(eq) do
					if type(arr) == "table" then
						for _, id in pairs(arr) do
							if type(id) == "string" and id ~= "" then
								worn[id] = hero
							end
						end
					end
				end
				if CFG.gearUpgrade then
					local maxL = tonumber(M.Meta.GearMaxLevel) or 5
					local inTeam = {}
					for _, k in ipairs(type(d.team) == "table" and d.team or {}) do
						inTeam[k] = true
					end
					local done = 0
					for id, hero in pairs(worn) do
						local p = d.gear[id]
						if p and inTeam[hero] and (tonumber(p.l) or 0) < maxL and done < 6 and os.clock() >= (upBackoff[id] or 0) then
							local okc, cost = pcall(M.Meta.UpgradeCost, { t = p.t, r = p.r, l = (tonumber(p.l) or 0) + 1, s = p.s })
							cost = tonumber(cost)
							if okc and cost and (tonumber(d.gems) or 0) - cost >= CFG.keepGems then
								local r, e = call(R.Gear, "upgrade", id)
								if type(r) == "table" and r.ok then
									p.l = (tonumber(p.l) or 0) + 1
									d.gems = (tonumber(d.gems) or 0) - cost
									stats.gearUpgrades += 1
									done += 1
									upkeepNote = ("upgraded %s to +%d"):format(tostring(p.t), p.l)
									log("OK", ("gear: %s -> +%d (%s gems)"):format(tostring(p.t), p.l, fmt(cost)))
								else
									upBackoff[id] = os.clock() + 300
									log("WARN", ("gear upgrade %s: %s"):format(id, msgOf(r, e)))
								end
								task.wait(0.5)
							end
						end
					end
				end
				if CFG.gearSell then
					local count = 0
					for _ in pairs(d.gear) do
						count += 1
					end
					if count >= CFG.sellBagAt then
						local slots = tonumber(M.Meta.GearSlots) or 2
						local free = {}
						for id, p in pairs(d.gear) do
							if not worn[id] and not p.lk then
								free[#free + 1] = { id = id, p = p, s = gearScore(p) }
							end
						end
						table.sort(free, function(a, b)
							return a.s > b.s
						end)
						local ids = {}
						for i = slots * 4 + 1, #free do -- the best spares stay in the bag
							local f = free[i]
							local rar = tonumber(f.p.r) or 1
							if rar <= CFG.sellMaxRarity and rar < 4 then
								ids[#ids + 1] = f.id
								if #ids >= 25 then
									break
								end
							end
						end
						if #ids > 0 then
							local r, e = call(R.Gear, "salvagemany", ids)
							if type(r) == "table" and r.ok and type(r.extra) == "table" then
								stats.gearSold += tonumber(r.extra.n) or #ids
								stats.soldGems += tonumber(r.extra.gems) or 0
								upkeepNote = ("sold %d pieces"):format(tonumber(r.extra.n) or #ids)
								log("OK", ("gear: sold %d junk pieces (+%s gems), bag was %d/100"):format(tonumber(r.extra.n) or #ids, fmt(r.extra.gems), count))
								task.wait(6)
							else
								log("WARN", "gear sale: " .. msgOf(r, e))
								task.wait(60)
							end
						else
							upkeepNote = ("bag %d/100, nothing to sell"):format(count)
						end
					else
						upkeepNote = ("bag %d/100 (sells at %d)"):format(count, CFG.sellBagAt)
					end
				end
			end)
			if not ok then
				stats.errors += 1
				log("ERR", "gear upkeep: " .. tostring(err))
			end
		end
	end)

	------------------------------------------------------------ reconnect after a kick
	local TeleportService = game:GetService("TeleportService")
	local rejoining = false
	local function tryRejoin(why)
		if rejoining or not CFG.reconnect or stopped then
			return
		end
		rejoining = true
		log("WARN", ("disconnect prompt (%s) - rejoining in 8 s"):format(why))
		task.wait(8)
		stats.reconnects += 1
		pcall(function()
			TeleportService:Teleport(game.PlaceId, LP)
		end)
		task.wait(45)
		rejoining = false
	end
	task.spawn(function()
		local ok, err = pcall(function()
			local gui = game:GetService("CoreGui"):WaitForChild("RobloxPromptGui", 10)
			local overlay = gui and gui:WaitForChild("promptOverlay", 10)
			if overlay then
				STATE.connect(overlay.ChildAdded, function(c)
					if c.Name == "ErrorPrompt" then
						task.spawn(tryRejoin, "error prompt")
					end
				end)
			end
		end)
		if not ok then
			log("WARN", "reconnect watcher not attached: " .. tostring(err))
		end
	end)

	------------------------------------------------------------ low-power mode
	local lowOn = false
	local lowApplied = 0
	local function applyLow(on)
		if on then
			pcall(function() RunService:Set3dRenderingEnabled(false) end)
			pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
			pcall(function() setfpscap(CFG.lowFps) end)
			lowApplied = CFG.lowFps
		else
			pcall(function() RunService:Set3dRenderingEnabled(true) end)
			pcall(function() setfpscap(60) end)
			lowApplied = 0
		end
		lowOn = on
	end
	task.spawn(function()
		while STATE.alive() and not stopped do
			task.wait(2)
			if CFG.lowPower ~= lowOn or (lowOn and lowApplied ~= CFG.lowFps) then
				applyLow(CFG.lowPower)
				log("INFO", CFG.lowPower and ("low-power mode ON (%d fps, 3D off)"):format(CFG.lowFps) or "low-power mode OFF")
			end
		end
	end)

	------------------------------------------------------------ anti-AFK
	STATE.connect(LP.Idled, function()
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end)

	------------------------------------------------------------ UI
	ui = CreateWindow({ title = "osamahub", subtitle = "Anime Pixel Legends", guiName = "OsamaHubUI_APL", discord = "discord.gg/bXEmKqywD2", onClose = function() unload() end })
	local tMain = ui:Tab("Play", "farm")
	local tBoss = tMain -- bosses live on the Play tab
	local tSum = ui:Tab("Summon", "shop")
	local tHero = ui:Tab("Heroes", "gear")
	local tGem = ui:Tab("Growth", "home")
	local tLog = ui:Tab("Logger", "chat")

	local H = {} -- control handles, used by the AFK preset
	tMain:Section("Status")
	local info = tMain:Info({ text = "...", height = 150 })
	tMain:Section("Main")
	H.enabled = tMain:Toggle({ name = "Enable Script", description = "Master switch. Nothing runs while this is off.", value = CFG.enabled, callback = function(v)
		CFG.enabled = v
		log("INFO", "master switch " .. (v and "ON" or "OFF"))
	end })
	H.farm = tMain:Toggle({ name = "Auto Farm", description = "Keeps auto-battle on.", value = CFG.farm, callback = function(v) CFG.farm = v end })
	H.speed = tMain:Toggle({ name = "Max Speed", description = "Uses the fastest battle speed you have unlocked.", value = CFG.speed, callback = function(v) CFG.speed = v end })
	tMain:Buttons({ { name = "AFK Preset (Everything On)", primary = true, callback = function()
		local on = { "enabled", "farm", "speed", "story", "wb", "summon", "free", "claim", "lvl", "awaken", "medals", "dupes", "gear", "team", "gearUpgrade", "reconnect" }
		for _, k in ipairs(on) do
			if H[k] then
				H[k]:Set(true)
			else
				CFG[k] = true
			end
		end
		if H.keep then
			H.keep:Set(math.max(CFG.keepGems, 3000))
		else
			CFG.keepGems = math.max(CFG.keepGems, 3000)
		end
		CFG.lvlWho = "Team"
		ui:Toast("AFK preset", "On: farm, story, world boss, summon (keeps 3000 gems), claim, levels, gear, team. Raids and boss rush stay off.", 5)
		log("INFO", "AFK preset applied")
	end } })
	tMain:Section("Story")
	H.story = tMain:Toggle({ name = "Auto Story", description = "Plays the next stage automatically.", value = CFG.story, callback = function(v)
		CFG.story = v
		storyWanted = nil
		if not v then
			setting("storyAuto", false)
		end
	end })
	tMain:Dropdown({ name = "Story Mode", options = { "Next stage", "Repeat stage" }, value = CFG.storyMode, callback = function(v)
		CFG.storyMode = v
		storyWanted = nil
	end })

	tMain:Section("Utility")
	H.reconnect = tMain:Toggle({ name = "Auto Reconnect", description = "Rejoins after a disconnect. Put the script in AutoExec to restart it.", value = CFG.reconnect, callback = function(v) CFG.reconnect = v end })
	H.lowPower = tMain:Toggle({ name = "Low Power Mode", description = "Turns 3D off and caps FPS. The screen goes dark, the game keeps running.", value = CFG.lowPower, callback = function(v) CFG.lowPower = v end })
	tMain:Slider({ name = "FPS Cap", min = 5, max = 60, step = 1, value = CFG.lowFps, suffix = " fps", callback = function(v) CFG.lowFps = v end })
	tBoss:Section("World Boss")
	H.wb = tBoss:Toggle({ name = "Auto World Boss", description = "Fights the world boss whenever it is up.", value = CFG.wb, callback = function(v) CFG.wb = v end })
	tBoss:Section("Raid")
	tBoss:Toggle({ name = "Auto Raid", description = "Runs solo raids. Pauses itself after repeated losses.", value = CFG.raid, callback = function(v)
		CFG.raid = v
		raidFailStreak = 0
	end })
	tBoss:Dropdown({ name = "Raid Boss", options = raidOptions, value = CFG.raidBoss, callback = function(v) CFG.raidBoss = v end })
	tBoss:Dropdown({ name = "Raid Difficulty", options = raidDiffOptions, value = CFG.raidDiff, callback = function(v) CFG.raidDiff = v end })
	tBoss:Slider({ name = "Pause After Losses", min = 1, max = 10, step = 1, value = CFG.raidStopAfter, callback = function(v) CFG.raidStopAfter = v end })
	tBoss:Slider({ name = "Pause Length", min = 1, max = 240, step = 1, value = CFG.raidPauseMin, suffix = " min", callback = function(v) CFG.raidPauseMin = v end })
	tBoss:Buttons({ { name = "Resume Raids", callback = function()
		status.raidPausedUntil = 0
		raidFailStreak = 0
		backoff.raid = 0
		ui:Toast("Raid", "Raid pause cleared", 2)
	end } })
	tBoss:Section("Boss Rush")
	tBoss:Toggle({ name = "Auto Boss Rush", description = "Starts the Tailed Beast Rush when it is ready.", value = CFG.rush, callback = function(v) CFG.rush = v end })

	tSum:Section("Summon")
	H.summon = tSum:Toggle({ name = "Auto Summon", description = "Summons with gems only.", value = CFG.summon, callback = function(v) CFG.summon = v end })
	tSum:Dropdown({ name = "Banner", options = bannerOptions, value = CFG.banner, callback = function(v) CFG.banner = v end })
	tSum:Dropdown({ name = "Summon Amount", options = { "1", "10", "50" }, value = tostring(CFG.batch), callback = function(v) CFG.batch = tonumber(v) or 10 end })
	H.keep = tSum:Slider({ name = "Keep Gems", min = 0, max = 200000, step = 500, value = math.min(CFG.keepGems, 200000), suffix = " gems", callback = function(v) CFG.keepGems = v end })
	tSum:Slider({ name = "Stop After Pulls", min = 0, max = 5000, step = 10, value = math.min(CFG.sessionMax, 5000), suffix = " (0 = no limit)", callback = function(v) CFG.sessionMax = v end })
	H.free = tSum:Toggle({ name = "Free Summon", description = "Claims the free x10 when ready.", value = CFG.free, callback = function(v) CFG.free = v end })
	tSum:Buttons({ { name = "Reset Counter", callback = function()
		stats.pulls = 0
		stats.gemsSpent = 0
	end } })

	tHero:Section("Leveling")
	H.lvl = tHero:Toggle({ name = "Auto Level", description = "Uses XP scrolls, lowest level first.", value = CFG.lvl, callback = function(v) CFG.lvl = v end })
	tHero:Dropdown({ name = "Level Heroes", options = { "Team", "All owned" }, value = CFG.lvlWho, callback = function(v) CFG.lvlWho = v end })
	tHero:Slider({ name = "Target Level", min = 0, max = 120, step = 1, value = math.min(CFG.lvlTarget, 120), suffix = " (0 = cap)", callback = function(v) CFG.lvlTarget = v end })
	tGem:Section("Awakening")
	H.awaken = tGem:Toggle({ name = "Auto Awaken", description = "Awakens heroes that reached the level cap.", value = CFG.awaken, callback = function(v) CFG.awaken = v end })
	H.medals = tGem:Toggle({ name = "Craft Medals", description = "Crafts the medals awakening needs.", value = CFG.medals, callback = function(v) CFG.medals = v end })
	H.dupes = tGem:Toggle({ name = "Apply Duplicates", description = "Uses duplicate heroes on their originals.", value = CFG.dupes, callback = function(v) CFG.dupes = v end })
	tGem:Section("Gear")
	H.gearUpgrade = tGem:Toggle({ name = "Auto Upgrade Gear", description = "Upgrades the gear your team wears, using gems.", value = CFG.gearUpgrade, callback = function(v) CFG.gearUpgrade = v end })
	tGem:Toggle({ name = "Auto Salvage Gear", description = "Salvages unworn junk when the bag is almost full.", value = CFG.gearSell, callback = function(v) CFG.gearSell = v end })
	tGem:Slider({ name = "Salvage Up To", min = 1, max = 3, step = 1, value = CFG.sellMaxRarity, format = function(v) return ({ "Common", "Rare", "Epic" })[v] or tostring(v) end, callback = function(v) CFG.sellMaxRarity = v end })
	tGem:Slider({ name = "Salvage At Bag", min = 10, max = 100, step = 5, value = CFG.sellBagAt, suffix = " / 100", callback = function(v) CFG.sellBagAt = v end })
	tHero:Section("Loadout")
	H.team = tHero:Toggle({ name = "Auto Equip Best Heroes", description = "Picks a balanced team: tank, healer, damage, max one support.", value = CFG.team, callback = function(v) CFG.team = v lastTeamChange = 0 teamCheckAt = 0 end })
	tHero:Dropdown({ name = "Hero Priority", options = { "Strongest now", "Best potential" }, value = CFG.teamStyle, callback = function(v)
		CFG.teamStyle = v
		lastTeamChange = 0
	end })
	tHero:Slider({ name = "Change Every", min = 2, max = 120, step = 1, value = CFG.teamEveryMin, suffix = " min", callback = function(v) CFG.teamEveryMin = v end })
	tHero:Section("Gear Loadout")
	H.gear = tHero:Toggle({ name = "Auto Equip Best Gear", description = "Puts the best free gear on your team.", value = CFG.gear, callback = function(v) CFG.gear = v end })
	local heroInfo = tHero:Info({ text = "...", height = 120 })
	task.spawn(function()
		while STATE.alive() and ui and not stopped do
			heroInfo:Set(("Last: <b>%s</b>\nScrolls used %d | awakened %d | medals %d | duplicates %d\nGear: <b>%s</b> | pieces equipped %d | taken off %d\nUpkeep: <b>%s</b> | upgrades %d | sold %d (+%s gems)\nTeam: <b>%s</b> | changes %d"):format(heroNote, stats.scrollsUsed, stats.awakened, stats.medalsCrafted, stats.dupesApplied, gearNote, stats.gearEquipped, stats.gearFreed, upkeepNote, stats.gearUpgrades, stats.gearSold, fmt(stats.soldGems), teamNote, stats.teamChanges))
			task.wait(1)
		end
	end)

	tGem:Section("Rewards")
	H.claim = tGem:Toggle({ name = "Auto Claim", description = "Claims quest, daily, bonus and offline rewards.", value = CFG.claim, callback = function(v) CFG.claim = v end })
	tGem:Buttons({ { name = "Claim All", primary = true, callback = function()
		task.spawn(function()
			local r, e = call(R.Claim, "all")
			if type(r) == "table" and r.ok then
				local g = type(r.reward) == "table" and tonumber(r.reward.gems) or 0
				stats.claimedGems += g
				ui:Toast("Claim", ("+%s gems"):format(fmt(g)), 3)
				log("OK", ("manual claim: +%s gems"):format(fmt(g)))
			else
				ui:Toast("Claim", msgOf(r, e), 3)
			end
		end)
	end } })

	tLog:Section("Activity log")
	local logInfo = tLog:Info({ text = "", height = 340 })
	tLog:Buttons({
		{ name = "Clear log", callback = function()
			LOG = {}
			logDirty = true
		end },
		{ name = "Copy log", primary = true, callback = function()
			local t = {}
			for _, e in ipairs(LOG) do
				t[#t + 1] = ("%s %s %s"):format(e[1], e[2], e[3])
			end
			local ok = pcall(setclipboard, table.concat(t, "\n"))
			ui:Toast("Logger", ok and "Log copied" or "Clipboard unavailable", 2)
		end },
	})

	-- live status text (reads game data only from this spawned loop)
	task.spawn(function()
		while STATE.alive() and ui and not stopped do
			local d = data() or {}
			local pause = status.raidPausedUntil > os.clock() and ("paused %dm"):format(math.ceil((status.raidPausedUntil - os.clock()) / 60)) or "ready"
			info:Set(("Master <b>%s</b> | mode <b>%s</b> | %s\nGems <b>%s</b> | wave <b>%s</b> | speed <b>%sx</b> | auto battle <b>%s</b>\nStory starts %d | raids %d won / %d lost (%s) | boss fights %d | rushes %d\nWorld boss: %s | summon: %s\nPulls %d | spent %s | new fighters %d | claimed %s gems | errors %d"):format(
				CFG.enabled and "ON" or "OFF", status.mode, status.note, fmt(d.gems), tostring(d.wave or "?"), tostring(d.speed or "?"), tostring(d.auto == true),
				stats.storyStarts, stats.raidWins, stats.raidLosses, pause, stats.bossFights, stats.rushes,
				status.wbNote, status.summonNote, stats.pulls, fmt(stats.gemsSpent), stats.newFighters, fmt(stats.claimedGems), stats.errors))
			if logDirty then
				logDirty = false
				logInfo:Set(logText(60))
			end
			task.wait(0.5)
		end
	end)

	-- settings memory: written when something changed
	task.spawn(function()
		local last = snapshot()
		while STATE.alive() and ui and not stopped do
			task.wait(1)
			local now = snapshot()
			if now ~= last then
				last = now
				pcall(function()
					local t = {}
					for k in pairs(DEFAULT_TYPES) do
						t[k] = CFG[k]
					end
					writefile(CONFIG_FILE, HttpService:JSONEncode(t))
				end)
			end
		end
	end)

	if configLoaded then
		log("INFO", ("settings loaded from %s (master %s)"):format(CONFIG_FILE, CFG.enabled and "ON" or "OFF"))
	end
	getgenv().OsamaHubAPL = { cfg = CFG, stats = stats, status = status, log = LOG }
	unload = function()
		stopped = true
		if lowOn then
			applyLow(false)
		end
		CFG.enabled = false
		pcall(function() ui:Destroy() end)
		getgenv().OsamaHubAPL = nil
		if STATE.cleanup then
			STATE.cleanup()
		end
	end
	STATE.onCleanup(function()
		stopped = true
		if lowOn then
			applyLow(false)
		end
		CFG.enabled = false
		getgenv().OsamaHubAPL = nil
		pcall(function() ui:Destroy() end)
	end)
	log("INFO", "Loaded. Turn the Master switch ON to start.")
	ui:Toast("OsamaHub", "Loaded. LeftCtrl toggles the menu.", 4)
end
main()a

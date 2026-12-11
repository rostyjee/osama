-- OsamaHub PS99 | Auto Rank
-- STATE shim: live-reload provides STATE; a plain loadstring/execute does not, so build an equivalent
local STATE = STATE
if type(STATE) ~= "table" then
	local prev = getgenv().__OsamaHubRankState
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
	getgenv().__OsamaHubRankState = STATE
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
	local old = getgenv().OsamaHubRank
	if old and old.cfg then
		for k, v in pairs(old.cfg) do
			if v == true then
				old.cfg[k] = false
			end
		end
	end
	local prev = gethui():FindFirstChild("OsamaHubUI_Rank")
	if prev then
		prev:Destroy()
	end
end


local PS99_WORLDS = { [8737899170] = 1, [16498369169] = 2, [17503543197] = 3 }
if not PS99_WORLDS[game.PlaceId] then
	warn("[OsamaHub Rank] This script is for Pet Simulator 99 worlds 1-3 (place " .. tostring(game.PlaceId) .. " is not one of them).")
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

------------------------------------------------------------------ auto rank
local function main()
	local Library = RS:WaitForChild("Library")
	local Client = Library:WaitForChild("Client")
	local SaveMod = require(Client.Save)
	local Network = require(Client.Network)
	local Directory = require(Library.Directory)
	local Quests = require(Library.Types.Quests)
	local RankCmds = require(Client.RankCmds)
	local AutoFarm = require(Client.AutoFarmCmds)
	local EggCmds = require(Client.EggCmds)
	local ZoneCmds = require(Client.ZoneCmds)
	local TeleportMap = require(Client.TeleportMapCmds)
	local InstancingCmds = require(Client.InstancingCmds)
	local MapCmds = require(Client.MapCmds)
	local NetFolder = RS:WaitForChild("Network")

	-- goal type names (Types.Quests.Goals enum, read live)
	local GN = {}
	for k, v in pairs(Quests.Goals) do
		if type(v) == "number" then
			GN[v] = tostring(k)
		end
	end
	local function gname(t)
		return GN[t] or ("TYPE_" .. tostring(t))
	end

	local stats = { hatched = 0, claimed = 0, completed = 0, itemsUsed = 0, started = os.clock() }

	------------------------------------------------------------ config
	local CFG = {
		enabled = false, -- master switch for the planner
		claim = true, -- auto claim rank rewards / rank up
		farm = true, -- allow AutoFarm based goals
		hatch = true, -- allow egg based goals
		teleport = true, -- allow zone teleports
		hatchAmount = 51,
		antiAfk = true,
		useItems = true, -- use inventory items (jars, comets) for matching goals
		swarm = false, -- EXPERIMENTAL: assign all pets to nearby breakables via Breakables_JoinPetBulk
		swarmHz = 8,
		hideEgg = true, -- hide the egg opening animation while auto hatching
		machines = true, -- gold / rainbow / enchant / potion machines for matching goals
	}

	-- Goal kinds. farm = progresses while the game's own AutoFarm breaks things in the best zone.
	-- egg = progresses by hatching the best egg. Everything else is reported but not automated.
	local KIND = {}
	for _, n in ipairs({ "BREAKABLE", "CURRENT_BREAKABLE", "DIAMOND_BREAKABLE", "CURRENCY", "COMET", "BEST_COMET", "COIN_JAR", "BEST_COIN_JAR", "MINI_CHEST", "BEST_MINI_CHEST", "BEST_SUPERIOR_MINI_CHEST", "SUPERIOR_MINI_CHEST" }) do
		KIND[n] = "farm"
	end
	for _, n in ipairs({ "EGG", "BEST_EGG", "GOLD_PET", "BEST_GOLD_PET", "RAINBOW_PET", "BEST_RAINBOW_PET", "HATCH_RARE_PET" }) do
		KIND[n] = "egg"
	end
	-- UNCALIBRATED priors, seconds per goal unit. They are replaced by measured rates as soon as progress is observed.
	local PRIOR = {
		CURRENT_BREAKABLE = 0.4, BREAKABLE = 0.4, DIAMOND_BREAKABLE = 2.0, COLLECT_POTION = 25, COLLECT_ENCHANT = 25, CURRENCY = 0.05,
		BEST_COMET = 120, COMET = 120, BEST_COIN_JAR = 90, COIN_JAR = 90, BEST_MINI_CHEST = 60, MINI_CHEST = 60, BEST_SUPERIOR_MINI_CHEST = 300, SUPERIOR_MINI_CHEST = 300,
		BEST_EGG = 0.06, EGG = 0.06, BEST_GOLD_PET = 1.0, GOLD_PET = 1.0, BEST_RAINBOW_PET = 6.0, RAINBOW_PET = 6.0, HATCH_RARE_PET = 4.0,
	}
	local eggBlockedUntil = 0
	local lastTp = 0
	local rates = {} -- measured seconds per unit by type name
	local stalled = {} -- uid -> true when a goal made no progress for a long time while being served

	------------------------------------------------------------ logger
	local LOG, LOGN = {}, 0
	local LOG_MAX = 400
	local logDirty = true
	local LV = { INFO = "#8fb4ff", OK = "#5cf29a", WARN = "#ffd166", ERR = "#ff6b6b", PLAN = "#c79bff" }
	local function log(level, msg)
		LOGN += 1
		LOG[#LOG + 1] = { os.date("%H:%M:%S"), level, tostring(msg) }
		if #LOG > LOG_MAX then
			table.remove(LOG, 1)
		end
		logDirty = true
	end
	local function logText(lines)
		local out = {}
		local from = math.max(1, #LOG - lines + 1)
		for i = #LOG, from, -1 do
			local e = LOG[i]
			local m = e[3]:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
			out[#out + 1] = ('<font color="#6f7fa8">%s</font> <font color="%s"><b>%-4s</b></font> %s'):format(e[1], LV[e[2]] or "#ffffff", e[2], m)
		end
		return table.concat(out, "\n")
	end

	------------------------------------------------------------ helpers
	local function save()
		return SaveMod.Get()
	end
	local function fire(name, ...)
		local ok, err = pcall(function(...)
			if type(Network.Fire) == "function" then
				Network.Fire(name, ...)
			else
				NetFolder[name]:FireServer(...)
			end
		end, ...)
		if not ok then
			log("ERR", name .. " failed: " .. tostring(err))
		end
		return ok
	end
	local function fmtTime(s)
		if s ~= s or s == math.huge then
			return "?"
		end
		s = math.floor(s)
		if s >= 3600 then
			return ("%dh%02dm"):format(s // 3600, (s % 3600) // 60)
		elseif s >= 60 then
			return ("%dm%02ds"):format(s // 60, s % 60)
		end
		return s .. "s"
	end
	local function zoneNameFromNumber(n)
		for id, z in pairs(Directory.Zones) do
			if type(z) == "table" and z.ZoneNumber == n then
				return id
			end
		end
	end

	------------------------------------------------------------ goals / planner
	local view = { status = "starting...", plan = "", now = "idle" }
	local goals = {}
	local track = {}
	local activity = "idle"
	local lastSwitch = 0

	local canBoth = function() return false end -- set below once egg helpers exist
	local function runs(kind)
		return activity == kind or activity == "both"
	end

	local function spu(name)
		return rates[name] or PRIOR[name] or 30
	end

	local function readGoals()
		local s = save()
		local list = {}
		if s and type(s.Goals) == "table" then
			for k, g in pairs(s.Goals) do
				if type(g) == "table" and g.Type then
					local name = gname(g.Type)
					list[#list + 1] = {
						slot = tonumber(k) or 0,
						uid = tostring(g.UID or (tostring(k) .. ":" .. tostring(g.Type))),
						stars = g.Stars or tonumber(k) or 1,
						type = g.Type,
						name = name,
						kind = KIND[name],
						amount = g.Amount or 1,
						progress = g.Progress or 0,
					}
				end
			end
		end
		table.sort(list, function(a, b)
			return a.slot < b.slot
		end)
		return list
	end

	local function observe(now)
		for _, g in ipairs(goals) do
			local t = track[g.uid]
			if t then
				local dp = g.progress - t.progress
				if dp > 0 and runs(g.kind) then
					local m = (now - t.t) / dp
					rates[g.name] = rates[g.name] and (rates[g.name] * 0.6 + m * 0.4) or m
					t.progress, t.t, t.lastGain = g.progress, now, now
				elseif dp > 0 then
					t.progress, t.t, t.lastGain = g.progress, now, now
				elseif not runs(g.kind) then
					t.t = now
				end
				if g.kind and runs(g.kind) and not stalled[g.uid] and now - (t.lastGain or t.born) > 240 then
					stalled[g.uid] = true
					log("WARN", ("%s %d/%d made no progress for 4 min - deprioritised"):format(g.name, g.progress, g.amount))
				end
			else
				track[g.uid] = { progress = g.progress, t = now, born = now, lastGain = now }
			end
		end
	end

	local function plan()
		local score = { farm = 0, egg = 0 }
		for _, g in ipairs(goals) do
			if g.kind and g.progress < g.amount then
				local eta = math.max((g.amount - g.progress) * spu(g.name), 2)
				local w = stalled[g.uid] and 0.15 or 1
				g.eta = eta
				g.score = g.stars / eta * w
				score[g.kind] += g.score
			end
		end
		if not CFG.farm then
			score.farm = 0
		end
		if not CFG.hatch or os.clock() < eggBlockedUntil then
			score.egg = 0
		end
		local best, bs = "idle", 0
		for k, v in pairs(score) do
			local vv = (k ~= activity) and v * 0.8 or v -- switching cost / hysteresis
			if vv > bs then
				best, bs = k, vv
			end
		end
		if score.farm > 0 and score.egg > 0 and canBoth() then
			best = "both"
		end
		return best, score
	end

	------------------------------------------------------------ rank info
	local function rankInfo()
		local s = save()
		local out = { rank = s.Rank, stars = s.RankStars }
		local ok, id = pcall(function()
			return require(Library.Util.RanksUtil).RankIDFromNumber(s.Rank)
		end)
		local entry = ok and Directory.Ranks[id]
		out.title = entry and entry.Title or "?"
		local cum, nextNeed, total, claimed = 0, nil, 0, 0
		if entry then
			for i, r in ipairs(entry.Rewards) do
				cum += r.StarsRequired
				total = cum
				local done = s.RedeemedRankRewards and (s.RedeemedRankRewards[i] or s.RedeemedRankRewards[tostring(i)])
				if done then
					claimed += 1
				elseif not nextNeed and cum > s.RankStars then
					nextNeed = cum
				end
			end
		end
		out.nextNeed, out.total, out.claimed, out.count = nextNeed, total, claimed, entry and #entry.Rewards or 0
		return out
	end

	------------------------------------------------------------ executors
	local lastFarmCheck = 0
	local function ensureMainWorld()
		if InstancingCmds.IsInInstance() then
			if not CFG.teleport then
				return false, "in instance (teleport disabled)"
			end
			if os.clock() - lastTp < 15 then
				return false, "waiting teleport cooldown"
			end
			lastTp = os.clock()
			log("INFO", "leaving instance")
			local ok, err = pcall(InstancingCmds.Leave)
			if not ok then
				log("ERR", "Leave failed: " .. tostring(err))
			end
			return false, "leaving instance"
		end
		return true
	end

	local function farmStep()
		local ok, why = ensureMainWorld()
		if not ok then
			return
		end
		if not AutoFarm.IsEnabled() then
			-- AutoFarm only works inside a breakable zone: go to the best owned zone of this world first
			local myWorld = PS99_WORLDS[game.PlaceId]
			local bestId, bestN
			for id, z in pairs(Directory.Zones) do
				if type(z) == "table" and z.WorldNumber == myWorld and z.ZoneNumber then
					local okO, owns = pcall(ZoneCmds.Owns, id)
					if okO and owns and (not bestN or z.ZoneNumber > bestN) then
						bestId, bestN = id, z.ZoneNumber
					end
				end
			end
			if bestId and MapCmds.GetCurrentZone() ~= bestId and CFG.teleport then
				if os.clock() - lastTp > 15 then
					lastTp = os.clock()
					log("INFO", "teleport to best zone: " .. bestId)
					local okT, res = pcall(TeleportMap.TeleportZones, bestId)
					if not okT or not res then
						log("ERR", "teleport failed: " .. tostring(res))
					end
				end
				return
			end
			-- the server only accepts AutoFarm_Enable while you stand inside a BREAK_ZONE of the current zone
			pcall(function()
				local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
				local bz = require(Library.Util.ZonesUtil).GetBreakableZones(MapCmds.GetCurrentZone())
				if hrp and typeof(bz) == "Instance" then
					local part
					for _, p in ipairs(bz:GetChildren()) do
						if p:IsA("BasePart") and (not part or p.Size.Magnitude > part.Size.Magnitude) then
							part = p
						end
					end
					if part then
						local d = hrp.Position - part.Position
						local half = part.Size / 2
						if math.abs(d.X) > half.X or math.abs(d.Z) > half.Z then
							hrp.CFrame = part.CFrame + Vector3.new(0, 4, 0)
							task.wait(1)
						end
					end
				end
			end)
			log("OK", "AutoFarm ON")
			local okE, err = pcall(AutoFarm.Enable)
			if not okE then
				log("ERR", "AutoFarm.Enable: " .. tostring(err))
			end
		end
	end

	local eggBusy, eggFailStreak, lastEggTp = false, 0, 0
	-- "best egg" goals are evaluated by the server against the highest egg available to you
	local function bestEgg()
		local n = EggCmds.GetHighestEggNumberAvailable()
		for id, e in pairs(Directory.Eggs) do
			if type(e) == "table" and e.eggNumber == n then
				return id, e
			end
		end
	end
	local function bestOwnedZoneId()
		local myWorld = PS99_WORLDS[game.PlaceId]
		local bestId, bestN
		for id, z in pairs(Directory.Zones) do
			if type(z) == "table" and z.WorldNumber == myWorld and z.ZoneNumber then
				local okO, owns = pcall(ZoneCmds.Owns, id)
				if okO and owns and (not bestN or z.ZoneNumber > bestN) then
					bestId, bestN = id, z.ZoneNumber
				end
			end
		end
		return bestId
	end
	-- hatching works from inside the farm zone (verified: 61 studs from the egg the server only complained about coins),
	-- so when the best egg lives in the best farm zone both run together
	canBoth = function()
		if InstancingCmds.IsInInstance() then
			return false
		end
		-- verified live: Eggs_RequestPurchase succeeds from any zone of the same world (no distance/zone check),
		-- so hatching can always run next to farming
		local _, e = bestEgg()
		return e ~= nil and (not e.worldNumber or e.worldNumber == PS99_WORLDS[game.PlaceId])
	end

	local function eggStep()
		if eggBusy then
			return
		end
		eggBusy = true
		local id, e = bestEgg()
		if not id then
			log("ERR", "best egg not found")
			eggBusy = false
			return
		end
		if activity ~= "both" and AutoFarm.IsEnabled() then
			pcall(AutoFarm.Disable)
			log("INFO", "AutoFarm OFF (egg phase)")
		end
		if e.worldNumber and e.worldNumber ~= PS99_WORLDS[game.PlaceId] then
			eggBlockedUntil = os.clock() + 300
			log("WARN", ("best egg %s is in World %s - this script stays in the current world; egg goals paused"):format(id, tostring(e.worldNumber)))
			eggBusy = false
			return
		end
		local zid = e.zoneNumber and zoneNameFromNumber(e.zoneNumber)
		local cur = MapCmds.GetCurrentZone()
		if InstancingCmds.IsInInstance() then
			if CFG.teleport and os.clock() - lastEggTp > 15 then
				lastEggTp = os.clock()
				log("INFO", "leaving instance")
				pcall(InstancingCmds.Leave)
				task.wait(3)
			end
			eggBusy = false
			return
		end
		if activity ~= "both" and zid and cur ~= zid then
			if CFG.teleport and os.clock() - lastEggTp > 15 then
				lastEggTp = os.clock()
				log("INFO", ("teleport to %s for %s"):format(zid, id))
				local ok, res = pcall(TeleportMap.TeleportZones, zid)
				if not ok or not res then
					log("ERR", "teleport failed: " .. tostring(res))
				end
				task.wait(2)
			end
			eggBusy = false
			return
		end
		-- stand next to the egg if it is rendered (server may check distance)
		pcall(function()
			local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
			local folder = workspace.__THINGS:FindFirstChild("RenderedEggs") or workspace.__THINGS:FindFirstChild("Eggs")
			if hrp and folder then
				for _, m in ipairs(folder:GetChildren()) do
					if m.Name == id or m.Name:find(id, 1, true) then
						local pv = m:GetPivot()
						if activity ~= "both" and (hrp.Position - pv.Position).Magnitude > 25 then
							hrp.CFrame = pv * CFrame.new(0, 3, 12)
						end
						break
					end
				end
			end
		end)
		local n = math.max(1, math.min(CFG.hatchAmount, EggCmds.GetMaxHatch() or 1))
		local ok, a, b = pcall(Network.Invoke, "Eggs_RequestPurchase", id, n)
		if ok and a then
			eggFailStreak = 0
			stats.hatched += n
		else
			eggFailStreak += 1
			local msg = tostring(ok and (b or a) or a)
			if msg:find("need more") then
				-- hatch only the full amount: farm for coins, then try again
				eggBlockedUntil = os.clock() + 20
				log("INFO", ("not enough coins for %s x%d - farming 20s, then retrying"):format(id, n))
				eggBusy = false
				return
			end
			if eggFailStreak <= 3 or eggFailStreak % 20 == 0 then
				log("WARN", ("hatch %s x%d failed: %s"):format(id, n, tostring(ok and (b or a) or a)))
			end
			task.wait(math.min(eggFailStreak, 10))
		end
		task.wait(EggCmds.ComputeDebounce())
		eggBusy = false
	end

	local lastClaimCheck, lastRankUp = 0, 0
	local function claimStep()
		local s = save()
		local info = rankInfo()
		local ready = false
		pcall(function()
			ready = RankCmds.AllRewardsReady()
		end)
		if info.nextNeed == nil or info.stars >= (info.nextNeed or math.huge) or ready then
			-- there may be an affordable unclaimed reward
			local before = info.claimed
			fire("Ranks_ClaimAll")
			task.wait(1.5)
			if rankInfo().claimed == before then
				-- observed in another tool's traffic: Ranks_ClaimReward(<reward index>) claims one reward by index
				local sv = save()
				local okE, entry = pcall(function()
					return Directory.Ranks[require(Library.Util.RanksUtil).RankIDFromNumber(sv.Rank)]
				end)
				if okE and entry then
					local cum = 0
					for i, r in ipairs(entry.Rewards) do
						cum += r.StarsRequired
						local done = sv.RedeemedRankRewards and (sv.RedeemedRankRewards[i] or sv.RedeemedRankRewards[tostring(i)])
						if not done and cum <= sv.RankStars then
							fire("Ranks_ClaimReward", i)
							task.wait(0.4)
						end
					end
				end
			end
			local after = rankInfo().claimed
			if after > before then
				stats.claimed += after - before
				log("OK", ("claimed %d rank reward(s)"):format(after - before))
			end
		end
		local okMax, isMax = pcall(RankCmds.IsMaxRank)
		if okMax and not isMax and os.clock() - lastRankUp > 10 then
			local blocked, reb = RankCmds.IsRankBlockedByZone()
			if not blocked and not reb and RankCmds.AllRewardsRedeemed() then
				lastRankUp = os.clock()
				fire("Ranks_RankUp")
				task.wait(1.5)
				if save().Rank ~= s.Rank then
					log("OK", ("RANK UP -> %s"):format(tostring(rankInfo().title)))
				end
			end
		end
	end


	------------------------------------------------------------ inventory items for goals
	-- goal type -> { item ids in order of preference, how to use }
	local ITEM_ROUTE = {
		BEST_COIN_JAR = { items = { "Basic Coin Jar", "Magic Coin Jar", "Giant Coin Jar" }, use = "jar" },
		COIN_JAR = { items = { "Basic Coin Jar", "Magic Coin Jar", "Giant Coin Jar" }, use = "jar" },
		BEST_COMET = { items = { "Comet" }, use = "comet" },
		COMET = { items = { "Comet" }, use = "comet" },
	}
	local BUNDLE_STEPS = { 100, 50, 30, 20, 10, 5 }
	local itemFail = {} -- goal type name -> consecutive uses without any progress
	local itemOff = {} -- goal type name -> true when item route proved useless
	local lastItemUse = {}
	local itemBusy = false

	local function findItem(ids)
		local s = save()
		local misc = s and s.Inventory and s.Inventory.Misc
		if not misc then
			return
		end
		for _, id in ipairs(ids) do
			for uid, it in pairs(misc) do
				if type(it) == "table" and it.id == id then
					return uid, id, it._am or 1
				end
			end
		end
	end
	local function goalProgress(uid)
		for _, g in ipairs(readGoals()) do
			if g.uid == uid then
				return g.progress, g
			end
		end
	end

	local function itemStep()
		if itemBusy then
			return
		end
		itemBusy = true
		for _, g in ipairs(goals) do
			local route = ITEM_ROUTE[g.name]
			if route and g.progress < g.amount and not itemOff[g.name] and os.clock() - (lastItemUse[g.name] or 0) > (route.use == "bundle" and 3 or 25) then
				local uid, id, have = findItem(route.items)
				if not uid then
					if not itemOff[g.name] then
						itemOff[g.name] = true
						log("WARN", ("no inventory item for %s - left to normal farming"):format(g.name))
					end
				else
					local before = g.progress
					local ok, res, msg
					if route.use == "bundle" then
						local n = 5
						for _, st in ipairs(BUNDLE_STEPS) do
							if st <= have and st <= math.max(5, g.amount - g.progress) then
								n = st
								break
							end
						end
						if n > have then
							n = have
						end
						view.now = ("opening %d x %s for %s"):format(n, id, g.name)
						log("INFO", view.now)
						ok, res, msg = pcall(Network.Invoke, "GiftBag_Open", id, n)
					elseif route.use == "jar" then
						if InstancingCmds.IsInInstance() or not MapCmds.IsInDottedBox() then
							view.now = "waiting to stand in a farm zone for " .. g.name
							itemBusy = false
							return
						end
						view.now = ("spawning %s for %s"):format(id, g.name)
						log("INFO", view.now)
						ok, res, msg = pcall(Network.Invoke, "CoinJar_Spawn", uid)
					else
						if InstancingCmds.IsInInstance() or not MapCmds.IsInDottedBox() then
							view.now = "waiting to stand in a farm zone for " .. g.name
							itemBusy = false
							return
						end
						view.now = ("summoning %s for %s"):format(id, g.name)
						log("INFO", view.now)
						ok, res, msg = pcall(Network.Invoke, "Comet_Spawn", uid)
					end
					lastItemUse[g.name] = os.clock()
					if not ok or not res then
						local why = tostring(ok and (msg or res) or res)
						if why:find("already") then
							view.now = "another jar/comet is active in this area - waiting"
							log("INFO", "area busy (" .. why .. ") - will retry")
						else
							log("WARN", ("%s use failed: %s"):format(id, why))
							itemFail[g.name] = (itemFail[g.name] or 0) + 1
						end
					else
						stats.itemsUsed += 1
						task.wait(route.use == "bundle" and 3 or 10)
						local after = goalProgress(g.uid)
						if after and after > before then
							itemFail[g.name] = 0
							log("OK", ("%s progress %d -> %d/%d"):format(g.name, before, after, g.amount))
						else
							itemFail[g.name] = (itemFail[g.name] or 0) + 1
							log("INFO", ("%s: no progress yet after using %s"):format(g.name, id))
						end
					end
					if (itemFail[g.name] or 0) >= (route.use == "bundle" and 2 or 4) then
						itemOff[g.name] = true
						log("WARN", ("%s items did not advance the goal - item route disabled, farming instead"):format(g.name))
					end
					break
				end
			end
		end
		itemBusy = false
	end

	------------------------------------------------------------ machines (gold / rainbow / enchant / potion)
	-- Verified on a live account (stack before/after, one call each):
	--   GoldMachine_Activate(stackUid, n)      : n*10 normal pets -> n golden pets (+n goal progress)
	--   RainbowMachine_Activate(stackUid, n)   : n*10 golden pets -> n rainbow pets (+n goal progress)
	--   UpgradeEnchantsMachine_Activate(uid,n) : n*5 enchants of one tier -> n of the next tier
	-- Potion machine ratio is NOT measured; it is tried with n=1 and disabled if the goal does not move.
	local MACHINE_CAP = 3 -- largest n per call seen in observed traffic
	local machineBusy = false
	local machineOff = {}
	local machineFail = {}
	local machineBad = {} -- stack uid -> true when the server refused it (e.g. "Unspecified error" / "You haven't unlocked that")
	local MG = {
		BEST_GOLD_PET = "gold", GOLD_PET = "gold",
		RAINBOW_PET = "rainbow", BEST_RAINBOW_PET = "rainbow",
		COLLECT_ENCHANT = "enchant", UPGRADE_ENCHANT = "enchant",
		COLLECT_POTION = "potion", UPGRADE_POTION = "potion",
	}
	local function eggPool()
		local pool = {}
		local id = bestEgg()
		local e = id and Directory.Eggs[id]
		if e and type(e.pets) == "table" then
			for _, p in ipairs(e.pets) do
				pool[p[1]] = true
			end
		end
		return pool
	end
	local function petStacks(pool, pt)
		local out = {}
		local pets = save().Inventory and save().Inventory.Pet
		for uid, p in pairs(pets or {}) do
			if type(p) == "table" and pool[p.id] and p.pt == pt and not p.sh then
				out[#out + 1] = { uid = uid, id = p.id, am = p._am or 1 }
			end
		end
		table.sort(out, function(a, b)
			return a.am > b.am
		end)
		return out
	end
	local function itemStacks(tab)
		local out = {}
		local t = save().Inventory and save().Inventory[tab]
		for uid, p in pairs(t or {}) do
			if type(p) == "table" then
				out[#out + 1] = { uid = uid, id = p.id, tn = p.tn or 1, am = p._am or 1 }
			end
		end
		-- cheapest first: lowest tier, then largest stack
		table.sort(out, function(a, b)
			if a.tn ~= b.tn then
				return a.tn < b.tn
			end
			return a.am > b.am
		end)
		return out
	end
	local function machineCall(remote, uid, n)
		local ok, res, msg = pcall(Network.Invoke, remote, uid, n)
		if ok and res then
			return true
		end
		return false, tostring(ok and (msg or res) or res)
	end

	local function machineStep()
		if machineBusy then
			return
		end
		machineBusy = true
		local pool
		for _, g in ipairs(readGoals()) do
			local kind = MG[g.name]
			if kind and g.progress < g.amount and not machineOff[g.name] then
				local need = g.amount - g.progress
				local stacks, remote, per
				if kind == "gold" then
					pool = pool or eggPool()
					stacks, remote, per = petStacks(pool, nil), "GoldMachine_Activate", 10
				elseif kind == "rainbow" then
					pool = pool or eggPool()
					stacks, remote, per = petStacks(pool, 1), "RainbowMachine_Activate", 10
				elseif kind == "enchant" then
					stacks, remote, per = itemStacks("Enchant"), "UpgradeEnchantsMachine_Activate", 5
				else
					stacks, remote, per = itemStacks("Potion"), "UpgradePotionsMachine_Activate", nil
				end
				for _, st in ipairs(stacks) do
					local n
					if per then
						n = math.min(math.floor(st.am / per), need, MACHINE_CAP)
					else
						n = (st.am >= 2) and 1 or 0
					end
					if n >= 1 and not machineBad[st.uid] then
						-- the goal may have been completed by the previous call: do not waste one more upgrade
						local cp = goalProgress(g.uid)
						if not cp or cp >= g.amount then
							break
						end
						local before = cp
						view.now = ("%s machine for %s (%s x%d)"):format(kind, g.name, tostring(st.id), n)
						local ok, why = machineCall(remote, st.uid, n)
						if ok then
							stats.itemsUsed += 1
							task.wait(1.4)
							local after = goalProgress(g.uid)
							if after and after > before then
								machineFail[g.name] = 0
								log("OK", ("%s: %s x%d -> %d/%d"):format(remote, tostring(st.id), n, after, g.amount))
							else
								machineFail[g.name] = (machineFail[g.name] or 0) + 1
								log("INFO", ("%s: %s x%d used, goal did not move yet (%d)"):format(remote, tostring(st.id), n, machineFail[g.name]))
								if machineFail[g.name] >= 4 then
									machineOff[g.name] = true
									log("WARN", ("%s machine route did not advance the goal - disabled"):format(g.name))
								end
							end
						else
							if why:find("too quickly") or why:find("too fast") then
								task.wait(2)
							else
								machineBad[st.uid] = true
								log("WARN", ("%s refused %s tier %s: %s - trying another stack"):format(remote, tostring(st.id), tostring(st.tn), why))
							end
						end
						break
					end
				end
			end
		end
		machineBusy = false
	end

	------------------------------------------------------------ coin jar rewards
	-- observed in another tool's traffic: "Random Events: Request Coin Jar Rewards"(jarUid) after the jar is done
	local jarClaimed = {}
	local function jarStep()
		local ok, data = pcall(Network.Invoke, "Random Events: Request All Coin Jar Data")
		if not ok or type(data) ~= "table" then
			return
		end
		for uid, j in pairs(data) do
			if type(uid) == "string" and type(j) == "table" and tonumber(j.Collected) and tonumber(j.Required) and j.Collected >= j.Required and not jarClaimed[uid] then
				jarClaimed[uid] = true
				local ok2, res = pcall(Network.Invoke, "Random Events: Request Coin Jar Rewards", uid)
				log(ok2 and "OK" or "WARN", ("coin jar %s finished - rewards request: %s"):format(uid:sub(1, 6), tostring(ok2 and res or "error")))
			end
		end
	end

	------------------------------------------------------------ planner tick
	local lastGoalIds = {}
	local function plannerStep()
		local now = os.clock()
		goals = readGoals()
		observe(now)
		-- goal completion detection (uid disappeared)
		local seen = {}
		for _, g in ipairs(goals) do
			seen[g.uid] = true
		end
		for uid, name in pairs(lastGoalIds) do
			if not seen[uid] then
				stats.completed += 1
				stalled[uid] = nil
				log("OK", "goal done: " .. name)
			end
		end
		lastGoalIds = {}
		for _, g in ipairs(goals) do
			lastGoalIds[g.uid] = ("%s x%d (%d*)"):format(g.name, g.amount, g.stars)
		end

		local best, score = plan()
		if CFG.enabled then
			if best ~= activity then
				local flip = (best == "farm" and activity == "both") or (best == "both" and activity == "farm")
				if not flip then
				log("PLAN", ("activity %s -> %s (farm %.2f | egg %.2f stars/s)"):format(activity, best, score.farm * 1, score.egg * 1))
				activity = best
				lastSwitch = now
				if best ~= "farm" and best ~= "both" and AutoFarm.IsEnabled() then
					pcall(AutoFarm.Disable)
				end
				end
			end
		else
			if activity ~= "idle" then
				activity = "idle"
				if AutoFarm.IsEnabled() then
					pcall(AutoFarm.Disable)
					log("INFO", "AutoFarm OFF")
				end
			end
		end

		-- status text (plain strings only; UI thread renders it)
		local info = rankInfo()
		local lines = {}
		lines[#lines + 1] = ("Rank <b>%s</b> (#%s) | Stars <b>%d</b> | Rewards %d/%d | next reward at <b>%s</b> (%s) | all rewards at %d"):format(info.title, tostring(info.rank), info.stars, info.claimed, info.count, tostring(info.nextNeed or "done"), info.nextNeed and ("+" .. (info.nextNeed - info.stars) .. "*") or "-", info.total)
		lines[#lines + 1] = ("Planner <b>%s</b> | activity <b>%s</b> | goals done %d | hatched %d | claimed %d | zone %s%s"):format(CFG.enabled and "ON" or "OFF", activity, stats.completed, stats.hatched, stats.claimed, tostring(MapCmds.GetCurrentZone()), InstancingCmds.IsInInstance() and " (instance)" or "")
		lines[#lines + 1] = ("Now: <b>%s</b> | items used %d"):format(activity == "idle" and view.now or (activity == "farm" and "AutoFarm in best zone" or activity == "both" and "AutoFarm + hatching best egg" or "hatching best egg"), stats.itemsUsed)
		for _, g in ipairs(goals) do
			local pct = math.floor(g.progress / math.max(g.amount, 1) * 100)
			local eta = g.kind and fmtTime((g.amount - g.progress) * spu(g.name)) or "manual"
			lines[#lines + 1] = ("%d* <b>%s</b> %d/%d (%d%%) | %s | ETA %s%s"):format(g.stars, g.name, g.progress, g.amount, pct, g.kind or "not automated", eta, stalled[g.uid] and " | stalled" or "")
		end
		view.status = table.concat(lines, "\n")
		view.lines = #lines
	end

	------------------------------------------------------------ scheduler
	local tasks = {}
	local function every(name, interval, fn)
		tasks[#tasks + 1] = { name = name, interval = interval, fn = fn, acc = 0, busy = false }
	end
	every("planner", 1.0, plannerStep)
	every("farm", 3.0, function()
		if CFG.enabled and (activity == "farm" or activity == "both") then
			farmStep()
		end
	end)
	every("egg", 0.2, function()
		if CFG.enabled and (activity == "egg" or activity == "both") then
			eggStep()
		end
	end)
	every("items", 2.0, function()
		if CFG.enabled and CFG.useItems then
			itemStep()
		end
	end)
	every("machines", 1.5, function()
		if CFG.enabled and CFG.machines then
			machineStep()
		end
	end)
	every("jars", 6.0, function()
		if CFG.enabled and CFG.useItems then
			jarStep()
		end
	end)
	every("claim", 4.0, function()
		if CFG.claim then
			claimStep()
		end
	end)
	STATE.connect(RunService.Heartbeat, function(dt)
		for _, t in ipairs(tasks) do
			t.acc += dt
			if t.acc >= t.interval and not t.busy then
				t.acc = 0
				t.busy = true
				task.spawn(function()
					local ok, err = pcall(t.fn)
					if not ok then
						log("ERR", t.name .. ": " .. tostring(err))
					end
					t.busy = false
				end)
			end
		end
	end)

	local goalEv = NetFolder:FindFirstChild("Goals_GoalCompleted")
	if goalEv then
		STATE.connect(goalEv.OnClientEvent, function(...)
			log("INFO", "server event: Goals_GoalCompleted")
		end)
	end

	STATE.connect(LP.Idled, function()
		if CFG.antiAfk then
			pcall(function()
				VirtualUser:CaptureController()
				VirtualUser:ClickButton2(Vector2.new())
			end)
		end
	end)

	------------------------------------------------------------ UI
	ui = CreateWindow({ title = "osamahub", subtitle = "Pet Simulator 99 | Auto Rank", guiName = "OsamaHubUI_Rank", discord = "discord.gg/bXEmKqywD2", onClose = function() unload() end })
	local tMain = ui:Tab("Auto Rank", "home")
	local tLog = ui:Tab("Logger", "chat")
	local tSet = ui:Tab("Settings", "gear")

	tMain:Section("Live status")
	local info = tMain:Info({ text = "...", height = 190 })
	tMain:Section("Control")
	tMain:Toggle({ name = "Auto Rank", description = "Planner picks the fastest stars-per-second goals and runs them.", callback = function(v)
		CFG.enabled = v
		log("INFO", "Auto Rank " .. (v and "enabled" or "disabled"))
	end })
	tMain:Toggle({ name = "Auto claim rewards / rank up", description = "Claims affordable rank rewards, ranks up when allowed.", value = true, callback = function(v) CFG.claim = v end })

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

	tSet:Section("Planner")
	tSet:Toggle({ name = "Farm goals (AutoFarm)", description = "Breakables, potions, enchants, diamonds, comets, coin jars, chests.", value = true, callback = function(v) CFG.farm = v end })
	tSet:Toggle({ name = "Egg goals (hatching)", description = "Best egg, gold, rainbow and rare pet goals.", value = true, callback = function(v) CFG.hatch = v end })
	tSet:Toggle({ name = "Use inventory items", description = "Opens enchant/potion bundles, spawns coin jars and comets for matching goals.", value = true, callback = function(v) CFG.useItems = v end })
	tSet:Section("Experimental")
	tSet:Toggle({ name = "Pet swarm (fast pets)", description = "Spreads all pets over the nearest breakables with Breakables_JoinPetBulk. Unverified from this client - watch the logger.", callback = function(v)
		CFG.swarm = v
		log("INFO", "Pet swarm " .. (v and "ON" or "OFF"))
	end })
	tSet:Slider({ name = "Swarm rate", min = 2, max = 30, step = 1, value = 8, suffix = " /s", callback = function(v) CFG.swarmHz = v end })
	tSet:Section("Display")
	tSet:Toggle({ name = "Hide egg animation", description = "Hides the egg opening screen while Auto Rank hatches.", value = true, callback = function(v) CFG.hideEgg = v end })
	tSet:Toggle({ name = "Use machines", description = "Gold, rainbow, enchant and potion machines for matching goals (uses your pets/enchants).", value = true, callback = function(v) CFG.machines = v end })
	tSet:Toggle({ name = "Allow zone teleports", description = "Uses the game's own teleport (leaves instances, goes to the egg zone).", value = true, callback = function(v) CFG.teleport = v end })
	tSet:Slider({ name = "Hatch amount", min = 1, max = 51, step = 1, value = 51, callback = function(v) CFG.hatchAmount = v end })
	tSet:Toggle({ name = "Anti AFK", value = true, callback = function(v) CFG.antiAfk = v end })

	-- EXPERIMENTAL pet swarm. Observed in another tool: Breakables_JoinPetBulk({ [petName] = breakableUid, ... }) with all pets
	-- spread over ~11 breakables, sent very often. Pet models are children of workspace.__THINGS.Pets (name = pet id),
	-- breakables are children of workspace.__THINGS.Breakables (name = breakable uid).
	local SWARM_RANGE, SWARM_TARGETS = 110, 11
	stats.swarmCalls = 0
	task.spawn(function()
		while STATE.alive() and ui do
			local hz = math.clamp(CFG.swarmHz or 8, 2, 30)
			if CFG.enabled and CFG.swarm and (activity == "farm" or activity == "both") then
				pcall(function()
					local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
					local things = workspace:FindFirstChild("__THINGS")
					local bf, pf = things and things:FindFirstChild("Breakables"), things and things:FindFirstChild("Pets")
					if not (hrp and bf and pf) then
						return
					end
					local list = {}
					for _, b in ipairs(bf:GetChildren()) do
						if b:IsA("Model") or b:IsA("BasePart") then
							local ok, pos = pcall(function()
								return b:GetPivot().Position
							end)
							if ok then
								local d = (pos - hrp.Position).Magnitude
								if d <= SWARM_RANGE then
									list[#list + 1] = { name = b.Name, d = d }
								end
							end
						end
					end
					if #list == 0 then
						return
					end
					table.sort(list, function(a, b)
						return a.d < b.d
					end)
					local k = math.min(#list, SWARM_TARGETS)
					local map, i = {}, 0
					for _, p in ipairs(pf:GetChildren()) do
						if p:IsA("Model") then
							i += 1
							map[p.Name] = list[(i - 1) % k + 1].name
						end
					end
					if i > 0 then
						Network.Fire("Breakables_JoinPetBulk", map)
						stats.swarmCalls += 1
					end
				end)
			end
			task.wait(1 / hz)
		end
	end)

	-- hide the egg opening screen (plain property write, no game module calls)
	local lastEggClick = 0
	task.spawn(function()
		while STATE.alive() and ui do
			if CFG.enabled and CFG.hideEgg then
				pcall(function()
					-- note: EggOpenAnimation is Enabled=true even when idle, forcing it off broke the game's own sequence (HUD stayed hidden), so it is left alone
					-- the opening animation itself is 3D: models parented to the camera (Eggs / Pets / EggOpenLight) plus two lighting effects
					local cam = workspace.CurrentCamera
					-- the game's own animation waits for a click ("Click to open!"): click once per animation
					if cam and cam:FindFirstChild("Eggs") and os.clock() - lastEggClick > 0.4 then
						lastEggClick = os.clock()
						local vs = cam.ViewportSize
						VIM:SendMouseButtonEvent(vs.X / 2, vs.Y / 2, 0, true, game, 0)
						task.wait(0.03)
						VIM:SendMouseButtonEvent(vs.X / 2, vs.Y / 2, 0, false, game, 0)
					end
					for _, nm in ipairs({ "Eggs", "Pets", "EggOpenLight" }) do
						local c = cam and cam:FindFirstChild(nm)
						if c then
							if c:IsA("BasePart") then
								c.Transparency = 1
							end
							for _, d in ipairs(c:GetDescendants()) do
								if d:IsA("BasePart") then
									d.Transparency = 1
									d.LocalTransparencyModifier = 1
								elseif d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Beam") or d:IsA("Trail") then
									d.Enabled = false
								elseif d:IsA("Decal") or d:IsA("Texture") then
									d.Transparency = 1
								end
							end
						end
					end
					local L = game:GetService("Lighting")
					for _, nm in ipairs({ "EggOpeningDepthOfField", "EggOpenBloom" }) do
						local e = L:FindFirstChild(nm)
						if e and e.Enabled then
							e.Enabled = false
						end
					end
				end)
			end
			task.wait(0.15)
		end
	end)

	-- UI thread: only plain data, no game module calls
	task.spawn(function()
		local lastStatus, lastLog = "", 0
		while STATE.alive() and ui do
			if view.status ~= lastStatus then
				lastStatus = view.status
				info:Set(lastStatus)
			end
			if logDirty then
				logDirty = false
				logInfo:Set(logText(22))
			end
			task.wait(0.5)
		end
	end)

	getgenv().OsamaHubRank = { cfg = CFG, stats = stats, log = LOG, rates = rates, plan = plannerStep }
	unload = function()
		CFG.enabled = false
		pcall(function()
			if AutoFarm.IsEnabled() then
				AutoFarm.Disable()
			end
		end)
		pcall(function() ui:Destroy() end)
		getgenv().OsamaHubRank = nil
		if STATE.cleanup then
			STATE.cleanup()
		end
	end
	STATE.onCleanup(function()
		CFG.enabled = false
		getgenv().OsamaHubRank = nil
		pcall(function() ui:Destroy() end)
	end)
	log("INFO", "Auto Rank loaded. Planner is OFF - enable it in the Auto Rank tab.")
	ui:Toast("OsamaHub", "Loaded. LeftCtrl toggles the menu.", 4)
end
main()

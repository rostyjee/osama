-- OsamaHub | My Cookie Factory 🍪 | own UI
-- =====================================================================
-- VERIFICATION STATUS (read this before relying on any feature):
--   CONFIRMED live on placeId 118004288206075 (My Cookie Factory):
--     - Auto Dough      : TakeDough prompt grants 1 "Dough" tool (only while not already
--                         holding one); equip it + fire the Bowl prompt consumes it and
--                         advances the bowl counter (needs 5/5 to start a batch).
--     - Auto Buy Tycoon : FloorButton-tagged parts (Workers 1-4 / ConveyorButton /
--                         RestockerButton) are solid + CanTouch=true ONLY while unowned;
--                         walking onto one while Cost<=Money triggers the server purchase
--                         (confirmed: insufficient funds -> no state change, no error).
--                         AutoSellButton / ManagerButton carry a ProductSetup=true
--                         attribute (Robux gamepass gate) and are deliberately EXCLUDED
--                         here so the script never walks you into a real-money prompt.
--     - Auto Expand     : Remotes.Expand:InvokeServer(signInstance) on CollectionService
--                         "ExpandSign" instances (confirmed call shape; returns false,nil
--                         when unaffordable, no error).
--     - Auto Upgrade    : Remotes.Buy:InvokeServer(buttonInstance) on the named upgrade
--                         TextButtons (Value / Speed / CookieLimit / RestockerSpeed at
--                         area level, CustomerSpeed at table level). Confirmed call shape.
--     - Claim Offline   : Remotes.GetOfflineCash:InvokeServer() (confirmed call shape).
--   BEST-EFFORT / UNVERIFIED (fires the prompt, but the server-side consumption rule for
--   stages 2-4 and the exact cookie -> table placement call were never confirmed to
--   complete a batch live -- see status box in the UI, which reports raw prompt/tool
--   state every second so you can see for yourself what's happening in your game):
--     - Auto Work Stage : fires Stages 2/3/4 ProximityPrompts whenever Enabled==true.
--     - Auto Sell Cookie / Instant Sell / Auto Pick & Place / Auto Touch Pads:
--         "Pick & Place" = equips whatever Dough/Cookie tool you hold and fires the
--         matching prompt (Bowl for Dough, best-effort mouse1click on the Table for
--         Cookie). "Touch Pads" = alias of Auto Buy Tycoon's touch loop (that is the
--         only "pad" mechanic found in the game -- there is no separate pad instance).
--         No ClickDetector/remote call for table placement was found anywhere in the
--         96-script client index; PlaceCookies/Placed remotes exist but their argument
--         shape was never observed firing. Recipe to verify/fix: hold a Cookie tool,
--         open the remote spy, click the table yourself once, read what PlaceCookies
--         actually sends, then replace the mouse1click call in cookieStep() below with
--         that exact FireServer call.
--   Anti-AFK reuses the wheel-tick trick verified against PS99's idle tracker; its
--   effect against THIS game's own idle system was not separately confirmed (low risk
--   either way -- it only sends a harmless mouse-wheel input event).
-- =====================================================================

local STATE = STATE
if type(STATE) ~= "table" then
	local prev = getgenv().__OsamaHubCookieState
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
	getgenv().__OsamaHubCookieState = STATE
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
	local old = getgenv().OsamaHubCookie
	if old and old.cfg then
		for k, v in pairs(old.cfg) do
			if v == true then
				old.cfg[k] = false
			end
		end
	end
	local prev = gethui():FindFirstChild("OsamaHubUI_Cookie")
	if prev then
		prev:Destroy()
	end
end

------------------------------------------------------------------ icons (same OsamaHub set used in the PS99 build)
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

------------------------------------------------------------------ game logic (My Cookie Factory)
local ui
local unload
local PLACE_ID = 118004288206075
if game.PlaceId ~= PLACE_ID then
	warn("[OsamaHub Cookie] wrong place: " .. tostring(game.PlaceId))
	return
end

local Remotes = RS:WaitForChild("Remotes")
local CFG = {
	paused = false,
	autoDough = false,
	autoWorkStage = false,
	autoSellCookie = false,
	autoPickPlace = false,
	autoBuyTycoon = false,
	autoTouchPads = false,
	autoExpand = false,
	autoUpgrade = false,
	upTrack = { Value = true, Speed = true, CookieLimit = true, RestockerSpeed = true, CustomerSpeed = true },
	antiAfk = true,
}
local stats = {
	afkPulses = 0,
	doughTaken = 0,
	bowlFills = 0,
	purchases = 0,
	expands = 0,
	upgrades = 0,
	cookiesPlaced = 0,
	lastErr = "none",
}

local function myRoot()
	local ch = LP.Character
	local h = ch and ch:FindFirstChild("HumanoidRootPart")
	return (h and h:IsA("BasePart")) and h or nil
end
local function myHumanoid()
	local ch = LP.Character
	return ch and ch:FindFirstChildOfClass("Humanoid")
end
local function base()
	local b = workspace:FindFirstChild("Bases")
	return b and b:FindFirstChild(LP.Name)
end
local function factory()
	local b = base()
	return b and b:FindFirstChild("Factory")
end
local function areasList()
	local f = factory()
	local a = f and f:FindFirstChild("Areas")
	local out = {}
	if a then
		for _, ar in ipairs(a:GetChildren()) do
			out[#out + 1] = ar
		end
	end
	return out
end
local function money()
	local st = LP:FindFirstChild("stats")
	local m = st and st:FindFirstChild("Money")
	return (m and m.Value) or 0
end
local function goTo(part, yOff)
	local root = myRoot()
	if not root or not part then
		return false
	end
	root.CFrame = part.CFrame * CFrame.new(0, yOff or 2, 2)
	return true
end
local function fireProx(part)
	if not part then
		return false
	end
	local pp = part:FindFirstChildOfClass("ProximityPrompt")
	if not pp or not pp.Enabled then
		return false
	end
	goTo(part)
	task.wait(0.15)
	local ok = pcall(fireproximityprompt, pp)
	return ok
end
local function toolsOf(container)
	local out = {}
	if not container then
		return out
	end
	for _, t in ipairs(container:GetChildren()) do
		if t:IsA("Tool") then
			out[#out + 1] = t
		end
	end
	return out
end
local function hasToolNamed(name)
	for _, t in ipairs(toolsOf(LP.Character)) do
		if t.Name == name then
			return t, true
		end
	end
	for _, t in ipairs(toolsOf(LP:FindFirstChild("Backpack"))) do
		if t.Name == name then
			return t, false
		end
	end
	return nil, false
end
local function equipTool(tool)
	local hum = myHumanoid()
	if hum and tool then
		hum:EquipTool(tool)
	end
end

------------------------------------------------------------------ Auto Dough (CONFIRMED mechanic)
local function doughStep()
	for _, area in ipairs(areasList()) do
		local conv = area:FindFirstChild("Conveyor")
		if conv then
			local dough, equipped = hasToolNamed("Dough")
			if dough then
				if not equipped then
					equipTool(dough)
					task.wait(0.2)
				end
				local bowl = conv:FindFirstChild("Bowl")
				local bp = bowl and bowl:FindFirstChild("BillboardPart")
				if bp and fireProx(bp) then
					stats.bowlFills += 1
				end
			else
				local take = conv:FindFirstChild("TakeDough")
				if take and fireProx(take) then
					stats.doughTaken += 1
				end
			end
		end
	end
end

------------------------------------------------------------------ Auto Work Stage (BEST-EFFORT, see status box at top of file)
local function workStageStep()
	for _, area in ipairs(areasList()) do
		local conv = area:FindFirstChild("Conveyor")
		local stages = conv and conv:FindFirstChild("Stages")
		if stages then
			for i = 2, 4 do
				local s = stages:FindFirstChild(tostring(i))
				if s then
					fireProx(s)
				end
			end
		end
		if conv then
			local fin = conv:FindFirstChild("Finished")
			if fin then
				fireProx(fin)
			end
		end
	end
end

------------------------------------------------------------------ Auto Sell Cookie / Pick & Place (BEST-EFFORT, see status box)
local function myTableTop()
	for _, i in ipairs(CollectionService:GetTagged("TableTop")) do
		if i:IsDescendantOf(base() or workspace) and base() then
			return i
		end
	end
	return nil
end
local function cookieTools()
	local out = {}
	for _, c in ipairs({ LP.Character, LP:FindFirstChild("Backpack") }) do
		if c then
			for _, t in ipairs(c:GetChildren()) do
				if t:IsA("Tool") and CollectionService:HasTag(t, "Cookies") then
					out[#out + 1] = t
				end
			end
		end
	end
	return out
end
-- CONFIRMED live: TableClient fires Placed:FireServer(tableTop, hitPos, { [n] = CookieRarity.Get(child) or false })
-- for every tool tagged "Cookies" (the tool is named after the cookie type, e.g. "Choc-Chip"); the server consumes the tool.
local function cookieStep()
	local tt = myTableTop()
	if not tt then
		return
	end
	local part = tt:IsA("BasePart") and tt or tt:FindFirstChildWhichIsA("BasePart", true)
	if not part then
		return
	end
	local CookieRarity = require(RS.Modules:WaitForChild("CookieRarity"))
	local placed = 0
	for _, tool in ipairs(cookieTools()) do
		local data = {}
		for _, j in ipairs(tool:GetChildren()) do
			local n = tonumber(j.Name)
			if n then
				data[n] = CookieRarity.Get(j) or false
			end
		end
		-- the server only accepts the tool that is currently equipped (confirmed: unequipped tools were ignored)
		if tool.Parent ~= LP.Character then
			equipTool(tool)
			task.wait(0.25)
		end
		local pos = part.Position + Vector3.new(math.random(-10, 10) / 10, part.Size.Y / 2, math.random(-10, 10) / 10)
		Remotes.Placed:FireServer(tt, pos, data)
		stats.cookiesPlaced += 1
		placed += 1
		task.wait(0.3)
		if placed >= 10 then
			break
		end
	end
end

------------------------------------------------------------------ Auto Buy Tycoon / Touch Pads (CONFIRMED mechanic)
-- AutoSellButton / ManagerButton are Robux gamepass gates (ProductSetup=true attribute) --
-- intentionally skipped so this never walks you into a real-money purchase prompt.
local SKIP_MODELS = { AutoSellButton = true, ManagerButton = true }
local function buyTycoonStep()
	for _, area in ipairs(areasList()) do
		local pb = area:FindFirstChild("PurchaseButtons")
		if pb then
			for _, fb in ipairs(CollectionService:GetTagged("FloorButton")) do
				if fb:IsDescendantOf(pb) then
					local model = fb.Parent
					if model and not SKIP_MODELS[model.Name] then
						local cost = model:GetAttribute("Cost") or 0
						if fb.CanTouch and cost <= money() then
							goTo(fb)
							task.wait(0.25)
							stats.purchases += 1
						end
					end
				end
			end
		end
	end
end

------------------------------------------------------------------ Auto Expand (CONFIRMED mechanic)
local function expandStep()
	for _, sign in ipairs(CollectionService:GetTagged("ExpandSign")) do
		if sign:IsDescendantOf(workspace) then
			local ok, bought = pcall(function()
				return Remotes.Expand:InvokeServer(sign)
			end)
			if ok and bought then
				stats.expands += 1
			end
		end
	end
end

------------------------------------------------------------------ Auto Upgrade (CONFIRMED mechanic)
-- names match the reference UI: Value=Cookie Value, CookieLimit=Cookie Limit,
-- Speed=Woker Speed, RestockerSpeed=Restocker Speed, CustomerSpeed=Customer Speed
-- The paid-with-Money button is <Name>.Money.TextButton; <Name>.Robux.TextButton is a real-money product and is never touched.
local function moneyButton(holder)
	local m = holder and holder:FindFirstChild("Money")
	local btn = m and m:FindFirstChild("TextButton")
	return (btn and btn:IsA("TextButton")) and btn or nil
end
local function findUpgradeButtons(name)
	local out = {}
	for _, area in ipairs(areasList()) do
		local conv = area:FindFirstChild("Conveyor")
		local board = conv and conv:FindFirstChild("UpgradeBoard")
		local up = board and board:FindFirstChild("UpgradesPart")
		local frame = up and up:FindFirstChild("SurfaceGui") and up.SurfaceGui:FindFirstChild("Frame")
		local btn = moneyButton(frame and frame:FindFirstChild(name))
		if btn then
			out[#out + 1] = btn
		end
	end
	local f = factory()
	local tbl = f and f:FindFirstChild("Table")
	local sign = tbl and tbl:FindFirstChild("TableUpgradeSign")
	local bp = sign and sign:FindFirstChild("BillboardPart")
	local sg = bp and bp:FindFirstChild("SurfaceGui")
	local btn2 = moneyButton(sg and sg:FindFirstChild(name))
	if btn2 then
		out[#out + 1] = btn2
	end
	return out
end
-- CONFIRMED live: the server rejects Buy (returns false) when you stand too far from the board (19.7 studs failed,
-- ~8.5 studs worked), so the script stands in front of the board's face before each purchase.
local function standInFront(btn)
	local sg = btn:FindFirstAncestorWhichIsA("SurfaceGui") or btn:FindFirstAncestorWhichIsA("BillboardGui")
	local part = sg and sg.Parent
	local root = myRoot()
	if not (part and part:IsA("BasePart") and root) then
		return
	end
	local face = (sg:IsA("SurfaceGui") and sg.Face) or Enum.NormalId.Front
	local dir = part.CFrame:VectorToWorldSpace(Vector3.FromNormalId(face))
	root.CFrame = CFrame.new(part.Position + dir * 6, part.Position)
	task.wait(0.35)
end
local function upgradeStep()
	for name, on in pairs(CFG.upTrack) do
		if on then
			for _, btn in ipairs(findUpgradeButtons(name)) do
				local cost = btn:GetAttribute("Cost")
				if cost == nil or cost <= money() then
					standInFront(btn)
					local ok, bought = pcall(function()
						return Remotes.Buy:InvokeServer(btn)
					end)
					if ok and bought then
						stats.upgrades += 1
					end
				end
			end
		end
	end
end

------------------------------------------------------------------ Claim Offline Cash (CONFIRMED mechanic, one-shot button)
local function claimOffline()
	local ok, amount = pcall(function()
		return Remotes.GetOfflineCash:InvokeServer()
	end)
	ui:Toast("Offline cash", ok and ("Claimed: " .. tostring(amount)) or "Nothing to claim / call failed", 3)
end

------------------------------------------------------------------ Anti-AFK (same wheel-tick trick verified against PS99's idle tracker;
-- not separately confirmed against this game's own idle system -- harmless either way)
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
	local f = factory()
	if not f then
		return "<b>Factory not found yet.</b> Make sure your base has loaded in."
	end
	local areas = areasList()
	local dough = hasToolNamed("Dough")
	local cookie = cookieTools()[1]
	return ("Money <b>%d</b> | Areas: <b>%d</b>\nHolding Dough: <b>%s</b> | Holding Cookie: <b>%s</b>\nPlaced %d | Dough taken %d | Bowl fills %d | Purchases %d | Expands %d | Upgrades %d | AFK pulses %d\nLast error: %s"):format(
		money(),
		#areas,
		tostring(dough ~= nil),
		tostring(cookie ~= nil),
		stats.cookiesPlaced,
		stats.doughTaken,
		stats.bowlFills,
		stats.purchases,
		stats.expands,
		stats.upgrades,
		stats.afkPulses,
		stats.lastErr
	)
end

------------------------------------------------------------------ menu
ui = CreateWindow({ title = "osamahub", subtitle = "My Cookie Factory 🍪", discord = "discord.gg/bXEmKqywD2", onClose = function() unload() end })

local tMain = ui:Tab("Main", "home")
local tFarm = ui:Tab("Farming", "farm")
local tShop = ui:Tab("Shop", "shop")
local tSet = ui:Tab("Settings", "gear")

tMain:Section("Live status")
local info = tMain:Info({ text = "...", height = 112 })
tMain:Section("Master controls")
tMain:Toggle({ name = "Pause all automation", description = "Stops every loop below without changing their switches.", callback = function(v) CFG.paused = v end })
tMain:Buttons({ { name = "Claim offline cash", primary = true, callback = function() claimOffline() end } })

tFarm:Section("Production")
tFarm:Toggle({ name = "Auto Dough", description = "Takes dough and fills the bowl automatically. [confirmed mechanic]", callback = function(v) CFG.autoDough = v end })
tFarm:Toggle({ name = "Auto Work Stage", description = "Fires Stage 2/3/4 and Finished prompts whenever available. [best-effort, see file header]", callback = function(v) CFG.autoWorkStage = v end })
tFarm:Toggle({ name = "Auto Sell Cookie / Instant Sell", description = "Places every cookie you hold onto your table via the same Placed remote the game uses. [confirmed mechanic]", callback = function(v) CFG.autoSellCookie = v end })
tFarm:Toggle({ name = "Auto Pick & Place", description = "Alias: runs Auto Dough's pickup/placement together with Auto Sell Cookie's pickup/placement.", callback = function(v) CFG.autoPickPlace = v end })
tFarm:Section("Structures")
tFarm:Toggle({ name = "Auto Buy Tycoon", description = "Walks onto unowned Worker/Conveyor/Restocker pads whenever affordable. Never touches Robux gamepass buttons. [confirmed mechanic]", callback = function(v) CFG.autoBuyTycoon = v end })
tFarm:Toggle({ name = "Auto Touch Pads", description = "Alias of Auto Buy Tycoon's touch loop (the only \"pad\" mechanic the game has).", callback = function(v) CFG.autoTouchPads = v end })
tFarm:Toggle({ name = "Auto Expand", description = "Buys every ExpandSign whenever affordable. [confirmed mechanic]", callback = function(v) CFG.autoExpand = v end })

tShop:Section("Auto Upgrade (cheapest tick is bought every pass)")
tShop:Toggle({ name = "Auto buy upgrades", callback = function(v) CFG.autoUpgrade = v end })
local upNames = { Value = "Cookie Value", CookieLimit = "Cookie Limit", Speed = "Woker Speed", RestockerSpeed = "Restocker Speed", CustomerSpeed = "Customer Speed" }
for _, key in ipairs({ "Value", "CookieLimit", "Speed", "RestockerSpeed", "CustomerSpeed" }) do
	tShop:Toggle({ name = "Upgrade: " .. upNames[key], value = true, callback = function(v) CFG.upTrack[key] = v end })
end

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
			stats.lastErr = name .. ": " .. tostring(e)
			warn("[OsamaHub Cookie] " .. name .. ": " .. tostring(e))
		end
		busy[name] = false
	end)
end

STATE.connect(RunService.Heartbeat, function(dt)
	every("dough", 1.5, dt, doughStep, function() return CFG.autoDough or CFG.autoPickPlace end)
	every("workstage", 1.5, dt, workStageStep, function() return CFG.autoWorkStage end)
	every("cookie", 1.5, dt, cookieStep, function() return CFG.autoSellCookie or CFG.autoPickPlace end)
	every("buytycoon", 1, dt, buyTycoonStep, function() return CFG.autoBuyTycoon or CFG.autoTouchPads end)
	every("expand", 2.5, dt, expandStep, function() return CFG.autoExpand end)
	every("upgrade", 2.5, dt, upgradeStep, function() return CFG.autoUpgrade end)
	every("afk", 45, dt, afkPulse, function() return CFG.antiAfk end)
	every("info", 1, dt, function()
		local ok, s = pcall(statusText)
		if not ok then
			stats.lastErr = "status: " .. tostring(s)
			return
		end
		task.wait() -- game calls taint the thread's capabilities until it yields; UI writes need a clean thread
		pcall(info.Set, info, s)
	end, function() return true end)
end)

STATE.connect(LP.Idled, function()
	if CFG.antiAfk then
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end
end)

getgenv().OsamaHubCookie = { cfg = CFG, stats = stats, status = statusText }
unload = function()
	for k, v in pairs(CFG) do
		if v == true then
			CFG[k] = false
		end
	end
	pcall(function() ui:Destroy() end)
	getgenv().OsamaHubCookie = nil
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
	getgenv().OsamaHubCookie = nil
	pcall(function() ui:Destroy() end)
end)
ui:Toast("OsamaHub", "Loaded. LeftCtrl toggles the menu. Read the top of the file for what's confirmed vs best-effort.", 6)

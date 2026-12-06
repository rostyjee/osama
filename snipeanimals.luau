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
local BASE = "https://d8j0ntlcm91z4.cloudfront.net/user_3DDOTMOE15NMrSVAaizVqlDXljP/"
local ICON_URL = {
	target = BASE .. "hf_20261206_150950_222d45bd-3fa8-469a-bd69-188b6b87b563.png",
	coin = BASE .. "hf_20261206_150951_6ad0a4c2-1925-48fd-8f61-27a062446ac5.png",
	user = BASE .. "hf_20261206_150952_fa8da124-05ba-49ab-8b1e-5af06ff3392c.png",
	grid = BASE .. "hf_20261206_150953_96f25a13-ad59-43a2-8be5-0cf25e44bf2d.png",
	gear = BASE .. "hf_20261206_150955_23848a1a-9ffa-4dde-939f-f70029b642f7.png",
}
local function loadIcon(kind, onReady)
	task.spawn(function()
		pcall(function()
			pcall(makefolder, "OsamaHub")
			local path = "OsamaHub/icon_v3_" .. kind .. ".png"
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

------------------------------------------------------------------ UI library
local C = {
	bg0 = Color3.fromRGB(12, 30, 84),
	bg1 = Color3.fromRGB(9, 17, 44),
	side = Color3.fromRGB(8, 18, 50),
	card = Color3.fromRGB(17, 33, 82),
	card2 = Color3.fromRGB(26, 46, 104),
	accent = Color3.fromRGB(59, 130, 246),
	accent2 = Color3.fromRGB(96, 165, 250),
	text = Color3.fromRGB(240, 244, 255),
	muted = Color3.fromRGB(143, 160, 204),
	line = Color3.fromRGB(52, 74, 140),
	off = Color3.fromRGB(42, 58, 112),
}
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local function tw(o, t, p, style)
	TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), p):Play()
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

function Tab:_newCard()
	self._pn += 1
	local card = make("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.card,
		BorderSizePixel = 0,
		LayoutOrder = self._pn,
	}, self.page)
	corner(card, 14)
	stroke(card, C.line, 1, 0.5)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, card)
	self.card, self._cn, self._rows = card, 0, 0
end

function Tab:Section(name)
	self._pn += 1
	text(self.page, {
		Size = UDim2.new(1, 0, 0, 24),
		Text = string.upper(name),
		TextSize = 11,
		Font = Enum.Font.GothamBold,
		TextColor3 = C.muted,
		LayoutOrder = self._pn,
	})
	self:_newCard()
end

function Tab:_row(h)
	if not self.card then
		self:_newCard()
	end
	self._cn += 1
	local r = make("Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, LayoutOrder = self._cn }, self.card)
	if self._rows > 0 then
		make("Frame", {
			Size = UDim2.new(1, -28, 0, 1),
			Position = UDim2.fromOffset(14, 0),
			BackgroundColor3 = C.line,
			BackgroundTransparency = 0.6,
			BorderSizePixel = 0,
		}, r)
	end
	self._rows += 1
	return r
end

local function rowTitle(r, o, rightPad)
	if o.description then
		text(r, { Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -rightPad, 0, 18), Text = o.name })
		text(r, {
			Position = UDim2.fromOffset(16, 29),
			Size = UDim2.new(1, -rightPad, 0, 30),
			Text = o.description,
			TextSize = 11,
			TextColor3 = C.muted,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			Font = Enum.Font.Gotham,
		})
	else
		text(r, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -rightPad, 1, 0), Text = o.name })
	end
end

function Tab:Toggle(o)
	local r = self:_row(o.description and 68 or 44)
	rowTitle(r, o, 96)
	local pill = make("Frame", {
		AnchorPoint = Vector2.new(1, o.description and 0 or 0.5),
		Position = o.description and UDim2.new(1, -16, 0, 22) or UDim2.new(1, -16, 0.5, 0),
		Size = UDim2.fromOffset(46, 26),
		BackgroundColor3 = C.off,
		BorderSizePixel = 0,
	}, r)
	corner(pill, 13)
	local pg = grad(pill, C.accent2, C.accent, 0)
	pg.Enabled = false
	local knob = make("Frame", { Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = C.text, BorderSizePixel = 0 }, pill)
	corner(knob, 10)
	local state = false
	local h = {}
	function h:Set(v, silent)
		state = v and true or false
		pg.Enabled = state
		tw(pill, 0.25, { BackgroundColor3 = state and Color3.new(1, 1, 1) or C.off })
		tw(knob, 0.3, { Position = state and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3) }, Enum.EasingStyle.Back)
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
	if o.value then
		h:Set(true, true)
	end
	return h
end

function Tab:Slider(o)
	local r = self:_row(48)
	text(r, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0.34, 0, 1, 0), Text = o.name, TextTruncate = Enum.TextTruncate.AtEnd })
	local track = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0.38, 0, 0.5, 0),
		Size = UDim2.new(0.62, -84, 0, 8),
		BackgroundColor3 = C.off,
		BorderSizePixel = 0,
	}, r)
	corner(track, 4)
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, track)
	corner(fill, 4)
	grad(fill, C.accent, C.accent2, 0)
	local knob = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = C.text,
		BorderSizePixel = 0,
	}, track)
	corner(knob, 9)
	stroke(knob, C.accent, 2, 0)
	local valLbl = text(r, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0.5, 0),
		Size = UDim2.fromOffset(64, 20),
		TextXAlignment = RIGHT,
	})
	local lo, hi, step = o.min, o.max, o.step or 1
	local cur = o.value or lo
	local h = {}
	local function show(animate)
		local f = (cur - lo) / (hi - lo)
		if animate then
			tw(fill, 0.08, { Size = UDim2.fromScale(f, 1) })
			tw(knob, 0.08, { Position = UDim2.fromScale(f, 0.5) })
		else
			fill.Size = UDim2.fromScale(f, 1)
			knob.Position = UDim2.fromScale(f, 0.5)
		end
		valLbl.Text = o.format and o.format(cur) or (tostring(cur) .. (o.suffix or ""))
	end
	function h:Set(v, silent)
		v = math.clamp(math.floor((v - lo) / step + 0.5) * step + lo, lo, hi)
		cur = v
		show(true)
		if not silent then
			safe(o.callback, cur)
		end
	end
	function h:Get()
		return cur
	end
	local hit = make("TextButton", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0.38, 0, 0.5, 0),
		Size = UDim2.new(0.62, -84, 0, 28),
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
			tw(knob, 0.15, { Size = UDim2.fromOffset(22, 22) }, Enum.EasingStyle.Back)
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
			tw(knob, 0.15, { Size = UDim2.fromOffset(18, 18) })
		end
	end)
	cur = math.clamp(cur, lo, hi)
	show(false)
	return h
end

function Tab:Dropdown(o)
	local r = self:_row(48)
	text(r, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -210, 1, 0), Text = o.name })
	local btn = make("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0.5, 0),
		Size = UDim2.fromOffset(170, 32),
		BackgroundColor3 = C.card2,
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
	}, r)
	corner(btn, 10)
	stroke(btn, C.line, 1, 0.45)
	btn.MouseEnter:Connect(function()
		tw(btn, 0.15, { BackgroundColor3 = C.line })
	end)
	btn.MouseLeave:Connect(function()
		tw(btn, 0.15, { BackgroundColor3 = C.card2 })
	end)
	local cur = o.value or o.options[1]
	local val = text(btn, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -36, 1, 0), Text = cur, TextSize = 13 })
	local chev = text(btn, { Position = UDim2.new(1, -24, 0, 0), Size = UDim2.fromOffset(14, 32), Text = "v", TextSize = 11, TextColor3 = C.muted, Font = Enum.Font.GothamBold })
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
		local h2 = math.min(#o.options, 6) * 32 + 10
		local px, py = btn.AbsolutePosition.X - gui.AbsolutePosition.X, btn.AbsolutePosition.Y - gui.AbsolutePosition.Y + 38
		popup = make("Frame", {
			Position = UDim2.fromOffset(px, py - 6),
			Size = UDim2.fromOffset(170, h2),
			BackgroundColor3 = C.card2,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 51,
		}, gui)
		corner(popup, 12)
		stroke(popup, C.line, 1, 0.3)
		tw(popup, 0.18, { Position = UDim2.fromOffset(px, py), BackgroundTransparency = 0 })
		local list = make("ScrollingFrame", {
			Size = UDim2.new(1, -10, 1, -10),
			Position = UDim2.fromOffset(5, 5),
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
				Size = UDim2.new(1, 0, 0, 32),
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
			corner(it, 8)
			it.MouseEnter:Connect(function()
				tw(it, 0.12, { BackgroundTransparency = 0.8 })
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

function Tab:Keybind(o)
	local r = self:_row(48)
	text(r, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -170, 1, 0), Text = o.name })
	local btn = make("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0.5, 0),
		Size = UDim2.fromOffset(120, 32),
		BackgroundColor3 = C.card2,
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
	}, r)
	corner(btn, 10)
	local st = stroke(btn, C.line, 1, 0.45)
	local cur = o.value or Enum.KeyCode.RightShift
	local lbl = text(btn, { Size = UDim2.fromScale(1, 1), Text = cur.Name, TextXAlignment = Enum.TextXAlignment.Center, TextSize = 13 })
	local listening = false
	btn.MouseButton1Click:Connect(function()
		listening = true
		lbl.Text = "press a key..."
		st.Color = C.accent
		st.Transparency = 0
	end)
	STATE.connect(UIS.InputBegan, function(i, gp)
		if listening then
			if i.UserInputType == Enum.UserInputType.Keyboard then
				listening = false
				if i.KeyCode ~= Enum.KeyCode.Escape then
					cur = i.KeyCode
				end
				lbl.Text = cur.Name
				st.Color = C.line
				st.Transparency = 0.45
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

function Tab:Buttons(list)
	local r = self:_row(56)
	local n = #list
	local row = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, r)
	make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, row)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 10),
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, row)
	for i, b in ipairs(list) do
		local cell = make("Frame", {
			Size = UDim2.new(1 / n, -(10 * (n - 1)) / n, 0, 36),
			BackgroundTransparency = 1,
			LayoutOrder = i,
		}, row)
		local bgf = make("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = b.primary and Color3.new(1, 1, 1) or C.card2,
			BorderSizePixel = 0,
		}, cell)
		corner(bgf, 10)
		if b.primary then
			grad(bgf, C.accent2, C.accent, 0)
		else
			stroke(bgf, C.accent, 1.5, 0.2)
		end
		local btn = make("TextButton", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = b.name,
			TextColor3 = C.text,
			TextSize = 13,
			Font = Enum.Font.GothamBold,
			AutoButtonColor = false,
		}, cell)
		btn.MouseEnter:Connect(function()
			tw(bgf, 0.15, { BackgroundTransparency = 0.15 })
		end)
		btn.MouseLeave:Connect(function()
			tw(bgf, 0.15, { BackgroundTransparency = 0 })
		end)
		btn.MouseButton1Click:Connect(function()
			tw(cell, 0.08, { Size = UDim2.new(1 / n, -(10 * (n - 1)) / n - 4, 0, 32) })
			task.delay(0.1, function()
				if cell.Parent then
					tw(cell, 0.18, { Size = UDim2.new(1 / n, -(10 * (n - 1)) / n, 0, 36) }, Enum.EasingStyle.Back)
				end
			end)
			safe(b.callback)
		end)
	end
end

local CURSOR_BIND = "OsamaHubCursor"

local function CreateWindow(o)
	local W = {}
	local gui = make("ScreenGui", {
		Name = "OsamaHubUI",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 100000,
		IgnoreGuiInset = true,
	}, gethui())
	W.screen = gui

	local holder = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(760, 450),
		BackgroundTransparency = 1,
	}, gui)
	W.gui = holder
	local scale = make("UIScale", { Scale = 0.9 }, holder)

	-- the game's scope hides the cursor and locks it to the center every frame;
	-- while the menu is open we take it back (runs after the game's own render steps)
	pcall(RunService.UnbindFromRenderStep, RunService, CURSOR_BIND)
	RunService:BindToRenderStep(CURSOR_BIND, Enum.RenderPriority.Last.Value + 1, function()
		if holder.Visible then
			UIS.MouseBehavior = Enum.MouseBehavior.Default
			UIS.MouseIconEnabled = true
		end
	end)

	for i = 1, 5 do
		local s = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 4 + i),
			Size = UDim2.new(1, i * 10, 1, i * 10),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.5 + i * 0.09,
			BorderSizePixel = 0,
			ZIndex = 0,
		}, holder)
		corner(s, 22 + i * 5)
	end

	local main = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, holder)
	corner(main, 22)
	grad(main, C.bg0, C.bg1, 135)
	stroke(main, C.line, 1, 0.4)

	-- sidebar
	local side = make("Frame", {
		Size = UDim2.new(0.22, 0, 1, 0),
		BackgroundColor3 = C.side,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
	}, main)
	make("Frame", {
		Size = UDim2.new(0, 1, 1, 0),
		Position = UDim2.new(1, -1, 0, 0),
		BackgroundColor3 = C.line,
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
	}, side)
	local ring = make("Frame", {
		Position = UDim2.fromOffset(14, 16),
		Size = UDim2.fromOffset(38, 38),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, side)
	corner(ring, 19)
	grad(ring, C.accent2, C.accent, 45)
	local inner = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(28, 28),
		BackgroundColor3 = C.side,
		BorderSizePixel = 0,
	}, ring)
	corner(inner, 14)
	local dot = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(12, 12),
		BackgroundColor3 = C.accent2,
		BorderSizePixel = 0,
	}, inner)
	corner(dot, 6)
	text(side, {
		Position = UDim2.fromOffset(60, 16),
		Size = UDim2.new(1, -64, 0, 20),
		Text = o.title,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
	})
	text(side, {
		Position = UDim2.fromOffset(60, 36),
		Size = UDim2.new(1, -64, 0, 16),
		Text = o.subtitle or "",
		TextSize = 11,
		Font = Enum.Font.Gotham,
		TextColor3 = C.muted,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local tabList = make("Frame", {
		Position = UDim2.fromOffset(10, 74),
		Size = UDim2.new(1, -20, 1, -74 - 58),
		BackgroundTransparency = 1,
	}, side)
	make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, tabList)

	-- content
	local content = make("Frame", {
		Position = UDim2.new(0.22, 0, 0, 0),
		Size = UDim2.new(0.78, 0, 1, 0),
		BackgroundTransparency = 1,
	}, main)
	local top = make("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1 }, content)
	local title = text(top, {
		Position = UDim2.fromOffset(20, 0),
		Size = UDim2.new(1, -110, 1, 0),
		Font = Enum.Font.GothamBold,
		TextSize = 18,
	})
	local function topBtn(label, xOff)
		local b = make("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, xOff, 0.5, 0),
			Size = UDim2.fromOffset(28, 28),
			BackgroundColor3 = C.card2,
			BackgroundTransparency = 1,
			Text = label,
			TextColor3 = C.muted,
			TextSize = 16,
			Font = Enum.Font.GothamBold,
			AutoButtonColor = false,
		}, top)
		corner(b, 14)
		b.MouseEnter:Connect(function()
			tw(b, 0.15, { BackgroundTransparency = 0, TextColor3 = C.text })
		end)
		b.MouseLeave:Connect(function()
			tw(b, 0.15, { BackgroundTransparency = 1, TextColor3 = C.muted })
		end)
		return b
	end
	local minBtn = topBtn("-", -48)
	local closeBtn = topBtn("x", -14)
	local pages = make("Frame", {
		Position = UDim2.fromOffset(0, 52),
		Size = UDim2.new(1, 0, 1, -52),
		BackgroundTransparency = 1,
	}, content)

	-- drag
	local dragging, dragStart, startPos = false, nil, nil
	top.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, i.Position, holder.Position
		end
	end)
	STATE.connect(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - dragStart
			holder.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	STATE.connect(UIS.InputEnded, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	-- tabs
	local tabs, current = {}, nil
	local function select(t)
		if current == t then
			return
		end
		for _, x in ipairs(tabs) do
			local on = x == t
			x.page.Visible = on
			tw(x.pill, 0.25, { BackgroundTransparency = on and 0 or 1 })
			tw(x.img, 0.25, { ImageColor3 = on and Color3.new(1, 1, 1) or C.muted })
			tw(x.lbl, 0.25, { TextColor3 = on and Color3.new(1, 1, 1) or C.muted })
		end
		current = t
		title.Text = t.name
	end
	function W:Tab(name, icon)
		local btn = make("TextButton", {
			Size = UDim2.new(1, 0, 0, 40),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			LayoutOrder = #tabs + 1,
		}, tabList)
		local pill = make("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		}, btn)
		corner(pill, 12)
		grad(pill, C.accent2, C.accent, 0)
		local img = make("ImageLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(12, 9),
			Size = UDim2.fromOffset(22, 22),
			ImageColor3 = C.muted,
		}, btn)
		loadIcon(icon, function(asset)
			img.Image = asset
		end)
		local lbl = text(btn, {
			Position = UDim2.fromOffset(42, 0),
			Size = UDim2.new(1, -46, 1, 0),
			Text = name,
			TextColor3 = C.muted,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local page = make("ScrollingFrame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = C.accent,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Visible = false,
		}, pages)
		make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }, page)
		make("UIPadding", {
			PaddingLeft = UDim.new(0, 16),
			PaddingRight = UDim.new(0, 16),
			PaddingTop = UDim.new(0, 4),
			PaddingBottom = UDim.new(0, 16),
		}, page)
		local t = setmetatable({ name = name, page = page, pill = pill, img = img, lbl = lbl, _pn = 0, _cn = 0, _rows = 0, win = W }, Tab)
		tabs[#tabs + 1] = t
		btn.MouseEnter:Connect(function()
			if current ~= t then
				tw(pill, 0.15, { BackgroundTransparency = 0.85 })
			end
		end)
		btn.MouseLeave:Connect(function()
			if current ~= t then
				tw(pill, 0.15, { BackgroundTransparency = 1 })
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

	-- discord
	local dc = make("TextButton", {
		Position = UDim2.new(0, 10, 1, -48),
		Size = UDim2.new(1, -20, 0, 38),
		BackgroundColor3 = C.card2,
		Text = "Discord",
		TextColor3 = C.text,
		TextSize = 13,
		Font = Enum.Font.GothamBold,
		AutoButtonColor = false,
		BorderSizePixel = 0,
	}, side)
	corner(dc, 12)
	stroke(dc, C.accent, 1.2, 0.3)
	dc.MouseEnter:Connect(function()
		tw(dc, 0.15, { BackgroundColor3 = C.line })
	end)
	dc.MouseLeave:Connect(function()
		tw(dc, 0.15, { BackgroundColor3 = C.card2 })
	end)

	-- toasts
	local toasts = make("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -20, 1, -20),
		Size = UDim2.fromOffset(300, 500),
		BackgroundTransparency = 1,
	}, gui)
	make("UIListLayout", {
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, toasts)
	function W:Toast(ttl, msg, dur)
		local wrap = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, toasts)
		local t = make("Frame", {
			Position = UDim2.fromOffset(330, 0),
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = C.card2,
			BorderSizePixel = 0,
		}, wrap)
		corner(t, 14)
		stroke(t, C.accent, 1.2, 0.2)
		make("UIPadding", {
			PaddingLeft = UDim.new(0, 14),
			PaddingRight = UDim.new(0, 14),
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, 10),
		}, t)
		make("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, t)
		text(t, {
			Size = UDim2.new(1, 0, 0, 18),
			Text = "<b>" .. tostring(ttl) .. "</b>",
			RichText = true,
			TextSize = 14,
			LayoutOrder = 1,
		})
		text(t, {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = tostring(msg or ""),
			TextWrapped = true,
			TextSize = 12,
			TextColor3 = C.muted,
			Font = Enum.Font.Gotham,
			TextYAlignment = Enum.TextYAlignment.Top,
			LayoutOrder = 2,
		})
		tw(t, 0.4, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back)
		task.delay(dur or 4, function()
			if t.Parent then
				tw(t, 0.3, { Position = UDim2.fromOffset(330, 0) })
				task.wait(0.35)
				wrap:Destroy()
			end
		end)
	end

	function W:Toggle()
		if holder.Visible then
			holder.Visible = false
		else
			scale.Scale = 0.92
			holder.Visible = true
			tw(scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end
	function W:Destroy()
		pcall(RunService.UnbindFromRenderStep, RunService, CURSOR_BIND)
		gui:Destroy()
	end
	dc.MouseButton1Click:Connect(function()
		local ok = pcall(setclipboard, "https://" .. (o.discord or "discord.gg/bXEmKqywD2"))
		W:Toast("Discord", ok and "Invite link copied to clipboard" or "Could not copy the link", 3)
	end)
	minBtn.MouseButton1Click:Connect(function()
		W:Toggle()
	end)
	closeBtn.MouseButton1Click:Connect(function()
		safe(o.onClose)
	end)
	tw(scale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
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

local tSnipe = ui:Tab("Sniper", "target")
local tEco = ui:Tab("Economy", "coin")
local tAfk = ui:Tab("AFK Train", "user")
local tMisc = ui:Tab("Misc", "grid")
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

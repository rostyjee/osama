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

------------------------------------------------------------------ UI library
local C = {
	bg0 = Color3.fromRGB(16, 30, 78),
	bg1 = Color3.fromRGB(6, 11, 30),
	side = Color3.fromRGB(7, 14, 38),
	card = Color3.fromRGB(14, 27, 66),
	card2 = Color3.fromRGB(24, 44, 100),
	accent = Color3.fromRGB(56, 125, 255),
	accent2 = Color3.fromRGB(104, 190, 255),
	text = Color3.fromRGB(243, 247, 255),
	muted = Color3.fromRGB(136, 156, 204),
	line = Color3.fromRGB(46, 70, 138),
	off = Color3.fromRGB(38, 54, 108),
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

local function CreateWindow(o)
	local W = {}
	local gui = make("ScreenGui", {
		Name = "OsamaHubUI_PS99",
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

	local main = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, holder)
	corner(main, 22)
	grad(main, C.bg0, C.bg1, 135)
	local mst = stroke(main, Color3.new(1, 1, 1), 1.5, 0.25)
	make("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, C.accent2),
			ColorSequenceKeypoint.new(0.5, C.line),
			ColorSequenceKeypoint.new(1, C.accent),
		}),
		Rotation = 135,
	}, mst)

	-- sidebar
	local side = make("Frame", {
		Size = UDim2.new(0.22, 0, 1, 0),
		BackgroundColor3 = C.side,
		BorderSizePixel = 0,
	}, main)
	corner(side, 22)
	make("Frame", {
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromScale(0.5, 1),
		BackgroundColor3 = C.side,
		BorderSizePixel = 0,
	}, side)
	make("Frame", {
		Size = UDim2.new(0, 1, 1, 0),
		Position = UDim2.new(1, -1, 0, 0),
		BackgroundColor3 = C.line,
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
	}, side)
	local logo = make("ImageLabel", {
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.fromOffset(44, 44),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
	}, side)
	loadIcon("logo", function(asset)
		logo.Image = asset
	end)
	text(side, {
		Position = UDim2.fromOffset(64, 17),
		Size = UDim2.new(1, -64, 0, 20),
		Text = o.title,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
	})
	text(side, {
		Position = UDim2.fromOffset(64, 37),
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
		Position = UDim2.new(0, 10, 1, -52),
		Size = UDim2.new(1, -20, 0, 40),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
	}, side)
	corner(dc, 12)
	grad(dc, C.accent2, C.accent, 0)
	local dcIcon = make("ImageLabel", {
		Position = UDim2.fromOffset(12, 9),
		Size = UDim2.fromOffset(22, 22),
		BackgroundTransparency = 1,
	}, dc)
	loadIcon("chat", function(asset)
		dcIcon.Image = asset
	end)
	text(dc, {
		Position = UDim2.fromOffset(42, 0),
		Size = UDim2.new(1, -46, 1, 0),
		Text = "Discord",
		TextSize = 13,
		Font = Enum.Font.GothamBold,
		TextColor3 = Color3.new(1, 1, 1),
	})
	dc.MouseEnter:Connect(function()
		tw(dc, 0.15, { BackgroundTransparency = 0.12 })
	end)
	dc.MouseLeave:Connect(function()
		tw(dc, 0.15, { BackgroundTransparency = 0 })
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

------------------------------------------------------------------ Tab:Info (read-only text row)
function Tab:Info(o)
	local r = self:_row(o.height or 96)
	local lbl = text(r, {
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -32, 1, -16),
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
ui = CreateWindow({ title = "osamahub", subtitle = "Pet Simulator 99 | Squishy Trading", discord = "discord.gg/bXEmKqywD2", onClose = function() unload() end })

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

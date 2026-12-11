-- OsamaHub | Dogs of War | Aim assist + ESP | own UI
-- =====================================================================
-- VERIFICATION STATUS (read before relying on anything):
--   CONFIRMED live on this client (placeId 121395544767340):
--     - Enemy detection : game's own module ReplicatedFirst.src.Managers.Team
--                         GetPlayerTeamId(plr): 1 / 2 = team ids, 0 = no character.
--                         IAmOnTeam(id) = true for my team. (Roblox Player.Team is NOT used.)
--     - Characters      : workspace[<PlayerName>], R15, Humanoid / HumanoidRootPart / Head /
--                         UpperTorso. Dead players keep their model with Health = 0.
--     - Camera          : CameraType Custom, first person, MouseBehavior LockCenter,
--                         FieldOfView ~72 (vertical), viewport read at runtime.
--     - Shooting        : ShootCore.Shoot() fires from workspace.CurrentCamera.CFrame, so
--                         turning the camera is what aims the shot.
--     - Executor        : mousemoverel, Drawing, isrbxactive are present.
--     - Mouse scale     : mousemoverel(100, 0) turned the camera 5.00 deg yaw and
--                         mousemoverel(0, 100) turned it 3.85 deg pitch (MouseDeltaSensitivity
--                         0.1, UserGameSettings 1). That is the DEFAULT calibration below;
--                         it depends on your sensitivity -> use "Calibrate mouse" after
--                         changing it. Scaling while ADS is NOT measured.
--   NOT VERIFIED here (needs your eyes in-game):
--     - ESP box/text alignment on every character pose and how the aim feels per strength.
--     - Whether the server accepts every shot the camera lines up (no remote was changed,
--       the script only moves the mouse; nothing is sent to the server by this script).
--   Unset-vs-real: a missing game module is reported in the status box, never faked.
-- =====================================================================

local STATE = STATE
if type(STATE) ~= "table" then
	local prev = getgenv().__OsamaHubDoWState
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
	getgenv().__OsamaHubDoWState = STATE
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
	local old = getgenv().OsamaHubDoW
	if old and old.cfg then
		for k, v in pairs(old.cfg) do
			if v == true then
				old.cfg[k] = false
			end
		end
	end
	local prev = gethui():FindFirstChild("OsamaHubUI_DoW")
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

------------------------------------------------------------------ game logic (Dogs of War)
local ui
local unload
local PLACE_ID = 121395544767340
if game.PlaceId ~= PLACE_ID then
	warn("[OsamaHub DoW] wrong place: " .. tostring(game.PlaceId))
	return
end

local PhysicsService = game:GetService("PhysicsService")
local HAS_MOUSE = type(mousemoverel) == "function"
local HAS_DRAW = type(Drawing) == "table" and type(Drawing.new) == "function"

local CFG = {
	aim = false,
	aimRmb = true,
	aimFov = 150, -- pixels around the crosshair
	aimStrength = 35, -- percent of the remaining error closed per 1/60 s
	aimHead = true,
	aimTeamCheck = true,
	aimVisible = true,
	aimDist = 800,
	aimSticky = true,
	showFov = true,
	esp = false,
	espBox = true,
	espName = true,
	espHealth = true,
	espDist = true,
	espTeam = false,
	espMaxDist = 1500,
	espTextSize = 13,
	espSkeleton = false,
	espTracers = false,
	espChams = false,
	chamsFill = 55, -- fill transparency, percent
	chamsSpeed = 10, -- shimmer speed, x0.1
}
-- counts of mousemoverel per camera degree (measured, see header); user can re-measure
local CAL = { yaw = 20, pitch = 26, note = "default (measured 100 counts = 5.00 / 3.85 deg)", busy = false }
local stats = { enemies = 0, tracked = 0, locked = "-", lastErr = nil }
local aimKey -- Keybind handle (keyboard aim key when RMB mode is off)

------------------------------------------------------------------ team API (the game's own module)
local Team
local teamErr
do
	local ok, m = pcall(function()
		return require(game:GetService("ReplicatedFirst").src.Managers.Team)
	end)
	if ok and type(m) == "table" and type(m.GetPlayerTeamId) == "function" and type(m.IAmOnTeam) == "function" then
		Team = m
	else
		teamErr = tostring(m)
	end
end

-- true = enemy, false = teammate, nil = no character / not in a team yet
local function classify(p)
	if not Team then
		return true
	end
	local ok, id = pcall(Team.GetPlayerTeamId, p)
	if not ok or id == nil or id == 0 then
		return nil
	end
	local ok2, mine = pcall(Team.IAmOnTeam, id)
	if not ok2 then
		return nil
	end
	return not mine
end

------------------------------------------------------------------ per-0.25s snapshot of players
local ents = {}
local R15_BONES = {
	{ "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
	{ "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
	{ "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
	{ "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
	{ "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
pcall(function()
	if PhysicsService:IsCollisionGroupRegistered("shoot") then
		rayParams.CollisionGroup = "shoot"
	end
end)

local function snapshot()
	local list, ex = {}, {}
	if LP.Character then
		ex[#ex + 1] = LP.Character
	end
	local enemies = 0
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP then
			local ch = p.Character or workspace:FindFirstChild(p.Name)
			if ch and ch:IsA("Model") then
				ex[#ex + 1] = ch
				local hum = ch:FindFirstChildOfClass("Humanoid")
				local hrp = ch:FindFirstChild("HumanoidRootPart")
				local head = ch:FindFirstChild("Head")
				local torso = ch:FindFirstChild("UpperTorso") or hrp
				local enemy = classify(p)
				if hum and hrp and head and torso and enemy ~= nil then
					local bones = {}
					for _, pair in ipairs(R15_BONES) do
						local a, b = ch:FindFirstChild(pair[1]), ch:FindFirstChild(pair[2])
						if a and b then
							bones[#bones + 1] = { a, b }
						end
					end
					list[#list + 1] = {
						bones = bones,
						player = p,
						name = (p.DisplayName ~= "" and p.DisplayName) or p.Name,
						char = ch,
						hum = hum,
						hrp = hrp,
						head = head,
						torso = torso,
						enemy = enemy,
					}
					if enemy then
						enemies += 1
					end
				end
			end
		end
	end
	ents = list
	stats.tracked = #list
	stats.enemies = enemies
	rayParams.FilterDescendantsInstances = ex
end

local function isAlive(e)
	return e.char.Parent ~= nil and e.hum.Parent ~= nil and e.hum.Health > 0 and e.head.Parent ~= nil and e.hrp.Parent ~= nil
end

local function lineClear(from, to)
	return workspace:Raycast(from, to - from, rayParams) == nil
end

------------------------------------------------------------------ aim
local aimState = { target = nil, accX = 0, accY = 0 }

local function aimWanted()
	if not CFG.aim or not HAS_MOUSE then
		return false
	end
	if UIS:GetFocusedTextBox() then
		return false
	end
	if UIS.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
		return false -- menu open / chat / lobby: the camera is not mouse-driven, do not move the cursor
	end
	if type(isrbxactive) == "function" and not isrbxactive() then
		return false
	end
	if CFG.aimRmb then
		return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
	end
	local k = aimKey and aimKey:Get()
	return k ~= nil and UIS:IsKeyDown(k)
end

-- returns screenPos, offsetFromCenter or nil
local function evalTarget(e, cam, center, camPos, fovPx)
	if not isAlive(e) then
		return nil
	end
	if CFG.aimTeamCheck and not e.enemy then
		return nil
	end
	local part = CFG.aimHead and e.head or e.torso
	local pos = part.Position
	if (pos - camPos).Magnitude > CFG.aimDist then
		return nil
	end
	local v = cam:WorldToViewportPoint(pos)
	if v.Z <= 0 then
		return nil
	end
	local sp = Vector2.new(v.X, v.Y)
	local off = (sp - center).Magnitude
	if off > fovPx then
		return nil
	end
	if CFG.aimVisible and not lineClear(camPos, pos) then
		return nil
	end
	return sp, off
end

local function releaseAim()
	aimState.target = nil
	aimState.accX, aimState.accY = 0, 0
	stats.locked = "-"
end

local function aimStep(dt)
	local cam = workspace.CurrentCamera
	if not cam or not aimWanted() then
		releaseAim()
		return
	end
	local myHum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
	if not myHum or myHum.Health <= 0 then
		releaseAim()
		return
	end
	local vp = cam.ViewportSize
	local center = vp / 2
	local camPos = cam.CFrame.Position
	local f = (vp.Y / 2) / math.tan(math.rad(cam.FieldOfView) / 2)

	local best, bestSp, bestOff
	local cur = aimState.target
	if CFG.aimSticky and cur then
		local sp, off = evalTarget(cur, cam, center, camPos, CFG.aimFov * 1.5)
		if sp then
			best, bestSp, bestOff = cur, sp, off
		end
	end
	if not best then
		for _, e in ipairs(ents) do
			local sp, off = evalTarget(e, cam, center, camPos, CFG.aimFov)
			if sp and (not bestOff or off < bestOff) then
				best, bestSp, bestOff = e, sp, off
			end
		end
	end
	if not best then
		releaseAim()
		return
	end
	aimState.target = best
	stats.locked = best.name

	local ex, ey = bestSp.X - center.X, bestSp.Y - center.Y
	if math.abs(ex) < 1 and math.abs(ey) < 1 then
		return
	end
	local yawDeg = math.deg(math.atan(ex / f))
	local pitchDeg = math.deg(math.atan(ey / f))
	local strength = math.clamp(CFG.aimStrength / 100, 0.02, 1)
	local frac = 1 - (1 - strength) ^ (math.clamp(dt, 0, 0.1) * 60)
	-- +x counts turn right, +y counts turn down (measured)
	aimState.accX = math.clamp(aimState.accX + yawDeg * CAL.yaw * frac, -400, 400)
	aimState.accY = math.clamp(aimState.accY + pitchDeg * CAL.pitch * frac, -400, 400)
	local ix = aimState.accX >= 0 and math.floor(aimState.accX) or math.ceil(aimState.accX)
	local iy = aimState.accY >= 0 and math.floor(aimState.accY) or math.ceil(aimState.accY)
	if ix ~= 0 or iy ~= 0 then
		aimState.accX -= ix
		aimState.accY -= iy
		mousemoverel(ix, iy)
	end
end

------------------------------------------------------------------ Drawing objects (ESP + FOV circle)
local drawings = {}
local fovCircle
local COL_ENEMY = Color3.fromRGB(255, 70, 70)
local COL_FRIEND = Color3.fromRGB(80, 200, 255)
local COL_VISIBLE = Color3.fromRGB(70, 255, 90)
local COL_HIDDEN = Color3.fromRGB(255, 50, 50)

-- enemy colour by line of sight (cached 0.1 s per player); teammates stay blue
local function visColor(e, camPos)
	if not e.enemy then
		return COL_FRIEND
	end
	local now = os.clock()
	if not e.visT or now - e.visT > 0.1 then
		e.visT = now
		e.vis = lineClear(camPos, e.head.Position) or lineClear(camPos, e.torso.Position)
	end
	return e.vis and COL_VISIBLE or COL_HIDDEN
end

local function newDraw(class, props)
	local d = Drawing.new(class)
	for k, v in pairs(props) do
		d[k] = v
	end
	return d
end

local function getDraw(e)
	local d = drawings[e.player]
	if d then
		return d
	end
	d = {
		boxOut = newDraw("Square", { Thickness = 3, Filled = false, Color = Color3.new(0, 0, 0), Visible = false, ZIndex = 1 }),
		box = newDraw("Square", { Thickness = 1, Filled = false, Visible = false, ZIndex = 2 }),
		name = newDraw("Text", { Center = true, Outline = true, Size = 13, Visible = false, ZIndex = 3 }),
		dist = newDraw("Text", { Center = true, Outline = true, Size = 13, Visible = false, ZIndex = 3 }),
		hpBg = newDraw("Square", { Filled = true, Color = Color3.new(0, 0, 0), Visible = false, ZIndex = 1 }),
		hp = newDraw("Square", { Filled = true, Visible = false, ZIndex = 2 }),
	}
	d.tracer = newDraw("Line", { Thickness = 1, Visible = false, ZIndex = 1 })
	for i = 1, #R15_BONES do
		d["bone" .. i] = newDraw("Line", { Thickness = 1.5, Visible = false, ZIndex = 2 })
	end
	drawings[e.player] = d
	return d
end

local function hideDraw(d)
	for _, o in pairs(d) do
		o.Visible = false
	end
end

local function removeDraw(p)
	local d = drawings[p]
	if d then
		for _, o in pairs(d) do
			pcall(function()
				o:Remove()
			end)
		end
		drawings[p] = nil
	end
end

local chams = {}
local chamsFolder
local function removeChams(p)
	local h = chams[p]
	if h then
		pcall(function()
			h:Destroy()
		end)
		chams[p] = nil
	end
end
local function clearChams()
	for p in pairs(chams) do
		removeChams(p)
	end
	if chamsFolder then
		pcall(function()
			chamsFolder:Destroy()
		end)
		chamsFolder = nil
	end
end

local CYAN = Color3.fromRGB(120, 220, 255)
local function chamsStep()
	if not CFG.espChams then
		if next(chams) or chamsFolder then
			clearChams()
		end
		return
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	if not chamsFolder or not chamsFolder.Parent then
		chamsFolder = Instance.new("Folder")
		chamsFolder.Name = "OsamaHubChams_DoW"
		chamsFolder.Parent = gethui()
	end
	local camPos = cam.CFrame.Position
	local t = os.clock() * (CFG.chamsSpeed / 10)
	local seen = {}
	for i, e in ipairs(ents) do
		local want = isAlive(e) and (e.enemy or CFG.espTeam) and (e.hrp.Position - camPos).Magnitude <= CFG.espMaxDist
		if want then
			seen[e.player] = true
			local h = chams[e.player]
			if not h or h.Parent ~= chamsFolder then
				h = Instance.new("Highlight")
				h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				h.Parent = chamsFolder
				chams[e.player] = h
			end
			h.Adornee = e.char
			-- green = enemy visible, red = hidden, blue = teammate; shimmer pulses the tone toward white
			local k = (math.sin(t * 2.2 + i * 0.7) + 1) / 2
			local base = visColor(e, camPos)
			h.FillColor = base:Lerp(Color3.new(1, 1, 1), k * 0.3)
			h.OutlineColor = Color3.new(1, 1, 1):Lerp(base, k)
			h.FillTransparency = math.clamp(CFG.chamsFill / 100 + 0.12 * math.sin(t * 3 + i), 0, 1)
			h.OutlineTransparency = 0.05
			h.Enabled = true
		end
	end
	for p in pairs(chams) do
		if not seen[p] then
			removeChams(p)
		end
	end
end

local function removeAllDraw()
	clearChams()
	for p in pairs(drawings) do
		removeDraw(p)
	end
	if fovCircle then
		pcall(function()
			fovCircle:Remove()
		end)
		fovCircle = nil
	end
end

local function espStep()
	local cam = workspace.CurrentCamera
	if not HAS_DRAW or not cam then
		return
	end
	local vp = cam.ViewportSize
	if not fovCircle then
		fovCircle = newDraw("Circle", { NumSides = 64, Thickness = 1, Filled = false, Color = Color3.new(1, 1, 1), Transparency = 1, Visible = false, ZIndex = 4 })
	end
	fovCircle.Visible = CFG.aim and CFG.showFov
	fovCircle.Radius = CFG.aimFov
	fovCircle.Position = vp / 2

	if not CFG.esp then
		for p in pairs(drawings) do
			removeDraw(p)
		end
		return
	end
	local camPos = cam.CFrame.Position
	local seen = {}
	for _, e in ipairs(ents) do
		seen[e.player] = true
		local d = getDraw(e)
		local show = false
		if isAlive(e) and (e.enemy or CFG.espTeam) then
			local dist = (e.hrp.Position - camPos).Magnitude
			if dist <= CFG.espMaxDist then
				local top = cam:WorldToViewportPoint(e.head.Position + Vector3.new(0, e.head.Size.Y / 2 + 0.15, 0))
				local bot = cam:WorldToViewportPoint(e.hrp.Position - Vector3.new(0, e.hum.HipHeight + e.hrp.Size.Y / 2, 0))
				if top.Z > 0 and bot.Z > 0 then
					local h = math.abs(bot.Y - top.Y)
					local w = h * 0.55
					local cx = (top.X + bot.X) / 2
					local bx, by = cx - w / 2, top.Y
					local col = e.enemy and COL_ENEMY or COL_FRIEND
					show = true
					d.box.Visible = CFG.espBox
					d.boxOut.Visible = CFG.espBox
					if CFG.espBox then
						d.box.Position = Vector2.new(bx, by)
						d.box.Size = Vector2.new(w, h)
						d.box.Color = col
						d.boxOut.Position = d.box.Position
						d.boxOut.Size = d.box.Size
					end
					d.name.Visible = CFG.espName
					if CFG.espName then
						d.name.Text = e.name
						d.name.Size = CFG.espTextSize
						d.name.Color = col
						d.name.Position = Vector2.new(cx, by - CFG.espTextSize - 3)
					end
					d.dist.Visible = CFG.espDist
					if CFG.espDist then
						d.dist.Text = string.format("%dm", math.floor(dist + 0.5))
						d.dist.Size = CFG.espTextSize
						d.dist.Color = Color3.new(1, 1, 1)
						d.dist.Position = Vector2.new(cx, by + h + 2)
					end
					if CFG.espSkeleton then
						local bcol = visColor(e, camPos)
						for i2 = 1, #R15_BONES do
							local ln = d["bone" .. i2]
							local pair = e.bones[i2]
							local drew = false
							if pair and pair[1].Parent and pair[2].Parent then
								local a = cam:WorldToViewportPoint(pair[1].Position)
								local b = cam:WorldToViewportPoint(pair[2].Position)
								if a.Z > 0 and b.Z > 0 then
									ln.From = Vector2.new(a.X, a.Y)
									ln.To = Vector2.new(b.X, b.Y)
									ln.Color = bcol
									ln.Visible = true
									drew = true
								end
							end
							if not drew then
								ln.Visible = false
							end
						end
					else
						for i2 = 1, #R15_BONES do
							d["bone" .. i2].Visible = false
						end
					end
					d.tracer.Visible = CFG.espTracers
					if CFG.espTracers then
						d.tracer.From = Vector2.new(vp.X / 2, vp.Y)
						d.tracer.To = Vector2.new(cx, bot.Y)
						d.tracer.Color = visColor(e, camPos)
					end
					d.hp.Visible = CFG.espHealth
					d.hpBg.Visible = CFG.espHealth
					if CFG.espHealth then
						local frac = math.clamp(e.hum.Health / math.max(e.hum.MaxHealth, 1), 0, 1)
						d.hpBg.Position = Vector2.new(bx - 6, by - 1)
						d.hpBg.Size = Vector2.new(4, h + 2)
						d.hp.Position = Vector2.new(bx - 5, by + h * (1 - frac))
						d.hp.Size = Vector2.new(2, h * frac)
						d.hp.Color = Color3.fromRGB(255, 60, 60):Lerp(Color3.fromRGB(70, 255, 90), frac)
					end
				end
			end
		end
		if not show then
			hideDraw(d)
		end
	end
	for p in pairs(drawings) do
		if not seen[p] then
			removeDraw(p)
		end
	end
end

------------------------------------------------------------------ mouse calibration
local function lookAngles(cam)
	local l = cam.CFrame.LookVector
	return math.deg(math.atan2(-l.X, -l.Z)), math.deg(math.asin(math.clamp(l.Y, -1, 1)))
end

local function calibrate()
	if CAL.busy then
		return
	end
	if not HAS_MOUSE then
		ui:Toast("Calibrate", "mousemoverel is not available in this executor.", 5)
		return
	end
	CAL.busy = true
	task.spawn(function()
		ui:Toast("Calibrate", "Close the menu (LeftCtrl) and keep the game focused. Starting in 5 s.", 5)
		task.wait(5)
		local cam = workspace.CurrentCamera
		local ok = cam and UIS.MouseBehavior == Enum.MouseBehavior.LockCenter and (type(isrbxactive) ~= "function" or isrbxactive())
		if not ok then
			CAL.busy = false
			ui:Toast("Calibrate", "Failed: mouse is not locked to the game view (menu still open?).", 6)
			return
		end
		local y0, p0 = lookAngles(cam)
		mousemoverel(100, 0)
		task.wait(0.35)
		local y1, p1 = lookAngles(cam)
		mousemoverel(0, 100)
		task.wait(0.35)
		local _, p2 = lookAngles(cam)
		mousemoverel(-100, -100) -- undo
		local dy = math.abs(((y1 - y0 + 180) % 360) - 180)
		local dp = math.abs(p2 - p1)
		if dy > 0.5 and dp > 0.5 and math.abs(p1) < 75 then
			CAL.yaw = 100 / dy
			CAL.pitch = 100 / dp
			CAL.note = string.format("measured now: 100 counts = %.2f yaw / %.2f pitch deg", dy, dp)
			ui:Toast("Calibrate", CAL.note, 6)
		else
			ui:Toast("Calibrate", "Failed: camera did not move enough (looking up/down at the limit?). Old values kept.", 6)
		end
		CAL.busy = false
	end)
end

------------------------------------------------------------------ UI
local function statusText()
	local parts = {
		string.format("Tracked: <b>%d</b> (enemies <b>%d</b>)  |  Aim: <b>%s</b>  |  Lock: <b>%s</b>", stats.tracked, stats.enemies, CFG.aim and "ON" or "off", stats.locked),
		"Team API: " .. (Team and "ok (game module)" or ("<font color='#ff6666'>MISSING - every player counts as enemy</font>")),
		string.format("Mouse scale: yaw %.1f / pitch %.1f counts per degree (%s)", CAL.yaw, CAL.pitch, CAL.note),
	}
	if not HAS_MOUSE then
		parts[#parts + 1] = "<font color='#ff6666'>mousemoverel missing - aim disabled</font>"
	end
	if not HAS_DRAW then
		parts[#parts + 1] = "<font color='#ff6666'>Drawing missing - ESP disabled</font>"
	end
	if stats.lastErr then
		parts[#parts + 1] = "<font color='#ff6666'>last error: " .. tostring(stats.lastErr):sub(1, 120) .. "</font>"
	end
	return table.concat(parts, "\n")
end

ui = CreateWindow({ title = "osamahub", subtitle = "Dogs of War", discord = "discord.gg/bXEmKqywD2", onClose = function() unload() end })

local tAim = ui:Tab("Aim", "home")
local tEsp = ui:Tab("ESP", "box")
local tSet = ui:Tab("Settings", "gear")

tAim:Section("Status")
local info = tAim:Info({ text = "...", height = 80 })
tAim:Section("Aim assist")
tAim:Toggle({ name = "Aim assist", description = "Turns the camera toward the closest enemy to your crosshair while the aim key is held.", callback = function(v) CFG.aim = v end })
tAim:Toggle({ name = "Hold right mouse to aim", description = "Off = use the keyboard aim key below instead.", value = true, callback = function(v) CFG.aimRmb = v end })
aimKey = tAim:Keybind({ name = "Aim key (keyboard mode)", value = Enum.KeyCode.Z, callback = function() end })
tAim:Slider({ name = "Aim FOV", min = 30, max = 600, step = 5, value = CFG.aimFov, suffix = " px", callback = function(v) CFG.aimFov = v end })
tAim:Slider({ name = "Strength", min = 5, max = 100, step = 1, value = CFG.aimStrength, suffix = " %", callback = function(v) CFG.aimStrength = v end })
tAim:Slider({ name = "Max distance", min = 50, max = 2000, step = 25, value = CFG.aimDist, suffix = " st", callback = function(v) CFG.aimDist = v end })
tAim:Toggle({ name = "Target head", description = "Off = upper torso.", value = true, callback = function(v) CFG.aimHead = v end })
tAim:Toggle({ name = "Team check", description = "Never aim at teammates (game's own team module).", value = true, callback = function(v) CFG.aimTeamCheck = v end })
tAim:Toggle({ name = "Visible only", description = "Skips targets behind walls (raycast on the game's 'shoot' collision group).", value = true, callback = function(v) CFG.aimVisible = v end })
tAim:Toggle({ name = "Sticky target", description = "Keeps the current target until it leaves 1.5x FOV, dies or hides.", value = true, callback = function(v) CFG.aimSticky = v end })
tAim:Toggle({ name = "Show FOV circle", value = true, callback = function(v) CFG.showFov = v end })
tAim:Buttons({ { name = "Calibrate mouse", primary = true, callback = calibrate } })

tEsp:Section("Player ESP")
tEsp:Toggle({ name = "Player ESP", callback = function(v) CFG.esp = v end })
tEsp:Toggle({ name = "Boxes", value = true, callback = function(v) CFG.espBox = v end })
tEsp:Toggle({ name = "Names", value = true, callback = function(v) CFG.espName = v end })
tEsp:Toggle({ name = "Health bars", value = true, callback = function(v) CFG.espHealth = v end })
tEsp:Toggle({ name = "Distance", value = true, callback = function(v) CFG.espDist = v end })
tEsp:Toggle({ name = "Skeleton", description = "R15 bones (needs Player ESP on). Green = enemy visible, red = hidden.", callback = function(v) CFG.espSkeleton = v end })
tEsp:Toggle({ name = "Tracers", description = "Line from the bottom of the screen to each player (needs Player ESP on). Same colours as the skeleton.", callback = function(v) CFG.espTracers = v end })
tEsp:Toggle({ name = "Chams", description = "Glow through walls: green = enemy visible, red = hidden, blue = teammate (works without the master ESP switch).", callback = function(v) CFG.espChams = v end })
tEsp:Slider({ name = "Chams fill transparency", min = 0, max = 95, step = 5, value = CFG.chamsFill, suffix = " %", callback = function(v) CFG.chamsFill = v end })
tEsp:Slider({ name = "Chams shimmer speed", min = 2, max = 30, step = 1, value = CFG.chamsSpeed, suffix = " x0.1", callback = function(v) CFG.chamsSpeed = v end })
tEsp:Toggle({ name = "Show teammates", description = "Teammates drawn in blue, enemies in red.", callback = function(v) CFG.espTeam = v end })
tEsp:Slider({ name = "ESP distance", min = 100, max = 3000, step = 50, value = CFG.espMaxDist, suffix = " st", callback = function(v) CFG.espMaxDist = v end })
tEsp:Slider({ name = "Text size", min = 10, max = 20, step = 1, value = CFG.espTextSize, callback = function(v) CFG.espTextSize = v end })

tSet:Section("Interface")
tSet:Keybind({ name = "Toggle UI", value = Enum.KeyCode.LeftControl, callback = function() ui:Toggle() end })
tSet:Buttons({ { name = "Unload", callback = function() unload() end } })

------------------------------------------------------------------ loops
local function guarded(name, fn, ...)
	local ok, e = pcall(fn, ...)
	if not ok then
		local msg = name .. ": " .. tostring(e)
		if stats.lastErr ~= msg then
			stats.lastErr = msg
			warn("[OsamaHub DoW] " .. msg)
		end
	end
end

STATE.connect(RunService.RenderStepped, function(dt)
	guarded("aim", aimStep, dt)
	guarded("esp", espStep)
	guarded("chams", chamsStep)
end)

local snapT, infoT, snapBusy, infoBusy = 1, 1, false, false
STATE.connect(RunService.Heartbeat, function(dt)
	snapT += dt
	infoT += dt
	if snapT >= 0.25 and not snapBusy then
		snapT = 0
		snapBusy = true
		task.spawn(function()
			guarded("snapshot", snapshot)
			snapBusy = false
		end)
	end
	if infoT >= 1 and not infoBusy then
		infoT = 0
		infoBusy = true
		task.spawn(function()
			task.wait() -- game-module calls taint the thread until it yields; UI writes need a clean one
			guarded("status", function()
				info:Set(statusText())
			end)
			infoBusy = false
		end)
	end
end)

STATE.connect(Players.PlayerRemoving, function(p)
	removeDraw(p)
	removeChams(p)
	if aimState.target and aimState.target.player == p then
		releaseAim()
	end
end)

getgenv().OsamaHubDoW = { cfg = CFG, stats = stats, cal = CAL, status = statusText }

local function disableAll()
	for k, v in pairs(CFG) do
		if v == true then
			CFG[k] = false
		end
	end
end

unload = function()
	disableAll()
	pcall(function() ui:Destroy() end)
	if STATE.cleanup then
		STATE.cleanup()
	end
end
STATE.onCleanup(function()
	disableAll()
	releaseAim()
	removeAllDraw()
	getgenv().OsamaHubDoW = nil
	pcall(function() ui:Destroy() end)
end)

ui:Toast("OsamaHub", "Dogs of War loaded. LeftCtrl toggles the menu. Hold RMB to aim once Aim assist is on.", 6)
task.spawn(function()
	guarded("snapshot", snapshot)
end)

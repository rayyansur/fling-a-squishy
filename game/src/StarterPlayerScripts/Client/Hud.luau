--!strict
-- The HUD (DESIGN "UI"): cash (huge) and $/s bottom-left, one goal pill top-centre, a 2-column
-- menu on the left (Dex, Shop, Rewards, Settings, Home, View; "!" when something waits), toasts,
-- the area banner and the stage-unlock title card. Friendly and
-- sparse: the factory is the show.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Attr = require(ReplicatedStorage.Shared.Util.Attr)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Theme = require(ReplicatedStorage.Shared.Theme)
local Net = require(ReplicatedStorage.Kit.Net)
local Icon = require(ReplicatedStorage.Kit.Icon)
local StoreUI = require(ReplicatedStorage.Kit.StoreUI)
local Sound = require(script.Parent.Sound)
local Fx = require(script.Parent.Fx)
local Panels = require(script.Parent.Panels)

local P = Theme.Palette
local F = Config.Factory

local Hud = {}
local player = Players.LocalPlayer

local gui: ScreenGui
local toastList: Frame

------------------------------------------------------------------ helpers
local function icon(parent: Instance, name: string, size: number, pos: UDim2?, fallback: string): GuiObject
	if Icon.has(name) then
		return Icon.new(name, { Size = UDim2.fromOffset(size, size), Position = pos or UDim2.new(), Parent = parent, BackgroundTransparency = 1 })
	end
	return Theme.label(parent, fallback, { Size = UDim2.fromOffset(size, size), Position = pos or UDim2.new() })
end

-- a chunky menu button: coloured face with a lip, picture + label
local function menuButton(parent: Instance, name: string, label: string, iconName: string, fallback: string, colors: { Color3 }, onClick: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundColor3 = colors[2]
	b.Size = UDim2.fromOffset(100, 100)
	b.BorderSizePixel = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, Theme.Corner.medium)
	c.Parent = b
	local s = Instance.new("UIStroke")
	s.Color = P.ink
	s.Thickness = Theme.Stroke
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = b
	local face = Theme.box(b, colors[1], Theme.Corner.medium, { Size = UDim2.new(1, 0, 1, -5), Name = "Face" });
	(face:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	if Icon.has(iconName) then
		icon(face, iconName, 58, UDim2.new(0.5, -29, 0, 5), fallback)
		Theme.label(face, label, { Size = UDim2.new(1, -8, 0, 28), Position = UDim2.new(0, 4, 1, -32), Name = "Label" })
	else
		-- no picture yet (not uploaded): just the word, big
		Theme.label(face, label, { Size = UDim2.new(1, -10, 0, 40), Position = UDim2.new(0, 5, 0.5, -20), Name = "Label" })
	end
	b.Parent = parent
	b.MouseButton1Down:Connect(function()
		face.Position = UDim2.fromOffset(0, 4)
	end)
	b.MouseButton1Up:Connect(function()
		face.Position = UDim2.new()
	end)
	b.MouseLeave:Connect(function()
		face.Position = UDim2.new()
	end)
	b.Activated:Connect(function()
		Sound.play("click", 1, 4, 0.2)
		onClick()
	end)
	return b
end

-- a red "!" on a menu button's corner, bobbing while `on`
local function badge(b: GuiObject): (boolean) -> ()
	local d = Theme.box(b, P.coral, 17, { Name = "Badge", Size = UDim2.fromOffset(34, 34), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -6, 0, 6), Visible = false, ZIndex = 5 });
	(d:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = P.white
	Theme.label(d, "!", { Size = UDim2.new(1, 0, 1, -4), Position = UDim2.fromOffset(0, 2), ZIndex = 6 })
	local ui = Instance.new("UIScale")
	ui.Parent = d
	task.spawn(function()
		while d.Parent do
			if d.Visible then
				ui.Scale = 1 + 0.12 * math.abs(math.sin(os.clock() * 4))
			end
			task.wait(0.05)
		end
	end)
	return function(on: boolean)
		d.Visible = on
	end
end

------------------------------------------------------------------ toasts
-- one transient at a time (critic: "one transient at a time"): toasts queue, a repeat of the one
-- showing or waiting is dropped, and nothing shows over a title card
local toastQueue: { { text: string, color: Color3?, seconds: number? } } = {}
local toastShowing: string? = nil
local showNextToast: () -> ()

local function showToast(text: string, color: Color3?, seconds: number?)
	toastShowing = text
	-- big and glowing (UI critic: the rarity toast read small and flat)
	local f = Theme.box(toastList, color or P.white, Theme.Corner.large, { Size = UDim2.fromOffset(460, 58), BackgroundTransparency = 0 })
	local label = Theme.label(f, text, { Size = UDim2.new(1, -24, 1, -14), Position = UDim2.fromOffset(12, 7) })
	if not color or color == P.white then
		label.TextColor3 = P.ink;
		(label:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	else
		(f:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = 4
		-- a soft glow in the toast's colour behind it
		local glow = Instance.new("ImageLabel")
		glow.Name = "Glow"
		glow.BackgroundTransparency = 1
		glow.Image = "rbxasset://textures/ui/Controls/DropShadow.png"
		glow.ScaleType = Enum.ScaleType.Slice
		glow.SliceCenter = Rect.new(12, 12, 13, 13)
		glow.ImageColor3 = color :: Color3
		glow.ImageTransparency = 0.25
		glow.AnchorPoint = Vector2.new(0.5, 0.5)
		glow.Position = UDim2.fromScale(0.5, 0.5)
		glow.Size = UDim2.new(1, 34, 1, 34)
		glow.ZIndex = 0
		glow.Parent = f
	end
	local ui = Instance.new("UIScale")
	ui.Scale = 0.6
	ui.Parent = f
	TweenService:Create(ui, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	-- a queue behind it shortens its stay
	local stay = seconds or Config.UI.ToastSeconds
	task.delay(if #toastQueue > 0 then math.min(stay, 1.6) else stay, function()
		TweenService:Create(ui, TweenInfo.new(0.15), { Scale = 0 }):Play()
		task.wait(0.16)
		f:Destroy()
		toastShowing = nil
		showNextToast()
	end)
end

function showNextToast()
	if toastShowing or #toastQueue == 0 then
		return
	end
	if player:GetAttribute("TitleCard") then
		task.delay(0.4, showNextToast)
		return
	end
	local t = table.remove(toastQueue, 1) :: any
	showToast(t.text, t.color, t.seconds)
end

function Hud.toast(text: string, color: Color3?, seconds: number?)
	if text == toastShowing then
		return
	end
	for _, q in toastQueue do
		if q.text == text then
			return
		end
	end
	if #toastQueue >= 3 then
		table.remove(toastQueue, 1)
	end
	table.insert(toastQueue, { text = text, color = color, seconds = seconds })
	showNextToast()
end

-- a big title card in the middle ("BUTTER BLUFFS UNLOCKED")
local cardToken = 0
function Hud.titleCard(title: string, sub: string, color: Color3)
	-- world cards (the slingshot's upgrade card) step aside while a title card is up
	cardToken += 1
	local mine = cardToken
	player:SetAttribute("TitleCard", true)
	local card = Instance.new("Frame")
	card.Name = "TitleCard"
	card.BackgroundTransparency = 1
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.32)
	card.Size = UDim2.fromOffset(640, 150)
	card.Parent = gui
	local t = Theme.label(card, title, { Size = UDim2.new(1, 0, 0, 90), TextColor3 = color })
	local stroke = t:FindFirstChildOfClass("UIStroke") :: UIStroke
	stroke.Thickness = 5
	Theme.label(card, sub, { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 96) })
	local ui = Instance.new("UIScale")
	ui.Scale = 0.2
	ui.Parent = card
	TweenService:Create(ui, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(3.2, function()
		TweenService:Create(ui, TweenInfo.new(0.25), { Scale = 0 }):Play()
		task.wait(0.3)
		card:Destroy()
		if cardToken == mine then
			player:SetAttribute("TitleCard", nil)
		end
	end)
end

------------------------------------------------------------------ goal pill
-- the next thing to aim for: the gate when it's showing, else the cheapest button on the
-- newest stage
local function goal(): (string?, number?)
	local i = player:GetAttribute("PlotIndex")
	local plots = workspace:FindFirstChild("Plots")
	local plot = plots and i and plots:FindFirstChild("Plot" .. i)
	local buttons = plot and plot:FindFirstChild("Buttons")
	if not buttons then
		return nil, nil
	end
	local best, bestPrice, bestStage, gate = nil, math.huge, 0, nil
	for _, b in buttons:GetChildren() do
		local price = Attr.num(b, "Price", math.huge)
		local stage = Attr.num(b, "Stage", 0)
		if b:GetAttribute("Gate") then
			gate = b
		end
		if stage > bestStage or (stage == bestStage and price < bestPrice) then
			best, bestPrice, bestStage = b, price, stage
		end
	end
	local pick = gate or best
	if not pick then
		return nil, nil
	end
	return pick:GetAttribute("Title"), pick:GetAttribute("Price")
end

------------------------------------------------------------------ settings
local function openSettings()
	local UI = require(ReplicatedStorage.Kit.UI)
	local body = UI.modal("Settings", 600, 384) -- sized to its three rows (critic: half empty)
	local function num(name: string): number
		local v = player:GetAttribute(name)
		return if type(v) == "number" then v else 1
	end
	local state: { [string]: any } = {
		offers = player:GetAttribute("SetOffers") ~= false,
		musicVol = num("SetMusicVol"),
		sfxVol = num("SetSfxVol"),
	}
	local pending = false
	local function save()
		-- sliders move every frame: send at most ~4 a second
		if pending then
			return
		end
		pending = true
		task.delay(0.25, function()
			pending = false
			Net.send("SettingsSave", state.offers, state.musicVol, state.sfxVol)
		end)
	end
	local pics = { musicVol = "set_music", sfxVol = "set_sfx", offers = "set_offers" }
	local function card(key: string, text: string): Frame
		local c = UI.panel(body, UDim2.new(1, -8, 0, 84), nil, { Name = "Row_" .. key })
		local x = 0
		if Icon.has(pics[key]) then
			Icon.new(pics[key], { Size = UDim2.fromOffset(56, 56), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), BackgroundTransparency = 1, Parent = c })
			x = 68
		end
		UI.text(c, text, { TextSize = 26, Position = UDim2.fromOffset(x, 0), Size = UDim2.new(0, 170, 1, 0) })
		return c
	end
	-- a volume slider: a track with a lime fill and a round knob, dragged with mouse or touch
	local function slider(key: string, text: string)
		local c = card(key, text)
		local track = Instance.new("TextButton")
		track.Name = "Slider_" .. key
		track.Text = ""
		track.AutoButtonColor = false
		track.BackgroundColor3 = P.grey
		track.BorderSizePixel = 0
		track.AnchorPoint = Vector2.new(1, 0.5)
		track.Position = UDim2.new(1, -96, 0.5, 0) -- room for the knob at 100% beside the label
		track.Size = UDim2.new(1, -350, 0, 20)
		local tc = Instance.new("UICorner")
		tc.CornerRadius = UDim.new(1, 0)
		tc.Parent = track
		local ts = Instance.new("UIStroke")
		ts.Color = P.ink
		ts.Thickness = 2
		ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		ts.Parent = track
		local fill = Instance.new("Frame")
		fill.BackgroundColor3 = P.lime
		fill.BorderSizePixel = 0
		local fc = Instance.new("UICorner")
		fc.CornerRadius = UDim.new(1, 0)
		fc.Parent = fill
		fill.Parent = track
		local knob = Theme.box(track, P.white, 18, { Name = "Knob", Size = UDim2.fromOffset(36, 36), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 2 })
		local pct = Theme.label(c, "", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(66, 30), TextColor3 = P.ink });
		(pct:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
		local function show()
			local v = state[key] :: number
			fill.Size = UDim2.fromScale(v, 1)
			knob.Position = UDim2.fromScale(v, 0.5)
			pct.Text = if v <= 0 then "OFF" else math.floor(v * 100 + 0.5) .. "%"
		end
		show()
		local dragging = false
		local function at(x: number)
			local u = math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
			state[key] = math.round(u * 20) / 20
			show()
			save()
		end
		track.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				at(input.Position.X)
			end
		end)
		local UIS = game:GetService("UserInputService")
		local c1 = UIS.InputChanged:Connect(function(input: InputObject)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				at(input.Position.X)
			end
		end)
		local c2 = UIS.InputEnded:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)
		track.Destroying:Connect(function()
			c1:Disconnect()
			c2:Disconnect()
		end)
		track.Parent = c
	end
	-- an ON/OFF pill
	local function toggle(key: string, text: string)
		local c = card(key, text)
		local pill = Instance.new("TextButton")
		pill.Name = "Toggle_" .. key
		pill.Text = ""
		pill.AutoButtonColor = false
		pill.AnchorPoint = Vector2.new(1, 0.5)
		pill.Position = UDim2.new(1, 0, 0.5, 0)
		pill.Size = UDim2.fromOffset(92, 44)
		pill.BorderSizePixel = 0
		local pc = Instance.new("UICorner")
		pc.CornerRadius = UDim.new(1, 0)
		pc.Parent = pill
		local ps = Instance.new("UIStroke")
		ps.Color = P.ink
		ps.Thickness = 2
		ps.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		ps.Parent = pill
		local knob = Instance.new("Frame")
		knob.Size = UDim2.fromOffset(36, 36)
		knob.AnchorPoint = Vector2.new(0, 0.5)
		knob.BackgroundColor3 = P.white
		knob.BorderSizePixel = 0
		local kc = Instance.new("UICorner")
		kc.CornerRadius = UDim.new(1, 0)
		kc.Parent = knob
		knob.Parent = pill
		local word = Theme.label(pill, "", { Size = UDim2.new(0, 44, 0, 26), AnchorPoint = Vector2.new(0, 0.5) })
		local function show(anim: boolean)
			local on = state[key]
			pill.BackgroundColor3 = if on then P.lime else P.grey
			word.Text = if on then "ON" else "OFF"
			word.Position = if on then UDim2.new(0, 8, 0.5, 0) else UDim2.new(0, 42, 0.5, 0)
			local to = if on then UDim2.new(1, -40, 0.5, 0) else UDim2.new(0, 4, 0.5, 0)
			if anim then
				TweenService:Create(knob, TweenInfo.new(0.15, Enum.EasingStyle.Quad), { Position = to }):Play()
			else
				knob.Position = to
			end
		end
		show(false)
		pill.Parent = c
		pill.Activated:Connect(function()
			state[key] = not state[key]
			Sound.play("click", 1, 4, 0.2)
			show(true)
			save()
		end)
	end
	slider("musicVol", "Music")
	slider("sfxVol", "Sound effects")
	toggle("offers", "Offer cards")
end

-- a modal (Store, Dex, Rewards, Settings) is open: the goal pill and world cards step aside
local function panelOpen(): boolean
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return false
	end
	for _, g in pg:GetChildren() do
		if string.sub(g.Name, 1, 9) == "KitModal_" then
			return true
		end
	end
	return false
end

-- the area banner: a big name in the middle of the screen as you walk into a yard
local function areaBanner(name: string, color: Color3)
	local card = Instance.new("Frame")
	card.Name = "AreaBanner"
	card.BackgroundTransparency = 1
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.22)
	card.Size = UDim2.fromOffset(620, 110)
	card.Parent = gui
	local ribbon = Theme.box(card, Color3.fromHex("#2A1F45"), 26, { Size = UDim2.new(1, 0, 0, 84), BackgroundTransparency = 0.1 })
	local st = ribbon:FindFirstChildOfClass("UIStroke") :: UIStroke
	st.Color = color
	st.Thickness = 5
	local t = Theme.label(ribbon, string.upper(name), { Size = UDim2.new(1, -40, 1, -16), Position = UDim2.fromOffset(20, 8), TextColor3 = color })
	local ts = t:FindFirstChildOfClass("UIStroke") :: UIStroke
	ts.Thickness = 4
	local ui = Instance.new("UIScale")
	ui.Scale = 0.5
	ui.Parent = card
	TweenService:Create(ui, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(2.2, function()
		local fade = TweenInfo.new(0.6)
		TweenService:Create(ribbon, fade, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(st, fade, { Transparency = 1 }):Play()
		TweenService:Create(t, fade, { TextTransparency = 1 }):Play()
		TweenService:Create(ts, fade, { Transparency = 1 }):Play()
		task.wait(0.65)
		card:Destroy()
	end)
end

------------------------------------------------------------------ build
function Hud.start()
	-- every store row gets its picture; the best seller is featured
	local pics: { [string]: string } = { coins_2x = "pass_coins", auto_fling = "pass_fling", auto_squeeze = "pass_squeeze", rainbow_trail = "pass_rainbow", coin_jar = "coin_jar", coin_tub = "coin_tub", squish_party = "party", egg_star = "pets" }
	for key, pic in pics do
		StoreUI.setIcon(key, pic)
	end
	-- the Robux eggs' odds in the Store (GUIDELINES: paid random items show their odds)
	for _, e in Config.Pets.Eggs do
		if e.product then
			local w: { [string]: number } = {}
			for r, wt in e.weights do
				if wt > 0 then
					w[Config.Squishies.Rarities[r].name] = wt
				end
			end
			StoreUI.setOdds(e.product, w)
		end
	end
	StoreUI.setFeatured("coins_2x", "BEST VALUE")
	StoreUI.setFeatured("coin_jar", "MOST POPULAR")
	gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	local scale = Instance.new("UIScale")
	scale.Parent = gui
	local function fit()
		local cam = workspace.CurrentCamera
		local v = if cam then cam.ViewportSize else Vector2.new(1280, 720)
		scale.Scale = math.clamp(math.min(v.X / 1250, v.Y / 700), 0.55, 1.15)
	end
	fit()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end

	-- cash, bottom-left
	-- a saturated card (DESIGN "UI": bright fills, never a plain white slab for the money)
	-- dark with a gold rim so the money stands apart from the coloured menu buttons (UI critic)
	local cashBox = Theme.box(gui, Color3.fromHex("#2A1F45"), Theme.Corner.large, {
		Name = "Cash",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -16),
		Size = UDim2.fromOffset(300, 96),
	})
	icon(cashBox, "coin", 64, UDim2.fromOffset(10, 16), "$")
	local cash = Theme.label(cashBox, "$0", { Name = "Amount", Size = UDim2.new(1, -90, 0, 54), Position = UDim2.fromOffset(82, 6), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = P.money })
	do
		local st = cashBox:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
		st.Color = P.lemon
		st.Thickness = 4
		st.Parent = cashBox
	end
	local rate = Theme.label(cashBox, "$0/s", { Name = "Rate", Size = UDim2.new(1, -90, 0, 28), Position = UDim2.fromOffset(84, 60), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = P.white })
	local shown = 0
	local function cashNow(): number
		return Attr.num(player, "cash", 0)
	end
	RunService.Heartbeat:Connect(function(dt: number)
		local target = cashNow()
		-- tick toward the real value so income feels alive
		if math.abs(target - shown) < 1 or target < shown then
			shown = target
		else
			shown += (target - shown) * math.min(1, dt * 8)
		end
		local text = "$" .. Format.abbrev(math.floor(shown))
		if cash.Text ~= text then
			cash.Text = text
		end
		-- the factory's steady rate from the server (it moves only when you buy or upgrade)
		local raw = Attr.num(player, "Income", 0)
		local inc = if raw >= 10 then math.floor(raw + 0.5) else math.floor(raw * 10 + 0.5) / 10
		-- no dead "$0 / sec" before the first machine runs (UI critic)
		local r = if inc > 0 then "$" .. Format.abbrev(inc) .. " / sec" else "Buy a thrower!"
		if rate.Text ~= r then
			rate.Text = r
		end
	end)
	-- every income tick floats a "+$" up from the cash box (added up, at most ~3 a second)
	local lastCash, gainAcc, lastFloat = cashNow(), 0, 0
	player:GetAttributeChangedSignal("cash"):Connect(function()
		local c = cashNow()
		if c > lastCash then
			gainAcc += c - lastCash
		end
		lastCash = c
		-- (held until your first throw: a stray "+$5" from the auto-thrower crowded the first shot; it adds up meanwhile)
		if gainAcc >= 1 and os.clock() - lastFloat > 1.4 then -- (never a "+$0") -- one at a time (critic: two overlapped)
			lastFloat = os.clock()
			local f = Theme.label(gui, "+$" .. Format.abbrev(math.floor(gainAcc)), {
				Name = "CashFloat",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 410, 1, -44), -- beside the cash card (clear of it), clear of the buttons
				Size = UDim2.fromOffset(150, 34),
				TextColor3 = P.money, -- the same green as the total it adds to
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			-- the money amount itself pops (critic: the cash pill never reacted to a payout)
			local amtScale = cash:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
			amtScale.Parent = cash
			amtScale.Scale = 1.18
			TweenService:Create(amtScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			gainAcc = 0
			local st = f:FindFirstChildOfClass("UIStroke")
			if st then
				st.Thickness = 4.5
			end
			-- punch in, hold so it can be read, then rise and fade
			TweenService:Create(f, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(250, 54) }):Play() -- (critic: a big "+$" floated mid-screen; then: "+$38 is tiny and dim". From the slingshot the press is behind you, so this is the squeeze payoff you see)
			task.delay(0.55, function()
				if not f.Parent then
					return
				end
				TweenService:Create(f, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = f.Position - UDim2.fromOffset(0, 60), TextTransparency = 1 }):Play()
				if st then
					TweenService:Create(st, TweenInfo.new(0.7), { Transparency = 1 }):Play()
				end
			end)
			task.delay(1.35, function()
				f:Destroy()
			end)
		end
	end)

	-- goal pill, top-centre
	-- dark with a gold rim like the cash card, the words on top and a progress bar under them
	-- (UI critic: the white pill was the one flat element left on the HUD)
	-- one slim line: the bar fills behind the words (critic's 10-list: "slimmer pill with a
	-- filling cost bar"; the two-row pill was the heaviest thing on screen)
	local pill = Theme.box(gui, Color3.fromHex("#2A1F45"), 24, {
		Name = "Goal",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromOffset(480, 46),
	})
	do
		local st = pill:FindFirstChildOfClass("UIStroke") :: UIStroke
		st.Color = P.lemon
		st.Thickness = 4
	end
	local track = Theme.box(pill, Color3.fromHex("#45386B"), 19, { Name = "Track", Size = UDim2.new(1, -10, 1, -10), Position = UDim2.fromOffset(5, 5) })
	do
		local ts = track:FindFirstChildOfClass("UIStroke")
		if ts then
			ts.Enabled = false
		end
	end
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = P.lime
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(0, 19)
	fc.Parent = fill
	fill.BackgroundTransparency = 0 -- solid (critic: the see-through lemon over the dark track read as muddy tan)
	fill.Parent = track
	local goalText = Theme.label(pill, "", { Name = "Text", Size = UDim2.new(1, -32, 1, -14), Position = UDim2.fromOffset(16, 7), ZIndex = 2 })
	task.spawn(function()
		while gui.Parent do
			-- the goal shows from second 0 (Rayyan's call, round 75); it steps aside for title cards,
			-- the buy cut, the egg opening and panels
			if player:GetAttribute("EggOpen") or player:GetAttribute("TitleCard") or player:GetAttribute("BuyCut") or panelOpen() then
				pill.Visible = false
				task.wait(0.25)
				continue
			end
			local guide = Attr.str(player, "GuideTitle")
			if guide ~= "" then
				-- something is affordable now: say exactly what to do
				pill.Visible = true
				fill.Size = UDim2.fromScale(1, 1)
				fill.BackgroundColor3 = P.lime
				local gp = Attr.num(player, "GuidePrice", 0)
				goalText.Text = "BUY: " .. guide .. (if gp > 0 then "  $" .. Format.abbrev(gp) else "  (glowing pad)")
				task.wait(0.25)
				continue
			end
			local title, price = goal()
			if title and price then
				pill.Visible = true
				local c = math.floor(cashNow()) -- whole dollars, same as the cash card
				local u = math.clamp(c / price, 0, 1)
				fill.Size = UDim2.fromScale(math.max(u, 0.08), 1)
				fill.BackgroundColor3 = if u >= 1 then P.lime else P.lemon
				goalText.Text = "NEXT: " .. title .. "  $" .. Format.abbrev(math.min(c, price)) .. " / $" .. Format.abbrev(price)
			else
				pill.Visible = false
			end
			task.wait(0.25)
		end
	end)

	-- party timer (only while one is on)
	local party = Theme.box(gui, P.pink, 18, {
		Name = "Party",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 60),
		Size = UDim2.fromOffset(260, 34),
		Visible = false,
	})
	local partyText = Theme.label(party, "", { Size = UDim2.new(1, -16, 1, -6), Position = UDim2.fromOffset(8, 3) })
	task.spawn(function()
		while gui.Parent do
			local ends = workspace:GetAttribute("PartyEnds")
			local left = if type(ends) == "number" then ends - workspace:GetServerTimeNow() else 0
			party.Visible = left > 0
			if left > 0 then
				partyText.Text = "SQUISH PARTY x2  " .. Format.clock(left)
			end
			task.wait(0.5)
		end
	end)

	-- menu: a 2-column grid on the left, above the cash box
	local menu = Instance.new("Frame")
	menu.Name = "Menu"
	menu.BackgroundTransparency = 1
	menu.AnchorPoint = Vector2.new(0, 1)
	menu.Position = UDim2.new(0, 16, 1, -126)
	menu.Size = UDim2.fromOffset(212, 212)
	menu.Parent = gui
	-- 2x2 at 88% (critic's 10-list #7: the 2x3 grid dominated the left)
	local menuScale = Instance.new("UIScale")
	menuScale.Scale = 0.88
	menuScale.Parent = menu
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(100, 100)
	grid.CellPadding = UDim2.fromOffset(12, 12)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.VerticalAlignment = Enum.VerticalAlignment.Bottom
	grid.Parent = menu
	local dex = menuButton(menu, "Dex", "Dex", "dex", "Dex", Theme.Buttons.secondary, Panels.openDex)
	dex.LayoutOrder = 1
	local shop = menuButton(menu, "Shop", "Shop", "shop", "Shop", Theme.Buttons.coral, function()
		StoreUI.open()
	end)
	shop.LayoutOrder = 2
	local rewards = menuButton(menu, "Rewards", "Rewards", "rewards", "Gift", Theme.Buttons.lemon, function()
		Panels.openRewards()
	end)
	rewards.LayoutOrder = 3
	-- Pets (round 89) takes the fourth big button; Settings is a slim pill beside Home
	local pets = menuButton(menu, "Pets", "Pets", "pets", "Pets", Theme.Buttons.grape, function()
		(require(script.Parent.PetsPanel) :: any).open()
	end)
	pets.LayoutOrder = 4
	-- a new player sees Shop only until their slingshot is bought (first-30s critic: six buttons at
	-- second 5); then the rest pop in
	if not Hud.started() then
		for _, b in { dex, rewards, pets } do
			b.Visible = false
		end
		task.spawn(function()
			while not Hud.started() do
				task.wait(0.5)
			end
			for _, b in { dex, rewards, pets } do
				b.Visible = true
				local ui = Instance.new("UIScale")
				ui.Scale = 0.2
				ui.Parent = b
				local tw = TweenService:Create(ui, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
				tw.Completed:Once(function()
					ui:Destroy()
				end)
				tw:Play()
			end
		end)
	end
	-- Home is a slim pill over the grid (it's used rarely); the View button is gone (Rayyan: unimportant)
	local home = menuButton(gui, "Home", "Home", "home", "Home", { P.orange, Color3.fromHex("#C9601C") }, function()
		Net.send("GoHome")
	end)
	home.AnchorPoint = Vector2.new(0, 1)
	home.Position = UDim2.new(0, 16, 1, -126 - 212 * 0.88 - 10)
	home.Size = UDim2.fromOffset(90, 44)
	local settings = menuButton(gui, "Settings", "Settings", "settings", "Set", { P.grape, Color3.fromHex("#6E3BC9") }, openSettings)
	settings.AnchorPoint = Vector2.new(0, 1)
	settings.Position = UDim2.new(0, 16 + 96, 1, -126 - 212 * 0.88 - 10)
	settings.Size = UDim2.fromOffset(90, 44)
	for _, pill in { home, settings } do
		local face = pill:FindFirstChild("Face") :: GuiObject?
		if face then
			for _, ch in face:GetChildren() do
				if ch:IsA("GuiObject") and ch.Name ~= "Label" then
					ch.Size = UDim2.fromOffset(28, 28)
					ch.Position = UDim2.new(0, 6, 0.5, -16)
				end
			end
			local lab = face:FindFirstChild("Label") :: GuiObject?
			if lab then
				lab.Size = UDim2.new(1, -42, 1, -12)
				lab.Position = UDim2.new(0, 36, 0, 4)
			end
		end
	end
	-- "!" when something is waiting: a new squishy in the Dex, a gift/quest to claim
	local dexBadge, rewardsBadge = badge(dex), badge(rewards)
	task.spawn(function()
		local joined = os.clock()
		while gui.Parent do
			-- nothing competes with the first buys (critic: four prompts on the first screen)
			local thrown = os.clock() - joined > 30
			-- one "!" at a time (critic: two lit at once): something to claim first, then the Dex
			local w = Panels.rewardsWaiting()
			local claim = thrown and (w.daily or w.gifts or w.quests) == true
			rewardsBadge(claim)
			dexBadge(thrown and not claim and Panels.dexNew())
			task.wait(0.5)
		end
	end)

	-- the area banner as you walk into a yard (the hologram titles are far off and clip at the
	-- screen edge; UI critic)
	task.spawn(function()
		local Map = Config.Map
		local last = 0
		local seen, seenAt = 0, 0
		while gui.Parent do
			task.wait(0.5)
			local i = player:GetAttribute("PlotIndex")
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if typeof(i) ~= "number" or not root then
				continue
			end
			local best, bestD = 0, 70
			for k = 1, math.max(1, Attr.num(player, "Stages", 1)) do
				local tcf = Map.plotCFrame(i) * Map.terraceLocal(k) * CFrame.new(0, 0, Map.TerraceDepth / 2)
				local d = (tcf.Position - root.Position) * Vector3.new(1, 0.5, 1)
				if d.Magnitude < bestD then
					best, bestD = k, d.Magnitude
				end
			end
			if best == 0 then
				last, seen = 0, 0 -- left the yards: walking back in names it again
			elseif best ~= last and best ~= seen then
				seen, seenAt = best, os.clock() -- arrived: give a landing's first buy a moment to call its card
			elseif best ~= last and os.clock() - seenAt >= 1 then
				-- after a title card or buy cut, not on top of it (first-30s critic: "DUMPLING DELL"
				-- stacked over "SLINGSHOT BOUGHT!"): wait, then name the yard
				-- and not before the slingshot: the pad's sign and beacon have the landing to themselves
				if Hud.started() and not player:GetAttribute("TitleCard") and not player:GetAttribute("BuyCut") and not Hud.isFlying() then
					last = best
					local st = F.Stages[best]
					areaBanner(st.name, Color3.fromHex(st.color))
				end
			end
		end
	end)

	-- toasts, under the goal pill
	toastList = Instance.new("Frame")
	toastList.Name = "Toasts"
	toastList.BackgroundTransparency = 1
	toastList.AnchorPoint = Vector2.new(0.5, 0)
	toastList.Position = UDim2.new(0.5, 0, 0, 104)
	toastList.Size = UDim2.fromOffset(440, 300)
	toastList.Parent = gui
	local tl = Instance.new("UIListLayout")
	tl.Padding = UDim.new(0, 6)
	tl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tl.Parent = toastList

	------------------------------------------------------------ server messages
	Net.listen("Notify", function(kind: string, text: string)
		local color = if kind == "money" then P.money elseif kind == "party" then P.pink elseif kind == "bad" then P.coral else P.white
		Hud.toast(text, color)
	end)
	Net.listen("StageUnlocked", function(stage: number)
		local st = F.Stages[stage]
		Sound.sting("unlock_sting")
		Hud.titleCard(string.upper(st.name) .. " UNLOCKED", "A new squishy: " .. Config.Squishies.Types[stage].name .. "!", Color3.fromHex(st.color))
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			Fx.burst("confetti", root.Position + Vector3.new(0, 4, 0), nil, 60)
		end
	end)
	Net.listen("LevelUp", function(stage: number, level: number, milestone: boolean, kind: string?)
		Sound.play("level", 1 + math.min(level % 10, 9) * 0.03, 6, 0.2)
		if milestone and kind ~= "belt" then
			-- the milestone just crossed (an x10 can step past it)
			local m = 0
			for _, x in F.Milestones do
				if level >= x then
					m = x
				end
			end
			Hud.titleCard("x" .. (if m % 100 == 0 then 3 else 2) .. " OUTPUT!", F.Stages[stage].thrower .. " reached level " .. m, P.lemon)
		end
	end)
end

-- the factory overview (critic: "see the whole factory growing"): the camera glides up the hill
-- past every unlocked yard, then pulls back to show the whole plot, and hands back control.
local flying = false
function Hud.flyover()
	local cam = workspace.CurrentCamera
	local i = player:GetAttribute("PlotIndex")
	if flying or not cam or typeof(i) ~= "number" then
		return
	end
	flying = true
	local Map = Config.Map
	local unlocked = math.max(1, Attr.num(player, "Stages", 1))
	local shots = {}
	for k = 1, math.min(Map.TerraceCount, math.max(unlocked, 2)) do
		local tcf = Map.plotCFrame(i) * Map.terraceLocal(k)
		local at = (tcf * CFrame.new(0, 4, 30)).Position
		local from = (tcf * CFrame.new(-25, 38, -42)).Position
		table.insert(shots, CFrame.lookAt(from, at))
	end
	local pcf = Map.plotCFrame(i)
	-- the end shot looks up the hill from low at its foot, so the yards stack up the frame and the
	-- hill (not the sea and sky) fills it
	local top = math.min(Map.TerraceCount, math.max(unlocked, 3))
	-- close enough that the yards fill the frame (critic: from far off they were "tiny on a big lawn")
	local mid = (pcf * Map.terraceLocal(math.min(3, top)) * CFrame.new(10, 0, 40)).Position
	table.insert(shots, CFrame.lookAt((pcf * CFrame.new(-95, 70, -30)).Position, mid))
	local old = cam.CameraType
	cam.CameraType = Enum.CameraType.Scriptable
	for j, cf in shots do
		local tw = TweenService:Create(cam, TweenInfo.new(if j == 1 then 0.8 else 1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = cf })
		tw:Play()
		tw.Completed:Wait()
		task.wait(if j == #shots then 2.2 else 0.25)
	end
	cam.CameraType = if old == Enum.CameraType.Scriptable then Enum.CameraType.Custom else old
	flying = false
end

-- has this player bought their first slingshot? (stage 1's Auto; anyone past stage 1 has)
function Hud.started(): boolean
	if Attr.num(player, "Stages", 1) > 1 then
		return true
	end
	local i = player:GetAttribute("PlotIndex")
	local plots = workspace:FindFirstChild("Plots")
	local plot = plots and i and plots:FindFirstChild("Plot" .. tostring(i))
	local items = plot and plot:FindFirstChild("Items")
	local s1 = items and items:FindFirstChild("Stage1")
	return s1 ~= nil and s1:GetAttribute("Auto") == true
end

function Hud.isFlying(): boolean
	return flying
end

return Hud

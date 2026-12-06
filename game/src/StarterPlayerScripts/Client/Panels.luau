--!strict
-- The Squishdex and Rewards panels (DESIGN "UI": Dex and Rewards on the left menu, "!" badges
-- when something waits there). Both are Kit.UI modals with a tab strip under the title band.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage.Shared.Config)
local Attr = require(ReplicatedStorage.Shared.Util.Attr)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local FM = require(ReplicatedStorage.Shared.Util.FactoryMath)
local Theme = require(ReplicatedStorage.Shared.Theme)
local Net = require(ReplicatedStorage.Kit.Net)
local UI = require(ReplicatedStorage.Kit.UI)
local Icon = require(ReplicatedStorage.Kit.Icon)
local SquishyModel = require(script.Parent.SquishyModel)
local Sound = require(script.Parent.Sound)

local P = Theme.Palette
local S = Config.Squishies
local R = Config.Rewards
local player = Players.LocalPlayer

local Panels = {}

------------------------------------------------------------------ shared bits
local function corner(inst: Instance, r: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 14)
	c.Parent = inst
end

local function stroke(inst: Instance, color: Color3, w: number?)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = w or 3
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	return s
end

local function picture(parent: Instance, name: string, size: number, pos: UDim2, anchor: Vector2?): GuiObject?
	if not Icon.has(name) then
		return nil
	end
	return Icon.new(name, { Size = UDim2.fromOffset(size, size), Position = pos, AnchorPoint = anchor or Vector2.zero, BackgroundTransparency = 1, Parent = parent })
end

-- a big modal with a tab strip between the title band and the body; returns the body, the
-- strip and the box
local function tabbedModal(title: string, w: number, h: number): (ScrollingFrame, Frame, Frame)
	local body = UI.modal(title, w, h)
	local box = body.Parent :: Frame
	local head = box:FindFirstChild("Header") :: Frame?
	local top = (if head then head.Size.Y.Offset else 64) + 8
	local bar = Instance.new("Frame")
	bar.Name = "Tabs"
	bar.BackgroundTransparency = 1
	bar.Position = UDim2.fromOffset(12, top)
	bar.Size = UDim2.new(1, -24, 0, 50)
	bar.Parent = box
	local l = UI.list(bar, 8, true)
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	body.Position = UDim2.fromOffset(4, top + 58)
	body.Size = UDim2.new(1, -8, 1, -(top + 62))
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = body
	return body, bar, box
end

-- a tab: an icon + label pill; `on` styles it
local function tab(bar: Frame, name: string, label: string, iconName: string?, width: number, onClick: () -> ()): (TextButton, (boolean) -> ())
	local b = Instance.new("TextButton")
	b.Name = "Tab_" .. name
	b.Text = ""
	b.AutoButtonColor = false
	b.Size = UDim2.fromOffset(width, 46)
	b.BorderSizePixel = 0
	corner(b, 23)
	local st = stroke(b, P.ink, 3)
	local x = 12
	if iconName and picture(b, iconName, 36, UDim2.new(0, 8, 0.5, 0), Vector2.new(0, 0.5)) then
		x = 48
	end
	local t = Theme.label(b, label, { Name = "Label", Size = UDim2.new(1, -x - 10, 0, 28), Position = UDim2.new(0, x, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5) })
	b.Parent = bar
	b.Activated:Connect(function()
		Sound.play("click", 1, 4, 0.2)
		onClick()
	end)
	local function style(on: boolean)
		b.BackgroundColor3 = if on then P.pink else P.cream
		t.TextColor3 = if on then P.white else P.ink;
		(t:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = on
		st.Thickness = if on then 3 else 2
	end
	style(false)
	return b, style
end

local function clear(body: Instance)
	for _, c in body:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

local function grid(body: Instance, cell: Vector2, pad: number, order: number): Frame
	local f = Instance.new("Frame")
	f.Name = "Grid"
	f.BackgroundTransparency = 1
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.Size = UDim2.new(1, 0, 0, 0)
	f.LayoutOrder = order
	f.Parent = body
	local g = Instance.new("UIGridLayout")
	g.CellSize = UDim2.fromOffset(cell.X, cell.Y)
	g.CellPadding = UDim2.fromOffset(pad, pad)
	g.HorizontalAlignment = Enum.HorizontalAlignment.Center
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.Parent = f
	return f
end

-- a chunky claim button (lime when ready, grey when not)
local function claimButton(parent: Instance, text: string, ready: boolean, size: Vector2, pos: UDim2, anchor: Vector2, onClick: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Name = "Claim"
	b.Text = ""
	b.AutoButtonColor = ready
	b.Active = ready
	b.BackgroundColor3 = if ready then P.lime else P.grey
	b.Size = UDim2.fromOffset(size.X, size.Y)
	b.Position = pos
	b.AnchorPoint = anchor
	b.BorderSizePixel = 0
	corner(b, 14)
	stroke(b, P.ink, 3)
	local t = Theme.label(b, text, { Size = UDim2.new(1, -12, 1, -10), Position = UDim2.fromOffset(6, 5) })
	if not ready then
		t.TextColor3 = P.white
	end
	b.Parent = parent
	if ready then
		b.Activated:Connect(function()
			Sound.play("click", 1, 4, 0.2)
			onClick()
		end)
	end
	return b
end

local function cashFor(reward: any): string
	return "$" .. Format.abbrev(R.cash(reward, Attr.num(player, "Income", 0)))
end

local function bar(parent: Instance, u: number, color: Color3, size: UDim2, pos: UDim2, text: string?): Frame
	local back = Instance.new("Frame")
	back.Name = "Bar"
	back.BackgroundColor3 = Color3.fromHex("#3B2D5C")
	back.BorderSizePixel = 0
	back.Size = size
	back.Position = pos
	corner(back, 12)
	stroke(back, P.ink, 2)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(math.clamp(u, 0, 1), 1)
	fill.Visible = u > 0.001
	corner(fill, 12)
	fill.Parent = back
	if text then
		Theme.label(back, text, { Size = UDim2.new(1, -10, 1, -4), Position = UDim2.fromOffset(5, 2), ZIndex = 2 })
	end
	back.Parent = parent
	return back
end

------------------------------------------------------------------ Squishdex
local function found(): { [string]: boolean }
	local out = {}
	for id in string.gmatch(Attr.str(player, "DexFound"), "[^,]+") do
		out[id] = true
	end
	return out
end

local function foundCount(): number
	local n = 0
	for _ in found() do
		n += 1
	end
	return n
end

-- one subtype card: the squishy (a dark silhouette until found), rarity, name, odds and value
local function dexCard(parent: Instance, stage: number, sub: any, have: boolean, order: number)
	local rar = S.Rarities[sub.rarity]
	local rc = Color3.fromHex(rar.color)
	local card = Instance.new("Frame")
	card.Name = "Card_" .. sub.id
	card.LayoutOrder = order
	card.BackgroundColor3 = if have then rc:Lerp(P.white, 0.78) else Color3.fromHex("#EDE7F6")
	card.BorderSizePixel = 0
	corner(card, 16)
	stroke(card, if have then rc else P.grey, 4)
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromOffset(120, 110)
	vp.AnchorPoint = Vector2.new(0.5, 0)
	vp.Position = UDim2.new(0.5, 0, 0, 30)
	vp.LightDirection = Vector3.new(-1, -1, -1)
	vp.Ambient = Color3.fromRGB(200, 200, 200)
	if not have then
		vp.ImageColor3 = Color3.fromHex("#3B2D5C") -- a silhouette: you can see what to look for
	end
	vp.Parent = card
	local m = SquishyModel.new(sub.id, 2)
	m:PivotTo(CFrame.Angles(0, math.rad(20), 0)) -- squishies face -Z: towards the camera
	m.Parent = vp
	local cam = Instance.new("Camera")
	-- frame the model itself (its pivot isn't its middle)
	local bcf, bsize = m:GetBoundingBox()
	local c = bcf.Position
	local r = bsize.Magnitude * 0.5
	cam.CFrame = CFrame.lookAt(c + Vector3.new(0, r * 0.4, -r * 1.9), c)
	cam.FieldOfView = 50
	cam.Parent = vp
	vp.CurrentCamera = cam
	-- rarity tag across the top
	local tag = Theme.box(card, rc, 12, { Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 6) })
	Theme.label(tag, string.upper(rar.name), { Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2) })
	local name = Theme.label(card, if have then sub.name else "???", { Size = UDim2.new(1, -12, 0, 24), Position = UDim2.new(0, 6, 1, -78), TextColor3 = P.ink });
	(name:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	-- odds at base luck and the value of one
	local total = 0
	for _, r in S.Rarities do
		total += r.weight
	end
	local oneIn = total / rar.weight
	local odds = if oneIn < 10 then string.format("%d%%", math.floor(100 / oneIn + 0.5)) else "1 in " .. Format.abbrev(math.floor(oneIn + 0.5))
	local value = FM.baseValue(stage) * rar.mult
	local info = Theme.label(card, odds .. "  ·  $" .. Format.abbrev(value), { Size = UDim2.new(1, -12, 0, 20), Position = UDim2.new(0, 6, 1, -52), TextColor3 = P.ink });
	(info:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	local foot = Theme.box(card, if have then P.lime else P.grey, 10, { Size = UDim2.new(1, -24, 0, 22), Position = UDim2.new(0, 12, 1, -28) })
	Theme.label(foot, if have then "FOUND" else "NOT FOUND", { Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2) })
	card.Parent = parent
end

local dexSeen = -1 -- how many were found when the Dex was last opened (-1: not yet known)
function Panels.dexNew(): boolean
	if player:GetAttribute("DexFound") == nil then
		return false -- the save hasn't loaded yet
	end
	local n = foundCount()
	if dexSeen < 0 then
		dexSeen = n -- what you had when you joined isn't news
	end
	return n > dexSeen
end

function Panels.openDex()
	dexSeen = foundCount()
	player:SetAttribute("DexSeen", dexSeen) -- the menu badge listens to this
	local body, bar0 = tabbedModal("Squishdex", 820, 660)
	local unlocked = math.max(1, Attr.num(player, "Stages", 1))
	local styles: { (boolean) -> () } = {}
	local function show(k: number)
		for j, st in styles do
			st(j == k)
		end
		clear(body)
		body.CanvasPosition = Vector2.zero
		local t = S.Types[k]
		local have = found()
		local n = 0
		for _, sub in t.subs do
			n += if have[sub.id] then 1 else 0
		end
		-- the set row: progress to a full set and its bonus
		local row = Instance.new("Frame")
		row.Name = "Set"
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, 0, 0, 52)
		row.LayoutOrder = 1
		row.Parent = body
		local done = n >= #t.subs
		bar(row, n / #t.subs, if done then P.lime else P.pink, UDim2.new(1, -230, 0, 40), UDim2.fromOffset(0, 6), t.name .. " set  " .. n .. " / " .. #t.subs)
		local badge = Theme.box(row, if done then P.lemon else P.cream, 20, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 2), Size = UDim2.fromOffset(216, 48) })
		local bl = Theme.label(badge, if done then "x" .. Config.Factory.SetBonus .. " CASH!" else "Full set: x" .. Config.Factory.SetBonus, { Size = UDim2.new(1, -12, 1, -10), Position = UDim2.fromOffset(6, 5) })
		if not done then
			bl.TextColor3 = P.ink;
			(bl:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
		end
		local g = grid(body, Vector2.new(236, 230), 14, 2)
		for i, sub in t.subs do
			dexCard(g, k, sub, have[sub.id] == true, i)
		end
	end
	for k, t in S.Types do
		local open = k <= unlocked
		local b, st = tab(bar0, tostring(k), if open then t.name else "?", nil, 92, function()
			if k <= unlocked then
				show(k)
			end
		end)
		b.Active = open
		local lbl = b:FindFirstChild("Label") :: TextLabel
		lbl.Size = UDim2.new(1, -20, 0, 22)
		lbl.Position = UDim2.new(0, 10, 0.5, 0)
		if not open then
			b.BackgroundTransparency = 0.35
		end
		styles[k] = if open then st else function(_on: boolean) end
	end
	show(unlocked)
end

------------------------------------------------------------------ Rewards
local function quests(): any
	local raw = Attr.str(player, "Quests")
	if raw == "" then
		return nil
	end
	local ok, q = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	return if ok then q else nil
end

local function playtimeReady(): (number, number)
	-- (claimable now, index of the next one still ticking, or 0)
	local list = R.playtime
	local start = Attr.num(player, "PlaytimeStart", 0)
	local claimed: { [number]: boolean } = {}
	for id in string.gmatch(Attr.str(player, "PlaytimeClaimed"), "%d+") do
		claimed[tonumber(id) :: number] = true
	end
	local now = workspace:GetServerTimeNow()
	local ready, nextI = 0, 0
	for i, e in list do
		if not claimed[i] then
			if start > 0 and now - start >= e.minutes * 60 then
				ready += 1
			elseif nextI == 0 then
				nextI = i
			end
		end
	end
	return ready, nextI
end

local function questsReady(): number
	local q = quests()
	local n = 0
	if q then
		for _, kind in { "daily", "weekly" } do
			for _, s in q[kind] or {} do
				if not s.claimed and s.progress >= s.goal then
					n += 1
				end
			end
		end
	end
	return n
end

-- what's waiting in Rewards, per tab
function Panels.rewardsWaiting(): { daily: boolean, gifts: boolean, quests: boolean }
	local g = playtimeReady()
	return { daily = player:GetAttribute("DailyReady") == true, gifts = g > 0, quests = questsReady() > 0 }
end

local function clock(sec: number): string
	sec = math.max(0, math.floor(sec))
	if sec >= 86400 then
		return string.format("%dd %dh", sec // 86400, (sec % 86400) // 3600)
	end
	if sec >= 3600 then
		return string.format("%dh %02dm", sec // 3600, (sec % 3600) // 60)
	end
	return string.format("%d:%02d", sec // 60, sec % 60)
end

local rewardsOpen: ((string) -> ())? = nil

local function dailyTab(body: ScrollingFrame)
	local ready = player:GetAttribute("DailyReady") == true
	local day = Attr.num(player, "DailyDay", 1)
	local head = Theme.label(body, if ready then "Your daily gift is ready!" else "Come back tomorrow for day " .. (day % #R.daily + 1) .. "!", { Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 1, TextColor3 = P.ink });
	(head:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	local g = grid(body, Vector2.new(170, 168), 12, 2)
	for i, reward in R.daily do
		local isNext = ready and i == day
		local past = (ready and i < day) or (not ready and i <= day)
		local color = if isNext then P.lemon elseif past then P.lime else P.cream
		local c = Theme.box(g, color, 18, { LayoutOrder = i })
		if isNext then
			(c:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = 5
		end
		Theme.label(c, "DAY " .. i, { Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 6) })
		picture(c, if i == #R.daily then "coin_tub" elseif i >= 4 then "coin_jar" else "coin_bag", 62, UDim2.new(0.5, 0, 0, 36), Vector2.new(0.5, 0))
		local amt = Theme.label(c, cashFor(reward), { Size = UDim2.new(1, -16, 0, 28), Position = UDim2.new(0, 8, 1, -64), TextColor3 = P.money })
		if past then
			amt.Text = "CLAIMED"
			amt.TextColor3 = P.white
		end
		if isNext then
			claimButton(c, "CLAIM", true, Vector2.new(140, 32), UDim2.new(0.5, 0, 1, -6), Vector2.new(0.5, 1), function()
				Net.send("Kit.ClaimDaily")
			end)
		end
	end
end

local function giftsTab(body: ScrollingFrame)
	local start = Attr.num(player, "PlaytimeStart", 0)
	local claimed: { [number]: boolean } = {}
	for id in string.gmatch(Attr.str(player, "PlaytimeClaimed"), "%d+") do
		claimed[tonumber(id) :: number] = true
	end
	local head = Theme.label(body, "Free gifts for playing today", { Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 1, TextColor3 = P.ink });
	(head:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	local g = grid(body, Vector2.new(170, 230), 12, 2)
	local timers: { [TextLabel]: number } = {}
	for i, e in R.playtime do
		local left = e.minutes * 60 - (workspace:GetServerTimeNow() - start)
		local ready = not claimed[i] and start > 0 and left <= 0
		local c = Theme.box(g, if claimed[i] then P.lime elseif ready then P.lemon else P.cream, 18, { LayoutOrder = i })
		Theme.label(c, e.minutes .. " MIN", { Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 6) })
		picture(c, "gifts", 84, UDim2.new(0.5, 0, 0, 40), Vector2.new(0.5, 0))
		Theme.label(c, cashFor(e.reward), { Size = UDim2.new(1, -16, 0, 28), Position = UDim2.new(0, 8, 1, -84), TextColor3 = P.money })
		if claimed[i] then
			Theme.label(c, "CLAIMED", { Size = UDim2.new(1, -16, 0, 28), Position = UDim2.new(0, 8, 1, -42) })
		elseif ready then
			claimButton(c, "CLAIM", true, Vector2.new(140, 36), UDim2.new(0.5, 0, 1, -8), Vector2.new(0.5, 1), function()
				Net.send("Kit.ClaimPlaytime", i)
			end)
		else
			local t = Theme.label(c, clock(left), { Size = UDim2.new(1, -16, 0, 28), Position = UDim2.new(0, 8, 1, -42), TextColor3 = P.ink });
			(t:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
			timers[t] = e.minutes * 60
		end
	end
	task.spawn(function()
		while body.Parent do
			task.wait(1)
			local now = workspace:GetServerTimeNow()
			for t, need in timers do
				local left = need - (now - start)
				if left <= 0 then
					-- one just came due: redraw with its CLAIM button
					if rewardsOpen then
						(rewardsOpen :: (string) -> ())("gifts")
					end
					return
				end
				t.Text = clock(left)
			end
		end
	end)
end

local function questRow(parent: Instance, kind: string, i: number, s: any, order: number)
	local done = s.progress >= s.goal
	local c = Theme.box(parent, if s.claimed then Color3.fromHex("#E3F9D9") else P.cream, 16, { Size = UDim2.new(1, -4, 0, 84), LayoutOrder = order })
	picture(c, if kind == "weekly" then "quests" else "daily", 60, UDim2.new(0, 12, 0.5, 0), Vector2.new(0, 0.5))
	local t = Theme.label(c, s.text, { Size = UDim2.new(1, -390, 0, 30), Position = UDim2.fromOffset(84, 8), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = P.ink });
	(t:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	-- the reward gets its own column between the bar and CLAIM (critic: it overlapped the bar)
	bar(c, s.progress / s.goal, if done then P.lime else P.sky, UDim2.new(1, -390, 0, 30), UDim2.fromOffset(84, 44), Format.abbrev(math.min(s.progress, s.goal)) .. " / " .. Format.abbrev(s.goal))
	local amt = Theme.label(c, cashFor(s.reward), { Size = UDim2.fromOffset(130, 36), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -160, 0.5, 0), TextColor3 = P.money })
	amt.TextXAlignment = Enum.TextXAlignment.Center
	claimButton(c, if s.claimed then "DONE" else "CLAIM", done and not s.claimed, Vector2.new(136, 52), UDim2.new(1, -12, 0.5, 0), Vector2.new(1, 0.5), function()
		Net.send("Kit.ClaimQuest", kind, i)
	end)
end

local function questsTab(body: ScrollingFrame)
	local q = quests()
	if not q then
		UI.text(body, "Quests are loading...")
		return
	end
	local order = 0
	local now = workspace:GetServerTimeNow()
	for _, kind in { "daily", "weekly" } do
		order += 1
		local ends = q[kind .. "Ends"] or now
		local head = Theme.label(body, (if kind == "daily" then "Daily quests" else "Weekly quest") .. "  ·  new in " .. clock(ends - now), {
			Size = UDim2.new(1, 0, 0, 36),
			LayoutOrder = order,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = P.ink,
		});
		(head:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
		for i, s in q[kind] or {} do
			order += 1
			questRow(body, kind, i, s, order)
		end
	end
end

local function codesTab(body: ScrollingFrame)
	local card = Theme.box(body, P.cream, 18, { Size = UDim2.new(1, -4, 0, 250), LayoutOrder = 1 })
	picture(card, "codes", 110, UDim2.new(0, 20, 0.5, 0), Vector2.new(0, 0.5))
	local h = Theme.label(card, "Got a code? Type it here!", { Size = UDim2.new(1, -170, 0, 36), Position = UDim2.fromOffset(150, 22), TextColor3 = P.ink, TextXAlignment = Enum.TextXAlignment.Left });
	(h:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	local box = Instance.new("TextBox")
	box.Name = "CodeBox"
	box.PlaceholderText = "ENTER CODE"
	box.Text = ""
	box.ClearTextOnFocus = false
	box.Font = Theme.Fonts.header
	box.TextSize = 30
	box.TextColor3 = P.ink
	box.PlaceholderColor3 = P.grey
	box.BackgroundColor3 = P.white
	box.Size = UDim2.new(1, -170, 0, 62)
	box.Position = UDim2.fromOffset(150, 70)
	corner(box, 14)
	stroke(box, P.ink, 3)
	box.Parent = card
	local result = Theme.label(card, "", { Size = UDim2.new(1, -330, 0, 32), Position = UDim2.fromOffset(150, 168), TextXAlignment = Enum.TextXAlignment.Left })
	local busy = false
	local redeem = claimButton(card, "REDEEM", true, Vector2.new(160, 56), UDim2.new(1, -20, 0, 152), Vector2.new(1, 0), function()
		if busy or box.Text == "" then
			return
		end
		busy = true
		local ok, res = pcall(Net.call, "Kit.Redeem", box.Text)
		busy = false
		local msg: { [string]: { any } } = {
			ok = { "Redeemed! Enjoy the cash!", P.lime },
			used = { "You already used that one.", P.orange },
			expired = { "That code has expired.", P.orange },
			invalid = { "That code doesn't exist.", P.coral },
			busy = { "One moment, try again.", P.orange },
		}
		local m = msg[if ok then res else "busy"] or msg.invalid
		result.Text = m[1]
		result.TextColor3 = m[2]
		if ok and res == "ok" then
			box.Text = ""
		end
	end)
	redeem.Name = "Redeem"
	local tip = Theme.label(body, "New codes come with every update!", { Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 2, TextColor3 = P.steel });
	(tip:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
end

function Panels.openRewards(first: string?)
	local body, bar0, box = tabbedModal("Rewards", 820, 640)
	local tabs = {
		{ id = "daily", label = "Daily", icon = "daily", draw = dailyTab },
		{ id = "gifts", label = "Gifts", icon = "gifts", draw = giftsTab },
		{ id = "quests", label = "Quests", icon = "quests", draw = questsTab },
		{ id = "codes", label = "Codes", icon = "codes", draw = codesTab },
	}
	local styles: { [string]: (boolean) -> () } = {}
	local dots: { [string]: GuiObject } = {}
	local current = ""
	local function show(id: string)
		current = id
		for tid, st in styles do
			st(tid == id)
		end
		clear(body)
		body.CanvasPosition = Vector2.zero
		for _, t in tabs do
			if t.id == id then
				t.draw(body)
			end
		end
	end
	for _, t in tabs do
		local b, st = tab(bar0, t.id, t.label, t.icon, 180, function()
			show(t.id)
		end)
		styles[t.id] = st
		local dot = Theme.box(b, P.coral, 14, { Name = "Badge", Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -6, 0, 4), Visible = false, ZIndex = 3 })
		Theme.label(dot, "!", { Size = UDim2.fromScale(1, 1), ZIndex = 4 })
		dots[t.id] = dot
	end
	local function badges()
		local w = Panels.rewardsWaiting()
		dots.daily.Visible = w.daily
		dots.gifts.Visible = w.gifts
		dots.quests.Visible = w.quests
	end
	rewardsOpen = function(id: string)
		if box.Parent then
			show(id)
			badges()
		end
	end
	-- claims change these: redraw the open tab
	local conns = {}
	for _, a in { "DailyReady", "PlaytimeClaimed", "Quests" } do
		table.insert(conns, player:GetAttributeChangedSignal(a):Connect(function()
			if box.Parent and current ~= "codes" then
				show(current)
			end
			badges()
		end))
	end
	box.AncestryChanged:Connect(function()
		if not box:IsDescendantOf(game) then
			for _, c in conns do
				c:Disconnect()
			end
		end
	end)
	-- open on whatever is waiting
	local w = Panels.rewardsWaiting()
	show(first or (if w.daily then "daily" elseif w.gifts then "gifts" elseif w.quests then "quests" else "daily"))
	badges()
end

-- the burst when a reward pays out
function Panels.start()
	Net.listen("Kit.Rewarded", function(source: string, reward: any)
		local toast = (require(script.Parent.Hud) :: any).toast
		local what = ({ daily = "Daily gift", playtime = "Gift", code = "Code", quest = "Quest reward" } :: any)[source] or "Reward"
		toast(what .. ": +" .. cashFor(reward) .. "!", P.lime, 3)
		Sound.play("level", 1.1, 6, 0.2)
	end)
end

return Panels

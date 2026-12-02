--!strict
-- StoreUI: the in-game store. Lists every pass and product from game/monetization.json with its
-- price, shows "Owned" for passes, odds for random items (StoreUI.setOdds) and a toast when a
-- purchase lands. Client-only.
--
--   StoreUI.start()                         -- adds the "Store" HUD button + purchase toasts
--   StoreUI.start({ hudButton = false, toast = false })  -- a game with its own store screen
--   StoreUI.setOdds("mystery_egg", Config.EggWeights, function(key) return Config.Pets[key].name end)
--   StoreUI.setIcon("coins_2x", "cash")     -- a Kit.Icon picture on that item's row
--   StoreUI.setFeatured("coins_2x", "BEST VALUE")  -- a ribbon + highlighted row
--   StoreUI.open()                         -- Passes tab (a featured pass is a big banner on top)
--   StoreUI.open("products")               -- the Cash tab
local Players = game:GetService("Players")

local Kit = script.Parent
local Products = require(Kit.Products)
local Net = require(Kit.Net)
local Odds = require(Kit.Odds)
local UI = require(Kit.UI)
local Icon = require(Kit.Icon)

local StoreUI = {}

local ROBUX = utf8.char(0xE002) -- Robux glyph in Roblox fonts

local odds: { [string]: { weights: Odds.Weights, label: ((string) -> string)? } } = {}

function StoreUI.setOdds(key: string, weights: Odds.Weights, label: ((string) -> string)?)
	odds[key] = { weights = weights, label = label }
end

local icons: { [string]: string } = {}
local featured: { [string]: string } = {}

-- show the Kit.Icon picture `name` on this item's row (rows without one get a lettered tile)
function StoreUI.setIcon(key: string, name: string)
	icons[key] = name
end

-- highlight this item's row with a ribbon (e.g. "BEST VALUE")
function StoreUI.setFeatured(key: string, ribbon: string?)
	featured[key] = ribbon or "BEST VALUE"
end

local TILE = 72
local function tile(card: Instance, key: string, name: string)
	local t = UI.theme()
	local box = UI.make("Frame", {
		Name = "Tile",
		Size = UDim2.fromOffset(TILE, TILE),
		BackgroundColor3 = t.bg,
		BorderSizePixel = 0,
		Parent = card,
	})
	UI.make("UICorner", { CornerRadius = UDim.new(0, math.min(t.corner, 18)), Parent = box })
	UI.make("UIStroke", { Color = t.accent, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = box })
	local iconName = icons[key]
	if iconName and Icon.has(iconName) then
		Icon.new(iconName, { Size = UDim2.fromScale(0.86, 0.86), Position = UDim2.fromScale(0.07, 0.07), BackgroundTransparency = 1, Parent = box })
	else
		UI.text(box, string.upper(string.sub(name, 1, 1)), {
			TextSize = 40,
			TextColor3 = t.accent,
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	end
end

local function row(body: Instance, key: string, item: { name: string, description: string?, price: number }, isPass: boolean): Frame
	local t = UI.theme()
	local player = Players.LocalPlayer
	local card = UI.panel(body, UDim2.new(1, -8, 0, 0), nil, { AutomaticSize = Enum.AutomaticSize.Y })
	local TEXT_X = TILE + 14
	tile(card, key, item.name)
	-- keeps the card at least as tall as its picture
	UI.make("Frame", { Name = "MinHeight", BackgroundTransparency = 1, Size = UDim2.fromOffset(1, TILE), Parent = card })
	local ribbon = featured[key]
	if ribbon then
		local stroke = card:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = t.accent
			stroke.Thickness = 4
			stroke.Transparency = 0
		end
		local tag = UI.text(card, ribbon, {
			Name = "Ribbon",
			TextSize = 16,
			TextColor3 = t.accentText,
			BackgroundColor3 = t.accent,
			BackgroundTransparency = 0,
			TextXAlignment = Enum.TextXAlignment.Center,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 24),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -6, 0, -10),
			ZIndex = 3,
		})
		UI.make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = tag })
		UI.make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = tag })
	end
	UI.text(card, item.name, { TextSize = 24, Position = UDim2.fromOffset(TEXT_X, 0), Size = UDim2.new(1, -150 - TEXT_X, 0, 30) })
	if item.description and item.description ~= "" then
		UI.text(card, item.description, {
			TextSize = 17,
			TextColor3 = t.subtext,
			Position = UDim2.fromOffset(TEXT_X, 32),
			Size = UDim2.new(1, -150 - TEXT_X, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		})
	end
	local o = odds[key]
	if o then
		local lines = {}
		for _, e in Odds.percentages(o.weights) do
			table.insert(lines, ("%s %s"):format(if o.label then o.label(e.key) else e.key, Odds.format(e.percent)))
		end
		UI.text(card, "Odds: " .. table.concat(lines, " · "), {
			TextSize = 15,
			TextColor3 = t.accent,
			Position = UDim2.fromOffset(TEXT_X, 58),
			Size = UDim2.new(1, -150 - TEXT_X, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		})
	end
	local button = UI.button(card, ROBUX .. " " .. item.price, function()
		Net.send("Kit.Buy", key)
	end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0, TILE / 2), Size = UDim2.fromOffset(136, 56), TextSize = 24 })
	if isPass then
		local attr = Products.passAttribute(key)
		local function refresh()
			local has = player:GetAttribute(attr) == true
			button.Text = if has then "Owned" else ROBUX .. " " .. item.price
			button.Active = not has
			button.AutoButtonColor = false
			button.BackgroundColor3 = if has then t.good else t.accent
			button.TextColor3 = if has then Color3.new(1, 1, 1) else t.accentText
		end
		player:GetAttributeChangedSignal(attr):Connect(refresh)
		refresh()
	end
	return card
end

-- the featured pass as a big banner at the top of the Passes tab
local function hero(body: Instance, key: string, item: { name: string, description: string?, price: number }): Frame
	local t = UI.theme()
	local player = Players.LocalPlayer
	local card = UI.make("Frame", {
		Name = "Hero",
		BackgroundColor3 = t.header,
		BorderSizePixel = 0,
		Size = UDim2.new(1, -8, 0, 170),
		Parent = body,
	})
	UI.make("UICorner", { CornerRadius = UDim.new(0, math.min(t.corner, 22)), Parent = card })
	UI.make("UIStroke", { Color = t.accent, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = card })
	UI.make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200)),
		Parent = card,
	})
	local iconName = icons[key]
	if iconName and Icon.has(iconName) then
		Icon.new(iconName, { Size = UDim2.fromOffset(140, 140), Position = UDim2.fromOffset(14, 15), BackgroundTransparency = 1, Parent = card })
	end
	local tag = UI.text(card, featured[key] or "FEATURED", {
		Name = "Ribbon",
		TextSize = 18,
		TextColor3 = t.accentText,
		BackgroundColor3 = t.accent,
		BackgroundTransparency = 0,
		TextXAlignment = Enum.TextXAlignment.Center,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 28),
		Position = UDim2.fromOffset(170, 14),
	})
	UI.make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = tag })
	UI.make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = tag })
	UI.text(card, item.name, { TextSize = 34, TextColor3 = t.headerText, Position = UDim2.fromOffset(170, 46), Size = UDim2.new(1, -184, 0, 40) })
	if item.description and item.description ~= "" then
		UI.text(card, item.description, {
			TextSize = 18,
			TextColor3 = t.headerText,
			Position = UDim2.fromOffset(170, 88),
			Size = UDim2.new(1, -350, 0, 70),
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
	end
	local button = UI.button(card, ROBUX .. " " .. item.price, function()
		Net.send("Kit.Buy", key)
	end, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), Size = UDim2.fromOffset(160, 62), TextSize = 28 })
	local attr = Products.passAttribute(key)
	local function refresh()
		local has = player:GetAttribute(attr) == true
		button.Text = if has then "Owned" else ROBUX .. " " .. item.price
		button.Active = not has
		button.BackgroundColor3 = if has then t.good else t.accent
		button.TextColor3 = if has then Color3.new(1, 1, 1) else t.accentText
	end
	player:GetAttributeChangedSignal(attr):Connect(refresh)
	refresh()
	return card
end

-- StoreUI.open()            the Passes tab (or Cash when a game sells no passes)
-- StoreUI.open("products")  straight to the Cash tab
function StoreUI.open(tab: string?)
	local body = UI.modal("Store", 780, 640)
	local box = body.Parent :: Frame
	local head = box:FindFirstChild("Header") :: Frame?
	local top = (if head then head.Size.Y.Offset else 64) + 8
	-- tabs between the header band and the list
	local bar = UI.make("Frame", { Name = "Tabs", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, top), Size = UDim2.new(1, -24, 0, 48), Parent = box })
	UI.list(bar, 10, true)
	body.Position = UDim2.fromOffset(4, top + 56)
	body.Size = UDim2.new(1, -8, 1, -(top + 60))
	-- room above the first card so its ribbon isn't clipped
	UI.make("UIPadding", { PaddingTop = UDim.new(0, 16), PaddingBottom = UDim.new(0, 8), Parent = body })

	local passes, products = Products.list("passes"), Products.list("products")
	-- featured rows first, so their ribbon is in view when the store opens
	for _, l in { passes, products } do
		table.sort(l, function(x, y)
			local fx, fy = featured[x.key] ~= nil, featured[y.key] ~= nil
			if fx ~= fy then
				return fx
			end
			if x.item.price ~= y.item.price then
				return x.item.price < y.item.price
			end
			return x.key < y.key
		end)
	end
	local tabs: { { id: string, label: string, list: { any } } } = {}
	if #passes > 0 then
		table.insert(tabs, { id = "passes", label = "Passes", list = passes })
	end
	if #products > 0 then
		table.insert(tabs, { id = "products", label = "Cash", list = products })
	end
	if #tabs == 0 then
		UI.text(body, "Nothing for sale yet.")
		return
	end
	local buttons: { [string]: TextButton } = {}
	local function show(id: string)
		local t = UI.theme()
		for _, c in body:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		for tid, b in buttons do
			b.BackgroundColor3 = if tid == id then t.accent else t.panel
			b.TextColor3 = if tid == id then t.accentText else t.text
		end
		body.CanvasPosition = Vector2.zero
		local order = 0
		for _, tb in tabs do
			if tb.id ~= id then
				continue
			end
			for i, e in tb.list do
				order += 1
				local card = if tb.id == "passes" and i == 1 and featured[e.key] then hero(body, e.key, e.item) else row(body, e.key, e.item, tb.id == "passes")
				card.LayoutOrder = order
			end
		end
	end
	for _, tb in tabs do
		buttons[tb.id] = UI.button(bar, tb.label, function()
			show(tb.id)
		end, { Name = "Tab_" .. tb.id, Size = UDim2.fromOffset(150, 46), TextSize = 22 })
	end
	local first = tabs[1].id
	if tab and buttons[tab] then
		first = tab
	end
	show(first)
end

type StartOptions = { hudButton: boolean?, toast: boolean? }

function StoreUI.start(options: StartOptions?)
	local opts: StartOptions = options or { hudButton = true, toast = true }
	if opts.hudButton ~= false and #Products.list("passes") + #Products.list("products") > 0 then
		UI.hudButton("Store", StoreUI.open)
	end
	if opts.toast == false then
		return
	end
	Net.listen("Kit.Purchased", function(kind: string, key: string)
		local item = Products.get(if kind == "passes" then "passes" else "products", key)
		UI.toast(("Thanks! %s is yours."):format(if item then item.name else key), "good")
	end)
end

return StoreUI

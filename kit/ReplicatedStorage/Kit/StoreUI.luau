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
--   StoreUI.open()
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

function StoreUI.open()
	local body = UI.modal("Store")
	local order = 0
	local function section(title: string)
		order += 1
		UI.text(body, title, { TextSize = 22, TextColor3 = UI.theme().accent, LayoutOrder = order })
	end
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
	if #passes > 0 then
		section("Passes: yours forever")
		for _, e in passes do
			order += 1
			row(body, e.key, e.item, true).LayoutOrder = order
		end
	end
	if #products > 0 then
		section("Boosts")
		for _, e in products do
			order += 1
			row(body, e.key, e.item, false).LayoutOrder = order
		end
	end
	if #passes + #products == 0 then
		UI.text(body, "Nothing for sale yet.")
	end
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

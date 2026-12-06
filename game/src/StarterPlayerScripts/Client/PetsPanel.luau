--!strict
-- The Pets panel (Rayyan, round 89): every pet you've hatched as a card (the pet, its name like
-- "Mythic: Butter Pet Tier III", its buffs), the three equipped ones first. Tap a card for its
-- actions: Equip / Unequip, Merge (when you have three of it), Delete. Equip Best fills the three
-- slots with the strongest. The bar at the top adds up what your equipped pets give; Go to Eggs
-- takes you to the egg stands on the plaza (round 90: the eggs moved to the middle). A Tier III
-- pet shows its special (Config/Pets Specials) on its card and in its actions.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage.Shared.Config)
local Attr = require(ReplicatedStorage.Shared.Util.Attr)
local PM = require(ReplicatedStorage.Shared.Util.PetMath)
local Theme = require(ReplicatedStorage.Shared.Theme)
local Net = require(ReplicatedStorage.Kit.Net)
local UI = require(ReplicatedStorage.Kit.UI)
local Icon = require(ReplicatedStorage.Kit.Icon)
local Sound = require(script.Parent.Sound)
local SquishyModel = require(script.Parent.SquishyModel)

local PC = Config.Pets
local P = Theme.Palette
local player = Players.LocalPlayer

local PetsPanel = {}

type Entry = { pet: PM.Pet, on: boolean }

local function list(): { Entry }
	local raw = Attr.str(player, "Pets")
	if raw == "" then
		return {}
	end
	local ok, t = pcall(HttpService.JSONDecode, HttpService, raw)
	if not ok or type(t) ~= "table" then
		return {}
	end
	local out = {}
	for _, r in t do
		table.insert(out, { pet = { id = r[1], s = r[2], r = r[3], t = r[4], m = r[5] }, on = r[6] == 1 })
	end
	-- equipped first, then strongest
	table.sort(out, function(a, b)
		if a.on ~= b.on then
			return a.on
		end
		local pa, pb = PM.power(a.pet), PM.power(b.pet)
		if pa ~= pb then
			return pa > pb
		end
		return a.pet.id < b.pet.id
	end)
	return out
end

local function corner(o: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end

local function noStroke(l: TextLabel)
	local s = l:FindFirstChildOfClass("UIStroke")
	if s then
		s.Enabled = false
	end
end

-- a chunky action button
local function action(parent: Instance, text: string, color: Color3, order: number, onClick: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Name = text
	b.Text = ""
	b.AutoButtonColor = true
	b.LayoutOrder = order
	b.Size = UDim2.fromOffset(150, 46)
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	corner(b, 14)
	local s = Instance.new("UIStroke")
	s.Color = P.ink
	s.Thickness = 3
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = b
	Theme.label(b, text, { Size = UDim2.new(1, -10, 1, -10), Position = UDim2.fromOffset(5, 5) })
	b.Activated:Connect(function()
		Sound.play("click", 1, 4, 0.2)
		onClick()
	end)
	b.Parent = parent
	return b
end

local function petView(parent: Instance, pet: PM.Pet, size: Vector2, pos: UDim2)
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromOffset(size.X, size.Y)
	vp.Position = pos
	vp.AnchorPoint = Vector2.new(0.5, 0)
	vp.LightDirection = Vector3.new(-1, -1, -1)
	vp.Ambient = Color3.fromRGB(200, 200, 200)
	vp.Parent = parent
	local m = SquishyModel.new(PM.sub(pet).id, 2)
	m:PivotTo(CFrame.Angles(0, math.rad(20), 0)) -- squishies face -Z: towards the camera
	if pet.m >= 2 then
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p.Name == "Body" then
				p.Reflectance = 0.3
				p.Color = p.Color:Lerp(if pet.m == 2 then P.lemon else P.pink, 0.6)
			end
		end
	end
	m.Parent = vp
	local cam = Instance.new("Camera")
	local bcf, bsize = m:GetBoundingBox()
	local r = bsize.Magnitude * 0.5
	cam.CFrame = CFrame.lookAt(bcf.Position + Vector3.new(0, r * 0.4, -r * 1.9), bcf.Position)
	cam.FieldOfView = 50
	cam.Parent = vp
	vp.CurrentCamera = cam
end

local openBody: ScrollingFrame? = nil
local selected: number? = nil
local redraw: () -> () = function() end
local closeModal: (() -> ())? = nil

local function card(parent: Instance, e: Entry, count: number, order: number)
	local pet = e.pet
	local rc = Theme.Rarity[pet.r]
	local b = Instance.new("TextButton")
	b.Name = "Pet_" .. pet.id
	b.Text = ""
	b.AutoButtonColor = false
	b.LayoutOrder = order
	b.BackgroundColor3 = rc:Lerp(P.white, 0.8)
	b.BorderSizePixel = 0
	corner(b, 16)
	local s = Instance.new("UIStroke")
	s.Color = if selected == pet.id then P.ink else rc
	s.Thickness = if selected == pet.id then 6 else 4
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = b
	local mut = PC.Mutations[pet.m]
	local tag = Theme.box(b, if mut.name ~= "" then Color3.fromHex(mut.color) else rc, 10, { Size = UDim2.new(1, -24, 0, 24), Position = UDim2.fromOffset(12, 10) })
	Theme.label(tag, string.upper((if mut.name ~= "" then mut.name .. " " else "") .. Config.Squishies.Rarities[pet.r].name), { Size = UDim2.new(1, -6, 1, -4), Position = UDim2.fromOffset(3, 2) })
	petView(b, pet, Vector2.new(110, 92), UDim2.new(0.5, 0, 0, 30))
	-- its tier, a badge in the corner
	local top3 = pet.t >= #PC.Tiers
	local tb = Theme.box(b, if top3 then P.lemon else P.ink, 8, { Size = UDim2.fromOffset(44, 24), Position = UDim2.new(1, -56, 0, 40) })
	local tl = Theme.label(tb, ({ "I", "II", "III" })[pet.t], { Size = UDim2.new(1, -4, 1, -4), Position = UDim2.fromOffset(2, 2), TextColor3 = if top3 then P.ink else P.lemon })
	if top3 then
		noStroke(tl) -- (ink text in an ink outline read as a black block)
	end
	local nm = Theme.label(b, PC.Species[pet.s].name, { Size = UDim2.new(1, -10, 0, 22), Position = UDim2.new(0, 5, 1, -86), TextColor3 = P.ink })
	noStroke(nm)
	local lines = PM.describe(PM.buffs(pet))
	local bl = Theme.label(b, lines[1] or "", { Size = UDim2.new(1, -10, 0, 18), Position = UDim2.new(0, 5, 1, -62), TextColor3 = Color3.fromHex("#2E9E3A") })
	noStroke(bl)
	if top3 then
		-- a Tier III shows its special instead (the full list is in its actions)
		bl.Text = PC.Specials[pet.s].name .. "!"
		bl.TextColor3 = Color3.fromHex("#C77800")
	elseif #lines > 1 then
		bl.Text ..= "  +" .. (#lines - 1) .. " more"
	end
	if e.on then
		local on = Theme.box(b, P.lime, 9, { Size = UDim2.fromOffset(88, 20), Position = UDim2.new(0.5, -44, 1, -32) })
		Theme.label(on, "EQUIPPED", { Size = UDim2.new(1, -4, 1, -2), Position = UDim2.fromOffset(2, 1) })
	elseif count >= PC.MergeCount and PM.canMerge(pet) then
		local mg = Theme.box(b, P.grape, 9, { Size = UDim2.fromOffset(88, 20), Position = UDim2.new(0.5, -44, 1, -32) })
		Theme.label(mg, "CAN MERGE", { Size = UDim2.new(1, -4, 1, -2), Position = UDim2.fromOffset(2, 1) })
	end
	b.Activated:Connect(function()
		Sound.play("click", 1.1, 4, 0.1)
		selected = if selected == pet.id then nil else pet.id
		redraw()
	end)
	b.Parent = parent
end

function PetsPanel.open()
	local body, close = UI.modal("Pets", 860, 680)
	closeModal = close
	openBody = body
	selected = nil
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.Parent = body
	redraw = function()
		if openBody ~= body or not body.Parent then
			return
		end
		for _, c in body:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local all = list()
		local counts: { [string]: number } = {}
		local function key(p: PM.Pet): string
			return ("%d:%d:%d:%d"):format(p.s, p.r, p.t, p.m)
		end
		for _, e in all do
			counts[key(e.pet)] = (counts[key(e.pet)] or 0) + 1
		end
		local on = 0
		for _, e in all do
			on += if e.on then 1 else 0
		end
		-- top: equipped count, what they give, Equip Best
		local top = Instance.new("Frame")
		top.Name = "Top"
		top.BackgroundTransparency = 1
		top.LayoutOrder = 1
		top.Size = UDim2.new(1, 0, 0, 84)
		top.Parent = body
		local tb = Theme.box(top, P.cream, 16, { Size = UDim2.new(1, -330, 1, -6) })
		local head = Theme.label(tb, ("Equipped %d / %d   ·   Bag %d / %d"):format(on, PC.EquipSlots, #all, PC.MaxPets), { Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 6), TextColor3 = P.ink })
		noStroke(head)
		local buffs = {}
		local raw = Attr.str(player, "PetBuffs")
		if raw ~= "" then
			local ok, t = pcall(HttpService.JSONDecode, HttpService, raw)
			if ok and type(t) == "table" then
				buffs = t
			end
		end
		local lines = PM.describe(buffs)
		local bl = Theme.label(tb, if #lines > 0 then table.concat(lines, "   ") else "Hatch eggs on the plaza in the middle!", { Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 40), TextColor3 = Color3.fromHex("#2E9E3A") })
		noStroke(bl)
		local best = action(top, "Equip Best", P.lime, 1, function()
			Net.send("PetEquipBest")
		end)
		best.AnchorPoint = Vector2.new(1, 0.5)
		best.Position = UDim2.new(1, 0, 0.5, -3)
		local go = action(top, "Go to Eggs", P.sky, 2, function()
			Net.send("GoEggs")
			if closeModal then
				closeModal()
			end
		end)
		go.AnchorPoint = Vector2.new(1, 0.5)
		go.Position = UDim2.new(1, -160, 0.5, -3)
		-- the selected pet's actions
		local sel: Entry? = nil
		for _, e in all do
			if e.pet.id == selected then
				sel = e
			end
		end
		if sel then
			local e = sel
			local row = Instance.new("Frame")
			row.Name = "Actions"
			row.LayoutOrder = 2
			row.Size = UDim2.new(1, 0, 0, 132)
			row.BackgroundColor3 = Theme.Rarity[e.pet.r]:Lerp(P.white, 0.85)
			row.BorderSizePixel = 0
			corner(row, 16)
			row.Parent = body
			local nm = Theme.label(row, PM.name(e.pet), { Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 4), TextColor3 = P.ink })
			noStroke(nm)
			-- its Tier III special: what it does, or what this pet will unlock at Tier III
			local sp = PM.special({ id = 0, s = e.pet.s, r = e.pet.r, t = #PC.Tiers, m = e.pet.m }) :: any
			local spText = PC.Specials[e.pet.s].name .. ": " .. table.concat(PM.describe(sp.buffs), "  ")
			local spl = Theme.label(row, if e.pet.t >= #PC.Tiers then "SPECIAL  " .. spText else "At Tier III  " .. spText, {
				Size = UDim2.new(1, -16, 0, 24),
				Position = UDim2.fromOffset(8, 34),
				TextColor3 = if e.pet.t >= #PC.Tiers then Color3.fromHex("#C77800") else P.steel,
			})
			noStroke(spl)
			local bx = Instance.new("Frame")
			bx.BackgroundTransparency = 1
			bx.Size = UDim2.new(1, -16, 0, 52)
			bx.Position = UDim2.fromOffset(8, 70)
			bx.Parent = row
			local l = UI.list(bx, 10, true)
			l.HorizontalAlignment = Enum.HorizontalAlignment.Center
			action(bx, if e.on then "Unequip" else "Equip", if e.on then P.orange else P.lime, 1, function()
				Net.send("PetEquip", e.pet.id, not e.on)
			end)
			local n = counts[key(e.pet)] or 0
			if PM.canMerge(e.pet) then
				local mb = action(bx, ("Merge %d/%d"):format(math.min(n, PC.MergeCount), PC.MergeCount), if n >= PC.MergeCount then P.grape else P.grey, 2, function()
					if n >= PC.MergeCount then
						Net.send("PetMerge", e.pet.id)
					else
						Sound.play("bonk", 1, 2, 0.3)
					end
				end)
				mb.Size = UDim2.fromOffset(170, 46)
			end
			action(bx, "Delete", P.coral, 3, function()
				selected = nil
				Net.send("PetDelete", e.pet.id)
			end)
		end
		-- the cards
		local g = Instance.new("Frame")
		g.Name = "Grid"
		g.BackgroundTransparency = 1
		g.AutomaticSize = Enum.AutomaticSize.Y
		g.Size = UDim2.new(1, 0, 0, 0)
		g.LayoutOrder = 3
		g.Parent = body
		local gl = Instance.new("UIGridLayout")
		gl.CellSize = UDim2.fromOffset(186, 214)
		gl.CellPadding = UDim2.fromOffset(12, 12)
		gl.HorizontalAlignment = Enum.HorizontalAlignment.Center
		gl.SortOrder = Enum.SortOrder.LayoutOrder
		gl.Parent = g
		for i, e in all do
			card(g, e, counts[key(e.pet)] or 0, i)
		end
		if #all == 0 then
			local empty = Theme.label(body, "No pets yet. Tap Go to Eggs and hatch one!", { LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 60), TextColor3 = P.ink })
			noStroke(empty)
		end
	end
	local ll = body:FindFirstChildOfClass("UIListLayout")
	if not ll then
		local l = UI.list(body, 10, false)
		l.SortOrder = Enum.SortOrder.LayoutOrder
	end
	redraw()
	local conns = {
		player:GetAttributeChangedSignal("Pets"):Connect(redraw),
		player:GetAttributeChangedSignal("PetBuffs"):Connect(redraw),
	}
	body.AncestryChanged:Connect(function(_, parent)
		if not parent then
			for _, c in conns do
				c:Disconnect()
			end
		end
	end)
end

function PetsPanel.hasIcon(): boolean
	return Icon.has("pets")
end

return PetsPanel

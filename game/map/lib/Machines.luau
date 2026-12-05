--!nocheck
-- Chunky toy-like factory machines built from parts (DESIGN "Art direction"): steel bodies, one
-- stage-colour accent, oversized bolts. Every builder takes a terrace-local CFrame `at` (the
-- machine's base centre), the stage's accent colour and scale, and returns a Model whose parts
-- clients animate by name (Press, Roller, Ring...).
local Machines = {}
local Line = require("./Line")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local BSPEC = serde.decode("json", fs.readFile("art/specs/buildings.json"))

local STEEL, STEEL_L, INK, WHITE, CREAM = "#5E6F94", "#A9BAD6", "#2B1B4A", "#FFFFFF", "#FFF1DA"

local function P(B, m, name, at, x, y, z, sx, sy, sz, color, mat, extra)
	local o = extra or {}
	o.name = name
	o.size = B.V3.new(sx, sy, sz)
	o.cf = at * B.CF.new(x, y, z) * (o.rot or B.CF.new())
	o.rot = nil
	o.color = color
	o.mat = mat or "SmoothPlastic"
	return B.part(m, o)
end

local function cyl(B, m, name, at, x, y, z, d, h, color, extra)
	-- vertical cylinder centred at (x, y, z)
	local o = extra or {}
	o.shape = "Cylinder"
	o.rot = B.CF.Angles(0, 0, math.rad(90))
	return P(B, m, name, at, x, y, z, h, d, d, color, o.mat, o)
end

local function xcyl(B, m, name, at, x, y, z, d, len, color, extra)
	local o = extra or {}
	o.shape = "Cylinder"
	return P(B, m, name, at, x, y, z, len, d, d, color, o.mat, o)
end

local function zcyl(B, m, name, at, x, y, z, d, len, color, extra)
	local o = extra or {}
	o.shape = "Cylinder"
	o.rot = B.CF.Angles(0, math.rad(90), 0)
	return P(B, m, name, at, x, y, z, len, d, d, color, o.mat, o)
end

local function root(B, m, at)
	local r = P(B, m, "Root", at, 0, 0.5, 0, 1, 1, 1, WHITE, nil, { t = 1, cc = false, cq = false, ct = false })
	m.PrimaryPart = r
	return r
end

-- Storage hopper (Blender, art/models/_line.py): a rounded bin on round legs with goo on top and
-- a stored-count sign. tier 1..3 = bigger bins.
function Machines.hopper(B, parent, at, tier, accent, sc)
	local m = B.model(parent, "Hopper")
	root(B, m, at)
	local w = (4 + tier * 1.2) * math.min(sc, 1.6)
	local h = 3 + tier
	local legH = 2.4
	local a = Line.art(m, "hopper", at, { w / 5.2, (legH + h) / 6.4, w / 5.2 }, accent)
	local goo = a:FindFirstChild("Goo")
	if goo then
		goo.Color = B.hex(accent)
		goo.Transparency = 0.15
	end
	local chute = P(B, m, "Chute", at, w / 2 + 0.8, legH + 0.6, 0, 1.8, 1.2, 2.4, STEEL)
	chute.Name = "Chute"
	-- the stored-count sign faces the walkway (-Z)
	-- (small: the critic found the old full-width board dominated the yard)
	local sign = P(B, m, "CountSign", at, 0, legH + h * 0.7, -w / 2 - 0.2, w * 0.6, h * 0.36, 0.15, CREAM) -- a light plate: dark-on-dark was unreadable (critic)
	B.surface(sign, "Front", {
		name = "Count",
		ppu = 40,
		labels = { { name = "Text", text = "0/25", font = "FredokaOne", color = INK, pos = { 0.05, 0.1 }, size = { 0.9, 0.8 }, wrap = true } },
	})
	return m
end

-- (belts, upgraders and squeezers live in lib/Line.luau: they follow each stage's route)

-- Thrower stand: a base disc + post; the stage's thrower model sits on it. `ThrowPoint` is
-- where the player stands; `Launch` is where the net leaves.
function Machines.throwerBase(B, parent, at, accent, sc)
	local m = B.model(parent, "Thrower")
	root(B, m, at)
	Line.art(m, "thrower_base", at, 1, accent)
	local tp = P(B, m, "ThrowPoint", at, 2.5, 0.8, 0, 1, 1, 1, WHITE, nil, { t = 1, cc = false, cq = false, ct = false })
	tp.Name = "ThrowPoint"
	local launch = P(B, m, "Launch", at, -1.5, 6 * math.min(sc, 1.6), 0, 1, 1, 1, WHITE, nil, { t = 1, cc = false, cq = false, ct = false })
	launch.Name = "Launch"
	-- the level badge anchor above the thrower
	local badge = P(B, m, "BadgeAnchor", at, 0, 9 * math.min(sc, 1.6), 0, 1, 1, 1, WHITE, nil, { t = 1, cc = false, cq = false, ct = false })
	badge.Name = "BadgeAnchor"
	return m
end

-- Building: a framed house with footing, walls, windows on every side, a door and an
-- overhanging roof with thickness. w x d footprint, stage-coloured roof.
function Machines.building(B, parent, at, w, d, wallH, roofColor, wallColor, trim)
	local m = B.model(parent, "Building")
	root(B, m, at)
	P(B, m, "Footing", at, 0, 0.4, 0, w + 1, 0.8, d + 1, "#B56F4E", "Slate")
	-- walls (4), leaving a door gap at the front (-Z)
	local t = 0.8
	local y = 0.8 + wallH / 2
	P(B, m, "WallBack", at, 0, y, d / 2 - t / 2, w, wallH, t, wallColor, "SmoothPlastic")
	P(B, m, "WallL", at, -w / 2 + t / 2, y, 0, t, wallH, d, wallColor, "SmoothPlastic")
	P(B, m, "WallR", at, w / 2 - t / 2, y, 0, t, wallH, d, wallColor, "SmoothPlastic")
	local doorW = 3.4
	local side = (w - doorW) / 2
	P(B, m, "WallFrontL", at, -w / 2 + side / 2, y, -d / 2 + t / 2, side, wallH, t, wallColor, "SmoothPlastic")
	P(B, m, "WallFrontR", at, w / 2 - side / 2, y, -d / 2 + t / 2, side, wallH, t, wallColor, "SmoothPlastic")
	P(B, m, "Lintel", at, 0, 0.8 + wallH - 0.7, -d / 2 + t / 2, doorW, 1.4, t, wallColor, "SmoothPlastic")
	P(B, m, "Door", at, 0, 0.8 + (wallH - 1.4) / 2, -d / 2 + 0.3, doorW - 0.4, wallH - 1.4, 0.3, trim, "WoodPlanks")
	-- corner posts
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			P(B, m, "Post", at, sx * (w / 2 - 0.2), y, sz * (d / 2 - 0.2), 1, wallH, 1, trim, "WoodPlanks")
		end
	end
	-- windows: framed, one per side panel
	local function window(x, z, rotY)
		local frame = P(B, m, "WindowFrame", at, x, y + 0.6, z, 2.8, 2.6, 0.3, trim, "SmoothPlastic", { rot = B.CF.Angles(0, rotY, 0) })
		P(B, m, "Glass", at, x, y + 0.6, z, 2.2, 2.0, 0.4, "#BFE8FF", "Glass", { t = 0.25, rot = B.CF.Angles(0, rotY, 0) })
		return frame
	end
	window(-w / 4 - 0.6, -d / 2, 0)
	window(w / 4 + 0.6, -d / 2, 0)
	window(-w / 4, d / 2, 0)
	window(w / 4, d / 2, 0)
	window(-w / 2, 0, math.rad(90))
	window(w / 2, 0, math.rad(90))
	-- roof: two thick slabs pitched over the long side, with overhang, plus a ridge
	local over = 1.2
	local pitch = math.rad(28)
	local halfD = d / 2 + over
	local slabLen = halfD / math.cos(pitch)
	local top = 0.8 + wallH
	local rise = math.tan(pitch) * halfD
	for _, s in { -1, 1 } do
		P(B, m, "Roof", at, 0, top + rise / 2 + 0.3, s * halfD / 2, w + over * 2, 0.8, slabLen, roofColor, "SmoothPlastic", { rot = B.CF.Angles(s * pitch, 0, 0) })
	end
	P(B, m, "Ridge", at, 0, top + rise + 0.6, 0, w + over * 2 + 0.2, 0.8, 1.2, trim, "SmoothPlastic")
	-- gable ends
	for _, s in { -1, 1 } do
		B.wedge(m, "Gable", at * B.CF.new(s * (w / 2 - 0.4), top + rise / 2, d / 4) * B.CF.Angles(0, math.rad(180), 0), B.V3.new(0.8, rise, d / 2), wallColor, "SmoothPlastic")
		B.wedge(m, "Gable", at * B.CF.new(s * (w / 2 - 0.4), top + rise / 2, -d / 4), B.V3.new(0.8, rise, d / 2), wallColor, "SmoothPlastic")
	end
	cyl(B, m, "Chimney", at, w / 3, top + rise + 1.4, d / 5, 1.6, 3.2, "#B56F4E", { mat = "Brick" })
	return m
end

-- Lamp post: a post with a glowing ball (no Light, to stay inside the light budget).
function Machines.lamp(B, parent, at, accent)
	local m = B.model(parent, "Lamp")
	root(B, m, at)
	cyl(B, m, "Foot", at, 0, 0.3, 0, 1.4, 0.6, STEEL)
	cyl(B, m, "Pole", at, 0, 3.2, 0, 0.45, 5.4, STEEL)
	P(B, m, "Globe", at, 0, 6.3, 0, 1.6, 1.6, 1.6, accent, "Neon", { shape = "Ball", cc = false })
	cyl(B, m, "Cap", at, 0, 7.2, 0, 1.5, 0.35, STEEL)
	return m
end

-- A tree (decor, critic: "default-looking lollipops"): one of three Blender species (a chunky
-- oak, a soft candy pine, a cotton-candy tree), 10 studs tall at scale 1, leaves recoloured.
local SPECIES = { "t_round", "t_candy", "t_round" } -- candy-shaped trees; no pines (critics: generic Roblox trees broke the shape rules)
local FRUIT = { "#FF5C7A", "#FFD23F", "#FF9EC7", "#FFFFFF" }
local treeN = 0
function Machines.tree(B, parent, at, leaf, h)
	treeN += 1
	local pink = leaf == "#FF9EC7" or leaf == "#FFC2DE"
	local kind = if pink then "t_candy" else SPECIES[1 + (treeN * 7) % #SPECIES]
	local r, g, b = tonumber(string.sub(leaf, 2, 3), 16), tonumber(string.sub(leaf, 4, 5), 16), tonumber(string.sub(leaf, 6, 7), 16)
	local function up(c)
		return math.floor(c + (255 - c) * 0.22)
	end
	local colors = {
		Leaf = leaf,
		LeafLight = string.format("#%02X%02X%02X", up(r), up(g), up(b)),
		Petal = if kind == "t_candy" then "#FF4FA3" else FRUIT[1 + treeN % #FRUIT],
	}
	local yaw = (treeN * 2.39996) % (2 * math.pi)
	local m = Line.place(parent, kind, at * B.CF.Angles(0, yaw, 0), { scale = h / 10, collide = false, colors = colors })
	m.Name = "Tree"
	return m
end

-- A bench (decor).
function Machines.bench(B, parent, at, color)
	local m = B.model(parent, "Bench")
	root(B, m, at)
	P(B, m, "Seat", at, 0, 1.4, 0, 4.5, 0.35, 1.4, color, "WoodPlanks")
	P(B, m, "Back", at, 0, 2.3, 0.6, 4.5, 1.2, 0.3, color, "WoodPlanks")
	for _, s in { -1, 1 } do
		P(B, m, "Leg", at, s * 1.8, 0.65, 0, 0.35, 1.3, 1.2, STEEL)
	end
	return m
end

------------------------------------------------------------------ factory buildings
-- One per stage (art/models/_bld.py), open at the front so you see the workshop inside, in four
-- build steps (floor, walls, roof, inside: each a model with a Step attribute; Client/Buttons drops
-- them in one after another). `at` is the front-centre on the yard floor; it runs uphill (+Z).
function Machines.factory(B, parent, at, stage, accent, label)
	local m = B.model(parent, "Building")
	root(B, m, at)
	local steps = {}
	for step = 1, 4 do
		local a = Line.art(m, ("bld%d_%d"):format(stage, step), at, 1, accent)
		a:SetAttribute("Step", step)
		steps[step] = a
	end
	local sp = BSPEC[tostring(stage)]
	if sp and label then
		local y, z, w = sp.sign[1], sp.sign[2], sp.sign[3]
		P(B, steps[2], "NameFrame", at, 0, y, z - 0.1, w + 0.6, 2.4, 0.3, accent)
		local board = P(B, steps[2], "NameBoard", at, 0, y, z - 0.3, w, 1.8, 0.3, WHITE)
		B.surface(board, "Front", {
			name = "Name",
			ppu = 40,
			labels = { { name = "Text", text = label, font = "FredokaOne", color = INK, pos = { 0.03, 0.05 }, size = { 0.94, 0.9 }, wrap = true } },
		})
	end
	return m
end

return Machines

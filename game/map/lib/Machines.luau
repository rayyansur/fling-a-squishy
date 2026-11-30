--!nocheck
-- Chunky toy-like factory machines built from parts (DESIGN "Art direction"): steel bodies, one
-- stage-colour accent, oversized bolts. Every builder takes a terrace-local CFrame `at` (the
-- machine's base centre), the stage's accent colour and scale, and returns a Model whose parts
-- clients animate by name (Press, Roller, Ring...).
local Machines = {}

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

-- Storage hopper: a funnel bin on legs with a stored-count sign. tier 1..3 = bigger bins.
function Machines.hopper(B, parent, at, tier, accent, sc)
	local m = B.model(parent, "Hopper")
	root(B, m, at)
	local w = (4 + tier * 1.2) * math.min(sc, 1.6)
	local h = 3 + tier
	local legH = 2.4
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			P(B, m, "Leg", at, sx * (w / 2 - 0.4), legH / 2, sz * (w / 2 - 0.4), 0.7, legH, 0.7, STEEL)
		end
	end
	P(B, m, "Bin", at, 0, legH + h / 2, 0, w, h, w, STEEL_L)
	P(B, m, "Band", at, 0, legH + h - 0.5, 0, w + 0.3, 0.8, w + 0.3, accent)
	P(B, m, "Rim", at, 0, legH + h + 0.2, 0, w + 0.6, 0.4, w + 0.6, STEEL)
	P(B, m, "Goo", at, 0, legH + h - 0.2, 0, w - 0.4, 0.2, w - 0.4, accent, "SmoothPlastic", { t = 0.15 })
	local chute = P(B, m, "Chute", at, w / 2 + 0.8, legH + 0.6, 0, 1.8, 1.2, 2.4, STEEL)
	chute.Name = "Chute"
	-- the stored-count sign faces the walkway (-Z)
	local sign = P(B, m, "CountSign", at, 0, legH + h / 2, -w / 2 - 0.08, w * 0.8, h * 0.55, 0.15, INK)
	B.surface(sign, "Front", {
		name = "Count",
		ppu = 40,
		labels = { { name = "Text", text = "0/25", font = "FredokaOne", color = WHITE, pos = { 0.05, 0.1 }, size = { 0.9, 0.8 }, wrap = true } },
	})
	return m
end

-- Belt from x0 to x1 (terrace-local, along +X) at height y; tier = colour/stripe count.
function Machines.belt(B, parent, at, x0, x1, tier, accent, width)
	local m = B.model(parent, "Belt")
	root(B, m, at * B.CF.new((x0 + x1) / 2, 0, 0))
	local len = x1 - x0
	local cx = (x0 + x1) / 2
	local y = 2.2
	local surf = ({ "#4A5878", "#3E4A6B", "#2E3A5C" })[tier]
	P(B, m, "Frame", at, cx, y - 0.6, 0, len, 1.0, width + 1.2, STEEL)
	P(B, m, "Surface", at, cx, y, 0, len, 0.3, width, surf, "SmoothPlastic")
	P(B, m, "RailL", at, cx, y + 0.45, -(width / 2 + 0.35), len, 0.6, 0.5, accent)
	P(B, m, "RailR", at, cx, y + 0.45, width / 2 + 0.35, len, 0.6, 0.5, accent)
	for _, x in { x0, x1 } do
		zcyl(B, m, "EndRoller", at, x, y - 0.4, 0, 1.4, width + 0.6, STEEL_L)
	end
	local n = math.max(2, math.floor(len / 9))
	for i = 0, n do
		local x = x0 + 1 + (len - 2) * i / n
		P(B, m, "Leg", at, x, (y - 1.1) / 2, 0, 0.8, y - 1.1, width * 0.7, STEEL)
	end
	-- chevrons show direction and tier (more = faster)
	for i = 1, tier * 2 do
		local x = x0 + len * i / (tier * 2 + 1)
		P(B, m, "Chevron", at, x, y + 0.17, 0, 0.6, 0.05, width * 0.6, accent, "Neon", { cc = false, cq = false })
	end
	return m
end

-- Upgrader: an arch the belt runs through. tier 1 = steam bath (low hood), 2 = sprinkler
-- (tall hood + spinner), 3 = glaze arch (rounded ring).
function Machines.upgrader(B, parent, at, tier, accent, sc, width)
	local m = B.model(parent, "Upgrader")
	root(B, m, at)
	local half = width / 2 + 1.4
	local h = (4.5 + tier * 0.8) * math.min(sc, 1.8)
	for _, s in { -1, 1 } do
		P(B, m, "Post", at, 0, h / 2, s * half, 1.6, h, 1.2, STEEL)
		P(B, m, "PostCap", at, 0, h + 0.2, s * half, 2, 0.4, 1.6, accent)
	end
	P(B, m, "Lintel", at, 0, h + 0.7, 0, 2.4, 1.2, half * 2 + 1.6, accent)
	if tier == 1 then
		P(B, m, "Hood", at, 0, h - 0.5, 0, 3.4, 1, half * 2 - 1, STEEL_L)
		for i = -1, 1 do
			cyl(B, m, "Vent", at, 0, h + 1.6, i * (half * 0.6), 0.9, 1.4, CREAM)
		end
	elseif tier == 2 then
		cyl(B, m, "Tank", at, 0, h + 2.3, 0, 2.6, 2.2, STEEL_L)
		cyl(B, m, "Spinner", at, 0, h - 0.4, 0, 3, 0.4, accent)
		P(B, m, "Nozzle", at, 0, h - 0.9, 0, 0.5, 0.6, 0.5, INK)
	else
		-- a gold half-ring standing on the lintel: segments around (y, z) = (h + 1.3, 0)
		local r = half * 0.8
		local n = 9
		for i = 0, n - 1 do
			local a = math.pi * (i + 0.5) / n
			local segLen = 2 * r * math.sin(math.pi / (2 * n)) + 0.35
			P(B, m, "Ring", at, 0, h + 1.3 + r * math.sin(a), r * math.cos(a), 1.2, 0.9, segLen, "#FFD23F", "SmoothPlastic", { rot = B.CF.Angles(a + math.pi / 2, 0, 0) })
		end
		P(B, m, "Glow", at, 0, h * 0.6, 0, 0.3, h * 0.8, half * 2 - 1.2, "#FFD23F", "Neon", { t = 0.6, cc = false, cq = false })
	end
	-- a small plaque with the multiplier, facing the walkway
	local plaque = P(B, m, "Plaque", at, 0, h + 0.7, -(half + 0.85), 2.2, 1.0, 0.1, WHITE)
	B.surface(plaque, "Front", {
		name = "Mult",
		ppu = 50,
		labels = { { name = "Text", text = "x" .. ({ "1.5", "2", "3" })[tier], font = "FredokaOne", color = INK, wrap = true } },
	})
	return m
end

-- Squeezer: a press frame over a plate at the belt's end. tier grows height and adds parts;
-- `Press` is the head clients slam down.
function Machines.squeezer(B, parent, at, tier, accent, sc, width)
	local m = B.model(parent, "Squeezer")
	root(B, m, at)
	local s = sc * (1 + (tier - 1) * 0.14)
	local base = (width + 3) * math.min(1.25, 0.85 + tier * 0.08)
	local h = 8 * s
	P(B, m, "Base", at, 0, 0.6, 0, base + 2, 1.2, base + 2, STEEL)
	P(B, m, "BaseTrim", at, 0, 1.3, 0, base + 2.3, 0.3, base + 2.3, accent)
	P(B, m, "Plate", at, 0, 1.9, 0, base - 0.6, 0.8, base - 0.6, STEEL_L)
	local colW = 1.4 + tier * 0.15
	for _, sz in { -1, 1 } do
		P(B, m, "Column", at, 0, h / 2 + 1.2, sz * (base / 2 + 0.2), colW, h, colW, STEEL)
		for j = 1, 2 do
			P(B, m, "Bolt", at, 0, 2 + j * h / 3, sz * (base / 2 + 0.2) - sz * (colW / 2 + 0.1), 0.6, 0.6, 0.2, STEEL_L)
		end
	end
	P(B, m, "Crown", at, 0, h + 1.8, 0, colW + 1, 1.6, base + colW * 2 + 0.8, accent)
	cyl(B, m, "Piston", at, 0, h - 0.6, 0, 1.2 + tier * 0.25, 3, STEEL_L)
	local press = P(B, m, "Press", at, 0, h - 2.8, 0, base - 1, 1.6 + tier * 0.15, base - 1, accent)
	press:SetAttribute("RestY", h - 2.8)
	P(B, m, "PressFace", at, 0, h - 2.8 - (0.8 + tier * 0.075) - 0.1, 0, base - 1.4, 0.2, base - 1.4, INK)
	if tier >= 2 then
		-- side gears
		for _, sz in { -1, 1 } do
			xcyl(B, m, "Gear", at, 0, h * 0.55, sz * (base / 2 + colW + 0.4), 2.4 + tier * 0.3, 0.6, accent, { rot = B.CF.Angles(0, math.rad(90), 0) })
		end
	end
	if tier >= 3 then
		cyl(B, m, "Tank", at, base / 2 + 2.2, h * 0.35, 0, 2.6, h * 0.6, STEEL_L)
		cyl(B, m, "TankCap", at, base / 2 + 2.2, h * 0.65 + 0.3, 0, 2.9, 0.6, accent)
	end
	if tier >= 4 then
		for _, sz in { -1, 1 } do
			cyl(B, m, "Chimney", at, -0.5, h + 3.4, sz * (base / 2 - 0.4), 1.2, 3.2, STEEL)
		end
	end
	if tier >= 5 then
		P(B, m, "Star", at, 0, h + 4.2, 0, 2, 2, 2, "#FFD23F", "Neon", { rot = B.CF.Angles(0, 0, math.rad(45)), cc = false })
	end
	-- the slam point (where squished goo splats)
	local slam = P(B, m, "SlamPoint", at, 0, 2.4, 0, 1, 1, 1, WHITE, nil, { t = 1, cc = false, cq = false, ct = false })
	slam.Name = "SlamPoint"
	return m
end

-- Thrower stand: a base disc + post; the stage's thrower model sits on it. `ThrowPoint` is
-- where the player stands; `Launch` is where the net leaves.
function Machines.throwerBase(B, parent, at, accent, sc)
	local m = B.model(parent, "Thrower")
	root(B, m, at)
	cyl(B, m, "Disc", at, 0, 0.25, 0, 9, 0.5, STEEL)
	cyl(B, m, "DiscTrim", at, 0, 0.55, 0, 9.4, 0.2, accent)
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

-- A round, layered tree (decor): trunk + three stacked balls.
function Machines.tree(B, parent, at, leaf, h)
	local m = B.model(parent, "Tree")
	root(B, m, at)
	cyl(B, m, "Trunk", at, 0, h * 0.3, 0, 0.9, h * 0.6, "#B56F4E", { mat = "Wood" })
	P(B, m, "Leaves", at, 0, h * 0.62, 0, h * 0.55, h * 0.55, h * 0.55, leaf, "SmoothPlastic", { shape = "Ball" })
	P(B, m, "Leaves", at, h * 0.12, h * 0.85, -h * 0.05, h * 0.38, h * 0.38, h * 0.38, leaf, "SmoothPlastic", { shape = "Ball" })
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

return Machines

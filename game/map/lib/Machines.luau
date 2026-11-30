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

------------------------------------------------------------------ factory buildings
-- One per stage, grander as the hill climbs (barn workshop -> warehouse -> glass works -> brick
-- mill -> modern block -> glass tower -> refinery -> rocket silos). `at` is the building's
-- front-centre on the yard floor; it extends uphill (+Z). Returns the model and the height of
-- its name board (a framed sign on the facade).
local GLASS, ROCKD, NIGHT, LEMON, CORAL, SKY, GRAPE, LIME, PINK, ORANGE = "#BFE8FF", "#B56F4E", "#2E2468", "#FFD23F", "#FF5C7A", "#3EC5FF", "#9B5CFF", "#7CF25A", "#FF4FA3", "#FF8A3D"

-- a grid of framed glass panes on a wall face. face: "front" (z = z0, facing -Z) or "side"
-- (x = x0, facing ±X). Panes fill u0..u1 (along the wall) and y0..y1.
local function glassGrid(B, m, at, face, fixed, u0, u1, y0, y1, cols, rows, frame)
	local du, dy = (u1 - u0) / cols, (y1 - y0) / rows
	local thick = 0.35
	if face == "front" then
		P(B, m, "Glass", at, (u0 + u1) / 2, (y0 + y1) / 2, fixed, u1 - u0, y1 - y0, 0.2, GLASS, "Glass", { t = 0.3 })
		for c = 0, cols do
			P(B, m, "Mullion", at, u0 + c * du, (y0 + y1) / 2, fixed - 0.1, thick, y1 - y0, thick, frame)
		end
		for r = 0, rows do
			P(B, m, "Transom", at, (u0 + u1) / 2, y0 + r * dy, fixed - 0.1, u1 - u0, thick, thick, frame)
		end
	else
		P(B, m, "Glass", at, fixed, (y0 + y1) / 2, (u0 + u1) / 2, 0.2, y1 - y0, u1 - u0, GLASS, "Glass", { t = 0.3 })
		local sx = if fixed < 0 then -0.1 else 0.1
		for c = 0, cols do
			P(B, m, "Mullion", at, fixed + sx, (y0 + y1) / 2, u0 + c * du, thick, y1 - y0, thick, frame)
		end
		for r = 0, rows do
			P(B, m, "Transom", at, fixed + sx, y0 + r * dy, (u0 + u1) / 2, thick, thick, u1 - u0, frame)
		end
	end
end

-- a pitched roof over a w x d box whose walls top out at `top`; ridge along X
local function gable(B, m, at, w, d, z0, top, color, trim, pitchDeg)
	local over = 1.2
	local pitch = math.rad(pitchDeg or 26)
	local halfD = d / 2 + over
	local slabLen = halfD / math.cos(pitch)
	local rise = math.tan(pitch) * halfD
	local zc = z0 + d / 2
	for _, s in { -1, 1 } do
		P(B, m, "Roof", at, 0, top + rise / 2 + 0.3, zc + s * halfD / 2, w + over * 2, 0.8, slabLen, color, nil, { rot = B.CF.Angles(s * pitch, 0, 0) })
	end
	P(B, m, "Ridge", at, 0, top + rise + 0.6, zc, w + over * 2 + 0.2, 0.8, 1.2, trim)
	-- gable ends: wedges filling the triangle above each side wall
	for _, s in { -1, 1 } do
		for _, half in { -1, 1 } do
			B.wedge(m, "Gable", at * B.CF.new(s * (w / 2 - 0.4), top + rise / 2, zc + half * d / 4) * B.CF.Angles(0, if half > 0 then math.pi else 0, 0), B.V3.new(0.8, rise, d / 2), color, "SmoothPlastic")
		end
	end
	return rise
end

-- a roll-up door with a frame
local function door(B, m, at, x, w, h, color, frame)
	P(B, m, "DoorFrame", at, x, h / 2 + 0.6, -0.15, w + 1, h + 0.6, 0.5, frame)
	P(B, m, "Door", at, x, h / 2 + 0.4, -0.35, w, h, 0.3, color, "DiamondPlate")
	for j = 1, 3 do
		P(B, m, "DoorRib", at, x, 0.4 + h * j / 4, -0.55, w, 0.18, 0.15, frame)
	end
end

local function nameBoard(B, m, at, y, z, w, color)
	local board = P(B, m, "NameBoard", at, 0, y, z - 0.45, w, 1.8, 0.3, WHITE)
	P(B, m, "NameFrame", at, 0, y, z - 0.3, w + 0.6, 2.4, 0.3, color)
	return board
end

local FACTORIES = {}

-- 1 Dumpling Dell: a red barn workshop with a big garage door
FACTORIES[1] = function(B, m, at, accent)
	local w, d, h = 18, 12, 8
	P(B, m, "Footing", at, 0, 0.3, d / 2, w + 1, 0.6, d + 1, ROCKD, "Slate")
	P(B, m, "Walls", at, 0, h / 2 + 0.6, d / 2, w, h, d, accent)
	for _, sx in { -1, 1 } do
		P(B, m, "Corner", at, sx * (w / 2 - 0.1), h / 2 + 0.6, -0.1, 0.8, h, 0.8, CREAM)
	end
	P(B, m, "Band", at, 0, h + 0.4, -0.15, w + 0.4, 0.6, 0.4, CREAM)
	door(B, m, at, -3, 7, 5.5, STEEL_L, CREAM)
	glassGrid(B, m, at, "front", -0.1, 2.5, 7.5, 2.4, 5.6, 2, 2, CREAM)
	glassGrid(B, m, at, "side", -w / 2 - 0.05, 3, 9, 2.4, 5.6, 3, 1, CREAM)
	glassGrid(B, m, at, "side", w / 2 + 0.05, 3, 9, 2.4, 5.6, 3, 1, CREAM)
	local rise = gable(B, m, at, w, d, 0, h + 0.6, STEEL_L, CREAM, 24)
	cyl(B, m, "Chimney", at, 5, h + rise + 1.5, d * 0.7, 1.4, 5, STEEL)
	return nameBoard(B, m, at, h - 0.8, 0, 7, CREAM)
end

-- 2 Butter Bluffs: a warehouse with a sawtooth roof and a loading dock
FACTORIES[2] = function(B, m, at, accent)
	local w, d, h = 22, 12, 8.5
	P(B, m, "Footing", at, 0, 0.3, d / 2, w + 1, 0.6, d + 1, ROCKD, "Slate")
	P(B, m, "Walls", at, 0, h / 2 + 0.6, d / 2, w, h, d, CREAM)
	P(B, m, "Stripe", at, 0, 2, -0.12, w + 0.1, 1.2, 0.3, accent)
	P(B, m, "Stripe", at, 0, h, -0.12, w + 0.1, 0.8, 0.3, accent)
	for _, x in { -6, 0 } do
		door(B, m, at, x, 4.5, 4.6, STEEL_L, STEEL)
	end
	P(B, m, "Dock", at, -3, 0.7, -1.6, 14, 1.4, 3, "#A9BAD6", "Concrete")
	glassGrid(B, m, at, "front", -0.1, 4, 10, 3, 6.4, 3, 1, STEEL)
	-- sawtooth roof: 4 teeth, glass on the steep side facing downhill
	local teeth, top = 4, h + 0.6
	local tw = d / teeth
	for j = 0, teeth - 1 do
		local zc = j * tw + tw / 2
		B.wedge(m, "Tooth", at * B.CF.new(0, top + 1.6, zc), B.V3.new(w + 1, 3.2, tw), accent, "SmoothPlastic")
		P(B, m, "ToothGlass", at, 0, top + 1.6, zc + tw / 2 - 0.15, w + 0.8, 3, 0.2, GLASS, "Glass", { t = 0.3 })
	end
	-- crates on the dock
	for j, x in { 2, 3.6, 2.8 } do
		P(B, m, "Crate", at, x, 1.4 + 0.75 + (if j == 3 then 1.5 else 0), -1.6, 1.5, 1.5, 1.5, "#D9A066", "WoodPlanks")
	end
	return nameBoard(B, m, at, h - 2.2, 0, 7, accent)
end

-- 3 Boba Bay: a glass-front works with a steel frame and a rooftop tank
FACTORIES[3] = function(B, m, at, accent)
	local w, d, h = 22, 12, 10.5
	P(B, m, "Footing", at, 0, 0.3, d / 2, w + 1, 0.6, d + 1, "#A9BAD6", "Concrete")
	P(B, m, "Core", at, 0, h / 2 + 0.6, d / 2 + 0.6, w - 0.6, h, d - 1, CREAM)
	glassGrid(B, m, at, "front", -0.05, -w / 2 + 0.5, w / 2 - 0.5, 0.8, h + 0.4, 6, 3, STEEL)
	glassGrid(B, m, at, "side", -w / 2 + 0.2, 0.5, d - 0.5, 0.8, h + 0.4, 3, 3, STEEL)
	glassGrid(B, m, at, "side", w / 2 - 0.2, 0.5, d - 0.5, 0.8, h + 0.4, 3, 3, STEEL)
	P(B, m, "Roof", at, 0, h + 0.9, d / 2, w + 1, 0.8, d + 1, STEEL_L)
	P(B, m, "RoofBand", at, 0, h + 1.5, -0.3, w + 1.2, 0.8, 0.5, accent)
	cyl(B, m, "TankLegs", at, 5, h + 2.8, d * 0.6, 3.2, 3, STEEL)
	cyl(B, m, "Tank", at, 5, h + 5.6, d * 0.6, 4.6, 3.6, accent)
	P(B, m, "TankCap", at, 5, h + 7.6, d * 0.6, 3.2, 0.6, 3.2, WHITE)
	return nameBoard(B, m, at, h + 0.3, -0.3, 8, accent)
end

-- 4 Mochi Mountain: a brick mill with two striped chimneys and layered eaves
FACTORIES[4] = function(B, m, at, accent)
	local w, d, h = 22, 12, 11
	P(B, m, "Footing", at, 0, 0.3, d / 2, w + 1, 0.6, d + 1, "#A9BAD6", "Concrete")
	P(B, m, "Walls", at, 0, h / 2 + 0.6, d / 2, w, h, d, "#C8643F", "Brick")
	for _, y in { 4.8, 9.6 } do
		P(B, m, "Eave", at, 0, y + 0.6, d / 2, w + 2.4, 0.6, d + 2.4, accent)
	end
	for _, x in { -7, 0, 7 } do
		glassGrid(B, m, at, "front", -0.1, x - 2, x + 2, 1.4, 4.4, 2, 2, CREAM)
		glassGrid(B, m, at, "front", -0.1, x - 2, x + 2, 6.4, 9.2, 2, 2, CREAM)
	end
	P(B, m, "Roof", at, 0, h + 1, d / 2, w + 1.4, 0.8, d + 1.4, NIGHT)
	for _, x in { -6, 6 } do
		cyl(B, m, "Chimney", at, x, h + 8, d * 0.65, 2.4, 14, "#C8643F", { mat = "Brick" })
		for _, y in { h + 6, h + 11 } do
			cyl(B, m, "ChimneyBand", at, x, y, d * 0.65, 2.7, 0.8, accent)
		end
	end
	return nameBoard(B, m, at, h - 0.6, 0, 9, accent)
end

-- 5 Gummy Gorge: a white modern block with a cantilevered glass floor and pipes
FACTORIES[5] = function(B, m, at, accent)
	local w, d, h = 22, 12, 7
	P(B, m, "Footing", at, 0, 0.3, d / 2, w + 1, 0.6, d + 1, "#A9BAD6", "Concrete")
	P(B, m, "Ground", at, -2, h / 2 + 0.6, d / 2, w - 4, h, d, WHITE)
	glassGrid(B, m, at, "front", -0.1, -10, 6, 1, h - 0.4, 5, 2, STEEL)
	-- the upper floor sticks out over the yard
	local y2 = h + 0.6
	P(B, m, "UpperFloor", at, 1, y2 + 0.4, d / 2 - 2, w + 4, 0.8, d + 4, WHITE)
	P(B, m, "UpperRoof", at, 1, y2 + 7.6, d / 2 - 2, w + 4.4, 1, d + 4.4, WHITE)
	glassGrid(B, m, at, "front", -2.1, -w / 2 - 1, w / 2 + 3, y2 + 0.8, y2 + 7.1, 7, 2, accent)
	P(B, m, "Glow", at, 1, y2 + 7.1, -2.3, w + 4.2, 0.3, 0.3, WHITE, "Neon")
	for _, x in { 8, 10 } do
		cyl(B, m, "Pipe", at, x, y2 / 2, -0.8, 1, y2, accent)
	end
	xcyl(B, m, "PipeRun", at, 4.5, y2 - 0.4, -0.8, 1, 12, accent)
	return nameBoard(B, m, at, y2 + 9.2, -2.2, 10, accent)
end

-- 6 Cloud Peaks: a glass tower with a pyramid glass crown and an antenna
FACTORIES[6] = function(B, m, at, accent)
	local w, d, h = 13, 12, 24
	P(B, m, "Footing", at, 0, 0.3, d / 2, w + 3, 0.6, d + 3, "#A9BAD6", "Concrete")
	P(B, m, "Core", at, 0, h / 2 + 0.6, d / 2, w - 1, h, d - 1, STEEL_L)
	glassGrid(B, m, at, "front", -0.05, -w / 2, w / 2, 0.8, h + 0.6, 4, 8, NIGHT)
	glassGrid(B, m, at, "side", -w / 2, 0, d, 0.8, h + 0.6, 4, 8, NIGHT)
	glassGrid(B, m, at, "side", w / 2, 0, d, 0.8, h + 0.6, 4, 8, NIGHT)
	P(B, m, "Cap", at, 0, h + 1.1, d / 2, w + 0.8, 1, d + 0.8, NIGHT)
	-- pyramid crown: four wedges
	local ch = 6
	for j = 0, 3 do
		local yaw = j * math.pi / 2
		B.wedge(m, "Crown", at * B.CF.new(0, h + 1.6 + ch / 2, d / 2) * B.CF.Angles(0, yaw, 0) * B.CF.new(0, 0, -w / 4), B.V3.new(w, ch, w / 2), GLASS, "Glass", { t = 0.25 })
	end
	cyl(B, m, "Antenna", at, 0, h + ch + 5, d / 2, 0.4, 8, NIGHT)
	P(B, m, "Beacon", at, 0, h + ch + 9.2, d / 2, 1.2, 1.2, 1.2, accent, "Neon", { shape = "Ball" })
	-- a round emblem on the front
	zcyl(B, m, "Emblem", at, 0, h - 3, -0.6, 5, 0.4, WHITE)
	zcyl(B, m, "EmblemRing", at, 0, h - 3, -0.5, 5.8, 0.3, accent)
	return nameBoard(B, m, at, 3.2, -0.3, 9, accent)
end

-- 7 Crystal Caverns: a refinery of banded tanks, pipes and a catwalk beside a lab block
FACTORIES[7] = function(B, m, at, accent)
	local d = 12
	P(B, m, "Footing", at, 0, 0.3, d / 2, 27, 0.6, d + 1, "#A9BAD6", "Concrete")
	P(B, m, "Lab", at, -8, 6.6, d / 2, 10, 12, d, WHITE)
	glassGrid(B, m, at, "front", -0.1, -12.5, -3.5, 1.4, 11.6, 3, 4, accent)
	P(B, m, "LabRoof", at, -8, 13, d / 2, 11, 0.8, d + 1, STEEL)
	for j, x in { 1.5, 7.5 } do
		local th = 14 + j * 2
		cyl(B, m, "Tank", at, x, th / 2 + 0.6, d / 2, 5.4, th, STEEL_L)
		P(B, m, "TankTop", at, x, th + 0.6, d / 2, 5.4, 5.4, 5.4, STEEL_L, nil, { shape = "Ball" })
		for _, y in { th * 0.3, th * 0.7 } do
			cyl(B, m, "TankBand", at, x, y, d / 2, 5.8, 0.8, accent)
		end
	end
	P(B, m, "Catwalk", at, 2, 10.6, -0.4, 22, 0.4, 2, STEEL, "DiamondPlate")
	P(B, m, "Rail", at, 2, 11.6, -1.3, 22, 0.25, 0.25, LEMON)
	xcyl(B, m, "PipeRun", at, 4.5, 7, -0.2, 1.2, 12, accent)
	cyl(B, m, "Stack", at, 12, 11, d * 0.8, 2, 22, STEEL)
	cyl(B, m, "StackTip", at, 12, 22.4, d * 0.8, 2.3, 1, accent)
	return nameBoard(B, m, at, 15.2, 0, 9, accent)
end

-- 8 Galaxy Summit: two rockets on launch frames beside a domed control centre
FACTORIES[8] = function(B, m, at, accent)
	local d = 12
	P(B, m, "Pad", at, 0, 0.3, d / 2, 28, 0.6, d + 2, "#A9BAD6", "Concrete")
	P(B, m, "Control", at, -9, 4, d / 2, 9, 7, d - 2, WHITE)
	glassGrid(B, m, at, "front", 0.9, -13, -5, 1.2, 6.2, 3, 2, STEEL)
	P(B, m, "Dome", at, -9, 7.4, d / 2, 8, 8, 8, STEEL_L, nil, { shape = "Ball" })
	for j, x in { 1, 9 } do
		local hgt = 22 + j * 4
		-- frame tower
		for _, sx in { -1, 1 } do
			P(B, m, "FrameLeg", at, x + sx * 3.4, hgt / 2 + 0.6, d / 2 + 3, 0.6, hgt, 0.6, accent)
		end
		for y = 4, hgt, 6 do
			P(B, m, "FrameBar", at, x, y, d / 2 + 3, 7.4, 0.4, 0.4, accent)
		end
		-- the rocket: segments + nose cone + fins
		local body = hgt - 6
		cyl(B, m, "RocketBody", at, x, body / 2 + 1.2, d / 2, 4.6, body, WHITE)
		for _, y in { body * 0.35, body * 0.7 } do
			cyl(B, m, "RocketBand", at, x, y, d / 2, 4.8, 1, STEEL)
			zcyl(B, m, "Window", at, x, y + 2.4, d / 2 - 2.35, 1.4, 0.3, SKY)
		end
		-- nose cone: stacked shrinking cylinders
		for c = 0, 4 do
			cyl(B, m, "Nose", at, x, body + 1.2 + c * 1.1 + 0.55, d / 2, 4.4 - c * 0.95, 1.1, NIGHT)
		end
		for f = 0, 3 do
			local yaw = f * math.pi / 2 + math.pi / 4
			P(B, m, "Fin", at, x, 2.6, d / 2, 0.4, 4, 2.4, accent, nil, { rot = B.CF.Angles(0, yaw, 0) * B.CF.new(0, 0, 3) })
		end
	end
	return nameBoard(B, m, at, 8.6, 0.9, 7, accent)
end

function Machines.factory(B, parent, at, stage, accent, label, scale)
	local m = B.model(parent, "Building")
	local r = root(B, m, at)
	local board = FACTORIES[stage](B, m, at, accent)
	-- grow the whole building about its front-centre (sizes and offsets)
	local f = scale or 1
	if f ~= 1 then
		local inv = at:Inverse()
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and d ~= r then
				local rel = inv * d.CFrame
				d.Size = d.Size * f
				d.CFrame = at * (rel - rel.Position + rel.Position * f)
			end
		end
	end
	if board and label then
		B.surface(board, "Front", {
			name = "Name",
			ppu = 40,
			labels = { { name = "Text", text = label, font = "FredokaOne", color = INK, pos = { 0.03, 0.05 }, size = { 0.94, 0.9 }, wrap = true } },
		})
	end
	return m
end

return Machines

--!nocheck
-- A stage's factory line (DESIGN "The pipeline"): the belt that follows the stage's route
-- (Config/Map.Lines: turns, U-bends, raised bridges), the three upgraders over it and the
-- stage's own squeezer family. Machines are chunky and toy-like (DESIGN "Art direction"):
-- round steel bodies, one stage-colour accent, oversized bolts, each stage grander.
--
-- Clients animate by attributes, never by name (Client/Works):
--   part  Move=true     follows the machine's motion (model attribute Motion)
--   part  Spin=<rad/s>  turns about its own X axis (cylinders' axis), faster while working
--   part  Orbit=<rad/s> circles the model's Root about the vertical
--   part  JawDir=±1     (Motion "jaw") slides along the model's Z towards the middle
--   part  Chevron S=<d> (belts) rides the belt, d studs along the route
--   model Motion = "press" (Movers drop Travel studs) | "swing" (Movers turn SwingAngle degrees
--         about the Pivot part's Z axis) | "jaw" (JawDir parts slide Travel studs); Cycle = s
local Line = {}

local STEEL, STEEL_L, STEEL_D, INK, WHITE, CREAM = "#5E6F94", "#A9BAD6", "#46557A", "#2B1B4A", "#FFFFFF", "#FFF1DA"
local LEMON, WOOD, WOOD_D, GLASS = "#FFD23F", "#D9A066", "#B56F4E", "#BFE8FF"

local BELT_TOP = 2.35
local PLATE_TOP = 2.3

-- a part at machine-local (x, y, z) with optional local rotation `rot`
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

-- cylinders: axis along local Y (vertical), X or Z
local function ycyl(B, m, name, at, x, y, z, d, h, color, extra)
	local o = extra or {}
	o.shape = "Cylinder"
	o.rot = (o.rot or B.CF.new()) * B.CF.Angles(0, 0, math.rad(90))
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
	o.rot = (o.rot or B.CF.new()) * B.CF.Angles(0, math.rad(90), 0)
	return P(B, m, name, at, x, y, z, len, d, d, color, o.mat, o)
end

local function ball(B, m, name, at, x, y, z, d, color, extra)
	local o = extra or {}
	o.shape = "Ball"
	return P(B, m, name, at, x, y, z, d, d, d, color, o.mat, o)
end

local NOPHYS = { cc = false, cq = false, ct = false }
local function ghost(extra)
	local o = table.clone(NOPHYS)
	for k, v in extra or {} do
		o[k] = v
	end
	return o
end

local function root(B, m, at)
	local r = P(B, m, "Root", at, 0, 0.5, 0, 1, 1, 1, WHITE, nil, ghost({ t = 1 }))
	m.PrimaryPart = r
	return r
end

local function mark(p, attrs)
	for k, v in attrs do
		p:SetAttribute(k, v)
	end
	return p
end

-- a round bolt head on a face (decor)
local function bolt(B, m, at, x, y, z, d, axis)
	if axis == "x" then
		return xcyl(B, m, "Bolt", at, x, y, z, d, 0.3, STEEL_L, ghost())
	elseif axis == "z" then
		return zcyl(B, m, "Bolt", at, x, y, z, d, 0.3, STEEL_L, ghost())
	end
	return ycyl(B, m, "Bolt", at, x, y, z, d, 0.3, STEEL_L, ghost())
end

-- a ring of box segments in the machine's YZ plane (an arch or a portal), centre (x, y, z)
local function ringYZ(B, m, name, at, x, y, z, r, thick, depth, color, n, a0, a1, extra)
	n = n or 16
	a0, a1 = a0 or 0, a1 or 2 * math.pi
	local step = (a1 - a0) / n
	local seg = 2 * r * math.sin(step / 2) + thick * 0.55
	local parts = {}
	for i = 0, n - 1 do
		local a = a0 + step * (i + 0.5)
		local o = extra and table.clone(extra) or {}
		o.rot = B.CF.Angles(a, 0, 0)
		table.insert(parts, P(B, m, name, at, x, y + r * math.sin(a), z + r * math.cos(a), depth, thick, seg, color, o.mat, o))
	end
	return parts
end

------------------------------------------------------------------ belt
-- The belt along stage k's route (Map.line). `tcf` = the yard's CFrame. Each straight run is a
-- framed belt with accent rails; corners are round turntables (they spin); raised runs stand on
-- legs; chevrons ride the belt (clients move them).
function Line.belt(B, parent, tcf, line, tier, accent)
	local CF, V3 = B.CF, B.V3
	local m = B.model(parent, "Belt")
	local first = line.runs[1]
	root(B, m, tcf * CF.new(first.ax, 0, first.az))
	local w = line.width
	local surf = ({ "#4A5878", "#3A4566", "#2A3352" })[tier]
	local rail = ({ accent, accent, LEMON })[tier]
	local function frameAt(x, lift, z, yaw, pitch)
		return tcf * CF.new(x, lift, z) * CF.Angles(0, -yaw, 0) * CF.Angles(0, 0, pitch or 0)
	end
	for j, r in line.runs do
		local len = r.len
		local isLast = j == #line.runs
		if isLast then
			len = line.beltEnd - r.s0
		end
		local u = len / r.len
		local bx, bz, by = r.ax + (r.bx - r.ax) * u, r.az + (r.bz - r.az) * u, r.ay + (r.by - r.ay) * u
		local dy = by - r.ay
		local pitch = math.atan2(dy, len)
		local L = math.sqrt(len * len + dy * dy)
		local mid = frameAt((r.ax + bx) / 2, (r.ay + by) / 2, (r.az + bz) / 2, r.yaw, pitch)
		P(B, m, "Frame", mid, 0, 1.6, 0, L, 1.0, w + 1.2, STEEL)
		P(B, m, "Surface", mid, 0, 2.2, 0, L, 0.3, w, surf)
		for _, s in { -1, 1 } do
			P(B, m, "Rail", mid, 0, 2.65, s * (w / 2 + 0.35), L, 0.6, 0.5, rail)
			-- a skirt under the rail hides the frame's flat side
			P(B, m, "Skirt", mid, 0, 1.25, s * (w / 2 + 0.62), L, 0.35, 0.1, STEEL_D, nil, ghost())
		end
		-- legs: short feet on the floor, tall posts under raised runs
		local nl = math.max(1, math.floor(L / 8))
		for i = 0, nl do
			local t = (i + 0.5) / (nl + 1)
			local lift = r.ay + dy * t
			local lx, lz = r.ax + (bx - r.ax) * t, r.az + (bz - r.az) * t
			local foot = frameAt(lx, 0, lz, r.yaw)
			local hgt = lift + 1.1
			for _, s in { -1, 1 } do
				P(B, m, "Leg", foot, 0, hgt / 2, s * (w / 2 - 0.2), 0.8, hgt, 0.8, STEEL)
			end
			if lift > 1 then
				P(B, m, "LegBrace", foot, 0, hgt * 0.45, 0, 0.5, 0.5, w - 0.4, STEEL_L)
				ycyl(B, m, "LegFoot", foot, 0, 0.15, -(w / 2 - 0.2), 1.4, 0.3, STEEL_D)
				ycyl(B, m, "LegFoot", foot, 0, 0.15, w / 2 - 0.2, 1.4, 0.3, STEEL_D)
			end
		end
		-- the start and the end of the line get a big roller
		if j == 1 then
			zcyl(B, m, "EndRoller", frameAt(r.ax, r.ay, r.az, r.yaw), 0, 1.95, 0, 1.6, w + 0.8, STEEL_L)
		end
		if isLast then
			zcyl(B, m, "EndRoller", frameAt(bx, by, bz, r.yaw), 0, 1.95, 0, 1.6, w + 0.8, STEEL_L)
		end
		-- a turntable where this run meets the next (it spins)
		if not isLast then
			local c = tcf * CF.new(r.bx, r.by, r.bz)
			ycyl(B, m, "CornerFrame", c, 0, 1.6, 0, w + 1.6, 1.0, STEEL)
			local tt = ycyl(B, m, "Turntable", c, 0, 2.23, 0, w + 0.3, 0.32, surf)
			mark(tt, { Spin = 1.2 })
			ycyl(B, m, "TurntableHub", c, 0, 2.4, 0, 1.4, 0.1, accent, ghost())
			local bar = P(B, m, "TurntableBar", c, 0, 2.41, 0, 0.06, w * 0.85, 0.5, accent, nil, ghost({ rot = B.CF.Angles(0, 0, math.rad(90)) }))
			mark(bar, { Spin = 1.2 })
			ycyl(B, m, "CornerRim", c, 0, 2.5, 0, w + 1.7, 0.4, rail, ghost())
		end
	end
	-- chevrons ride the belt (show the direction; more of them on faster tiers)
	local gap = ({ 8, 6.5, 5 })[tier]
	local d = 2
	while d < line.beltEnd - 1 do
		local cfAt
		for _, r in line.runs do
			if d <= r.s0 + r.len then
				local u = (d - r.s0) / r.len
				local lift = r.ay + (r.by - r.ay) * u
				local pitch = math.atan2(r.by - r.ay, r.len)
				cfAt = frameAt(r.ax + (r.bx - r.ax) * u, lift, r.az + (r.bz - r.az) * u, r.yaw, pitch)
				break
			end
		end
		if cfAt then
			local c = P(B, m, "Chevron", cfAt, 0, BELT_TOP + 0.04, 0, 0.7, 0.06, w * 0.55, accent, "Neon", ghost())
			mark(c, { S = d })
		end
		d += gap
	end
	return m
end

------------------------------------------------------------------ upgraders
-- An upgrader over the belt at `at` (+X along the belt, y = the floor under it, `lift` = the
-- belt's lift there). tier 1 = steam bath (a round hood with vents), 2 = sprinkler gantry (a
-- tank and a spinning sprinkler head), 3 = glaze portal (a ring with a glowing inner ring).
function Line.upgrader(B, parent, at, tier, accent, sc, width, lift)
	local m = B.model(parent, "Upgrader")
	root(B, m, at)
	local s = math.min(sc, 1.9)
	local half = width / 2 + 1.5
	local top = lift + BELT_TOP
	local h = (4.4 + tier * 0.7) * s
	local post = 1.3 * s
	local x = 0
	if tier == 1 then
		-- two round posts, a half-round hood (a tunnel) over the belt, three steam vents
		-- the hood's centre: high enough that the biggest squishy passes under its rim
		local hy = math.max(h - 0.6, (width - 1.6) * 0.8 + half + 0.4)
		for _, z in { -half, half } do
			ycyl(B, m, "Post", at, x, (top + hy) / 2, z, post, top + hy, STEEL)
			ycyl(B, m, "PostCap", at, x, top + hy + 0.1, z, post + 0.6, 0.6, accent)
		end
		xcyl(B, m, "Hood", at, x, top + hy, 0, half * 2, 3.2 * s, STEEL_L)
		P(B, m, "HoodBand", at, x, top + hy, 0, 0.7 * s, half * 2 + 0.3, half * 2 + 0.3, accent, nil, { shape = "Cylinder" })
		for i = -1, 1 do
			ycyl(B, m, "Vent", at, x, top + hy + half * 0.85, i * half * 0.5, 0.9 * s, 1.8 * s, CREAM)
			ycyl(B, m, "VentCap", at, x, top + hy + half * 0.85 + 0.9 * s, i * half * 0.5, 1.3 * s, 0.35, accent, ghost())
		end
		h = hy
	elseif tier == 2 then
		-- a gantry: square posts, a beam, a round tank on top, a spinning sprinkler head under it
		for _, z in { -half, half } do
			P(B, m, "Post", at, x, (top + h) / 2, z, post, top + h, post, STEEL)
			P(B, m, "PostFoot", at, x, 0.3, z, post + 0.8, 0.6, post + 0.8, STEEL_D)
			bolt(B, m, at, x - post / 2 - 0.1, top + h * 0.5, z, 0.5 * s, "x")
		end
		P(B, m, "Beam", at, x, top + h + 0.4, 0, post + 0.6, 1.1, half * 2 + post, accent)
		ycyl(B, m, "Tank", at, x, top + h + 0.9 + 1.4 * s, 0, 2.8 * s, 2.8 * s, STEEL_L)
		ycyl(B, m, "TankBand", at, x, top + h + 0.9 + 1.4 * s, 0, 3.0 * s, 0.5, accent, ghost())
		ball(B, m, "TankTop", at, x, top + h + 0.9 + 2.8 * s, 0, 2.6 * s, STEEL_L, ghost())
		ycyl(B, m, "Pipe", at, x, top + h - 0.6, 0, 0.6, 1.4, STEEL)
		local head = ycyl(B, m, "Sprinkler", at, x, top + h - 1.4, 0, 1.0, 0.6, accent, ghost())
		head.Name = "Sprinkler"
		local arms = P(B, m, "SprinklerArms", at, x, top + h - 1.4, 0, 0.35, 0.3, half * 1.4, accent, nil, ghost({ rot = B.CF.Angles(0, 0, math.rad(90)) }))
		-- (arms lie flat; Spin turns them about their own X, which points up)
		mark(arms, { Spin = 5 })
		for _, z in { -half * 0.7, half * 0.7 } do
			P(B, m, "Nozzle", at, x, top + h - 1.75, z, 0.5, 0.4, 0.5, INK, nil, ghost())
		end
	else
		-- a portal: a thick ring standing over the belt with a glowing inner ring, on a plinth
		local r = half + 0.6
		local cy = top + r * 0.55
		ringYZ(B, m, "Ring", at, x, cy, 0, r, 1.3 * s, 1.6 * s, accent, 18, -0.62, math.pi + 0.62)
		ringYZ(B, m, "RingGlow", at, x, cy, 0, r - 0.9 * s, 0.35, 0.5, LEMON, 18, -0.55, math.pi + 0.55, ghost({ mat = "Neon" }))
		for _, z in { -1, 1 } do
			local zf = z * (r * math.cos(-0.62) + 0.2)
			P(B, m, "Plinth", at, x, (cy + r * math.sin(-0.62)) / 2 + 0.2, zf, 2.2 * s, cy + r * math.sin(-0.62) + 0.4, 2.2 * s, STEEL)
		end
		ball(B, m, "Gem", at, x, cy + r + 0.8 * s, 0, 1.6 * s, LEMON, ghost({ mat = "Neon" }))
		P(B, m, "GemSet", at, x, cy + r + 0.1, 0, 1.4 * s, 0.6, 1.4 * s, STEEL_L, nil, ghost())
	end
	-- the multiplier plaque, on the side facing the street
	local plaque = P(B, m, "Plaque", at, x, top + h * 0.55, -(half + post / 2 + 0.2), 2.2, 1.1, 0.12, WHITE, nil, ghost({ rot = B.CF.Angles(0, math.pi, 0) }))
	B.surface(plaque, "Back", {
		name = "Mult",
		ppu = 50,
		labels = { { name = "Text", text = "x" .. ({ "1.5", "2", "3" })[tier], font = "FredokaOne", color = INK, wrap = true } },
	})
	local glow = P(B, m, "PassGlow", at, x, top + 0.9, 0, 1.2, 1.2, width, LEMON, "Neon", ghost({ t = 1 }))
	glow:SetAttribute("PassGlow", true)
	return m
end

------------------------------------------------------------------ squeezers
-- Each stage has its own squeezer family (DESIGN "The 8 stages"), five tiers each, bigger and
-- busier per tier. `at` = the plate's centre on the floor, +X = the way the squishy arrives.
-- Common base: a footing, an accent trim and the plate (top at PLATE_TOP).

local function base(B, m, at, b, accent)
	P(B, m, "Base", at, 0, 0.6, 0, b + 2, 1.2, b + 2, STEEL)
	P(B, m, "BaseTrim", at, 0, 1.3, 0, b + 2.3, 0.3, b + 2.3, accent)
	ycyl(B, m, "Plate", at, 0, 1.9, 0, b - 0.4, 0.8, STEEL_L)
	ycyl(B, m, "PlateRing", at, 0, 2.0, 0, b - 0.1, 0.5, STEEL_D, ghost())
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			bolt(B, m, at, sx * (b / 2 + 0.4), 1.25, sz * (b / 2 + 0.4), 0.7, "y")
		end
	end
	local slam = P(B, m, "SlamPoint", at, 0, PLATE_TOP + 0.1, 0, 1, 1, 1, WHITE, nil, ghost({ t = 1 }))
	slam.Name = "SlamPoint"
end

-- extras every family grows into: side gears (t2+), a tank (t3+), chimneys (t4+), a crown (t5)
local function extras(B, m, at, tier, b, h, accent, opts)
	opts = opts or {}
	if tier >= 2 and not opts.noGears then
		for _, sz in { -1, 1 } do
			local g = zcyl(B, m, "Gear", at, -b / 2 + 0.6, h * 0.45, sz * (b / 2 + 1.2), 2.6 + tier * 0.35, 0.7, accent)
			mark(g, { Spin = sz * 1.6 })
			local gd = 2.6 + tier * 0.35
			for _, turn in { 0, math.pi / 2 } do
				-- a spoke bar through the gear (its X along the gear's axis): it shows the turning
				local bar = P(B, m, "GearSpoke", at, -b / 2 + 0.6, h * 0.45, sz * (b / 2 + 1.2), 0.9, gd + 0.5, 0.7, accent, nil, ghost({ rot = B.CF.Angles(0, math.rad(90), 0) * B.CF.Angles(turn, 0, 0) }))
				mark(bar, { Spin = sz * 1.6 })
			end
			zcyl(B, m, "GearHub", at, -b / 2 + 0.6, h * 0.45, sz * (b / 2 + 1.45), 1, 0.4, STEEL_L, ghost())
		end
	end
	if tier >= 3 then
		local tx = b / 2 + 2.6
		ycyl(B, m, "Tank", at, tx, h * 0.32 + 0.6, -b / 4, 3, h * 0.64, STEEL_L)
		ycyl(B, m, "TankBand", at, tx, h * 0.5, -b / 4, 3.2, 0.5, accent, ghost())
		ball(B, m, "TankTop", at, tx, h * 0.64 + 0.6, -b / 4, 3, STEEL_L, ghost())
		P(B, m, "TankPipe", at, tx - 1.6, h * 0.4, -b / 4, 2.2, 0.6, 0.6, STEEL, nil, ghost())
	end
	if tier >= 4 then
		for _, sz in { -1, 1 } do
			ycyl(B, m, "Chimney", at, b / 2 + 2.6, h * 0.64 + 3.2, sz * b / 4 + b / 8, 1.2, 4, STEEL_D)
			ycyl(B, m, "ChimneyCap", at, b / 2 + 2.6, h * 0.64 + 5.3, sz * b / 4 + b / 8, 1.6, 0.4, accent, ghost())
		end
	end
	if tier >= 5 then
		local star = P(B, m, "Star", at, 0, (opts.top or h) + 2.2, 0, 1.8, 1.8, 1.8, LEMON, "Neon", ghost({ rot = B.CF.Angles(0, 0, math.rad(45)) }))
		mark(star, { Spin = 1.5 })
	end
end

local FAMILY = {}

-- 1 Dumpling: a steam press. Round columns, a crown, a piston with a bamboo steamer basket head.
FAMILY[1] = function(B, m, at, tier, b, h, accent, size)
	local col = 1.3 + tier * 0.15
	for _, sz in { -1, 1 } do
		ycyl(B, m, "Column", at, 0, h / 2 + 1.2, sz * (b / 2 + 0.3), col, h, STEEL)
		ycyl(B, m, "ColumnRing", at, 0, 2.2, sz * (b / 2 + 0.3), col + 0.5, 0.6, accent, ghost())
		ycyl(B, m, "ColumnRing", at, 0, h + 0.6, sz * (b / 2 + 0.3), col + 0.5, 0.6, accent, ghost())
	end
	P(B, m, "Crown", at, 0, h + 1.8, 0, col + 1.4, 1.8, b + col * 2 + 1, accent)
	ycyl(B, m, "CrownDrum", at, 0, h + 2.4, 0, 3, 1.4, STEEL_L)
	local headH = 1.6 + tier * 0.2
	local rest = PLATE_TOP + size * 0.75 + 2.6
	local hd = b - 1.2
	for _, p in {
		ycyl(B, m, "Piston", at, 0, (rest + headH + h + 1.2) / 2, 0, 1.1 + tier * 0.2, h + 1.2 - rest - headH + 0.4, STEEL_L),
		ycyl(B, m, "Basket", at, 0, rest + headH / 2, 0, hd, headH, WOOD, { mat = "WoodPlanks" }),
		ycyl(B, m, "BasketBand", at, 0, rest + headH * 0.3, 0, hd + 0.3, 0.4, accent),
		ycyl(B, m, "BasketBand", at, 0, rest + headH * 0.8, 0, hd + 0.3, 0.4, accent),
		ycyl(B, m, "BasketLid", at, 0, rest + headH + 0.25, 0, hd * 0.8, 0.5, WOOD_D),
	} do
		mark(p, { Move = true })
	end
	m:SetAttribute("Motion", "press")
	m:SetAttribute("Travel", rest - PLATE_TOP - 0.25)
	return h + 3
end

-- 2 Butter: a waffle iron. A griddle base and a heavy gridded lid on a hinge behind; the lid
-- slams shut on the butter.
FAMILY[2] = function(B, m, at, tier, b, h, accent, size)
	local lidT = 1.2 + tier * 0.15
	local hingeX, hingeY = b / 2 + 0.4, PLATE_TOP + size * 0.6 + lidT / 2
	-- hinge block and the frame behind it
	P(B, m, "HingeBlock", at, hingeX + 0.6, hingeY / 2 + 0.6, 0, 1.6, hingeY + 0.4, b * 0.6, STEEL)
	zcyl(B, m, "HingeBarrel", at, hingeX, hingeY, 0, 1.2, b * 0.75, STEEL_L)
	local pivot = P(B, m, "Pivot", at, hingeX, hingeY, 0, 0.5, 0.5, 0.5, WHITE, nil, ghost({ t = 1 }))
	pivot.Name = "Pivot"
	-- the lid, built closed, then opened up by turning about the hinge
	local L = b + 0.4
	local cx = hingeX - L / 2
	local lid = {
		P(B, m, "Lid", at, cx, hingeY, 0, L, lidT, b, accent),
		P(B, m, "LidGrid", at, cx, hingeY - lidT / 2 - 0.05, 0, L - 0.8, 0.15, b - 0.8, "#C9902E"),
		P(B, m, "LidTop", at, cx, hingeY + lidT / 2 + 0.2, 0, L * 0.7, 0.4, b * 0.7, STEEL_L),
		zcyl(B, m, "Handle", at, cx - L / 2 - 0.9, hingeY + 0.3, 0, 0.8, b * 0.5, INK),
		P(B, m, "HandleArm", at, cx - L / 2 - 0.4, hingeY + 0.3, -b * 0.25, 1.2, 0.5, 0.5, STEEL_L),
		P(B, m, "HandleArm", at, cx - L / 2 - 0.4, hingeY + 0.3, b * 0.25, 1.2, 0.5, 0.5, STEEL_L),
	}
	for i = 1, 2 + tier // 2 do
		table.insert(lid, P(B, m, "LidRib", at, cx - L / 2 + L * i / (3 + tier // 2), hingeY + lidT / 2 + 0.05, 0, 0.35, 0.3, b - 0.4, STEEL_D, nil, ghost()))
	end
	local open = math.rad(68)
	local pcf = pivot.CFrame
	for _, p in lid do
		p.CFrame = pcf * B.CF.Angles(0, 0, -open) * pcf:Inverse() * p.CFrame
		mark(p, { Move = true })
	end
	-- the griddle grid on the plate
	P(B, m, "Griddle", at, 0, PLATE_TOP + 0.08, 0, b - 1, 0.16, b - 1, "#C9902E", nil, ghost())
	-- a tall back panel with a dial (grows per tier)
	local ph = h * 0.75
	P(B, m, "BackPanel", at, hingeX + 1.8, ph / 2 + 1.2, 0, 1, ph, b, STEEL)
	local dial = xcyl(B, m, "Dial", at, hingeX + 1.2, ph * 0.7 + 1.2, 0, 2.2, 0.3, CREAM, ghost())
	_ = dial
	local needle = P(B, m, "Needle", at, hingeX + 1.0, ph * 0.7 + 1.2, 0, 0.12, 0.25, 1.6, INK, nil, ghost())
	mark(needle, { Spin = 0.8 })
	m:SetAttribute("Motion", "swing")
	m:SetAttribute("SwingAngle", 68)
	return ph + 1.2
end

-- 3 Boba: a plunger tower. A tall frame with a striped straw plunger and a round cup head; a
-- glass tank of pearls beside it.
FAMILY[3] = function(B, m, at, tier, b, h, accent, size)
	local post = 1.0 + tier * 0.12
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			P(B, m, "Post", at, sx * (b / 2 - 0.2), h / 2 + 1.2, sz * (b / 2 - 0.2), post, h, post, STEEL)
		end
	end
	P(B, m, "Top", at, 0, h + 1.5, 0, b + 0.8, 1, b + 0.8, accent)
	ycyl(B, m, "TopDome", at, 0, h + 2.4, 0, b * 0.6, 0.9, STEEL_L)
	local rest = PLATE_TOP + size * 0.75 + 2.2
	local hd = b - 1.6
	local strawLen = h + 1.2 - rest
	local parts = {
		ycyl(B, m, "Cup", at, 0, rest + 0.7, 0, hd, 1.4, accent),
		ycyl(B, m, "CupRim", at, 0, rest + 1.5, 0, hd + 0.3, 0.3, WHITE),
		ycyl(B, m, "Straw", at, 0, rest + 1.4 + strawLen / 2, 0, 0.9 + tier * 0.12, strawLen, WHITE),
	}
	for j = 1, math.floor(strawLen / 1.6) do
		table.insert(parts, ycyl(B, m, "StrawStripe", at, 0, rest + 1.4 + j * 1.6 - 0.4, 0, 1.0 + tier * 0.12, 0.45, accent, ghost()))
	end
	for _, p in parts do
		mark(p, { Move = true })
	end
	-- the pearl tank: glass with pearls inside
	local tx = -(b / 2 + 2.2)
	ycyl(B, m, "PearlTank", at, tx, h * 0.3 + 1.2, b / 4, 3.2, h * 0.5, GLASS, { mat = "Glass", t = 0.45 })
	ycyl(B, m, "PearlTankCap", at, tx, h * 0.55 + 1.3, b / 4, 3.5, 0.5, accent, ghost())
	for j = 0, 5 do
		ball(B, m, "Pearl", at, tx + math.cos(j * 2.1) * 0.7, 1.9 + (j % 3) * 0.9, b / 4 + math.sin(j * 2.1) * 0.7, 1.1, "#6B4A3A", ghost())
	end
	m:SetAttribute("Motion", "press")
	m:SetAttribute("Travel", rest - PLATE_TOP - 0.2)
	m:SetAttribute("Cycle", 0.55)
	return h + 3
end

-- 4 Mochi: the mallet. A wooden A-frame beside the plate with a long-handled mallet on a pivot
-- that swings down onto the mochi (the classic mochitsuki pound).
FAMILY[4] = function(B, m, at, tier, b, h, accent, size)
	local headD = 2.6 + tier * 0.45 + size * 0.3
	local headL = headD * 1.5
	local reach = b / 2 + 3 -- the pivot stands this far to the side (+Z)
	local headY = PLATE_TOP + headD / 2 + 0.1
	local pivY = headY + reach * 0.55 + tier * 0.4
	-- A-frame posts
	for _, sx in { -1, 1 } do
		local foot = B.V3.new(sx * 2.4, 0, reach + 1.2)
		local topP = B.V3.new(sx * 0.9, pivY, reach)
		local a = (at * B.CF.new(foot)).Position
		local c = (at * B.CF.new(topP)).Position
		B.beam(m, "FramePost", a, c, 1.1, 1.1, WOOD_D, "Wood")
	end
	P(B, m, "FrameFoot", at, 0, 0.4, reach + 1.2, 6.4, 0.8, 2.2, STEEL)
	zcyl(B, m, "Axle", at, 0, pivY, reach, 0.9, 0.1 + 3.2, STEEL_L, { rot = B.CF.Angles(0, math.rad(90), 0) })
	local pivot = P(B, m, "Pivot", at, 0, pivY, reach, 0.5, 0.5, 0.5, WHITE, nil, ghost({ t = 1, rot = B.CF.Angles(0, math.rad(90), 0) }))
	pivot.Name = "Pivot"
	-- the mallet at the moment it hits: a handle from the pivot to the head over the plate
	local a = (at * B.CF.new(0, pivY, reach)).Position
	local c = (at * B.CF.new(0, headY, 0)).Position
	local parts = {
		B.beam(m, "Handle", a, c + (c - a).Unit * (headD * 0.1), 0.7 + tier * 0.08, 0.7 + tier * 0.08, WOOD, "Wood"),
		xcyl(B, m, "MalletHead", at, 0, headY, 0, headD, headL, CREAM, { mat = "Wood" }),
		xcyl(B, m, "MalletBand", at, -headL * 0.3, headY, 0, headD + 0.2, 0.4, accent),
		xcyl(B, m, "MalletBand", at, headL * 0.3, headY, 0, headD + 0.2, 0.4, accent),
	}
	if tier >= 5 then
		table.insert(parts, xcyl(B, m, "MalletCap", at, -headL / 2 - 0.1, headY, 0, headD * 0.8, 0.3, LEMON, { mat = "Neon" }))
		table.insert(parts, xcyl(B, m, "MalletCap", at, headL / 2 + 0.1, headY, 0, headD * 0.8, 0.3, LEMON, { mat = "Neon" }))
	end
	for _, p in parts do
		mark(p, { Move = true })
	end
	-- raise it to rest (whichever way lifts the head)
	local ang = math.rad(62)
	local pcf = pivot.CFrame
	local function lift(sign)
		return (pcf * B.CF.Angles(0, 0, sign * ang) * pcf:Inverse() * parts[2].CFrame).Position.Y
	end
	local sign = if lift(1) > lift(-1) then 1 else -1
	for _, p in parts do
		p.CFrame = pcf * B.CF.Angles(0, 0, sign * ang) * pcf:Inverse() * p.CFrame
	end
	m:SetAttribute("Motion", "swing")
	m:SetAttribute("SwingAngle", -sign * 62)
	m:SetAttribute("Cycle", 0.85)
	-- a mortar (usu) round the plate, and lanterns from tier 3
	ycyl(B, m, "Mortar", at, 0, 1.5, 0, b + 0.6, 1.4, WOOD_D, { mat = "Wood" })
	if tier >= 3 then
		for _, sx in { -1, 1 } do
			ball(B, m, "Lantern", at, sx * 2.6, pivY - 1.5, reach + 0.3, 1.4, accent, ghost({ mat = "Neon" }))
		end
	end
	if tier >= 4 then
		P(B, m, "Roof", at, 0, pivY + 1.6, reach, 7, 0.6, 4, accent, nil, ghost())
	end
	return pivY + 1
end

-- 5 Gummy: a roller press. Two arms hold a fat roller drum that rolls down onto the gummy (it
-- spins as it works); a mould hopper behind.
FAMILY[5] = function(B, m, at, tier, b, h, accent, size)
	local d = 2.4 + size * 0.45 + tier * 0.3
	local rest = PLATE_TOP + size * 0.75 + d / 2 + 1.6
	for _, sz in { -1, 1 } do
		P(B, m, "Tower", at, 0, h / 2 + 1.2, sz * (b / 2 + 0.6), 2.2, h, 1.6, STEEL)
		P(B, m, "TowerSlot", at, -1.15, h / 2 + 1.2, sz * (b / 2 + 0.6), 0.2, h - 2, 0.8, STEEL_D, nil, ghost())
	end
	P(B, m, "Beam", at, 0, h + 1.8, 0, 2.6, 1.4, b + 3.4, accent)
	local parts = {
		zcyl(B, m, "Axle", at, 0, rest, 0, 0.9, b + 1.8, STEEL_L),
		P(B, m, "Hanger", at, 0, (rest + h + 1.2) / 2, -(b / 2 + 0.1), 0.8, h + 1.2 - rest, 0.6, STEEL_L),
		P(B, m, "Hanger", at, 0, (rest + h + 1.2) / 2, b / 2 + 0.1, 0.8, h + 1.2 - rest, 0.6, STEEL_L),
	}
	local drum = zcyl(B, m, "Roller", at, 0, rest, 0, d, b - 1, accent)
	table.insert(parts, drum)
	-- stripes across the drum (slabs through it) show it rolling
	for _, turn in { 0, math.pi / 2 } do
		local st = P(B, m, "RollerStripe", at, 0, rest, 0, b - 1.1, d + 0.12, 0.5, WHITE, nil, ghost({ rot = B.CF.Angles(0, math.rad(90), 0) * B.CF.Angles(turn, 0, 0) }))
		mark(st, { Spin = 3 })
		table.insert(parts, st)
	end
	for _, z in { -(b / 2 - 0.9), b / 2 - 0.9 } do
		local rim = zcyl(B, m, "RollerRim", at, 0, rest, z, d + 0.3, 0.5, WHITE)
		table.insert(parts, rim)
	end
	for _, p in parts do
		mark(p, { Move = true })
	end
	m:SetAttribute("Motion", "press")
	m:SetAttribute("Travel", rest - d / 2 - PLATE_TOP - 0.25)
	-- a mould tray hopper behind
	local hx = b / 2 + 2.4
	P(B, m, "Mould", at, hx, 2.2, 0, 3, 2.2, b * 0.8, "#FF9EC7")
	for j = -1, 1 do
		ball(B, m, "Gumdrop", at, hx, 3.6, j * b * 0.22, 1.2, ({ "#FF5C7A", "#7CF25A", "#3EC5FF" })[j + 2], ghost())
	end
	return h + 2.5
end

-- 6 Cloud: a wringer (a mangle). Two cast frames, a lower roller in the plate, a top roller that
-- clamps down, and a big crank wheel that spins.
FAMILY[6] = function(B, m, at, tier, b, h, accent, size)
	local d = 2 + size * 0.35 + tier * 0.25
	local rest = PLATE_TOP + size * 0.75 + d / 2 + 1.4
	for _, sz in { -1, 1 } do
		local z = sz * (b / 2 + 0.5)
		P(B, m, "Frame", at, 0, h / 2 + 1.2, z, 3.2, h, 1.2, STEEL_L)
		P(B, m, "FrameFoot", at, 0, 1.5, z, 5, 0.8, 1.6, STEEL)
		P(B, m, "FrameCap", at, 0, h + 1.5, z, 3.6, 0.8, 1.6, accent)
		ball(B, m, "FrameKnob", at, 0, h + 2.3, z, 1.2, accent, ghost())
	end
	P(B, m, "TopBar", at, 0, h + 1.2, 0, 1.2, 1, b + 1, STEEL)
	-- the spring screw that presses the top roller
	ycyl(B, m, "Screw", at, 0, (rest + h + 1.2) / 2, 0, 0.8, h + 1.2 - rest, STEEL_D)
	local parts = {
		P(B, m, "Bearing", at, 0, rest, -(b / 2 - 0.2), 1.6, 1.6, 0.8, STEEL),
		P(B, m, "Bearing", at, 0, rest, b / 2 - 0.2, 1.6, 1.6, 0.8, STEEL),
	}
	local top = zcyl(B, m, "TopRoller", at, 0, rest, 0, d, b - 0.6, CREAM)
	table.insert(parts, top)
	for _, turn in { 0, math.pi / 2 } do
		local st = P(B, m, "RollerStripe", at, 0, rest, 0, b - 0.7, d + 0.12, 0.45, accent, nil, ghost({ rot = B.CF.Angles(0, math.rad(90), 0) * B.CF.Angles(turn, 0, 0) }))
		mark(st, { Spin = -2.5 })
		table.insert(parts, st)
	end
	for _, p in parts do
		mark(p, { Move = true })
	end
	m:SetAttribute("Motion", "press")
	m:SetAttribute("Travel", rest - d / 2 - PLATE_TOP - 0.3)
	-- the crank wheel on the outside, spokes and a handle; it spins
	local wz = -(b / 2 + 1.6)
	local wd = 3.5 + tier * 0.5
	local wheel = zcyl(B, m, "CrankWheel", at, 0, h * 0.62, wz, wd, 0.5, accent)
	mark(wheel, { Spin = 1.4 })
	local spokes = P(B, m, "Spokes", at, 0, h * 0.62, wz - 0.1, wd * 0.95, 0.4, 0.4, STEEL_L, nil, ghost({ rot = B.CF.Angles(0, math.rad(90), 0) }))
	mark(spokes, { Spin = 1.4 })
	zcyl(B, m, "CrankHub", at, 0, h * 0.62, wz - 0.4, 1.2, 0.5, STEEL, ghost())
	-- fluffy clouds puffing out the far side (decor)
	for j = 0, tier - 1 do
		ball(B, m, "Puff", at, b / 2 + 1.5 + j * 0.6, 2.4 + (j % 2) * 1.2, (j - 2) * 1.1, 1.8 + j * 0.2, WHITE, ghost())
	end
	return h + 3
end

-- 7 Crystal: a jaw crusher. Two heavy faceted jaws slide in from the sides on rails under a gem
-- lit gantry.
FAMILY[7] = function(B, m, at, tier, b, h, accent, size)
	local jawH = size * 0.8 + 1.2 + tier * 0.3
	local travel = b / 2 - size * 0.45
	for _, sz in { -1, 1 } do
		-- the rails and the ram housing outside each side
		P(B, m, "Rail", at, -b / 3, PLATE_TOP + 0.2, sz * (b / 2 + 1.5), 0.6, 0.4, b + 3, STEEL_D, nil, ghost({ rot = B.CF.new() }))
		P(B, m, "Rail", at, b / 3, PLATE_TOP + 0.2, sz * (b / 2 + 1.5), 0.6, 0.4, b + 3, STEEL_D, nil, ghost())
		P(B, m, "RamHouse", at, 0, jawH / 2 + 1.4, sz * (b / 2 + travel + 2.4), b * 0.7, jawH + 1, 2.4, STEEL)
		local jaws = {
			P(B, m, "Jaw", at, 0, PLATE_TOP + jawH / 2 + 0.1, sz * (b / 2 + travel - 0.6), b * 0.8, jawH, 2.2, accent),
			P(B, m, "JawFace", at, 0, PLATE_TOP + jawH / 2 + 0.1, sz * (b / 2 + travel - 1.8), b * 0.7, jawH * 0.8, 0.4, GLASS, "Glass", ghost({ t = 0.2 })),
			xcyl(B, m, "Ram", at, 0, PLATE_TOP + jawH / 2 + 0.1, sz * (b / 2 + travel + 0.8), 1.2, 1, STEEL_L, { rot = B.CF.Angles(0, math.rad(90), 0) }),
		}
		-- facets: a wedge on the jaw's top edge
		table.insert(jaws, B.wedge(m, "JawFacet", at * B.CF.new(0, PLATE_TOP + jawH + 0.6, sz * (b / 2 + travel - 0.6)) * B.CF.Angles(0, if sz > 0 then math.pi else 0, 0), B.V3.new(b * 0.8, 1, 2.2), accent, "SmoothPlastic"))
		for _, p in jaws do
			mark(p, { Move = true, JawDir = -sz })
		end
	end
	-- the gantry with gems
	local gh = math.max(h * 0.8, jawH + 4)
	for _, sx in { -1, 1 } do
		P(B, m, "GantryPost", at, sx * (b / 2 + 0.6), gh / 2 + 1.2, 0, 1, gh, 1, STEEL)
	end
	P(B, m, "Gantry", at, 0, gh + 1.6, 0, b + 2.6, 1, 1.6, accent)
	for j = 1, tier do
		local gem = P(B, m, "Gem", at, (j - (tier + 1) / 2) * 1.6, gh + 2.8, 0, 1, 1.4, 1, ({ "#B57CFF", "#4A8CFF", "#3ED68A", "#FFC93F", "#FF4FA3" })[j], "Neon", ghost({ rot = B.CF.Angles(0, math.rad(45), 0) }))
		mark(gem, { Spin = 1 })
	end
	m:SetAttribute("Motion", "jaw")
	m:SetAttribute("Travel", travel)
	m:SetAttribute("Cycle", 0.75)
	return gh + 3
end

-- 8 Galaxy: the black hole press. A ring frame standing over the plate, a heavy round press
-- head, a dark swirling core and planets orbiting it.
FAMILY[8] = function(B, m, at, tier, b, h, accent, size)
	local r = b / 2 + 1.6
	local cy = PLATE_TOP + r * 0.95
	ringYZ(B, m, "Ring", at, 0, cy, 0, r, 1.6, 2.4, accent, 20, -0.4, math.pi + 0.4)
	ringYZ(B, m, "RingGlow", at, -1.25, cy, 0, r - 0.4, 0.4, 0.3, "#9B5CFF", 20, -0.35, math.pi + 0.35, ghost({ mat = "Neon" }))
	for _, sz in { -1, 1 } do
		P(B, m, "Leg", at, 0, (cy + r * math.sin(-0.4)) / 2 + 0.4, sz * (r * math.cos(-0.4)), 3, cy + r * math.sin(-0.4), 3, STEEL)
	end
	local rest = PLATE_TOP + size * 0.75 + 2
	local hd = b - 1.4
	local headH = 1.8 + tier * 0.25
	local parts = {
		ycyl(B, m, "Head", at, 0, rest + headH / 2, 0, hd, headH, "#2E2468"),
		ycyl(B, m, "HeadRim", at, 0, rest + 0.3, 0, hd + 0.4, 0.5, accent, { mat = "Neon" }),
		ycyl(B, m, "Rod", at, 0, (rest + headH + cy + r) / 2, 0, 1.2 + tier * 0.15, cy + r - rest - headH, STEEL_L),
	}
	for _, p in parts do
		mark(p, { Move = true })
	end
	m:SetAttribute("Motion", "press")
	m:SetAttribute("Travel", rest - PLATE_TOP - 0.25)
	m:SetAttribute("Cycle", 0.9)
	-- the black hole core on top, planets orbiting it
	local core = cy + r + 2.4
	ball(B, m, "Core", at, 0, core, 0, 3 + tier * 0.4, "#120A2E", ghost())
	local disc = ycyl(B, m, "Disc", at, 0, core, 0, 5.6 + tier * 0.6, 0.25, "#FF8A3D", ghost({ mat = "Neon", t = 0.3 }))
	_ = disc
	for j = 1, math.min(tier + 1, 5) do
		local a = j * 2 * math.pi / math.min(tier + 1, 5)
		local rr = 3.6 + tier * 0.5
		local planet = ball(B, m, "Planet", at, math.cos(a) * rr, core + (j % 2) * 0.6 - 0.3, math.sin(a) * rr, 0.9 + (j % 3) * 0.3, ({ "#3EC5FF", "#FF4FA3", "#FFD23F", "#7CF25A", "#FF8A3D" })[j], ghost({ mat = "Neon" }))
		mark(planet, { Orbit = 0.9 + j * 0.15 })
	end
	return core + 2
end

-- the squeezer for stage k, tier 1..5 at `at` (plate centre, +X = the way the squishy arrives)
function Line.squeezer(B, parent, at, k, tier, accent, sc, size, b)
	local m = B.model(parent, "Squeezer")
	root(B, m, at)
	local s = sc * (1 + (tier - 1) * 0.14)
	local h = 8 * s
	base(B, m, at, b, accent)
	local top = FAMILY[k](B, m, at, tier, b, h, accent, size)
	extras(B, m, at, tier, b, h, accent, { top = top, noGears = k == 4 or k == 6 })
	m:SetAttribute("Family", k)
	return m
end

return Line

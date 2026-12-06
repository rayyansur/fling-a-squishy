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

local STEEL, STEEL_L, STEEL_D, INK, WHITE, CREAM = "#8A8C90", "#D2D4D8", "#616368", "#2B1B4A", "#FFFFFF", "#FFF1DA"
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

------------------------------------------------------------------ art
-- Blender pieces (art/models): the plots script hands over its Assets placer once.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local SPEC = serde.decode("json", fs.readFile("art/specs/squeezers.json"))
local Assets = nil
function Line.setAssets(a)
	Assets = a
end

-- machine steel, greyed: the place's ColorCorrection (+0.25 saturation) turned the DESIGN slate
-- steel (#5E6F94) royal blue, so machines read "blue and pink, not steel" (critics R61, R68, R72)
local MACHINE_STEEL = { Steel = "#8A8C90", SteelLight = "#D2D4D8", SteelDark = "#616368" }

-- place a model; paint every mesh whose name starts with "Accent" the stage colour
local function art(m, name, cf, scale, accent, attrs)
	local a = Assets:place(m, name, cf, { scale = scale, collide = true })
	for _, p in a:GetDescendants() do
		if p:IsA("BasePart") then
			if accent and string.sub(p.Name, 1, 6) == "Accent" then
				p.Color = Assets.B.hex(accent)
			elseif MACHINE_STEEL[p.Name] then
				p.Color = Assets.B.hex(MACHINE_STEEL[p.Name])
			end
			if attrs then
				mark(p, attrs)
			end
		end
	end
	return a
end
Line.art = art

-- place a model with Assets:place options (scale, collide, colors) and nothing else
function Line.place(m, name, cf, opts)
	return Assets:place(m, name, cf, opts)
end

-- the top of a model as authored (studs above its origin)
local function artTop(name)
	local man = Assets.manifest[name]
	if not man then
		return 0
	end
	return man.size[2] + (if man.base then man.base[2] else 0)
end

------------------------------------------------------------------ belt
-- The belt along stage k's route (Map.line). `tcf` = the yard's CFrame. Each straight run is a
-- framed belt with round bumper rails; corners are flat squares with an L of rail; raised runs
-- stand on round legs; chevrons ride the belt (clients move them).
function Line.belt(B, parent, tcf, line, tier, accent)
	local CF = B.CF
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
		-- a slim frame with round sides (no flat slab edges). At a corner the inside rail stops
		-- where the other run's belt begins and the outside rail runs on to the corner, so two runs
		-- meet in a clean square with an L of rail round the outside (Rayyan, round 89: the round
		-- turntables on the turns looked messy)
		P(B, m, "Frame", mid, 0, 1.6, 0, L, 1.0, w + 0.2, STEEL)
		local prev, nxt = line.runs[j - 1], if isLast then nil else line.runs[j + 1]
		local function turnSign(a: number, b: number): number
			local x = math.sin(b - a)
			return if x > 0.01 then 1 elseif x < -0.01 then -1 else 0
		end
		local sEnd = if nxt then turnSign(r.yaw, nxt.yaw) else 0
		local sStart = if prev then -turnSign(r.yaw, prev.yaw) else 0
		for _, s in { -1, 1 } do
			local a0, a1 = 0, L
			if sStart ~= 0 then
				a0 += if s == sStart then w / 2 + 0.35 else -(w / 2 + 0.35)
			end
			if sEnd ~= 0 then
				a1 += if s == sEnd then -(w / 2 + 0.35) else w / 2 + 0.35
			end
			local len = math.max(0.2, a1 - a0)
			local cx = (a0 + a1) / 2 - L / 2
			xcyl(B, m, "FrameSide", mid, cx, 1.6, s * (w / 2 + 0.1), 1.0, len, STEEL)
			xcyl(B, m, "Rail", mid, cx, 2.6, s * (w / 2 + 0.35), 0.62, len, rail)
		end
		P(B, m, "Surface", mid, 0, 2.2, 0, L, 0.3, w, surf)
		-- legs: round feet on the floor, tall round posts under raised runs
		local nl = math.max(1, math.floor(L / 8))
		for i = 0, nl do
			local t = (i + 0.5) / (nl + 1)
			local lift = r.ay + dy * t
			local lx, lz = r.ax + (bx - r.ax) * t, r.az + (bz - r.az) * t
			local foot = frameAt(lx, 0, lz, r.yaw)
			local hgt = lift + 1.1
			for _, s in { -1, 1 } do
				ycyl(B, m, "Leg", foot, 0, hgt / 2, s * (w / 2 - 0.2), 0.8, hgt, STEEL)
				ycyl(B, m, "LegFoot", foot, 0, 0.15, s * (w / 2 - 0.2), 1.3, 0.3, STEEL_D, ghost())
			end
			if lift > 1 then
				zcyl(B, m, "LegBrace", foot, 0, hgt * 0.45, 0, 0.45, w - 0.4, STEEL_L)
			end
		end
		if j == 1 then
			zcyl(B, m, "EndRoller", frameAt(r.ax, r.ay, r.az, r.yaw), 0, 1.95, 0, 1.6, w + 0.8, STEEL_L)
		end
		if isLast then
			zcyl(B, m, "EndRoller", frameAt(bx, by, bz, r.yaw), 0, 1.95, 0, 1.6, w + 0.8, STEEL_L)
		end
		if not isLast then
			-- the corner: a square of belt (and frame) the two runs meet in
			local c = frameAt(r.bx, r.by, r.bz, r.yaw)
			P(B, m, "CornerFrame", c, 0, 1.6, 0, w + 0.2, 1.0, w + 0.2, STEEL)
			P(B, m, "CornerSurface", c, 0, 2.2, 0, w, 0.3, w, surf)
		end
	end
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
			-- a bold V (two arms) so the flow direction reads from across the yard
			for _, side in { -1, 1 } do
				local c = P(B, m, "Chevron", cfAt, 0, BELT_TOP + 0.04, 0, 0.55, 0.08, w * 0.42, LEMON, "Neon", ghost())
				mark(c, { S = d, Side = side })
			end
		end
		d += gap
	end
	return m
end

------------------------------------------------------------------ upgraders
-- An upgrader over the belt at `at` (+X along the belt, y = the floor under it, `lift` = the
-- belt's lift there). tier 1 = steam bath (a half-pipe hood with vents), 2 = sprinkler gantry
-- (a tank and spinning sprinkler arms), 3 = glaze portal (a ring with a glowing inner ring).
-- The Blender tops (art/models/_line.py) sit on round legs from the floor.
function Line.upgrader(B, parent, at, tier, accent, sc, width, lift)
	local m = B.model(parent, "Upgrader")
	root(B, m, at)
	local CF = B.CF
	local top = lift + BELT_TOP
	-- one uniform scale: the inside (6 wide) clears the belt, the legs (at +-3.9) stay close to it
	local s = math.clamp((width + 1.4) / 6, 0.9, (width / 2 + 2.4) / 3.9)
	art(m, ({ "up_hood", "up_gantry", "up_portal" })[tier], at * CF.new(0, top, 0), s, accent)
	-- round posts from the floor up into the legs (which reach 1 below the belt top)
	local legBottom = top - 1.0 * s
	for _, z in { -1, 1 } do
		local zz = z * 3.9 * s
		if legBottom > 0.1 then
			ycyl(B, m, "Post", at, 0, (legBottom + 0.3) / 2, zz, 0.95 * s, legBottom + 0.3, STEEL)
		end
		ycyl(B, m, "PostFoot", at, 0, 0.2, zz, 1.7 * s, 0.4, STEEL_D, ghost())
	end
	if tier == 2 then
		art(m, "up_sprinkler", at * CF.new(0, top + 4.55 * s, 0) * CF.Angles(0, 0, math.rad(90)), s * 0.95, accent, { Spin = 5 })
	end
	-- (no multiplier sign: the buy button says what it does)
	local glow = P(B, m, "PassGlow", at, 0, top + 0.9, 0, 1.2, 1.2, width, LEMON, "Neon", ghost({ t = 1 }))
	glow:SetAttribute("PassGlow", true)
	return m
end

------------------------------------------------------------------ squeezers
-- Each stage has its own squeezer family (DESIGN "The 8 stages"), five tiers each. The frame and
-- the moving head are Blender models made for tier 1 (art/models/_sqz.py); higher tiers place
-- them scaled by b_t / b_1 about the plate's top, so a strike always lands on the plate. Motion
-- numbers come from art/specs/squeezers.json. `at` = the plate's centre on the floor, +X = the
-- way the squishy arrives.

-- extras every family grows into: side gears (t2+), a tank (t3+), chimneys (t4+), a star (t5)
local function extras(B, m, at, tier, b, hh, top, accent, noGears, clearX)
	local CF = B.CF
	-- the tank and chimneys stand past the art's own parts on that side (`clearX`: the waffle
	-- iron's body, the gummy mould tray), never through them
	local tw = 1.68 * (hh * 0.64 + 1.2) / 6.6 -- the tank's half width (mx_tank is 3.36 wide at scale 1)
	local tx = math.max(b / 2 + 2.8, (clearX or 0) + tw + 0.4)
	if tier >= 2 and not noGears then
		local gd = 2.6 + tier * 0.35
		for _, sz in { -1, 1 } do
			art(m, "mx_gear", at * CF.new(-b / 2 + 0.6, hh * 0.45, sz * (b / 2 + 1.3)) * CF.Angles(0, math.rad(90), 0), gd / 2, accent, { Spin = sz * 1.6 })
			ycyl(B, m, "GearPost", at, -b / 2 + 0.6, hh * 0.225, sz * (b / 2 + 1.3), 0.5, hh * 0.45, STEEL_D)
		end
	end
	if tier >= 3 then
		art(m, "mx_tank", at * CF.new(tx, 0, -b / 4), (hh * 0.64 + 1.2) / 6.6, accent)
		local pipeLen = math.max(2.4, tx - tw - b / 2 + 0.3) -- from inside the plinth to the tank's side
		zcyl(B, m, "TankPipe", at, b / 2 + 0.2 + pipeLen / 2, hh * 0.4, -b / 4, 0.6, pipeLen, STEEL, ghost({ rot = CF.Angles(0, math.rad(90), 0) }))
	end
	if tier >= 4 then
		for _, sz in { -1, 1 } do
			local ht = hh * 0.64 + 5.4
			-- slim and light (critic, round 77: two thick dark-steel chimneys read as pillars that hid
			-- the slam from the yard)
			local ch = art(m, "mx_chimney", at * CF.new(tx, 0, sz * b / 4 + b / 8 + 1.2), { 0.8, ht / 5, 0.8 }, accent)
			for _, p in ch:GetDescendants() do
				if p:IsA("BasePart") and p.Name == "SteelDark" then
					p.Color = Assets.B.hex(MACHINE_STEEL.SteelLight)
				end
			end
		end
	end
	if tier >= 5 then
		art(m, "mx_star", at * CF.new(0, top + 1.6, 0) * CF.Angles(0, 0, math.rad(90)), 1.1, accent, { Spin = 1.5 })
	end
end

-- the squeezer for stage k, tier 1..5 at `at` (plate centre, +X = the way the squishy arrives)
function Line.squeezer(B, parent, at, k, tier, accent, sc, size, b)
	local CF, V3 = B.CF, B.V3
	local m = B.model(parent, "Squeezer")
	root(B, m, at)
	local sp = SPEC[tostring(k)]
	local f = b / sp.b
	local function T(x, y, z) -- a tier-1 point -> this tier
		return V3.new(x * f, PLATE_TOP + (y - PLATE_TOP) * f, z * f)
	end
	-- uploads come back mirrored across X (build/lib/Assets); turning the frame and head half way
	-- round undoes that for every family that is mirror-symmetric across Z, so the hinge, the tray
	-- and the dial sit where the spec's numbers say. The mallet (4) is symmetric across X instead.
	local lift = CF.new(0, PLATE_TOP * (1 - f), 0) * (if k == 4 then CF.new() else CF.Angles(0, math.pi, 0))
	art(m, "sqz_base", at, { b / 6, 1, b / 6 }, accent)
	art(m, "sqz" .. k .. "_frame", at * lift, f, accent)
	local head = art(m, "sqz" .. k .. "_head", at * lift, f, accent, { Move = true })
	local slam = P(B, m, "SlamPoint", at, 0, PLATE_TOP + 0.1, 0, 1, 1, 1, WHITE, nil, ghost({ t = 1 }))
	slam.Name = "SlamPoint"
	m:SetAttribute("Motion", sp.motion)
	if sp.cycle then
		m:SetAttribute("Cycle", sp.cycle)
	end
	local headParts = {}
	for _, p in head:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(headParts, p)
		end
	end
	if sp.motion == "press" then
		m:SetAttribute("Travel", (sp.bottom - PLATE_TOP) * f - (sp.off or 0.25))
	elseif sp.motion == "jaw" then
		m:SetAttribute("Travel", sp.travel * f)
		for _, p in headParts do
			-- each jaw slides towards the middle (its side of the plate, by where it sits)
			local rel = at:PointToObjectSpace(p.CFrame.Position)
			p:SetAttribute("JawDir", if rel.Z > 0 then -1 else 1)
		end
	else -- swing: build the Pivot (its Z axis is the hinge), then turn the head up to rest
		local pv = T(sp.pivot[1], sp.pivot[2], sp.pivot[3])
		local rot = if k == 4 then CF.Angles(0, math.rad(90), 0) else CF.new()
		local pivot = P(B, m, "Pivot", at, pv.X, pv.Y, pv.Z, 0.5, 0.5, 0.5, WHITE, nil, ghost({ t = 1, rot = rot }))
		pivot.Name = "Pivot"
		local pcf = pivot.CFrame
		local ang = math.rad(sp.angle)
		local sign = -1
		if k == 4 then
			-- whichever way lifts the mallet head
			local probe = headParts[1]
			for _, p in headParts do
				if p.CFrame.Position.Y < probe.CFrame.Position.Y then
					probe = p
				end
			end
			local function up(sg)
				return (pcf * CF.Angles(0, 0, sg * ang) * pcf:Inverse() * probe.CFrame).Position.Y
			end
			sign = if up(1) > up(-1) then 1 else -1
		end
		for _, p in headParts do
			p.CFrame = pcf * CF.Angles(0, 0, sign * ang) * pcf:Inverse() * p.CFrame
		end
		m:SetAttribute("SwingAngle", -sign * sp.angle)
	end
	-- family pieces that spin or glow (parts: the client turns them)
	local h1 = sp.h
	if k == 2 then
		local hx, ph = sp.b / 2 + 0.4, h1 * 0.75
		local np = T(hx + 1.12, ph * 0.7 + 1.2, 0)
		local needle = P(B, m, "Needle", at, np.X, np.Y, np.Z, 0.12, 0.25, 1.6 * f, INK, nil, ghost())
		mark(needle, { Spin = 0.8 })
	elseif k == 4 and tier >= 3 then
		local pv = T(sp.pivot[1], sp.pivot[2], sp.pivot[3])
		for _, sx in { -1, 1 } do
			ball(B, m, "Lantern", at, sx * 2.6 * f, pv.Y - 1.5, pv.Z + 0.3, 1.4, accent, ghost({ mat = "Neon" }))
		end
	elseif k == 5 or k == 6 then
		local c = T(0, sp.bottom + sp.roller / 2, 0)
		local d = sp.roller * f
		local inner = (sp.b - (if k == 5 then 1.1 else 0.7)) * f
		for _, turn in { 0, math.pi / 2 } do
			local st = P(B, m, "RollerStripe", at, c.X, c.Y, c.Z, inner, d + 0.12, 0.45, if k == 5 then WHITE else accent, nil, ghost({ rot = CF.Angles(0, math.rad(90), 0) * CF.Angles(turn, 0, 0) }))
			mark(st, { Spin = if k == 5 then 3 else -2.5, Move = true })
		end
		if k == 6 then
			local wp = T(0, h1 * 0.62, -(sp.b / 2 + 1.8))
			art(m, "mx_wheel", at * CF.new(wp) * CF.Angles(0, math.rad(90), 0), (3.5 + tier * 0.5) / 2, accent, { Spin = 1.4 })
			for j = 0, tier - 1 do
				local pp = T(sp.b / 2 + 1.5 + j * 0.6, 2.4 + (j % 2) * 1.2, (j - 2) * 1.1)
				ball(B, m, "Puff", at, pp.X, pp.Y, pp.Z, 1.8 + j * 0.2, WHITE, ghost())
			end
		end
	elseif k == 7 then
		local jawH = sp.size * 0.8 + 1.5
		local gh = math.max(h1 * 0.8, jawH + 4)
		for j = 1, tier do
			local gp = T((j - (tier + 1) / 2) * 1.6, gh + 3.4, 0)
			local gem = P(B, m, "Gem", at, gp.X, gp.Y, gp.Z, 1, 1.4, 1, ({ "#B57CFF", "#4A8CFF", "#3ED68A", "#FFC93F", "#FF4FA3" })[j], "Neon", ghost({ rot = CF.Angles(0, math.rad(45), 0) }))
			mark(gem, { Spin = 1 })
		end
	elseif k == 8 then
		local r = sp.b / 2 + 1.6
		local core = T(0, PLATE_TOP + r * 0.95 + r + 2.6, 0)
		for j = 1, math.min(tier + 1, 5) do
			local a = j * 2 * math.pi / math.min(tier + 1, 5)
			local rr = (3.6 + tier * 0.5) * f
			local planet = ball(B, m, "Planet", at, math.cos(a) * rr, core.Y + (j % 2) * 0.6 - 0.3, math.sin(a) * rr, 0.9 + (j % 3) * 0.3, ({ "#3EC5FF", "#FF4FA3", "#FFD23F", "#7CF25A", "#FF8A3D" })[j], ghost({ mat = "Neon" }))
			mark(planet, { Orbit = 0.9 + j * 0.15 })
		end
	end
	local top = PLATE_TOP + (artTop("sqz" .. k .. "_frame") - PLATE_TOP) * f
	-- how far the family's own art reaches on the tank's side (+X), tier-1 units x f
	local clearX = if k == 2 then (sp.b / 2 + 2.85) * f elseif k == 5 then (sp.b / 2 + 4.2) * f else nil
	extras(B, m, at, tier, b, h1 * f, top, accent, k == 4 or k == 6, clearX)
	-- later stages are grander: the stage's own lamps stand at the plinth's corners (two from
	-- stage 3, four from stage 6), taller each stage
	if k >= 3 then
		local corners = if k >= 6 then { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } else { { -1, -1 }, { 1, -1 } }
		local d = b / 2 + 2.6 -- clear of the side gears and the tank
		for _, c in corners do
			art(m, "d_lamp" .. k, at * CF.new(c[1] * d, 0, c[2] * d), 1 + k * 0.08, accent)
		end
	end
	m:SetAttribute("Family", k)
	return m
end

return Line

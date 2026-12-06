--!nocheck
-- 6 identical plots (DESIGN "Map") along the avenue: each a natural Terrain hill (written at
-- boot, Server/Terrain) with 8 factory yards cut in, joined by a winding road that is built one
-- stretch per unlocked stage, and a lookout on top. Machines are built once per stage as templates in
-- ServerStorage.Templates.Stage<k> (terrace origin at the world origin); the server clones what
-- each plot owns into place (`clone:PivotTo(terraceCFrame * template:GetPivot())`), plus one
-- generic buy button template.
local Shared = require("./lib/Shared")
local Machines = require("./lib/Machines")
local Line = require("./lib/Line")
local Config = Shared("Config")
local FM = Shared("Util/FactoryMath")
local Hill = Shared("Util/Hill")
local M = Config.Map
local F = Config.Factory
local Sq = Config.Squishies

local GRASS, GRASS_D, PATH, ROCK, ROCK_D, CREAM, INK, WHITE, STEEL_L = "#5CC95A", "#3E9E4A", "#F2D3A0", "#E0976A", "#B56F4E", "#FFF1DA", "#2B1B4A", "#FFFFFF", "#A9BAD6"

-- the stepping-stone path from the street step to the thrower (yard-local x, z)
local PATH_PTS = { { 0, 0.8 }, { 0, 4 }, { -21.5, 4 }, { -21.5, 14 } }
local BUTTON_KEYS = { "auto", "store2", "store3", "belt2", "belt3", "upg1", "upg2", "upg3", "sqz2", "sqz3", "sqz4", "sqz5", "building", "in1", "in2", "in3", "out1", "out2", "out3", "out4" }

-- a hex colour mixed towards white by t (0..1)
-- mix a colour toward another (t = 0 keeps a, 1 gives b)
local function mix(a, b, t)
	local function ch(h, i)
		return tonumber(h:sub(i, i + 1), 16)
	end
	local function m(i)
		return math.floor(ch(a, i) + (ch(b, i) - ch(a, i)) * t + 0.5)
	end
	return ("#%02X%02X%02X"):format(m(2), m(4), m(6))
end

local function tint(hex, t)
	local r, g, b = tonumber(hex:sub(2, 3), 16), tonumber(hex:sub(4, 5), 16), tonumber(hex:sub(6, 7), 16)
	local function m(c)
		return math.floor(c + (255 - c) * t + 0.5)
	end
	return ("#%02X%02X%02X"):format(m(r), m(g), m(b))
end

local FLOOR = "#D9AE7E" -- every yard's floor: a warm wooden deck (critic: grey concrete read as a parking lot)
local MOWN = "#7DA562" -- the light stripes of the yards' mowed lawn

local ctx_assets = nil
local decorate

local function beltWidth(stage)
	return M.beltWidth(Sq.Types[stage].size)
end


------------------------------------------------------------------ decor scatter
-- Free ground on a yard: inside it, off the catch mat, the walkway, the line, the squeezer, the
-- hopper and thrower, the building and every buy button, and clear of other props.
local PETALS = { "#FF5C7A", "#FF4FA3", "#FFD23F", "#3EC5FF", "#9B5CFF", "#FF8A3D", "#FFFFFF" }

local function freeGround(k)
	local l = M.line(k)
	local w = l.width
	local sqHalf = M.squeezerBase(Sq.Types[k].size, 5) / 2 + 5
	local bx, bh = M.Lines[k].bx, M.BuildingHalf[k]
	local spots = {}
	for _, key in BUTTON_KEYS do
		table.insert(spots, M.buttonSpot(k, key))
	end
	local taken = {}
	local function clear(x, z, r)
		if math.abs(x) > 62 - r or z < 1 + r or z > 63 - r then
			return false
		end
		-- lawn only: never on (or half on) the factory floor and its rim (Rayyan, round 89: "the
		-- outside decorations sit on half grass half platform")
		if x + r > M.Field.x1 - 0.5 and z + r > M.WalkwayZ - 0.5 then
			return false
		end
		if x > M.Field.x0 - 1.5 - r and x < M.Field.x1 + 1.5 + r and z > M.Field.z0 - 1.5 - r and z < M.Field.z1 + 1.5 + r then
			return false
		end
		if x > M.Field.x1 - r and z > 3 - r and z < 13 + r then
			return false -- the walkway
		end
		if M.lineDist(k, x, z) < w / 2 + 3.5 + r then
			return false
		end
		if math.max(math.abs(x - l.squeezer[1]), math.abs(z - l.squeezer[2])) < sqHalf + r then
			return false
		end
		if math.abs(x - M.Hopper[1]) < 7 + r and math.abs(z - M.Hopper[2]) < 7 + r then
			return false
		end
		if math.abs(x - M.ThrowPoint[1]) < 6 + r and math.abs(z - M.ThrowPoint[2]) < 6 + r then
			return false
		end
		if math.abs(x - bx) < bh + 1 + r and z > M.BuildingZ - 3 - r then
			return false
		end
		for _, s in spots do
			if (s[1] - x) ^ 2 + (s[2] - z) ^ 2 < (4 + r) ^ 2 then
				return false
			end
		end
		for _, t in taken do
			if (t[1] - x) ^ 2 + (t[2] - z) ^ 2 < (t[3] + r + 0.6) ^ 2 then
				return false
			end
		end
		return true
	end
	local function take(x, z, r)
		table.insert(taken, { x, z, r })
	end
	return clear, take
end

-- where the statue stands on each stage's landmark (art/models/_lm.py TOP)
local LM_TOP = { 13.0, 14.0, 15.5, 15.0, 14.5, 15.0, 16.0, 12.0 }

-- The lawn decorations (round 89: each its own buy, all different per stage, all on grass): they
-- share the yard's lawn corner behind the catch field. out1 the stage's landmark tower with its
-- golden squishy on top, out2 a grove of the stage's own plant with its squishies hopping about
-- (and butterflies), out3 the stage's own lamps round the corner, out4 the stage's feature (koi
-- pond, hay bales, beach umbrella, zen garden, lollipops, rainbow arch, glow mushrooms,
-- satellite dish). Clients animate models with attribute Amb (Client/Ambient).
decorate = function(B, k, tcf, outs, accent)
	local CF = B.CF
	local clear, take = freeGround(k)
	local seed = k * 7919
	local function rnd()
		seed = (seed * 1103515245 + 12345) % 2147483648
		return seed / 2147483648
	end
	-- the free spot nearest a wanted centre
	local function spotNear(cx, cz, r, maxD)
		local best, bd = nil, math.huge
		for x = -61, 61, 1.5 do
			for z = 1.5, 62.5, 1.5 do
				local d = (x - cx) ^ 2 + (z - cz) ^ 2 + rnd() * 6
				if d < bd and d < (maxD or 200) ^ 2 and clear(x, z, r) then
					best, bd = { x, z }, d
				end
			end
		end
		if best then
			take(best[1], best[2], r)
		end
		return best
	end
	local function put(parent, name, s, r, yaw, opts)
		if not s then
			return nil
		end
		opts = opts or {}
		local a = ctx_assets:place(parent, name, tcf * CF.new(s[1], opts.y or 0, s[2]) * CF.Angles(0, math.rad(yaw or rnd() * 360), 0), { collide = opts.collide ~= false and r > 1.2, colors = opts.colors or { Petal = PETALS[1 + math.floor(rnd() * #PETALS)] }, scale = opts.scale or 1 })
		for _, p in a:GetDescendants() do
			if p:IsA("BasePart") and string.sub(p.Name, 1, 6) == "Accent" then
				p.Color = B.hex(accent)
			end
		end
		return a
	end
	local sq = Sq.Types[k]
	local gold = sq.subs[5]
	-- the lamps take the corner's four corners first, so the rest fits between them
	local lampSpots = {}
	for _, c in { { -60.5, 61 }, { -26.5, 61 }, { -60.5, 46 }, { -26.5, 46 } } do
		table.insert(lampSpots, spotNear(c[1], c[2], 1.0, 6))
	end
	------------------------------------------------------------ out1: the landmark
	local LMS = 1.6 -- big enough to read from the hill's foot
	local lm = spotNear(-51, 53, 4.8 * LMS)
	put(outs[1], "lm" .. k, lm, 4.8 * LMS, 0, { scale = LMS })
	if lm then
		put(outs[1], "sq_" .. sq.id, { lm[1], lm[2] }, 0, 0, { y = LM_TOP[k] * LMS, scale = 2.2 * LMS, collide = false, colors = { Body = gold.color, Accent = gold.accent } })
	end
	------------------------------------------------------------ out4: the feature
	put(outs[4], "d_feat" .. k, spotNear(-36, 52, 5.2), 5.2, 180 + rnd() * 30 - 15, { collide = true })
	------------------------------------------------------------ out2: the grove + life
	local grove = {}
	for j = 1, 4 do
		local s = spotNear(-30 - (j % 2) * 6, 58 - (j - 1) * 3, 2.6, 16)
		put(outs[2], "d_plant" .. k, s, 2.6, nil, { scale = 1.3 })
		if s then
			table.insert(grove, s)
		end
	end
	local gx, gz = -36, 50
	if #grove > 0 then
		gx, gz = grove[1][1], grove[1][2]
	end
	for j = 1, 3 do
		local a = put(outs[2], "d_butterfly", { gx + (j - 2) * 4, gz - 3 }, 0, nil, { y = 2.5, collide = false })
		a:SetAttribute("Amb", "flutter")
	end
	for j = 1, 3 do
		local sub = sq.subs[j]
		local a = put(outs[2], "sq_" .. sq.id, spotNear(-44 + j * 5, 44, 1.2, 10), 0, nil, { scale = math.max(0.8, sq.size / 2 * 0.9), collide = false, colors = { Body = sub.color, Accent = sub.accent } })
		if a then
			a:SetAttribute("Amb", "hop")
		end
	end
	------------------------------------------------------------ out3: the lamps
	for _, s in lampSpots do
		put(outs[3], "d_lamp" .. k, s, 1.0, 0)
	end
end

return function(B, ctx)
	ctx_assets = ctx.Assets
	local CF, V3 = B.CF, B.V3
	local ws = ctx.workspace
	local plots = B.folder(ws, "Plots")
	local templates = B.folder(ctx.game:GetService("ServerStorage"), "Templates")
	Line.setAssets(ctx.Assets)
	-- the guide arrow clients float over the next pad to buy (Client/Buttons)
	local guide = ctx.Assets:place(ctx.game:GetService("ReplicatedStorage"), "guide_arrow", CF.new(0, -500, 0), { collide = false })
	guide.Name = "GuideArrow"
	-- the pet egg and its cracked halves, for the hatch (Client/EggHatch)
	local eggs = B.folder(ctx.game:GetService("ReplicatedStorage"), "PetEggs")
	for _, n in { "pet_egg", "pet_egg_top", "pet_egg_bot" } do
		local e = ctx.Assets:place(eggs, n, CF.new(0, -500, 0), { collide = false })
		e.Name = n
	end


	for i = 1, M.PlotCount do
		local pcf = M.plotCFrame(i)
		local plot = B.model(plots, "Plot" .. i)
		plot:SetAttribute("PlotIndex", i)
		plot:SetAttribute("OwnerUserId", 0)
		B.folder(plot, "Items")
		B.folder(plot, "Buttons")
		local land = B.folder(plot, "Land")

		-- a box in plot-local space from min/max corners
		local function box(parent, name, cf0, x0, y0, z0, x1, y1, z1, color, mat, extra)
			local o = extra or {}
			o.name = name
			o.size = V3.new(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0))
			o.cf = cf0 * CF.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
			o.color = color
			o.mat = mat
			return B.part(parent, o)
		end

		------------------------------------------------------------ entrance arch + name sign
		local arch = B.model(plot, "Entrance")
		-- out on the driveway (critic: right at the yard it hid the first buy pad)
		local AZ = -12
		for _, s in { -1, 1 } do
			box(arch, "ArchPost", pcf, s * 10 - 1.2, -1, AZ - 4.2, s * 10 + 1.2, 13, AZ - 1.8, ROCK_D, "Slate")
		end
		box(arch, "ArchBeam", pcf, -12, 13, AZ - 4.4, 12, 16.5, AZ - 1.6, "#FF5C7A", "SmoothPlastic")
		local signPart = box(arch, "NameBoard", pcf, -8, 13.4, AZ - 4.6, 8, 16.1, AZ - 4.45, WHITE, "SmoothPlastic")
		B.surface(signPart, "Front", {
			name = "NameSign",
			ppu = 30,
			labels = { { name = "Owner", text = "Free plot", font = "FredokaOne", color = INK, pos = { 0.04, 0.08 }, size = { 0.92, 0.84 }, wrap = true } },
		})

		------------------------------------------------------------ the hill (Terrain, Util/Hill)
		-- The ground itself is smooth Terrain written at boot. Here: what sits on it. Each yard
		-- gets its catch field and walkway (and from stage 2 a paved factory floor); a street runs
		-- along the front of every yard, and a road climbs beside the yard to the next street,
		-- switching sides each stage. Street 1 is always there; climb k + street k+1 are Gate<k>,
		-- built (clients animate it) when the stage is unlocked.
		local rand = B.rng(777) -- the same seed on every plot: identical hills
		local W = M.HalfWidth
		local SDp = M.StreetDepth
		local function hAt(x, z)
			return (Hill.localHeight(x, z))
		end

		-- a road slab (top 0.1 over the road line), with kerbs; `parts` collects for Gate<k>
		local order = 0
		local function roadPiece(parent, cf, len, width, gated, noKerbs)
			local pieces = {}
			table.insert(pieces, B.part(parent, { name = "Road", size = V3.new(width, 1.2, len), cf = cf * CF.new(0, -0.5, 0), color = PATH, mat = "SmoothPlastic" }))
			for _, sx in if noKerbs then {} else { -1, 1 } do
				table.insert(pieces, B.part(parent, { name = "Kerb", size = V3.new(0.8, 0.5, len), cf = cf * CF.new(sx * (width / 2 - 0.4), 0.3, 0), color = CREAM, mat = "SmoothPlastic" }))
			end
			if gated then
				order += 1
				for _, pc in pieces do
					pc:SetAttribute("OpenT", 0)
					pc:SetAttribute("BuildOrder", order)
				end
			end
			return pieces
		end
		-- a street in front of yard k, built from the side the road arrives on
		local function street(parent, k, gated, fromSide)
			local tcf = pcf * M.terraceLocal(k)
			local n = 12
			local seg = M.RoadHalf * 2 / n
			for j = 0, n - 1 do
				local x = fromSide * (M.RoadHalf - seg * (j + 0.5))
				-- the end pieces are where the climbs join: no kerbs across the road there
				local isEnd = j == 0 or j == n - 1
				roadPiece(parent, tcf * CF.new(x, 0, -SDp / 2) * CF.Angles(0, math.pi / 2, 0), seg + 0.05, SDp, gated, isEnd)
			end
		end

		street(land, 1, false, -1)
		box(land, "EntryPath", pcf, -7, -0.6, -6, 7, 0.1, 0, PATH, "SmoothPlastic")

		for k = 1, M.TerraceCount do
			local st = F.Stages[k]
			local tcf = pcf * M.terraceLocal(k)
			local yard = B.model(land, "Terrace" .. k)
			yard:SetAttribute("Stage", k)
			-- walkway, catch field with its kerb
			box(yard, "Walkway", tcf, M.Field.x1 + 1, -0.4, 3, W - 1, 0.24, M.WalkwayZ, PATH, "SmoothPlastic")
			-- (invisible: the terrain's grass shows round the bowl)
			local field = box(yard, "Field", tcf, M.Field.x0, -0.4, M.Field.z0, M.Field.x1, 0.22, M.Field.z1, GRASS_D, "SmoothPlastic", { t = 1 })
			field:SetAttribute("CatchField", k)
			-- the catch bowl: a padded bowl in the stage's colour (throws land on its flat floor:
			-- Map.AimMargin keeps aims inside it), lawn round it
			local fcx, fcz = (M.Field.x0 + M.Field.x1) / 2, (M.Field.z0 + M.Field.z1) / 2
			local bowl = Line.art(yard, "catch_mat", tcf * CF.new(fcx, 0.2, fcz), M.BowlScale, st.color)
			-- a strong mat under the bullseye (critic: pastel dots on white were low contrast):
			-- sky blue, or sunny yellow where the stage colour is itself blue
			local blueish = k == 3 or k == 6 or k == 8
			for _, p in bowl:GetDescendants() do
				if p:IsA("BasePart") and p.Name == "Cream" then
					p.Color = B.hex(if blueish then "#FFD86B" else "#6FD3F2")
				elseif p:IsA("BasePart") and p.Name == "Blush" then
					p.Color = B.hex("#FFFFFF")
				end
			end
			-- the way in: stage-colour stepping stones from the street to the thrower, and an
			-- arrow on the lawn pointing from the thrower into the bowl
			local btnSpots = {}
			for _, key in BUTTON_KEYS do
				table.insert(btnSpots, M.buttonSpot(k, key))
			end
			local function stone(x, z)
				for _, b in btnSpots do
					if (b[1] - x) ^ 2 + (b[2] - z) ^ 2 < 3.6 ^ 2 then
						return
					end
				end
				Line.art(yard, "path_stone", tcf * CF.new(x, 0.23, z) * CF.Angles(0, (x * 37 + z * 11) % 6.28, 0), 0.9, st.color)
			end
			-- one continuous stage-colour strip per leg, not a row of stones (critic's 10-list #8: the
			-- dot rows were clutter, ~11 parts a yard)
			local _ = stone
			for j = 1, #PATH_PTS - 1 do
				local a, b = PATH_PTS[j], PATH_PTS[j + 1]
				local dx, dz = b[1] - a[1], b[2] - a[2]
				local len = math.sqrt(dx * dx + dz * dz)
				local mid = tcf * CF.new((a[1] + b[1]) / 2, 0.22, (a[2] + b[2]) / 2)
				B.part(yard, { name = "PathStrip", size = V3.new(1.6, 0.12, len + 1.6), cf = mid * CF.Angles(0, math.atan2(dx, dz), 0), color = st.color, mat = "SmoothPlastic", cc = false, cq = false, ct = false })
			end
			Line.art(yard, "path_arrow", tcf * CF.new(M.Field.x1 - 0.4, 0.22, M.ThrowPoint[2]) * CF.Angles(0, math.pi, 0), 1.2, st.color)
			-- mowed lawn: lighter stripes across the yard's grass (under the floors where it's paved)
			for sx = -60, 56, 16 do
				box(yard, "Mown", tcf, sx, -0.3, M.WalkwayZ + 0.5, sx + 8, 0.08, M.TerraceDepth - 0.5, MOWN, "Grass", { cc = false })
			end
			-- the machine area is a paved apron tinted the stage's colour, with safety lines
			-- (the top stage's floor is pale starlight: a dark purple deck under its navy and violet
			-- machines read purple-on-purple to the critics)
			-- a neutral mid-tone floor (pale glares; the stage colour fights the stage's machines), with
			-- the stage colour only on the border round it
			box(yard, "FloorRim", tcf, M.Field.x1 + 0.5, -0.4, M.WalkwayZ + 0.2, W - 0.5, 0.2, M.TerraceDepth - 0.5, st.color, "SmoothPlastic")
			box(yard, "FactoryFloor", tcf, M.Field.x1 + 2.5, -0.4, M.WalkwayZ + 0.5, W - 2.5, 0.26, M.TerraceDepth - 2.5, if k == #F.Stages then "#B9B4DE" else mix(FLOOR, st.color, 0.1), "WoodPlanks") -- a light tint: at 0.26 the pink stages read salmon and fought their pink machines (critic)
			-- the line's route painted on the floor (critic's 10-list #10 + "show what the first buys
			-- build toward"): before the belt is bought it's a blueprint lane, after it outlines the
			-- belt; START marks where squishies enter
			do
				local pts = M.Lines[k].pts
				local laneW = M.beltWidth(Sq.Types[k].size) + 1.4
				local laneC = mix("#FFFFFF", st.color, 0.45)
				for j = 1, #pts - 1 do
					local a0, b0 = pts[j], pts[j + 1]
					local dx, dz = b0[1] - a0[1], b0[2] - a0[2]
					local len = math.sqrt(dx * dx + dz * dz)
					if len > 0.5 then
						local mid = tcf * CF.new((a0[1] + b0[1]) / 2, 0.31, (a0[2] + b0[2]) / 2)
						B.part(yard, { name = "LineLane", size = V3.new(laneW, 0.1, len + laneW), cf = mid * CF.Angles(0, math.atan2(dx, dz), 0), color = laneC, mat = "SmoothPlastic", cc = false, cq = false, ct = false })
					end
				end
				local p0, p1 = pts[1], pts[2]
				local dx, dz = p1[1] - p0[1], p1[2] - p0[2]
				local len = math.max(0.01, math.sqrt(dx * dx + dz * dz))
				local side = laneW / 2 + 2.2
				local start = B.part(yard, { name = "LineStart", size = V3.new(11, 0.12, 3.8), cf = tcf * CF.new(p0[1] + 5.5 - dz / len * side, 0.33, p0[2] + dx / len * side) * CF.Angles(0, math.atan2(dx, dz) - math.pi / 2, 0), color = st.color, mat = "SmoothPlastic", cc = false, cq = false, ct = false })
				B.surface(start, "Top", {
					name = "Start",
					ppu = 10,
					labels = { { name = "Text", text = "START  >>", font = "FredokaOne", color = "#FFFFFF", wrap = true, pos = { 0.04, 0.08 }, size = { 0.92, 0.84 } } },
				})
			end
			-- a retaining wall where the bank rises behind the yard, capped with icing in the
			-- stage colour: from below, each yard reads as a solid terrace, not a strip on a lawn
			box(yard, "TerraceWall", tcf, -W, -1, M.TerraceDepth, W, 6, M.TerraceDepth + 2, "#FFC9A0", "Sandstone") -- stone, not a flat slab (critic R68). Textured materials render far darker than their colour here: Slate/Rock in DESIGN "rock" read maroon or grey, so the colour is lifted
			box(yard, "TerraceHedge", tcf, -W - 0.4, 6, M.TerraceDepth - 0.3, W + 0.4, 7.4, M.TerraceDepth + 2.3, st.color, "SmoothPlastic") -- an icing cap in the stage colour (the grass hedge read as a dark slab)
			-- the stage's number, big, on its retaining wall: from below the hill reads as a ladder
			-- 1..8 (critic's 10-list #8)
			-- a billboard standing on the wall's cap, so it reads from the hill's foot
			for _, px in { -35, -25 } do
				B.part(yard, { name = "NumberPost", size = V3.new(0.8, 9, 0.8), cf = tcf * CF.new(px, 11, M.TerraceDepth + 1), color = "#FFFFFF", mat = "SmoothPlastic", cc = false, cq = false, ct = false })
			end
			local numSign = B.part(yard, { name = "StageNumber", size = V3.new(13, 10, 0.6), cf = tcf * CF.new(-30, 16, M.TerraceDepth + 0.6), color = st.color, mat = "SmoothPlastic", cc = false, cq = false, ct = false })
			B.surface(numSign, "Front", {
				name = "Number",
				ppu = 9, -- (scaled text stops at 100 px: a low density lets the digit fill the board)
				labels = { { name = "Text", text = tostring(k), font = "FredokaOne", color = "#FFFFFF", wrap = true, pos = { 0.1, 0.04 }, size = { 0.8, 0.92 } } },
			})
			for _, z in { M.WalkwayZ + 0.9, M.TerraceDepth - 2.4 } do
				box(yard, "SafetyLine", tcf, M.Field.x1 + 2, 0.2, z - 0.3, W - 2, 0.3, z + 0.3, "#FFD23F", "SmoothPlastic")
			end
			-- a walk from the walkway down onto the street
			box(yard, "StreetStep", tcf, -6, -0.5, -0.5, 6, 0.22, 3.2, PATH, "SmoothPlastic")

			-- stage title: a hologram high over the back of the catch field
			local holo = box(yard, "StageHolo", tcf, -43, 15, M.TerraceDepth - 26, -42, 16, M.TerraceDepth - 25, WHITE, "SmoothPlastic", { t = 1, cc = false, cq = false, ct = false })
			holo:SetAttribute("Holo", st.name)
			holo:SetAttribute("HoloColor", st.color)
			holo:SetAttribute("HoloSize", 1.6)

			-- the road up to the next yard: built when the gate item is bought
			if k < M.TerraceCount then
				local nxt = F.Stages[k + 1]
				local gate = B.model(plot, "Gate" .. k)
				gate:SetAttribute("GateFor", FM.id(k, "gate"))
				order = 0
				local s = M.rampSide(k)
				local ax, ay, az, bx, by, bz = M.rampEnds(k)
				-- the climb: a straight road from street k to street k+1 (plot-local), in pieces
				local n = 8
				local dx, dy, dz = bx - ax, by - ay, bz - az
				local flat = math.sqrt(dx * dx + dz * dz)
				local yaw = math.atan2(dx, dz)
				local ang = math.atan2(dy, flat)
				local seg = flat / n
				local width = M.RampHalf * 2
				for j = 0, n - 1 do
					local u = (j + 0.5) / n
					local cf = pcf * CF.new(ax + dx * u, ay + dy * u, az + dz * u) * CF.Angles(0, yaw, 0) * CF.Angles(-ang, 0, 0)
					roadPiece(gate, cf, seg / math.cos(ang) + 0.1, width, true)
				end
				-- round pads where the climb meets each street (a hair above the road, so the
				-- angled ends never show a gap)
				for _, e in { { ax, ay, az }, { bx, by, bz } } do
					order += 1
					local pad = B.part(gate, { name = "Road", shape = "Cylinder", size = V3.new(1.3, width + 2, width + 2), cf = pcf * CF.new(e[1], e[2] - 0.5, e[3]) * CF.Angles(0, 0, math.rad(90)), color = PATH, mat = "SmoothPlastic" })
					pad:SetAttribute("OpenT", 0)
					pad:SetAttribute("BuildOrder", order)
				end
				street(gate, k + 1, true, s)
				-- road works waiting at the foot of the climb: cones and a striped barrier
				local foot = pcf * CF.new(ax + dx * 0.04, ay + 0.05, az + dz * 0.04) * CF.Angles(0, yaw, 0)
				local bw = width - 2
				local bar = B.part(gate, { name = "WorksBarrier", size = V3.new(bw, 1.2, 0.4), cf = foot * CF.new(0, 2.2, 0), color = "#FF8A3D", mat = "SmoothPlastic", cc = false })
				bar:SetAttribute("ShutT", 0)
				for _, ox in { -bw / 2 + 0.5, bw / 2 - 0.5 } do
					local cone = B.part(gate, { name = "Cone", size = V3.new(1.4, 2.6, 1.4), cf = foot * CF.new(ox, 1.3, 0), color = "#FF8A3D", mat = "SmoothPlastic", cc = false })
					cone:SetAttribute("ShutT", 0)
				end
				-- "LOCKED" over the next yard
				local ncf = pcf * M.terraceLocal(k + 1)
				local lock = box(gate, "LockSign", ncf, -1, 12, 20, 1, 13, 21, WHITE, "SmoothPlastic", { t = 1, cc = false, cq = false, ct = false })
				lock:SetAttribute("ShutT", 1)
				lock:SetAttribute("Holo", "LOCKED: " .. nxt.name)
				lock:SetAttribute("HoloColor", nxt.color)
				lock:SetAttribute("HoloSize", 1.4)
			end
		end

		-- trees on the hill: in woods and copses (where the noise says), off the yards and
		-- roads, on gentle ground, inside the plot's walls
		local trees = B.folder(land, "Trees")
		local placed, tries = 0, 0
		local leafy = { GRASS_D, "#6BBE4A", "#FF9EC7", "#8FE3C0", "#4F9A3E", "#FF9EC7", "#FFC2DE" } -- candy greens, pinks, mint
		while placed < 78 and tries < 8000 do -- (fewer than before: the meadow clusters share the part budget)
			tries += 1
			local x = (rand() * 2 - 1) * 155
			local z = -20 + rand() * (M.yardZ(M.TerraceCount) + 260)
			local wood = Hill.fbm(x + 900, z, 90, 2, 6.6)
			if wood > -0.08 and not Hill.isWorked(x, z, 9) then
				-- the ground where the terrain really is (neighbouring hills and the edge included)
				local function gh(lx, lz)
					local w = pcf * CF.new(lx, 0, lz)
					return Hill.height(w.X, w.Z)
				end
				local h = gh(x, z)
				local slope = math.max(math.abs(gh(x + 3, z) - gh(x - 3, z)), math.abs(gh(x, z + 3) - gh(x, z - 3))) / 6
				if h > 1.5 and slope < 0.75 then
					Machines.tree(B, trees, pcf * CF.new(x, h - 0.8, z), B.pick(rand, leafy), 10 + rand() * 9)
					placed += 1
				end
			end
		end

		-- the open meadow between the woods (critic: "long dead stretches of mowed grass"): flower
		-- patches, gumdrop bushes, rocks and a few lollipops, in small clusters
		local meadow = B.folder(land, "Meadow")
		local props = { "d_flowers", "d_flowers", "d_flowers", "d_bush", "d_bush", "d_rock" } -- 2-4 parts each (the place is at its part budget)
		local clusters, ctries = 0, 0
		while clusters < 12 and ctries < 12000 do
			ctries += 1
			local cx = (rand() * 2 - 1) * 150
			local cz = -10 + rand() * (M.yardZ(3) + 40) -- the lower hill, where players look (spread over the whole hill they vanished)
			local wood = Hill.fbm(cx + 900, cz, 90, 2, 6.6)
			if wood <= -0.08 and not Hill.isWorked(cx, cz, 12) then
				clusters += 1
				for _ = 1, 2 + math.floor(rand() * 3) do
					local x, z = cx + (rand() - 0.5) * 16, cz + (rand() - 0.5) * 16
					if not Hill.isWorked(x, z, 6) then
						local w = pcf * CF.new(x, 0, z)
						local h = Hill.height(w.X, w.Z)
						local kind = B.pick(rand, props)
						local scale = 3.2 + rand() * 1.6 -- big enough to read from the yards (scale costs no parts)
						ctx.Assets:place(meadow, kind, pcf * CF.new(x, h - 0.3, z) * CF.Angles(0, rand() * math.pi * 2, 0), { scale = scale, collide = false })
					end
				end
			end
		end

		------------------------------------------------------------ the egg podium (pets)
		-- Rayyan, round 89: "make the pets sell at the base podium on an egg". On yard 1's walkway,
		-- right of where you land: a stage with three eggs on pedestals, each with a held prompt
		-- (Server/Pets), its price and odds floating over it (Client/EggShop)
		do
			local ecf = pcf * M.terraceLocal(1) * CF.new(M.EggPodium[1], 0, M.EggPodium[2])
			local pod = B.model(plot, "EggPodium")
			local w = M.EggPodiumWidth
			B.part(pod, { name = "Stage", size = V3.new(w, 0.8, 7), cf = ecf * CF.new(0, 0.4, 0), color = WHITE, mat = "SmoothPlastic" })
			B.part(pod, { name = "Trim", size = V3.new(w + 0.6, 0.5, 7.6), cf = ecf * CF.new(0, 0.25, 0), color = "#FF4FA3", mat = "SmoothPlastic" })
			-- the sign behind, facing the walkway (+Z)
			local back = ecf * CF.new(0, 0, -3.2) * CF.Angles(0, math.pi, 0)
			for _, sx in { -1, 1 } do
				B.part(pod, { name = "SignPost", size = V3.new(0.8, 16.5, 0.8), cf = back * CF.new(sx * (w / 2 - 1), 8.25, 0), color = "#9B5CFF", mat = "SmoothPlastic" })
			end
			local board = B.part(pod, { name = "SignBoard", size = V3.new(w - 1, 2.8, 0.5), cf = back * CF.new(0, 15.6, 0), color = "#9B5CFF", mat = "SmoothPlastic" })
			B.surface(board, "Front", {
				name = "Title",
				ppu = 30,
				labels = { { name = "Text", text = "PET EGGS", font = "FredokaOne", color = WHITE, pos = { 0.03, 0.06 }, size = { 0.94, 0.88 } } },
			})
			for i, e in Config.Pets.Eggs do
				local x = (i - 2) * (w / 3)
				local ccf = ecf * CF.new(x, 0.8, 0.4)
				local stand = B.model(pod, "Egg" .. i)
				stand:SetAttribute("Egg", i)
				local ped = ctx.Assets:place(stand, "egg_pedestal", ccf, { colors = { Accent = e.accent } })
				ped.Name = "Pedestal"
				local eg = ctx.Assets:place(stand, "pet_egg", ccf * CF.new(0, 3.25, 0) * CF.Angles(0, math.rad(15 * (i - 2)), 0), { scale = 1.5, collide = false, colors = { Shell = e.color, Spot = e.accent } })
				eg.Name = "Egg"
				local anchor = B.part(stand, { name = "PromptAnchor", size = V3.new(1, 1, 1), cf = ccf * CF.new(0, 3, 1.5), t = 1, cc = false, cq = false, ct = false })
				local pp = B.prompt(anchor, { name = "EggPrompt", action = "Hatch", object = e.name, hold = 0.5, dist = 9 })
				pp:SetAttribute("Egg", i)
			end
		end

		------------------------------------------------------------ hilltop lookout
		local summit = B.model(land, "Summit")
		local sz = M.yardZ(M.TerraceCount) + M.TerraceDepth + 26
		local scf = pcf * CF.new(0, hAt(0, sz), sz)
		B.part(summit, { name = "Deck", size = V3.new(20, 1, 12), cf = scf * CF.new(0, 0.2, 0), color = CREAM, mat = "WoodPlanks" })
		B.part(summit, { name = "ScopeLeg", size = V3.new(0.6, 4, 0.6), cf = scf * CF.new(3, 2.6, -2), color = "#5E6F94" })
		B.part(summit, { name = "Scope", size = V3.new(5, 1.4, 1.4), cf = scf * CF.new(3, 5, -2) * CF.Angles(0, math.rad(90), math.rad(-15)), shape = "Cylinder", color = "#9B5CFF" })
		B.part(summit, { name = "FlagPole", size = V3.new(0.5, 18, 0.5), cf = scf * CF.new(-6, 9, 2), color = "#5E6F94" })
		local flag = B.part(summit, { name = "Flag", size = V3.new(6, 3.6, 0.2), cf = scf * CF.new(-2.8, 16, 2), color = "#FF5C7A" })
		flag:SetAttribute("OwnerColor", true)
		Machines.bench(B, summit, scf * CF.new(0, 0.7, 4.5), ROCK_D)
	end

	------------------------------------------------------------ machine templates (once)
	for k = 1, M.TerraceCount do
		local st = F.Stages[k]
		local tcf = CF.new()
		local box = function(parent, name, cf0, x0, y0, z0, x1, y1, z1, color, mat, extra)
			local o = extra or {}
			o.name = name
			o.size = V3.new(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0))
			o.cf = cf0 * CF.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
			o.color = color
			o.mat = mat
			return B.part(parent, o)
		end
		---------------------------------------------------------- the stage's machines
		local sc = st.scale
		local width = beltWidth(k)
		local accent = st.color
		local function lcf(x, z, yaw)
			return tcf * CF.new(x, 0, z) * CF.Angles(0, math.rad(yaw or 0), 0)
		end
		local stageStash = B.folder(templates, "Stage" .. k)
		local startParent = stageStash

		-- an invisible 1-stud Root: the PrimaryPart (pivot) for group models with no body
		local function rootAt(model, x, z)
			return box(model, "Root", tcf, x - 0.5, 0, z - 0.5, x + 0.5, 1, z + 0.5, WHITE, "SmoothPlastic", { t = 1, cc = false, cq = false, ct = false })
		end

		local function tagItem(model, key)
			model.Name = key
			model:SetAttribute("Item", FM.id(k, key))
			model:SetAttribute("Stage", k)
			return model
		end

		-- thrower: base + the stage's thrower model (stage 1's slingshot for now on every
		-- stage, scaled; PR 2 gives each stage its own)
		local thr = Machines.throwerBase(B, startParent, lcf(M.ThrowPoint[1], M.ThrowPoint[2], 90), accent, sc)
		tagItem(thr, "thrower")
		local sling = ctx.Assets:place(thr, "slingshot", lcf(M.ThrowPoint[1], M.ThrowPoint[2], 90) * CF.new(0, 0.6, 0), { scale = math.min(sc, 1.8) * 1.9, collide = false }) -- (critic: "the thrower is thin next to the huge net"; was x1.5)
		sling.Name = "Model"
		-- the upgrade prompt (custom UI, held 0.5 s)
		local promptPart = thr:FindFirstChild("BadgeAnchor")
		local pp = B.prompt(promptPart, { name = "LevelPrompt", action = "Upgrade", object = st.thrower, hold = Config.Game.PromptHold, dist = 8, key = "E" })
		pp.Style = B.E.ProximityPromptStyle.Custom
		pp:SetAttribute("Stage", k)
		local pp10 = B.prompt(promptPart, { name = "LevelPrompt10", action = "Upgrade x10", object = st.thrower, hold = Config.Game.PromptHold, dist = 8, key = "R" })
		pp10.Style = B.E.ProximityPromptStyle.Custom
		pp10.GamepadKeyCode = B.E.KeyCode.ButtonY
		pp10:SetAttribute("Stage", k)

		-- zipline from the field to the hopper
		local zip = B.model(startParent, "zipline")
		tagItem(zip, "zipline")
		zip.PrimaryPart = rootAt(zip, M.Hopper[1], M.Hopper[2])
		local pole = box(zip, "Pole", tcf, M.Field.x1 + 1.2, 0, M.Hopper[2] + 4.4, M.Field.x1 + 2, 13, M.Hopper[2] + 5.2, ROCK_D, "WoodPlanks")
		_ = pole
		local a = (tcf * CF.new(M.Field.x1 + 1.6, 12.6, M.Hopper[2] + 4.8)).Position
		local b = (tcf * CF.new(M.Hopper[1], 6.5 + 2 * math.min(sc, 1.6), M.Hopper[2])).Position
		B.beam(zip, "Cable", a, b, 0.15, 0.15, "#A9BAD6", "SmoothPlastic", { cc = false, cq = false })

		-- hopper (storage tiers)
		for tier = 1, 3 do
			local parent = if tier == 1 then startParent else stageStash
			local h = Machines.hopper(B, parent, lcf(M.Hopper[1], M.Hopper[2]), tier, accent, sc)
			tagItem(h, if tier == 1 then "store1" else "store" .. tier)
		end
		-- the stage's line: belt tiers along its own route, upgraders over it, its squeezer family
		local line = M.line(k)
		local size = Sq.Types[k].size
		local runYaw = line.runs[1].yaw
		for tier = 1, 3 do
			local parent = if tier == 1 then startParent else stageStash
			local bm = Line.belt(B, parent, tcf, line, tier, accent)
			tagItem(bm, if tier == 1 then "belt1" else "belt" .. tier)
			-- belt speed levels: a held E (x1) / R (x10) by the start of the line, street side
			local bx, by, bz = M.lineAt(k, 5)
			local anchor = B.part(bm, { name = "UpgradeAnchor", size = V3.new(1, 1, 1), cf = tcf * CF.new(bx, by + M.BeltTop + 2, bz) * CF.Angles(0, -runYaw, 0) * CF.new(0, 0, -(width / 2 + 1)), color = WHITE, t = 1, cc = false, cq = false, ct = false })
			for _, spec in { { "BeltPrompt", "Upgrade", "E", nil }, { "BeltPrompt10", "Upgrade x10", "R", "ButtonY" } } do
				local bp = B.prompt(anchor, { name = spec[1], action = spec[2], object = "Belt Speed", hold = Config.Game.PromptHold, dist = 11, key = spec[3] })
				bp.Style = B.E.ProximityPromptStyle.Custom
				if spec[4] then
					bp.GamepadKeyCode = B.E.KeyCode[spec[4]]
				end
				bp:SetAttribute("Stage", k)
			end
		end
		-- squeezers: the plate at the route's end, +X the way the squishies arrive
		local sqCF = tcf * CF.new(line.squeezer[1], 0, line.squeezer[2]) * CF.Angles(0, -line.sqzYaw, 0)
		for tier = 1, 5 do
			local parent = if tier == 1 then startParent else stageStash
			local sq = Line.squeezer(B, parent, sqCF, k, tier, accent, sc, size, M.squeezerBase(size, tier))
			tagItem(sq, if tier == 1 then "sqz1" else "sqz" .. tier)
			-- whatever reaches past the yard's floor (a tank, a lamp, a jaw) stands on a deck of the
			-- same floor over a stone footing down into the hill, never out over the bank in mid-air
			-- (Rayyan, round 89: "most of them are floating")
			local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
			for _, p in sq:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 1 then
					local h = p.Size / 2
					for _, cx in { -1, 1 } do
						for _, cz in { -1, 1 } do
							local w = tcf:PointToObjectSpace(p.CFrame:PointToWorldSpace(V3.new(cx * h.X, 0, cz * h.Z)))
							x0, x1, z0, z1 = math.min(x0, w.X), math.max(x1, w.X), math.min(z0, w.Z), math.max(z1, w.Z)
						end
					end
				end
			end
			local FX1, FZ0, FZ1 = M.HalfWidth - 2.5, M.WalkwayZ + 0.5, M.TerraceDepth - 2.5
			local decks = {}
			if x1 > M.HalfWidth - 0.5 then -- past the yard's flat ground
				table.insert(decks, { FX1 - 0.5, x1 + 1.2, math.max(z0 - 1.2, FZ0), math.min(z1 + 1.2, FZ1) })
			end
			if z0 < 0.5 then
				table.insert(decks, { math.max(x0 - 1.2, M.Field.x1 + 2.5), math.min(x1 + 1.2, FX1), z0 - 1.2, FZ0 + 0.5 })
			end
			for _, d in decks do
				box(sq, "Deck", tcf, d[1], -0.4, d[3], d[2], 0.3, d[4], mix(FLOOR, st.color, 0.1), "WoodPlanks")
				box(sq, "Footing", tcf, d[1] + 0.3, -24, d[3] + 0.3, d[2] - 0.3, -0.4, d[4] - 0.3, "#FFC9A0", "Sandstone")
			end
		end
		-- upgraders over straight runs
		for tier = 1, 3 do
			local ux, ulift, uz, uyaw = M.upgraderAt(k, tier)
			local ucf = tcf * CF.new(ux, 0, uz) * CF.Angles(0, -uyaw, 0)
			local up = Line.upgrader(B, stageStash, ucf, tier, accent, sc, width, ulift)
			tagItem(up, "upg" .. tier)
		end
		-- building (open at the front, built in three steps: floor, walls, roof)
		local bcf = lcf(M.Lines[k].bx, M.BuildingZ)
		local bld = Machines.factory(B, stageStash, bcf, k, accent, st.building)
		tagItem(bld, "building")
		-- its three furniture sets, each bought on its own once the house is up
		for g = 1, 3 do
			local fm = B.model(stageStash, "in" .. g)
			tagItem(fm, "in" .. g)
			fm.PrimaryPart = rootAt(fm, M.Lines[k].bx, M.BuildingZ)
			Line.art(fm, ("bld%d_in%d"):format(k, g), bcf, 1, accent)
		end
		-- the four lawn decorations
		local outs = {}
		for g = 1, 4 do
			local om = B.model(stageStash, "out" .. g)
			tagItem(om, "out" .. g)
			om.PrimaryPart = rootAt(om, -44, 52)
			outs[g] = om
		end
		decorate(B, k, tcf, outs, accent)
	end

	-- one buy button: a white rim, a bright pad in the item's colour (the server sets it) and a
	-- faint hologram beam; clients float the item's name and price over it as a hologram
	local btn = B.model(templates, "Button")
	local rim = B.vcyl(btn, "Rim", 0, 0.25, 0, 6.4, 0.5, WHITE, "SmoothPlastic") -- (critic: pads read small next to the machines)
	B.vcyl(btn, "Glow", 0, 0.32, 0, 6.0, 0.5, "#FF5C7A", "Neon", { cc = false })
	B.vcyl(btn, "Pad", 0, 0.6, 0, 5.1, 0.5, "#FF5C7A", "SmoothPlastic", { cc = false })
	B.vcyl(btn, "Beam", 0, 2.4, 0, 4.4, 3.4, "#FF5C7A", "Neon", { t = 0.88, cc = false, cq = false, ct = false })
	local anchor = B.box(btn, "HoloAnchor", 0, 5.6, 0, 0.4, 0.4, 0.4, WHITE, "SmoothPlastic", { t = 1, cc = false, cq = false, ct = false })
	_ = anchor
	btn.PrimaryPart = rim
	print(("plots: %d, terraces each: %d"):format(M.PlotCount, M.TerraceCount))
end

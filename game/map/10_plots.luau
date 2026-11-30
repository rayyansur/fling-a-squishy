--!nocheck
-- 6 identical plots (DESIGN "Map"): each a mountainside of 8 terraces climbing away from the
-- hub, one stage per terrace, with a catch field, the stage's pipeline, stairs with a gate up to
-- the next terrace, and a summit lookout. Machines are built once per stage as templates in
-- ServerStorage.Templates.Stage<k> (terrace origin at the world origin); the server clones what
-- each plot owns into place (`clone:PivotTo(terraceCFrame * template:GetPivot())`), plus one
-- generic buy button template.
local Shared = require("./lib/Shared")
local Machines = require("./lib/Machines")
local Config = Shared("Config")
local FM = Shared("Util/FactoryMath")
local M = Config.Map
local F = Config.Factory
local Sq = Config.Squishies

local GRASS, GRASS_D, PATH, ROCK, ROCK_D, CREAM, INK, WHITE, STEEL_L = "#5CC95A", "#3E9E4A", "#F2D3A0", "#E0976A", "#B56F4E", "#FFF1DA", "#2B1B4A", "#FFFFFF", "#A9BAD6"

local function beltWidth(stage)
	return M.beltWidth(Sq.Types[stage].size)
end

return function(B, ctx)
	local CF, V3 = B.CF, B.V3
	local ws = ctx.workspace
	local plots = B.folder(ws, "Plots")
	local templates = B.folder(ctx.game:GetService("ServerStorage"), "Templates")

	local D, H = M.TerraceDepth, M.TerraceRise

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
		for _, s in { -1, 1 } do
			box(arch, "ArchPost", pcf, s * 10 - 1.2, -1, -6.2, s * 10 + 1.2, 13, -3.8, ROCK_D, "Slate")
		end
		local beam = box(arch, "ArchBeam", pcf, -12, 13, -6.4, 12, 16.5, -3.6, "#FF5C7A", "SmoothPlastic")
		local signPart = box(arch, "NameBoard", pcf, -8, 13.4, -6.6, 8, 16.1, -6.45, WHITE, "SmoothPlastic")
		B.surface(signPart, "Front", {
			name = "NameSign",
			ppu = 30,
			labels = { { name = "Owner", text = "Free plot", font = "FredokaOne", color = INK, pos = { 0.04, 0.08 }, size = { 0.92, 0.84 }, wrap = true } },
		})
		_ = beam
		-- the walk from the path onto terrace 1
		box(land, "EntryPath", pcf, -7, -1, -8, 7, 0.06, 2, PATH, "SmoothPlastic")

		------------------------------------------------------------ the hillside
		-- yard k: a flat grass yard at height (k-1)*H, then a grass ramp up to yard k+1. Under
		-- it all, the hill: rock sides broken up by faceted boulders, trees on the shoulders.
		local rand = B.rng(777) -- the same seed on every plot: identical hills
		local W = M.HalfWidth
		local S = M.SlopeDepth
		local function boulder(parent, cf0, x, y, z, size)
			local sx, sy, sz = size * (0.8 + rand() * 0.5), size * (0.6 + rand() * 0.5), size * (0.8 + rand() * 0.5)
			-- a squashed ball of soft grey-peach rock, half sunk into the slope
			return B.part(parent, {
				name = "Boulder",
				size = V3.new(sx, sy * 0.7, sz),
				cf = cf0 * CF.new(x, y, z) * CF.Angles(0, math.rad(rand() * 90), 0),
				shape = "Ball",
				color = if rand() < 0.5 then "#D9B49A" else "#C79A80",
				mat = "SmoothPlastic",
			})
		end
		local function mound(parent, cf0, x, y, z, w, h, color)
			return B.part(parent, { name = "Mound", size = V3.new(w, h, w * (0.7 + rand() * 0.5)), cf = cf0 * CF.new(x, y, z), shape = "Ball", color = color or GRASS, mat = "SmoothPlastic" })
		end

		for k = 1, M.TerraceCount do
			local st = F.Stages[k]
			local tcf = pcf * M.terraceLocal(k)
			local ground = -(k - 1) * H -- the valley floor in this yard's frame
			local yard = B.model(land, "Terrace" .. k)
			yard:SetAttribute("Stage", k)
			-- hill body under the yard, and the grass top
			box(yard, "Rock", tcf, -W, ground - 2, 0, W, -0.8, D, ROCK, "Slate")
			box(yard, "Grass", tcf, -W, -0.8, 0, W, 0, D, GRASS, "SmoothPlastic")
			-- walkway, catch field with its kerb
			box(yard, "Walkway", tcf, M.Field.x1 + 1, 0, 3, W - 1, 0.08, 13, PATH, "SmoothPlastic")
			local field = box(yard, "Field", tcf, M.Field.x0, 0, M.Field.z0, M.Field.x1, 0.06, M.Field.z1, GRASS_D, "SmoothPlastic")
			field:SetAttribute("CatchField", k)
			for _, side in { { M.Field.x0 - 0.8, M.Field.x0 }, { M.Field.x1, M.Field.x1 + 0.8 } } do
				box(yard, "FieldKerb", tcf, side[1], 0, M.Field.z0 - 0.8, side[2], 0.5, M.Field.z1 + 0.8, CREAM, "SmoothPlastic")
			end
			for _, zz in { { M.Field.z0 - 0.8, M.Field.z0 }, { M.Field.z1, M.Field.z1 + 0.8 } } do
				box(yard, "FieldKerb", tcf, M.Field.x0, 0, zz[1], M.Field.x1, 0.5, zz[2], CREAM, "SmoothPlastic")
			end
			-- from stage 2 up the machine area is a paved factory floor with safety lines
			if k >= 2 then
				box(yard, "FactoryFloor", tcf, M.Field.x1 + 2, 0, 13, W - 2, 0.1, D - 0.5, STEEL_L, "Concrete")
				for _, z in { 13.4, D - 0.9 } do
					box(yard, "SafetyLine", tcf, M.Field.x1 + 2, 0.1, z - 0.3, W - 2, 0.14, z + 0.3, "#FFD23F", "SmoothPlastic")
				end
			end
			-- the path from the walkway to the ramp
			box(yard, "PathUp", tcf, M.PathX[1], 0, 13, M.PathX[2], 0.18, D, PATH, "SmoothPlastic")

			-- the ramp up (to the next yard, or the summit): a grass wedge on a rock body, a
			-- paved path on top, rounded grass shoulders where it meets the sides
			local up = B.model(land, "Ramp" .. k)
			box(up, "Rock", tcf, -W, ground - 2, D, W, 0, D + S, ROCK, "Slate")
			B.wedge(up, "Slope", tcf * CF.new(0, H / 2, D + S / 2), V3.new(W * 2, H, S), GRASS, "SmoothPlastic")
			local pathLen = math.sqrt(S * S + H * H)
			local ang = math.atan2(H, S)
			B.part(up, { name = "RampPath", size = V3.new(M.PathX[2] - M.PathX[1], 0.3, pathLen + 0.6), cf = tcf * CF.new((M.PathX[1] + M.PathX[2]) / 2, H / 2 + 0.12, D + S / 2) * CF.Angles(-ang, 0, 0), color = PATH, mat = "SmoothPlastic" })
			for _, x in M.PathX do
				B.part(up, { name = "PathKerb", size = V3.new(0.7, 0.8, pathLen), cf = tcf * CF.new(x, H / 2 + 0.35, D + S / 2) * CF.Angles(-ang, 0, 0), color = CREAM, mat = "SmoothPlastic" })
			end

			-- the sides: invisible walls so nobody tumbles off, rock faces dressed with boulders
			for _, sx in { -1, 1 } do
				local inv = box(yard, "EdgeWall", tcf, sx * W - 1, 0, 0, sx * W + 1, 40, D + S, WHITE, "SmoothPlastic", { t = 1, cq = false })
				inv:SetAttribute("EdgeWall", true)
				-- the hill's flank: a grass wedge falling away from the yard to the valley, and a
				-- taller one beside the ramp (half a rise up; mounds hide the joins)
				local function flank(parent, h, z0, z1)
					if h <= 0.5 then
						return
					end
					local w = h * 1.4 + 6
					B.wedge(parent, "Flank", tcf * CF.new(sx * (W + w / 2), ground + h / 2, (z0 + z1) / 2) * CF.Angles(0, -sx * math.pi / 2, 0), V3.new(z1 - z0, h, w), GRASS, "SmoothPlastic")
					return w
				end
				local hy = (k - 1) * H
				flank(yard, hy, 0, D)
				-- beside the ramp: one flank wedge pitched to the ramp's angle, so its top edge runs
				-- up with the path in a single smooth slope (its foot sinks into the ground)
				local th = math.atan2(H, S)
				local hr = (hy + H) / math.cos(th) + 1
				local wr = hr * 1.4 + 6
				local len = math.sqrt(S * S + H * H) + 2
				B.wedge(up, "Flank",
					tcf * CF.new(sx * (W + wr / 2), ground + hy + H / 2 - hr / 2 * math.cos(th), D + S / 2 + hr / 2 * math.sin(th))
						* CF.Angles(-th, 0, 0) * CF.Angles(0, -sx * math.pi / 2, 0),
					V3.new(len, hr, wr), GRASS, "SmoothPlastic")
				if k > 1 then
					mound(yard, tcf, sx * (W + 3), 0, 0, 14, 9, GRASS)
				end
				mound(up, tcf, sx * (W + 3), H * 0.5, D + S * 0.5, 11, 7, GRASS_D)
				if wr and rand() < 0.6 then
					boulder(up, tcf, sx * (W + wr * 0.45), ground + (hy + H / 2) * 0.5, D + rand() * S, 5 + rand() * 4)
				end
				-- grass shoulders and a tree or two along the edge
				mound(up, tcf, sx * (W - 3), H * 0.45, D + S * 0.5, 9, 6)
				mound(yard, tcf, sx * (W - 2), 0, if sx < 0 then D - 2 else 20 + rand() * 10, 7, 4.5, GRASS_D)
				Machines.tree(B, yard, tcf * CF.new(sx * (W - 5), 0, D - 4 - rand() * 4), B.pick(rand, { GRASS_D, "#7CF25A", st.color }), 10 + rand() * 4)
			end
			-- bushes and flowers on the ramp
			for j = 1, 6 do
				local x = -W + 6 + rand() * (M.PathX[1] - 8 + W - 6)
				local z = D + 3 + rand() * (S - 6)
				local y = (z - D) / S * H
				mound(up, tcf, x, y, z, 3 + rand() * 2, 2.2 + rand(), if j % 3 == 0 then st.color else GRASS_D)
			end

			-- stage title: a hologram over the front of the yard (clients fill it from Title)
			-- high over the back of the catch field, readable from the ramp below
			local holo = box(yard, "StageHolo", tcf, -43, 15, D - 6, -42, 16, D - 5, WHITE, "SmoothPlastic", { t = 1, cc = false, cq = false, ct = false })
			holo:SetAttribute("Holo", st.name)
			holo:SetAttribute("HoloColor", st.color)
			holo:SetAttribute("HoloSize", 1.6)

			-- gate to the next yard: a hologram force field across the foot of the ramp. It
			-- stands until the gate item is bought.
			if k < M.TerraceCount then
				local nxt = F.Stages[k + 1]
				local gate = B.model(plot, "Gate" .. k)
				gate:SetAttribute("GateFor", FM.id(k, "gate"))
				local field = box(gate, "Bars", tcf, -W, 0, D + 0.4, W, 6, D + 0.8, nxt.color, "Neon", { t = 0.88, cc = false, cq = false })
				field:SetAttribute("ShutT", 0.88)
				for _, x in { M.PathX[1] - 1, M.PathX[2] + 1 } do
					box(gate, "GatePost", tcf, x - 0.8, 0, D - 0.4, x + 0.8, 10, D + 1.2, STEEL_L, "SmoothPlastic")
					local cap = box(gate, "Bars", tcf, x - 0.6, 10, D - 0.2, x + 0.6, 10.6, D + 1, nxt.color, "Neon")
					cap:SetAttribute("ShutT", 0)
				end
				local lock = box(gate, "LockSign", tcf, M.PathX[1], 12, D, M.PathX[2], 13, D + 1, WHITE, "SmoothPlastic", { t = 1, cc = false, cq = false, ct = false })
				lock:SetAttribute("ShutT", 1)
				lock:SetAttribute("Holo", "LOCKED: " .. nxt.name)
				lock:SetAttribute("HoloColor", nxt.color)
				lock:SetAttribute("HoloSize", 1.2)
				local wall = box(gate, "Barrier", tcf, -W, 0, D, W, 30, D + 2, WHITE, "SmoothPlastic", { t = 1 })
				wall:SetAttribute("Barrier", true)
			end
		end

		------------------------------------------------------------ summit lookout
		local scf = pcf * M.terraceLocal(M.TerraceCount + 1)
		local summit = B.model(land, "Summit")
		box(summit, "Rock", scf, -W, -(M.TerraceCount) * H - 2, 0, W, -0.8, M.SummitDepth, ROCK, "Slate")
		box(summit, "Deck", scf, -W, -0.8, 0, W, 0, M.SummitDepth, CREAM, "WoodPlanks")
		box(summit, "Rail", scf, -W, 0, M.SummitDepth - 1, W, 3, M.SummitDepth, "#FF5C7A", "SmoothPlastic")
		box(summit, "BackRock", scf, -W - 3, -4, M.SummitDepth, W + 3, 26, M.SummitDepth + 10, ROCK_D, "Slate")
		for _, sx in { -1, 1 } do
			local inv = box(summit, "EdgeWall", scf, sx * W - 1, 0, 0, sx * W + 1, 50, M.SummitDepth, WHITE, "SmoothPlastic", { t = 1, cq = false })
			inv:SetAttribute("EdgeWall", true)
			boulder(summit, scf, sx * (W + 4), -10, 12, 16)
		end
		for j = 1, 5 do
			mound(summit, scf, -W + 8 + j * 22, 26, M.SummitDepth + 6, 14, 10, "#FFFFFF")
		end
		-- a telescope and a flag in the owner's colour
		local tcf = scf * CF.new(0, 0, 12)
		B.part(summit, { name = "ScopeLeg", size = V3.new(0.6, 4, 0.6), cf = tcf * CF.new(0, 2, 0), color = "#5E6F94" })
		B.part(summit, { name = "Scope", size = V3.new(5, 1.4, 1.4), cf = tcf * CF.new(0, 4.4, 0) * CF.Angles(0, math.rad(90), math.rad(-15)), shape = "Cylinder", color = "#9B5CFF" })
		B.part(summit, { name = "FlagPole", size = V3.new(0.5, 16, 0.5), cf = scf * CF.new(-20, 8, 18), color = "#5E6F94" })
		local flag = B.part(summit, { name = "Flag", size = V3.new(6, 3.6, 0.2), cf = scf * CF.new(-16.8, 14, 18), color = "#FF5C7A" })
		flag:SetAttribute("OwnerColor", true)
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
		local sling = ctx.Assets:place(thr, "slingshot", lcf(M.ThrowPoint[1], M.ThrowPoint[2], 90) * CF.new(0, 0.6, 0), { scale = math.min(sc, 1.8), collide = false })
		sling.Name = "Model"
		-- the upgrade prompt (custom UI, held 0.5 s)
		local promptPart = thr:FindFirstChild("BadgeAnchor")
		local pp = B.prompt(promptPart, { name = "LevelPrompt", action = "Upgrade", object = st.thrower, hold = Config.Game.PromptHold, dist = 12, key = "E" })
		pp.Style = B.E.ProximityPromptStyle.Custom
		pp:SetAttribute("Stage", k)
		local pp10 = B.prompt(promptPart, { name = "LevelPrompt10", action = "Upgrade x10", object = st.thrower, hold = Config.Game.PromptHold, dist = 12, key = "R" })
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
		-- belt tiers
		local beltEnd = M.beltEnd(Sq.Types[k].size)
		for tier = 1, 3 do
			local parent = if tier == 1 then startParent else stageStash
			local bm = Machines.belt(B, parent, tcf * CF.new(0, 0, M.BeltZ), M.BeltX[1], beltEnd, tier, accent, width)
			tagItem(bm, if tier == 1 then "belt1" else "belt" .. tier)
			-- belt speed levels: a held E (x1) / R (x10) on the walkway side of the belt
			local anchor = box(bm, "UpgradeAnchor", tcf, M.BeltX[1] + 2, M.BeltTop + 1.5, M.BeltZ - width / 2 - 1.5, M.BeltX[1] + 3, M.BeltTop + 2.5, M.BeltZ - width / 2 - 0.5, WHITE, "SmoothPlastic", { t = 1, cc = false, cq = false, ct = false })
			for _, spec in { { "BeltPrompt", "Upgrade", "E", nil }, { "BeltPrompt10", "Upgrade x10", "R", "ButtonY" } } do
				local bp = B.prompt(anchor, { name = spec[1], action = spec[2], object = "Belt Speed", hold = Config.Game.PromptHold, dist = 11, key = spec[3] })
				bp.Style = B.E.ProximityPromptStyle.Custom
				if spec[4] then
					bp.GamepadKeyCode = B.E.KeyCode[spec[4]]
				end
				bp:SetAttribute("Stage", k)
			end
		end
		-- squeezers
		for tier = 1, 5 do
			local parent = if tier == 1 then startParent else stageStash
			local sq = Machines.squeezer(B, parent, lcf(M.Squeezer[1], M.Squeezer[2], 90), tier, accent, sc, width)
			tagItem(sq, if tier == 1 then "sqz1" else "sqz" .. tier)
		end
		-- upgraders
		for tier = 1, 3 do
			local up = Machines.upgrader(B, stageStash, lcf(M.UpgraderX[tier], M.BeltZ), tier, accent, sc, width)
			tagItem(up, "upg" .. tier)
		end
		-- building
		local bld = Machines.factory(B, stageStash, lcf(M.Building[1], M.Building[2]), k, accent, st.building, 1.5)
		tagItem(bld, "building")
		-- decor 1: a garden of round trees behind the hopper; decor 2: lamps + benches
		local garden = B.model(stageStash, "decor1")
		tagItem(garden, "decor1")
		garden.PrimaryPart = rootAt(garden, -11, 37)
		local leaves = { GRASS_D, accent, "#7CF25A" }
		for j, spot in { { -19, 36 }, { -14, 40 }, { -9, 35.5 }, { -4, 40 } } do
			Machines.tree(B, garden, lcf(spot[1], spot[2]), leaves[(j % #leaves) + 1], 9 + (j % 2) * 3)
		end
		local lamps = B.model(stageStash, "decor2")
		tagItem(lamps, "decor2")
		lamps.PrimaryPart = rootAt(lamps, 10, 2.2)
		for _, x in { -14, 6, 26 } do
			Machines.lamp(B, lamps, lcf(x, 2.2), accent)
		end
		Machines.bench(B, lamps, lcf(35, 3.4, 180), ROCK_D)
		Machines.bench(B, lamps, lcf(-4, 3.4, 180), ROCK_D)

	end

	-- one buy button: a white rim, a bright pad in the item's colour (the server sets it) and a
	-- faint hologram beam; clients float the item's name and price over it as a hologram
	local btn = B.model(templates, "Button")
	local rim = B.vcyl(btn, "Rim", 0, 0.25, 0, 5.4, 0.5, WHITE, "SmoothPlastic")
	B.vcyl(btn, "Glow", 0, 0.32, 0, 5.0, 0.5, "#FF5C7A", "Neon", { cc = false })
	B.vcyl(btn, "Pad", 0, 0.6, 0, 4.2, 0.5, "#FF5C7A", "SmoothPlastic", { cc = false })
	B.vcyl(btn, "Beam", 0, 2.4, 0, 3.6, 3.4, "#FF5C7A", "Neon", { t = 0.88, cc = false, cq = false, ct = false })
	local anchor = B.box(btn, "HoloAnchor", 0, 5.6, 0, 0.4, 0.4, 0.4, WHITE, "SmoothPlastic", { t = 1, cc = false, cq = false, ct = false })
	_ = anchor
	btn.PrimaryPart = rim
	print(("plots: %d, terraces each: %d"):format(M.PlotCount, M.TerraceCount))
end

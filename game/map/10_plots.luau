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

local GRASS, GRASS_D, PATH, ROCK, ROCK_D, CREAM, INK, WHITE = "#5CC95A", "#3E9E4A", "#F2D3A0", "#E0976A", "#B56F4E", "#FFF1DA", "#2B1B4A", "#FFFFFF"

local function beltWidth(stage)
	return M.beltWidth(Sq.Types[stage].size)
end

return function(B, ctx)
	local CF, V3 = B.CF, B.V3
	local ws = ctx.workspace
	local plots = B.folder(ws, "Plots")
	local templates = B.folder(ctx.game:GetService("ServerStorage"), "Templates")

	local D, H = M.TerraceDepth, M.TerraceRise
	local XL, XR = -M.HalfWidth, M.StairX[2]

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

		------------------------------------------------------------ terraces
		for k = 1, M.TerraceCount do
			local st = F.Stages[k]
			local tcf = pcf * M.terraceLocal(k)
			local bottom = -(k - 1) * H - 1.2
			local terrace = B.model(land, "Terrace" .. k)
			terrace:SetAttribute("Stage", k)
			-- rock body (its front face is the cliff above terrace k-1) + grass top
			box(terrace, "Rock", tcf, XL, bottom, 0, XR, -0.8, D, ROCK, "Slate")
			box(terrace, "Grass", tcf, XL + 0.02, -0.8, 0.02, M.HalfWidth - 0.02, 0, D - 0.02, GRASS, "SmoothPlastic")
			-- walkway strip, catch field (meadow) and the stairs landing
			box(terrace, "Walkway", tcf, M.Field.x1 + 1, 0, 3, M.HalfWidth - 1, 0.08, 13, PATH, "SmoothPlastic")
			local field = box(terrace, "Field", tcf, M.Field.x0, 0, M.Field.z0, M.Field.x1, 0.06, M.Field.z1, GRASS_D, "SmoothPlastic")
			field:SetAttribute("CatchField", k)
			for _, side in { { M.Field.x0 - 0.8, M.Field.x0 }, { M.Field.x1, M.Field.x1 + 0.8 } } do
				box(terrace, "FieldKerb", tcf, side[1], 0, M.Field.z0 - 0.8, side[2], 0.5, M.Field.z1 + 0.8, CREAM, "SmoothPlastic")
			end
			for _, zz in { { M.Field.z0 - 0.8, M.Field.z0 }, { M.Field.z1, M.Field.z1 + 0.8 } } do
				box(terrace, "FieldKerb", tcf, M.Field.x0, 0, zz[1], M.Field.x1, 0.5, zz[2], CREAM, "SmoothPlastic")
			end
			box(terrace, "StairLanding", tcf, M.HalfWidth, -0.8, 0, XR, 0, M.StairFrom, PATH, "SmoothPlastic")
			-- side walls (rock), with invisible walls above them
			box(terrace, "WallL", tcf, XL - 3, bottom, 0, XL, M.WallHeight, D, ROCK_D, "Slate")
			box(terrace, "WallR", tcf, XR, bottom, 0, XR + 3, M.WallHeight, D, ROCK_D, "Slate")
			for _, x in { XL - 1.5, XR + 1.5 } do
				local inv = box(terrace, "EdgeWall", tcf, x - 1.5, M.WallHeight, 0, x + 1.5, M.WallHeight + 40, D, WHITE, "SmoothPlastic", { t = 1, cq = false })
				inv:SetAttribute("EdgeWall", true)
			end
			-- stairs up to the next terrace (or the summit)
			local steps = 16
			local run = (D - M.StairFrom) / steps
			for s = 1, steps do
				local z0 = M.StairFrom + (s - 1) * run
				box(terrace, "Step", tcf, M.HalfWidth, 0, z0, XR, s * H / steps, z0 + run, if s % 2 == 0 then PATH else CREAM, "SmoothPlastic")
			end
			box(terrace, "StairRail", tcf, M.HalfWidth - 0.6, 0, M.StairFrom, M.HalfWidth, 3, D, "#FF5C7A", "SmoothPlastic")

			-- stage sign at the left of the walkway
			local post = box(terrace, "StageSignPost", tcf, -22.6, 0, 2.4, -21.8, 6.5, 3.2, ROCK_D, "WoodPlanks")
			_ = post
			local board = box(terrace, "StageSign", tcf, -26, 4, 2.2, -18.4, 7.4, 2.4, st.color, "SmoothPlastic")
			B.surface(board, "Front", {
				name = "Title",
				ppu = 40,
				labels = { { name = "Text", text = st.name, font = "FredokaOne", color = WHITE, stroke = 0, strokeColor = INK, pos = { 0.04, 0.1 }, size = { 0.92, 0.8 }, wrap = true } },
			})

			-- gate up to the next terrace: a barrier at the top of this terrace's stairs. It
			-- stands until the gate item is bought.
			if k < M.TerraceCount then
				local gate = B.model(plot, "Gate" .. k)
				gate:SetAttribute("GateFor", FM.id(k, "gate"))
				local ncf = pcf * M.terraceLocal(k + 1)
				for _, x in { M.HalfWidth + 0.2, XR - 0.2 } do
					box(gate, "GatePost", ncf, x - 0.7, 0, 0.3, x + 0.7, 9, 1.7, ROCK_D, "WoodPlanks")
				end
				box(gate, "GateTop", ncf, M.HalfWidth - 0.6, 9, 0.1, XR + 0.6, 10.4, 1.9, F.Stages[k + 1].color, "SmoothPlastic")
				local bars = box(gate, "Bars", ncf, M.HalfWidth + 0.9, 0, 0.8, XR - 0.9, 8.6, 1.2, INK, "SmoothPlastic", { t = 0.15 })
				_ = bars
				local lockSign = box(gate, "LockSign", ncf, M.HalfWidth + 1.5, 4.2, 0.6, XR - 1.5, 7.8, 0.75, WHITE, "SmoothPlastic")
				B.surface(lockSign, "Back", {
					name = "Lock",
					ppu = 40,
					labels = { { name = "Text", text = F.Stages[k + 1].name, font = "FredokaOne", color = INK, pos = { 0.04, 0.08 }, size = { 0.92, 0.84 }, wrap = true } },
				})
				local wall = box(gate, "Barrier", ncf, M.HalfWidth, 0, 0, XR, 30, 2, WHITE, "SmoothPlastic", { t = 1 })
				wall:SetAttribute("Barrier", true)
			end

		end

		------------------------------------------------------------ summit lookout
		local scf = pcf * M.terraceLocal(M.TerraceCount + 1)
		local summit = B.model(land, "Summit")
		box(summit, "Rock", scf, XL, -(M.TerraceCount) * H - 1.2, 0, XR, -0.8, M.SummitDepth, ROCK, "Slate")
		box(summit, "Deck", scf, XL + 0.02, -0.8, 0.02, XR - 0.02, 0, M.SummitDepth - 0.02, CREAM, "WoodPlanks")
		box(summit, "Rail", scf, XL, 0, M.SummitDepth - 1, XR, 3, M.SummitDepth, "#FF5C7A", "SmoothPlastic")
		box(summit, "BackRock", scf, XL - 3, 0, M.SummitDepth, XR + 3, 30, M.SummitDepth + 8, ROCK_D, "Slate")
		for _, x in { XL - 1.5, XR + 1.5 } do
			box(summit, "SummitWall", scf, x - 1.5, -(M.TerraceCount) * H - 1.2, 0, x + 1.5, 6, M.SummitDepth, ROCK_D, "Slate")
			local inv = box(summit, "EdgeWall", scf, x - 1.5, 6, 0, x + 1.5, 50, M.SummitDepth, WHITE, "SmoothPlastic", { t = 1, cq = false })
			inv:SetAttribute("EdgeWall", true)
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
		local bld = Machines.building(B, stageStash, lcf(M.Building[1], M.Building[2]), 16, 8, 6 + sc, accent, CREAM, ROCK_D)
		tagItem(bld, "building")
		local nameBoard = box(bld, "NameBoard", tcf, M.Building[1] - 4, 7.6 + sc, M.Building[2] - 4.95, M.Building[1] + 4, 9.2 + sc, M.Building[2] - 4.8, WHITE, "SmoothPlastic")
		B.surface(nameBoard, "Front", {
			name = "Name",
			ppu = 40,
			labels = { { name = "Text", text = st.building, font = "FredokaOne", color = INK, pos = { 0.03, 0.05 }, size = { 0.94, 0.9 }, wrap = true } },
		})
		-- decor 1: a garden of round trees behind the hopper; decor 2: lamps + benches
		local garden = B.model(stageStash, "decor1")
		tagItem(garden, "decor1")
		garden.PrimaryPart = rootAt(garden, 0, 34)
		local leaves = { GRASS_D, accent, "#7CF25A" }
		for j, spot in { { -8, 33 }, { -3, 36 }, { 2, 32.5 }, { 7, 36 } } do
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

	-- one buy button: a pad in the stage colour and a price board behind it (the server sets
	-- the colour, position and Item attribute; clients fill the board)
	local btn = B.model(templates, "Button")
	local rim = B.vcyl(btn, "Rim", 0, 0.25, 0, 5.2, 0.5, INK, "SmoothPlastic")
	local pad = B.vcyl(btn, "Pad", 0, 0.55, 0, 4.4, 0.5, "#FF5C7A", "SmoothPlastic", { cc = false })
	btn.PrimaryPart = rim
	B.box(btn, "BoardPost", 0, 1.8, 3.1, 0.5, 3.6, 0.5, ROCK_D, "WoodPlanks")
	local boardPart = B.box(btn, "Board", 0, 4.55, 2.85, 5.4, 2.7, 0.15, WHITE, "SmoothPlastic")
	B.surface(boardPart, "Front", {
		name = "Price",
		ppu = 36,
		labels = {
			{ name = "Name", text = "", font = "FredokaOne", color = INK, pos = { 0.05, 0.05 }, size = { 0.9, 0.42 }, wrap = true },
			{ name = "Cost", text = "", font = "FredokaOne", color = "#3E9E4A", pos = { 0.05, 0.5 }, size = { 0.9, 0.45 }, wrap = true },
		},
	})
	_ = pad
	print(("plots: %d, terraces each: %d"):format(M.PlotCount, M.TerraceCount))
end

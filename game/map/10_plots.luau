--!nocheck
-- 6 identical plots (DESIGN "Map") along the avenue: each a natural Terrain hill (written at
-- boot, Server/Terrain) with 8 factory yards cut in, joined by a winding road that is built one
-- stretch per unlocked stage, and a lookout on top. Machines are built once per stage as templates in
-- ServerStorage.Templates.Stage<k> (terrace origin at the world origin); the server clones what
-- each plot owns into place (`clone:PivotTo(terraceCFrame * template:GetPivot())`), plus one
-- generic buy button template.
local Shared = require("./lib/Shared")
local Machines = require("./lib/Machines")
local Config = Shared("Config")
local FM = Shared("Util/FactoryMath")
local Hill = Shared("Util/Hill")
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
			box(arch, "ArchPost", pcf, s * 10 - 1.2, -1, -4.2, s * 10 + 1.2, 13, -1.8, ROCK_D, "Slate")
		end
		box(arch, "ArchBeam", pcf, -12, 13, -4.4, 12, 16.5, -1.6, "#FF5C7A", "SmoothPlastic")
		local signPart = box(arch, "NameBoard", pcf, -8, 13.4, -4.6, 8, 16.1, -4.45, WHITE, "SmoothPlastic")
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
			box(yard, "Walkway", tcf, M.Field.x1 + 1, -0.4, 3, W - 1, 0.24, 13, PATH, "SmoothPlastic")
			local field = box(yard, "Field", tcf, M.Field.x0, -0.4, M.Field.z0, M.Field.x1, 0.22, M.Field.z1, GRASS_D, "SmoothPlastic")
			field:SetAttribute("CatchField", k)
			for _, side in { { M.Field.x0 - 0.8, M.Field.x0 }, { M.Field.x1, M.Field.x1 + 0.8 } } do
				box(yard, "FieldKerb", tcf, side[1], 0, M.Field.z0 - 0.8, side[2], 0.5, M.Field.z1 + 0.8, CREAM, "SmoothPlastic")
			end
			for _, zz in { { M.Field.z0 - 0.8, M.Field.z0 }, { M.Field.z1, M.Field.z1 + 0.8 } } do
				box(yard, "FieldKerb", tcf, M.Field.x0, 0, zz[1], M.Field.x1, 0.5, zz[2], CREAM, "SmoothPlastic")
			end
			-- from stage 2 up the machine area is a paved factory floor with safety lines
			if k >= 2 then
				box(yard, "FactoryFloor", tcf, M.Field.x1 + 2, -0.4, 13, W - 2, 0.26, M.TerraceDepth - 2, STEEL_L, "Concrete")
				for _, z in { 13.4, M.TerraceDepth - 2.4 } do
					box(yard, "SafetyLine", tcf, M.Field.x1 + 2, 0.2, z - 0.3, W - 2, 0.3, z + 0.3, "#FFD23F", "SmoothPlastic")
				end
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
				local s, x0, x1, z0, z1 = Hill.ramp(k)
				local xc = (x0 + x1) / 2
				local n = 8
				local seg = (z1 - z0) / n
				local ang = math.atan2(M.TerraceRise, z1 - z0)
				local yk = M.yardY(k)
				for j = 0, n - 1 do
					local zl = M.yardZ(k) + 0 + (j + 0.5) * seg -- plot-local z
					local y = Hill.rampY(k, zl) - yk
					local len = seg / math.cos(ang) + 0.1
					roadPiece(gate, tcf * CF.new(xc, y, zl - M.yardZ(k)) * CF.Angles(-ang, 0, 0), len, x1 - x0, true)
				end
				street(gate, k + 1, true, s)
				-- road works waiting at the foot of the climb: cones and a striped barrier
				local foot = tcf * CF.new(xc, 0, 1.5)
				local bar = B.part(gate, { name = "WorksBarrier", size = V3.new(x1 - x0 - 2, 1.2, 0.4), cf = foot * CF.new(0, 2.2, 0), color = "#FF8A3D", mat = "SmoothPlastic", cc = false })
				bar:SetAttribute("ShutT", 0)
				for _, dx in { -(x1 - x0) / 2 + 1.5, (x1 - x0) / 2 - 1.5 } do
					local cone = B.part(gate, { name = "Cone", size = V3.new(1.4, 2.6, 1.4), cf = foot * CF.new(dx, 1.3, 0), color = "#FF8A3D", mat = "SmoothPlastic", cc = false })
					cone:SetAttribute("ShutT", 0)
				end
				-- "LOCKED" over the next yard
				local ncf = pcf * M.terraceLocal(k + 1)
				local lock = box(gate, "LockSign", ncf, -1, 12, 20, 1, 13, 21, WHITE, "SmoothPlastic", { t = 1, cc = false, cq = false, ct = false })
				lock:SetAttribute("ShutT", 1)
				lock:SetAttribute("Holo", "LOCKED: " .. nxt.name)
				lock:SetAttribute("HoloColor", nxt.color)
				lock:SetAttribute("HoloSize", 1.4)
				_ = s
			end
		end

		-- trees on the hill: in woods and copses (where the noise says), off the yards and
		-- roads, on gentle ground, inside the plot's walls
		local trees = B.folder(land, "Trees")
		local placed, tries = 0, 0
		local leafy = { GRASS_D, "#4F9A3E", "#6BBE4A", GRASS_D, "#4F9A3E", "#FF9EC7" }
		while placed < 100 and tries < 4000 do
			tries += 1
			local x = (rand() * 2 - 1) * 155
			local z = -20 + rand() * (M.yardZ(M.TerraceCount) + 260)
			local wood = Hill.fbm(x + 900, z, 90, 2, 6.6)
			if wood > 0.05 and not Hill.isWorked(x, z, 9) then
				local h = hAt(x, z)
				local slope = math.max(math.abs(hAt(x + 3, z) - hAt(x - 3, z)), math.abs(hAt(x, z + 3) - hAt(x, z - 3))) / 6
				if h > 1.5 and slope < 0.75 then
					Machines.tree(B, trees, pcf * CF.new(x, h - 0.8, z), B.pick(rand, leafy), 10 + rand() * 9)
					placed += 1
				end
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

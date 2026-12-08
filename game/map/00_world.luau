--!nocheck
-- The valley (DESIGN "Map"): the avenue with the Squish Square hub and the spawn in the middle,
-- a driveway to each of the 6 plots, lamps, valley trees and the invisible edge. The ground,
-- hills and edge mountains are Terrain written at boot (Server/Terrain, Util/Hill).
local Shared = require("./lib/Shared")
local Machines = require("./lib/Machines")
local Line = require("./lib/Line")
local Config = Shared("Config")
local M = Config.Map
local Hill = Shared("Util/Hill")

local GRASS, GRASS_D, PATH, ROCK, ROCK_D, CREAM, INK = "#5CC95A", "#3E9E4A", "#F2D3A0", "#E0976A", "#B56F4E", "#FFF1DA", "#2B1B4A"

return function(B, ctx)
	local ws = ctx.workspace
	local CF, V3 = B.CF, B.V3
	local world = B.folder(ws, "World")
	Line.setAssets(ctx.Assets)
	-- real-looking grass: blades on the Terrain grass written at boot (yards and roads sit on
	-- LeafyGrass, which has none, so nothing pokes through the slabs)
	local terr = ws:FindFirstChildOfClass("Terrain")
	if terr then
		terr.Decoration = true
	end


	-- hub: hex plaza with a coral rim
	local hub = B.model(world, "Hub")
	local r = M.HubRadius
	for j = 0, 5 do
		local a = math.rad(j * 60 + 30)
		local w = r * 2 * math.tan(math.rad(30))
		B.part(hub, { name = "Plaza", size = V3.new(w + 0.05, 2.2, r), cf = CF.new(0, -0.9, 0) * CF.Angles(0, a, 0) * CF.new(0, 0, r / 2), color = CREAM, mat = "SmoothPlastic" })
		B.part(hub, { name = "Rim", size = V3.new(w + 1.6, 2.3, 1.6), cf = CF.new(0, -0.85, 0) * CF.Angles(0, a, 0) * CF.new(0, 0, r + 0.6), color = "#FF5C7A", mat = "SmoothPlastic" })
	end
	-- a checker of soft pink tiles in a ring
	for j = 0, 11 do
		local a = math.rad(j * 30 + 15)
		B.part(hub, { name = "Tile", size = V3.new(7, 0.1, 7), cf = CF.new(math.sin(a) * 34, 0.22, math.cos(a) * 34) * CF.Angles(0, a, 0), color = "#FFC2DA", mat = "SmoothPlastic", cc = false })
	end
	-- centre: a big round fountain with a squishy on top
	B.vcyl(hub, "FountainBase", 0, 0.9, 0, 22, 1.8, "#A9BAD6", "SmoothPlastic")
	-- (its top used to sit exactly on the base's top: the two faces z-fought into blue stripes,
	-- Rayyan: "fix that blue glitch in the middle"; now it stands proud of the stone)
	B.vcyl(hub, "FountainWater", 0, 1.9, 0, 19.5, 0.4, "#3EC5FF", "SmoothPlastic", { t = 0.2 })
	B.vcyl(hub, "FountainPillar", 0, 4, 0, 4, 6, "#FFF1DA", "SmoothPlastic")
	B.vcyl(hub, "FountainBowl", 0, 7.2, 0, 9, 1, "#FF5C7A", "SmoothPlastic")
	local blob = B.ball(hub, "StatueSquishy", 0, 10.2, 0, 7, "#FFB3C8", "SmoothPlastic")
	blob.Size = V3.new(7, 7, 7)
	for _, s in { -1, 1 } do
		B.ball(hub, "StatueEye", s * 1.3, 11, -3.05, 1, INK, "SmoothPlastic")
		B.ball(hub, "StatueBlush", s * 2.2, 10, -2.6, 1.1, "#FF5C7A", "SmoothPlastic", { t = 0.3 })
	end
	B.particles(B.part(hub, { name = "Spray", size = V3.new(1, 1, 1), cf = CF.new(0, 7.8, 0), t = 1, cc = false, cq = false, ct = false }), {
		name = "Spray", color = "#BFE8FF", size0 = 0.4, size1 = 1.2, rate = 10, speed0 = 6, speed1 = 9, spread = 25, accel = -14, life0 = 0.8, life1 = 1.2, alpha = 0.4,
	})

	-- the pet eggs (Rayyan, round 90: "eggs should be in the middle not per player, and add a
	-- robux one"): four eggs round the fountain on the diagonals, clear of the avenue and the
	-- driveways, each on its own round stage with a held prompt (Server/Pets) and its price and
	-- odds floating over it (Client/EggHatch). Cheapest by the spawn, the Robux egg opposite.
	do
		local pod = B.model(hub, "EggPodium")
		local R = M.EggRingRadius
		for i, e in Config.Pets.Eggs do
			local a = math.rad(M.EggRingAngles[i])
			local x, z = math.sin(a) * R, math.cos(a) * R
			-- face the fountain: the stand's front (-Z) looks at the middle
			local ccf = CF.lookAt(B.V3.new(x, 0.2, z), B.V3.new(0, 0.2, 0))
			local stand = B.model(pod, "Egg" .. i)
			stand:SetAttribute("Egg", i)
			B.vcyl(stand, "Stage", x, 0.65, z, 15, 0.9, "#FFE3F0", "SmoothPlastic")
			B.vcyl(stand, "StageTrim", x, 0.5, z, 16.4, 0.6, e.accent, "SmoothPlastic")
			local top = ccf * CF.new(0, 0.9, 0) -- the stage's top
			local ped = ctx.Assets:place(stand, "egg_pedestal", top, { scale = 1.8, colors = { Accent = e.accent } })
			ped.Name = "Pedestal"
			local eg = ctx.Assets:place(stand, "pet_egg", top * CF.new(0, 3.25 * 1.8, 0) * CF.Angles(0, math.rad(20), 0), { scale = 3.4, collide = false, colors = { Shell = e.color, Spot = e.accent } })
			eg.Name = "Egg"
			local anchor = B.part(stand, { name = "PromptAnchor", size = V3.new(1, 1, 1), cf = top * CF.new(0, 4, -4.5), t = 1, cc = false, cq = false, ct = false })
			local pp = B.prompt(anchor, { name = "EggPrompt", action = if e.product then "Buy" else "Hatch", object = e.name, hold = 0.5, dist = 11 })
			pp:SetAttribute("Egg", i)
		end
	end

	-- the Robux shop and the all-time boards (Rayyan: "add a micro transaction robux shop in
	-- there with a leaderboard too"; then "make the leaderboard playtime and money"). On the plaza's
	-- points either side of the walk to the middle plots: the shop by the spawn, the boards
	-- opposite. Each faces the fountain. The prompt opens the store (Client/HubShop); the boards'
	-- rows are written by Server/Boards.
	do
		local function facing(x, z)
			return CF.lookAt(V3.new(x, 0.2, z), V3.new(x * 0.4, 0.2, 0))
		end
		-- the shop: a little candy storefront (Rayyan: "make the robux shop a proper shop looking
		-- thing"). Built from parts so it needs no upload. Local space: front = -Z (to the
		-- fountain), 17 wide, 11 deep, 12 to the roof line.
		local shop = B.model(hub, "RobuxShop")
		local scf = facing(M.ShopAt[1], M.ShopAt[2])
		local function at(name, x, y, z, sx, sy, sz, color, mat, extra)
			local o = extra or {}
			o.name, o.size, o.cf, o.color, o.mat = name, V3.new(sx, sy, sz), scf * CF.new(x, y, z) * (o.rot or CF.new()), color, mat or "SmoothPlastic"
			o.rot = nil
			return B.part(shop, o)
		end
		local PINK, CORAL, MINT, GOLD, WHITE, GLASS = "#FF8FB8", "#FF5C7A", "#9EE8C8", "#FFD23F", "#FFFFFF", "#BFE8FF"
		local FW = 8 -- half width
		-- floor, front step
		at("Floor", 0, 0.3, 0, FW * 2 + 1, 0.6, 11, CREAM)
		at("Step", 0, 0.2, -6.4, 7, 0.4, 2, CREAM)
		-- walls: back, sides (pink), and the front around the windows and door
		at("Back", 0, 6.6, 4.6, FW * 2, 12, 0.8, PINK)
		for _, sx in { -1, 1 } do
			at("Side", sx * (FW - 0.4), 6.6, 0, 0.8, 12, 10, PINK)
			at("Pillar", sx * (FW - 0.6), 6.6, -5.2, 1.6, 12.4, 1.2, CORAL)
			-- window: mint sill wall under it, frame, glass, a white cross bar
			local wx = sx * 4.6
			at("Wainscot", wx, 1.6, -4.8, 5, 2.6, 0.6, MINT)
			at("Sill", wx, 3.0, -5.15, 5.4, 0.3, 1, WHITE)
			at("Window", wx, 5.4, -4.8, 4.6, 4.6, 0.2, GLASS, "Glass", { t = 0.55 })
			at("WinTop", wx, 7.85, -4.9, 5, 0.4, 0.5, WHITE)
			at("WinSide", wx - 2.4, 5.4, -4.9, 0.3, 4.8, 0.5, WHITE)
			at("WinSide", wx + 2.4, 5.4, -4.9, 0.3, 4.8, 0.5, WHITE)
			at("WinBar", wx, 5.4, -4.9, 0.2, 4.6, 0.3, WHITE)
			-- a lantern on each corner pillar
			at("Lantern", sx * (FW - 0.6), 6.4, -6.2, 0.8, 1.1, 0.8, "#FFE9A8", "Neon")
			at("LanternCap", sx * (FW - 0.6), 7.05, -6.2, 1.0, 0.25, 1.0, INK)
			at("LanternArm", sx * (FW - 0.6), 7.3, -5.95, 0.2, 0.2, 0.7, INK)
		end
		-- door: frame, two glass leaves with gold handles
		at("DoorTop", 0, 8.1, -4.9, 4.6, 0.6, 0.6, WHITE)
		for _, sx in { -1, 1 } do
			at("DoorPost", sx * 2.15, 4.2, -4.9, 0.4, 7.8, 0.6, WHITE)
			at("Door", sx * 0.97, 4.0, -4.75, 1.9, 7.2, 0.2, GLASS, "Glass", { t = 0.45 })
			at("Handle", sx * 0.3, 4.0, -4.95, 0.15, 1.2, 0.15, GOLD, "SmoothPlastic")
		end
		-- the wall band over the windows and the name board
		at("Band", 0, 8.75, -4.8, FW * 2 - 3.2, 0.7, 0.6, PINK)
		at("SignFrame", 0, 10.4, -5.0, FW * 2 - 1.4, 2.8, 0.6, GOLD)
		local sign = at("Sign", 0, 10.4, -5.35, FW * 2 - 2.2, 2.2, 0.1, INK)
		B.surface(sign, "Front", { name = "Name", ppu = 60, lit = false, labels = {
			{ text = "ROBUX SHOP", color = GOLD, pos = { 0.04, 0.08 }, size = { 0.92, 0.84 } },
		} })
		-- roof: a slab with a cornice and a striped parapet
		at("Roof", 0, 12.2, 0, FW * 2 + 0.6, 0.5, 11, CREAM)
		at("Cornice", 0, 11.95, -5.4, FW * 2 + 1.2, 0.5, 0.8, WHITE)
		for i = 0, 7 do
			at("Parapet", -FW + 1 + i * 2, 12.95, -5.3, 2, 1.0, 0.6, if i % 2 == 0 then CORAL else WHITE)
		end
		-- a striped awning over each window (a wedge: high on the wall, low out front)
		for _, sx in { -1, 1 } do
			for i = 0, 4 do
				local x = sx * 4.6 - 2.2 + i * 1.1
				local c = if i % 2 == 0 then CORAL else WHITE
				B.wedge(shop, "Awning", scf * CF.new(x, 8.7, -6.35), V3.new(1.1, 1.1, 2.6), c, "SmoothPlastic")
				at("Valance", x, 7.9, -7.6, 1.1, 0.5, 0.15, c)
			end
		end
		-- inside, seen through the glass: a counter, shelves of glowing treats, a light
		at("Counter", 0, 2.1, 2.2, 9, 3, 1.6, CORAL)
		at("CounterTop", 0, 3.7, 2.2, 9.4, 0.25, 1.9, CREAM)
		local treats = { "#FF8FB8", "#7CF25A", "#3EC5FF", "#FFD23F", "#B98CFF", "#FF9F45" }
		for row, y in { 5.2, 7.4 } do
			at("Shelf", 0, y, 3.9, FW * 2 - 2.4, 0.25, 1.2, "#C98B5E")
			for i = 0, 9 do
				local x = -6 + i * (12 / 9)
				local c = treats[(i + row * 3) % #treats + 1]
				if i % 2 == 0 then
					B.part(shop, { name = "Treat", shape = "Ball", size = V3.new(0.9, 0.9, 0.9), cf = scf * CF.new(x, y + 0.57, 3.9), color = c, mat = "Neon" })
				else
					at("Treat", x, y + 0.5, 3.9, 0.8, 0.75, 0.8, c, "SmoothPlastic")
				end
			end
		end
		for _, sx in { -1, 1 } do
			-- a gold coin stack on each end of the counter
			for k = 0, 2 do
				B.part(shop, { name = "Coin", size = V3.new(0.25, 1.2, 1.2), cf = scf * CF.new(sx * 3.4, 3.95 + k * 0.26, 2.2) * CF.Angles(0, 0, math.rad(90)), class = "Part", shape = "Cylinder", color = GOLD, mat = "SmoothPlastic" })
			end
		end
		local glow = at("Glow", 0, 11, 0, 1, 0.2, 1, CREAM, nil, { t = 1, cc = false, cq = false, ct = false })
		B.light(glow, "PointLight", { color = "#FFE2B0", brightness = 1.4, range = 14 })
		-- a big gold coin on the roof (Client/HubShop spins and pulses it)
		local coin = B.part(shop, { name = "RoofCoin", size = V3.new(0.7, 4, 4), cf = scf * CF.new(0, 15.6, -3.5) * CF.Angles(0, math.rad(90), 0), shape = "Cylinder", color = GOLD, mat = "SmoothPlastic", cc = false })
		B.part(shop, { name = "RoofCoinFace", size = V3.new(0.8, 2.8, 2.8), cf = coin.CFrame, shape = "Cylinder", color = "#FFE98A", mat = "Neon", cc = false })
		at("CoinStand", 0, 13.2, -3.5, 0.5, 1.4, 0.5, INK)
		local anchor = at("PromptAnchor", 0, 4.5, -6.5, 1, 1, 1, CREAM, nil, { t = 1, cc = false, cq = false, ct = false })
		B.prompt(anchor, { name = "ShopPrompt", action = "Shop", object = "Robux Shop", dist = 12 })

		local boards = B.model(hub, "Boards")
		for _, def in { { "Money", "MOST MONEY", "#7CF25A", M.BoardsAt[1] }, { "Playtime", "MOST PLAYTIME", "#3EC5FF", M.BoardsAt[2] } } do
			local key, title, color, at = def[1], def[2], def[3], def[4]
			local bcf = facing(at[1], at[2])
			local m = B.model(boards, key)
			m:SetAttribute("Board", key)
			for _, sx in { -7.4, 7.4 } do
				B.part(m, { name = "Post", size = V3.new(1, 15, 1), cf = bcf * CF.new(sx, 7.5, 0.4), color = "#FF5C7A", mat = "SmoothPlastic" })
				B.part(m, { name = "PostCap", size = V3.new(1.6, 0.6, 1.6), cf = bcf * CF.new(sx, 15.3, 0.4), color = "#FFD23F", mat = "SmoothPlastic" })
			end
			B.part(m, { name = "Frame", size = V3.new(14.6, 12.6, 0.6), cf = bcf * CF.new(0, 8.6, 0.4), color = color, mat = "SmoothPlastic" })
			local panel = B.part(m, { name = "Panel", size = V3.new(13.6, 11.6, 0.2), cf = bcf * CF.new(0, 8.6, 0.05), color = INK, mat = "SmoothPlastic" })
			B.surface(panel, "Front", { name = "Title", ppu = 40, lit = false, labels = {
				{ text = title, color = color, pos = { 0.04, 0.02 }, size = { 0.92, 0.13 } },
			} })
		end
	end

	-- spawn (players are sent to their own plot once their save loads)
	local spawn = B.I.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = V3.new(8, 0.4, 8)
	spawn.CFrame = CF.new(0, 0.1, -20)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	spawn.Parent = hub
	B.partCount += 1

	-- the avenue along X, lamps both sides, and a driveway up to each plot's arch
	local ax = M.WorldHalf[1] - 50
	local AW = M.AvenueHalfWidth
	B.part(hub, { name = "Avenue", size = V3.new(ax * 2, 2, AW * 2), cf = CF.new(0, -0.9, 0), color = PATH, mat = "SmoothPlastic" })
	for _, sz in { -1, 1 } do
		B.part(hub, { name = "AvenueKerb", size = V3.new(ax * 2, 1.6, 1), cf = CF.new(0, -0.3, sz * (AW + 0.5)), color = CREAM, mat = "SmoothPlastic", cc = false })
		for x = -ax + 20, ax - 20, 44 do
			if math.abs(x) > M.HubRadius + 6 then
				Machines.lamp(B, hub, CF.new(x, 0, sz * (AW + 3)) * CF.Angles(0, if sz > 0 then math.pi else 0, 0), "#FFD23F")
			end
		end
	end
	for i = 1, M.PlotCount do
		local sd = M.plotSide(i)
		local z0 = if math.abs(M.plotX(i)) < 1 then M.HubRadius - 2 else AW
		local len = M.PlotFront - 6 - z0
		B.part(hub, { name = "Driveway", size = V3.new(14, 2, len), cf = CF.new(M.plotX(i), -0.9, sd * (z0 + len / 2)), color = PATH, mat = "SmoothPlastic" })
	end

	-- trees along the avenue's verges and in front of the hills: off the roads and the walls
	local rand = B.rng(424242)
	local trees = B.folder(world, "Trees")
	local leaves = { GRASS_D, "#6BBE4A", "#FF9EC7", "#8FE3C0", "#FFC2DE" }
	local placed = 0
	for _ = 1, 1500 do
		if placed >= 70 then
			break
		end
		local x = (rand() * 2 - 1) * (M.WorldHalf[1] - 30)
		local z = (rand() * 2 - 1) * (M.PlotFront + 30)
		local clear = Hill.valleyDist(x, z) > 10 and math.abs(z) > M.AvenueHalfWidth + 9
		for _, wx in M.WallX do
			if math.abs(math.abs(x) - wx) < 12 then
				clear = false
			end
		end
		for i = 1, M.PlotCount do
			local lx, lz = M.toLocal(i, x, z)
			if lz > -24 and math.abs(lx) < M.RoadHalf + 10 then
				clear = false -- the plot's arch and first street
			end
		end
		if clear then
			local h = Hill.height(x, z)
			Machines.tree(B, trees, CF.new(x, h - 0.6, z), B.pick(rand, leaves), 10 + rand() * 8)
			placed += 1
		end
	end

	-- hedges between neighbouring plots (critic: the big wall "swamps the skyline"): a low,
	-- clipped hedge from the avenue's verge up into the mountains, following the valley floor,
	-- with a candy-cane post every few segments
	local walls = B.folder(world, "PlotWalls")
	local WH, SEG, TH = M.WallHeight, 24, 6
	local HEDGE, HEDGE_L, POST, CAP = "#F0BE90", "#FF8CC1", "#FFFFFF", "#FF5FA8" -- biscuit wall, pink icing (critics: the grass hedge read as a dark slab)
	for _, sz in { -1, 1 } do
		for _, wxa in M.WallX do
			for _, sx in { -1, 1 } do
				local x = sx * wxa
				local wall = B.model(walls, "PlotWall")
				wall:SetAttribute("PlotWall", true)
				local z = M.AvenueHalfWidth + 9
				local n = 0
				while z < M.WorldHalf[2] - 10 do
					local zc = z + SEG / 2
					local lo, hi = math.huge, -math.huge
					for _, dz in { -SEG / 2, -SEG / 4, 0, SEG / 4, SEG / 2 } do
						for _, dx in { -TH / 2, 0, TH / 2 } do
							local h = Hill.height(x + dx, sz * (zc + dz))
							lo, hi = math.min(lo, h), math.max(hi, h)
						end
					end
					local mid = Hill.height(x, sz * zc)
					if mid > 170 then
						break -- into the mountains
					end
					local top = math.max(mid + WH, hi + 5)
					local bot = lo - 6
					B.part(wall, { name = "Hedge", size = V3.new(TH, top - bot, SEG + 0.1), cf = CF.new(x, (top + bot) / 2, sz * zc), color = HEDGE, mat = "SmoothPlastic" })
					B.part(wall, { name = "HedgeTop", size = V3.new(TH + 0.8, 1.6, SEG + 0.1), cf = CF.new(x, top + 0.5, sz * zc), color = HEDGE_L, mat = "SmoothPlastic" })
					if n % 3 == 0 then
						local tt = top + 5
						B.vcyl(wall, "Post", x, (tt + bot) / 2, sz * z, 3.2, tt - bot, POST, "SmoothPlastic")
						B.ball(wall, "PostCap", x, tt + 0.8, sz * z, 3.6, CAP, "SmoothPlastic")
					end
					n += 1
					z += SEG
				end
			end
		end
	end

	-- invisible edge: four walls inside the edge mountains
	local edge = B.folder(world, "EdgeWalls")
	local hx, hz = M.WorldHalf[1], M.WorldHalf[2]
	for _, w in { { hx, 0, 4, hz * 2 }, { -hx, 0, 4, hz * 2 }, { 0, hz, hx * 2, 4 }, { 0, -hz, hx * 2, 4 } } do
		local p = B.part(edge, { name = "EdgeWall", size = V3.new(w[3], 500, w[4]), cf = CF.new(w[1], 240, w[2]), t = 1, cq = false })
		p:SetAttribute("EdgeWall", true)
	end
end

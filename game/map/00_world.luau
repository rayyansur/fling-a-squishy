--!nocheck
-- The valley (DESIGN "Map"): the avenue with the Squish Square hub and the spawn in the middle,
-- a driveway to each of the 6 plots, lamps, valley trees and the invisible edge. The ground,
-- hills and edge mountains are Terrain written at boot (Server/Terrain, Util/Hill).
local Shared = require("./lib/Shared")
local Machines = require("./lib/Machines")
local Config = Shared("Config")
local M = Config.Map
local Hill = Shared("Util/Hill")

local GRASS, GRASS_D, PATH, ROCK, ROCK_D, CREAM, INK = "#5CC95A", "#3E9E4A", "#F2D3A0", "#E0976A", "#B56F4E", "#FFF1DA", "#2B1B4A"

return function(B, ctx)
	local ws = ctx.workspace
	local CF, V3 = B.CF, B.V3
	local world = B.folder(ws, "World")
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
	B.vcyl(hub, "FountainWater", 0, 1.6, 0, 19.5, 0.4, "#3EC5FF", "SmoothPlastic", { t = 0.2 })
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
	local leaves = { GRASS_D, "#4F9A3E", "#6BBE4A", GRASS_D, "#FF9EC7" }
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
			if lz > -14 and math.abs(lx) < M.RoadHalf + 10 then
				clear = false -- the plot's arch and first street
			end
		end
		if clear then
			local h = Hill.height(x, z)
			Machines.tree(B, trees, CF.new(x, h - 0.6, z), B.pick(rand, leaves), 10 + rand() * 8)
			placed += 1
		end
	end

	-- big stone walls between neighbouring plots, from the avenue's verge up into the
	-- mountains, following the valley floor: battlements on top, a tower every few segments
	local walls = B.folder(world, "PlotWalls")
	local WH, SEG, TH = M.WallHeight, 24, 7
	-- candy walls (DESIGN "Art direction": a sweet world, not a castle): cream body, striped caps
	local STONE, STONE_D, CAP, CANDY = "#FCE6D2", "#FF9CC8", "#FFFFFF", "#FF5FA8"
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
					local top = math.max(mid + WH, hi + 10)
					local bot = lo - 6
					local cf = CF.new(x, (top + bot) / 2, sz * zc)
					B.part(wall, { name = "Wall", size = V3.new(TH, top - bot, SEG + 0.1), cf = cf, color = STONE, mat = "SmoothPlastic" })
					B.part(wall, { name = "WallCap", size = V3.new(TH + 1.4, 1.2, SEG + 0.1), cf = CF.new(x, top + 0.6, sz * zc), color = CAP, mat = "SmoothPlastic" })
					for j, m in { -SEG / 4, SEG / 4 } do
						B.part(wall, { name = "Merlon", size = V3.new(TH + 1, 3.4, 5), cf = CF.new(x, top + 2.9, sz * (zc + m)), color = if j == 1 then CANDY else CAP, mat = "SmoothPlastic" })
					end
					if n % 4 == 0 then
						local tt = top + 8
						B.part(wall, { name = "Tower", size = V3.new(TH + 6, tt - bot, 11), cf = CF.new(x, (tt + bot) / 2, sz * z), color = STONE_D, mat = "SmoothPlastic" })
						B.part(wall, { name = "TowerCap", size = V3.new(TH + 8, 1.4, 13), cf = CF.new(x, tt + 0.7, sz * z), color = CAP, mat = "SmoothPlastic" })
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

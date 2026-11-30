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
	-- smooth cartoon grass: no grass blades on the Terrain written at boot
	local terr = ws:FindFirstChildOfClass("Terrain")
	if terr then
		terr.Decoration = false
	end


	-- hub: hex plaza with a coral rim
	local hub = B.model(world, "Hub")
	local r = M.HubRadius
	for j = 0, 5 do
		local a = math.rad(j * 60 + 30)
		local w = r * 2 * math.tan(math.rad(30))
		B.part(hub, { name = "Plaza", size = V3.new(w + 0.05, 1.2, r), cf = CF.new(0, -0.4, 0) * CF.Angles(0, a, 0) * CF.new(0, 0, r / 2), color = CREAM, mat = "SmoothPlastic" })
		B.part(hub, { name = "Rim", size = V3.new(w + 1.6, 1.3, 1.6), cf = CF.new(0, -0.35, 0) * CF.Angles(0, a, 0) * CF.new(0, 0, r + 0.6), color = "#FF5C7A", mat = "SmoothPlastic" })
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
	local ax = M.WorldHalf[1] - 20
	local AW = M.AvenueHalfWidth
	B.part(hub, { name = "Avenue", size = V3.new(ax * 2, 1, AW * 2), cf = CF.new(0, -0.4, 0), color = PATH, mat = "SmoothPlastic" })
	for _, sz in { -1, 1 } do
		B.part(hub, { name = "AvenueKerb", size = V3.new(ax * 2, 0.6, 1), cf = CF.new(0, 0.2, sz * (AW + 0.5)), color = CREAM, mat = "SmoothPlastic", cc = false })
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
		B.part(hub, { name = "Driveway", size = V3.new(14, 1, len), cf = CF.new(M.plotX(i), -0.4, sd * (z0 + len / 2)), color = PATH, mat = "SmoothPlastic" })
	end

	-- trees in the valley: off the avenue, the driveways and the hills
	local rand = B.rng(424242)
	local trees = B.folder(world, "Trees")
	local leaves = { GRASS_D, "#7CF25A", "#FF9EC7", "#FFD23F" }
	local placed = 0
	for _ = 1, 900 do
		if placed >= 80 then
			break
		end
		local x = (rand() * 2 - 1) * (M.WorldHalf[1] - 30)
		local z = (rand() * 2 - 1) * (M.WorldHalf[2] - 30)
		local clear = math.abs(z) > AW + 10 and math.sqrt(x * x + z * z) > M.HubRadius + 12
		for i = 1, M.PlotCount do
			if math.abs(x - M.plotX(i)) < 16 and z * M.plotSide(i) > 0 and math.abs(z) < M.PlotFront + 4 then
				clear = false
			end
		end
		if clear then
			local h = Hill.height(x, z)
			local hasHill = #Hill.plotsNear(x, z) > 0
			if h < 3 and (not hasHill or h < 0.5) then
				Machines.tree(B, trees, CF.new(x, h - 0.6, z), B.pick(rand, leaves), 9 + rand() * 7)
				placed += 1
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

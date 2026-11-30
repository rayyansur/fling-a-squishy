--!nocheck
-- The valley (DESIGN "Map"): ground, the Squish Square hub with the spawn, paths to the 6 plots,
-- trees between plots and a ring of mountains closing the edge.
local Shared = require("./lib/Shared")
local Machines = require("./lib/Machines")
local Config = Shared("Config")
local M = Config.Map

local GRASS, GRASS_D, PATH, ROCK, ROCK_D, CREAM, INK = "#5CC95A", "#3E9E4A", "#F2D3A0", "#E0976A", "#B56F4E", "#FFF1DA", "#2B1B4A"

-- is a valley point inside (or next to) a plot's footprint?
local function nearPlot(x, z, margin)
	for i = 1, M.PlotCount do
		local a = M.plotAngle(i)
		-- plot-local coords: rotate back
		local lx = x * math.cos(a) - z * math.sin(a)
		local lz = x * math.sin(a) + z * math.cos(a) - M.PlotDistance
		if lx > -M.HalfWidth - margin and lx < M.HalfWidth + margin and lz > -30 and lz < M.Stride * M.TerraceCount + M.SummitDepth + margin then
			return true
		end
	end
	return false
end

return function(B, ctx)
	local ws = ctx.workspace
	local CF, V3 = B.CF, B.V3
	local world = B.folder(ws, "World")

	-- ground: a big grass disc a little below the hub
	B.part(world, { name = "Ground", size = V3.new(4, M.WorldRadius * 2 + 300, M.WorldRadius * 2 + 300), cf = CF.new(0, -3, 0) * CF.Angles(0, 0, math.rad(90)), shape = "Cylinder", color = GRASS, mat = "Grass" })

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

	-- paths from the plaza to each plot, and a signpost at each
	for i = 1, M.PlotCount do
		local a = M.plotAngle(i)
		local len = M.PlotDistance - r + 2
		local mid = CF.Angles(0, a, 0) * CF.new(0, -0.95, r + len / 2 - 1)
		B.part(hub, { name = "Path", size = V3.new(14, 0.2, len), cf = mid, color = PATH, mat = "SmoothPlastic" })
		for _, s in { -1, 1 } do
			for j = 1, 3 do
				local lamp = CF.Angles(0, a, 0) * CF.new(s * 9, -1, r + j * len / 4)
				Machines.lamp(B, hub, lamp, "#FFD23F")
			end
		end
	end

	-- trees in the valley between plots (deterministic)
	local rand = B.rng(424242)
	local trees = B.folder(world, "Trees")
	local leaves = { GRASS_D, "#7CF25A", "#FF9EC7", "#FFD23F" }
	local placed = 0
	for _ = 1, 400 do
		if placed >= 70 then
			break
		end
		local a = rand() * math.pi * 2
		local d = 70 + rand() * (M.WorldRadius - 110)
		local x, z = math.sin(a) * d, math.cos(a) * d
		if not nearPlot(x, z, 14) and d > M.HubRadius + 14 then
			Machines.tree(B, trees, CF.new(x, -1, z), B.pick(rand, leaves), 9 + rand() * 7)
			placed += 1
		end
	end

	-- the mountain ring closing the edge
	local ring = B.folder(world, "Mountains")
	local n = 44
	for j = 0, n - 1 do
		local a = (j + 0.5) / n * math.pi * 2
		local d = M.WorldRadius + 50 + rand() * 30
		local h = 120 + rand() * 90
		local w = 130 + rand() * 40
		B.part(ring, { name = "Peak", size = V3.new(w, h, 90), cf = CF.new(math.sin(a) * d, h / 2 - 20, math.cos(a) * d) * CF.Angles(0, a, 0) * CF.Angles(math.rad(-12 - rand() * 10), math.rad(rand() * 30 - 15), 0), color = if j % 2 == 0 then ROCK else ROCK_D, mat = "Slate" })
		B.part(ring, { name = "Snow", size = V3.new(w * 0.45, 14, 40), cf = CF.new(math.sin(a) * (d - 8), h - 22, math.cos(a) * (d - 8)) * CF.Angles(0, a, 0) * CF.Angles(math.rad(-15), 0, 0), color = "#FFFFFF", mat = "SmoothPlastic" })
	end
	-- invisible edge: a ring of walls well inside the mountains
	local edge = B.folder(world, "EdgeWalls")
	for j = 0, 31 do
		local a = j / 32 * math.pi * 2
		local p = B.part(edge, { name = "EdgeWall", size = V3.new(160, 300, 4), cf = CF.new(math.sin(a) * M.WorldRadius, 140, math.cos(a) * M.WorldRadius) * CF.Angles(0, a, 0), t = 1, cq = false })
		p:SetAttribute("EdgeWall", true)
	end
end

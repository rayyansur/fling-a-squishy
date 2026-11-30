--!strict
-- The shape of the land (DESIGN "Map"), pure maths shared by the server's terrain writer and the
-- map build (which stands trees, walls and lamps on it). Each plot is one natural hill: a broad
-- ridge climbing away from the avenue into the mountains, its flanks falling to a valley half
-- way to the next plot (where a stone wall runs). The land is fractal Perlin noise (fBm) on a
-- domain-warped grid, so spurs and gullies wander like real hillsides instead of repeating.
-- Cut into each hill, exactly level: the 8 factory yards, a street in front of each, and the road
-- climbing beside each yard to the next street (Config/Map). The cuts blend into the hill over a
-- few studs, so they read as banks. The avenue, hub and driveways are sunk a little into the
-- valley floor so their slabs never z-fight the ground. Edge mountains are ridged noise.
local Map = require(script.Parent.Parent.Config).Map

local Hill = {}

local W = Map.HalfWidth
local D = Map.TerraceDepth
local SD = Map.StreetDepth
local R = Map.TerraceRise
local STRIDE = Map.Stride
local N = Map.TerraceCount
local RAMP0, RAMP1 = Map.Ramp[1], Map.Ramp[2]
local ROAD_BED = 0.5 -- the road's terrain sits this far under the road slabs
local Z_TOP = Map.yardZ(N) + D + 20 -- just behind the last yard; the hill climbs on to its crest
local CORE = RAMP1 + 6 -- the hill keeps its full height out to here
local FLANK = 85 -- the flanks fall over this many studs past CORE
local VALLEY = 0.5 -- valley floor height, as a share of the hill's height there
local VALLEY_BED = -1.2 -- the avenue, hub and driveways sit in the ground this deep

Hill.RoadBed = ROAD_BED
Hill.Extent = { x = 360, z0 = -60, z1 = Z_TOP + 300 } -- plot-local box where a hill can be

local function clamp(v: number, a: number, b: number): number
	return if v < a then a elseif v > b then b else v
end

local function smooth(t: number): number
	t = clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- fractal Perlin noise, about -1..1: `oct` octaves, each twice as fine and half as strong,
-- sampled through a slow domain warp so features curve
function Hill.fbm(x: number, z: number, wave: number, oct: number, seed: number): number
	local wx = x + 38 * math.noise(x / 190, z / 190, seed + 0.31)
	local wz = z + 38 * math.noise(x / 190 + 5.2, z / 190 + 1.3, seed + 0.77)
	local sum, amp, norm = 0, 1, 0
	local f = 1 / wave
	for o = 1, oct do
		sum += amp * math.noise(wx * f, wz * f, seed + o * 1.618)
		norm += amp
		amp *= 0.5
		f *= 2.03
	end
	return clamp(sum / norm * 1.9, -1, 1)
end

-- ridged noise for mountains: sharp crests, 0..1
local function ridged(x: number, z: number): number
	local sum, amp, norm = 0, 1, 0
	local f = 1 / 210
	for o = 1, 4 do
		local n = 1 - math.abs(math.noise(x * f, z * f, 9.1 + o))
		sum += amp * n * n
		norm += amp
		amp *= 0.5
		f *= 2.1
	end
	return sum / norm
end

-- max(v, 0) with a rounded toe where the hill meets the valley
local function soft0(v: number): number
	if v <= 0 then
		return 0
	elseif v < 6 then
		return v * v / 12
	end
	return v - 3
end

-- the hill's height along its spine (no noise, no cuts) at plot-local z
local function spine(z: number): number
	local g = R * (z - (SD + D / 2)) / STRIDE
	if z > Z_TOP then
		local gTop = R * (Z_TOP - (SD + D / 2)) / STRIDE
		g = gTop + 46 * smooth((z - Z_TOP) / 170)
	end
	return g
end

-- the untouched hill (no yards or roads) at plot-local (x, z)
local function natural(x: number, z: number): number
	local g = spine(z)
	local ax = math.abs(x)
	local prof = VALLEY + (1 - VALLEY) * (1 - smooth((ax - CORE) / FLANK))
	local base = g * prof
	-- spurs and gullies: strong on the flanks, gentle along the road
	local side = smooth((ax - W) / 50)
	local amp = clamp(base / 16, 0, 1) * (4 + 22 * side)
	local n = Hill.fbm(x, z, 110, 4, 1.7)
	-- knolls: a second, broader swell that only ever adds, so the flanks bulge like real ground
	local knoll = math.max(0, Hill.fbm(x - 400, z, 200, 2, 3.3)) * 16 * side * clamp(base / 30, 0, 1)
	return soft0(base + n * amp + knoll)
end

-- distance from (x, z) to a rectangle (0 inside)
local function rectDist(x: number, z: number, x0: number, x1: number, z0: number, z1: number): number
	local dx = math.max(x0 - x, 0, x - x1)
	local dz = math.max(z0 - z, 0, z - z1)
	return math.sqrt(dx * dx + dz * dz)
end

-- pull h toward target near a cut; returns the new height and how much of it is the cut (0..1)
local function stamp(h: number, d: number, margin: number, target: number): (number, number)
	if d >= margin then
		return h, 0
	end
	if d <= 0 then
		return target, 1
	end
	local w = smooth(1 - d / margin)
	return h + (target - h) * w, w
end

-- the road climbing from yard k's street to yard k+1's: its side, x range, z range
function Hill.ramp(k: number): (number, number, number, number, number)
	local s = Map.rampSide(k)
	local x0, x1 = if s > 0 then RAMP0 else -RAMP1, if s > 0 then RAMP1 else -RAMP0
	return s, x0, x1, Map.yardZ(k), Map.yardZ(k + 1) - SD
end

function Hill.rampY(k: number, z: number): number
	local _, _, _, z0, z1 = Hill.ramp(k)
	return Map.yardY(k) + R * clamp((z - z0) / (z1 - z0), 0, 1)
end

-- the ground at plot-local (x, z): the hill with its yards and road bed cut in. Second value:
-- how much this spot is a cut (yard, street, road; 1 = fully), so the ground there is plain turf.
function Hill.localHeight(x: number, z: number): (number, number)
	local h = natural(x, z)
	local worked = 0
	local kk = math.floor((z - SD) / STRIDE) + 1
	local k0, k1 = math.max(1, kk - 1), math.min(N, kk + 1)
	local w
	for k = k0, k1 do
		local zy = Map.yardZ(k)
		-- the yard's banks wander a little (never into the flat yard itself)
		local d = rectDist(x, z, -W, W, zy, zy + D)
		if d > 0 then
			d = math.max(0.01, d + 6 * math.noise(x / 34, z / 34, 2.2))
		end
		h, w = stamp(h, d, 18, Map.yardY(k))
		worked = math.max(worked, w)
	end
	for k = k0, k1 do
		local zy = Map.yardZ(k)
		h, w = stamp(h, rectDist(x, z, -Map.RoadHalf, Map.RoadHalf, zy - SD, zy), 14, Map.yardY(k) - ROAD_BED)
		worked = math.max(worked, w)
	end
	for k = k0, math.min(k1, N - 1) do
		local _, x0, x1, z0, z1 = Hill.ramp(k)
		h, w = stamp(h, rectDist(x, z, x0, x1, z0, z1), 10, Hill.rampY(k, z) - ROAD_BED)
		worked = math.max(worked, w)
	end
	return h, worked
end

-- is plot-local (x, z) on a yard, street or road (plus a margin)? Trees stay off these.
function Hill.isWorked(x: number, z: number, margin: number): boolean
	for k = 1, N do
		local zy = Map.yardZ(k)
		if rectDist(x, z, -Map.RoadHalf, Map.RoadHalf, zy - SD, zy + D) < margin then
			return true
		end
		if k < N then
			local _, x0, x1, z0, z1 = Hill.ramp(k)
			if rectDist(x, z, x0, x1, z0, z1) < margin then
				return true
			end
		end
	end
	return false
end

-- the mountains closing the world edge (world x, z)
function Hill.edgeHeight(x: number, z: number): number
	local e = math.max(math.abs(x) - Map.WorldHalf[1], math.abs(z) - Map.WorldHalf[2])
	if e < -60 then
		return 0
	end
	return 250 * smooth((e + 60) / 220) * (0.3 + 0.95 * ridged(x, z))
end

-- distance (world x, z) to the avenue, the hub plaza or a driveway
function Hill.valleyDist(x: number, z: number): number
	local AW = Map.AvenueHalfWidth
	local d = math.max(math.abs(z) - (AW + 1.5), 0)
	d = math.min(d, math.max(math.sqrt(x * x + z * z) - (Map.HubRadius + 2), 0))
	for i = 1, Map.PlotCount do
		local px, sd = Map.plotX(i), Map.plotSide(i)
		d = math.min(d, rectDist(x, z * sd, px - 8.5, px + 8.5, AW, Map.PlotFront - 4))
	end
	return d
end

-- sink the avenue, hub and driveways into the ground (world x, z, current height)
function Hill.valleyCut(x: number, z: number, h: number): (number, number)
	local d = Hill.valleyDist(x, z)
	return stamp(h, d, 8, VALLEY_BED)
end

-- the hill at world (x, z) from the plot whose strip it is in (the walls stand on the seams; the
-- last few studs either side of a seam blend the two hills so they meet). `f` is the plot-local
-- height function (Hill.localHeight, or the terrain writer's sampled copy). Returns nil off the
-- hills (the avenue's verges), else the height and how much it is a cut.
function Hill.plotBlend(x: number, z: number, f: (number, number) -> (number, number)): (number?, number)
	local sd = if z >= 0 then 1 else -1
	local best, bestD = 0, math.huge
	for i = 1, Map.PlotCount do
		if Map.plotSide(i) == sd and math.abs(x - Map.plotX(i)) < bestD then
			best, bestD = i, math.abs(x - Map.plotX(i))
		end
	end
	local lx, lz = Map.toLocal(best, x, z)
	if lz <= Hill.Extent.z0 or lz >= Hill.Extent.z1 or math.abs(lx) >= Hill.Extent.x then
		return nil, 0
	end
	local h, w = f(lx, lz)
	local e = math.abs(lx) - (Map.PlotSpacing / 2 - 12)
	if e > 0 then
		local nx = Map.plotX(best) + (if x > Map.plotX(best) then 1 else -1) * Map.PlotSpacing
		for j = 1, Map.PlotCount do
			if Map.plotSide(j) == sd and math.abs(Map.plotX(j) - nx) < 1 then
				local h2, w2 = f(Map.toLocal(j, x, z))
				local t = 0.5 * smooth(e / 12)
				h += (h2 - h) * t
				w += (w2 - w) * t
			end
		end
	end
	return h, w
end

-- the ground height at world (x, z)
function Hill.height(x: number, z: number): number
	local hp = Hill.plotBlend(x, z, Hill.localHeight)
	local edge = Hill.edgeHeight(x, z)
	local h = edge
	if hp and (hp >= edge or edge < 1) then
		h = hp
	end
	return (Hill.valleyCut(x, z, h))
end

return Hill

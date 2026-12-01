--!strict
-- The shape of the land (DESIGN "Map"), pure maths shared by the server's terrain writer and the
-- map build (which stands trees, walls and lamps on it). Modelled on real rolling hills (the
-- Palouse, chalk downs): each plot is one big rounded hill, convex on top and concave at the
-- foot, a cosine bell on an ellipse with a broad crest. Neighbouring hills meet in soft saddles
-- (a smooth max), and the whole valley rolls in long, low swells. Everything is low-frequency:
-- real hills are smooth at the scale a player sees; the bumps were what made the old one read
-- as fake. Cut into each hill, exactly level: the 8 factory yards (each turned a little, Config/
-- Map), a street in front of each, and the road climbing from street to street. The cuts blend
-- out as grassy banks. The avenue, hub and driveways are sunk a little into the valley floor so
-- their slabs never z-fight the ground. Past the world edge: bigger rolling hills, not spikes.
local Map = require(script.Parent.Parent.Config).Map

local Hill = {}

local W = Map.HalfWidth
local D = Map.TerraceDepth
local SD = Map.StreetDepth
local N = Map.TerraceCount
local ROAD_BED = 0.5 -- the road's terrain sits this far under the road slabs
local VALLEY_BED = -1.2 -- the avenue, hub and driveways sit in the ground this deep

-- the hill: a bell of height HS around the summit (0, ZS), flat-topped across CREST studs
local HS = 142
local ZS = 900
local RZ = 930
local RX = 270
local CREST = 70

Hill.RoadBed = ROAD_BED
Hill.Summit = { x = 0, z = ZS, h = HS }
Hill.Extent = { x = 360, z0 = -60, z1 = 1260 } -- plot-local box where a hill can be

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

-- smooth max: like math.max but rounded over `k` studs, so two hills meet in a saddle
local function smax(a: number, b: number, k: number): number
	local hh = clamp(0.5 + 0.5 * (a - b) / k, 0, 1)
	return b + (a - b) * hh + k * hh * (1 - hh)
end

-- cosine bell: 1 at 0, 0 at 1 and beyond; convex near the top, concave at the foot
local function bell(d: number): number
	if d >= 1 then
		return 0
	end
	return 0.5 + 0.5 * math.cos(math.pi * d)
end

-- one plot's hill, untouched (no yards or roads), at plot-local (x, z)
local function natural(x: number, z: number): number
	-- the outline wanders a little (lobes and spurs), slowly
	local lobe = 1 + 0.1 * math.noise(x / 260, z / 260, 4.4)
	local ex = math.max(math.abs(x) - CREST, 0) / (RX * lobe)
	local ez = (z - ZS) / RZ
	if z > ZS then
		ez = (z - ZS) / (RZ * 0.55) -- the back falls faster, into the next swell
	end
	local d = math.sqrt(ex * ex + ez * ez)
	return HS * bell(d)
end

-- the long swells everywhere (and over the hills, softly): about 2 .. 16, flat along the avenue
local function swell(x: number, z: number, lz: number?): number
	local n = math.noise(x / 300, z / 300, 7.7) + 0.4 * math.noise(x / 140, z / 140, 2.9)
	return (9 + 7 * n) * smooth((math.abs(lz or z) - 20) / 140)
end

-- distance from (x, z) to a rectangle (0 inside)
local function rectDist(x: number, z: number, x0: number, x1: number, z0: number, z1: number): number
	local dx = math.max(x0 - x, 0, x - x1)
	local dz = math.max(z0 - z, 0, z - z1)
	return math.sqrt(dx * dx + dz * dz)
end

-- distance from (x, z) to the segment a-b, and how far along it (0..1)
local function segDist(x: number, z: number, ax: number, az: number, bx: number, bz: number): (number, number)
	local vx, vz = bx - ax, bz - az
	local t = clamp(((x - ax) * vx + (z - az) * vz) / (vx * vx + vz * vz), 0, 1)
	local px, pz = ax + vx * t - x, az + vz * t - z
	return math.sqrt(px * px + pz * pz), t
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

-- the road climbing from yard k's street to yard k+1's: distance to its strip, and its height there
function Hill.rampAt(k: number, x: number, z: number): (number, number)
	local ax, ay, az, bx, by, bz = Map.rampEnds(k)
	local d, t = segDist(x, z, ax, az, bx, bz)
	return d - Map.RampHalf, ay + (by - ay) * t
end

-- the hill before the cuts: one plot's bell plus the swells
local function plotHill(x: number, z: number): number
	return natural(x, z) + swell(x, z, z + Map.PlotFront) * 0.6
end

-- the ground at plot-local (x, z): the hill with its yards, streets and road bed cut in. Second
-- value: how much this spot is a cut (yard, street, road; 1 = fully), so the ground there is turf.
function Hill.localHeight(x: number, z: number): (number, number)
	local h = plotHill(x, z)
	local worked = 0
	local w
	for k = 1, N do
		local yx, yz = Map.toYard(k, x, z)
		if yz < -SD - 40 or yz > D + 40 then
			continue
		end
		-- the yard's banks wander a little (never into the flat yard itself)
		local d = rectDist(yx, yz, -W, W, 0, D)
		if d > 0 then
			d = math.max(0.01, d + 5 * math.noise(x / 40, z / 40, 2.2))
		end
		h, w = stamp(h, d, 20, Map.yardY(k))
		worked = math.max(worked, w)
		h, w = stamp(h, rectDist(yx, yz, -Map.RoadHalf, Map.RoadHalf, -SD, 0), 14, Map.yardY(k) - ROAD_BED)
		worked = math.max(worked, w)
	end
	for k = 1, N - 1 do
		local d, y = Hill.rampAt(k, x, z)
		h, w = stamp(h, d, 12, y - ROAD_BED)
		worked = math.max(worked, w)
	end
	return h, worked
end

-- is plot-local (x, z) on a yard, street or road (plus a margin)? Trees stay off these.
function Hill.isWorked(x: number, z: number, margin: number): boolean
	for k = 1, N do
		local yx, yz = Map.toYard(k, x, z)
		if rectDist(yx, yz, -Map.RoadHalf, Map.RoadHalf, -SD, D) < margin then
			return true
		end
		if k < N and Hill.rampAt(k, x, z) < margin then
			return true
		end
	end
	return false
end

-- the big rolling hills past the world edge (world x, z): broad and round, a little taller
-- where the noise swells
function Hill.edgeHeight(x: number, z: number): number
	local e = math.max(math.abs(x) - Map.WorldHalf[1], math.abs(z) - Map.WorldHalf[2])
	if e < -80 then
		return 0
	end
	local n = 0.6 + 0.4 * math.noise(x / 230, z / 230, 9.1) + 0.2 * math.noise(x / 110, z / 110, 3.7)
	return 210 * smooth((e + 80) / 300) * n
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

-- the plots whose hills reach world (x, z): the nearest one on this side of the avenue and its
-- neighbour towards x
local function nearPlots(x: number, z: number): (number, number?)
	local sd = if z >= 0 then 1 else -1
	local best, bestD = 1, math.huge
	for i = 1, Map.PlotCount do
		if Map.plotSide(i) == sd and math.abs(x - Map.plotX(i)) < bestD then
			best, bestD = i, math.abs(x - Map.plotX(i))
		end
	end
	local nx = Map.plotX(best) + (if x > Map.plotX(best) then 1 else -1) * Map.PlotSpacing
	for j = 1, Map.PlotCount do
		if Map.plotSide(j) == sd and math.abs(Map.plotX(j) - nx) < 1 then
			return best, j
		end
	end
	return best, nil
end

local function inExtent(lx: number, lz: number): boolean
	return lz > Hill.Extent.z0 and lz < Hill.Extent.z1 and math.abs(lx) < Hill.Extent.x
end

-- the land at world (x, z) from the plots' hills: each plot's own ground (with its cuts) near
-- it, meeting the neighbour's hill in a rounded saddle. `f` is the plot-local height function
-- (Hill.localHeight, or the terrain writer's sampled copy). Returns the height and how much of
-- it is a cut.
function Hill.plotBlend(x: number, z: number, f: (number, number) -> (number, number)): (number, number)
	local a, b = nearPlots(x, z)
	local lx, lz = Map.toLocal(a, x, z)
	local h, w = 0, 0
	if inExtent(lx, lz) then
		h, w = f(lx, lz)
	end
	if b then
		local bx, bz = Map.toLocal(b, x, z)
		if inExtent(bx, bz) then
			-- the neighbour's bare hill (its cuts never reach this far); near this plot's own
			-- cuts, its ground wins outright
			local m = smax(h, plotHill(bx, bz), 24)
			h += (m - h) * (1 - w)
		end
	end
	return h, w
end

-- the ground at world (x, z) given a plot-local height function: height, is it edge hill, and
-- how much it is a cut (yards, roads, the avenue)
function Hill.sample(x: number, z: number, f: (number, number) -> (number, number)): (number, boolean, number)
	local hp, worked = Hill.plotBlend(x, z, f)
	-- off the hills, the valley's own swells (never over a cut)
	local base = hp + math.max(0, swell(x, z) * 0.6 - hp) * (1 - worked)
	local edge = Hill.edgeHeight(x, z)
	local h = if edge > 0 then smax(base, edge, 30) else base
	local isEdge = edge > base + 4
	if isEdge then
		worked = 0
	end
	local hv, wv = Hill.valleyCut(x, z, h)
	return hv, isEdge, math.max(worked, wv)
end

-- the ground height at world (x, z)
function Hill.height(x: number, z: number): number
	return (Hill.sample(x, z, Hill.localHeight))
end

return Hill

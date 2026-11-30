--!strict
-- The shape of the land (DESIGN "Map"), pure maths shared by the server's terrain writer and the
-- map build (which stands trees and lamps on it). Each plot is one natural hill: a long dome
-- climbing away from the avenue, its sides falling to the valley with gentle noise. Cut into it,
-- exactly level: the 8 factory yards, a street in front of each, and the road climbing beside
-- each yard to the next street (Config/Map). Everything blends into the hill over a few studs,
-- so the cuts read as banks, not steps. Terrain mountains close the world edge.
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
local Z_TOP = Map.yardZ(N) + D + 20 -- the hilltop, just behind the last yard
local CORE = RAMP1 + 6 -- the hill keeps its full height out to here

Hill.RoadBed = ROAD_BED
Hill.Extent = { x = 360, z0 = -60, z1 = Z_TOP + 220 } -- plot-local box where a hill can be

local function clamp(v: number, a: number, b: number): number
	return if v < a then a elseif v > b then b else v
end

local function smooth(t: number): number
	t = clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- value noise in 0..1 (deterministic, same everywhere)
local function hash(ix: number, iz: number): number
	local n = math.sin(ix * 127.1 + iz * 311.7) * 43758.5453
	return n - math.floor(n)
end

local function vnoise(x: number, z: number): number
	local ix, iz = math.floor(x), math.floor(z)
	local fx, fz = smooth(x - ix), smooth(z - iz)
	local a = hash(ix, iz) + (hash(ix + 1, iz) - hash(ix, iz)) * fx
	local b = hash(ix, iz + 1) + (hash(ix + 1, iz + 1) - hash(ix, iz + 1)) * fx
	return a + (b - a) * fz
end

function Hill.noise(x: number, z: number): number
	return vnoise(x / 70, z / 70) * 0.65 + vnoise(x / 23 + 17, z / 23 - 9) * 0.35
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

-- the untouched hill (no yards or roads) at plot-local (x, z)
local function natural(x: number, z: number): number
	local g
	if z <= Z_TOP then
		g = R * (z - (SD + D / 2)) / STRIDE
	else
		local gTop = R * (Z_TOP - (SD + D / 2)) / STRIDE
		local t = z - Z_TOP
		g = gTop + 6 - 0.75 * (math.sqrt(t * t + 900) - 30) - 6 * (1 - math.exp(-t / 60))
	end
	local ax = math.abs(x)
	local t = math.max(0, ax - CORE)
	local drop = 0.62 * (math.sqrt(t * t + 400) - 20)
	local h = soft0(g - drop)
	-- lumpy sides: noise grows with height and with distance from the road
	local amp = 7 * clamp(h / 18, 0, 1) * (0.35 + 0.65 * smooth((ax - W) / 50))
	return h + (Hill.noise(x, z) - 0.45) * 2 * amp
end

-- distance from (x, z) to a rectangle (0 inside)
local function rectDist(x: number, z: number, x0: number, x1: number, z0: number, z1: number): number
	local dx = math.max(x0 - x, 0, x - x1)
	local dz = math.max(z0 - z, 0, z - z1)
	return math.sqrt(dx * dx + dz * dz)
end

local function stamp(h: number, d: number, margin: number, target: number): number
	if d >= margin then
		return h
	end
	local w = smooth(1 - d / margin)
	return h + (target - h) * w
end

-- the road climbing from yard k's street to yard k+1's: its side, x range, z range, height at z
function Hill.ramp(k: number): (number, number, number, number, number)
	local s = Map.rampSide(k)
	local x0, x1 = if s > 0 then RAMP0 else -RAMP1, if s > 0 then RAMP1 else -RAMP0
	return s, x0, x1, Map.yardZ(k), Map.yardZ(k + 1) - SD
end

function Hill.rampY(k: number, z: number): number
	local _, _, _, z0, z1 = Hill.ramp(k)
	return Map.yardY(k) + R * clamp((z - z0) / (z1 - z0), 0, 1)
end

-- the ground height at plot-local (x, z): the hill with its yards and road bed cut in
function Hill.localHeight(x: number, z: number): number
	local h = natural(x, z)
	local kk = math.floor((z - SD) / STRIDE) + 1
	local k0, k1 = math.max(1, kk - 1), math.min(N, kk + 1)
	for k = k0, k1 do
		local zy = Map.yardZ(k)
		h = stamp(h, rectDist(x, z, -W, W, zy, zy + D), 18, Map.yardY(k))
	end
	for k = k0, k1 do
		local zy = Map.yardZ(k)
		h = stamp(h, rectDist(x, z, -Map.RoadHalf, Map.RoadHalf, zy - SD, zy), 14, Map.yardY(k) - ROAD_BED)
	end
	for k = k0, math.min(k1, N - 1) do
		local _, x0, x1, z0, z1 = Hill.ramp(k)
		h = stamp(h, rectDist(x, z, x0, x1, z0, z1), 10, Hill.rampY(k, z) - ROAD_BED)
	end
	return h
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
	if e < -50 then
		return 0
	end
	return 190 * smooth((e + 50) / 170) * (0.55 + 0.6 * Hill.noise(x * 0.8 + 300, z * 0.8))
end

-- which plots could have a hill at world (x, z)
function Hill.plotsNear(x: number, z: number): { number }
	local out = {}
	for i = 1, Map.PlotCount do
		local lx, lz = Map.toLocal(i, x, z)
		if math.abs(lx) < Hill.Extent.x and lz > Hill.Extent.z0 and lz < Hill.Extent.z1 then
			table.insert(out, i)
		end
	end
	return out
end

-- the ground height at world (x, z)
function Hill.height(x: number, z: number): number
	local h = Hill.edgeHeight(x, z)
	for _, i in Hill.plotsNear(x, z) do
		local lx, lz = Map.toLocal(i, x, z)
		h = math.max(h, Hill.localHeight(lx, lz))
	end
	return h
end

return Hill

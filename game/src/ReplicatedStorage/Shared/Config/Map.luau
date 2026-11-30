--!strict
-- Map geometry (DESIGN "Map"). A main avenue runs along world X through the hub at the origin;
-- 6 plots line it, 3 a side, each a natural terrain hill (Util/Hill) with 8 flat factory yards
-- cut into it. A winding road runs along the front of each yard (its street), then climbs beside
-- it to the next yard, switching sides each stage; each climb + street is built when the stage
-- is unlocked. Plot-local frame: +Z away from the avenue (uphill), +X to the right looking uphill,
-- Y up. Yard k's local origin is the middle of its front edge. Numbers only at load; CFrames only inside
-- functions (the map build loads this in Lune).
local M = {}

M.PlotCount = 6
M.HubRadius = 56 -- hex plaza on the avenue, in the middle of the plots
M.AvenueHalfWidth = 11 -- the main road along world X
M.PlotSpacing = 330 -- plot centres along the avenue
M.PlotFront = 80 -- avenue centre line to a plot's front edge (its first street)
M.TerraceDepth = 64 -- a flat yard (deep enough for the stage's factory building)
M.StreetDepth = 14 -- the road in front of each yard
M.BankDepth = 26 -- grass and rock bank between a yard's back and the next street
M.Stride = M.TerraceDepth + M.BankDepth + M.StreetDepth
M.TerraceRise = 16 -- a multiple of 4 so terrain voxels meet the yard floors exactly
M.TerraceCount = 8
M.HalfWidth = 64 -- yard half width (x from -64 to +64)
M.Ramp = { 76, 90 } -- |x| of the road climbing beside a yard (side alternates per stage)
M.RoadHalf = 90 -- streets run x from -90 to +90
M.WorldHalf = { 540, 1150 } -- invisible edge (x, z); terrain mountains rise just outside
M.WallX = { 165 } -- |x| of the big stone walls between neighbouring plots (half way between them)
M.WallHeight = 34

-- terrace-local layout (x, z); y = 0 is the terrace floor
M.Field = { x0 = -60, x1 = -24, z0 = 4, z1 = 36 } -- catch field (meadow), left side
M.ThrowPoint = { -17, 20 } -- the thrower stands here, facing the field (-X)
M.Hopper = { -9, 20 }
M.BeltZ = 20
M.BeltX = { -3, 40 } -- belt runs +X from the hopper to the squeezer
M.UpgraderX = { 9, 19, 29 }
M.Squeezer = { 47, 20 }
M.Building = { 22, 31 } -- front-centre of the stage's factory building (it extends uphill, +Z)
M.SpawnLocal = { -17, 11 } -- where a player lands on their terrace 1

-- button spots (terrace-local x, z) per item key
M.Buttons = {
	auto = { -17, 9 },
	upg1 = { 9, 9 },
	store2 = { -9, 9 },
	belt2 = { 2, 9 },
	decor1 = { -11, 30 },
	sqz2 = { 47, 9 },
	building = { 22, 26 },
	upg2 = { 19, 9 },
	store3 = { -9, 9 },
	decor2 = { 40, 6 },
	sqz3 = { 47, 9 },
	belt3 = { 2, 9 },
	upg3 = { 29, 9 },
	sqz4 = { 47, 9 },
	sqz5 = { 47, 9 },
	gate = { 83, -7 }, -- on the street where the road climbs to the next yard (x flips with the side)
}

-- the side (+1 right / -1 left, looking uphill) where the road climbs from yard k to yard k+1
function M.rampSide(k: number): number
	return if k % 2 == 1 then 1 else -1
end

-- a button's yard-local spot for stage k
function M.buttonSpot(k: number, key: string): { number }
	local s = M.Buttons[key]
	if key == "gate" then
		return { s[1] * M.rampSide(k), s[2] }
	end
	return s
end

-- yard k's floor height and its front edge z (plot-local)
function M.yardY(k: number): number
	return (k - 1) * M.TerraceRise
end

function M.yardZ(k: number): number
	return M.StreetDepth + (k - 1) * M.Stride
end

-- belt width and where it ends (just before the squeezer plate) for a squishy size
function M.beltWidth(size: number): number
	return size + 1.6
end

function M.beltEnd(size: number): number
	return M.Squeezer[1] - (M.beltWidth(size) + 3) * 0.55
end

M.BeltTop = 2.35 -- belt surface height above the terrace floor

-- plots 1-3 on the north side of the avenue (facing +Z), 4-6 on the south (facing -Z)
function M.plotX(i: number): number
	return (((i - 1) % 3) - 1) * M.PlotSpacing
end

function M.plotSide(i: number): number
	return if i <= 3 then 1 else -1
end

function M.plotAngle(i: number): number
	return if i <= 3 then 0 else math.pi
end

-- world (x, z) -> plot-local (x, z): pure maths, used by the terrain writer and the map build
function M.toLocal(i: number, x: number, z: number): (number, number)
	local sd = M.plotSide(i)
	return (x - M.plotX(i)) * sd, z * sd - M.PlotFront
end

function M.plotCFrame(i: number): CFrame
	return CFrame.new(M.plotX(i), 0, M.PlotFront * M.plotSide(i)) * CFrame.Angles(0, M.plotAngle(i), 0)
end

function M.terraceLocal(k: number): CFrame
	return CFrame.new(0, M.yardY(k), M.yardZ(k))
end

function M.terraceCFrame(i: number, k: number): CFrame
	return M.plotCFrame(i) * M.terraceLocal(k)
end

-- a terrace-local point in world space
function M.at(i: number, k: number, x: number, y: number, z: number): Vector3
	return (M.terraceCFrame(i, k) * CFrame.new(x, y, z)).Position
end

return M

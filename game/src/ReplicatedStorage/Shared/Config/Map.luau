--!strict
-- Map geometry (DESIGN "Map"). The hub sits at the origin; 6 plots fan out 60 degrees apart, each
-- a mountainside of 8 terraces climbing away from the hub. Plot-local frame: +Z away from the
-- hub (up the mountain), +X to the right looking up it, Y up. Terrace k's local origin is the
-- middle of its front edge. Numbers only at load; CFrames only inside functions (the map build
-- loads this in Lune).
local M = {}

M.PlotCount = 6
M.HubRadius = 56 -- hex plaza
M.PlotDistance = 150 -- hub centre to a plot's front edge
M.TerraceDepth = 40
M.TerraceRise = 16
M.TerraceCount = 8
M.HalfWidth = 64 -- terrace half width (x from -64 to +64)
M.StairX = { 64, 72 } -- stairs strip on the right side, outside the terrace
M.StairFrom = 10 -- stairs start this far into terrace k and reach terrace k+1's front edge
M.WallHeight = 14 -- rock side walls rise this far above each terrace
M.SummitDepth = 26

-- terrace-local layout (x, z); y = 0 is the terrace floor
M.Field = { x0 = -60, x1 = -24, z0 = 4, z1 = 36 } -- catch field (meadow), left side
M.ThrowPoint = { -17, 20 } -- the thrower stands here, facing the field (-X)
M.Hopper = { -9, 20 }
M.BeltZ = 20
M.BeltX = { -3, 40 } -- belt runs +X from the hopper to the squeezer
M.UpgraderX = { 9, 19, 29 }
M.Squeezer = { 47, 20 }
M.Building = { 22, 33 } -- behind the belt
M.Decor = { { -2, 34 }, { 44, 6 } }
M.ButtonZ = 9 -- buy buttons stand on the walkway in front of the belt
M.GateButton = { 56, 6 } -- at the foot of the stairs
M.SpawnLocal = { -17, 11 } -- where a player lands on their terrace 1

-- button spots (terrace-local x, z) per item key
M.Buttons = {
	auto = { -17, 9 },
	upg1 = { 9, 9 },
	store2 = { -9, 9 },
	belt2 = { 2, 9 },
	decor1 = { -2, 28 },
	sqz2 = { 47, 9 },
	building = { 22, 25 },
	upg2 = { 19, 9 },
	store3 = { -9, 9 },
	decor2 = { 40, 6 },
	sqz3 = { 47, 9 },
	belt3 = { 2, 9 },
	upg3 = { 29, 9 },
	sqz4 = { 47, 9 },
	sqz5 = { 47, 9 },
	gate = { 56, 6 },
}

-- belt width and where it ends (just before the squeezer plate) for a squishy size
function M.beltWidth(size: number): number
	return size + 1.6
end

function M.beltEnd(size: number): number
	return M.Squeezer[1] - (M.beltWidth(size) + 3) * 0.55
end

M.BeltTop = 2.35 -- belt surface height above the terrace floor

function M.plotAngle(i: number): number
	return math.rad((i - 1) * 60)
end

function M.plotCFrame(i: number): CFrame
	return CFrame.Angles(0, M.plotAngle(i), 0) * CFrame.new(0, 0, M.PlotDistance)
end

function M.terraceLocal(k: number): CFrame
	return CFrame.new(0, (k - 1) * M.TerraceRise, (k - 1) * M.TerraceDepth)
end

function M.terraceCFrame(i: number, k: number): CFrame
	return M.plotCFrame(i) * M.terraceLocal(k)
end

-- a terrace-local point in world space
function M.at(i: number, k: number, x: number, y: number, z: number): Vector3
	return (M.terraceCFrame(i, k) * CFrame.new(x, y, z)).Position
end

return M

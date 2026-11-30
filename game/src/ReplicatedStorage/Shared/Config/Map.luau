--!strict
-- Map geometry (DESIGN "Map"). The hub sits at the origin; 6 plots fan out 60 degrees apart, each
-- a green hillside climbing away from the hub: 8 flat factory yards (one stage each) joined by
-- gentle grass ramps, so a player walks slowly uphill through a factory that grows grander. Plot-
-- local frame: +Z away from the hub (uphill), +X to the right looking uphill, Y up. Yard k's
-- local origin is the middle of its front edge. Numbers only at load; CFrames only inside
-- functions (the map build loads this in Lune).
local M = {}

M.PlotCount = 6
M.HubRadius = 56 -- hex plaza
M.PlotDistance = 150 -- hub centre to a plot's front edge
M.TerraceDepth = 44 -- a flat yard
M.SlopeDepth = 26 -- the grass ramp up to the next yard
M.TerraceRise = 11 -- ramp height (about 23 degrees: a walk, not a climb)
M.Stride = M.TerraceDepth + M.SlopeDepth
M.TerraceCount = 8
M.HalfWidth = 64 -- yard half width (x from -64 to +64)
M.PathX = { 42, 54 } -- the paved path up each ramp (right side)
M.SummitDepth = 30
M.WorldRadius = 780 -- invisible edge; mountains stand just outside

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
	gate = { 48, 39 }, -- at the foot of the ramp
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
	return CFrame.new(0, (k - 1) * M.TerraceRise, (k - 1) * M.Stride)
end

function M.terraceCFrame(i: number, k: number): CFrame
	return M.plotCFrame(i) * M.terraceLocal(k)
end

-- a terrace-local point in world space
function M.at(i: number, k: number, x: number, y: number, z: number): Vector3
	return (M.terraceCFrame(i, k) * CFrame.new(x, y, z)).Position
end

return M

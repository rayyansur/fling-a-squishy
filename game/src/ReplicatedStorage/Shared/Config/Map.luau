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
M.StreetDepth = 11 -- the road in front of each yard
M.BankDepth = 20 -- grass and rock bank between a yard's back and the next street (tight: the yards read as one factory)
M.Stride = M.TerraceDepth + M.BankDepth + M.StreetDepth
M.TerraceCount = 8
-- the yards follow the hill (Util/Hill, a rounded hill like a real one): floor heights (multiples
-- of 4 so terrain voxels meet them exactly) climb gently at the foot, steeper on the flank and ease
-- off near the top; each yard sits a little left or right and turns a few degrees, so the road
-- winds up the hill instead of a straight ladder
M.YardY = { 0, 12, 28, 52, 76, 100, 120, 132 }
M.YardX = { 0, 24, -8, 22, -14, 18, -10, 8 }
M.YardYaw = { 0, 4, -3, 4, -4, 3, -3, 0 } -- degrees
M.TerraceRise = 16 -- (old even climb; only the sim/tests that predate YardY read it)
M.HalfWidth = 64 -- yard half width (x from -64 to +64)
M.Ramp = { 76, 90 } -- yard-local |x| of the road where it leaves / joins a street (side alternates per stage)
M.RampHalf = 7
M.RoadHalf = 90 -- streets run x from -90 to +90
M.WorldHalf = { 540, 1150 } -- invisible edge (x, z); terrain mountains rise just outside
M.WallX = { 165 } -- |x| of the big stone walls between neighbouring plots (half way between them)
M.WallHeight = 13 -- a hedge, not a castle wall (it framed every shot)

-- terrace-local layout (x, z); y = 0 is the terrace floor
M.Field = { x0 = -60, x1 = -24, z0 = 4, z1 = 36 } -- catch field (meadow), left side
M.WalkwayZ = 10 -- the walkway along each yard's front runs z = 3 .. WalkwayZ
M.AimMargin = 5.5 -- throws land at least this far inside the field: on the catch bowl's flat floor
M.BowlScale = 0.95 -- the catch bowl model's scale (art/models/_line.py catch_mat)
M.ThrowPoint = { -17, 20 } -- the thrower stands here, facing the field (-X)
M.Hopper = { -9, 20 }
M.BeltZ = 20 -- where every line starts: the hopper's chute
M.SpawnLocal = { -22.5, 7 } -- where a player lands on their terrace 1: a few steps short of the slingshot pad (-17, 9), facing it and the line, so the first buy is a step you take (first-30-seconds critic: "the first buy is automatic")
-- the pet eggs on the hub plaza (round 90): one stand per Config.Pets egg on a ring round the
-- fountain, on the diagonals (clear of the avenue |z| < 11 and the middle plots' driveways |x| < 7);
-- angles in degrees from +Z towards +X
M.EggRingRadius = 29
M.EggRingAngles = { 225, 135, 315, 45 }
-- the Robux shop stall and the two all-time boards on the plaza's -Z / +Z points (x, z), either
-- side of the walk to the middle plots (|x| < 7)
M.ShopAt = { -17, -40 }
M.BoardsAt = { { -17, 40 }, { 17, 40 } }

-- Each stage's factory line has its own shape (Rayyan: "they're all straight"): a route of
-- belt runs from the hopper's chute to the squeezer, with turns, U-bends and raised bridges, the
-- three upgraders standing over straight runs. Points are yard-local (x, z, y-lift); the last
-- point is the squeezer's centre (the belt stops short of it, the squishy hops onto the plate).
-- `upg` = distance along the route of each upgrader; `bx` = the factory building's centre x (its
-- front stands at z = BuildingZ). Tests check lanes, upgraders and buttons keep clear.
M.BuildingZ = 46
M.Lines = {
	{ pts = { { -3, 20, 0 }, { 18, 20, 0 }, { 18, 30, 0 }, { 48, 30, 0 } }, upg = { 9, 40, 50 }, bx = 26 }, -- a hook
	{ pts = { { -3, 20, 0 }, { 46, 20, 0 }, { 46, 34, 0 }, { 8, 34, 0 } }, upg = { 14, 32, 78 }, bx = 22 }, -- a U-turn
	{ pts = { { -3, 20, 0 }, { 12, 20, 0 }, { 12, 8, 0 }, { 36, 8, 0 }, { 36, 30, 0 }, { 51, 30, 0 } }, upg = { 7, 39, 62 }, bx = 30 }, -- a zig-zag
	{ pts = { { -3, 20, 0 }, { 10, 20, 0 }, { 10, 33, 0 }, { 17, 33, 0 }, { 23, 33, 5 }, { 30, 33, 5 }, { 36, 33, 0 }, { 53, 33, 0 } }, upg = { 6, 19.5, 60 }, bx = 24 }, -- a hump bridge
	{ pts = { { -3, 20, 0 }, { 4, 20, 0 }, { 4, 8, 0 }, { 52, 8, 0 }, { 52, 34, 0 }, { 19, 34, 0 } }, upg = { 31, 50, 108 }, bx = 30 }, -- a C round the yard
	{ pts = { { -3, 20, 0 }, { 18, 20, 0 }, { 18, 37, 5 }, { 54, 37, 5 }, { 54, 16, 5 }, { 44, 16, 0 }, { 30, 16, 0 } }, upg = { 9, 56, 85 }, bx = 36 }, -- a raised loop
	{ pts = { { -3, 20, 0 }, { 8, 20, 0 }, { 8, 38, 0 }, { 28, 38, 0 }, { 28, 20, 0 }, { 50, 20, 0 } }, upg = { 20, 39, 58 }, bx = 26 }, -- an N
	{ pts = { { -3, 20, 0 }, { 22, 20, 0 }, { 22, 38, 0 }, { 48, 38, 0 }, { 48, 18, 0 } }, upg = { 11, 52.3, 59.7 }, bx = 24 }, -- a big sweep
}

-- squishy size per stage (Config/Squishies; read lazily so this file stays plain numbers)
local function sizeOf(k: number): number
	return (require(script.Parent.Squishies) :: any).Types[k].size
end

-- belt width and the squeezer's footprint (tier 5, the biggest) for a squishy size
function M.beltWidth(size: number): number
	return size * 1.35 + 3.6 -- chunky (critic: machines read small against the yard)
end

-- per stage: shrinks the widest squeezer families so every tier (tank, chimneys and lamps
-- included) stands on its own yard, never out over the bank or the street (Rayyan, round 89:
-- "most of them are floating")
M.SqueezerFit = { 1, 1, 0.85, 0.85, 1, 1, 0.65, 0.75 }

function M.squeezerBase(size: number, tier: number): number
	-- later stages are grander (bigger squishies, wider belts, and a stage bonus on top)
	local k = 1
	for i, t in (require(script.Parent.Squishies) :: any).Types do
		if t.size == size then
			k = i
		end
	end
	-- the stage bonus stops at stage 4 and late stages taper (critic: the stage 8 press grew to
	-- 56 x 68 studs, half the yard, and the line read as one blue blob); the plate still holds the
	-- biggest squishy with room to spare
	local bonus = (1 + 0.04 * (math.min(k, 4) - 1)) * (1 - math.max(0, k - 4) * 0.0625)
	return (M.beltWidth(size) + 3) * math.min(1.25, 0.97 + tier * 0.06) * bonus * 1.3 * M.SqueezerFit[k]
end

export type Run = { ax: number, az: number, ay: number, bx: number, bz: number, by: number, len: number, s0: number, yaw: number }
export type Line = { runs: { Run }, total: number, beltEnd: number, width: number, squeezer: { number }, sqzYaw: number }

local lines: { [number]: Line } = {}

-- stage k's route, measured: straight runs with their start distance and heading (yaw about
-- +Y, like CFrame.Angles(0, yaw, 0) turning -Z... here 0 = +X, so a run's frame is
-- CFrame.Angles(0, -yaw, 0) with +X along it). Cached.
function M.line(k: number): Line
	local cached = lines[k]
	if cached then
		return cached
	end
	local L = M.Lines[k]
	local runs = {}
	local s = 0
	for j = 1, #L.pts - 1 do
		local a, b = L.pts[j], L.pts[j + 1]
		local len = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
		table.insert(runs, { ax = a[1], az = a[2], ay = a[3], bx = b[1], bz = b[2], by = b[3], len = len, s0 = s, yaw = math.atan2(b[2] - a[2], b[1] - a[1]) })
		s += len
	end
	local width = M.beltWidth(sizeOf(k))
	local last = runs[#runs]
	local l: Line = {
		runs = runs,
		total = s,
		beltEnd = s - (width + 3) * 0.55,
		width = width,
		squeezer = { last.bx, last.bz },
		sqzYaw = last.yaw,
	}
	lines[k] = l
	return l
end

-- the point at distance d along stage k's route: x, lift, z, heading (0 = +X, about +Y towards +Z)
function M.lineAt(k: number, d: number): (number, number, number, number)
	local l = M.line(k)
	local r = l.runs[#l.runs]
	for _, run in l.runs do
		if d <= run.s0 + run.len then
			r = run
			break
		end
	end
	local u = math.clamp((d - r.s0) / r.len, 0, 1)
	return r.ax + (r.bx - r.ax) * u, r.ay + (r.by - r.ay) * u, r.az + (r.bz - r.az) * u, r.yaw
end

-- distance from yard-local (x, z) to stage k's route (the belt part, not the squeezer)
function M.lineDist(k: number, x: number, z: number): number
	local best = math.huge
	for _, r in M.line(k).runs do
		local vx, vz = r.bx - r.ax, r.bz - r.az
		local t = math.clamp(((x - r.ax) * vx + (z - r.az) * vz) / (vx * vx + vz * vz), 0, 1)
		local px, pz = r.ax + vx * t - x, r.az + vz * t - z
		best = math.min(best, math.sqrt(px * px + pz * pz))
	end
	return best
end

-- where each upgrader stands: x, lift, z, heading
function M.upgraderAt(k: number, tier: number): (number, number, number, number)
	return M.lineAt(k, M.Lines[k].upg[tier])
end

-- the factory building's footprint half-widths (x, z) after its 1.5x scale (Machines.FACTORIES)
M.BuildingHalf = { 14.5, 15, 17.5, 16.5, 19.5, 12, 20.5, 21.5 }

-- button spots: each item's button goes next to what it buys, on a free patch of floor (clear of
-- the line, the squeezer, the hopper, the field and every other button). Worked out once per stage.
local BUTTON_ORDER = { "auto", "store2", "store3", "belt2", "belt3", "upg1", "upg2", "upg3", "sqz2", "sqz3", "sqz4", "sqz5", "building", "in1", "in2", "in3", "out1", "out2", "out3", "out4" }
local FIXED = { auto = { -17, 9 }, store2 = { -9, 8 }, store3 = { -2, 8 }, gate = { 83, -7 } }
local spots: { [number]: { [string]: { number } } } = {}

local function buttonSpots(k: number): { [string]: { number } }
	if spots[k] then
		return spots[k]
	end
	local l = M.line(k)
	local L = M.Lines[k]
	local w = l.width
	local sqHalf = M.squeezerBase(sizeOf(k), 5) / 2 + 1
	local out: { [string]: { number } } = {}
	local function clear(x: number, z: number): boolean
		if x < -60 or x > 60 or z < 4 or z > M.BuildingZ - 4 then
			return false
		end
		if x < M.Field.x1 + 3 and z < M.Field.z1 + 3 then
			return false
		end
		if M.lineDist(k, x, z) < w / 2 + 4 then
			return false
		end
		if math.max(math.abs(x - l.squeezer[1]), math.abs(z - l.squeezer[2])) < sqHalf + 3.5 then
			return false
		end
		if math.abs(x - M.Hopper[1]) < 7 and math.abs(z - M.Hopper[2]) < 7 then
			return false
		end
		if math.abs(x - M.ThrowPoint[1]) < 6 and math.abs(z - M.ThrowPoint[2]) < 6 then
			return false
		end
		for _, o in out do
			if (o[1] - x) ^ 2 + (o[2] - z) ^ 2 < 8 ^ 2 then -- pads are 6.4 across
				return false
			end
		end
		return true
	end
	-- nearest free spot to (x, z), searching outwards
	local function near(x: number, z: number): { number }
		if clear(x, z) then
			return { x, z }
		end
		for r = 2, 80, 1.5 do
			local n = math.max(8, math.floor(r * 2))
			for j = 0, n - 1 do
				local a = 2 * math.pi * j / n + math.pi / 2
				local cx, cz = x + r * math.cos(a), z - r * math.sin(a)
				if clear(cx, cz) then
					return { math.floor(cx * 2 + 0.5) / 2, math.floor(cz * 2 + 0.5) / 2 }
				end
			end
		end
		return { x, z }
	end
	for _, name in BUTTON_ORDER do
		local key: string = name
		local want: { number }
		local fixed = FIXED[key]
		if fixed then
			out[key] = { fixed[1], fixed[2] }
			continue
		end
		if string.sub(key, 1, 3) == "upg" then
			local x, _, z, yaw = M.upgraderAt(k, tonumber(string.sub(key, 4)) :: number)
			-- beside it, towards the street side when that's free
			local nx, nz = math.sin(yaw), -math.cos(yaw)
			if nz > 0 then
				nx, nz = -nx, -nz
			end
			want = { x + nx * (w / 2 + 5), z + nz * (w / 2 + 5) }
		elseif string.sub(key, 1, 3) == "sqz" then
			local yaw = l.sqzYaw
			local nx, nz = math.sin(yaw), -math.cos(yaw)
			if nz > 0 then
				nx, nz = -nx, -nz
			end
			local t = tonumber(string.sub(key, 4)) :: number
			local along = (t - 3.5) * 7
			want = { l.squeezer[1] + nx * (sqHalf + 5) + math.cos(yaw) * along, l.squeezer[2] + nz * (sqHalf + 5) + math.sin(yaw) * along }
		elseif string.sub(key, 1, 4) == "belt" then
			local x, _, z = M.lineAt(k, 4)
			want = { x + (if key == "belt2" then 0 else 7), z - w / 2 - 6 }
		elseif key == "building" then
			want = { L.bx, M.BuildingZ - 6 }
		elseif string.sub(key, 1, 2) == "in" then
			-- the furniture pads line up in front of the house
			local g = tonumber(string.sub(key, 3)) :: number
			want = { L.bx + (g - 2) * 8, M.BuildingZ - 6 }
		else -- out1..out4: along the lawn corner where the lawn decorations stand
			local g = tonumber(string.sub(key, 4)) :: number
			want = { -54 + (g - 1) * 8.5, 40 }
		end
		out[key] = near(want[1], want[2])
	end
	out.gate = FIXED.gate
	spots[k] = out
	return out
end

-- button spot keys (ConfigCheck: every item has one)
M.Buttons = {}
for _, key in BUTTON_ORDER do
	M.Buttons[key] = true
end
M.Buttons.gate = true

-- the side (+1 right / -1 left, looking uphill) where the road climbs from yard k to yard k+1
function M.rampSide(k: number): number
	return if k % 2 == 1 then 1 else -1
end

-- a button's yard-local spot for stage k
function M.buttonSpot(k: number, key: string): { number }
	local s = buttonSpots(k)[key]
	if key == "gate" then
		return { s[1] * M.rampSide(k), s[2] }
	end
	return s
end

-- yard k's floor height and its front edge z (plot-local)
function M.yardY(k: number): number
	return M.YardY[k] or 0
end

function M.yardZ(k: number): number
	return M.StreetDepth + (k - 1) * M.Stride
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
	return CFrame.new(M.YardX[k], M.yardY(k), M.yardZ(k)) * CFrame.Angles(0, math.rad(M.YardYaw[k]), 0)
end

-- plot-local (x, z) -> yard k's local (x, z) and back (pure maths: the terrain writer and the map
-- build use these). A yard's yaw turns it about its origin (front-centre) like CFrame.Angles(0, yaw, 0).
function M.toYard(k: number, x: number, z: number): (number, number)
	local a = math.rad(M.YardYaw[k])
	local dx, dz = x - M.YardX[k], z - M.yardZ(k)
	local c, s = math.cos(a), math.sin(a)
	return dx * c - dz * s, dx * s + dz * c
end

function M.fromYard(k: number, x: number, z: number): (number, number)
	local a = math.rad(M.YardYaw[k])
	local c, s = math.cos(a), math.sin(a)
	return M.YardX[k] + x * c + z * s, M.yardZ(k) - x * s + z * c
end

-- the road climbing from yard k's street to yard k+1's, plot-local: start (x, y, z) at the back
-- of street k, end at the front of street k+1, on side rampSide(k)
function M.rampEnds(k: number): (number, number, number, number, number, number)
	local sx = M.rampSide(k) * (M.Ramp[1] + M.Ramp[2]) / 2
	local ax, az = M.fromYard(k, sx, 0)
	local bx, bz = M.fromYard(k + 1, sx, -M.StreetDepth)
	return ax, M.yardY(k), az, bx, M.yardY(k + 1), bz
end

function M.terraceCFrame(i: number, k: number): CFrame
	return M.plotCFrame(i) * M.terraceLocal(k)
end

-- a terrace-local point in world space
function M.at(i: number, k: number, x: number, y: number, z: number): Vector3
	return (M.terraceCFrame(i, k) * CFrame.new(x, y, z)).Position
end

return M

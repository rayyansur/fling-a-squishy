--!strict
-- Writes the land as smooth Terrain at server boot (DESIGN "Map"): the valley floor, each plot's
-- natural hill with its yards and road bed cut in (Util/Hill), and the mountains at the world
-- edge. The place file carries no terrain; this is the one source. Sets workspace attribute
-- TerrainReady when done (Plots waits for it before sending players up their hill).
-- Studio preview in Edit: require(this).build().
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local Hill = require(RS.Shared.Util.Hill)

local Map = Config.Map

local Terrain = {}

local RES = 4
local CHUNK = 32 -- columns per chunk side (128 studs)
local Y_MIN = -8
local MARGIN = 160 -- terrain past the invisible edge (the mountains)

-- natural, softly muted greens and earth (DESIGN "Map": a real-looking hill that lets the
-- stage colours and machines stand out)
local COLORS = {
	-- a shade darker and calmer (critic's 10-list #9: the grass out-saturated the props)
	[Enum.Material.Grass] = "#7FA35A",
	[Enum.Material.LeafyGrass] = "#6E9550",
	[Enum.Material.Rock] = "#9C948B",
	-- cliffs and boulders: warm peach sandstone (critic: Rock read mauve and off-palette)
	[Enum.Material.Sandstone] = "#D9AE86",
	-- outcrop boulders: pale warm stone (critics: sandstone balls read as dirt heaps; the pink
	-- candy rock that followed read as "smeared pink patches" from the yards)
	[Enum.Material.Limestone] = "#E6D3B4",
	[Enum.Material.Snow] = "#F3F7FF",
	[Enum.Material.Ground] = "#8F7353",
}

-- one plot's hill sampled once on a grid (every plot is identical), read back bilinearly
local function plotGrid(): (number, number) -> (number, number)
	local E = Hill.Extent
	local x0, z0 = -E.x, E.z0
	local nx = math.floor(2 * E.x / RES) + 2
	local nz = math.floor((E.z1 - E.z0) / RES) + 2
	local grid, work = table.create(nx), table.create(nx)
	for ix = 1, nx do
		local col, wcol = table.create(nz), table.create(nz)
		local x = x0 + (ix - 1) * RES
		for iz = 1, nz do
			col[iz], wcol[iz] = Hill.localHeight(x, z0 + (iz - 1) * RES)
		end
		grid[ix] = col
		work[ix] = wcol
	end
	return function(lx: number, lz: number): (number, number)
		local fx = (lx - x0) / RES + 1
		local fz = (lz - z0) / RES + 1
		local ix, iz = math.floor(fx), math.floor(fz)
		if ix < 1 or iz < 1 or ix >= nx or iz >= nz then
			return 0, 0
		end
		local tx, tz = fx - ix, fz - iz
		local c0, c1 = grid[ix], grid[ix + 1]
		local a = c0[iz] + (c1[iz] - c0[iz]) * tx
		local b = c0[iz + 1] + (c1[iz + 1] - c0[iz + 1]) * tx
		local w = work[if tx < 0.5 then ix else ix + 1][if tz < 0.5 then iz else iz + 1]
		return a + (b - a) * tz, w
	end
end

function Terrain.build(yield: boolean?)
	local t0 = os.clock()
	local terrain = workspace.Terrain
	workspace:SetAttribute("TerrainReady", false)
	terrain:Clear()
	-- (Decoration can't be set by game scripts; the map build turns the grass blades on)
	for mat, hex in COLORS do
		terrain:SetMaterialColor(mat, Color3.fromHex(hex))
	end

	local sample = plotGrid()
	-- height, is it edge hill, how much it is a cut (yards, roads, the avenue)
	local function height(x: number, z: number): (number, boolean, number)
		return Hill.sample(x, z, sample)
	end

	local hx = Map.WorldHalf[1] + MARGIN
	local hz = Map.WorldHalf[2] + MARGIN
	local wx0 = -math.ceil(hx / (RES * CHUNK)) * RES * CHUNK
	local wz0 = -math.ceil(hz / (RES * CHUNK)) * RES * CHUNK
	local cx = math.ceil(2 * -wx0 / (RES * CHUNK))
	local cz = math.ceil(2 * -wz0 / (RES * CHUNK))
	local Air, Grass, Leafy, Rock = Enum.Material.Air, Enum.Material.Grass, Enum.Material.LeafyGrass, Enum.Material.Sandstone

	for ci = 0, cx - 1 do
		for cj = 0, cz - 1 do
			local x0 = wx0 + ci * CHUNK * RES
			local z0 = wz0 + cj * CHUNK * RES
			-- heights at cell centres, with a 1-cell border for the slope
			local hs = table.create(CHUNK + 2)
			local mtn = table.create(CHUNK + 2)
			local wk = table.create(CHUNK + 2)
			local top = 0
			for i = 0, CHUNK + 1 do
				local row, mrow, wrow = table.create(CHUNK + 2), table.create(CHUNK + 2), table.create(CHUNK + 2)
				for j = 0, CHUNK + 1 do
					local h, m, w = height(x0 + (i - 1) * RES + RES / 2, z0 + (j - 1) * RES + RES / 2)
					row[j + 1] = h
					mrow[j + 1] = m
					wrow[j + 1] = w
					if h > top then
						top = h
					end
				end
				hs[i + 1] = row
				mtn[i + 1] = mrow
				wk[i + 1] = wrow
			end
			local yMax = math.ceil((top + 0.01) / RES) * RES + RES
			local ny = (yMax - Y_MIN) // RES
			local mats = table.create(CHUNK)
			local occs = table.create(CHUNK)
			for i = 1, CHUNK do
				local mcol, ocol = table.create(ny), table.create(ny)
				for y = 1, ny do
					mcol[y] = table.create(CHUNK)
					ocol[y] = table.create(CHUNK)
				end
				for j = 1, CHUNK do
					local h = hs[i + 1][j + 1]
					local slope = math.max(
						math.abs(hs[i + 2][j + 1] - hs[i][j + 1]),
						math.abs(hs[i + 1][j + 2] - hs[i + 1][j])
					) / (2 * RES)
					local wx, wz = x0 + (i - 1) * RES + RES / 2, z0 + (j - 1) * RES + RES / 2
					-- like a real green hill: grass everywhere, big soft patches of leafy turf (fields
					-- of a slightly different green), bare earth only on steep cut banks, rock only on
					-- real cliffs; plain turf under the yards and roads
					local patch = Hill.fbm(wx, wz, 120, 2, 4.2)
					local mat = Grass
					if wk[i + 1][j + 1] > 0.5 then
						mat = Leafy
					elseif slope > 2.6 then
						mat = Rock -- warm peach sandstone only on real cliffs
					elseif slope > 1.5 then
						mat = Leafy -- steep banks and bumps stay turfed (bare earth read as unfinished dirt piles)
					elseif patch > 0.55 then
						mat = Leafy
					elseif math.floor((wx + wz) / 26) % 2 == 0 then
						-- wide mowed two-tone bands across the open hill, like the yards (DESIGN "Map";
						-- critics: the slopes read as one flat default green)
						mat = Leafy
					end
					for y = 1, ny do
						local yb = Y_MIN + (y - 1) * RES
						-- measured in Studio: over a full cell, a cell with occupancy a has its
						-- surface at bottom + RES/2 + RES*a, so aim half a cell lower
						local occ = math.clamp((h - RES / 2 - yb) / RES, 0, 1)
						ocol[y][j] = occ
						mcol[y][j] = if occ > 0 then mat else Air
					end
				end
				mats[i] = mcol
				occs[i] = ocol
			end
			local region = Region3.new(Vector3.new(x0, Y_MIN, z0), Vector3.new(x0 + CHUNK * RES, yMax, z0 + CHUNK * RES))
			terrain:WriteVoxels(region, RES, mats, occs)
			if yield then
				task.wait()
			end
		end
	end
	Terrain.boulders(yield)
	workspace:SetAttribute("TerrainReady", true)
	return ("terrain written in %.1fs"):format(os.clock() - t0)
end

-- rock outcrops on each plot's banks (DESIGN "Map": the climb has silhouettes, not one empty
-- slope): clusters of half-buried terrain boulders where a slow noise swells, never on a yard,
-- street or road. Terrain, so they cost no parts.
function Terrain.boulders(yield: boolean?)
	local terrain = workspace.Terrain
	local Rock = Enum.Material.Limestone
	for i = 1, Map.PlotCount do
		local pcf = Map.plotCFrame(i)
		for lx = -150, 150, 26 do
			for lz = 24, 1150, 26 do
				-- jitter each grid spot so the outcrops don't line up
				local jx = lx + 10 * math.noise(lx / 37, lz / 37, 1.3)
				local jz = lz + 10 * math.noise(lx / 37, lz / 37, 5.9)
				local n = Hill.fbm(jx, jz, 110, 2, 7.7)
				if n < 0.3 or Hill.isWorked(jx, jz, 12) then
					continue
				end
				local h = Hill.localHeight(jx, jz)
				local r = 3 + 9 * math.clamp((n - 0.3) * 2.2, 0, 1)
				local base = pcf * Vector3.new(jx, h - r * 0.2, jz) -- sitting up on the grass, not buried like a heap
				terrain:FillBall(base, r, Rock)
				-- a smaller stone leaning on the big one
				terrain:FillBall(base + Vector3.new(r * 0.7, -r * 0.15, r * 0.4), r * 0.55, Rock)
			end
		end
		if yield then
			task.wait()
		end
	end
end

function Terrain.start()
	Terrain.build(true)
end

return Terrain

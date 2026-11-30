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

-- natural greens and earth (DESIGN "Map": a real-looking hill)
local COLORS = {
	[Enum.Material.Grass] = "#79B54E",
	[Enum.Material.LeafyGrass] = "#62A043",
	[Enum.Material.Rock] = "#9C948B",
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
	-- height, is it edge mountain, how much it is a cut (yards, roads, the avenue)
	local function height(x: number, z: number): (number, boolean, number)
		local edge = Hill.edgeHeight(x, z)
		local hp, worked = Hill.plotBlend(x, z, sample)
		local h = edge
		if hp and (hp >= edge or edge < 1) then -- (the road beds sit below a flat valley floor)
			h = hp
		else
			worked = 0
		end
		local mtn = edge > 1 and h == edge
		local hv, wv = Hill.valleyCut(x, z, h)
		return hv, mtn, math.max(worked, wv)
	end

	local hx = Map.WorldHalf[1] + MARGIN
	local hz = Map.WorldHalf[2] + MARGIN
	local wx0 = -math.ceil(hx / (RES * CHUNK)) * RES * CHUNK
	local wz0 = -math.ceil(hz / (RES * CHUNK)) * RES * CHUNK
	local cx = math.ceil(2 * -wx0 / (RES * CHUNK))
	local cz = math.ceil(2 * -wz0 / (RES * CHUNK))
	local Air, Grass, Leafy, Rock, Snow, Ground = Enum.Material.Air, Enum.Material.Grass, Enum.Material.LeafyGrass, Enum.Material.Rock, Enum.Material.Snow, Enum.Material.Ground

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
					-- patchy, like a real meadow: grass, leafy turf, bare earth on steep ground, rock
					-- on cliffs and outcrops, snow on the high peaks
					local patch = Hill.fbm(wx, wz, 45, 3, 4.2)
					local mat = Grass
					if wk[i + 1][j + 1] > 0.5 then
						mat = Leafy -- yards, streets and the avenue: plain turf (no grass blades) under the slabs
					elseif wk[i + 1][j + 1] > 0.05 and slope < 1.5 then
						mat = if patch > 0 then Leafy else Grass -- the banks around the cuts: grassed over
					elseif mtn[i + 1][j + 1] and h > 150 + patch * 30 then
						mat = Snow
					elseif slope > 1.25 + patch * 0.2 or (slope > 0.6 and patch > 0.5) then
						mat = Rock
					elseif slope > 0.95 + patch * 0.15 then
						mat = Ground
					elseif patch > 0.2 then
						mat = Leafy
					elseif patch < -0.6 and slope > 0.25 then
						mat = Ground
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
	workspace:SetAttribute("TerrainReady", true)
	return ("terrain written in %.1fs"):format(os.clock() - t0)
end

function Terrain.start()
	Terrain.build(true)
end

return Terrain

--!nonstrict
-- Plots (DESIGN "Map"): 6 plots along the avenue, each with 8 yards, a road that builds per gate,
-- a lookout; terrain under the yards; every model a stage can show has a template; free plots show
-- stage 1's starting machines.
return function(t)
	local RS = game:GetService("ReplicatedStorage")
	local SS = game:GetService("ServerStorage")
	local SSS = game:GetService("ServerScriptService")
	local Config = require(RS.Shared.Config)
	local FM = require(RS.Shared.Util.FactoryMath)
	local Plots = require(SSS.Server.Plots)
	local M, F = Config.Map, Config.Factory

	t.test("6 plots x 8 yards along the avenue, a road per gate, lookout, world edge", function()
		local plots = workspace:WaitForChild("Plots", 10)
		t.expect(#plots:GetChildren() == M.PlotCount, "plot count")
		for i = 1, M.PlotCount do
			local plot = plots:FindFirstChild("Plot" .. i)
			t.expect(plot, "Plot" .. i)
			local land = plot:FindFirstChild("Land")
			for k = 1, M.TerraceCount do
				t.expect(land:FindFirstChild("Terrace" .. k), ("plot %d yard %d"):format(i, k))
				if k < M.TerraceCount then
					local gate = plot:FindFirstChild("Gate" .. k)
					local pieces = 0
					for _, d in gate:GetDescendants() do
						if d:IsA("BasePart") and d:GetAttribute("OpenT") and d:GetAttribute("BuildOrder") then
							pieces += 1
						end
					end
					t.expect(pieces >= 20, ("plot %d gate %d road pieces: %d"):format(i, k, pieces))
				end
			end
			t.expect(land:FindFirstChild("Summit"), "lookout " .. i)
		end
		local walls = 0
		for _, d in workspace.World.EdgeWalls:GetChildren() do
			if d:GetAttribute("EdgeWall") then
				walls += 1
			end
		end
		t.expect(walls == 4, "4 edge walls")
	end)

	t.test("hedges stand between neighbouring plots, solid, from the avenue uphill", function()
		local lines = {}
		for _, w in workspace.World.PlotWalls:GetChildren() do
			t.expect(w:GetAttribute("PlotWall") == true, "wall tagged")
			local n, x, zMax = 0, nil, 0
			for _, p in w:GetChildren() do
				if p.Name == "Hedge" then
					n += 1
					t.expect(p.CanCollide and p.Anchored, "wall segment solid")
					x = p.Position.X
					zMax = math.max(zMax, math.abs(p.Position.Z))
				end
			end
			t.expect(n >= 15, "wall long enough: " .. n)
			table.insert(lines, x)
			-- past the last yard of the plots beside it
			t.expect(zMax > M.PlotFront + M.yardZ(M.TerraceCount), ("wall reaches %.0f"):format(zMax))
		end
		t.expect(#lines == 2 * 2 * #M.WallX, "a wall each side of the middle plots, both sides of the avenue")
		for _, x in lines do
			t.expect(math.abs(math.abs(x) - M.WallX[1]) < 1, "half way between plots")
		end
	end)

	t.test("the avenue and hub sit on the ground, not under it", function()
		t.waitFor(function()
			return workspace:GetAttribute("TerrainReady") == true
		end, 40)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { workspace.Terrain, workspace.World }
		for _, q in { { -260, 0 }, { 120, 4 }, { 0, -40 } } do
			local hit = workspace:Raycast(Vector3.new(q[1], 40, q[2]), Vector3.new(0, -80, 0), params)
			t.expect(hit and hit.Instance:IsA("BasePart") and hit.Instance ~= workspace.Terrain, ("road part on top at %d,%d"):format(q[1], q[2]))
		end
	end)

	t.test("terrain is written: yard floors are level ground at their height", function()
		t.waitFor(function()
			return workspace:GetAttribute("TerrainReady") == true
		end, 40)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { workspace.Terrain }
		for _, k in { 1, 4, 8 } do
			-- the middle of the yard's empty back-left corner
			local p = M.at(2, k, -50, 0, M.TerraceDepth - 8)
			local hit = workspace:Raycast(p + Vector3.new(0, 30, 0), Vector3.new(0, -60, 0), params)
			t.expect(hit ~= nil, "terrain under yard " .. k)
			t.expect(math.abs(hit.Position.Y - p.Y) < 1.2, ("yard %d ground at %.2f, floor %.2f"):format(k, hit.Position.Y, p.Y))
			-- yards are plain turf: no grass blades poking through the machines and floors
			t.expect(hit.Material == Enum.Material.LeafyGrass, ("yard %d turf is %s"):format(k, hit.Material.Name))
		end
	end)

	t.test("every model a stage can show has a template, and the button template exists", function()
		local templates = SS:WaitForChild("Templates", 10)
		t.expect(templates:FindFirstChild("Button"), "Button template")
		for k = 1, #F.Stages do
			local folder = templates:FindFirstChild("Stage" .. k)
			t.expect(folder, "Stage" .. k .. " templates")
			local all = { owned = {}, level = 0 }
			for _, it in F.Items do
				all.owned[it.key] = true
			end
			local keys = FM.visibleModels({ owned = { auto = true }, level = 0 })
			for _, key in FM.visibleModels(all) do
				table.insert(keys, key)
			end
			for _, key in { "store2", "belt2", "sqz2", "sqz3", "sqz4" } do
				table.insert(keys, key)
			end
			for _, key in keys do
				local m = folder:FindFirstChild(key)
				t.expect(m and m.PrimaryPart, ("Stage%d/%s template with a PrimaryPart"):format(k, key))
			end
		end
	end)

	t.test("free plots show stage 1's starting machines", function()
		t.waitFor(function()
			return Plots.ready
		end, 20)
		for i = 1, M.PlotCount do
			if Plots.owner(i) == nil then
				local f = workspace.Plots["Plot" .. i].Items:FindFirstChild("Stage1")
				t.expect(f, "Stage1 folder on free plot " .. i)
				for _, key in { "store1", "belt1", "sqz1" } do
					t.expect(f:FindFirstChild(key), ("plot %d shows %s"):format(i, key))
				end
				-- the thrower is the first thing you buy
				t.expect(f:FindFirstChild("thrower") == nil, ("plot %d has no thrower before its pad"):format(i))
			end
		end
	end)

	t.test("lowestFree picks the first gap", function()
		t.expect(Plots.lowestFree({}, 6) == 1, "empty")
		t.expect(Plots.lowestFree({ [1] = true, [3] = true }, 6) == 2, "gap")
		t.expect(Plots.lowestFree({ true, true, true, true, true, true }, 6) == nil, "full")
	end)
end

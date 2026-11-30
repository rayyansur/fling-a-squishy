--!nonstrict
-- Plots (DESIGN "Map"): 6 plots, each with 8 terraces, a summit, a gate up from every terrace but
-- the last, invisible edge walls; every model a stage can show has a template; free plots show
-- stage 1's starting machines.
return function(t)
	local RS = game:GetService("ReplicatedStorage")
	local SS = game:GetService("ServerStorage")
	local SSS = game:GetService("ServerScriptService")
	local Config = require(RS.Shared.Config)
	local FM = require(RS.Shared.Util.FactoryMath)
	local Plots = require(SSS.Server.Plots)
	local M, F = Config.Map, Config.Factory

	t.test("6 plots x 8 terraces, gates, summit, edge walls", function()
		local plots = workspace:WaitForChild("Plots", 10)
		t.expect(#plots:GetChildren() == M.PlotCount, "plot count")
		for i = 1, M.PlotCount do
			local plot = plots:FindFirstChild("Plot" .. i)
			t.expect(plot, "Plot" .. i)
			local land = plot:FindFirstChild("Land")
			for k = 1, M.TerraceCount do
				t.expect(land:FindFirstChild("Terrace" .. k), ("plot %d terrace %d"):format(i, k))
				if k < M.TerraceCount then
					local gate = plot:FindFirstChild("Gate" .. k)
					t.expect(gate and gate:FindFirstChild("Barrier"), ("plot %d gate %d"):format(i, k))
				end
			end
			t.expect(land:FindFirstChild("Summit"), "summit " .. i)
			local walls = 0
			for _, d in plot:GetDescendants() do
				if d:GetAttribute("EdgeWall") then
					walls += 1
				end
			end
			t.expect(walls >= M.TerraceCount * 2, "edge walls on plot " .. i .. ": " .. walls)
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
			local keys = FM.visibleModels({ owned = {}, level = 0 })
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
				for _, key in { "thrower", "store1", "belt1", "sqz1" } do
					t.expect(f:FindFirstChild(key), ("plot %d shows %s"):format(i, key))
				end
			end
		end
	end)

	t.test("lowestFree picks the first gap", function()
		t.expect(Plots.lowestFree({}, 6) == 1, "empty")
		t.expect(Plots.lowestFree({ [1] = true, [3] = true }, 6) == 2, "gap")
		t.expect(Plots.lowestFree({ true, true, true, true, true, true }, 6) == nil, "full")
	end)
end

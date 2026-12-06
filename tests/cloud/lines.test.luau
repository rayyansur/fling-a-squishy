--!nonstrict
-- Factory lines (DESIGN "The pipeline"): every stage's line has its own shape (turns, a different
-- route per stage), its lanes keep apart, upgraders stand on flat straight runs, no button sits
-- on a belt; every squeezer family moves (a Motion with parts that follow it); the yards wind up
-- the hill (offsets and turns), and every squishy type has a template.
return function(t)
	local RS = game:GetService("ReplicatedStorage")
	local SS = game:GetService("ServerStorage")
	local Config = require(RS.Shared.Config)
	local M = Config.Map
	local KEYS = { "belt2", "belt3", "upg1", "upg2", "upg3", "sqz2", "sqz3", "sqz4", "sqz5", "building", "in1", "in2", "in3", "out1", "out2", "out3", "out4" }

	t.test("each stage's line has its own shape, with turns", function()
		local shapes = {}
		for k = 1, M.TerraceCount do
			local l = M.line(k)
			t.expect(#l.runs >= 3, ("stage %d has %d runs"):format(k, #l.runs))
			local sig = {}
			for _, r in l.runs do
				table.insert(sig, ("%d"):format(math.floor(math.deg(r.yaw) + 0.5)))
			end
			local key = table.concat(sig, ",")
			t.expect(not shapes[key], ("stage %d repeats another stage's route"):format(k))
			shapes[key] = true
		end
	end)

	t.test("upgraders stand on flat straight runs and buttons stay off the belts", function()
		for k = 1, M.TerraceCount do
			local l = M.line(k)
			for tier = 1, 3 do
				local d = M.Lines[k].upg[tier]
				local ok = false
				for _, r in l.runs do
					if d >= r.s0 + l.width / 2 + 2 and d <= r.s0 + r.len - l.width / 2 - 2 and r.ay == r.by then
						ok = true
					end
				end
				t.expect(ok and d < l.beltEnd - 2, ("stage %d upgrader %d at %.0f"):format(k, tier, d))
			end
			for _, key in KEYS do
				local s = M.buttonSpot(k, key)
				t.expect(M.lineDist(k, s[1], s[2]) >= l.width / 2 + 3.5, ("stage %d button %s on the belt"):format(k, key))
			end
		end
	end)

	t.test("every squeezer moves: a motion and parts that follow it", function()
		for k = 1, M.TerraceCount do
			local stash = SS.Templates:FindFirstChild("Stage" .. k)
			for tier = 1, 5 do
				local sq = stash:FindFirstChild(if tier == 1 then "sqz1" else "sqz" .. tier)
				t.expect(sq, ("stage %d squeezer %d"):format(k, tier))
				local motion = sq:GetAttribute("Motion")
				t.expect(motion == "press" or motion == "swing" or motion == "jaw", ("stage %d tier %d motion %s"):format(k, tier, tostring(motion)))
				local movers = 0
				for _, d in sq:GetDescendants() do
					if d:GetAttribute("Move") then
						movers += 1
					end
				end
				t.expect(movers >= 2, ("stage %d tier %d movers %d"):format(k, tier, movers))
				if motion == "swing" then
					t.expect(sq:FindFirstChild("Pivot"), "swing pivot")
				end
				t.expect(sq:FindFirstChild("SlamPoint"), "slam point")
			end
		end
	end)

	t.test("buildings come in three build steps, with three furniture sets and four lawn decorations", function()
		for k = 1, M.TerraceCount do
			local stash = SS.Templates:FindFirstChild("Stage" .. k)
			local bld = stash:FindFirstChild("building")
			t.expect(bld, ("stage %d building"):format(k))
			local steps = {}
			for _, c in bld:GetChildren() do
				local s = c:GetAttribute("Step")
				if s then
					steps[s] = true
				end
			end
			t.expect(steps[1] and steps[2] and steps[3], ("stage %d building steps"):format(k))
			for _, key in { "in1", "in2", "in3", "out1", "out2", "out3", "out4" } do
				local d = stash:FindFirstChild(key)
				local props = 0
				for _, c in (d and d:GetChildren() or {}) do
					if c:IsA("Model") then
						props += 1
					end
				end
				t.expect(props >= 1, ("stage %d %s has %d models"):format(k, key, props))
			end
		end
	end)

	t.test("lawn decorations stand on the lawn, never on the factory floor", function()
		for k = 1, M.TerraceCount do
			local stash = SS.Templates:FindFirstChild("Stage" .. k)
			for g = 1, 4 do
				for _, c in stash["out" .. g]:GetChildren() do
					if c:IsA("Model") then
						local p = c:GetPivot().Position
						local onFloor = p.X > M.Field.x1 - 0.5 and p.Z > M.WalkwayZ - 0.5
						t.expect(not onFloor, ("stage %d out%d: %s at (%.1f, %.1f) is on the floor"):format(k, g, c.Name, p.X, p.Z))
					end
				end
			end
		end
	end)

	t.test("the yards wind up the hill, and every squishy type has a model", function()
		local moved = 0
		for k = 1, M.TerraceCount do
			if M.YardX[k] ~= 0 or M.YardYaw[k] ~= 0 then
				moved += 1
			end
			if k > 1 then
				t.expect(M.yardY(k) > M.yardY(k - 1), "yards climb")
			end
		end
		t.expect(moved >= 6, "yards wind: " .. moved)
		local sq = RS:WaitForChild("Assets", 10):FindFirstChild("Squishies")
		t.expect(sq, "squishy templates")
		for _, ty in Config.Squishies.Types do
			t.expect(sq:FindFirstChild(ty.id), "template " .. ty.id)
		end
	end)
	t.test("upgraders carry no multiplier sign; every yard has its path and catch bowl", function()
		for k = 1, M.TerraceCount do
			local stash = SS.Templates:FindFirstChild("Stage" .. k)
			for tier = 1, 3 do
				local up = stash:FindFirstChild("upg" .. tier)
				t.expect(up and up:FindFirstChild("Plaque", true) == nil, ("stage %d upgrader %d still has a sign"):format(k, tier))
			end
		end
		local yard = workspace.Plots.Plot1.Land:FindFirstChild("Terrace1")
		local stones, bowl = 0, false
		for _, c in yard:GetChildren() do
			if c.Name == "PathStrip" then -- one strip per path leg (round 35: no more stone rows)
				stones += 1
			elseif c.Name == "catch_mat" then
				bowl = true
			end
		end
		t.expect(stones >= 3, ("yard 1 has %d path strips"):format(stones))
		t.expect(bowl, "yard 1 has no catch bowl")
	end)
	t.test("every squeezer tier stands on its yard (or on its own deck), never out over the bank or street", function()
		local SS = game:GetService("ServerStorage")
		local templates = SS:WaitForChild("Templates", 10)
		local Mp = require(game:GetService("ReplicatedStorage").Shared.Config).Map
		for k = 1, Mp.TerraceCount do
			for tier = 1, 5 do
				local m = templates["Stage" .. k]:FindFirstChild("sqz" .. tier)
				t.expect(m, ("stage %d sqz%d template"):format(k, tier))
				local decks = {}
				for _, d in m:GetChildren() do
					if d.Name == "Deck" then
						table.insert(decks, d)
					end
				end
				local function onDeck(pt)
					for _, d in decks do
						local rel = d.CFrame:PointToObjectSpace(Vector3.new(pt.X, d.Position.Y, pt.Z))
						if math.abs(rel.X) <= d.Size.X / 2 + 0.6 and math.abs(rel.Z) <= d.Size.Z / 2 + 0.6 then
							return true
						end
					end
					return false
				end
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") and p.Transparency < 1 and p.Name ~= "Footing" then
						local h = p.Size / 2
						for _, cx in { -1, 1 } do
							for _, cz in { -1, 1 } do
								local w = p.CFrame:PointToWorldSpace(Vector3.new(cx * h.X, 0, cz * h.Z))
								local inYard = math.abs(w.X) <= Mp.HalfWidth + 0.5 and w.Z >= -0.5 and w.Z <= Mp.TerraceDepth + 0.5
								t.expect(inYard or onDeck(w), ("stage %d sqz%d: %s hangs off the yard at (%.1f, %.1f)"):format(k, tier, p.Name, w.X, w.Z))
							end
						end
					end
				end
			end
		end
	end)
end

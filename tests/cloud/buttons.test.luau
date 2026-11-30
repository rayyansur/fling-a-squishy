--!nonstrict
-- Buy buttons (DESIGN "Core loop"): a fresh stage shows only Auto; each buy reveals what comes
-- after it; with everything bought only the gate is left; the last stage has no gate. Thrower
-- prompts are held 0.5 s with a custom UI.
return function(t)
	local RS = game:GetService("ReplicatedStorage")
	local SS = game:GetService("ServerStorage")
	local Config = require(RS.Shared.Config)
	local FM = require(RS.Shared.Util.FactoryMath)
	local F = Config.Factory
	local last = #F.Stages

	t.test("a fresh stage offers Auto first, and buying reveals the next buttons", function()
		local st = { owned = {}, level = 0 }
		local b = FM.availableButtons(1, st, last)
		t.expect(#b == 1 and b[1] == "auto", "fresh: " .. table.concat(b, ","))
		st.owned.auto = true
		b = FM.availableButtons(1, st, last)
		t.expect(table.find(b, "upg1") and table.find(b, "store2"), "after auto: " .. table.concat(b, ","))
	end)

	t.test("buying in ramp order reaches the gate; stage 8 has no gate", function()
		for _, k in { 1, last } do
			local st = { owned = {}, level = 0 }
			local guard = 0
			while guard < 100 do
				guard += 1
				local b = FM.availableButtons(k, st, last)
				if #b == 0 then
					break
				end
				table.sort(b, function(x, y)
					return FM.price(k, x) < FM.price(k, y)
				end)
				st.owned[b[1]] = true
			end
			local count = 0
			for _ in st.owned do
				count += 1
			end
			local expected = if k == last then #F.Items - 1 else #F.Items
			t.expect(count == expected, ("stage %d bought %d of %d"):format(k, count, expected))
			t.expect((st.owned.gate == true) == (k ~= last), "gate on stage " .. k)
		end
	end)

	t.test("every thrower and belt has held, custom-UI x1 (E) and x10 (R) upgrade prompts", function()
		local templates = SS:WaitForChild("Templates", 10)
		for k = 1, last do
			local stash = templates["Stage" .. k]
			local machines = { { "thrower", "LevelPrompt" }, { "belt1", "BeltPrompt" }, { "belt2", "BeltPrompt" }, { "belt3", "BeltPrompt" } }
			for _, mc in machines do
				local model = stash:FindFirstChild(mc[1])
				for _, name in { mc[2], mc[2] .. "10" } do
					local pp = model and model:FindFirstChild(name, true)
					local where = ("stage %d %s %s"):format(k, mc[1], name)
					t.expect(pp and pp:IsA("ProximityPrompt"), where)
					t.expect(math.abs(pp.HoldDuration - Config.Game.PromptHold) < 1e-6, where .. " hold 0.5 s")
					t.expect(pp.Style == Enum.ProximityPromptStyle.Custom, where .. " custom UI")
					t.expect(pp:GetAttribute("Stage") == k, where .. " stage attribute")
					local key = if string.sub(name, -2) == "10" then Enum.KeyCode.R else Enum.KeyCode.E
					t.expect(pp.KeyboardKeyCode == key, where .. " key")
				end
			end
		end
	end)

	t.test("a gate's force field fades when it opens and comes back when shut", function()
		local Plots = require(game:GetService("ServerScriptService").Server.Plots)
		local gate = workspace.Plots.Plot1:FindFirstChild("Gate1")
		t.expect(gate ~= nil, "Gate1 exists")
		local function field()
			for _, d in gate:GetDescendants() do
				if d:IsA("BasePart") and d.Name == "Bars" and d:GetAttribute("ShutT") == 0.82 then
					return d
				end
			end
			return nil
		end
		local f = field()
		t.expect(f ~= nil, "force field part")
		Plots.setGate(1, 1, true)
		t.expect(f.Transparency == 1 and gate.Barrier.CanCollide == false, "open: field gone, walk through")
		Plots.setGate(1, 1, false)
		t.expect(math.abs(f.Transparency - 0.82) < 1e-6 and gate.Barrier.CanCollide == true, "shut again")
	end)

	t.test("item names and ids round-trip", function()
		for k = 1, last do
			for _, it in F.Items do
				local s, key = FM.parse(FM.id(k, it.key))
				t.expect(s == k and key == it.key, "parse " .. FM.id(k, it.key))
				t.expect(FM.itemName(k, it.key) ~= it.key, "name for " .. it.key)
			end
		end
		t.expect(FM.parse("s9_auto") == nil and FM.parse("s1_nope") == nil, "bad ids refused")
	end)
end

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

	t.test("every thrower has a held, custom-UI upgrade prompt", function()
		local templates = SS:WaitForChild("Templates", 10)
		for k = 1, last do
			local thr = templates["Stage" .. k]:FindFirstChild("thrower")
			local pp = thr and thr:FindFirstChild("LevelPrompt", true)
			t.expect(pp and pp:IsA("ProximityPrompt"), "stage " .. k .. " prompt")
			t.expect(math.abs(pp.HoldDuration - Config.Game.PromptHold) < 1e-6, "hold 0.5 s")
			t.expect(pp.Style == Enum.ProximityPromptStyle.Custom, "custom UI")
			t.expect(pp:GetAttribute("Stage") == k, "stage attribute")
		end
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

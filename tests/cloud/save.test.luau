--!nonstrict
-- Saves: the factory uses its own store (v1 was never public, nothing migrates), and a fresh
-- profile has every field the game reads.
return function(t)
	local RS = game:GetService("ReplicatedStorage")
	local Config = require(RS.Shared.Config)
	local D = Config.Data

	t.test("factory store and defaults", function()
		t.expect(D.store == "FAS_Factory_v1", "store " .. tostring(D.store))
		local d = D.defaults
		t.expect(d.cash == 20 and d.earned == 0, "money: the first buy is affordable from the start")
		t.expect(type(d.stages) == "table" and #d.stages == 0, "stages start empty (stage 1 opens on load)")
		t.expect(type(d.dex) == "table", "dex")
		for _, k in { "throws", "caught", "squeezed" } do
			t.expect(d.stats[k] == 0, "stat " .. k)
		end
		t.expect(d.settings.music and d.settings.sfx and d.settings.offers, "settings default on")
	end)
end

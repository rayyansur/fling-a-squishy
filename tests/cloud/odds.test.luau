--!nocheck
-- Squishy odds (DESIGN "The 8 stages"): weights sum to 100, one subtype per rarity on every type,
-- luck only shifts Rare and above, Giant is a separate roll.
return function(t)
	local RS = game:GetService("ReplicatedStorage")
	local Config = require(RS.Shared.Config)
	local FM = require(RS.Shared.Util.FactoryMath)
	local S = Config.Squishies

	t.test("rarity weights sum to 100; every type has 6 subtypes, one per rarity", function()
		local total = 0
		for _, r in S.Rarities do
			total += r.weight
		end
		t.expect(math.abs(total - 100) < 1e-9, "sum " .. total)
		for _, ty in S.Types do
			t.expect(#ty.subs == #S.Rarities, ty.id .. " subtypes")
			for i, sub in ty.subs do
				t.expect(sub.rarity == i, sub.id .. " rarity order")
			end
		end
	end)

	t.test("luck raises only Rare+ odds", function()
		local base, lucky = FM.odds(1), FM.odds(2)
		t.expect(lucky[1] < base[1] and lucky[2] < base[2], "commons drop")
		t.expect(lucky[3] > base[3] and lucky[6] > base[6], "rares rise")
		t.expect(math.abs(base[3] / base[4] - lucky[3] / lucky[4]) < 1e-9, "ratios inside Rare+ kept")
	end)

	t.test("rollRarity maps the unit interval onto the odds", function()
		t.expect(FM.rollRarity(1, 0) == 1, "0 -> common")
		t.expect(FM.rollRarity(1, 0.999999) == 6, "top -> mythic")
		t.expect(FM.rollRarity(1, 0.56) == 2, "just past common")
		t.expect(S.GiantChance > 0 and S.GiantChance < 0.05, "giant is rare")
	end)
end

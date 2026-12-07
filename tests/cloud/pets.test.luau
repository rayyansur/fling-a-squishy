--!nonstrict
-- Pets (rounds 89-90): eggs and their odds, names, buffs, merges, Tier III specials, the Robux
-- egg, the egg stands on the hub plaza.
return function(t)
	local RS = game:GetService("ReplicatedStorage")
	local Config = require(RS.Shared.Config)
	local PM = require(RS.Shared.Util.PetMath)
	local PC = Config.Pets
	local S = Config.Squishies

	t.test("names read like 'Mythic: Butter Pet Tier III', mutations in front", function()
		t.expect(PM.name({ id = 1, s = 2, r = 6, t = 3, m = 1 }) == "Mythic: Butter Pet Tier III", PM.name({ id = 1, s = 2, r = 6, t = 3, m = 1 }))
		t.expect(PM.name({ id = 1, s = 1, r = 1, t = 1, m = 3 }) == "Rainbow Common: Dumpling Pet Tier I", "rainbow prefix")
	end)

	t.test("the cheapest egg gives only Common, Uncommon or Rare, weighted; dearer eggs are better", function()
		local basic = PC.Eggs[1]
		t.expect(basic.weights[1] > basic.weights[2] and basic.weights[2] > basic.weights[3] and basic.weights[3] > 0, "basic weighted C > U > R")
		for r = 4, 6 do
			t.expect(basic.weights[r] == 0, "basic egg has no rarity " .. r)
		end
		local function avg(e)
			local tot, sum = 0, 0
			for r, w in e.weights do
				tot += w
				sum += w * r
			end
			return sum / tot
		end
		for i = 2, #PC.Eggs do
			t.expect(avg(PC.Eggs[i]) > avg(PC.Eggs[i - 1]), "egg " .. i .. " rolls better than the one before")
			if not PC.Eggs[i].product then
				t.expect(PM.eggPrice(i) >= PM.eggPrice(i - 1) * 1000, "egg " .. i .. " costs much more")
			end
		end
		t.expect(PM.eggPrice(1) > 0 and PM.eggPrice(1) == PC.Eggs[1].price, "a flat cash price")
		-- rolls follow the weights
		local rng = Random.new(7)
		local counts = { 0, 0, 0, 0, 0, 0 }
		local muts = { 0, 0, 0 }
		for _ = 1, 20000 do
			local r, s, m = PM.roll(1, rng:NextNumber(), rng:NextNumber(), rng:NextNumber())
			counts[r] += 1
			muts[m] += 1
			t.expect(s >= 1 and s <= #PC.Species, "species in range")
		end
		t.expect(counts[4] + counts[5] + counts[6] == 0, "never above Rare from a basic egg")
		t.expect(math.abs(counts[1] / 20000 - 0.64) < 0.02, "common ~64%: " .. counts[1] / 20000)
		t.expect(math.abs(counts[3] / 20000 - 0.08) < 0.01, "rare ~8%: " .. counts[3] / 20000)
		t.expect(muts[2] > muts[3] and muts[3] > 0, "golden more common than rainbow, both happen")
	end)

	t.test("merging three into the next tier is worth more than the three; rarer and mutated is stronger", function()
		for tier = 2, #PC.Tiers do
			t.expect(PC.Tiers[tier].power > PC.Tiers[tier - 1].power * PC.MergeCount, "tier " .. tier .. " beats three of the tier below")
		end
		local base = { id = 1, s = 1, r = 1, t = 1, m = 1 }
		local function cash(p)
			return PM.buffs(p).cash or 0
		end
		t.expect(cash({ id = 1, s = 1, r = 2, t = 1, m = 1 }) > cash(base), "rarer")
		t.expect(cash({ id = 1, s = 1, r = 1, t = 1, m = 2 }) > cash(base), "golden")
		t.expect(cash({ id = 1, s = 1, r = 1, t = 1, m = 3 }) > cash({ id = 1, s = 1, r = 1, t = 1, m = 2 }), "rainbow beats golden")
		t.expect(PM.canMerge({ id = 1, s = 1, r = 1, t = 2, m = 1 }) and not PM.canMerge({ id = 1, s = 1, r = 1, t = 3, m = 1 }), "Tier III is the top")
		t.expect(PM.same(base, { id = 9, s = 1, r = 1, t = 1, m = 1 }) and not PM.same(base, { id = 9, s = 1, r = 1, t = 1, m = 2 }), "same ignores id, not mutation")
	end)

	t.test("every species has a look in every rarity, and buffs cover cash, luck, catch and speeds", function()
		t.expect(#PC.Species == #S.Types, "one species per squishy type")
		local kinds = {}
		for s, sp in PC.Species do
			for r = 1, #S.Rarities do
				local sub = PM.sub({ id = 0, s = s, r = r, t = 1, m = 1 })
				t.expect(sub and sub.rarity == r, ("species %d rarity %d has a subtype"):format(s, r))
			end
			for kind in sp.buffs do
				t.expect(PC.Buffs[kind] ~= nil, "known buff " .. kind)
				kinds[kind] = true
			end
		end
		for kind in PC.Buffs do
			if string.sub(kind, 1, 4) ~= "line" then
				t.expect(kinds[kind], "some pet gives " .. kind)
			end
		end
		-- totals are capped
		local many = {}
		for i = 1, 50 do
			many[i] = { id = i, s = 8, r = 6, t = 3, m = 3 }
		end
		local tot = PM.totals(many)
		for kind, b in PC.Buffs do
			t.expect(tot[kind] <= b.cap, kind .. " capped")
		end
		local packed = PM.pack({ { id = 1, s = 2, r = 6, t = 3, m = 3 }, { id = 2, s = 1, r = 1, t = 1, m = 1 } })
		local back = PM.unpack(packed)
		t.expect(#back == 2 and back[1].s == 2 and back[1].r == 6 and back[1].t == 3 and back[1].m == 3, "pack round trip")
	end)

	t.test("hatches get louder with the egg, mutations and top rarities", function()
		t.expect(PM.drama(3, 3, 1) > PM.drama(1, 3, 1), "royal egg louder")
		t.expect(PM.drama(1, 1, 3) > PM.drama(1, 1, 2) and PM.drama(1, 1, 2) > PM.drama(1, 1, 1), "mutations louder")
		t.expect(PM.drama(3, 6, 1) > PM.drama(3, 4, 1), "mythic louder")
	end)

	t.test("round 90 nerf: three of the best pets stay near the 2x Cash pass; Tier I commons are small", function()
		t.expect(PC.Buffs.cash.cap <= 1.5, "cash cap")
		local c = PM.buffs({ id = 1, s = 1, r = 1, t = 1, m = 1 }).cash
		t.expect(c > 0 and c < 0.05, "common Tier I dumpling under +5%: " .. c)
		local top = PM.totals({ { id = 1, s = 1, r = 6, t = 3, m = 3 }, { id = 2, s = 1, r = 6, t = 3, m = 3 }, { id = 3, s = 1, r = 6, t = 3, m = 3 } })
		t.expect(top.cash <= 1.5, "top cash capped")
	end)

	t.test("every Tier III pet has a special: its own squishy pays more (Cloud also walks faster)", function()
		for s = 1, #PC.Species do
			t.expect(PM.special({ id = 1, s = s, r = 1, t = 2, m = 1 }) == nil, "no special below Tier III")
			local sp = PM.special({ id = 1, s = s, r = 1, t = 3, m = 1 })
			t.expect(sp and sp.name ~= "" and (sp.buffs["line" .. s] or 0) > 0, "species " .. s .. " Tier III boosts line " .. s)
			t.expect((PM.buffs({ id = 1, s = s, r = 1, t = 3, m = 1 })["line" .. s] or 0) > 0, "buffs include the special")
			local hi = PM.special({ id = 1, s = s, r = 6, t = 3, m = 3 })
			t.expect(hi.buffs["line" .. s] > sp.buffs["line" .. s], "rarer + mutated special is stronger")
		end
		t.expect((PM.special({ id = 1, s = 6, r = 1, t = 3, m = 1 }) :: any).buffs.walk > 0, "Cloud Step adds walk speed")
		t.expect(#PM.describe(PM.buffs({ id = 1, s = 1, r = 1, t = 3, m = 1 })) >= 2, "special shows in the buff lines")
	end)

	t.test("the Star Egg is a Robux product with Epic-or-better odds", function()
		local star
		for _, e in PC.Eggs do
			if e.product then
				star = e
			end
		end
		t.expect(star ~= nil, "a Robux egg")
		local Products = require(RS.Kit.Products)
		t.expect(Products.get("products", star.product) ~= nil, "declared in monetization.json")
		t.expect(star.weights[1] == 0 and star.weights[2] == 0 and star.weights[3] == 0 and star.weights[6] > 0, "Epic or better, Mythic possible")
	end)

	t.test("the egg stands sit on the hub plaza (not on plots), one per egg, and the hatch has its egg models", function()
		local pod = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("Hub") and workspace.World.Hub:FindFirstChild("EggPodium")
		t.expect(pod, "World.Hub.EggPodium")
		local prompts = 0
		for _, d in pod:GetDescendants() do
			if d:IsA("ProximityPrompt") and d.Name == "EggPrompt" then
				prompts += 1
				t.expect(PC.Eggs[d:GetAttribute("Egg")] ~= nil, "prompt names its egg")
				local pos = (d.Parent :: BasePart).Position
				t.expect(Vector3.new(pos.X, 0, pos.Z).Magnitude < Config.Map.HubRadius, "inside the plaza")
				t.expect(math.abs(pos.Z) > Config.Map.AvenueHalfWidth, "off the avenue")
			end
		end
		t.expect(prompts == #PC.Eggs, "stand prompts: " .. prompts)
		for _, plot in workspace:FindFirstChild("Plots"):GetChildren() do
			t.expect(plot:FindFirstChild("EggPodium") == nil, plot.Name .. " has no podium of its own")
		end
		local eggs = RS:FindFirstChild("PetEggs")
		for _, n in { "pet_egg", "pet_egg_top", "pet_egg_bot" } do
			t.expect(eggs and eggs:FindFirstChild(n), "egg model " .. n)
		end
		t.expect(Config.Data.defaults.pets and Config.Data.defaults.equipped and Config.Data.defaults.petNext == 1, "save has pets")
	end)
end

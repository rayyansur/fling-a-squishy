--!nonstrict
-- Factory economy (DESIGN "Progression"): price ramps go up within and across stages, stage
-- values grow x30, thrower levels and milestones, throughput = min(belt, squeezer), number
-- formatting up to decillions. Plain tables, no players.
return function(t)
	local RS = game:GetService("ReplicatedStorage")
	local Config = require(RS.Shared.Config)
	local FM = require(RS.Shared.Util.FactoryMath)
	local Format = require(RS.Shared.Util.Format)
	local F = Config.Factory

	t.test("prices rise along each stage's ramp and every stage costs more than the last", function()
		for k = 1, #F.Stages do
			local last = 0
			for _, it in F.Items do
				local p = FM.price(k, it.key)
				t.expect(p >= last, ("stage %d %s cheaper than the item before"):format(k, it.key))
				last = p
			end
			if k > 1 then
				t.expect(FM.price(k, "auto") > FM.price(k - 1, "auto"), "stage " .. k .. " auto not pricier")
				t.expect(FM.price(k, "gate") > FM.price(k - 1, "gate"), "stage " .. k .. " gate not pricier")
			end
		end
		t.expect(FM.baseValue(2) == FM.baseValue(1) * F.StageGrowth, "x30 per stage")
	end)

	t.test("thrower levels: cost grows, catch and speed improve, milestones double (x3 at 100s)", function()
		t.expect(FM.levelCost(1, 10) > FM.levelCost(1, 9), "level cost grows")
		t.expect(FM.catch(5) == FM.catch(0) + 1, "+1 catch every 5 levels")
		t.expect(FM.autoInterval(50) < FM.autoInterval(0), "faster with levels")
		t.expect(FM.autoInterval(10000) == F.AutoIntervalMin, "interval floor")
		t.expect(FM.milestoneMult(9) == 1 and FM.milestoneMult(10) == 2, "first milestone at 10")
		t.expect(FM.milestoneMult(100) == 2 * 2 * 2 * 3, "x3 at 100")
		t.expect(FM.nextMilestone(10) == 25 and FM.nextMilestone(500) == nil, "next milestone")
	end)

	t.test("throughput is min(belt, squeezer); upgraders and squeezer tiers multiply value", function()
		local st = { owned = {}, level = 0 }
		t.expect(FM.processRate(st) == math.min(F.BeltRate[1], F.SqueezeRate[1]), "tier 1")
		st.owned.sqz2 = true
		st.owned.sqz3 = true
		t.expect(FM.tier(st, "squeezer") == 3, "highest squeezer tier")
		t.expect(FM.processRate(st) == math.min(F.BeltRate[1], F.SqueezeRate[3]), "belt caps it")
		local before = FM.machineMult(st)
		st.owned.upg1 = true
		t.expect(math.abs(FM.machineMult(st) / before - F.UpgraderMult[1]) < 1e-9, "upgrader multiplies")
		t.expect(FM.storageCap({ owned = { store2 = true }, level = 0 }) == F.StorageCap[2], "storage tier")
	end)

	t.test("numbers format up to decillions, never 1e+", function()
		t.expect(Format.abbrev(100000) == "100K", "100K got " .. Format.abbrev(100000))
		t.expect(Format.abbrev(270000) == "270K", "270K")
		t.expect(Format.abbrev(500e6) == "500M", "500M")
		local big = Format.abbrev(3.2e33)
		t.expect(big == "3.2Dc", "decillions got " .. big)
		t.expect(not string.find(Format.abbrev(FM.price(8, "gate")), "e", 1, true), "stage 8 gate")
	end)
end

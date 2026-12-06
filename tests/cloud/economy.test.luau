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

	t.test("the first catch pays a one-time bonus that covers the first pad, which says what it does", function()
		local G = Config.Game
		t.expect(type(G.FirstCatchBonus) == "number" and Config.Data.defaults.cash + G.FirstCatchBonus >= FM.price(1, "auto") + FM.price(1, "upg1"), "start cash + bonus buys the first two pads")
		t.expect(FM.itemName(1, "auto"):find("^Auto ") ~= nil, "first pad names itself Auto")
		t.expect(FM.itemEffect("auto"):find("for you") ~= nil, "first pad says it throws for you")
	end)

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
		t.expect(FM.catch(2) == FM.catch(0) + 1, "the first levels add catch quickly")
		t.expect(FM.catch(100) - FM.catch(50) < FM.catch(50) - FM.catch(0), "catch gains slow down (diminishing)")
		t.expect(FM.catch(10000) > FM.catch(1000), "never capped")
		t.expect(FM.autoInterval(50) < FM.autoInterval(0), "faster with levels")
		t.expect(FM.autoInterval(300) > F.AutoIntervalMin and FM.autoInterval(300) < F.AutoIntervalMin + 0.01 and FM.autoInterval(100000) >= F.AutoIntervalMin, "interval eases toward its floor, never below")
		-- belt levels: line speed grows forever but each level adds less while it costs more
		t.expect(FM.lineMult(0) == 1, "level 0 belt = x1")
		local g1, g100 = FM.lineMult(1) - FM.lineMult(0), FM.lineMult(101) - FM.lineMult(100)
		t.expect(g1 > 0.1 and g100 > 0 and g100 < g1 / 10, "belt gains diminish")
		t.expect(FM.beltLevelCost(1, 101) > FM.beltLevelCost(1, 100) * 1.1, "belt costs keep growing")
		t.expect(FM.levelCostN(1, 0, 10) == (function()
			local s = 0
			for j = 0, 9 do
				s += FM.levelCost(1, j)
			end
			return s
		end)(), "x10 costs the sum of 10 levels")
		local st = { owned = {}, level = 0, belt = 10 }
		t.expect(math.abs(FM.processRate(st) - math.min(F.BeltRate[1], F.SqueezeRate[1]) * FM.lineMult(10)) < 1e-9, "belt level speeds the line")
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
		t.expect(Format.abbrev(174.5) == "174" and Format.abbrev(8.8) == "8.8", "tenths only below 100")
		t.expect(Format.abbrev(500e6) == "500M", "500M")
		local big = Format.abbrev(3.2e33)
		t.expect(big == "3.2Dc", "decillions got " .. big)
		t.expect(not string.find(Format.abbrev(FM.price(8, "gate")), "e", 1, true), "stage 8 gate")
	end)
end

--!nonstrict
-- Free rewards (DESIGN "Return hooks"): daily login, playtime gifts, codes and quests all pay
-- minutes of income, the quest stats are ones the factory counts, and the save defaults hold
-- the settings sliders.
return function(t)
	local RS = game:GetService("ReplicatedStorage")
	local SSS = game:GetService("ServerScriptService")
	local Config = require(RS.Shared.Config)
	local Rewards = require(SSS.Kit.Rewards)
	local R = Config.Rewards

	t.test("every reward pays minutes of income, never below the floor", function()
		t.expect(#R.daily == 7, "a 7-day streak")
		for i, r in R.daily do
			t.expect(type(r.Minutes) == "number" and r.Minutes > 0, "day " .. i)
		end
		t.expect(R.daily[7].Minutes > R.daily[1].Minutes, "day 7 is the big one")
		t.expect(R.cash({ Minutes = 2 }, 0) == R.FloorPerMinute * 2, "floor for a fresh factory")
		t.expect(R.cash({ Minutes = 2 }, 1000) == 120000, "2 minutes of $1k/s")
		for i, p in R.playtime do
			t.expect(p.minutes > 0 and p.reward.Minutes > 0, "playtime " .. i)
		end
	end)

	t.test("quests count stats the factory reports", function()
		local known = { Caught = true, Squeezed = true, Levels = true, NewSquishies = true, Stages = true }
		for _, kind in { "daily", "weekly" } do
			local def = R.quests[kind]
			t.expect(#def.pool >= def.count, kind .. " pool too small")
			for _, q in def.pool do
				t.expect(known[q.stat], "unknown stat " .. q.stat)
				t.expect(q.goal > 0 and q.reward.Minutes > 0 and type(q.text) == "string", q.id)
			end
		end
		-- progress counts up and stops at the goal
		local qs: any = {}
		Rewards.rollover(qs, "daily", 1, R.quests.daily, 1)
		t.expect(#qs.daily.list == R.quests.daily.count, "rolled 3 daily quests")
		local slot = qs.daily.list[1]
		local q
		for _, x in R.quests.daily.pool do
			if x.id == slot.id then
				q = x
			end
		end
		Rewards.progress(qs, R.quests, q.stat, q.goal + 5)
		t.expect(slot.progress >= q.goal, "progress reached the goal")
	end)

	t.test("codes redeem once and are case-insensitive", function()
		local used = {}
		local status, code = Rewards.codeCheck(R.codes, used, "release", os.time())
		t.expect(status == "ok" and code == "RELEASE", "release -> " .. tostring(status))
		used[code] = true
		t.expect(Rewards.codeCheck(R.codes, used, "RELEASE", os.time()) == "used", "second use")
		t.expect(Rewards.codeCheck(R.codes, used, "NOPE", os.time()) == "invalid", "unknown code")
	end)

	t.test("settings defaults: volumes full, offers on", function()
		local s = Config.Data.defaults.settings
		t.expect(s.musicVol == 1 and s.sfxVol == 1 and s.offers == true, "defaults")
	end)
end

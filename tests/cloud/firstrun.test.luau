--!nonstrict
-- A new player's first half minute: they land a few steps short of the slingshot pad (the first
-- buy is a step they take, not an auto-buy on arrival), facing it, and a fresh slingshot throws
-- its first net soon after the buy (the buy cut holds on it).
return function(t)
	local RS = game:GetService("ReplicatedStorage")
	local Config = require(RS.Shared.Config)
	local Map = Config.Map
	local G = Config.Game
	local F = Config.Factory

	t.test("spawn is short of the slingshot pad", function()
		local s, pad = Map.SpawnLocal, { -17, 9 }
		local d = math.sqrt((s[1] - pad[1]) ^ 2 + (s[2] - pad[2]) ^ 2)
		t.expect(d > 4.5 and d < 10, "spawn to pad distance " .. d)
		t.expect(s[1] < pad[1], "the pad is ahead (+X, the way the spawn faces)")
	end)

	t.test("first net comes soon after a fresh schedule", function()
		t.expect(type(G.FirstThrowDelay) == "number", "FirstThrowDelay set")
		t.expect(G.FirstThrowDelay > 0 and G.FirstThrowDelay < F.AutoIntervalBase, "first throw delay " .. tostring(G.FirstThrowDelay))
	end)
end

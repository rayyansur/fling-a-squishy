--!nocheck
-- The hub's Robux shop and all-time boards (money, playtime): they're on the plaza, clear of the
-- walk to the middle plots and of the egg stands, the money board's log encoding round-trips and
-- the playtime board reads in minutes, hours and days.
return function(t)
	local RS = game:GetService("ReplicatedStorage")
	local SSS = game:GetService("ServerScriptService")
	local Map = require(RS.Shared.Config).Map

	local function inPlaza(x, z, margin)
		for j = 0, 5 do
			local a = math.rad(j * 60 + 30)
			if x * math.sin(a) + z * math.cos(a) > Map.HubRadius - margin then
				return false
			end
		end
		return true
	end

	t.test("shop and boards stand on the plaza, clear of paths and eggs", function()
		local spots = { Map.ShopAt, Map.BoardsAt[1], Map.BoardsAt[2] }
		for i, p in spots do
			t.expect(inPlaza(p[1], p[2], 9), "spot " .. i .. " on the plaza")
			t.expect(math.abs(p[1]) > 7 + 7, "spot " .. i .. " clear of the walk to the middle plots")
			t.expect(math.abs(p[2]) > 11 + 5, "spot " .. i .. " clear of the avenue")
			for k, ang in Map.EggRingAngles do
				local a = math.rad(ang)
				local ex, ez = math.sin(a) * Map.EggRingRadius, math.cos(a) * Map.EggRingRadius
				t.expect(math.sqrt((p[1] - ex) ^ 2 + (p[2] - ez) ^ 2) > 16, "spot " .. i .. " clear of egg " .. k)
			end
		end
	end)

	t.test("the hub has its shop and boards", function()
		local hub = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("Hub")
		t.expect(hub ~= nil, "hub")
		local shop = hub:FindFirstChild("RobuxShop")
		t.expect(shop and shop:FindFirstChild("ShopPrompt", true) ~= nil, "shop prompt")
		local boards = hub:FindFirstChild("Boards")
		t.expect(boards and boards:FindFirstChild("Money") and boards:FindFirstChild("Playtime"), "both boards")
		-- every part of the storefront stands on the plaza and off the avenue
		for _, d in shop:GetDescendants() do
			if d:IsA("BasePart") then
				local p = d.Position
				t.expect(inPlaza(p.X, p.Z, 1), d.Name .. " on the plaza")
				t.expect(math.abs(p.Z) > 11 and math.abs(p.X) > 7, d.Name .. " off the paths")
			end
		end
	end)

	t.test("playtime counts whole minutes and reads short", function()
		local Boards = require(SSS.Server.Boards)
		t.expect(Boards.minutes({ stats = { playSeconds = 125 } }) == 2, "125 s = 2 min")
		t.expect(Boards.minutes({ stats = {} }) == 0, "no playtime yet")
		t.expect(Boards.formatMinutes(45) == "45m", "minutes")
		t.expect(Boards.formatMinutes(200) == "3h 20m", "hours")
		t.expect(Boards.formatMinutes(60 * 24 * 12 + 4 * 60) == "12d 4h", "days")
	end)

	t.test("earned encodes into a sortable whole number and back", function()
		local Boards = require(SSS.Server.Boards)
		for _, v in { 20, 1.43e6, 2.35e8, 5e13, 3.2e21 } do
			local e = Boards.encodeEarned(v)
			t.expect(e == math.floor(e) and e < 2 ^ 53, "whole and small " .. v)
			local back = Boards.decodeEarned(e)
			t.expect(math.abs(back - v) / v < 1e-4, "round trip " .. v .. " -> " .. back)
		end
		t.expect(Boards.encodeEarned(1e12) > Boards.encodeEarned(1e9), "order kept")
		t.expect(Boards.encodeEarned(0) == 0 and Boards.decodeEarned(0) == 0, "nothing earned shows $0")
	end)
end

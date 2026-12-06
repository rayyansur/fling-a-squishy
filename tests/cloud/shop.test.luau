--!nonstrict
-- Passes + products (DESIGN "Monetization"): 2-4 of each, every product has a grant, cash packs
-- pay minutes of income with a floor and grow with the pack.
return function(t)
	local RS = game:GetService("ReplicatedStorage")
	local SSS = game:GetService("ServerScriptService")
	local Config = require(RS.Shared.Config)
	local Products = require(RS.Kit.Products)
	local Store = require(SSS.Server.Store)
	local Mo = Config.Monetization

	t.test("2-4 passes and products, each product granted", function()
		local passes, products = Products.list("passes"), Products.list("products")
		t.expect(#passes >= 2 and #passes <= 4, "passes " .. #passes)
		t.expect(#products >= 2 and #products <= 4, "products " .. #products)
		for _, p in products do
			local key = p.key or p
			local egg = false
			for _, e in Config.Pets.Eggs do
				egg = egg or e.product == key
			end
			t.expect(Mo.CashPacks[key] ~= nil or key == "squish_party" or egg, "no grant for " .. tostring(key))
		end
	end)

	t.test("cash packs: floor, minutes of income, bigger packs pay more", function()
		for key, p in Mo.CashPacks do
			t.expect(Store.packCash(key, 0) == p.floor, key .. " floor")
			t.expect(Store.packCash(key, 1e6) == 1e6 * 60 * p.minutes, key .. " minutes")
		end
		t.expect(Store.packCash("coin_tub", 1e6) > Store.packCash("coin_jar", 1e6), "tub > jar")
	end)
end

--!nonstrict
-- The Squishdex (DESIGN "UI"): 8 types x 6 subtypes, one per rarity, unique ids, rarities with
-- odds that add up, and the found list the client reads (DexFound) is a sorted id list.
return function(t)
	local RS = game:GetService("ReplicatedStorage")
	local SSS = game:GetService("ServerScriptService")
	local Config = require(RS.Shared.Config)
	local S = Config.Squishies

	t.test("every type has one subtype per rarity, ids unique", function()
		local seen = {}
		t.expect(#S.Types == #Config.Factory.Stages, "a type per stage")
		for _, ty in S.Types do
			t.expect(#ty.subs == #S.Rarities, ty.id .. " subs")
			for i, sub in ty.subs do
				t.expect(sub.rarity == i, sub.id .. " rarity order")
				t.expect(not seen[sub.id], "duplicate " .. sub.id)
				t.expect(not string.find(sub.id, ","), "ids can't hold commas (DexFound is comma-separated)")
				seen[sub.id] = true
			end
		end
	end)

	t.test("DexFound lists caught subtypes, sorted", function()
		local Factory = require(SSS.Server.Factory)
		local fake = Instance.new("Folder") -- anything with attributes stands in for the player
		Factory.publishDex(fake, { dex = { butter_honey = 2, dumpling_plain = 1, boba_taro = 0 } })
		local got = fake:GetAttribute("DexFound")
		t.expect(got == "butter_honey,dumpling_plain", "got " .. tostring(got))
		fake:Destroy()
	end)
end

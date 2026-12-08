--!strict
-- Pets (Rayyan, round 89): squishy pets you hatch from eggs on the plaza in the middle of the
-- avenue (round 90: "eggs should be in the middle not per player"). Every pet is one of the eight
-- squishy species in one of the six rarities ("Mythic: Butter Pet"), and gives its species' buffs,
-- stronger the rarer it is. Three of the same pet (species, rarity, tier and mutation) merge into
-- one of the next tier, up to Tier III. Equip three at a time.
-- An egg can come out mutated (Golden 7%, Rainbow 1.5%): the hatch is louder and the pet stronger.
-- Round 90 ("nerf the eggs, the buffs might be great"): every number below roughly a fifth of
-- round 89's at the top end, caps cut hard; and every Tier III pet gets its species' special.

export type Buff = "cash" | "luck" | "catch" | "throw" | "squeeze" | "walk"

-- buff kinds: label for cards, the size of one Common Tier I pet's share, and a cap on the total
-- (the caps: three of the best pets in the game max out at about what the 2x Cash pass gives)
local Buffs: { [string]: { label: string, base: number, cap: number, order: number } } = {
	cash = { label = "Cash", base = 0.03, cap = 1.5, order = 1 },
	luck = { label = "Luck", base = 0.03, cap = 1, order = 2 },
	catch = { label = "Catch", base = 0.02, cap = 0.5, order = 3 },
	throw = { label = "Throw speed", base = 0.02, cap = 0.4, order = 4 },
	squeeze = { label = "Squeeze speed", base = 0.02, cap = 0.4, order = 5 },
	walk = { label = "Walk speed", base = 0.02, cap = 0.4, order = 6 },
}

-- Tier III specials (Rayyan, round 90: "grant the tier IIIs for each pet a special effect, like a
-- player speed buff or an extra buff for the money earned by that squishy type"): each species'
-- Tier III makes its own squishy pay more on its stage's line ("line<k>", k = the species' stage)
-- by LineBoost[rarity] x the mutation's power; Cloud's also puts a spring in your step.
local TypeNames = { "Dumpling", "Butter", "Boba", "Mochi", "Gummy", "Cloud", "Crystal", "Galaxy" }
local LineBoost = { 0.25, 0.35, 0.5, 0.7, 1, 1.5 }
for k, n in TypeNames do
	Buffs["line" .. k] = { label = n .. " cash", base = 0, cap = 4, order = 10 + k }
end
-- one species per squishy type (Config.Squishies.Types, same order); `buffs` = kind -> share
-- (1 = the kind's base)
local Species: { { name: string, buffs: { [string]: number } } } = {
	{ name = "Dumpling Pet", buffs = { cash = 1.2 } },
	{ name = "Butter Pet", buffs = { luck = 1.2 } },
	{ name = "Boba Pet", buffs = { squeeze = 1.0, cash = 0.4 } },
	{ name = "Mochi Pet", buffs = { throw = 1.0, cash = 0.4 } },
	{ name = "Gummy Pet", buffs = { catch = 1.2 } },
	{ name = "Cloud Pet", buffs = { walk = 1.0, luck = 0.5 } },
	{ name = "Crystal Pet", buffs = { cash = 0.8, luck = 0.6 } },
	{ name = "Galaxy Pet", buffs = { cash = 0.5, luck = 0.4, catch = 0.4, throw = 0.3, squeeze = 0.3 } },
}

-- what a Tier III adds on top (PetMath.special): its line's cash, plus these flat extras
local Specials: { { name: string, extra: { [string]: number }? } } = {
	{ name = "Dumpling Rush" },
	{ name = "Butter Glaze" },
	{ name = "Boba Burst" },
	{ name = "Mochi Pound" },
	{ name = "Gummy Bounce" },
	{ name = "Cloud Step", extra = { walk = 0.2 } },
	{ name = "Crystal Shine" },
	{ name = "Galaxy Pull" },
}

-- rarity strength (Config.Squishies.Rarities order: Common .. Mythic)
local RarityPower = { 1, 1.5, 2.2, 3.2, 4.6, 6.5 }
-- (a merge stays worth more than the three pets it eats: each tier > 3x the one below)
local Tiers = { { name = "I", power = 1 }, { name = "II", power = 3.2 }, { name = "III", power = 10 } }
local Mutations = {
	{ key = "", name = "", power = 1, weight = 91.5, color = "#FFFFFF" },
	{ key = "golden", name = "Golden", power = 1.3, weight = 7, color = "#FFD23F" },
	{ key = "rainbow", name = "Rainbow", power = 1.7, weight = 1.5, color = "#FF4FA3" },
}

-- the eggs on the plaza, cheapest first: rarity weights (Common .. Mythic) and a flat cash price
-- (Rayyan: "a flat fee and it gets much much more expensive", not minutes of your income): each
-- egg costs 10,000x the one before, roughly mid stage 1, stage 2-3 and stage 5 money.
-- The Star Egg is bought with Robux (`product`, game/monetization.json): no cash price, its odds
-- shown on its sign and in the Store (GUIDELINES: paid random items show their odds).
local Eggs = {
	{
		key = "basic",
		name = "Basic Egg",
		price = 50_000,
		color = "#FFF1DA",
		accent = "#7CF25A",
		weights = { 64, 28, 8, 0, 0, 0 },
		drama = 1,
	},
	{
		key = "fancy",
		name = "Fancy Egg",
		price = 500_000_000,
		color = "#3EC5FF",
		accent = "#FFD23F",
		weights = { 0, 48, 34, 15, 3, 0 },
		drama = 2,
	},
	{
		key = "royal",
		name = "Royal Egg",
		price = 5_000_000_000_000,
		color = "#9B5CFF",
		accent = "#FFD23F",
		weights = { 0, 0, 44, 34, 18, 4 },
		drama = 3,
	},
	{
		key = "star",
		name = "Star Egg",
		price = 0,
		product = "egg_star",
		color = "#FFD23F",
		accent = "#FF4FA3",
		weights = { 0, 0, 0, 55, 35, 10 },
		drama = 4,
	},
}

return {
	Buffs = Buffs,
	Species = Species,
	RarityPower = RarityPower,
	Tiers = Tiers,
	Mutations = Mutations,
	Eggs = Eggs,
	Specials = Specials,
	LineBoost = LineBoost,
	TypeNames = TypeNames,
	EquipSlots = 3,
	MaxPets = 60,
	MergeCount = 3,
}

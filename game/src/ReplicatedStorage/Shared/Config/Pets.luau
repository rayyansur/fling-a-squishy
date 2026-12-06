--!strict
-- Pets (Rayyan, round 89): squishy pets you hatch from eggs on the podium at your base. Every pet
-- is one of the eight squishy species in one of the six rarities ("Mythic: Butter Pet"), and gives
-- its species' buffs, stronger the rarer it is. Three of the same pet (species, rarity, tier and
-- mutation) merge into one of the next tier, up to Tier III. Equip three at a time.
-- An egg can come out mutated (Golden 7%, Rainbow 1.5%): the hatch is louder and the pet stronger.

export type Buff = "cash" | "luck" | "catch" | "throw" | "squeeze" | "walk"

-- buff kinds: label for cards, the size of one Common Tier I pet's share, and a cap on the total
local Buffs: { [string]: { label: string, base: number, cap: number, order: number } } = {
	cash = { label = "Cash", base = 0.05, cap = 50, order = 1 },
	luck = { label = "Luck", base = 0.04, cap = 5, order = 2 },
	catch = { label = "Catch", base = 0.04, cap = 3, order = 3 },
	throw = { label = "Throw speed", base = 0.03, cap = 1.5, order = 4 },
	squeeze = { label = "Squeeze speed", base = 0.03, cap = 1.5, order = 5 },
	walk = { label = "Walk speed", base = 0.04, cap = 0.6, order = 6 },
}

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

-- rarity strength (Config.Squishies.Rarities order: Common .. Mythic)
local RarityPower = { 1, 1.6, 2.6, 4.2, 7, 12 }
local Tiers = { { name = "I", power = 1 }, { name = "II", power = 3.4 }, { name = "III", power = 11 } }
local Mutations = {
	{ key = "", name = "", power = 1, weight = 91.5, color = "#FFFFFF" },
	{ key = "golden", name = "Golden", power = 1.6, weight = 7, color = "#FFD23F" },
	{ key = "rainbow", name = "Rainbow", power = 2.5, weight = 1.5, color = "#FF4FA3" },
}

-- the eggs on the podium, cheapest first: rarity weights (Common .. Mythic) and the egg's place on
-- the current stage's price ramp (FactoryMath.price's `p`; 0 = the thrower, 11 = the gate)
local Eggs = {
	{
		key = "basic",
		name = "Basic Egg",
		p = 2.2,
		color = "#FFF1DA",
		accent = "#7CF25A",
		weights = { 64, 28, 8, 0, 0, 0 },
		drama = 1,
	},
	{
		key = "fancy",
		name = "Fancy Egg",
		p = 5.6,
		color = "#3EC5FF",
		accent = "#FFD23F",
		weights = { 0, 48, 34, 15, 3, 0 },
		drama = 2,
	},
	{
		key = "royal",
		name = "Royal Egg",
		p = 9,
		color = "#9B5CFF",
		accent = "#FFD23F",
		weights = { 0, 0, 44, 34, 18, 4 },
		drama = 3,
	},
}

return {
	Buffs = Buffs,
	Species = Species,
	RarityPower = RarityPower,
	Tiers = Tiers,
	Mutations = Mutations,
	Eggs = Eggs,
	EquipSlots = 3,
	MaxPets = 60,
	MergeCount = 3,
}

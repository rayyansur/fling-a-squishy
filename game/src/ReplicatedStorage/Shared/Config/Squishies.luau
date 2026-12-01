--!strict
-- The 8 squishy types (one per stage) and their 6 subtypes, one per rarity (DESIGN "The 8
-- stages"). Plain data: the map build and the tests read it too.
export type Sub = { id: string, name: string, color: string, accent: string, rarity: number }
export type Type = { id: string, name: string, size: number, shape: string, pitch: number, subs: { Sub } }

local Rarities = {
	{ name = "Common", weight = 55, mult = 1, color = "#B8C4D6" },
	{ name = "Uncommon", weight = 25, mult = 2, color = "#4CD964" },
	{ name = "Rare", weight = 12, mult = 5, color = "#3EC5FF" },
	{ name = "Epic", weight = 6, mult = 15, color = "#9B5CFF" },
	{ name = "Legendary", weight = 1.8, mult = 60, color = "#FF8A3D" },
	{ name = "Mythic", weight = 0.2, mult = 300, color = "#FF2E88" },
}

-- each row: id, name, body colour, accent (garnish) colour
local function subs(prefix: string, rows: { { string } }): { Sub }
	local out = {}
	for i, r in rows do
		table.insert(out, { id = prefix .. "_" .. r[1], name = r[2], color = r[3], accent = r[4], rarity = i })
	end
	return out
end

local Types: { Type } = {
	{
		id = "dumpling", name = "Dumpling", size = 2.1, shape = "dumpling", pitch = 1.15,
		subs = subs("dumpling", {
			{ "plain", "Plain Dumpling", "#FFF1DA", "#F2D3A0" },
			{ "pork", "Pork Pleat", "#F7C9A4", "#E0976A" },
			{ "shrimp", "Shrimp Pink", "#FFB3C8", "#FF5C7A" },
			{ "matcha", "Matcha Dumpling", "#A8E07A", "#5CC95A" },
			{ "golden", "Golden Har Gow", "#FFD23F", "#FF8A3D" },
			{ "rainbow", "Rainbow Bao", "#FF9EC7", "#3EC5FF" },
		}),
	},
	{
		id = "butter", name = "Butter", size = 2.5, shape = "block", pitch = 1.05,
		subs = subs("butter", {
			{ "salted", "Salted Butter", "#FFE98A", "#FFF1DA" },
			{ "honey", "Honey Butter", "#FFC94A", "#FF8A3D" },
			{ "strawberry", "Strawberry Butter", "#FFB3C8", "#FF4FA3" },
			{ "herb", "Garlic Herb", "#E8F2A0", "#5CC95A" },
			{ "ghee", "Golden Ghee", "#FFD23F", "#FFFFFF" },
			{ "rainbow", "Rainbow Butter", "#FFE98A", "#9B5CFF" },
		}),
	},
	{
		id = "boba", name = "Popping Boba", size = 2.8, shape = "pearl", pitch = 1.3,
		subs = subs("boba", {
			{ "classic", "Classic Pearl", "#6B4A3A", "#B56F4E" },
			{ "taro", "Taro Pearl", "#C9A6F2", "#9B5CFF" },
			{ "mango", "Mango Pop", "#FFB13F", "#FFD23F" },
			{ "lychee", "Lychee Pop", "#FFE3EC", "#FF4FA3" },
			{ "brown_sugar", "Golden Brown Sugar", "#E0A040", "#FFD23F" },
			{ "galaxy", "Galaxy Pearl", "#5A3FC9", "#3EC5FF" },
		}),
	},
	{
		id = "mochi", name = "Mochi", size = 3.2, shape = "mochi", pitch = 0.95,
		subs = subs("mochi", {
			{ "plain", "Plain Mochi", "#FFFFFF", "#FFF1DA" },
			{ "sakura", "Sakura Mochi", "#FFC2DA", "#FF5C7A" },
			{ "matcha", "Matcha Mochi", "#9ED67A", "#3E9E4A" },
			{ "ube", "Ube Mochi", "#B58AF0", "#9B5CFF" },
			{ "kinako", "Golden Kinako", "#F2C46A", "#FFD23F" },
			{ "rainbow", "Rainbow Daifuku", "#FFB3D9", "#7CF25A" },
		}),
	},
	{
		id = "gummy", name = "Gummy", size = 4, shape = "bear", pitch = 1.0,
		subs = subs("gummy", {
			{ "cherry", "Cherry Gummy", "#FF5C7A", "#FFFFFF" },
			{ "lime", "Lime Gummy", "#7CF25A", "#FFFFFF" },
			{ "blue", "Blue Raspberry", "#3EC5FF", "#FFFFFF" },
			{ "grape", "Grape Gummy", "#9B5CFF", "#FFFFFF" },
			{ "honey", "Golden Honey Gummy", "#FFD23F", "#FF8A3D" },
			{ "sour", "Rainbow Sour", "#FF4FA3", "#FFD23F" },
		}),
	},
	{
		id = "cloud", name = "Cloud", size = 5, shape = "cloud", pitch = 0.85,
		subs = subs("cloud", {
			{ "puffy", "Puffy Cloud", "#F4F7FF", "#A9BAD6" },
			{ "sunset", "Sunset Cloud", "#FFC29E", "#FF8A3D" },
			{ "mint", "Mint Cloud", "#B8F5DA", "#5CC95A" },
			{ "thunder", "Thunder Cloud", "#8C96B8", "#FFD23F" },
			{ "golden", "Golden Hour", "#FFE07A", "#FFFFFF" },
			{ "aurora", "Aurora Cloud", "#A6F0FF", "#9B5CFF" },
		}),
	},
	{
		id = "crystal", name = "Crystal", size = 6, shape = "gem", pitch = 1.2,
		subs = subs("crystal", {
			{ "quartz", "Quartz", "#F0EAFF", "#A9BAD6" },
			{ "amethyst", "Amethyst", "#B57CFF", "#9B5CFF" },
			{ "sapphire", "Sapphire", "#4A8CFF", "#3EC5FF" },
			{ "emerald", "Emerald", "#3ED68A", "#7CF25A" },
			{ "topaz", "Golden Topaz", "#FFC93F", "#FF8A3D" },
			{ "prism", "Prism Crystal", "#FFFFFF", "#FF4FA3" },
		}),
	},
	{
		id = "galaxy", name = "Galaxy", size = 8, shape = "planet", pitch = 0.75,
		subs = subs("galaxy", {
			{ "moonlet", "Moonlet", "#C9CDE0", "#8C96B8" },
			{ "nebula", "Nebula", "#7A4AD6", "#FF4FA3" },
			{ "comet", "Comet", "#5ACFFF", "#FFFFFF" },
			{ "supernova", "Supernova", "#FF6A3D", "#FFD23F" },
			{ "star", "Golden Star", "#FFD23F", "#FFFFFF" },
			{ "cosmic", "Cosmic Rainbow", "#2E2468", "#7CF25A" },
		}),
	},
}

local ById: { [string]: Sub } = {}
for _, t in Types do
	for _, s in t.subs do
		ById[s.id] = s
	end
end

return {
	Rarities = Rarities,
	Types = Types,
	ById = ById,
	GiantChance = 0.01, -- a separate roll: 2.5x size, x5 value
	GiantSize = 2.5,
	GiantValue = 5,
	LuckRarityFrom = 3, -- luck multiplies the weights of Rare and above only
}

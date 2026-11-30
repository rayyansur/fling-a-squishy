--!strict
-- The factory (DESIGN "Core loop", "The 8 stages", "Progression"): stages, the items bought on
-- each terrace, and every economy constant. Plain data: the map build, the server, the client
-- and the tests all read it. Prices come from Util/FactoryMath.

export type Stage = {
	id: string, -- squishy type id (Config.Squishies)
	name: string,
	color: string, -- accent colour on machines, buttons and the stage's UI
	scale: number, -- machine size factor (each stage grander than the last)
	thrower: string,
	throwStyle: string, -- how the thrower's net flies (client visuals)
	squeezers: { string }, -- tier 1..5 names
	upgraders: { string }, -- 3 names
	building: string,
	decor: { string }, -- 2 names
}

export type Item = {
	key: string, -- per-stage key; the full id is "s<stage>_<key>"
	kind: string, -- auto | upgrader | belt | squeezer | storage | building | decor | gate
	tier: number, -- for belt/squeezer/storage/upgrader: which one
	p: number, -- position on the stage's price ramp (0 = first buy, Ramp = the gate)
	after: { string }, -- keys that must be owned before its button shows ("" = the stage's start)
}

local Stages: { Stage } = {
	{
		id = "dumpling", name = "Dumpling Dell", color = "#FF5C7A", scale = 1,
		thrower = "Bamboo Slingshot", throwStyle = "lob",
		squeezers = { "Hand Press", "Rolling Pin", "Steamer Lid Press", "Bamboo Crusher", "Grand Steam Press" },
		upgraders = { "Steam Bath", "Sesame Sprinkler", "Golden Glaze Arch" },
		building = "Steam House", decor = { "Bamboo Garden", "Lantern Posts" },
	},
	{
		id = "butter", name = "Butter Bluffs", color = "#FFD23F", scale = 1.15,
		thrower = "Churn Catapult", throwStyle = "flip",
		squeezers = { "Butter Knife Slicer", "Toast Press", "Waffle Iron", "Griddle Stamp", "Golden Waffle Works" },
		upgraders = { "Churn Swirl", "Honey Drizzle", "Golden Toast Arch" },
		building = "Toast Barn", decor = { "Sunflower Patch", "Toast Lamps" },
	},
	{
		id = "boba", name = "Boba Bay", color = "#3EC5FF", scale = 1.3,
		thrower = "Straw Cannon", throwStyle = "blast",
		squeezers = { "Straw Squeezer", "Cup Sealer", "Shaker Press", "Pearl Popper", "Bubble Tower" },
		upgraders = { "Tea Shower", "Syrup Spinner", "Pearl Polisher" },
		building = "Tea Pavilion", decor = { "Palm Corner", "Bubble Lamps" },
	},
	{
		id = "mochi", name = "Mochi Mountain", color = "#FF4FA3", scale = 1.5,
		thrower = "Mallet Trebuchet", throwStyle = "arc",
		squeezers = { "Mallet", "Twin Mallets", "Pounding Mill", "Mochi Stamper", "Festival Hammer" },
		upgraders = { "Blossom Breeze", "Kinako Duster", "Lantern Gate" },
		building = "Blossom Pagoda", decor = { "Cherry Blossoms", "Paper Lanterns" },
	},
	{
		id = "gummy", name = "Gummy Gorge", color = "#7CF25A", scale = 1.7,
		thrower = "Gummy Bow", throwStyle = "triple",
		squeezers = { "Gummy Roller", "Mold Press", "Jelly Extruder", "Twin Rollers", "Gummy Megamill" },
		upgraders = { "Sugar Snow", "Sour Spray", "Gummy Gloss" },
		building = "Candy Workshop", decor = { "Gumdrop Trees", "Candy Lamps" },
	},
	{
		id = "cloud", name = "Cloud Peaks", color = "#A9BAD6", scale = 1.95,
		thrower = "Tornado Fan", throwStyle = "vortex",
		squeezers = { "Cloud Wringer", "Mangle", "Fluff Compactor", "Storm Press", "Thunder Wringer" },
		upgraders = { "Rainbow Mist", "Breeze Tunnel", "Lightning Charger" },
		building = "Sky Station", decor = { "Puff Garden", "Star Lamps" },
	},
	{
		id = "crystal", name = "Crystal Caverns", color = "#9B5CFF", scale = 2.2,
		thrower = "Rail Launcher", throwStyle = "rail",
		squeezers = { "Gem Clamp", "Facet Cutter", "Diamond Compactor", "Prism Crusher", "Crystal Forge" },
		upgraders = { "Facet Polisher", "Glow Bath", "Prism Arch" },
		building = "Geode Lab", decor = { "Crystal Cluster", "Glow Lamps" },
	},
	{
		id = "galaxy", name = "Galaxy Summit", color = "#2E2468", scale = 2.5,
		thrower = "Rocket Silo", throwStyle = "orbit",
		squeezers = { "Moon Press", "Comet Crusher", "Star Compactor", "Nebula Mill", "Black Hole Press" },
		upgraders = { "Stardust Shower", "Orbit Ring", "Nebula Gate" },
		building = "Observatory", decor = { "Moon Rocks", "Planet Lamps" },
	},
}

-- Every stage has the same set of buttons (each its own models and names). Free at the start of
-- a stage: the thrower (manual), storage 1, belt 1, squeezer 1. `p` places each item on the
-- stage's price ramp (Util/FactoryMath.price), so the order below is the buying order.
local Items: { Item } = {
	{ key = "auto", kind = "auto", tier = 1, p = 0, after = { "" } },
	{ key = "upg1", kind = "upgrader", tier = 1, p = 1, after = { "auto" } },
	{ key = "store2", kind = "storage", tier = 2, p = 1.6, after = { "auto" } },
	{ key = "belt2", kind = "belt", tier = 2, p = 2, after = { "upg1" } },
	{ key = "decor1", kind = "decor", tier = 1, p = 2.4, after = { "upg1" } },
	{ key = "sqz2", kind = "squeezer", tier = 2, p = 3, after = { "belt2" } },
	{ key = "building", kind = "building", tier = 1, p = 4, after = { "sqz2" } },
	{ key = "upg2", kind = "upgrader", tier = 2, p = 5, after = { "building" } },
	{ key = "store3", kind = "storage", tier = 3, p = 5.5, after = { "store2", "building" } },
	{ key = "decor2", kind = "decor", tier = 2, p = 5.8, after = { "decor1", "building" } },
	{ key = "sqz3", kind = "squeezer", tier = 3, p = 6, after = { "upg2" } },
	{ key = "belt3", kind = "belt", tier = 3, p = 7, after = { "sqz3" } },
	{ key = "upg3", kind = "upgrader", tier = 3, p = 8, after = { "belt3" } },
	{ key = "sqz4", kind = "squeezer", tier = 4, p = 9, after = { "upg3" } },
	{ key = "sqz5", kind = "squeezer", tier = 5, p = 10, after = { "sqz4" } },
	{ key = "gate", kind = "gate", tier = 1, p = 11, after = { "sqz5" } },
}

return {
	Stages = Stages,
	Items = Items,
	Ramp = 11, -- p of the gate

	-- value of one caught squishy before multipliers: Base * StageGrowth^(stage-1) * rarity mult
	BaseValue = 5,
	StageGrowth = 30,

	-- price ramp per stage, in units of the stage's base value: from RampStart (p = 0) to the
	-- gate (p = Ramp). Gate = GateBase * GateGrowth^(stage-1) * GateBump[stage]. Simmed with belt
	-- levels (sim/economy_sim.py): Stage 2 at ~9 min, 4 at ~1.1 h, 8 at ~16 h (DESIGN "Progression", tools in the PR).
	RampStart = 4,
	GateBase = 220000,
	GateGrowth = 2.85,
	GateBump = { 1.3, 2.5, 1.6, 1.2, 1, 0.85, 0.7, 1 },
	FinalGoal = 1, -- stage 8 has no gate; its last p uses the same ramp

	-- belt levels (held E on the belt, or x10): the whole line (belt + the squeezer it feeds)
	-- runs faster. Line speed = 1 + BeltGain * ln(1 + level / BeltSoft): +13% for the first
	-- level, x1.75 at 10, x2.6 at 50, x3 at 100, then barely moves while costs keep growing.
	BeltLevelCostBase = 8,
	BeltLevelCostGrowth = 1.16,
	BeltGain = 0.6,
	BeltSoft = 4,
	UpgradeBatch = 10, -- the x10 button

	-- machines (index = tier)
	BeltRate = { 0.6, 1.5, 4 }, -- squishies per second the belt carries
	BeltSpeed = { 5, 8, 12 }, -- studs/s (looks only)
	SqueezeRate = { 0.5, 0.9, 1.5, 2.5, 4 }, -- squishies per second the squeezer handles
	SqueezeMult = { 1, 2, 4, 8, 16 },
	UpgraderMult = { 1.5, 2, 3 },
	StorageCap = { 25, 80, 300 },
	BuildingMult = 1.25,
	DecorMult = 1.05, -- each decor item

	-- thrower levels (held E, or x10): catch per throw, seconds between auto throws, luck. No
	-- cap: every level costs 15% more while each one adds less (catch grows like a square root,
	-- the interval eases toward its floor), so past a few hundred levels it isn't worth it.
	LevelCostBase = 10, -- x the stage's base value
	LevelCostGrowth = 1.15,
	CatchBase = 2,
	CatchGain = 0.9, -- catch = CatchBase + floor(CatchGain * sqrt(level))
	AutoIntervalBase = 5,
	AutoIntervalDecay = 0.98,
	AutoIntervalMin = 1, -- approached, never reached
	LuckPerLevel = 0.004, -- +0.4% to Rare+ weights per level
	Milestones = { 10, 25, 50, 100, 200, 300, 400, 500 }, -- x2 output each; x3 at every 100
	MilestoneBoostAbove = 0.05, -- each milestone also +5% to every stage above
	SetBonus = 1.25, -- a finished Squishdex type set
}

--!strict
-- Every tunable number in the game. The kit reads Config.Data and Config.Theme; the game reads
-- the child modules.
local Config = {}

Config.Game = require(script.Game)
Config.Map = require(script.Map)
Config.Factory = require(script.Factory)
Config.Squishies = require(script.Squishies)
Config.Pets = require(script.Pets)
Config.Monetization = require(script.Monetization)
Config.Audio = require(script.Audio)
Config.UI = require(script.UI)
Config.Rewards = require(script.Rewards) -- read by Kit.Rewards

-- Kit.Data: the save. v2 (factory) uses a new store: v1 was never public, nothing carries over.
Config.Data = {
	store = "FAS_Factory_v1",
	autosaveSeconds = Config.Game.AutosaveInterval,
	defaults = {
		version = 2,
		cash = 20, -- exactly the first pad (the stage 1 thrower): no manual throwing, the factory starts at once
		earned = 0, -- all-time cash earned (leaderboard)
		-- one entry per opened stage: owned item keys, thrower level, what's in storage
		stages = {} :: { any }, -- { o = { [key] = true }, L = level, n = stored count, v = stored value }
		dex = {} :: { [string]: number }, -- subtype id -> times caught
		stats = { throws = 0, caught = 0, squeezed = 0, playSeconds = 0 },
		settings = { music = true, sfx = true, offers = true, musicVol = 1, sfxVol = 1 },
		offerShown = false,
		-- pets: each { id, s = species, r = rarity, t = tier, m = mutation }; equipped = ids
		pets = {} :: { any },
		petNext = 1,
		equipped = {} :: { number },
		hatched = 0,
	},
	mirror = { "cash" },
	leaderstats = {},
}

Config.Theme = require(script.Parent.Theme).Kit

return Config

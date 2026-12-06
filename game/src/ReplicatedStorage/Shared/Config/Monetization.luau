--!strict
-- Effects of the passes + products in game/monetization.json (CI fills the ids). The keys are
-- v1's; their effects are the factory's (DESIGN "Monetization").
return {
	CashPassMult = 2, -- coins_2x: all squeeze cash
	SuperThrowCatch = 1.5, -- auto_fling: every thrower catches 50% more ...
	SuperThrowSpeed = 1.25, -- ... and throws 25% faster
	TurboSqueeze = 1.5, -- auto_squeeze: every squeezer handles 1.5x as many
	PartyMult = 2,
	PartyMinutes = 5,
	PartyMaxMinutes = 30,
	CashPacks = { -- minutes of the player's current income, with a floor
		coin_bag = { minutes = 10, floor = 500 },
		coin_jar = { minutes = 45, floor = 2500 },
		coin_tub = { minutes = 180, floor = 12000 },
	},
}

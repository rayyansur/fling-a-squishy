--!strict
-- Core timings (DESIGN "Feel", "Core loop"). Every number the game is tuned by lives here or in
-- Config.Factory.
return {
	MaxPlayers = 6,
	AutosaveInterval = 90,
	SimTick = 0.25, -- server factory step (catch, belt, squeeze, pay)
	ButtonCooldown = 0.6, -- per player, between two buys by touch
	FirstThrowDelay = 2.4, -- s from a fresh auto schedule (join, first buy) to its first net
	PromptHold = 0.5, -- thrower upgrade prompt
	LevelRate = 8, -- thrower upgrades per second
}

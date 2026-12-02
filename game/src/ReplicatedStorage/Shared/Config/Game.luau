--!strict
-- Core timings (DESIGN "Feel", "Core loop"). Every number the game is tuned by lives here or in
-- Config.Factory.
return {
	MaxPlayers = 6,
	AutosaveInterval = 90,
	SimTick = 0.25, -- server factory step (catch, belt, squeeze, pay)
	ThrowReach = 12, -- the player's root must be this close to a thrower's ThrowPoint
	-- power throw: the ring under the feet fills green -> gold -> rainbow
	ChargeStages = { 0.6, 1.2, 1.8 }, -- hold time where each stage starts
	OverchargeAfter = 1.0, -- holding rainbow this long fizzles back to gold
	ChargeTolerance = 0.15, -- the client's claimed hold may differ from the server's by this much
	ChargeCatchMult = { 1, 1.6, 2.5 }, -- green, gold, rainbow
	RainbowLuck = 1.5,
	ThrowFlight = 1.1, -- seconds the net flies
	FirstCatchBonus = 60, -- a one-time payout on the very first catch: enough for the $20 auto pad AND the $55 first upgrader, so the factory starts in the first 30 s
	ThrowCooldown = 2.2, -- from release to the next possible charge (flight + reel back)
	ThrowRate = 4, -- remote calls per second
	ManualOverflowSell = 0.5, -- a manual catch that doesn't fit in storage sells at this share
	ButtonCooldown = 0.6, -- per player, between two buys by touch
	PromptHold = 0.5, -- thrower upgrade prompt
	LevelRate = 8, -- thrower upgrades per second
}

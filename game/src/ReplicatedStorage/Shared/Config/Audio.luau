--!strict
-- Sound ids. 0 = silent. Only Roblox-licensed audio: APMOfficial music and ProSoundEffects SFX
-- (each id load-checked in Studio before it's committed).
return {
	MusicVolume = 0.12,
	SfxVolume = 0.6,
	Crossfade = 1.2,
	Music = {
		main_theme = 1836039989, -- APM "Bouncy Way"
		unlock_sting = 1847254868, -- APM "Mini Sting 21"
	},
	Sfx = {
		squelch = 9114615835, -- PSE thick wet splat (every squeeze slam, 3D)
		squeak = 9120222027, -- PSE toy squeak (squishies now and then, 3D)
		pop = 9113263647, -- PSE cartoon balloon pop
		buy = 9113704038, -- PSE coin drops
		rare = 9047214582, -- APM "Party In The Wild" tag
		whoosh = 0, -- charge whoosh (pitched up per stage)
		launch = 0, -- the thrower's snap
		slam = 0, -- net landing thump
		chime = 0, -- catch tick
		level = 0, -- thrower level up
		bonk = 0, -- can't afford
		hum = 0, -- machine hum loop (3D)
		click = 0,
	},
	SquelchRollOff = { 10, 60 },
	SqueakRollOff = { 6, 40 },
	SqueakGap = 2.5,
}

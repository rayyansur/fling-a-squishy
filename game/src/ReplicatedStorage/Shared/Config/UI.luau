--!strict
-- UI constants.
return {
	ToastSeconds = 2.6,
	RareCardFrom = 3, -- a rare card for Rare and above
	RevealFrom = 5, -- full-screen reveal for Legendary and above
	AutoCardFrom = 6, -- auto throwers only card Mythics (and first finds): late game was a stream of cards
	DrawOthersWithin = 260, -- studs: belts and squishies of plots further away aren't drawn
	SquishiesPerField = 7, -- wild squishies hopping in each catch field (client only)
	MaxBeltSquishies = 24, -- drawn per belt at once
	-- buy buttons are colour-coded by what they build (the gate takes the next stage's colour)
	KindColors = {
		auto = "#FFD23F",
		upgrader = "#9B5CFF",
		belt = "#3EC5FF",
		squeezer = "#FF5C7A",
		storage = "#FF8A3D",
		building = "#7CF25A",
		inside = "#FF4FA3",
		outside = "#FF4FA3",
	},
}

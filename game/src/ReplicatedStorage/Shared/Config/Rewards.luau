--!strict
-- Free hooks (Kit.Rewards, DESIGN "Return hooks"): a 7-day login, playtime gifts, codes and
-- quests. Every reward is minutes of the player's current income (Server/Gifts pays it, never
-- below Floor per minute), so it stays worth having at every stage.
export type Reward = { Minutes: number }

local Rewards = {
	FloorPerMinute = 150, -- a fresh factory still gets a useful gift
	daily = {
		{ Minutes = 2 },
		{ Minutes = 3 },
		{ Minutes = 4 },
		{ Minutes = 5 },
		{ Minutes = 7 },
		{ Minutes = 10 },
		{ Minutes = 20 },
	},
	playtime = {
		{ minutes = 5, reward = { Minutes = 2 } },
		{ minutes = 15, reward = { Minutes = 4 } },
		{ minutes = 30, reward = { Minutes = 8 } },
		{ minutes = 60, reward = { Minutes = 15 } },
	},
	codes = {
		RELEASE = { reward = { Minutes = 10 } },
		SQUISHY = { reward = { Minutes = 5 } },
	},
	quests = {
		daily = {
			count = 3,
			pool = {
				{ id = "throw25", stat = "Throws", goal = 25, text = "Throw 25 times", reward = { Minutes = 4 } },
				{ id = "throw60", stat = "Throws", goal = 60, text = "Throw 60 times", reward = { Minutes = 7 } },
				{ id = "squeeze500", stat = "Squeezed", goal = 500, text = "Squeeze 500 squishies", reward = { Minutes = 5 } },
				{ id = "squeeze2k", stat = "Squeezed", goal = 2000, text = "Squeeze 2,000 squishies", reward = { Minutes = 8 } },
				{ id = "level10", stat = "Levels", goal = 10, text = "Level up a slingshot or belt 10 times", reward = { Minutes = 5 } },
				{ id = "new2", stat = "NewSquishies", goal = 2, text = "Find 2 new squishies", reward = { Minutes = 6 } },
			},
		},
		weekly = {
			count = 1,
			pool = {
				{ id = "stages2", stat = "Stages", goal = 2, text = "Unlock 2 new stages", reward = { Minutes = 30 } },
				{ id = "throw400", stat = "Throws", goal = 400, text = "Throw 400 times", reward = { Minutes = 30 } },
				{ id = "new8", stat = "NewSquishies", goal = 8, text = "Find 8 new squishies", reward = { Minutes = 40 } },
			},
		},
	},
}

-- what a reward pays at this income (the client shows the same number)
function Rewards.cash(reward: any, income: number): number
	local m = if type(reward) == "table" and type(reward.Minutes) == "number" then reward.Minutes else 0
	return math.floor(math.max(Rewards.FloorPerMinute * m, income * 60 * m))
end

return Rewards

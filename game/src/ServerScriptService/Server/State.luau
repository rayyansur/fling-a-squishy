--!strict
-- Per-player runtime state that isn't saved: plot, throw timing, the factory's fractional
-- carries. Cleared on leave.
local Players = game:GetService("Players")

export type StageRun = {
	autoT0: number, -- server time the auto schedule started
	autoPeriod: number,
	autoDone: number, -- auto throws already counted since autoT0
	carry: number, -- fractional squishies processed but not yet paid as a whole
	flow: number, -- squishies/s shown on the belt
	value: number, -- $ per squish shown on the squeezer
}

export type PlayerState = {
	plot: number?,
	chargeStart: number?, -- os.clock() of the last ThrowBegin
	chargeStage: number?,
	nextThrow: number, -- os.clock() the next charge may start
	lastBuy: number,
	lastLevel: number,
	runs: { [number]: StageRun },
	income: number, -- $/s (for products, offers, the HUD)
	joined: number,
}

local State = {}
local states: { [Player]: PlayerState } = {}

function State.get(player: Player): PlayerState
	local s = states[player]
	if not s then
		s = {
			plot = nil,
			chargeStart = nil,
			chargeStage = nil,
			nextThrow = 0,
			lastBuy = 0,
			lastLevel = 0,
			runs = {},
			income = 0,
			joined = os.clock(),
		}
		states[player] = s
	end
	return s
end

function State.run(player: Player, stage: number): StageRun
	local s = State.get(player)
	local r = s.runs[stage]
	if not r then
		r = { autoT0 = 0, autoPeriod = 0, autoDone = 0, carry = 0, flow = 0, value = 0 }
		s.runs[stage] = r
	end
	return r
end

function State.drop(player: Player)
	states[player] = nil
end

Players.PlayerRemoving:Connect(function(player)
	task.defer(State.drop, player)
end)

return State

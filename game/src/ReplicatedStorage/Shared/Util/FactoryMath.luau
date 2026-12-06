--!strict
-- Pure factory maths (DESIGN "Progression"): prices, thrower stats, stage multipliers,
-- throughput and rarity odds. No Roblox globals, so the map build, the sim and the tests use it.
local Config = require(script.Parent.Parent.Config)

local F = Config.Factory
local S = Config.Squishies

local M = {}

local itemByKey: { [string]: any } = {}
for _, it in F.Items do
	itemByKey[it.key] = it
end
M.itemByKey = itemByKey

function M.id(stage: number, key: string): string
	return "s" .. stage .. "_" .. key
end

-- "s3_upg2" -> 3, "upg2"
function M.parse(id: string): (number?, string?)
	local s, key = string.match(id, "^s(%d+)_([%w_]+)$")
	if not s then
		return nil, nil
	end
	local n = tonumber(s)
	if not n or n < 1 or n > #F.Stages or not itemByKey[key :: string] then
		return nil, nil
	end
	return n, key
end

function M.baseValue(stage: number): number
	return F.BaseValue * F.StageGrowth ^ (stage - 1)
end

-- gate price in units of the stage's base value
function M.gateUnits(stage: number): number
	return F.GateBase * F.GateGrowth ^ (stage - 1) * (F.GateBump[stage] or 1)
end

function M.price(stage: number, key: string): number
	local it = itemByKey[key]
	assert(it, "unknown item " .. key)
	local g = M.gateUnits(stage)
	local units = F.RampStart * (g / F.RampStart) ^ (it.p / F.Ramp)
	return math.floor(M.baseValue(stage) * units + 0.5)
end

-- thrower level L (0 = not levelled yet)
function M.levelCost(stage: number, level: number): number
	return math.floor(M.baseValue(stage) * F.LevelCostBase * F.LevelCostGrowth ^ level + 0.5)
end

-- total cost of `times` thrower levels from `level`
function M.levelCostN(stage: number, level: number, times: number): number
	local total = 0
	for j = 0, times - 1 do
		total += M.levelCost(stage, level + j)
	end
	return total
end

-- catch per throw: 2, 3 by level 2, 5 by 12, 8 by 49, 11 by 100, 22 by 500 (square-root growth)
function M.catch(level: number): number
	return F.CatchBase + math.floor(F.CatchGain * math.sqrt(level) + 1e-9)
end

function M.autoInterval(level: number): number
	return F.AutoIntervalMin + (F.AutoIntervalBase - F.AutoIntervalMin) * F.AutoIntervalDecay ^ level
end

-- belt level B: line speed multiplier and costs
function M.lineMult(level: number): number
	return 1 + F.BeltGain * math.log(1 + level / F.BeltSoft)
end

function M.beltLevelCost(stage: number, level: number): number
	return math.floor(M.baseValue(stage) * F.BeltLevelCostBase * F.BeltLevelCostGrowth ^ level + 0.5)
end

function M.beltLevelCostN(stage: number, level: number, times: number): number
	local total = 0
	for j = 0, times - 1 do
		total += M.beltLevelCost(stage, level + j)
	end
	return total
end

function M.luck(level: number): number
	return 1 + level * F.LuckPerLevel
end

function M.milestoneCount(level: number): number
	local n = 0
	for _, m in F.Milestones do
		if level >= m then
			n += 1
		end
	end
	return n
end

function M.milestoneMult(level: number): number
	local mult = 1
	for _, m in F.Milestones do
		if level >= m then
			mult *= if m % 100 == 0 then 3 else 2
		end
	end
	return mult
end

-- the next milestone above level, or nil past the last
function M.nextMilestone(level: number): number?
	for _, m in F.Milestones do
		if level < m then
			return m
		end
	end
	return nil
end

export type StageState = {
	owned: { [string]: boolean }, -- item keys
	level: number, -- thrower level
	belt: number?, -- belt level (nil = 0)
}

-- tier of a kind owned (belt/squeezer/storage start at tier 1, free)
function M.tier(st: StageState, kind: string): number
	local best = if kind == "upgrader" or kind == "inside" or kind == "outside" then 0 else 1
	for key in st.owned do
		local it = itemByKey[key]
		if it and it.kind == kind and it.tier > best then
			best = it.tier
		end
	end
	return best
end

function M.count(st: StageState, kind: string): number
	local n = 0
	for key in st.owned do
		local it = itemByKey[key]
		if it and it.kind == kind then
			n += 1
		end
	end
	return n
end

-- value multiplier from this stage's machines, building, decor and thrower milestones
function M.machineMult(st: StageState): number
	local mult = F.SqueezeMult[M.tier(st, "squeezer")]
	for key in st.owned do
		local it = itemByKey[key]
		if it and it.kind == "upgrader" then
			mult *= F.UpgraderMult[it.tier]
		end
	end
	if st.owned.building then
		mult *= F.BuildingMult
	end
	mult *= F.DecorMult ^ (M.count(st, "inside") + M.count(st, "outside"))
	return mult * M.milestoneMult(st.level)
end

-- squishies per second the belt + squeezer can process
function M.processRate(st: StageState, squeezeBoost: number?): number
	local base = math.min(F.BeltRate[M.tier(st, "belt")], F.SqueezeRate[M.tier(st, "squeezer")] * (squeezeBoost or 1))
	return base * M.lineMult(st.belt or 0)
end

function M.storageCap(st: StageState): number
	return F.StorageCap[M.tier(st, "storage")]
end

function M.autoRate(st: StageState): number
	if not st.owned.auto then
		return 0
	end
	return M.catch(st.level) / M.autoInterval(st.level)
end

-- rarity weights with luck applied to Rare and above
function M.weights(luck: number): { number }
	local w = {}
	for i, r in S.Rarities do
		w[i] = if i >= S.LuckRarityFrom then r.weight * luck else r.weight
	end
	return w
end

function M.odds(luck: number): { number }
	local w = M.weights(luck)
	local total = 0
	for _, x in w do
		total += x
	end
	local out = {}
	for i, x in w do
		out[i] = x / total
	end
	return out
end

-- expected rarity value multiplier (for previews and offline maths)
function M.expectedRarityMult(luck: number): number
	local o = M.odds(luck)
	local e = 0
	for i, r in S.Rarities do
		e += o[i] * r.mult
	end
	return e * (1 + S.GiantChance * (S.GiantValue - 1))
end

-- pick a rarity index from a uniform u in [0, 1)
function M.rollRarity(luck: number, u: number): number
	local o = M.odds(luck)
	local acc = 0
	for i, p in o do
		acc += p
		if u < acc then
			return i
		end
	end
	return #o
end


-- model keys shown on an open stage: the thrower and its zipline once bought (the stage's first
-- pad), the highest owned tier of each tiered machine, every owned upgrader, the building and decor
local TIERED: { [string]: string } = { storage = "store", belt = "belt", squeezer = "sqz" }
function M.visibleModels(st: StageState): { string }
	local out = if st.owned.auto then { "thrower", "zipline" } else {}
	for kind, prefix in TIERED do
		table.insert(out, prefix .. M.tier(st, kind))
	end
	for key in st.owned do
		local it = itemByKey[key]
		if it and (it.kind == "upgrader" or it.kind == "building" or it.kind == "inside" or it.kind == "outside") then
			table.insert(out, key)
		end
	end
	table.sort(out)
	return out
end

-- item keys whose buy button shows: not owned, every `after` owned ("" = the stage's start)
function M.availableButtons(stage: number, st: StageState, lastStage: number): { string }
	local out = {}
	for _, it in F.Items do
		if st.owned[it.key] or (it.kind == "gate" and stage >= lastStage) then
			continue
		end
		local ok = true
		for _, a in it.after do
			if a ~= "" and not st.owned[a] then
				ok = false
				break
			end
		end
		if ok then
			table.insert(out, it.key)
		end
	end
	return out
end

-- display name of an item on a stage ("Rolling Pin", "Belt II", "Unlock Butter Bluffs")
local ROMAN = { "I", "II", "III" }
function M.itemName(stage: number, key: string): string
	local it = itemByKey[key]
	local st = F.Stages[stage]
	if not it or not st then
		return key
	end
	if it.kind == "auto" then
		return st.thrower
	elseif it.kind == "upgrader" then
		return st.upgraders[it.tier]
	elseif it.kind == "squeezer" then
		return st.squeezers[it.tier]
	elseif it.kind == "belt" then
		return "Belt " .. ROMAN[it.tier]
	elseif it.kind == "storage" then
		return ({ "Basket", "Big Bin", "Silo" })[it.tier] .. " (" .. F.StorageCap[it.tier] .. ")"
	elseif it.kind == "building" then
		return st.building
	elseif it.kind == "inside" then
		return st.inside[it.tier]
	elseif it.kind == "outside" then
		return st.outside[it.tier]
	elseif it.kind == "gate" then
		local nxt = F.Stages[stage + 1]
		return "Unlock " .. (if nxt then nxt.name else "?")
	end
	return key
end

-- what an item does, one short line for its board and toast
function M.itemEffect(key: string): string
	local it = itemByKey[key]
	if not it then
		return ""
	end
	if it.kind == "auto" then
		return "Catches squishies for you"
	elseif it.kind == "upgrader" then
		return "x" .. F.UpgraderMult[it.tier] .. " value"
	elseif it.kind == "squeezer" then
		return "x" .. F.SqueezeMult[it.tier] .. " value, faster"
	elseif it.kind == "belt" then
		return "Carries " .. F.BeltRate[it.tier] .. "/s"
	elseif it.kind == "storage" then
		return "Holds " .. F.StorageCap[it.tier]
	elseif it.kind == "building" then
		return "x" .. F.BuildingMult .. " value"
	elseif it.kind == "inside" or it.kind == "outside" then
		return "+" .. math.floor((F.DecorMult - 1) * 100 + 0.5) .. "% value"
	elseif it.kind == "gate" then
		return "A new squishy!"
	end
	return ""
end

return M

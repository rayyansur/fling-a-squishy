--!strict
-- Pet rules shared by the server, the UI and the tests (Config/Pets): names, buffs, rolls, merges,
-- egg prices. Pure functions over plain tables.
local Config = require(script.Parent.Parent.Config)
local FM = require(script.Parent.FactoryMath)

local P = Config.Pets
local S = Config.Squishies
local F = Config.Factory

export type Pet = { id: number, s: number, r: number, t: number, m: number }

local M = {}

local ROMAN = { "I", "II", "III" }

-- "Rainbow Mythic: Butter Pet Tier III"
function M.name(p: Pet): string
	local mut = P.Mutations[p.m]
	local pre = if mut and mut.name ~= "" then mut.name .. " " else ""
	return ("%s%s: %s Tier %s"):format(pre, S.Rarities[p.r].name, P.Species[p.s].name, ROMAN[p.t] or "?")
end

function M.power(p: Pet): number
	return P.RarityPower[p.r] * P.Tiers[p.t].power * P.Mutations[p.m].power
end

-- a Tier III pet's special (Config/Pets Specials): its name and what it adds, kind -> fraction;
-- nil below Tier III
function M.special(p: Pet): ({ name: string, buffs: { [string]: number } })?
	if p.t < #P.Tiers then
		return nil
	end
	local sp = P.Specials[p.s]
	local out: { [string]: number } = {}
	out["line" .. p.s] = P.LineBoost[p.r] * P.Mutations[p.m].power
	if sp.extra then
		for kind, v in sp.extra do
			out[kind] = (out[kind] or 0) + v
		end
	end
	return { name = sp.name, buffs = out }
end

-- what one pet adds, kind -> fraction (0.05 = +5%), its Tier III special included
function M.buffs(p: Pet): { [string]: number }
	local out = {}
	local pw = M.power(p)
	for kind, share in P.Species[p.s].buffs do
		out[kind] = P.Buffs[kind].base * share * pw
	end
	local sp = M.special(p)
	if sp then
		for kind, v in sp.buffs do
			out[kind] = (out[kind] or 0) + v
		end
	end
	return out
end

-- the equipped pets' buffs added up (capped per kind)
function M.totals(pets: { Pet }): { [string]: number }
	local out: { [string]: number } = {}
	for kind in P.Buffs do
		out[kind] = 0
	end
	for _, p in pets do
		for kind, v in M.buffs(p) do
			out[kind] += v
		end
	end
	for kind, b in P.Buffs do
		out[kind] = math.min(out[kind], b.cap)
	end
	return out
end

-- "+24% Cash" lines, biggest kinds first by the buff table's order
function M.describe(b: { [string]: number }): { string }
	local kinds = {}
	for kind, v in b do
		if v > 0 then
			table.insert(kinds, kind)
		end
	end
	table.sort(kinds, function(a, c)
		return P.Buffs[a].order < P.Buffs[c].order
	end)
	local out = {}
	for _, kind in kinds do
		local pct = b[kind] * 100
		local txt = if pct >= 10 then tostring(math.floor(pct + 0.5)) else string.format("%.1f", pct)
		table.insert(out, "+" .. txt .. "% " .. P.Buffs[kind].label)
	end
	return out
end

-- same pet for merging: species, rarity, tier and mutation all match
function M.same(a: Pet, b: Pet): boolean
	return a.s == b.s and a.r == b.r and a.t == b.t and a.m == b.m
end

function M.canMerge(p: Pet): boolean
	return p.t < #P.Tiers
end

-- pick from weights with u in [0, 1)
local function pick(weights: { number }, u: number): number
	local total = 0
	for _, w in weights do
		total += w
	end
	local x = u * total
	for i, w in weights do
		if w > 0 then
			x -= w
			if x < 0 then
				return i
			end
		end
	end
	for i = #weights, 1, -1 do
		if weights[i] > 0 then
			return i
		end
	end
	return 1
end
M.pick = pick

-- an egg's roll from three uniforms: rarity, species (all eight equally likely), mutation
function M.roll(egg: number, u1: number, u2: number, u3: number): (number, number, number)
	local e = P.Eggs[egg]
	local r = pick(e.weights, u1)
	local s = math.clamp(1 + math.floor(u2 * #P.Species), 1, #P.Species)
	local mw = {}
	for i, m in P.Mutations do
		mw[i] = m.weight
	end
	return r, s, pick(mw, u3)
end

-- an egg's price: its place on the ramp of the furthest stage you've opened, so eggs keep pace
function M.eggPrice(stage: number, egg: number): number
	local e = P.Eggs[egg]
	if e.product then
		return 0 -- a Robux egg (its price is the product's)
	end
	local g = FM.gateUnits(stage)
	local units = F.RampStart * (g / F.RampStart) ^ (e.p / F.Ramp)
	return math.floor(FM.baseValue(stage) * units + 0.5)
end

-- percentages of each rarity in an egg, for its sign and the store-style odds line
function M.eggOdds(egg: number): { { rarity: number, percent: number } }
	local e = P.Eggs[egg]
	local total = 0
	for _, w in e.weights do
		total += w
	end
	local out = {}
	for r, w in e.weights do
		if w > 0 then
			table.insert(out, { rarity = r, percent = w / total * 100 })
		end
	end
	return out
end

-- how loud the hatch is: the egg's own drama, +1 golden / +2 rainbow, +1 for Legendary or Mythic
function M.drama(egg: number, r: number, m: number): number
	return P.Eggs[egg].drama + (m - 1) + (if r >= 5 then 1 else 0)
end

-- the packed string clients read for equipped pets ("s:r:t:m,..."), for the followers
function M.pack(pets: { Pet }): string
	local parts = {}
	for _, p in pets do
		table.insert(parts, ("%d:%d:%d:%d"):format(p.s, p.r, p.t, p.m))
	end
	return table.concat(parts, ",")
end

function M.unpack(s: string): { Pet }
	local out = {}
	for chunk in string.gmatch(s, "[^,]+") do
		local a, b, c, d = string.match(chunk, "^(%d+):(%d+):(%d+):(%d+)$")
		if a then
			table.insert(out, { id = 0, s = tonumber(a) :: number, r = tonumber(b) :: number, t = tonumber(c) :: number, m = tonumber(d) :: number })
		end
	end
	return out
end

-- a pet's subtype in Config.Squishies (its look: the species' squishy in the rarity's colours)
function M.sub(p: Pet): any
	return S.Types[p.s].subs[p.r]
end

return M

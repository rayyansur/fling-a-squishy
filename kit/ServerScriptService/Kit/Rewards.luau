--!strict
-- Rewards: the free hooks every game wants (HANDBOOK sections 0 and 2): a 7-day login reward,
-- playtime gifts, codes, and daily + weekly quests. The kit decides *when* a player earns
-- something and saves that; the game decides *what* a reward is and draws its own panels.
--
--   Config.Rewards = {
--     daily    = { { Coins = 100 }, { Coins = 200 }, ..., { Gems = 5 } },   -- day 1..N, then repeats
--     playtime = { { minutes = 5, reward = { Coins = 50 } }, ... },         -- per session
--     codes    = { RELEASE = { reward = { Coins = 500 }, expires = 1798761600 } }, -- expires: unix, optional
--     quests   = {
--       daily  = { count = 3, pool = { { id = "throw50", stat = "Throws", goal = 50, text = "Throw 50 squishies", reward = { Coins = 300 } } } },
--       weekly = { count = 1, pool = { ... } },
--     },
--   }
--   Rewards.onGrant(function(player, data, reward, source) data.Coins += reward.Coins or 0 end)
--   Rewards.add(player, "Throws", 1)             -- from the same events that pay the player
--
-- A reward is any table the game likes; onGrant runs inside Data.update, so it can change the
-- save directly. Days reset at 00:00 UTC, weeks on Monday 00:00 UTC. Quests are dealt from the
-- pools with a seed of (userId, period), so a player's set is stable for the whole period.
--
-- Client (all through Kit.Net; state comes back as player attributes):
--   Net.send("Kit.ClaimDaily")                   attrs DailyReady (bool), DailyDay (1..N), DailyStreak
--   Net.send("Kit.ClaimPlaytime", index)         attrs PlaytimeStart (server unix), PlaytimeClaimed ("1,3")
--   Net.call("Kit.Redeem", code) -> "ok" | "used" | "expired" | "invalid" | "busy"
--   Net.send("Kit.ClaimQuest", "daily" | "weekly", index)   attr Quests (JSON, see questView)
--   Net.listen("Kit.Rewarded", function(source, reward) end)   -- toast it
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Kit.Net)
local Config = require(ReplicatedStorage.Shared.Config) :: any
local Data = require(script.Parent.Data)

local Rewards = {}

export type Quest = { id: string, stat: string, goal: number, text: string?, reward: any }
export type QuestSlot = { id: string, progress: number, claimed: boolean }
export type QuestSet = { period: number, list: { QuestSlot } }
export type State = {
	daily: { lastDay: number, streak: number },
	codes: { [string]: boolean },
	quests: { daily: QuestSet?, weekly: QuestSet? },
}

------------------------------------------------------------------ time + state (pure)
function Rewards.dayOf(t: number): number
	return math.floor(t / 86400)
end

-- 1970-01-01 was a Thursday: (day + 3) // 7 ticks over on Mondays
function Rewards.weekOf(t: number): number
	return math.floor((Rewards.dayOf(t) + 3) / 7)
end

function Rewards.state(data: { [string]: any }): State
	local s = data.KitRewards
	if type(s) ~= "table" then
		s = {}
		data.KitRewards = s
	end
	s.daily = if type(s.daily) == "table" then s.daily else { lastDay = -1, streak = 0 }
	s.codes = if type(s.codes) == "table" then s.codes else {}
	s.quests = if type(s.quests) == "table" then s.quests else {}
	return s :: State
end

-- The day index (1..n) a claim today would pay, or nil if today is already claimed.
-- Missing a day restarts the streak at day 1.
function Rewards.dailyNext(daily: { lastDay: number, streak: number }, today: number, n: number): (number?, number)
	if daily.lastDay == today or n <= 0 then
		return nil, daily.streak
	end
	local streak = if daily.lastDay == today - 1 then daily.streak + 1 else 1
	return ((streak - 1) % n) + 1, streak
end

-- "used" | "expired" | "invalid" | "ok" (+ the normalized code)
function Rewards.codeCheck(codes: { [string]: any }, used: { [string]: boolean }, raw: string, now: number): (string, string)
	local code = string.upper((raw:gsub("%s", "")))
	local entry = codes[code]
	if type(entry) ~= "table" then
		return "invalid", code
	end
	if used[code] then
		return "used", code
	end
	if type(entry.expires) == "number" and now >= entry.expires then
		return "expired", code
	end
	return "ok", code
end

-- Pick `count` distinct quests from the pool, the same ones for the same seed.
function Rewards.deal(pool: { Quest }, count: number, seed: number): { QuestSlot }
	local order = table.create(#pool, 0)
	for i = 1, #pool do
		order[i] = i
	end
	local rng = Random.new(seed)
	for i = #order, 2, -1 do
		local j = rng:NextInteger(1, i)
		order[i], order[j] = order[j], order[i]
	end
	local list = {}
	for i = 1, math.min(count, #order) do
		table.insert(list, { id = pool[order[i]].id, progress = 0, claimed = false })
	end
	return list
end

local function find(pool: { Quest }, id: string): Quest?
	for _, q in pool do
		if q.id == id then
			return q
		end
	end
	return nil
end

-- Deal a fresh set when the period changed. Returns true if it did.
function Rewards.rollover(quests: { [string]: QuestSet? }, kind: string, period: number, def: any, userId: number): boolean
	if type(def) ~= "table" or type(def.pool) ~= "table" then
		return false
	end
	local set = quests[kind]
	if set and set.period == period then
		return false
	end
	local seed = (userId * 7919 + period * 104729 + (if kind == "weekly" then 1 else 0)) % 2147483647
	quests[kind] = { period = period, list = Rewards.deal(def.pool, def.count or 3, seed) }
	return true
end

-- Add progress to every unclaimed quest on `stat`. Returns true if anything changed.
function Rewards.progress(quests: { [string]: QuestSet? }, defs: any, stat: string, n: number): boolean
	local changed = false
	for kind, set in quests do
		local def = defs[kind]
		if set and type(def) == "table" then
			for _, slot in set.list do
				local q = find(def.pool, slot.id)
				if q and q.stat == stat and not slot.claimed and slot.progress < q.goal then
					slot.progress = math.min(q.goal, slot.progress + n)
					changed = true
				end
			end
		end
	end
	return changed
end

------------------------------------------------------------------ players
local cfg: any = Config.Rewards or {}
local grantFn: ((Player, { [string]: any }, any, string) -> ())? = nil
local sessionStart: { [Player]: number } = {}
local sessionClaimed: { [Player]: { [number]: boolean } } = {}
local started = false

function Rewards.onGrant(fn: (Player, { [string]: any }, any, string) -> ())
	grantFn = fn
end

local function questView(set: QuestSet?, def: any): { any }
	local out = {}
	if set and type(def) == "table" then
		for i, slot in set.list do
			local q = find(def.pool, slot.id)
			if q then
				out[i] = { id = q.id, text = q.text or q.id, goal = q.goal, progress = slot.progress, claimed = slot.claimed, reward = q.reward }
			end
		end
	end
	return out
end

local function publish(player: Player, data: { [string]: any })
	local s = Rewards.state(data)
	local now = os.time()
	local n = if type(cfg.daily) == "table" then #cfg.daily else 0
	local day, streak = Rewards.dailyNext(s.daily, Rewards.dayOf(now), n)
	player:SetAttribute("DailyReady", day ~= nil)
	player:SetAttribute("DailyDay", day or (((s.daily.streak - 1) % math.max(n, 1)) + 1))
	player:SetAttribute("DailyStreak", if day then streak - 1 else s.daily.streak)
	if type(cfg.quests) == "table" then
		local ok, json = pcall(function()
			return HttpService:JSONEncode({
				daily = questView(s.quests.daily, cfg.quests.daily),
				weekly = questView(s.quests.weekly, cfg.quests.weekly),
				dailyEnds = (Rewards.dayOf(now) + 1) * 86400,
				weeklyEnds = ((Rewards.weekOf(now) + 1) * 7 - 3) * 86400,
			})
		end)
		if ok then
			player:SetAttribute("Quests", json)
		end
	end
end

-- change(data, state) returns the reward to pay, or nil to pay nothing (already claimed, ...).
local function grant(player: Player, source: string, change: ({ [string]: any }, State) -> any): boolean
	local reward: any = nil
	local ok = Data.update(player, function(data)
		reward = change(data, Rewards.state(data))
		if reward == nil then
			return
		end
		if grantFn then
			(grantFn :: any)(player, data, reward, source)
		else
			print(("[Kit.Rewards] no onGrant handler: %s reward for %s was recorded but not paid"):format(source, player.Name))
		end
	end)
	if not ok or reward == nil then
		return false
	end
	Net.fire(player, "Kit.Rewarded", source, reward)
	local data = Data.get(player)
	if data then
		publish(player, data)
	end
	return true
end

local function rollAll(player: Player, data: { [string]: any }): boolean
	if type(cfg.quests) ~= "table" then
		return false
	end
	local s = Rewards.state(data)
	local now = os.time()
	local a = Rewards.rollover(s.quests :: any, "daily", Rewards.dayOf(now), cfg.quests.daily, player.UserId)
	local b = Rewards.rollover(s.quests :: any, "weekly", Rewards.weekOf(now), cfg.quests.weekly, player.UserId)
	return a or b
end

-- Count progress towards quests on `stat` (e.g. "Throws", "CoinsEarned").
function Rewards.add(player: Player, stat: string, n: number?)
	local amount = n or 1
	if type(cfg.quests) ~= "table" or amount ~= amount or amount <= 0 then
		return
	end
	local changed = false
	Data.update(player, function(data)
		rollAll(player, data)
		changed = Rewards.progress(Rewards.state(data).quests :: any, cfg.quests, stat, amount)
	end)
	local data = Data.get(player)
	if changed and data then
		publish(player, data)
	end
end

function Rewards.start()
	if started then
		return
	end
	started = true
	Net.declare({ "Kit.Rewarded" })

	Net.on("Kit.ClaimDaily", { rate = 1, burst = 2 }, function(player)
		local list = cfg.daily
		if type(list) ~= "table" or #list == 0 then
			return
		end
		local today = Rewards.dayOf(os.time())
		grant(player, "daily", function(_data, s)
			local day, streak = Rewards.dailyNext(s.daily, today, #list)
			if not day then
				return nil
			end
			s.daily.lastDay, s.daily.streak = today, streak
			return list[day]
		end)
	end)

	Net.on("Kit.ClaimPlaytime", { args = { "int" }, rate = 2 }, function(player, index)
		local list = cfg.playtime
		local entry = if type(list) == "table" then list[index] else nil
		local claimed = sessionClaimed[player]
		if not entry or not claimed or claimed[index] then
			return
		end
		if os.time() - (sessionStart[player] or os.time()) < (entry.minutes or 0) * 60 then
			return
		end
		if grant(player, "playtime", function()
			return entry.reward
		end) then
			claimed[index] = true
			local ids = {}
			for i in claimed do
				table.insert(ids, tostring(i))
			end
			table.sort(ids)
			player:SetAttribute("PlaytimeClaimed", table.concat(ids, ","))
		end
	end)

	Net.handle("Kit.Redeem", { args = { "string" }, rate = 0.5, burst = 3, maxString = 40 }, function(player, raw)
		if not Data.get(player) then
			return "busy"
		end
		local result = "invalid"
		local codes = if type(cfg.codes) == "table" then cfg.codes else {}
		grant(player, "code", function(_data, s)
			local status, code = Rewards.codeCheck(codes, s.codes, raw, os.time())
			result = status
			if status ~= "ok" then
				return nil
			end
			s.codes[code] = true
			return codes[code].reward or {}
		end)
		return result
	end)

	Net.on("Kit.ClaimQuest", { args = { "string", "int" }, rate = 3, maxString = 10 }, function(player, kind, index)
		if type(cfg.quests) ~= "table" or (kind ~= "daily" and kind ~= "weekly") then
			return
		end
		local def = cfg.quests[kind]
		grant(player, "quest", function(data, s)
			rollAll(player, data)
			local set = (s.quests :: any)[kind] :: QuestSet?
			local slot = if set then set.list[index] else nil
			local q = if slot and type(def) == "table" then find(def.pool, slot.id) else nil
			if not slot or not q or slot.claimed or slot.progress < q.goal then
				return nil
			end
			slot.claimed = true
			return q.reward or {}
		end)
	end)

	Data.onLoaded(function(player, data)
		sessionStart[player] = os.time()
		sessionClaimed[player] = {}
		player:SetAttribute("PlaytimeStart", sessionStart[player])
		player:SetAttribute("PlaytimeClaimed", "")
		Data.update(player, function(d)
			Rewards.state(d)
			rollAll(player, d)
		end)
		publish(player, data)
	end)
	Players.PlayerRemoving:Connect(function(player)
		sessionStart[player] = nil
		sessionClaimed[player] = nil
	end)

	-- quests and the daily flag flip at midnight UTC while players are in the game
	task.spawn(function()
		while true do
			task.wait(60)
			for _, player in Players:GetPlayers() do
				local data = Data.get(player)
				if data then
					local rolled = false
					Data.update(player, function(d)
						rolled = rollAll(player, d)
					end)
					if rolled or player:GetAttribute("DailyReady") == false then
						publish(player, data)
					end
				end
			end
		end
	end)
end

return Rewards

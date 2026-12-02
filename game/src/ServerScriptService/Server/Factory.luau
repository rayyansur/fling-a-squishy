--!strict
-- The factory (DESIGN "Core loop"): per player and stage, throws fill the hopper, the belt and
-- squeezer process what's stored and pay cash. Buy buttons (stand on one), thrower levels (the
-- held E prompt), manual power throws and auto throws all land here. The save holds the truth
-- (`data.stages[k] = { o = owned keys, L = thrower level, b = belt level, n = stored count,
-- v = stored value }`); the
-- stage folders in the plot carry attributes every client draws from (no per-squishy traffic).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local Attr = require(ReplicatedStorage.Shared.Util.Attr)
local FM = require(ReplicatedStorage.Shared.Util.FactoryMath)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Data = require(ServerScriptService.Kit.Data)
local Net = require(ReplicatedStorage.Kit.Net)
local Shop = require(ServerScriptService.Kit.Shop)
local Rewards = require(ServerScriptService.Kit.Rewards)
local State = require(script.Parent.State)
local Plots = require(script.Parent.Plots)
local Analytics = require(script.Parent.Analytics)

local G = Config.Game
local F = Config.Factory
local S = Config.Squishies
local Mon = Config.Monetization
local Map = Config.Map

local Factory = {}
Factory.ready = false
Factory.forceRarity = {} :: { [Player]: number } -- Studio: the next caught squishy's rarity

local rng = Random.new()

------------------------------------------------------------------ save helpers
local function newStage(): any
	return { o = {}, L = 0, b = 0, n = 0, v = 0 }
end

-- the stage records of a save, with stage 1 always open
local function stages(d: any): { any }
	if #d.stages == 0 then
		d.stages[1] = newStage()
	end
	return d.stages
end

local function stageState(rec: any): FM.StageState
	return { owned = rec.o, level = rec.L, belt = rec.b or 0 }
end

function Factory.openStages(d: any): number
	return #stages(d)
end

------------------------------------------------------------------ multipliers
local function partyActive(): boolean
	local ends = workspace:GetAttribute("PartyEnds")
	return type(ends) == "number" and ends > workspace:GetServerTimeNow()
end

function Factory.setComplete(d: any, stage: number): boolean
	local t = S.Types[stage]
	for _, sub in t.subs do
		if (d.dex[sub.id] or 0) <= 0 then
			return false
		end
	end
	return true
end

-- everything that multiplies a stage's cash besides its own machines
function Factory.globalMult(player: Player, d: any, stage: number): number
	local mult = 1
	if Shop.owns(player, "coins_2x") then
		mult *= Mon.CashPassMult
	end
	if partyActive() then
		mult *= Mon.PartyMult
	end
	if Factory.setComplete(d, stage) then
		mult *= F.SetBonus
	end
	local below = 0
	local recs = stages(d)
	for j = 1, stage - 1 do
		local r = recs[j]
		if r then
			below += FM.milestoneCount(r.L)
		end
	end
	return mult * (1 + F.MilestoneBoostAbove * below)
end

local function processRate(player: Player, rec: any): number
	-- Turbo Squeezers speed the squeezer; the belt still caps it
	return FM.processRate(stageState(rec), if Shop.owns(player, "auto_squeeze") then Mon.TurboSqueeze else 1)
end

local function autoPeriod(player: Player, rec: any): number
	local p = FM.autoInterval(rec.L)
	if Shop.owns(player, "auto_fling") then
		p /= Mon.SuperThrowSpeed
	end
	return p
end

------------------------------------------------------------------ attributes
local function stageFolder(player: Player, stage: number): Folder?
	local i = Plots.of(player)
	return if i then Plots.stageFolder(i, stage) else nil
end

local function setAttr(inst: Instance, name: string, value: any)
	if inst:GetAttribute(name) ~= value then
		inst:SetAttribute(name, value)
	end
end

local function writeStage(player: Player, d: any, stage: number)
	local f = stageFolder(player, stage)
	local rec = stages(d)[stage]
	if not f or not rec then
		return
	end
	local st = stageState(rec)
	local run = State.run(player, stage)
	setAttr(f, "Open", true)
	setAttr(f, "Level", rec.L)
	setAttr(f, "BeltLevel", rec.b or 0)
	setAttr(f, "Stored", math.floor(rec.n))
	setAttr(f, "Cap", FM.storageCap(st))
	setAttr(f, "Catch", FM.catch(rec.L))
	setAttr(f, "BeltTier", FM.tier(st, "belt"))
	setAttr(f, "SqueezerTier", FM.tier(st, "squeezer"))
	setAttr(f, "Auto", st.owned.auto == true)
	setAttr(f, "AutoPeriod", run.autoPeriod)
	setAttr(f, "AutoT0", run.autoT0)
	setAttr(f, "Value", run.value)
	setAttr(f, "Mult", FM.machineMult(st) * Factory.globalMult(player, d, stage))
	-- Flow + FlowT0 last: clients restart the belt on FlowT0
	if math.abs(run.flow - Attr.num(f, "Flow", 0)) > 0.02 then
		f:SetAttribute("Flow", run.flow)
		f:SetAttribute("FlowT0", workspace:GetServerTimeNow())
	end
end

-- models, buttons and gates of every stage, from the save
function Factory.render(player: Player)
	local i = Plots.of(player)
	local d = Data.get(player)
	if not i or not d then
		return
	end
	local recs = stages(d)
	for k = 1, Map.TerraceCount do
		local rec = recs[k]
		if rec then
			local st = stageState(rec)
			Plots.setModels(i, k, FM.visibleModels(st))
			Plots.setButtons(i, k, FM.availableButtons(k, st, #F.Stages))
			Plots.setGate(i, k, st.owned.gate == true)
			writeStage(player, d, k)
		else
			Plots.clearStage(i, k)
			Plots.setButtons(i, k, {})
			Plots.setGate(i, k, false)
		end
	end
	player:SetAttribute("Stages", #recs)
end

------------------------------------------------------------------ catching
export type Catch = { sub: string, rarity: number, giant: boolean, value: number, new: boolean }

-- roll `n` squishies for a stage; adds them to the save's dex. Returns the catches.
local function roll(player: Player, d: any, stage: number, n: number, luck: number): { Catch }
	local t = S.Types[stage]
	local base = FM.baseValue(stage)
	local out = {}
	for _ = 1, n do
		local rarity = Factory.forceRarity[player] or FM.rollRarity(luck, rng:NextNumber())
		Factory.forceRarity[player] = nil
		local sub = t.subs[rarity]
		local giant = rng:NextNumber() < S.GiantChance
		local value = base * S.Rarities[rarity].mult * (if giant then S.GiantValue else 1)
		local new = (d.dex[sub.id] or 0) == 0
		d.dex[sub.id] = (d.dex[sub.id] or 0) + 1
		table.insert(out, { sub = sub.id, rarity = rarity, giant = giant, value = value, new = new })
	end
	return out
end

-- store catches in the hopper; returns how many didn't fit and their value
local function store(rec: any, catches: { Catch }): (number, number)
	local cap = FM.storageCap(stageState(rec))
	local lost, lostValue = 0, 0
	for _, c in catches do
		if rec.n + 1 <= cap + 1e-6 then
			rec.n += 1
			rec.v += c.value
		else
			lost += 1
			lostValue += c.value
		end
	end
	return lost, lostValue
end

local function pay(player: Player, d: any, amount: number)
	if amount <= 0 then
		return
	end
	d.cash += amount
	d.earned += amount
end

-- the subtypes this player has found, for the Squishdex ("dumpling_plain,butter_honey,...")
function Factory.publishDex(player: Player, d: any)
	local ids = {}
	for id, n in d.dex do
		if n > 0 then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	player:SetAttribute("DexFound", table.concat(ids, ","))
end

-- quest progress is counted in bulk every few seconds (each count is a save update)
local pendingStats: { [Player]: { [string]: number } } = {}
local function count(player: Player, stat: string, n: number)
	if n <= 0 then
		return
	end
	local p = pendingStats[player]
	if not p then
		p = {}
		pendingStats[player] = p
	end
	p[stat] = (p[stat] or 0) + n
end
local function flushStats()
	for player, p in pendingStats do
		pendingStats[player] = nil
		if player.Parent then
			for stat, n in p do
				Rewards.add(player, stat, n)
			end
		end
	end
end

------------------------------------------------------------------ the simulation step
local function step(player: Player, dt: number)
	local d = Data.get(player)
	local s = State.get(player)
	if not d or not s.plot then
		return
	end
	local now = workspace:GetServerTimeNow()
	local income = 0
	local caughtNew: { Catch } = {}
	Data.update(player, function(data)
		for k, rec in stages(data) do
			local st = stageState(rec)
			local run = State.run(player, k)
			-- auto throws on a shared schedule (clients draw the same one from AutoT0/Period)
			if st.owned.auto then
				local period = autoPeriod(player, rec)
				if run.autoPeriod ~= period or run.autoT0 == 0 then
					run.autoPeriod = period
					run.autoT0 = now
					run.autoDone = 0
				end
				local due = math.floor((now - run.autoT0) / period) - run.autoDone
				for _ = 1, math.min(due, 4) do
					run.autoDone += 1
					if rec.n < FM.storageCap(st) then
						local catches = roll(player, data, k, FM.catch(rec.L), FM.luck(rec.L))
						store(rec, catches)
						data.stats.caught += #catches
						for _, c in catches do
							if c.new or c.rarity >= Config.UI.RevealFrom then
								table.insert(caughtNew, c)
							end
						end
					end
				end
				if due > 4 then
					run.autoDone += due - 4 -- skip a backlog (e.g. after a long hitch)
				end
			end
			-- belt + squeezer
			local rate = processRate(player, rec)
			local take = math.min(rec.n, rate * dt)
			local mult = FM.machineMult(st) * Factory.globalMult(player, data, k)
			local avg = if rec.n > 0 then rec.v / rec.n else FM.baseValue(k) * FM.expectedRarityMult(FM.luck(rec.L))
			if take > 0 then
				local valueTaken = take * avg
				rec.n -= take
				rec.v = math.max(0, rec.v - valueTaken)
				if rec.n < 1e-6 then
					rec.n, rec.v = 0, 0
				end
				pay(player, data, valueTaken * mult)
				run.carry += take
				local whole = math.floor(run.carry)
				run.carry -= whole
				data.stats.squeezed += whole
				count(player, "Squeezed", whole)
			end
			-- what the belt shows
			local feed = if st.owned.auto then FM.catch(rec.L) / autoPeriod(player, rec) else 0
			run.flow = if rec.n >= 1 then rate else math.min(rate, feed)
			run.value = avg * mult
			income += run.flow * run.value
		end
	end)
	s.income = income
	player:SetAttribute("Income", income)
	for k in stages(d) do
		writeStage(player, d, k)
	end
	if #caughtNew > 0 then
		Net.fire(player, "Caught", Factory.packCatches(caughtNew), false)
		local found = 0
		for _, c in caughtNew do
			found += if c.new then 1 else 0
		end
		if found > 0 then
			Factory.publishDex(player, d)
			count(player, "NewSquishies", found)
		end
	end
end

function Factory.packCatches(list: { Catch }): string
	-- "sub:rarity:giant:new;..." (keeps the remote to one string)
	local parts = {}
	for _, c in list do
		table.insert(parts, ("%s:%d:%d:%d"):format(c.sub, c.rarity, if c.giant then 1 else 0, if c.new then 1 else 0))
	end
	return table.concat(parts, ";")
end

------------------------------------------------------------------ buying
local function notify(player: Player, kind: string, text: string)
	Net.fire(player, "Notify", kind, text)
end

function Factory.buy(player: Player, id: string): (boolean, string)
	local stage, key = FM.parse(id)
	if not stage or not key then
		return false, "bad item"
	end
	local d = Data.get(player)
	if not d then
		return false, "no save"
	end
	local rec = stages(d)[stage]
	if not rec then
		return false, "stage locked"
	end
	local st = stageState(rec)
	if st.owned[key] then
		return false, "owned"
	end
	if not table.find(FM.availableButtons(stage, st, #F.Stages), key) then
		return false, "not yet"
	end
	local price = FM.price(stage, key)
	if d.cash < price then
		return false, "broke"
	end
	local opened = false
	Data.update(player, function(data)
		local r = stages(data)[stage]
		data.cash -= price
		r.o[key] = true
		if key == "gate" and stage < #F.Stages and not stages(data)[stage + 1] then
			stages(data)[stage + 1] = newStage()
			opened = true
		end
	end)
	Analytics.sink(player, price, d.cash, id)
	Factory.render(player)
	if opened then
		Net.fire(player, "StageUnlocked", stage + 1)
		Analytics.custom(player, "StageUnlocked", stage + 1)
		count(player, "Stages", 1)
	else
		Net.fire(player, "Bought", id)
	end
	return true, "ok"
end

-- stand on a button to buy it: checked on a short timer against the server's own positions
local touching: { [Player]: { [string]: boolean } } = {}
local function scanButtons()
	for _, player in Players:GetPlayers() do
		local i = Plots.of(player)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local plot = i and Plots.model(i)
		local folder = plot and plot:FindFirstChild("Buttons")
		if not root or not folder then
			continue
		end
		local was = touching[player] or {}
		local now: { [string]: boolean } = {}
		for _, b in folder:GetChildren() do
			local pad = b:FindFirstChild("Pad") :: BasePart?
			if not pad then
				continue
			end
			local rel = pad.CFrame:PointToObjectSpace(root.Position)
			-- the pad is a cylinder along X; rel.Y/Z are its round face
			local r = pad.Size.Y / 2 + 0.6
			if math.abs(rel.X) < 5 and rel.Y * rel.Y + rel.Z * rel.Z < r * r then
				now[b.Name] = true
				if not was[b.Name] then
					local s = State.get(player)
					if os.clock() - s.lastBuy >= G.ButtonCooldown then
						s.lastBuy = os.clock()
						local ok, why = Factory.buy(player, b.Name)
						if not ok and why == "broke" then
							Net.fire(player, "CantAfford", b.Name)
						end
					end
				end
			end
		end
		touching[player] = now
	end
end

------------------------------------------------------------------ thrower + belt levels
-- `kind` "thrower" or "belt"; `times` 1 or the x10 batch (all or nothing)
function Factory.levelUp(player: Player, stage: number, kind: string?, times: number?): boolean
	local d = Data.get(player)
	local rec = d and stages(d)[stage]
	if not d or not rec then
		return false
	end
	local belt = kind == "belt"
	local n = if times == F.UpgradeBatch then F.UpgradeBatch else 1
	local before = if belt then rec.b or 0 else rec.L
	local cost = if belt then FM.beltLevelCostN(stage, before, n) else FM.levelCostN(stage, before, n)
	if d.cash < cost then
		Net.fire(player, "CantAfford", FM.id(stage, if belt then "belt1" else "thrower"))
		return false
	end
	Data.update(player, function(data)
		local r = stages(data)[stage]
		data.cash -= cost
		if belt then
			r.b = (r.b or 0) + n
		else
			r.L += n
		end
	end)
	Analytics.sink(player, cost, d.cash, (if belt then "belt_" else "level_") .. stage)
	writeStage(player, d, stage)
	local milestone = not belt and FM.milestoneCount(before + n) > FM.milestoneCount(before)
	Net.fire(player, "LevelUp", stage, before + n, milestone, if belt then "belt" else "thrower")
	count(player, "Levels", n)
	return true
end

local PROMPTS: { [string]: { kind: string, times: number } } = {
	LevelPrompt = { kind = "thrower", times = 1 },
	LevelPrompt10 = { kind = "thrower", times = F.UpgradeBatch },
	BeltPrompt = { kind = "belt", times = 1 },
	BeltPrompt10 = { kind = "belt", times = F.UpgradeBatch },
}

local function onPrompt(prompt: ProximityPrompt, player: Player)
	local spec = PROMPTS[prompt.Name]
	if not spec then
		return
	end
	local stage = prompt:GetAttribute("Stage")
	local plot = prompt:FindFirstAncestorWhichIsA("Model")
	while plot and plot:GetAttribute("PlotIndex") == nil do
		plot = plot.Parent and plot.Parent:FindFirstAncestorWhichIsA("Model")
	end
	if type(stage) ~= "number" or not plot or plot:GetAttribute("PlotIndex") ~= Plots.of(player) then
		return
	end
	local s = State.get(player)
	if os.clock() - s.lastLevel < 1 / G.LevelRate then
		return
	end
	s.lastLevel = os.clock()
	Factory.levelUp(player, stage, spec.kind, spec.times)
end

------------------------------------------------------------------ manual power throw
local function chargeTier(hold: number): number
	local cs = G.ChargeStages
	if hold < cs[1] then
		return 0
	elseif hold < cs[2] then
		return 1
	elseif hold < cs[3] then
		return 2
	elseif hold < cs[3] + G.OverchargeAfter then
		return 3
	end
	return 2 -- held too long: fizzled back to gold
end
Factory.chargeTier = chargeTier

local function nearThrower(player: Player, stage: number): boolean
	local i = Plots.of(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not i or not root then
		return false
	end
	local p = Map.at(i, stage, Map.ThrowPoint[1], 0, Map.ThrowPoint[2])
	local dv = root.Position - p
	return Vector3.new(dv.X, 0, dv.Z).Magnitude <= G.ThrowReach and math.abs(dv.Y) < 10
end

function Factory.throwBegin(player: Player, stage: number)
	local d = Data.get(player)
	local s = State.get(player)
	if not d or not stages(d)[stage] or os.clock() < s.nextThrow - 0.1 or not nearThrower(player, stage) then
		return
	end
	s.chargeStart = os.clock()
	s.chargeStage = stage
end

function Factory.throwRelease(player: Player, stage: number, claimed: number, aimX: number, aimZ: number)
	local s = State.get(player)
	local d = Data.get(player)
	if not d or s.chargeStage ~= stage or not s.chargeStart then
		return
	end
	local measured = os.clock() - s.chargeStart
	s.chargeStart, s.chargeStage = nil, nil
	local hold = if math.abs(claimed - measured) <= G.ChargeTolerance then claimed else measured
	local tier = chargeTier(hold)
	if tier == 0 then
		Net.fire(player, "Notify", "hint", "Hold to charge your throw!")
		return
	end
	s.nextThrow = os.clock() + G.ThrowCooldown
	local fx = Map.Field
	aimX = math.clamp(aimX, fx.x0 + Map.AimMargin, fx.x1 - Map.AimMargin)
	aimZ = math.clamp(aimZ, fx.z0 + Map.AimMargin, fx.z1 - Map.AimMargin)
	local rec = stages(d)[stage]
	local n = math.max(1, math.floor(FM.catch(rec.L) * G.ChargeCatchMult[tier] + 0.5))
	if Shop.owns(player, "auto_fling") then
		n *= Mon.SuperThrowCatch
	end
	local luck = FM.luck(rec.L) * (if tier == 3 then G.RainbowLuck else 1)
	Net.fireAll("Thrown", Plots.of(player), stage, tier, aimX, aimZ, n)
	task.delay(G.ThrowFlight, function()
		if not player.Parent then
			return
		end
		local catches: { Catch } = {}
		local soldValue = 0
		local bonus = 0
		Data.update(player, function(data)
			local r = stages(data)[stage]
			if data.stats.throws == 0 then
				bonus = G.FirstCatchBonus
				pay(player, data, bonus)
			end
			catches = roll(player, data, stage, n, luck)
			local lost, lostValue = store(r, catches)
			if lost > 0 then
				local mult = FM.machineMult(stageState(r)) * Factory.globalMult(player, data, stage)
				soldValue = lostValue * G.ManualOverflowSell * mult
				pay(player, data, soldValue)
			end
			data.stats.throws += 1
			data.stats.caught += #catches
		end)
		Net.fire(player, "Caught", Factory.packCatches(catches), true)
		count(player, "Throws", 1)
		local found = 0
		for _, c in catches do
			found += if c.new then 1 else 0
		end
		if found > 0 then
			Factory.publishDex(player, d)
			count(player, "NewSquishies", found)
		end
		if bonus > 0 then
			Net.fire(player, "FirstCatch", bonus)
		end
		if soldValue > 0 then
			notify(player, "info", "Storage full! Extra squishies sold for $" .. Format.abbrev(soldValue))
		end
		writeStage(player, d, stage)
		Analytics.funnel(player, 2)
	end)
end

------------------------------------------------------------------ boot
local function onLoaded(player: Player, _d: any)
	local i = Plots.claim(player)
	if not i then
		player:Kick("This server is full of factories. Please try another server!")
		return
	end
	Factory.render(player)
	Factory.publishDex(player, _d)
	Analytics.funnel(player, 1)
	local function home()
		task.wait(0.2)
		Plots.sendHome(player)
	end
	if player.Character then
		task.spawn(home)
	end
	player.CharacterAdded:Connect(function()
		task.spawn(home)
	end)
end

function Factory.start()
	Net.declare({ "Notify", "Caught", "Thrown", "Bought", "CantAfford", "LevelUp", "StageUnlocked", "FirstCatch" })
	Net.on("ThrowBegin", { args = { "int" }, rate = G.ThrowRate }, function(player, stage)
		if stage >= 1 and stage <= #F.Stages then
			Factory.throwBegin(player, stage)
		end
	end)
	Net.on("ThrowRelease", { args = { "int", "number", "number", "number" }, rate = G.ThrowRate }, function(player, stage, hold, x, z)
		if stage >= 1 and stage <= #F.Stages then
			Factory.throwRelease(player, stage, hold, x, z)
		end
	end)
	Net.on("GoHome", { args = {}, rate = 1 }, function(player)
		Plots.sendHome(player)
	end)
	game:GetService("ProximityPromptService").PromptTriggered:Connect(onPrompt)
	-- plots boot in their own start(); wait for them off the start path (start must return)
	task.spawn(function()
		while not Plots.ready do
			task.wait(0.1)
		end
		Data.onLoaded(onLoaded)
	end)
	task.spawn(function()
		while true do
			task.wait(5)
			flushStats()
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		pendingStats[p] = nil
		touching[p] = nil
		Factory.forceRarity[p] = nil
	end)
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(G.SimTick)
			local now = os.clock()
			local dt = math.min(now - last, 1)
			last = now
			for _, p in Players:GetPlayers() do
				local ok, err = pcall(function()
					step(p, dt)
				end)
				if not ok then
					warn("[Factory] step failed: " .. tostring(err))
				end
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.15)
			pcall(scanButtons)
		end
	end)
	Factory.ready = true
end

return Factory

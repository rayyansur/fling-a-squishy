--!strict
-- Pets (Rayyan, round 89; Config/Pets, Util/PetMath): buy an egg at the podium by your base (its
-- held prompt), the server rolls rarity, species and mutation and tells the client, which plays
-- the hatch. Equip three, merge three of the same into the next tier, delete the ones you don't
-- want. The equipped pets' buffs feed the factory (Factory reads Pets.buff) and your walk speed.
--
-- Save: data.pets = { { id, s, r, t, m } }, data.equipped = { id, ... }, data.petNext.
-- Player attributes: Pets (JSON list for the panel), PetsOn (packed equipped pets, for every
-- client's followers), PetBuffs (JSON totals for the HUD), EggOpen (set by the client while it
-- plays a hatch).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage.Shared.Config)
local PM = require(ReplicatedStorage.Shared.Util.PetMath)
local Data = require(ServerScriptService.Kit.Data)
local Net = require(ReplicatedStorage.Kit.Net)
local Analytics = require(script.Parent.Analytics)

local P = Config.Pets

local Pets = {}

local rng = Random.new()
local totals: { [Player]: { [string]: number } } = {}
local lastEgg: { [Player]: number } = {}
local EGG_COOLDOWN = 2.5 -- one egg at a time (the hatch takes about this long)
Pets.forceRoll = {} :: { [Player]: { number } } -- Studio/tests: the next egg's { rarity, species, mutation }

local function find(d: any, id: number): (any, number?)
	for i, p in d.pets do
		if p.id == id then
			return p, i
		end
	end
	return nil, nil
end

local function isEquipped(d: any, id: number): boolean
	return table.find(d.equipped, id) ~= nil
end

-- the equipped pets' buffs, kind -> fraction (Factory asks for these every tick)
function Pets.buff(player: Player, kind: string): number
	local t = totals[player]
	return if t then t[kind] or 0 else 0
end

local function applyWalk(player: Player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = 16 * (1 + Pets.buff(player, "walk"))
	end
end

-- recompute buffs and tell the clients
function Pets.publish(player: Player)
	local d = Data.get(player)
	if not d then
		return
	end
	-- drop equipped ids that no longer exist
	for i = #d.equipped, 1, -1 do
		if not find(d, d.equipped[i]) then
			table.remove(d.equipped, i)
		end
	end
	local on = {}
	for _, id in d.equipped do
		table.insert(on, (find(d, id)))
	end
	totals[player] = PM.totals(on)
	local list = {}
	for _, p in d.pets do
		table.insert(list, { p.id, p.s, p.r, p.t, p.m, if isEquipped(d, p.id) then 1 else 0 })
	end
	player:SetAttribute("Pets", HttpService:JSONEncode(list))
	player:SetAttribute("PetsOn", PM.pack(on))
	player:SetAttribute("PetBuffs", HttpService:JSONEncode(totals[player]))
	player:SetAttribute("PetCount", #d.pets)
	applyWalk(player)
end

local function addPet(data: any, s: number, r: number, t: number, m: number): any
	local p = { id = data.petNext, s = s, r = r, t = t, m = m }
	data.petNext += 1
	table.insert(data.pets, p)
	return p
end

-- buy and hatch egg `egg` (1..#Eggs); the furthest stage you've opened sets the price
function Pets.buyEgg(player: Player, egg: number): (boolean, string)
	local e = P.Eggs[egg]
	local d = Data.get(player)
	if not e or not d then
		return false, "bad"
	end
	if lastEgg[player] and os.clock() - lastEgg[player] < EGG_COOLDOWN then
		return false, "busy"
	end
	if #d.pets >= P.MaxPets then
		Net.fire(player, "Notify", "bad", "Your pet bag is full! Merge or delete some pets.")
		return false, "full"
	end
	local price = PM.eggPrice(math.max(1, #d.stages), egg)
	if d.cash < price then
		Net.fire(player, "CantAfford", "egg" .. egg)
		return false, "broke"
	end
	lastEgg[player] = os.clock()
	local forced = Pets.forceRoll[player]
	Pets.forceRoll[player] = nil
	local r, s, m = PM.roll(egg, rng:NextNumber(), rng:NextNumber(), rng:NextNumber())
	if forced then
		r, s, m = forced[1], forced[2], forced[3]
	end
	local pet
	Data.update(player, function(data)
		data.cash -= price
		data.hatched = (data.hatched or 0) + 1
		pet = addPet(data, s, r, 1, m)
		-- fill an empty slot with it straight away
		if #data.equipped < P.EquipSlots then
			table.insert(data.equipped, pet.id)
		end
	end)
	Analytics.sink(player, price, d.cash, "egg_" .. e.key)
	Pets.publish(player)
	Net.fire(player, "PetHatched", egg, pet.id, s, r, m)
	return true, "ok"
end

function Pets.equip(player: Player, id: number, on: boolean)
	local d = Data.get(player)
	if not d or not find(d, id) then
		return
	end
	Data.update(player, function(data)
		local at = table.find(data.equipped, id)
		if on and not at then
			if #data.equipped >= P.EquipSlots then
				table.remove(data.equipped, 1) -- swap out the oldest
			end
			table.insert(data.equipped, id)
		elseif not on and at then
			table.remove(data.equipped, at)
		end
	end)
	Pets.publish(player)
end

-- the strongest three
function Pets.equipBest(player: Player)
	local d = Data.get(player)
	if not d then
		return
	end
	local sorted = table.clone(d.pets)
	table.sort(sorted, function(a, b)
		return PM.power(a) > PM.power(b)
	end)
	Data.update(player, function(data)
		data.equipped = {}
		for i = 1, math.min(P.EquipSlots, #sorted) do
			table.insert(data.equipped, sorted[i].id)
		end
	end)
	Pets.publish(player)
end

-- three of `id`'s kind (it and two more, unequipped ones first) become one of the next tier
function Pets.merge(player: Player, id: number): boolean
	local d = Data.get(player)
	local p = d and find(d, id)
	if not d or not p or not PM.canMerge(p) then
		return false
	end
	local same = {}
	for _, q in d.pets do
		if PM.same(p, q) then
			table.insert(same, q)
		end
	end
	if #same < P.MergeCount then
		return false
	end
	-- spend the picked pet, then unequipped ones, then equipped ones
	table.sort(same, function(a, b)
		local ka = if a.id == id then 0 elseif isEquipped(d, a.id) then 2 else 1
		local kb = if b.id == id then 0 elseif isEquipped(d, b.id) then 2 else 1
		return ka < kb
	end)
	local wasOn = false
	local new
	Data.update(player, function(data)
		for i = 1, P.MergeCount do
			local _, at = find(data, same[i].id)
			if at then
				table.remove(data.pets, at)
			end
			local e = table.find(data.equipped, same[i].id)
			if e then
				table.remove(data.equipped, e)
				wasOn = true
			end
		end
		new = addPet(data, p.s, p.r, p.t + 1, p.m)
		if wasOn or #data.equipped < P.EquipSlots then
			table.insert(data.equipped, new.id)
		end
	end)
	Pets.publish(player)
	Net.fire(player, "PetMerged", new.id, new.s, new.r, new.t, new.m)
	return true
end

function Pets.delete(player: Player, id: number)
	local d = Data.get(player)
	if not d or not find(d, id) then
		return
	end
	Data.update(player, function(data)
		local _, at = find(data, id)
		if at then
			table.remove(data.pets, at)
		end
		local e = table.find(data.equipped, id)
		if e then
			table.remove(data.equipped, e)
		end
	end)
	Pets.publish(player)
end

function Pets.start()
	Net.declare({ "PetHatched", "PetMerged" })
	Net.on("PetEquip", { args = { "int", "boolean" }, rate = 8 }, Pets.equip)
	Net.on("PetEquipBest", { args = {}, rate = 2 }, Pets.equipBest)
	Net.on("PetMerge", { args = { "int" }, rate = 3 }, function(player, id)
		Pets.merge(player, id)
	end)
	Net.on("PetDelete", { args = { "int" }, rate = 6 }, Pets.delete)
	-- the podium's held prompts (map: EggPodium > Egg<i> > EggPrompt, attribute Egg)
	ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
		if prompt.Name ~= "EggPrompt" then
			return
		end
		local egg = prompt:GetAttribute("Egg")
		if type(egg) == "number" then
			Pets.buyEgg(player, egg)
		end
	end)
	Data.onLoaded(function(player)
		Pets.publish(player)
		player.CharacterAdded:Connect(function(char)
			char:WaitForChild("Humanoid", 10)
			applyWalk(player)
		end)
		applyWalk(player)
	end)
	Players.PlayerRemoving:Connect(function(p)
		totals[p] = nil
		lastEgg[p] = nil
		Pets.forceRoll[p] = nil
	end)
end

return Pets

--!strict
-- Studio-only test commands: add cash, open stages, buy everything on a stage, set a thrower's
-- level, force the next caught rarity, hatch a forced egg, add pets. The remote is never created outside Studio.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Kit.Net)
local Data = require(ServerScriptService.Kit.Data)
local Factory = require(script.Parent.Factory)
local Pets = require(script.Parent.Pets)

local Dev = {}

function Dev.run(player: Player, cmd: string, value: number, text: string)
	if cmd == "cash" then
		Data.update(player, function(d)
			d.cash += value
		end)
	elseif cmd == "stage" then
		-- open stages 1..value with every item bought
		Data.update(player, function(d)
			for k = 1, math.clamp(value, 1, #Config.Factory.Stages) do
				local rec = d.stages[k] or { o = {}, L = 0, n = 0, v = 0 }
				d.stages[k] = rec
				if k < value then
					for _, it in Config.Factory.Items do
						rec.o[it.key] = true
					end
				end
			end
		end)
	elseif cmd == "buyall" then
		Data.update(player, function(d)
			local rec = d.stages[value]
			if rec then
				for _, it in Config.Factory.Items do
					if it.kind ~= "gate" then
						rec.o[it.key] = true
					end
				end
			end
		end)
	elseif cmd == "level" then
		Data.update(player, function(d)
			for _, rec in d.stages do
				rec.L = math.max(0, value)
			end
		end)
	elseif cmd == "rarity" then
		Factory.forceRarity[player] = math.clamp(value, 1, #Config.Squishies.Rarities)
	elseif cmd == "egg" then
		-- hatch egg `value`, its roll forced from text "rarity,species,mutation" (blank: random)
		local r, s, m = string.match(text, "^(%d+),(%d+),(%d+)$")
		if r then
			Pets.forceRoll[player] = { tonumber(r) :: number, tonumber(s) :: number, tonumber(m) :: number }
		end
		Pets.buyEgg(player, value)
	elseif cmd == "pets" then
		-- add `value` pets of text "species,rarity,tier,mutation" (merge testing)
		local s, r, t, m = string.match(text, "^(%d+),(%d+),(%d+),(%d+)$")
		if s then
			Data.update(player, function(d)
				for _ = 1, math.clamp(value, 1, 10) do
					table.insert(d.pets, { id = d.petNext, s = tonumber(s), r = tonumber(r), t = tonumber(t), m = tonumber(m) })
					d.petNext += 1
				end
			end)
			Pets.publish(player)
		end
	elseif cmd == "reset" then
		Data.update(player, function(d)
			d.cash, d.stages, d.dex = 0, {}, {}
			d.pets, d.equipped, d.petNext = {}, {}, 1
		end)
	end
	Factory.render(player)
end

function Dev.start()
	if not RunService:IsStudio() then
		return
	end
	Net.on("Dev", { args = { "string", "number", "string" }, rate = 10, maxString = 40 }, function(player, cmd, value, text)
		Dev.run(player, cmd, value, text)
	end)
end

return Dev

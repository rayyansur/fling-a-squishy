--!strict
-- Passes + products (DESIGN "Monetization"): v1's ids with the factory's effects. Passes are
-- read where they apply (Factory: coins_2x, auto_fling, auto_squeeze); this module grants the
-- products, mirrors the rainbow pass and runs the server-wide Squish Party.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Shop = require(ServerScriptService.Kit.Shop)
local Net = require(ReplicatedStorage.Kit.Net)
local State = require(script.Parent.State)

local Mon = Config.Monetization
local Store = {}

-- cash for a pack: minutes of the player's current income, never below the floor
function Store.packCash(key: string, income: number): number
	local p = Mon.CashPacks[key]
	return math.max(p.floor, income * 60 * p.minutes)
end

function Store.start()
	for key: string in Mon.CashPacks :: { [string]: any } do
		Shop.onProduct(key, function(player, data)
			local cash = Store.packCash(key, State.get(player).income)
			data.cash += cash
			data.earned += cash
			Net.fire(player, "Notify", "money", "+$" .. Format.abbrev(cash) .. "!")
		end)
	end
	Shop.onProduct("squish_party", function(player, _data)
		local now = workspace:GetServerTimeNow()
		local ends = workspace:GetAttribute("PartyEnds")
		local from = if type(ends) == "number" and ends > now then ends else now
		local new = math.min(from + Mon.PartyMinutes * 60, now + Mon.PartyMaxMinutes * 60)
		workspace:SetAttribute("PartyEnds", new)
		Net.fireAll("Notify", "party", player.DisplayName .. " started a SQUISH PARTY! x2 cash for everyone!")
	end)
	Shop.onPass("rainbow_trail", function(player)
		player:SetAttribute("Rainbow", true)
	end)
	for _, key in { "coins_2x", "auto_fling", "auto_squeeze" } do
		Shop.onPass(key, function(_player) end) -- read live with Shop.owns where it applies
	end
end

return Store

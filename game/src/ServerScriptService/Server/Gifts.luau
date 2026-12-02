--!strict
-- Pays Kit.Rewards (daily login, playtime gifts, codes, quests): every reward is minutes of the
-- player's current income (Config.Rewards.cash). Kit.Rewards decides when; this decides what.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local Rewards = require(ServerScriptService.Kit.Rewards)
local State = require(script.Parent.State)
local Analytics = require(script.Parent.Analytics)

local Gifts = {}

function Gifts.start()
	Rewards.onGrant(function(player, data, reward, source)
		local cash = Config.Rewards.cash(reward, State.get(player).income)
		data.cash += cash
		data.earned += cash
		task.defer(Analytics.source, player, cash, data.cash, "reward_" .. source)
	end)
end

return Gifts

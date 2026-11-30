--!strict
-- The player list shows each player's cash (abbreviated) and how many stages are open.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage.Shared.Util.Format)
local Attr = require(ReplicatedStorage.Shared.Util.Attr)

local Leaderstats = {}

local function setup(player: Player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local cash = Instance.new("StringValue")
	cash.Name = "Cash"
	cash.Value = "0"
	cash.Parent = ls
	local stage = Instance.new("IntValue")
	stage.Name = "Stage"
	stage.Value = 1
	stage.Parent = ls
	ls.Parent = player
	local function refresh()
		cash.Value = "$" .. Format.abbrev(Attr.num(player, "cash", 0))
		stage.Value = Attr.num(player, "Stages", 1)
	end
	player:GetAttributeChangedSignal("cash"):Connect(refresh)
	player:GetAttributeChangedSignal("Stages"):Connect(refresh)
	refresh()
end

function Leaderstats.start()
	Players.PlayerAdded:Connect(setup)
	for _, p in Players:GetPlayers() do
		if not p:FindFirstChild("leaderstats") then
			setup(p)
		end
	end
end

return Leaderstats

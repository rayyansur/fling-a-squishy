--!strict
-- The two all-time boards on the hub (Rayyan: "make the leaderboard playtime and money"):
-- MOST PLAYTIME (minutes played, ever) and MOST MONEY (cash earned, ever: spending never drops
-- you, and OrderedDataStore boards only go up). Kit.Leaderboard keeps them on OrderedDataStores;
-- this writes each board's top 10 onto its panel on the plaza, and counts the playtime itself
-- (stats.playSeconds, saved).
-- Cash earned runs far past what an OrderedDataStore can sort (whole numbers up to 2^63), so it's
-- stored as log10(earned) in millionths and turned back into dollars for the board.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Data = require(ServerScriptService.Kit.Data)
local Leaderboard = require(ServerScriptService.Kit.Leaderboard)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Theme = require(ReplicatedStorage.Shared.Theme)

local Boards = {}

local ROWS = 10
local SCALE = 1e6

function Boards.encodeEarned(earned: number): number
	if earned < 1 or earned ~= earned then
		return 0
	end
	return math.floor(math.log10(earned) * SCALE)
end

function Boards.decodeEarned(v: number): number
	if v <= 0 then
		return 0 -- nothing earned yet (or under $1)
	end
	return 10 ^ (v / SCALE)
end

local PLAY_TICK = 30 -- seconds between playtime saves

function Boards.minutes(d: any): number
	local s = d.stats and d.stats.playSeconds
	return if type(s) == "number" and s > 0 then math.floor(s / 60) else 0
end

-- "45m", "3h 20m", "12d 4h"
function Boards.formatMinutes(m: number): string
	if m < 60 then
		return m .. "m"
	elseif m < 60 * 24 then
		return math.floor(m / 60) .. "h " .. m % 60 .. "m"
	end
	return math.floor(m / 1440) .. "d " .. math.floor(m % 1440 / 60) .. "h"
end

-- the rows on a board's panel (made once, refilled on every read)
local function rowsOf(key: string): { { name: TextLabel, value: TextLabel } }?
	local hub = workspace:FindFirstChild("World") and (workspace :: any).World:FindFirstChild("Hub")
	local boards = hub and hub:FindFirstChild("Boards")
	local m = boards and boards:FindFirstChild(key)
	local panel = m and m:FindFirstChild("Panel") :: BasePart?
	if not panel then
		return nil
	end
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Rows"
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.LightInfluence = 0
	sg.Parent = panel
	local out = {}
	for i = 1, ROWS do
		local y = 0.17 + (i - 1) * 0.081
		local rank = Instance.new("TextLabel")
		rank.BackgroundTransparency = 1
		rank.Position = UDim2.fromScale(0.04, y)
		rank.Size = UDim2.fromScale(0.1, 0.07)
		rank.Font = Enum.Font.FredokaOne
		rank.TextScaled = true
		rank.Text = "#" .. i
		rank.TextColor3 = if i == 1 then Theme.Palette.lemon elseif i <= 3 then Theme.Palette.cream else Theme.Palette.white
		rank.TextXAlignment = Enum.TextXAlignment.Left
		rank.Parent = sg
		local name = rank:Clone()
		name.Position = UDim2.fromScale(0.15, y)
		name.Size = UDim2.fromScale(0.55, 0.07)
		name.Text = ""
		name.TextColor3 = Theme.Palette.white
		name.Parent = sg
		local value = rank:Clone()
		value.Position = UDim2.fromScale(0.7, y)
		value.Size = UDim2.fromScale(0.26, 0.07)
		value.Text = ""
		value.TextColor3 = Theme.Palette.lime
		value.TextXAlignment = Enum.TextXAlignment.Right
		value.Parent = sg
		out[i] = { name = name, value = value }
	end
	return out
end

local function show(key: string, fmt: (number) -> string)
	local rows = rowsOf(key)
	return function(top: { Leaderboard.Entry })
		if not rows then
			return
		end
		for i, r in rows :: any do
			local e = top[i]
			r.name.Text = if e then e.name else "-"
			r.value.Text = if e then fmt(e.value) else ""
		end
	end
end

function Boards.start()
	local money = Leaderboard.board("Money", { size = ROWS, refresh = 60 })
	local play = Leaderboard.board("Playtime", { size = ROWS, refresh = 60 })
	money:onUpdate(show("Money", function(v)
		return "$" .. Format.abbrev(Boards.decodeEarned(v))
	end))
	play:onUpdate(show("Playtime", Boards.formatMinutes))
	local function push(p: Player, d: any)
		money:set(p, Boards.encodeEarned(d.earned or 0))
		play:set(p, Boards.minutes(d))
	end
	-- remember each player's values (cheap: the board writes the changed ones once a minute)
	local last: { [Player]: number } = {}
	Data.changed:Connect(function(player: Player, d: any)
		if os.clock() - (last[player] or 0) < 5 then
			return
		end
		last[player] = os.clock()
		push(player, d)
	end)
	-- playtime: add the time since the last tick to every loaded save
	local since: { [Player]: number } = {}
	local function tick(p: Player)
		local now = os.clock()
		local dt = now - (since[p] or now)
		since[p] = now
		if dt > 0 and Data.get(p) then
			Data.update(p, function(d)
				d.stats.playSeconds = (d.stats.playSeconds or 0) + dt
			end)
		end
	end
	Data.onLoaded(function(p)
		since[p] = os.clock()
	end)
	task.spawn(function()
		while true do
			task.wait(PLAY_TICK)
			for _, p in Players:GetPlayers() do
				tick(p)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		tick(p)
		local d = Data.get(p)
		if d then
			push(p, d)
		end
		last[p] = nil
		since[p] = nil
	end)
end

return Boards

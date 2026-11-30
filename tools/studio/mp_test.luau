-- Multiplayer playtest from the Studio MCP: one server + PLAYERS clients, scripted.
-- Verified 2026-11 on the workbench (built-in Studio MCP, no extra servers or plugins).
--
-- 1. Edit SERVER_TEST below: server-side checks that run once PLAYERS players have joined, and
--    return a table of results (it's passed to StudioTestService:EndTest).
-- 2. `execute_luau` (Edit) with this whole file. It adds a temporary Script, starts the test in
--    the background and returns "started". The client windows take 1-2 minutes to open.
-- 3. Poll with `execute_luau` (Edit): `return _G.PipelineMP` -> nil while running, then
--    { ok, result } and the temporary Script has been removed.
-- Each client is a separate Studio window. They sometimes appear in `list_roblox_studios`
-- (with no name) while the test runs; targeting one directly is untested.
local PLAYERS = 2
local TIMEOUT = 240 -- seconds the server waits for everyone to join
local SERVER_TEST = [[
	-- `players` = the joined players. Drive the game here (fire the same server functions a
	-- remote would, move characters, wait), then return what to check.
	local out = { players = #players }
	for _, p in players do
		out[p.Name] = { leaderstats = p:FindFirstChild("leaderstats") ~= nil }
	end
	return out
]]

local SSS = game:GetService("ServerScriptService")
local old = SSS:FindFirstChild("PipelineMPTest")
if old then
	old:Destroy()
end
local s = Instance.new("Script")
s.Name = "PipelineMPTest"
s.Source = ([[
local STS = game:GetService("StudioTestService")
local ok, args = pcall(function() return STS:GetTestArgs() end)
if not ok or type(args) ~= "table" or args.pipeline ~= "mp" then return end
local Players = game:GetService("Players")
local t0 = os.clock()
while #Players:GetPlayers() < args.players and os.clock() - t0 < args.timeout do task.wait(0.5) end
local players = Players:GetPlayers()
if #players < args.players then
	STS:EndTest({ error = ("only %%d of %%d players joined in %%d s"):format(#players, args.players, args.timeout) })
	return
end
local run, res = pcall(function(players)
%s
end, players)
STS:EndTest(if run then res else { error = tostring(res) })
]]):format(SERVER_TEST)
s.Parent = SSS

_G.PipelineMP = nil
task.spawn(function()
	local ok, res = pcall(function()
		return game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(PLAYERS, { pipeline = "mp", players = PLAYERS, timeout = TIMEOUT })
	end)
	local leftover = SSS:FindFirstChild("PipelineMPTest")
	if leftover then
		leftover:Destroy()
	end
	_G.PipelineMP = { ok = ok, result = res }
end)
return "started"

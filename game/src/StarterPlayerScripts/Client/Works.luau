--!strict
-- The factory, drawn on each client from the stage folders' attributes (DESIGN "The pipeline"):
-- squishies drop from the hopper onto the belt at the server's flow rate, pass the upgraders and
-- get slammed by the squeezer (squelch, goo, "+$"); auto throwers fling their net on the shared
-- schedule; wild squishies hop around each catch field and squeak now and then. Only terraces
-- near the camera are drawn.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Attr = require(ReplicatedStorage.Shared.Util.Attr)
local FM = require(ReplicatedStorage.Shared.Util.FactoryMath)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Net = require(ReplicatedStorage.Kit.Net)
local SquishyModel = require(script.Parent.SquishyModel)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)

local Map = Config.Map
local F = Config.Factory
local S = Config.Squishies
local UIC = Config.UI
local A = Config.Audio

local Works = {}

local DRAW_DIST = 170 -- camera to terrace centre
local MAX_VIS_FLOW = 4 -- squishies/s drawn per belt (faster flows pop bigger numbers)

type BeltItem = { model: Model, t0: number, n: number }
type Wild = { model: Model, pos: Vector3, target: Vector3, hopT: number, nextSqueak: number, gone: number? }
type StageView = {
	plot: number,
	stage: number,
	folder: Instance,
	belt: { BeltItem },
	lastSpawn: number, -- the last n spawned
	wild: { Wild },
	lastAuto: number,
	pressT: number, -- os.clock() of the last slam
	press: { BasePart }?,
	pressRest: { CFrame }?,
	pressModel: Instance?,
	popAcc: number,
	lastPop: number,
}

local views: { [string]: StageView } = {}
local holder = Instance.new("Folder")
holder.Name = "FactoryFx"
holder.Parent = workspace

local function now(): number
	return workspace:GetServerTimeNow()
end

local function stageColor(k: number): Color3
	return Color3.fromHex(F.Stages[k].color)
end

-- a deterministic subtype for belt squishy n (looks only; the server pays the real one)
local function visualSub(k: number, n: number, luck: number): string
	local r = Random.new(k * 100003 + n)
	local rarity = FM.rollRarity(luck, r:NextNumber())
	return S.Types[k].subs[rarity].id
end

local function terracePos(i: number, k: number, x: number, y: number, z: number): Vector3
	return Map.at(i, k, x, y, z)
end

local function beltPath(i: number, k: number): (Vector3, Vector3, Vector3, Vector3)
	local size = S.Types[k].size
	local y = Map.BeltTop + size * 0.36
	local chute = terracePos(i, k, Map.Hopper[1] + 3, Map.BeltTop + 2.5, Map.BeltZ)
	local a = terracePos(i, k, Map.BeltX[1] + 1, y, Map.BeltZ)
	local b = terracePos(i, k, Map.beltEnd(size), y, Map.BeltZ)
	local plate = terracePos(i, k, Map.Squeezer[1], 2.3 + size * 0.36, Map.Squeezer[2])
	return chute, a, b, plate
end

local function findPress(v: StageView)
	local tier = Attr.num(v.folder, "SqueezerTier", 1)
	local model = v.folder:FindFirstChild("sqz" .. tier)
	if model == v.pressModel and v.press then
		return
	end
	v.pressModel = model
	v.press, v.pressRest = nil, nil
	if model then
		local parts, rest = {}, {}
		for _, name in { "Press", "PressFace" } do
			local p = model:FindFirstChild(name) :: BasePart?
			if p then
				table.insert(parts, p)
				table.insert(rest, p.CFrame)
			end
		end
		v.press, v.pressRest = parts, rest
	end
end

local function slam(v: StageView, value: number)
	v.pressT = os.clock()
	local i, k = v.plot, v.stage
	local _, _, _, plate = beltPath(i, k)
	Sound.at("squelch", plate, 0.94 + math.random() * 0.12 + (1 - S.Types[k].pitch) * 0.3, A.SquelchRollOff, 0.55)
	Fx.burst("goo", plate + Vector3.new(0, 0.5, 0), Color3.fromHex(F.Stages[k].color), 8)
	-- pops: at most ~3 per second per squeezer, adding up what's in between
	v.popAcc += value
	if os.clock() - v.lastPop > 0.33 then
		v.lastPop = os.clock()
		local mine = v.plot == Players.LocalPlayer:GetAttribute("PlotIndex")
		Fx.pop(plate + Vector3.new(0, 6 + S.Types[k].size, 0), "+$" .. Format.abbrev(v.popAcc), stageColor(k), if mine then 1 else 0.7)
		v.popAcc = 0
	end
end

local function animatePress(v: StageView)
	if not v.press or not v.pressRest then
		return
	end
	local dt = os.clock() - v.pressT
	local size = S.Types[v.stage].size
	local depth = 3.2 + size * 0.5
	local off
	if dt < 0.08 then
		off = -depth * (dt / 0.08)
	elseif dt < 0.3 then
		off = -depth * (1 - (dt - 0.08) / 0.22)
	else
		off = 0
	end
	for j, p in v.press do
		p.CFrame = v.pressRest[j] * CFrame.new(0, 0, 0) + Vector3.new(0, off, 0)
	end
end

------------------------------------------------------------------ belt
local function updateBelt(v: StageView)
	local f = v.folder
	local flow = Attr.num(f, "Flow", 0)
	local t0 = Attr.num(f, "FlowT0", 0)
	local i, k = v.plot, v.stage
	local size = S.Types[k].size
	local tier = Attr.num(f, "BeltTier", 1)
	local speed = F.BeltSpeed[tier] * math.max(1, size / 2)
	local chute, a, b, plate = beltPath(i, k)
	local face = Map.terraceCFrame(i, k).LookVector -- squishies face the walkway
	local beltT = (b - a).Magnitude / speed
	local dropT, hopT = 0.35, 0.4
	local life = dropT + beltT + hopT
	local t = now()
	local vis = math.min(flow, MAX_VIS_FLOW)
	if vis > 0.01 then
		-- spawn every squishy due since the last one (never more than a belt-full)
		local n = math.floor((t - t0) * vis)
		local first = math.max(v.lastSpawn + 1, n - UIC.MaxBeltSquishies + 1)
		for j = first, n do
			local luck = FM.luck(Attr.num(f, "Level", 0))
			local m = SquishyModel.new(visualSub(k, j, luck))
			m.Parent = holder
			table.insert(v.belt, { model = m, t0 = t0 + j / vis, n = j })
		end
		v.lastSpawn = math.max(v.lastSpawn, n)
	end
	local value = Attr.num(f, "Value", 0) * math.max(1, flow / math.max(vis, 0.01))
	local keep = {}
	for _, it in v.belt do
		local age = t - it.t0
		local pos: Vector3
		local squash = 1
		if age < 0 then
			pos = chute
		elseif age < dropT then
			local u = age / dropT
			pos = chute:Lerp(a, u) + Vector3.new(0, 1.5 * 4 * u * (1 - u), 0)
		elseif age < dropT + beltT then
			pos = a:Lerp(b, (age - dropT) / beltT)
			squash = 1 + 0.06 * math.sin(age * 14)
		elseif age < life then
			local u = (age - dropT - beltT) / hopT
			pos = b:Lerp(plate, u) + Vector3.new(0, size * 1.2 * 4 * u * (1 - u), 0)
		else
			-- arrived: slam once, flatten, gone
			if not it.model:GetAttribute("Slammed") then
				it.model:SetAttribute("Slammed", true)
				slam(v, value)
			end
			if age > life + 0.18 then
				it.model:Destroy()
				continue
			end
			pos = plate
			squash = math.max(0.15, 1 - (age - life) / 0.18)
		end
		-- face along the belt; a wobble on the belt and a sink into the plate when squished
		local base = CFrame.lookAt(pos, pos + face)
		it.model:PivotTo(base * CFrame.new(0, -(1 - squash) * size * 0.35, 0))
		table.insert(keep, it)
	end
	v.belt = keep
end

------------------------------------------------------------------ wild squishies in the field
local function fieldPoint(i: number, k: number, r: Random): Vector3
	local fx = Map.Field
	return terracePos(i, k, r:NextNumber(fx.x0 + 3, fx.x1 - 3), 0, r:NextNumber(fx.z0 + 3, fx.z1 - 3))
end

local rand = Random.new()

local function updateWild(v: StageView, dt: number)
	local i, k = v.plot, v.stage
	local size = S.Types[k].size
	while #v.wild < UIC.SquishiesPerField do
		local p = fieldPoint(i, k, rand)
		local rarity = FM.rollRarity(1, rand:NextNumber())
		local m = SquishyModel.new(S.Types[k].subs[rarity].id)
		m.Parent = holder
		table.insert(v.wild, { model = m, pos = p, target = fieldPoint(i, k, rand), hopT = rand:NextNumber(0, 1), nextSqueak = os.clock() + rand:NextNumber(2, 8) })
	end
	local keep = {}
	for _, w in v.wild do
		if w.gone then
			if os.clock() > w.gone then
				w.model:Destroy()
				continue
			end
			table.insert(keep, w)
			continue
		end
		w.hopT += dt * 1.6
		local step = (w.target - w.pos)
		if step.Magnitude < 0.5 then
			w.target = fieldPoint(i, k, rand)
		else
			w.pos += step.Unit * math.min(step.Magnitude, dt * 3)
		end
		local hop = math.abs(math.sin(w.hopT * math.pi)) * size * 0.5
		local look = CFrame.lookAt(w.pos, Vector3.new(w.target.X, w.pos.Y, w.target.Z))
		w.model:PivotTo(look * CFrame.new(0, size * 0.36 + hop, 0))
		if os.clock() > w.nextSqueak then
			w.nextSqueak = os.clock() + A.SqueakGap + rand:NextNumber(0, 6)
			Sound.at("squeak", w.pos, S.Types[k].pitch * (0.95 + rand:NextNumber() * 0.1), A.SqueakRollOff, 0.35)
		end
		table.insert(keep, w)
	end
	v.wild = keep
end

-- a net landed at `at`: the closest wild squishies hop into it and vanish
function Works.netLanded(i: number, k: number, at: Vector3, count: number)
	local v = views[i .. ":" .. k]
	if not v then
		return
	end
	table.sort(v.wild, function(a, b)
		return (a.pos - at).Magnitude < (b.pos - at).Magnitude
	end)
	for j = 1, math.min(count, #v.wild) do
		local w = v.wild[j]
		if not w.gone then
			w.gone = os.clock() + 0.35
			w.target = at
			w.pos = w.pos:Lerp(at, 0.7)
		end
	end
end

------------------------------------------------------------------ throws (auto + manual)
function Works.throw(i: number, k: number, aimX: number, aimZ: number, tier: number, count: number, mine: boolean)
	local f = views[i .. ":" .. k]
	local launch = terracePos(i, k, Map.ThrowPoint[1] - 1.5, 6 * math.min(F.Stages[k].scale, 1.6), Map.ThrowPoint[2])
	local land = terracePos(i, k, aimX, 0.4, aimZ)
	local color = if tier >= 3 then Color3.fromHex("#FF4FA3") elseif tier == 2 then Color3.fromHex("#FFD23F") else Color3.fromHex("#7CF25A")
	task.spawn(function()
		local height = ({ 10, 14, 18 })[math.clamp(tier, 1, 3)] * math.min(F.Stages[k].scale, 1.6)
		local net = Fx.net(launch, land, Config.Game.ThrowFlight, color, height, 3 + S.Types[k].size)
		Sound.at("slam", land, 1, { 10, 80 }, if mine then 0.7 else 0.35)
		Fx.burst("dust", land, Color3.fromHex("#F2D3A0"), if mine then 10 else 4)
		Works.netLanded(i, k, land, count)
		task.wait(0.35)
		-- zip home to the hopper
		local hop = terracePos(i, k, Map.Hopper[1], 8 + S.Types[k].size, Map.Hopper[2])
		local t0 = os.clock()
		local ring = net:FindFirstChild("Ring") :: BasePart?
		local dome = net:FindFirstChild("Dome") :: BasePart?
		while ring and dome do
			local u = math.min(1, (os.clock() - t0) / 0.6)
			local p = land:Lerp(hop, u) + Vector3.new(0, 6 * u * (1 - u), 0)
			ring.CFrame = CFrame.new(p) * CFrame.Angles(0, 0, math.rad(90))
			dome.CFrame = CFrame.new(p)
			if u >= 1 then
				break
			end
			task.wait()
		end
		net:Destroy()
	end)
end

local function updateAuto(v: StageView)
	local f = v.folder
	if not f:GetAttribute("Auto") then
		return
	end
	local period = Attr.num(f, "AutoPeriod", 0)
	local t0 = Attr.num(f, "AutoT0", 0)
	if period <= 0 or t0 <= 0 then
		return
	end
	local n = math.floor((now() - t0) / period)
	if n > v.lastAuto then
		local first = v.lastAuto < 0
		v.lastAuto = n
		local full = Attr.num(f, "Stored", 0) >= Attr.num(f, "Cap", 1)
		if not first and not full then
			local r = Random.new(v.plot * 7919 + v.stage * 104729 + n)
			local fx = Map.Field
			Works.throw(v.plot, v.stage, r:NextNumber(fx.x0 + 4, fx.x1 - 4), r:NextNumber(fx.z0 + 4, fx.z1 - 4), 1, Attr.num(f, "Catch", 2), false)
		end
	end
end

------------------------------------------------------------------ hopper sign
local function updateHopper(v: StageView)
	local f = v.folder
	for _, child in f:GetChildren() do
		if string.sub(child.Name, 1, 5) == "store" then
			local sign = child:FindFirstChild("CountSign")
			local sg = sign and sign:FindFirstChild("Count")
			local label = sg and sg:FindFirstChild("Text") :: TextLabel?
			if label then
				local n, cap = Attr.num(f, "Stored", 0), Attr.num(f, "Cap", 0)
				local text = if n >= cap and cap > 0 then "FULL" else n .. "/" .. cap
				if label.Text ~= text then
					label.Text = text
					label.TextColor3 = if n >= cap then Color3.fromHex("#FF5C7A") else Color3.new(1, 1, 1)
				end
			end
		end
	end
end

------------------------------------------------------------------ view management
local function dropView(key: string)
	local v = views[key]
	if not v then
		return
	end
	for _, it in v.belt do
		it.model:Destroy()
	end
	for _, w in v.wild do
		w.model:Destroy()
	end
	if v.press and v.pressRest then
		for j, p in v.press do
			p.CFrame = v.pressRest[j]
		end
	end
	views[key] = nil
end

local function refreshViews()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local plots = workspace:FindFirstChild("Plots")
	if not plots then
		return
	end
	local seen: { [string]: boolean } = {}
	for i = 1, Map.PlotCount do
		local plot = plots:FindFirstChild("Plot" .. i)
		local items = plot and plot:FindFirstChild("Items")
		if not items then
			continue
		end
		for k = 1, Map.TerraceCount do
			local f = items:FindFirstChild("Stage" .. k)
			if not f or not f:GetAttribute("Open") and not (k == 1) then
				continue
			end
			local centre = terracePos(i, k, 0, 0, Map.TerraceDepth / 2)
			if (centre - camPos).Magnitude > DRAW_DIST then
				continue
			end
			local key = i .. ":" .. k
			seen[key] = true
			if not views[key] then
				views[key] = {
					plot = i, stage = k, folder = f, belt = {}, lastSpawn = math.huge, wild = {}, lastAuto = -1,
					pressT = 0, press = nil, pressRest = nil, pressModel = nil, popAcc = 0, lastPop = 0,
				}
				-- start the belt from now (don't replay a belt-full of slams)
				local flow = math.min(Attr.num(f, "Flow", 0), MAX_VIS_FLOW)
				views[key].lastSpawn = math.floor((now() - Attr.num(f, "FlowT0", 0)) * flow)
			elseif views[key].folder ~= f then
				dropView(key)
			end
		end
	end
	for key in views do
		if not seen[key] then
			dropView(key)
		end
	end
end

function Works.start()
	-- belts restart when the server changes the flow
	local lastFlow: { [string]: number } = {}
	Net.listen("Thrown", function(i: number, k: number, tier: number, x: number, z: number, n: number)
		local mine = i == Players.LocalPlayer:GetAttribute("PlotIndex")
		if not mine then
			Works.throw(i, k, x, z, tier, n, false)
		end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc > 0.5 then
			acc = 0
			refreshViews()
		end
		for key, v in views do
			if not v.folder.Parent then
				dropView(key)
				continue
			end
			local t0 = Attr.num(v.folder, "FlowT0", 0)
			if lastFlow[key] ~= t0 then
				-- a new flow segment: keep squishies on the belt, number new ones from now
				lastFlow[key] = t0
				local flow = math.min(Attr.num(v.folder, "Flow", 0), MAX_VIS_FLOW)
				v.lastSpawn = math.floor((now() - t0) * flow)
			end
			findPress(v)
			local ok, err = pcall(function()
				updateBelt(v)
				updateWild(v, dt)
				updateAuto(v)
				updateHopper(v)
				animatePress(v)
			end)
			if not ok then
				warn("[Works] " .. tostring(err))
				dropView(key)
			end
		end
	end)
end

return Works

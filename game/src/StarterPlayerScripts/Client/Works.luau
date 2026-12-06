--!strict
-- The factory, drawn on each client from the stage folders' attributes (DESIGN "The pipeline"):
-- squishies drop from the hopper onto the belt at the server's flow rate, follow the stage's own
-- route (Config/Map.Lines) through the upgraders (they glow as one passes) and wait on the plate
-- for the squeezer, which pounds in a proper cycle: wind up, strike, hold, return. Gears,
-- rollers, turntables and orbiting bits turn (faster while the line works) and the belt's
-- chevrons ride along. Auto throwers fling their net on the shared schedule; wild squishies hop
-- around each catch field and squeak now and then. Only terraces near the camera are drawn.
--
-- What moves is read from attributes the map build puts on parts (map/lib/Line.luau header).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local CHEV_ANG = math.rad(40)
local CHEV_SIN, CHEV_COS = math.sin(CHEV_ANG), math.cos(CHEV_ANG)

local Config = require(ReplicatedStorage.Shared.Config)
local Attr = require(ReplicatedStorage.Shared.Util.Attr)
local FM = require(ReplicatedStorage.Shared.Util.FactoryMath)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Theme = require(ReplicatedStorage.Shared.Theme)
local Net = require(ReplicatedStorage.Kit.Net)
local SquishyModel = require(script.Parent.SquishyModel)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)

local Map = Config.Map
local F = Config.Factory
local S = Config.Squishies
local UIC = Config.UI
local A = Config.Audio

-- squishies on the belts and in the catch field show bigger than their stage size, so they
-- read at plot scale (the belts are wide enough: Map.beltWidth)
local VIS_SCALE = 1.35
-- how big a stage's squishies are drawn. Past size 4 they grow slower than their real size: at stage 8
-- they were wider than the gaps between them and buried the belt (critic round 49: "unreadable")
local function drawSize(k: number): number
	local real = S.Types[k].size
	return (if real > 4 then 4 + (real - 4) * 0.4 else real) * VIS_SCALE
end

local Works = {}

local DRAW_DIST = 170 -- camera to terrace centre
local MAX_VIS_FLOW = 4 -- squishies/s drawn per belt (faster flows pop bigger numbers)
local DROP_T, HOP_T = 0.35, 0.4

type BeltItem = { model: Model, t0: number, n: number, onPlate: number?, passed: number, punch: number? }
type Wild = { model: Model, pos: Vector3, target: Vector3, hopT: number, nextSqueak: number, gone: number?, boost: number? }
type Anim = { part: BasePart, rest: CFrame, move: boolean, spin: number, orbit: number, jaw: number }
type StageView = {
	plot: number,
	stage: number,
	folder: Instance,
	belt: { BeltItem },
	lastSpawn: number, -- the last n spawned
	wild: { Wild },
	lastAuto: number,
	-- the squeezer's cycle: os.clock() it started (0 = idle), whether it has struck yet
	cycleT: number,
	struck: boolean,
	sqz: Instance?,
	sqzTop: number?, -- world Y of the squeezer's top at rest (pops float above it)
	anim: { Anim },
	spinT: number, -- accumulated turning time (runs faster while the line works)
	sig: number, -- what's built, so a purchase re-collects the moving parts
	chev: { { part: BasePart, s: number, side: number } },
	glows: { [number]: BasePart },
	popAcc: number,
	lastPop: number,
	upgPop: { [number]: number }, -- os.clock() of each upgrader's last "x" pop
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

-- a point d studs along stage k's route, `extra` over the belt's top
local function routeAt(i: number, k: number, d: number, extra: number): Vector3
	local x, lift, z = Map.lineAt(k, d)
	return terracePos(i, k, x, Map.BeltTop + lift + extra, z)
end

local function chutePos(i: number, k: number): Vector3
	return terracePos(i, k, Map.Hopper[1] + 3, Map.BeltTop + 2.5, Map.BeltZ)
end

local function platePos(i: number, k: number): Vector3
	local l = Map.line(k)
	return terracePos(i, k, l.squeezer[1], 2.3 + S.Types[k].size * 0.36, l.squeezer[2])
end

------------------------------------------------------------------ what moves
local function collectAnim(v: StageView)
	for _, a in v.anim do
		a.part.CFrame = a.rest
	end
	local f = v.folder
	local model = f:FindFirstChild("sqz" .. Attr.num(f, "SqueezerTier", 1))
	v.sqz = model
	v.sqzTop = nil
	if model then
		-- (a folder of parts and meshes, not a Model: take the highest part top)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 then
				local y = d.Position.Y + d.Size.Y / 2
				if not v.sqzTop or y > v.sqzTop then
					v.sqzTop = y
				end
			end
		end
	end
	v.anim = {}
	v.cycleT = 0
	for _, child in f:GetChildren() do
		local isSqz = string.sub(child.Name, 1, 3) == "sqz"
		if isSqz and child ~= model then
			continue -- (older tiers are hidden)
		end
		for _, d in child:GetDescendants() do
			if d:IsA("BasePart") then
				local spin = d:GetAttribute("Spin")
				local orbit = d:GetAttribute("Orbit")
				local move: boolean = child == model and d:GetAttribute("Move") == true
				if move or typeof(spin) == "number" or typeof(orbit) == "number" then
					local entry: Anim = {
						part = d,
						rest = d.CFrame,
						move = move,
						spin = if typeof(spin) == "number" then spin else 0,
						orbit = if typeof(orbit) == "number" then orbit else 0,
						jaw = (d:GetAttribute("JawDir") :: number?) or 0,
					}
					table.insert(v.anim, entry)
				end
			end
		end
	end
	v.chev, v.glows = {}, {}
	local belt = f:FindFirstChild("belt" .. Attr.num(f, "BeltTier", 1))
	if belt then
		for _, d in belt:GetChildren() do
			if d:IsA("BasePart") and d.Name == "Chevron" then
				table.insert(v.chev, { part = d, s = (d:GetAttribute("S") :: number?) or 0, side = (d:GetAttribute("Side") :: number?) or 0 })
			end
		end
	end
	for t = 1, 3 do
		local up = f:FindFirstChild("upg" .. t)
		local g = up and up:FindFirstChild("PassGlow")
		if g and g:IsA("BasePart") then
			v.glows[t] = g
		end
	end
end

------------------------------------------------------------------ the squeezer's cycle
-- Wind up (lift a little, easing out), strike (fast, easing in), hold (a small bounce), return
-- (easing out). Squishies that reach the plate wait there wobbling; the strike squishes every
-- one waiting, so a busy line pounds steadily instead of twitching.
local function cycleLen(v: StageView): number
	local c = v.sqz and v.sqz:GetAttribute("Cycle")
	return if typeof(c) == "number" then c else 0.7
end

local WIND, HIT, HOLD = 0.32, 0.12, 0.12 -- shares of the cycle
-- the wind-up raises the head this share of its travel above rest (critic R85: at 0.14 the stroke
-- was "a slight difference in the plate's position", not a hard strike)
local LIFT = 0.4

local function strikeAmount(t: number, cyc: number): number
	local w, h, d = cyc * WIND, cyc * HIT, cyc * HOLD
	if t < w then
		local u = t / w
		return -LIFT * (1 - (1 - u) * (1 - u))
	elseif t < w + h then
		local u = (t - w) / h
		return -LIFT + (1 + LIFT) * u * u
	elseif t < w + h + d then
		local u = (t - w - h) / d
		return 1 - 0.1 * math.sin(u * math.pi * 2)
	end
	local u = math.min(1, (t - w - h - d) / (cyc - w - h - d))
	return 1 - (1 - (1 - u) * (1 - u))
end

local lastPunch = 0
local function slam(v: StageView, value: number)
	local i, k = v.plot, v.stage
	local plate = platePos(i, k)
	Sound.at("squelch", plate, 0.94 + math.random() * 0.12 + (1 - S.Types[k].pitch) * 0.3, A.SquelchRollOff, 0.55)
	local own = v.plot == Players.LocalPlayer:GetAttribute("PlotIndex")
	Fx.burst("goo", plate + Vector3.new(0, 0.5, 0), stageColor(k), if own then 16 else 8)
	if own then
		-- a goo splat squirts out from under the press and fades
		local sz = S.Types[k].size
		-- on the pale press platter the squishy sits on: the stage-colour base under it is the same
		-- colour as the goo, so a splat down there vanished
		local floor = plate - Vector3.new(0, sz * 0.36 - 0.12, 0)
		local splat = Instance.new("Part")
		splat.Name = "Splat"
		splat.Shape = Enum.PartType.Cylinder
		splat.Anchored, splat.CanCollide, splat.CanQuery, splat.CanTouch, splat.CastShadow = true, false, false, false, false
		splat.Material = Enum.Material.SmoothPlastic
		splat.Color = stageColor(k)
		splat.Size = Vector3.new(0.12, sz * 0.8, sz * 0.8)
		splat.CFrame = CFrame.new(floor) * CFrame.Angles(0, 0, math.rad(90))
		splat.Parent = workspace
		local w = sz * 2.6 + 3.5
		-- (one tween per property at a time: a second Size tween, even a delayed one, cancels the
		-- first the moment it's played)
		local grow = TweenService:Create(splat, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.new(0.12, w, w) })
		grow.Completed:Once(function()
			TweenService:Create(splat, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.12, w * 1.15, w * 1.15) }):Play()
		end)
		grow:Play()
		TweenService:Create(splat, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.35), { Transparency = 1 }):Play()
		Debris:AddItem(splat, 0.9)
		-- a white-gold flash on the plate at the hit (critic, round 77: "the slam doesn't read";
		-- a bright beat the eye catches even from across the yard)
		-- flat and wider than the press head, so it squirts out from under it at the hit
		local hb = Map.squeezerBase(sz, Attr.num(v.folder, "SqueezerTier", 1))
		local flash = Instance.new("Part")
		flash.Name = "SlamFlash"
		flash.Shape = Enum.PartType.Cylinder
		flash.Anchored, flash.CanCollide, flash.CanQuery, flash.CanTouch, flash.CastShadow = true, false, false, false, false
		flash.Material = Enum.Material.Neon
		flash.Color = Color3.fromHex("#FFF4C2")
		flash.Transparency = 0.1
		flash.Size = Vector3.new(0.6, hb * 0.9, hb * 0.9)
		flash.CFrame = CFrame.new(floor + Vector3.new(0, 0.35, 0)) * CFrame.Angles(0, 0, math.rad(90))
		flash.Parent = workspace
		local fw = hb * 1.9 + 2
		TweenService:Create(flash, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.2, fw, fw), Transparency = 1 }):Play()
		Debris:AddItem(flash, 0.35)
	end
	Fx.burst("steam", plate + Vector3.new(0, 1, 0), Color3.new(1, 1, 1), 3)
	-- the stage's own signature puff: sparkles in its colour
	Fx.burst("sparkle", plate + Vector3.new(0, 2 + S.Types[k].size * 0.5, 0), stageColor(k), 6)
	-- pops: at most ~1 per second per squeezer, adding up what's in between
	v.popAcc += value
	if os.clock() - v.lastPop > 0.9 then -- merged: one bigger number, not a stream (UI critic)
		v.lastPop = os.clock()
		local mine = v.plot == Players.LocalPlayer:GetAttribute("PlotIndex")
		-- over the machine's top, not under its head (where the press hides it)
		local base = Map.squeezerBase(S.Types[k].size, Attr.num(v.folder, "SqueezerTier", 1))
		local topY = v.sqzTop or (plate.Y + base * 1.05)
		local top = Vector3.new(plate.X, topY + 1, plate.Z)
		-- every money number is the cash total's green (critic: one style for all money pops).
		-- Your own: beside the press on the camera's side at mid height, where the yard view
		-- sees it (critics: the one over the press top was out of frame, "the +$ is small and low")
		local popAt = top
		if mine then
			local cam = workspace.CurrentCamera
			local toCam = cam.CFrame.Position - plate
			local flat = Vector3.new(toCam.X, 0, toCam.Z)
			local side = if flat.Magnitude > 0.1 then flat.Unit else Vector3.zero
			popAt = plate + side * (base * 0.9 + 4) + Vector3.new(0, base * 0.6 + 2, 0) -- out past the chimneys and tank (they cut through it)
		end
		Fx.pop(popAt, "+$" .. Format.abbrev(if v.popAcc >= 10 then math.floor(v.popAcc + 0.5) else v.popAcc), Theme.Palette.money, if mine then 3.2 else 0.7) -- whole dollars from $10 ("+$63.8" read as clutter)
		v.popAcc = 0
		if mine then
			-- the money moment (critic: "the squish payoff is invisible"): a goo splat ring round
			-- the machine's foot and a fountain of gold coins off its top
			local floor = plate - Vector3.new(0, 2.3 + S.Types[k].size * 0.36 - 0.55, 0)
			Fx.shockwave(floor, stageColor(k), base * 0.8 + 3)
			Fx.burst("coins", top - Vector3.new(0, 2, 0), Color3.fromHex("#FFD23F"), 22)
			Fx.burst("goo", plate + Vector3.new(0, 1, 0), stageColor(k), 26)
			-- from the plate (the press top is often above the top of the screen)
			Fx.coinsToHud(plate + Vector3.new(0, 2, 0), 8)
			-- a screen punch when you're watching your own press (critic, round 76: "no screen
			-- punch at the squeeze"): a quick FOV kick, at most every 2.5 s, never over a throw
			local cam = workspace.CurrentCamera
			local me = Players.LocalPlayer
			if (cam.CFrame.Position - plate).Magnitude < 50 and os.clock() - lastPunch > 2.5
				and not me:GetAttribute("Throwing") and not me:GetAttribute("Charging") and cam.CameraType == Enum.CameraType.Custom then
				lastPunch = os.clock()
				local fov0 = cam.FieldOfView
				local kick = TweenService:Create(cam, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = fov0 + 3 })
				kick.Completed:Once(function()
					TweenService:Create(cam, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = fov0 }):Play()
				end)
				kick:Play()
			end
		end
	end
end

local function animateMachines(v: StageView, dt: number)
	local m = v.sqz
	local busy = Attr.num(v.folder, "Flow", 0) > 0
	v.spinT += dt * (if busy then 1 else 0.2)
	local amt = 0
	if v.cycleT > 0 then
		amt = strikeAmount(os.clock() - v.cycleT, cycleLen(v))
	end
	local motion = m and m:GetAttribute("Motion")
	local travel = (m and m:GetAttribute("Travel") :: number?) or 0
	local swing = math.rad((m and m:GetAttribute("SwingAngle") :: number?) or 0)
	local pivot = m and m:FindFirstChild("Pivot") :: BasePart?
	local rootPart = m and (m :: Model).PrimaryPart
	local rootCF = if rootPart then rootPart.CFrame else CFrame.new()
	for _, a in v.anim do
		local cf = a.rest
		if a.move then
			if motion == "press" then
				cf = rootCF * CFrame.new(0, -travel * amt, 0) * rootCF:Inverse() * cf
			elseif motion == "swing" and pivot then
				local p = pivot.CFrame
				cf = p * CFrame.Angles(0, 0, swing * amt) * p:Inverse() * cf
			elseif motion == "jaw" then
				cf = rootCF * CFrame.new(0, 0, a.jaw * travel * amt) * rootCF:Inverse() * cf
			end
		end
		if a.orbit ~= 0 then
			cf = rootCF * CFrame.Angles(0, a.orbit * v.spinT, 0) * rootCF:Inverse() * cf
		end
		if a.spin ~= 0 then
			cf = cf * CFrame.Angles(a.spin * v.spinT, 0, 0)
		end
		a.part.CFrame = cf
	end
end

------------------------------------------------------------------ belt
-- squishies a second drawn on a belt. Everything that numbers them must use this same rate, or a
-- belt you come back to waits for the count to catch up.
local function visFlow(k: number, f: Instance): number
	local flow = Attr.num(f, "Flow", 0)
	if flow <= 0.01 then
		return 0
	end
	local speed = F.BeltSpeed[Attr.num(f, "BeltTier", 1)] * math.max(1, S.Types[k].size / 2)
	-- a working belt always looks busy: at least ~12 squishies riding it at once (each then
	-- carries its share of the value, so the money is the same)...
	local busy = 12 * speed / Map.line(k).beltEnd
	-- ...but never closer than 1.3 widths, so the belt shows between them
	return math.min(math.max(flow, busy), math.max(MAX_VIS_FLOW, busy), speed / (drawSize(k) * 1.3))
end

local function updateBelt(v: StageView)
	local f = v.folder
	local flow = Attr.num(f, "Flow", 0)
	local t0 = Attr.num(f, "FlowT0", 0)
	local i, k = v.plot, v.stage
	local size = drawSize(k)
	local tier = Attr.num(f, "BeltTier", 1)
	local speed = F.BeltSpeed[tier] * math.max(1, S.Types[k].size / 2)
	local line = Map.line(k)
	local chute = chutePos(i, k)
	local plate = platePos(i, k)
	local lift = size * 0.36
	local start = routeAt(i, k, 0, lift)
	local stop = routeAt(i, k, line.beltEnd, lift)
	local beltT = line.beltEnd / speed
	local t = now()
	local vis = visFlow(k, f)
	if vis > 0.01 then
		-- spawn every squishy due since the last one (never more than a belt-full)
		local n = math.floor((t - t0) * vis)
		local first = math.max(v.lastSpawn + 1, n - UIC.MaxBeltSquishies + 1)
		for j = first, n do
			local luck = FM.luck(Attr.num(f, "Level", 0))
			local m = SquishyModel.new(visualSub(k, j, luck), size)
			m.Parent = holder
			table.insert(v.belt, { model = m, t0 = t0 + j / vis, n = j, passed = 0 })
		end
		v.lastSpawn = math.max(v.lastSpawn, n)
	end
	local value = Attr.num(f, "Value", 0) * math.max(1, flow / math.max(vis, 0.01))

	-- the chevrons ride the belt while it runs
	if #v.chev > 0 then
		local runLen = math.max(line.beltEnd - 2, 1)
		local shift = if flow > 0 then (os.clock() * speed) % runLen else 0
		local rot = Map.terraceCFrame(i, k).Rotation
		for _, c in v.chev do
			local d = 1 + (c.s - 1 + shift) % runLen
			local x, l, z, yaw = Map.lineAt(k, d)
			local cf = CFrame.new(terracePos(i, k, x, Map.BeltTop + l + 0.04, z)) * rot * CFrame.Angles(0, -yaw, 0)
			if c.side ~= 0 then
				-- one arm of a V pointing down the belt
				local a = c.part.Size.Z
				cf = cf * CFrame.new(-a / 2 * CHEV_SIN, 0, c.side * a / 2 * CHEV_COS) * CFrame.Angles(0, -c.side * CHEV_ANG, 0)
			end
			c.part.CFrame = cf
		end
	end

	-- does the press strike this frame?
	local cyc = cycleLen(v)
	local strikeNow = false
	if v.cycleT > 0 then
		local ct = os.clock() - v.cycleT
		if not v.struck and ct >= cyc * (WIND + HIT) then
			v.struck = true
			strikeNow = true
		end
		if ct >= cyc then
			v.cycleT = 0
		end
	end

	local due = false -- a squishy is on the plate or about to land: wind up
	local keep = {}
	local waiting = 0 -- squishies already sitting on the plate this frame: the next sits beside them
	local own = v.plot == Players.LocalPlayer:GetAttribute("PlotIndex")
	for _, it in v.belt do
		local age = t - it.t0
		local pos: Vector3
		local heading: Vector3? = nil
		local squash = 1
		if age < 0 then
			pos = chute
		elseif age < DROP_T then
			local u = age / DROP_T
			pos = chute:Lerp(start, u) + Vector3.new(0, 1.5 * 4 * u * (1 - u), 0)
		elseif age < DROP_T + beltT then
			local d = (age - DROP_T) * speed
			pos = routeAt(i, k, d, lift)
			heading = routeAt(i, k, d + 0.6, lift) - pos
			squash = 1 + 0.05 * math.sin(age * 14)
			-- under an upgrader: it flashes and sparkles
			for u2 = it.passed + 1, 3 do
				local ud = Map.Lines[k].upg[u2]
				if d < ud then
					break
				end
				it.passed = u2
				it.punch = os.clock() -- it swells as the upgrader hits it, and stays bigger
				local g = v.glows[u2]
				if g then
					g.Transparency = 0.25
					task.delay(0.15, function()
						g.Transparency = 1
					end)
					Fx.burst("sparkle", pos + Vector3.new(0, size * 0.4, 0), Color3.fromHex("#FFD23F"), 5)
					-- what it does, shown as it happens (not a permanent badge: Rayyan's call)
					if own and os.clock() - (v.upgPop[u2] or 0) > 2.5 then
						v.upgPop[u2] = os.clock()
						Fx.pop(pos + Vector3.new(0, size + 3, 0), "x" .. tostring(F.UpgraderMult[u2]), Theme.Palette.white, 1.1) -- white: green is for money only
					end
				end
			end
		elseif age < DROP_T + beltT + HOP_T then
			local u = (age - DROP_T - beltT) / HOP_T
			pos = stop:Lerp(plate, u) + Vector3.new(0, size * 1.2 * 4 * u * (1 - u), 0)
			heading = plate - stop
			if u > 0.15 then
				due = true
			end
		else
			waiting += 1
			pos = plate
			if waiting > 1 then
				-- spread round the plate so a queue never stacks into one blob
				local a = waiting * 2.4
				pos = plate + Vector3.new(math.cos(a), 0, math.sin(a)) * size * 0.45
			end
			heading = plate - stop
			if not it.onPlate then
				due = true
				if strikeNow then
					it.onPlate = os.clock()
				else
					squash = 1 + 0.08 * math.sin(os.clock() * 16) -- wobbling under the press
				end
			end
			if it.onPlate then
				-- flattened in 0.14 s, then held as a pancake a moment so the squish reads (critic:
				-- "no visible squeeze payoff"; it used to vanish the instant it went flat)
				local sq = (os.clock() - it.onPlate) / 0.14
				if sq > 3.2 then
					it.model:Destroy()
					continue
				end
				squash = math.max(0.12, 1 - sq)
			end
		end
		local flat = if heading then Vector3.new(heading.X, 0, heading.Z) else Vector3.zero
		local look = if flat.Magnitude > 0.01 then CFrame.lookAt(pos, pos + flat) else CFrame.new(pos)
		-- each upgrader passed leaves it ~8% bigger, with a quick swell as it's hit (critic's 10-list
		-- #5: squishies went through upgraders without visibly changing)
		local grow = 1 + 0.08 * (it.passed or 0)
		local pt = if it.punch then os.clock() - it.punch else 1
		if pt < 0.25 then
			grow += 0.22 * math.sin(pt / 0.25 * math.pi)
		end
		SquishyModel.place(it.model, look, squash, size, grow)
		table.insert(keep, it)
	end
	v.belt = keep
	if strikeNow then
		slam(v, value)
	end
	if v.cycleT == 0 and due then
		v.cycleT = os.clock()
		v.struck = false
	end
end

------------------------------------------------------------------ wild squishies in the field
local function fieldPoint(i: number, k: number, r: Random): Vector3
	local fx = Map.Field
	return terracePos(i, k, r:NextNumber(fx.x0 + Map.AimMargin, fx.x1 - Map.AimMargin), 0, r:NextNumber(fx.z0 + Map.AimMargin, fx.z1 - Map.AimMargin))
end

local rand = Random.new()

local function updateWild(v: StageView, dt: number)
	local i, k = v.plot, v.stage
	local size = drawSize(k)
	while #v.wild < UIC.SquishiesPerField do
		local p = fieldPoint(i, k, rand)
		local rarity = FM.rollRarity(1, rand:NextNumber())
		local m = SquishyModel.new(S.Types[k].subs[rarity].id, size)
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
		-- a hop: up and down, squashed on landing, stretched in the air
		local ph = w.hopT % 1
		local hop = math.sin(ph * math.pi) * size * 0.5
		-- knocked up by a net landing nearby, falling back down
		local boost = w.boost or 0
		if boost > 0 then
			hop += boost
			w.boost = math.max(0, boost - dt * 9)
		end
		local squash = if ph < 0.12 then 1 - 0.25 * (1 - ph / 0.12) elseif ph > 0.88 then 1 - 0.25 * ((ph - 0.88) / 0.12) else 1 + 0.08 * math.sin(ph * math.pi)
		local look = CFrame.lookAt(w.pos, Vector3.new(w.target.X, w.pos.Y, w.target.Z))
		SquishyModel.place(w.model, look * CFrame.new(0, size * 0.36 + hop, 0), squash, size)
		if os.clock() > w.nextSqueak then
			w.nextSqueak = os.clock() + A.SqueakGap + rand:NextNumber(0, 6)
			Sound.at("squeak", w.pos, S.Types[k].pitch * (0.95 + rand:NextNumber() * 0.1), A.SqueakRollOff, 0.35)
		end
		table.insert(keep, w)
	end
	v.wild = keep
end

-- a net landed at `at`: the closest wild squishies hop into it. Up to `keep` of them are handed
-- back (taken out of the bowl) so the caller can show them riding in the net; the rest vanish.
function Works.netLanded(i: number, k: number, at: Vector3, count: number, keep: number?): { Wild }
	local v = views[i .. ":" .. k]
	if not v then
		return {}
	end
	table.sort(v.wild, function(a, b)
		return (a.pos - at).Magnitude < (b.pos - at).Magnitude
	end)
	local taken: { Wild } = {}
	for j = 1, math.min(count, #v.wild) do
		local w = v.wild[j]
		if not w.gone then
			if #taken < (keep or 0) then
				table.insert(taken, w)
			else
				w.gone = os.clock() + 0.35
				w.target = at
				w.pos = w.pos:Lerp(at, 0.7)
			end
		end
	end
	if #taken > 0 then
		local rest = {}
		for _, w in v.wild do
			if not table.find(taken, w) then
				table.insert(rest, w)
			end
		end
		v.wild = rest
	end
	-- the rest of the bowl jumps with the impact
	for j = count + 1, #v.wild do
		local w = v.wild[j]
		local d = (w.pos - at).Magnitude
		if not w.gone and d < 22 then
			w.boost = 14 * (1 - d / 22) + 4 -- a real jump (critic: the squishies barely reacted)
		end
	end
	return taken
end

-- the bowl bounces like jelly when your net lands (10-list #2, "rim ripple"): a quick uniform
-- swell and a damped spring back, then exactly its old scale
local bouncing: { [Model]: boolean } = {}
local function bowlBounce(i: number, k: number, at: Vector3, tier: number)
	local plots = workspace:FindFirstChild("Plots")
	local plot = plots and plots:FindFirstChild("Plot" .. i)
	local land = plot and plot:FindFirstChild("Land")
	local yard = land and land:FindFirstChild("Terrace" .. k)
	local bowl = yard and yard:FindFirstChild("catch_mat")
	if not bowl or not bowl:IsA("Model") or bouncing[bowl] then
		return
	end
	local m: Model = bowl
	bouncing[m] = true
	local base = m:GetScale()
	local amp = 0.035 + 0.015 * math.clamp(tier, 1, 3)
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > 0.7 or not m.Parent then
			conn:Disconnect()
			if m.Parent then
				m:ScaleTo(base)
			end
			bouncing[m] = nil
			return
		end
		m:ScaleTo(base * (1 + amp * math.exp(-t * 6) * math.sin(t * 26)))
	end)
end

------------------------------------------------------------------ throws (auto + manual)
local throwToken = 0
-- the slingshot snaps: a quick pull back away from the bowl, then a springy release past rest
-- (critics: the frame never moved, so the throw had no physical snap)
local recoiling: { [Model]: boolean } = {}
local function recoil(i: number, k: number, toward: Vector3, tier: number)
	local plots = workspace:FindFirstChild("Plots")
	local plot = plots and plots:FindFirstChild("Plot" .. i)
	local items = plot and plot:FindFirstChild("Items")
	local stage = items and items:FindFirstChild("Stage" .. k)
	local model = stage and stage:FindFirstChild("thrower")
	if not model or not model:IsA("Model") or recoiling[model] then
		return
	end
	recoiling[model] = true
	local rest = model:GetPivot()
	local flat = Vector3.new(toward.X - rest.Position.X, 0, toward.Z - rest.Position.Z)
	if flat.Magnitude < 0.01 then
		recoiling[model] = nil
		return
	end
	local axis = flat.Unit:Cross(Vector3.yAxis)
	local amp = math.rad(8 + 4 * math.clamp(tier, 1, 3))
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		-- back fast (0.08 s), then a damped spring through rest
		local a = if t < 0.08 then -amp * (t / 0.08) else -amp * math.exp(-(t - 0.08) * 7) * math.cos((t - 0.08) * 22)
		if t > 0.8 or not model.Parent then
			conn:Disconnect()
			if model.Parent then
				model:PivotTo(rest)
			end
			recoiling[model] = nil
			return
		end
		model:PivotTo(CFrame.new(rest.Position) * CFrame.fromAxisAngle(axis, -a) * rest.Rotation)
	end)
end

function Works.throw(i: number, k: number, aimX: number, aimZ: number, tier: number, count: number, mine: boolean)
	local launch = terracePos(i, k, Map.ThrowPoint[1] - 1.5, 8.5 * math.min(F.Stages[k].scale, 1.6), Map.ThrowPoint[2])
	local land = terracePos(i, k, aimX, 0.4, aimZ)
	recoil(i, k, land, tier)
	local color = if tier >= 3 then Color3.fromHex("#FF4FA3") elseif tier == 2 then Color3.fromHex("#FFD23F") else Color3.fromHex("#7CF25A")
	task.spawn(function()
		local height = ({ 10, 14, 18 })[math.clamp(tier, 1, 3)] * math.min(F.Stages[k].scale, 1.6)
		if mine then
			-- the catch tally reads this to say "PERFECT! x5" in one line
			Players.LocalPlayer:SetAttribute("ThrowTier", math.clamp(tier, 1, 3))
			throwToken += 1
			local tok = throwToken
			Players.LocalPlayer:SetAttribute("Throwing", true)
			task.delay(Config.Game.ThrowFlight + 1.6, function()
				if tok == throwToken then
					Players.LocalPlayer:SetAttribute("Throwing", nil)
				end
			end)
			-- your own net: the camera leans to follow it and settles back after it lands (critic: from
			-- the player's view the net was a small thing far away)
			local cam = workspace.CurrentCamera
			local flight = Config.Game.ThrowFlight
			local t0 = os.clock()
			local name = "NetFollow" .. tostring(t0)
			RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 2, function()
				local el = os.clock() - t0
				local u = math.min(1, el / flight)
				-- it holds on the bowl for 0.6 s after the landing, then eases back (critic: the camera
				-- chased the net into empty hills and the impact was over before you saw it)
				local w = if el < flight then 0.6 * math.sin(u * math.pi * 0.5) elseif el < flight + 0.6 then 0.6 else 0.6 * math.max(0, 1 - (el - flight - 0.6) / 0.45)
				if el > flight + 1.05 or not cam then
					RunService:UnbindFromRenderStep(name)
					return
				end
				local p = (launch:Lerp(land, u) + Vector3.new(0, height * 4 * u * (1 - u), 0)):Lerp(land, 0.45)
				local cf = cam.CFrame
				cam.CFrame = cf:Lerp(CFrame.lookAt(cf.Position, p), w)
			end)
		end
		-- your own net is bigger than the auto throwers' (it's the hype moment)
		local netSize = (3 + S.Types[k].size) * (if mine then 1.2 else 1)
		local net = Fx.net(launch, land, Config.Game.ThrowFlight, color, height, netSize) -- (critic: a bigger one hid the bowl)
		Sound.at("slam", land, 1, { 10, 80 }, if mine then 0.7 else 0.35)
		Fx.burst("dust", land, Color3.fromHex("#F2D3A0"), if mine then 22 else 4)
		Fx.shockwave(land + Vector3.new(0, 0.6, 0), color, (if mine then 20 else 5) + (if mine then 7 else 5) * math.clamp(tier, 1, 3))
		if mine then
			-- a short camera shake sells the impact (critic: the landing had no weight)
			local amp = 0.4 + 0.25 * math.clamp(tier, 1, 3)
			local t0 = os.clock()
			local name = "LandShake" .. tostring(t0)
			RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 20, function()
				local t = os.clock() - t0
				if t > 0.22 then
					RunService:UnbindFromRenderStep(name)
					return
				end
				local a = amp * (1 - t / 0.22)
				local c = workspace.CurrentCamera
				c.CFrame = c.CFrame * CFrame.new(math.noise(t * 40, 1) * a, math.noise(t * 40, 2) * a, 0)
			end)
		end
		if mine and tier >= 2 then
			-- the camera punches in on the landing and eases back out
			local cam = workspace.CurrentCamera
			local base = cam.FieldOfView
			local inT = TweenService:Create(cam, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = base - 4 * tier })
			inT:Play()
			inT.Completed:Once(function()
				TweenService:Create(cam, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { FieldOfView = base }):Play()
			end)
		end
		if mine then
			-- the landing plays in beats, one thing at a time (critic: dust, goo, confetti, coins,
			-- sparkles and a screen flash all fired on the same frame and read as noise):
			-- the hit (ring, dust, shake) now, the candy splash a beat later, then the payout:
			-- coins fly to the cash box as the tally (Throw.onCaught) counts up
			local tc = math.clamp(tier, 1, 3)
			task.delay(0.14, function()
				Fx.burst("goo", land + Vector3.new(0, 1, 0), color, 10 + 6 * tc)
				Fx.burst("confetti", land + Vector3.new(0, 2, 0), nil, 8 * tc)
			end)
			task.delay(0.38, function()
				Fx.coinsToHud(land + Vector3.new(0, 2, 0), math.clamp(3 + count * 2, 5, 18), true)
				Fx.burst("sparkle", land + Vector3.new(0, 3, 0), color, 8 * tc)
			end)
			-- a strong throw kicks the camera a little (Humanoid.CameraOffset, so it never fights the camera)
			local hum = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
			if hum and tier >= 2 then
				task.spawn(function()
					local amp = if tier >= 3 then 0.9 else 0.45
					for j = 1, 8 do
						local f = amp * (1 - j / 8)
						hum.CameraOffset = Vector3.new((math.random() - 0.5) * 2 * f, (math.random() - 0.5) * 2 * f, 0)
						task.wait(0.03)
					end
					hum.CameraOffset = Vector3.zero
				end)
			end
		end
		if mine then
			bowlBounce(i, k, land, tier)
		end
		-- your own catch hops into the bag and rides home in it (10-list #2: "squishies visible
		-- inside the net"); an auto thrower's catch just vanishes, as before
		local caught = Works.netLanded(i, k, land, count, if mine then 6 else 0)
		-- heaped up and spilling over the rim, bigger than on the bowl (critic: "the squishies in
		-- the net are tiny")
		local bagSize = math.max(drawSize(k) * 1.15, netSize * 0.5)
		local spots: { Vector3 } = {}
		for j, w in caught do
			local a = j * 2.4
			local r = if j == 1 then 0 else netSize * 0.24
			spots[j] = Vector3.new(math.cos(a) * r, netSize * (0.3 + 0.12 * (j % 2)), math.sin(a) * r)
			w.target = w.pos
		end
		local function placeCaught(base: Vector3, u: number)
			for j, w in caught do
				local p = w.target:Lerp(base + spots[j], u) + Vector3.new(0, 5 * u * (1 - u), 0)
				local sz = drawSize(k) + (bagSize - drawSize(k)) * u
				SquishyModel.place(w.model, CFrame.new(p) * CFrame.Angles(0, j * 1.3, 0), 1, sz)
			end
		end
		local t1 = os.clock()
		while os.clock() - t1 < 0.3 do
			placeCaught(land, (os.clock() - t1) / 0.3)
			task.wait()
		end
		placeCaught(land, 1)
		task.wait(0.3)
		-- zip home to the hopper
		local hop = terracePos(i, k, Map.Hopper[1], 8 + S.Types[k].size, Map.Hopper[2])
		local t0 = os.clock()
		while net.PrimaryPart do
			local u = math.min(1, (os.clock() - t0) / 0.6)
			local p = land:Lerp(hop, u) + Vector3.new(0, 6 * u * (1 - u), 0)
			net:PivotTo(CFrame.new(p) * CFrame.Angles(0, 0, math.rad(-90))) -- bag up (Fx.net)
			for j, w in caught do
				SquishyModel.place(w.model, CFrame.new(p + spots[j]) * CFrame.Angles(0, j * 1.3, 0), 1, bagSize)
			end
			if u >= 1 then
				break
			end
			task.wait()
		end
		for _, w in caught do
			w.model:Destroy()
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
			Works.throw(v.plot, v.stage, r:NextNumber(fx.x0 + Map.AimMargin, fx.x1 - Map.AimMargin), r:NextNumber(fx.z0 + Map.AimMargin, fx.z1 - Map.AimMargin), 1, Attr.num(f, "Catch", 2), false)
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
					label.TextColor3 = if n >= cap then Color3.fromHex("#E8365D") else Color3.fromHex("#2B1B4A")
					-- a fill bar behind the number (critic: "0/300" was tiny with no feedback)
					local fill = (label.Parent :: Instance):FindFirstChild("Fill") :: Frame?
					if not fill then
						local nf = Instance.new("Frame")
						nf.Name = "Fill"
						nf.BorderSizePixel = 0
						nf.BackgroundColor3 = stageColor(v.stage)
						nf.BackgroundTransparency = 0.35
						nf.AnchorPoint = Vector2.new(0, 1)
						nf.Position = UDim2.fromScale(0, 1)
						nf.ZIndex = 0
						nf.Parent = label.Parent
						fill = nf
					end
					local u = if cap > 0 then math.clamp(n / cap, 0, 1) else 0
					TweenService:Create(fill :: Frame, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(u, 1) }):Play()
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
	for _, a in v.anim do
		a.part.CFrame = a.rest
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
			if views[key] and views[key].folder ~= f then
				dropView(key)
			end
			if not views[key] then
				views[key] = {
					plot = i, stage = k, folder = f, belt = {}, lastSpawn = math.huge, wild = {}, lastAuto = -1,
					cycleT = 0, struck = false, sqz = nil, anim = {}, spinT = 0, sig = -1,
					chev = {}, glows = {}, popAcc = 0, lastPop = 0, upgPop = {},
				}
				-- start the belt from now (don't replay a belt-full of slams)
				views[key].lastSpawn = math.floor((now() - Attr.num(f, "FlowT0", 0)) * visFlow(k, f))
			end
		end
	end
	for key in views do
		if not seen[key] then
			dropView(key)
		end
	end
end

-- what's built on a yard, as a number: a purchase changes it
local function signature(f: Instance): number
	local n = 0
	for _, c in f:GetChildren() do
		if c:GetAttribute("Assembling") then
			return -1 -- a machine is still dropping into place: wait
		end
		n += #c.Name
	end
	return #f:GetChildren() * 1000 + n + Attr.num(f, "SqueezerTier", 1) * 7 + Attr.num(f, "BeltTier", 1) * 3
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
				v.lastSpawn = math.floor((now() - t0) * visFlow(v.stage, v.folder))
			end
			local ok, err = pcall(function()
				local sig = signature(v.folder)
				if sig >= 0 and sig ~= v.sig then
					v.sig = sig
					collectAnim(v)
				end
				updateBelt(v)
				animateMachines(v, dt)
				updateWild(v, dt)
				updateAuto(v)
				updateHopper(v)
			end)
			if not ok then
				warn("[Works] " .. tostring(err))
				dropView(key)
			end
		end
	end)
end

return Works

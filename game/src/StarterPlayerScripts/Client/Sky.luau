--!strict
-- Life over the hill (critic: "the slopes between terraces are empty, no ambient movers"):
-- candy balloon bunches drift up from the hillside around your plot and float away, and two small
-- flocks of birds circle over the terraces. Client only (the server and the part budget never see
-- them), a fixed handful, and they're recycled rather than created over and over.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Map = (require(ReplicatedStorage.Shared.Config) :: any).Map
local SquishyModel = require(script.Parent.SquishyModel)

local Sky = {}

local BALLOONS = 10
local FLOCKS = 2
local BIRDS_PER_FLOCK = 5
local COLORS = { "#FF5C7A", "#FFD23F", "#3EC5FF", "#FF4FA3", "#8CFF6B", "#B98CFF", "#FF9F43" }

local folder: Folder
local plotCF = CFrame.new()

local function part(name: string, size: Vector3, color: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.Parent = folder
	return p
end

-- the ground under a plot-local (x, z), or a guess if the ray misses
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
local function groundAt(x: number, z: number): Vector3
	local top = plotCF * Vector3.new(x, 400, z)
	rayParams.FilterDescendantsInstances = { workspace.Terrain }
	local hit = workspace:Raycast(top, Vector3.new(0, -600, 0), rayParams)
	return if hit then hit.Position else plotCF * Vector3.new(x, 20, z)
end

------------------------------------------------------------------ balloons
type Balloon = { parts: { Part }, offs: { Vector3 }, from: Vector3, t0: number, dur: number, drift: Vector3, sway: number }
local balloons: { Balloon } = {}

local function launch(b: Balloon, t: number, stagger: number)
	-- somewhere on the open hill beside the terraces (both flanks), never inside a yard
	local side = if math.random() < 0.5 then -1 else 1
	local x = side * (58 + math.random() * 50)
	local z = 10 + math.random() * 200
	b.from = groundAt(x, z) + Vector3.new(0, 1.5, 0)
	b.t0 = t - stagger
	b.dur = 28 + math.random() * 14
	b.drift = plotCF:VectorToWorldSpace(Vector3.new(side * (4 + math.random() * 6), 0, 6 + math.random() * 10))
	b.sway = math.random() * 10
end

local function makeBalloon(): Balloon
	local parts, offs = {}, {}
	local n = math.random(2, 3)
	for j = 1, n do
		local c = Color3.fromHex(COLORS[math.random(1, #COLORS)])
		local ball = part("Balloon", Vector3.new(3.6, 3.6, 3.6), c, Enum.PartType.Ball)
		table.insert(parts, ball)
		local a = (j / n) * math.pi * 2
		table.insert(offs, Vector3.new(math.cos(a) * 1.8, 6 + (j % 2) * 1.1, math.sin(a) * 1.8))
	end
	-- one string from the knot below the bunch
	local knot = part("Knot", Vector3.new(0.3, 0.3, 0.3), Color3.fromHex("#FFFFFF"))
	knot.Transparency = 1
	table.insert(parts, knot)
	table.insert(offs, Vector3.zero)
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, -1.6, 0)
	top.Parent = parts[1]
	local bottom = Instance.new("Attachment")
	bottom.Parent = knot
	local s = Instance.new("Beam")
	s.Attachment0, s.Attachment1 = top, bottom
	s.Width0, s.Width1 = 0.08, 0.08
	s.Color = ColorSequence.new(Color3.fromHex("#FFFFFF"))
	s.FaceCamera = true
	s.Segments = 1
	s.Parent = knot
	return { parts = parts, offs = offs, from = Vector3.zero, t0 = 0, dur = 1, drift = Vector3.zero, sway = 0 }
end

local function stepBalloons(t: number)
	for _, b in balloons do
		local u = (t - b.t0) / b.dur
		if u >= 1 then
			launch(b, t, 0)
			u = 0
		end
		local rise = 60 * u
		local base = b.from + Vector3.new(math.sin(t * 0.6 + b.sway) * 1.2, rise, math.cos(t * 0.5 + b.sway) * 1.2) + b.drift * u
		for j, p in b.parts do
			local o = b.offs[j]
			p.CFrame = CFrame.new(base + o)
		end
	end
end

------------------------------------------------------------------ birds
type Bird = { body: Part, wings: { Part }, ph: number, r: number, h: number }
type Flock = { centre: Vector3, birds: { Bird }, speed: number, dir: number }
local flocks: { Flock } = {}

local function makeFlock(k: number): Flock
	local centre = plotCF * Vector3.new(if k == 1 then -20 else 30, 0, 40 + k * 60)
	centre = Vector3.new(centre.X, groundAt(if k == 1 then -20 else 30, 40 + k * 60).Y + 48 + k * 8, centre.Z)
	local birds = {}
	local ink = Color3.fromHex("#FFFFFF") -- gulls: dark ones read as debris over the yards
	for i = 1, BIRDS_PER_FLOCK do
		local body = part("Bird", Vector3.new(1, 0.8, 2.2), ink)
		local wings = {}
		for _ = 1, 2 do
			table.insert(wings, part("Wing", Vector3.new(2.8, 0.2, 1.1), ink))
		end
		table.insert(birds, { body = body, wings = wings, ph = i * 0.55, r = 22 + (i % 3) * 3, h = (i % 2) * 2 })
	end
	return { centre = centre, birds = birds, speed = 0.18 + k * 0.03, dir = if k == 1 then 1 else -1 }
end

local function stepBirds(t: number)
	for _, f in flocks do
		for _, b in f.birds do
			local a = f.dir * t * f.speed + b.ph * 0.35
			local p = f.centre + Vector3.new(math.cos(a) * b.r, b.h + math.sin(t * 0.7 + b.ph) * 1.5, math.sin(a) * b.r)
			local tangent = Vector3.new(-math.sin(a), 0, math.cos(a)) * f.dir
			local cf = CFrame.lookAt(p, p + tangent)
			b.body.CFrame = cf
			local flap = math.sin(t * 9 + b.ph * 3) * 0.6
			b.wings[1].CFrame = cf * CFrame.new(-0.5, 0, 0) * CFrame.Angles(0, 0, flap) * CFrame.new(-1.4, 0, 0)
			b.wings[2].CFrame = cf * CFrame.new(0.5, 0, 0) * CFrame.Angles(0, 0, -flap) * CFrame.new(1.4, 0, 0)
		end
	end
end

------------------------------------------------------------------ giant squishy balloons
-- Two hot-air balloons whose envelope is a giant squishy (critic, round 81: "the hill overview is
-- empty and sparse"). They circle slowly and high over your hill, big enough to read from any
-- yard and from the overview.
type Giant = { model: Model, basket: { Part }, offs: { CFrame }, ph: number, rx: number, rz: number, h: number, speed: number }
local giants: { Giant } = {}
local giantCentre = Vector3.zero
local GIANT = 22 -- studs across the envelope (14 read as specks from the overview)

local function makeGiant(i: number): Giant
	-- round, faced, colourful species (a butter block read as a sponge from the side)
	local m = SquishyModel.new(({ "dumpling_rainbow", "mochi_ube" })[i] or "dumpling_plain", GIANT)
	m.Name = "GiantBalloon"
	m.Parent = folder
	local wood = Color3.fromHex("#C98A4B")
	local rope = Color3.fromHex("#FFF1DA")
	local basket, offs = {}, {}
	local drop = GIANT * 0.42 + 6 -- basket top under the envelope's base
	local b = part("Basket", Vector3.new(4, 3, 4), wood)
	b.Material = Enum.Material.WoodPlanks
	table.insert(basket, b)
	table.insert(offs, CFrame.new(0, -drop - 1.5, 0))
	local rim = part("BasketRim", Vector3.new(4.6, 0.5, 4.6), Color3.fromHex("#FF4FA3"))
	table.insert(basket, rim)
	table.insert(offs, CFrame.new(0, -drop, 0))
	for _, c in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
		local top = Vector3.new(c[1] * GIANT * 0.22, -GIANT * 0.3, c[2] * GIANT * 0.22)
		local bot = Vector3.new(c[1] * 1.9, -drop, c[2] * 1.9)
		local len = (top - bot).Magnitude
		local r = part("Rope", Vector3.new(0.18, 0.18, len), rope)
		table.insert(basket, r)
		table.insert(offs, CFrame.lookAt((top + bot) / 2, top))
	end
	return { model = m, basket = basket, offs = offs, ph = i * math.pi, rx = 62 + i * 10, rz = 38 + i * 8, h = 44 + i * 10, speed = 0.04 + i * 0.006 }
end

local function stepGiants(t: number)
	for _, g in giants do
		local a = t * g.speed + g.ph
		local p = giantCentre + Vector3.new(math.cos(a) * g.rx, g.h + math.sin(t * 0.4 + g.ph) * 2.5, math.sin(a) * g.rz)
		-- facing along its path, with a gentle sway
		local tangent = Vector3.new(-math.sin(a) * g.rx, 0, math.cos(a) * g.rz).Unit
		local cf = CFrame.lookAt(p, p + tangent) * CFrame.Angles(0, 0, math.sin(t * 0.7 + g.ph) * 0.05)
		SquishyModel.place(g.model, cf, 1 + math.sin(t * 1.3 + g.ph) * 0.03)
		for j, part_ in g.basket do
			part_.CFrame = cf * g.offs[j]
		end
	end
end

------------------------------------------------------------------ boot
function Sky.start()
	local player = Players.LocalPlayer
	local idx = player:GetAttribute("PlotIndex")
	while idx == nil do
		player:GetAttributeChangedSignal("PlotIndex"):Wait()
		idx = player:GetAttribute("PlotIndex")
	end
	plotCF = Map.plotCFrame(idx)
	folder = Instance.new("Folder")
	folder.Name = "SkyLife"
	folder.Parent = workspace
	task.wait(2) -- let the terrain stream in under the hill before measuring the ground
	local t = os.clock()
	for _ = 1, BALLOONS do
		local b = makeBalloon()
		launch(b, t, math.random() * 30) -- already part-way up, so the sky isn't empty at first
		table.insert(balloons, b)
	end
	for k = 1, FLOCKS do
		table.insert(flocks, makeFlock(k))
	end
	-- the giants circle the lower hill, over yards 1-3 where most play happens
	local a, b = plotCF * Map.terraceLocal(1), plotCF * Map.terraceLocal(3)
	local mid = (a.Position + b.Position) / 2
	giantCentre = Vector3.new(mid.X, groundAt(0, (Map.yardZ(1) + Map.yardZ(3)) / 2).Y, mid.Z)
	for i = 1, 2 do
		table.insert(giants, makeGiant(i))
	end
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		stepBalloons(now)
		stepBirds(now)
		stepGiants(now)
	end)
end

return Sky

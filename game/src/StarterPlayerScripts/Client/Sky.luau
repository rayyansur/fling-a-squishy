--!strict
-- Life over the hill (critic: "the slopes between terraces are empty, no ambient movers"):
-- candy balloon bunches drift up from the hillside around your plot and float away, and two small
-- flocks of birds circle over the terraces. Client only (the server and the part budget never see
-- them), a fixed handful, and they're recycled rather than created over and over.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Map = (require(ReplicatedStorage.Shared.Config) :: any).Map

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
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		stepBalloons(now)
		stepBirds(now)
	end)
end

return Sky

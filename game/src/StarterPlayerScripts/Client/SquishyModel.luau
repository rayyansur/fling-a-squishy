--!strict
-- Client-only squishy visuals: one smooth Blender model per type (ReplicatedStorage.Assets.
-- Squishies, art/models/sq_<type>.py) with the same face on every one, its "Body" and "Accent"
-- recoloured per subtype and scaled to the type's size. Until a model is uploaded the old
-- part-built shape stands in. Anchored, no collisions, no shadows: belts and fields draw many.
-- place() squashes and stretches them (volume kept) about their base.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local S = Config.Squishies
local INK = Color3.fromHex("#2B1B4A")
local BLUSH = Color3.fromHex("#FF5C7A")

local SquishyModel = {}

local stageOfSub: { [string]: number } = {}
for k, t in S.Types do
	for _, sub in t.subs do
		stageOfSub[sub.id] = k
	end
end
SquishyModel.stageOf = stageOfSub

local function part(m: Model, name: string, shape: Enum.PartType, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end

-- a ball part squashed with a SpecialMesh (scale relative to the part's size)
local function blob(m: Model, name: string, d: number, scale: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
	local p = part(m, name, Enum.PartType.Ball, Vector3.new(d, d, d), cf, color, mat)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Scale = scale
	mesh.Parent = p
	return p
end

-- the uploaded template for a type, if CI has uploaded it (not a placeholder)
local function template(typeId: string): Model?
	local a = ReplicatedStorage:FindFirstChild("Assets")
	local f = a and a:FindFirstChild("Squishies")
	local m = f and f:FindFirstChild(typeId)
	if not m or m:FindFirstChild("Placeholder") or not m:FindFirstChildWhichIsA("MeshPart") then
		return nil
	end
	return m :: Model
end

type Rest = { part: BasePart, size: Vector3, off: CFrame }
type Data = { rest: { Rest }, root: BasePart, last: number, d: number, g: number? }
local data: { [Model]: Data } = setmetatable({}, { __mode = "k" }) :: any

local function remember(m: Model, root: BasePart, d: number)
	local rest = {}
	local inv = root.CFrame:Inverse()
	for _, c in m:GetChildren() do
		if c:IsA("BasePart") and c ~= root then
			table.insert(rest, { part = c, size = c.Size, off = inv * c.CFrame })
		end
	end
	data[m] = { rest = rest, root = root, last = 1, d = d }
end

-- put a squishy at `cf` (its centre), squashed by `squash` (1 = round, < 1 flattened, > 1
-- stretched; the base stays on the ground)
-- grow: a uniform scale on top of the squash (an upgraded squishy on the belt is bigger)
function SquishyModel.place(m: Model, cf: CFrame, squash: number, _size: number?, grow: number?)
	local dd = data[m]
	if not dd then
		m:PivotTo(cf)
		return
	end
	local g = grow or 1
	if math.abs(squash - 1) < 0.004 and math.abs(dd.last - 1) < 0.004 and math.abs(g - (dd.g or 1)) < 0.004 then
		m:PivotTo(cf)
		return
	end
	dd.last = squash
	dd.g = g
	local k = g / math.sqrt(math.max(squash, 0.05))
	squash *= g
	local yb = -0.36 * dd.d
	dd.root.CFrame = cf
	for _, r in dd.rest do
		local o = r.off.Position
		local pos = Vector3.new(o.X * k, (o.Y - yb) * squash + yb, o.Z * k)
		r.part.Size = Vector3.new(r.size.X * k, r.size.Y * squash, r.size.Z * k)
		r.part.CFrame = cf * CFrame.new(pos) * r.off.Rotation
	end
end

-- from the uploaded model: clone its meshes, recolour, scale to d studs wide
local function fromTemplate(t: Model, sub: any, d: number): Model
	local m = Instance.new("Model")
	m.Name = "Squishy"
	m:SetAttribute("Sub", sub.id)
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(0.2, 0.2, 0.2)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CFrame = CFrame.new()
	root.Parent = m
	local f = d / 2 -- templates are about 2 studs wide
	local base = CFrame.new(0, -0.36 * d, 0) -- the template's pivot is its base centre
	local tpivot = CFrame.new() -- (50_assets places every template with its base centre at the origin)
	for _, c in t:GetChildren() do
		if c:IsA("BasePart") and c.Name ~= "Pin" then
			local p = c:Clone()
			local off = tpivot * c.CFrame
			p.Size = c.Size * f
			p.CFrame = base * CFrame.new(off.Position * f) * off.Rotation
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			if p.Name == "Body" then
				p.Color = Color3.fromHex(sub.color)
			elseif p.Name == "Accent" then
				p.Color = Color3.fromHex(sub.accent)
			end
			p.Parent = m
		end
	end
	m.PrimaryPart = root
	remember(m, root, d)
	return m
end

-- build a squishy for a subtype id; size in studs (giant already applied)
function SquishyModel.new(subId: string, size: number?): Model
	local k = stageOfSub[subId] or 1
	local t = S.Types[k]
	local sub = S.ById[subId] or t.subs[1]
	local d = size or t.size
	local tm = template(t.id)
	if tm then
		return fromTemplate(tm, sub, d)
	end
	local body = Color3.fromHex(sub.color)
	local accent = Color3.fromHex(sub.accent)
	local m = Instance.new("Model")
	m.Name = "Squishy"
	m:SetAttribute("Sub", sub.id)
	local c = CFrame.new()
	local faceY, faceZ = 0.05 * d, -0.48 * d
	local root: Part
	local shape = t.shape
	if shape == "dumpling" then
		root = blob(m, "Body", d, Vector3.new(1, 0.72, 1), c, body)
		for i = -2, 2 do
			blob(m, "Pleat", d * 0.22, Vector3.new(1, 1.4, 0.7), c * CFrame.new(i * d * 0.11, d * 0.34, 0.05 * d), accent)
		end
		faceY = -0.02 * d
	elseif shape == "block" then
		root = part(m, "Body", Enum.PartType.Block, Vector3.new(d, d * 0.72, d * 0.86), c, body)
		blob(m, "Pat", d * 0.5, Vector3.new(1, 0.35, 1), c * CFrame.new(0, d * 0.38, 0), accent)
		faceZ = -0.44 * d
	elseif shape == "pearl" then
		root = blob(m, "Body", d, Vector3.new(1, 0.95, 1), c, body, Enum.Material.Glass)
		root.Transparency = 0.05
		blob(m, "Shine", d * 0.28, Vector3.new(1, 0.6, 0.5), c * CFrame.new(-d * 0.2, d * 0.28, -d * 0.36), Color3.new(1, 1, 1))
	elseif shape == "mochi" then
		root = blob(m, "Body", d, Vector3.new(1, 0.68, 1), c, body)
		blob(m, "Dust", d * 0.6, Vector3.new(1, 0.25, 1), c * CFrame.new(0, d * 0.32, 0), accent)
		faceY = -0.03 * d
	elseif shape == "bear" then
		root = blob(m, "Body", d * 0.8, Vector3.new(1, 0.9, 0.9), c * CFrame.new(0, -d * 0.2, 0), body, Enum.Material.Glass)
		local head = blob(m, "Head", d * 0.66, Vector3.new(1, 0.95, 0.95), c * CFrame.new(0, d * 0.28, 0), body, Enum.Material.Glass)
		head.Transparency = 0.1
		root.Transparency = 0.1
		for _, s in { -1, 1 } do
			blob(m, "Ear", d * 0.24, Vector3.new(1, 1, 0.7), c * CFrame.new(s * d * 0.24, d * 0.58, 0), body, Enum.Material.Glass)
		end
		faceY, faceZ = 0.3 * d, -0.3 * d
	elseif shape == "cloud" then
		root = blob(m, "Body", d * 0.8, Vector3.new(1, 0.85, 0.9), c, body)
		for _, o in { { -0.38, -0.08 }, { 0.38, -0.08 }, { 0, 0.3 } } do
			blob(m, "Puff", d * 0.55, Vector3.new(1, 0.9, 0.9), c * CFrame.new(o[1] * d, o[2] * d, 0.05 * d), body)
		end
		blob(m, "Tint", d * 0.4, Vector3.new(1, 0.5, 0.9), c * CFrame.new(0, -0.3 * d, 0), accent)
		faceZ = -0.38 * d
	elseif shape == "gem" then
		root = part(m, "Body", Enum.PartType.Block, Vector3.new(d * 0.7, d * 0.7, d * 0.7), c * CFrame.Angles(math.rad(45), 0, math.rad(45)), body, Enum.Material.Glass)
		root.Transparency = 0.15
		part(m, "Core", Enum.PartType.Ball, Vector3.new(d * 0.45, d * 0.45, d * 0.45), c, accent, Enum.Material.Neon)
		faceZ = -0.42 * d
	else -- planet
		root = blob(m, "Body", d * 0.85, Vector3.new(1, 1, 1), c, body)
		local ring = part(m, "Ring", Enum.PartType.Cylinder, Vector3.new(0.12 * d, d * 1.35, d * 1.35), c * CFrame.Angles(0, 0, math.rad(90 - 18)), accent, Enum.Material.Neon)
		ring.Transparency = 0.25
		faceZ = -0.42 * d
	end
	-- the face (front is -Z)
	for _, s in { -1, 1 } do
		blob(m, "Eye", d * 0.14, Vector3.new(0.8, 1.15, 0.6), c * CFrame.new(s * d * 0.15, faceY + d * 0.05, faceZ), INK)
		blob(m, "EyeDot", d * 0.05, Vector3.new(1, 1, 0.5), c * CFrame.new(s * d * 0.15 - d * 0.02, faceY + d * 0.09, faceZ - d * 0.04), Color3.new(1, 1, 1))
		local cheek = blob(m, "Blush", d * 0.13, Vector3.new(1.3, 0.7, 0.4), c * CFrame.new(s * d * 0.27, faceY - d * 0.05, faceZ + d * 0.04), BLUSH)
		cheek.Transparency = 0.35
	end
	m.PrimaryPart = root
	return m
end

return SquishyModel

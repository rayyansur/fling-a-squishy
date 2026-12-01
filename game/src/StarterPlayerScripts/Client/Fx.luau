--!strict
-- Small shared effects: the throw net's flight, number pops over the world, goo splats, dust
-- puffs and confetti. Everything is client-only and cleans itself up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Theme = require(ReplicatedStorage.Shared.Theme)

local Fx = {}

local folder = Instance.new("Folder")
folder.Name = "ClientFx"
folder.Parent = workspace

local function anchoredPart(name: string, size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = folder
	return p
end
Fx.part = anchoredPart
Fx.folder = folder

-- the catch net: a ring with a mesh dome, flown along an arc. Returns when it lands.
function Fx.net(from: Vector3, to: Vector3, duration: number, color: Color3, height: number?, size: number?): Model
	local s = size or 4
	local m = Instance.new("Model")
	m.Name = "Net"
	local ring = anchoredPart("Ring", Vector3.new(0.3, s, s), CFrame.new(from) * CFrame.Angles(0, 0, math.rad(90)), color, Enum.PartType.Cylinder)
	ring.Material = Enum.Material.Neon
	ring.Parent = m
	local dome = anchoredPart("Dome", Vector3.new(s * 0.9, s * 0.9, s * 0.9), CFrame.new(from), Color3.new(1, 1, 1), Enum.PartType.Ball)
	dome.Transparency = 0.55
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Scale = Vector3.new(1, 0.5, 1)
	mesh.Parent = dome
	dome.Parent = m
	m.Parent = folder
	local h = height or 14
	local t0 = os.clock()
	while true do
		local u = math.min(1, (os.clock() - t0) / duration)
		local p = from:Lerp(to, u) + Vector3.new(0, h * 4 * u * (1 - u), 0)
		ring.CFrame = CFrame.new(p) * CFrame.Angles(0, u * 8, math.rad(90))
		dome.CFrame = CFrame.new(p + Vector3.new(0, s * 0.12, 0))
		if u >= 1 then
			break
		end
		task.wait()
	end
	return m
end

-- a rising "+$1.2K" label at a world point
function Fx.pop(pos: Vector3, text: string, color: Color3, scale: number?)
	local a = anchoredPart("PopAnchor", Vector3.new(0.2, 0.2, 0.2), CFrame.new(pos), color)
	a.Transparency = 1
	local bb = Instance.new("BillboardGui")
	local sc = scale or 1
	bb.Size = UDim2.fromScale(7 * sc, 2.2 * sc)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 140
	bb.Parent = a
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Text = text
	t.TextScaled = true
	t.TextWrapped = true
	t.Font = Theme.Fonts.header
	t.TextColor3 = color
	t.TextStrokeTransparency = 1
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.Palette.ink
	stroke.Thickness = 2.5
	stroke.Parent = t
	t.Parent = bb
	local ui = Instance.new("UIScale")
	ui.Scale = 0.3
	ui.Parent = t
	TweenService:Create(ui, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(a, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(pos + Vector3.new(0, 5, 0)) }):Play()
	task.delay(0.8, function()
		TweenService:Create(t, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.4), { Transparency = 1 }):Play()
	end)
	Debris:AddItem(a, 1.3)
end

local emitters: { [string]: ParticleEmitter } = {}
local function emitter(kind: string): ParticleEmitter
	local e = emitters[kind]
	if e and e.Parent then
		return e
	end
	local p = anchoredPart("Emit_" .. kind, Vector3.new(0.2, 0.2, 0.2), CFrame.new(), Color3.new(1, 1, 1))
	p.Transparency = 1
	local pe = Instance.new("ParticleEmitter")
	pe.Enabled = false
	pe.LightInfluence = 0.4
	pe.Rate = 0
	if kind == "goo" then
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0.2) })
		pe.Lifetime = NumberRange.new(0.4, 0.7)
		pe.Speed = NumberRange.new(8, 14)
		pe.SpreadAngle = Vector2.new(70, 70)
		pe.Acceleration = Vector3.new(0, -40, 0)
	elseif kind == "dust" then
		pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 4) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
		pe.Lifetime = NumberRange.new(0.6, 1)
		pe.Speed = NumberRange.new(4, 8)
		pe.SpreadAngle = Vector2.new(80, 80)
	elseif kind == "sparkle" then -- a squishy passing an upgrader
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
		pe.Lifetime = NumberRange.new(0.3, 0.6)
		pe.Speed = NumberRange.new(2, 5)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.LightEmission = 0.8
	elseif kind == "steam" then -- a puff off a press as it strikes
		pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 3.5) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
		pe.Lifetime = NumberRange.new(0.5, 0.9)
		pe.Speed = NumberRange.new(3, 6)
		pe.SpreadAngle = Vector2.new(90, 90)
		pe.Acceleration = Vector3.new(0, 4, 0)
	else -- confetti
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Size = NumberSequence.new(0.6)
		pe.Lifetime = NumberRange.new(1.2, 2)
		pe.Speed = NumberRange.new(18, 30)
		pe.SpreadAngle = Vector2.new(35, 35)
		pe.Acceleration = Vector3.new(0, -30, 0)
		pe.RotSpeed = NumberRange.new(-200, 200)
	end
	pe.Parent = p
	emitters[kind] = pe
	return pe
end

function Fx.burst(kind: string, pos: Vector3, color: Color3?, count: number?)
	local pe = emitter(kind)
	local holder = pe.Parent :: BasePart
	holder.CFrame = CFrame.new(pos)
	if kind == "confetti" then
		local p = Theme.Palette
		pe.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, p.pink),
			ColorSequenceKeypoint.new(0.33, p.lemon),
			ColorSequenceKeypoint.new(0.66, p.sky),
			ColorSequenceKeypoint.new(1, p.lime),
		})
	else
		pe.Color = ColorSequence.new(color or Color3.new(1, 1, 1))
	end
	pe:Emit(count or 10)
end

return Fx

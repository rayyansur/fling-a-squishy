--!strict
-- Small shared effects: the throw net's flight, number pops over the world, goo splats, dust
-- puffs and confetti. Everything is client-only and cleans itself up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Theme = require(ReplicatedStorage.Shared.Theme)
local Icon = require(ReplicatedStorage.Kit.Icon)

local Fx = {}

-- coins fly from a point in the world into the HUD's cash box, which bumps as they land
-- (critic: the squeeze paid out with no link to your money)
local lastCoins = 0
function Fx.coinsToHud(world: Vector3, count: number, force: boolean?)
	if not force and os.clock() - lastCoins < 1.2 then
		return
	end
	local player = game:GetService("Players").LocalPlayer
	local hud = player:FindFirstChild("PlayerGui") and player.PlayerGui:FindFirstChild("Hud")
	local cash = hud and hud:FindFirstChild("Cash") :: GuiObject?
	if not hud or not cash then
		return
	end
	local cam = workspace.CurrentCamera
	local sp, onScreen = cam:WorldToViewportPoint(world)
	-- only the press you're looking at, not one far up the hill
	if not onScreen or (world - cam.CFrame.Position).Magnitude > 90 then
		return
	end
	lastCoins = os.clock()
	local inset = game:GetService("GuiService"):GetGuiInset()
	local from = Vector2.new(sp.X, sp.Y) - inset
	local to = cash.AbsolutePosition + Vector2.new(44, cash.AbsoluteSize.Y / 2)
	for j = 1, count do
		task.delay(j * 0.045, function()
			local c: GuiObject
			if Icon.has("coin") then
				c = Icon.new("coin", { Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1 })
			else
				local f = Instance.new("Frame")
				f.Size = UDim2.fromOffset(28, 28)
				f.BackgroundColor3 = Theme.Palette.lemon
				local cr = Instance.new("UICorner")
				cr.CornerRadius = UDim.new(1, 0)
				cr.Parent = f
				c = f
			end
			c.AnchorPoint = Vector2.new(0.5, 0.5)
			c.ZIndex = 20
			local spread = Vector2.new(math.random(-60, 60), math.random(-50, 10))
			c.Position = UDim2.fromOffset(from.X, from.Y)
			c.Parent = hud
			local mid = from + spread
			local t1 = TweenService:Create(c, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(mid.X, mid.Y) })
			t1:Play()
			t1.Completed:Wait()
			local t2 = TweenService:Create(c, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromOffset(to.X, to.Y), Size = UDim2.fromOffset(20, 20) })
			t2:Play()
			t2.Completed:Wait()
			c:Destroy()
			if j == count then
				local sc = cash:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
				sc.Parent = cash
				sc.Scale = 1.12
				TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
		end)
	end
end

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

-- the catch net: a spinning hoop with a glowing trail, flown along an arc and tipped along its path
-- (critic: a flat ring with a dome read as a UFO). The net's dome only drops on landing. Returns
-- when it lands.
function Fx.net(from: Vector3, to: Vector3, duration: number, color: Color3, height: number?, size: number?): Model
	local s = size or 4
	local m = Instance.new("Model")
	m.Name = "Net"
	-- an open hoop of beads round an invisible centre (a Cylinder part is a solid disc: from the
	-- critic's angle it read as a flat lime blob)
	local ring = anchoredPart("Ring", Vector3.new(0.2, 0.2, 0.2), CFrame.new(from), color)
	ring.Transparency = 1
	ring.Parent = m
	m.PrimaryPart = ring -- callers move the whole net with PivotTo
	local beads: { BasePart } = {}
	local beadOff: { CFrame } = {}
	local R = s * 0.75
	for j = 1, 16 do
		local a = j * math.pi * 2 / 16
		local b = anchoredPart("Bead", Vector3.one * (1.8 + s * 0.08), CFrame.new(from), if j % 2 == 0 then color else Color3.new(1, 1, 1), Enum.PartType.Ball)
		b.Material = Enum.Material.Neon
		b.Parent = m
		table.insert(beads, b)
		table.insert(beadOff, CFrame.new(0, math.cos(a) * R, math.sin(a) * R))
	end
	local function placeBeads()
		local cfs = table.create(#beads)
		for j, o in beadOff do
			cfs[j] = ring.CFrame * o
		end
		workspace:BulkMoveTo(beads, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	-- a trail behind the hoop: two attachments across it
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, s * 0.22, 0)
	a0.Parent = ring
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -s * 0.22, 0)
	a1.Parent = ring
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	trail.LightEmission = 0.8
	trail.Lifetime = 0.9
	trail.FaceCamera = true
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.6, 0.5), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 0.3) })
	trail.Parent = ring
	-- the bag (10-list #2, "a mesh-bag net"): white strings from every other bead through a middle
	-- ring to a tip behind the hoop, and cross strings round the middle, over a see-through sack
	local function att(pos: Vector3): Attachment
		local a = Instance.new("Attachment")
		a.Position = pos
		a.Parent = ring
		return a
	end
	local function rope(a: Attachment, b: Attachment)
		local bm = Instance.new("Beam")
		bm.Attachment0, bm.Attachment1 = a, b
		bm.Width0, bm.Width1 = 0.16 + s * 0.02, 0.16 + s * 0.02
		bm.Color = ColorSequence.new(Color3.new(1, 1, 1))
		bm.LightEmission = 0.25
		bm.FaceCamera = true
		bm.Segments = 1
		bm.Parent = ring
	end
	local tip = att(Vector3.new(-s * 1.05, 0, 0))
	local mids: { Attachment } = {}
	for j = 1, 8 do
		local a = j * math.pi * 2 / 8
		local rim = att(Vector3.new(0, math.cos(a) * R, math.sin(a) * R))
		local mid = att(Vector3.new(-s * 0.5, math.cos(a) * R * 0.85, math.sin(a) * R * 0.85))
		rope(rim, mid)
		rope(mid, tip)
		table.insert(mids, mid)
	end
	for j = 1, 8 do
		rope(mids[j], mids[j % 8 + 1])
	end
	local dome = anchoredPart("Dome", Vector3.new(s * 0.9, s * 0.9, s * 0.9), CFrame.new(from), Color3.new(1, 1, 1), Enum.PartType.Ball)
	-- the net sack trails the hoop in flight so it reads as a net, not a ring of beads
	-- solid and tinted in the throw's colour (critic: a pale see-through bubble was easy to miss)
	dome.Transparency = 0.5 -- the strings read as netting over a tinted sack
	dome.Color = color:Lerp(Color3.new(1, 1, 1), 0.35)
	dome.Material = Enum.Material.SmoothPlastic
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Scale = Vector3.new(1.15, 1.35, 1.35)
	mesh.Parent = dome
	dome.Parent = m
	m.Parent = folder
	local h = height or 14
	local t0 = os.clock()
	local last = from
	while true do
		local u = math.min(1, (os.clock() - t0) / duration)
		local p = from:Lerp(to, u) + Vector3.new(0, h * 4 * u * (1 - u), 0)
		local dir = p - last
		local look = if dir.Magnitude > 0.01 then CFrame.lookAt(p, p + dir) else CFrame.new(p)
		-- the hoop faces along its flight and spins about it; it lies flat as it lands
		local flat = math.clamp((u - 0.75) / 0.25, 0, 1)
		ring.CFrame = look * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(u * 14, 0, 0) * CFrame.Angles(0, 0, math.rad(-90) * flat)
		placeBeads()
		dome.CFrame = ring.CFrame * CFrame.new(-s * 0.5, 0, 0)
		last = p
		if u >= 1 then
			break
		end
		task.wait()
	end
	trail.Enabled = false
	-- landed: the hoop lies flat with the bag standing up over the catch
	ring.CFrame = CFrame.new(to) * CFrame.Angles(0, 0, math.rad(-90))
	placeBeads()
	dome.Material = Enum.Material.SmoothPlastic
	dome.CFrame = ring.CFrame * CFrame.new(-s * 0.5, 0, 0)
	dome.Transparency = 0.55
	return m
end

-- a landing shockwave: a flat neon ring that races outwards and fades, and a soft flash disc
-- an open ring of neon segments flying outwards from `pos` (a growing Cylinder part is a solid
-- disc: it flooded the whole bowl with colour)
local function ringOut(pos: Vector3, color: Color3, r1: number, dur: number, thick: number)
	local n = 24
	for j = 1, n do
		local a = (j / n) * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local seg = anchoredPart("Shock", Vector3.new(thick, thick * 0.5, 0.6), CFrame.lookAt(pos + dir * 0.6, pos + dir * 0.6 + Vector3.new(-dir.Z, 0, dir.X)), color)
		seg.Material = Enum.Material.Neon
		local arc = 2 * math.pi * r1 / n * 1.05
		TweenService:Create(seg, TweenInfo.new(dur, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			CFrame = CFrame.lookAt(pos + dir * r1, pos + dir * r1 + Vector3.new(-dir.Z, 0, dir.X)),
			Size = Vector3.new(thick, thick * 0.5, arc),
			Transparency = 1,
		}):Play()
		Debris:AddItem(seg, dur + 0.1)
	end
end

function Fx.shockwave(pos: Vector3, color: Color3, radius: number)
	ringOut(pos, color, radius, 0.55, if radius >= 14 then 1.6 else 0.9)
	local disc = anchoredPart("Flash", Vector3.new(0.15, 2, 2), CFrame.new(pos - Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.new(1, 1, 1), Enum.PartType.Cylinder)
	disc.Material = Enum.Material.Neon
	disc.Transparency = 0.55
	local f = math.min(radius * 0.6, 7)
	TweenService:Create(disc, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.15, f, f), Transparency = 1 }):Play()
	Debris:AddItem(disc, 0.5)
	-- a second, slower ring a beat later so the impact rolls outwards
	if radius >= 8 then
		task.delay(0.12, function()
			ringOut(pos + Vector3.new(0, 0.1, 0), color:Lerp(Color3.new(1, 1, 1), 0.5), radius * 1.35, 0.8, 0.6)
		end)
	end
end

-- a quick coloured flash round the screen edges (a PERFECT throw)
local flashGui: ScreenGui? = nil
function Fx.edgeFlash(color: Color3)
	local pg = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	if not flashGui or not flashGui.Parent then
		local g = Instance.new("ScreenGui")
		g.Name = "EdgeFlash"
		g.IgnoreGuiInset = true
		g.ResetOnSpawn = false
		g.DisplayOrder = 5
		g.Parent = pg
		flashGui = g
	end
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = color
	f.BackgroundTransparency = 0.45
	f.BorderSizePixel = 0
	-- clear in the middle, coloured at the edges
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.18, 1), NumberSequenceKeypoint.new(0.82, 1), NumberSequenceKeypoint.new(1, 0) })
	g.Parent = f
	local f2 = f:Clone()
	local g2 = f2:FindFirstChildOfClass("UIGradient")
	if g2 then
		g2.Rotation = 90
	end
	f.Parent = flashGui
	f2.Parent = flashGui
	for _, x in { f, f2 } do
		TweenService:Create(x, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
		Debris:AddItem(x, 0.5)
	end
end

-- a rising "+$1.2K" label at a world point
function Fx.pop(pos: Vector3, text: string, color: Color3, scale: number?)
	local a = anchoredPart("PopAnchor", Vector3.new(0.2, 0.2, 0.2), CFrame.new(pos), color)
	a.Transparency = 1
	local bb = Instance.new("BillboardGui")
	local sc = (scale or 1) * 1.3 -- bigger (UI critic: the pops read small)
	bb.Size = UDim2.fromScale(7 * sc, 2.2 * sc)
	bb.AlwaysOnTop = false -- AlwaysOnTop billboards never showed in Studio captures (HANDBOOK)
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
	stroke.Thickness = 6 -- a strong outline reads on pale paths and bright sky
	stroke.Parent = t
	t.Parent = bb
	-- bouncy: overshoot to 1.25, settle to 1
	local ui = Instance.new("UIScale")
	ui.Scale = 0.2
	ui.Parent = t
	local up = TweenService:Create(ui, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.25 })
	up.Completed:Once(function()
		TweenService:Create(ui, TweenInfo.new(0.3, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
	up:Play()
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
	elseif kind == "coins" then -- a fountain of gold coins off a squeeze
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0.5) })
		pe.Lifetime = NumberRange.new(0.8, 1.2)
		pe.Speed = NumberRange.new(16, 24)
		pe.SpreadAngle = Vector2.new(22, 22)
		pe.Acceleration = Vector3.new(0, -45, 0)
		pe.LightEmission = 0.6
		pe.RotSpeed = NumberRange.new(-300, 300)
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

-- a big word that punches in at the top-middle of the screen and floats off (your own strong throw:
-- the in-world pop was small from the throw camera)
function Fx.banner(text: string, color: Color3)
	local pg = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	if not flashGui or not flashGui.Parent then
		local g = Instance.new("ScreenGui")
		g.Name = "EdgeFlash"
		g.IgnoreGuiInset = true
		g.ResetOnSpawn = false
		g.DisplayOrder = 5
		g.Parent = pg
		flashGui = g
	end
	local t = Instance.new("TextLabel")
	t.Name = "Banner"
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.2) -- under the goal pill, never over the catch
	t.Size = UDim2.fromScale(0.6, 0.12)
	t.BackgroundTransparency = 1
	t.Font = Theme.Fonts.header
	t.Text = text
	t.TextScaled = true
	t.TextColor3 = color
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Thickness = 4
	stroke.Parent = t
	local sc = Instance.new("UIScale")
	sc.Scale = 0.3
	sc.Parent = t
	t.Rotation = -6
	t.Parent = flashGui
	TweenService:Create(sc, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(t, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
	task.delay(1.0, function()
		TweenService:Create(t, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(0.5, 0.2), TextTransparency = 1 }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.4), { Transparency = 1 }):Play()
	end)
	Debris:AddItem(t, 1.55)
end

return Fx

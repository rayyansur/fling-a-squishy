--!strict
-- Pet eggs, client side (Rayyan, round 89): the price and odds over each egg on the podium, and
-- the hatch: the screen darkens to a vignette, the egg wobbles slowly then faster, cracks with a
-- flash and a burst of rays and confetti, and the pet pops out with its name and buffs. Louder
-- the higher the egg, when it's mutated (golden, rainbow) and for Legendary or Mythic pets
-- (PetMath.drama: 1 quiet .. 6 the works). Sets the player's EggOpen attribute while it plays
-- (the HUD, the upgrade card and rare cards wait for it).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Attr = require(ReplicatedStorage.Shared.Util.Attr)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local PM = require(ReplicatedStorage.Shared.Util.PetMath)
local Theme = require(ReplicatedStorage.Shared.Theme)
local Net = require(ReplicatedStorage.Kit.Net)
local Products = require(ReplicatedStorage.Kit.Products)
local Sound = require(script.Parent.Sound)
local SquishyModel = require(script.Parent.SquishyModel)

local PC = Config.Pets
local S = Config.Squishies
local P = Theme.Palette
local player = Players.LocalPlayer

local EggHatch = {}

local RAINBOW = { P.coral, P.orange, P.lemon, P.lime, P.sky, P.grape, P.pink }

local function tween(o: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function corner(o: Instance, r: UDim)
	local c = Instance.new("UICorner")
	c.CornerRadius = r
	c.Parent = o
end

-- the egg model, recoloured for its egg and mutation
local function eggModel(name: string, egg: number, mut: number): Model?
	local f = ReplicatedStorage:FindFirstChild("PetEggs")
	local t = f and f:FindFirstChild(name)
	if not t then
		return nil
	end
	local m = t:Clone() :: Model
	local e = PC.Eggs[egg]
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			if p.Name == "Shell" then
				p.Color = if mut == 2 then P.lemon elseif mut == 3 then P.pink else Color3.fromHex(e.color)
				if mut >= 2 then
					p.Reflectance = 0.25
					p.Material = Enum.Material.SmoothPlastic
				end
			elseif p.Name == "Spot" then
				p.Color = if mut == 2 then Color3.fromHex("#FFF1A8") elseif mut == 3 then P.sky else Color3.fromHex(e.accent)
			end
		end
	end
	return m
end

------------------------------------------------------------------ the hatch
local gui: ScreenGui
local queue: { { number } } = {}
local busy = false

-- a ring of light rays behind the egg (thin bars turning about the middle)
local function rays(parent: Instance, n: number, color: Color3, len: number): Frame
	local holder = Instance.new("Frame")
	holder.Name = "Rays"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.45)
	holder.Size = UDim2.fromOffset(0, 0)
	holder.BackgroundTransparency = 1
	holder.Parent = parent
	for i = 1, n do
		-- each ray is a bar from the middle up inside a square that turns about the middle
		local arm = Instance.new("Frame")
		arm.AnchorPoint = Vector2.new(0.5, 0.5)
		arm.Size = UDim2.fromOffset(len * 2, len * 2)
		arm.BackgroundTransparency = 1
		arm.Rotation = (i - 1) * 360 / n
		arm.Parent = holder
		local bar = Instance.new("Frame")
		bar.Name = "Ray"
		bar.AnchorPoint = Vector2.new(0.5, 0)
		bar.Position = UDim2.fromScale(0.5, 0)
		bar.Size = UDim2.new(0, if i % 2 == 0 then 30 else 50, 0.5, 0)
		bar.BackgroundColor3 = color
		bar.BorderSizePixel = 0
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 0.2) })
		g.Parent = bar
		bar.Parent = arm
	end
	return holder
end

local function confetti(parent: Instance, n: number, colors: { Color3 })
	local vs = (workspace.CurrentCamera :: Camera).ViewportSize
	for _ = 1, n do
		local c = Instance.new("Frame")
		c.AnchorPoint = Vector2.new(0.5, 0.5)
		c.Size = UDim2.fromOffset(math.random(8, 16), math.random(12, 22))
		c.Position = UDim2.fromScale(0.5, 0.45)
		c.BackgroundColor3 = colors[math.random(1, #colors)]
		c.BorderSizePixel = 0
		c.Rotation = math.random(0, 360)
		c.Parent = parent
		local a = math.random() * math.pi * 2
		local d = (0.25 + math.random() * 0.4) * math.min(vs.X, vs.Y)
		local tx, ty = math.cos(a) * d, math.sin(a) * d * 0.7
		tween(c, 0.7, { Position = UDim2.new(0.5, tx, 0.45, ty), Rotation = c.Rotation + math.random(-260, 260) }, Enum.EasingStyle.Quart)
		task.delay(0.7, function()
			if c.Parent then
				tween(c, 1.1, { Position = UDim2.new(0.5, tx * 1.1, 0.45, ty + vs.Y * 0.6), BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end
		end)
	end
end

local function ring(parent: Instance, color: Color3, size: number, t: number)
	local r = Instance.new("Frame")
	r.AnchorPoint = Vector2.new(0.5, 0.5)
	r.Position = UDim2.fromScale(0.5, 0.45)
	r.Size = UDim2.fromOffset(60, 60)
	r.BackgroundTransparency = 1
	corner(r, UDim.new(0.5, 0))
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = 14
	s.Parent = r
	r.Parent = parent
	tween(r, t, { Size = UDim2.fromOffset(size, size) }, Enum.EasingStyle.Quart)
	tween(s, t, { Thickness = 0, Transparency = 1 })
	task.delay(t, function()
		r:Destroy()
	end)
end

local function play(egg: number, _id: number, s: number, r: number, m: number)
	busy = true
	player:SetAttribute("EggOpen", true)
	local drama = PM.drama(egg, r, m)
	local rc = Theme.Rarity[r]
	local mutColor = if m == 2 then P.lemon elseif m == 3 then P.pink else nil
	local tint = mutColor or Color3.fromHex(PC.Eggs[egg].accent)

	local root = Instance.new("Frame")
	root.Name = "Hatch"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = gui
	-- dim + vignette: a soft dark fill, darker at the edges, tinted for loud hatches
	local dim = Instance.new("Frame")
	dim.Name = "Dim"
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 1
	dim.BorderSizePixel = 0
	dim.Parent = root
	local edgeColor = if drama >= 3 then Color3.new(0, 0, 0):Lerp(tint, 0.25) else Color3.new(0, 0, 0)
	local edges: { Frame } = {}
	local sides: { { rot: number, size: UDim2, pos: UDim2 } } = {
		{ rot = 90, size = UDim2.fromScale(1, 0.32), pos = UDim2.fromScale(0, 0) },
		{ rot = -90, size = UDim2.fromScale(1, 0.32), pos = UDim2.fromScale(0, 0.68) },
		{ rot = 0, size = UDim2.fromScale(0.3, 1), pos = UDim2.fromScale(0, 0) },
		{ rot = 180, size = UDim2.fromScale(0.3, 1), pos = UDim2.fromScale(0.7, 0) },
	}
	for i, spec in sides do
		local f = Instance.new("Frame")
		f.Name = "Vignette" .. i
		f.Size = spec.size
		f.Position = spec.pos
		f.BackgroundColor3 = edgeColor
		f.BorderSizePixel = 0
		f.BackgroundTransparency = 1
		local g = Instance.new("UIGradient")
		g.Rotation = spec.rot
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = f
		f.Parent = root
		table.insert(edges, f)
	end
	tween(dim, 0.5, { BackgroundTransparency = if drama >= 4 then 0.2 else 0.32 }) -- (round 90: darker, a proper scene)
	for _, f in edges do
		tween(f, 0.6, { BackgroundTransparency = 0 })
	end
	-- the stage the egg sits on: a soft glow and the rays (hidden until it gets going)
	local glow = Instance.new("Frame")
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.45)
	glow.Size = UDim2.fromOffset(260, 260)
	glow.BackgroundColor3 = tint
	glow.BackgroundTransparency = 1
	corner(glow, UDim.new(0.5, 0))
	local gg = Instance.new("UIGradient")
	gg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	gg.Parent = glow
	glow.Parent = root
	local rayColor = if drama >= 3 then tint else P.white
	local rayHolder = rays(root, 10 + drama * 2, rayColor, 420)
	local rayBars: { Frame } = {}
	for _, d in rayHolder:GetDescendants() do
		if d:IsA("Frame") and d.Name == "Ray" then
			d.BackgroundTransparency = 1
			table.insert(rayBars, d)
		end
	end
	-- the egg, in a viewport in the middle
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Egg"
	vp.AnchorPoint = Vector2.new(0.5, 0.5)
	vp.Position = UDim2.fromScale(0.5, -0.3)
	vp.Size = UDim2.fromOffset(540, 540)
	vp.BackgroundTransparency = 1
	vp.LightDirection = Vector3.new(-0.6, -1, -0.8)
	vp.Ambient = Color3.fromRGB(190, 190, 200)
	vp.Parent = root
	local vcam = Instance.new("Camera")
	vcam.FieldOfView = 40
	vcam.CFrame = CFrame.lookAt(Vector3.new(0, 1.6, -7.2), Vector3.new(0, 1.5, 0))
	vcam.Parent = vp
	vp.CurrentCamera = vcam
	local whole = eggModel("pet_egg", egg, m)
	local focus = Vector3.new(0, 1.5, 0)
	if whole then
		whole:PivotTo(CFrame.new())
		whole.Parent = vp
		-- frame the egg by its box: it fills about 60% of the frame's height, with room to wobble
		local bcf, bsize = whole:GetBoundingBox()
		local c = bcf.Position
		focus = c
		local dist = (bsize.Y / 0.6) / 2 / math.tan(math.rad(vcam.FieldOfView / 2))
		vcam.CFrame = CFrame.lookAt(c + Vector3.new(0, 0.1, -dist), c)
	end
	Sound.play("whoosh", 0.8, 2, 0.3)
	tween(vp, 0.55, { Position = UDim2.fromScale(0.5, 0.45) }, Enum.EasingStyle.Bounce)
	task.wait(0.7)

	-- the shake, in beats (Rayyan, round 90: "make the animation more dramatic"): a wobble, a
	-- pause, a harder wobble, a pause... each beat cracks the shell a little more (dark zigzags
	-- over the egg) with a pulse ring and a squeak a step higher; the last beat is a shiver that
	-- builds while light leaks through the cracks, then a held breath
	local cracks = Instance.new("Frame")
	cracks.Name = "Cracks"
	cracks.AnchorPoint = Vector2.new(0.5, 0.5)
	cracks.Position = UDim2.fromScale(0.5, 0.45)
	cracks.Size = UDim2.fromOffset(200, 260)
	cracks.BackgroundTransparency = 1
	cracks.ZIndex = 5
	cracks.Parent = root
	local function crackLine(n: number)
		-- a zigzag of three short strokes from a point on the shell
		local x0 = ({ 0.5, 0.36, 0.64, 0.45, 0.58 })[(n - 1) % 5 + 1]
		local y0 = ({ 0.3, 0.42, 0.38, 0.55, 0.5 })[(n - 1) % 5 + 1]
		local x, y = x0 * 200, y0 * 260
		for j = 1, 4 do
			local len = 30 + math.random() * 22
			local ang = math.rad((if j % 2 == 0 then 35 else -35) + (math.random() - 0.5) * 30 + (if n % 2 == 0 then 180 else 0))
			-- (a GuiObject turns about its centre: place each stroke by its middle so they join)
			local seg = Instance.new("Frame")
			seg.AnchorPoint = Vector2.new(0.5, 0.5)
			seg.Position = UDim2.fromOffset(x + math.cos(ang) * len / 2, y + math.sin(ang) * len / 2)
			seg.Size = UDim2.fromOffset(0, 9)
			seg.Rotation = math.deg(ang)
			seg.BackgroundColor3 = if drama >= 3 then tint:Lerp(P.white, 0.5) else P.ink
			seg.BorderSizePixel = 0
			seg.ZIndex = 5
			seg.Parent = cracks
			local edge = Instance.new("UIStroke")
			edge.Color = P.ink
			edge.Thickness = 2
			edge.Parent = seg
			tween(seg, 0.08, { Size = UDim2.fromOffset(len + 4, 9) })
			x += math.cos(ang) * len
			y += math.sin(ang) * len
		end
	end
	local beats = 3 + (if drama >= 4 then 1 else 0)
	local shakeTime = 1.3 + drama * 0.45
	local beatLen = shakeTime / beats
	local lastTick = 0
	local t0 = os.clock()
	local beat = 0
	local camera = workspace.CurrentCamera
	local conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local u = math.clamp(t / shakeTime, 0, 1)
		local b = math.min(beats, math.floor(t / beatLen) + 1)
		local within = (t - (b - 1) * beatLen) / beatLen
		-- wobble for the first 65% of each beat, then hold still (the last beat never rests)
		local moving = b == beats or within < 0.65
		local freq = 3 + 14 * u * u
		local amp = if moving then math.rad(5 + (9 + drama * 2.5) * u * u) else 0
		local a = math.sin(t * freq * math.pi) * amp
		if whole then
			whole:PivotTo(CFrame.Angles(0, 0, a) * CFrame.new(0, u * 0.2 + (if moving then 0 else 0.08), 0))
		end
		glow.BackgroundTransparency = 1 - 0.9 * u
		glow.Size = UDim2.fromOffset(240 + 220 * u, 240 + 220 * u)
		-- light leaking through the cracks on the last beat
		if b == beats then
			for _, bar in rayBars do
				bar.BackgroundTransparency = 1 - 0.45 * within
			end
			rayHolder.Rotation = t * 15
		end
		if b ~= beat then
			beat = b
			if b > 1 then
				crackLine(b - 1)
				ring(root, tint, 380 + b * 90, 0.45)
				Sound.play("pop", 0.7 + b * 0.12, 4, 0.05, 0.5)
			end
		end
		local tick = math.floor(t * freq / 2)
		if tick ~= lastTick and moving then
			lastTick = tick
			Sound.play("squeak", 0.8 + u * 0.8, 6, 0.05, 0.35 + u * 0.45)
		end
		-- the screen shakes on every hatch near the end, harder for loud ones
		if u > 0.55 then
			local k = (u - 0.55) / 0.45 * (3 + drama * 1.5)
			root.Position = UDim2.fromOffset((math.random() - 0.5) * k, (math.random() - 0.5) * k)
		end
	end)
	task.wait(shakeTime)
	conn:Disconnect()
	crackLine(beats)
	crackLine(beats + 1)
	root.Position = UDim2.fromOffset(0, 0)
	-- a held breath: the egg swells and goes still
	if whole then
		whole:PivotTo(CFrame.new(0, 0.25, 0))
		whole:ScaleTo(1.08)
	end
	task.wait(if drama >= 4 then 0.55 else 0.3)
	cracks:Destroy()
	-- the world camera punches out on the crack (behind the overlay you feel it in the edges)
	if camera then
		local fov0 = camera.FieldOfView
		local kick = TweenService:Create(camera, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = fov0 + 6 + drama })
		kick.Completed:Once(function()
			TweenService:Create(camera, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { FieldOfView = fov0 }):Play()
		end)
		kick:Play()
	end

	-- crack!
	if whole then
		whole:Destroy()
	end
	local top, bot = eggModel("pet_egg_top", egg, m), eggModel("pet_egg_bot", egg, m)
	for _, h in { top, bot } do
		if h then
			h:PivotTo(CFrame.new())
			h.Parent = vp
		end
	end
	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = P.white
	flash.BackgroundTransparency = 0
	flash.BorderSizePixel = 0
	flash.ZIndex = 20
	flash.Parent = root
	tween(flash, 0.5 + drama * 0.08, { BackgroundTransparency = 1 })
	Sound.play("pop", 0.9, 3, 0.1, 1)
	-- a jolt on the crack
	task.spawn(function()
		for j = 1, 6 do
			local k = (14 + drama * 4) * (1 - j / 7)
			root.Position = UDim2.fromOffset((math.random() - 0.5) * k, (math.random() - 0.5) * k)
			task.wait(0.03)
		end
		root.Position = UDim2.fromOffset(0, 0)
	end)
	Sound.play(if r >= 3 or m >= 2 then "rare" else "chime", 1, 2, 0.2, 0.9)
	ring(root, tint, 700 + drama * 120, 0.6)
	if drama >= 3 then
		task.delay(0.15, function()
			ring(root, rc, 900 + drama * 120, 0.7)
		end)
	end
	if drama >= 5 then
		task.delay(0.3, function()
			ring(root, P.white, 1200, 0.8)
		end)
	end
	-- the halves fly apart
	local fly0 = os.clock()
	local flyConn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - fly0
		if top then
			top:PivotTo(CFrame.new(-t * 2.2, t * 6 - t * t * 9, -t) * CFrame.Angles(0, 0, t * 4))
		end
		if bot then
			bot:PivotTo(CFrame.new(t * 1.4, -t * t * 8, 0) * CFrame.Angles(0, 0, -t * 2.5))
		end
	end)
	confetti(root, 30 + drama * 18, if m == 3 or drama >= 5 then RAINBOW else { tint, rc, P.white, P.lemon })
	-- rays fan out and keep turning
	for _, b in rayBars do
		tween(b, 0.4, { BackgroundTransparency = 0 })
	end
	local spin0 = os.clock()
	local spinConn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - spin0
		rayHolder.Rotation = t * (20 + drama * 8)
		if m == 3 or drama >= 6 then
			local c = Color3.fromHSV((t * 0.35) % 1, 0.6, 1)
			for _, b in rayBars do
				b.BackgroundColor3 = c
			end
			glow.BackgroundColor3 = c
		end
	end)
	task.wait(0.35)
	flyConn:Disconnect()
	for _, h in { top, bot } do
		if h then
			h:Destroy()
		end
	end

	-- the pet
	local pet = { id = 0, s = s, r = r, t = 1, m = m }
	local sub = PM.sub(pet)
	local pm = SquishyModel.new(sub.id, 2.6)
	local bcf = pm:GetBoundingBox()
	local off = CFrame.new(focus) * bcf:Inverse() * pm:GetPivot()
	pm:PivotTo(off * CFrame.Angles(0, math.rad(15), 0))
	pm.Parent = vp
	if m >= 2 then
		for _, p in pm:GetDescendants() do
			if p:IsA("BasePart") and p.Name == "Body" then
				p.Reflectance = 0.3
				p.Color = p.Color:Lerp(if m == 2 then P.lemon else P.pink, 0.6)
			end
		end
	end
	local scaleV = Instance.new("NumberValue")
	scaleV.Value = 0.2
	local petT0 = os.clock()
	local petConn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - petT0
		pm:ScaleTo(math.max(0.05, scaleV.Value))
		pm:PivotTo(off * CFrame.new(0, math.sin(t * 3) * 0.12, 0) * CFrame.Angles(0, math.sin(t * 1.3) * 0.5, 0))
	end)
	tween(scaleV, 0.5, { Value = 1 }, Enum.EasingStyle.Back)
	-- Rare and up (or mutated): a dark silhouette first, a beat, then the colours flash in
	if r >= 3 or m >= 2 then
		local real: { [BasePart]: Color3 } = {}
		for _, p in pm:GetDescendants() do
			if p:IsA("BasePart") then
				real[p] = p.Color
				p.Color = Color3.fromRGB(20, 14, 34)
			end
		end
		local q = Theme.label(root, "?", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.2), Size = UDim2.fromOffset(120, 110), TextColor3 = P.white, ZIndex = 6 })
		task.wait(0.35 + math.min(drama, 6) * 0.08)
		q:Destroy()
		for p, c in real do
			p.Color = c
		end
		local f2 = Instance.new("Frame")
		f2.Size = UDim2.fromScale(1, 1)
		f2.BackgroundColor3 = rc
		f2.BackgroundTransparency = 0.3
		f2.BorderSizePixel = 0
		f2.ZIndex = 19
		f2.Parent = root
		tween(f2, 0.45, { BackgroundTransparency = 1 })
		ring(root, rc, 1000, 0.6)
		Sound.play("rare", 1.15, 2, 0.1, 1)
		scaleV.Value = 1.25
		tween(scaleV, 0.35, { Value = 1 }, Enum.EasingStyle.Back)
	end
	-- the rarity slams in big over the pet ("RAINBOW MYTHIC!")
	do
		local mutName0 = PC.Mutations[m].name
		local big = Theme.label(root, string.upper((if mutName0 ~= "" then mutName0 .. " " else "") .. S.Rarities[r].name) .. "!", {
			Name = "RarityTitle",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.15),
			Size = UDim2.fromOffset(760, 90),
			TextColor3 = if m == 3 then P.white else rc,
			ZIndex = 8,
		})
		local bs = big:FindFirstChildOfClass("UIStroke")
		if bs then
			bs.Thickness = 6
		end
		if m == 3 then
			local g = Instance.new("UIGradient")
			g.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, P.coral),
				ColorSequenceKeypoint.new(0.25, P.lemon),
				ColorSequenceKeypoint.new(0.5, P.lime),
				ColorSequenceKeypoint.new(0.75, P.sky),
				ColorSequenceKeypoint.new(1, P.grape),
			})
			g.Parent = big
		end
		local us = Instance.new("UIScale")
		us.Scale = 2.6
		us.Parent = big
		tween(us, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		Sound.play("pop", 0.6, 3, 0.05, 0.9)
	end
	-- its card
	local card = Theme.box(root, P.white, 22, {
		Name = "PetCard",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.72, 40),
		Size = UDim2.fromOffset(460, 150),
		BackgroundTransparency = 1,
	})
	local cs = card:FindFirstChildOfClass("UIStroke") :: UIStroke
	cs.Color = rc
	cs.Thickness = 6
	card.BackgroundColor3 = rc:Lerp(P.white, 0.8)
	local tag = Theme.box(card, rc, 14, { Size = UDim2.fromOffset(220, 36), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 0) })
	local mutName = PC.Mutations[m].name
	Theme.label(tag, string.upper((if mutName ~= "" then mutName .. " " else "") .. S.Rarities[r].name), { Size = UDim2.new(1, -10, 1, -6), Position = UDim2.fromOffset(5, 3) })
	local nm = Theme.label(card, PM.name(pet), { Size = UDim2.new(1, -24, 0, 40), Position = UDim2.fromOffset(12, 26), TextColor3 = P.ink });
	(nm:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	local buffs = table.concat(PM.describe(PM.buffs(pet)), "   ")
	Theme.label(card, buffs, { Size = UDim2.new(1, -24, 0, 30), Position = UDim2.fromOffset(12, 70), TextColor3 = P.money })
	local hint = Theme.label(card, "Tap to continue", { Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, 112), TextColor3 = P.steel });
	(hint:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	tween(card, 0.4, { Position = UDim2.new(0.5, 0, 0.72, 0), BackgroundTransparency = 0 }, Enum.EasingStyle.Back)

	-- hold until tapped (or a few seconds)
	local done = false
	local inputConn = UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonA or input.KeyCode == Enum.KeyCode.Space then
			done = true
		end
	end)
	local waited = 0
	while not done and waited < 3.5 + drama * 0.4 do
		waited += task.wait(0.1)
		if waited < 0.8 then
			done = false -- don't skip the reveal by accident
		end
	end
	inputConn:Disconnect()
	for _, o in root:GetDescendants() do
		if o:IsA("Frame") and o.BackgroundTransparency < 1 then
			tween(o, 0.3, { BackgroundTransparency = 1 })
		elseif o:IsA("TextLabel") then
			tween(o, 0.3, { TextTransparency = 1 })
		elseif o:IsA("UIStroke") then
			tween(o, 0.3, { Transparency = 1 })
		end
	end
	tween(vp, 0.3, { ImageTransparency = 1 })
	task.wait(0.32)
	petConn:Disconnect()
	spinConn:Disconnect()
	scaleV:Destroy()
	root:Destroy()
	player:SetAttribute("EggOpen", nil)
	busy = false
end

local function pump()
	if busy then
		return
	end
	local nextOne = table.remove(queue, 1)
	if nextOne then
		task.spawn(function()
			play(nextOne[1], nextOne[2], nextOne[3], nextOne[4], nextOne[5])
			pump()
		end)
	end
end

------------------------------------------------------------------ the podium's signs
local function signFor(stand: Model)
	local egg = stand:GetAttribute("Egg")
	local eggModel0 = stand:FindFirstChild("Egg")
	if type(egg) ~= "number" or not eggModel0 or stand:FindFirstChild("EggSign") then
		return
	end
	local e = PC.Eggs[egg]
	local bb = Instance.new("BillboardGui")
	bb.Name = "EggSign"
	bb.Adornee = eggModel0 :: Instance
	-- sized in studs so the three signs never overlap, however far you stand (UI is laid out for
	-- 230 x 120 px: a UIScale-free fixed canvas via the sign's own pixels per stud)
	bb.Size = UDim2.fromScale(8.4, 4.4)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 8.4, 0) -- (over the egg: its box centre + half its height + half the sign)
	bb.MaxDistance = 110
	bb.LightInfluence = 0
	local canvas = Instance.new("Frame")
	canvas.BackgroundTransparency = 1
	canvas.Size = UDim2.fromOffset(230, 120)
	canvas.Parent = bb
	local fit = Instance.new("UIScale")
	fit.Parent = canvas
	local function refit()
		fit.Scale = bb.AbsoluteSize.X / 230
	end
	bb:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
	task.defer(refit)
	local box = Theme.box(canvas, P.white, 16, { Size = UDim2.new(1, 0, 1, 0) })
	local boxStroke = box:FindFirstChildOfClass("UIStroke")
	if boxStroke then
		boxStroke.Color = Color3.fromHex(e.accent)
	end
	local title = Theme.box(box, Color3.fromHex(if egg == 1 then "#4CD964" else e.color), 12, { Size = UDim2.new(1, -12, 0, 34), Position = UDim2.fromOffset(6, 6) })
	Theme.label(title, e.name, { Size = UDim2.new(1, -8, 1, -6), Position = UDim2.fromOffset(4, 3) })
	local price = Theme.label(box, "", { Name = "Price", Size = UDim2.new(1, -12, 0, 30), Position = UDim2.fromOffset(6, 42), TextColor3 = P.money })
	-- odds chips
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, -12, 0, 34)
	row.Position = UDim2.fromOffset(6, 78)
	row.Parent = box
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	l.Padding = UDim.new(0, 3)
	l.Parent = row
	for _, o in PM.eggOdds(egg) do
		local chip = Theme.box(row, Theme.Rarity[o.rarity], 8, { Size = UDim2.fromOffset(52, 32) })
		local pct = if o.percent >= 10 then tostring(math.floor(o.percent + 0.5)) else tostring(math.floor(o.percent * 10 + 0.5) / 10)
		Theme.label(chip, pct .. "%", { Size = UDim2.new(1, -4, 1, -6), Position = UDim2.fromOffset(2, 3) })
	end
	local function refresh()
		if e.product then
			local item = Products.get("products", e.product)
			price.Text = utf8.char(0xE002) .. " " .. tostring(if item then item.price else "?")
			price.TextColor3 = P.lime
			return
		end
		local stage = math.max(1, Attr.num(player, "Stages", 1))
		local cost = PM.eggPrice(stage, egg)
		-- (critic: "$16.8T" means nothing next to a huge balance) also say it in minutes of income
		local inc = Attr.num(player, "Income", 0)
		local mins = if inc > 0 then math.max(1, math.ceil(cost / inc / 60)) else nil
		price.Text = "$" .. Format.abbrev(cost) .. (if mins then (if mins < 120 then "  ·  " .. mins .. " min" else "  ·  " .. math.floor(mins / 60) .. " h") else "")
	end
	refresh()
	player:GetAttributeChangedSignal("Stages"):Connect(refresh)
	player:GetAttributeChangedSignal("Income"):Connect(refresh)
	bb.Parent = stand
end

function EggHatch.start()
	gui = Instance.new("ScreenGui")
	gui.Name = "EggHatch"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 60
	gui.Parent = player:WaitForChild("PlayerGui")
	Net.listen("PetHatched", function(egg: number, id: number, s: number, r: number, m: number)
		table.insert(queue, { egg, id, s, r, m })
		pump()
	end)
	Net.listen("PetMerged", function(_id: number, s: number, r: number, t: number, m: number)
		Sound.play("level", 1.2, 2, 0.2)
		local hud = require(script.Parent.Hud) :: any
		hud.titleCard("MERGED!", PM.name({ id = 0, s = s, r = r, t = t, m = m }), Theme.Rarity[r])
	end)
	-- signs over the egg stands on the plaza (World > Hub > EggPodium)
	task.spawn(function()
		for _ = 1, 20 do
			local pod = workspace:FindFirstChild("EggPodium", true)
			if pod then
				for _, d in pod:GetChildren() do
					if d:IsA("Model") and d:GetAttribute("Egg") ~= nil then
						signFor(d)
					end
				end
			end
			task.wait(3)
		end
	end)
end

-- Studio: play a hatch without buying (the UI audit and captures)
EggHatch.preview = function(egg: number, s: number, r: number, m: number)
	table.insert(queue, { egg, 0, s, r, m })
	pump()
end

return EggHatch

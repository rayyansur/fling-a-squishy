--!strict
-- Buy buttons and building (DESIGN "Feel": buy button, can't afford): a hologram over each pad
-- shows the item and its price in the colour of what it builds, affordable pads light up and
-- bob, new buttons rise out of the floor, a bought machine assembles itself part by part with
-- a ka-ching and a dust puff, and a pad you can't afford yet bonks and shakes its hologram.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Attr = require(ReplicatedStorage.Shared.Util.Attr)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Theme = require(ReplicatedStorage.Shared.Theme)
local Net = require(ReplicatedStorage.Kit.Net)
local Sound = require(script.Parent.Sound)
local Fx = require(script.Parent.Fx)
local Holo = require(script.Parent.Holo)

local P = Theme.Palette
local F = Config.Factory

local Buttons = {}
local player = Players.LocalPlayer

type Tracked = { model: Model, pad: BasePart, glow: BasePart?, beam: BasePart?, rest: CFrame, sign: Holo.Sign?, color: Color3, born: number }
local tracked: { [Model]: Tracked } = {}

local function myPlot(): Instance?
	local i = player:GetAttribute("PlotIndex")
	local plots = workspace:FindFirstChild("Plots")
	return plots and i and plots:FindFirstChild("Plot" .. i)
end

local titles: { [string]: string } = {} -- pad id -> what it builds (for the "NEW!" banner)

local function track(b: Instance, animate: boolean)
	if not b:IsA("Model") or tracked[b] then
		return
	end
	titles[b.Name] = Attr.str(b, "Title")
	local pad = b:WaitForChild("Pad", 5) :: BasePart?
	if not pad then
		return
	end
	local anchor = b:FindFirstChild("HoloAnchor") :: BasePart?
	local hex = Attr.str(b, "Color")
	local color = if hex ~= "" then Color3.fromHex(hex) else pad.Color
	local gate = b:GetAttribute("Gate") == true
	local t: Tracked = {
		model = b,
		pad = pad,
		glow = b:FindFirstChild("Glow") :: BasePart?,
		beam = b:FindFirstChild("Beam") :: BasePart?,
		rest = pad.CFrame,
		sign = if anchor then Holo.make(anchor, Attr.str(b, "Title"), color, if gate then 1.2 else 0.68, true, if gate then 140 else 45, if gate then nil else Attr.str(b, "Effect")) else nil,
		color = color,
		born = os.clock(),
	}
	if t.sign and not gate then
		-- small and well above head height, so it never sits on the player or behind the slingshot's fork
		t.sign.offset = Vector3.new(0, 5, 0)
	end
	tracked[b] = t
	if animate then
		-- rise out of the floor
		for _, d in b:GetDescendants() do
			if d:IsA("BasePart") then
				local goal = d.CFrame
				d.CFrame = goal - Vector3.new(0, 6, 0)
				TweenService:Create(d, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = goal }):Play()
			end
		end
	end
	b.AncestryChanged:Connect(function()
		if not b.Parent then
			tracked[b] = nil
		end
	end)
end

-- a bought machine drops in piece by piece
-- a building: its step models (floor, walls, roof, inside) drop in one after another, each
-- landing with a thump and a puff of dust
local function assembleSteps(model: Instance, steps: { Instance })
	model:SetAttribute("Assembling", true)
	table.sort(steps, function(a, b)
		return Attr.num(a, "Step", 0) < Attr.num(b, "Step", 0)
	end)
	local hidden = {}
	for _, s in steps do
		for _, d in s:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 1
				table.insert(hidden, d)
			end
		end
	end
	for j, s in steps do
		task.delay((j - 1) * 0.8, function()
			local centre, n = Vector3.zero, 0
			for _, d in s:GetDescendants() do
				if d:IsA("BasePart") then
					local goal = d.CFrame
					centre += d.Position
					n += 1
					d.CFrame = goal + Vector3.new(0, 10, 0)
					d.LocalTransparencyModifier = 0
					TweenService:Create(d, TweenInfo.new(0.45, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { CFrame = goal }):Play()
				end
			end
			if n > 0 then
				task.delay(0.3, function()
					Fx.burst("dust", centre / n, P.cream, 14)
					Sound.at("slam", centre / n, 0.9 + j * 0.06, { 10, 60 }, 0.5)
				end)
			end
		end)
	end
	task.delay(#steps * 0.8 + 0.6, function()
		for _, d in hidden do
			d.LocalTransparencyModifier = 0
		end
		model:SetAttribute("Assembling", nil)
	end)
end

-- a buy is an event (critic's 10-list #1): the camera cuts to the new machine while it drops in,
-- a "NEW!" banner names it, then the view returns. Never during a throw, the fly-over or a
-- burst of buys (Buy All).
local lastCut = 0
local function buyCut(model: Instance, dur: number)
	if not model:IsA("Model") or os.clock() - lastCut < 2.5 then
		return
	end
	-- a new player's slingshot: a longer shot over the slingshot and its bowl, through its first net
	local FirstRun = require(script.Parent:WaitForChild("FirstRun")) :: any
	if model.Name == "thrower" and model.Parent and model.Parent.Name == "Stage1" and FirstRun.slingshot() then
		lastCut = os.clock()
		return
	end
	local cam = workspace.CurrentCamera
	if not cam or cam.CameraType ~= Enum.CameraType.Custom then
		return
	end
	lastCut = os.clock()
	player:SetAttribute("BuyCut", true) -- the goal pill steps aside for the banner
	local stage = tonumber(string.match(model.Parent and model.Parent.Name or "", "%d+")) or 1
	local title = titles["s" .. stage .. "_" .. model.Name] or ""
	local st = F.Stages[stage]
	local color = if st then Color3.fromHex(st.color) else P.lemon
	if title ~= "" then
		Fx.banner("NEW!  " .. title, color)
	end
	local bcf, size = model:GetBoundingBox()
	local r = math.min(math.max(size.X, size.Y, size.Z), 40)
	local centre = bcf.Position
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local from = if root then root.Position else cam.CFrame.Position
	local flat = Vector3.new(from.X - centre.X, 0, from.Z - centre.Z)
	local dir = if flat.Magnitude > 1 then flat.Unit else Vector3.new(0, 0, -1)
	local eye = centre + dir * (r * 1.1 + 12) + Vector3.new(0, r * 0.55 + 7, 0)
	local start, fov0 = cam.CFrame, cam.FieldOfView
	cam.CameraType = Enum.CameraType.Scriptable
	TweenService:Create(cam, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.lookAt(eye, centre), FieldOfView = 55 }):Play()
	task.delay(0.4 + math.clamp(dur, 1.2, 2.2), function()
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			player:SetAttribute("BuyCut", nil)
			return
		end
		-- just teleported (the first buy lands as you arrive): back to behind you, not to the old view
		local TeleportCam = require(script.Parent:WaitForChild("TeleportCam")) :: any
		local to = TeleportCam.recent(6) or start
		local back = TweenService:Create(cam, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { CFrame = to, FieldOfView = fov0 })
		back:Play()
		back.Completed:Wait()
		cam.CameraType = Enum.CameraType.Custom
		player:SetAttribute("BuyCut", nil)
	end)
end

local function assemble(model: Instance)
	local steps = {}
	for _, c in model:GetChildren() do
		if Attr.num(c, "Step", 0) > 0 then
			table.insert(steps, c)
		end
	end
	buyCut(model, if #steps > 0 then #steps * 0.8 + 0.4 else 1.2)
	if #steps > 0 then
		assembleSteps(model, steps)
		return
	end
	-- (Works waits for this before it records where moving parts rest)
	model:SetAttribute("Assembling", true)
	local parts = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			table.insert(parts, d)
		end
	end
	table.sort(parts, function(a, b)
		return a.Position.Y < b.Position.Y
	end)
	local centre = Vector3.zero
	for j, p in parts do
		centre += p.Position
		local goal = p.CFrame
		local t0 = p.Transparency
		p.CFrame = goal + Vector3.new(0, 8, 0)
		p.LocalTransparencyModifier = 1
		task.delay(math.min(j * 0.025, 0.8), function()
			p.LocalTransparencyModifier = 0
			TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = goal }):Play()
		end)
	end
	task.delay(math.min(#parts * 0.025, 0.8) + 0.45, function()
		model:SetAttribute("Assembling", nil)
	end)
	if #parts > 0 then
		centre /= #parts
		task.delay(0.4, function()
			Fx.burst("dust", centre, P.cream, 16)
		end)
	end
end

local function watchItems(plot: Instance)
	local items = plot:WaitForChild("Items", 10)
	if not items then
		return
	end
	local function hookStage(f: Instance)
		f.ChildAdded:Connect(function(m)
			if m:IsA("Model") and Attr.num(m, "JustBuilt", 0) > 0 then
				task.defer(assemble, m)
			end
		end)
	end
	for _, f in items:GetChildren() do
		hookStage(f)
	end
	items.ChildAdded:Connect(hookStage)
end

function Buttons.start()
	local function hookPlots()
		local plots = workspace:WaitForChild("Plots", 30)
		if not plots then
			return
		end
		for _, plot in plots:GetChildren() do
			local folder = plot:WaitForChild("Buttons", 10)
			if folder then
				for _, b in folder:GetChildren() do
					task.spawn(track, b, false)
				end
				folder.ChildAdded:Connect(function(b)
					local mine = plot == myPlot()
					task.spawn(track, b, mine)
				end)
			end
		end
	end
	task.spawn(hookPlots)
	task.spawn(function()
		while not myPlot() do
			task.wait(0.5)
		end
		watchItems(myPlot() :: Instance)
	end)

	Net.listen("Bought", function(id: string)
		Sound.play("buy", 1, 3, 0.3, 0.6)
		local stage = tonumber(string.match(id, "^s(%d+)_")) or 1
		-- the very first buy happens as you land on its pad: name it, so it isn't a silent
		-- auto-buy (first-30-seconds critic: "the player didn't choose the slingshot")
		if id == "s1_auto" and Attr.num(player, "Stages", 1) <= 1 then
			local hud = require(script.Parent:WaitForChild("Hud")) :: any
			hud.titleCard("SLINGSHOT BOUGHT!", "It throws squishies. Squeeze them for cash!", P.lime)
			-- a cha-ching you made happen (critic: the first buy was passive)
			Sound.sting("unlock_sting")
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				Fx.burst("coins", root.Position + Vector3.new(0, 2, 0), P.lemon, 30)
				Fx.burst("confetti", root.Position + Vector3.new(0, 3, 0), nil, 40)
				Fx.shockwave(root.Position - Vector3.new(0, 2.5, 0), P.lemon, 12)
			end
		end
	end)
	Net.listen("CantAfford", function(id: string)
		Sound.play("bonk", 1, 2, 0.4)
		local plot = myPlot()
		local folder = plot and plot:FindFirstChild("Buttons")
		local b = folder and folder:FindFirstChild(id) :: Model?
		local t = b and tracked[b]
		local sign = t and t.sign
		if sign then
			task.spawn(function()
				local base = sign.offset
				for j = 1, 6 do
					sign.offset = base + Vector3.new(if j % 2 == 0 then 0.3 else -0.3, 0, 0)
					task.wait(0.04)
				end
				sign.offset = base
			end)
		end
	end)

	-- the guide (critic: "no pointer to the next action"): a bouncing arrow over the cheapest pad
	-- you can afford (the road gate first), and a glowing line to it from you while you're away
	local arrowT = ReplicatedStorage:WaitForChild("GuideArrow", 10)
	local arrow = if arrowT then arrowT:Clone() :: Model else nil
	local beam = Instance.new("Beam")
	beam.Color = ColorSequence.new(P.lime)
	beam.LightEmission = 1
	beam.FaceCamera = true
	beam.Width0, beam.Width1 = 0.6, 0.6
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.5, 0.15), NumberSequenceKeypoint.new(1, 0.1) })
	beam.Segments = 1
	local pin = Instance.new("Part")
	pin.Name = "GuidePin"
	pin.Anchored, pin.CanCollide, pin.CanQuery, pin.CanTouch = true, false, false, false
	pin.Transparency = 1
	pin.Size = Vector3.new(0.2, 0.2, 0.2)
	local pinAt = Instance.new("Attachment")
	pinAt.Parent = pin
	beam.Attachment1 = pinAt
	beam.Parent = pin
	-- a tall light beacon rising from the guided pad and fading upwards (critic: the old glow disc
	-- floated like a UFO when the pad sat above you); it reads from across the yard
	local topAt = Instance.new("Attachment")
	topAt.Position = Vector3.new(0, 45, 0)
	topAt.Parent = pin
	local halo = Instance.new("Beam")
	halo.Name = "GuideBeacon"
	halo.Attachment0, halo.Attachment1 = pinAt, topAt
	halo.Color = ColorSequence.new(P.lime)
	halo.LightEmission = 1
	halo.LightInfluence = 0
	halo.FaceCamera = true
	halo.Segments = 1
	halo.Width0, halo.Width1 = 3.4, 2.2
	halo.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.6, 0.7), NumberSequenceKeypoint.new(1, 1) })
	halo.Parent = pin
	if arrow then
		for _, d in arrow:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
				d.Color = P.lime
				d.Material = Enum.Material.Neon
			end
		end
	end

	-- boards + affordable glow, every frame for the player's own buttons
	RunService.Heartbeat:Connect(function()
		local cash = Attr.num(player, "cash", 0)
		local mine = myPlot()
		local t = os.clock()
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local guide: Model? = nil
		local guidePrice = math.huge
		for b, tr in tracked do
			if b.Parent and b.Parent.Parent == mine then
				local price = Attr.num(b, "Price", math.huge)
				local isGate = b:GetAttribute("Gate") == true
				if cash >= price and (isGate or price < guidePrice) and not (guide and guide:GetAttribute("Gate") == true) then
					guide, guidePrice = b, price
				end
			end
			-- what it does only shows up close (one label each from afar)
			local sign = tr.sign
			if sign and sign.effect and root then
				sign.effect.Visible = (tr.rest.Position - root.Position).Magnitude < 16
			end
		end
		local title = if guide then Attr.str(guide, "Title") else ""
		if player:GetAttribute("GuideTitle") ~= title then
			player:SetAttribute("GuideTitle", title)
		end
		local price = if guide then Attr.num(guide, "Price", 0) else 0
		if player:GetAttribute("GuidePrice") ~= price then
			player:SetAttribute("GuidePrice", price)
		end
		if guide and arrow then
			local tr = tracked[guide]
			local top = tr.rest.Position + Vector3.new(0, 9.2 + math.abs(math.sin(t * 3)) * 1.2, 0)
			arrow:PivotTo(CFrame.new(top) * CFrame.Angles(0, t * 1.5, 0))
			arrow.Parent = workspace
			pin.CFrame = CFrame.new(tr.rest.Position + Vector3.new(0, 1, 0))
			local wob = 0.4 * math.abs(math.sin(t * 3))
			halo.Width0, halo.Width1 = 3.2 + wob, 2 + wob
			halo.Enabled = true
			pin.Parent = workspace
			if root then
				local a = root:FindFirstChild("GuideFrom") :: Attachment?
				if not a then
					local made = Instance.new("Attachment")
					made.Name = "GuideFrom"
					made.Position = Vector3.new(0, -2.2, 0)
					made.Parent = root
					a = made
				end
				beam.Attachment0 = a
				beam.Enabled = (tr.rest.Position - root.Position).Magnitude > 14
			end
		else
			if arrow then
				arrow.Parent = nil
			end
			pin.Parent = nil
		end
		for b, tr in tracked do
			if not b.Parent then
				continue
			end
			local price = Attr.num(b, "Price", 0)
			local own = b.Parent and b.Parent.Parent == mine
			local can = own and cash >= price
			-- from afar only the guided pad and road gates keep their sign (critic: overlapping
			-- holograms crowded the first 30 seconds); the rest show as you walk up
			if tr.sign and own and root then
				-- (the Big Bin pad sits 8.5 studs from the spawn: its sign stacked on the first view)
				local near = (tr.rest.Position - root.Position).Magnitude < 7
				local on = b == guide or b:GetAttribute("Gate") == true or near
				if tr.sign.gui.Enabled ~= on then
					tr.sign.gui.Enabled = on
				end
			end
			local sub = tr.sign and tr.sign.sub
			if sub then
				local text = if not own or can then "$" .. Format.abbrev(price) else "$" .. Format.abbrev(price - cash) .. " more"
				if sub.Text ~= text then
					sub.Text = text
					Holo.tint(sub, if can or not own then P.lime else Color3.fromHex("#DDE3F2"))
				end
			end
			if t - tr.born > 0.6 then
				local glowT = 0.5 + 0.5 * math.sin(t * 5)
				tr.pad.Material = if can then Enum.Material.Neon else Enum.Material.SmoothPlastic
				tr.pad.Color = tr.color
				tr.pad.CFrame = if can then tr.rest + Vector3.new(0, 0.15 + 0.15 * math.sin(t * 5), 0) else tr.rest
				if tr.glow then
					tr.glow.Transparency = if can then 0 else 0.35
				end
				if tr.beam then
					tr.beam.Transparency = if can then 0.72 + 0.1 * glowT else 0.9
				end
			end
		end
	end)
end

return Buttons

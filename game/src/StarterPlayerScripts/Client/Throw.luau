--!strict
-- The manual power throw (DESIGN "Feel": power throw). At your own thrower, hold the mouse (or
-- Space, or the THROW button on phones): you step up behind the fork and the bands stretch back,
-- turning green -> gold -> rainbow with a climbing whoosh and a tighter camera; holding rainbow too long fizzles back to gold. Aim
-- with the cursor on the catch field (a landing ring shows where). Release throws the net; the
-- catch counter ticks up one squishy at a time, rares get a card.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(ReplicatedStorage.Shared.Theme)
local Net = require(ReplicatedStorage.Kit.Net)
local Sound = require(script.Parent.Sound)
local Fx = require(script.Parent.Fx)
local Works = require(script.Parent.Works)
local SquishyModel = require(script.Parent.SquishyModel)

local G = Config.Game
local Map = Config.Map
local F = Config.Factory
local S = Config.Squishies
local P = Theme.Palette

local Throw = {}
local player = Players.LocalPlayer

local TIER_COLORS = { P.lime, P.lemon, P.pink }
local TIER_NAMES = { "", "GOLD!", "RAINBOW!" }

local gui: ScreenGui
local throwButton: TextButton
local counter: TextLabel
local hint: TextLabel

local atStage: number? = nil -- the open stage whose thrower we're standing at
local charging = false
local chargeT0 = 0
local cooldownUntil = 0
local lastTier = 0
local aimRing: Part? = nil
local aimLocal = Vector2.new(0, 0)

------------------------------------------------------------------ where are we
local function myPlot(): number?
	return player:GetAttribute("PlotIndex")
end

local function stageOpen(i: number, k: number): boolean
	local plots = workspace:FindFirstChild("Plots")
	local plot = plots and plots:FindFirstChild("Plot" .. i)
	local items = plot and plot:FindFirstChild("Items")
	local f = items and items:FindFirstChild("Stage" .. k)
	return f ~= nil and f:GetAttribute("Open") == true
end

local function findStage(): number?
	local i = myPlot()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not i or not root then
		return nil
	end
	for k = 1, Map.TerraceCount do
		local p = Map.at(i, k, Map.ThrowPoint[1], 0, Map.ThrowPoint[2])
		local d = root.Position - p
		if Vector3.new(d.X, 0, d.Z).Magnitude <= G.ThrowReach - 1 and math.abs(d.Y) < 9 and stageOpen(i, k) then
			return k
		end
	end
	return nil
end

local function tierOf(hold: number): number
	local cs = G.ChargeStages
	if hold < cs[1] then
		return 0
	elseif hold < cs[2] then
		return 1
	elseif hold < cs[3] then
		return 2
	elseif hold < cs[3] + G.OverchargeAfter then
		return 3
	end
	return 2
end

------------------------------------------------------------------ aim
local function updateAim()
	local i, k = myPlot(), atStage
	if not i or not k then
		return
	end
	local tcf = Map.terraceCFrame(i, k)
	local fx = Map.Field
	local mouse = UserInputService:GetMouseLocation()
	local cam = workspace.CurrentCamera
	local local2: Vector2? = nil
	if cam and UserInputService.MouseEnabled then
		local ray = cam:ViewportPointToRay(mouse.X, mouse.Y)
		-- hit the terrace floor plane
		local up = tcf.UpVector
		local denom = ray.Direction:Dot(up)
		if math.abs(denom) > 1e-4 then
			local t = (tcf.Position - ray.Origin):Dot(up) / denom
			if t > 0 then
				local hit = tcf:PointToObjectSpace(ray.Origin + ray.Direction * t)
				local2 = Vector2.new(hit.X, hit.Z)
			end
		end
	end
	local p2: Vector2 = local2 or Vector2.new((fx.x0 + fx.x1) / 2, (fx.z0 + fx.z1) / 2)
	aimLocal = Vector2.new(math.clamp(p2.X, fx.x0 + Map.AimMargin, fx.x1 - Map.AimMargin), math.clamp(p2.Y, fx.z0 + Map.AimMargin, fx.z1 - Map.AimMargin))
	if aimRing then
		aimRing.CFrame = tcf * CFrame.new(aimLocal.X, 0.2, aimLocal.Y) * CFrame.Angles(0, 0, math.rad(90))
	end
end

------------------------------------------------------------------ charge
-- the band (critic's 10-list #6): two elastic bands from the fork tips to a pouch holding a
-- squishy, pulled back toward you as the charge builds, snapping forward on release
type Band = { pouch: BasePart, sq: Model?, rest: Vector3, back: Vector3, holder: Folder }
local band: Band? = nil

local function makeBand(stage: number): Band?
	local i = myPlot()
	local plots = workspace:FindFirstChild("Plots")
	local node: Instance? = if i and plots then plots:FindFirstChild("Plot" .. i) else nil
	for _, name in { "Items", "Stage" .. stage, "thrower" } do
		node = if node then node:FindFirstChild(name) else nil
	end
	local tips = if node then node:FindFirstChild("Tips", true) else nil
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not tips or not tips:IsA("BasePart") or not root then
		return nil
	end
	local sz = tips.Size
	local axis = if sz.X >= sz.Z then tips.CFrame.RightVector * (sz.X / 2 - 0.5) else tips.CFrame.LookVector * (sz.Z / 2 - 0.5)
	local tipA, tipB = tips.Position + axis, tips.Position - axis
	local rest = (tipA + tipB) / 2
	local flat = Vector3.new(root.Position.X - rest.X, 0, root.Position.Z - rest.Z)
	local back = if flat.Magnitude > 0.1 then flat.Unit else Vector3.new(0, 0, -1)
	local holder = Instance.new("Folder")
	holder.Name = "Band"
	holder.Parent = workspace
	local pouch = Instance.new("Part")
	pouch.Name = "Pouch"
	pouch.Shape = Enum.PartType.Ball
	pouch.Anchored, pouch.CanCollide, pouch.CanQuery, pouch.CanTouch = true, false, false, false
	pouch.Size = Vector3.new(1.7, 1.7, 1.7)
	pouch.Color = Color3.fromHex("#FF4FA3")
	pouch.Material = Enum.Material.SmoothPlastic
	pouch.CFrame = CFrame.new(rest)
	pouch.Parent = holder
	for _, tip in { tipA, tipB } do
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Transparency = 1
		p.Size = Vector3.new(0.2, 0.2, 0.2)
		p.CFrame = CFrame.new(tip)
		p.Parent = holder
		local a0 = Instance.new("Attachment")
		a0.Parent = p
		local a1 = Instance.new("Attachment")
		a1.Parent = pouch
		local bm = Instance.new("Beam")
		bm.Attachment0, bm.Attachment1 = a0, a1
		bm.Width0, bm.Width1 = 0.6, 0.42 -- chunky, to suit the bigger slingshot
		bm.Color = ColorSequence.new(Color3.fromHex("#FF4FA3"))
		bm.Transparency = NumberSequence.new(0)
		bm.LightInfluence = 0.6
		bm.FaceCamera = true
		bm.Segments = 1
		bm.Parent = pouch
	end
	local sq: Model? = nil
	local t = S.Types[stage]
	if t and t.subs and t.subs[1] then
		local m = SquishyModel.new(t.subs[1].id, 1.7)
		m.Parent = holder
		sq = m
	end
	local out: Band = { pouch = pouch :: BasePart, sq = sq, rest = rest, back = back, holder = holder }
	return out
end

local function setBand(u: number)
	local b = band
	if not b then
		return
	end
	-- pulled back and a little down, with a tremble at full power
	local shake = if u >= 1 then Vector3.new((math.random() - 0.5) * 0.15, (math.random() - 0.5) * 0.15, 0) else Vector3.zero
	-- straight back is straight at the camera (critic: "the pull-back isn't visible"): pull back and
	-- out to the camera's right, so the stretch shows on screen
	local cam = workspace.CurrentCamera
	local side = if cam then Vector3.new(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z) else Vector3.zero
	local dir = b.back + (if side.Magnitude > 0.01 then side.Unit * 0.8 else Vector3.zero)
	dir = if dir.Magnitude > 0.01 then dir.Unit else b.back
	local p = b.rest + dir * (1.2 + 4.5 * u) - Vector3.new(0, 1.2 * u, 0) + shake
	b.pouch.CFrame = CFrame.lookAt(p, b.rest)
	-- the bands thicken and take the charge tier's colour as the power builds
	local tier = tierOf(u * G.ChargeStages[3])
	local bandColor = if tier > 0 then TIER_COLORS[tier] else Color3.fromHex("#FF4FA3")
	for _, bm in b.pouch:GetChildren() do
		if bm:IsA("Beam") then
			bm.Width0, bm.Width1 = 0.45 + 0.35 * u, 0.3 + 0.3 * u
			bm.Color = ColorSequence.new(bandColor)
		end
	end
	b.pouch.Color = bandColor
	local sq = b.sq
	if sq then
		SquishyModel.place(sq, CFrame.lookAt(p + Vector3.new(0, 0.5, 0), b.rest), 1 - 0.15 * u, 1.7)
	end
end

local function releaseBand(fired: boolean)
	local b = band
	band = nil
	if not b then
		return
	end
	if not fired then
		b.holder:Destroy()
		return
	end
	local sq = b.sq
	if sq then
		sq:Destroy() -- the squishy leaves in the net
	end
	-- the pouch whips forward past rest and springs back
	task.spawn(function()
		local from = b.pouch.Position
		local over = b.rest - b.back * 2.2
		local t0 = os.clock()
		while os.clock() - t0 < 0.35 and b.pouch.Parent do
			local t = os.clock() - t0
			local p = if t < 0.06 then from:Lerp(over, t / 0.06) else over:Lerp(b.rest, 1 - math.exp(-(t - 0.06) * 14) * math.cos((t - 0.06) * 30))
			b.pouch.CFrame = CFrame.new(p)
			task.wait()
		end
		b.holder:Destroy()
	end)
end

------------------------------------------------------------------ throw animation
-- the avatar pulls the band back while you charge, holds at full draw, and follows through on
-- release (critic: "no wind-up or thrower motion"). Kit.Anims.throw is "" until CI uploads it.
local animsMod = ReplicatedStorage.Kit:FindFirstChild("Anims")
local Anims: { [string]: string } = if animsMod then require(animsMod :: ModuleScript) :: any else {}
local PULL_AT = 0.95 -- seconds into the clip: full draw, held while charging
local throwTrack: AnimationTrack? = nil
local trackChar: Model? = nil

local function getThrowTrack(): AnimationTrack?
	local id = Anims.throw
	local char = player.Character
	if not id or id == "" or not char then
		return nil
	end
	if trackChar == char and throwTrack then
		return throwTrack
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then
		return nil
	end
	local a = Instance.new("Animation")
	a.AnimationId = id
	local tr = animator:LoadAnimation(a)
	tr.Priority = Enum.AnimationPriority.Action
	tr.Looped = false
	throwTrack, trackChar = tr, char
	return tr
end

local function pullBack()
	local tr = getThrowTrack()
	if not tr then
		return
	end
	tr:Play(0.12, 1, 1)
	task.spawn(function()
		while charging and tr.IsPlaying and tr.TimePosition < PULL_AT do
			task.wait()
		end
		if charging and tr.IsPlaying then
			tr:AdjustSpeed(0) -- hold at full draw
		end
	end)
end

local function letGo(thrown: boolean)
	local tr = throwTrack
	if not tr or not tr.IsPlaying then
		return
	end
	if thrown then
		if tr.TimePosition < PULL_AT * 0.6 then
			tr.TimePosition = PULL_AT * 0.6
		end
		tr:AdjustSpeed(1.5) -- snap through the release and follow-through
	else
		tr:Stop(0.2)
	end
end

local function beginCharge()
	if charging or not atStage or os.clock() < cooldownUntil then
		return
	end
	charging = true
	Players.LocalPlayer:SetAttribute("Charging", true) -- world labels, the pad beam and cards step aside for the throw
	chargeT0 = os.clock()
	lastTier = 0
	-- step up behind the fork, facing the bowl, so the throw cam sees you pull the bands (critic:
	-- the avatar stood anywhere round the stand and the slingshot post hid it)
	local i = myPlot()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if i and root and hum then
		local tcf = Map.terraceCFrame(i, atStage :: number)
		local fx = Map.Field
		local tp = Map.ThrowPoint
		local me = (tcf * CFrame.new(tp[1], 0, tp[2])).Position
		local bowl = (tcf * CFrame.new((fx.x0 + fx.x1) / 2, 0, (fx.z0 + fx.z1) / 2)).Position
		local dir = Vector3.new(bowl.X - me.X, 0, bowl.Z - me.Z).Unit
		-- back from the fork and out toward the throw cam's side, clear of the hopper behind
		local at = me - dir * 2 + Vector3.new(dir.Z, 0, -dir.X) * 3.2
		at = Vector3.new(at.X, root.Position.Y, at.Z)
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.lookAt(at, at + dir)
	end
	Net.send("ThrowBegin", atStage)
	if band then
		releaseBand(false)
	end
	band = makeBand(atStage :: number)
	aimRing = Fx.part("AimRing", Vector3.new(0.2, 6, 6), CFrame.new(), P.white, Enum.PartType.Cylinder)
	local ar = aimRing :: Part
	ar.Material = Enum.Material.Neon
	ar.Transparency = 0.4
	Sound.play("whoosh", 0.9, 4, 0.2, 0.35)
	pullBack()
end

local throwsMade = 0 -- the "Hold to throw!" hint retires after a few throws (critic: it sat there forever)

local function endCharge(cancelled: boolean)
	if not charging then
		return
	end
	charging = false
	Players.LocalPlayer:SetAttribute("Charging", nil)
	if not cancelled then
		throwsMade += 1
		Players.LocalPlayer:SetAttribute("HasThrown", true)
	end
	local hold = os.clock() - chargeT0
	local stage = atStage
	releaseBand(not cancelled and stage ~= nil and tierOf(hold) > 0)
	letGo(not cancelled and stage ~= nil and tierOf(hold) > 0)
	if aimRing then
		aimRing:Destroy()
		aimRing = nil
	end
	local cam = workspace.CurrentCamera
	if cam then
		TweenService:Create(cam, TweenInfo.new(0.35), { FieldOfView = 70 }):Play()
	end
	if cancelled or not stage then
		return
	end
	local tier = tierOf(hold)
	Net.send("ThrowRelease", stage, hold, aimLocal.X, aimLocal.Y)
	if tier == 0 then
		hint.Text = "Hold to charge your throw!"
		hint.Visible = true
		task.delay(1.6, function()
			hint.Visible = false
		end)
		return
	end
	cooldownUntil = os.clock() + G.ThrowCooldown
	Sound.play("launch", 0.9 + tier * 0.1, 2, 0.2, 0.7)
	-- release punch: the view snaps wide as the net leaves, then settles
	if cam then
		local kick = TweenService:Create(cam, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = 74 + 4 * tier })
		kick:Play()
		kick.Completed:Once(function()
			TweenService:Create(cam, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = 70 }):Play()
		end)
	end
	local i = myPlot()
	if i then
		Works.throw(i, stage, aimLocal.X, aimLocal.Y, tier, 99, true)
	end
end

------------------------------------------------------------------ catch counter + rare cards
local cardQueue: { { string } } = {}
local cardBusy = false

local function showCard(sub: string, rarity: number, giant: boolean, new: boolean)
	local info = S.ById[sub]
	local r = S.Rarities[rarity]
	local color = Theme.Rarity[rarity]
	-- a small card that slides in from the right edge (never over the middle of the screen)
	local card = Theme.box(gui, P.white, 16, {
		Name = "RareCard",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 300, 0, 76),
		Size = UDim2.fromOffset(250, 96),
	})
	-- three quarters size: a quick side note, not a takeover
	local cs = Instance.new("UIScale")
	cs.Scale = 0.82
	cs.Parent = card
	local stroke = card:FindFirstChildOfClass("UIStroke") :: UIStroke
	stroke.Color = color
	stroke.Thickness = 5
	-- tinted by its rarity (critic: a plain white card clashed with the candy HUD)
	card.BackgroundColor3 = color:Lerp(P.white, 0.72)
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(P.white, color:Lerp(P.white, 0.45))
	grad.Rotation = 90
	grad.Parent = card
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromOffset(80, 80)
	vp.Position = UDim2.fromOffset(8, 8)
	vp.Parent = card
	local m = SquishyModel.new(sub, 2)
	m:PivotTo(CFrame.new())
	m.Parent = vp
	local vcam = Instance.new("Camera")
	vcam.CFrame = CFrame.lookAt(Vector3.new(0, 0.5, -2.5), Vector3.zero)
	vcam.Parent = vp
	vp.CurrentCamera = vcam
	-- the text rows sit centred beside the picture, with or without the NEW! row
	local rows = if new then 3 else 2
	local y0 = (96 - (rows * 24 + (rows - 1) * 3)) / 2
	local function row(j: number, text: string, color: Color3): TextLabel
		return Theme.label(card, text, {
			Size = UDim2.new(1, -100, 0, 24),
			Position = UDim2.fromOffset(92, y0 + (j - 1) * 27),
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	end
	row(1, string.upper(r.name) .. (if giant then " GIANT" else ""), color)
	local name = row(2, info and info.name or sub, P.ink);
	(name:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	if new then
		row(3, "NEW!", P.lime)
	end
	Sound.play(if rarity >= 3 then "rare" else "pop", 1, 2, 0.3, 0.6)
	TweenService:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(1, -28, 0, 76) }):Play() -- inside the safe area (critic: it clipped the right edge)
	task.wait(if rarity >= Config.UI.RevealFrom then 2.0 else 1.1)
	TweenService:Create(card, TweenInfo.new(0.25), { Position = UDim2.new(1, 300, 0, 76) }):Play()
	task.wait(0.3)
	card:Destroy()
end

local joinedAt = os.clock()
local function pumpCards()
	if cardBusy then
		return
	end
	cardBusy = true
	-- world cards (the slingshot's upgrade card sits top-right in the throw view) step aside while
	-- reveal cards slide in there (they overlapped)
	Players.LocalPlayer:SetAttribute("RareCard", true)
	task.spawn(function()
		while #cardQueue > 0 do
			local c = table.remove(cardQueue, 1) :: { string }
			-- one thing at a time: reveal cards wait for the catch banner and any title card
			local me = Players.LocalPlayer
			-- before your first throw the screen says one thing: "hold to throw" (critic R68: a NEW
			-- card from the auto-thrower crowded the first shot)
			while not me:GetAttribute("HasThrown") and os.clock() - joinedAt < 45 do
				task.wait(0.25)
			end
			local waited = 0
			while (me:GetAttribute("Throwing") or me:GetAttribute("TitleCard")) and waited < 8 do
				waited += task.wait(0.1)
			end
			showCard(c[1], tonumber(c[2]) or 1, c[3] == "1", c[4] == "1")
		end
		cardBusy = false
		Players.LocalPlayer:SetAttribute("RareCard", nil)
	end)
end

local function onCaught(packed: string, manual: boolean)
	local list = {}
	for item in string.gmatch(packed, "[^;]+") do
		local sub, rarity, giant, new = string.match(item, "^([%w_]+):(%d+):(%d):(%d)$")
		if sub then
			table.insert(list, { sub :: string, rarity :: string, giant :: string, new :: string })
		end
	end
	if manual then
		-- one line over the bowl: the power word and the catch ticking up ("PERFECT! x7"); small for
		-- a small catch, bigger as it grows (critic: "CATCH x1!" as a big headline felt like a punishment)
		local tier = math.clamp(tonumber(player:GetAttribute("ThrowTier")) or 1, 1, 3)
		local word = ({ "Nice!", "GREAT!", "PERFECT!" })[tier]
		counter.TextColor3 = ({ P.lime, P.lemon, P.pink })[tier]
		task.spawn(function()
			task.wait(0.38) -- the payout beat, after the hit and the splash (Works.throw)
			counter.Visible = true
			local ui = counter:FindFirstChildOfClass("UIScale") :: UIScale
			for n = 1, #list do
				counter.Text = word .. "  x" .. n
				local size = 0.95 + math.min(n, 8) * 0.06 -- (critic: the tally read small and left fast)
				ui.Scale = size * 1.25
				TweenService:Create(ui, TweenInfo.new(0.12), { Scale = size }):Play()
				Sound.play("chime", 1 + math.min(n, 12) * 0.05, 8, 0.1, 0.4)
				task.wait(math.max(0.05, 0.4 / #list))
			end
			task.wait(1.4)
			counter.Visible = false
		end)
	end
	for _, c in list do
		local rarity = tonumber(c[2]) or 1
		if rarity >= Config.UI.RareCardFrom or c[4] == "1" then
			-- auto catches only card the top tiers and first finds
			-- (critic: a late game full of auto first-finds kept a card on screen; common finds
			-- from auto throwers just light the Dex badge)
			if manual or (c[4] == "1" and rarity >= 3) or rarity >= Config.UI.AutoCardFrom then
				table.insert(cardQueue, c)
			end
		end
	end
	while #cardQueue > 4 do
		table.remove(cardQueue, 1)
	end
	pumpCards()
end

------------------------------------------------------------------ boot
function Throw.start()
	gui = Instance.new("ScreenGui")
	gui.Name = "ThrowUI"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	counter = Theme.label(gui, "", { Name = "Counter", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.17), Size = UDim2.fromOffset(460, 72), TextColor3 = P.lemon, Visible = false })
	local cs = Instance.new("UIScale")
	cs.Parent = counter;
	(counter:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = 4
	hint = Theme.label(gui, "", { Name = "Hint", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -150), Size = UDim2.fromOffset(560, 64), Visible = false })
	Instance.new("UIScale").Parent = hint

	-- the THROW button (phones), only while standing at a thrower
	throwButton = Instance.new("TextButton")
	throwButton.Name = "ThrowButton"
	throwButton.Text = ""
	throwButton.AutoButtonColor = false
	throwButton.AnchorPoint = Vector2.new(1, 1)
	throwButton.Position = UDim2.new(1, -150, 1, -40)
	throwButton.Size = UDim2.fromOffset(110, 110)
	throwButton.BackgroundColor3 = P.coral
	throwButton.Visible = false
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(1, 0)
	tc.Parent = throwButton
	local ts = Instance.new("UIStroke")
	ts.Color = P.ink
	ts.Thickness = 4
	ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ts.Parent = throwButton
	Theme.label(throwButton, "THROW", { Size = UDim2.new(1, -16, 0, 34), Position = UDim2.new(0, 8, 0.5, -17) })
	throwButton.Parent = gui
	throwButton.MouseButton1Down:Connect(beginCharge)
	throwButton.MouseButton1Up:Connect(function()
		endCharge(false)
	end)

	-- the hint over the thrower area
	local standHint = Theme.label(gui, "HOLD SPACE or CLICK to throw!", { Name = "StandHint", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -96), Size = UDim2.fromOffset(520, 40), Visible = false, TextColor3 = P.white })
	do
		-- white on a thick ink outline, gently pulsing (critic: yellow on the wooden floor washed out)
		local st = standHint:FindFirstChildOfClass("UIStroke")
		if st then
			st.Thickness = 4
		end
		local ps = Instance.new("UIScale")
		ps.Parent = standHint
		TweenService:Create(ps, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.07 }):Play()
	end

	-- from the second throw (the first gets the FIRST CATCH card), say where the catch goes (critic: the first minute never says what
	-- the bowl or the money are for)
	local flowHint = Theme.label(gui, "Catches ride the belt to the press: that's your $!", { Name = "FlowHint", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -96), Size = UDim2.fromOffset(560, 34), Visible = false, TextColor3 = P.lemon })
	do
		local st = flowHint:FindFirstChildOfClass("UIStroke")
		if st then
			st.Thickness = 4
		end
	end

	-- mouse + Space (Space is sunk only while at a thrower, so jumping works elsewhere)
	local pressedBy: Enum.UserInputType? = nil
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not atStage then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			pressedBy = input.UserInputType
			beginCharge()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if pressedBy and input.UserInputType == pressedBy then
			pressedBy = nil
			endCharge(false)
		end
	end)
	local spaceBound = false
	local function spaceAction(_name: string, state: Enum.UserInputState, _input: InputObject): Enum.ContextActionResult
		if state == Enum.UserInputState.Begin then
			beginCharge()
		elseif state == Enum.UserInputState.End then
			endCharge(false)
		end
		return Enum.ContextActionResult.Sink
	end

	Net.listen("Caught", onCaught)

	-- the throw cam: standing at a slingshot eases the camera up beside it with the bowl framed in
	-- the middle (the default camera sat behind the fork with the hopper in the way, and the net
	-- was a small thing far off). It lets go as soon as you walk away.
	local camBlend = 0
	local faded: { [BasePart]: boolean } = {}
	RunService:BindToRenderStep("ThrowCam", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		local i, k = myPlot(), atStage
		local want = if i and k then 1 else 0
		camBlend += (want - camBlend) * math.min(1, dt * 4)
		if camBlend < 0.01 or not i or not k then
			for p in faded do
				p.LocalTransparencyModifier = 0
			end
			table.clear(faded)
			return
		end
		local cam = workspace.CurrentCamera
		local tcf = Map.terraceCFrame(i, k)
		local fx = Map.Field
		local tp = Map.ThrowPoint
		local me = (tcf * CFrame.new(tp[1], 0, tp[2])).Position
		local bowl = (tcf * CFrame.new((fx.x0 + fx.x1) / 2, 0, (fx.z0 + fx.z1) / 2)).Position
		local dir = Vector3.new(bowl.X - me.X, 0, bowl.Z - me.Z).Unit
		local side = Vector3.new(-dir.Z, 0, dir.X)
		-- three-quarter side view (critic: from behind, the post hid the avatar and the hopper filled
		-- the front): you, the fork and the bowl in one line across the screen. The buy pads are on
		-- the far side, so their labels stay in view.
		local eye = me - dir * 6 - side * 19 + Vector3.new(0, 18, 0)
		local look = me + dir * 10 + Vector3.new(0, 2, 0)
		cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(eye, look), camBlend)
		-- fade the zipline pole: it stands right between the throw cam and the bowl
		local now: { [BasePart]: boolean } = {}
		local plot = workspace:FindFirstChild("Plots")
		plot = plot and plot:FindFirstChild("Plot" .. i)
		local items = plot and plot:FindFirstChild("Items")
		local st = items and items:FindFirstChild("Stage" .. k)
		local zip = st and st:FindFirstChild("zipline")
		local pole = zip and zip:FindFirstChild("Pole")
		if pole and pole:IsA("BasePart") then
			now[pole] = true
		end
		for p in faded do
			if not now[p] then
				p.LocalTransparencyModifier = 0
				faded[p] = nil
			end
		end
		for p in now do
			p.LocalTransparencyModifier = 0.8 * camBlend
			faded[p] = true
		end
	end)

	local sinceCheck = 0
	RunService.Heartbeat:Connect(function(dt)
		sinceCheck += dt
		if sinceCheck > 0.2 then
			sinceCheck = 0
			local k = findStage()
			if k ~= atStage then
				if charging then
					endCharge(true)
				end
				atStage = k
				-- pad signs near the slingshot stay quiet while you stand at it (critic: four
				-- labels stacked over the bowl after the first buys)
				Players.LocalPlayer:SetAttribute("AtSling", if k then true else nil)
			end
			local here = atStage ~= nil
			throwButton.Visible = here and UserInputService.TouchEnabled
			standHint.Visible = here and throwsMade < 1 and not charging and os.clock() > cooldownUntil and not UserInputService.TouchEnabled
			flowHint.Visible = here and throwsMade >= 2 and throwsMade <= 4 and not charging and player:GetAttribute("Throwing") ~= true
			if here and not spaceBound then
				spaceBound = true
				ContextActionService:BindActionAtPriority("PowerThrow", spaceAction, false, 3000, Enum.KeyCode.Space)
			elseif not here and spaceBound then
				spaceBound = false
				ContextActionService:UnbindAction("PowerThrow")
			end
		end
		if charging then
			local hold = os.clock() - chargeT0
			local tier = tierOf(hold)
			local cs2 = G.ChargeStages
			local u = math.clamp(hold / cs2[3], 0, 1)
			setBand(u)
			-- one charge read (critic: a foot ring, an edge glow, the bands and a word all showed the
			-- same thing): the bands carry it, and the landing ring on the bowl takes their colour
			if aimRing then
				aimRing.Color = if tier >= 3 then Color3.fromHSV((os.clock() * 1.5) % 1, 0.6, 1) elseif tier >= 1 then TIER_COLORS[tier] else P.white
			end
			updateAim()
			if tier ~= lastTier then
				if tier > lastTier then
					Sound.play("whoosh", 1 + tier * 0.12, 4, 0.1, 0.45)
					if TIER_NAMES[tier] and TIER_NAMES[tier] ~= "" then
						hint.Text = TIER_NAMES[tier]
						hint.TextColor3 = TIER_COLORS[tier]
						hint.Visible = true
						-- the tier word pops in big and settles (critic: small thin text mid-screen)
						local hs = hint:FindFirstChildOfClass("UIScale")
						if hs then
							hs.Scale = 1.7
							TweenService:Create(hs, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
						end
					end
				else
					hint.Text = "Too long! Back to gold"
					hint.TextColor3 = P.white
				end
				lastTier = tier
				local cam = workspace.CurrentCamera
				if cam then
					TweenService:Create(cam, TweenInfo.new(0.3), { FieldOfView = 70 - tier * 3.3 }):Play()
				end
			end
			if tier == 3 then
				local cam = workspace.CurrentCamera
				if cam then
					cam.CFrame *= CFrame.new((math.random() - 0.5) * 0.06, (math.random() - 0.5) * 0.06, 0)
				end
			end
		elseif hint.Visible and hint.Text ~= "Hold to charge your throw!" then
			hint.Visible = false
		end
	end)
end

return Throw

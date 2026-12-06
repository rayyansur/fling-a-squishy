--!strict
-- The upgrade card on throwers and belts (DESIGN "Feel": thrower upgrade). Each machine carries
-- two custom-style prompts on one anchor part: <Kind>Prompt (E, one level) and <Kind>Prompt10
-- (R, ten levels). One card shows both: a stage-coloured level badge, what the next level does,
-- and two buttons that fill while held (0.5 s). On touch, the buttons are the prompts (tap and
-- hold). Prompts on other players' plots stay hidden.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Attr = require(ReplicatedStorage.Shared.Util.Attr)
local FM = require(ReplicatedStorage.Shared.Util.FactoryMath)
local Format = require(ReplicatedStorage.Shared.Util.Format)
local Theme = require(ReplicatedStorage.Shared.Theme)
local Fx = require(script.Parent.Fx)

local P = Theme.Palette
local F = Config.Factory

local UpgradePrompt = {}
local player = Players.LocalPlayer

-- prompt name -> kind, levels per trigger
local SPECS: { [string]: { kind: string, times: number } } = {
	LevelPrompt = { kind = "thrower", times = 1 },
	LevelPrompt10 = { kind = "thrower", times = F.UpgradeBatch },
	BeltPrompt = { kind = "belt", times = 1 },
	BeltPrompt10 = { kind = "belt", times = F.UpgradeBatch },
}

local function plotOf(inst: Instance?): number?
	while inst do
		local i = inst:GetAttribute("PlotIndex")
		if type(i) == "number" then
			return i
		end
		inst = inst.Parent
	end
	return nil
end

local function stageFolder(inst: Instance?): Instance?
	while inst do
		if inst:IsA("Folder") and inst:GetAttribute("Stage") then
			return inst
		end
		inst = inst.Parent
	end
	return nil
end

local function stats(kind: string, stage: number, f: Instance?): (number, string, string, number, number)
	local level = if f then Attr.num(f, if kind == "belt" then "BeltLevel" else "Level", 0) else 0
	if kind == "belt" then
		local base = 0
		if f then
			local bt, sq = Attr.num(f, "BeltTier", 1), Attr.num(f, "SqueezerTier", 1)
			base = math.min(F.BeltRate[bt] or F.BeltRate[1], F.SqueezeRate[sq] or F.SqueezeRate[1])
		end
		local now, nxt = base * FM.lineMult(level), base * FM.lineMult(level + 1)
		local l1 = ("%.2f -> %.2f squishies/s"):format(now, nxt)
		local l2 = ("Line speed x%.2f"):format(FM.lineMult(level))
		return level, l1, l2, FM.beltLevelCost(stage, level), FM.beltLevelCostN(stage, level, F.UpgradeBatch)
	end
	local auto = if f then f:GetAttribute("Auto") == true else false
	local nextCatch, catch = FM.catch(level + 1), FM.catch(level)
	local l1 = if nextCatch > catch then ("Catch %d -> %d"):format(catch, nextCatch) else ("Catch %d"):format(catch)
	if auto then
		l1 ..= ("  ·  every %.1fs"):format(FM.autoInterval(level + 1))
	end
	local m = FM.nextMilestone(level)
	local l2 = if m then ("x%d output at Lv %d"):format(if m % 100 == 0 then 3 else 2, m) else "Luck +0.4% a level"
	return level, l1, l2, FM.levelCost(stage, level), FM.levelCostN(stage, level, F.UpgradeBatch)
end

-- a held button: the fill grows while its prompt is held; tapping/clicking holds the prompt
local function holdButton(parent: Instance, prompt: ProximityPrompt?, key: string, props: { [string]: any })
	local btn = Instance.new("TextButton")
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.BackgroundColor3 = P.lime
	btn.BorderSizePixel = 0
	for k, v in props do
		(btn :: any)[k] = v
	end
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = btn
	local s = Instance.new("UIStroke")
	s.Color = P.ink
	s.Thickness = 3
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = btn
	btn.Parent = parent
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = P.lemon
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.ZIndex = 1
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(0, 12)
	fc.Parent = fill
	fill.Parent = btn
	local keyBox = Theme.box(btn, P.white, 8, { Name = "Key", Size = UDim2.new(0, 26, 0, 26), Position = UDim2.new(0, 6, 0.5, -13), ZIndex = 2 })
	local keyText = Theme.label(keyBox, key, { Size = UDim2.fromScale(1, 1), TextColor3 = P.ink, ZIndex = 3 });
	(keyText:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	local label = Theme.label(btn, "", { Name = "Label", Size = UDim2.new(1, -44, 1, -14), Position = UDim2.fromOffset(38, 7), ZIndex = 2, TextXAlignment = Enum.TextXAlignment.Center })
	if prompt then
		btn.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				prompt:InputHoldBegin()
			end
		end)
		btn.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				prompt:InputHoldEnd()
			end
		end)
	end
	return btn, fill, label, keyText
end

local function build(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType): BillboardGui
	local spec = SPECS[prompt.Name]
	local kind = spec.kind
	local anchor = prompt.Parent :: BasePart
	local ten = anchor:FindFirstChild(prompt.Name .. "10") :: ProximityPrompt?
	local stage = Attr.num(prompt, "Stage", 1)
	local st = F.Stages[stage]
	local color = Color3.fromHex(st.color)
	local touch = inputType == Enum.ProximityPromptInputType.Touch

	local bb = Instance.new("BillboardGui")
	bb.Name = "UpgradeCard"
	-- not AlwaysOnTop: those billboards never showed in Studio's captures (HANDBOOK); lifted clear
	-- of the slingshot instead
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.Size = UDim2.fromOffset(372, 132)
	bb.StudsOffset = Vector3.new(4.5, 6.5, 0) -- to the side, clear of the bowl (critic)
	bb.Adornee = anchor
	bb.ResetOnSpawn = false
	bb.Active = true
	bb.Parent = player:WaitForChild("PlayerGui")
	-- tuck the card away while your own net is in the air so the landing reads (it sat over it)
	-- and keep it hidden until the first throw, so a new player sees one thing: throw
	local isSling = kind == "thrower"
	-- and while a scripted camera (the factory flyover) is away from you: the card stays pinned
	-- by the slingshot and ends up over the cash box at the screen's edge
	local cam = workspace.CurrentCamera
	local function refresh()
		bb.Enabled = cam.CameraType ~= Enum.CameraType.Scriptable and not player:GetAttribute("Throwing") and not player:GetAttribute("Charging") and not player:GetAttribute("TitleCard") and not player:GetAttribute("RareCard") and (not isSling or player:GetAttribute("HasThrown") == true)
	end
	refresh()
	player:GetAttributeChangedSignal("Throwing"):Connect(refresh)
	player:GetAttributeChangedSignal("HasThrown"):Connect(refresh)
	player:GetAttributeChangedSignal("TitleCard"):Connect(refresh)
	player:GetAttributeChangedSignal("Charging"):Connect(refresh)
	player:GetAttributeChangedSignal("RareCard"):Connect(refresh)
	local camConn = cam:GetPropertyChangedSignal("CameraType"):Connect(refresh)
	bb.Destroying:Once(function()
		camConn:Disconnect()
	end)

	local root = Instance.new("Frame")
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = bb
	local scale = Instance.new("UIScale")
	scale.Scale = 0.4
	scale.Parent = root
	TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

	-- the badge: stage colour with the level
	local badge = Theme.box(root, color, 48, { Name = "Badge", Size = UDim2.fromOffset(66, 66), Position = UDim2.fromOffset(0, 0), ZIndex = 3 })
	Theme.label(badge, if kind == "belt" then "BELT" else "LV", { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 7), ZIndex = 4 })
	local lv = Theme.label(badge, "0", { Name = "Level", Size = UDim2.new(1, -12, 0, 32), Position = UDim2.fromOffset(6, 24), ZIndex = 4 })

	-- the card: name, what the next level does, the two buttons
	-- dark panel, white text: reads over bright grass and beams (UI critic)
	local card = Theme.box(root, P.ink, 18, { Name = "Card", Size = UDim2.fromOffset(340, 120), Position = UDim2.fromOffset(32, 12) })
	Theme.label(card, if kind == "belt" then "Belt Speed" else st.thrower, { Size = UDim2.new(1, -52, 0, 24), Position = UDim2.fromOffset(42, 4), TextColor3 = color })
	local l1 = Theme.label(card, "", { Name = "Line1", Size = UDim2.new(1, -52, 0, 21), Position = UDim2.fromOffset(42, 28), TextColor3 = P.white })
	local l2 = Theme.label(card, "", { Name = "Line2", Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(8, 50), TextColor3 = P.lemon })
	for _, l in { l1, l2 } do
		(l:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	end
	-- buttons work by key, click or tap; the key chip shows the key (hidden on touch)
	local pad = inputType == Enum.ProximityPromptInputType.Gamepad
	local one, oneFill, oneLabel, oneKey = holdButton(card, prompt, if pad then "X" else "E", { Name = "One", Size = UDim2.new(0.5, -12, 0, 42), Position = UDim2.fromOffset(8, 72) })
	local tenBtn, tenFill, tenLabel, tenKey = holdButton(card, ten, if pad then "Y" else "R", { Name = "Ten", Size = UDim2.new(0.5, -12, 0, 42), Position = UDim2.new(0.5, 4, 0, 72), BackgroundColor3 = P.sky })
	if touch then
		for _, k in { oneKey, tenKey } do
			(k.Parent :: GuiObject).Visible = false
		end
		for _, l in { oneLabel, tenLabel } do
			l.Size = UDim2.new(1, -12, 1, -8)
			l.Position = UDim2.fromOffset(6, 4)
			l.TextXAlignment = Enum.TextXAlignment.Center
		end
	end

	local holds: { [ProximityPrompt]: number? } = {}
	local conns: { RBXScriptConnection } = {}
	local function watch(pp: ProximityPrompt?)
		if not pp then
			return
		end
		table.insert(conns, pp.PromptButtonHoldBegan:Connect(function()
			holds[pp] = os.clock()
		end))
		table.insert(conns, pp.PromptButtonHoldEnded:Connect(function()
			holds[pp] = nil
		end))
		table.insert(conns, pp.Triggered:Connect(function()
			holds[pp] = nil
			badge.Size = UDim2.fromOffset(80, 80)
			badge.Position = UDim2.fromOffset(-7, -7)
			TweenService:Create(badge, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(66, 66), Position = UDim2.fromOffset(0, 0) }):Play()
			Fx.burst("confetti", anchor.Position, nil, if pp == ten then 30 else 10)
		end))
	end
	watch(prompt)
	watch(ten)

	local function fillOf(pp: ProximityPrompt?): number
		local t0 = pp and holds[pp]
		if not pp or not t0 then
			return 0
		end
		return math.clamp((os.clock() - t0) / math.max(pp.HoldDuration, 0.01), 0, 1)
	end

	table.insert(conns, RunService.RenderStepped:Connect(function()
		local f = stageFolder(anchor)
		local level, a, b, cost1, cost10 = stats(kind, stage, f)
		lv.Text = Format.abbrev(level)
		l1.Text, l2.Text = a, b
		local cash = Attr.num(player, "cash", 0)
		oneLabel.Text = "+1 · $" .. Format.abbrev(cost1)
		tenLabel.Text = "+10 · $" .. Format.abbrev(cost10)
		one.BackgroundColor3 = if cash >= cost1 then P.lime else P.grey
		tenBtn.BackgroundColor3 = if cash >= cost10 then P.sky else P.grey
		oneFill.Size = UDim2.fromScale(fillOf(prompt), 1)
		tenFill.Size = UDim2.fromScale(fillOf(ten), 1)
	end))
	bb.Destroying:Connect(function()
		for _, c in conns do
			c:Disconnect()
		end
	end)
	return bb
end

-- every upgrade prompt draws with our UI (set here too: the place file can lose the style)
local function claim(inst: Instance)
	if inst:IsA("ProximityPrompt") and SPECS[inst.Name] then
		inst.Style = Enum.ProximityPromptStyle.Custom
	end
end

function UpgradePrompt.start()
	local plots = workspace:WaitForChild("Plots")
	for _, d in plots:GetDescendants() do
		claim(d)
	end
	plots.DescendantAdded:Connect(claim)

	local open: { [Instance]: BillboardGui } = {} -- anchor part -> card
	ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType)
		local spec = SPECS[prompt.Name]
		if not spec then
			return
		end
		claim(prompt)
		if plotOf(prompt) ~= player:GetAttribute("PlotIndex") then
			prompt.Enabled = false -- someone else's machine: no prompt here (local only)
			return
		end
		if spec.times ~= 1 then
			return -- the x10 prompt shares its x1 prompt's card
		end
		local anchor = prompt.Parent :: Instance
		if open[anchor] then
			open[anchor]:Destroy()
		end
		open[anchor] = build(prompt, inputType)
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
		local spec = SPECS[prompt.Name]
		if not spec or spec.times ~= 1 then
			return
		end
		local anchor = prompt.Parent :: Instance
		local bb = anchor and open[anchor]
		if bb then
			open[anchor] = nil
			bb:Destroy()
		end
	end)
end

return UpgradePrompt

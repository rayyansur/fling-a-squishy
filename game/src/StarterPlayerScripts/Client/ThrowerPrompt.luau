--!strict
-- The thrower upgrade prompt (DESIGN "Feel": thrower upgrade): a custom ProximityPrompt UI.
-- A round stage-coloured badge with the level, a ring of dots that fills around the E key while
-- it's held (0.5 s), the next level's stats and its price. Prompts on other players' plots are
-- hidden.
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
local Net = require(ReplicatedStorage.Kit.Net)
local Fx = require(script.Parent.Fx)

local P = Theme.Palette
local F = Config.Factory

local ThrowerPrompt = {}
local player = Players.LocalPlayer

local DOTS = 12

local function plotOf(prompt: ProximityPrompt): number?
	local inst: Instance? = prompt
	while inst do
		local i = inst:GetAttribute("PlotIndex")
		if type(i) == "number" then
			return i
		end
		inst = inst.Parent
	end
	return nil
end

local function stageFolder(prompt: ProximityPrompt): Instance?
	local inst: Instance? = prompt
	while inst do
		if inst:IsA("Folder") and inst:GetAttribute("Stage") then
			return inst
		end
		inst = inst.Parent
	end
	return nil
end

local function statsText(stage: number, level: number, auto: boolean): (string, string)
	local nextCatch, catch = FM.catch(level + 1), FM.catch(level)
	local line1 = if nextCatch > catch then ("Catch %d -> %d"):format(catch, nextCatch) else ("Catch %d"):format(catch)
	if auto then
		line1 ..= ("  ·  every %.1fs"):format(FM.autoInterval(level + 1))
	end
	local m = FM.nextMilestone(level)
	local line2 = if m then ("x%d output at Lv %d"):format(if m % 100 == 0 then 3 else 2, m) else "Max milestones!"
	return line1, line2
end

local function build(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType): BillboardGui
	local stage = Attr.num(prompt, "Stage", 1)
	local st = F.Stages[stage]
	local color = Color3.fromHex(st.color)
	local bb = Instance.new("BillboardGui")
	bb.Name = "ThrowerPromptUI"
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Size = UDim2.fromOffset(300, 150)
	bb.StudsOffset = Vector3.new(0, 1.5, 0)
	bb.Adornee = prompt.Parent :: any
	bb.ResetOnSpawn = false
	bb.Parent = player:WaitForChild("PlayerGui")

	local root = Instance.new("Frame")
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = bb
	local scale = Instance.new("UIScale")
	scale.Scale = 0.4
	scale.Parent = root
	TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

	-- the badge: a round stage-coloured disc with the level
	local badge = Theme.box(root, color, 60, { Name = "Badge", Size = UDim2.fromOffset(96, 96), Position = UDim2.fromOffset(0, 27) })
	Theme.label(badge, "LV", { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 10) })
	local lv = Theme.label(badge, "0", { Name = "Level", Size = UDim2.new(1, -10, 0, 46), Position = UDim2.fromOffset(5, 32) })
	-- the key + fill ring
	local keyBox = Theme.box(badge, P.white, 14, { Name = "Key", Size = UDim2.fromOffset(34, 34), Position = UDim2.new(1, -24, 1, -24) })
	local keyText = Theme.label(keyBox, if inputType == Enum.ProximityPromptInputType.Touch then "TAP" else "E", { Size = UDim2.fromScale(1, 1), TextColor3 = P.ink });
	(keyText:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	local dots: { Frame } = {}
	for j = 1, DOTS do
		local a = (j - 1) / DOTS * math.pi * 2 - math.pi / 2
		local d = Theme.box(badge, P.white, 8, { Size = UDim2.fromOffset(12, 12), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, math.cos(a) * 56, 0.5, math.sin(a) * 56), BackgroundTransparency = 0.5 })
		table.insert(dots, d)
	end

	-- the card: name, next stats, price
	local card = Theme.box(root, P.white, 18, { Name = "Card", Size = UDim2.fromOffset(196, 112), Position = UDim2.fromOffset(104, 19) })
	local title = Theme.label(card, st.thrower, { Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 4), TextColor3 = color })
	local l1 = Theme.label(card, "", { Name = "Line1", Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(8, 32), TextColor3 = P.ink })
	local l2 = Theme.label(card, "", { Name = "Line2", Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(8, 54), TextColor3 = P.orange })
	for _, l in { l1, l2 } do
		(l:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	end
	local price = Theme.box(card, P.lime, 12, { Name = "Price", Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 76) })
	local priceText = Theme.label(price, "", { Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2) })

	local holding = 0.0
	local holdStart: number? = nil
	local conns: { RBXScriptConnection } = {}
	table.insert(conns, prompt.PromptButtonHoldBegan:Connect(function()
		holdStart = os.clock()
	end))
	table.insert(conns, prompt.PromptButtonHoldEnded:Connect(function()
		holdStart = nil
	end))
	table.insert(conns, prompt.Triggered:Connect(function()
		holdStart = nil
		-- hop + spark burst on the badge
		badge.Size = UDim2.fromOffset(110, 110)
		badge.Position = UDim2.fromOffset(-7, 20)
		TweenService:Create(badge, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(96, 96), Position = UDim2.fromOffset(0, 27) }):Play()
		local part = prompt.Parent :: BasePart
		Fx.burst("confetti", part.Position, nil, 10)
	end))
	table.insert(conns, RunService.RenderStepped:Connect(function()
		local f = stageFolder(prompt)
		local level = if f then Attr.num(f, "Level", 0) else 0
		local auto = if f then f:GetAttribute("Auto") == true else false
		lv.Text = tostring(level)
		local a, b = statsText(stage, level, auto)
		l1.Text, l2.Text = a, b
		local cost = FM.levelCost(stage, level)
		local cash = Attr.num(player, "cash", 0)
		priceText.Text = "$" .. Format.abbrev(cost)
		price.BackgroundColor3 = if cash >= cost then P.lime else P.grey
		holding = if holdStart then math.clamp((os.clock() - holdStart) / math.max(prompt.HoldDuration, 0.01), 0, 1) else 0
		local lit = math.floor(holding * DOTS + 0.5)
		for j, d in dots do
			d.BackgroundTransparency = if j <= lit then 0 else 0.5
			d.BackgroundColor3 = if j <= lit then P.lemon else P.white
		end
	end))
	bb.Destroying:Connect(function()
		for _, c in conns do
			c:Disconnect()
		end
	end)
	return bb
end

function ThrowerPrompt.start()
	local open: { [ProximityPrompt]: BillboardGui } = {}
	ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
		if prompt.Name ~= "LevelPrompt" then
			return
		end
		if plotOf(prompt) ~= player:GetAttribute("PlotIndex") then
			prompt.Enabled = false -- someone else's thrower: no prompt here (local only)
			return
		end
		if open[prompt] then
			open[prompt]:Destroy()
		end
		open[prompt] = build(prompt, inputType)
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt)
		local bb = open[prompt]
		if bb then
			open[prompt] = nil
			bb:Destroy()
		end
	end)
end

return ThrowerPrompt

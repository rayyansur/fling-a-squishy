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

local function track(b: Instance, animate: boolean)
	if not b:IsA("Model") or tracked[b] then
		return
	end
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
		sign = if anchor then Holo.make(anchor, Attr.str(b, "Title"), color, if gate then 1.2 else 0.7, true, if gate then 140 else 55, if gate then nil else Attr.str(b, "Effect")) else nil,
		color = color,
		born = os.clock(),
	}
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

local function assemble(model: Instance)
	local steps = {}
	for _, c in model:GetChildren() do
		if Attr.num(c, "Step", 0) > 0 then
			table.insert(steps, c)
		end
	end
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
				for j = 1, 6 do
					sign.offset = Vector3.new(if j % 2 == 0 then 0.3 else -0.3, 0, 0)
					task.wait(0.04)
				end
				sign.offset = Vector3.zero
			end)
		end
	end)

	-- boards + affordable glow, every frame for the player's own buttons
	RunService.Heartbeat:Connect(function()
		local cash = Attr.num(player, "cash", 0)
		local mine = myPlot()
		local t = os.clock()
		for b, tr in tracked do
			if not b.Parent then
				continue
			end
			local price = Attr.num(b, "Price", 0)
			local own = b.Parent and b.Parent.Parent == mine
			local can = own and cash >= price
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

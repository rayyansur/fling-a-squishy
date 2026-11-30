--!strict
-- Buy buttons and building (DESIGN "Feel": buy button, can't afford): boards show the item and
-- its price, affordable pads glow lime and bob, new buttons rise out of the floor, a bought
-- machine assembles itself part by part with a ka-ching and a dust puff, and a pad you can't
-- afford yet bonks and shakes its board.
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

local P = Theme.Palette
local F = Config.Factory

local Buttons = {}
local player = Players.LocalPlayer

type Tracked = { model: Model, pad: BasePart, rest: CFrame, name: TextLabel?, cost: TextLabel?, board: BasePart?, born: number }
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
	local board = b:FindFirstChild("Board") :: BasePart?
	local sg = board and board:FindFirstChild("Price")
	local t: Tracked = {
		model = b,
		pad = pad,
		rest = pad.CFrame,
		name = sg and sg:FindFirstChild("Name") :: TextLabel?,
		cost = sg and sg:FindFirstChild("Cost") :: TextLabel?,
		board = board,
		born = os.clock(),
	}
	if t.name then
		t.name.Text = Attr.str(b, "Title")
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
local function assemble(model: Instance)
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
		if t and t.board then
			local board = t.board
			local rest = board.CFrame
			task.spawn(function()
				for j = 1, 6 do
					board.CFrame = rest * CFrame.new((if j % 2 == 0 then 0.25 else -0.25), 0, 0)
					task.wait(0.04)
				end
				board.CFrame = rest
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
			if tr.cost then
				local text = if not own or can then "$" .. Format.abbrev(price) else "$" .. Format.abbrev(price - cash) .. " more"
				if tr.cost.Text ~= text then
					tr.cost.Text = text
				end
				tr.cost.TextColor3 = if can then Color3.fromHex("#3E9E4A") else Color3.fromHex("#8C96B8")
			end
			if t - tr.born > 0.6 then
				if can then
					tr.pad.Color = P.lime
					tr.pad.Material = Enum.Material.Neon
					tr.pad.CFrame = tr.rest + Vector3.new(0, 0.15 + 0.15 * math.sin(t * 5), 0)
				else
					local stage = Attr.num(b, "Stage", 1)
					tr.pad.Color = Color3.fromHex(F.Stages[stage].color)
					tr.pad.Material = Enum.Material.SmoothPlastic
					tr.pad.CFrame = tr.rest
				end
			end
		end
	end)
end

return Buttons

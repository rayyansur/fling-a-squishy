--!strict
-- The road up the hill builds itself (DESIGN "Feel", stage unlock): when one of your gates opens
-- after you've joined, its road pieces (BuildOrder) drop into place one after another with a dust
-- puff, from the foot of the climb to the end of the next street. Purely local: the server has
-- already made the road solid.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)

local player = Players.LocalPlayer

local RoadBuild = {}

local STEP = 0.07 -- seconds between pieces
local DROP = 5 -- studs each piece falls

local joinedAt = os.clock()

local function build(gate: Instance)
	local groups: { [number]: { BasePart } } = {}
	local last = 0
	for _, d in gate:GetDescendants() do
		local n = d:GetAttribute("BuildOrder")
		if d:IsA("BasePart") and type(n) == "number" then
			groups[n] = groups[n] or {}
			table.insert(groups[n], d)
			last = math.max(last, n)
			d.LocalTransparencyModifier = 1
		end
	end
	for n = 1, last do
		local g = groups[n]
		if g then
			task.delay((n - 1) * STEP, function()
				for _, p in g do
					local final = p.CFrame
					p.CFrame = final + Vector3.new(0, DROP, 0)
					p.LocalTransparencyModifier = 0
					TweenService:Create(p, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = final }):Play()
				end
				if n % 3 == 1 then
					Fx.burst("dust", g[1].Position, nil, 6)
					Sound.play("pop", 0.8 + (n / last) * 0.6, 4, 0.3, 0.35)
				end
			end)
		end
	end
end

local function watch(plot: Instance)
	for _, gate in plot:GetChildren() do
		if gate:GetAttribute("GateFor") then
			gate:GetAttributeChangedSignal("Open"):Connect(function()
				local mine = player:GetAttribute("PlotIndex") == plot:GetAttribute("PlotIndex")
				if gate:GetAttribute("Open") == true and mine and os.clock() - joinedAt > 4 then
					build(gate)
				end
			end)
		end
	end
end

function RoadBuild.start()
	local plots = workspace:WaitForChild("Plots")
	for _, plot in plots:GetChildren() do
		watch(plot)
	end
end

return RoadBuild

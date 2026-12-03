--!strict
-- Role labels over your own factory line (critic: "the pipeline cannot be read at a glance"):
-- "1 HOPPER", "2 BELT", "3 SQUEEZE = $" float by each stage's hopper, belt and press, numbered
-- in the order a squishy travels. Only near (they fade out with distance) and only your own yards,
-- so the overview stays clean. Upgraders already carry their own "x" signs.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Map = (require(ReplicatedStorage.Shared.Config) :: any).Map

local Holo = require(script.Parent.Holo)

local RoleLabels = {}

local player = Players.LocalPlayer

-- every live label: hidden up close (the hopper stands beside the slingshot) and while throwing
local signs: { [BasePart]: BillboardGui } = {}
local NEAR = 28

-- family prefix -> label and colour, in travel order
local ROLES = {
	{ prefix = "store", text = "1  HOPPER", color = Color3.fromHex("#7FE3FF") },
	{ prefix = "belt", text = "2  BELT", color = Color3.fromHex("#FFE45C") },
	{ prefix = "sqz", text = "3  SQUEEZE = $", color = Color3.fromHex("#8CFF6B"), front = true },
}

local function roleOf(name: string): (number?, number?)
	for i, r in ROLES do
		local tier = string.match(name, "^" .. r.prefix .. "(%d+)$")
		if tier then
			return i, tonumber(tier)
		end
	end
	return nil, nil
end

-- one label per role per stage, over the highest tier built
local function watchStage(stage: Instance, plotIndex: number)
	local k = tonumber(string.match(stage.Name, "%d+")) or 1
	local anchors: { [number]: BasePart } = {}
	local function refresh()
		for i in ROLES do
			local best: Model?, bestTier = nil, 0
			for _, c in stage:GetChildren() do
				local ri, tier = roleOf(c.Name)
				if ri == i and tier and tier > bestTier and c:IsA("Model") then
					best, bestTier = c, tier
				end
			end
			local a = anchors[i]
			if not best then
				if a then
					a:Destroy()
					anchors[i] = nil
				end
				continue
			end
			local cf, size = best:GetBoundingBox()
			-- at most ~22 studs over the machine's base: a tall press put its label up among the
			-- press's own "+$" pops
			local base = cf.Position.Y - size.Y / 2
			local top = Vector3.new(cf.Position.X, base + math.min(size.Y + 2.5, 22), cf.Position.Z)
			if (ROLES[i] :: any).front then
				-- a tall press hides a label over it (and an always-on-top one never shows in
				-- captures): stand it in front, on the walkway side, at head height
				local tcf = Map.plotCFrame(plotIndex) * Map.terraceLocal(k)
				local lp = tcf:PointToObjectSpace(cf.Position)
				local half = math.max(size.X, size.Z) / 2
				local z = math.max(Map.WalkwayZ - 3, lp.Z - half - 1.5)
				top = tcf:PointToWorldSpace(Vector3.new(lp.X, base - tcf.Position.Y + 8, z))
			end
			if not a then
				local p = Instance.new("Part")
				p.Name = "RoleAnchor"
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
				p.Transparency = 1
				p.Size = Vector3.new(0.2, 0.2, 0.2)
				p.Parent = stage
				local sign = Holo.make(p, ROLES[i].text, ROLES[i].color, 0.75, false, 130)
				signs[p] = sign.gui
				p.Destroying:Connect(function()
					signs[p] = nil
				end)
				anchors[i] = p
				a = p
			end
			(a :: BasePart).CFrame = CFrame.new(top)
		end
	end
	local pending = false
	local function soon()
		if pending then
			return
		end
		pending = true
		-- machines assemble piece by piece: measure once the parts have landed
		task.delay(2.5, function()
			pending = false
			if stage.Parent then
				refresh()
			end
		end)
	end
	stage.ChildAdded:Connect(function(c)
		if roleOf(c.Name) then
			soon()
		end
	end)
	stage.ChildRemoved:Connect(function(c)
		if roleOf(c.Name) then
			soon()
		end
	end)
	soon()
end

function RoleLabels.start()
	RunService.Heartbeat:Connect(function()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local busy = player:GetAttribute("Charging") == true or player:GetAttribute("Throwing") == true
		local at = cam.CFrame.Position
		for p, gui in signs do
			gui.Enabled = not busy and (p.Position - at).Magnitude > NEAR
		end
	end)
	local idx = player:GetAttribute("PlotIndex")
	while idx == nil do
		player:GetAttributeChangedSignal("PlotIndex"):Wait()
		idx = player:GetAttribute("PlotIndex")
	end
	local plots = workspace:WaitForChild("Plots")
	local plot = plots:WaitForChild("Plot" .. tostring(idx))
	local items = plot:WaitForChild("Items")
	for _, s in items:GetChildren() do
		if string.match(s.Name, "^Stage%d+$") then
			watchStage(s, idx :: number)
		end
	end
	items.ChildAdded:Connect(function(s)
		if string.match(s.Name, "^Stage%d+$") then
			watchStage(s, idx :: number)
		end
	end)
end

return RoleLabels

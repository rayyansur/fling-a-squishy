--!strict
-- Chevron lights along your own factory lines (critic's 10-list #10, and "late-stage factories
-- are unreadable: make the belt the visual spine"): a row of lemon ">" marks beside every belt
-- lane, pointing the way squishies travel, with a light running down them towards the press.
-- Client only, your own plot only, so the place's part budget never sees them.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Chevrons = {}

local COLOR = Color3.fromHex("#FFE45C")
local SPACING = 6
local RANGE = 170

type Chev = { arms: { BasePart }, d: number, at: Vector3 }
local chevs: { Chev } = {}
local folder: Folder
local seen: { [BasePart]: boolean } = {}
local floorRay = RaycastParams.new()
floorRay.FilterType = Enum.RaycastFilterType.Include

local function arm(cf: CFrame, len: number): BasePart
	local p = Instance.new("Part")
	p.Name = "ChevronArm"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = COLOR
	p.Size = Vector3.new(1.15, 0.12, len) -- bolder (critic R68: "larger chevrons, the flow is hard to read")
	p.CFrame = cf
	p.Parent = folder
	return p
end

-- a lane part runs along its local Z, squishies travelling towards +Z (10_plots: Angles(0, atan2(dx, dz)))
local function addLane(lane: BasePart)
	if seen[lane] then
		return
	end
	seen[lane] = true
	local laneW = lane.Size.X
	local len = lane.Size.Z - laneW
	if len < 3 then
		return
	end
	local n = math.max(1, math.floor(len / SPACING))
	local x = laneW / 2 + 2.8
	-- tip ahead, the two ends behind and out to the sides
	local tip, l, r = Vector3.new(0, 0, 1.5), Vector3.new(-2.1, 0, -0.9), Vector3.new(2.1, 0, -0.9)
	local function armBetween(base: CFrame, a: Vector3, b: Vector3): BasePart
		local wa, wb = base:PointToWorldSpace(a), base:PointToWorldSpace(b)
		return arm(CFrame.lookAt((wa + wb) / 2, wb), (wb - wa).Magnitude + 0.2)
	end
	for j = 0, n - 1 do
		local z = -len / 2 + (j + 0.5) * (len / n)
		local base = lane.CFrame * CFrame.new(x, lane.Size.Y / 2 + 0.05, z)
		-- only on the yard floor: where a lane runs by the yard's edge the row would hang over grass
		local under = workspace:Raycast(base.Position + Vector3.new(0, 3, 0), Vector3.new(0, -6, 0), floorRay)
		if not under or under.Instance.Name == "LineLane" then
			continue
		end
		-- at a corner two legs' rows meet: keep the first
		local crowded = false
		for _, c in chevs do
			if (c.at - base.Position).Magnitude < 4.5 then
				crowded = true
				break
			end
		end
		if crowded then
			continue
		end
		local arms = { armBetween(base, l, tip), armBetween(base, r, tip) }
		table.insert(chevs, { arms = arms, d = z + len / 2, at = base.Position })
	end
end

function Chevrons.start()
	local player = Players.LocalPlayer
	local idx = player:GetAttribute("PlotIndex")
	while idx == nil do
		player:GetAttributeChangedSignal("PlotIndex"):Wait()
		idx = player:GetAttribute("PlotIndex")
	end
	local plot = workspace:WaitForChild("Plots"):WaitForChild("Plot" .. tostring(idx))
	floorRay.FilterDescendantsInstances = { plot }
	folder = Instance.new("Folder")
	folder.Name = "Chevrons"
	folder.Parent = workspace
	for _, d in plot:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "LineLane" then
			addLane(d)
		end
	end
	plot.DescendantAdded:Connect(function(d: Instance)
		if d:IsA("BasePart") and d.Name == "LineLane" then
			local lane: BasePart = d
			task.defer(function()
				addLane(lane)
			end)
		end
	end)
	RunService.Heartbeat:Connect(function()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local at = cam.CFrame.Position
		local t = os.clock()
		for _, c in chevs do
			if (c.at - at).Magnitude > RANGE then
				continue
			end
			-- a light running down the line towards the press
			local ph = (t * 1.1 - c.d / 9) % 1
			local glow = math.max(0, 1 - ph * 3)
			local tr = 0.3 - 0.3 * glow
			for _, a in c.arms do
				a.Transparency = tr
			end
		end
	end)
end

return Chevrons

--!strict
-- Yard life (DESIGN "Map"): models the map marks with attribute Amb move on this client only.
--   Amb = "flutter"  a butterfly: loops round its spot, bobbing and turning
--   Amb = "hop"      a squishy mascot: hops from point to point near its home, squashing on landing
-- Only models near the camera move; the server never sees any of it.
local RunService = game:GetService("RunService")

local Ambient = {}

type Entry = {
	model: Model,
	kind: string,
	home: CFrame,
	ph: number,
	-- hop state
	from: Vector3,
	to: Vector3,
	t0: number,
	dur: number,
	rest: number,
}

local entries: { [Model]: Entry } = {}
local RANGE = 140
local HOP_R = 5

local function add(m: Instance)
	if not m:IsA("Model") or entries[m] then
		return
	end
	local kind = m:GetAttribute("Amb")
	if kind ~= "flutter" and kind ~= "hop" then
		return
	end
	local home = m:GetPivot()
	entries[m] = {
		model = m,
		kind = kind :: string,
		home = home,
		ph = math.random() * 20,
		from = home.Position,
		to = home.Position,
		t0 = os.clock(),
		dur = 0,
		rest = math.random() * 2,
	}
	m.AncestryChanged:Connect(function()
		if not m:IsDescendantOf(workspace) then
			entries[m] = nil
		end
	end)
end

local function step()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local t = os.clock()
	for m, e in entries do
		local hp = e.home.Position
		if (hp - camPos).Magnitude > RANGE then
			continue
		end
		if e.kind == "flutter" then
			local a = t * 0.8 + e.ph
			local off = Vector3.new(math.sin(a) * 3, 0.8 * math.sin(t * 3.1 + e.ph) + 0.5 * math.sin(a * 2), math.cos(a * 0.7) * 2.5)
			local vel = Vector3.new(math.cos(a) * 3, 0, -math.sin(a * 0.7) * 1.75)
			local yaw = math.atan2(-vel.X, -vel.Z)
			-- a flap: tip the wings by rolling quickly back and forth
			local flap = math.sin(t * 22 + e.ph) * 0.5
			m:PivotTo(CFrame.new(hp + off) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, flap))
		else
			local u = if e.dur > 0 then (t - e.t0) / e.dur else 1
			if u >= 1 then
				if t - (e.t0 + e.dur) < e.rest then
					continue -- resting between hops
				end
				-- next hop: somewhere near home, never too far
				local a = math.random() * math.pi * 2
				local r = math.random() * HOP_R
				local target = hp + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
				e.from = e.to
				e.to = target
				e.t0 = t
				e.dur = 0.45 + (target - e.from).Magnitude * 0.08
				e.rest = 0.4 + math.random() * 1.6
				u = 0
			end
			local p = e.from:Lerp(e.to, u)
			local h = math.sin(u * math.pi) * 1.4
			local dir = e.to - e.from
			local yaw = if dir.Magnitude > 0.05 then math.atan2(-dir.X, -dir.Z) else 0
			m:PivotTo(CFrame.new(p + Vector3.new(0, h, 0)) * CFrame.Angles(0, yaw, 0))
		end
	end
end

function Ambient.start()
	local plots = workspace:WaitForChild("Plots")
	for _, d in plots:GetDescendants() do
		add(d)
	end
	plots.DescendantAdded:Connect(function(d)
		if d:IsA("Model") then
			-- attributes are set before parenting; give the clone a frame to settle in place
			task.defer(add, d)
		end
	end)
	RunService.Heartbeat:Connect(step)
end

return Ambient

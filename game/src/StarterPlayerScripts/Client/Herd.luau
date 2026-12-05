--!strict
-- Wild squishies on your hill (critic round 49: "big grass slopes are empty and static"): a couple
-- of small families live on the open grass beside each of your yards, in that stage's species.
-- They hop about together, and when you walk up they turn to you and jump. Scenery only: they
-- can't be caught. Client only, and only families near the camera move.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config) :: any
local Hill = require(ReplicatedStorage.Shared.Util.Hill) :: any
local SquishyModel = require(script.Parent.SquishyModel)

local Map, S = Config.Map, Config.Squishies

local Herd = {}

local FAMILIES, PER_FAMILY = 2, 3 -- per yard
local RANGE = 190 -- camera distance a family moves at
local GREET = 22 -- they notice you this close
local ROAM = 14
local GROWN, LITTLE = 5.5, 3 -- studs: about your height, so they show across the hill

type Member = { model: Model, size: number, from: Vector3, to: Vector3, t0: number, dur: number, rest: number, look: Vector3 }
type Family = { home: Vector3, members: { Member } }
local families: { Family } = {}
local plotCF = CFrame.new()
local rand = Random.new()

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
local solid = OverlapParams.new()
solid.FilterType = Enum.RaycastFilterType.Exclude

-- the open grass at a plot-local spot, or nil on a yard, a road, a rock or a steep bank
local function grassAt(x: number, z: number): Vector3?
	if Hill.isWorked(x, z, 6) then
		return nil
	end
	local y = Hill.localHeight(x, z)
	local hit = workspace:Raycast(plotCF * Vector3.new(x, y + 30, z), Vector3.new(0, -60, 0), ray)
	if not hit or hit.Normal.Y < 0.8 or (hit.Material ~= Enum.Material.Grass and hit.Material ~= Enum.Material.LeafyGrass) then
		return nil
	end
	-- not inside a tree, bush or fence
	for _, p in workspace:GetPartBoundsInRadius(hit.Position + Vector3.new(0, 4, 0), 3.5, solid) do
		if p.Transparency < 1 and p.Anchored then -- (players aren't obstacles)
			return nil
		end
	end
	return hit.Position
end

local function near(home: Vector3, r: number): Vector3?
	local p = plotCF:PointToObjectSpace(home)
	for _ = 1, 6 do
		local a = rand:NextNumber(0, math.pi * 2)
		local d = r * math.sqrt(rand:NextNumber())
		local g = grassAt(p.X + math.cos(a) * d, p.Z + math.sin(a) * d)
		if g then
			return g
		end
	end
	return nil
end

local function addFamily(k: number, side: number)
	for _ = 1, 24 do
		local spot = Map.terraceLocal(k) * Vector3.new(side * (Map.RoadHalf + rand:NextNumber(10, 38)), 0, rand:NextNumber(-6, 46))
		local home = grassAt(spot.X, spot.Z)
		if home then
			local members: { Member } = {}
			for j = 1, PER_FAMILY do
				-- two grown-ups and a little one
				local size = if j == PER_FAMILY then LITTLE else GROWN
				local at = near(home, 6) or home
				local m = SquishyModel.new(S.Types[k].subs[j].id, size)
				m.Parent = workspace:FindFirstChild("Herd")
				SquishyModel.place(m, CFrame.new(at + Vector3.new(0, size * 0.36, 0)), 1)
				table.insert(members, { model = m, size = size, from = at, to = at, t0 = 0, dur = 0.5, rest = rand:NextNumber(0, 2), look = Vector3.new(0, 0, -1) })
			end
			table.insert(families, { home = home, members = members })
			return
		end
	end
end

local function step()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local eye = cam.CFrame.Position
	local char = Players.LocalPlayer.Character
	local you = if char then char:GetPivot().Position else nil
	local t = os.clock()
	for _, f in families do
		if (f.home - eye).Magnitude > RANGE then
			continue
		end
		local greet = you ~= nil and (you - f.home).Magnitude < GREET
		for _, m in f.members do
			local u = (t - m.t0) / m.dur
			if u >= 1 then
				if t < m.t0 + m.dur + m.rest then
					if u < 1.6 and m.t0 > 0 then
						-- a squash as it lands
						local q = 1 - 0.22 * (1 - (u - 1) / 0.6)
						SquishyModel.place(m.model, CFrame.lookAlong(m.to + Vector3.new(0, m.size * 0.36, 0), m.look), q)
					end
					continue
				end
				-- the ground may have changed since (terrain still loading when it was placed)
				local here = plotCF:PointToObjectSpace(m.to)
				m.from = grassAt(here.X, here.Z) or near(f.home, ROAM) or m.to
				m.to = m.from
				m.t0 = t
				if greet then
					m.dur, m.rest = 0.5, rand:NextNumber(0.1, 0.4)
					local d = (you :: Vector3) - m.from
					if Vector3.new(d.X, 0, d.Z).Magnitude > 0.1 then
						m.look = Vector3.new(d.X, 0, d.Z).Unit
					end
				else
					local goal = near(f.home, ROAM)
					local d = if goal then goal - m.from else Vector3.zero
					local flat = Vector3.new(d.X, 0, d.Z)
					-- short hops, each landing on real ground
					if flat.Magnitude > 0.5 then
						local hop = flat.Unit * math.min(flat.Magnitude, m.size * 1.4)
						local p = plotCF:PointToObjectSpace(m.from + hop)
						local land = grassAt(p.X, p.Z)
						if land then
							m.to = land
							m.look = flat.Unit
						end
					end
					m.dur, m.rest = 0.55, rand:NextNumber(0.3, 1.8)
				end
				u = 0
			end
			local h = math.sin(u * math.pi) * m.size * (if greet then 0.9 else 0.55)
			local pos = m.from:Lerp(m.to, u) + Vector3.new(0, h + m.size * 0.36, 0)
			SquishyModel.place(m.model, CFrame.lookAlong(pos, m.look), 1 + 0.1 * math.sin(u * math.pi))
		end
	end
end

function Herd.start()
	local player = Players.LocalPlayer
	local idx = player:GetAttribute("PlotIndex")
	while idx == nil do
		player:GetAttributeChangedSignal("PlotIndex"):Wait()
		idx = player:GetAttribute("PlotIndex")
	end
	while not workspace:GetAttribute("TerrainReady") do
		workspace:GetAttributeChangedSignal("TerrainReady"):Wait()
	end
	plotCF = Map.plotCFrame(idx)
	ray.FilterDescendantsInstances = { workspace.Terrain }
	local folder = Instance.new("Folder")
	folder.Name = "Herd"
	folder.Parent = workspace
	solid.FilterDescendantsInstances = { workspace.Terrain, folder }
	for k = 1, #S.Types do
		for j = 1, FAMILIES do
			addFamily(k, if j % 2 == 0 then 1 else -1)
		end
		task.wait()
	end
	RunService.Heartbeat:Connect(step)
end

return Herd

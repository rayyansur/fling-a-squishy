--!strict
-- Equipped pets float after their owner (every player's, from the PetsOn attribute the server
-- sets): up to three squishy pets in a fan behind them, bobbing, turning to face where they go.
-- Golden pets shine, rainbow ones shift colour. Only players nearby are drawn.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Attr = require(ReplicatedStorage.Shared.Util.Attr)
local PM = require(ReplicatedStorage.Shared.Util.PetMath)
local SquishyModel = require(script.Parent.SquishyModel)

local PetFollow = {}

type Follower = { model: Model, pet: PM.Pet, pos: Vector3, body: { BasePart }, base: { Color3 } }
local follow: { [Player]: { packed: string, list: { Follower } } } = {}

local SLOTS = { Vector3.new(-3.2, 0, 3.4), Vector3.new(3.2, 0, 3.4), Vector3.new(0, 0, 5.2) }
local FOLDER: Folder

local function clearFor(p: Player)
	local f = follow[p]
	if f then
		for _, x in f.list do
			x.model:Destroy()
		end
	end
	follow[p] = nil
end

local function build(p: Player, packed: string)
	clearFor(p)
	local list = {}
	for _, pet in PM.unpack(packed) do
		local m = SquishyModel.new(PM.sub(pet).id, 1.6 + pet.t * 0.35)
		m.Name = "Pet_" .. p.UserId
		local body, base = {}, {}
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and d.Name == "Body" then
				if pet.m == 2 then
					d.Color = d.Color:Lerp(Color3.fromHex("#FFD23F"), 0.45)
					d.Reflectance = 0.3
				end
				table.insert(body, d)
				table.insert(base, d.Color)
			end
		end
		if pet.m >= 2 or pet.r >= 5 then
			local b = body[1]
			if b then
				local pe = Instance.new("ParticleEmitter")
				pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				pe.Color = ColorSequence.new(if pet.m == 2 then Color3.fromHex("#FFD23F") elseif pet.m == 3 then Color3.fromHex("#FF4FA3") else Color3.new(1, 1, 1))
				pe.LightEmission = 0.8
				pe.Rate = 4
				pe.Lifetime = NumberRange.new(0.5, 0.8)
				pe.Speed = NumberRange.new(0.3, 0.8)
				pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
				pe.Parent = b
			end
		end
		m.Parent = FOLDER
		table.insert(list, { model = m, pet = pet, pos = Vector3.zero, body = body, base = base })
	end
	follow[p] = { packed = packed, list = list }
end

function PetFollow.start()
	FOLDER = Instance.new("Folder")
	FOLDER.Name = "PetFollowers"
	FOLDER.Parent = workspace
	Players.PlayerRemoving:Connect(clearFor)
	local me = Players.LocalPlayer
	RunService.RenderStepped:Connect(function(dt: number)
		local cam = workspace.CurrentCamera
		local eye = if cam then cam.CFrame.Position else Vector3.zero
		local t = os.clock()
		for _, p in Players:GetPlayers() do
			local packed = Attr.str(p, "PetsOn")
			local char = p.Character
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			local near = root ~= nil and (p == me or (root.Position - eye).Magnitude < 160)
			if packed == "" or not near then
				if follow[p] then
					clearFor(p)
				end
				continue
			end
			local f = follow[p]
			if not f or f.packed ~= packed then
				build(p, packed)
				f = follow[p]
			end
			if not f or not root then
				continue
			end
			local rcf = root.CFrame
			local flat = CFrame.lookAlong(rcf.Position, Vector3.new(rcf.LookVector.X, 0, rcf.LookVector.Z).Unit)
			for i, x in f.list do
				local slot = SLOTS[i] or SLOTS[1]
				local want = (flat * CFrame.new(slot)).Position + Vector3.new(0, -1.2 + math.sin(t * 3 + i) * 0.35, 0)
				if x.pos == Vector3.zero then
					x.pos = want
				end
				x.pos = x.pos:Lerp(want, math.min(1, dt * 7))
				local look = flat.LookVector
				x.model:PivotTo(CFrame.lookAlong(x.pos, look) * CFrame.Angles(0, math.pi, 0))
				if x.pet.m == 3 then
					local c = Color3.fromHSV((t * 0.3 + i * 0.2) % 1, 0.55, 1)
					for _, b in x.body do
						b.Color = c
					end
				end
			end
		end
	end)
end

return PetFollow

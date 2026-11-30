-- Reads an animation out of the open Studio place as JSON, for art/anims/<name>.json.
-- Run with the Studio MCP `execute_luau` (Edit), after `generate_animation`:
--   1. TARGET = "" lists every animation in the place (path, class), to find the new one.
--   2. TARGET = "<full path>" returns that animation's JSON. Save the returned text verbatim
--      to art/anims/<name>.json; CI uploads it and the game gets Kit.Anims.<name>.
-- Handles a KeyframeSequence (poses as authored), a CurveAnimation (sampled at FPS into
-- keyframes) and an Animation that already has an uploaded id (records the id).
local TARGET = ""
local FPS = 30

local HttpService = game:GetService("HttpService")

local function find(path: string): Instance?
	local node: Instance? = game
	for part in string.gmatch(path, "[^%.]+") do
		if part ~= "game" then
			node = node and node:FindFirstChild(part)
		end
	end
	return node
end

local function cf(c: CFrame): { number }
	local out = table.pack(c:GetComponents())
	out.n = nil
	for i, v in out do
		out[i] = math.round(v * 1e5) / 1e5
	end
	return out :: any
end

local function poseTree(p: Pose): any
	local kids = {}
	for _, c in p:GetChildren() do
		if c:IsA("Pose") then
			table.insert(kids, poseTree(c))
		end
	end
	return { name = p.Name, cf = cf(p.CFrame), weight = p.Weight, ease = p.EasingStyle.Name, poses = kids }
end

local function fromKeyframes(seq: KeyframeSequence): any
	local frames = {}
	for _, k in seq:GetChildren() do
		if k:IsA("Keyframe") then
			local poses = {}
			for _, p in k:GetChildren() do
				if p:IsA("Pose") then
					table.insert(poses, poseTree(p))
				end
			end
			table.insert(frames, { t = k.Time, poses = poses })
		end
	end
	table.sort(frames, function(a, b)
		return a.t < b.t
	end)
	return { loop = seq.Loop, priority = seq.Priority.Name, keyframes = frames }
end

-- CurveAnimation: one Folder per joint, nested like the rig, holding a Vector3Curve
-- "Position" and a rotation curve. Sample every joint at FPS.
local function fromCurves(anim: CurveAnimation): any
	local length = 0
	for _, d in anim:GetDescendants() do
		if d:IsA("FloatCurve") or d:IsA("RotationCurve") then
			for _, key in (d :: any):GetKeys() do
				length = math.max(length, key.Time)
			end
		end
	end
	local function sample(folder: Instance, t: number): CFrame
		local pos, rot = Vector3.zero, CFrame.identity
		local p = folder:FindFirstChild("Position")
		if p and p:IsA("Vector3Curve") then
			local v = p:GetValueAtTime(t)
			pos = Vector3.new(v[1] or 0, v[2] or 0, v[3] or 0)
		end
		local r = folder:FindFirstChild("Rotation")
		if r and r:IsA("EulerRotationCurve") then
			rot = r:GetRotationAtTime(t)
		elseif r and r:IsA("RotationCurve") then
			rot = r:GetValueAtTime(t) or CFrame.identity
		end
		return CFrame.new(pos) * rot.Rotation
	end
	local function tree(folder: Instance, t: number): { any }
		local out = {}
		for _, c in folder:GetChildren() do
			if c:IsA("Folder") then
				table.insert(out, { name = c.Name, cf = cf(sample(c, t)), weight = 1, ease = "Linear", poses = tree(c, t) })
			end
		end
		return out
	end
	local frames = {}
	local steps = math.max(1, math.ceil(length * FPS))
	for i = 0, steps do
		local t = math.min(length, i / FPS)
		table.insert(frames, { t = math.round(t * 1e4) / 1e4, poses = tree(anim, t) })
	end
	return { loop = anim.Loop, priority = anim.Priority.Name, sampledFps = FPS, keyframes = frames }
end

if TARGET == "" then
	local found = {}
	for _, d in game:GetDescendants() do
		local ok, isAnim = pcall(function()
			return d:IsA("KeyframeSequence") or d:IsA("CurveAnimation") or (d:IsA("Animation") and d.AnimationId ~= "")
		end)
		if ok and isAnim then
			table.insert(found, d:GetFullName() .. "  (" .. d.ClassName .. ")")
		end
	end
	return if #found > 0 then table.concat(found, "\n") else "no animations in this place"
end

local inst = find(TARGET)
assert(inst, "not found: " .. TARGET)
local data
if inst:IsA("KeyframeSequence") then
	data = fromKeyframes(inst)
elseif inst:IsA("CurveAnimation") then
	data = fromCurves(inst)
elseif inst:IsA("Animation") then
	local id = string.match(inst.AnimationId, "%d+")
	assert(id, "Animation has no id: " .. inst.AnimationId)
	data = { assetId = id }
else
	error(TARGET .. " is a " .. inst.ClassName .. ", not an animation")
end
data.source = TARGET
return HttpService:JSONEncode(data)

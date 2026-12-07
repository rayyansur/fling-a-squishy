--!strict
-- After a teleport (home, Go to Eggs) the default camera keeps its old yaw, so a new player landed
-- on their plot staring at the back of the slingshot (first-30-seconds critic). The server says
-- "Teleported" with the new facing; put the camera behind the character, looking that way. Held
-- for a few frames after the camera module's own update (set once, it sometimes kept its yaw).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage.Kit.Net)

local M = {}

local BACK, UP = 18, 9
local lastFlat: Vector3? = nil
local lastAt = -math.huge

-- the camera behind the character along the last teleport's facing, if one was this recent
-- (the buy cut returns here instead of to its pre-teleport view)
function M.recent(seconds: number): CFrame?
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (lastFlat and root and os.clock() - lastAt < seconds) then
		return nil
	end
	local flat = lastFlat :: Vector3
	return CFrame.lookAt(root.Position - flat * BACK + Vector3.new(0, UP, 0), root.Position + flat * 6)
end

function M.snap(look: Vector3)
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
	lastFlat, lastAt = flat, os.clock()
	local frames = 0
	pcall(RunService.UnbindFromRenderStep, RunService, "TeleportCam")
	RunService:BindToRenderStep("TeleportCam", Enum.RenderPriority.Camera.Value + 1, function()
		frames += 1
		local char = Players.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local cam = workspace.CurrentCamera
		if root and cam and cam.CameraType == Enum.CameraType.Custom then
			local at = root.Position
			cam.CFrame = CFrame.lookAt(at - flat * BACK + Vector3.new(0, UP, 0), at + flat * 6)
		end
		if frames >= 15 then
			RunService:UnbindFromRenderStep("TeleportCam")
		end
	end)
end

function M.start()
	Net.listen("Teleported", function(look: Vector3)
		if typeof(look) == "Vector3" then
			M.snap(look)
		end
	end)
end

return M

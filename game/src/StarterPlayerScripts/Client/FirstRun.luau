--!strict
-- A new player's first half minute (first-30-seconds critic: "the throw arc and the squeeze-to-$
-- moment are never centre-stage", "the hub is an empty slab while the hills load"):
--  * while the server is still growing the hills, a card says what's coming instead of an empty plaza
--  * the slingshot's buy cut frames the slingshot and its catch bowl and holds for its first net
--  * the first squishy of a new factory to reach the press gets a short cut to the squeeze
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Attr = require(ReplicatedStorage.Shared.Util.Attr)
local Theme = require(ReplicatedStorage.Shared.Theme)
local Works = require(script.Parent.Works)
local Fx = require(script.Parent.Fx)

local Map = Config.Map
local player = Players.LocalPlayer
local M = {}

local armed = false -- the first squeeze cut is waiting for a squishy

local function root(): BasePart?
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- `cardOk`: the slingshot's own title card is up (it lands just before its cut)
local function busy(cardOk: boolean?): boolean
	local cam = workspace.CurrentCamera
	if not cam or cam.CameraType ~= Enum.CameraType.Custom then
		return true
	end
	if (player:GetAttribute("TitleCard") and not cardOk) or player:GetAttribute("BuyCut") then
		return true
	end
	local Hud = require(script.Parent:WaitForChild("Hud")) :: any
	return Hud.isFlying()
end

-- a short scripted shot: ease in to eye→at, hold, ease back to where the camera was (moved with the
-- character if it walked meanwhile). Sets BuyCut so HUD pills and role labels step aside.
local function cut(eye: Vector3, at: Vector3, hold: number, onIn: (() -> ())?)
	local cam = workspace.CurrentCamera
	local r0 = root()
	local from0 = if r0 then r0.Position else cam.CFrame.Position
	local start, fov0 = cam.CFrame, cam.FieldOfView
	player:SetAttribute("BuyCut", true)
	cam.CameraType = Enum.CameraType.Scriptable
	TweenService:Create(cam, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.lookAt(eye, at), FieldOfView = 55 }):Play()
	if onIn then
		task.delay(0.3, onIn)
	end
	task.delay(0.55 + hold, function()
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			player:SetAttribute("BuyCut", nil)
			return
		end
		local r1 = root()
		local back = start + (if r1 then r1.Position - from0 else Vector3.zero)
		local tw = TweenService:Create(cam, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { CFrame = back, FieldOfView = fov0 })
		tw:Play()
		tw.Completed:Wait()
		cam.CameraType = Enum.CameraType.Custom
		player:SetAttribute("BuyCut", nil)
	end)
end

-- the slingshot's buy, for a new player: frame the slingshot and the whole catch bowl and hold
-- through its first net (the server throws it Game.FirstThrowDelay after the buy). Returns false
-- when it isn't the moment for it (the ordinary buy cut runs instead).
function M.slingshot(): boolean
	local i = player:GetAttribute("PlotIndex")
	if typeof(i) ~= "number" or Attr.num(player, "Stages", 1) > 1 or busy(true) then
		return false
	end
	-- yard-local: the slingshot stands at ThrowPoint facing the bowl (-X); look across both from
	-- the street side, high enough to see the net's arc
	local tp = Map.ThrowPoint
	local fx = Map.Field
	local midX = (tp[1] + (fx.x0 + fx.x1) / 2) / 2
	local midZ = (fx.z0 + fx.z1) / 2
	local at = Map.at(i, 1, midX, 3, midZ)
	local eye = Map.at(i, 1, midX + 6, 30, midZ - 40)
	cut(eye, at, Config.Game.FirstThrowDelay + 2.4)
	armed = true
	return true
end

-- the first squishy nearing the press: cut to it for the squish and the cash
local function onApproach(k: number, plate: Vector3)
	if not armed or k ~= 1 or busy() then
		return
	end
	local i = player:GetAttribute("PlotIndex")
	if typeof(i) ~= "number" then
		return
	end
	armed = false
	-- from up the belt and a little to the street side: the squishies ride away from the camera
	-- onto the plate (from the street the press's column hid the plate)
	local line = Map.line(1)
	local bx, _, bz = Map.lineAt(1, math.max(line.beltEnd - 24, 0))
	local at = plate + Vector3.new(0, 3.5, 0)
	local eye = Map.at(i, 1, bx, 17, bz - 9)
	cut(eye, at, 3.4, function()
		Fx.banner("SQUEEZE = CASH!", Theme.Palette.money)
	end)
end

-- while the server grows the hills (only its first player waits), say what's coming
local function hubCard()
	if workspace:GetAttribute("TerrainReady") ~= false then
		return
	end
	local pg = player:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "HillLoading"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.Parent = pg
	local card = Instance.new("Frame")
	card.BackgroundTransparency = 1
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.36)
	card.Size = UDim2.fromOffset(620, 170)
	card.Parent = gui
	-- the game's name and its loop first (critic: "the loading card undersells the game")
	local t = Theme.label(card, "THROW A SQUISHY", { Size = UDim2.new(1, 0, 0, 80), TextColor3 = Theme.Palette.lemon })
	local stroke = t:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Thickness = 5
	end
	Theme.label(card, "Catch squishies, squeeze them, get rich!", { Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 88) })
	Theme.label(card, "Growing your factory hill...", { Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 136), TextColor3 = Theme.Palette.cream })
	local ui = Instance.new("UIScale")
	ui.Parent = card
	task.spawn(function()
		local t0 = os.clock()
		while workspace:GetAttribute("TerrainReady") ~= true and os.clock() - t0 < 25 do
			ui.Scale = 1 + 0.04 * math.sin((os.clock() - t0) * 4)
			task.wait()
		end
		TweenService:Create(ui, TweenInfo.new(0.25), { Scale = 0 }):Play()
		task.wait(0.3)
		gui:Destroy()
	end)
end

function M.start()
	Works.onApproach = onApproach
	task.spawn(hubCard)
end

return M

--!strict
-- Plots (DESIGN "Map"): the lowest free plot on join, the owner's name on the arch, and the
-- plot's models: the server clones each stage's machine templates into place and shows the buy
-- buttons the owner can use next. A free plot shows stage 1's starting machines.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Kit.Net)
local FM = require(ReplicatedStorage.Shared.Util.FactoryMath)
local State = require(script.Parent.State)

local M = Config.Map
local F = Config.Factory

local Plots = {}
Plots.ready = false
Plots.claimed = Instance.new("BindableEvent") -- (player, index)

local owners: { [number]: Player } = {}

local function plotsFolder(): Instance
	return workspace:WaitForChild("Plots", 30) :: Instance
end

function Plots.model(i: number): Model?
	return plotsFolder():FindFirstChild("Plot" .. i) :: Model?
end

function Plots.of(player: Player): number?
	return State.get(player).plot
end

function Plots.owner(i: number): Player?
	return owners[i]
end

-- lowest free index, or nil when all are taken (pure, for tests)
function Plots.lowestFree(taken: { [number]: any }, count: number): number?
	for i = 1, count do
		if taken[i] == nil then
			return i
		end
	end
	return nil
end

local function template(stage: number, key: string): Model?
	local t = ServerStorage:FindFirstChild("Templates")
	local folder = t and t:FindFirstChild("Stage" .. stage)
	return folder and folder:FindFirstChild(key) :: Model?
end

local function stageFolder(i: number, stage: number): Folder?
	local plot = Plots.model(i)
	local items = plot and plot:FindFirstChild("Items")
	if not items then
		return nil
	end
	local f = items:FindFirstChild("Stage" .. stage) :: Folder?
	if not f then
		local nf = Instance.new("Folder")
		nf.Name = "Stage" .. stage
		nf:SetAttribute("Stage", stage)
		nf.Parent = items
		f = nf
	end
	return f
end
Plots.stageFolder = stageFolder

-- make the stage's models match `keys` (template names): add missing, remove the rest
function Plots.setModels(i: number, stage: number, keys: { string })
	local f = stageFolder(i, stage)
	if not f then
		return
	end
	local want: { [string]: boolean } = {}
	for _, k in keys do
		want[k] = true
	end
	for _, child in f:GetChildren() do
		if child:IsA("Model") and not want[child.Name] then
			child:Destroy()
		end
	end
	local tcf = M.terraceCFrame(i, stage)
	for _, k in keys do
		if not f:FindFirstChild(k) then
			local t = template(stage, k)
			if t then
				local c = t:Clone()
				c:PivotTo(tcf * t:GetPivot())
				c:SetAttribute("JustBuilt", os.clock())
				c.Parent = f
			else
				warn("[Plots] missing template Stage" .. stage .. "/" .. k)
			end
		end
	end
end

function Plots.clearStage(i: number, stage: number)
	local f = stageFolder(i, stage)
	if f then
		f:Destroy()
	end
end

-- buy buttons: one generic template, coloured per stage; the client fills the board
function Plots.setButtons(i: number, stage: number, keys: { string })
	local plot = Plots.model(i)
	local folder = plot and plot:FindFirstChild("Buttons")
	local t = ServerStorage:FindFirstChild("Templates")
	local tmpl = t and t:FindFirstChild("Button") :: Model?
	if not folder or not tmpl then
		return
	end
	local want: { [string]: boolean } = {}
	for _, k in keys do
		want[FM.id(stage, k)] = true
	end
	for _, b in folder:GetChildren() do
		if b:GetAttribute("Stage") == stage and not want[b.Name] then
			b:Destroy()
		end
	end
	local st = F.Stages[stage]
	for _, k in keys do
		local id = FM.id(stage, k)
		if not folder:FindFirstChild(id) then
			local spot = M.buttonSpot(stage, k)
			local b = tmpl:Clone()
			b.Name = id
			b:SetAttribute("Item", id)
			b:SetAttribute("Stage", stage)
			b:SetAttribute("Price", FM.price(stage, k))
			b:SetAttribute("Title", FM.itemName(stage, k))
			b:SetAttribute("Effect", FM.itemEffect(k))
			b:SetAttribute("Gate", k == "gate")
			local kind = FM.itemByKey[k].kind
			local hex = if kind == "gate" then (F.Stages[stage + 1] or st).color else Config.UI.KindColors[kind] or st.color
			b:SetAttribute("Color", hex)
			for _, name in { "Pad", "Glow", "Beam" } do
				local part = b:FindFirstChild(name) :: BasePart?
				if part then
					part.Color = Color3.fromHex(hex)
				end
			end
			-- keep the template's own pivot (the rim cylinder is turned upright)
			b:PivotTo(M.terraceCFrame(i, stage) * CFrame.new(spot[1], 0, spot[2]) * tmpl:GetPivot())
			if k == "gate" then
				b:ScaleTo(1.4)
			end
			b.Parent = folder
		end
	end
end

function Plots.clearButtons(i: number)
	local plot = Plots.model(i)
	local folder = plot and plot:FindFirstChild("Buttons")
	if folder then
		folder:ClearAllChildren()
	end
end

-- the road up from yard `stage` (the climb beside it and the next yard's street): built when
-- the gate item is bought. Road parts keep their built look in OpenT (shut: invisible, no
-- collision); the "LOCKED" hologram keeps its look in ShutT. Clients animate the build.
function Plots.setGate(i: number, stage: number, open: boolean)
	local plot = Plots.model(i)
	local gate = plot and plot:FindFirstChild("Gate" .. stage)
	if not gate then
		return
	end
	for _, d in gate:GetDescendants() do
		if d:IsA("BasePart") then
			local openT = d:GetAttribute("OpenT")
			local shut = d:GetAttribute("ShutT")
			if type(openT) == "number" then
				d.Transparency = if open then openT else 1
				d.CanCollide = open and d:GetAttribute("Solid") ~= false
				d.CanQuery = open
			elseif type(shut) == "number" then
				d.Transparency = if open then 1 else shut
			end
		end
	end
	gate:SetAttribute("Open", open)
end

-- a plot with nobody on it: stage 1's free machines, every gate shut
function Plots.reset(i: number)
	Plots.clearButtons(i)
	for k = 1, M.TerraceCount do
		Plots.clearStage(i, k)
		Plots.setGate(i, k, false)
	end
	Plots.setModels(i, 1, FM.visibleModels({ owned = {}, level = 0 }))
end

local function setSign(i: number, text: string, color: Color3?)
	local plot = Plots.model(i)
	local entrance = plot and plot:FindFirstChild("Entrance")
	local board = entrance and entrance:FindFirstChild("NameBoard")
	local sg = board and board:FindFirstChild("NameSign")
	local label = sg and sg:FindFirstChild("Owner") :: TextLabel?
	if label then
		label.Text = text
	end
	if plot and color then
		for _, d in plot:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("OwnerColor") then
				d.Color = color
			end
		end
	end
end

local PLOT_COLORS = { "#FF5C7A", "#3EC5FF", "#7CF25A", "#FFD23F", "#9B5CFF", "#FF8A3D" }

function Plots.claim(player: Player): number?
	local s = State.get(player)
	if s.plot then
		return s.plot
	end
	local i = Plots.lowestFree(owners, M.PlotCount)
	if not i then
		return nil
	end
	owners[i] = player
	s.plot = i
	player:SetAttribute("PlotIndex", i)
	local plot = Plots.model(i)
	if plot then
		plot:SetAttribute("OwnerUserId", player.UserId)
		plot:SetAttribute("OwnerName", player.DisplayName)
	end
	setSign(i, player.DisplayName .. "'s Factory", Color3.fromHex(PLOT_COLORS[i]))
	return i
end

function Plots.release(player: Player)
	local s = State.get(player)
	local i = s.plot
	if not i then
		return
	end
	owners[i] = nil
	s.plot = nil
	local plot = Plots.model(i)
	if plot then
		plot:SetAttribute("OwnerUserId", 0)
		plot:SetAttribute("OwnerName", "")
	end
	setSign(i, "Free plot", Color3.fromHex("#FF5C7A"))
	Plots.reset(i)
end

-- where a player lands on their own plot
function Plots.spawnCFrame(i: number, stage: number?): CFrame
	local k = stage or 1
	local p = M.SpawnLocal
	-- facing +X, down the line (thrower → belt → squeezer) and the next glowing pad: the first-30-seconds
	-- critic found new players facing away from their factory
	return M.terraceCFrame(i, k) * CFrame.new(p[1], 4, p[2]) * CFrame.Angles(0, math.rad(-90), 0)
end

-- move the character and tell its client, which turns the camera to look where it now faces
-- (the default camera keeps its old yaw: new players landed staring at the back of the slingshot)
function Plots.teleport(player: Player, cf: CFrame)
	local char = player.Character
	if not char then
		return
	end
	char:PivotTo(cf)
	Net.fire(player, "Teleported", cf.LookVector)
end

function Plots.sendHome(player: Player)
	local i = Plots.of(player)
	local char = player.Character
	if not (i and char) then
		return
	end
	if workspace:GetAttribute("TerrainReady") then
		Plots.teleport(player, Plots.spawnCFrame(i))
		return
	end
	-- the hill is still being written (server boot): wait for it, players stay on the hub
	task.spawn(function()
		local t0 = os.clock()
		while not workspace:GetAttribute("TerrainReady") and os.clock() - t0 < 20 do
			task.wait(0.2)
		end
		if player.Parent and player.Character == char and Plots.of(player) == i then
			Plots.teleport(player, Plots.spawnCFrame(i))
		end
	end)
end

function Plots.start()
	for i = 1, M.PlotCount do
		Plots.reset(i)
	end
	Players.PlayerRemoving:Connect(Plots.release)
	Plots.ready = true
end

return Plots
